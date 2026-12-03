-- Grain: one row per learning material in the VLE.
-- Key: learning_material_id.

with source as (

    select * from {{ source('oulad', 'vle') }}

),

renamed as (

    select
        cast(id_site as integer) as learning_material_id,
        code_module as module_code,
        code_presentation as presentation_code,
        activity_type,

        -- Weeks the material was planned for. Null ('?') for most materials.
        cast(nullif(week_from, '?') as integer) as week_from,
        cast(nullif(week_to, '?') as integer) as week_to

    from source

)

select * from renamed
