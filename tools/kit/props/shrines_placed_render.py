"""Pictures of the placed shrines from the exported files. python3 shrines_placed_render.py OUT [--quick]"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as C
import bpy
from mathutils import Vector
out = sys.argv[1]; quick = "--quick" in sys.argv; os.makedirs(out, exist_ok=True); C.clear_scene(); obs = []
files = ["props/shrines/ShrineStone", "props/shrines/ShrineTiles", "props/shrines/ShrineGate"]
for i, f in enumerate(files):
    bpy.ops.import_scene.gltf(filepath=os.path.join(C.GODOT, "kit", f + ".glb")); o = bpy.context.selected_objects[0]; o.location = (i * 2.3 - 2.3, 0, 0); obs.append(o)
bpy.context.view_layer.update()
cam = C.setup_render_scene(res=(1500, 900) if quick else (2304, 1300), samples=24 if quick else 64)
bpy.data.objects["Sun"].rotation_euler = (math.radians(48), 0, math.radians(-35))
sc = bpy.context.scene
def shot(tag, os_, d, res=None):
    for o in obs: o.hide_render = o not in os_
    if res: sc.render.resolution_x, sc.render.resolution_y = res
    C.aim_and_fit(cam, C._corner_points(os_), d, margin=.05); sc.render.filepath = os.path.join(out, tag + ".png"); sc.render.image_settings.file_format = "PNG"; bpy.ops.render.render(write_still=True)
sc.render.film_transparent = True; sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"
sun = bpy.data.objects["Sun"]; sun.data.angle = math.radians(40); sun.data.energy *= .75
for o in bpy.data.objects:                                   # no floor in the sheet: only the piece
    if o.type == "MESH" and o not in obs: o.hide_render = True
for o in obs: shot(o.name.split(".")[0], [o], (-.42, -1, .26), (560, 800) if quick else (740, 1180))
from PIL import Image, ImageDraw, ImageFont
W, H = 2304, 1400; im = Image.new("RGB", (W, H), (214, 214, 212)); d = ImageDraw.Draw(im); ft = ImageFont.load_default(44)
for i, (n, t) in enumerate((("ShrineStone", "1  Stone and brick"), ("ShrineTiles", "2  Blue tiles"), ("ShrineGate", "3  Iron gate"))):
    p = Image.open(os.path.join(out, n + ".png")); x = i * 768 + (768 - p.width) // 2; im.paste(p, (x, 40), p)
    d.text((i * 768 + 384, 1290), t, font=ft, fill=(40, 40, 40), anchor="mm")
im.save(os.path.join(out, "sheet-shrines.png"))
