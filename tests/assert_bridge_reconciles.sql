-- The mix and rate effects must add up exactly to the total change in revenue per journey,
-- and that total must match the market-level figures. Returns a row if either check fails.
with bridge as (
    select
        sum(mix_effect_gbp + rate_effect_gbp) as effects,
        sum(total_effect_gbp)                 as total,
        sum(share_current * rpj_current)      as rpj_current,
        sum(share_base * rpj_base)            as rpj_base
    from {{ ref('fct_revenue_per_journey_bridge') }}
)
select *
from bridge
where abs(effects - total) > 0.0001
   or abs(total - (rpj_current - rpj_base)) > 0.0001
