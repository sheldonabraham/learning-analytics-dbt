-- Grain: one row per learner per module presentation.
-- Key: learner_id + module_code + presentation_code.

with source as (

    select * from {{ source('oulad', 'student_info') }}

),

renamed as (

    select
        cast(id_student as integer) as learner_id,
        code_module as module_code,
        code_presentation as presentation_code,

        gender,
        region,
        highest_education,

        -- Every band ends in '%' except '10-20', so add it there to make the
        -- values consistent. '?' (missing) becomes null.
        case
            when imd_band = '?' then null
            when imd_band = '10-20' then '10-20%'
            else imd_band
        end as imd_band,

        age_band,
        cast(num_of_prev_attempts as integer) as previous_attempts,
        cast(studied_credits as integer) as studied_credits,
        disability = 'Y' as has_disability,
        final_result

    from source

)

select * from renamed
