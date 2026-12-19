"""Preview renders of the shrines pack, made from the exported .glb (godot/kit/props/buildings/shrines.glb).

  python3 tools/kit/props/shrines_render.py OUT_DIR [--quick]
Renders the four shrines side by side on a plastered wall, front and three-quarter, plus a close-up of each.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as C  # noqa: E402
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

NAMES = ["Shrine", "ShrineArch", "ShrineMarble", "ShrineBrick"]


def main():
    out = sys.argv[1]
    quick = "--quick" in sys.argv
    os.makedirs(out, exist_ok=True)
    C.clear_scene()
    bpy.ops.import_scene.gltf(filepath=os.path.join(C.GODOT, "kit", "props", "buildings", "shrines.glb"))
    obs = {o.name.split(".")[0]: o for o in bpy.context.scene.objects if o.type == "MESH"}
    for i, n in enumerate(NAMES):
        o = obs[n]
        o.location = (i * 0.95 - 1.42, 0.0, 1.4)
    pil = obs.get("ShrinePillar")
    road = obs.get("ShrineRoadside")
    if road:
        road.hide_render = True
    pillar_mode = "--pillar" in sys.argv
    bpy.context.view_layer.update()
    # use the baked contact shading (COLOR_0) in the preview, multiplied into the base colour
    for m in bpy.data.materials:
        if not m.use_nodes:
            continue
        nt = m.node_tree
        bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if bsdf is None:
            continue
        if m.name == "LampGlow":
            bsdf.inputs["Emission Color"].default_value = (1.0, 0.7, 0.3, 1)
            bsdf.inputs["Emission Strength"].default_value = 6.0
        src = bsdf.inputs["Base Color"].links[0].from_socket if bsdf.inputs["Base Color"].links else None
        attr = nt.nodes.new("ShaderNodeVertexColor")
        attr.layer_name = "Color"
        mix = nt.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        mix.blend_type = "MULTIPLY"
        mix.inputs["Factor"].default_value = 1.0
        if src is not None:
            nt.links.new(src, mix.inputs[6])
        else:
            mix.inputs[6].default_value = bsdf.inputs["Base Color"].default_value
        nt.links.new(attr.outputs["Color"], mix.inputs[7])
        nt.links.new(mix.outputs[2], bsdf.inputs["Base Color"])
    # a plastered wall behind them, and the lane below
    wall = bpy.data.meshes.new("_wall")
    wall.from_pydata([(-3, 0.001, 0), (3, 0.001, 0), (3, 0.001, 3), (-3, 0.001, 3)], [], [(0, 1, 2, 3)])
    wm = bpy.data.materials.new("_wallm")
    wm.use_nodes = True
    wm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.78, 0.58, 0.36, 1)
    wall.materials.append(wm)
    bpy.context.scene.collection.objects.link(bpy.data.objects.new("_wall", wall))
    cam = C.setup_render_scene(res=(1600, 700) if not quick else (1000, 440), samples=48 if not quick else 16)
    sun = bpy.data.objects["Sun"]
    sun.rotation_euler = (math.radians(55), 0, math.radians(-30))
    if "--roadside" in sys.argv:
        for n in NAMES + ["ShrinePillar"]:
            obs[n].hide_render = True
        bpy.data.objects["_wall"].hide_render = True
        road.hide_render = False
        road.location = (0, 3.0, 0)
        bpy.context.view_layer.update()
        bpy.context.scene.render.resolution_x, bpy.context.scene.render.resolution_y = (800, 1100) if not quick else (560, 770)
        for tag, d in (("hero", (-0.6, -1.0, 0.3)), ("front", (0.0, -1.0, 0.08)), ("side", (1.0, -0.2, 0.15)),
                       ("back", (0.5, 1.0, 0.3)), ("close", (-0.2, -1.0, 0.1))):
            pts = C._corner_points([road])
            if tag == "close":
                pts = [q for q in pts]
                lo = road.location
                pts = [lo + Vector(v) for v in ((-0.45, -0.5, 0.8), (0.45, -0.5, 0.8), (-0.45, -0.5, 2.0), (0.45, -0.5, 2.0))]
            C.aim_and_fit(cam, pts, d, margin=0.05)
            bpy.context.scene.render.filepath = os.path.join(out, "roadside-%s.jpg" % tag)
            bpy.ops.render.render(write_still=True)
        return
    if pillar_mode:
        # the roadside shrine as the game places it: the pillar, a gable shrine on its front at 0.55 m
        for n in NAMES:
            obs[n].hide_render = True
        bpy.data.objects["_wall"].hide_render = True
        pil.location = (0, 3.0, 0)
        g = obs["Shrine"].copy()
        g.data = obs["Shrine"].data
        bpy.context.scene.collection.objects.link(g)
        g.hide_render = False
        g.location = (0, 3.0 - 0.262, 0.55)
        bpy.context.view_layer.update()
        bpy.context.scene.render.resolution_x, bpy.context.scene.render.resolution_y = (900, 1100) if not quick else (600, 740)
        for tag, d in (("hero", (-0.6, -1.0, 0.35)), ("front", (0.0, -1.0, 0.1)), ("side", (1.0, -0.15, 0.2)),
                       ("back", (0.5, 1.0, 0.3))):
            C.aim_and_fit(cam, C._corner_points([pil, g]), d, margin=0.05)
            bpy.context.scene.render.filepath = os.path.join(out, "pillar-%s.jpg" % tag)
            bpy.ops.render.render(write_still=True)
        pil.hide_render = True
        g.hide_render = True
        g2 = pil.copy()
        g2.data = pil.data
        bpy.context.scene.collection.objects.link(g2)
        g2.location = (0, 3.0, 0)
        g2.hide_render = False
        bpy.context.view_layer.update()
        C.aim_and_fit(cam, C._corner_points([g2]), (-0.6, -1.0, 0.3), margin=0.05)
        bpy.context.scene.render.filepath = os.path.join(out, "pillar-alone.jpg")
        bpy.ops.render.render(write_still=True)
        return
    if pil:
        pil.hide_render = True
    pts = C._corner_points([obs[n] for n in NAMES])
    for tag, d in (("front", (0.0, -1.0, 0.12)), ("three-quarter", (-0.6, -1.0, 0.35))):
        C.aim_and_fit(cam, pts, d, margin=0.05)
        bpy.context.scene.render.filepath = os.path.join(out, "shrines-%s.jpg" % tag)
        bpy.ops.render.render(write_still=True)
    if not quick:
        bpy.context.scene.render.resolution_x, bpy.context.scene.render.resolution_y = 700, 900
        for n in NAMES:
            C.aim_and_fit(cam, C._corner_points([obs[n]]), (-0.35, -1.0, 0.25), margin=0.06)
            bpy.context.scene.render.filepath = os.path.join(out, "shrine-%s.jpg" % n)
            bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    main()
