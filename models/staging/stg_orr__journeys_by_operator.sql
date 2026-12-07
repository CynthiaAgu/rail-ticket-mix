-- One row per quarter and train operator, in millions of journeys.
-- DuckDB's UNPIVOT turns the 26 operator columns into rows in one statement.

with source as (

    select * exclude (quarter_label, total)
    from {{ ref('raw_journeys_by_operator') }}

),

unpivoted as (

    unpivot source
    on columns(* exclude (quarter_start))
    into name operator value journeys_m

)

select
    quarter_start,
    operator,
    cast(journeys_m as double) as journeys_m
from unpivoted
where journeys_m is not null
