-- Market-level business health: one row per quarter for the core franchised market.

with by_type as (
    select * from {{ ref('fct_ticket_type_quarterly') }}
),

quarterly as (

    select
        quarter_start,
        fiscal_year,
        sum(journeys_m)                        as journeys_m,
        sum(revenue_gbp_m)                     as revenue_gbp_m,
        sum(revenue_gbp_m) / sum(journeys_m)   as revenue_per_journey_gbp
    from by_type
    group by quarter_start, fiscal_year

)

select
    q.*,
    q.journeys_m    / lag(q.journeys_m, 4)    over (order by q.quarter_start) - 1   as journeys_yoy,
    q.revenue_gbp_m / lag(q.revenue_gbp_m, 4) over (order by q.quarter_start) - 1   as revenue_yoy,
    q.journeys_m    / b.journeys_m                                                as journeys_vs_2019,
    q.revenue_gbp_m / b.revenue_gbp_m                                             as revenue_vs_2019
from quarterly q
left join quarterly b
    on year(b.quarter_start) = 2019
   and month(b.quarter_start) = month(q.quarter_start)
