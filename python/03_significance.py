"""
03_significance.py
1. Is the fall in first renewals larger than chance would produce?
2. Do a slow start and a wait for a tutor still matter with subject, goal, package size, country, learner type and quarter held constant?
Run:  python python/03_significance.py
"""
from pathlib import Path
import numpy as np, pandas as pd, statsmodels.formula.api as smf
from db import query
OUT = Path(__file__).resolve().parents[1] / "analysis/query_results"
f = query("SELECT renewed::int AS y, cohort_quarter AS q, subject_group AS g, learning_goal AS goal, first_package_lessons AS pk, country AS c, learner_type AS lt, (completed_21d < 3)::int AS slow_start, CASE WHEN start_delay_reason = 'Waiting for tutor' AND coalesce(days_to_first_lesson, 99) > 7 THEN 1 ELSE 0 END AS long_wait, (slow_tickets_21d > 0)::int AS slow_ticket FROM mart.students WHERE renewal_known")
a, b = f[f.q == "2025-Q1"].y, f[f.q == "2026-Q1"].y; d = b.mean() - a.mean(); se = np.sqrt(a.var(ddof=0) / len(a) + b.var(ddof=0) / len(b))
pd.DataFrame([dict(metric="first_renewal", q1_2025_pct=round(100 * a.mean(), 1), q1_2026_pct=round(100 * b.mean(), 1), change_pp=round(100 * d, 1), ci95_low_pp=round(100 * (d - 1.96 * se), 1), ci95_high_pp=round(100 * (d + 1.96 * se), 1), z=round(d / se, 2))]).to_csv(OUT / "py01_significance.csv", index=False)
m = smf.logit("y ~ slow_start + long_wait + slow_ticket + C(g) + C(goal) + C(pk) + C(c) + C(lt) + C(q)", f).fit(disp=0, cov_type="HC1"); rows = []
for k, n in (("slow_start", "Fewer than 3 lessons by day 21"), ("long_wait", "Waited over 7 days for a tutor"), ("slow_ticket", "Ticket open over 48 hours")):
    hi, lo = f.copy(), f.copy(); hi[k], lo[k] = 1, 0; ci = np.exp(m.conf_int().loc[k]); rows.append(dict(signal=n, students=int(f[k].sum()), odds_ratio=round(float(np.exp(m.params[k])), 2), ci95_low=round(float(ci[0]), 2), ci95_high=round(float(ci[1]), 2), adjusted_renewal_with_pct=round(100 * m.predict(hi).mean(), 1), adjusted_renewal_without_pct=round(100 * m.predict(lo).mean(), 1)))
r = pd.DataFrame(rows); r.to_csv(OUT / "py02_adjusted_drivers.csv", index=False); print(pd.read_csv(OUT / "py01_significance.csv").to_string(index=False)); print(r.to_string(index=False))
