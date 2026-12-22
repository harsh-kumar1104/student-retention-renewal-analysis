-- 06_drivers.sql
-- Business question: what happens early that separates students who renew from those who stop?

-- name: q06_wait_for_first_lesson
SELECT delay_band, count(*) AS students, round(100.0 * count(*) / sum(count(*)) OVER (), 1) AS share_pct, round(100.0 * avg(renewed::int), 1) AS renewed_pct,
       round(100.0 * avg(renewed::int) FILTER (WHERE start_delay_reason = 'Waiting for tutor'), 1) AS renewed_waited_for_tutor_pct, round(100.0 * avg(renewed::int) FILTER (WHERE start_delay_reason = 'Family chose the date'), 1) AS renewed_family_chose_pct
FROM mart.students WHERE renewal_known GROUP BY 1 ORDER BY 1;

-- name: q07_lessons_in_first_21_days
SELECT least(completed_21d, 6) AS lessons_completed_by_day_21, count(*) AS students, round(100.0 * avg(renewed::int), 1) AS renewed_pct, round(avg(revenue_usd), 0) AS revenue_per_student,
       round(100.0 * avg(renewed::int) - lag(100.0 * avg(renewed::int)) OVER (ORDER BY least(completed_21d, 6)), 1) AS gain_vs_one_fewer_pp FROM mart.students WHERE renewal_known GROUP BY 1 ORDER BY 1;

-- name: q08_activation_within_segments
-- The same comparison inside each subject group and goal, so the gap is not just subject mix.
SELECT subject_group, count(*) AS students, round(100.0 * avg(renewed::int) FILTER (WHERE completed_21d >= 3), 1) AS renewed_with_3_lessons_pct, round(100.0 * avg(renewed::int) FILTER (WHERE completed_21d < 3), 1) AS renewed_with_fewer_pct,
       round(100.0 * (avg(renewed::int) FILTER (WHERE completed_21d >= 3) - avg(renewed::int) FILTER (WHERE completed_21d < 3)), 1) AS gap_pp FROM mart.students WHERE renewal_known GROUP BY 1 ORDER BY gap_pp DESC;

-- name: q09a_tutor_change_naive
-- A TRAP, kept on purpose. Students who changed tutor seem to renew far more often.
-- That is survivorship: only a student who stayed long enough could have a change. Do not use these numbers.
SELECT CASE WHEN tutor_change_reason IS NULL THEN 'No tutor change' ELSE 'Changed tutor at any time' END AS group_name, count(*) AS students, round(100.0 * avg(renewed::int), 1) AS renewed_pct, round(avg(lessons_completed), 1) AS lessons_completed
FROM mart.students WHERE renewal_known GROUP BY 1 ORDER BY 1;

-- name: q09b_tutor_change_fair
-- The fair version. Take students still in their first package on day 30, split them by what had happened BY day 30, then look forward.
WITH f AS (
    SELECT s.*, c.changed_at, c.reason, c.new_tutor_lesson_at FROM mart.students s LEFT JOIN core.tutor_changes c USING (student_id)
    WHERE s.renewal_known AND s.last_lesson_at >= s.first_purchase_at + interval '20 days' AND NOT EXISTS (SELECT 1 FROM core.purchases p WHERE p.student_id = s.student_id AND p.purchase_no = 2 AND p.purchased_at < s.first_purchase_at + interval '30 days'))
SELECT CASE WHEN changed_at IS NULL OR changed_at >= first_purchase_at + interval '30 days' THEN '1 No change by day 30' WHEN reason = 'Requested by family' THEN '2 Family asked for a change'
            WHEN new_tutor_lesson_at <= changed_at + interval '7 days' THEN '3 Tutor left, replaced within 7 days' ELSE '4 Tutor left, replaced later' END AS by_day_30,
       count(*) AS students, round(100.0 * avg(renewed::int), 1) AS renewed_pct, round(100 * 1.96 * sqrt(avg(renewed::int) * (1 - avg(renewed::int)) / count(*)), 1) AS margin_pp FROM f GROUP BY 1 ORDER BY 1;

-- name: q10_ticket_speed
WITH t AS (SELECT t.*, s.renewed, extract(epoch FROM resolved_at - opened_at) / 3600.0 AS hours FROM core.tickets t JOIN mart.students s USING (student_id) WHERE s.renewal_known AND NOT coalesce(t.time_slip, false) AND t.opened_at < s.first_purchase_at + interval '60 days')
SELECT CASE WHEN hours <= 12 THEN '1 Within 12 h' WHEN hours <= 24 THEN '2 12-24 h' WHEN hours <= 48 THEN '3 24-48 h' ELSE '4 Over 48 h or open' END AS resolved_in, count(*) AS tickets, round(100.0 * count(*) / sum(count(*)) OVER (), 1) AS share_pct, round(100.0 * avg(renewed::int), 1) AS renewed_pct FROM t GROUP BY 1 ORDER BY 1;

-- name: q11_what_drove_the_drop
-- January to March 2025 against the same months of 2026. Splits the change into more slow starts and change inside each start group. Midpoint weights, no residual.
WITH f AS (SELECT CASE WHEN joined_date < '2025-04-01' THEN 0 ELSE 1 END AS p, CASE WHEN start_delay_reason = 'Waiting for tutor' THEN 'Waited for tutor, ' ELSE 'Other start, ' END || CASE WHEN coalesce(days_to_first_lesson, 99) > 7 THEN 'over 7 days' ELSE 'up to 7 days' END AS grp, renewed::int AS y
           FROM mart.students WHERE renewal_known AND (joined_date < '2025-04-01' OR joined_date BETWEEN '2026-01-01' AND '2026-03-31')),
g AS (SELECT p, grp, count(*)::numeric / sum(count(*)) OVER (PARTITION BY p) AS share, avg(y) AS r FROM f GROUP BY 1, 2),
j AS (SELECT a.grp, a.share AS s0, b.share AS s1, a.r AS r0, b.r AS r1 FROM g a JOIN g b USING (grp) WHERE a.p = 0 AND b.p = 1), t AS (SELECT sum(s0 * r0) AS t0, sum(s1 * r1) AS t1 FROM j)
SELECT grp AS start_group, round(100 * s0, 1) AS share_q1_2025_pct, round(100 * s1, 1) AS share_q1_2026_pct, round(100 * r0, 1) AS renewed_q1_2025_pct, round(100 * r1, 1) AS renewed_q1_2026_pct,
       round(100 * (s1 - s0) * ((r0 + r1) / 2 - (t0 + t1) / 2), 2) AS mix_effect_pp, round(100 * (r1 - r0) * (s0 + s1) / 2, 2) AS rate_effect_pp FROM j CROSS JOIN t
UNION ALL SELECT 'TOTAL', 100, 100, round(100 * min(t0), 1), round(100 * min(t1), 1), round(sum(100 * (s1 - s0) * ((r0 + r1) / 2 - (t0 + t1) / 2)), 2), round(sum(100 * (r1 - r0) * (s0 + s1) / 2), 2) FROM j CROSS JOIN t ORDER BY 1;
