"""The fresh-start game's production records as one picture for REVIEW.md (P1 on).
   python3 tools/run/production_chart.py CURVE.json OUT.png ["title"] [town id]
CURVE.json is what `--freshstart` writes to user://fresh_start_curve.json ("records" part). One small
chart per good of one town: a line for made or brought in, a line for used or sent away, per game day.
Stored goods are in pieces, day goods in families supplied; each chart has its own scale."""
import json, sys
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
src, out = sys.argv[1], sys.argv[2]
title = sys.argv[3] if len(sys.argv) > 3 else "Fresh-start game: production"
d = json.load(open(src)); rec = d["records"]
tid = sys.argv[4] if len(sys.argv) > 4 else sorted(rec.keys())[0]
T = rec[tid]; first = T["first"]
INK, MUTED, GRID = "#1f1f1f", "#6b6b6b", "#e6e6e6"
MADE, USED = "#257de0", "#f47230"
goods = sorted(T["goods"].items(), key=lambda kv: (not kv[1]["stored"], kv[1]["name"]))
cols = 4; rows = (len(goods) + cols - 1) // cols
plt.rcParams.update({"font.size": 9.5, "axes.edgecolor": GRID, "axes.labelcolor": MUTED, "xtick.color": MUTED, "ytick.color": MUTED, "text.color": INK, "font.family": "DejaVu Sans"})
fig, axes = plt.subplots(rows, cols, figsize=(13.5, 2.5 * rows + 0.9), sharex=True, squeeze=False)
def smooth(v, n=3):
    return [sum(v[max(0, i - n + 1):i + 1]) / len(v[max(0, i - n + 1):i + 1]) for i in range(len(v))]
for i, (key, g) in enumerate(goods):
    a = axes[i // cols][i % cols]
    made = [m + b for m, b in zip(g["made"], g["in"])]
    used = [u + o for u, o in zip(g["used"], g["out"])]
    xs = list(range(first, first + len(made)))
    a.plot(xs, smooth(made), color=MADE, lw=2, label="made or brought in")
    a.plot(xs, smooth(used), color=USED, lw=2, label="used or sent away")
    a.grid(axis="y", color=GRID, lw=0.8); a.set_axisbelow(True)
    for sp in ("top", "right"): a.spines[sp].set_visible(False)
    a.set_ylim(bottom=0)
    unit = "pieces" if g["stored"] and key != "coin" else ("coin" if key == "coin" else "families")
    tail = ("  ·  %d in stock" % g["stock"][-1]) if g["stored"] else ("  ·  %d lost" % sum(g["lost"]))
    a.set_title("%s, %s a day%s" % (g["name"].replace(" (placeholder)", ""), unit, tail), loc="left", fontsize=9.5, color=INK)
    if i // cols == rows - 1 or i + cols >= len(goods):
        a.set_xlabel("game day"); a.tick_params(labelbottom=True)
for j in range(len(goods), rows * cols):
    axes[j // cols][j % cols].axis("off")
h, l = axes[0][0].get_legend_handles_labels()
fig.legend(h, l, loc="lower right", bbox_to_anchor=(0.97, 0.12), ncol=1, frameon=False, fontsize=11, title="Day goods are counted in families supplied.\nStock is at the end of the game.", title_fontsize=9.5, alignment="left")
fig.suptitle("%s: %s, each day's amounts (3-day average)" % (title, T["name"]), x=0.01, ha="left", fontsize=12, color=INK)
fig.tight_layout(rect=(0, 0, 1, 0.95)); fig.savefig(out, dpi=110, facecolor="white")
