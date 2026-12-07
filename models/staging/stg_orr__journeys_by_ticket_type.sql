-- One row per quarter and ticket type, in millions of journeys.
-- ORR publishes one column per ticket type; we unpivot to a long table so every
-- ticket type can be filtered, joined and charted the same way.
-- The ticket-type split starts in April 2010, so earlier quarters are excluded.

with source as (

    select * from {{ ref('raw_journeys_by_ticket_type') }}
    where quarter_start >= date '2010-04-01'

),

unpivoted as (

    select quarter_start, 'advance'         as ticket_type, advance                        as journeys_m from source
    union all
    select quarter_start, 'anytime_or_peak' as ticket_type, anytime_or_peak                from source
    union all
    select quarter_start, 'off_peak'        as ticket_type, off_peak                       from source
    union all
    select quarter_start, 'season'          as ticket_type, season_ticket                  from source
    union all
    -- 'Other' includes refunds, so it can be negative. Kept for completeness, excluded from mix metrics.
    select quarter_start, 'other'           as ticket_type, other                          from source
    union all
    select quarter_start, 'open_access'     as ticket_type, open_access_passenger_journeys from source

)

select
    quarter_start,
    ticket_type,
    cast(journeys_m as double) as journeys_m
from unpivoted
