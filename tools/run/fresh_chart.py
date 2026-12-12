"""The fresh-start game's curves as one picture for REVIEW.md (K1; goods panels from P1).
   python3 tools/run/fresh_chart.py CURVE.json OUT.png ["title"]
CURVE.json is what `--freshstart` writes to user://fresh_start_curve.json. One small chart per measure
(coin, families by house level) for each town, sharing the day axis; milestones marked on the first."""
import json, sys
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
src, out = sys.argv[1], sys.argv[2]; title = sys.argv[3] if len(sys.argv) > 3 else "Fresh-start game"
d = json.load(open(src)); curve = d["curve"]; marks = d["marks"]
INK, MUTED, GRID = "#1f1f1f", "#6b6b6b", "#e6e6e6"
S = ["#257de0", "#f47230", "#00b894", "#f2a600", "#ee7fac", "#008a17"]
towns = []
for row in curve:
    for tid in row["towns"]:
        if tid not in towns: towns.append(tid)
name = {t: next(r["towns"][t]["name"] for r in curve if t in r["towns"]) for t in towns}
def series(t, f):
    xs, ys = [], []
    for r in curve:
        if t in r["towns"]:
            xs.append(r["day"]); ys.append(f(r["towns"][t]))
    return xs, ys
plt.rcParams.update({"font.size": 10, "axes.edgecolor": GRID, "axes.labelcolor": MUTED, "xtick.color": MUTED, "ytick.color": MUTED, "text.color": INK, "font.family": "DejaVu Sans"})
fig, ax = plt.subplots(2, 1, figsize=(12, 6.6), sharex=True, gridspec_kw={"height_ratios": [1.15, 1]})
for a in ax:
    a.grid(axis="y", color=GRID, lw=0.8); a.set_axisbelow(True)
    for sp in ("top", "right"): a.spines[sp].set_visible(False)
a = ax[0]
for i, t in enumerate(towns):
    xs, ys = series(t, lambda v: v["purse"]); a.plot(xs, ys, color=S[i], lw=2, label=name[t])
    a.annotate(name[t], (xs[-1], ys[-1]), xytext=(6, 0), textcoords="offset points", va="center", fontsize=9)
top = max(max(series(t, lambda v: v["purse"])[1]) for t in towns)
words = {"town_level": "town level 2", "perk": "perk", "trade": "first sale", "level3": "house level 3", "outpost": "outpost", "founded": "town by boat", "route": "route"}
last, n = -99, 0
for k, dday in sorted(marks.items(), key=lambda kv: kv[1]):
    n = n + 1 if dday - last < 9 else 0; last = dday if n == 0 else last
    a.axvline(dday, color=GRID, lw=1, zorder=0)
    a.text(dday + 0.4, top * (1.13 - 0.075 * n), words.get(k, k), fontsize=8.5, color=MUTED, va="top")
a.set_ylim(0, top * 1.16); a.set_ylabel("coin in the purse"); a.set_title(title, loc="left", fontsize=12, color=INK)
a = ax[1]
t0 = towns[0]
levels = sorted({int(float(k)) for r in curve if t0 in r["towns"] for k in r["towns"][t0]["levels"]})
xs = [r["day"] for r in curve if t0 in r["towns"]]
stack = [[int(r["towns"][t0]["levels"].get(str(l), r["towns"][t0]["levels"].get(str(float(l)), 0))) for r in curve if t0 in r["towns"]] for l in levels]
a.stackplot(xs, *stack, colors=[S[0], S[2], S[3], S[4], S[1]][:len(levels)], labels=["house level %d" % l for l in levels], edgecolor="white", linewidth=1.0)
a.set_ylabel("families in %s" % name[t0]); a.set_xlabel("game day (a day is 3.5 minutes at slow, under a minute at fast)")
a.legend(loc="upper left", frameon=False, fontsize=9)
fig.tight_layout(); fig.savefig(out, dpi=110, facecolor="white")
