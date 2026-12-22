# Business requirements document

**Project:** Student retention and renewal analysis
**Sponsor:** Head of Student Success (illustrative)
**Scope:** Students who joined January 2025 to August 2026, followed to 30 September 2026

## 1. Problem statement

Fewer students buy a second package. There is no subscription to cancel, so students leave silently and the team finds out too late to help.

| Belief | If true, the fix is | Who owns it |
|---|---|---|
| "Tutor changes drive students away" | Reduce changes | Tutor operations |
| "Newer students are less serious" | Change marketing | Growth |
| "Students start too slowly" | Speed up the first lesson | Tutor operations, product |

## 2. Stakeholders

| Stakeholder | Interest | Decision they own |
|---|---|---|
| Head of Student Success | Renewals, team workload | Sponsor, call policy |
| Student success advisors | A clear list and a clear action | None, users |
| Tutor operations | Time to first lesson | Tutor assignment, bonus |
| Product | Booking flow | Booking lessons at purchase |
| Finance | Unused paid lessons | Reminder policy |

## 3. Objectives

| ID | Objective | Done when |
|---|---|---|
| O1 | Measure renewal without bias toward small packages | Window long enough for a 20-lesson package |
| O2 | Find early signals that separate students who stay | Each signal tested against the others |
| O3 | Split the fall into mix and behaviour | Parts add to the total |
| O4 | Build a score that works by day 21 | Tested on a later cohort |
| O5 | Deliver a working call list | One row per student with a first action |

## 4. Business requirements

| ID | Requirement | Priority |
|---|---|---|
| BR1 | Only use what is known by day 21 in the score | Must |
| BR2 | The score can be explained to an advisor in one minute | Must |
| BR3 | No more than 30 calls a week | Must |
| BR4 | A way to prove that calls work | Must |
| BR5 | Show unfinished cohorts honestly | Must |

## 5. Functional and analytical requirements

| ID | Requirement | Delivered in |
|---|---|---|
| FR1 | Read two date formats correctly | `sql/02_cleaning.sql` |
| FR2 | Rebuild the call list with one command | `q15`, `run_all.sh` |
| FR3 | Record the outcome of each call | Excel, Call List sheet |
| FR4 | Filter by cohort, subject, package and start type | HTML dashboard |
| AR1 | Treat active students as unfinished, not as retained | `q03` |
| AR2 | Compare students at the same stage | `q09b` |
| AR3 | Test the score on students it has not seen | `q13` |

## 6. KPI definitions

| KPI | Definition |
|---|---|
| First renewal | Second purchase within 180 days of the first |
| Active in a month | At least one completed lesson in that 30-day month |
| Stopped | No completed lesson in the last 30 days of the data |
| Days to first lesson | First purchase to first completed lesson |
| Quick start | 3 or more completed lessons within 21 days |
| Risk score | No lesson by day 21: 3 points. One or two: 2 points. Waited for a tutor: 1. Ticket open over 48 hours: 1 |
| Lessons left | Lessons bought minus lessons used. A student no-show uses a lesson |

## 7. Acceptance

All validation checks pass, SQL and pandas agree, the score separates renewers in the 2026 test, and the call list opens in Excel with a working outcome column.

## 8. Out of scope

Lead conversion, tutor hiring, refunds and marketing spend.
