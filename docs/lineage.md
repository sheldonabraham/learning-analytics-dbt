# Lineage

Generated from `target/manifest.json` by `scripts/make_lineage_mermaid.py`; do not edit by hand. 7 sources, 19 models, 36 dependencies. For the interactive version, run `dbt docs generate` then `dbt docs serve`.

```mermaid
flowchart LR
  subgraph sources["OULAD sources (CSV)"]
    n21[("assessments")]
    n22[("courses")]
    n23[("student_assessment")]
    n24[("student_info")]
    n25[("student_registration")]
    n26[("student_vle")]
    n27[("vle")]
  end
  subgraph staging["Staging (views)"]
    n12["stg_oulad__assessments"]
    n13["stg_oulad__courses"]
    n14["stg_oulad__student_assessment"]
    n15["stg_oulad__student_info"]
    n16["stg_oulad__student_registration"]
    n17["stg_oulad__student_vle"]
    n18["stg_oulad__vle"]
  end
  subgraph intermediate["Intermediate (views)"]
    n8["int_enrolment_learner_version"]
    n9["int_learner_versions"]
    n10["int_learner_weekly_engagement"]
    n11["int_presentation_calendar"]
  end
  subgraph marts["Marts (tables)"]
    n0["dim_assessment"]
    n1["dim_date"]
    n2["dim_learner"]
    n3["dim_learning_material"]
    n4["dim_module_presentation"]
    n5["fct_assessment_submissions"]
    n6["fct_daily_learning_activity"]
    n7["fct_enrolments"]
  end
  subgraph other["Seed and snapshot (demo)"]
    n19["learner_profile"]
    n20["snp_learner_profile"]
  end
  n0 --> n5
  n10 --> n7
  n11 --> n0
  n11 --> n4
  n11 --> n5
  n11 --> n6
  n11 --> n7
  n11 --> n8
  n11 --> n9
  n12 --> n0
  n12 --> n4
  n12 --> n7
  n13 --> n11
  n14 --> n5
  n14 --> n7
  n15 --> n7
  n15 --> n8
  n15 --> n9
  n16 --> n7
  n17 --> n10
  n17 --> n6
  n17 --> n7
  n18 --> n3
  n19 --> n20
  n21 --> n12
  n22 --> n13
  n23 --> n14
  n24 --> n15
  n25 --> n16
  n26 --> n17
  n27 --> n18
  n8 --> n5
  n8 --> n6
  n8 --> n7
  n9 --> n2
  n9 --> n8
```
