-- 03_mart.sql
-- One row per student. The early signals use only what was known 21 days after the first purchase, so they can be used to act.
-- Data runs to 30 September 2026. Renewal is measured 180 days after joining, so only students who joined by 31 March 2026 are judged.
-- A shorter window would punish 20-lesson packages, which take about four months to use up.
SET timezone = 'UTC';
DROP SCHEMA IF EXISTS mart CASCADE; CREATE SCHEMA mart;
CREATE TABLE mart.students AS
WITH p AS (
    SELECT student_id, min(purchased_at) AS first_purchase_at, count(*) AS purchases, sum(lessons) AS lessons_bought, sum(amount_usd) AS revenue_usd,
           max(purchased_at) FILTER (WHERE purchase_no = 2) AS second_purchase_at, sum(amount_usd) FILTER (WHERE purchase_no = 1) AS first_package_usd, max(lessons) FILTER (WHERE purchase_no = 1) AS first_package_lessons FROM core.purchases GROUP BY 1),
l AS (
    SELECT l.student_id, min(start_at) FILTER (WHERE status = 'Completed') AS first_lesson_at, max(start_at) FILTER (WHERE status = 'Completed') AS last_lesson_at, count(*) FILTER (WHERE status IN ('Completed', 'Student No Show')) AS lessons_used,
           count(*) FILTER (WHERE status = 'Completed') AS lessons_completed, count(*) FILTER (WHERE status = 'Completed' AND start_at < p.first_purchase_at + interval '21 days') AS completed_21d,
           count(*) FILTER (WHERE status <> 'Completed' AND start_at < p.first_purchase_at + interval '21 days') AS missed_21d FROM core.lessons l JOIN p USING (student_id) GROUP BY 1),
k AS (SELECT t.student_id, count(*) AS tickets, count(*) FILTER (WHERE opened_at < p.first_purchase_at + interval '19 days' AND coalesce(resolved_at, 'infinity') > opened_at + interval '48 hours' AND NOT coalesce(time_slip, false)) AS slow_tickets_21d FROM core.tickets t JOIN p USING (student_id) GROUP BY 1)
SELECT s.*, d.subject_group, date_trunc('month', s.joined_date)::date AS cohort_month, extract(year FROM s.joined_date) || '-Q' || extract(quarter FROM s.joined_date) AS cohort_quarter,
       CASE WHEN s.joined_date < '2026-01-01' THEN '2025' ELSE '2026' END AS cohort_year, p.first_purchase_at, p.purchases, p.lessons_bought, p.revenue_usd, p.first_package_usd, p.first_package_lessons,
       l.first_lesson_at, l.last_lesson_at, coalesce(l.lessons_used, 0) AS lessons_used, coalesce(l.lessons_completed, 0) AS lessons_completed, p.lessons_bought - coalesce(l.lessons_used, 0) AS lessons_left,
       round(extract(epoch FROM l.first_lesson_at - p.first_purchase_at) / 86400.0, 1) AS days_to_first_lesson, coalesce(l.completed_21d, 0) AS completed_21d, coalesce(l.missed_21d, 0) AS missed_21d,
       coalesce(k.tickets, 0) AS tickets, coalesce(k.slow_tickets_21d, 0) AS slow_tickets_21d, c.reason AS tutor_change_reason, round(extract(epoch FROM c.new_tutor_lesson_at - c.changed_at) / 86400.0, 1) AS days_to_new_tutor,
       coalesce(c.changed_at < p.first_purchase_at + interval '21 days', false) AS changed_tutor_21d,
       s.joined_date <= date '2026-03-31' AS renewal_known, coalesce(p.second_purchase_at <= p.first_purchase_at + interval '180 days', false) AS renewed,
       s.joined_date <= date '2026-09-09' AS day21_known,
       coalesce(l.last_lesson_at, p.first_purchase_at) < timestamptz '2026-08-31 00:00+00' AS stopped,
       greatest(1, ceil(extract(epoch FROM coalesce(l.last_lesson_at, p.first_purchase_at) - p.first_purchase_at) / 86400.0))::int AS active_days
FROM core.students s JOIN core.dim_subject d USING (subject) JOIN p USING (student_id) LEFT JOIN l USING (student_id) LEFT JOIN k USING (student_id) LEFT JOIN core.tutor_changes c USING (student_id);
ALTER TABLE mart.students ADD PRIMARY KEY (student_id);
-- Warning score at day 21. Points were set from the 2025 cohorts (q12) and then tested on 2026 cohorts (q13).
-- Missed lessons and early tutor changes were tested as signals and dropped: they do not point to lower renewal (q12).
ALTER TABLE mart.students ADD COLUMN risk_score int;
UPDATE mart.students SET risk_score = CASE WHEN completed_21d = 0 THEN 3 WHEN completed_21d <= 2 THEN 2 ELSE 0 END + (start_delay_reason = 'Waiting for tutor')::int + (slow_tickets_21d > 0)::int;
ALTER TABLE mart.students ADD COLUMN delay_band text;
UPDATE mart.students SET delay_band = CASE WHEN days_to_first_lesson IS NULL THEN '5 No lesson yet' WHEN days_to_first_lesson <= 3 THEN '1 Within 3 days' WHEN days_to_first_lesson <= 7 THEN '2 4-7 days' WHEN days_to_first_lesson <= 14 THEN '3 8-14 days' ELSE '4 Over 14 days' END;
ANALYZE;
