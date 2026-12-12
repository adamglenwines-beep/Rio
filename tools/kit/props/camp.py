"""Outpost camp (depth run chunk K5): the work camp of a quarry rock or a wood on another island.
Made the same way as the building packs (buildings.py, buildings2.py): Blender, shared textures.

  outpost_camp   a levelled dry-stone platform 5 x 4 m that goes 1.6 m into the ground (so it sits on a
                 slope with no gap), a plank-roofed lean-to shelter on poles against a low stone wall,
                 bedding and stores under it, a fire ring with a cooking tripod, tools.

Run:  python3 tools/kit/props/camp.py
Writes godot/kit/props/buildings/outpost_camp.glb and godot/data/kit_camp.json. New files only.
"""
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import buildings as B  # noqa: E402
from buildings import (BPart, M, PI, barrel, beam, bucket, crate, finish, frame, lash, mound, plinth, pole, rock,  # noqa: E402
                       rod, sack, shovel, stone_course)
import buildings2 as B2  # noqa: E402,F401  (registers its materials)
from buildings2 import rope, sag  # noqa: E402
import common as C  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

GROUP = "camp"
MANIFEST = os.path.join(C.GODOT, "data", "kit_camp.json")


def outpost_camp(parent, rng):
    p = BPart("outpost_camp")
    W, D = 5.0, 4.0
    x0, x1, y0, y1 = -W / 2, W / 2, -D / 2, D / 2
    # ---- the platform: packed earth on a dry-stone base that goes down into the slope
    plinth(p, x0 + 0.12, x1 - 0.12, y0 + 0.12, y1 - 0.12, depth=1.6, slot="BldRubble")
    f, p.fix = p.fix, 1
    p.box("BldEarth", (x0 + 0.3, y0 + 0.3, -0.05), (x1 - 0.3, y1 - 0.3, 0.02))
    p.fix = f
    T = 0.42
    def course(mat, length, za, zb, **kw):
        # stone_course lays along +x at y = 0: build it straight into p through a matrix
        x = 0.0
        while x < length - 0.02:
            w = rng.uniform(kw.get("lmin", 0.3), kw.get("lmax", 0.62))
            if length - (x + w) < 0.22:
                w = length - x
            if rng.random() >= kw.get("gaps", 0.0):
                h = (zb - za) - rng.uniform(0.0, 0.05)
                rock(p, rng.choice(("BldFieldstone", "BldFieldstone", "BldFieldstoneGrey")), (w - 0.012, T * rng.uniform(0.92, 1.05), h), rng,
                     m=mat @ M((x + w / 2, rng.uniform(-0.015, 0.015), za), (0, 0, rng.uniform(-3, 3))), jitter=0.018, bevel=0.04)
            x += w
    sides = [(M((x0, y0 + T / 2, 0)), W), (M((x1 - T / 2, y0, 0), (0, 0, 90)), D), (M((x1, y1 - T / 2, 0), (0, 0, 180)), W),
             (M((x0 + T / 2, y1, 0), (0, 0, 270)), D)]
    for mat, length in sides:
        course(mat, length, -0.56, -0.28, lmin=0.4, lmax=0.75)
        course(mat, length, -0.28, 0.0, lmin=0.32, lmax=0.62)
    # ---- the low shelter wall along the back and round the back corners (dry stone, ragged top)
    for k, (za, zb, gaps) in enumerate(((0.0, 0.3, 0.0), (0.3, 0.58, 0.0), (0.58, 0.84, 0.12), (0.84, 1.06, 0.5))):
        course(M((x1 - 0.05, y1 - T / 2, 0), (0, 0, 180)), W - 0.1, za, zb, gaps=gaps)
        if k < 3:
            course(M((x1 - T / 2, y1 - 1.5, 0), (0, 0, 90)), 1.5 - T, za, zb, gaps=gaps * 1.5)
            course(M((x0 + T / 2, y1 - T, 0), (0, 0, 270)), 1.5 - T, za, zb, gaps=gaps * 1.5)
    # ---- the lean-to: four poles, ledgers, rafters, a roof of rough boards weighted with stones
    FX, YF, YB, HF, HB = 2.0, 0.1, y1 - 0.55, 2.25, 1.75
    for sx in (-FX, FX):
        pole(p, (sx, YF, -0.4), (sx, YF, HF + 0.12), 0.07, rng, taper=0.9, segs=8)
        pole(p, (sx, YB, -0.4), (sx, YB, HB + 0.12), 0.065, rng, taper=0.9, segs=8)
        pole(p, (sx, YF - 0.25, HF + 0.07), (sx, YB + 0.3, HB - 0.02), 0.05, rng, taper=0.92)        # side rafter
        lash(p, (sx, YF, HF + 0.02), (0, 0, 1), 0.075, rng)
        lash(p, (sx, YB, HB + 0.02), (0, 0, 1), 0.07, rng)
        pole(p, (sx, YF + 0.05, 0.75), (sx, YB - 0.02, 1.5), 0.035, rng, taper=0.9)                 # brace
    pole(p, (-FX - 0.3, YF + 0.07, HF), (FX + 0.3, YF + 0.07, HF), 0.055, rng, taper=0.95)           # front ledger
    pole(p, (-FX - 0.3, YB - 0.07, HB), (FX + 0.3, YB - 0.07, HB), 0.05, rng, taper=0.95)            # back ledger
    pitch = math.atan2(HF - HB, YB - YF)
    mt, width = frame((-FX - 0.35, YF - 0.3, HF + 0.16 + 0.3 * math.tan(pitch)), (FX + 0.35, YF - 0.3, HF + 0.16 + 0.3 * math.tan(pitch)), (0, 1), pitch)
    run = (YB - YF + 0.75) / math.cos(pitch)
    for xr in (0.9, width / 2, width - 0.9):                                                         # rafters under the boards
        p.tone = 0.9
        p.box("BldTimberDark", (xr - 0.04, 0.05, -0.1), (xr + 0.04, run - 0.05, -0.02), m=mt)
    k = 0.0
    while k < width - 0.05:
        bw = min(rng.uniform(0.2, 0.3), width - k)
        p.tone = 1.0 + rng.uniform(-0.2, 0.12)
        p.box("BldTimber", (k + 0.006, rng.uniform(-0.06, 0.04), -0.02 + rng.uniform(0, 0.006)), (k + bw - 0.006, run + rng.uniform(-0.1, 0.05), 0.012 + rng.uniform(0, 0.006)),
              bevel=0.004, m=mt)
        k += bw
    p.tone = None
    for xr, yr in ((0.7, run * 0.3), (2.3, run * 0.72), (3.9, run * 0.42), (width - 0.5, run * 0.8)):  # stones to hold the boards down
        rock(p, "BldFieldstoneGrey", (0.3, 0.24, 0.14), rng, m=mt @ M((xr, yr, 0.02), (0, 0, rng.uniform(0, 90))), jitter=0.02, bevel=0.04)
    # ---- under the roof: bedding, stores, a water barrel
    for bx in (-1.45, -0.55):
        p.tone = 1.0 + rng.uniform(-0.08, 0.05)
        p.box("BldCloth", (bx - 0.36, 0.45, 0.02), (bx + 0.36, 1.25, 0.1), bevel=0.03)              # straw pallet
        p.tone = 0.8
        p.box("BldCloth", (bx - 0.33, 0.48, 0.1), (bx + 0.33, 0.95, 0.14), bevel=0.02)              # blanket
        p.tone = None
        sack(p, M((bx, 1.12, 0.1), (0, 0, 90 + rng.uniform(-10, 10))), rng, s=0.6)                    # a sack for a pillow
    barrel(p, M((1.7, 1.05, 0.02)), rng)
    crate(p, M((0.95, 1.1, 0.02), (0, 0, 8)), rng)
    crate(p, M((0.98, 1.08, 0.4), (0, 0, -14)), rng, s=(0.45, 0.36, 0.3))
    sack(p, M((0.35, 1.15, 0.02), (0, 0, 20)), rng)
    sack(p, M((0.4, 1.1, 0.22), (0, 0, -30)), rng, s=0.9)
    # ---- the fire: a ring of stones, ash, charred logs, a tripod with a pot on a chain
    FCX, FCY = -1.0, -0.95
    for i in range(9):
        a = 2 * PI * i / 9 + rng.uniform(-0.1, 0.1)
        rock(p, "BldFieldstoneGrey" if i % 2 else "BldFieldstone", (rng.uniform(0.2, 0.3), rng.uniform(0.16, 0.22), rng.uniform(0.12, 0.18)), rng,
             m=M((FCX + 0.5 * math.cos(a), FCY + 0.5 * math.sin(a), 0.0), (0, 0, math.degrees(a) + 90)), jitter=0.02, bevel=0.04)
    p.tone = 0.55
    mound(p, "BldEarth", 0.4, 0.07, rng, m=M((FCX, FCY, 0.01)), segs=10, rings=3)
    p.tone = None
    for a in (20, 80, 140):
        r = math.radians(a)
        p.tone = 0.35
        rod(p, "BldTimberDark", (FCX - 0.3 * math.cos(r), FCY - 0.3 * math.sin(r), 0.09), (FCX + 0.3 * math.cos(r), FCY + 0.3 * math.sin(r), 0.14), 0.045, segs=6)
    p.tone = None
    TOP = Vector((FCX, FCY, 1.55))
    for a in (90, 210, 330):
        r = math.radians(a)
        pole(p, (FCX + 0.62 * math.cos(r), FCY + 0.62 * math.sin(r), 0.0), TOP + Vector((-0.06 * math.cos(r), -0.06 * math.sin(r), 0.14)), 0.03, rng, taper=0.85)
    lash(p, TOP, (0, 0, 1), 0.06, rng, turns=4)
    rod(p, "BldIron", TOP - Vector((0, 0, 0.05)), (FCX, FCY, 0.72), 0.008, segs=4)
    p.lathe("BldIron", [(0.0, 0.36), (0.12, 0.37), (0.18, 0.45), (0.19, 0.56), (0.16, 0.62), (0.175, 0.64), (0.15, 0.64), (0.17, 0.56), (0.16, 0.46), (0.0, 0.4)],
            segs=10, m=Matrix.Translation((FCX, FCY, 0)))
    p.sweep("BldIron", [(FCX - 0.165, FCY, 0.63), (FCX - 0.1, FCY, 0.7), (FCX, FCY, 0.725), (FCX + 0.1, FCY, 0.7), (FCX + 0.165, FCY, 0.63)], radius=0.007, segs=4)
    # ---- tools and oddments at the front: shovels against a post, a bucket, a chopping block with an axe, a coil of rope
    shovel(p, (FX - 0.25, YF - 0.35, 0.0), (FX - 0.03, YF - 0.07, 1.35), rng)
    shovel(p, (FX - 0.6, YF - 0.3, 0.0), (FX - 0.1, YF - 0.1, 1.3), rng)
    bucket(p, M((1.15, -0.5, 0.0)), rng)
    p.tone = 0.95
    p.cyl("BldTimber", 0.24, 0.42, segs=10, m=M((1.35, -1.35, 0.0)))
    p.tone = None
    rod(p, "BldTimber", (1.3, -1.32, 0.5), (1.72, -1.5, 0.82), 0.017, segs=5)                           # axe helve
    p.box("BldIron", (-0.05, -0.012, -0.09), (0.09, 0.012, 0.09), m=M((1.33, -1.33, 0.5), (0, -35, -23)))
    coil = [(0.2 + 0.2 * math.cos(2 * PI * k / 12), -1.45 + 0.2 * math.sin(2 * PI * k / 12), 0.03 + 0.012 * (k // 12)) for k in range(37)]
    rope(p, coil, r=0.014, segs=4)
    # a drying line from a front post to a short stake, with two cloths
    stake = Vector((-2.2, -1.6, 1.2))
    pole(p, (stake.x, stake.y, -0.3), stake + Vector((0, 0, 0.06)), 0.03, rng, taper=0.9)
    line = sag((-FX, YF, 1.75), stake, 0.16, 8)
    rope(p, line, r=0.007, segs=3)
    for i in (2, 5):
        a, b = Vector(line[i]), Vector(line[i + 1])
        p.tone = 1.0 + rng.uniform(-0.1, 0.15)
        B2.quad(p, "BldCloth", [a, b, b - Vector((0, 0, 0.5)), a - Vector((0, 0, 0.46))], (0, -1, 0))
        p.tone = None
    return finish(p, parent, rng)


PIECES = [
    ("outpost_camp", outpost_camp, dict(
        desc="Outpost work camp for a quarry rock or a wood across the sea: a levelled platform of packed earth, 5 x 4 m, "
             "edged with two courses of rough dry stone on a rubble base that goes 1.6 m into the ground; at the back a "
             "lean-to of four lashed poles with a roof of rough boards weighted with stones, against a low ragged "
             "dry-stone wall; under it two straw pallets with blankets, sacks, crates and a water barrel; at the front a "
             "ring of stones round a fire with a cooking tripod and an iron pot, two shovels, a bucket, a chopping block "
             "with an axe, a coil of rope and a drying line with two cloths.",
        pivot="centre of the 5 x 4 m platform, at the level of its earth floor",
        ground=True, ao_dist=0.6,
        plinth="rubble base from y = -1.6 to 0 under the whole platform: set the pivot at the HIGHEST ground under the "
               "footprint and the base hides the slope",
        notes="The open front faces +Z in Godot; the shelter wall is at the back (-Z). The front-right quarter of the "
              "floor (x = 0.2 to 2.2, z = 0.3 to 1.8 in Godot) is left clear apart from the chopping block and bucket: the "
              "game stacks the day's stone or logs just in front of the platform. The roof's high edge is 2.5 m up.")),
]

ABOUT = ("Outpost camp (depth run K5): one Blender-built model made the same way as the building packs "
         "(kit_buildings.json, kit_buildings2.json; tools/kit/props/BUILDINGS.md). Metres; +Y up; front faces +Z in "
         "Godot. It adds NO texture files: it reuses the textures of kit/props/buildings/, kit/props/dockhouse/ and "
         "textures/. Keep the imported materials. Contact shading is baked into the vertex colour (COLOR_0).")


def main():
    B.register_slots()
    C.clear_scene()
    B.register_slots()
    entries = {}
    used = set()
    for name, fn, info in PIECES:
        rng = random.Random(sum(map(ord, name)) * 31 + 7)
        root = C.node(name)
        ob = fn(root, rng)
        B.bake(ob, ground=info.get("ground", True), dist=info.get("ao_dist", 0.7), rays=info.get("rays", 32))
        path = os.path.join(B.OUT_DIR, name + ".glb")
        B.export([root], path)
        ent = {"file": os.path.relpath(path, C.GODOT).replace(os.sep, "/"), "description": info["desc"], "pivot": info["pivot"],
               "front": "+Z in Godot", "size_m": B._size([root]), "tris": C.tri_count([root]),
               "file_kb": round(os.path.getsize(path) / 1024), "materials": C.slots_of([root]), "notes": info["notes"],
               "plinth": info["plinth"], "node": ob.name}
        entries[name] = ent
        used.update(ent["materials"])
        print(name, "tris", ent["tris"], "kb", ent["file_kb"], ent["size_m"], flush=True)
    mats = {k: v for k, v in B.MATS.items() if k in used}
    data = {
        "about": ABOUT,
        "textured_slots": sorted(k for k, v in mats.items() if "c" in v),
        "texture_sources": {k: v["src"] for k, v in mats.items()},
        "texture_files": {k: {x: os.path.normpath(os.path.join("kit/props/buildings", v[x])).replace(os.sep, "/")
                              for x in ("c", "n", "r") if x in v} for k, v in mats.items()},
        "material_factors": {k: list(v["factor"]) for k, v in mats.items() if "factor" in v},
        "tile_m": {k: v["tile"] for k, v in mats.items() if "c" in v},
        "groups": {GROUP: entries},
    }
    with open(MANIFEST, "w") as f:
        json.dump(data, f, indent=1)
        f.write("\n")


if __name__ == "__main__":
    main()
