"""Hillside kit pieces (v1.42): what a house stands on where the ground falls away.

Replaces the stone drawn in code by godot/scripts/plot_field.gd (v1.24). Pieces:
- base_2400: a run of battered rubble wall 2.4 m wide, hanging 5 m down from the floor line. The
  game buries whatever is below the ground, so one piece serves any height. Three stone patterns
  for walls facing open ground (RunA..C) and three for walls on a lane (LaneA..C, which lean less),
  and Band: the dressed stone course along the top. Stretched along the wall like a bay.
- base_quoins: big corner stones. QuoinA runs along +x from a corner at x = 0 (every other
  course), QuoinB along -x (the courses between), so two walls meeting at any angle lock
  together the way real quoins do. LaneQuoinA/B are the same for the gentler lean of a lane wall.
- base_door: a low cellar door: stone jambs, a brick arch, boarded leaves, a threshold.
- base_vent: a small barred opening with a stone frame.

Pivots. Runs, band and quoins: the floor line (z = 0) on the house wall's outer face; they hang
below it. Door: the ground, centre of the opening, on the wall surface. Vent: centre of the
opening on the wall surface. All face -Y in Blender (+Z in Godot) like every kit piece.

The lean is read from godot/data/plots.json -> hill.base so the pieces and the game's rules cannot
drift apart; the band and door sizes stand below, only the pieces need them. Re-run `python make_kit.py --only base_` after changing them.
"""
import json
import math
import os
import random

from kit_common import *   # noqa: F401,F403  (bpy first)
import parts

with open(os.path.join(ROOT, "godot", "data", "plots.json")) as _f:
    B = json.load(_f)["hill"]["base"]
B.update(band_h=0.16, band_out=0.09, door_w=1.0)     # the top band's height and how far it stands out, the cellar door's width

BASE_W = 2.4
DROP = 5.0             # how far a run hangs below the floor line
TOP_OUT = 0.07         # the base stands this far proud of the house wall at its top
COURSE = 0.34          # height of one quoin
GREY = (0.80, 0.77, 0.71)
BRICK = (0.74, 0.43, 0.33)


def _out(z, lean):
    """How far the face of the base stands out at depth z (z is negative below the floor)."""
    return TOP_OUT + min(B["batter_max"], lean * -z)


def _run(name, lean, seed, party=False):
    """One stretch of rubble wall: an uneven face, with a scatter of stones standing proud."""
    p = Part(name)
    rnd = random.Random(seed)
    nx, nz = 1, 20     # a true plane: the stone texture is laid by direction, and an uneven face came out as patches
    grid = []
    for j in range(nz + 1):
        z = -DROP * j / nz
        row = []
        for i in range(nx + 1):
            x = -BASE_W / 2 + BASE_W * i / nx
            side = i in (0, nx)
            fixed = side or j == 0          # the sides and top stay true so runs join without a gap
            bump = 0.0
            xj = zj = 0.0
            row.append((x + xj, -((0.0 if party else _out(z, lean)) + bump), z + zj))
        grid.append(row)
    for j in range(nz):
        for i in range(nx):
            p.quad("Rubble", [grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]],
                   facing=(0, -1, 0), shade=1.0)
    # stones standing a little proud, more of them near the top where they are seen
    for k in range(0 if party else 16):
        w = rnd.uniform(0.22, 0.5)
        h = rnd.uniform(0.14, 0.28)
        x = rnd.uniform(-BASE_W / 2 + w / 2 + 0.06, BASE_W / 2 - w / 2 - 0.06)
        z = -0.28 - (rnd.random() ** 1.5) * 3.6
        o = _out(z, lean)
        proud = rnd.uniform(0.012, 0.035)
        rot = Matrix.Rotation(-math.atan(lean), 3, "X")
        p.box("Rubble", (x - w / 2, -(o + proud), z - h / 2), (x + w / 2, -(o - 0.05), z + h / 2),
              bevel=0.02, rot=rot, shade=rnd.uniform(0.94, 1.06))
    return p.finish()


def _band():
    """The dressed course along the top of the base: square below, weathered (sloped) on top."""
    p = Part("Band")
    bo = TOP_OUT + B["band_out"]
    bh = B["band_h"]
    prof = [(0.0, -bh), (bo - 0.015, -bh), (bo, -bh + 0.015), (bo, -0.04), (bo - 0.035, 0.006), (0.0, 0.006)]
    rnd = random.Random(7)
    x = -BASE_W / 2
    while x < BASE_W / 2 - 0.01:                 # in stones of uneven length, so joints show
        x1 = min(BASE_W / 2, x + rnd.uniform(0.5, 0.9))
        if BASE_W / 2 - x1 < 0.3:
            x1 = BASE_W / 2
        parts.run(p, "Stone", prof, x + 0.004, x1 - 0.004, shade=rnd.uniform(0.9, 1.0))
        x = x1
    return p.finish()


def build_base():
    objs = []
    for k, n in enumerate("ABC"):
        objs.append(_run("Run" + n, B["batter"], 100 + k))
    for k, n in enumerate("ABC"):
        objs.append(_run("Lane" + n, B["batter_lane"], 200 + k))
    objs.append(_run("Party", 0.0, 300, party=True))   # flush and plain: between two houses
    objs.append(_band())
    return objs, {"kind": "base", "height": DROP, "ao_wall": False,
                  "runs": ["RunA", "RunB", "RunC"], "lane_runs": ["LaneA", "LaneB", "LaneC"], "band": "Band", "party": "Party",
                  "drop": DROP, "top_out": TOP_OUT}


def _quoins(name, lean, sign, start, seed):
    """Corner stones along one wall. sign +1: the wall runs towards +x from the corner; -1:
    towards -x. start: 0 or 1, which courses this wall's long stones take."""
    p = Part(name)
    rnd = random.Random(seed)
    n = int(DROP / COURSE)
    for c in range(start, n, 2):
        z1 = -c * COURSE - 0.008 - (B["band_h"] if c == 0 else 0.0)
        z0 = -(c + 1) * COURSE + 0.008
        zm = (z0 + z1) / 2
        length = rnd.uniform(0.48, 0.66)
        past = _out(zm, B["batter"]) + 0.035        # reaches past the corner to cover the other wall's lean
        face = _out(zm, lean) + rnd.uniform(0.03, 0.05)
        xa, xb = sorted((-sign * past, sign * length))
        rot = Matrix.Rotation(-math.atan(lean), 3, "X")
        p.box("Rubble", (xa, -face, z0), (xb, 0.28, z1), bevel=0.022, rot=rot, shade=rnd.uniform(1.12, 1.28))
    return p.finish()


def build_quoins():
    objs = [_quoins("QuoinA", B["batter"], 1, 0, 31), _quoins("QuoinB", B["batter"], -1, 1, 32),
            _quoins("LaneQuoinA", B["batter_lane"], 1, 0, 33), _quoins("LaneQuoinB", B["batter_lane"], -1, 1, 34)]
    return objs, {"kind": "base_quoins", "height": DROP, "ao_wall": False, "course": COURSE}


DOOR_SPRING = 1.14
DOOR_RISE = 0.22
DOOR_RING = 0.19


def build_door():
    """A cellar door: its whole height (opening, arch ring) is under 1.6 m so it fits below the
    band wherever hill.base.door_from of base shows."""
    p = Part("Door")
    ow = B["door_w"] / 2
    out = 0.15          # the frame stands this far proud at the ground
    back = 0.14         # and runs this far into the wall, so the wall's lean leaves no gap
    rnd = random.Random(5)
    # jambs in three stones a side
    for sx in (-1, 1):
        z = 0.0
        k = 0
        for hgt in (0.44, 0.34, DOOR_SPRING - 0.78):
            xa, xb = sorted((sx * ow, sx * (ow + 0.20 + (0.05 if k % 2 == 0 else 0.0))))
            p.box("Stone", (xa, -out, z + 0.004), (xb, back, z + hgt - 0.004), bevel=0.016,
                  shade=tuple(c * rnd.uniform(0.92, 1.0) for c in GREY))
            z += hgt
            k += 1
    # the brick arch
    R = (ow * ow + DOOR_RISE * DOOR_RISE) / (2 * DOOR_RISE)
    cz = DOOR_SPRING + DOOR_RISE - R
    a0 = math.atan2(DOOR_SPRING - cz, -ow)
    a1 = math.atan2(DOOR_SPRING - cz, ow)
    n = 13
    for k in range(n):
        b0 = a0 + (a1 - a0) * (k + 0.06) / n
        b1 = a0 + (a1 - a0) * (k + 0.94) / n
        pts = [(R * math.cos(a), cz + R * math.sin(a)) for a in (b0, b1)]
        pts += [((R + DOOR_RING) * math.cos(a), cz + (R + DOOR_RING) * math.sin(a)) for a in (b1, b0)]
        p.prism("Stone", pts, "y", -out + 0.01, back, shade=tuple(c * rnd.uniform(0.82, 1.0) for c in BRICK))
    # the dark of the doorway behind the leaves, then the leaves set back inside the frame
    p.poly("Interior", [(x, -0.012, z) for (x, z) in parts.outline_arch(ow, 0.0, DOOR_SPRING, DOOR_RISE)],
           facing=(0, -1, 0))
    parts.plank_doors(p, ow - 0.01, 0.05, DOOR_SPRING, -0.07, arch=(DOOR_SPRING, DOOR_RISE), mat="Wood", leaves=2)
    # threshold
    p.box("Stone", (-ow - 0.27, -out - 0.10, -0.25), (ow + 0.27, back, 0.05), bevel=0.015,
          shade=tuple(c * 0.92 for c in GREY))
    return [p.finish()], {"kind": "base_door", "height": DOOR_SPRING + DOOR_RISE + DOOR_RING, "base": ["Door"],
                          "needs": round(DOOR_SPRING + DOOR_RISE + DOOR_RING + 0.03, 3)}


def build_vent():
    p = Part("Vent")
    w, h, out, back = 0.26, 0.16, 0.085, 0.14
    rnd = random.Random(9)
    tone = lambda: tuple(c * rnd.uniform(0.9, 1.0) for c in GREY)   # noqa: E731
    p.box("Stone", (-w - 0.13, -out, h), (w + 0.13, back, h + 0.13), bevel=0.014, shade=tone())        # lintel
    p.box("Stone", (-w - 0.16, -out - 0.02, -h - 0.11), (w + 0.16, back, -h), bevel=0.014, shade=tone())  # sill
    for sx in (-1, 1):
        xa, xb = sorted((sx * w, sx * (w + 0.11)))
        p.box("Stone", (xa, -out + 0.01, -h), (xb, back, h), bevel=0.012, shade=tone())
    p.poly("Interior", [(-w, -0.012, -h), (w, -0.012, -h), (w, -0.012, h), (-w, -0.012, h)], facing=(0, -1, 0))
    for k in range(3):
        x = -w + (2 * w) * (k + 1) / 4
        p.cyl("Iron", (x, -0.045, -h), (x, -0.045, h), 0.011, segs=6)
    return [p.finish()], {"kind": "base_vent", "height": 2 * h + 0.24, "base": ["Vent"], "half_h": h + 0.13}


# ---------------------------------------------------------------- doorsteps (v1.43)

with open(os.path.join(ROOT, "godot", "data", "plots.json")) as _f:
    T = json.load(_f)["hill"]["steps"]

STEP_DROP = 3.0        # how far a landing or a step runs down into the ground
STEP_IN = 0.05         # they start this far off the house wall


def _step_block(name, wide, seed, slab=0.08):
    """A stone slab on a rubble body: the top at z = 0, from the wall outwards. The slab
    overhangs the body a little on the three open sides."""
    p = Part(name)
    rnd = random.Random(seed)
    hw = wide / 2
    y0, y1 = STEP_IN, STEP_IN + T["depth"]
    nose = 0.025
    tone = tuple(c * rnd.uniform(0.9, 1.0) for c in GREY)
    p.box("Stone", (-hw, -y1 - nose, -slab), (hw, -y0, 0.0), bevel=0.012, shade=tone)
    p.box("Rubble", (-hw + 0.004, -y1, -STEP_DROP), (hw - 0.004, -y0, -slab + 0.004), shade=0.95)
    return p.finish()


def build_steps():
    """Landing: at floor level in front of a door that stands above its lane. StepA..C: one
    tread of the flight that runs down along the wall from it. Threshold: the slab at a door
    that is level with its lane."""
    objs = [_step_block("Landing", T["landing"], 41, slab=0.10)]
    for k, n in enumerate("ABC"):
        objs.append(_step_block("Step" + n, T["tread"], 50 + k))
    p = Part("Threshold")
    p.box("Stone", (-0.65, -0.55, -0.08), (0.65, -0.05, 0.02), bevel=0.014, shade=tuple(c * 0.95 for c in GREY))
    objs.append(p.finish())
    return objs, {"kind": "steps", "height": STEP_DROP, "ao_wall": False, "landing": "Landing",
                  "steps": ["StepA", "StepB", "StepC"], "threshold": "Threshold"}


def register(add):
    add("steps", build_steps, (), T["landing"], "any")
    add("base_2400", build_base, (), BASE_W, "any")
    add("base_quoins", build_quoins, (), 0.6, "any")
    add("base_door", build_door, (), B["door_w"] + 0.5, "any")
    add("base_vent", build_vent, (), 0.8, "any")
