# Query index

Run the files in number order. `python/02_run_sql.py` does this and saves each named query to `analysis/query_results/`.

| File | Purpose |
|---|---|
| `01_schema_and_load.sql` | Loads the exports as plain text |
| `02_cleaning.sql` | Typed tables with primary and foreign keys |
| `03_mart.sql` | One row per student: early signals, renewal, tenure and the day-21 score |
| `04_quality_checks.sql` | `dq01` defects, `qa01` 14 pass or fail checks |

| Query | Business question |
|---|---|
| `q01_first_renewal_by_cohort` | Are newer students renewing less? |
| `q02_monthly_retention_triangle` | How many of each cohort are still active each month? |
| `q03_survival_by_lessons` | How many lessons do students take before they stop? |
| `q04_segments` | Which subjects, goals and packages renew best? |
| `q05_stopped_with_lessons_left` | How much paid learning is left unused? |
| `q06_wait_for_first_lesson` | Does a late start hurt, and does the cause matter? |
| `q07_lessons_in_first_21_days` | How many early lessons are enough? |
| `q08_activation_within_segments` | Does the early-lesson gap hold in every subject? |
| `q09a_tutor_change_naive` | A trap, kept to show why the simple comparison is wrong |
| `q09b_tutor_change_fair` | Do tutor changes matter when students are compared at the same stage? |
| `q10_ticket_speed` | Do slow support tickets go with lower renewal? |
| `q11_what_drove_the_drop` | More slow starts, or changed behaviour? |
| `q12_signal_strength_2025` | Which early signals deserve points? |
| `q13_score_test` | Does the score work on students it has not seen? |
| `q14_threshold_choice` | How many calls a week does each cut-off create? |
| `q15_call_list` | Who should the team call on 1 October 2026? |
| `q16_impact_baseline` | Inputs for the Excel model |
