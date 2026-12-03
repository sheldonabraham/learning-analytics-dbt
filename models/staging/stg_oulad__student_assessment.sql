-- Grain: one row per learner per assessment submitted.
-- Key: assessment_id + learner_id.

with source as (

    select * from {{ source('oulad', 'student_assessment') }}

),

renamed as (

    select
        cast(id_assessment as integer) as assessment_id,
        cast(id_student as integer) as learner_id,

        -- Days after the presentation start that the work was submitted.
        cast(date_submitted as integer) as submitted_day,

        -- True when the result was carried over from an earlier presentation.
        is_banked = '1' as is_banked,

        -- 0 to 100. '?' (missing) becomes null.
        cast(nullif(score, '?') as integer) as score

    from source

)

select * from renamed
