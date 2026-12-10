"""Preview renders of the dock kit: one assembled dock over water and sea bed, from several
angles, plus close-ups. Run: python3 tools/kit/props/dock_render.py OUT_DIR [view,view]"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as C  # noqa: E402
import dock as D  # noqa: E402
from common import Vector, M  # noqa: E402
import bpy  # noqa: E402

SEABED = -3.6


def place(roots, y, x=0.0, rot=0.0):
    for r in roots:
        r.location = Vector((x, y, 0))
        r.rotation_euler = (0, 0, math.radians(rot))


def keep(roots, name):
    for r in roots:
        if r.type == "EMPTY" and r.name.split(".")[0] != name:
            for o in C._descendants(r):
                o.hide_render = True
                o.hide_viewport = True


def shafts(piles_bl, y_off):
    for (x, y, z) in piles_bl:
        roots, _ = D.pile_shaft()
        s = roots[0]
        s.location = Vector((x, y + y_off, z))
        s.scale = (1, 1, z - SEABED)


def water_and_bed():
    co = C.setup_render_scene((1600, 900), 48)
    g = bpy.data.objects["_ground"]
    g.location.z = SEABED
    gm = g.data.materials[0]
    gm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.42, 0.38, 0.30, 1)
    me = bpy.data.meshes.new("_water")
    s = 200
    me.from_pydata([(-s, -s, D.WATER), (s, -s, D.WATER), (s, s, D.WATER), (-s, s, D.WATER)], [], [(0, 1, 2, 3)])
    wm = bpy.data.materials.new("_water")
    wm.use_nodes = True
    b = wm.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (0.05, 0.22, 0.24, 1)
    b.inputs["Roughness"].default_value = 0.08
    b.inputs["Transmission Weight"].default_value = 0.85
    b.inputs["IOR"].default_value = 1.33
    wm["ao_hooked"] = True
    me.materials.append(wm)
    wo = bpy.data.objects.new("_water", me)
    bpy.context.scene.collection.objects.link(wo)
    # land behind the abutment
    lm = bpy.data.meshes.new("_land")
    lm.from_pydata([(-30, 1.5, -0.18), (30, 1.5, -0.18), (30, 30, -0.18), (-30, 30, -0.18)], [], [(0, 1, 2, 3)])
    lmat = bpy.data.materials.new("_land")
    lmat.use_nodes = True
    lmat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.55, 0.52, 0.47, 1)
    lmat["ao_hooked"] = True
    lm.materials.append(lmat)
    lo = bpy.data.objects.new("_land", lm)
    bpy.context.scene.collection.objects.link(lo)
    return co


def build_scene():
    C.clear_scene()
    D._TEX.clear()
    y = 0.0
    r, meta = D.abutment()
    walks = [(2.4, "A"), (4.8, "B"), (2.4, "C")]
    for L, v in walks:
        roots, meta = D.make_walkway(L)()
        keep(roots, v)
        place(roots, y)
        shafts([(p[0], -p[2], p[1]) for p in []], 0)
        for pt in meta["variants_meta"][v]["piles"]:
            shafts([pt], y)
        y -= L
    # rails along the first 7.2 m on the left, lamp at the 2.4 joint
    for k in range(3):
        roots, _ = D.rail_piece()
        keep(roots, "Start" if k == 0 else "Run")
        place(roots, -2.4 * k)
    roots, _ = D.lamp()
    place(roots, -2.4 - 0.2)
    roots, _ = D.lamp()
    place(roots, -7.2 - 0.2)
    roots, meta = D.head()
    keep(roots, "Pergola")
    place(roots, y)
    shafts(meta["piles"], y)
    roots, meta = D.mooring_pile()
    place(roots, -6.0, x=4.2)
    shafts(meta["piles"], -6.0)
    for o in roots:
        o.location.x = 4.2
    return y


VIEWS = {
    "three_quarter": (Vector((9.5, 4.0, 5.0)), Vector((0, -7.5, -0.6)), 30),
    "from_sea": (Vector((7.0, -26.0, -0.6)), Vector((0, -9.0, -0.4)), 35),
    "side_low": (Vector((-12.0, -8.0, -0.7)), Vector((0, -8.0, -0.6)), 32),
    "deck": (Vector((1.2, 0.6, 1.6)), Vector((0, -4.0, -0.1)), 26),
    "abutment": (Vector((3.5, -3.5, 0.3)), Vector((0, 0.3, -0.9)), 32),
    "waterline": (Vector((2.4, -3.8, -0.9)), Vector((1.36, -2.4, -1.1)), 40),
    "head": (Vector((-5.5, -19.5, 2.6)), Vector((0, -14.0, 1.0)), 28),
    "top": (Vector((0.01, -8.0, 22.0)), Vector((0, -8.0, 0)), 40),
}


def render(out_dir, which=None):
    os.makedirs(out_dir, exist_ok=True)
    build_scene()
    co = water_and_bed()
    C._ao_preview_materials()
    for vname, (pos, tgt, lens) in VIEWS.items():
        if which and vname not in which:
            continue
        co.location = pos
        co.rotation_euler = (tgt - pos).to_track_quat("-Z", "Y").to_euler()
        co.data.lens = lens
        co.data.clip_start = 0.05
        p = os.path.join(out_dir, f"dock-{vname}.jpg")
        bpy.context.scene.render.filepath = p
        bpy.ops.render.render(write_still=True)
        C.resave_jpeg(p)
        print("rendered", p)


if __name__ == "__main__":
    out = sys.argv[1]
    which = sys.argv[2].split(",") if len(sys.argv) > 2 else None
    render(out, which)
