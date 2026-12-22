-- 07_early_warning.sql
-- Business question: can the student success team spot trouble by day 21, early enough to act?

-- name: q12_signal_strength_2025
-- Each signal on its own, 2025 cohorts only. These gaps set the points. Zero points means tested and dropped.
WITH f AS (SELECT * FROM mart.students WHERE renewal_known AND cohort_year = '2025')
SELECT signal, count(*) FILTER (WHERE hit) AS students_with_signal, round(100.0 * avg((NOT renewed)::int) FILTER (WHERE hit), 1) AS not_renewed_with_signal_pct, round(100.0 * avg((NOT renewed)::int) FILTER (WHERE NOT hit), 1) AS not_renewed_without_pct, points
FROM f CROSS JOIN LATERAL (VALUES ('No completed lesson by day 21', completed_21d = 0, 3), ('Only 1 or 2 completed lessons', completed_21d BETWEEN 1 AND 2, 2), ('Waited for a tutor', start_delay_reason = 'Waiting for tutor', 1), ('2 or more missed lessons', missed_21d >= 2, 0), ('Changed tutor', changed_tutor_21d, 0), ('Ticket open over 48 hours', slow_tickets_21d > 0, 1)) v(signal, hit, points)
GROUP BY signal, points ORDER BY points DESC, signal;

-- name: q13_score_test
-- The score was set on 2025 cohorts. The 2026 column is the honest test: students it had never seen.
SELECT least(risk_score, 4) AS risk_score, count(*) FILTER (WHERE cohort_year = '2025') AS students_2025, round(100.0 * avg((NOT renewed)::int) FILTER (WHERE cohort_year = '2025'), 1) AS not_renewed_2025_pct,
       count(*) FILTER (WHERE cohort_year = '2026') AS students_2026, round(100.0 * avg((NOT renewed)::int) FILTER (WHERE cohort_year = '2026'), 1) AS not_renewed_2026_pct FROM mart.students WHERE renewal_known GROUP BY 1 ORDER BY 1;

-- name: q14_threshold_choice
-- 2026 cohorts. For each cut-off: calls per week, share of calls that reach a student who would not renew, share of all non-renewers caught.
WITH f AS (SELECT * FROM mart.students WHERE renewal_known AND cohort_year = '2026'), w AS (SELECT (max(joined_date) - min(joined_date) + 1) / 7.0 AS weeks FROM f)
SELECT 'Score ' || c || ' or more' AS cut_off, count(*) FILTER (WHERE risk_score >= c) AS students_flagged, round(100.0 * avg((risk_score >= c)::int), 1) AS flagged_pct, round(count(*) FILTER (WHERE risk_score >= c) / max(weeks), 1) AS calls_per_week,
       round(100.0 * avg((NOT renewed)::int) FILTER (WHERE risk_score >= c), 1) AS would_not_renew_pct, round(100.0 * count(*) FILTER (WHERE risk_score >= c AND NOT renewed) / count(*) FILTER (WHERE NOT renewed), 1) AS non_renewers_caught_pct
FROM f CROSS JOIN w CROSS JOIN generate_series(1, 4) c GROUP BY c ORDER BY c;

-- name: q15_call_list
-- The list the team would work from on 1 October 2026: joined 21 to 50 days ago, score 3 or more, not yet renewed. Highest risk and highest value first.
SELECT student_id, joined_date, country, subject, risk_score, completed_21d AS lessons_by_day_21, missed_21d AS missed_by_day_21, start_delay_reason, changed_tutor_21d AS changed_tutor, slow_tickets_21d AS slow_tickets, lessons_left, round(lessons_left * revenue_usd / lessons_bought) AS unused_value_usd,
       CASE WHEN completed_21d = 0 THEN 'Book the first lesson' WHEN slow_tickets_21d > 0 THEN 'Close the ticket, then call' WHEN missed_21d >= 2 THEN 'Move to a better time' ELSE 'Agree a weekly plan' END AS first_action
FROM mart.students WHERE joined_date BETWEEN date '2026-09-30' - 50 AND date '2026-09-30' - 21 AND risk_score >= 3 AND purchases = 1 ORDER BY risk_score DESC, unused_value_usd DESC;

-- name: q16_impact_baseline
SELECT count(*) AS students_12_months, round(100.0 * avg(renewed::int), 1) AS renewed_pct, round(avg(revenue_usd) FILTER (WHERE renewed) - avg(revenue_usd) FILTER (WHERE NOT renewed), 2) AS extra_revenue_if_renewed, round(100.0 * avg((start_delay_reason = 'Waiting for tutor' AND coalesce(days_to_first_lesson, 99) > 7)::int), 1) AS waited_over_7_days_pct,
       round(100.0 * avg(renewed::int) FILTER (WHERE start_delay_reason = 'Waiting for tutor' AND coalesce(days_to_first_lesson, 99) > 7), 1) AS renewed_waited_over_7_pct, round(100.0 * avg(renewed::int) FILTER (WHERE start_delay_reason = 'Waiting for tutor' AND days_to_first_lesson <= 3), 1) AS renewed_waited_up_to_3_pct,
       round(100.0 * avg((risk_score >= 3)::int), 1) AS flagged_pct, round(100.0 * avg(renewed::int) FILTER (WHERE risk_score >= 3), 1) AS renewed_flagged_pct FROM mart.students WHERE joined_date BETWEEN '2025-04-01' AND '2026-03-31';
