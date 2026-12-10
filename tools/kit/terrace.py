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
    p.quad("Rubble", [(-W / 2, -0.004, 0.0), (W / 2, -0.004, 0.0), (W / 2, -0.004, H), (-W / 2, -0.004, H)], facing=(0, -1, 0), shade=0.5)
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
        p.box("Rubble", (x + GAP, -out, -0.03), (x + w - GAP, 0.42, t), bevel=0.018, shade=rnd.uniform(0.95, 1.12))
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


def register(add):
    add("twall_2000", build_wall, (), W, "any")
    add("twall_steps", build_steps, (), 3.4, "any")
