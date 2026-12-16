-- Grain: one row per learner per module presentation (enrolment).
-- Key: learner_id + module_code + presentation_code.
--
-- Gives each enrolment the dim_learner version (learner_key) that was valid
-- on its presentation's start date. All facts take learner_key from here, so
-- the lookup rule lives in one place. The start date is used, not each
-- event's own date, because attributes are recorded per enrolment, and
-- 32,312 registrations happen before the presentation starts, which would
-- fall before the learner's first valid_from.

with enrolments as (

    select
        info.learner_id,
        info.module_code,
        info.presentation_code,
        calendar.presentation_start_date
    from {{ ref('stg_oulad__student_info') }} as info
    inner join {{ ref('int_presentation_calendar') }} as calendar
        on  info.module_code = calendar.module_code
        and info.presentation_code = calendar.presentation_code

),

final as (

    select
        enrolments.learner_id,
        enrolments.module_code,
        enrolments.presentation_code,
        enrolments.presentation_start_date,
        versions.learner_key
    from enrolments
    -- Range join: could fan out if two versions of a learner overlapped.
    -- Guarded by assert_dim_learner_no_overlapping_versions and by
    -- equal_rowcount against stg_oulad__student_info.
    inner join {{ ref('int_learner_versions') }} as versions
        on  enrolments.learner_id = versions.learner_id
        and enrolments.presentation_start_date >= versions.valid_from
        and enrolments.presentation_start_date < versions.valid_to

)

select * from final
