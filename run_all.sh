#!/usr/bin/env bash
# Rebuilds everything from scratch. Needs PostgreSQL 14+ (psql on the PATH) and Python 3.10+.
set -euo pipefail
cd "$(dirname "$0")"
export PGDATABASE="${PGDATABASE:-student_retention}"
psql -d postgres -tAc "SELECT 1 FROM pg_database WHERE datname = '$PGDATABASE'" | grep -q 1 || createdb "$PGDATABASE"
if [ "${1:-}" = "--regenerate" ]; then python3 python/01_generate_dataset.py; fi
for step in 02_run_sql 03_significance 04_reconcile_pandas 05_build_excel 06_build_dashboard 07_charts_and_exports; do echo "== $step"; python3 "python/$step.py"; done
echo "Done. Open dashboards/student_retention_dashboard.html"
