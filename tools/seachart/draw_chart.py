#!/usr/bin/env python3
"""CHART1 (29 Dec 2026): draws the pictures of the old sea chart that the game shows far out, from the game's own islands.

    python3 tools/seachart/draw_chart.py [islands] [rose] [towns] [ships] [marks] [beasts] [winds] [spots]     (nothing named: all of them)

Out: godot/ui/seachart/*.png and godot/data/sea_chart_spots.json. Run it again when an island's file has changed. Every number of the drawing is in NUMBERS below;
what the game does with the pictures: godot/data/sea_chart.json and godot/scripts/sea_chart_view.gd.

An island's picture holds three drawings, one in each colour:
  red    the ink: the coast, the lines of the hills that run down the slope, the strokes of the sea along the shore, the depths
  green  the ink of an island nobody has been to: a coast only guessed at
  blue   how far inside the coast a spot lies, for the thin wash of colour along it (0.5 = the coast, 1 = 32 m inland)
"""
import json
import math
import os
import sys
import zlib
import numpy as np
from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pen import SS, Sheet, along, at, blur, level, shaky, smooth_noise

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "godot")
OUT = os.path.join(ROOT, "ui", "seachart")
FONT = os.path.join(OUT, "font", "IMFePIit28P.ttf")
NUMBERS = {
    "dots": 4,                 # dots of the picture a metre
    "coast": 1.5,              # width of the coast line, metres
    "row": 7.5,                # metres of height between two rows of hill lines
    "hill": [0.34, 1.05],      # their width on the gentlest and the steepest ground
    "apart": [3.6, 1.7],      # and how far apart they stand
    "gentle": 0.13, "steep": 1.1,      # slopes (metres up a metre): under the first no line at all, from the second on the strongest
    "light": [-0.7, -0.7],     # where the light comes from (north-west, as on all such charts): the far side is drawn heavier
    "shore": [4.0, 15.0],      # the strokes of the sea along the shore: shortest and longest, metres from the coast
    "shore_row": 1.9,          # how far apart
    "cliff": 9.0,              # ground that stands this high (metres) six metres inside the coast is a cliff: strong teeth along the coast
}


def island(name):
    base = os.path.join(ROOT, "data", "islands")
    c = json.load(open(os.path.join(base, name + ".json")))
    f = c["file"]
    s1 = f.replace(".bin", "_sea1.bin")
    if os.path.exists(os.path.join(base, s1)):
        f = s1
    m = int(round(2 * c["half"] / c["cell"])) + 1
    a = np.fromfile(os.path.join(base, f), np.float32).reshape(3, m, m)
    return c, a[0].astype(float), a[2].astype(float)


def draw_island(name, rng):
    N = NUMBERS
    c, h, sd = island(name)
    cell, m = float(c["cell"]), h.shape[0]
    size = 2.0 * c["half"]
    S = Sheet(size, size, N["dots"])
    land = blur(np.where(sd > 0, np.maximum(h, 0.0), 0.0), 2.2)
    gy, gx = np.gradient(blur(land, 1.4), cell)
    # the strokes of the sea along the shore: level lines, close to the coast, some long and some short
    z = N["shore_row"] * 0.5
    k = 0
    while z < size - 1:
        x = np.arange(1.0, size - 1.0, 0.5)
        lo, hi = N["shore"]
        reach = lo + (hi - lo) * (0.33 if k % 2 else (0.62 if k % 4 else 1.0)) * (0.75 + 0.5 * rng.random()) * (0.85 + 0.25 * smooth_noise(rng, len(x), 60))
        d = at(sd, x / cell, np.full_like(x, z / cell))
        inside = (d < -0.3) & (d > -reach)
        e = np.flatnonzero(np.diff(np.concatenate([[0], inside.astype(int), [0]])))
        for a, b in zip(e[::2], e[1::2]):
            if b - a < 3:
                continue
            xs = x[a:b]
            w = np.interp(-d[a:b], [0, hi], [0.62, 0.22])
            wob = z + smooth_noise(rng, len(xs), 24) * 0.22
            S.stroke(np.stack([xs, wob], 1), w * np.minimum(1.0, np.minimum(np.arange(len(xs)) + 1, np.arange(len(xs))[::-1] + 1) / 3.0 + 0.3), 215)
        z += N["shore_row"] * (0.9 + 0.2 * rng.random())
        k += 1
    # the land is clean paper again: nothing of the sea runs into it
    coast = [along(row * cell, 1.0)[0] for row in level(sd, 0.0) if len(row) > 12]
    for row in coast:
        S.poly(row, 0)
    # the hills: rows of lines down the slope, one row between two heights
    L = np.array(N["light"]) / np.hypot(*N["light"])
    v = 1.2
    n = 0
    taken = np.zeros((int(size) + 2, int(size) + 2), np.int32)      # which line has been over each square metre: none runs into another
    while v < land.max():
        for row in level(land, v):
            if len(row) < 6:
                continue
            p, long = along(row * cell, 0.5)
            s = rng.random() * 2.0
            while s < long:
                i = min(int(s / 0.5), len(p) - 1)
                q = p[i].copy()
                g = np.array([at(gx, q[0] / cell, q[1] / cell), at(gy, q[0] / cell, q[1] / cell)])
                sl = float(np.hypot(*g))
                t = float(np.clip((sl - N["gentle"]) / (N["steep"] - N["gentle"]), 0, 1))
                s += (N["apart"][0] + (N["apart"][1] - N["apart"][0]) * t ** 0.7) * (0.8 + 0.4 * rng.random())
                if sl < N["gentle"] * (0.7 + 0.6 * rng.random()):
                    continue
                shade = float(np.dot(-g / max(sl, 1e-6), -L))              # 1: it falls away from the light
                w = (N["hill"][0] + (N["hill"][1] - N["hill"][0]) * t) * (0.72 + 0.5 * shade)
                # down the slope to the next row, not quite reaching it
                go = N["row"] * (0.72 + 0.35 * rng.random())
                line = [q.copy()]
                y0 = float(at(land, q[0] / cell, q[1] / cell))
                for _ in range(40):
                    g = np.array([at(gx, q[0] / cell, q[1] / cell), at(gy, q[0] / cell, q[1] / cell)])
                    sl2 = float(np.hypot(*g))
                    if sl2 < N["gentle"] * 0.5 or len(line) > 26:
                        break
                    q = q - g / sl2 * 0.7
                    y = float(at(land, q[0] / cell, q[1] / cell))
                    here = (int(q[1]), int(q[0]))
                    if y0 - y > go or at(sd, q[0] / cell, q[1] / cell) < 0.8 or taken[here] not in (0, n + 1):
                        break
                    taken[here] = n + 1
                    line.append(q.copy())
                if len(line) < 3:
                    continue
                line = np.array(line) + np.stack([smooth_noise(rng, len(line), 5), smooth_noise(rng, len(line), 5)], 1) * 0.16
                u = np.linspace(0, 1, len(line))
                S.stroke(line, w * (1.0 - 0.72 * u ** 1.5) * (0.35 + 0.65 * np.minimum(1, u * 6)), 235)
                n += 1
        v += N["row"]
    # cliffs: teeth that stand on the coast line and point inland
    for row in coast:
        i = 1
        while i < len(row) - 1:
            t = row[i + 1] - row[i - 1]
            t = t / max(np.hypot(*t), 1e-6)
            q = row[i]
            inn = np.array([-t[1], t[0]])
            if at(sd, (q[0] + inn[0] * 3) / cell, (q[1] + inn[1] * 3) / cell) < 0:
                inn = -inn
            far = q + inn * 6.0
            up = float(at(h, far[0] / cell, far[1] / cell))
            if up > N["cliff"]:
                long = min(3.0 + 0.16 * up, 8.0) * (0.55 + 0.6 * rng.random())
                u = np.linspace(0, 1, 7)
                lean = t * rng.normal(0, 0.18)
                line = q + (inn + lean)[None, :] * (u * long)[:, None] + smooth_noise(rng, 7, 3)[:, None] * t * 0.3
                S.stroke(line, 1.15 * (1 - 0.8 * u), 250)
                i += int(rng.integers(2, 4))
            else:
                i += 2
    # the coast: a heavy line that swells and thins with the hand
    for row in coast:
        q = shaky(row, rng, 0.35, 9.0)
        w = N["coast"] * (1.0 + 0.32 * smooth_noise(rng, len(q), 22))
        S.stroke(q, np.maximum(w, 0.7), 255)
    # an island nobody has been to: its coast from hearsay, rounder than it is, in short pieces
    F = Sheet(size, size, N["dots"])
    guess = blur(sd, 9.0)
    for row in level(guess, -2.0):
        if len(row) < 40:
            continue
        q = shaky(row * cell, rng, 3.2, 38.0)
        i = 0
        while i < len(q) - 6:
            j = min(i + int(rng.integers(9, 17)), len(q))
            u = np.linspace(0, 1, j - i)
            F.stroke(q[i:j], 1.15 * np.minimum(1, np.minimum(u, 1 - u) * 7 + 0.3), 190)
            i = j + int(rng.integers(4, 8))
    ink = S.small()
    # the depths, in passi of a man's height, set down where a lead was let down
    depths(ink, name, h, sd, cell, rng)
    px = ink.width
    g = np.linspace(0, m - 1, px)
    X, Y = np.meshgrid(g, g)
    wash = np.clip(0.5 + at(sd, X, Y) / 64.0, 0, 1) * 255
    im = Image.merge("RGB", [ink, F.small(), Image.fromarray(wash.astype(np.uint8))])
    im.save(os.path.join(OUT, "isle_%s.png" % name), optimize=True)
    print(name, im.size, "hill lines", n)


def depths(ink, name, h, sd, cell, rng):
    k = NUMBERS["dots"]
    f = ImageFont.truetype(FONT, int(8.5 * k))
    d = ImageDraw.Draw(ink)
    size = ink.width / k
    put = []
    for _ in range(4000):
        x, y = rng.uniform(8, size - 8, 2)
        s = float(at(sd, x / cell, y / cell))
        if not -46 < s < -20:
            continue
        if any((x - a) ** 2 + (y - b) ** 2 < 27 ** 2 for a, b in put):
            continue
        put.append((x, y))
        n = max(1, int(round(-float(at(h, x / cell, y / cell)) / 1.7)))
        d.text((x * k, y * k), str(n), font=f, fill=205, anchor="mm")


def spots():
    """CHART3: where on the open sea a picture may stand: spots 40 m apart, and how many metres round each are free of coasts, frame, rose, scroll, scale and winds."""
    c = json.load(open(os.path.join(ROOT, "data", "sea_chart.json")))
    r = c["sheet"]["rect"]
    pts, own = [], []
    isles = json.load(open(os.path.join(ROOT, "data", "sea.json")))["islands"]
    lands = json.load(open(os.path.join(ROOT, "data", "lands.json")))
    home = next(e["at"] for e in isles if e["name"] == lands["usual"])
    for e in isles + [{"name": n, "at": home} for n in lands["other"]]:      # (the other lands lie in the usual one's place: a spot is free of them all)
        i, _, sd = island(e["name"])
        z, x = np.nonzero((sd > 0) & (sd < 8))
        pts.append(np.stack([x, z], 1) * i["cell"] - i["half"] + np.array(e["at"]))
        if e["at"] == home:
            own.append(pts[-1])
    pts, own = np.concatenate(pts), np.concatenate(own)
    k = c["scale"]
    boxes = [(c["rose"]["at"], [c["rose"]["size"]] * 2), (c["scroll"]["at"], c["scroll"]["size"]), (k["at"], [k["passi"] * k["metres"] + 30, 60])]
    boxes += [(a, [c["winds"]["size"] * 0.9] * 2) for a in c["winds"]["at"]]
    rows = []
    for z in np.arange(r[1] + 60, r[1] + r[3] - 50, 40):
        row = []
        for x in np.arange(r[0] + 60, r[0] + r[2] - 50, 40):
            d = min(x - r[0], r[0] + r[2] - x, z - r[1], r[1] + r[3] - z, float(np.hypot(own[:, 0] - x, own[:, 1] - z).min()))
            for a, s in boxes:
                d = min(d, math.hypot(max(abs(x - a[0]) - s[0] / 2, 0), max(abs(z - a[1]) - s[1] / 2, 0)))
            if d >= 80:
                row.append([int(x), int(z), int(min(d, float(np.hypot(pts[:, 0] - x, pts[:, 1] - z).min()))), int(d)])
        if row:
            rows.append(json.dumps(row))
    about = "Made by tools/seachart/draw_chart.py spots; do not write in it. CHART3: free spots on the chart's sea for its monsters and pictures: x, z, and the metres round it without coast, frame, rose, scroll, scale or wind; FOG1: and the same without heeding the islands other than the home one, whose places the chart may not give away."
    open(os.path.join(ROOT, "data", "sea_chart_spots.json"), "w").write('{\n "about": %s,\n "spots": [\n  %s\n ]\n}\n' % (json.dumps(about), ",\n  ".join(q[1:-1] for q in rows)))
    print("spots:", sum(q.count("[") - 1 for q in rows))


def main():
    os.makedirs(OUT, exist_ok=True)
    want = [a for a in sys.argv[1:] if not a.startswith("--")] or ["islands", "rose", "towns", "ships", "marks", "beasts", "winds", "spots"]
    if "islands" in want:
        only = [a[7:] for a in sys.argv if a.startswith("--only=")]          # CT1: --only=<name>: that one alone; the other lands (data/lands.json) are drawn too
        for name in [e["name"] for e in json.load(open(os.path.join(ROOT, "data", "sea.json")))["islands"]] + list(json.load(open(os.path.join(ROOT, "data", "lands.json")))["other"]):
            if not only or name in only:
                draw_island(name, np.random.default_rng(zlib.crc32(name.encode())))
    if "spots" in want:
        spots()
    if set(want) - {"islands", "spots"}:
        import beasts
        import signs
        for w in want:
            if w not in ("islands", "spots"):
                getattr(beasts if w in ("beasts", "winds") else signs, w)(OUT)


if __name__ == "__main__":
    main()
