"""Borgo buildings pack 9 (17 Dec 2026, plan OS1): the osteria's pieces. Made the same way as packs 2 to 8.

From Adam's pictures (docs/reference/osteria/osteria-asset-sheet.png and osteria-scene.png, made with Gemini). Only the
pieces the plan asks for; not the pergola, the woodshed, the chillies or the sheet's building.

  osteria_door       arched tavern doors in a stone surround, set against a house wall. Variants Closed, Open (the
                     narrow one, 1.2 m opening, like the kit's archdoor_1800) and WideClosed, WideOpen (1.5 m, like
                     archdoor_2400). Open: the leaves stand back against the wall and the room inside is dark, with a
                     glimpse of a cask and a table.
  osteria_sign       a hanging sign on a scrolled iron bracket. Variants Grapes (a shield with a bunch of grapes),
                     Oval (a plain oval board) and Board (a small square board with a jug).
  osteria_board      the long signboard for over the door, with real raised lettering. Variants Cucina ("OSTERIA con
                     CUCINA" / "VINO · CUCINA · RISTORO"), Osteria ("OSTERIA"), VinoCucina ("VINO e CUCINA"),
                     Porto ("OSTERIA del PORTO"). The last three wordings are Claude's picks.
  osteria_table      a rough wooden table with two benches, a jug and two cups.
  osteria_barrel     a wine barrel standing as a table, a round top, two stools and a bottle.
  osteria_extras     the small things. Variants Chalkboard (a menu easel), Demijohns (two wicker wine jars and a
                     basket), Crate (a bottle crate), Barrels (two barrels lying on a third: a light stack), Lamp (an
                     iron wall lantern; its glass slot BldLampGlass can be lit by the game at night).

Every piece is under 3,000 triangles and shares the game's materials. Blender axes: X right, front faces -Y (= +Z in
Godot), Z up. Wall pieces (door, sign, board, lamp) have their back on the wall at y = 0.
Run:  python3 tools/kit/props/buildings9.py
Writes godot/kit/props/buildings/osteria_*.glb and godot/data/kit_buildings9.json.
"""
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import buildings3 as B3  # noqa: E402,F401  (imports packs 1 and 2 and bpy)
from buildings2 import B, C, BPart, rod  # noqa: E402
from common import M  # noqa: E402
import bpy  # noqa: E402
import bmesh  # noqa: E402
from mathutils import Matrix  # noqa: E402

PI = math.pi
GROUP = "buildings9"
MANIFEST = os.path.join(C.GODOT, "data", "kit_buildings9.json")
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf"

B.MATS.update({
    "BldSignWood": dict(B.MATS["BldTimber"], factor=(1.18, 1.08, 0.92)),
    "BldLetter": dict(factor=(0.16, 0.08, 0.05), rough=0.8, tile=1.0, src="flat colour (painted lettering)"),
    "BldChalk": dict(factor=(0.07, 0.08, 0.075), rough=0.95, tile=1.0, src="flat colour (blackboard)"),
    "BldChalkLine": dict(factor=(0.80, 0.80, 0.76), rough=0.95, tile=1.0, src="flat colour (chalk)"),
    "BldGrape": dict(factor=(0.22, 0.07, 0.20), rough=0.5, tile=1.0, src="flat colour (grapes)"),
    "BldLeaf": dict(factor=(0.20, 0.32, 0.10), rough=0.8, tile=1.0, src="flat colour (vine leaf)"),
    "BldWicker": dict(factor=(0.62, 0.46, 0.26), rough=0.95, tile=1.0, src="flat colour (wicker)"),
    "BldBottle": dict(factor=(0.05, 0.13, 0.07), rough=0.2, tile=1.0, src="flat colour (dark green glass)"),
    "BldJug": dict(factor=(0.62, 0.30, 0.17), rough=0.85, tile=1.0, src="flat colour (terracotta jug)"),
    "BldLampGlass": dict(factor=(0.55, 0.50, 0.36), rough=0.1, tile=1.0, src="flat colour (lantern glass)"),
})


# ================================================================ lettering

def text_bm(body, size, depth=0.008, res=2):
    """Real lettering: Blender's text in the DejaVu Serif Bold font, turned into a mesh standing in the x-z plane,
    facing -Y, centred on x and z, from y = -depth to 0. Returns (bmesh, width)."""
    cu = bpy.data.curves.new("txt", type="FONT")
    cu.body = body
    cu.font = bpy.data.fonts.load(FONT, check_existing=True)
    cu.size = size
    cu.extrude = 0.0                             # flat letters, painted on a hair proud of the board: a third of the triangles
    cu.resolution_u = res
    cu.align_x = "CENTER"
    cu.align_y = "CENTER"
    ob = bpy.data.objects.new("txt", cu)
    bpy.context.scene.collection.objects.link(ob)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    tmp = bmesh.new()
    tmp.from_mesh(me)
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)
    bmesh.ops.triangulate(tmp, faces=tmp.faces[:], quad_method="BEAUTY", ngon_method="EAR_CLIP")
    xs = [v.co.x for v in tmp.verts]
    w = max(xs) - min(xs) if xs else 0.0
    # text lies in x-y facing +z: stand it up to face -y, its back at y = 0
    rot = Matrix.Rotation(PI / 2, 4, "X")
    for v in tmp.verts:
        v.co = rot @ v.co
        v.co.y -= depth * 0.5
    return tmp, w


def letters(p, body, size, m, slot="BldLetter", width=None, depth=0.008, res=2):
    """Lettering on a board face at m (x-z plane, facing -Y); shrunk to fit `width` if given."""
    tmp, w = text_bm(body, size, depth, res)
    if width and w > width:
        tmp.free()
        tmp, w = text_bm(body, size * width / w, depth, res)
    p.add_bm(slot, tmp, m)


# ================================================================ pieces

def _door(p, rng, ow, open_):
    """One doorway: opening half-width ow, spring 1.95 m, round head."""
    spring = 1.95
    T = 0.14                                     # how far the surround stands off the wall
    rr = ow                                      # round head
    top = lambda x: spring + math.sqrt(max(0.0, rr * rr - x * x))
    # dark back so the house's own wall and door do not show through
    B.prism(p, "BldDark", [(-ow, 0.0), (ow, 0.0)] + [(rr * math.cos(PI * k / 14), spring + rr * math.sin(PI * k / 14)) for k in range(15)],
            -0.01, 0.0)
    # the jambs and the arch of dressed stone
    for sx in (-1, 1):
        B.blocks(p, "BldStone", None, sx * (ow + 0.11), 0.0, spring, 0.22, rng, h=0.33, y0=-T, y1=0.0, alt=0.08, side=sx, bevel=0.014)
    B.vring(p, "BldStone", 0.0, spring, rr, rr + 0.24, 0.0, PI, 9, None, y0=-T - 0.01, y1=0.0, rng=rng, alt=0.06, closed=True)
    p.box("BldStone", (-ow - 0.3, -T - 0.02, -0.02), (ow + 0.3, -0.0, 0.12), bevel=0.012)        # the sill step
    p.box("BldStone", (-ow - 0.34, -T - 0.3, -0.25), (ow + 0.34, -T - 0.02, 0.0), bevel=0.012)   # the step out
    if not open_:
        B.plank_door(p, None, 0.0, 2 * ow, 0.12, spring, rng, top=top, recess=-0.06, leaves=2, ledges=3)
        return
    # open: the room inside, the leaves folded back against the reveal
    B.prism(p, "BldDark", [(-ow + 0.02, 0.12), (ow - 0.02, 0.12)] + [((rr - 0.02) * math.cos(PI * k / 10), spring + (rr - 0.02) * math.sin(PI * k / 10)) for k in range(11)],
            -0.02, -0.012)
    p.tone = 1.4
    p.box("BldTimber", (-0.35, -0.05, 0.12), (0.35, -0.03, 0.85), m=M((0.0, 0.0, 0.0)))           # a table seen inside
    p.tone = None
    B.barrel(p, M((ow * 0.55, -0.05, 0.12)), rng, h=0.6, r=0.2)
    lw = ow - 0.02
    for sx in (-1, 1):                           # each leaf turned back 100 degrees, against the jamb
        hx = sx * (ow - 0.01)
        m = Matrix.Translation((hx, -T + 0.02, 0.0)) @ Matrix.Rotation(sx * math.radians(-80), 4, "Z") @ Matrix.Translation((-hx, 0.0, 0.0))
        lt = lambda x, _sx=sx: spring + math.sqrt(max(0.0, rr * rr - (x - _sx * 0.0) ** 2))
        if sx < 0:
            B.plank_door(p, m, -ow / 2, lw, 0.12, spring, rng, top=lt, recess=-0.05, leaves=1, ledges=3, handle=False)
        else:
            B.plank_door(p, m, ow / 2, lw, 0.12, spring, rng, top=lt, recess=-0.05, leaves=1, ledges=3, handle=False)


def osteria_door(parent, rng):
    out = {}
    for name, ow, op in (("Closed", 0.6, False), ("Open", 0.6, True), ("WideClosed", 0.75, False), ("WideOpen", 0.75, True)):
        p = BPart(name)
        _door(p, rng, ow, op)
        out[name] = B.finish(p, C.node(name, parent), rng, name + "_mesh")
    return out


def _bracket(p, reach=0.85, z=2.95):
    """A scrolled iron bracket from the wall at y = 0, reaching out along -Y, the sign hanging from its end."""
    rod(p, "BldIron", (0, 0, z), (0, -reach, z), 0.014, segs=5)
    rod(p, "BldIron", (0, 0, z - 0.42), (0, -reach * 0.55, z), 0.012, segs=5)
    pts = [(0, -0.18 - 0.14 * math.cos(a), z - 0.15 + 0.13 * math.sin(a)) for a in [2 * PI * k / 12 for k in range(13)]]
    p.sweep("BldIron", pts, radius=0.008, segs=4)
    pts = [(0, -reach + 0.2 + 0.09 * math.cos(a), z + 0.09 + 0.09 * math.sin(a)) for a in [PI * 0.1 + 1.7 * PI * k / 10 for k in range(11)]]
    p.sweep("BldIron", pts, radius=0.007, segs=4)
    p.box("BldIron", (-0.05, -0.012, z - 0.5), (0.05, 0.0, z + 0.06))                          # the wall plate
    for y in (-reach + 0.12, -reach + 0.5):                                                   # the rings it hangs from
        rod(p, "BldIron", (0, y, z), (0, y, z - 0.12), 0.006, segs=4)


def osteria_sign(parent, rng):
    out = {}
    for name in ("Grapes", "Oval", "Board"):
        p = BPart(name)
        _bracket(p)
        y = -0.85 + 0.31                                         # the middle of the board under the bracket
        z = 2.83
        m = M((0, y, z), (0, 0, PI / 2))                         # board plane faces +-X (seen side on along the wall)
        if name == "Grapes":                                     # a shield
            pts = [(-0.24, 0.0), (0.24, 0.0), (0.24, -0.34), (0.16, -0.46), (0.0, -0.53), (-0.16, -0.46), (-0.24, -0.34)]
            B.prism(p, "BldSignWood", [(x, zz) for x, zz in pts], -0.02, 0.02, m)
            B.prism(p, "BldIron", [(x * 1.07, zz * 1.04 + 0.008) for x, zz in pts], -0.012, 0.012, m)
            for sgn in (-1, 1):
                mm = m @ Matrix.Rotation(0 if sgn < 0 else PI, 4, "Z")
                letters(p, "OSTERIA", 0.075, mm @ Matrix.Translation((0, -0.021, -0.07)), width=0.4)
            for sgn in (-1, 1):                                  # grapes both faces
                yy = sgn * 0.03
                for row, n in enumerate((4, 3, 3, 2, 1)):
                    for i in range(n):
                        xx = (i - (n - 1) / 2) * 0.05
                        p.sphere("BldGrape", (0.026, 0.026, 0.026), segs=6, rings=4, m=m @ M((xx, yy, -0.2 - row * 0.045)))
                p.add("BldLeaf", [(-0.02, yy, -0.17), (0.11, yy, -0.11), (0.02, yy, -0.08)], [(0, 1, 2), (2, 1, 0)], m=m)
        elif name == "Oval":
            pts = [(0.27 * math.cos(2 * PI * k / 20), -0.2 + 0.18 * math.sin(2 * PI * k / 20)) for k in range(20)]
            B.prism(p, "BldSignWood", pts, -0.02, 0.02, m)
            B.prism(p, "BldIron", [(x * 1.06, -0.2 + (zz + 0.2) * 1.08) for x, zz in pts], -0.01, 0.01, m)
            for sgn in (-1, 1):
                mm = m @ Matrix.Rotation(0 if sgn < 0 else PI, 4, "Z")
                letters(p, "OSTERIA", 0.085, mm @ Matrix.Translation((0, -0.021, -0.2)), width=0.42)
        else:
            B.prism(p, "BldSignWood", [(-0.22, 0.0), (0.22, 0.0), (0.22, -0.42), (-0.22, -0.42)], -0.02, 0.02, m)
            p.lathe("BldJug", [(0.0, 0.0), (0.05, 0.0), (0.07, 0.06), (0.05, 0.12), (0.028, 0.15), (0.035, 0.17), (0.0, 0.17)], segs=8,
                    m=m @ M((0.0, 0.0, -0.37)), cap_top=True)
            for sgn in (-1, 1):
                mm = m @ Matrix.Rotation(0 if sgn < 0 else PI, 4, "Z")
                letters(p, "VINO", 0.075, mm @ Matrix.Translation((0, -0.021, -0.07)), width=0.36)
            rod(p, "BldIron", (0, y - 0.2, z), (0, y - 0.2, z - 0.02), 0.005)
        out[name] = B.finish(p, C.node(name, parent), rng, name + "_mesh")
    return out


WORDS = {
    "Cucina": ("OSTERIA con CUCINA", "VINO · CUCINA · RISTORO", 2.5),
    "Osteria": ("OSTERIA", "", 1.7),
    "VinoCucina": ("VINO e CUCINA", "", 2.1),
    "Porto": ("OSTERIA del PORTO", "", 2.5),
}


def osteria_board(parent, rng):
    out = {}
    for name, (big, small, W) in WORDS.items():
        p = BPart(name)
        H = 0.5 if small else 0.4
        Z = 2.55                                                    # its bottom edge, above the door's arch
        p.box("BldSignWood", (-W / 2, -0.05, Z), (W / 2, 0.0, Z + H), bevel=0.01)
        for (x0, z0, x1, z1) in ((-W / 2, Z, W / 2, Z + 0.045), (-W / 2, Z + H - 0.045, W / 2, Z + H),
                                 (-W / 2, Z, -W / 2 + 0.045, Z + H), (W / 2 - 0.045, Z, W / 2, Z + H)):   # the frame
            p.tone = 0.7
            p.box("BldSignWood", (x0, -0.075, z0), (x1, -0.04, z1), bevel=0.006)
        p.tone = None
        zc = Z + (H * 0.62 if small else H * 0.5)
        letters(p, big, 0.2 if small else 0.22, M((0, -0.05, zc)), width=W - 0.22)
        if small:
            letters(p, small, 0.085, M((0, -0.05, Z + 0.12)), width=W - 0.5, res=1)
        for sx in (-1, 1):                                          # two iron pins holding it to the wall
            p.box("BldIron", (sx * (W / 2 - 0.16) - 0.02, -0.08, zc - 0.02), (sx * (W / 2 - 0.16) + 0.02, -0.07, zc + 0.02))
        out[name] = B.finish(p, C.node(name, parent), rng, name + "_mesh")
    return out


def _legs(p, x0, x1, y0, y1, top, t=0.06, slot="BldTimber"):
    for x in (x0, x1):
        for y in (y0, y1):
            p.box(slot, (x - t / 2, y - t / 2, 0.0), (x + t / 2, y + t / 2, top), bevel=0.006)


def osteria_table(parent, rng):
    p = BPart("osteria_table")
    p.tone = 1.0 + rng.uniform(-0.06, 0.06)
    for k in range(4):                                              # the top: four planks
        y0 = -0.4 + 0.2 * k
        p.box("BldTimber", (-0.85, y0 + 0.004, 0.72), (0.85, y0 + 0.196, 0.77), bevel=0.008)
    p.tone = None
    _legs(p, -0.7, 0.7, -0.3, 0.3, 0.72, t=0.07)
    p.box("BldTimber", (-0.7, -0.02, 0.15), (0.7, 0.02, 0.2))       # the stretcher
    for sy in (-1, 1):                                              # the benches
        yb = sy * 0.68
        p.tone = 1.0 + rng.uniform(-0.08, 0.04)
        p.box("BldTimber", (-0.85, yb - 0.14, 0.42), (0.85, yb + 0.14, 0.47), bevel=0.008)
        p.tone = None
        for x in (-0.68, 0.68):
            p.box("BldTimber", (x - 0.03, yb - 0.12, 0.0), (x + 0.03, yb + 0.12, 0.42))
    p.lathe("BldJug", [(0.0, 0.0), (0.07, 0.0), (0.095, 0.08), (0.07, 0.17), (0.04, 0.2), (0.05, 0.24), (0.0, 0.24)], segs=10,
            m=M((-0.2, 0.05, 0.77)), cap_top=True)
    for (x, y) in ((0.3, -0.12), (0.45, 0.15)):
        p.lathe("BldJug", [(0.0, 0.0), (0.035, 0.0), (0.04, 0.08), (0.0, 0.08)], segs=8, m=M((x, y, 0.77)))
    return B.finish(p, parent, rng)


def osteria_barrel(parent, rng):
    p = BPart("osteria_barrel")
    B.barrel(p, M((0, 0, 0)), rng, h=0.92, r=0.3)
    p.cyl("BldTimber", 0.4, 0.05, segs=16, m=M((0, 0, 0.92)))
    for sx in (-1, 1):                                              # the stools
        cx = sx * 0.68
        p.cyl("BldTimber", 0.17, 0.045, segs=10, m=M((cx, 0.05, 0.66)))
        for a in (0.4, 2.5, 4.6):
            x, y = cx + 0.12 * math.cos(a), 0.05 + 0.12 * math.sin(a)
            rod(p, "BldTimber", (x + 0.03 * math.cos(a), y + 0.03 * math.sin(a), 0.0), (x * 0.9 + cx * 0.1, y, 0.66), 0.02, segs=5)
    p.lathe("BldBottle", [(0.0, 0.0), (0.04, 0.0), (0.04, 0.2), (0.015, 0.25), (0.012, 0.31), (0.0, 0.31)], segs=8, m=M((0.1, 0.05, 0.97)))
    p.lathe("BldJug", [(0.0, 0.0), (0.035, 0.0), (0.04, 0.08), (0.0, 0.08)], segs=8, m=M((-0.12, -0.08, 0.97)))
    return B.finish(p, parent, rng)


def osteria_extras(parent, rng):
    out = {}
    # the chalkboard easel
    p = BPart("Chalkboard")
    for sx in (-1, 1):
        rod(p, "BldTimber", (sx * 0.3, -0.18, 0.0), (sx * 0.27, 0.0, 1.0), 0.02, segs=5)
        rod(p, "BldTimber", (sx * 0.3, 0.2, 0.0), (sx * 0.27, 0.02, 0.95), 0.016, segs=5)
    mb = Matrix.Translation((0, -0.1, 0.62)) @ Matrix.Rotation(math.radians(-11), 4, "X")
    p.box("BldTimber", (-0.3, -0.025, -0.36), (0.3, 0.0, 0.36), m=mb)
    p.box("BldChalk", (-0.25, -0.032, -0.31), (0.25, -0.02, 0.31), m=mb)
    letters(p, "OSTERIA", 0.075, mb @ Matrix.Translation((0, -0.032, 0.22)), slot="BldChalkLine", width=0.42, depth=0.003)
    for k in range(5):
        w = 0.16 + 0.12 * ((k * 7) % 3) / 2
        p.box("BldChalkLine", (-0.18, -0.036, 0.08 - k * 0.08), (-0.18 + w, -0.032, 0.095 - k * 0.08), m=mb)
        p.box("BldChalkLine", (0.12, -0.036, 0.08 - k * 0.08), (0.18, -0.032, 0.095 - k * 0.08), m=mb)
    out["Chalkboard"] = B.finish(p, C.node("Chalkboard", parent), rng, "Chalkboard_mesh")
    # wicker demijohns and a basket
    p = BPart("Demijohns")
    for (x, y, s) in ((-0.22, 0.0, 1.0), (0.2, 0.08, 0.85)):
        prof = [(0.0, 0.0), (0.16 * s, 0.0), (0.22 * s, 0.12 * s), (0.22 * s, 0.3 * s), (0.14 * s, 0.44 * s), (0.05 * s, 0.5 * s), (0.0, 0.5 * s)]
        p.lathe("BldWicker", prof, segs=12, m=M((x, y, 0.0)), rfn=lambda i, j, a, rr: rr * (1.0 - 0.03 * (i % 2)))
        p.lathe("BldBottle", [(0.045 * s, 0.0), (0.03 * s, 0.14 * s), (0.0, 0.14 * s)], segs=8, m=M((x, y, 0.5 * s)))
        rod(p, "BldWicker", (x - 0.08 * s, y, 0.44 * s), (x + 0.08 * s, y, 0.44 * s), 0.012, segs=4)
    p.lathe("BldWicker", [(0.0, 0.0), (0.16, 0.0), (0.2, 0.18), (0.19, 0.18), (0.0, 0.03)], segs=12, m=M((0.05, -0.32, 0.0)))
    out["Demijohns"] = B.finish(p, C.node("Demijohns", parent), rng, "Demijohns_mesh")
    # a bottle crate
    p = BPart("Crate")
    B.crate(p, M((0, 0, 0)), rng, s=(0.52, 0.36, 0.26))
    for i in range(4):
        for j in range(3):
            x, y = -0.18 + 0.12 * i, -0.11 + 0.11 * j
            p.lathe("BldBottle", [(0.0, 0.2), (0.033, 0.2), (0.033, 0.3), (0.012, 0.36), (0.0, 0.36)], segs=6, m=M((x, y, 0.0)))
    out["Crate"] = B.finish(p, C.node("Crate", parent), rng, "Crate_mesh")
    # a light stack of barrels: two lying on a cradle, one standing
    p = BPart("Barrels")
    p.box("BldTimber", (-0.75, -0.3, 0.0), (0.75, -0.22, 0.1))
    p.box("BldTimber", (-0.75, 0.22, 0.0), (0.75, 0.3, 0.1))
    for x in (-0.33, 0.33):
        B.barrel(p, M((x, 0.38, 0.38), (PI / 2, 0, 0)), rng, h=0.78, r=0.28)
    B.barrel(p, M((0.95, 0.05, 0.0)), rng, h=0.8, r=0.27)
    out["Barrels"] = B.finish(p, C.node("Barrels", parent), rng, "Barrels_mesh")
    # an iron wall lantern
    p = BPart("Lamp")
    z = 2.25
    rod(p, "BldIron", (0, 0, z + 0.3), (0, -0.32, z + 0.3), 0.012, segs=5)
    rod(p, "BldIron", (0, 0, z + 0.05), (0, -0.2, z + 0.3), 0.01, segs=5)
    p.box("BldIron", (-0.04, -0.012, z), (0.04, 0.0, z + 0.36))
    ly = -0.32
    p.lathe("BldIron", [(0.0, 0.3), (0.1, 0.27), (0.11, 0.25), (0.0, 0.25)], segs=6, m=M((0, ly, z - 0.05)))
    p.cyl("BldLampGlass", 0.085, 0.22, segs=6, m=M((0, ly, z + 0.03)), r2=0.1)
    p.cyl("BldIron", 0.07, 0.03, segs=6, m=M((0, ly, z)))
    for k in range(6):
        a = 2 * PI * k / 6
        rod(p, "BldIron", (0.087 * math.cos(a), ly + 0.087 * math.sin(a), z + 0.03), (0.102 * math.cos(a), ly + 0.102 * math.sin(a), z + 0.25), 0.006, segs=3)
    out["Lamp"] = B.finish(p, C.node("Lamp", parent), rng, "Lamp_mesh")
    return out


PIECES = [
    ("osteria_door", osteria_door, dict(
        desc="Arched tavern doors in a dressed stone surround, set against a house wall: plank leaves with iron hinges, "
             "a stone sill and a step out. Closed / Open (1.2 m opening, 1.95 m to the arch's spring), WideClosed / "
             "WideOpen (1.5 m). Open: the leaves stand back against the wall and the room inside is dark.",
        pivot="the middle of the door's foot, on the wall face (y = 0); it stands 0.14 m off the wall and its step 0.44 m",
        ground=False, ao_dist=0.25,
        variant_desc={"Closed": "1.2 m opening, doors shut", "Open": "1.2 m opening, doors open",
                      "WideClosed": "1.5 m opening, doors shut", "WideOpen": "1.5 m opening, doors open"})),
    ("osteria_sign", osteria_sign, dict(
        desc="A hanging sign on a scrolled iron bracket 0.85 m out from the wall, about 2.95 m up. Grapes: a shield "
             "lettered OSTERIA with a bunch of grapes. Oval: a plain oval board lettered OSTERIA. Board: a small square "
             "board lettered VINO with a jug.",
        pivot="the bracket's wall plate, on the wall (y = 0) at ground level; it reaches out along +Z",
        ground=False, ao_dist=0.1,
        variant_desc={"Grapes": "shield with grapes", "Oval": "plain oval board", "Board": "square board with a jug"})),
    ("osteria_board", osteria_board, dict(
        desc="The long signboard for over the door: a framed weathered board with raised lettering, its bottom edge "
             "2.55 m up. Cucina: OSTERIA con CUCINA / VINO · CUCINA · RISTORO (2.5 m). Osteria: OSTERIA (1.7 m). "
             "VinoCucina: VINO e CUCINA (2.1 m). Porto: OSTERIA del PORTO (2.5 m).",
        pivot="the middle of the board's foot line, on the wall (y = 0), at ground level",
        ground=False, ao_dist=0.08,
        variant_desc={k: "%s (%.1f m wide)" % (v[0], v[2]) for k, v in WORDS.items()})),
    ("osteria_table", osteria_table, dict(
        desc="A rough wooden table of four planks with two benches, a terracotta jug and two cups. 1.7 x 1.64 m.",
        pivot="the middle of the table at ground level; the benches are along +-Z", ground=True, ao_dist=0.5)),
    ("osteria_barrel", osteria_barrel, dict(
        desc="A wine barrel standing as a table with a round top, two three-legged stools, a bottle and a cup.",
        pivot="the barrel's foot at ground level; the stools are along +-X", ground=True, ao_dist=0.5)),
    ("osteria_extras", osteria_extras, dict(
        desc="Small osteria things, one per child node.",
        pivot="each child: its own foot at ground level; Lamp: its wall plate on the wall (y = 0)",
        ground=True, ao_dist=0.3,
        variant_desc={"Chalkboard": "a menu easel lettered OSTERIA", "Demijohns": "two wicker wine jars and a basket",
                      "Crate": "a crate of twelve bottles", "Barrels": "two barrels lying on a cradle and one standing",
                      "Lamp": "an iron wall lantern 2.25 m up; glass slot BldLampGlass"})),
]


def main():
    entries = {}
    for name, fn, info in PIECES:
        B.register_slots()
        C.clear_scene()
        B.register_slots()
        rng = random.Random(sum(map(ord, name)) * 31 + 7)
        root = C.node(name)
        res = fn(root, rng)
        variants = res if isinstance(res, dict) else None
        objs = list(res.values()) if variants else [res]
        for ob in objs:
            B.bake(ob, ground=info.get("ground", True), dist=info.get("ao_dist", 0.7), rays=info.get("rays", 32))
        path = os.path.join(B.OUT_DIR, name + ".glb")
        if variants:
            tops = [ob.parent for ob in objs]
            for t in tops:
                t.parent = None
            bpy.data.objects.remove(root)
        else:
            tops = [root]
        B.export(tops, path)
        ent = {
            "file": os.path.relpath(path, C.GODOT).replace(os.sep, "/"),
            "description": info["desc"], "pivot": info["pivot"], "front": "+Z in Godot",
            "size_m": B._size(tops), "tris": C.tri_count(tops), "file_kb": round(os.path.getsize(path) / 1024),
            "materials": C.slots_of(tops),
        }
        if variants:
            ent["variants"] = {vn: {"node": vn, "description": info.get("variant_desc", {}).get(vn, ""),
                                    "size_m": B._size([ob]), "tris": C.tri_count([ob]), "materials": C.slots_of([ob])}
                               for vn, ob in variants.items()}
            print(name, {vn: e["tris"] for vn, e in ent["variants"].items()}, flush=True)
        else:
            ent["node"] = objs[0].name
            print(name, "tris", ent["tris"], flush=True)
        entries[name] = ent
    used = set()
    for e in entries.values():
        used.update(e["materials"])
    mats = {k: v for k, v in B.MATS.items() if k in used}
    data = {
        "about": "Buildings pack 9 (plan OS1): the osteria's pieces (tools/kit/props/buildings9.py). Same conventions: metres, "
                 "+Y up, fronts face +Z, contact shading in the vertex colour, shared outside textures (no new texture files). "
                 "Lettering is real text (DejaVu Serif Bold) turned into a mesh.",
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
    print("wrote", MANIFEST)


if __name__ == "__main__":
    main()
