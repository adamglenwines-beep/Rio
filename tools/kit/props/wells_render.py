"""Preview renders of the town-centre wells, made from the exported .glb files (so they show
what the game gets: shared textures, colour factors and the baked contact shading).

  python3 tools/kit/props/wells_render.py OUT_DIR [--quick] [--only well_1,well_3] [--views hero,top]
  python3 tools/kit/props/wells_render.py OUT_DIR --lineup
Neutral grey ground; the grey box beside each piece is 1.8 m tall (a person).
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as C  # noqa: E402
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402
from textured_render import person  # noqa: E402


def shot(cam, objs, direction, path, lens=50, margin=0.03):
    """Aim along -direction and frame the real vertices tightly."""
    bpy.context.view_layer.update()
    pts = [o.matrix_world @ v.co for o in objs for v in list(o.data.vertices)[::7]]
    C.aim_and_fit(cam, pts, direction, margin=margin, lens=lens)
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)

DIR = os.path.join(C.GODOT, "kit", "props", "wells")
NAMES = ["well_1", "well_2", "well_3", "well_4", "well_5"]
VIEWS = {
    "hero": (0.55, -1.0, 0.50),      # three-quarter, a little above eye level
    "top": (0.25, -0.6, 1.5),        # city-builder camera
    "low": (0.3, -1.0, 0.16),        # near eye level
}


def hook():
    """Multiply the vertex colour (baked shading) into whatever feeds each material's base colour."""
    for m in bpy.data.materials:
        if not m.use_nodes or m.get("ao_hooked"):
            continue
        nt = m.node_tree
        bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if bsdf is None:
            continue
        if any(n.type in ("VERTEX_COLOR", "ATTRIBUTE") for n in nt.nodes):
            m["ao_hooked"] = True          # the importer already wired the vertex colour in
            continue
        inp = bsdf.inputs["Base Color"]
        attr = nt.nodes.new("ShaderNodeAttribute")
        attr.attribute_name = "AO"
        mix = nt.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        mix.blend_type = "MULTIPLY"
        mix.inputs[0].default_value = 1.0
        if inp.is_linked:
            nt.links.new(inp.links[0].from_socket, mix.inputs[6])
        else:
            mix.inputs[6].default_value = tuple(inp.default_value)
        nt.links.new(attr.outputs["Color"], mix.inputs[7])
        nt.links.new(mix.outputs[2], inp)
        m["ao_hooked"] = True


def load(name, x=0.0):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(DIR, name + ".glb"))
    new = [o for o in bpy.data.objects if o not in before]
    for o in new:
        if o.parent is None:
            o.location.x += x
    return [o for o in new if o.type == "MESH"]


def scene(res, samples):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    cam = C.setup_render_scene(res, samples)
    sun = bpy.data.objects["Sun"]
    sun.rotation_euler = (math.radians(50), 0, math.radians(35))
    g = bpy.data.materials["_ground"].node_tree.nodes["Principled BSDF"]
    g.inputs["Base Color"].default_value = (0.42, 0.42, 0.41, 1)
    return cam


def shrink(path, limit=300_000):
    from PIL import Image
    im = Image.open(path).convert("RGB")
    for q in (88, 84, 80, 76, 72, 66, 60):
        im.save(path, "JPEG", quality=q, optimize=True)
        if os.path.getsize(path) < limit:
            break


def main():
    out = sys.argv[1]
    quick = "--quick" in sys.argv
    only = sys.argv[sys.argv.index("--only") + 1].split(",") if "--only" in sys.argv else NAMES
    views = sys.argv[sys.argv.index("--views") + 1].split(",") if "--views" in sys.argv else ["hero"]
    os.makedirs(out, exist_ok=True)
    if "--lineup" in sys.argv:
        cam = scene((1600, 560) if not quick else (1200, 420), 28 if not quick else 10)
        objs = []
        for i, n in enumerate(NAMES):
            objs += load(n, (i - 2) * 6.9)
            pr = person((i - 2) * 6.9 + 2.5, 0.9)
            pr.data.materials[0]["ao_hooked"] = True
        hook()
        path = os.path.join(out, "lineup.jpg")
        shot(cam, objs, (0.0, -1.0, 0.42), path, lens=85, margin=0.01)
        shrink(path)
        return
    for n in only:
        cam = scene((1600, 1000) if not quick else (1000, 625), 32 if not quick else 10)
        objs = load(n)
        pr = person(-2.5, 0.9)
        pr.data.materials[0]["ao_hooked"] = True
        hook()
        for v in views:
            path = os.path.join(out, n + ("" if v == "hero" else "-" + v) + ".jpg")
            shot(cam, objs, VIEWS[v], path, lens=50, margin=0.03)
            shrink(path)


if __name__ == "__main__":
    main()
