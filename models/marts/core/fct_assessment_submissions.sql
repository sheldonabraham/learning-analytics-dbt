-- Grain: one row per learner per assessment submitted.
-- Key: learner_id + assessment_key.
--
-- learner_key (to the SCD2 dim_learner) is added in step 5; until then the
-- fact carries learner_id.

with submissions as (

    select * from {{ ref('stg_oulad__student_assessment') }}

),

assessments as (

    select * from {{ ref('dim_assessment') }}

),

calendar as (

    select * from {{ ref('int_presentation_calendar') }}

),

final as (

    select
        assessments.assessment_key,
        {{ dbt_utils.generate_surrogate_key(['assessments.module_code', 'assessments.presentation_code']) }}
            as module_presentation_key,
        submissions.learner_id,

        -- As in the source. For banked results this is always -1, a
        -- placeholder rather than a real day.
        submissions.submitted_day,
        case
            when not submissions.is_banked
                then calendar.presentation_start_date + submissions.submitted_day
        end as submitted_date,

        submissions.is_banked,
        submissions.score,

        -- Points this submission adds to its presentation: score x weight.
        -- Null when score is null.
        submissions.score * assessments.weight_pct / 100.0 as weighted_score,

        -- Positive = late, 0 = on the due day, negative = early. Null for
        -- banked results, whose submitted_day is a placeholder.
        case
            when not submissions.is_banked
                then submissions.submitted_day - assessments.due_day
        end as days_late,

        -- On time = submitted on or before the due day. Null for banked results.
        case
            when not submissions.is_banked
                then submissions.submitted_day <= assessments.due_day
        end as is_on_time,

        assessments.is_due_day_imputed

    from submissions
    -- Many submissions to one assessment (assessment_id is unique in
    -- dim_assessment), so this join cannot add rows.
    inner join assessments
        on submissions.assessment_id = assessments.assessment_id
    -- Many submissions to one presentation (calendar is unique per
    -- presentation), so this join cannot add rows either. Both are tested by
    -- equal_rowcount against stg_oulad__student_assessment.
    inner join calendar
        on  assessments.module_code = calendar.module_code
        and assessments.presentation_code = calendar.presentation_code

)

select * from final
