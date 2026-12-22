-- 04_quality_checks.sql

-- name: dq01_defect_summary
SELECT * FROM (VALUES
 (1, 'students', 'Exact duplicate rows', (SELECT count(*) - count(DISTINCT s.*) FROM raw.students s), 'Keep one row'),
 (2, 'students', 'Joined date in DD/MM/YYYY', (SELECT count(DISTINCT student_id) FROM raw.students WHERE joined_date LIKE '%/%'), 'Parse as day first'),
 (3, 'students', 'Missing learning goal', (SELECT count(DISTINCT student_id) FROM raw.students WHERE learning_goal IS NULL), 'Label "Not recorded"'),
 (4, 'students', 'Missing start-delay reason', (SELECT count(DISTINCT student_id) FROM raw.students WHERE start_delay_reason IS NULL), 'Label "Not recorded"'),
 (5, 'purchases', 'Exact duplicate rows', (SELECT count(*) - count(DISTINCT p.*) FROM raw.purchases p), 'Keep one row'),
 (6, 'purchases', 'Amount stored as text with a currency sign', (SELECT count(DISTINCT purchase_id) FROM raw.purchases WHERE amount_usd LIKE '$%'), 'Strip symbols, cast to number'),
 (7, 'lessons', 'Exact duplicate rows', (SELECT count(*) - count(DISTINCT l.*) FROM raw.lessons l), 'Keep one row'),
 (8, 'lessons', 'Staff demo accounts', (SELECT count(*) FROM raw.lessons WHERE student_id LIKE 'DEMO%'), 'Exclude'),
 (9, 'tickets', 'Exact duplicate rows', (SELECT count(*) - count(DISTINCT t.*) FROM raw.tickets t), 'Keep one row'),
 (10, 'tickets', 'Closed before it was opened', (SELECT count(DISTINCT ticket_id) FROM raw.tickets WHERE resolved_at_utc::timestamp < opened_at_utc::timestamp), 'Blank the close time, leave out of speed figures')
) v(n, table_name, defect, affected, treatment) ORDER BY n;

-- name: qa01_validation_checks
WITH c(n, check_name, expected, actual) AS (VALUES
 (1, 'Unique raw students = students in mart', (SELECT count(DISTINCT student_id) FROM raw.students), (SELECT count(*) FROM mart.students)),
 (2, 'Unique raw purchases = purchases in mart', (SELECT count(DISTINCT purchase_id) FROM raw.purchases), (SELECT sum(purchases)::bigint FROM mart.students)),
 (3, 'Unique raw lessons without demo = clean lessons', (SELECT count(DISTINCT lesson_id) FROM raw.lessons WHERE student_id NOT LIKE 'DEMO%'), (SELECT count(*) FROM core.lessons)),
 (4, 'Revenue in mart = revenue in purchases (cents)', (SELECT (sum(amount_usd) * 100)::bigint FROM core.purchases), (SELECT (sum(revenue_usd) * 100)::bigint FROM mart.students)),
 (5, 'Amounts that differ from lessons x price x (1 - discount) by over 1 cent', 0, (SELECT count(*) FROM core.purchases WHERE abs(amount_usd - lessons * price_per_lesson_usd * (1 - discount)) > 0.011)),
 (6, 'Join date differs from first purchase date', 0, (SELECT count(*) FROM mart.students WHERE joined_date <> first_purchase_at::date)),
 (7, 'Students who used more lessons than they bought', 0, (SELECT count(*) FROM mart.students WHERE lessons_left < 0)),
 (8, 'Lessons before the first purchase', 0, (SELECT count(*) FROM core.lessons l JOIN mart.students s USING (student_id) WHERE l.start_at < date_trunc('hour', s.first_purchase_at))),
 (9, 'Purchase numbers with a gap', 0, (SELECT count(*) FROM (SELECT student_id FROM core.purchases GROUP BY 1 HAVING max(purchase_no) <> count(*)) x)),
 (10, 'Unmapped lesson statuses', 0, (SELECT count(*) FROM core.lessons WHERE status NOT IN ('Completed', 'Student No Show', 'Tutor No Show', 'Cancelled by Student', 'Cancelled by Tutor'))),
 (11, 'Lessons after the data cut-off', 0, (SELECT count(*) FROM core.lessons WHERE start_at >= '2026-10-01+00')),
 (12, 'Renewed students with one purchase', 0, (SELECT count(*) FROM mart.students WHERE renewed AND purchases < 2)),
 (13, 'Students counted in the cohort table', (SELECT count(*) FROM mart.students), (SELECT sum(n)::bigint FROM (SELECT cohort_month, count(*) AS n FROM mart.students GROUP BY 1) x)),
 (14, 'Tickets with a negative resolution time', 0, (SELECT count(*) FROM core.tickets WHERE resolved_at < opened_at)))
SELECT n, check_name, expected, actual, CASE WHEN expected = actual THEN 'PASS' ELSE 'FAIL' END AS result FROM c ORDER BY n;
