-- Grain: one row per learner per module presentation.
-- Key: learner_id + module_code + presentation_code.

with source as (

    select * from {{ source('oulad', 'student_registration') }}

),

renamed as (

    select
        cast(id_student as integer) as learner_id,
        code_module as module_code,
        code_presentation as presentation_code,

        -- Days relative to the presentation start (negative = before it).
        -- '?' (missing) becomes null.
        cast(nullif(date_registration, '?') as integer) as registered_day,

        -- Null means the learner never unregistered.
        cast(nullif(date_unregistration, '?') as integer) as unregistered_day

    from source

)

select * from renamed
