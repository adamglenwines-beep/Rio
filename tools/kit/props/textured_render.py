"""Preview renders for the textured props, made from the exported .glb files (so the picture
shows what was exported, textures included), next to the flat-colour piece each one replaces.

  python3 tools/kit/props/textured_render.py focaccia|linen OUT_DIR [--quick]
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as C  # noqa: E402
import bpy  # noqa: E402
from mathutils import Vector, Matrix  # noqa: E402

P = os.path.join(C.GODOT, "kit", "props")
VARIANTS = ("Fill0", "Fill1", "Fill2", "Plain", "Cloth", "Open", "Closed")


def load(path, loc=(0, 0, 0), keep=None, rot=0.0):
    """Import a .glb; keep only the variant node `keep` (e.g. Fill2). Returns its mesh objects."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    tops = [o for o in new if o.parent is None]
    def variant_of(o):
        while o is not None:
            n = o.name.split(".")[0]
            if n in VARIANTS:
                return n
            o = o.parent
        return None
    drop = [o for o in new if keep and variant_of(o) not in (None, keep)]
    out = [o for o in new if o not in drop and o.type == "MESH"]
    tops = [o for o in tops if o not in drop]
    for o in drop:
        bpy.data.objects.remove(o, do_unlink=True)
    for t in tops:
        try:
            t.matrix_world = Matrix.Translation(Vector(loc)) @ Matrix.Rotation(rot, 4, "Z") @ t.matrix_world
        except ReferenceError:
            pass
    bpy.context.view_layer.update()
    return out


def hook_ao():
    """Multiply COLOR_0 (baked shading and cloth tint) into base colour, textures included."""
    for o in bpy.data.objects:
        if o.type == "MESH":
            ca = o.data.color_attributes
            if not len(ca):
                a = ca.new("AO", "FLOAT_COLOR", "CORNER")
                a.data.foreach_set("color", [1.0] * (4 * len(o.data.loops)))
            o["_ca"] = ca[0].name
    names = {o["_ca"] for o in bpy.data.objects if o.type == "MESH"}
    cname = "AO" if "AO" in names else (sorted(names)[0] if names else "AO")
    for o in bpy.data.objects:
        if o.type == "MESH" and o.data.color_attributes[0].name != cname:
            o.data.color_attributes[0].name = cname
    for m in bpy.data.materials:
        if not m.use_nodes or m.get("ao_hooked"):
            continue
        nt = m.node_tree
        bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if bsdf is None:
            continue
        inp = bsdf.inputs["Base Color"]
        tex, factor = None, tuple(inp.default_value)
        stack = [inp.links[0].from_node] if inp.is_linked else []
        while stack:
            n = stack.pop()
            if n.type == "TEX_IMAGE":
                tex = n
            if n.type == "MIX":                    # the importer's "colour factor x vertex colour"
                for i in (n.inputs[6], n.inputs[7]):
                    if not i.is_linked and tuple(i.default_value)[:3] != (1.0, 1.0, 1.0):
                        factor = tuple(i.default_value)
            for i in n.inputs:
                if i.is_linked:
                    stack.append(i.links[0].from_node)
        attr = nt.nodes.new("ShaderNodeAttribute")
        attr.attribute_name = cname
        mix = nt.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        mix.blend_type = "MULTIPLY"
        mix.inputs[0].default_value = 1.0
        if tex is not None:
            nt.links.new(tex.outputs["Color"], mix.inputs[6])
        else:
            mix.inputs[6].default_value = factor
        nt.links.new(attr.outputs["Color"], mix.inputs[7])
        nt.links.new(mix.outputs[2], inp)
        m["ao_hooked"] = True


def shot(cam, objs, direction, path, lens=50, margin=0.05):
    """Aim along -direction at the middle of objs, far enough back that they fill the frame."""
    sc = bpy.context.scene
    pts = C._corner_points(objs)
    lo = Vector(map(min, zip(*pts))); hi = Vector(map(max, zip(*pts)))
    centre = (lo + hi) / 2
    d = Vector(direction).normalized()
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = lens
    bpy.context.view_layer.update()
    rm = cam.matrix_world.to_3x3()
    right, up = rm.col[0], rm.col[1]
    hw = max(abs((p - centre).dot(right)) for p in pts)
    hh = max(abs((p - centre).dot(up)) for p in pts)
    hd = max(abs((p - centre).dot(d)) for p in pts)
    tx = cam.data.sensor_width / 2 / lens
    ty = tx * sc.render.resolution_y / sc.render.resolution_x
    dist = max(hw / tx, hh / ty) / (1 - 2 * margin) + hd
    cam.location = centre + d * dist
    cam.data.clip_start = 0.02
    cam.data.clip_end = dist * 6 + 100
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    print("rendered", path)


def person(x, y):
    me = bpy.data.meshes.new("_person")
    w, d, h = 0.22, 0.12, 1.8
    vs = [(sx * w, sy * d, z) for z in (0, h) for sy in (-1, 1) for sx in (-1, 1)]
    me.from_pydata(vs, [], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)])
    mt = bpy.data.materials.new("_grey")
    mt.use_nodes = True
    mt.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.3, 0.3, 0.3, 1)
    me.materials.append(mt)
    o = bpy.data.objects.new("_person", me)
    o.location = (x, y, 0)
    bpy.context.scene.collection.objects.link(o)
    return o


def focaccia(out, quick):
    TABLE_H = 0.84
    new, old = [], []
    tables = []
    for x, lst, path in ((-1.15, old, os.path.join(P, "market", "display_focaccia.glb")),
                         (1.15, new, os.path.join(P, "textured", "display_focaccia_tex.glb"))):
        tables += load(os.path.join(P, "market", "stall_table.glb"), (x, 0, 0), keep="Plain")
        lst += load(path, (x, 0, TABLE_H + 0.008), keep="Fill2")
    fills = []
    for i in range(3):
        fills.append(load(os.path.join(P, "textured", "display_focaccia_tex.glb"), (-1.1 + i * 1.1, -3.0, 0.0), keep=f"Fill{i}"))
    res = (1100, 700) if quick else (1800, 1100)
    cam = C.setup_render_scene(res=res, samples=24 if quick else 48)
    hook_ao()
    shot(cam, new, (0.25, -1.0, 0.85), os.path.join(out, "focaccia-new-close.jpg"), lens=60)
    if quick:
        return
    shot(cam, new, (-0.5, -0.6, 1.3), os.path.join(out, "focaccia-new-above.jpg"), lens=60)
    shot(cam, old, (0.25, -1.0, 0.85), os.path.join(out, "focaccia-old-close.jpg"), lens=60)
    shot(cam, sum(fills, []), (0.0, -1.0, 1.1), os.path.join(out, "focaccia-fills.jpg"), lens=70, margin=0.03)
    pr = person(0, 0.75)
    bpy.context.scene.render.resolution_x, bpy.context.scene.render.resolution_y = 1800, 900
    shot(cam, tables + [pr], (0.15, -1.0, 0.7), os.path.join(out, "focaccia-game-distance.jpg"), lens=50, margin=0.06)


def stallgoods(out, quick):
    """Overnight 8: the cloth, clothing and luxury displays, each at Fill2 on a stall table, and their fill levels."""
    TABLE_H = 0.84
    names = ["cloth_bolts_tex", "garments_tex", "luxury_display"]
    tops = {}
    for i, nm in enumerate(names):
        x = -1.3 + i * 1.3
        load(os.path.join(P, "market", "stall_table.glb"), (x, 0, 0), keep="Plain")
        tops[nm] = load(os.path.join(P, "textured", nm + ".glb"), (x, 0, TABLE_H + 0.004), keep="Fill2")
    fills = []
    for j, nm in enumerate(names):
        for i in range(3):
            fills += load(os.path.join(P, "textured", nm + ".glb"), (-1.1 + i * 1.1, -3.0 - j * 1.0, 0.0), keep=f"Fill{i}")
    cam = C.setup_render_scene(res=(1800, 1100), samples=24 if quick else 48)
    hook_ao()
    for nm in names:
        shot(cam, tops[nm], (0.25, -1.0, 0.8), os.path.join(out, nm + "-close.jpg"), lens=60)
    shot(cam, sum(tops.values(), []), (0.1, -1.0, 0.7), os.path.join(out, "stallgoods-row.jpg"), lens=50, margin=0.05)
    shot(cam, fills, (0.0, -0.8, 1.2), os.path.join(out, "stallgoods-fills.jpg"), lens=60, margin=0.03)


def linen(out, quick):
    new = load(os.path.join(P, "textured", "linen_bolts_tex.glb"), (1.0, 0, 0), keep="Fill2")
    old = load(os.path.join(P, "goods", "linen_bolts.glb"), (-1.0, 0, 0), keep="Fill2")
    fills = []
    for i in range(3):
        fills.append(load(os.path.join(P, "textured", "linen_bolts_tex.glb"), (-1.3 + i * 1.3, -3.5, 0.0), keep=f"Fill{i}"))
    res = (1100, 700) if quick else (1800, 1100)
    cam = C.setup_render_scene(res=res, samples=24 if quick else 48)
    hook_ao()
    shot(cam, new, (0.55, -1.0, 0.6), os.path.join(out, "linen-new-close.jpg"), lens=60)
    shot(cam, new, (-0.8, -0.5, 0.45), os.path.join(out, "linen-new-other-side.jpg"), lens=60)
    if quick:
        return
    shot(cam, old, (0.55, -1.0, 0.6), os.path.join(out, "linen-old-close.jpg"), lens=60)
    shot(cam, sum(fills, []), (0.0, -1.0, 0.8), os.path.join(out, "linen-fills.jpg"), lens=70, margin=0.03)
    pr = person(0, 0.9)
    bpy.context.scene.render.resolution_x, bpy.context.scene.render.resolution_y = 1800, 900
    shot(cam, new + old + [pr], (0.15, -1.0, 0.6), os.path.join(out, "linen-game-distance.jpg"), lens=50, margin=0.06)


def lod(out, quick):
    """Before the trim, after it, and the distance version, side by side: close, then far away."""
    heavy = os.environ.get("KIT_HEAVY_DIR")            # optional: folder with the untrimmed .glb files
    tex = os.path.join(P, "textured")
    for name, z, gap, close_dir in (("display_focaccia_tex", 0.0, 1.1, (0.1, -1.0, 1.0)), ("linen_bolts_tex", 0.0, 1.5, (0.5, -1.0, 0.6))):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        cols = ([os.path.join(heavy, name + ".glb")] if heavy else []) + [os.path.join(tex, name + ".glb"), os.path.join(tex, name + "_far.glb")]
        objs = []
        for i, path in enumerate(cols):
            objs += load(path, ((i - (len(cols) - 1) / 2) * gap, 0, z), keep="Fill2")
        cam = C.setup_render_scene(res=(2000, 800), samples=32)
        hook_ao()
        short = name.split("_")[1] if name.startswith("display") else name.split("_")[0]
        shot(cam, objs, close_dir, os.path.join(out, f"{short}-detail-levels-close.jpg"), lens=70, margin=0.03)
        pr = person(0, 1.2)
        bpy.context.scene.render.resolution_x, bpy.context.scene.render.resolution_y = 1800, 700
        shot(cam, objs + [pr], (0.1, -1.0, 0.75), os.path.join(out, f"{short}-detail-levels-game-distance.jpg"), lens=35, margin=0.2)


if __name__ == "__main__":
    which, out = sys.argv[1], sys.argv[2]
    os.makedirs(out, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    {"focaccia": focaccia, "linen": linen, "lod": lod, "stallgoods": stallgoods}[which](out, "--quick" in sys.argv)
