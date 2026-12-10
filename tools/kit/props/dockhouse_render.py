"""Preview renders of the dockhouse, made from the exported .glb (so they show what the game gets).

  python3 tools/kit/props/dockhouse_render.py OUT_DIR [--quick] [--only Level1,Level3] [--views a,b]
Each level stands in a sea plane at z = 0 with a strip of shore behind its landward edge.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as C  # noqa: E402
import bpy  # noqa: E402
from mathutils import Vector, Matrix  # noqa: E402
from textured_render import hook_ao, shot, person  # noqa: E402

GLB = os.path.join(C.GODOT, "kit", "props", "dockhouse", "dockhouse.glb")
LEVELS = ["Level1", "Level2", "Level3", "Level4", "Level5"]
VIEWS = {
    "sea34": (0.75, 1.0, 0.62),       # from the sea, three-quarter
    "land34": (-0.8, -1.0, 0.75),     # from the shore side, three-quarter
    "side": (1.0, 0.15, 0.22),        # low side view
    "top": (0.35, 0.45, 1.6),         # city-builder camera
}


def flat_mat(name, rgb, rough=0.9):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1)
    b.inputs["Roughness"].default_value = rough
    m["ao_hooked"] = True
    return m


def plane(name, lo, hi, z, mat):
    me = bpy.data.meshes.new(name)
    me.from_pydata([(lo[0], lo[1], z), (hi[0], lo[1], z), (hi[0], hi[1], z), (lo[0], hi[1], z)], [], [(0, 1, 2, 3)])
    me.materials.append(mat)
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    return o


def box(name, lo, hi, mat):
    me = bpy.data.meshes.new(name)
    x0, y0, z0 = lo
    x1, y1, z1 = hi
    vs = [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0), (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)]
    me.from_pydata(vs, [], [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)])
    me.materials.append(mat)
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    return o


def main():
    out = sys.argv[1]
    quick = "--quick" in sys.argv
    only = sys.argv[sys.argv.index("--only") + 1].split(",") if "--only" in sys.argv else LEVELS
    views = sys.argv[sys.argv.index("--views") + 1].split(",") if "--views" in sys.argv else list(VIEWS)
    os.makedirs(out, exist_ok=True)
    for lv in only:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        cam = C.setup_render_scene((1600, 1000) if not quick else (1000, 625), 24 if not quick else 10)
        sun = bpy.data.objects["Sun"]
        sun.rotation_euler = (math.radians(48), 0, math.radians(150))
        g = bpy.data.objects["_ground"]
        bpy.data.objects.remove(g, do_unlink=True)
        bpy.ops.import_scene.gltf(filepath=GLB)
        drop = []
        for o in bpy.data.objects:
            top = o
            while top.parent is not None:
                top = top.parent
            if top.name.split(".")[0] in LEVELS and top.name.split(".")[0] != lv:
                drop.append(o)
        for o in drop:
            bpy.data.objects.remove(o, do_unlink=True)
        hook_ao()
        objs = [o for o in bpy.data.objects if o.type == "MESH"]
        sea = flat_mat("_sea", (0.05, 0.16, 0.18), 0.15)
        bed = flat_mat("_bed", (0.25, 0.27, 0.22), 1.0)
        land = flat_mat("_land", (0.48, 0.44, 0.38), 0.95)
        plane("_sea", (-200, -200), (200, 200), 0.0, sea)
        plane("_bed", (-200, -200), (200, 200), -2.6, bed)
        box("_shore", (-30, -30, -2.6), (30, 0.0, 1.2), land)
        p = person(0.0, 1.0)
        p.location.z = 1.2
        for v in views:
            shot(cam, objs, VIEWS[v], os.path.join(out, f"{lv}-{v}.jpg"), lens=40, margin=0.04)


def sheet(out, names, path, cols=2):
    from PIL import Image
    ims = [Image.open(os.path.join(out, n)) for n in names if os.path.exists(os.path.join(out, n))]
    w, h = ims[0].size
    rows = (len(ims) + cols - 1) // cols
    s = Image.new("RGB", (w * cols, h * rows), "white")
    for i, im in enumerate(ims):
        s.paste(im, ((i % cols) * w, (i // cols) * h))
    s.save(path, quality=86)


if __name__ == "__main__":
    main()
