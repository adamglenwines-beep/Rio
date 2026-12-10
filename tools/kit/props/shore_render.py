"""Preview renders of the shore pieces over water: python3 tools/kit/props/shore_render.py OUT_DIR [views]"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as C  # noqa: E402
import dock as D  # noqa: E402
import shore as S  # noqa: E402
import dock_render as R  # noqa: E402
from common import Vector  # noqa: E402
import bpy  # noqa: E402


def put(roots, loc, rot=0.0, keep=None):
    if keep:
        R.keep(roots, keep)
    for r in roots:
        r.location = Vector(loc)
        r.rotation_euler = (0, 0, math.radians(rot))


def build():
    C.clear_scene()
    D._TEX.clear()
    for k, v in enumerate(["A", "B", "STEPS", "C", "A"]):
        x = -4.8 + 2.4 * k
        if v == "STEPS":
            put(S.quay_steps()[0], (x, 0, 0))
        else:
            put(S.quay_wall()[0], (x, 0, 0), keep=v)
    put(S.quay_corner()[0], (6.6, 0, 0))
    put(S.quay_wall()[0], (7.2, 1.8, 0), rot=90, keep="B")
    put(S.slipway()[0], (-7.8, 0, 0))
    for k, v in enumerate(["A", "C"]):
        put(S.quay_wall()[0], (-10.8 + 4.8 * 0 - 0.0 + (0 if k == 0 else 6.0), 0, 0), keep=v)
    put(S.beach()[0], (-16.5, 0, 0))
    put(S.boulders()[0], (1.5, -6.5, 0), 20, keep="Small")
    put(S.boulders()[0], (4.5, -7.5, 0), -40, keep="Medium")
    put(S.boulders()[0], (8.0, -6.5, 0), 10, keep="Large")
    put(S.rocks()[0], (16.0, -4.0, 0), 60, keep="Large")
    # a gozzo hauled up the slipway
    try:
        bpy.ops.import_scene.gltf(filepath=os.path.join(C.GODOT, "kit/props/boat/gozzo.glb"))
        objs = list(bpy.context.selected_objects)
        slope = math.atan(2.1 / 7.0)
        d = 3.0
        for o in objs:
            print("gozzo node", o.name, o.parent.name if o.parent else None)
            if o.parent is None:
                # lie along the slipway: length along Y, bow (Blender -Y) down towards the sea
                o.rotation_mode = "XYZ"
                o.rotation_euler = (slope, 0, 0)
                o.location = Vector((-7.8, -d, -d * math.tan(slope) + 0.05))
            if "afloat" in o.name.lower() or "watermask" in o.name.lower():
                for c in C._descendants(o):
                    c.hide_render = True
    except Exception as e:
        print("gozzo not placed:", e)


VIEWS = {
    "overview": (Vector((2.0, -26.0, 7.0)), Vector((0.0, -2.0, -0.8)), 24),
    "quay": (Vector((1.5, -5.0, -0.2)), Vector((0.0, 0.0, -1.0)), 30),
    "steps": (Vector((3.0, -3.8, 1.4)), Vector((0.2, 0.4, -1.0)), 30),
    "slipway": (Vector((-4.0, -9.5, 2.5)), Vector((-7.8, -2.5, -0.6)), 30),
    "slipway_side": (Vector((-16.0, -3.2, -0.3)), Vector((-7.8, -3.2, -0.8)), 35),
    "rocks": (Vector((5.0, -19.0, 1.2)), Vector((8.5, -5.5, -0.6)), 28),
    "beach": (Vector((-12.0, -7.0, 2.0)), Vector((-16.5, 0.0, -0.4)), 30),
}


def render(out_dir, which=None):
    os.makedirs(out_dir, exist_ok=True)
    build()
    co = R.water_and_bed()
    land = bpy.data.objects["_land"]
    for v in land.data.vertices:
        v.co.y = max(v.co.y, 0.74)
        v.co.z = -0.01
    C._ao_preview_materials()
    for vname, (pos, tgt, lens) in VIEWS.items():
        if which and vname not in which:
            continue
        co.location = pos
        co.rotation_euler = (tgt - pos).to_track_quat("-Z", "Y").to_euler()
        co.data.lens = lens
        co.data.clip_start = 0.05
        p = os.path.join(out_dir, f"shore-{vname}.jpg")
        bpy.context.scene.render.filepath = p
        bpy.ops.render.render(write_still=True)
        C.resave_jpeg(p)
        print("rendered", p)


if __name__ == "__main__":
    render(sys.argv[1], sys.argv[2].split(",") if len(sys.argv) > 2 else None)
