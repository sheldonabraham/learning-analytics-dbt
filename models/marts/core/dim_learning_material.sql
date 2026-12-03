-- Grain: one row per learning material in the VLE, including the 96 that were
-- never clicked.
-- Surrogate key: learning_material_key. Natural key: learning_material_id.

with materials as (

    select * from {{ ref('stg_oulad__vle') }}

),

final as (

    select
        {{ dbt_utils.generate_surrogate_key(['learning_material_id']) }} as learning_material_key,
        learning_material_id,
        module_code,
        presentation_code,
        activity_type,
        week_from,
        week_to,
        week_from is not null as has_planned_weeks

    from materials

)

select * from final
