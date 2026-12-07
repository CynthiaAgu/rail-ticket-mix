# Rail ticket mix analysis

What is driving revenue per journey in Great Britain's rail market since the pandemic? This project builds a small dbt data model on public Office of Rail and Road (ORR) data, defines business health metrics once, and uses them to answer that question.

Analysis by Cynthia Agu. Data: ORR Tables 1212, 1222 and 1223, published 1 October 2026 (to June 2026).

## Findings (latest four quarters, July 2025 to June 2026, against calendar 2019, real terms)

1. **Journeys are back, revenue is not.** Core franchised journeys are 2.1% above 2019, but real revenue is 12.0% below (£12.34bn against £14.03bn).
2. **The revenue gap is the lost season ticket.** Season ticket revenue is down 64% (£2.80bn to £1.00bn). Ordinary tickets combined are up 1%: advance +14%, off-peak +4%, anytime or peak −10%.
3. **Revenue per journey fell 14% (£7.90 to £6.80) because of prices, not mix.** Moving out of season tickets raised revenue per journey by £1.37 (mix effect), but lower real revenue per journey within every ticket type took away £2.47 (rate effect).
4. **Long-distance routes grow; London commuter lines lag.** LNER, East Midlands Railway, Hull Trains and Grand Central carry 18% to 50% more passengers than in 2019. Southeastern, South Western Railway, c2c and Thameslink remain 11% to 22% below.
5. **Momentum is slowing.** In April to June 2026, journeys grew 1.9% year on year while real revenue fell 1.4%.

## Recommendations for a ticket retailer

- Lead acquisition and route content with intercity leisure travel and advance and off-peak tickets, where growth is fastest.
- Target hybrid commuters on the commuter routes with railcard, flexible season and repeat-booking prompts: season ticket revenue has not come back.
- Report yield next to volume: real revenue per journey and per passenger-kilometre, not journeys alone.

## Data quality notes

- **Split tickets inflate journey counts.** ORR counts each ticket as a journey, so one trip on two split tickets counts twice. ORR reports that around 5% of journeys in April 2023 to March 2024 used split tickets and that recovery may be overstated. Revenue is not affected, which is why the analysis leads with revenue. Journey-based figures are an upper bound.
- **Season ticket journeys are estimates**, and ORR changed its method during the pandemic (series breaks in April 2020 and April 2021).
- Journey figures from April 2020 are provisional. Revenue is at April to June 2026 prices (CPI-adjusted by ORR).
- Scope is the four core franchised ticket types. Open access operators and the 'Other' category (which includes refunds and can be negative) are excluded from mix metrics.
- Elizabeth line is excluded from operator recovery: it was the smaller TfL Rail service until the full line opened in May 2022.

## How it is built

```
data/raw/*.xlsx  ->  scripts/extract_orr.py  ->  seeds/*.csv
                                                  |
                              models/staging (3 views: unpivot to one row per quarter and ticket type or operator)
                                                  |
                              models/marts   (4 tables: metrics defined once, documented in _marts.yml)
                                                  |
                                            docs/index.html (report page, served by GitHub Pages)
```

| Model | What it holds |
| --- | --- |
| `stg_orr__journeys_by_ticket_type` | Journeys by quarter and ticket type, from April 2010 |
| `stg_orr__revenue_by_ticket_type` | Real revenue by quarter and ticket type |
| `stg_orr__journeys_by_operator` | Journeys by quarter and operator (DuckDB `UNPIVOT`) |
| `fct_ticket_type_quarterly` | Journeys, revenue, revenue per journey, shares, recovery against 2019 |
| `fct_market_quarterly` | Market totals, year-on-year change, recovery against 2019 |
| `fct_revenue_per_journey_bridge` | Mix and rate effects on revenue per journey, 2019 to latest four quarters |
| `fct_operator_recovery` | Operator journeys, latest four quarters against 2019 |

**Tests (20):** not null, unique keys, accepted values, a hand-written `unique_combination_of_columns` generic test, ticket shares summing to 100% each quarter, and the bridge reconciling exactly to the change in revenue per journey.

**Metric definitions**

- Revenue per journey = real revenue / journeys.
- Mix effect = (share of journeys now − share in 2019) × 2019 revenue per journey.
- Rate effect = share of journeys now × (revenue per journey now − 2019 revenue per journey).
- Mix effect + rate effect = total change (tested).
- Recovery against 2019 compares each quarter with the same calendar quarter of 2019, the last full pre-pandemic year.

## Run it

```bash
pip install dbt-duckdb openpyxl pandas
python scripts/extract_orr.py        # Excel -> seeds
dbt build --profiles-dir .           # seeds, models and tests
```

The models build into `rail_ticket_mix.duckdb`.

## AI use

AI coding assistants helped draft and review the SQL, Python and page. The analysis questions, metric definitions and every figure were checked against ORR's published tables.
