-- F1. Does early activity predict withdrawal?
-- Withdrawal rate by active days in days 0 to 27 (weeks 0 to 3).
-- Main columns: only enrolments still registered on day 28 (leakage guard:
-- a learner who left in week 2 cannot be active in week 3).
-- Last two columns: the same rate over all enrolments, to show the leakage.

with banded as (

    select
        case
            when active_days_first_4_weeks = 0 then '0'
            when active_days_first_4_weeks <= 5 then '1-5'
            when active_days_first_4_weeks <= 12 then '6-12'
            else '13+'
        end as active_days_band,
        case
            when active_days_first_4_weeks = 0 then 1
            when active_days_first_4_weeks <= 5 then 2
            when active_days_first_4_weeks <= 12 then 3
            else 4
        end as band_order,
        is_withdrawn,
        is_registered_on_day_28

    from {{ ref('fct_enrolments') }}

)

select
    active_days_band,
    count(*) filter (where is_registered_on_day_28) as enrolments_registered_day_28,
    round(100.0 * avg(is_withdrawn::int) filter (where is_registered_on_day_28), 1) as withdrawal_rate_pct,
    count(*) as all_enrolments,
    round(100.0 * avg(is_withdrawn::int), 1) as withdrawal_rate_all_pct_leaky

from banded
group by active_days_band, band_order
order by band_order
