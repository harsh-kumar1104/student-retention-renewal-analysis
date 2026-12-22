-- 05_retention.sql
-- Business question: are newer students staying as long as earlier ones?

-- name: q01_first_renewal_by_cohort
SELECT cohort_quarter, count(*) AS students, round(100.0 * avg(renewed::int), 1) AS renewed_pct, round((percentile_cont(0.5) WITHIN GROUP (ORDER BY days_to_first_lesson))::numeric, 1) AS median_days_to_first_lesson,
       round(100.0 * avg((completed_21d >= 3)::int), 1) AS three_lessons_by_day_21_pct, round(100.0 * avg((start_delay_reason = 'Waiting for tutor')::int) FILTER (WHERE start_delay_reason <> 'Not recorded'), 1) AS waited_for_tutor_pct
FROM mart.students WHERE renewal_known GROUP BY 1 ORDER BY 1;

-- name: q02_monthly_retention_triangle
-- Share of each cohort with at least one completed lesson in each 30-day month after joining. Months that are not finished are left out.
WITH a AS (SELECT DISTINCT s.student_id, s.cohort_month, floor(extract(epoch FROM l.start_at - s.first_purchase_at) / 2592000)::int AS month_no FROM mart.students s JOIN core.lessons l USING (student_id) WHERE l.status = 'Completed'),
size AS (SELECT cohort_month, count(*) AS n, max(joined_date) AS last_joined FROM mart.students GROUP BY 1)
SELECT to_char(z.cohort_month, 'YYYY-MM') AS cohort, z.n AS students, m AS month_no, count(a.student_id) AS active, round(100.0 * count(a.student_id) / z.n, 1) AS active_pct
FROM size z CROSS JOIN generate_series(0, 11) m LEFT JOIN a ON a.cohort_month = z.cohort_month AND a.month_no = m WHERE z.last_joined + (m + 1) * 30 <= date '2026-09-30' GROUP BY 1, 2, 3, z.n ORDER BY 1, 3;

-- name: q03_survival_by_lessons
-- Kaplan-Meier estimate written in SQL: the share of students still learning after each completed lesson.
-- Students still active at the cut-off are censored, so recent cohorts are treated fairly. Same season in both years: joined January to March.
WITH f AS (SELECT CASE WHEN joined_date < '2025-04-01' THEN 'q1_2025' ELSE 'q1_2026' END AS grp, greatest(lessons_completed, 0) AS x, stopped FROM mart.students WHERE joined_date < '2025-04-01' OR joined_date BETWEEN '2026-01-01' AND '2026-03-31'),
t AS (SELECT grp, x, count(*) AS leaving, count(*) FILTER (WHERE stopped) AS events FROM f GROUP BY 1, 2),
r AS (SELECT *, sum(leaving) OVER (PARTITION BY grp ORDER BY x DESC) AS at_risk FROM t),
s AS (SELECT grp, x, at_risk, exp(sum(ln(1 - least(events / at_risk, 0.999999))) OVER (PARTITION BY grp ORDER BY x)) AS surv FROM r)
SELECT n AS lessons_completed, max(surv) FILTER (WHERE grp = 'q1_2025')::numeric(5, 3) AS joined_q1_2025, max(surv) FILTER (WHERE grp = 'q1_2026')::numeric(5, 3) AS joined_q1_2026
FROM generate_series(0, 30) n JOIN LATERAL (SELECT DISTINCT ON (grp) grp, surv FROM s WHERE s.x <= n ORDER BY grp, s.x DESC) z ON true GROUP BY 1 ORDER BY 1;

-- name: q04_segments
SELECT 'Subject group' AS dimension, subject_group AS segment, count(*) AS students, round(100.0 * avg(renewed::int), 1) AS renewed_pct, round(avg(revenue_usd), 0) AS revenue_per_student FROM mart.students WHERE renewal_known GROUP BY 2
UNION ALL SELECT 'Learning goal', learning_goal, count(*), round(100.0 * avg(renewed::int), 1), round(avg(revenue_usd), 0) FROM mart.students WHERE renewal_known GROUP BY 2
UNION ALL SELECT 'First package', first_package_lessons || ' lessons', count(*), round(100.0 * avg(renewed::int), 1), round(avg(revenue_usd), 0) FROM mart.students WHERE renewal_known GROUP BY 2 ORDER BY 1, 4 DESC;

-- name: q05_stopped_with_lessons_left
-- Silent churn: students who stopped while they still had paid lessons.
SELECT count(*) AS stopped_students, count(*) FILTER (WHERE lessons_left > 0) AS stopped_with_lessons_left, round(100.0 * avg((lessons_left > 0)::int), 1) AS share_pct, round(avg(lessons_left) FILTER (WHERE lessons_left > 0), 1) AS avg_lessons_left,
       round(sum(lessons_left * revenue_usd / lessons_bought)) AS unused_value_usd, count(*) FILTER (WHERE lessons_left > 0 AND purchases = 1) AS never_renewed FROM mart.students WHERE stopped;
