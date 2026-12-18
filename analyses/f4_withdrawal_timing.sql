-- F4. When do withdrawals happen?
-- Withdrawn enrolments by unregistration day, relative to the presentation
-- start. Shows how many withdrawals happen after day 28, when early
-- engagement signals are available to act on.

with withdrawals as (

    select
        case
            when unregistered_day is null then 'No unregistration day recorded'
            when unregistered_day < 0 then 'Before the start'
            when unregistered_day <= 27 then 'Days 0 to 27'
            else 'Day 28 or later'
        end as when_withdrawn,
        case
            when unregistered_day is null then 4
            when unregistered_day < 0 then 1
            when unregistered_day <= 27 then 2
            else 3
        end as period_order

    from {{ ref('fct_enrolments') }}
    where is_withdrawn

)

select
    when_withdrawn,
    count(*) as withdrawn_enrolments,
    round(100.0 * count(*) / sum(count(*)) over (), 1) as pct_of_withdrawals

from withdrawals
group by when_withdrawn, period_order
order by period_order
