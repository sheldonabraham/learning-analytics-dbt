-- Grain: one row per module presentation.
-- Key: module_code + presentation_code.
--
-- The one place where a presentation gets a real calendar start date. The
-- source only gives day offsets from the start, and the start month comes
-- from presentation_code (B = February, J = October). The day of the month is
-- not published, so the 1st is assumed. Every date in the marts is built from
-- presentation_start_date plus a day offset, so changing that assumption here
-- changes it everywhere.

with courses as (

    select * from {{ ref('stg_oulad__courses') }}

),

calendar as (

    select
        module_code,
        presentation_code,
        presentation_year,
        presentation_start_month,
        presentation_length_days,

        make_date(presentation_year, presentation_start_month, 1) as presentation_start_date,

        -- Day offset presentation_length_days, i.e. the last day of the presentation.
        make_date(presentation_year, presentation_start_month, 1)
            + presentation_length_days as presentation_end_date

    from courses

)

select * from calendar
