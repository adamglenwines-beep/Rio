"""Small models made only for the UI icons (tools/kit/props/icons.py renders them).

These are NOT exported to the game: they are built in Blender, rendered, and thrown away.
They follow the kit's style (metres, bottom-centre on the ground, front faces -Y) and use
the CC0 image textures in assets/textures/, mapped by box projection so no UVs are needed.

Each builder adds objects to the current Blender scene and returns nothing.
"""
import math
import os
import random

import bpy  # first: it provides bmesh and mathutils
import bmesh
from mathutils import Matrix, Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
TEX = os.path.join(ROOT, "assets", "textures")
TAU = math.tau


# ---------------------------------------------------------------- materials

def _lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def flat(key, rgb, rough=0.7, metallic=0.0, emit=0.0):
    """Plain colour material. rgb is sRGB 0..1 (as in a colour picker)."""
    m = bpy.data.materials.get(key)
    if m:
        return m
    m = bpy.data.materials.new(key)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    col = (*[_lin(c) for c in rgb], 1.0)
    b.inputs["Base Color"].default_value = col
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metallic
    if emit:
        b.inputs["Emission Color"].default_value = col
        b.inputs["Emission Strength"].default_value = emit
    m["icon_own"] = True
    return m


def tmat(key, folder, scale=1.0, tint=(1, 1, 1), sat=1.0, val=1.0, rough=0.8, rot=0.0, bump=0.25,
         metallic=0.0, tile=None, flatten=0.0):
    """Image-textured material from assets/textures/<folder>, box-projected in object space.
    scale = metres covered by one repeat of the picture. tint is sRGB and multiplies the picture.
    rot (degrees) turns the picture about Z (for roofs whose tile rows must run across the slope)."""
    m = bpy.data.materials.get(key)
    if m:
        return m
    m = bpy.data.materials.new(key)
    m.use_nodes = True
    m["icon_own"] = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metallic
    tc = nt.nodes.new("ShaderNodeTexCoord")
    mp = nt.nodes.new("ShaderNodeMapping")
    s = 1.0 / scale
    mp.inputs["Scale"].default_value = (s, s, s) if tile is None else tuple(1.0 / t for t in tile)
    mp.inputs["Rotation"].default_value = (0, 0, math.radians(rot))
    nt.links.new(tc.outputs["Object"], mp.inputs["Vector"])

    def img(kind, colour):
        p = os.path.join(TEX, folder, f"{folder}_{kind}.jpg")
        if not os.path.exists(p):
            return None
        n = nt.nodes.new("ShaderNodeTexImage")
        n.image = bpy.data.images.load(p, check_existing=True)
        if not colour:
            n.image.colorspace_settings.name = "Non-Color"
        n.projection = "BOX"
        n.projection_blend = 0.15
        nt.links.new(mp.outputs["Vector"], n.inputs["Vector"])
        return n

    c = img("color", True)
    hs = nt.nodes.new("ShaderNodeHueSaturation")
    hs.inputs["Saturation"].default_value = sat
    hs.inputs["Value"].default_value = val
    nt.links.new(c.outputs["Color"], hs.inputs["Color"])
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    mix.blend_type = "MULTIPLY"
    mix.inputs[0].default_value = 1.0
    mix.inputs[7].default_value = (*[_lin(t) for t in tint], 1.0)
    nt.links.new(hs.outputs["Color"], mix.inputs[6])
    if flatten:      # calm a busy picture: blend it towards the plain tint
        fl = nt.nodes.new("ShaderNodeMix")
        fl.data_type = "RGBA"
        fl.inputs[0].default_value = flatten
        fl.inputs[7].default_value = (*[_lin(t) * 0.8 for t in tint], 1.0)
        nt.links.new(mix.outputs[2], fl.inputs[6])
        nt.links.new(fl.outputs[2], b.inputs["Base Color"])
    else:
        nt.links.new(mix.outputs[2], b.inputs["Base Color"])
    if bump:
        h = img("height", False)
        if h:
            bn = nt.nodes.new("ShaderNodeBump")
            bn.inputs["Strength"].default_value = bump
            bn.inputs["Distance"].default_value = 0.02 * scale
            nt.links.new(h.outputs["Color"], bn.inputs["Height"])
            nt.links.new(bn.outputs["Normal"], b.inputs["Normal"])
    return m


# The shared palette of the icon models (one place to retune them).
def MAT(name):
    T = {
        "rubble": lambda: tmat("i_rubble", "stone_wall", 2.6, tint=(1.0, 0.97, 0.92), sat=0.9, val=1.05, bump=0.5),
        "cutstone": lambda: tmat("i_cutstone", "coral_fort_wall_02", 4.0, tint=(0.93, 0.90, 0.82), sat=0.3, val=1.2, bump=0.25, flatten=0.6),
        "crossstone": lambda: tmat("i_crossstone", "coral_fort_wall_02", 4.0, tint=(0.62, 0.60, 0.58), sat=0.3, val=1.1,
                                   bump=0.3, flatten=0.55),
        "plaster_white": lambda: tmat("i_plw", "Plaster003", 3.0, tint=(0.97, 0.92, 0.80), val=0.95, bump=0.3),
        "plaster_pink": lambda: tmat("i_plp", "Plaster003", 3.0, tint=(0.93, 0.56, 0.42), val=1.05, bump=0.3),
        "plaster_ochre": lambda: tmat("i_plo", "Plaster003", 3.0, tint=(0.95, 0.74, 0.40), val=1.05, bump=0.3),
        "tiles": lambda: tmat("i_tiles", "RoofingTiles012A", 1.6, tint=(1.0, 0.85, 0.75), sat=1.1, val=1.1, bump=0.9, rough=0.7, rot=90),
        "slate": lambda: tmat("i_slate", "RoofingTiles003", 1.6, tint=(0.9, 0.95, 1.0), val=1.5, bump=0.8),
        "timber": lambda: tmat("i_timber", "Planks012", 1.5, tint=(1.0, 0.9, 0.78), val=1.7, sat=0.9, bump=0.4),
        "plank_light": lambda: tmat("i_plank", "WoodFloor044", 0.9, tint=(0.92, 0.80, 0.62), sat=0.8, bump=0.3),
        "door_green": lambda: tmat("i_green", "PaintedWood009B", 2.0, tint=(0.55, 0.85, 0.65), sat=1.0, val=0.85, bump=0.3),
        "door_brown": lambda: tmat("i_brown", "Planks012", 1.2, tint=(0.95, 0.72, 0.5), val=1.3, bump=0.5),
        "bark": lambda: tmat("i_bark", "Bark001", 0.5, tint=(0.95, 0.74, 0.52), val=1.15, bump=0.8),
        "endgrain": lambda: tmat("i_endgrain", "WoodFloor044", 0.6, tint=(1.0, 0.86, 0.62), sat=0.9, val=1.05, bump=0.1),
        "rope": lambda: tmat("i_rope", "Rope001", 0.08, tint=(0.95, 0.85, 0.6), bump=0.6),
        "iron": lambda: tmat("i_iron", "Metal041B", 0.8, tint=(0.34, 0.35, 0.38), sat=0.2, rough=0.45, metallic=0.8, bump=0.2),
        "gold": lambda: flat("i_gold", (1.0, 0.76, 0.22), rough=0.32, metallic=1.0),
        "gold_dark": lambda: flat("i_gold_d", (0.80, 0.52, 0.12), rough=0.4, metallic=1.0),
        "water": lambda: flat("i_water", (0.16, 0.56, 0.78), rough=0.08),
        "dark": lambda: flat("i_dark", (0.07, 0.06, 0.05), rough=0.9),
        "skin": lambda: flat("i_skin", (0.86, 0.62, 0.46), rough=0.6),
        "cloth_blue": lambda: tmat("i_clb", "Fabric069", 0.5, tint=(0.75, 0.85, 1.0), val=1.1, bump=0.3),
        "cloth_red": lambda: tmat("i_clr", "Fabric044", 0.4, tint=(0.80, 0.26, 0.20), bump=0.4),
        "cloth_ochre": lambda: tmat("i_clo", "Fabric044", 0.4, tint=(0.93, 0.70, 0.30), bump=0.4),
        "cloth_white": lambda: tmat("i_clw", "Fabric044", 0.4, tint=(1.0, 0.97, 0.90), val=1.2, bump=0.4),
        "hair": lambda: flat("i_hair", (0.20, 0.13, 0.09), rough=0.7),
        "sheaf": lambda: tmat("i_sheaf", "Rope001", 0.1, tint=(1.0, 0.93, 0.66), val=1.9, sat=0.75, bump=0.4),
        "straw": lambda: tmat("i_straw", "Rope001", 0.1, tint=(1.0, 0.88, 0.55), val=1.1, bump=0.5),
        "fish_back": lambda: flat("i_fishb", (0.22, 0.38, 0.52), rough=0.3, metallic=0.3),
        "fish_belly": lambda: flat("i_fishs", (0.74, 0.80, 0.84), rough=0.25, metallic=0.4),
        "fin": lambda: flat("i_fin", (0.30, 0.42, 0.52), rough=0.4),
        "bronze": lambda: flat("i_bronze", (0.62, 0.45, 0.20), rough=0.4, metallic=1.0),
        "flower": lambda: flat("i_flower", (0.85, 0.2, 0.3), rough=0.6),
        "leaf": lambda: flat("i_leaf", (0.25, 0.45, 0.2), rough=0.7),
        "terracotta": lambda: flat("i_terra", (0.72, 0.38, 0.24), rough=0.8),
        # plan T2 (top bar): porter, mule, approval, stuck
        "burlap": lambda: tmat("i_burlap", "Fabric044", 0.3, tint=(0.86, 0.74, 0.52), val=1.15, bump=0.6),
        "mule": lambda: flat("i_mule", (0.42, 0.30, 0.21), rough=0.8),
        "mule_dark": lambda: flat("i_mule_d", (0.16, 0.11, 0.08), rough=0.8),
        "mule_pale": lambda: flat("i_mule_p", (0.80, 0.72, 0.62), rough=0.8),
        "laurel": lambda: flat("i_laurel", (0.20, 0.52, 0.22), rough=0.55),
        "ribbon": lambda: flat("i_ribbon", (0.78, 0.16, 0.14), rough=0.5),
        "warn": lambda: flat("i_warn", (0.98, 0.62, 0.10), rough=0.5),
        "warn_ink": lambda: flat("i_warn_ink", (0.10, 0.08, 0.07), rough=0.6),
        # live goods L1: the food picture (fish, lemon, wine) and salted fish
        "lemon": lambda: flat("i_lemon", (0.98, 0.84, 0.16), rough=0.45),
        "bottle": lambda: flat("i_bottle", (0.10, 0.30, 0.14), rough=0.15, metallic=0.1),
        "wine_label": lambda: flat("i_wlabel", (0.95, 0.90, 0.76), rough=0.7),
        "cork": lambda: flat("i_cork", (0.62, 0.44, 0.26), rough=0.8),
        "salt": lambda: flat("i_salt", (0.96, 0.96, 0.94), rough=0.9),
        # live goods L1b: tuna and bread for the food panel
        "tuna_back": lambda: flat("i_tunab", (0.10, 0.14, 0.30), rough=0.3, metallic=0.4),
        "tuna_belly": lambda: flat("i_tunaw", (0.80, 0.82, 0.86), rough=0.3, metallic=0.3),
        "tuna_fin": lambda: flat("i_tunaf", (0.96, 0.78, 0.12), rough=0.5),
        "glaze": lambda: flat("i_glaze", (0.95, 0.90, 0.78), rough=0.25),
        "cloth_blue_flat": lambda: flat("i_bluef", (0.14, 0.30, 0.62), rough=0.3),
        "crust": lambda: flat("i_crust", (0.70, 0.42, 0.16), rough=0.75),
        "crumb": lambda: flat("i_crumb", (0.95, 0.85, 0.62), rough=0.9),
    }
    return T[name]()


# ---------------------------------------------------------------- geometry

def _mtx(m):
    return Matrix.Identity(4) if m is None else m


def TR(loc=(0, 0, 0), rot=(0, 0, 0), scale=None):
    """Matrix from a location, XYZ Euler rotation in degrees, and optional scale."""
    from mathutils import Euler
    mt = Matrix.Translation(Vector(loc)) @ Euler([math.radians(a) for a in rot], "XYZ").to_matrix().to_4x4()
    if scale is not None:
        if isinstance(scale, (int, float)):
            scale = (scale,) * 3
        mt = mt @ Matrix.Diagonal((*scale, 1.0))
    return mt


def _finish(bm, mats, m=None, name="part", smooth=True, sharp=35.0):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if smooth:
        lim = math.radians(sharp)
        for f in bm.faces:
            f.smooth = True
        for e in bm.edges:
            if len(e.link_faces) == 2 and e.calc_face_angle(0.0) > lim:
                e.smooth = False
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for mat in (mats if isinstance(mats, (list, tuple)) else [mats]):
        me.materials.append(MAT(mat) if isinstance(mat, str) else mat)
    ob = bpy.data.objects.new(name, me)
    ob["icon_own"] = True
    bpy.context.scene.collection.objects.link(ob)
    ob.matrix_world = _mtx(m)
    return ob


def box(mat, lo, hi, bevel=0.0, m=None, name="box"):
    bm = bmesh.new()
    lo, hi = Vector(lo), Vector(hi)
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector(((v.co.x + 0.5) * (hi.x - lo.x) + lo.x, (v.co.y + 0.5) * (hi.y - lo.y) + lo.y,
                       (v.co.z + 0.5) * (hi.z - lo.z) + lo.z))
    if bevel > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=2, affect="EDGES", profile=0.5)
    return _finish(bm, mat, m, name)


def cyl(mat, r, h, segs=24, r2=None, m=None, capmat=None, name="cyl", bevel=0.0):
    """Upright cylinder (or cone frustum), base at z=0. capmat: other material for the ends."""
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r,
                          radius2=r if r2 is None else r2, depth=h)
    bmesh.ops.translate(bm, verts=bm.verts, vec=(0, 0, h / 2))
    if bevel > 0:
        rim = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > 1.0]
        bmesh.ops.bevel(bm, geom=rim, offset=bevel, segments=2, affect="EDGES", profile=0.5)
    mats = [mat]
    if capmat:
        mats.append(capmat)
        bm.normal_update()
        for f in bm.faces:
            if abs(f.normal.z) > 0.9:
                f.material_index = 1
    return _finish(bm, mats, m, name)


def lathe(mat, prof, segs=28, m=None, name="lathe", sharp=35.0):
    """Revolve a profile [(radius, z), ...] about Z. Ends at radius 0 close the surface."""
    bm = bmesh.new()
    rings = []
    for (r, z) in prof:
        if r <= 1e-6:
            rings.append([bm.verts.new((0, 0, z))])
        else:
            rings.append([bm.verts.new((r * math.cos(TAU * k / segs), r * math.sin(TAU * k / segs), z))
                          for k in range(segs)])
    for a, b in zip(rings, rings[1:]):
        for k in range(segs):
            k2 = (k + 1) % segs
            if len(a) == 1 and len(b) == 1:
                continue
            if len(a) == 1:
                bm.faces.new((a[0], b[k], b[k2]))
            elif len(b) == 1:
                bm.faces.new((a[k], b[0], a[k2]))
            else:
                bm.faces.new((a[k], b[k], b[k2], a[k2]))
    return _finish(bm, mat, m, name, sharp=sharp)


def prism(mat, poly, y0, y1, m=None, name="prism", bevel=0.0):
    """Extrude an (x, z) outline along Y from y0 to y1."""
    bm = bmesh.new()
    a = [bm.verts.new((x, y0, z)) for x, z in poly]
    b = [bm.verts.new((x, y1, z)) for x, z in poly]
    n = len(poly)
    bm.faces.new(a)
    bm.faces.new(list(reversed(b)))
    for k in range(n):
        bm.faces.new((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]))
    if bevel > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=1, affect="EDGES")
    return _finish(bm, mat, m, name)


def sphere(mat, r, m=None, name="sphere", segs=20):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=segs // 2 + 2, radius=r)
    return _finish(bm, mat, m, name, sharp=80)


def torus(mat, R, r, m=None, segs=32, tsegs=10, arc=TAU, name="torus"):
    """Ring of radius R (in XY) and tube radius r; arc < TAU gives an open arc starting at +X."""
    bm = bmesh.new()
    closed = arc >= TAU - 1e-6
    n = segs if closed else segs + 1
    rings = []
    for i in range(n):
        a = arc * i / segs
        c = Vector((math.cos(a), math.sin(a), 0))
        rings.append([bm.verts.new(c * (R + r * math.cos(TAU * k / tsegs)) + Vector((0, 0, r * math.sin(TAU * k / tsegs))))
                      for k in range(tsegs)])
    for i in range(n if closed else n - 1):
        a, b = rings[i], rings[(i + 1) % n]
        for k in range(tsegs):
            k2 = (k + 1) % tsegs
            bm.faces.new((a[k], b[k], b[k2], a[k2]))
    if not closed:
        bm.faces.new(rings[0])
        bm.faces.new(list(reversed(rings[-1])))
    return _finish(bm, mat, m, name, sharp=60)


def upright(ob):
    """Turn an object's wood grain to run up its local Z (the pictures have grain along X)."""
    R = Matrix.Rotation(-math.pi / 2, 4, "Y")      # mesh: Z -> X
    ob.data.transform(R)
    ob.matrix_world = ob.matrix_world @ R.inverted()
    return ob


def log(length, r, m=None, segs=14, rng=None, split=False):
    """A log lying along local +X, centred, resting with its axis at z = 0: bark sides, pale cut ends.
    split=True cuts it in half lengthwise (a split billet, flat face up)."""
    rng = rng or random.Random(0)
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=segs, radius1=r, radius2=r * rng.uniform(0.86, 1.0), depth=length)
    bmesh.ops.rotate(bm, verts=bm.verts, matrix=Matrix.Rotation(math.pi / 2, 3, "Y"))
    if split:
        res = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, r * 0.08),
                                     plane_no=(0, 0, 1), clear_outer=True)
        edges = [e for e in res["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
        bmesh.ops.contextual_create(bm, geom=edges)
    bm.normal_update()
    for f in bm.faces:
        if abs(f.normal.x) > 0.9 or (split and f.normal.z > 0.9):
            f.material_index = 1
    return _finish(bm, ["bark", "endgrain"], m, "log")


# ---------------------------------------------------------------- set A models

def coin_stack():
    """Two short stacks of gold coins and one coin leaning on them."""
    rng = random.Random(4)
    R, H = 0.0125, 0.0022
    prof = [(0, 0), (R * 0.98, 0), (R, H * 0.2), (R, H * 0.8), (R * 0.98, H), (R * 0.86, H), (R * 0.82, H * 0.78),
            (0, H * 0.78)]

    def coin(m, k=0):
        lathe("gold" if k % 2 == 0 else "gold_dark", prof, segs=32, m=m, sharp=25)

    for (cx, cy, n) in ((-0.008, 0.004, 8), (0.016, -0.006, 4)):
        for k in range(n):
            coin(TR((cx + rng.uniform(-0.0012, 0.0012), cy + rng.uniform(-0.0012, 0.0012), k * H * 1.02),
                    (0, 0, rng.uniform(0, 360))), k)
    # one coin standing on edge, leaning back against the tall stack
    coin(TR((-0.004, -0.0185, R * 0.985), (62, 0, 12)) @ TR((0, 0, -H / 2)), 0)
    # one coin flat on the ground to the right
    coin(TR((0.034, 0.010, 0), (0, 0, 0)), 1)


def family():
    """Three simple figures: a man, a woman and a child (peg people with clothes)."""

    def person(x, y, h, cloth, skirt, hat=None, hair="hair"):
        s = h / 1.7
        if skirt:   # long dress widening to the hem
            prof = [(0, 0), (0.30, 0), (0.30, 0.03), (0.17, 0.95), (0.20, 1.30), (0.18, 1.40), (0.07, 1.46), (0, 1.46)]
        else:       # trousers and jacket: straight body, broader shoulders
            prof = [(0, 0), (0.18, 0), (0.19, 0.85), (0.25, 1.28), (0.22, 1.40), (0.07, 1.46), (0, 1.46)]
        lathe(cloth, [(r * s, z * s) for r, z in prof], segs=24, m=TR((x, y, 0)), sharp=50)
        sphere("skin", 0.155 * s, m=TR((x, y, 1.58 * s)))
        if hat == "cap":
            lathe("cloth_blue", [(0.165 * s, 0), (0.17 * s, 0.03 * s), (0.13 * s, 0.09 * s), (0, 0.10 * s)],
                  m=TR((x, y, 1.64 * s)))
            box("cloth_blue", (-0.10 * s, -0.24 * s, 0), (0.10 * s, -0.10 * s, 0.02 * s), bevel=0.005, m=TR((x, y, 1.64 * s)))
        elif hat == "scarf":
            sphere("cloth_white", 0.165 * s, m=TR((x, y + 0.02 * s, 1.60 * s), scale=(1, 1, 0.95)))
            sphere("skin", 0.14 * s, m=TR((x, y - 0.045 * s, 1.57 * s)))
        else:
            sphere(hair, 0.158 * s, m=TR((x, y + 0.02 * s, 1.61 * s), scale=(1, 1, 0.9)))
            sphere("skin", 0.14 * s, m=TR((x, y - 0.04 * s, 1.565 * s)))

    person(-0.36, 0.08, 1.72, "cloth_blue", False, hat="cap")
    person(0.36, 0.08, 1.60, "cloth_red", True, hat="scarf")
    person(0.0, -0.22, 1.02, "cloth_ochre", True)


def bucket():
    """Wooden stave bucket, iron hoops, rope handle, full of water."""
    r0, r1, h, t = 0.13, 0.165, 0.30, 0.016
    prof = [(0, 0), (r0, 0), (r1, h), (r1 - t, h), (r0 - t * 0.6, 0.02), (0, 0.02)]
    upright(lathe("timber", prof, segs=14, sharp=10))          # 14 flat staves
    for z in (0.06, 0.22):
        rr = r0 + (r1 - r0) * z / h
        lathe("iron", [(rr + 0.001, z - 0.014), (rr + 0.006, z - 0.012), (rr + 0.007, z + 0.012), (rr + 0.003, z + 0.014)],
              segs=28)
    cyl("water", r1 - t - 0.002, 0.004, segs=32, m=TR((0, 0, h - 0.035)))
    # handle: iron ears and a rope bail arched over the top
    for s in (-1, 1):
        box("iron", (-0.012, -0.004, 0), (0.012, 0.004, 0.07), m=TR((s * (r1 + 0.002), 0, h - 0.05)))
    torus("rope", r1 + 0.004, 0.011, m=TR((0, 0, h - 0.005), (90, 0, 0)), arc=math.pi)


def fish(back="fish_back", belly="fish_belly", finmat="fin", plump=1.0):
    """One large fish lying on its side, head to the left, tail up to the right."""
    L, Hh, Wd = 0.46, 0.098 * plump, 0.040 * plump
    st, rs = 22, 14
    bm = bmesh.new()
    rings = []
    for i in range(st + 1):
        t = i / st
        x = -L / 2 + L * t
        # body outline: blunt head, fat shoulder, slim tail stalk
        f = (math.sin(math.pi * min(1.0, t * 1.15 + 0.05)) ** 0.65) * (1 - 0.72 * t ** 2.2)
        f = max(f, 0.10)
        ring = []
        for k in range(rs):
            a = TAU * k / rs
            ring.append(bm.verts.new((x, Hh * f * math.cos(a), Wd * f * math.sin(a))))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for k in range(rs):
            k2 = (k + 1) % rs
            bm.faces.new((a[k], b[k], b[k2], a[k2]))
    bm.faces.new(rings[0])
    bm.faces.new(list(reversed(rings[-1])))
    bm.normal_update()
    for f in bm.faces:           # back (local +Y) dark blue, belly silver
        if f.calc_center_median().y < 0.012:
            f.material_index = 1
    base = TR((0, 0, Wd * 0.95))
    _finish(bm, [back, belly], base, "fish", sharp=70)

    def fin(pts, th=0.004):
        b2 = bmesh.new()
        lo = [b2.verts.new((x, y, -th)) for x, y in pts]
        hi = [b2.verts.new((x, y, th)) for x, y in pts]
        b2.faces.new(lo)
        b2.faces.new(list(reversed(hi)))
        n = len(pts)
        for k in range(n):
            b2.faces.new((lo[k], lo[(k + 1) % n], hi[(k + 1) % n], hi[k]))
        _finish(b2, finmat, base, "fin", smooth=False)

    xt = L / 2
    fin([(xt - 0.02, 0.0), (xt + 0.11, 0.13), (xt + 0.065, 0.0), (xt + 0.11, -0.13)])          # forked tail
    fin([(-0.06, 0.085), (0.0, 0.145), (0.09, 0.095), (0.10, 0.055)])                           # dorsal
    fin([(0.02, -0.08), (0.06, -0.125), (0.10, -0.055)])                                        # belly fin
    fin([(-0.10, -0.01), (-0.03, -0.045), (-0.045, 0.0)], th=0.0)                               # (flat) side fin
    sphere("dark", 0.013, m=base @ TR((-L / 2 + 0.06, 0.03, Wd * 0.62)))
    sphere(belly, 0.019, m=base @ TR((-L / 2 + 0.06, 0.03, Wd * 0.48), scale=(1, 1, 0.6)))


def firewood_bundle():
    """A small upright bundle of split firewood tied with two cords."""
    rng = random.Random(7)
    Lg = 0.42
    spots = [(0, 0)] + [(0.062 * math.cos(TAU * k / 6), 0.062 * math.sin(TAU * k / 6)) for k in range(6)]
    spots += [(0.118 * math.cos(TAU * (k + 0.5) / 9), 0.118 * math.sin(TAU * (k + 0.5) / 9)) for k in range(9)]
    for (x, y) in spots:
        ln = Lg * rng.uniform(0.86, 1.08)
        m = TR((x, y, ln / 2), (rng.uniform(-3, 3), -90 + rng.uniform(-3, 3), rng.uniform(0, 360)))
        log(ln, 0.031 * rng.uniform(0.9, 1.1), m=m, segs=rng.choice((5, 6, 7)), rng=rng)
    for z in (0.11, 0.30):
        torus("rope", 0.155, 0.009, m=TR((0, 0, z), (rng.uniform(-4, 4), rng.uniform(-4, 4), 0)))
        sphere("rope", 0.016, m=TR((0.155 * math.cos(-1.2), 0.155 * math.sin(-1.2), z)))


def wayside_cross():
    """A stout stone roadside cross on a stepped plinth (thick arms so it still reads at 28 pixels)."""
    box("crossstone", (-0.50, -0.50, 0), (0.50, 0.50, 0.20), bevel=0.02)
    box("crossstone", (-0.34, -0.34, 0.20), (0.34, 0.34, 0.42), bevel=0.02)
    box("crossstone", (-0.135, -0.11, 0.42), (0.135, 0.11, 1.80), bevel=0.02)
    box("crossstone", (-0.48, -0.12, 1.16), (0.48, 0.12, 1.43), bevel=0.02)


# ---------------------------------------------------------------- set B models

def _door(mat, w, h, x, y, arch=False, frame="cutstone", leaves=2, z=0.0):
    """Door on a wall whose outer face is at y (front faces -Y): plank leaves with iron straps in a
    stone frame. Nothing is cut out of the wall; the door sits just proud of it."""
    fw = 0.14
    box(frame, (x - w / 2 - fw, y - 0.09, z), (x - w / 2, y + 0.1, z + h))
    box(frame, (x + w / 2, y - 0.09, z), (x + w / 2 + fw, y + 0.1, z + h))
    if arch:
        r = w / 2
        pts = [(-(r + fw) * math.cos(math.pi * k / 12), (r + fw) * math.sin(math.pi * k / 12)) for k in range(13)]
        prism(frame, [(px + x, pz + z + h) for px, pz in pts], y - 0.09, y + 0.1)
        pts = [(-r * math.cos(math.pi * k / 12), r * math.sin(math.pi * k / 12)) for k in range(13)]
        upright(prism(mat, [(px + x, pz + z + h) for px, pz in pts], y - 0.11, y + 0.02))
    else:
        box(frame, (x - w / 2 - fw - 0.05, y - 0.11, z + h), (x + w / 2 + fw + 0.05, y + 0.1, z + h + 0.2), bevel=0.01)
    lw = w / leaves
    for k in range(leaves):
        x0 = x - w / 2 + k * lw
        upright(box(mat, (x0 + 0.012, y - 0.05, z + 0.02), (x0 + lw - 0.012, y + 0.02, z + h), bevel=0.008))
        for zz in (0.22, 0.78):
            box("iron", (x0 + 0.04, y - 0.065, z + h * zz - 0.035), (x0 + lw - 0.04, y - 0.045, z + h * zz + 0.035))
    box("dark", (x - w / 2, y - 0.02, z), (x + w / 2, y + 0.03, z + h))


def _window(x, y, z, w=0.8, h=1.1, shutters="door_green", open_=True, frame="cutstone"):
    box("dark", (x - w / 2, y - 0.02, z), (x + w / 2, y + 0.1, z + h))
    box(frame, (x - w / 2 - 0.08, y - 0.07, z - 0.09), (x + w / 2 + 0.08, y + 0.05, z), bevel=0.01)      # sill
    box(frame, (x - w / 2 - 0.06, y - 0.03, z + h), (x + w / 2 + 0.06, y + 0.05, z + h + 0.08))
    if shutters:
        if open_:
            for s in (-1, 1):
                x0 = x + s * w / 2
                x1 = x + s * (w / 2 + w / 2)
                box(shutters, (min(x0, x1), y - 0.06, z), (max(x0, x1), y - 0.02, z + h), bevel=0.006)
                for k in range(5):
                    zz = z + h * (k + 0.5) / 5
                    box("dark", (min(x0, x1) + 0.05, y - 0.064, zz - 0.012), (max(x0, x1) - 0.05, y - 0.058, zz + 0.012))
        else:
            for s in (-1, 0):
                box(shutters, (x + s * w / 2 + 0.01, y - 0.03, z + 0.01), (x + (s + 1) * w / 2 - 0.01, y + 0.01, z + h - 0.01),
                    bevel=0.006)


def _gable_roof(w, d, z, pitch, mat="tiles", over=0.25, ridge_along="y", th=0.12):
    """A tiled roof: an upside-down V slab with a ridge roll. Footprint w (x) by d (y), eaves at height z.
    ridge_along 'y' = gable faces the front; 'x' = eaves face the front. Returns the rise."""
    span = w if ridge_along == "y" else d
    run = d if ridge_along == "y" else w
    t = math.tan(math.radians(pitch))
    rise = t * span / 2
    s = span / 2 + over
    z0 = z - over * t
    poly = [(-s, z0), (0, z + rise), (s, z0), (s, z0 + th), (0, z + rise + th), (-s, z0 + th)]
    m = TR() if ridge_along == "y" else TR(rot=(0, 0, 90))
    prism(mat, poly, -run / 2 - over, run / 2 + over, m=m)
    cyl(mat, 0.12, run + 2 * over + 0.04, segs=10, m=m @ TR((0, -(run / 2 + over) - 0.02, z + rise + th * 0.85), (-90, 0, 0)))
    return rise


def house_home():
    """A plain two-storey Ligurian house front: pink plaster, green shutters, eaves to the street."""
    w, d, h = 4.4, 4.6, 6.0
    box("rubble", (-w / 2 - 0.04, -d / 2 - 0.04, 0), (w / 2 + 0.04, d / 2 + 0.04, 0.55))
    box("plaster_pink", (-w / 2, -d / 2, 0.5), (w / 2, d / 2, h))
    box("plaster_white", (-w / 2 - 0.03, -d / 2 - 0.03, 3.05), (w / 2 + 0.03, d / 2 + 0.03, 3.2))       # string course
    box("plaster_white", (-w / 2 - 0.08, -d / 2 - 0.08, h - 0.16), (w / 2 + 0.08, d / 2 + 0.08, h + 0.02))  # cornice
    y = -d / 2
    _door("door_green", 1.1, 2.15, -0.95, y, leaves=2)
    box("cutstone", (-1.75, y - 0.45, 0), (-0.15, y, 0.16), bevel=0.015)                                  # doorstep
    _window(1.05, y, 1.15, w=0.9, h=1.25)
    _window(-0.95, y, 3.75, w=0.9, h=1.35)
    _window(1.05, y, 3.75, w=0.9, h=1.35)
    for (wx, wz) in ((0.4, 1.3), (0.4, 3.9)):                                                              # side wall
        box("dark", (w / 2 - 0.1, wx - 0.4, wz), (w / 2 + 0.02, wx + 0.4, wz + 1.2))
        box("door_green", (w / 2 + 0.02, wx - 0.4, wz), (w / 2 + 0.06, wx + 0.4, wz + 1.2), bevel=0.006)
    rise = _gable_roof(w, d, h, 20, ridge_along="x", over=0.3)
    box("plaster_pink", (0.9, 0.5, h), (1.5, 1.1, h + rise + 0.9))                                         # chimney
    box("tiles", (0.8, 0.4, h + rise + 0.9), (1.6, 1.2, h + rise + 1.0), bevel=0.02)
    # gable ends (close the triangle under the roof)
    for s in (-1, 1):
        prism("plaster_pink", [(-d / 2, h), (d / 2, h), (0, h + rise)], 0, 0.02, m=TR((s * (w / 2 - 0.02), 0, 0), (0, 0, 90)))


def chapel():
    """A small plain chapel: white plaster, tiled roof, gable to the front with a bell-cote and cross."""
    w, d, h, pitch = 3.6, 5.2, 3.3, 32
    rise = math.tan(math.radians(pitch)) * w / 2
    box("rubble", (-w / 2 - 0.05, -d / 2 - 0.05, 0), (w / 2 + 0.05, d / 2 + 0.05, 0.45))
    box("plaster_white", (-w / 2, -d / 2, 0.4), (w / 2, d / 2, h))
    for yy in (-d / 2, d / 2 - 0.3):
        prism("plaster_white", [(-w / 2, h), (w / 2, h), (0, h + rise)], yy, yy + 0.3)
    _gable_roof(w, d - 0.3, h, pitch, over=0.18, ridge_along="y")
    y = -d / 2
    # raised front gable parapet with stone coping
    prism("plaster_white", [(-w / 2, h), (w / 2, h), (w / 2, h + 0.2), (0, h + rise + 0.3), (-w / 2, h + 0.2)], y - 0.02, y + 0.3)
    for s in (-1, 1):
        ln = math.hypot(w / 2, rise + 0.1) + 0.15
        m = TR((s * w / 4, y + 0.14, h + 0.2 + (rise + 0.1) / 2 + 0.03), (0, s * math.degrees(math.atan2(rise + 0.1, w / 2)), 0))
        box("cutstone", (-ln / 2, -0.22, -0.05), (ln / 2, 0.22, 0.06), m=m, bevel=0.01)
    _door("door_brown", 1.15, 1.75, 0, y, arch=True)
    box("cutstone", (-1.0, y - 0.75, 0), (1.0, y, 0.15), bevel=0.015)
    box("cutstone", (-0.8, y - 0.42, 0.15), (0.8, y, 0.30), bevel=0.015)
    # round window over the door
    cyl("cutstone", 0.36, 0.12, segs=24, m=TR((0, y + 0.06, 3.35), (90, 0, 0)))
    cyl("dark", 0.24, 0.13, segs=24, m=TR((0, y + 0.06, 3.35), (90, 0, 0)))
    # bell-cote: two stone piers, an arch, a little pitched cap, a bell and a cross
    zb = h + rise + 0.25
    yb = y + 0.14
    for s in (-1, 1):
        box("plaster_white", (s * 0.50 - 0.15, yb - 0.2, zb - 0.45), (s * 0.50 + 0.15, yb + 0.2, zb + 1.0))
    box("cutstone", (-0.72, yb - 0.24, zb - 0.02), (0.72, yb + 0.24, zb + 0.08), bevel=0.01)
    pts = [(-0.65, 1.0), (0.65, 1.0), (0.65, 1.25), (0, 1.62), (-0.65, 1.25)]
    hole = [(0.35 * math.cos(math.pi * k / 10), 1.0 + 0.0 * k) for k in range(0)]
    prism("plaster_white", [(px, pz + zb) for px, pz in pts], yb - 0.2, yb + 0.2)
    for s in (-1, 1):
        m = TR((s * 0.36, yb, zb + 1.47), (0, s * 30, 0))
        box("tiles", (-0.48, -0.3, -0.03), (0.48, 0.3, 0.05), m=m, bevel=0.01)
    lathe("bronze", [(0, 0.34), (0.06, 0.34), (0.10, 0.28), (0.14, 0.08), (0.20, 0.0), (0.17, 0.0), (0.0, 0.05)], segs=20,
          m=TR((0, yb, zb + 0.5)))
    box("timber", (-0.36, yb - 0.05, zb + 0.84), (0.36, yb + 0.05, zb + 0.94))
    sphere("iron", 0.05, m=TR((0, yb, zb + 0.46)))
    box("iron", (-0.035, yb - 0.035, zb + 1.6), (0.035, yb + 0.035, zb + 2.35))
    box("iron", (-0.25, yb - 0.035, zb + 2.02), (0.25, yb + 0.035, zb + 2.09))
    # side windows
    for wy in (-0.9, 1.1):
        box("dark", (w / 2 - 0.1, wy - 0.25, 1.7), (w / 2 + 0.02, wy + 0.25, 2.6))
        box("cutstone", (w / 2 - 0.02, wy - 0.33, 1.6), (w / 2 + 0.06, wy + 0.33, 1.7))


def store_house():
    """A plain two-storey stone store (magazzino): wide double door, loft door with a hoist beam."""
    w, d, h = 6.2, 4.6, 5.2
    box("rubble", (-w / 2, -d / 2, 0), (w / 2, d / 2, h))
    for sx in (-1, 1):                               # cut-stone quoins on the front corners
        for k in range(9):
            lw = 0.42 if k % 2 == 0 else 0.26
            z0 = k * h / 9
            box("cutstone", (sx * w / 2 - (lw if sx > 0 else -0.03) - (0.03 if sx > 0 else 0) + (0 if sx > 0 else 0), -d / 2 - 0.03, z0 + 0.02),
                (sx * w / 2 + (0.03 if sx > 0 else lw), -d / 2 + 0.3, z0 + h / 9 - 0.02), bevel=0.012)
    y = -d / 2
    _door("door_brown", 2.4, 2.5, -0.5, y, arch=True, leaves=2)
    _door("door_brown", 1.1, 1.5, -0.5, y, leaves=2, z=3.15 + 0.1)          # loft door
    box("cutstone", (-1.2, y - 0.06, 3.1), (0.2, y + 0.1, 3.25), bevel=0.01)
    _window(2.1, y, 1.3, w=0.7, h=0.9, shutters="door_brown", open_=False)
    _window(2.1, y, 3.5, w=0.7, h=0.9, shutters="door_brown", open_=False)
    _window(-2.45, y, 3.5, w=0.6, h=0.9, shutters="door_brown", open_=False)
    # hoist beam and rope with a hook over the loft door
    box("timber", (-0.59, y - 1.15, 4.92), (-0.41, y + 0.3, 5.10), bevel=0.01)
    box("timber", (-0.55, y - 0.03, 4.25), (-0.45, y + 0.05, 4.95), m=TR((0, 0, 0)))
    cyl("rope", 0.02, 1.3, segs=8, m=TR((-0.5, y - 0.95, 3.62)))
    torus("iron", 0.07, 0.018, m=TR((-0.5, y - 0.95, 3.55), (90, 0, 0)), arc=math.pi * 1.5, segs=16)
    for wy in (0.0,):
        box("dark", (w / 2 - 0.1, wy - 0.35, 3.5), (w / 2 + 0.02, wy + 0.35, 4.4))
        box("door_brown", (w / 2 + 0.02, wy - 0.35, 3.5), (w / 2 + 0.06, wy + 0.35, 4.4), bevel=0.006)
    rise = _gable_roof(w, d, h, 22, ridge_along="x", over=0.28)
    for s in (-1, 1):
        prism("rubble", [(-d / 2, h), (d / 2, h), (0, h + rise)], 0, 0.04, m=TR((s * (w / 2 - 0.04), 0, 0), (0, 0, 90)))


def lean_to():
    """An open lean-to shed against a rubble back wall, slate roof on four posts (the firewood goes in it)."""
    w, d, hb, hf = 3.2, 1.7, 2.45, 1.85
    box("rubble", (-w / 2 - 0.2, d / 2, 0), (w / 2 + 0.2, d / 2 + 0.4, hb + 0.35))
    box("cutstone", (-w / 2 - 0.25, d / 2 - 0.04, hb + 0.35), (w / 2 + 0.25, d / 2 + 0.44, hb + 0.45), bevel=0.015)
    for sx in (-1, 0, 1):
        upright(box("timber", (sx * (w / 2 - 0.1) - 0.07, -d / 2, 0), (sx * (w / 2 - 0.1) + 0.07, -d / 2 + 0.14, hf), bevel=0.01))
    box("timber", (-w / 2 - 0.1, -d / 2 - 0.02, hf), (w / 2 + 0.1, -d / 2 + 0.16, hf + 0.14), bevel=0.01)
    ang = math.degrees(math.atan2(hb - hf, d))
    sl = math.hypot(d + 0.35, hb - hf) + 0.1
    for sx in (-1, -0.33, 0.33, 1):
        m = TR((sx * (w / 2 - 0.1), 0.0, (hb + hf) / 2 + 0.16), (ang, 0, 0))
        box("timber", (-0.05, -sl / 2, -0.06), (0.05, sl / 2, 0.06), m=m)
    m = TR((0, -0.1, (hb + hf) / 2 + 0.25), (ang, 0, 0))
    box("slate", (-w / 2 - 0.25, -sl / 2 - 0.1, 0), (w / 2 + 0.25, sl / 2, 0.07), m=m, bevel=0.01)
    box(flat("i_floor", (0.62, 0.58, 0.50)), (-w / 2 - 0.2, -d / 2 - 0.25, -0.02), (w / 2 + 0.2, d / 2, 0.05), bevel=0.01)   # paved floor


def chopping_block():
    """A chopping block (a fat stump) with an axe stuck in it and split logs around it."""
    rng = random.Random(3)
    cyl("bark", 0.30, 0.46, segs=20, r2=0.275, capmat=MAT("endgrain"), bevel=0.012)
    for k in range(3):       # growth rings drawn as thin dark hoops on the top
        torus("timber", 0.07 + 0.075 * k, 0.004, m=TR((0, 0, 0.458)), tsegs=4)
    # axe: handle tilted up to the right, iron head bitten into the block
    A = TR((-0.03, -0.02, 0.44), (0, -52, 18))
    hm = A @ TR((0, 0, 0.0))
    lathe("plank_light", [(0, -0.02), (0.019, -0.02), (0.017, 0.30), (0.02, 0.62), (0.026, 0.72), (0.022, 0.76), (0, 0.76)],
          segs=10, m=hm @ TR(scale=(1.0, 1.5, 1.0)))
    pts = [(-0.045, 0.10), (0.05, 0.10), (0.05, -0.02), (0.02, -0.02), (-0.20, -0.08), (-0.22, 0.0), (-0.20, 0.14)]
    b = bmesh.new()
    th = [0.03, 0.03, 0.03, 0.03, 0.004, 0.004, 0.004]
    lo = [b.verts.new((x, -t, z)) for (x, z), t in zip(pts, th)]
    hi = [b.verts.new((x, t, z)) for (x, z), t in zip(pts, th)]
    n = len(pts)
    b.faces.new(lo)
    b.faces.new(list(reversed(hi)))
    for k in range(n):
        b.faces.new((lo[k], lo[(k + 1) % n], hi[(k + 1) % n], hi[k]))
    _finish(b, "iron", hm @ TR((0, 0, 0.02), (0, 0, 0)), "axehead", smooth=False)
    # split logs: a few lying in front and right, two leaning on the block
    for (x, y, rz, ln) in ((0.52, -0.30, 20, 0.44), (0.62, 0.02, -35, 0.40), (0.30, -0.55, 80, 0.42), (-0.50, -0.42, -15, 0.42)):
        log(ln, 0.075, m=TR((x, y, 0.0), (180 * (rng.random() < 0.3), 0, rz)), segs=10, rng=rng, split=True)
    log(0.42, 0.07, m=TR((-0.38, 0.05, 0.19), (0, -62, 170)), segs=10, rng=rng, split=True)
    log(0.42, 0.065, m=TR((0.56, -0.12, 0.075), (0, 0, 60)), segs=9, rng=rng)


def pickaxe(m=None):
    """A quarryman's pick: ash handle, iron head with two points. Stands along local +Z, head at the top."""
    m = _mtx(m)
    lathe("plank_light", [(0, 0), (0.02, 0), (0.019, 0.5), (0.024, 0.86), (0.028, 0.95), (0, 0.95)], segs=10,
          m=m @ TR(scale=(1.0, 1.35, 1.0)))
    # curved head: a swept, tapering bar in the XZ plane
    b = bmesh.new()
    rings = []
    N = 14
    for i in range(N + 1):
        t = i / N * 2 - 1                      # -1 .. 1 along the head
        x = 0.36 * t
        z = 0.90 - 0.10 * t * t
        s = 0.030 * (1 - abs(t) ** 1.5) + 0.004
        rings.append([b.verts.new((x + dx * s * 0.3, dy * s, z + dz * s)) for dx, dy, dz in
                      ((0, -1, -1), (0, 1, -1), (0, 1, 1), (0, -1, 1))])
    for a, c in zip(rings, rings[1:]):
        for k in range(4):
            b.faces.new((a[k], c[k], c[(k + 1) % 4], a[(k + 1) % 4]))
    b.faces.new(rings[0])
    b.faces.new(list(reversed(rings[-1])))
    _finish(b, "iron", m, "pickhead", smooth=False)
    box("iron", (-0.045, -0.04, 0.855), (0.045, 0.04, 0.945), m=m, bevel=0.008)


def sheaf():
    """A plain tied sheaf of cut stalks standing on end, a second one lying beside it (the fibre
    gatherer's badge: the good is a placeholder, so nothing more specific than 'a bundle of stalks')."""
    rng = random.Random(11)

    def one(base, n=150, h=1.0):
        for k in range(n):
            a0 = TAU * k / n + rng.uniform(-0.1, 0.1)
            a1 = a0 + math.radians(rng.uniform(95, 150))      # stalks cross at the tie: an hourglass
            r0, r1 = rng.uniform(0.04, 0.26), rng.uniform(0.06, 0.36)
            p0 = Vector((r0 * math.cos(a0), r0 * math.sin(a0), 0))
            p1 = Vector((r1 * math.cos(a1), r1 * math.sin(a1), h * rng.uniform(0.9, 1.08)))
            d = p1 - p0
            q = d.to_track_quat("Z", "Y").to_matrix().to_4x4()
            cyl("sheaf", 0.017, d.length, segs=5, r2=0.010, m=base @ Matrix.Translation(p0) @ q, name="stalk")
        for z in (0.44, 0.50):
            torus("rope", 0.125, 0.022, m=base @ TR((0, 0, z)), segs=20, tsegs=6)

    one(TR((0, 0, 0)))
    one(TR((0.55, -0.50, 0.16), (0, 84, 18)), n=110, h=0.9)



# ---------------------------------------------------------------- plan T2: the top bar's new pictures

def porter():
    """One man walking bent under a big sack, with a staff: a carrier on foot."""
    lean = math.radians(14)
    body = [(0, 0), (0.19, 0), (0.20, 0.85), (0.26, 1.25), (0.22, 1.38), (0.07, 1.44), (0, 1.44)]
    lathe("cloth_blue", body, segs=24, m=TR((0, 0, 0), (lean, 0, 0)), sharp=50)
    sphere("skin", 0.16, m=TR((0, -0.40, 1.50)))
    lathe("cloth_ochre", [(0.17, 0), (0.175, 0.03), (0.13, 0.09), (0, 0.10)], m=TR((0, -0.41, 1.57), (lean, 0, 0)))
    # the sack on his back and shoulders: bigger than his head by far
    sphere("burlap", 0.5, m=TR((0, 0.10, 1.62), (math.radians(-20), 0, 0), scale=(0.82, 1.05, 0.72)), segs=24)
    sphere("burlap", 0.12, m=TR((0, 0.60, 1.78), scale=(0.9, 1.0, 0.9)))
    torus("rope", 0.10, 0.025, m=TR((0, 0.52, 1.74), (math.radians(70), 0, 0)))
    cyl("timber", 0.032, 1.45, segs=10, m=TR((0.30, -0.42, 0), (math.radians(-6), 0, 0)))


def mule():
    """A pack mule seen from the side: long ears, two panniers."""
    sphere("mule", 0.5, m=TR((0, 0, 1.05), scale=(0.62, 1.45, 0.66)), segs=24)                # barrel
    for y in (-0.48, 0.50):                                                                  # legs
        for x in (-0.17, 0.17):
            cyl("mule", 0.075, 0.82, segs=10, r2=0.06, m=TR((x, y, 0.0)))
            cyl("mule_dark", 0.066, 0.10, segs=10, m=TR((x, y, 0.0)))
    cyl("mule", 0.20, 0.62, segs=14, r2=0.15, m=TR((0, -0.52, 1.10), (math.radians(-38), 0, 0)))   # neck
    sphere("mule", 0.2, m=TR((0, -0.98, 1.62), (math.radians(-55), 0, 0), scale=(0.72, 0.95, 1.55)))   # head
    sphere("mule_pale", 0.13, m=TR((0, -1.15, 1.40), scale=(0.85, 0.9, 1.0)))                  # muzzle
    for x in (-0.09, 0.09):                                                                   # long ears
        cyl("mule_dark", 0.055, 0.40, segs=8, r2=0.02, m=TR((x, -0.84, 1.80), (math.radians(12), math.radians(18 if x > 0 else -18), 0)))
    cyl("mule_dark", 0.02, 0.62, segs=8, r2=0.045, m=TR((0, 0.80, 0.52), (math.radians(10), 0, 0)))   # tail
    box("cloth_red", (-0.33, -0.30, 1.36), (0.33, 0.34, 1.42), bevel=0.02)                     # pack cloth
    for x in (-0.47, 0.47):                                                                   # panniers
        box("burlap", (x - 0.15, -0.30, 0.86), (x + 0.15, 0.34, 1.38), bevel=0.05)
    torus("rope", 0.34, 0.02, m=TR((0, 0.02, 1.10), (0, math.radians(90), 0), scale=(1.0, 1.0, 1.0)))


def laurel_wreath():
    """A laurel wreath standing up, open at the top, tied with a red ribbon: the town's good opinion."""
    R = 0.62
    n = 13
    for side in (-1, 1):
        for k in range(n):
            a = math.radians(-90 + side * (12 + k * (150.0 / (n - 1))))
            x = R * math.cos(a)
            z = R * math.sin(a) + 0.82
            tilt = a + math.radians(90) + side * math.radians(28)
            for off, sc in ((0.0, 1.0), (0.09, 0.8)):
                sphere("laurel", 0.16 * sc, m=TR((x + off * math.cos(a) * (1 if side > 0 else 1), 0.03 * (k % 2), z + off * math.sin(a)), (0, -tilt + math.radians(90), 0), scale=(0.42, 0.28, 1.25)), segs=12)
    box("ribbon", (-0.13, -0.07, 0.10), (0.13, 0.07, 0.30), bevel=0.04)
    for side in (-1, 1):
        box("ribbon", (-0.06, -0.04, -0.34), (0.06, 0.04, 0.02), bevel=0.02, m=TR((side * 0.12, 0, 0.14), (0, math.radians(side * 24), 0)))


def warning_sign():
    """An orange three-cornered sign with a black mark: something cannot go on."""
    h = 1.5
    w = 1.7
    prism("warn_ink", [(-w / 2, 0.0), (w / 2, 0.0), (0, h)], -0.06, 0.02, m=TR((0, 0, 0.12)), bevel=0.05)
    k = 0.80
    prism("warn", [(-w / 2 * k, 0.0), (w / 2 * k, 0.0), (0, h * k)], -0.10, -0.06, m=TR((0, 0, 0.12 + h * 0.068)), bevel=0.02)
    box("warn_ink", (-0.075, -0.15, 0.62), (0.075, -0.10, 1.12), bevel=0.02)
    sphere("warn_ink", 0.09, m=TR((0, -0.12, 0.44), scale=(1, 0.4, 1)))


def _move_new(before, m):
    """Bake a transform into every object made since `before` (a set of objects)."""
    bpy.context.view_layer.update()
    for o in [o for o in bpy.data.objects if o not in before and o.type == "MESH"]:
        o.data = o.data.copy()
        o.data.transform(m @ o.matrix_world)
        o.matrix_world = Matrix.Identity(4)


def lemon(m=None):
    """One lemon: a stretched sphere with a small nub at each end, and a leaf."""
    m = m or Matrix.Identity(4)
    sphere("lemon", 0.06, m=m @ TR((0, 0, 0.052), scale=(1.35, 1, 0.9)))
    sphere("lemon", 0.016, m=m @ TR((0.083, 0, 0.052)))
    sphere("leaf", 0.03, m=m @ TR((-0.07, 0.03, 0.09), (0, 0.3, 0.6), scale=(1.6, 0.6, 0.15)))


def wine_bottle(m=None):
    """An upright dark green wine bottle with a cork and a pale label."""
    m = m or Matrix.Identity(4)
    prof = [(0.0, 0.0), (0.05, 0.0), (0.052, 0.01), (0.052, 0.17), (0.045, 0.2), (0.022, 0.24),
            (0.018, 0.30), (0.0, 0.30)]
    lathe("bottle", prof, m=m)
    cyl("wine_label", 0.0535, 0.07, m=m @ TR((0, 0, 0.06)))
    cyl("cork", 0.017, 0.025, m=m @ TR((0, 0, 0.295)))


def food_trio():
    """The town's food: a fish in front, a lemon and a wine bottle behind it (live goods L1)."""
    before = set(bpy.data.objects)
    fish()
    _move_new(before, TR((0.0, -0.07, 0.0), (0, 0, 0.0), scale=0.82))
    lemon(TR((0.10, 0.12, 0.0), (0, 0, 0.5)))
    wine_bottle(TR((-0.10, 0.12, 0.0)))


def salted_fish():
    """Salted fish: a small staved keg heaped with white salt, two fish lying across its top."""
    prof = [(0.0, 0.0), (0.13, 0.0), (0.15, 0.08), (0.13, 0.17), (0.0, 0.17)]
    lathe("timber", prof)
    for z in (0.025, 0.145):
        torus("iron", 0.138, 0.007, m=TR((0, 0, z)))
    sphere("salt", 0.125, m=TR((0, 0, 0.165), scale=(1, 1, 0.3)))
    for k, (x, y, rz) in enumerate(((0.0, -0.04, 0.25), (0.02, 0.05, -0.2))):
        before = set(bpy.data.objects)
        fish()
        _move_new(before, TR((x, y, 0.18 + 0.03 * k), (0, 0, rz), scale=0.62))


def tuna():
    """Tuna: a big, plump fish, dark blue on top with yellow fins (live goods L1b)."""
    fish("tuna_back", "tuna_belly", "tuna_fin", plump=1.35)


def bread():
    """Bread: a round loaf with three cuts across its top, and a small roll beside it (live goods L1b)."""
    sphere("crust", 0.15, m=TR((-0.03, 0.0, 0.07), scale=(1.35, 1.0, 0.55)))
    for x in (-0.11, -0.03, 0.05):
        box("crumb", (x - 0.012, -0.11, 0.0), (x + 0.012, 0.11, 0.012), m=TR((0, 0, 0.145), (0, 0.0, 0.35)))
    sphere("crust", 0.07, m=TR((0.17, -0.09, 0.04), scale=(1.1, 1.0, 0.65)))


def cheese():
    """GOAT1: a round goat cheese with a wedge cut out of it (the wedge lies in front), on a green leaf."""
    rind = flat("i_rind", (0.93, 0.86, 0.66), rough=0.65)
    inside = flat("i_cheese", (0.99, 0.97, 0.90), rough=0.5)

    def part(a0, a1, r, h, m, key):
        bm = bmesh.new()
        n = 28
        prof = [(r * 0.95, 0.0), (r, h * 0.14), (r, h * 0.86), (r * 0.95, h)]
        ring = []
        for i in range(n + 1):
            a = math.radians(a0 + (a1 - a0) * i / n)
            ring.append([bm.verts.new(m @ Vector((q * math.cos(a), q * math.sin(a), z))) for q, z in prof])
        c0, c1 = bm.verts.new(m @ Vector((0, 0, 0))), bm.verts.new(m @ Vector((0, 0, h)))
        rf, inf = [], []
        for i in range(n):
            for k in range(3):
                rf.append(bm.faces.new((ring[i][k], ring[i + 1][k], ring[i + 1][k + 1], ring[i][k + 1])))
            rf.append(bm.faces.new((ring[i][3], ring[i + 1][3], c1)))
            rf.append(bm.faces.new((ring[i + 1][0], ring[i][0], c0)))
        inf.append(bm.faces.new([c0] + ring[0] + [c1]))
        inf.append(bm.faces.new(([c0] + ring[n] + [c1])[::-1]))
        for x in inf:
            x.material_index = 1
        me = bpy.data.meshes.new(key)
        bm.to_mesh(me)
        bm.free()
        me.materials.append(rind)
        me.materials.append(inside)
        bpy.context.scene.collection.objects.link(bpy.data.objects.new(key, me))
    part(-52, 252, 0.20, 0.13, TR((0, 0.02, 0.012)), "round")
    part(252, 308, 0.20, 0.13, TR((0.05, -0.17, 0.012), (0, 0, 14)), "wedge")
    vine = flat("i_vine", (0.40, 0.55, 0.20), rough=0.6)
    for (x, y, turn) in ((-0.16, -0.05, 60), (0.17, 0.10, -70), (-0.10, 0.17, 20)):
        sphere(vine, 0.13, m=TR((x, y, 0.004), (0, 0, turn), scale=(0.75, 1.2, 0.05)), segs=20)


def goat():
    """GOAT1: the game's goat (goat.bin, which tools/kit/goat/goat.py writes; GOAT_BIN says where), before a low dry-stone wall."""
    import numpy as np
    d = open(os.environ["GOAT_BIN"], "rb").read()
    nv, nf = np.frombuffer(d, "<u4", 2)
    at = 8
    v = np.frombuffer(d, "<f4", nv * 3, at).reshape(-1, 3)
    at += int(nv) * 24
    c = np.frombuffer(d, "<f4", nv * 4, at).reshape(-1, 4)
    at += int(nv) * 32
    f = np.frombuffer(d, "<u4", nf * 3, at).reshape(-1, 3)
    me = bpy.data.meshes.new("goat")
    me.from_pydata([(float(x), float(-z), float(y)) for x, y, z in v], [], [tuple(int(i) for i in t[::-1]) for t in f])
    mats = [flat("i_goat", (0.80, 0.56, 0.36), rough=0.8), flat("i_goat2", (0.97, 0.94, 0.86), rough=0.8), flat("i_goath", (0.38, 0.32, 0.27), rough=0.5), flat("i_goate", (0.05, 0.05, 0.05), rough=0.2)]
    for m in mats:
        me.materials.append(m)
    for p in me.polygons:
        q = c[list(p.vertices)].mean(0)
        p.material_index = 3 if q[3] > .5 else (2 if q[1] > .5 else (0 if q[0] > .5 else 1))
        p.use_smooth = True
    me.update()
    bpy.context.scene.collection.objects.link(bpy.data.objects.new("goat", me))
    rng = random.Random(5)
    for k in range(2):
        y = -0.85
        while y < 0.75:
            w = rng.uniform(0.22, 0.34)
            box(flat("i_drystone%d" % rng.randrange(3), rng.choice(((0.74, 0.68, 0.57), (0.66, 0.60, 0.50), (0.80, 0.74, 0.63))), rough=0.9), (-0.40, y, 0.15 * k), (-0.22, y + w - 0.012, 0.15 * k + 0.14), bevel=0.02)
            y += w


def pottery():
    """Pottery (O17): a jug with a handle, its shoulder dipped in cream glaze with a blue line, and a bowl beside it."""
    j = TR((-0.07, 0.03, 0))
    lathe("terracotta", [(0, 0), (0.075, 0), (0.085, 0.012), (0.125, 0.09), (0.142, 0.16)], segs=40, m=j)
    lathe("cloth_blue_flat", [(0.142, 0.16), (0.1435, 0.172), (0.142, 0.184)], segs=40, m=j)
    lathe("glaze", [(0.142, 0.184), (0.128, 0.23), (0.09, 0.275), (0.066, 0.31), (0.064, 0.345), (0.082, 0.385),
                    (0.074, 0.387), (0.054, 0.345), (0.05, 0.30)], segs=40, m=j)
    cyl("dark", 0.058, 0.002, segs=24, m=TR((-0.07, 0.03, 0.345)))
    torus("terracotta", 0.082, 0.017, m=TR((-0.17, 0.03, 0.275), (90, 0, 0), (0.95, 1.2, 1.0)), segs=28, tsegs=12)
    b = TR((0.15, -0.1, 0))
    lathe("terracotta", [(0, 0), (0.05, 0), (0.055, 0.014), (0.095, 0.055), (0.115, 0.1)], segs=36, m=b)
    lathe("glaze", [(0.115, 0.1), (0.112, 0.106), (0.105, 0.1), (0.085, 0.058), (0.045, 0.026), (0, 0.022)], segs=36, m=b)


def grape_bunch():
    """A bunch of dark grapes lying down, its stalk and two leaves at the top (v1.404: the map's round icon for vines)."""
    rng = random.Random(7)
    skins = [flat("i_grape%d" % k, c, rough=0.32) for k, c in enumerate(((0.38, 0.17, 0.44), (0.46, 0.22, 0.52), (0.30, 0.12, 0.36)))]
    rows = ((0.50, 4), (0.34, 5), (0.18, 5), (0.02, 4), (-0.14, 3), (-0.29, 2), (-0.42, 1))
    for y, n in rows:
        for layer, (z, less, r) in enumerate(((0.10, 0, 0.115), (0.24, 1, 0.115), (0.35, 3, 0.105))):
            k = n - less
            for i in range(max(k, 0)):
                x = (i - (k - 1) / 2.0) * 0.185 + rng.uniform(-0.02, 0.02)
                sphere(skins[rng.randrange(3)], r * rng.uniform(0.94, 1.06), m=TR((x, y + 0.05 * layer + rng.uniform(-0.02, 0.02), z)), segs=16)
    cyl("timber", 0.028, 0.34, m=TR((0.02, 0.60, 0.26), (-78, 0, -14)))
    vine = flat("i_vine", (0.40, 0.55, 0.20), rough=0.6)
    vine2 = flat("i_vine2", (0.50, 0.64, 0.27), rough=0.6)
    for (x, y, turn, mat) in ((-0.30, 0.66, 28, vine), (0.34, 0.70, -30, vine2)):       # a leaf: five blunt lobes round one point
        for a, l in ((-78, 0.15), (-40, 0.20), (0, 0.24), (40, 0.20), (78, 0.15)):
            r = math.radians(turn + a)
            sphere(mat, 0.13, m=TR((x - math.sin(r) * l * 0.8, y + math.cos(r) * l * 0.8, 0.34), (0, 0, turn + a), scale=(0.72, 1.25, 0.12)), segs=14)


def olive_twig():
    """An olive twig lying down: narrow grey-green leaves in pairs, four green olives and two ripe dark ones (v1.404: the map's round icon)."""
    top = flat("i_oleaf", (0.40, 0.50, 0.28), rough=0.5)
    pale = flat("i_oleaf2", (0.60, 0.67, 0.48), rough=0.5)
    green = flat("i_ogreen", (0.56, 0.62, 0.16), rough=0.28)
    dark = flat("i_odark", (0.22, 0.12, 0.22), rough=0.24)
    bend = lambda t: (t, 0.16 * t * t - 0.04)                                           # the twig's gentle curve
    for k in range(9):
        a, b = bend(-0.78 + k * 0.17), bend(-0.78 + (k + 1) * 0.17)
        cyl("timber", 0.026 - 0.0014 * k, 0.19, m=TR((a[0], a[1], 0.16), (0, 90, math.degrees(math.atan2(b[1] - a[1], b[0] - a[0])))))
    for k, t in enumerate((-0.56, -0.26, 0.04, 0.34, 0.60)):
        x, y = bend(t)
        for side in (-1, 1):
            turn = 38 * side + 6 * (k % 2)
            r = math.radians(turn)
            l = 0.25 - 0.014 * k
            sphere(top if (k + (side > 0)) % 3 else pale, 0.25, m=TR((x + math.cos(r) * l, y + math.sin(r) * l, 0.20 + 0.02 * (k % 2)), (10 * side, -6, turn), scale=(1.12 - 0.05 * k, 0.25, 0.09)), segs=18)
    x, y = bend(0.76)
    sphere(top, 0.22, m=TR((x + 0.16, y + 0.06, 0.20), (0, 0, 16), scale=(1.05, 0.26, 0.09)), segs=18)
    for x, y, z, turn, mat in ((-0.42, -0.30, 0.15, 70, green), (-0.20, -0.36, 0.16, 105, dark), (0.06, -0.27, 0.15, 80, green),
                               (0.22, 0.34, 0.16, 70, green), (0.00, 0.36, 0.16, 110, dark), (-0.36, 0.36, 0.15, 95, green)):
        sphere(mat, 0.115, m=TR((x, y, z), (0, 0, turn), scale=(1.32, 1.0, 1.0)), segs=20)
