-- 02_cleaning.sql
-- Typed tables with keys. Raw data is never changed; every fix is visible here.
SET timezone = 'UTC';
DROP SCHEMA IF EXISTS core CASCADE; CREATE SCHEMA core;
CREATE TABLE core.map_label (field text, raw_value text, clean_value text, PRIMARY KEY (field, raw_value));
INSERT INTO core.map_label VALUES ('subject','maths','Math'),('subject','math','Math'),('subject','cs','Computer Science'),('subject','comp sci','Computer Science'),('subject','ap calc','AP Calculus'),('subject','sat prep','SAT'),('subject','esl','English'),('subject','physics','Physics'),
 ('country','usa','United States'),('country','us','United States'),('country','uk','United Kingdom'),('country','uae','United Arab Emirates'),
 ('status','completed','Completed'),('status','done','Completed'),('status','sns','Student No Show'),('status','tns','Tutor No Show'),('status','canceled by student','Cancelled by Student'),('status','cancelled by tutor','Cancelled by Tutor');
-- Labels without a mapping are already clean, so the fallback is the trimmed value itself.
CREATE FUNCTION core.clean(f text, v text) RETURNS text LANGUAGE sql STABLE AS $$ SELECT coalesce((SELECT clean_value FROM core.map_label WHERE field = f AND raw_value = lower(trim(v))), trim(v)) $$;
CREATE TABLE core.dim_subject (subject text PRIMARY KEY, subject_group text);
INSERT INTO core.dim_subject VALUES ('Math','Math'),('Physics','Sciences'),('Chemistry','Sciences'),('Biology','Sciences'),('Computer Science','Coding'),('Python','Coding'),('SAT','Test Prep'),('AP Calculus','Test Prep'),('English','Languages'),('Spanish','Languages'),('Guitar','Music'),('Piano','Music'),('Singing','Music');

-- The old CRM wrote dates as DD/MM/YYYY until April 2025. Reading 03/04/2025 as March would move students between cohorts.
CREATE TABLE core.students AS
SELECT DISTINCT student_id, CASE WHEN joined_date LIKE '%/%' THEN to_date(joined_date, 'DD/MM/YYYY') ELSE joined_date::date END AS joined_date, core.clean('country', country) AS country, core.clean('subject', subject) AS subject,
       learner_type, coalesce(learning_goal, 'Not recorded') AS learning_goal, coalesce(start_delay_reason, 'Not recorded') AS start_delay_reason FROM raw.students;
ALTER TABLE core.students ADD PRIMARY KEY (student_id), ADD FOREIGN KEY (subject) REFERENCES core.dim_subject;

CREATE TABLE core.purchases AS
SELECT DISTINCT purchase_id, student_id, purchase_no::int, purchased_at_utc::timestamp AT TIME ZONE 'UTC' AS purchased_at, lessons::int, price_per_lesson_usd::numeric AS price_per_lesson_usd, discount::numeric AS discount,
       regexp_replace(amount_usd, '[^0-9.]', '', 'g')::numeric AS amount_usd FROM raw.purchases;
ALTER TABLE core.purchases ADD PRIMARY KEY (purchase_id), ADD UNIQUE (student_id, purchase_no), ADD FOREIGN KEY (student_id) REFERENCES core.students;

CREATE TABLE core.lessons AS                                        -- staff demo accounts are left out
SELECT DISTINCT lesson_id, student_id, tutor_id, purchase_no::int, start_utc::timestamp AT TIME ZONE 'UTC' AS start_at, core.clean('status', status) AS status FROM raw.lessons WHERE student_id NOT LIKE 'DEMO%';
ALTER TABLE core.lessons ADD PRIMARY KEY (lesson_id), ADD FOREIGN KEY (student_id, purchase_no) REFERENCES core.purchases (student_id, purchase_no);
CREATE INDEX ON core.lessons (student_id, start_at);

CREATE TABLE core.tutor_changes AS
SELECT student_id, old_tutor_id, new_tutor_id, changed_at_utc::timestamp AT TIME ZONE 'UTC' AS changed_at, reason, first_lesson_with_new_tutor_utc::timestamp AT TIME ZONE 'UTC' AS new_tutor_lesson_at FROM raw.tutor_changes;
ALTER TABLE core.tutor_changes ADD PRIMARY KEY (student_id);

CREATE TABLE core.tickets AS                                        -- a close time before the open time is a time zone slip and is blanked
SELECT DISTINCT ticket_id, student_id, opened_at_utc::timestamp AT TIME ZONE 'UTC' AS opened_at, category,
       CASE WHEN resolved_at_utc::timestamp >= opened_at_utc::timestamp THEN resolved_at_utc::timestamp AT TIME ZONE 'UTC' END AS resolved_at, resolved_at_utc::timestamp < opened_at_utc::timestamp AS time_slip FROM raw.tickets;
ALTER TABLE core.tickets ADD PRIMARY KEY (ticket_id), ADD FOREIGN KEY (student_id) REFERENCES core.students;
ANALYZE;
