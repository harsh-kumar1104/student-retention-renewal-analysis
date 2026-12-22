"""
04_reconcile_pandas.py
Independent check: rebuilds renewals, early signals, the risk score and the survival curve from the raw files in pandas, without any SQL table.
Run:  python python/04_reconcile_pandas.py
"""
import sys
from pathlib import Path
import numpy as np, pandas as pd
ROOT = Path(__file__).resolve().parents[1]; RAW, QR = ROOT / "data/raw", ROOT / "analysis/query_results"; rd = lambda f: pd.read_csv(RAW / f).drop_duplicates()
S, P, L, T = rd("students_raw.csv"), rd("purchases_raw.csv"), rd("lessons_raw.csv.gz"), rd("support_tickets_raw.csv"); L = L[~L.student_id.str.startswith("DEMO")].copy()
old = S.joined_date.str.contains("/"); S["j"] = pd.NaT; S.loc[old, "j"] = pd.to_datetime(S.joined_date[old], format="%d/%m/%Y"); S.loc[~old, "j"] = pd.to_datetime(S.joined_date[~old]); S = S.set_index("student_id"); S["j"] = pd.to_datetime(S.j)
P["t"] = pd.to_datetime(P.purchased_at_utc); L["t"] = pd.to_datetime(L.start_utc); T["o"], T["c"] = pd.to_datetime(T.opened_at_utc), pd.to_datetime(T.resolved_at_utc)
S["p1"] = P[P.purchase_no == 1].set_index("student_id").t; S["p2"] = P[P.purchase_no == 2].set_index("student_id").t; S["renewed"] = S.p2 <= S.p1 + pd.Timedelta(days=180); S["known"] = S.j <= "2026-03-31"; S["q"] = S.j.dt.year.astype(str) + "-Q" + S.j.dt.quarter.astype(str)
L["done"] = L.status.str.strip().str.lower().isin(["completed", "done"]); L["p1"] = L.student_id.map(S.p1); D = L[L.done]; S["n21"] = D[D.t < D.p1 + pd.Timedelta(days=21)].groupby("student_id").size(); S["n21"] = S.n21.fillna(0); S["n"] = D.groupby("student_id").size(); S["n"] = S.n.fillna(0); S["last"] = D.groupby("student_id").t.max(); S["last"] = S["last"].fillna(S.p1); S["stop"] = S["last"] < "2026-08-31"
T["p1"] = T.student_id.map(S.p1); slip = T.c < T.o; slow = T[(~slip) & (T.o < T.p1 + pd.Timedelta(days=19)) & ((T.c - T.o > pd.Timedelta(hours=48)) | T.c.isna())].student_id.unique(); S["score"] = np.select([S.n21 == 0, S.n21 <= 2], [3, 2], 0) + (S.start_delay_reason == "Waiting for tutor") + S.index.isin(slow)
q1, q3, q13 = (pd.read_csv(QR / f) for f in ("q01_first_renewal_by_cohort.csv", "q03_survival_by_lessons.csv", "q13_score_test.csv")); K = S[S.known]; out = []
def add(k, a, b, tol=.051): out.append(dict(kpi=k, sql=b, pandas=round(float(a), 3), match=abs(a - b) <= tol))
for r in q1.itertuples(): g = K[K.q == r.cohort_quarter]; add(f"students {r.cohort_quarter}", len(g), r.students, 0); add(f"renewed % {r.cohort_quarter}", 100 * g.renewed.mean(), r.renewed_pct); add(f"3 lessons by day 21 % {r.cohort_quarter}", 100 * (g.n21 >= 3).mean(), r.three_lessons_by_day_21_pct)
for r in q13.itertuples(): g = K[K.score.clip(upper=4) == r.risk_score]; h = g[g.j < "2026"]; add(f"score {r.risk_score}: 2025 students", len(h), r.students_2025, 0); add(f"score {r.risk_score}: 2025 not renewed %", 100 * (~h.renewed).mean(), r.not_renewed_2025_pct)
for col, y in (("joined_q1_2025", "2025-Q1"), ("joined_q1_2026", "2026-Q1")):
    g = S[S.q == y]; s = 1.0; cur = {}
    for x in range(0, 31): risk = (g.n >= x).sum(); s *= 1 - ((g.n == x) & g.stop).sum() / risk; cur[x] = s
    for x in (4, 8, 12, 20, 30): add(f"still learning after {x} lessons, {y}", cur[x], float(q3[q3.lessons_completed == x][col].iloc[0]), .0011)
out = pd.DataFrame(out); out.to_csv(QR / "py03_sql_vs_pandas.csv", index=False); print(f"{out.match.sum()} of {len(out)} values match")
if not out.match.all(): print(out[~out.match]); sys.exit(1)
