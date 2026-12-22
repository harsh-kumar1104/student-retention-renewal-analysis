-- 01_schema_and_load.sql
-- Loads every export as plain text. Run from the repository root:  psql -d student_retention -f sql/01_schema_and_load.sql
SET timezone = 'UTC';
DROP SCHEMA IF EXISTS raw CASCADE; CREATE SCHEMA raw;
CREATE TABLE raw.students (student_id text, joined_date text, country text, subject text, learner_type text, learning_goal text, start_delay_reason text);
CREATE TABLE raw.purchases (purchase_id text, student_id text, purchase_no text, purchased_at_utc text, lessons text, price_per_lesson_usd text, discount text, amount_usd text);
CREATE TABLE raw.lessons (lesson_id text, student_id text, tutor_id text, purchase_no text, start_utc text, status text);
CREATE TABLE raw.tutor_changes (student_id text, old_tutor_id text, new_tutor_id text, changed_at_utc text, reason text, first_lesson_with_new_tutor_utc text);
CREATE TABLE raw.tickets (ticket_id text, student_id text, opened_at_utc text, category text, resolved_at_utc text);
\copy raw.students      FROM 'data/raw/students_raw.csv' WITH (FORMAT csv, HEADER true)
\copy raw.purchases     FROM 'data/raw/purchases_raw.csv' WITH (FORMAT csv, HEADER true)
\copy raw.lessons       FROM PROGRAM 'gzip -dc data/raw/lessons_raw.csv.gz' WITH (FORMAT csv, HEADER true)
\copy raw.tutor_changes FROM 'data/raw/tutor_changes_raw.csv' WITH (FORMAT csv, HEADER true)
\copy raw.tickets       FROM 'data/raw/support_tickets_raw.csv' WITH (FORMAT csv, HEADER true)
