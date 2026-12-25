#!/usr/bin/env python3
"""Draw the plans written by tests/qa/layouts.gd or tests/qa/rows.gd (--plans=<file.json>), one picture for each layout, each way of
planning beside the others, seen from straight above, with the square metres on every plot. A plus marks an added piece.

    python3 tools/run/draw_plans.py plans.json out_folder [--only=name,name] [--px=16] [--sheet=file.jpg --cols=2]
"""
import json, os, sys
from PIL import Image, ImageDraw, ImageFont

args = [a for a in sys.argv[1:] if not a.startswith("--")]
flags = dict(a[2:].split("=", 1) if "=" in a else (a[2:], "") for a in sys.argv[1:] if a.startswith("--"))
plans = json.load(open(args[0]))
out = args[1]
os.makedirs(out, exist_ok=True)
PX = float(flags.get("px", 16))
only = flags.get("only", "")
only = only.split(",") if only else []


def font(size):
    for f in ["/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "/usr/share/fonts/dejavu/DejaVuSans-Bold.ttf"]:
        if os.path.exists(f):
            return ImageFont.truetype(f, size)
    return ImageFont.load_default()


def area(p):
    return abs(sum(p[i][0] * p[(i + 1) % len(p)][1] - p[(i + 1) % len(p)][0] * p[i][1] for i in range(len(p)))) / 2


def one(plan, box):
    x0, y0, x1, y1 = box
    im = Image.new("RGB", (int((x1 - x0) * PX), int((y1 - y0) * PX) + 26), "#dfe5cf")
    d = ImageDraw.Draw(im)
    at = lambda q: ((q[0] - x0) * PX, (q[1] - y0) * PX + 26)
    for lane in plan["lanes"]:
        for a, b in zip(lane, lane[1:]):
            d.line([at(a), at(b)], fill="#c9b184", width=int(3.0 * PX))
        for q in lane:
            c = at(q)
            r = 1.5 * PX
            d.ellipse([c[0] - r, c[1] - r, c[0] + r, c[1] + r], fill="#c9b184")
    for w in plan["paved"]:
        d.polygon([at(q) for q in w], fill="#d8c9a4")
    for h in plan["plots"]:
        p = [at(q) for q in h["poly"]]
        col = "#e59a8a" if h["of"] else {"wedge": "#c8a0d8", "infill": "#9ec4e0"}.get(h["kind"], "#d9ab86" if len(p) == 4 else "#e3c07a")
        d.polygon(p, fill=col)
        d.line(p + [p[0]], fill="#7a2f1d" if not h["of"] else "#c03020", width=2)
        if not h["of"]:
            d.line(p[:2], fill="#fffdf5", width=5)
    f = font(13)
    for h in plan["plots"]:
        p = [at(q) for q in h["poly"]]
        c = (sum(q[0] for q in p) / len(p), sum(q[1] for q in p) / len(p))
        d.text(c, ("+" if h["of"] else "") + "%.0f" % area(h["poly"]), fill="#1b1b1b", font=f, anchor="mm")
    s = [at(q) for q in plan["shape"]]
    d.line(s + [s[0]], fill="#ffffff", width=1)
    d.rectangle([0, 0, im.width, 25], fill="#faf8f2")
    d.text((6, 5), "%s, %s: %d houses, %d scraps, %d small, %d overlaps" % (plan["name"], plan["way"], plan["houses"], plan["scraps"], plan["small"], plan["over"]), fill="#222", font=f)
    return im


names = []
for p in plans:
    if p["name"] not in names:
        names.append(p["name"])
made = []
for n in names:
    if only and not any(n == o or n.split(" ")[0] == o for o in only):
        continue
    mine = [p for p in plans if p["name"] == n]
    mine.sort(key=lambda p: 0 if p["way"] == "old rows" else 1)
    pts = [q for p in mine for h in p["plots"] for q in h["poly"]] + mine[0]["shape"]
    box = (min(q[0] for q in pts) - 2, min(q[1] for q in pts) - 2, max(q[0] for q in pts) + 2, max(q[1] for q in pts) + 2)
    ims = [one(p, box) for p in mine]
    w = sum(i.width for i in ims) + 6 * (len(ims) - 1)
    im = Image.new("RGB", (w, max(i.height for i in ims)), "white")
    x = 0
    for i in ims:
        im.paste(i, (x, 0))
        x += i.width + 6
    f = os.path.join(out, n.replace(" ", "-").replace("/", "-") + ".png")
    im.save(f)
    made.append(im)
if flags.get("sheet"):
    cols = int(flags.get("cols", 2))
    rows = [made[i:i + cols] for i in range(0, len(made), cols)]
    W = max(sum(i.width + 10 for i in r) for r in rows)
    H = sum(max(i.height for i in r) + 10 for r in rows)
    im = Image.new("RGB", (W, H), "white")
    y = 0
    for r in rows:
        x = 0
        for i in r:
            im.paste(i, (x, y))
            x += i.width + 10
        y += max(i.height for i in r) + 10
    im.save(flags["sheet"], quality=88)
    print(flags["sheet"], im.size)
print(len(made), "layouts drawn")
