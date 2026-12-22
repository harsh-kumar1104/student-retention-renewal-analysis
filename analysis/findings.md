# Findings

Every figure comes from a named query. The matching file is in [`query_results`](query_results).

## 1. First renewal is falling

| Joined | Students | Renewed | Days to first lesson (median) | 3 lessons by day 21 | Waited for a tutor |
|---|---:|---:|---:|---:|---:|
| Q1 2025 | 967 | 60.8% | 3.7 | 73.5% | 26.6% |
| Q2 2025 | 882 | 60.0% | 3.9 | 75.3% | 32.2% |
| Q3 2025 | 1,046 | 55.4% | 4.3 | 71.9% | 44.8% |
| Q4 2025 | 1,086 | 57.6% | 5.0 | 67.1% | 47.1% |
| Q1 2026 | 1,257 | 55.1% | 5.4 | 63.4% | 57.2% |

Source: `q01`. Q1 to Q1 is a like-for-like season. The change is -5.7 points, 95% interval -9.8 to -1.5 (`py01`).

## 2. Students take fewer lessons before stopping

| After | Joined Q1 2025 | Joined Q1 2026 |
|---|---:|---:|
| 4 lessons | 84.3% | 82.8% |
| 8 lessons | 68.5% | 63.2% |
| 12 lessons | 57.8% | 49.7% |
| 20 lessons | 40.2% | 33.9% |

Source: `q03`. The big steps down come at 4, 8 and 12 lessons, when a package runs out.

## 3. The cause of the wait matters

| First lesson | Renewed, waited for a tutor | Renewed, family chose the date |
|---|---:|---:|
| Within 3 days | 60.6% | 62.8% |
| 4 to 7 days | 57.6% | 64.2% |
| 8 to 14 days | 46.4% | 58.6% |
| Over 14 days | 35.4% | 53.6% |

Source: `q06`.

## 4. Three early lessons

| Lessons completed by day 21 | Renewed |
|---|---:|
| 0 | 28.9% |
| 1 | 33.2% |
| 2 | 46.0% |
| 3 | 60.9% |
| 4 | 65.0% |
| 5 | 69.5% |

Source: `q07`. The gap between three or more and fewer is 20 to 26 points in every subject group (`q08`).

## 5. Unused lessons

Of 5,294 students who stopped, 1,746 (33.0%) still had paid lessons, 6.4 on average. The unused value is about $320,000 (`q05`).

## 6. Support tickets

Tickets open for more than 48 hours go with a renewal rate of 65.0%, against 67.6% to 70.1% for faster ones (`q10`). With other factors held constant the effect is small and not certain (odds ratio 0.76, interval 0.57 to 1.03, `py02`). It gets one point in the score, no more.

## 7. The day-21 score

| Score | Did not renew, 2025 | Did not renew, 2026 |
|---|---:|---:|
| 0 | 32.8% | 34.1% |
| 1 | 39.8% | 38.4% |
| 2 | 51.6% | 53.2% |
| 3 | 61.9% | 63.3% |
| 4 or more | 75.4% | 51.7% (29 students) |

Source: `q13`. A cut-off of 3 creates about 25 calls a week, and 62.3% of those students would not have renewed. It catches 35.1% of all non-renewers (`q14`).
