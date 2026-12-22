"""
06_build_dashboard.py
Writes dashboards/student_retention_dashboard.html, a single file with one compact record per student. Run:  python python/06_build_dashboard.py
"""
from pathlib import Path
import pandas as pd
from dash_util import build
from db import query
ROOT = Path(__file__).resolve().parents[1]; QR = ROOT / "analysis/query_results"
f = query("""SELECT to_char(s.cohort_month, 'YYYY-MM') AS m, s.cohort_quarter AS q, subject_group AS g, first_package_lessons AS pk, (start_delay_reason = 'Waiting for tutor')::int AS w, left(delay_band, 1)::int - 1 AS b, days_to_first_lesson AS d, least(completed_21d, 6) AS a, risk_score AS s, renewed::int AS y, renewal_known::int AS kn, stopped::int AS stop, lessons_left AS left, lessons_completed AS n,
  coalesce((SELECT sum(1 << k) FROM (SELECT DISTINCT floor(extract(epoch FROM l.start_at - s.first_purchase_at) / 2592000)::int AS k FROM core.lessons l WHERE l.student_id = s.student_id AND l.status = 'Completed') z WHERE k < 12), 0) AS mask FROM mart.students s ORDER BY student_id""")
months, quarters, groups, packs = sorted(f.m.unique()), sorted(f.q.unique()), sorted(f.g.unique()), sorted(f.pk.unique()); mq = f.drop_duplicates("m").set_index("m").q; tri = pd.read_csv(QR / "q02_monthly_retention_triangle.csv").groupby("cohort").month_no.max() + 1; call = pd.read_csv(QR / "q15_call_list.csv")
c = {k: f[k].tolist() for k in ("w", "b", "a", "s", "y", "kn", "stop", "left", "n", "mask")}; c["d"] = [None if pd.isna(x) else x for x in f.d]; c["m"], c["g"], c["pk"] = f.m.map(months.index).tolist(), f.g.map(groups.index).tolist(), f.pk.map(packs.index).tolist()
build(ROOT, "student_retention_dashboard.html", dict(n=len(f), c=c, months=months, quarters=quarters, qknown=[int(q <= "2026-Q1") for q in quarters], mq=[quarters.index(mq[m]) for m in months], full=[int(tri.get(m, 0)) for m in months], groups=groups, packs=[int(p) for p in packs], ncalls=len(call), calls=call.head(10)[["student_id", "subject", "risk_score", "lessons_by_day_21", "unused_value_usd", "first_action"]].to_dict("records")))
