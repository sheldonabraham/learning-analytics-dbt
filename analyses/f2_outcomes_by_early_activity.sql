-- F2. Does early activity predict passing and failing too?
-- Share of each final result by active days in days 0 to 27, for
-- enrolments still registered on day 28. Rows add up to 100.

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
        final_result

    from {{ ref('fct_enrolments') }}
    where is_registered_on_day_28

)

select
    active_days_band,
    count(*) as enrolments,
    round(100.0 * avg((final_result = 'Distinction')::int), 1) as distinction_pct,
    round(100.0 * avg((final_result = 'Pass')::int), 1) as pass_pct,
    round(100.0 * avg((final_result = 'Fail')::int), 1) as fail_pct,
    round(100.0 * avg((final_result = 'Withdrawn')::int), 1) as withdrawn_pct

from banded
group by active_days_band, band_order
order by band_order
