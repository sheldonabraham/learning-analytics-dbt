-- Grain: one row per learner per module presentation (enrolment).
-- Key: learner_id + module_presentation_key.
-- Accumulating snapshot: one row per enrolment, with a column for each
-- milestone (registered, first click, first submission, unregistered) and the
-- outcome.
--
-- Early engagement = days 0 to 27 of the presentation (weeks 0 to 3), counted
-- from the presentation start. Learners who unregistered before day 28 could
-- not engage for the whole window, so compare early engagement with outcomes
-- only where is_registered_on_day_28 is true.

with enrolments as (

    select * from {{ ref('stg_oulad__student_info') }}

),

registrations as (

    select * from {{ ref('stg_oulad__student_registration') }}

),

calendar as (

    select * from {{ ref('int_presentation_calendar') }}

),

learner_versions as (

    select * from {{ ref('int_enrolment_learner_version') }}

),

-- One row per enrolment (aggregated before the join, so it cannot fan out).
weekly_summary as (

    select
        learner_id,
        module_code,
        presentation_code,
        sum(clicks) filter (where presentation_week < 0) as clicks_before_start,
        sum(clicks) filter (where presentation_week between 0 and 3) as clicks_first_4_weeks,
        sum(active_days) filter (where presentation_week between 0 and 3) as active_days_first_4_weeks,
        sum(clicks) as total_clicks,
        sum(active_days) as total_active_days
    from {{ ref('int_learner_weekly_engagement') }}
    group by learner_id, module_code, presentation_code

),

-- Day-level facts that weekly rows cannot give: the first click, and distinct
-- materials across the four weeks. One row per enrolment.
activity_summary as (

    select
        learner_id,
        module_code,
        presentation_code,
        min(activity_day) as first_click_day,
        count(distinct learning_material_id) filter (where activity_day between 0 and 27)
            as materials_first_4_weeks
    from {{ ref('stg_oulad__student_vle') }}
    group by learner_id, module_code, presentation_code

),

-- One row per enrolment. Banked results are excluded from the timing
-- measures, because their submitted_day is a placeholder (-1).
submission_summary as (

    select
        submissions.learner_id,
        assessments.module_code,
        assessments.presentation_code,
        count(*) as assessments_submitted,
        count(*) filter (where not submissions.is_banked and submissions.submitted_day <= 27)
            as assessments_submitted_by_day_27,
        min(submissions.submitted_day) filter (where not submissions.is_banked) as first_submission_day,
        avg(submissions.score) as average_score
    from {{ ref('stg_oulad__student_assessment') }} as submissions
    inner join {{ ref('stg_oulad__assessments') }} as assessments
        on submissions.assessment_id = assessments.assessment_id
    group by submissions.learner_id, assessments.module_code, assessments.presentation_code

),

final as (

    select
        {{ dbt_utils.generate_surrogate_key(['enrolments.module_code', 'enrolments.presentation_code']) }}
            as module_presentation_key,
        learner_versions.learner_key,
        enrolments.learner_id,

        -- Cohort date: the start of the presentation. Always filled in, so it
        -- is the time dimension for the enrolments semantic model.
        calendar.presentation_start_date,

        -- Outcome. final_result is treated as the truth for withdrawal, even
        -- where unregistered_day disagrees (tested with severity warn).
        enrolments.final_result,
        enrolments.final_result in ('Pass', 'Distinction') as is_completed,
        enrolments.final_result = 'Withdrawn' as is_withdrawn,

        -- Enrolment attributes.
        enrolments.previous_attempts,
        enrolments.previous_attempts > 0 as is_retake,

        -- Milestones: day offsets and calendar dates.
        registrations.registered_day,
        calendar.presentation_start_date + registrations.registered_day as registered_date,
        activity_summary.first_click_day,
        calendar.presentation_start_date + activity_summary.first_click_day as first_click_date,
        submission_summary.first_submission_day,
        calendar.presentation_start_date + submission_summary.first_submission_day as first_submission_date,
        registrations.unregistered_day,
        calendar.presentation_start_date + registrations.unregistered_day as unregistered_date,

        -- False only if the learner unregistered before day 28, so could not
        -- take part in the whole early window.
        registrations.unregistered_day is null
            or registrations.unregistered_day >= 28 as is_registered_on_day_28,

        -- Early engagement (days 0 to 27). No activity = 0, not null.
        coalesce(weekly_summary.clicks_before_start, 0) as clicks_before_start,
        coalesce(weekly_summary.clicks_first_4_weeks, 0) as clicks_first_4_weeks,
        coalesce(weekly_summary.active_days_first_4_weeks, 0) as active_days_first_4_weeks,
        coalesce(activity_summary.materials_first_4_weeks, 0) as materials_first_4_weeks,
        coalesce(submission_summary.assessments_submitted_by_day_27, 0) as assessments_submitted_by_day_27,

        -- Whole presentation.
        coalesce(weekly_summary.total_clicks, 0) as total_clicks,
        coalesce(weekly_summary.total_active_days, 0) as total_active_days,
        coalesce(submission_summary.assessments_submitted, 0) as assessments_submitted,
        submission_summary.average_score

    from enrolments
    -- Each join below is one row per enrolment (or one row per presentation
    -- for calendar), so none can add rows. Tested by equal_rowcount against
    -- stg_oulad__student_info.
    inner join registrations
        on  enrolments.learner_id = registrations.learner_id
        and enrolments.module_code = registrations.module_code
        and enrolments.presentation_code = registrations.presentation_code
    inner join calendar
        on  enrolments.module_code = calendar.module_code
        and enrolments.presentation_code = calendar.presentation_code
    inner join learner_versions
        on  enrolments.learner_id = learner_versions.learner_id
        and enrolments.module_code = learner_versions.module_code
        and enrolments.presentation_code = learner_versions.presentation_code
    left join weekly_summary
        on  enrolments.learner_id = weekly_summary.learner_id
        and enrolments.module_code = weekly_summary.module_code
        and enrolments.presentation_code = weekly_summary.presentation_code
    left join activity_summary
        on  enrolments.learner_id = activity_summary.learner_id
        and enrolments.module_code = activity_summary.module_code
        and enrolments.presentation_code = activity_summary.presentation_code
    left join submission_summary
        on  enrolments.learner_id = submission_summary.learner_id
        and enrolments.module_code = submission_summary.module_code
        and enrolments.presentation_code = submission_summary.presentation_code

)

select * from final
