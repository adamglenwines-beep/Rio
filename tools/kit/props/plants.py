"""Borgo prop kit, group F: pot plants, window boxes and balcony flowers. AS1 (28 Dec 2026): made anew with real leaves and flowers (cut-out pictures on small curved cards);
the older one, with flat facets of one colour, is in the history before v1.494.

Run:  python3 tools/kit/props/plants_tex.py FOLDER          (only when the pictures themselves change)
      python3 tools/kit/props/plants.py [--only name,name]
then  godot --headless --path godot --import
Writes godot/kit/props/plants/*.glb and godot/data/kit_plants.json. Needs numpy only, no Blender.

Metres; here z is up and the front is -y (in Godot: y up, front +z). Variants are child nodes (show one).
- All pieces share one picture (plants_atlas.png) and one material (plants.gdshader), and every piece is one surface: one draw call.
- What takes the colour of the house or the town (flowers, clay, glazed pots) is told by the see-through value of the vertex colour: SLOTS below, times 17 of 255.
- Each piece is made three times, ever lighter: near, from about 25 m, from about 60 m. They lie in the .glb as three surfaces; godot/kit/props/plants/plants_import.gd
  joins them into one mesh with Godot's own table of lighter versions (Godot's automatic ones would delete the cards: claude/engine-facts.md).
Pivots: loose pots bottom centre; clusters and wall pieces on the wall face; fitted pieces as told under "placing" in the manifest."""
import json
import math
import os
import random
import struct
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
GODOT = os.path.join(HERE, "../../../godot")
DIR = os.path.join(GODOT, "kit/props/plants")
MANIFEST = os.path.join(GODOT, "data/kit_plants.json")
CELLS = json.load(open(os.path.join(DIR, "plants_atlas.json")))["cells"]
SLOTS = {"": 0, "FlowerRed": 1, "FlowerPink": 2, "solid": 3, "Terracotta": 4, "TerracottaAged": 5, "PotBlue": 6, "PotGreen": 7, "PotYellow": 8, "PotWhite": 9}
FREE = 1 - 2 * 9 / 256.0                     # the share of a cell its thing fills (plants_tex.py PAD)
TAU = 2 * math.pi
V = lambda *a: np.array(a, float)
UP = V(0, 0, 1)

SILL_OW = {"760": 0.38, "1000": 0.50}        # window opening half-widths (godot/data/kit.json)
BALC = {"1720": 0.86, "2200": 1.10}          # balcony slab half-widths
BALC_DEPTH, BALC_FLOOR, RAIL_H = 0.82, 0.05, 1.0
STEP_H, STEP_D = 0.16, 0.33


def unit(v):
    return v / max(1e-9, float(np.linalg.norm(v)))


def across(n, hint):
    """The direction nearest to hint that lies in the plane of n."""
    y = hint - n * float(hint @ n)
    if np.linalg.norm(y) < 1e-4:
        y = np.cross(n, V(1, 0.3, 0.2))
    return unit(y)


class At:
    """A place and a turn about the upright."""
    def __init__(s, x=0.0, y=0.0, z=0.0, turn=0.0):
        s.o = V(x, y, z); a = math.radians(turn); s.c, s.s = math.cos(a), math.sin(a)

    def p(s, q):
        return s.o + s.d(q)

    def d(s, q):
        return V(s.c * q[0] - s.s * q[1], s.s * q[0] + s.c * q[1], q[2])

    def up(s, z, x=0.0, y=0.0):
        n = At(); n.o = s.p(V(x, y, z)); n.c, n.s = s.c, s.s
        return n


class Build:
    """One piece at one level of detail (0 near, 1 farther, 2 far)."""
    def __init__(s, lod):
        s.lod = lod; s.v, s.n, s.t, s.c, s.f = [], [], [], [], []
        s.domes = []                          # the heads of leaves: they shade what is below
        s.pots = []                           # the vertices of pots, to be shaded at the end

    def add(s, vs, ns, uv, cs, fs, slot):
        b = len(s.v); a = SLOTS[slot] * 17 / 255.0
        s.v += list(vs); s.n += [unit(q) for q in ns]; s.t += list(uv)
        s.c += [(float(q), float(q), float(q), a) if np.isscalar(q) else (q[0], q[1], q[2], a) for q in cs]
        s.f += [tuple(b + i for i in q) for q in fs]
        return b

    def uv(s, cell, x, y):
        """x from the left, y up from the foot of the cell, both 0 to 1"""
        c = CELLS[cell]["at"]
        return (c[0] + x * c[2], c[1] + (1 - y) * c[3])

    def card(s, cell, at, along, face, long, tint=1.0, slot="", bend=0.0, middle=False, round_=None, soft=0.65, simple=False, wide=1.0):
        """A leaf or a flower. at: its foot (middle: its middle); along: where the tip points; face: which way it looks. bend: how far the tip sinks (share of its length).
        round_: the middle of the plant: the light falls on the card as on a round head of leaves."""
        n = unit(face); y = across(n, along); x = np.cross(y, n); k = long / FREE
        rows = CELLS[cell]["rows"]
        if simple:
            l, r = min(q[1] for q in rows), max(q[2] for q in rows); rows = [[rows[0][0], l, r], [rows[2][0], l, r]]
        h0 = 0.5 if middle else (1 - FREE) / 2
        vs, uv = [], []
        for h, l, r in rows:
            q = h - h0; down = bend * long * ((q * k / long) ** 2)
            for u in (l, r):
                vs.append(at + x * (u - 0.5) * k * wide + y * q * k - n * down); uv.append(s.uv(cell, u, h))
        ns = []
        for p in vs:
            m = n if n[2] > -0.2 else -n
            ns.append(m if round_ is None else unit(p - round_) * soft + m * (1 - soft) + UP * 0.25)
        s.add(vs, ns, uv, [tint] * len(vs), [(0, 1, 3), (0, 3, 2)] + ([(2, 3, 5), (2, 5, 4)] if len(rows) == 3 else []), slot)

    def leaf(s, cell, foot, yaw, lean, long, curl=1.0, cup=0.3, tint=1.0, dark=0.6, round_=None, soft=0.45, wide=1.0):
        """A large leaf of its own (vegetables): it leaves its foot at the angle `lean` (from the level) towards `yaw` and turns over by `curl` up to its tip; cup: how far its edges stand up; dark: its foot."""
        R = CELLS[cell]["rows"]; k = long / FREE; d = V(math.cos(yaw), math.sin(yaw), 0); x = V(-d[1], d[0], 0)
        mid = [(R[1][q] + R[2][q]) / 2 for q in range(3)]; rows = [[R[0], R[1], mid, R[2]], [R[0], R[1], R[2]], [R[0], R[2]]][s.lod]
        if s.lod == 2:
            l, r = min(q[1] for q in R), max(q[2] for q in R); rows = [[R[0][0], l, r], [R[2][0], l, r]]
        cols = [(0, 0.5, 1), (0, 1), (0, 1)][s.lod]; vs, ns, uv, cs, fs = [], [], [], [], []; p = np.array(foot, float); h0 = rows[0][0]; c = len(cols)
        for h, l, r in rows:
            u = (h - R[0][0]) / (R[2][0] - R[0][0]); a = lean - curl * u; step = (h - h0) * k; b = lean - curl * max(0, u - 0.5 * (h - h0) / (R[2][0] - R[0][0]))
            p = p + (d * math.cos(b) + UP * math.sin(b)) * step; h0 = h; n = UP * math.cos(a) - d * math.sin(a); w = (r - l) * k * wide
            for q in cols:
                e = abs(q - 0.5) * 2; at = p + x * (l + (r - l) * q - 0.5) * k * wide + n * cup * w * 0.5 * e * e
                m = unit(n - x * (q - 0.5) * 2 * cup); vs.append(at); ns.append(m if round_ is None else unit(unit(at - round_) * soft + m * (1 - soft) + UP * 0.15)); uv.append(s.uv(cell, l + (r - l) * q, h))
                g = dark + (1 - dark) * min(1, u * 1.7); cs.append(tuple(min(1, g * t) for t in (tint if isinstance(tint, tuple) else (tint,) * 3)))
        for j in range(len(rows) - 1):
            for i in range(c - 1):
                q = j * c + i; fs += [(q, q + 1, q + c + 1), (q, q + c + 1, q + c)]
        s.add(vs, ns, uv, cs, fs, "")

    def fruit(s, cell, at, r, segs, rings, tint=1.0, above=False, flat=1.0, turn=0.0):
        """A round fruit with its picture laid on from the front and from behind (above: from above)."""
        vs, ns, uv, cs, fs = [], [], [], [], []
        for j in range(rings + 1):
            a = math.pi * j / rings
            for i in range(segs):
                b = TAU * i / segs + turn; d = V(math.sin(a) * math.cos(b), math.sin(a) * math.sin(b), math.cos(a)); X = d[0] * math.cos(turn) + d[1] * math.sin(turn); Y = d[1] if above else d[2]
                vs.append(at + V(d[0] * r, d[1] * r, d[2] * r * flat)); ns.append(d); uv.append(s.uv(cell, 0.5 + 0.40 * (d[0] if above else X), 0.45 + 0.40 * Y)); cs.append(tint * (0.7 + 0.3 * (d[2] * 0.5 + 0.5)))
        for j in range(rings):
            for i in range(segs):
                q, w = j * segs + i, j * segs + (i + 1) % segs
                if j > 0:
                    fs.append((q, w + segs, w))
                if j < rings - 1:
                    fs.append((q, q + segs, w + segs))
        s.add(vs, ns, uv, cs, fs, "solid")

    def ball(s, cell, at, r, segs, rings, tint=1.0, slot="solid", low=-1.0, turn=None, tile=1.0):
        """A round body (r = its three half-sizes), from the height `low` (-1 = its foot, 0 = its waist) up. turn: 3 directions."""
        X, Y, Z = turn or (V(1, 0, 0), V(0, 1, 0), UP)
        vs, ns, uv, cs, fs = [], [], [], [], []
        for j in range(rings + 1):
            a = math.pi / 2 - (math.pi / 2 - math.asin(max(-1, low))) * j / rings
            for i in range(segs + 1):
                b = TAU * i / segs; d = V(math.cos(a) * math.cos(b), math.cos(a) * math.sin(b), math.sin(a))
                vs.append(at + X * d[0] * r[0] + Y * d[1] * r[1] + Z * d[2] * r[2]); ns.append(X * d[0] / r[0] + Y * d[1] / r[1] + Z * d[2] / r[2])
                uv.append(s.uv(cell, 0.02 + 0.96 * abs(2 * i / segs - 1) * tile, 0.02 + 0.96 * (d[2] * 0.5 + 0.5) * tile)); cs.append(tint * (0.72 + 0.28 * (d[2] * 0.5 + 0.5)))
        w = segs + 1
        for j in range(rings):
            for i in range(segs):
                q = j * w + i
                if j > 0:
                    fs.append((q, q + w + 1, q + 1))
                if j < rings - 1 or low > -0.99:
                    fs.append((q, q + w, q + w + 1))
        s.add(vs, ns, uv, cs, fs, slot)

    def tube(s, cell, pts, radii, segs, tint=1.0):
        vs, ns, uv, cs, fs = [], [], [], [], []
        for j, p in enumerate(pts):
            t = unit(pts[min(j + 1, len(pts) - 1)] - pts[max(j - 1, 0)]); a = across(t, V(1, 0.2, 0)); b = np.cross(t, a)
            for i in range(segs + 1):
                d = a * math.cos(TAU * i / segs) + b * math.sin(TAU * i / segs)
                vs.append(p + d * radii[j]); ns.append(d); uv.append(s.uv(cell, 0.03 + 0.5 * i / segs, 0.03 + 0.94 * j / (len(pts) - 1))); cs.append(tint)
        w = segs + 1
        for j in range(len(pts) - 1):
            for i in range(segs):
                q = j * w + i; fs += [(q, q + 1, q + w + 1), (q, q + w + 1, q + w)]
        s.add(vs, ns, uv, cs, fs, "solid")

    def ribbon(s, cell, pts, wide, face, tint=0.8):
        """A stalk: a narrow strip, turned to `face`."""
        vs, ns, uv, cs, fs = [], [], [], [], []
        for j, p in enumerate(pts):
            t = unit(pts[min(j + 1, len(pts) - 1)] - pts[max(j - 1, 0)]); x = np.cross(t, unit(face)); x = unit(x if np.linalg.norm(x) > 1e-3 else np.cross(t, V(1, 0, 0)))
            for q in (-1, 1):
                vs.append(p + x * wide * 0.5 * q); ns.append(face + UP * 0.3); uv.append(s.uv(cell, 0.5 + 0.1 * q, 0.1 + 0.8 * j / (len(pts) - 1))); cs.append(tint)
            if j:
                b = 2 * j; fs += [(b - 2, b - 1, b + 1), (b - 2, b + 1, b)]
        s.add(vs, ns, uv, cs, fs, "solid")

    def box(s, cell, lo, hi, slot="solid", tint=1.0, m=None, skip=()):
        m = m or At(); lo, hi = np.array(lo, float), np.array(hi, float); d = hi - lo
        for name, n, a, b in (("front", V(0, -1, 0), 0, 2), ("back", V(0, 1, 0), 0, 2), ("left", V(-1, 0, 0), 1, 2), ("right", V(1, 0, 0), 1, 2), ("top", V(0, 0, 1), 0, 1), ("under", V(0, 0, -1), 0, 1)):
            if name in skip:
                continue
            k = int(np.argmax(np.abs(n))); vs, uv = [], []
            for q, r in ((0, 0), (1, 0), (1, 1), (0, 1)):
                p = lo.copy(); p[a] += q * d[a]; p[b] += r * d[b]; p[k] = hi[k] if n[k] > 0 else lo[k]
                vs.append(m.p(p)); uv.append(s.uv(cell, 0.05 + 0.9 * q * min(1, d[a] / 0.5), 0.05 + 0.9 * r * min(1, d[b] / 0.5)))
            fs = [(0, 1, 2), (0, 2, 3)]
            if np.cross(vs[1] - vs[0], vs[2] - vs[0]) @ m.d(n) < 0:
                fs = [(0, 2, 1), (0, 3, 2)]
            s.add(vs, [m.d(n)] * 4, uv, [tint] * 4, fs, slot)

    def shade_pots(s):
        """What hangs over a pot and the ground it stands on make it darker there."""
        for a, b, foot in s.pots:
            for i in range(a, b):
                p = s.v[i]; k = 1 - 0.30 * math.exp(-max(0.0, p[2] - foot) / 0.04)
                for c, rx, h in s.domes:
                    d = (p - c) / V(rx, rx, h); r = float(np.linalg.norm(d))
                    if p[2] < c[2] + h * 0.3 and r < 2.6:
                        k *= 1 - 0.42 * math.exp(-max(0.0, r - 0.75) * 2.4)
                q = s.c[i]; s.c[i] = (q[0] * k, q[1] * k, q[2] * k, q[3])


# ---------------------------------------------------------------- pots
# (share of the radius, share of the height); groups are smooth inside and have an edge between them. rim: which groups are rim. soil: (height, radius)
POTS = {
    "classic": dict(high=1.75, body=[(0.60, 0), (0.77, 0.40), (0.92, 0.80)], rim=[[(0.92, 0.80), (1.02, 0.81)], [(1.02, 0.81), (1.03, 0.97)], [(1.03, 0.97), (0.99, 1.0), (0.90, 1.0)], [(0.90, 1.0), (0.88, 0.90)]], soil=(0.92, 0.89)),
    "thick": dict(high=1.75, body=[(0.62, 0), (0.725, 0.25), (0.835, 0.52), (0.94, 0.77)], rim=[[(0.94, 0.77), (1.03, 0.782)], [(1.03, 0.782), (1.065, 0.815), (1.065, 0.93)], [(1.065, 0.93), (1.045, 0.98), (0.98, 1.0), (0.895, 0.985)], [(0.895, 0.985), (0.86, 0.86)]], soil=(0.88, 0.875)),
    "bowl": dict(high=1.0, body=[(0.45, 0), (0.52, 0.05), (0.80, 0.38), (0.96, 0.78)], rim=[[(0.96, 0.78), (1.03, 0.84), (1.03, 0.97)], [(1.03, 0.97), (0.98, 1.0), (0.92, 1.0)], [(0.92, 1.0), (0.90, 0.86)]], soil=(0.88, 0.91)),
    "urn": dict(high=2.3, body=[(0.42, 0), (0.50, 0.05), (0.44, 0.09), (0.70, 0.28), (0.93, 0.48), (1.0, 0.62), (0.94, 0.75), (0.73, 0.89)], rim=[[(0.73, 0.89), (0.87, 0.95), (0.87, 0.99)], [(0.87, 0.99), (0.75, 1.0)], [(0.75, 1.0), (0.71, 0.93)]], soil=(0.94, 0.72)),
    "jar": dict(high=2.0, body=[(0.68, 0), (0.83, 0.25), (0.93, 0.45), (0.98, 0.84)], rim=[[(0.98, 0.84), (1.04, 0.86)], [(1.04, 0.86), (1.04, 0.97)], [(1.04, 0.97), (0.99, 1.0), (0.91, 1.0)], [(0.91, 1.0), (0.89, 0.90)]], soil=(0.92, 0.90)),
    "belly": dict(high=1.6, body=[(0.50, 0), (0.76, 0.17), (0.92, 0.34), (1.0, 0.55), (0.93, 0.76), (0.80, 0.89)], rim=[[(0.80, 0.89), (0.87, 0.94), (0.87, 0.99)], [(0.87, 0.99), (0.76, 1.0)], [(0.76, 1.0), (0.74, 0.92)]], soil=(0.94, 0.75)),
}


def lathe(b, at, prof, segs, slot, cell, v0, v1, tint=1.0):
    """A ring wall turned round the upright. v0, v1: the heights of the skin at its first and last row."""
    ln = [0.0]
    for p, q in zip(prof, prof[1:]):
        ln.append(ln[-1] + math.hypot(q[0] - p[0], q[1] - p[1]))
    vs, ns, uv, cs, fs = [], [], [], [], []
    for j, (r, z) in enumerate(prof):
        a, c = prof[max(0, j - 1)], prof[min(len(prof) - 1, j + 1)]; dr, dz = c[0] - a[0], c[1] - a[1]
        for i in range(segs + 1):
            t = TAU * i / segs; o = V(math.cos(t), math.sin(t), 0)
            vs.append(at.p(o * r + UP * z)); ns.append(at.d(o * dz - UP * dr)); uv.append(b.uv(cell, 0.004 + 0.992 * i / segs, v0 + (v1 - v0) * ln[j] / max(ln[-1], 1e-6))); cs.append(tint)
    w = segs + 1
    for j in range(len(prof) - 1):
        for i in range(segs):
            q = j * w + i; fs += [(q, q + 1, q + w + 1), (q, q + w + 1, q + w)]
    b.add(vs, ns, uv, cs, fs, slot)


def disc(b, at, z, r, segs, cell, slot="solid", tint=0.8, under=False):
    vs = [at.p(V(0, 0, z))] + [at.p(V(r * math.cos(TAU * i / segs), r * math.sin(TAU * i / segs), z)) for i in range(segs)]
    uv = [b.uv(cell, 0.5, 0.5)] + [b.uv(cell, 0.5 + 0.45 * math.cos(TAU * i / segs), 0.5 + 0.45 * math.sin(TAU * i / segs)) for i in range(segs)]
    b.add(vs, [-UP if under else UP] * len(vs), uv, [tint] * len(vs), [(0, (i + 1) % segs + 1, i + 1) if under else (0, i + 1, (i + 1) % segs + 1) for i in range(segs)], slot)


def pot(b, m, kind="classic", r=0.15, h=None, mat="Terracotta", rim=None, band=None, segs=14, saucer=False, under=False):
    """A pot standing at m. Returns the place of the middle of its soil and the soil's radius."""
    S = POTS[kind]; h = h or S["high"] * r; segs = [segs, 9, 6][b.lod]; z0 = 0.0; a = len(b.v)
    glazed = mat.startswith("Pot")
    skin = lambda q: "glaze" if q.startswith("Pot") else ("clay_old" if q == "TerracottaAged" else "clay")
    if saucer:
        z0 = 0.012; q = "Terracotta" if glazed else mat
        if b.lod < 2:
            lathe(b, m, [(0.70 * r, 0), (0.84 * r, 0.022)], segs, q, skin(q), 0.75, 0.97)
            lathe(b, m, [(0.84 * r, 0.022), (0.66 * r, 0.014)], segs, q, skin(q), 0.97, 0.9)
    mm = m.up(z0); P = lambda L: [(x * r, y * h) for x, y in L]
    body = S["body"]
    if b.lod == 1:
        body = [body[0]] + body[1:-1][::2] + [body[-1]]
    elif b.lod == 2:
        body = [body[0], max(body, key=lambda q: q[0]), body[-1]] if kind in ("urn", "belly", "jar") else [body[0], body[-1]]
    lathe(b, mm, P(body), segs, mat, skin(mat), 0.01, 0.73)
    rm = rim or mat; at = 0.76
    if b.lod == 2:
        lathe(b, mm, P([S["rim"][-2][0], S["rim"][-1][1]]) if False else P([body[-1], (S["rim"][-2][0][0], 1.0)]), segs, rm, skin(rm), 0.76, 0.97)
    else:
        for k, g in enumerate(S["rim"]):
            if b.lod == 1 and k == len(S["rim"]) - 1:
                continue
            under_rim = len(S["rim"]) == 4 and k == 0
            lathe(b, mm, P(g), segs, rm, skin(rm), *((0.735, 0.76) if under_rim else (0.96, 0.99) if k == len(S["rim"]) - 2 else (0.97, 0.80) if k == len(S["rim"]) - 1 else (0.765, 0.96)), tint=0.62 if under_rim else 0.75 if k == len(S["rim"]) - 1 else 1.0)
    if band and b.lod < 2:                    # a painted or raised band round the widest part
        L = S["body"]; j = max(range(len(L)), key=lambda i: L[i][0]); zc = min(L[j][1], 0.58); r0 = L[0][0]
        for (ra, za), (rb, zb) in zip(L, L[1:]):
            if za <= zc <= zb and zb > za:
                r0 = ra + (rb - ra) * (zc - za) / (zb - za)
        lathe(b, mm, [(r0 * r * 0.985, zc * h - 0.045 * h), (r0 * r + 0.007, zc * h - 0.02 * h), (r0 * r + 0.007, zc * h + 0.015 * h), (r0 * r * 0.985, zc * h + 0.035 * h)][:: (1 if b.lod == 0 else 1)], segs, band, skin(band), 0.45, 0.60)
    if under and b.lod < 2:
        disc(b, mm, 0.0, S["body"][0][0] * r, segs, "soil", under=True, tint=1.0)
    sz, sr = S["soil"]
    disc(b, mm, sz * h if b.lod < 2 else 0.985 * h, (sr if b.lod < 2 else S["rim"][-2][0][0]) * r, segs, "soil")
    b.pots.append((a, len(b.v), m.o[2]))
    return mm.up(sz * h), sr * r


def trough(b, m, length, width, height, mat="Terracotta"):
    """A clay box centred on m, its foot at m. Returns the place of the middle of its soil."""
    a = len(b.v); L, W, H = length / 2, width / 2, height; cell = "clay_old" if mat == "TerracottaAged" else "clay"

    def wall(pts, n, v0, v1, tint=1.0):       # one side: foot left, foot right, head right, head left
        l = np.linalg.norm(pts[1] - pts[0]); u = min(0.99, l / 1.0)
        b.add([m.p(p) for p in pts], [m.d(n)] * 4, [b.uv(cell, 0.005, v0), b.uv(cell, u, v0), b.uv(cell, u, v1), b.uv(cell, 0.005, v1)], [tint] * 4, [(0, 1, 2), (0, 2, 3)], mat)

    def ring(l0, w0, z0, l1, w1, z1, v0, v1, tint=1.0, inward=False):
        c = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
        for i, n in enumerate((V(0, -1, 0), V(1, 0, 0), V(0, 1, 0), V(-1, 0, 0))):
            p, q = c[i], c[(i + 1) % 4]
            pts = [V(p[0] * l0, p[1] * w0, z0), V(q[0] * l0, q[1] * w0, z0), V(q[0] * l1, q[1] * w1, z1), V(p[0] * l1, p[1] * w1, z1)]
            if inward:
                pts = [pts[1], pts[0], pts[3], pts[2]]; n = -n
            wall(pts, n if abs(z1 - z0) > 0.006 else UP * (1 if z1 > z0 or l1 < l0 else -1), v0, v1, tint)

    ring(L - 0.025, W - 0.025, 0, L - 0.003, W - 0.003, H - 0.047, 0.34, 0.62)
    ring(L - 0.003, W - 0.003, H - 0.047, L + 0.012, W + 0.012, H - 0.047, 0.735, 0.75, 0.6) if b.lod < 2 else None
    ring(L + 0.012, W + 0.012, H - 0.047, L + 0.012, W + 0.012, H, 0.80, 0.93)
    if b.lod < 2:
        ring(L + 0.012, W + 0.012, H, L - 0.018, W - 0.018, H + 0.001, 0.96, 0.99)
        ring(L - 0.018, W - 0.018, H - 0.04, L - 0.018, W - 0.018, H, 0.85, 0.97, 0.7, inward=True)
        b.box("soil", (-L + 0.025, -W + 0.025, -0.0005), (L - 0.025, W - 0.025, 0.0), tint=1.1, m=m, skip=("front", "back", "left", "right", "top"))
    z = H - 0.03 if b.lod < 2 else H - 0.003
    b.box("soil", (-L + 0.0, -W + 0.0, z - 0.01), (L, W, z), tint=0.8, m=m, skip=("front", "back", "left", "right", "under"))
    b.pots.append((a, len(b.v), -99.0))
    return m.up(H - 0.03)


# ---------------------------------------------------------------- plants (m = middle of the soil, sr = its radius)
def spread(n, low, high, r):
    """n directions evenly over a round head, from the height `low` to `high` (-1 to 1)."""
    o = r.uniform(0, TAU)
    for i in range(n):
        z = high - (high - low) * (i + 0.5) / n; a = o + i * 2.39996 + r.uniform(-0.25, 0.25); z = min(high, max(low, z + r.uniform(-0.5, 0.5) * (high - low) / max(n, 1) ** 0.5)); q = math.sqrt(max(0.0, 1 - z * z))
        yield V(q * math.cos(a), q * math.sin(a), z)


def jit(r, k):
    return V(r.uniform(-k, k), r.uniform(-k, k), r.uniform(-k, k))


def tone(r, k, warm=0.05):
    """A shade, now and then a little warmer or cooler."""
    w = r.uniform(-warm, warm); return (min(1, k * (1 + w)), min(1, k), min(1, k * (1 - w)))


def head(b, m, rx, h, cell="mass", dark=0.62, low=-0.15, size=0.70):
    """The dark leafy middle of a plant: nothing is seen through it."""
    b.ball(cell, m.o, (rx * size, rx * size, h * size), [9, 7, 6][b.lod], [3, 2, 2][b.lod], tint=dark, low=low)
    b.domes.append((m.o, rx, h))


def leaves(b, r, m, rx, h, n, cell, long, low=-0.2, high=1.0, many=None, droop=0.55, face_up=0.35, bend=0.22, slot="", dark=0.55, shell=(0.62, 1.0), tint=1.0, wide=1.0):
    """Leaves over a round head, those deeper in darker."""
    mid = m.o + UP * h * 0.15
    if b.lod:
        use = many if many and b.lod == 2 else cell
        n = max(4, int(n * (0.42 if b.lod == 1 else 0.10 if many else 0.18))); long *= 1.42 if b.lod == 1 else (2.9 if many else 2.1); cell = use
        shell = (0.72, 0.95) if b.lod == 1 else (0.72, 0.8)
    for d in spread(n, low, high, r):
        u = r.random() ** 0.6; t = shell[0] + (shell[1] - shell[0]) * u; at = V(d[0] * rx * t, d[1] * rx * t, d[2] * h * t)
        face = d + UP * face_up + jit(r, 0.38); along = V(d[0], d[1], -droop) + jit(r, 0.45)
        y = across(unit(face), along)
        k = (dark + (1 - dark) * u) * (0.80 + 0.20 * (d[2] * 0.5 + 0.5)) * r.uniform(0.88, 1.05)
        l = long * r.uniform(0.78, 1.18)
        b.card(cell, m.o + at - y * l * 0.42, along, face, l, tint=tuple(q * tint for q in tone(r, k)), slot=slot, bend=bend * r.uniform(0.5, 1.4), round_=mid, simple=b.lod > 0, wide=wide)


# what a flower is called in the lists -> (its picture, its slot, many of them in one picture for far off, that slot, a colour laid over the many)
FLOWERS = {
    "FlowerPink": ("petunia_house", "FlowerPink", "many_petunia", "FlowerPink", 1.0), "FlowerRed": ("petunia_house", "FlowerRed", "many_petunia", "FlowerRed", 1.0),
    "FlowerPurple": ("petunia_purple", "", "many_petunia", "", (0.64, 0.50, 0.88)), "FlowerWhite": ("petunia_white", "", "many_petunia", "", 0.98), "FlowerYellow": ("marigold", "", "many_marigold", "", 1.0),
    "SmallPink": ("small_house", "FlowerPink", "many_small", "FlowerPink", 1.0), "SmallRed": ("small_house", "FlowerRed", "many_small", "FlowerRed", 1.0),
    "SmallLilac": ("small_lilac", "", "many_small", "", (0.72, 0.62, 0.93)), "SmallWhite": ("small_white", "", "many_small", "", 0.98), "Daisy": ("daisy", "", "many_daisy", "", 1.0)}


def bloom(b, r, at, face, size, kind, round_, k=None):
    cell, slot, many, slot2, over = FLOWERS[kind]; k = k or r.uniform(0.84, 1.0)
    if b.lod == 2:
        cell, slot = many, slot2; t = tuple(min(1, k * q) for q in (over if isinstance(over, tuple) else (over,) * 3))
    else:
        t = k
    b.card(cell, at, jit(r, 1.0) + V(0, 0, 0.01), face, size, tint=t, slot=slot, bend=0.35, middle=True, round_=round_, soft=0.45, simple=b.lod > 0)


def blooms(b, r, m, rx, h, n, kinds, size, low=0.0, lift=1.04, side=None):
    """Flowers sitting on the outside of a head of leaves. side: the way they like to look."""
    if b.lod:
        n = max(3, round(n * (0.5 if b.lod == 1 else 0.17))); size *= 1.32 if b.lod == 1 else 2.5; low += 0.1 if b.lod == 2 else 0
    k = 0; mid = m.o + UP * h * 0.1; order = [kinds[i % len(kinds)] for i in range(n)]; r.shuffle(order)
    for d in spread(n, low, 0.98, r):
        if side is not None and d[0] * side[0] + d[1] * side[1] < -0.25:
            d = V(d[0] * 0.5 - side[0] * -0.4, d[1] * 0.5 - side[1] * -0.4, d[2]); d = unit(d)
        q = lift * (1 if b.lod < 2 else 0.86) + r.uniform(-0.04, 0.05)
        bloom(b, r, m.o + V(d[0] * rx, d[1] * rx, d[2] * h) * q, d + jit(r, 0.28) + UP * 0.12, size * r.uniform(0.82, 1.15), order[k], mid); k += 1


def umbels(b, r, m, rx, h, n, slot, size):
    """The heads of a geranium: a ball of little flowers on a stalk above the leaves."""
    for i in range(n):
        a = TAU * (i + r.uniform(-0.3, 0.3)) / n; z = r.uniform(0.35, 0.95) if n > 1 else 0.9; q = math.sqrt(1 - z * z); d = V(q * math.cos(a), q * math.sin(a), z)
        foot = m.o + V(d[0] * rx, d[1] * rx, d[2] * h) * 0.6; top = m.o + V(d[0] * rx, d[1] * rx, d[2] * h) * r.uniform(1.10, 1.30) + UP * 0.02; s = size * r.uniform(0.85, 1.12); k = r.uniform(0.86, 1.0)
        out = unit(V(d[0], d[1], 0.2))
        if b.lod < 2:
            b.ribbon("cactus", [foot, top], 0.007 if b.lod == 0 else 0.009, out, tint=0.85)
            if b.lod == 0:
                b.ribbon("cactus", [foot, top], 0.007, V(out[1], -out[0], 0), tint=0.8)
        up = unit(top - foot); x = across(up, V(math.cos(a + 0.7), math.sin(a + 0.7), 0)); y = np.cross(up, x); at = top + up * s * 0.25
        if b.lod == 2:
            for w in (x, y):
                b.card("head_house", at, up, w, s * 1.05, tint=k, slot=slot, middle=True, round_=at - up * s, simple=True)
            continue
        look = [(up * 0.85 + out * 0.4, 0.30, 1.0)] + [((x * math.cos(t) + y * math.sin(t)) * 0.95 + up * 0.35, 0.26, 0.86) for t in ([0.5, 2.6, 4.7] if b.lod == 0 else [0.5 + math.pi * i % 2])]
        for f, off, big in look:                                             # little bunches side by side, looking out all round
            f = unit(f); b.card("head_house", at + f * s * off, jit(r, 1.0), f, s * big, tint=k * (1.0 if f @ up > 0.6 else 0.9), slot=slot, bend=0.55, middle=True, round_=at - up * s * 0.3, soft=0.6, simple=b.lod > 0)


def trail(b, r, m, start, out, length, cell="petunia", long=0.07, flowers=None, fsize=0.06, floor=None, wall_y=None, many="many_leaves", chance=0.6):
    """A hanging strand: over the rim, then down. floor: the lowest height below m; wall_y: how far back it may go."""
    pos = V(*start); o = unit(V(out[0], out[1], 0)); v = o * 0.30 + UP * 0.25; pts = [pos.copy()]; n = max(2, int(length / 0.045))
    for i in range(n):
        v[2] -= 0.3; v += jit(r, 0.1); v[0] *= 0.82; v[1] *= 0.82; pos = pos + unit(v) * 0.045
        if floor is not None and pos[2] < floor:
            pos[2] = floor; v[2] = 0
        if wall_y is not None and pos[1] > wall_y:
            pos[1] = wall_y
        pts.append(pos.copy())
    W = [m.p(p) for p in pts]; od = m.d(o); mid = m.o - UP * 0.1
    if b.lod == 2:
        a, z = W[1], W[-1]; l = float(np.linalg.norm(z - a)) + 0.06
        b.card(many, a - UP * -0.03, z - a, od, l, tint=0.85, round_=mid - od * 0.1, soft=0.5, simple=True, wide=min(1.0, 0.17 / l))
        if flowers:
            bloom(b, r, W[len(W) // 2] + od * 0.03, od + UP * 0.2, min(0.16, l * 0.6), flowers[0], mid)
        return
    b.ribbon("cactus", W[::2] + W[-1:] if len(W) > 4 else W, 0.006 if b.lod == 0 else 0.010, od, tint=0.7)
    step = 1 if b.lod == 0 else 2
    for i in range(1, len(W), step):
        u = i / (len(W) - 1)
        for q in range(2 if b.lod == 0 else 1):
            sd = V(-od[1], od[0], 0) * (1 if (i + q) % 2 else -1)
            b.card(cell, W[i] + jit(r, 0.006), sd * 0.8 - UP * 0.9 + od * 0.35 + jit(r, 0.35), od + UP * 0.4 + jit(r, 0.35), long * (1.2 - 0.4 * u) * r.uniform(0.85, 1.2) * (1.35 if b.lod else 1), tint=tone(r, r.uniform(0.75, 1.0)), bend=0.25, round_=mid - od * 0.1, soft=0.5, simple=b.lod > 0)
        if flowers and r.random() < chance * (1 if b.lod == 0 else 0.75):
            bloom(b, r, W[i] + od * 0.022 + jit(r, 0.012), od + jit(r, 0.4) + UP * 0.3, fsize * r.uniform(0.85, 1.15) * (1.25 if b.lod else 1), r.choice(flowers), mid - od * 0.1)


def around(m, i, n, r, sr, side):
    a = TAU * (i + r.uniform(-0.3, 0.3)) / n; o = [math.cos(a), math.sin(a)]
    if side is not None and o[0] * side[0] + o[1] * side[1] < 0:
        o = [o[0] + 1.6 * side[0], o[1] + 1.6 * side[1]]
    q = unit(V(o[0], o[1], 0)); return (q[0] * sr * 0.85, q[1] * sr * 0.85, 0.02), (q[0], q[1])


def geranium(b, r, m, sr, fl="FlowerRed", big=1.0):
    rx, h = sr * 1.42 * big, sr * 1.45 * big + 0.03
    head(b, m, rx, h)
    leaves(b, r, m, rx * 0.96, h, int(26 + 250 * sr * big), "geranium", 0.078 + 0.22 * sr, low=-0.28, many="many_geranium", droop=0.35, face_up=0.6, bend=0.18, shell=(0.66, 1.0))
    umbels(b, r, m, rx, h, 3 + int(22 * sr * big), fl, 0.062 + 0.17 * sr)


def mound(b, r, m, sr, fls=("FlowerPink",), trails=0, tlen=0.35, big=1.0, size=0.075, floor=None, wall_y=None, side=None, cell="petunia", many="many_leaves", long=0.085, more=1.0):
    rx, h = sr * 1.36 * big, sr * 1.25 * big + 0.04
    head(b, m, rx, h)
    leaves(b, r, m, rx, h, int((22 + 160 * sr * big + 500 * (sr * big) ** 2) * more), cell, long, low=-0.25, many=many)
    blooms(b, r, m, rx, h, int(13 + 140 * sr * big + 1000 * (sr * big) ** 2), fls, size, low=-0.12, side=side)
    for i in range(trails):
        s, o = around(m, i, trails, r, sr, side)
        trail(b, r, m, s, o, tlen * r.uniform(0.6, 1.15), flowers=fls, fsize=size * 0.86, floor=floor, wall_y=wall_y)


def marguerite(b, r, m, sr, big=1.0):
    rx, h = sr * 1.46 * big, sr * 1.55 * big + 0.04
    head(b, m, rx, h, cell="mass_grey", dark=0.75)
    leaves(b, r, m, rx, h, int(24 + 200 * sr * big), "marguerite", 0.10, low=-0.25, bend=0.3, many="marguerite")
    blooms(b, r, m, rx, h, int(16 + 170 * sr * big + 800 * (sr * big) ** 2), ("Daisy",), 0.078, low=-0.1, lift=1.07)


def marigold(b, r, m, sr):
    mound(b, r, m, sr, ("FlowerYellow",), big=1.05, size=0.085, cell="marigold_leaf", many="marigold_leaf", long=0.105, more=0.8)


def basil(b, r, m, sr):
    rx, h = sr * 1.25, sr * 2.0 + 0.05
    head(b, m, rx * 0.92, h * 0.92, dark=0.85)
    leaves(b, r, m, rx, h, int(16 + 150 * sr), "basil_sprig", 0.10 + 0.2 * sr, low=-0.1, droop=-0.35, face_up=0.5, bend=0.15, many="basil_sprig", dark=0.7)
    leaves(b, r, m, rx, h, int(8 + 90 * sr), "basil", 0.055 + 0.15 * sr, low=-0.2, many=None, dark=0.75) if b.lod == 0 else None


def sprigs(b, r, m, sr, n, lo, hi, cell, lean=0.6, wide=1.0):
    if b.lod:
        n = max(4, int(n * (0.45 if b.lod == 1 else 0.2))); wide *= 1.5 if b.lod == 1 else 2.4
    for i in range(n):
        a = i * 2.39996 + r.uniform(-0.3, 0.3); q = math.sqrt((i + 0.5) / n); rr = sr * 0.82 * q; o = V(math.cos(a), math.sin(a), 0)
        d = UP + o * q * lean + jit(r, 0.12); w = r.uniform(0, TAU); long = r.uniform(lo, hi)
        k = r.uniform(0.78, 1.0) * (0.72 + 0.28 * q)
        b.card(cell, m.p(o * rr) - UP * 0.012, m.d(d), V(math.cos(w), math.sin(w), 0.15) * 0.8 + m.d(o) * 0.9, long, tint=tone(r, k, 0.03), bend=0.12 * r.uniform(-0.4, 1.4), round_=m.o - UP * 0.05, soft=0.55, simple=b.lod > 0, wide=wide)


def rosemary(b, r, m, sr):
    b.ball("mass_grey", m.o, (sr * 0.86, sr * 0.86, 0.11 + sr * 0.35), [8, 6, 5][b.lod], 2, tint=0.75, low=0.0); b.domes.append((m.o, sr, 0.15))
    sprigs(b, r, m, sr, int(22 + 200 * sr), 0.17, 0.33, "rosemary", lean=0.75, wide=1.15)


def lavender(b, r, m, sr):
    b.ball("mass_grey", m.o, (sr * 0.86, sr * 0.86, 0.06 + sr * 0.3), [8, 6, 5][b.lod], 2, tint=0.8, low=0.0); b.domes.append((m.o, sr, 0.12))
    sprigs(b, r, m, sr, int(16 + 150 * sr), 0.11, 0.20, "lavender", lean=0.95)
    n = int(9 + 90 * sr); n = [n, n, max(4, n // 2)][b.lod]
    for i in range(n):
        a = i * 2.39996 + r.uniform(-0.3, 0.3); q = math.sqrt((i + 0.5) / n); o = V(math.cos(a), math.sin(a), 0); foot = m.p(o * sr * 0.6 * q); d = unit(m.d(UP + o * q * 0.72 + jit(r, 0.09)))
        top = foot + d * r.uniform(0.24, 0.38); w = across(d, m.d(V(math.sin(a), -math.cos(a), 0))); k = r.uniform(0.82, 1.0); long = r.uniform(0.10, 0.14)
        if b.lod == 0:
            for f in (w, np.cross(d, w)):
                b.ribbon("succulent", [foot, top + d * 0.012], 0.005, f, tint=0.62)
        elif b.lod == 1 and i % 2 == 0:
            b.ribbon("succulent", [foot, top], 0.008, V(0, -1, 0.2), tint=0.7)
        for f in ((w, np.cross(d, w)) if b.lod == 0 else (V(0.3, -1, 0.1),)):
            b.card("lavender_spike", top, d, f, long * (1 if b.lod < 2 else 1.5), tint=k, round_=m.o, soft=0.6, simple=b.lod > 0, wide=1.0 if b.lod == 0 else 1.3)


def fleshy(b, at, o, up, long, wide, tint, cell, stations):
    """A thick leaf (agave, aloe): a strip with a fold along its middle. up: how steep it starts (1 = upright), and it arches out."""
    vs, ns, uv, cs, fs = [], [], [], [], []; e = CELLS[cell]["at"]; p = at.copy(); x = V(-o[1], o[0], 0); ang = up
    for j in range(stations):
        t = j / (stations - 1); d = o * math.cos(ang) + UP * math.sin(ang); n = np.cross(x, d); n = n if n[2] > 0 else -n
        w = wide * (0.72 + 0.6 * math.sin(math.pi * min(1, t * 1.25)) * 0.5) * (1 if t < 0.45 else max(0.10, (1 - (t - 0.45) / 0.57)) ** 0.75)
        for q in (-1, 0, 1):
            vs.append(p + x * w * q + n * (0.42 * w if q else 0)); ns.append(n + x * q * -0.35 + UP * 0.2); uv.append((e[0] + (0.5 + 0.150 * q) * e[2], e[1] + (0.90 - 0.86 * t) * e[3])); cs.append(tint * (0.62 + 0.38 * min(1, t * 2.2)))
        p = p + d * long / (stations - 1); ang -= 0.50 / (stations - 1) * (1.2 - up * 0.4)
    for j in range(stations - 1):
        a = 3 * j; fs += [(a, a + 1, a + 4), (a, a + 4, a + 3), (a + 1, a + 2, a + 5), (a + 1, a + 5, a + 4)]
    b.add(vs, ns, uv, cs, fs, "solid")


def agave(b, r, m, sr, n=17, length=None, wide=None, tint=(1.0, 1.0, 1.0), steep=0.0):
    length = length or sr * 3.1; wide = wide or sr * 0.24; k = [n, max(7, int(n * 0.65)), 7][b.lod]
    b.domes.append((m.o, sr * 0.9, sr * 0.5))
    for i in range(k):
        u = i / (k - 1); a = i * 2.39996 + r.uniform(-0.15, 0.15); o = m.d(V(math.cos(a), math.sin(a), 0))         # u: 0 = low and outside, 1 = upright in the middle
        s = (0.80 + 0.20 * (1 - u)) * r.uniform(0.9, 1.0)
        fleshy(b, m.o + o * sr * 0.10 * (1 - u) + UP * 0.004, o, 0.72 + steep + (0.80 - steep * 0.6) * u, length * (1 - 0.18 * u) * r.uniform(0.92, 1.06), wide * (1.0 - 0.25 * u) * (1 if b.lod == 0 else 1.25), np.array(tint) * s, "agave", [5, 3, 3][b.lod])


def echeveria(b, r, m, rad):
    for ring, (n, q, tilt) in enumerate(((6, 1.0, 0.30), (4, 0.72, 0.75), (3, 0.45, 1.4))):
        if b.lod == 2 and ring != 1:
            continue
        for k in range(n):
            a = TAU * k / n + ring * 0.4; o = m.d(V(math.cos(a), math.sin(a), 0))
            b.card("succulent", m.o + UP * (0.006 + 0.008 * ring), o + UP * tilt, UP - o * tilt * 0.6, rad * q * (1.0 if b.lod < 2 else 1.3), tint=(0.72 + 0.14 * ring) * r.uniform(0.92, 1.0), bend=-0.25, round_=m.o - UP * rad * 0.6, soft=0.5, simple=b.lod > 0, wide=1.15)


def prickly_pear(b, r, m, s=1.0):
    """AS1: each pad grows out of the edge of the one below it (before, some hung in the air)."""
    turn = math.radians(r.uniform(0, 180)); X = V(math.cos(turn), math.sin(turn), 0); seg, rg = [(9, 5), (7, 4), (5, 3)][b.lod]

    def pad(foot, lean, yaw, half):
        """foot: where it grows out; lean: from the upright, to the side; returns a point on its edge at an angle from its head."""
        x = V(X[0] * math.cos(yaw) - X[1] * math.sin(yaw), X[0] * math.sin(yaw) + X[1] * math.cos(yaw), 0); z = unit(UP * math.cos(lean) + x * math.sin(lean)); x2 = unit(x - z * float(x @ z)); y = np.cross(z, x2)
        w = half * 0.72; mid = foot + z * half * 0.93
        b.ball("cactus", mid, (w, half * 0.17, half), seg, rg, tint=r.uniform(0.88, 1.0), turn=(x2, y, z), tile=min(1.0, half / 0.16))
        return lambda a, q=0.95: (mid + x2 * math.sin(a) * w * q + z * math.cos(a) * half * q, unit(x2 * math.sin(a) + z * math.cos(a)))
    base = pad(m.o - UP * 0.015 * s, 0.05, 0.0, 0.14 * s)
    tips = []
    for a, lean, yaw, half in ((-0.75, -0.62, 0.25, 0.115), (0.12, 0.10, -0.35, 0.12), (0.95, 0.72, 0.15, 0.105)):
        tips.append(pad(base(a, 0.93)[0], lean, yaw, half * s))
    tips.append(pad(tips[0](0.25, 0.93)[0], -0.25, 0.45, 0.085 * s)); tips.append(pad(tips[1](-0.35, 0.93)[0], -0.20, -0.1, 0.09 * s))
    for k, t in enumerate(tips):
        if k == 0:
            continue
        for a in [(-0.35, 0.3), (0.5,), (-0.5, 0.15), (0.0,)][k - 1]:
            p, d = t(a, 0.98)
            if b.lod < 2:
                b.card("cactus_flower", p + d * 0.012 * s, V(0.3, 0.2, 0.9), d, 0.058 * s, tint=1.0, bend=-0.5, middle=True, round_=p - d * 0.05, simple=b.lod > 0)
                b.ball("cactus_flower", p + d * 0.004 * s, (0.010 * s, 0.010 * s, 0.012 * s), 5, 2, tint=0.8, tile=0.01) if False else None
    b.domes.append((m.o, 0.08 * s, 0.1 * s))


def tree(b, r, m, trunk_h, rx, hz, n, cell, long, fruit=0, one=None, bent=False):
    """A small tree on a stem with a round head. bent (DECO2): a stem that grew, in a soft bend, and leaves large enough to be seen one by one."""
    top = V(r.uniform(-0.03, 0.03), r.uniform(-0.03, 0.03), trunk_h); mid = top * 0.5 + V(0.02, -0.015, 0); cz = trunk_h + hz * 0.72; W = lambda q: m.p(q)
    if bent and b.lod == 0:
        L = [V(0.010 * math.sin(TAU * q * 0.9 + 0.4) * (1 - q) * 2.2 + top[0] * q + 0.016 * math.sin(math.pi * q), top[1] * q + 0.012 * math.sin(TAU * q * 0.7), -0.02 + (trunk_h + 0.02) * q) for q in (0, 0.14, 0.30, 0.46, 0.62, 0.80, 1.0)]
        b.tube("bark", [W(q) for q in L], [0.034, 0.026, 0.0235, 0.0225, 0.0205, 0.020, 0.018], 8, tint=0.95)
    else:
        b.tube("bark", [W(V(0, 0, -0.02)), W(mid), W(top)], [0.027, 0.022, 0.018], [7, 5, 4][b.lod], tint=0.95)
    for k in range(5 if b.lod == 0 else 0):
        a = TAU * k / 5 + r.uniform(-0.4, 0.4); tip = V(math.cos(a) * rx * 0.66, math.sin(a) * rx * 0.66, cz + r.uniform(-0.15, 0.35) * hz)
        b.tube("bark", [W(top - UP * 0.04), W((top + tip) * 0.5 + UP * 0.03), W(tip)], [0.013, 0.010, 0.006], 3, tint=0.8)
    mc = m.up(cz); b.domes.append((mc.o, rx, hz))
    b.ball("mass", mc.o, (rx * 0.70, rx * 0.70, hz * 0.70), [9, 7, 6][b.lod], [5, 4, 3][b.lod], tint=0.95 if bent else 0.62)
    leaves(b, r, mc, rx * 0.98, hz, n, cell, long, low=-0.92, many=cell, droop=0.25, face_up=0.15, bend=0.25, dark=0.45, shell=(0.55, 0.98))
    if one and b.lod == 0:
        leaves(b, r, mc, rx, hz, n // (2 if bent else 3), one, long * (0.50 if bent else 0.62), low=-0.95, droop=0.8, bend=0.3, dark=0.6, shell=(0.74, 0.97) if bent else (0.8, 1.06))
    for i, d in enumerate(spread(fruit, -0.75, 0.5, r)):
        if b.lod == 2 and i % 2:
            continue
        p = mc.o + V(d[0] * rx, d[1] * rx, d[2] * hz) * (0.97 if bent else 0.90) - UP * 0.03
        q = 1.0 if b.lod < 2 else 1.3
        b.ball("lemon_skin", p, (0.031 * q, 0.031 * q, 0.042 * q), [7, 5, 4][b.lod], [4, 3, 2][b.lod], tint=1.0, tile=0.5)


def ivy(b, r, m, sr, strands=9, length=0.55, floor=None, wall_y=None, side=None):
    rx, h = sr * 1.2, sr * 0.85 + 0.03
    head(b, m, rx, h)
    leaves(b, r, m, rx, h, int(18 + 170 * sr), "ivy", 0.082, low=-0.3, many="many_ivy", droop=0.6)
    for i in range(strands):
        s, o = around(m, i, strands, r, sr, side)
        trail(b, r, m, s, o, length * r.uniform(0.5, 1.2), cell="ivy", long=0.068, floor=floor, wall_y=wall_y, many="many_ivy")


# ---------------------------------------------------------------- potted plants, ready to place
def potted(b, rng, m, what, r=0.15, mat=None, kind=None, **kw):
    """One pot with its plant. rng: the piece's own chance; the plant gets one of its own, the same for every level of detail."""
    mat = mat or ("TerracottaAged" if rng.random() < 0.3 else "Terracotta"); q = random.Random(rng.randrange(1 << 30)); fl = rng.choice(("FlowerRed", "FlowerRed", "FlowerPink"))
    sm, sr = pot(b, m, kind or {"agave": "belly", "echeveria": "bowl", "ivy": "jar"}.get(what, "classic"), r, mat=mat, **kw); h = sm.o[2] - m.o[2]
    if what == "geranium":
        geranium(b, q, sm, sr, fl)
    elif what in ("petunia", "petunia_purple", "petunia_white"):
        fls = {"petunia": ("FlowerPink",), "petunia_purple": ("FlowerPurple", "FlowerPurple", "FlowerPurple", "FlowerWhite"), "petunia_white": ("FlowerWhite",)}[what]
        mound(b, q, sm, sr, fls, trails=4, tlen=min(0.4, h), floor=-h + 0.02)
    elif what in ("urn_lilac", "urn_pink"):
        mound(b, q, sm, sr, ("SmallLilac", "FlowerPurple", "SmallLilac", "SmallWhite") if what == "urn_lilac" else ("SmallPink", "FlowerPink", "SmallRed"), trails=8, tlen=0.45, big=1.32, size=0.072, floor=-h + 0.05)
    elif what == "marigold":
        marigold(b, q, sm, sr)
    elif what == "marguerite":
        marguerite(b, q, sm, sr)
    elif what == "basil":
        basil(b, q, sm, sr)
    elif what == "rosemary":
        rosemary(b, q, sm, sr)
    elif what == "lavender":
        lavender(b, q, sm, sr)
    elif what == "agave":
        agave(b, q, sm, sr)
    elif what == "aloe":
        agave(b, q, sm, sr, n=13, length=sr * 2.5, wide=sr * 0.17, tint=(0.80, 1.0, 0.68), steep=0.35)
    elif what == "echeveria":
        echeveria(b, q, sm.up(0.008), sr * 0.62)
        for k in range(5):
            a = TAU * k / 5 + 0.3; echeveria(b, q, sm.up(0.004, math.cos(a) * sr * 0.68, math.sin(a) * sr * 0.68), sr * q.uniform(0.3, 0.42))
    elif what == "prickly_pear":
        prickly_pear(b, q, sm, s=sr / 0.11)
    elif what == "ivy":
        ivy(b, q, sm, sr, length=h * 1.1, floor=-h + 0.02)
    elif what == "lemon":
        if kind == "thick":
            tree(b, q, sm, 0.62, 0.385, 0.41, 82, "lemon_sprig", 0.245, fruit=16, one="lemon", bent=True)
        else:
            tree(b, q, sm, 0.62, 0.39, 0.42, 105, "lemon_sprig", 0.20, fruit=13, one="lemon")
    elif what == "bay":
        if kind == "thick":
            tree(b, q, sm, 0.55, 0.265, 0.27, 92, "bay_sprig", 0.185, one="bay", bent=True)
        else:
            tree(b, q, sm, 0.55, 0.27, 0.27, 125, "bay_sprig", 0.15, one="bay")
    else:
        raise ValueError(what)


# ---------------------------------------------------------------- the pieces: each a dict of variants, name -> a function that builds it
def one(what, r, seed, **kw):
    return lambda b: potted(b, random.Random(seed), At(), what, r, **kw)


def pot_geranium():
    return {"Small": one("geranium", 0.10, 11, mat="Terracotta"), "Medium": one("geranium", 0.15, 12, mat="TerracottaAged"), "Large": one("geranium", 0.21, 13, mat="Terracotta")}


def fixed_red(b0):
    """The pots that stand for themselves (red geraniums)."""
    return b0


def pot_flowers():
    return {"Petunia": one("petunia", 0.15, 21, mat="Terracotta"), "PetuniaPurple": one("petunia_purple", 0.17, 22, mat="TerracottaAged"),
            "Marguerite": one("marguerite", 0.16, 23, mat="Terracotta"), "Marigold": one("marigold", 0.12, 24, mat="Terracotta")}


def bowl_flowers():
    def mixed(b):
        r = random.Random(31); sm, sr = pot(b, At(), "bowl", 0.30, mat="Terracotta", segs=18)
        mound(b, r, sm, sr, ("FlowerPink", "FlowerPink", "FlowerWhite", "FlowerPurple"), trails=7, tlen=0.3, big=0.95, floor=-0.24)

    def white(b):
        r = random.Random(32); sm, sr = pot(b, At(), "bowl", 0.24, mat="TerracottaAged", segs=16); marguerite(b, r, sm, sr, big=0.9)
    return {"Mixed": mixed, "White": white}


def urn_flowers():
    return {"Lilac": one("urn_lilac", 0.30, 41, mat="Terracotta", kind="urn", band="Terracotta", segs=18), "Pink": one("urn_pink", 0.24, 42, mat="TerracottaAged", kind="urn", band="TerracottaAged", segs=18),
            "Agave": one("agave", 0.27, 43, mat="Terracotta", kind="urn", band="Terracotta", segs=18)}


def pot_herbs():
    return {"Basil": one("basil", 0.12, 51, mat="Terracotta"), "Rosemary": one("rosemary", 0.14, 52, mat="TerracottaAged"), "Lavender": one("lavender", 0.15, 53, mat="Terracotta")}


def pot_succulents():
    return {"Agave": one("agave", 0.20, 61, mat="Terracotta"), "Aloe": one("aloe", 0.14, 62, mat="TerracottaAged"), "Echeveria": one("echeveria", 0.19, 63, mat="Terracotta"), "PricklyPear": one("prickly_pear", 0.14, 64, mat="Terracotta")}


def pot_tree():
    return {"Lemon": one("lemon", 0.27, 71, mat="Terracotta", rim="TerracottaAged", kind="thick", segs=22), "Bay": one("bay", 0.21, 72, mat="TerracottaAged", kind="thick", segs=20)}    # (DECO2: a thick rim, a bent stem, larger leaves)


def pot_ivy():
    return {"Tall": one("ivy", 0.15, 81, mat="Terracotta", kind="jar"), "Urn": one("ivy", 0.20, 82, mat="TerracottaAged", kind="urn")}


def pot_painted():
    return {"Blue": one("petunia", 0.16, 91, mat="PotBlue", rim="PotWhite", kind="jar"), "Yellow": one("geranium", 0.17, 92, mat="PotYellow", kind="belly", band="PotBlue"),
            "Green": one("marguerite", 0.20, 93, mat="PotGreen", rim="PotWhite", kind="bowl"), "White": one("petunia_purple", 0.14, 94, mat="PotWhite", kind="classic", band="PotBlue"),
            "BlueSmall": one("marigold", 0.10, 95, mat="PotBlue", kind="belly", band="PotWhite"), "GreenTall": one("lavender", 0.13, 96, mat="PotGreen", kind="jar", band="PotYellow")}


# (plant, x, y, radius, more). The pivot is on the wall face; the pots stand before it (y < 0).
CLUSTERS = {
    "A": [("geranium", -0.42, -0.24, 0.17, {}), ("petunia", 0.02, -0.20, 0.13, {}), ("lavender", 0.40, -0.25, 0.15, {"mat": "TerracottaAged"}),
          ("marigold", -0.16, -0.50, 0.10, {}), ("echeveria", 0.24, -0.52, 0.13, {})],
    "B": [("lemon", -0.55, -0.40, 0.26, {"band": "Terracotta", "segs": 18}), ("geranium", -0.02, -0.24, 0.18, {"mat": "TerracottaAged"}),
          ("petunia_purple", 0.45, -0.22, 0.15, {"mat": "PotBlue", "rim": "PotWhite", "kind": "jar"}), ("rosemary", 0.86, -0.22, 0.13, {}),
          ("marguerite", 0.24, -0.58, 0.14, {}), ("basil", -0.20, -0.68, 0.10, {}), ("petunia", 0.66, -0.56, 0.11, {"mat": "PotYellow", "kind": "belly"}),
          ("geranium", -0.92, -0.74, 0.11, {})],
    "C": [("agave", 0.0, -0.30, 0.22, {}), ("geranium", -0.46, -0.22, 0.14, {"mat": "PotGreen", "rim": "PotWhite"}),
          ("prickly_pear", 0.44, -0.22, 0.13, {"mat": "TerracottaAged"}), ("petunia_white", -0.26, -0.62, 0.12, {}),
          ("echeveria", 0.28, -0.62, 0.14, {}), ("marigold", 0.0, -0.80, 0.09, {"mat": "PotBlue", "kind": "belly"})],
    "Row": [("geranium", -0.78, -0.18, 0.13, {}), ("petunia", -0.44, -0.17, 0.11, {"mat": "TerracottaAged"}), ("geranium", -0.10, -0.19, 0.14, {"mat": "PotYellow", "kind": "belly"}),
            ("lavender", 0.26, -0.18, 0.12, {}), ("marguerite", 0.60, -0.19, 0.13, {}), ("basil", 0.90, -0.16, 0.09, {"mat": "PotBlue", "kind": "belly"})],
}


def group(items, seed, z=0.0, **more):
    def build(b):
        rng = random.Random(seed)
        for what, x, y, r, kw in items:
            potted(b, rng, At(x, y, z, rng.uniform(0, 360)), what, r, **more, **kw)
    return build


def pot_cluster():
    return {name: group(items, sum(map(ord, name)) + 100) for name, items in CLUSTERS.items()}


def step_pots():
    rows = {"Row3": ["geranium", "petunia", "marigold"], "Row5": ["marguerite", "geranium", "basil", "petunia_purple", "geranium"], "Row5Mixed": ["echeveria", "geranium", "lavender", "marigold", "petunia"]}

    def make(name, plants):
        def build(b):
            rng = random.Random(len(name) * 7 + len(plants))
            for k, what in enumerate(plants):
                r = rng.uniform(0.085, 0.115); mat = rng.choice(("Terracotta", "Terracotta", "TerracottaAged", "PotBlue", "PotYellow"))
                potted(b, rng, At(rng.uniform(-0.03, 0.03), STEP_D * k + STEP_D * 0.5, STEP_H * (k + 1), rng.uniform(0, 360)), what, r, mat=mat, kind="belly" if mat.startswith("Pot") else None, segs=11)
        return build
    return {n: make(n, p) for n, p in rows.items()}


def wall_pot():
    def make(what, seed):
        def build(b):
            rng = random.Random(seed); r, yc = 0.105, -0.17; sm, sr = pot(b, At(0, yc, -0.115), "classic", r, mat="Terracotta" if seed % 2 else "TerracottaAged", under=True, segs=12)
            if b.lod < 2:                     # the ring, its arm and the plate on the wall
                rr = r * 0.86 + 0.006; lathe(b, At(0, yc, -0.004), [(rr, -0.006), (rr + 0.006, 0.0), (rr, 0.006)], 12 if b.lod == 0 else 8, "solid", "iron", 0.1, 0.4)
                b.box("iron", (-0.007, yc + r * 0.9, -0.010), (0.007, 0.0, 0.002)); b.box("iron", (-0.020, -0.006, -0.13), (0.020, 0.0, 0.05), skip=("back",))
            q = random.Random(rng.randrange(1 << 30)); wy = -yc - 0.02
            if what == "geranium":
                geranium(b, q, sm, sr, fl="FlowerRed")
                for i in range(4):
                    a = -math.pi * (i + 0.5) / 4; o = (math.cos(a), math.sin(a))
                    trail(b, q, sm, (o[0] * sr * 0.8, o[1] * sr * 0.8, 0.02), o, q.uniform(0.2, 0.34), cell="geranium", long=0.075, flowers=("SmallRed",), fsize=0.045, chance=0.3, wall_y=wy, many="many_geranium")
            elif what == "petunia":
                mound(b, q, sm, sr, ("FlowerPink", "FlowerPurple"), trails=6, tlen=0.4, wall_y=wy, side=(0, -1))
            else:
                ivy(b, q, sm, sr, strands=8, length=0.6, wall_y=wy, side=(0, -1))
        return build
    return {"Geranium": make("geranium", 111), "Petunia": make("petunia", 112), "Ivy": make("ivy", 113)}


def planting(b, r, sm, length, style, wall_y=None, hang=0.4):
    """Plants along a box; sm: the middle of its soil."""
    n = max(2, round(length / 0.26)); sr = 0.085
    for k in range(n):
        mk = sm.up(0.0, -length / 2 + length * (k + 0.5) / n + r.uniform(-0.02, 0.02)); q = random.Random(r.randrange(1 << 30))
        if style == "Geranium":
            geranium(b, q, mk, sr, fl="FlowerRed" if k % 3 != 1 else "FlowerPink", big=1.32)
        elif style == "Trailing":
            mound(b, q, mk, sr, ("FlowerPink", "FlowerPink", "FlowerPurple") if k % 2 == 0 else ("FlowerPurple", "FlowerWhite"), trails=4, tlen=hang, big=1.2, wall_y=wall_y, side=(0, -1))
        elif style == "Mixed":
            if k % 3 == 0:
                geranium(b, q, mk, sr, fl="FlowerRed", big=1.28)
            elif k % 3 == 1:
                mound(b, q, mk, sr, ("FlowerWhite", "FlowerYellow"), trails=3, tlen=hang * 0.8, big=1.2, wall_y=wall_y, side=(0, -1))
            else:
                ivy(b, q, mk, sr * 1.1, strands=5, length=hang * 1.1, wall_y=wall_y, side=(0, -1))
        elif style == "Herbs":
            (basil, rosemary, lavender)[k % 3](b, q, mk, sr)


def windowbox_flowers():
    def make(style, wname, ow):
        def build(b):
            r = random.Random(sum(map(ord, style)) + int(wname)); length, width, height = 2 * ow + 0.14, 0.20, 0.17; yc = -0.09 - width / 2
            for x in (-ow + 0.08, ow - 0.08) if b.lod < 2 else ():
                d = 0.09 + width - 0.02
                b.box("iron", (x - 0.008, -d, -0.012), (x + 0.008, 0.0, 0.0), skip=("top", "back")); b.box("iron", (x - 0.008, -0.01, -0.2), (x + 0.008, 0.0, 0.0), skip=("back", "top"))
                b.ribbon("iron", [V(x, -0.006, -0.19), V(x, -d * 0.55, -0.09), V(x, -d + 0.02, -0.01)], 0.012, V(0.7, -0.6, -0.4), tint=1.0)
            sm = trough(b, At(0, yc, 0.0), length, width, height, mat="Terracotta" if style != "Herbs" else "TerracottaAged")
            planting(b, r, sm, length - 0.12, style, wall_y=-yc - 0.03, hang=0.42)
        return build
    return {f"Box{w}_{style}": make(style, w, ow) for style in ("Geranium", "Trailing", "Mixed", "Herbs") for w, ow in SILL_OW.items()}


def sill_pots():
    sets = {"A": ["geranium", "basil", "petunia", "echeveria"], "B": ["marigold", "geranium", "lavender", "petunia_white"]}

    def make(sname, plants, wname, ow):
        def build(b):
            rng = random.Random(ord(sname) + int(wname)); n = 3 if ow < 0.45 else 4
            for k in range(n):
                x = -ow + 0.09 + (2 * ow - 0.18) * k / (n - 1) + rng.uniform(-0.015, 0.015); mat = rng.choice(("Terracotta", "TerracottaAged", "PotBlue", "PotYellow", "Terracotta"))
                potted(b, rng, At(x, 0.035, 0.005, rng.uniform(0, 360)), plants[k], rng.uniform(0.06, 0.072), mat=mat, kind="belly" if mat.startswith("Pot") else ("bowl" if plants[k] == "echeveria" else "classic"), saucer=True, segs=10)
        return build
    return {f"Sill{w}_{s}": make(s, p, w, ow) for s, p in sets.items() for w, ow in SILL_OW.items()}


def balcony_rail_boxes():
    def make(style, bname, hw):
        def build(b):
            r = random.Random(sum(map(ord, style)) * 3 + int(bname)); yrail = -BALC_DEPTH + 0.04; top = BALC_FLOOR + RAIL_H + 0.03; n = 2 if hw < 1.0 else 3; span = 2 * hw - 0.16; length = span / n - 0.08
            width, height = 0.19, 0.17; zb = BALC_FLOOR + 0.79; yc = yrail - 0.035 - width / 2
            for k in range(n):
                xc = -span / 2 + span * (k + 0.5) / n
                for x in (xc - length * 0.32, xc + length * 0.32) if b.lod < 2 else ():      # a strap: under the box, up its back, over the rail
                    b.box("iron", (x - 0.012, yc - width / 2 - 0.004, zb - 0.006), (x + 0.012, yrail - 0.02, zb), skip=("top", "back")); b.box("iron", (x - 0.012, yrail - 0.036, zb - 0.006), (x + 0.012, yrail - 0.03, top + 0.006), skip=("top", "under"))
                    b.box("iron", (x - 0.012, yrail - 0.036, top), (x + 0.012, yrail + 0.04, top + 0.006), skip=("under",))
                sm = trough(b, At(xc, yc, zb), length, width, height, mat="Terracotta" if (k + len(style)) % 2 else "TerracottaAged")
                planting(b, r, sm, length - 0.1, style if style != "Mixed" else ("Trailing", "Geranium", "Mixed")[k % 3], hang=0.62)
        return build
    return {f"Rail{n}_{style}": make(style, n, hw) for style in ("Trailing", "Geranium", "Mixed") for n, hw in BALC.items()}


def balcony_pots():
    out = {}
    for sname in ("A", "B"):
        for bname, hw in BALC.items():
            big = 0.15 if hw < 1.0 else 0.17; xc = hw - 0.08 - big - 0.02; yf = -BALC_DEPTH + 0.08
            if sname == "A":
                items = [("geranium", -xc, yf + big + 0.02, big, {}), ("petunia_purple", xc, yf + big + 0.02, big, {"mat": "TerracottaAged"}), ("marigold", -xc + 0.27, yf + 0.11, 0.09, {"mat": "PotBlue", "kind": "belly"}),
                         ("basil", xc - 0.27, yf + 0.11, 0.09, {}), ("lavender", -xc - 0.02, -0.26, 0.11, {})]
                if hw > 1.0:
                    items += [("echeveria", xc - 0.02, -0.25, 0.11, {}), ("geranium", 0.05, yf + 0.11, 0.10, {"mat": "PotYellow", "kind": "belly"})]
            else:
                items = [("bay", -xc + 0.02, yf + 0.22, 0.17, {"segs": 16}), ("geranium", xc, yf + big + 0.02, big, {"mat": "PotGreen", "rim": "PotWhite"}), ("petunia", xc - 0.28, yf + 0.11, 0.09, {}),
                         ("rosemary", xc, -0.26, 0.11, {"mat": "TerracottaAged"})]
                if hw > 1.0:
                    items += [("marguerite", -0.15, yf + 0.13, 0.11, {}), ("agave", 0.32, yf + 0.13, 0.10, {})]
            out[f"Floor{bname}_{sname}"] = group(items, ord(sname) * 5 + int(bname), z=BALC_FLOOR, saucer=True)
    return out


def doorstep_pots():
    def make(wname, x0, what):
        def build(b):
            seed = int(x0 * 100); P = lambda rng, x, y, turn, plant, r, **kw: potted(b, rng, At(x, y, 0, turn), plant, r, **kw)
            if what == "Pair":
                rng = random.Random(seed)
                for x, t in ((-x0, 30), (x0, 200)):
                    P(rng, x, -0.27, t, "geranium", 0.20, mat="Terracotta", band="Terracotta", segs=16)
            elif what == "Bay":
                rng = random.Random(seed + 1)
                for x, t in ((-x0, 30), (x0, 200)):
                    P(rng, x, -0.27, t, "bay", 0.20, mat="TerracottaAged", segs=16)
            else:
                rng = random.Random(seed + 2)
                P(rng, -x0 - 0.02, -0.30, 30, "petunia_purple", 0.22, kind="urn", mat="Terracotta", band="Terracotta", segs=18); P(rng, -x0 + 0.24, -0.58, 0, "marigold", 0.10, mat="PotBlue", kind="belly")
                P(rng, -x0 - 0.36, -0.20, 0, "basil", 0.10); P(rng, x0 + 0.03, -0.24, 80, "geranium", 0.17, mat="TerracottaAged"); P(rng, x0 + 0.36, -0.20, 0, "lavender", 0.13); P(rng, x0 + 0.20, -0.52, 0, "echeveria", 0.12, mat="PotYellow")
        return build
    return {f"{w}_{k}": make(w, x0, k) for w, x0 in (("Narrow", 0.80), ("Wide", 1.02)) for k in ("Pair", "Bay", "Jumble")}


# ---------------------------------------------------------------- the vegetable plot (scripts/gap_plants.gd takes these; feet at the bottom centre, sizes as before)
def veg_cabbage(b, r, cell="cabbage", size=1.0):
    b.fruit("cabbage_heart" if cell == "cabbage" else "lettuce", V(0, 0, 0.105 * size), 0.082 * size, [8, 6, 5][b.lod], [4, 3, 2][b.lod], tint=0.95 if cell == "cabbage" else 0.7, above=True, turn=r.uniform(0, TAU))
    mid = V(0, 0, -0.12)
    for ring, (n, sz, lean, curl, cup, k) in enumerate([(8, 0.31, 0.62, 0.95, 0.28, 0.80), (6, 0.25, 1.05, 0.75, 0.42, 0.93), (4, 0.185, 1.42, 0.35, 0.60, 1.0)]):
        if b.lod == 2:
            if ring == 2:
                continue
            n -= 2; sz *= 0.95
        for i in range(n):
            q = sz * size * r.uniform(0.88, 1.12)
            pic = cell if cell == "lettuce" or ring < 2 else "cabbage_heart"
            yaw = TAU * i / n + ring * 0.4 + r.uniform(-0.15, 0.15); o = [0.02, 0.035, 0.05][ring] * size
            b.leaf(pic, V(math.cos(yaw) * o, math.sin(yaw) * o, 0.015 + ring * 0.012), yaw, lean + r.uniform(-0.12, 0.12), q, curl * r.uniform(0.7, 1.2), cup, tint=tone(r, k * r.uniform(0.9, 1.05) * (0.88 if cell == "lettuce" else 1)), dark=0.5, round_=mid, wide=1.12 if cell == "cabbage" else 1.25)


def veg_lettuce(b, r):
    veg_cabbage(b, r, "lettuce", 0.74)


def veg_chard(b, r):
    n = [15, 13, 9][b.lod]
    for i in range(n):
        q = (i + 0.5) / n; yaw = i * 2.39996 + r.uniform(-0.3, 0.3); o = 0.012 + 0.05 * q
        b.leaf("chard", V(math.cos(yaw) * o, math.sin(yaw) * o, -0.01), yaw, 1.50 - 0.42 * q + r.uniform(-0.1, 0.1), r.uniform(0.35, 0.46) * (1.0 - 0.10 * q), 0.80 * r.uniform(0.6, 1.3), 0.30, tint=tone(r, r.uniform(0.68, 0.86)), dark=0.85, round_=V(0, 0, 0.05), soft=0.3, wide=1.35 if b.lod < 2 else 1.7)


def veg_basil(b, r):
    m = At(z=0.09); rx, h = 0.135, 0.20
    head(b, m, rx * 0.8, h * 0.8, dark=0.8, low=-0.5)
    leaves(b, r, m, rx, h, 34, "basil_sprig", 0.115, low=-0.35, droop=-0.2, face_up=0.8, bend=0.2, many="basil_sprig", dark=0.65, tint=0.86)
    if b.lod == 0:
        leaves(b, r, m, rx * 1.02, h, 30, "basil", 0.075, low=-0.4, dark=0.7, tint=0.86, face_up=0.7)


def climber(b, r, foot, top, n, cell, long, wide, near=0.03):
    """Leaves all the way up a cane."""
    n = [n, int(n * 0.45), int(n * 0.24)][b.lod]; long *= [1, 1.4, 1.95][b.lod]
    for i in range(n):
        t = 0.05 + 0.95 * (i + r.random()) / n; yaw = i * 2.39996 + r.uniform(-0.5, 0.5); o = V(math.cos(yaw), math.sin(yaw), 0); at = foot + (top - foot) * t; q = long * r.uniform(0.75, 1.2) * (1.12 - 0.3 * t)
        b.card(cell, at + o * near * r.uniform(0.3, 1.2), o * 0.9 - UP * r.uniform(0.1, 0.9), o * 0.55 + UP * 0.8 + jit(r, 0.35), q, tint=tone(r, r.uniform(0.66, 0.92)), bend=0.4, round_=at - UP * 0.1, soft=0.5, simple=b.lod > 0, wide=wide)


def veg_tomato(b, r):
    b.tube("bark", [V(0, 0, -0.02), V(0.006, 0, 1.17)], [0.015, 0.011], [5, 4, 3][b.lod], tint=1.0)
    climber(b, r, V(0, 0, 0.13), V(0, 0, 1.12), 78, "tomato_leaf", 0.205, 1.15)
    for i in range([10, 7, 5][b.lod]):
        yaw = i * 2.1 + r.uniform(-0.4, 0.4); q = 0.040 * r.uniform(0.8, 1.15) * [1, 1.05, 1.3][b.lod]
        b.fruit("tomato" if r.random() < 0.7 else "tomato_orange", V(math.cos(yaw) * 0.115, math.sin(yaw) * 0.115, r.uniform(0.22, 0.88)), q, [7, 5, 4][b.lod], [4, 3, 2][b.lod], flat=0.9, turn=yaw + math.pi / 2)


def veg_beans(b, r):
    top = V(0, 0, 1.72)
    for a in range(3):
        o = V(math.cos(TAU * a / 3), math.sin(TAU * a / 3), 0); foot = o * 0.24
        b.tube("bark", [foot - UP * 0.02, top - o * 0.03 + UP * 0.06], [0.014, 0.010], [5, 4, 3][b.lod], tint=0.95)
        climber(b, r, foot + (top - foot) * 0.06, top, 44, "bean_leaf", 0.155, 1.1, near=0.035)
        for i in range([9, 5, 2][b.lod]):
            t = r.uniform(0.15, 0.85); yaw = r.uniform(0, TAU); q = V(math.cos(yaw), math.sin(yaw), 0); at = foot + (top - foot) * t + q * 0.06
            b.card("beans", at - UP * 0.13, UP, q + UP * 0.1, 0.14 * [1, 1.2, 1.5][b.lod], tint=r.uniform(0.9, 1.0), round_=at - q * 0.2, simple=b.lod > 0)


def vegetables():
    return {k + str(i): (lambda b, f=f, k=k, i=i: f(b, random.Random("%s%d" % (k, i)))) for k, f in (("chard", veg_chard), ("tomato", veg_tomato), ("cabbage", veg_cabbage), ("beans", veg_beans), ("lettuce", veg_lettuce), ("basil", veg_basil)) for i in range(3)}


WALLED = {"pot_cluster", "wall_pot", "windowbox_flowers", "doorstep_pots", "balcony_pots", "balcony_rail_boxes"}          # nothing of these may stand in the wall behind them
PIECES = [pot_geranium, pot_flowers, bowl_flowers, urn_flowers, pot_herbs, pot_succulents, pot_tree, pot_ivy, pot_painted, pot_cluster, step_pots, wall_pot, windowbox_flowers, sill_pots, balcony_rail_boxes, balcony_pots, doorstep_pots]


# ---------------------------------------------------------------- writing
def write(path, made):
    """made: {variant: [three Builds]}. One node for each variant with one mesh of three surfaces: near, farther, far."""
    blob = bytearray(); J = {"asset": {"version": "2.0", "generator": "tools/kit/props/plants.py"}, "scene": 0, "scenes": [{"nodes": []}], "nodes": [], "meshes": [], "accessors": [], "bufferViews": [],
                             "materials": [{"name": n, "doubleSided": True, "pbrMetallicRoughness": {"metallicFactor": 0.0, "roughnessFactor": 0.9}} for n in ("Plants", "Plants1", "Plants2")]}

    def acc(a, comp, typ, target, norm=False, box=False):
        while len(blob) % 4:
            blob.append(0)
        J["bufferViews"].append({"buffer": 0, "byteOffset": len(blob), "byteLength": a.nbytes, "target": target}); blob.extend(a.tobytes())
        d = {"bufferView": len(J["bufferViews"]) - 1, "componentType": comp, "count": len(a), "type": typ}
        if norm:
            d["normalized"] = True
        if box:
            d["min"] = [float(x) for x in a.min(0)]; d["max"] = [float(x) for x in a.max(0)]
        J["accessors"].append(d); return len(J["accessors"]) - 1

    turn = lambda a: np.stack([a[:, 0], a[:, 2], -a[:, 1]], 1)
    for name, levels in made.items():
        prims = []
        for k, b in enumerate(levels):
            v = turn(np.array(b.v)).astype("<f4"); n = turn(np.array(b.n)).astype("<f4"); t = np.array(b.t).astype("<f4"); c = np.clip(np.round(np.array(b.c) * 255), 0, 255).astype("u1"); f = np.array(b.f).ravel().astype("<u4")
            prims.append({"attributes": {"POSITION": acc(v, 5126, "VEC3", 34962, box=True), "NORMAL": acc(n, 5126, "VEC3", 34962), "TEXCOORD_0": acc(t, 5126, "VEC2", 34962), "COLOR_0": acc(c, 5121, "VEC4", 34962, norm=True)}, "indices": acc(f, 5125, "SCALAR", 34963), "material": k})
        J["meshes"].append({"name": name + "_mesh", "primitives": prims}); i = len(J["nodes"])
        J["nodes"] += [{"name": name, "children": [i + 1]}, {"name": name + "_mesh", "mesh": len(J["meshes"]) - 1}]; J["scenes"][0]["nodes"].append(i)
    while len(blob) % 4:
        blob.append(0)
    J["buffers"] = [{"byteLength": len(blob)}]; j = json.dumps(J, separators=(",", ":")).encode(); j += b" " * (-len(j) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(j) + 8 + len(blob)) + struct.pack("<I4s", len(j), b"JSON") + j + struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))


def make(name, build):
    out = []
    for lod in range(3):
        b = Build(lod); build(b); b.shade_pots()
        if name in WALLED:
            b.v = [V(p[0], min(p[1], -0.004), p[2]) for p in b.v]
        out.append(b)
    return out


def size(b):
    a = np.array(b.v); d = a.max(0) - a.min(0)
    return {"w": round(float(d[0]), 2), "d": round(float(d[1]), 2), "h": round(float(d[2]), 2), "min_z": round(float(a[:, 2].min()), 2)}


def main():
    only = sys.argv[sys.argv.index("--only") + 1].split(",") if "--only" in sys.argv else None
    M = json.load(open(MANIFEST)); G = M["groups"]["plants"]; used = set()
    for fn in PIECES:
        nm = fn.__name__
        if only and nm not in only:
            continue
        made = {v: make(nm, q) for v, q in fn().items()}; write(os.path.join(DIR, nm + ".glb"), made); E = G[nm]
        for v, L in made.items():
            old = E["variants"][v]; new = {"tris": len(L[0].f), "tris_far": [len(L[1].f), len(L[2].f)], "size_m": size(L[0])}
            print("%-20s %-18s tris %5d -> %5d %5d %5d   size %s -> %s" % (nm, v, old["tris"], *[len(b.f) for b in L], list(old["size_m"].values()), list(new["size_m"].values())))
            old.update(new)
        inv = {k: n for n, k in SLOTS.items() if k not in (0, 3)}
        E["slots"] = sorted({inv[int(round(c[3] * 15))] for L in made.values() for c in L[0].c if int(round(c[3] * 15)) in inv}); E["tris"] = E["tris_unique"] = sum(len(L[0].f) for L in made.values())
        al = [size(L[0]) for L in made.values()]; E["size_m"] = {k: (min if k == "min_z" else max)(q[k] for q in al) for k in al[0]}
    if not only or "vegetables" in only:                      # (no props of their own: not in the manifest)
        made = {v: make("vegetables", q) for v, q in vegetables().items()}; write(os.path.join(DIR, "vegetables.glb"), made)
        for v, L in made.items():
            print("%-20s %-18s tris %5d %5d %5d   size %s" % ("vegetables", v, *[len(b.f) for b in L], list(size(L[0]).values())))
    json.dump(M, open(MANIFEST, "w"), indent=1)


if __name__ == "__main__":
    main()
