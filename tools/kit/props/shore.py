"""Borgo harbour kit, part 2: shore pieces (quay wall, quay corner, water steps, slipway,
strata rocks, pebble beach).

Run:  python3 tools/kit/props/shore.py [--only a,b]
Writes godot/kit/props/shore/*.glb and the "shore" group of godot/data/kit_dock.json.

Conventions (same as dock.py): origin at the top edge of the piece on the sea side, at
quay / deck height (z = 0); the sea is towards Blender -Y (Godot +Z); water line z = -1.2.
Quay pieces tile along X every 2.4 m.
"""
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as C  # noqa: E402
import dock as D  # noqa: E402
from common import M, Part, Vector, bake_ao, node, instance  # noqa: E402
import bpy  # noqa: E402

GROUP = "shore"
OUT_DIR = os.path.join(C.OUT_ROOT, GROUP)
WATER = D.WATER
BED = -3.6

C.COLOURS.update({
    "Rock": ((0.47, 0.47, 0.45), 0.85, {}),
    "RockWet": ((0.24, 0.25, 0.24), 0.45, {}),
    "Shingle": ((0.46, 0.45, 0.42), 0.95, {}),
    "Setts": ((0.58, 0.55, 0.50), 0.9, {}),
})
SLOT_NOTES = {
    "Rock": "bedrock: TEXTURED (assets/textures/cliff_side, greyed), layers lined up with the carved ledges; wet parts darkened in the baked colour",
    "Shingle": "beach between the modelled pebbles: TEXTURED (assets/textures/ganges_river_pebbles)",
    "Setts": "slipway surface: TEXTURED (assets/textures/cobblestone_floor_001)",
}


def _tally():
    D.T = D.Tally()
    return D.T


def weed_line(p, rng, x0, x1, y, n=80):
    for _ in range(n):
        xx = rng.uniform(x0, x1)
        zz = WATER + 0.02 - rng.uniform(0.0, 0.3) ** 1.5
        p.sphere("Weed", (rng.uniform(0.04, 0.11), 0.018, rng.uniform(0.02, 0.05)), 5, 3, m=M((xx, y - 0.012, zz)))


def coping(p, rng, x0, x1, y0, depth, z=0.0):
    x = x0
    while x < x1 - 0.02:
        ln = min(rng.uniform(0.55, 1.0), x1 - x)
        p.tone = rng.uniform(0.85, 1.05)
        p.rbox("Stone", (ln - 0.015, depth, 0.2), rng, bevel=0.045, jitter=0.01, cuts=1, freq=4.0,
               m=M(((x + x + ln) / 2, y0 + depth / 2, z - 0.2)))
        p.tone = None
        D.T.stone += ln * depth * 0.2
        x += ln


# ---------------------------------------------------------------- quay

def quay_wall():
    T = _tally()
    roots = []
    for vname, seed in (("A", 3), ("B", 17), ("C", 29)):
        rng = random.Random(seed)
        p = Part("quay")
        coping(p, rng, -1.2, 1.2, 0.0, 0.75)
        D.stone_courses(p, rng, -1.2, 1.2, 0.04, 0.6, -0.2, -0.2 + (WATER - 0.8 + 0.2), course=(0.24, 0.44))
        D.stone_courses(p, rng, -1.2, 1.2, 0.04, 0.6, WATER - 0.8, BED, course=(0.5, 0.8))
        weed_line(p, rng, -1.2, 1.2, 0.0)
        if vname == "B":      # iron mooring ring
            ring = [Vector((0.3 + 0.08 * math.cos(a), -0.0, -0.7 + 0.08 * math.sin(a))) for a in [D.TAU * k / 14 for k in range(14)]]
            p.sweep("Iron", ring, radius=0.012, segs=6, closed=True, caps=False)
            D.bolt_head(p, (0.3, 0.02, -0.61), (0, -1, 0), r=0.026)
        if vname == "C":      # a drain spout with a rust streak
            p.box("Stone", (-0.5, -0.12, -0.55), (-0.38, 0.05, -0.47), bevel=0.01)
            p.add("Iron", [Vector((-0.5, -0.005, -0.56)), Vector((-0.38, -0.005, -0.56)), Vector((-0.41, -0.005, -1.15)),
                           Vector((-0.47, -0.005, -1.15))], [(0, 3, 2, 1)])
        ob = p.finish(name=f"Quay_{vname}")
        D.use_lib([ob])
        bake_ao(ob, ground=False, dist=0.1, rays=12, strength=0.8)
        n = node(vname)
        ob.parent = n
        roots.append(n)
    return roots, {"length_m": 2.4, "tile_x_m": 2.4, **T.as_dict(),
                   "note": "Quay face 2.4 m long, coping top at 0, face at the origin, stone down to 3.6 m below. "
                           "Tile along X. Variants A plain, B iron ring, C drain spout."}


def quay_corner():
    T = _tally()
    rng = random.Random(41)
    p = Part("corner")
    # outer corner: the face along X (sea at -Y) turns to a face along Y (sea at +X)
    coping(p, rng, -0.6, 0.6, 0.0, 0.75)
    D.stone_courses(p, rng, -0.6, 0.6, 0.04, 0.6, -0.2, BED, course=(0.24, 0.44))
    # big quoin stones up the corner
    z = -0.2
    k = 0
    while z > BED:
        h = rng.uniform(0.32, 0.45)
        p.tone = rng.uniform(0.85, 1.05)
        L = 0.75 if k % 2 == 0 else 0.5
        if k % 2 == 0:
            p.rbox("Stone", (L, 0.55, h - 0.02), rng, bevel=0.05, jitter=0.015, cuts=1, m=M((0.6 + 0.0, 0.25, z - h)))
        else:
            p.rbox("Stone", (0.55, L, h - 0.02), rng, bevel=0.05, jitter=0.015, cuts=1, m=M((0.6 + 0.0, L / 2 - 0.02, z - h)))
        p.tone = None
        z -= h
        k += 1
    weed_line(p, rng, -0.6, 0.9, 0.0, 40)
    ob = p.finish(name="Quay_corner")
    D.use_lib([ob])
    bake_ao(ob, ground=False, dist=0.1, rays=12, strength=0.8)
    return [ob], {"length_m": 1.2, **T.as_dict(),
                  "note": "Outer corner: joins a quay_wall run ending at x = -0.6 (Godot) and turns the corner at "
                          "x = +0.6; the next run continues rotated 90 degrees."}


def quay_steps():
    """Water steps: a flight let into the quay, running along the face and down to below the
    water line, with a low parapet on the sea side cut away."""
    T = _tally()
    rng = random.Random(53)
    p = Part("steps")
    # back wall (the quay behind the flight) and coping each side of the cut
    coping(p, rng, -1.2, 1.2, 0.95, 0.4)
    D.stone_courses(p, rng, -1.2, 1.2, 0.95, 0.4, -0.2, BED, course=(0.24, 0.44))
    # treads: 11 steps of 0.19 m going down towards +X, each 0.21 m deep, 0.9 m wide
    n = 11
    rise, run = 0.19, 0.21
    x = -1.15
    z = 0.0
    for k in range(n):
        z -= rise
        slot = "Stone" if z > WATER - 0.05 else "StoneWet"
        p.tone = rng.uniform(0.78, 1.0) * (0.92 if k % 3 == 0 else 1.0) * (0.55 if slot == "StoneWet" else 1.0)
        p.rbox(slot, (run + 0.05, 0.92, 0.16), rng, bevel=0.03, jitter=0.008, cuts=1, m=M((x + run / 2 + 0.02, 0.48, z - 0.16)))
        # worn nosing: the middle of each tread is a touch lower
        p.tone = None
        x += run
    # the landing at the bottom and the mass under the flight
    p.tone = 0.45
    p.rbox("StoneWet", (2.4 - (x + 1.2) + 0.02, 0.92, 0.3), rng, bevel=0.03, jitter=0.01, m=M(((x + 1.2) / 2, 0.48, z - 0.3)))
    p.tone = None
    D.stone_courses(p, rng, -1.2, 1.2, 0.02, 0.05, z - 0.3, BED, course=(0.24, 0.44))
    weed_line(p, rng, -1.2, 1.2, 0.02, 40)
    ob = p.finish(name="Quay_steps")
    D.use_lib([ob])
    bake_ao(ob, ground=False, dist=0.1, rays=12, strength=0.8)
    return [ob], {"length_m": 2.4, "tile_x_m": 2.4, **T.as_dict(),
                  "note": "Water steps let into the quay, 2.4 m of frontage: the flight runs down along the face "
                          "(towards Godot +X) to a landing below the water line. Tiles with quay_wall."}


# ---------------------------------------------------------------- slipway

def slipway():
    """A stone slipway for hauling gozzi out: setts, timber skids, kerbs, a capstan post."""
    T = _tally()
    rng = random.Random(61)
    p = Part("slip")
    Wd, Ln = 3.2, 7.0
    drop = 2.1                          # from quay height to 0.9 m below the water line
    def zat(y):
        return -drop * (-y / Ln)
    # setts: one sloping surface carrying the cobblestone texture, in strips so the part
    # below the water line can be darkened
    nstrip = 20
    for k in range(nstrip):
        y0, y1 = -Ln * k / nstrip, -Ln * (k + 1) / nstrip
        zc = zat((y0 + y1) / 2)
        p.tone = 1.0 if zc > WATER + 0.1 else (0.75 if zc > WATER - 0.1 else 0.5)
        L0, L1 = -y0 * math.hypot(1, drop / Ln), -y1 * math.hypot(1, drop / Ln)
        T_ = 1.2
        p.add("Setts", [Vector((-Wd / 2, y0, zat(y0))), Vector((Wd / 2, y0, zat(y0))), Vector((Wd / 2, y1, zat(y1))),
                        Vector((-Wd / 2, y1, zat(y1)))], [(0, 1, 2, 3)],
              uvs=[(-Wd / 2 / T_, -L0 / T_), (Wd / 2 / T_, -L0 / T_), (Wd / 2 / T_, -L1 / T_), (-Wd / 2 / T_, -L1 / T_)])
        p.tone = None
    # two timber skids the keel runs on, greased dark in the middle
    for sx in (-0.35, 0.35):
        D.beam(p, (sx, 0.0, 0.01), (sx, -Ln + 0.2, -drop + 0.03), 0.14, 0.09, up=(0, 0, 1), rng=rng, segs=4, tone=0.7)
        for k in range(8):
            yy = -0.4 - k * 0.85
            D.bolt_head(p, (sx, yy, zat(yy) + 0.06), (0, 0, 1), r=0.012)
    # kerbs each side
    for s in (-1, 1):
        D.beam(p, (s * (Wd / 2 + 0.12), 0.0, -0.05), (s * (Wd / 2 + 0.12), -Ln, -drop - 0.05), 0.25, 0.3, up=(0, 0, 1),
               slot="Stone", rng=rng, segs=3, tone=0.85)
    # a wooden capstan post at the top, rope run down the slip
    cap = Vector((Wd / 2 + 0.7, 0.9, 0.0))
    p.lathe("Timber", [(0.16, 0.0), (0.16, 0.5), (0.13, 0.55), (0.13, 0.85), (0.19, 0.9), (0.19, 1.0), (0.0, 1.02)], 12,
            m=M(cap), cap_bottom=True)
    for a in (0, 90):
        D.beam(p, cap + Vector((0, 0, 0.78)), cap + Vector((0, 0, 0.78)) + Vector((math.cos(math.radians(a)), math.sin(math.radians(a)), 0)) * 0.9,
               0.05, 0.05, rng=rng, tone=0.8)
        D.beam(p, cap + Vector((0, 0, 0.78)), cap + Vector((0, 0, 0.78)) - Vector((math.cos(math.radians(a)), math.sin(math.radians(a)), 0)) * 0.9,
               0.05, 0.05, rng=rng, tone=0.8)
    turns = [cap + Vector((0.14 * math.cos(t), 0.14 * math.sin(t), 0.6 + t * 0.006)) for t in [k * 0.6 for k in range(30)]]
    p.sweep("Rope", turns, radius=0.012, segs=5)
    p.sweep("Rope", [turns[-1], Vector((0.4, -0.5, zat(-0.5) + 0.1)), Vector((0.0, -1.8, zat(-1.8) + 0.08))], radius=0.012, segs=5)
    ob = p.finish(name="Slipway")
    D.use_timber_texture([ob])
    D.use_lib([ob])
    D.use_lib([ob], {"Setts": ("Setts", "cobblestone_floor_001", None, 1.2)}, uv=False)
    bake_ao(ob, ground=False, dist=0.12, rays=12, strength=0.8)
    return [ob], {"length_m": Ln, "width_m": Wd, **T.as_dict(),
                  "slope_deg": round(math.degrees(math.atan(drop / Ln)), 1),
                  "boat_rest": {"x": 0.0, "skid_top_above_surface_m": 0.05,
                                "rule": "a hauled-up boat at distance d from the top lies along the slope: pitch it by "
                                        "slope_deg (bow down towards the sea) and set its keel on the skids at "
                                        "y = -d * tan(slope) + 0.05"},
                  "note": "Slipway 3.2 m wide running 7 m out from the quay edge, from quay height down to 0.9 m "
                          "below the water line. Gozzo 'Beached' sits on its skids. Capstan to its right at the top."}


# ---------------------------------------------------------------- rocks

def strata_rock(name, size, seed, dip=58.0, layer=0.42, wet_line=True, smooth=False, ledge=1.0, round_=0.55, base=None, lumps=0.12):
    """Layered grey rock as one weathered mass: an irregular dome whose surface is cut into
    ledges along tilted bedding planes (the folded sandstone and shale at Riomaggiore), with
    harder pale beds standing proud and softer dark ones eroded back. size = (x, y, height of
    the top above the deck level z = 0); the base goes down to the sea bed."""
    T = _tally()
    rng = random.Random(seed)
    p = Part(name)
    sx, sy, top = size
    bot = BED if base is None else base
    h = top - bot
    strike = math.radians(rng.uniform(0, 180))
    dipr = math.radians(dip)
    nrm = Vector((math.sin(dipr) * math.cos(strike), math.sin(dipr) * math.sin(strike), math.cos(dipr)))
    off = Vector((rng.uniform(-9, 9), rng.uniform(-9, 9), rng.uniform(-9, 9)))
    hard = [rng.random() < 0.35 for _ in range(200)]
    segs = max(32, int((sx + sy) * 11))
    rings = max(16, int(h * 9))
    rows = []
    tones = []
    for i in range(segs + 1):
        a = math.tau * (i % segs) / segs
        row = []
        for j in range(rings + 1):
            t = j / rings
            # profile: steep sides, rounded top; the base flares a little on the sea bed
            el = t * math.pi / 2
            rx = 0.5 * sx * (math.cos(el) ** round_) * (1 + 0.12 * (1 - t) ** 3)
            ry = 0.5 * sy * (math.cos(el) ** round_) * (1 + 0.12 * (1 - t) ** 3)
            z = bot + h * (math.sin(el) ** 0.8)
            lean = Vector((0.18 * sx, -0.1 * sy, 0)) * (t ** 1.5)      # crest off-centre: one side steeper
            v = Vector((rx * math.cos(a), ry * math.sin(a), z)) + lean
            d = Vector((math.cos(a), math.sin(a), 0.6 * t))
            # big lumps
            v += d * (lumps * min(sx, sy) * C.noise.noise(v * (1.0 / max(1.0, min(sx, sy) * 0.4)) + off))
            # bedding: ledges where each bed ends; hard beds stand out, soft beds are cut back
            s = v.dot(nrm) / layer
            k = int(math.floor(s))
            f = s - k
            bed = hard[k % 200]
            # the sea wears ledges smooth: full ledges only well above the splash zone
            wear = min(1.0, max(0.0, (v.z - (WATER + 0.3)) / 1.2))
            cut = ((0.0 if bed else 0.2) + 0.15 * (f ** 3)) * ledge * (0.25 + 0.75 * wear)
            v -= d * cut * (1 + 0.5 * C.noise.noise(v * 3 + off))
            # small cracks across the beds
            v -= d * 0.03 * ledge * max(0.0, C.noise.noise(v * 2.5 + off * 2) - 0.2)
            if j == rings:
                v = Vector((lean.x, lean.y, row[-1].z + 0.01)) if row else v
            row.append(v)
            tones.append((k, bed))
        rows.append(row)
    p.grid("Rock", rows, smooth=smooth, flip=False)
    ob = p.finish(name=name)
    # colour by bed and wetness: hard beds pale, soft beds dark; below the splash line dark
    me = ob.data
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(me)
    tone_layer = bm.faces.layers.float.new("tone")
    mats = [m.name.split(".")[0] for m in me.materials]
    for name_ in ("Weed",):
        if name_ not in mats:
            me.materials.append(C.material(name_))
            mats.append(name_)
    for f in bm.faces:
        c = f.calc_center_median()
        s = c.dot(nrm) / layer
        k = int(math.floor(s))
        bed = hard[k % 200]
        tone = (1.25 if bed else 0.72) * (0.9 + 0.2 * (C.noise.noise(c * 0.7 + off) * 0.5 + 0.5))
        if c.z < WATER - 0.05:
            tone *= 0.5
        elif c.z < WATER + 0.08 - 0.12 * max(0.0, C.noise.noise(c * 2.2 + off)) and f.normal.z < 0.6 \
                and C.noise.noise(c * 1.6 + off * 3) > -0.05:
            f.material_index = mats.index("Weed")
            tone = 0.75 + 0.3 * (C.noise.noise(c * 4 + off) * 0.5 + 0.5)
        elif c.z < WATER + 0.45:
            tone *= 0.7 + 0.3 * (c.z - WATER) / 0.45
        f[tone_layer] = tone - 1.0
    # texture: cliff_side's layers run along its image rows, so v follows the bedding normal and
    # the image's layers line up with the carved ledges; u runs along the strike
    uvl = bm.loops.layers.uv.active or bm.loops.layers.uv.new("UVMap")
    sdir = Vector((math.cos(strike + math.pi / 2), math.sin(strike + math.pi / 2), 0))
    tdir = nrm.cross(sdir)
    tile = 2.6
    for f in bm.faces:
        side = abs(f.normal.dot(sdir)) > 0.75
        for lp in f.loops:
            c = lp.vert.co
            u = (c.dot(tdir) if side else c.dot(sdir)) / tile
            lp[uvl].uv = (u, c.dot(nrm) / tile)
    bm.to_mesh(me)
    bm.free()
    bake_ao(ob, ground=False, dist=0.5, rays=12, strength=0.9)
    D.use_lib([ob], {"Rock": ("Rock", "cliff_side", {"tint": (0.17, 0.17, 0.165), "keep": 0.06, "contrast": 0.9}, 2.6)}, uv=False)
    T.stone += sx * sy * h * 0.5
    return ob


def rocks():
    roots = []
    meta = {}
    for vname, size, seed in (("Small", (1.8, 1.4, -0.75), 3), ("Medium", (4.2, 3.2, 0.7), 9), ("Large", (8.5, 5.8, 2.6), 21)):
        ob = strata_rock(f"Rock_{vname}", size, seed, dip=40.0, layer=0.3, smooth=True, ledge=0.12, round_=0.95, lumps=0.07)
        n = node(vname)
        ob.parent = n
        roots.append(n)
        meta[vname] = {"footprint_m": [size[0], size[1]], "top_y": size[2]}
    return roots, {"sizes": meta, "note": "Strata rocks rising from the sea bed (3.6 m down). Small breaks the "
                   "surface only as a reef just under the water; Medium and Large stand above it. Rotate and scale "
                   "freely; overlap them to build a rocky shore or a breakwater foot."}


def boulders():
    """Sea boulders: rounded and wave-polished, the bedding showing only as soft bands and
    shallow grooves. Each one sits on the sea bed in its own hollow of rubble."""
    roots, meta = [], {}
    for vname, size, seed, base in (("Small", (1.0, 0.8, -0.85), 5, -1.9), ("Medium", (2.0, 1.6, -0.35), 13, -2.6),
                                    ("Large", (3.4, 2.6, 0.4), 27, BED)):
        ob = strata_rock(f"Boulder_{vname}", size, seed, dip=40.0, layer=0.3, smooth=True, ledge=0.12, round_=0.95,
                         base=base, lumps=0.07)
        n = node(vname)
        ob.parent = n
        roots.append(n)
        meta[vname] = {"footprint_m": [size[0], size[1]], "top_y": size[2], "bottom_y": base}
    return roots, {"sizes": meta, "note": "Rounded sea boulders for the water's edge and the foot of a breakwater. "
                   "Small and Medium sit in shallow water (bottom 1.9 and 2.6 m below the deck level); Large goes to "
                   "the sea bed. Rotate, scale and cluster freely."}


# ---------------------------------------------------------------- pebble beach

def beach():
    T = _tally()
    rng = random.Random(71)
    p = Part("beach")
    Wd, back, front = 4.8, 3.5, -4.5        # from 3.5 m inland to 4.5 m out
    top, low = -0.03, -2.0
    nx, ny = 24, 32
    def zat(x, y):
        t = (back - y) / (back - front)
        z = top + (low - top) * (t ** 1.3)
        z += 0.12 * math.sin(t * 9.0) * (1 - t) + 0.04 * C.noise.noise(Vector((x * 0.8, y * 0.8, 3.0)))
        return z
    rows = []
    for i in range(nx + 1):
        x = -Wd / 2 + Wd * i / nx
        rows.append([Vector((x, back - (back - front) * j / ny, zat(x, back - (back - front) * j / ny))) for j in range(ny + 1)])
    p.grid("Shingle", rows, smooth=True, flip=True, uvs=[[(v.x / 1.5, v.y / 1.5) for v in row] for row in rows])
    # pebbles: rounded and flattened, bigger near the water line where the waves sort them
    pts = []
    for k in range(800):
        x = rng.uniform(-Wd / 2 + 0.1, Wd / 2 - 0.1)
        y = rng.uniform(front + 1.0, back - 0.2)
        near = math.exp(-((zat(x, y) - WATER) / 0.5) ** 2)
        if rng.random() > 0.55 + 0.45 * near:
            continue
        s = rng.uniform(0.025, 0.06) * (1 + 0.8 * near)
        z = zat(x, y)
        slot = "Stone" if z > WATER + 0.1 else "StoneWet"
        p.tone = rng.uniform(0.6, 1.25) * (0.55 if slot == "StoneWet" else 1.0)
        p.sphere(slot, (s * rng.uniform(1.0, 1.6), s, s * rng.uniform(0.45, 0.7)), 4, 3,
                 m=M((x, y, z + s * 0.25), (0, 0, rng.uniform(0, 360))))
        p.tone = None
    # a line of dried weed and a bit of driftwood at the high-water mark
    for k in range(60):
        x = rng.uniform(-Wd / 2, Wd / 2)
        yhw = back - 1.4 + 0.25 * math.sin(x * 1.7)
        p.sphere("Weed", (rng.uniform(0.04, 0.1), rng.uniform(0.03, 0.06), 0.012), 5, 3, m=M((x, yhw + rng.uniform(-0.15, 0.15), zat(x, yhw) + 0.01)))
    D.beam(p, (-1.3, 1.95, zat(-1.3, 1.95) + 0.04), (-0.4, 2.2, zat(-0.4, 2.2) + 0.04), 0.09, 0.07, rng=rng, tone=1.15, segs=3, twist=0.4)
    ob = p.finish(name="Beach")
    D.use_timber_texture([ob])
    D.use_lib([ob])
    D.use_lib([ob], {"Shingle": ("Shingle", "ganges_river_pebbles", None, 1.5)}, uv=False)
    bake_ao(ob, ground=False, dist=0.08, rays=10, strength=0.8)
    return [ob], {"tile_x_m": Wd, **T.as_dict(),
                  "note": "Pebble beach strip 4.8 m wide (tiles along X), from 3.5 m inland at +0.3 down to 2 m "
                          "below the water line 4.5 m out. Origin at the water's edge line, quay height."}


PIECES = [
    ("quay_wall_2400", quay_wall, "Stone quay face with coping, 2.4 m, tiles along X. Variants A, B (ring), C (drain)."),
    ("quay_corner", quay_corner, "Outer corner of the quay with long quoin stones."),
    ("quay_steps_2400", quay_steps, "Water steps let into the quay, with an iron handrail."),
    ("slipway", slipway, "Stone slipway with timber skids, kerbs and a capstan, for hauling boats out."),
    ("rocks_strata", rocks, "Big sea rocks rising from the sea bed, worn smooth all over like the sea boulders; "
     "the layers show only as soft bands. Variants Small, Medium, Large."),
    ("boulders_sea", boulders, "Rounded, wave-polished sea boulders. Variants Small, Medium, Large."),
    ("beach_pebble_4800", beach, "Pebble beach strip 4.8 m wide sloping into the sea."),
]


def build_all(only=None):
    entries = {}
    data = json.load(open(D.MANIFEST)) if os.path.exists(D.MANIFEST) else {"groups": {}}
    entries = data["groups"].get(GROUP, {})
    for name, fn, desc in PIECES:
        if only and name not in only:
            continue
        C.clear_scene()
        D._TEX.clear()
        roots, meta = fn()
        path = os.path.join(OUT_DIR, name + ".glb")
        D.export(roots, path)
        bpy.context.view_layer.update()
        ent = {"file": os.path.relpath(path, C.GODOT).replace(os.sep, "/"), "description": desc,
               "slots": C.slots_of(roots), "size_m": C.describe(roots), "tris": C.tri_count(roots),
               "file_kb": round(os.path.getsize(path) / 1024)}
        if len(roots) > 1 or roots[0].type == "EMPTY":
            ent["variants"] = {r.name: {"tris": C.tri_count([r]), "size_m": C.describe([r])} for r in roots}
        ent.update(meta)
        entries[name] = ent
        print(f"wrote {name}.glb  tris={ent['tris']}  kb={ent['file_kb']}")
    data["groups"][GROUP] = entries
    data.setdefault("slots", {}).update(SLOT_NOTES)
    with open(D.MANIFEST, "w") as f:
        json.dump(data, f, indent=1)
        f.write("\n")


if __name__ == "__main__":
    only = None
    if "--only" in sys.argv:
        only = sys.argv[sys.argv.index("--only") + 1].split(",")
    build_all(only)
