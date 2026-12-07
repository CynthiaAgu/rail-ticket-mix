-- Where is growth coming from? Journeys by train operator in the latest four quarters,
-- compared with calendar 2019. Only operators that ran services in all of 2019 are included,
-- so the comparison is like for like.

{% set latest = "(select max(quarter_start) from " ~ ref('stg_orr__journeys_by_operator') ~ ")" %}

with operators as (
    select * from {{ ref('stg_orr__journeys_by_operator') }}
),

base as (
    select operator, sum(journeys_m) as journeys_2019_m, count(*) as quarters
    from operators
    where year(quarter_start) = 2019
    group by operator
),

current_period as (
    select operator, sum(journeys_m) as journeys_latest_12m_m
    from operators
    where quarter_start > {{ latest }} - interval 12 month
    group by operator
)

select
    b.operator,
    b.journeys_2019_m,
    c.journeys_latest_12m_m,
    c.journeys_latest_12m_m / b.journeys_2019_m - 1 as change_vs_2019
from base b
inner join current_period c using (operator)
where b.quarters = 4
