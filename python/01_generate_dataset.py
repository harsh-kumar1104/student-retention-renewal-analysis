"""
01_generate_dataset.py
Synthetic student histories for the retention case study. No real company or student data is used.

Each student is simulated lesson by lesson: wait for a first lesson, weekly lessons, cancellations, tutor changes, support tickets,
then a decision to buy again or stop. Renewal rates, survival curves and unused lessons come out of these histories.

Run:  python python/01_generate_dataset.py
"""
import math
from datetime import date, datetime, timedelta, timezone
from pathlib import Path
import numpy as np
from gen_util import Exporter
rng = np.random.default_rng(20260930); ROOT = Path(__file__).resolve().parents[1]; X = Exporter(ROOT, rng); UTC = timezone.utc
START, LAST_COHORT, CUT = date(2025, 1, 1), date(2026, 8, 31), datetime(2026, 9, 30, 23, 59, tzinfo=UTC)
SUBJECT = {"Math": (.225, "Math", 29), "Physics": (.07, "Sciences", 33), "Chemistry": (.06, "Sciences", 32), "Biology": (.04, "Sciences", 30), "Computer Science": (.10, "Coding", 38), "Python": (.055, "Coding", 37), "SAT": (.08, "Test Prep", 43), "AP Calculus": (.04, "Test Prep", 41), "English": (.09, "Languages", 27), "Spanish": (.09, "Languages", 26), "Guitar": (.055, "Music", 30), "Piano": (.065, "Music", 32), "Singing": (.03, "Music", 32)}
WAIT = {"Math": .9, "Physics": 1.35, "Chemistry": 1.15, "Biology": 1.05, "Computer Science": 1.25, "Python": 1.1, "SAT": 1.3, "AP Calculus": 1.3}
COUNTRY = {"United States": .55, "Canada": .11, "United Kingdom": .11, "Australia": .08, "India": .07, "United Arab Emirates": .05, "Singapore": .03}
SEASON = {1: 1.10, 2: 1.02, 3: 1.0, 4: 1.06, 5: .98, 6: .80, 7: .80, 8: 1.10, 9: 1.24, 10: 1.12, 11: .98, 12: .76}
pick = lambda d: list(d)[int(rng.choice(len(d), p=np.array(list(d.values()), float) / sum(d.values())))]
sig = lambda x: 1 / (1 + math.exp(-x)); iso = lambda t: t.strftime("%Y-%m-%d %H:%M:%S") if t else ""
students, buys, lessons, changes, tickets = [], [], [], [], []; d = START; n = 0
while d <= LAST_COHORT:
    m = (d - START).days / 30.4
    for _ in range(rng.poisson(9.6 * 1.021 ** m * SEASON[d.month])):
        n += 1; sid = f"S{n:05d}"; s = pick({k: v[0] for k, v in SUBJECT.items()}); g = SUBJECT[s][1]; c = pick(COUNTRY); lt = pick({"K-12": .78, "College": .17, "Adult": .05} if g in ("Math", "Sciences", "Test Prep") else {"K-12": .47, "College": .16, "Adult": .37})
        goal = pick({"Exam": .30, "School support": .62, "Skill": .08} if g in ("Math", "Sciences") else {"Exam": .92, "School support": .08} if g == "Test Prep" else {"Exam": .05, "School support": .20, "Skill": .75}); t0 = datetime(d.year, d.month, d.day, int(rng.integers(0, 24)), int(rng.integers(60)), tzinfo=UTC); taste = float(rng.normal(0, .55))
        # the wait for a first lesson: some families choose a later date, others wait for a tutor. The second group grows with demand.
        wait_share = min(.22 + .029 * m, .78) * WAIT.get(s, .8) / 1.05; reason = "Waiting for tutor" if rng.random() < wait_share else "Family chose the date"
        delay = float(rng.lognormal(math.log(5.4 * (1 + .022 * m) if reason[0] == "W" else 2.7), .55)); pace = float(np.clip(rng.lognormal(math.log(1.45), .38) * (1.25 if goal == "Exam" else 1), .5, 4)); end_goal = t0 + timedelta(days=int(rng.integers(35, 150))) if goal == "Exam" else None; tutor = f"T{int(rng.integers(1, 1300)):05d}"
        nb, t, stop, prior21, changed, slow = 0, t0, None, 0, None, 0; first_at = None; price = round(SUBJECT[s][2] * (.46 if c == "India" else 1) * float(rng.normal(1, .10)), 2); hist = []
        while True:
            nb += 1; size = int(rng.choice([4, 8, 12, 20], p=[.34, .36, .20, .10] if nb == 1 else [.16, .38, .30, .16])); disc = {4: 0, 8: .05, 12: .08, 20: .12}[size]; buys.append([sid, nb, t, size, price, disc, round(size * price * (1 - disc), 2)]); left = size; nxt = t + timedelta(days=delay if nb == 1 else float(rng.exponential(3)) + 1)
            gone = False
            while left > 0:
                if nxt > CUT: gone = "cut"; break
                at = nxt.replace(minute=0, second=0); r = rng.random(); risk = 0
                st = "Completed" if r < .845 else "Cancelled by Student" if r < .925 else "Student No Show" if r < .955 else "Cancelled by Tutor" if r < .988 else "Tutor No Show"; lessons.append([sid, tutor, nb, at, st]); first_at = first_at or (at if st == "Completed" else None)
                if st in ("Completed", "Student No Show"): left -= 1
                if st == "Completed" and (at - t0).days < 21: prior21 += 1
                hist.append(st)
                if changed is None and rng.random() < .0145 and len(hist) > 1:
                    forced = rng.random() < .62; gap = float(rng.lognormal(math.log(7.5 if forced else 4.0), .6)); changed = ("Tutor left or unavailable" if forced else "Requested by family", gap); new = f"T{int(rng.integers(1, 1300)):05d}"; changes.append([sid, tutor, new, at + timedelta(hours=8), changed[0], at + timedelta(hours=8, days=gap)]); tutor = new; nxt = nxt + timedelta(days=gap)
                if rng.random() < (.05 if st in ("Completed",) else .16):
                    cat = pick({"Scheduling": .44, "Payment": .17, "Tutor quality": .19, "Technical": .20}); hrs = float(rng.lognormal(math.log(17), 1.05)); tickets.append([sid, at + timedelta(hours=float(rng.uniform(1, 30))), cat, hrs]); slow += hrs > 48
                hz = .0125 * math.exp(-.45 * taste + .045 * min(delay, 14) * (1 if reason[0] == "W" else .4) + (.55 if changed and changed[0][0] == "T" and changed[1] > 7 else .2 if changed else 0) + .30 * min(slow, 2) + (.25 if hist[-3:].count("Completed") < 2 and len(hist) > 2 else 0) - .25 * (nb - 1))
                if rng.random() < hz: gone = True; break
                nxt = nxt + timedelta(days=max(1, float(rng.normal(7 / pace, 1.1))))
            if gone: break
            x = .98 + taste - .085 * min(delay, 14) * (1 if reason[0] == "W" else .35) + .42 * (prior21 >= 3) - (.60 if changed and changed[0][0] == "T" and changed[1] > 7 else .22 if changed else 0) - .34 * min(slow, 2) - (1.35 if end_goal and nxt > end_goal else 0) + .30 * min(nb - 1, 3) - (.35 if nxt.month in (5, 6) and goal == "School support" else 0)
            if rng.random() > sig(x): break
            t = nxt - timedelta(days=float(rng.uniform(0, 4))) + timedelta(days=float(rng.exponential(4)))
            if t > CUT: break
        students.append([sid, t0, c, s, lt, goal, reason, tutor])
    d += timedelta(days=1)

# ------------------------------------------------------------------ messy exports
SV = {"Math": ["Maths", "math "], "Computer Science": ["CS", "Comp Sci"], "AP Calculus": ["AP Calc"], "SAT": ["SAT Prep"], "English": ["ESL"], "Physics": ["physics"]}; CV = {"United States": ["USA", "US"], "United Kingdom": ["UK"], "United Arab Emirates": ["UAE"]}; LV = {"Completed": ["completed", "Done"], "Student No Show": ["SNS"], "Tutor No Show": ["TNS"], "Cancelled by Student": ["Canceled by student"], "Cancelled by Tutor": ["cancelled by tutor"]}
rows = []
for r in students:
    goal = "" if X.chance(.07, "students: missing learning goal") else r[5]; reason = "" if X.chance(.055, "students: missing start-delay reason") else r[6]; sd = r[1]
    f = sd.strftime("%d/%m/%Y") if sd.date() < date(2025, 5, 1) else sd.strftime("%Y-%m-%d"); X.hit("students: joined date in DD/MM/YYYY (old CRM, before May 2025)", int("/" in f)); rows.append([r[0], f, X.variant(r[2], CV, .12), X.variant(r[3], SV, .11), r[4], goal, reason])
X.duplicate(rows, .010, "students: exact duplicate rows"); X.write("students_raw", ["student_id", "joined_date", "country", "subject", "learner_type", "learning_goal", "start_delay_reason"], rows)
buys.sort(key=lambda b: b[2]); rows = []
for k, b in enumerate(buys):
    amt = f"{b[6]:.2f}"
    if X.chance(.05, "purchases: amount stored with a currency sign or commas"): amt = f"${b[6]:,.2f}"
    rows.append([f"P{k+1:06d}", b[0], b[1], iso(b[2]), b[3], f"{b[4]:.2f}", f"{b[5]:.2f}", amt])
X.duplicate(rows, .007, "purchases: exact duplicate rows"); X.write("purchases_raw", ["purchase_id", "student_id", "purchase_no", "purchased_at_utc", "lessons", "price_per_lesson_usd", "discount", "amount_usd"], rows)
lessons.sort(key=lambda l: l[3]); rows = [[f"L{k+1:07d}", l[0], l[1], l[2], iso(l[3]), X.variant(l[4], LV, .09)] for k, l in enumerate(lessons)]
X.duplicate(rows, .006, "lessons: exact duplicate rows")
for _ in range(140): r = list(rows[int(rng.integers(len(rows)))]); r[0] = f"LT{int(rng.integers(10**6)):06d}"; r[1] = f"DEMO{int(rng.integers(1, 9))}"; rows.append(r); X.hit("lessons: staff demo accounts")
X.write("lessons_raw", ["lesson_id", "student_id", "tutor_id", "purchase_no", "start_utc", "status"], rows, gz=True)
X.write("tutor_changes_raw", ["student_id", "old_tutor_id", "new_tutor_id", "changed_at_utc", "reason", "first_lesson_with_new_tutor_utc"], [[c[0], c[1], c[2], iso(c[3]), c[4], iso(c[5]) if c[5] < CUT else ""] for c in sorted(changes, key=lambda c: c[3])])
rows = []
for k, t in enumerate(sorted(tickets, key=lambda t: t[1])):
    if t[1] > CUT: continue
    done = t[1] + timedelta(hours=t[3]); e = iso(done) if done < CUT else ""
    if e and X.chance(.006, "tickets: closed before it was opened (time zone slip)"): e = iso(t[1] - timedelta(hours=5.5))
    rows.append([f"TK{k+1:06d}", t[0], iso(t[1]), t[2], e])
X.duplicate(rows, .008, "tickets: exact duplicate rows"); X.write("support_tickets_raw", ["ticket_id", "student_id", "opened_at_utc", "category", "resolved_at_utc"], rows); X.save_defects()
if __name__ == "__main__":
    import collections
    second = {b[0]: b[2] for b in buys if b[1] == 2}; q = collections.defaultdict(list)
    for r in students:
        if r[1].date() <= date(2026, 5, 31): q[f"{r[1].year}Q{(r[1].month - 1) // 3 + 1}"].append(r[0] in second and (second[r[0]] - r[1]).days <= 120)
    print(len(students), "students", {k: (len(v), round(np.mean(v), 3)) for k, v in q.items()}, "buys/student", round(len(buys) / len(students), 2)); w = [r for r in students if r[1].date() <= date(2026, 5, 31)]
    for x in ("Waiting for tutor", "Family chose the date"): z = [r[0] in second for r in w if r[6] == x]; print(x, len(z), round(np.mean(z), 3))
