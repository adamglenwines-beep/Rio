#!/usr/bin/env python3
"""E3: a map of where boats pass through each other, before and after, from two files of tests/qa/meetings.gd --meetdump=<file>.
   python3 tools/run/meetings_map.py before.json after.json out.jpg "x,z,half" ["x,z,half" ...]     (each "x,z,half" = one harbour, metres)"""
import json, sys
from PIL import Image, ImageDraw, ImageFont

def font(n):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", "/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf"):
        try:
            return ImageFont.truetype(p, n)
        except OSError:
            pass
    return ImageFont.load_default()

SIZE = 720
COL = {"fishing boat": (30, 90, 160), "route boat": (190, 110, 20), "outpost boat": (40, 130, 70), "founding boat": (120, 60, 150), "trading ship": (90, 70, 50)}
before, after, out = sys.argv[1:4]
places = [tuple(float(v) for v in a.split(",")) for a in sys.argv[4:]]
S = 2
sheet = Image.new("RGB", (SIZE * 2 + 30, (SIZE * len(places)) + 60 + 20 * len(places) + 60), "white")
d0 = ImageDraw.Draw(sheet)
for c, (name, title) in enumerate(((before, "Before"), (after, "After"))):
    d = json.load(open(name))
    day = [e for e in d["moments"] if e["day"] == 1]
    d0.text((10 + c * (SIZE + 10), 14), "%s: %d moments a day in which two boats overlap" % (title, len(day)), fill=(20, 20, 20), font=font(24))
    for r, (px, pz, half) in enumerate(places):
        im = Image.new("RGB", (SIZE * S, SIZE * S), (214, 232, 240))
        g = ImageDraw.Draw(im)
        k = SIZE * S / (2 * half)
        at = lambda x, z: ((x - px + half) * k, (z - pz + half) * k)
        lx, lz = d["land_at"]
        for j, row in enumerate(d["land"]):
            for i, v in enumerate(row):
                if v == "1":
                    x, y = at(lx + i * 3, lz + j * 3)
                    if -20 < x < SIZE * S + 20 and -20 < y < SIZE * S + 20:
                        g.rectangle([x, y, x + 3 * k, y + 3 * k], fill=(226, 214, 186))
        for key, t in d["tracks"].items():
            if key.endswith("day 1") and t["what"] != "boat at rest":
                g.line([at(q[1], q[2]) for q in t["at"]], fill=COL.get(t["what"], (90, 90, 90)), width=3 * S, joint="curve")
        for e in day:
            x, y = at(*e["at"])
            rr = (7 + 3 * min(e["deep"], 5)) * S
            g.ellipse([x - rr, y - rr, x + rr, y + rr], outline=(215, 25, 25), width=4 * S)
        sheet.paste(im.resize((SIZE, SIZE), Image.LANCZOS), (10 + c * (SIZE + 10), 56 + r * (SIZE + 20)))
y = sheet.height - 48
x = 10
for w, col in COL.items():
    d0.line([x, y + 12, x + 30, y + 12], fill=col, width=5)
    d0.text((x + 38, y), w, fill=(20, 20, 20), font=font(18))
    x += 200
d0.ellipse([x, y, x + 24, y + 24], outline=(215, 25, 25), width=4)
d0.text((x + 32, y), "two boats overlap (bigger = deeper)", fill=(20, 20, 20), font=font(18))
sheet.save(out, quality=86)
print(out, sheet.size)
