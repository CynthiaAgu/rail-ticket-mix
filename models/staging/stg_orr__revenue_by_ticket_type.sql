-- One row per quarter and ticket type, in GBP millions at April to June 2026 prices.
-- ORR has already adjusted the quarterly series for inflation (CPI), so changes over
-- time are real changes, not price rises.

with source as (

    select * from {{ ref('raw_revenue_by_ticket_type') }}
    where quarter_start >= date '2010-04-01'

),

unpivoted as (

    select quarter_start, 'advance'         as ticket_type, advance                       as revenue_gbp_m from source
    union all
    select quarter_start, 'anytime_or_peak' as ticket_type, anytime_or_peak               from source
    union all
    select quarter_start, 'off_peak'        as ticket_type, off_peak                      from source
    union all
    select quarter_start, 'season'          as ticket_type, season_ticket                 from source
    union all
    select quarter_start, 'other'           as ticket_type, other                         from source
    union all
    select quarter_start, 'open_access'     as ticket_type, open_access_passenger_revenue from source

)

select
    quarter_start,
    ticket_type,
    cast(revenue_gbp_m as double) as revenue_gbp_m
from unpivoted
