"""
07_charts_and_exports.py
Static charts for the README and report, and the processed table for BI tools. Run last:  python python/07_charts_and_exports.py
"""
from pathlib import Path
import pandas as pd
from chart_style import *
from db import query
ROOT = Path(__file__).resolve().parents[1]; QR, IMG, PRO = ROOT / "analysis/query_results", ROOT / "analysis/charts", ROOT / "data/processed"; PRO.mkdir(exist_ok=True)
s = pd.read_csv(QR / "q03_survival_by_lessons.csv"); fig, ax = figure("Students who joined in 2026 stop earlier than those who joined in 2025", "Share still learning after each completed lesson, joined January to March", h=4.4); clean(ax); fig.subplots_adjust(right=.86)
for c, col, n in (("joined_q1_2025", BLUE, "Joined Q1 2025"), ("joined_q1_2026", ORANGE, "Joined Q1 2026")): ax.step(s.lessons_completed, 100 * s[c], where="post", color=col, lw=2); ax.text(30.4, 100 * s[c].iloc[-1] + (2 if col == BLUE else -3), n, va="center", fontsize=11)
ax.set_ylim(0, 100); ax.set_xlim(0, 30); ax.set_yticks(range(0, 101, 20), [f"{v}%" for v in range(0, 101, 20)]); ax.set_xlabel("Lessons completed"); save(fig, IMG / "survival_by_lessons.png")
a, b = pd.read_csv(QR / "q09a_tutor_change_naive.csv"), pd.read_csv(QR / "q09b_tutor_change_fair.csv"); fig, ax = figure("A trap: changing tutor looks great until you compare fairly", "First renewal rate", h=3.7, ncols=2); fig.subplots_adjust(left=.225, wspace=.85, right=.97)
hbar(ax[0], list(a.group_name), a.renewed_pct, [f"{v:.1f}%" for v in a.renewed_pct], [GREY, GREY]); ax[0].set_title("Naive: change at any time", loc="left", fontsize=12, fontweight="bold"); hbar(ax[1], [x[2:].replace("Tutor left, replaced", "Tutor left,\nreplaced") for x in b.by_day_30], b.renewed_pct, [""] * 4, [BLUE] * 4); [ax[1].text(72, i, f"{v:.1f}%", va="center", fontweight="bold") for i, v in enumerate(b.renewed_pct)]; ax[1].errorbar(b.renewed_pct, range(4), xerr=b.margin_pp, fmt="none", ecolor=INK, elinewidth=1.2, capsize=3); ax[1].set_title("Fair: change by day 30", loc="left", fontsize=12, fontweight="bold")
for x in ax: x.set_xlim(0, 100); x.set_xticks([0, 50, 100], ["0%", "50%", "100%"])
save(fig, IMG / "tutor_change_trap.png")
w = pd.read_csv(QR / "q06_wait_for_first_lesson.csv").head(4); fig, ax = figure("Waiting for a tutor costs renewals", "First renewal rate by days to the first lesson", h=3.9); clean(ax); x = range(4)
for dx, c, col, n in ((-.17, "renewed_waited_for_tutor_pct", BLUE, "Waited for a tutor"), (.17, "renewed_family_chose_pct", ORANGE, "Family chose the date")):
    ax.bar([i + dx for i in x], w[c], width=.30, color=col, label=n); [ax.text(i + dx, v + 1.5, f"{v:.0f}%", ha="center", fontweight="bold", fontsize=10.5) for i, v in zip(x, w[c])]
ax.set_xticks(list(x), ["Within 3 days", "4 to 7 days", "8 to 14 days", "Over 14 days"]); ax.set_ylim(0, 80); ax.set_yticks(range(0, 81, 20), [f"{v}%" for v in range(0, 81, 20)]); ax.legend(frameon=False, ncol=2, loc="upper right"); save(fig, IMG / "wait_for_first_lesson.png")
t = query("SELECT * FROM mart.students ORDER BY student_id")
for col in t.columns:
    if t[col].notna().any() and t[col].dropna().isin(["t", "f"]).all(): t[col] = t[col].map({"t": 1, "f": 0}).astype("Int64")
    if col.endswith("_at"): t[col] = t[col].str.replace(r"\+00$", "", regex=True)
t.to_csv(PRO / "students.csv.gz", index=False, compression={"method": "gzip", "mtime": 0}); print("students", len(t))
