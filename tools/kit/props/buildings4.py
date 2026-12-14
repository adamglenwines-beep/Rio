"""Borgo buildings pack 4 (14 Dec 2026): the lime kiln (calcinara), made the same way as packs 1 to 3
(buildings.py, buildings2.py, buildings3.py), at the stand-in's size: a 3.0 x 3.0 m footprint and about
4.6 m to the top of the chimney (the stand-in hut was 3.0 x 3.0 m, 3.4 m walls, roof ridge at 4.6 m).

  lime_kiln   a squat round rubble-stone kiln drum with a battered (sloping) wall and two iron hoops, a
              projecting stone front with an arched stoking mouth (soot-blackened, iron door set aside),
              a low stone dome with a round chimney, soot round the chimney top, brushwood faggots
              (the traditional kiln fuel) against the left side, lumps of burnt lime by the mouth and a
              ladder up the back to the loading rim.

The smoke and the glow in the mouth are not in the model: the game adds them (scripts/kiln_smoke.gd)
only on days the kiln burns. Where they go is in the manifest notes and in data/households.json.

Blender axes: X right, front faces -Y (= +Z in Godot), Z up.

Run:  python3 tools/kit/props/buildings4.py
Writes godot/kit/props/buildings/lime_kiln.glb and godot/data/kit_buildings4.json.
"""
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import buildings2 as B2  # noqa: E402  (imports buildings, bpy and registers pack 2's materials)
from buildings2 import (B, C, M, PI, BPart, beam, blob, blocks, door_notch, outline, plinth, pole, quad,  # noqa: E402
                        rod, room, rope, vring, wall_poly)
from buildings import rock  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

GROUP = "buildings4"
MANIFEST = os.path.join(C.GODOT, "data", "kit_buildings4.json")

B.MATS.update({
    "BldSoot": dict(factor=(0.035, 0.032, 0.03), rough=1.0, tile=1.0, src="flat colour (soot)"),
    "BldQuicklime": dict(B.MATS["BldPlasterWhite"], factor=(0.98, 0.97, 0.93), tile=1.2),
    "BldBrush": dict(factor=(0.30, 0.24, 0.15), rough=0.95, tile=1.0, src="flat colour (dry brushwood)"),
})

R0, R1, ZR = 1.47, 1.2, 3.2          # drum radius at the foot and at the rim, rim height


def drum_r(z):
    """Outside radius of the battered drum at height z."""
    t = max(0.0, min(1.0, z / ZR))
    return R0 + (R1 - R0) * (t ** 0.85)


def faggot(p, a, b, rng, r=0.16, n=16):
    """A bundle of dry brushwood sticks from a to b, tied twice."""
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    side = d.cross(Vector((0, 0, 1)))
    if side.length < 1e-3:
        side = Vector((1, 0, 0))
    side.normalize()
    up = side.cross(d).normalized()
    for k in range(n):
        ang = rng.uniform(0, 2 * PI)
        rr = r * math.sqrt(rng.uniform(0.05, 1.0))
        off = side * (rr * math.cos(ang)) + up * (rr * math.sin(ang))
        s0 = a + off * 0.85 - d * rng.uniform(0.0, 0.12)
        s1 = b + off * 1.25 + d * rng.uniform(0.0, 0.25) + Vector((rng.uniform(-0.04, 0.04), rng.uniform(-0.04, 0.04), rng.uniform(-0.03, 0.05)))
        p.tone = 1.0 + rng.uniform(-0.25, 0.15)
        rod(p, "BldBrush", s0, s1, rng.uniform(0.010, 0.018), segs=4, r2=0.006)
    p.tone = None
    for t in (0.28, 0.7):
        c = a + (b - a) * t
        pts = [c + side * (r * 1.02 * math.cos(2 * PI * k / 10)) + up * (r * 1.02 * math.sin(2 * PI * k / 10)) for k in range(11)]
        rope(p, pts, r=0.012, segs=4)


def lime_kiln(parent, rng):
    p = BPart("lime_kiln")
    p.bevel_min = 0.004
    plinth(p, -1.5, 1.5, -1.5, 1.5, depth=1.2)
    # ---- the drum: battered rubble wall, a dressed stone rim course, a low dome, the chimney
    # below the top of the projecting front the drum leaves a gap where the front stands (so the mouth
    # opens into the kiln, not onto the drum wall); above it, a full ring
    ZP, GAP = 2.1, math.radians(36)
    zl = [-0.05] + [ZP * k / 6 for k in range(1, 7)]
    a0, a1 = -PI / 2 + GAP, 1.5 * PI - GAP
    rows = []
    for i in range(25):
        a = a0 + (a1 - a0) * i / 24
        rows.append([((drum_r(z) + (0.02 if z < 0 else 0.0)) * math.cos(a), (drum_r(z) + (0.02 if z < 0 else 0.0)) * math.sin(a), z) for z in zl])
    p.grid("BldRubble", rows)
    prof = [(drum_r(ZP + (ZR - ZP) * k / 4), ZP + (ZR - ZP) * k / 4) for k in range(5)]
    p.lathe("BldRubble", prof, segs=28)
    p.tone = 0.95
    p.lathe("BldStone", [(R1 + 0.02, ZR - 0.02), (R1 + 0.1, ZR), (R1 + 0.1, ZR + 0.24), (R1 - 0.05, ZR + 0.26)], segs=28, smooth=False)
    p.tone = None
    dome = [(R1 - 0.05, ZR + 0.26), (1.0, ZR + 0.42), (0.78, ZR + 0.58), (0.56, ZR + 0.7), (0.44, ZR + 0.74)]
    p.lathe("BldRubble", dome, segs=24)
    ZC0, ZC1 = ZR + 0.7, 4.45          # the chimney: round rubble stack, stone cap ring, hollow top
    p.lathe("BldRubble", [(0.42, ZC0), (0.4, ZC1 - 0.35)], segs=18)
    p.tone = 0.55                      # soot creeping down from the mouth of the chimney
    p.lathe("BldRubble", [(0.4, ZC1 - 0.35), (0.39, ZC1)], segs=18)
    p.tone = 0.6
    p.lathe("BldStone", [(0.39, ZC1), (0.5, ZC1 + 0.02), (0.5, ZC1 + 0.12), (0.3, ZC1 + 0.13), (0.29, ZC1 - 0.3)], segs=18, smooth=False)
    p.tone = None
    p.lathe("BldSoot", [(0.0, ZC1 - 0.25), (0.3, ZC1 - 0.25)], segs=18, smooth=False)
    # ---- two iron hoops round the drum (they hold the wall against the heat)
    for zb in (1.05, 2.35):
        r = drum_r(zb)
        p.tone = 0.9
        p.lathe("BldIron", [(r - 0.01, zb - 0.045), (r + 0.022, zb - 0.045), (r + 0.022, zb + 0.045), (r - 0.01, zb + 0.045)], segs=32, smooth=False)
        p.tone = None
    # ---- the projecting front with the stoking mouth
    FW, FH, FX0, FY0 = 1.8, 2.05, -0.9, -1.5
    mf = M((FX0, FY0, 0))
    MW, MS = 0.82, 0.72                # mouth width and springing height
    mouth = door_notch(FW / 2, MW, MS, "arch")
    wall_poly(p, "BldRubble", outline(FW, FH, doors=[mouth]), [], m=mf, rim=0.75, reveal=0.75, grid=0.6)
    for xs in (-0.001, FW - 0.11):      # solid side walls of the front (the outline's own rims face inwards)
        p.box("BldRubble", (xs, 0.0, -0.05), (xs + 0.111, 0.76, FH), m=mf)
    vring(p, ["BldStone", "BldStoneDark"], FW / 2, MS, MW / 2, MW / 2 + 0.22, 0, PI, 9, mf, rng=rng, alt=0.05)
    for sx in (-1, 1):                 # dressed jambs
        blocks(p, "BldStone", mf, FW / 2 + sx * (MW / 2 + 0.11), 0.0, MS, 0.22, rng, h=0.24, side=sx, alt=0.1)
    p.tone = 0.9                       # coping slab on the front, sloped back to shed rain
    p.box("BldStone", (-0.08, -0.1, FH), (FW + 0.08, 0.8, FH + 0.14), bevel=0.02, m=mf)
    p.tone = None
    room(p, mf, (FW / 2 - MW / 2, 0.74, 0.0), (FW / 2 + MW / 2, 1.3, MS + MW / 2), "BldSoot", tone=0.25)
    p.box("BldSoot", (FW / 2 - MW / 2, 0.3, 0.0), (FW / 2 + MW / 2, 1.25, 0.02), m=mf)   # ash on the floor of the mouth
    # soot licked up the front over the arch (behind the voussoirs), and a little lime crust at the foot
    sb = [(x, z) for x, z in blob(FW / 2, MS + MW / 2 + 0.3, 0.3, 0.5, rng, n=18) if z > MS + 0.3]
    p.tone = 0.5
    quad(p, "BldStoneDark", [(x, -0.022, z) for x, z in sb], (0, -1, 0), mf)
    p.tone = None
    quad(p, "BldQuicklime", [(x, -0.03, z) for x, z in blob(1.5, 0.22, 0.2, 0.16, rng, n=14) if z >= 0.0], (0, -1, 0), mf)
    # the iron fire door, lifted off and leant against the left side of the front
    dm = M((-1.12, -1.45, 0.0), (15, 0, 90))
    p.tone = 0.8
    p.box("BldIron", (0.0, 0.0, 0.0), (0.62, 0.035, 0.78), bevel=0.01, m=dm)
    for zz in (0.18, 0.6):
        p.box("BldIron", (0.04, -0.025, zz - 0.03), (0.58, 0.0, zz + 0.03), m=dm)
    p.box("BldIron", (0.26, -0.05, 0.36), (0.36, -0.02, 0.42), m=dm)
    p.tone = None
    # flagged hearth apron in front of the mouth, with ash
    p.tone = 0.85
    p.box("BldStone", (-0.55, FY0 - 0.42, -0.25), (0.55, FY0 + 0.02, 0.05), bevel=0.02)
    p.tone = None
    p.box("BldSoot", (-0.3, FY0 - 0.36, 0.05), (0.32, FY0 - 0.04, 0.062))
    # ---- lumps of burnt lime by the mouth (the kiln's product) and a small white spill
    for k in range(7):
        x = rng.uniform(0.6, 1.25)
        y = FY0 - rng.uniform(0.05, 0.5)
        s = rng.uniform(0.11, 0.2)
        rock(p, "BldQuicklime", (s, s * 0.85, s * 0.7), rng, m=M((x, y, s * 0.3), (0, 0, rng.uniform(0, 90))), tone=0.06)
    B.mound(p, "BldQuicklime", 0.38, 0.05, rng, m=M((0.95, FY0 - 0.3, 0.0)), segs=12, rings=3)
    # ---- brushwood faggots stacked against the left side (the usual fuel for a lime burn)
    for (ax, ay, az, bx, by, bz) in ((-1.35, -0.75, 0.12, -1.2, 0.55, 0.14), (-1.42, -0.55, 0.38, -1.3, 0.6, 0.4),
                                      (-1.5, -0.7, 0.62, -1.18, 0.4, 0.66)):
        faggot(p, (ax, ay, az), (bx, by, bz), rng)
    faggot(p, (-1.15, 0.95, 0.05), (-0.75, 1.25, 1.45), rng, r=0.14)        # one stood on end
    # ---- a ladder up the back to the rim (loading stone in from the top)
    l0, l1 = Vector((0.35, 1.95, 0.0)), Vector((0.35, R1 + 0.12, ZR + 0.3))
    d = (l1 - l0).normalized()
    sx = Vector((1, 0, 0))
    for s in (-1, 1):
        pole(p, l0 + sx * (s * 0.22), l1 + sx * (s * 0.22), 0.03, rng, taper=0.9, segs=6)
    L = (l1 - l0).length
    k = 0.3
    while k < L - 0.15:
        c = l0 + d * k
        p.tone = 1.0 + rng.uniform(-0.12, 0.08)
        rod(p, "BldTimber", c - sx * 0.24, c + sx * 0.24, 0.018, segs=5)
        k += 0.32
    p.tone = None
    # ---- a basket of broken stone waiting at the foot of the ladder, a shovel against the drum
    bm = Matrix.Translation((0.95, 1.75, 0.0))
    p.lathe("BldWicker", [(0.2, 0.0), (0.25, 0.16), (0.27, 0.32), (0.26, 0.34)], segs=14, m=bm)
    p.lathe("BldWicker", [(0.0, 0.02), (0.2, 0.02)], segs=14, m=bm, smooth=False)
    for k in range(6):
        s = rng.uniform(0.09, 0.14)
        rock(p, "BldFieldstone", (s, s * 0.8, s * 0.7), rng, m=bm @ M((rng.uniform(-0.12, 0.12), rng.uniform(-0.12, 0.12), 0.28 + rng.uniform(0, 0.05)), (0, 0, rng.uniform(0, 90))), tone=0.08)
    B.shovel(p, (1.22, 0.62, 1.25), (1.42, 0.75, 0.02), rng)
    return B.finish(p, parent, rng)


PIECES = [
    ("lime_kiln", lime_kiln, dict(
        desc="Lime kiln (calcinara) at the stand-in's size, 3.0 x 3.0 m and 4.6 m to the chimney cap: a squat round "
             "rubble-stone drum with a battered wall and two iron hoops, a dressed stone rim course, a low stone dome and "
             "a round chimney blackened at the top; a projecting rubble front with an arched stoking mouth (dressed jambs "
             "and voussoirs, soot licked up the face, ash inside), the iron fire door leant beside it, a flagged hearth; lumps of burnt lime and a white spill by the mouth; brushwood faggots stacked on the left; a "
             "ladder, a basket of broken stone and a shovel at the back.",
        pivot="centre of the drum at ground level; the drum and front stay inside x, z = -1.5 .. 1.5 (Godot); the hearth "
              "apron and lime reach z = 1.95 at the front, the ladder foot z = -1.95 at the back",
        ground=True, ao_dist=0.7,
        plinth="plain stone base from y = -1.2 to 0 under the 3 x 3 m footprint",
        notes="Fronts face +Z. Not in the model, added by the game on days the kiln burns (scripts/kiln_smoke.gd): smoke "
              "from the chimney mouth at (0, 4.5, 0) and a glow in the stoking mouth at about (0, 0.45, 0.85).")),
]

ONLY = [a.split('=')[1] for a in sys.argv if a.startswith('--only=')]


def main():
    entries = {}
    for name, fn, info in PIECES:
        if ONLY and name not in ONLY:
            continue
        B.register_slots()
        C.clear_scene()
        B.register_slots()
        rng = random.Random(sum(map(ord, name)) * 31 + 7)
        root = C.node(name)
        ob = fn(root, rng)
        B.bake(ob, ground=info.get("ground", True), dist=info.get("ao_dist", 0.7), rays=info.get("rays", 32))
        path = os.path.join(B.OUT_DIR, name + ".glb")
        B.export([root], path)
        ent = {
            "file": os.path.relpath(path, C.GODOT).replace(os.sep, "/"),
            "description": info["desc"], "pivot": info["pivot"], "front": "+Z in Godot",
            "size_m": B._size([root]), "tris": C.tri_count([root]), "file_kb": round(os.path.getsize(path) / 1024),
            "materials": C.slots_of([root]),
        }
        for k in ("notes", "plinth"):
            if k in info:
                ent[k] = info[k]
        ent["node"] = ob.name
        entries[name] = ent
        print(name, "tris", ent["tris"], "kb", ent["file_kb"], ent["size_m"], flush=True)
    used = set()
    for e in entries.values():
        used.update(e["materials"])
    mats = {k: v for k, v in B.MATS.items() if k in used}
    data = {
        "about": "Buildings pack 4: the lime kiln, made like packs 1 to 3 (tools/kit/props/buildings4.py). Same "
                 "conventions: metres, +Y up, fronts face +Z, contact shading in the vertex colour, shared outside "
                 "textures (no new texture files). New flat colours: BldSoot, BldBrush; BldQuicklime is the white "
                 "plaster texture made whiter.",
        "textured_slots": sorted(k for k, v in mats.items() if "c" in v),
        "texture_sources": {k: v["src"] for k, v in mats.items()},
        "texture_files": {k: {x: os.path.normpath(os.path.join("kit/props/buildings", v[x])).replace(os.sep, "/")
                              for x in ("c", "n", "r") if x in v} for k, v in mats.items()},
        "material_factors": {k: list(v["factor"]) for k, v in mats.items() if "factor" in v},
        "tile_m": {k: v["tile"] for k, v in mats.items() if "c" in v},
        "paving_height_maps": {},
        "new_textures": [],
        "groups": {GROUP: entries},
    }
    with open(MANIFEST, "w") as f:
        json.dump(data, f, indent=1)
        f.write("\n")


if __name__ == "__main__":
    main()
