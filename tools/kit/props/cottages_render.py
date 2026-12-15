"""Preview renders of the cottages from the exported .glb files, seen from the side Adam's pictures use.
  python3 tools/kit/props/cottages_render.py OUT_DIR [--quick] [--only a,b] [--views hero,back,close,top]"""
import json, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import buildings_render as R
import common as C
import bpy
R.MAN = json.load(open(os.path.join(C.GODOT, "data", "kit_cottages.json")))["groups"]["cottages"]
R.NAMES = list(R.MAN)
R.VIEWS.update(hero=(-0.60, -1.0, 0.62), back=(0.7, 1.0, 0.55), close=(-0.35, -1.0, 0.2), top=(-0.45, -0.7, 1.3), right=(0.8, -1.0, 0.45))
_s = R.scene
def scene(res, samples):
    cam = _s(res, samples)
    s = bpy.data.objects["Sun"]
    s.rotation_euler = (math.radians(48), 0, math.radians(-22))
    s.data.energy *= 1.15
    s.data.color = (1, .93, .82)
    bpy.data.materials["_ground"].node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (.30, .25, .18, 1)
    return cam
R.scene = scene
if __name__ == "__main__":
    R.main()
