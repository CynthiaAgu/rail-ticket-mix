-- Business health by ticket type: one row per quarter and core ticket type.
-- Core ticket types = the four franchised types (advance, anytime or peak, off-peak, season).
-- 'Other' (which includes refunds) and open access operators are left out of the mix
-- so that shares add up to 100% of a like-for-like franchised market.

with journeys as (
    select * from {{ ref('stg_orr__journeys_by_ticket_type') }}
),

revenue as (
    select * from {{ ref('stg_orr__revenue_by_ticket_type') }}
),

joined as (

    select
        j.quarter_start,
        j.ticket_type,
        j.journeys_m,
        r.revenue_gbp_m
    from journeys j
    inner join revenue r
        on j.quarter_start = r.quarter_start
       and j.ticket_type = r.ticket_type
    where j.ticket_type in ('advance', 'anytime_or_peak', 'off_peak', 'season')

),

with_metrics as (

    select
        quarter_start,
        -- UK rail reports in financial years running April to March.
        'FY' || case when month(quarter_start) >= 4 then year(quarter_start) else year(quarter_start) - 1 end
             || '/' || right(cast(case when month(quarter_start) >= 4 then year(quarter_start) + 1 else year(quarter_start) end as varchar), 2)
            as fiscal_year,
        ticket_type,
        journeys_m,
        revenue_gbp_m,
        revenue_gbp_m / journeys_m                                                   as revenue_per_journey_gbp,
        journeys_m    / sum(journeys_m)    over (partition by quarter_start)         as journey_share,
        revenue_gbp_m / sum(revenue_gbp_m) over (partition by quarter_start)         as revenue_share
    from joined

)

select
    w.*,
    -- Recovery index: this quarter's journeys as a share of the same calendar quarter in 2019,
    -- the last full pre-pandemic year. 1.00 = back to 2019 levels.
    w.journeys_m / b.journeys_m as journeys_vs_2019
from with_metrics w
left join with_metrics b
    on b.ticket_type = w.ticket_type
   and year(b.quarter_start) = 2019
   and month(b.quarter_start) = month(w.quarter_start)
