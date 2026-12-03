-- Grain: one row per calendar day, 2012-01-01 to 2015-12-31.
-- Key: date_day (the date itself).
--
-- The range covers every event date in the data (earliest 2012-03-28, latest
-- 2015-09-15) in whole years. The singular test
-- assert_dim_date_covers_all_event_dates fails if new data falls outside it.

with days as (

    -- date_spine excludes end_date, so this stops at 2015-12-31.
    {{ dbt_utils.date_spine(
        datepart = "day",
        start_date = "cast('2012-01-01' as date)",
        end_date = "cast('2016-01-01' as date)"
    ) }}

),

final as (

    select
        cast(date_day as date) as date_day,
        extract(year from date_day) as calendar_year,
        extract(quarter from date_day) as calendar_quarter,
        extract(month from date_day) as calendar_month,
        monthname(date_day) as month_name,
        extract(week from date_day) as iso_week,
        extract(isodow from date_day) as iso_day_of_week,
        dayname(date_day) as day_name,
        extract(isodow from date_day) in (6, 7) as is_weekend

    from days

)

select * from final
