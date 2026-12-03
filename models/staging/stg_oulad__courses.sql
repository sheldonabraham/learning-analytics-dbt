-- Grain: one row per module presentation.
-- Key: module_code + presentation_code.

with source as (

    select * from {{ source('oulad', 'courses') }}

),

renamed as (

    select
        code_module as module_code,
        code_presentation as presentation_code,

        -- code_presentation is the year plus a letter for the start month:
        -- B = February, J = October (for example 2013J starts October 2013).
        cast(left(code_presentation, 4) as integer) as presentation_year,
        case right(code_presentation, 1)
            when 'B' then 2
            when 'J' then 10
        end as presentation_start_month,

        cast(module_presentation_length as integer) as presentation_length_days

    from source

)

select * from renamed
