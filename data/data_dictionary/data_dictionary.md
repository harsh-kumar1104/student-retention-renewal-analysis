# Data dictionary

All tables are synthetic. The lessons file is gzip-compressed CSV; its first 200 rows are in [`data/raw/samples`](../raw/samples).

## Relationships

```mermaid
erDiagram
    STUDENTS ||--|{ PURCHASES : "buys"
    PURCHASES ||--o{ LESSONS : "is used in"
    STUDENTS ||--o{ SUPPORT_TICKETS : "opens"
    STUDENTS ||--o| TUTOR_CHANGES : "has"
    STUDENTS { text student_id PK }
    PURCHASES { text purchase_id PK
                text student_id FK
                int purchase_no }
    LESSONS { text lesson_id PK
              text student_id FK
              int purchase_no FK }
    SUPPORT_TICKETS { text ticket_id PK
                      text student_id FK }
    TUTOR_CHANGES { text student_id PK }
```

## Raw tables

### `students_raw.csv` (7,254 rows)

| Column | Meaning | Known issues |
|---|---|---|
| `student_id` | Student ID | Exact duplicates |
| `joined_date` | Date of the first purchase | DD/MM/YYYY before May 2025, ISO after |
| `country`, `subject` | Country and subject | Spelling variants |
| `learner_type` | K-12, College or Adult | None |
| `learning_goal` | Exam, School support or Skill | 493 blank |
| `start_delay_reason` | Waiting for tutor, or Family chose the date | 404 blank |

### `purchases_raw.csv` (16,902 rows)

| Column | Meaning | Known issues |
|---|---|---|
| `purchase_id` | Purchase ID | Exact duplicates |
| `student_id`, `purchase_no` | Student, and 1 for the first package | None |
| `purchased_at_utc` | Time of purchase | None |
| `lessons`, `price_per_lesson_usd`, `discount` | Package | None |
| `amount_usd` | Amount paid | Dollar signs and commas in some rows |

### `lessons_raw.csv.gz` (163,610 rows)

| Column | Meaning | Known issues |
|---|---|---|
| `lesson_id` | Lesson ID | Exact duplicates |
| `student_id` | Student | `DEMO` accounts are staff |
| `tutor_id`, `purchase_no` | Tutor and package used | None |
| `start_utc` | Start time | None |
| `status` | Completed, Student No Show, Tutor No Show, Cancelled by Student, Cancelled by Tutor | Spelling variants |

### `support_tickets_raw.csv` (11,022 rows)

`ticket_id`, `student_id`, `opened_at_utc`, `category`, `resolved_at_utc`. Some tickets have a close time before the open time.

### `tutor_changes_raw.csv` (1,733 rows)

`student_id`, `old_tutor_id`, `new_tutor_id`, `changed_at_utc`, `reason`, `first_lesson_with_new_tutor_utc`. The last column is blank when no lesson has taken place yet.

## Processed table

`students.csv.gz` has one row per student (7,183).

| Column | Meaning |
|---|---|
| `renewal_known` | 1 when the student has 180 days of history |
| `renewed` | 1 when a second purchase came within 180 days |
| `stopped` | 1 when there was no completed lesson after 30 August 2026 |
| `completed_21d`, `missed_21d` | Lessons in the first 21 days |
| `slow_tickets_21d` | Early tickets open for more than 48 hours |
| `risk_score` | Day-21 score, 0 to 5 |
| `lessons_left` | Lessons bought minus lessons used |
| `active_days` | Days from the first purchase to the last completed lesson |

## Planted defects

[`injected_defects.csv`](injected_defects.csv) lists what the generator added. The audit query `dq01` finds the defects without reading that file.
