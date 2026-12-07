-- What's driving the change in revenue per journey?
-- Compares calendar 2019 (pre-pandemic) with the latest four quarters, in real terms.
--
-- Average revenue per journey = sum over ticket types of (share of journeys x revenue per journey).
-- So a change in it can come from two places:
--   mix effect  = customers moving between ticket types, valued at 2019 prices per journey
--   rate effect = each ticket type earning more or less per journey, weighted by today's mix
-- The two effects add up exactly to the total change.

{% set latest = "(select max(quarter_start) from " ~ ref('fct_ticket_type_quarterly') ~ ")" %}

with by_type as (
    select * from {{ ref('fct_ticket_type_quarterly') }}
),

periods as (

    select
        case
            when year(quarter_start) = 2019 then 'base'
            when quarter_start > {{ latest }} - interval 12 month then 'current'
        end as period,
        ticket_type,
        journeys_m,
        revenue_gbp_m
    from by_type

),

per_type as (

    select
        period,
        ticket_type,
        sum(journeys_m)                                                         as journeys_m,
        sum(revenue_gbp_m)                                                      as revenue_gbp_m,
        sum(revenue_gbp_m) / sum(journeys_m)                                    as revenue_per_journey_gbp,
        sum(journeys_m) / sum(sum(journeys_m)) over (partition by period)       as journey_share
    from periods
    where period is not null
    group by period, ticket_type

),

pivoted as (

    select
        b.ticket_type,
        b.journey_share              as share_base,
        c.journey_share              as share_current,
        b.revenue_per_journey_gbp    as rpj_base,
        c.revenue_per_journey_gbp    as rpj_current,
        b.journeys_m                 as journeys_base_m,
        c.journeys_m                 as journeys_current_m
    from per_type b
    inner join per_type c
        on b.ticket_type = c.ticket_type
       and b.period = 'base'
       and c.period = 'current'

)

select
    ticket_type,
    share_base,
    share_current,
    rpj_base,
    rpj_current,
    journeys_base_m,
    journeys_current_m,
    (share_current - share_base) * rpj_base       as mix_effect_gbp,
    share_current * (rpj_current - rpj_base)      as rate_effect_gbp,
    share_current * rpj_current - share_base * rpj_base as total_effect_gbp
from pivoted
