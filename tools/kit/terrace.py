"""Terrace wall pieces (v1.48): dry-stone walls for the farm terraces of the valley.

The game lays these along the terrace lines over the flat wall faces it already draws
(godot/scripts/terrace_walls.gd). Pieces:
- twall_2000: RunA..RunC: a 2 m stretch of wall face, one terrace step tall, built of separate
  stones in courses. Each stone stands a little proud by its own amount and has its own tone.
  The courses are the same heights in every variant and every other course is shifted along,
  so neighbouring pieces lock together without a straight joint. Pivot: the foot of the wall,
  middle of the stretch. The game leans and squashes the piece to fit each wall.
  CapA, CapB: the capping course of flat stones along the top. Pivot: the top edge of the wall.
- twall_steps: a flight of stone steps up the face of a wall, running along it. Pivot: the foot
  of the wall at the low end of the flight; the flight climbs towards +x.

All face -Y in Blender (+Z in Godot). The step height comes from godot/data/plots.json ->
valley.terrace_step. Re-run `python make_kit.py --only twall` after changing it.
"""
import json
import math
import os
import random

from kit_common import *   # noqa: F401,F403  (bpy first)

with open(os.path.join(ROOT, "godot", "data", "plots.json")) as _f:
    H = float(json.load(_f)["valley"]["terrace_step"])

W = 2.0
SHIFT = 0.22           # every other course starts this far along
COURSES = [0.30, 0.26, 0.32, 0.24, 0.28, 0.34, 0.26, 0.30]      # scaled to fill H
GAP = 0.004            # half the joint between stones


def _stone(p, rnd, x0, x1, z0, z1, proud, shade, back=0.03):
    """One stone: a flat front standing `proud` of the wall plane. Its corners are pulled in by
    uneven amounts, so no two stones are the same shape and the joints vary in width."""
    e = 0.008
    j = lambda: rnd.uniform(0.0, min(0.016, (z1 - z0) * 0.1))   # noqa: E731
    b = [(x0 + GAP + j(), back, z0 + GAP + j()), (x1 - GAP - j(), back, z0 + GAP + j()),
         (x1 - GAP - j(), back, z1 - GAP - j()), (x0 + GAP + j(), back, z1 - GAP - j())]
    cx = sum(q[0] for q in b) / 4
    cz = sum(q[2] for q in b) / 4
    f = [(q[0] + (e if q[0] < cx else -e), -proud, q[2] + (e if q[2] < cz else -e)) for q in b]
    p.quad("Rubble", f, facing=(0, -1, 0), shade=shade)
    for i, fc in enumerate([(0, 0, -1), (1, 0, 0), (0, 0, 1), (-1, 0, 0)]):
        j = (i + 1) % 4
        p.quad("Rubble", [b[i], b[j], f[j], f[i]], facing=fc, shade=shade * 0.9)


def _run(name, seed):
    p = Part(name)
    rnd = random.Random(seed)
    total = sum(COURSES)
    z = 0.0
    # the dark of the joints: a plane just in front of the flat wall face
    p.quad("Rubble", [(-W / 2, -0.004, 0.0), (W / 2, -0.004, 0.0), (W / 2, -0.004, H), (-W / 2, -0.004, H)], facing=(0, -1, 0), shade=0.7)
    for ci, ch in enumerate(COURSES):
        h = ch * H / total
        x = -W / 2 + (SHIFT if ci % 2 else 0.0)
        end = x + W
        while x < end - 1e-6:
            w = rnd.uniform(0.18, 0.4) if rnd.random() < 0.4 else rnd.uniform(0.4, 0.78)
            if end - (x + w) < 0.2:
                w = end - x
            if rnd.random() < 0.28 and w < 0.5:
                # two thin stones, one on the other
                cut = z + h * rnd.uniform(0.4, 0.6)
                _stone(p, rnd, x, x + w, z, cut, rnd.uniform(0.005, 0.05), rnd.uniform(0.72, 1.1))
                _stone(p, rnd, x, x + w, cut, z + h, rnd.uniform(0.005, 0.05), rnd.uniform(0.72, 1.1))
            else:
                _stone(p, rnd, x, x + w, z, z + h, rnd.uniform(0.005, 0.05), rnd.uniform(0.72, 1.1))
            x += w
        z += h
    return p.finish()


def _cap(name, seed):
    p = Part(name)
    rnd = random.Random(seed)
    x = -W / 2 + SHIFT / 2
    end = x + W
    while x < end - 1e-6:
        w = rnd.uniform(0.34, 0.6)
        if end - (x + w) < 0.3:
            w = end - x
        t = rnd.uniform(0.10, 0.15)
        out = rnd.uniform(0.07, 0.12)
        # five faces (no underside): caps are many, so each stone is kept to ten triangles
        x0, x1, tone = x + GAP, x + w - GAP, rnd.uniform(0.95, 1.12)
        c = [(x0, -out, -0.03), (x1, -out, -0.03), (x1, 0.42, -0.03), (x0, 0.42, -0.03)]
        d = [(x0 + 0.012, -out + 0.012, t), (x1 - 0.012, -out + 0.012, t), (x1 - 0.012, 0.42, t), (x0 + 0.012, 0.42, t)]
        p.quad("Rubble", d, facing=(0, 0, 1), shade=tone)
        for i, fc in enumerate([(0, -1, 0), (1, 0, 0), (0, 1, 0), (-1, 0, 0)]):
            j = (i + 1) % 4
            p.quad("Rubble", [c[i], c[j], d[j], d[i]], facing=fc, shade=tone * 0.92)
        x += w
    return p.finish()


def build_wall():
    objs = [_run("Run" + n, 70 + k) for k, n in enumerate("ABC")]
    objs += [_cap("Cap" + n, 80 + k) for k, n in enumerate("AB")]
    return objs, {"kind": "twall", "height": H, "ao_wall": False, "runs": ["RunA", "RunB", "RunC"], "caps": ["CapA", "CapB"]}


RISE = 0.2
TREAD = 0.3
OUT = 0.68


def build_steps():
    p = Part("Flight")
    rnd = random.Random(91)
    n = int(round(H / RISE)) - 1          # the terrace above is the last tread
    for i in range(n):
        top = (i + 1) * RISE
        tone = rnd.uniform(0.95, 1.1)
        # the tread slab, then the rubble under it
        p.box("Rubble", (i * TREAD - 0.02, -OUT - 0.03, top - 0.07), ((i + 1) * TREAD, 2.0, top), bevel=0.012, shade=tone)
        p.box("Rubble", (i * TREAD, -OUT, -0.3), ((i + 1) * TREAD, 2.0, top - 0.07), shade=rnd.uniform(0.84, 0.96))
    return [p.finish()], {"kind": "twall_steps", "height": H, "ao_wall": False, "length": round(n * TREAD, 3), "out": OUT}


# ---------------------------------------------------------------- vine rows (v1.49)

VINE_LEN = 2.0
LEAF = [(0.20, 0.30, 0.11), (0.14, 0.23, 0.09), (0.27, 0.36, 0.14), (0.24, 0.32, 0.10)]
STAKE = (0.30, 0.24, 0.18)


def _lump(p, rnd, cx, cy, cz, lx, ly, lz):
    """A low leafy mass: two uneven rings of five points and a point above and below. Twenty
    triangles, each its own green, so it reads as foliage, not as a smooth shape."""
    rings = []
    for k, (zf, rf) in enumerate(((-0.25, 0.95), (0.3, 0.8))):
        ring = []
        for i in range(5):
            a = (i + 0.5 * k + rnd.uniform(-0.18, 0.18)) * 2 * math.pi / 5
            r = rf * rnd.uniform(0.8, 1.15)
            ring.append((cx + math.cos(a) * lx * r, cy + math.sin(a) * ly * r, cz + lz * (zf + rnd.uniform(-0.12, 0.12))))
        rings.append(ring)
    top = (cx + rnd.uniform(-0.1, 0.1) * lx, cy, cz + lz * rnd.uniform(0.62, 0.8))
    bot = (cx, cy, cz - lz * 0.6)
    centre = Vector((cx, cy, cz))

    def tri(a, b, c):
        mid = (Vector(a) + Vector(b) + Vector(c)) / 3
        up = max(0.0, min(1.0, (mid.z - cz) / lz + 0.5))
        col = LEAF[rnd.randrange(len(LEAF))]
        tone = (0.72 + 0.4 * up) * rnd.uniform(0.9, 1.1)      # darker underneath, lighter on top
        p.poly("Leaf", [a, b, c], facing=tuple(mid - centre), shade=tuple(v * tone for v in col))

    for i in range(5):
        j = (i + 1) % 5
        tri(bot, rings[0][i], rings[0][j])
        tri(rings[0][i], rings[0][j], rings[1][i])
        tri(rings[0][j], rings[1][j], rings[1][i])
        tri(rings[1][i], rings[1][j], top)


def _vine(name, seed):
    """Two metres of a low vine row: stakes a metre apart and one ragged band of leaf along
    them. The band is a single skin (five points round, five stations along), so it stays a row
    at any distance, and it costs 48 triangles. It swells at each
    vine and pinches between them; every triangle has its own green."""
    p = Part(name)
    rnd = random.Random(seed)
    for x in (-0.5, 0.5):
        h = rnd.uniform(0.9, 1.1)
        tone = tuple(v * rnd.uniform(0.85, 1.05) for v in STAKE)      # two crossed strips; the game draws both sides
        p.quad("Leaf", [(x - 0.03, 0.0, 0.0), (x + 0.03, 0.0, 0.0), (x + 0.03, 0.0, h), (x - 0.03, 0.0, h)], facing=(0, -1, 0), shade=tone)
        p.quad("Leaf", [(x, -0.03, 0.0), (x, 0.03, 0.0), (x, 0.03, h), (x, -0.03, h)], facing=(1, 0, 0), shade=tone)
    n_st = 4
    rings = []
    for k in range(n_st + 1):
        x = -VINE_LEN / 2 + VINE_LEN * k / n_st
        end = k in (0, n_st)                                   # the ends are the same in every variant, so stretches join
        swell = 0.78 if end else (1.0 if k % 2 == 1 else 0.62) * rnd.uniform(0.85, 1.15)
        cz = 0.60 if end else rnd.uniform(0.54, 0.68)
        ring = []
        for i in range(5):
            a = (i + 0.5) * 2 * math.pi / 5 + (0.0 if end else rnd.uniform(-0.25, 0.25))
            r = 1.0 if end else rnd.uniform(0.8, 1.2)
            ring.append((x + (0.0 if end else rnd.uniform(-0.07, 0.07)), math.cos(a) * 0.30 * swell * r, cz + math.sin(a) * 0.42 * swell * r))
        rings.append(ring)

    def tri(a, b, c, mid_x):
        m = (Vector(a) + Vector(b) + Vector(c)) / 3
        up = max(0.0, min(1.0, (m.z - 0.6) / 0.42 + 0.5))
        col = LEAF[rnd.randrange(len(LEAF))]
        tone = (0.7 + 0.45 * up) * rnd.uniform(0.88, 1.12)
        p.poly("Leaf", [a, b, c], facing=tuple(m - Vector((mid_x, 0.0, 0.6))), shade=tuple(v * tone for v in col))

    for k in range(n_st):
        mx = -VINE_LEN / 2 + VINE_LEN * (k + 0.5) / n_st
        for i in range(5):
            j = (i + 1) % 5
            tri(rings[k][i], rings[k][j], rings[k + 1][i], mx)
            tri(rings[k][j], rings[k + 1][j], rings[k + 1][i], mx)
    return p.finish()


def build_vines():
    objs = [_vine("Vine" + n, 120 + k) for k, n in enumerate("ABCD")]
    return objs, {"kind": "vine_row", "height": 1.2, "ao_wall": False, "rows": ["VineA", "VineB", "VineC", "VineD"]}


def register(add):
    add("vine_row", build_vines, (), VINE_LEN, "any")
    add("twall_2000", build_wall, (), W, "any")
    add("twall_steps", build_steps, (), 3.4, "any")
