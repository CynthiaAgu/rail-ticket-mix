-- Every quarter's ticket-type shares must add up to 100%. Returns failing quarters.
select quarter_start, sum(journey_share) as total_share
from {{ ref('fct_ticket_type_quarterly') }}
group by quarter_start
having abs(sum(journey_share) - 1) > 0.0001
