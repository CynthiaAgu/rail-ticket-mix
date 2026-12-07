"""
Extract the quarterly tables from ORR's published spreadsheets into tidy CSV seeds for dbt.

ORR publishes each table as a formatted Excel sheet: notes at the top, then an annual table,
a blank row, then a quarterly table. This script finds the quarterly table, cleans the column
names, replaces ORR's shorthand ([x] not available, [z] not applicable) with blanks, and writes
one row per quarter.

Usage:  python scripts/extract_orr.py
Input:  data/raw/table-1222.xlsx, table-1212.xlsx, table-1223.xlsx (downloaded from the ORR data portal)
Output: seeds/raw_journeys_by_ticket_type.csv, raw_revenue_by_ticket_type.csv, raw_journeys_by_operator.csv
"""
import re
from pathlib import Path

import openpyxl
import pandas as pd

ROOT = Path(__file__).resolve().parents[1]
RAW = ROOT / "data" / "raw"
SEEDS = ROOT / "seeds"

TABLES = {
    "raw_journeys_by_ticket_type": ("table-1222.xlsx", "1222_Journeys_by_ticket_type"),
    "raw_revenue_by_ticket_type": ("table-1212.xlsx", "1212_Revenue_by_ticket_type"),
    "raw_journeys_by_operator": ("table-1223.xlsx", "1223_Journeys_by_operator"),
}

MONTHS = {"Jan": 1, "Apr": 4, "Jul": 7, "Oct": 10}


def clean_column(name: str) -> str:
    """'Franchised ordinary ticket\\nAdvance\\n(million)' -> 'advance'."""
    text = re.sub(r"\[.*?\]|\(.*?\)", "", str(name))          # drop [note n] and (million)
    text = text.replace("Franchised ordinary ticket", "").replace("Franchised", "")
    text = re.sub(r"[^a-z0-9]+", "_", text.strip().lower()).strip("_")
    return text or "unnamed"


def quarter_start(label: str) -> str:
    """'Apr to Jun 2026' -> '2026-04-01' (the first day of the quarter)."""
    match = re.match(r"\s*(Jan|Apr|Jul|Oct) to \w+ (\d{4})", str(label))
    if not match:
        raise ValueError(f"Unrecognised quarter label: {label!r}")
    return f"{match.group(2)}-{MONTHS[match.group(1)]:02d}-01"


def extract(filename: str, sheet: str) -> pd.DataFrame:
    rows = list(openpyxl.load_workbook(RAW / filename, read_only=True, data_only=True)[sheet].iter_rows(values_only=True))
    # The quarterly table is the second 'Time period' header in the sheet.
    headers = [i for i, r in enumerate(rows) if r[0] and str(r[0]).strip().startswith("Time period")]
    start = headers[1]
    columns = [clean_column(c) for c in rows[start] if c is not None]
    columns[0] = "quarter_label"
    records = []
    for r in rows[start + 1:]:
        if r[0] is None:
            break
        records.append(list(r[: len(columns)]))
    df = pd.DataFrame(records, columns=columns)
    df = df.replace({r"^\[.*\]$": None}, regex=True)          # ORR shorthand -> blank
    df.insert(0, "quarter_start", df["quarter_label"].map(quarter_start))
    return df


if __name__ == "__main__":
    SEEDS.mkdir(exist_ok=True)
    for seed, (filename, sheet) in TABLES.items():
        df = extract(filename, sheet)
        df.to_csv(SEEDS / f"{seed}.csv", index=False)
        print(f"{seed}: {len(df)} quarters, {df['quarter_start'].min()} to {df['quarter_start'].max()}")
