"""Borgo UI icons, rendered in Blender from the game's own models.

Run (from the repo root; Blender is the `bpy` Python module):
    python3 tools/kit/props/icons.py                 # render every icon, plates, manifest, contact sheets
    python3 tools/kit/props/icons.py --only coin,fish_stall
    python3 tools/kit/props/icons.py --sheets        # only rebuild plates + contact sheets from the masters

What it writes:
    godot/ui/icons/master/<name>.png   transparent master (set A 256 x 256, set B 256 x 192)
    godot/ui/icons/<name>.png          the master on the plain plate (set A 96 x 96, set B 256 x 192)
    godot/data/icons.json              the list the game reads
    godot/screenshots/icons/*.jpg      contact sheets for judging them

Each icon is a small scene: existing kit models (.glb/.gltf under godot/kit) are imported, and
where the kit has no model one from icon_models.py is built. Notes: ICONS.md beside this file.
"""
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import bpy  # noqa: E402  (bpy first: it provides bmesh and mathutils)
import bmesh  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

import icon_models as IM  # noqa: E402
from icon_models import TR  # noqa: E402

ROOT = IM.ROOT
KIT = os.path.join(ROOT, "godot", "kit")
OUT = os.path.join(ROOT, "godot", "ui", "icons")
MASTER = os.path.join(OUT, "master")
SHEETS = os.path.join(ROOT, "godot", "screenshots", "icons")
MANIFEST = os.path.join(ROOT, "godot", "data", "icons.json")
TMP = os.environ.get("ICON_TMP", "/tmp/borgo_icons")

SIZE_A_MASTER = (256, 256)
SIZE_A = (96, 96)
SIZE_B = (256, 192)
SUPER = 2                 # render at 2x and scale down (cleaner edges)
FILL = 0.80               # the object fills this much of the frame
SAMPLES = 96

# Plate: one style for every icon (plain, muted, warm grey-ochre, rounded square).
PLATE_TOP = (214, 203, 178)
PLATE_BOTTOM = (190, 177, 148)
PLATE_EDGE = (128, 114, 88)
PLATE_RADIUS = 0.17       # of the short side


# ---------------------------------------------------------------- scene helpers

def imp(rel, keep=None, loc=(0, 0, 0), rotz=0.0, scale=1.0, drop=()):
    """Import a kit model. keep = name of the variant node to keep (Fill2, Level1, Beached, A ...).
    drop = names of mesh nodes to delete. The meshes are baked into world space. Returns the meshes."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(KIT, rel))
    new = [o for o in bpy.data.objects if o not in before]
    tops = [o for o in new if o.parent is None]
    kill = set()
    if keep:
        for t in tops:
            if t.type == "EMPTY" and t.name.split(".")[0] != keep:
                kill.add(t)
                kill.update(t.children_recursive)
    for o in new:
        if o.type == "MESH" and (o.name.split(".")[0] in drop or any(
                m and m.name.split(".")[0] == "WaterMask" for m in o.data.materials)):
            kill.add(o)
    alive = [o for o in new if o not in kill]
    for o in kill:
        bpy.data.objects.remove(o, do_unlink=True)
    bpy.context.view_layer.update()
    place = TR(loc, (0, 0, rotz), scale)
    out = []
    for o in alive:
        if o.type != "MESH":
            continue
        mw = place @ o.matrix_world
        o.data = o.data.copy()
        o.parent = None
        o.data.transform(mw)
        o.matrix_world = Matrix.Identity(4)
        out.append(o)
    for o in [o for o in alive if o.type != "MESH"]:
        bpy.data.objects.remove(o, do_unlink=True)
    return out


def bake_foreign():
    """Bake world transforms into every mesh that is not one of icon_models' own (for the dock builder)."""
    bpy.context.view_layer.update()
    for o in list(bpy.data.objects):
        if o.type == "MESH" and not o.get("icon_own"):
            mw = o.matrix_world.copy()
            o.data = o.data.copy()
            o.parent = None
            o.data.transform(mw)
            o.matrix_world = Matrix.Identity(4)
    for o in list(bpy.data.objects):
        if o.type == "EMPTY":
            bpy.data.objects.remove(o, do_unlink=True)


def cut_below(z, own=False):
    """Slice every imported mesh off below height z (hides piles and quay walls under the water)."""
    for o in bpy.data.objects:
        if o.type != "MESH" or (o.get("icon_own") and not own):
            continue
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, z),
                               plane_no=(0, 0, -1), clear_outer=True)
        bm.to_mesh(o.data)
        bm.free()


def cut_above(z):
    """Slice every imported mesh off above height z (plan T2: a tall mast makes the hull too small to read)."""
    for o in bpy.data.objects:
        if o.type != "MESH" or o.get("icon_own"):
            continue
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, z),
                               plane_no=(0, 0, 1), clear_outer=True)
        bm.to_mesh(o.data)
        bm.free()


def clip_box(lo, hi):
    """Keep only what lies inside the box (x and y limits), for trimming long kit pieces."""
    planes = [((lo[0], 0, 0), (-1, 0, 0)), ((hi[0], 0, 0), (1, 0, 0)), ((0, lo[1], 0), (0, -1, 0)), ((0, hi[1], 0), (0, 1, 0))]
    for o in bpy.data.objects:
        if o.type != "MESH" or o.get("icon_own"):
            continue
        bm = bmesh.new()
        bm.from_mesh(o.data)
        for co, no in planes:
            bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=co, plane_no=no,
                                   clear_outer=True)
        bm.to_mesh(o.data)
        bm.free()


def water_tile(x0, x1, y0, y1, top, depth=0.5):
    """A plain slab of sea under harbour pieces: part of the picture, so docks stand in water."""
    o = IM.box(IM.flat("i_sea", (0.12, 0.50, 0.58), rough=0.12), (x0, y0, top - depth), (x1, y1, top), bevel=0.12)
    o.name = "_sea"
    return o


def hook_ao():
    """Kit props carry baked shading in a vertex colour; multiply it into flat-colour materials."""
    for o in bpy.data.objects:
        if o.type != "MESH" or o.get("icon_own") or not o.data.color_attributes:
            continue
        an = o.data.color_attributes[0].name
        for m in o.data.materials:
            if m is None or m.get("icon_own") or m.get("ao_hooked") or not m.use_nodes:
                continue
            m["ao_hooked"] = True
            nt = m.node_tree
            b = nt.nodes.get("Principled BSDF")
            if b is None:
                continue
            inp = b.inputs["Base Color"]
            if inp.is_linked:
                continue        # textured, or the importer already wired the vertex colour
            at = nt.nodes.new("ShaderNodeAttribute")
            at.attribute_name = an
            mix = nt.nodes.new("ShaderNodeMix")
            mix.data_type = "RGBA"
            mix.blend_type = "MULTIPLY"
            mix.inputs[0].default_value = 1.0
            mix.inputs[6].default_value = inp.default_value
            nt.links.new(at.outputs["Color"], mix.inputs[7])
            nt.links.new(mix.outputs[2], inp)


def tint_slot(slot, rgb=None, rough=None, mult=None):
    """Repaint a flat-colour kit slot for the icon (the game recolours these slots too)."""
    for m in bpy.data.materials:
        if m.name.split(".")[0] != slot or not m.use_nodes:
            continue
        b = m.node_tree.nodes.get("Principled BSDF")
        inp = b.inputs["Base Color"]
        if rgb is not None and not inp.is_linked:
            inp.default_value = (*[IM._lin(c) for c in rgb], 1.0)
        if mult is not None and not inp.is_linked:
            c = inp.default_value
            inp.default_value = (c[0] * mult, c[1] * mult, c[2] * mult, 1.0)
        if rough is not None:
            b.inputs["Roughness"].default_value = rough


# ---------------------------------------------------------------- the icons

def b_coin():
    IM.coin_stack()


def b_families():
    IM.family()


def b_water():
    IM.bucket()


def b_food():
    IM.food_trio()


def b_fish():
    IM.fish()


def b_salted_fish():
    IM.salted_fish()


def b_tuna():
    IM.tuna()


def b_bread():
    IM.bread()


def b_fuel():
    IM.firewood_bundle()


def b_faith():
    IM.wayside_cross()


def b_stone():
    imp("props/resources/stone_stack.glb", keep="Fill2")
    tint_slot("Stone", (0.56, 0.57, 0.60))


def b_wood():
    imp("props/resources/log_pile.glb", keep="Fill1")
    tint_slot("Bark", mult=1.35)
    tint_slot("Wood", (0.93, 0.76, 0.50))


def b_well():
    imp("props/street/well.glb")
    tint_slot("Water", (0.16, 0.56, 0.78), rough=0.1)


def b_shrine():
    # the kit shrine is a wall niche: stand it on a short stone pillar as a roadside shrine
    imp("shrine.glb", loc=(0, 0.0, 1.02), scale=1.25)
    IM.box("rubble", (-0.36, -0.22, 0.0), (0.36, 0.14, 0.95))
    IM.box("cutstone", (-0.44, -0.30, 0.0), (0.44, 0.20, 0.14), bevel=0.015)
    IM.box("cutstone", (-0.42, -0.28, 0.86), (0.42, 0.18, 0.96), bevel=0.015)
    IM.box("rubble", (-0.39, 0.0, 0.9), (0.39, 0.14, 2.0))
    IM.prism("tiles", [(-0.52, 1.98), (0.52, 1.98), (0, 2.34)], -0.34, 0.2)


def b_fish_stall():
    imp("props/market/stall_fish.glb", keep="Fill2")
    imp("props/market/stall_canopy.glb")
    imp("props/harbour/fish_crate.glb", keep="Full", loc=(-0.55, -0.85, 0), rotz=12)
    imp("props/harbour/fish_crate.glb", keep="Full", loc=(0.2, -0.9, 0), rotz=-8)
    imp("props/harbour/fish_crate.glb", keep="Empty", loc=(0.15, -0.9, 0.17), rotz=20)
    tint_slot("Fish", (0.62, 0.72, 0.80), rough=0.3)


def b_wood_store():
    IM.lean_to()
    imp("props/goods/firewood_stack.glb", keep="Fill2", loc=(-0.62, 0.42, 0.05), rotz=90)
    imp("props/goods/firewood_stack.glb", keep="Fill1", loc=(0.95, 0.42, 0.05), rotz=90)
    imp("props/goods/firewood_stack.glb", keep="Fill0", loc=(0.6, -0.25, 0.05), rotz=90)


def b_chapel():
    IM.chapel()


def b_store_house():
    IM.store_house()
    imp("props/resources/barrel_group.glb", loc=(2.2, -3.2, 0))
    imp("props/resources/crate_stack.glb", loc=(-2.6, -3.0, 0), rotz=15)
    imp("props/resources/sack_pile.glb", loc=(0.9, -3.0, 0), rotz=-10)


def b_dock():
    import common as C
    import dock as D
    import dock_render as DR
    C._mat_cache.clear()
    D._TEX.clear()
    y = 0.0
    D.abutment()
    for L, v in ((2.4, "A"), (4.8, "B")):
        roots, meta = D.make_walkway(L)()
        DR.keep(roots, v)
        DR.place(roots, y)
        for pt in meta["variants_meta"][v]["piles"]:
            DR.shafts([pt], y)
        y -= L
    for k in range(3):
        roots, _ = D.rail_piece()
        DR.keep(roots, "Start" if k == 0 else "Run")
        DR.place(roots, -2.4 * k)
    roots, _ = D.lamp()
    DR.place(roots, -2.6)
    roots, meta = D.head()
    DR.keep(roots, "Plain")
    DR.place(roots, y)
    DR.shafts(meta["piles"], y)
    for o in list(bpy.data.objects):          # variants that were only hidden
        if o.hide_render:
            bpy.data.objects.remove(o, do_unlink=True)
    bake_foreign()
    cut_below(D.WATER - 0.45)
    bb = bounds()
    clip_box((-4.2, -99), (4.2, 1.6))
    water_tile(-4.4, 4.4, bb[0].y - 0.9, 0.15, D.WATER, 0.5)
    imp("props/boat/gozzo.glb", keep="Afloat", loc=(3.0, -8.0, D.WATER), rotz=8, scale=0.8)


def b_slipway():
    imp("props/shore/slipway.gltf")
    imp("props/shore/quay_wall_2400.gltf", keep="A", loc=(-3.05, 0, 0))
    imp("props/shore/quay_wall_2400.gltf", keep="B", loc=(4.4, 0, 0))
    imp("props/boat/gozzo.glb", keep="Beached", loc=(0.68, -1.6, 0.25), rotz=180, scale=0.62, drop=("Beached_rollers",))
    cut_below(-1.65)
    water_tile(-4.3, 5.7, -7.6, 0.0, -1.2, 0.5)


def b_dockhouse():
    imp("props/dockhouse/dockhouse.glb", keep="Level1")
    cut_below(-0.45)
    water_tile(-4.3, 4.3, -0.9, 8.6, 0.0, 0.5)


def b_home():
    IM.house_home()


def b_fishing():
    imp("props/boat/gozzo.glb", keep="Beached")
    imp("props/harbour/net_heap.glb", loc=(1.7, -1.6, 0), rotz=30, scale=1.25)
    imp("props/harbour/fish_crate.glb", keep="Full", loc=(1.75, 0.4, 0), rotz=80, scale=1.6)


def b_woodcutter():
    IM.chopping_block()


def b_quarry():
    imp("props/resources/stone_block.glb", loc=(0, 0, 0))
    imp("props/resources/stone_block.glb", loc=(0.95, -0.35, 0), rotz=70, scale=0.8)
    imp("props/resources/stone_block.glb", loc=(0.15, 0.05, 0.57), rotz=14, scale=0.72)
    tint_slot("Stone", (0.64, 0.64, 0.65))
    IM.pickaxe(TR((-0.80, -0.55, 0.0), (0, 0, -20)) @ TR((0, 0, 0), (-8, 24, 0), scale=1.45))


# ---- G9: the goods and buildings added after the first set (stalls, osteria, church, house jobs)

# plan T2: the top bar's new pictures
def b_porter():
    IM.porter()


def b_mule():
    IM.mule()


def b_cheese():
    IM.cheese()


def b_goat_pen():
    IM.goat()


def b_cheesemaker():
    imp("props/buildings/cheese_crate.glb", rotz=-8)
    before = set(bpy.data.objects)
    IM.cheese()
    IM._move_new(before, TR((0.02, -0.42, 0.0), (0, 0, 0.0), scale=0.62))


def b_approval():
    IM.laurel_wreath()


def b_stuck():
    IM.warning_sign()


def big_boat(name, state, beached=False, az=70, el=16):
    """T1: the new tartana or leudo, hull and rig as the game draws them (big_boats/rig/icon_boat.py says what to run first)."""
    sys.path.insert(0, os.path.join(HERE, "big_boats", "rig"))
    import icon_boat
    icon_boat.build(name, state, beached, az, el)


def b_tartana():
    big_boat("tartana", "sea", az=70, el=16)
    cut_below(-0.3, own=True)
    water_tile(-3.0, 3.0, -8.4, 5.8, 0.0, 0.36)


def b_leudo():
    big_boat("leudo", "berth", beached=True, az=62, el=12)   # hauled out with its sail furled: a bare mast and yard, so it is not the tartana's white triangle


def b_lime():
    imp("props/goods/lime_bin.glb", keep="Fill2")


def b_tiles():
    imp("props/goods/roof_tile_stack.glb", keep="Fill2")


# v1.404: the round map icons of vines, clay and olives (data/map_layers.json), blank until then
def b_grapes():
    IM.grape_bunch()


def b_clay():
    imp("props/goods/clay_heap.glb", keep="Fill2")


def leafy(objs):
    """VEG1: the slot "Plants" (leaves, fruit and pots of the potted plants) gets its colours in the game from plants_atlas.png times the baked shading;
    Blender finds no picture in the .glb, so it is hung on here (as plants.gdshader does it)."""
    img = bpy.data.images.load(os.path.join(KIT, "props/plants/plants_atlas.png"), check_existing=True)
    for o in objs:
        for i, m in enumerate(o.data.materials):
            if m is None or not m.name.startswith("Plants"):
                continue
            m = m.copy()
            m.name = "i_leafy"
            m["ao_hooked"] = True
            o.data.materials[i] = m
            nt = m.node_tree
            b = nt.nodes["Principled BSDF"]
            tx = nt.nodes.new("ShaderNodeTexImage")
            tx.image = img
            at = nt.nodes.new("ShaderNodeAttribute")
            at.attribute_name = o.data.color_attributes[0].name
            mix = nt.nodes.new("ShaderNodeMix")
            mix.data_type = "RGBA"
            mix.blend_type = "MULTIPLY"
            mix.inputs[0].default_value = 1.0
            nt.links.new(tx.outputs["Color"], mix.inputs[6])
            nt.links.new(at.outputs["Color"], mix.inputs[7])
            hsv = nt.nodes.new("ShaderNodeSeparateColor")     # the pots are grey in that picture and painted in the game: clay
            hsv.mode = "HSV"
            grey = nt.nodes.new("ShaderNodeMapRange")
            for k, v in ((1, 0.10), (2, 0.25), (3, 1.0), (4, 0.0)):
                grey.inputs[k].default_value = v
            clay = nt.nodes.new("ShaderNodeMix")
            clay.data_type = "RGBA"
            clay.blend_type = "MULTIPLY"
            clay.inputs[7].default_value = (0.95, 0.30, 0.13, 1.0)
            nt.links.new(tx.outputs["Color"], hsv.inputs[0])
            nt.links.new(hsv.outputs[1], grey.inputs[0])
            nt.links.new(grey.outputs[0], clay.inputs[0])
            nt.links.new(mix.outputs[2], clay.inputs[6])
            nt.links.new(clay.outputs[2], b.inputs["Base Color"])
            nt.links.new(tx.outputs["Alpha"], b.inputs["Alpha"])
            b.inputs["Roughness"].default_value = 0.95


def b_vegetables():                                     # VEG1 (30 Dec 2026): what the gardens give: a crate of vegetables, a pot of basil before it
    leafy(imp("props/goods/vegetable_crate.glb") + imp("props/plants/pot_herbs.glb", keep="Basil", loc=(0.36, -0.24, 0), scale=0.8))


def b_pottery():
    IM.pottery()


def b_furniture():                                      # O16 (28 Dec 2026): what the furniture maker makes
    for o in (imp("props/furniture/furniture.glb", keep="Table", loc=(0.21, 0.36, 0), rotz=-8)
              + imp("props/furniture/furniture.glb", keep="Chair", loc=(-0.13, -0.12, 0), rotz=38)):
        for v in o.data.vertices:                       # (its legs a little thicker than they are, or they are lost at 28 pixels)
            v.co += v.normal * 0.008


def b_olives():
    IM.olive_twig()


def _stall():
    imp("props/market/stall_canopy.glb")


def dye(objs, slot, rgb):
    """Give these meshes their own copy of a flat-colour slot in another colour (dyed cloth)."""
    for o in objs:
        for k, m in enumerate(o.data.materials):
            if m and m.name.split(".")[0] == slot:
                m = m.copy()
                m.name = "Dyed_" + slot
                o.data.materials[k] = m
                col = (*[IM._lin(c) for c in rgb], 1.0)
                inp = m.node_tree.nodes["Principled BSDF"].inputs["Base Color"]
                if inp.is_linked and inp.links[0].from_node.type == "MIX":
                    inp.links[0].from_node.inputs[7].default_value = col     # importer: baked shading x colour
                else:
                    inp.default_value = col


INDIGO = (0.20, 0.33, 0.58)
MADDER = (0.70, 0.27, 0.20)


def b_shellfish_stall():
    _stall()
    imp("props/buildings/display_shellfish.glb", loc=(-0.55, 0, 0.84))
    imp("props/buildings/display_shellfish.glb", loc=(0.55, 0, 0.84), rotz=180)
    imp("props/harbour/lobster_pot.glb", loc=(-0.75, -1.0, 0), rotz=20, scale=1.5)
    imp("props/harbour/lobster_pot.glb", loc=(0.15, -1.15, 0), rotz=-50, scale=1.5)


def b_anchovy_stall():                                  # F4
    _stall()
    imp("props/buildings/display_anchovies.glb", loc=(-0.55, 0, 0.84))
    imp("props/buildings/display_anchovies.glb", loc=(0.55, 0, 0.84), rotz=180)
    imp("props/buildings/lampara.glb", loc=(-0.95, -0.95, 0), rotz=30, scale=1.2)


def b_anchovy():                                        # F4
    imp("props/buildings/lampara.glb", loc=(-0.25, 0.1, 0), rotz=-30)
    imp("props/buildings/display_anchovies.glb", loc=(0.25, -0.6, 0), rotz=-12, scale=1.6)


def b_lemon_stall():
    _stall()
    imp("props/market/display_fruit.glb", keep="Fill2", loc=(-0.52, 0, 0.84))
    imp("props/market/display_fruit.glb", keep="Fill2", loc=(0.52, 0, 0.84))
    for x, y, r in ((-0.85, -0.95, 10), (-0.2, -1.1, 70), (0.5, -0.95, -30)):
        imp("props/resources/lemon_basket.glb", loc=(x, y, 0), rotz=r, scale=1.5)


def b_clothing_stall():
    _stall()
    imp("props/goods/linen_bolts.glb", keep="Fill2", loc=(-0.6, 0, 0.84), rotz=90)
    dye(imp("props/goods/linen_bolts.glb", keep="Fill1", loc=(0.45, 0, 0.84), rotz=90), "Linen", INDIGO)
    dye(imp("props/goods/linen_bolts.glb", keep="Fill1", loc=(0.75, -1.1, 0), rotz=60, scale=1.5), "Linen", MADDER)
    imp("props/goods/linen_bolts.glb", keep="Fill2", loc=(-0.45, -1.2, 0), rotz=100, scale=1.5)


def b_osteria():
    imp("props/buildings/osteria.glb")


def b_olive_press():                                    # O2 (28 Dec 2026): the press is a house: its picture is what stands beside it
    imp("props/press/press_mill.glb", rotz=20)
    imp("props/goods/oil_jar.glb", keep="Closed", loc=(-1.02, -0.95, 0), scale=0.9)


def b_church_big():                                     # K6: the big church had the rustic church's picture
    imp("props/buildings/church.glb")
    cut_below(0.0)


def b_trade_post():                                     # K5
    imp("props/buildings/trade_post.glb")


def b_outpost_camp():                                   # K5
    imp("props/buildings/outpost_camp.glb")
    cut_below(0.0)


def b_church():
    imp("props/buildings/church_rustic.glb")
    cut_below(0.0)


def b_shellfish():
    imp("props/harbour/lobster_pot.glb", loc=(0, 0, 0), rotz=20)
    imp("props/buildings/display_shellfish.glb", loc=(0.25, -0.75, 0), rotz=-12)


def b_lemon_grower():
    imp("props/resources/lemon_basket.glb")
    imp("props/resources/lemon_basket.glb", loc=(0.5, -0.12, 0), rotz=140, scale=0.8)


def b_winemaker():
    imp("props/resources/wine_cask.glb")
    imp("props/goods/grape_basket.glb", loc=(0.2, -1.0, 0), rotz=30, scale=1.3)


def b_fibre_gatherer():
    IM.sheaf()


def b_clothing_workshop():
    imp("props/goods/linen_bolts.glb", keep="Fill2")
    dye(imp("props/goods/linen_bolts.glb", keep="Fill1", loc=(0.78, -0.25, 0), rotz=75), "Linen", INDIGO)
    dye(imp("props/goods/linen_bolts.glb", keep="Fill0", loc=(0.2, -0.85, 0), rotz=20), "Linen", MADDER)


# name: (set, builder, camera azimuth (deg, + = seen from the right), camera elevation,
#        what it shows, what it was rendered from, extra options)
ICONS = {
    "coin": ("A", b_coin, 25, 30, "Two short stacks of gold coins, one coin leaning on them",
             "new model: icon_models.coin_stack()", {}),
    "families": ("A", b_families, 12, 14, "A man in a cap, a woman in a headscarf and a child",
                 "new model: icon_models.family()", {}),
    "water": ("A", b_water, 20, 38, "A wooden bucket full of water with a rope handle",
              "new model: icon_models.bucket()", {}),
    "food": ("A", b_food, 0, 40, "Food: a fish in front of a lemon and a wine bottle",
             "new model: icon_models.food_trio()", {}),
    "fish": ("A", b_fish, 0, 62, "One large fish, head to the left (fish only)", "new model: icon_models.fish()",
             {"roll": -30}),
    "salted_fish": ("A", b_salted_fish, 20, 40, "A small keg heaped with salt, two fish lying across it",
                    "new model: icon_models.salted_fish()", {}),
    "tuna": ("A", b_tuna, 0, 62, "A big plump tuna, dark blue with yellow fins", "new model: icon_models.tuna()",
             {"roll": -30}),
    "bread": ("A", b_bread, 20, 38, "A round loaf with three cuts, and a small roll", "new model: icon_models.bread()", {}),
    "cheese": ("A", b_cheese, 20, 34, "GOAT1: a round goat cheese with a wedge cut out, on a leaf", "new model: icon_models.cheese()", {}),
    "goat_pen": ("B", b_goat_pen, 62, 12, "GOAT1: a horned goat from the side behind a low dry-stone wall", "the game's own goat (tools/kit/goat/goat.py) and icon_models.goat()", {}),
    "cheesemaker": ("B", b_cheesemaker, -28, 34, "GOAT1: a wooden tray of small round cheeses, a cut cheese in front", "godot/kit/props/buildings/cheese_crate.glb + icon_models.cheese()", {}),
    "fuel": ("A", b_fuel, 25, 24, "A small upright bundle of split firewood tied with two cords",
             "new model: icon_models.firewood_bundle()", {}),
    "faith": ("A", b_faith, 28, 14, "A stone roadside cross on a stepped plinth",
              "new model: icon_models.wayside_cross()", {}),
    "stone": ("A", b_stone, -35, 30, "A stepped stack of cut stone blocks, seen from the left",
              "godot/kit/props/resources/stone_stack.glb (Fill2)", {}),
    "wood": ("A", b_wood, 52, 20, "A pile of long logs lying flat, seen end-on from the right",
             "godot/kit/props/resources/log_pile.glb (Fill1)", {}),
    "well": ("B", b_well, 30, 22, "A stone well with a windlass (stand-in until the final wells are modelled)",
             "godot/kit/props/street/well.glb", {}),
    "shrine": ("B", b_shrine, 28, 14, "A roadside shrine: the kit's wall niche on a stone pillar with a tiled cap",
               "godot/kit/shrine.glb + pillar built in icons.py", {}),
    "fish_stall": ("B", b_fish_stall, 30, 24, "A market stall with a canopy, fish on the slab and fish crates in front",
                   "godot/kit/props/market/stall_fish.glb (Fill2), stall_canopy.glb, harbour/fish_crate.glb", {}),
    "wood_store": ("B", b_wood_store, 32, 22, "A lean-to shed with stacked firewood",
                   "new model: icon_models.lean_to() + godot/kit/props/goods/firewood_stack.glb", {}),
    "chapel": ("B", b_chapel, 32, 18, "A small white chapel with a bell-cote and cross over the door",
               "new model: icon_models.chapel()", {}),
    "store_house": ("B", b_store_house, 30, 20, "A two-storey stone store (magazzino) with a wide arched door and a hoist",
                    "new model: icon_models.store_house() + kit barrels, crates, sacks", {}),
    "dock": ("B", b_dock, 48, 30, "A wooden dock running out over the water, with a moored gozzo",
             "harbour kit dock pieces (tools/kit/props/dock.py: abutment, walkways, rails, lamp, head) + boat/gozzo.glb", {}),
    "slipway": ("B", b_slipway, -38, 34, "A stone slipway down into the water with a boat hauled up on it",
                "godot/kit/props/shore/slipway.gltf, quay_wall_2400.gltf, boat/gozzo.glb (Beached)", {"flip": True}),
    "dockhouse": ("B", b_dockhouse, 205, 24, "Dockhouse level 1: a pier head with a small store and a hand hoist",
                  "godot/kit/props/dockhouse/dockhouse.glb (Level1)", {}),
    "home": ("B", b_home, 30, 16, "A plain two-storey house front, pink plaster and green shutters",
             "new model: icon_models.house_home()", {}),
    "fishing": ("B", b_fishing, 50, 24, "A gozzo fishing boat pulled up, with a heap of net and a crate of fish",
                "godot/kit/props/boat/gozzo.glb (Beached), harbour/net_heap.glb, harbour/fish_crate.glb", {}),
    "woodcutter": ("B", b_woodcutter, 20, 24, "An axe stuck in a chopping block, split logs around it",
                   "new model: icon_models.chopping_block()", {}),
    "quarry": ("B", b_quarry, 28, 22, "A pick leaning on cut stone blocks",
               "godot/kit/props/resources/stone_block.glb + new model: icon_models.pickaxe()", {}),
    # plan T2 (v1.202): the pictures the new top bar needs
    "porters": ("A", b_porter, 62, 14, "A man walking bent under a big sack, with a staff",
                "new model: icon_models.porter()", {}),
    "mules": ("A", b_mule, 68, 14, "A pack mule from the side: long ears, two panniers",
              "new model: icon_models.mule()", {}),
    "approval": ("A", b_approval, 0, 8, "A green laurel wreath, open at the top, tied with a red ribbon",
                 "new model: icon_models.laurel_wreath()", {}),
    "stuck": ("A", b_stuck, 0, 8, "An orange three-cornered warning sign with a black mark",
              "new model: icon_models.warning_sign()", {}),
    "tartana": ("A", b_tartana, 70, 16, "A tartana under sail, seen from the side: one mast",
                "the new tartana (godot/kit/props/bigboats, tools/kit/props/big_boats/rig/icon_boat.py), sail set", {}),
    "leudo": ("A", b_leudo, 62, 12, "A leudo hauled out on rollers, sail furled: a big hull with the foot of its mast and yard",
              "the new leudo (godot/kit/props/bigboats, tools/kit/props/big_boats/rig/icon_boat.py), hauled out", {"flip": True}),
    "lime": ("A", b_lime, 38, 20, "A wooden bin heaped with white lime",
             "godot/kit/props/goods/lime_bin.glb (Fill2)", {}),
    "tiles": ("A", b_tiles, 40, 26, "A stack of curved clay roof tiles",
              "godot/kit/props/goods/roof_tile_stack.glb (Fill2)", {}),
    # v1.404: round icons on the map
    "grapes": ("A", b_grapes, 0, 62, "A bunch of dark grapes with two vine leaves", "new model: icon_models.grape_bunch()", {"roll": -12}),
    "clay": ("A", b_clay, 30, 34, "A heap of brown clay with loose clods on it",
             "godot/kit/props/goods/clay_heap.glb (Fill2)", {}),
    "vegetables": ("A", b_vegetables, 24, 30, "A crate of cabbages, tomatoes and onions, a pot of basil in front",
                   "godot/kit/props/goods/vegetable_crate.glb, plants/pot_herbs.glb (Basil)", {}),
    "pottery": ("A", b_pottery, 18, 24, "A jug with a handle, half glazed in cream, and a small bowl", "new model: icon_models.pottery()", {}),
    "furniture": ("A", b_furniture, 12, 24, "A rush-seated ladder-back chair and a small table with a drawer", "godot/kit/props/furniture/furniture.glb", {}),
    "olives": ("A", b_olives, 0, 66, "An olive twig: narrow leaves, green olives and two ripe dark ones", "new model: icon_models.olive_twig()",
               {"roll": -24}),
    # G9 additions
    "anchovy_stall": ("B", b_anchovy_stall, -35, 24, "A market stall seen from the left: trays of silver anchovies on salt and heaped on the table, a lampara in front",
                      "godot/kit/props/market/stall_canopy.glb, buildings/display_anchovies.glb, buildings/lampara.glb", {}),
    "shellfish_stall": ("B", b_shellfish_stall, -35, 24, "A market stall seen from the left: trays of mussels and scallops on the table, two lobster pots in front",
                        "godot/kit/props/market/stall_canopy.glb, buildings/display_shellfish.glb, harbour/lobster_pot.glb", {}),
    "lemon_stall": ("B", b_lemon_stall, 4, 20, "A market stall seen from the front: baskets of fruit on the table, three baskets of lemons in front",
                    "godot/kit/props/market/stall_canopy.glb, display_fruit.glb (Fill2), resources/lemon_basket.glb", {}),
    "clothing_stall": ("B", b_clothing_stall, 58, 28, "A market stall seen from its right end: white and blue bolts of cloth on the table, white and red bolts stacked in front",
                       "godot/kit/props/market/stall_canopy.glb, goods/linen_bolts.glb (some dyed for the picture)", {}),
    "trade_post": ("B", b_trade_post, -32, 20, "The trade post: a stone customs shed with a wide plank door, a hoist over the loft door, a tiled lean-to and a red pennant",
                   "godot/kit/props/buildings/trade_post.glb", {}),
    "outpost_camp": ("B", b_outpost_camp, -28, 24, "An outpost camp: a plank-roofed lean-to on poles on a dry-stone platform, with a cooking fire",
                     "godot/kit/props/buildings/outpost_camp.glb", {}),
    "olive_press": ("B", b_olive_press, -10, 24, "The olive press: a stone mill with two wheels on edge, and an oil jar", "godot/kit/props/press/press_mill.glb + goods/oil_jar.glb", {}),
    "osteria": ("B", b_osteria, -32, 18, "The osteria seen from the left: ochre house with an open arched door, a sign, and a vine pergola with a table",
                "godot/kit/props/buildings/osteria.glb", {}),
    "church": ("B", b_church, -40, 18, "The rustic stone church seen from the left: gable front with a wheel window, long nave with buttresses",
               "godot/kit/props/buildings/church_rustic.glb", {}),
    "church_big": ("B", b_church_big, -40, 18, "The big church seen from the left: dressed stone front, bell tower, long nave",
                   "godot/kit/props/buildings/church.glb", {}),
    "anchovy": ("B", b_anchovy, -25, 28, "A boat's lampara on its pole beside a tray of anchovies",
                "godot/kit/props/buildings/lampara.glb, buildings/display_anchovies.glb", {}),
    "shellfish": ("B", b_shellfish, -25, 28, "A domed wicker lobster pot with a tray of mussels and scallops in front",
                  "godot/kit/props/harbour/lobster_pot.glb, buildings/display_shellfish.glb", {}),
    "lemon_grower": ("B", b_lemon_grower, 20, 30, "Two wicker baskets heaped with lemons",
                     "godot/kit/props/resources/lemon_basket.glb", {}),
    "winemaker": ("B", b_winemaker, -40, 20, "A large wine cask lying on its cradle, a basket of grapes in front",
                  "godot/kit/props/resources/wine_cask.glb, goods/grape_basket.glb", {}),
    "fibre_gatherer": ("B", b_fibre_gatherer, 15, 20, "A tied sheaf of pale stalks standing on end, a second one lying beside it (placeholder good)",
                       "new model: icon_models.sheaf()", {}),
    "clothing_workshop": ("B", b_clothing_workshop, -30, 30, "Three stacks of rolled bolts of cloth: white, indigo blue and madder red",
                          "godot/kit/props/goods/linen_bolts.glb (Fill2, Fill1, Fill0; two dyed for the picture)", {}),
}


# ---------------------------------------------------------------- render rig

def bounds():
    lo = Vector((1e9,) * 3)
    hi = Vector((-1e9,) * 3)
    for o in bpy.data.objects:
        if o.type != "MESH" or o.name.startswith("_catch"):
            continue
        mw = o.matrix_world
        for v in o.data.vertices:
            p = mw @ v.co
            lo = Vector((min(lo.x, p.x), min(lo.y, p.y), min(lo.z, p.z)))
            hi = Vector((max(hi.x, p.x), max(hi.y, p.y), max(hi.z, p.z)))
    return lo, hi


def setup(res):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = SAMPLES
    sc.cycles.use_denoising = True
    sc.cycles.max_bounces = 4
    sc.render.film_transparent = True
    sc.render.resolution_x, sc.render.resolution_y = res[0] * SUPER, res[1] * SUPER
    sc.render.resolution_percentage = 100
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"
    w = bpy.data.worlds.new("w")
    w.use_nodes = True
    bg = w.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.82, 0.88, 1.0, 1)
    bg.inputs["Strength"].default_value = 0.75
    sc.world = w


def camera_and_light(res, az, el, roll=0.0, flip=False):
    sc = bpy.context.scene
    lo, hi = bounds()
    a, e = math.radians(az), math.radians(el)
    back = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))   # from target to camera
    cd = bpy.data.cameras.new("cam")
    cd.type = "ORTHO"
    co = bpy.data.objects.new("cam", cd)
    sc.collection.objects.link(co)
    q = back.to_track_quat("Z", "Y")
    co.rotation_euler = (q.to_matrix().to_4x4() @ Matrix.Rotation(math.radians(roll), 4, "Z")).to_euler()
    bpy.context.view_layer.update()
    rm = co.rotation_euler.to_matrix()
    right, up = rm @ Vector((1, 0, 0)), rm @ Vector((0, 1, 0))
    us, vs = [], []
    for o in bpy.data.objects:
        if o.type != "MESH":
            continue
        mw = o.matrix_world
        for v in o.data.vertices:
            p = mw @ v.co
            us.append(p.dot(right))
            vs.append(p.dot(up))
    du, dv = max(us) - min(us), max(vs) - min(vs)
    aspect = res[0] / res[1]
    cd.ortho_scale = max(du, dv * aspect) / FILL
    cu, cv = (max(us) + min(us)) / 2, (max(vs) + min(vs)) / 2
    co.location = right * cu + up * cv + back * 200
    cd.clip_start, cd.clip_end = 1, 500
    sc.camera = co
    size = max((hi - lo).length, 0.01)
    # ground that only catches the shadow
    me = bpy.data.meshes.new("_catch")
    s = size * 30
    me.from_pydata([(-s, -s, lo.z), (s, -s, lo.z), (s, s, lo.z), (-s, s, lo.z)], [], [(0, 1, 2, 3)])
    g = bpy.data.objects.new("_catch", me)
    g.is_shadow_catcher = True
    sc.collection.objects.link(g)
    # soft key from the upper left of the picture, a little towards the viewer
    left = -right if not flip else right
    tol = (left * 0.75 + Vector((0, 0, 1)) * 1.25 + Vector((back.x, back.y, 0)) * 0.55).normalized()
    sd = bpy.data.lights.new("key", "SUN")
    sd.energy = 3.6
    sd.angle = math.radians(14)
    sd.color = (1.0, 0.95, 0.86)
    so = bpy.data.objects.new("key", sd)
    so.rotation_euler = tol.to_track_quat("Z", "Y").to_euler()
    sc.collection.objects.link(so)


def render_icon(name):
    set_, build, az, el, _shows, _src, opt = ICONS[name]
    res = SIZE_A_MASTER if set_ == "A" else SIZE_B
    bpy.ops.wm.read_factory_settings(use_empty=True)
    setup(res)
    build()
    hook_ao()
    camera_and_light(res, az, el, opt.get("roll", 0.0), opt.get("flip", False))
    os.makedirs(TMP, exist_ok=True)
    raw = os.path.join(TMP, name + ".png")
    bpy.context.scene.render.filepath = raw
    bpy.ops.render.render(write_still=True)
    from PIL import Image
    im = Image.open(raw).convert("RGBA")
    if opt.get("flip"):
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
    im = im.resize(res, Image.LANCZOS)
    os.makedirs(MASTER, exist_ok=True)
    im.save(os.path.join(MASTER, name + ".png"), optimize=True)
    print("rendered", name)


# ---------------------------------------------------------------- plates, manifest, sheets

def plate(size):
    from PIL import Image, ImageDraw
    k = 4
    W, H = size[0] * k, size[1] * k
    grad = Image.new("RGB", (1, H))
    for y in range(H):
        t = y / (H - 1)
        grad.putpixel((0, y), tuple(round(a + (b - a) * t) for a, b in zip(PLATE_TOP, PLATE_BOTTOM)))
    grad = grad.resize((W, H))
    r = round(min(W, H) * PLATE_RADIUS)
    bw = max(k, round(min(size) / 64 * k))
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, W - 1, H - 1), r, fill=255)
    inner = Image.new("L", (W, H), 0)
    ImageDraw.Draw(inner).rounded_rectangle((bw, bw, W - 1 - bw, H - 1 - bw), r - bw, fill=255)
    out = Image.new("RGB", (W, H), PLATE_EDGE)
    out.paste(grad, (0, 0), inner)
    out = out.convert("RGBA")
    out.putalpha(mask)
    return out.resize(size, Image.LANCZOS), inner.resize(size, Image.LANCZOS)


def make_plated(names):
    from PIL import Image
    for name in names:
        set_ = ICONS[name][0]
        size = SIZE_A if set_ == "A" else SIZE_B
        m = Image.open(os.path.join(MASTER, name + ".png")).convert("RGBA")
        if m.size != size:
            m = m.resize(size, Image.LANCZOS)
        pl, inner = plate(size)
        # keep the picture (and its shadow) inside the plate's border
        a = m.getchannel("A")
        from PIL import ImageChops
        m.putalpha(ImageChops.multiply(a, inner))
        out = Image.alpha_composite(pl, m)
        p = os.path.join(OUT, name + ".png")
        if set_ == "B":
            out = _palettise(out)
        out.save(p, optimize=True)


def _palettise(im):
    """256-colour PNG that keeps the soft rounded corners: about a third of the file size, and with
    dithering no visible loss at this scale. 240 colours for the picture; 16 more are the plate's edge
    colour at 16 strengths of see-through, used only for the corner pixels."""
    import numpy as np
    from PIL import Image
    a = np.asarray(im.getchannel("A"))
    flat = Image.new("RGBA", im.size, (*PLATE_EDGE, 255))
    flat.alpha_composite(im)
    q = flat.convert("RGB").quantize(colors=240, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.FLOYDSTEINBERG)
    pal = q.getpalette()[:240 * 3]
    pal += [0] * (240 * 3 - len(pal))
    idx = np.asarray(q).copy()
    soft = a < 248
    idx[soft] = 240 + np.round(a[soft] / 17.0).astype(np.uint8)
    out = Image.fromarray(idx, "P")
    out.putpalette(pal + list(PLATE_EDGE) * 16)
    out.info["transparency"] = bytes([255] * 240 + [k * 17 for k in range(16)])
    return out


def write_manifest():
    data = {
        "_about": ("The game's UI icons. Every picture is rendered in Blender from the game's own 3D models by "
                   "tools/kit/props/icons.py (notes in tools/kit/props/ICONS.md). 'top_bar' icons are 96 x 96 pixels "
                   "and are drawn small (about 28 pixels) beside the numbers at the top of the screen. 'build_cards' "
                   "are 256 x 192 pictures of things the player places, and of the jobs a house can have. 'file' is "
                   "the picture on its plain plate, ready to show; 'master' is the same picture with a see-through "
                   "background, in case the plate changes (the master folder has a .gdignore file, so Godot does "
                   "not load it or put it in the game; it is source art only). 'shows' says what is in the picture and 'from' says which "
                   "model it was rendered from."),
        "plate": {"style": "rounded square, plain warm grey-ochre, thin darker edge",
                  "top": PLATE_TOP, "bottom": PLATE_BOTTOM, "edge": PLATE_EDGE},
        "top_bar": {}, "build_cards": {},
    }
    for name, (set_, _b, _az, _el, shows, src, _o) in ICONS.items():
        size = SIZE_A if set_ == "A" else SIZE_B
        data["top_bar" if set_ == "A" else "build_cards"][name] = {
            "file": f"res://ui/icons/{name}.png", "master": f"godot/ui/icons/master/{name}.png",
            "size": list(size), "shows": shows, "from": src}
    if os.path.exists(MANIFEST):                        # pictures made by other scripts (tools/icons/) stay in the list
        with open(MANIFEST) as f:
            for group, old in json.load(f).items():
                if group in ("top_bar", "build_cards"):
                    for name, entry in old.items():
                        data[group].setdefault(name, entry)
    with open(MANIFEST, "w") as f:
        json.dump(data, f, indent=2)
        f.write("\n")


def _font(sz):
    from PIL import ImageFont
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", "/usr/share/fonts/dejavu/DejaVuSans.ttf"):
        if os.path.exists(p):
            return ImageFont.truetype(p, sz)
    return ImageFont.load_default()


def _save_jpg(im, path, limit=300_000):
    q = 90
    while True:
        im.save(path, quality=q, optimize=True)
        if os.path.getsize(path) < limit or q <= 40:
            break
        q -= 6


def contact_sheets():
    from PIL import Image, ImageDraw
    os.makedirs(SHEETS, exist_ok=True)
    bgc = (58, 52, 46)
    A = [n for n in ICONS if ICONS[n][0] == "A"]
    B = [n for n in ICONS if ICONS[n][0] == "B"]
    f, fs = _font(15), _font(13)
    load = lambda n: Image.open(os.path.join(OUT, n + ".png")).convert("RGBA")  # noqa: E731

    # sheet 1: everything at full size with names
    pad, lab = 16, 22
    wA = pad + len(A) * (96 + pad)
    cols = 5
    wB = pad + cols * (256 + pad)
    W = max(wA, wB)
    rowsB = math.ceil(len(B) / cols)
    H = 34 + 96 + lab + 30 + rowsB * (192 + lab + pad) + pad
    sh = Image.new("RGB", (W, H), bgc)
    d = ImageDraw.Draw(sh)
    d.text((pad, 8), "Set A: top bar icons (96 px, shown full size)", fill=(235, 225, 200), font=f)
    for i, n in enumerate(A):
        x = pad + i * (96 + pad) + (W - wA) // 2
        sh.paste(load(n), (x, 34), load(n))
        d.text((x + 48, 34 + 96 + 3), n, fill=(235, 225, 200), font=fs, anchor="ma")
    y0 = 34 + 96 + lab + 6
    d.text((pad, y0), "Set B: build cards and house-job badges (256 x 192, shown full size)", fill=(235, 225, 200), font=f)
    y0 += 24
    for i, n in enumerate(B):
        x = pad + (i % cols) * (256 + pad)
        y = y0 + (i // cols) * (192 + lab + pad)
        sh.paste(load(n), (x, y), load(n))
        d.text((x + 128, y + 192 + 3), n, fill=(235, 225, 200), font=fs, anchor="ma")
    _save_jpg(sh, os.path.join(SHEETS, "icons-all.jpg"))

    # sheet 2: set A at the size the game draws it (28 px), and the same pixels enlarged 3x
    small = {n: load(n).resize((28, 28), Image.LANCZOS) for n in A}
    cw = 100
    W2 = pad * 2 + len(A) * cw
    H2 = 40 + 28 + 26 + 84 + 26 + 30 + 28 + 30 + 28 + pad
    s2 = Image.new("RGB", (W2, H2), bgc)
    d = ImageDraw.Draw(s2)
    d.text((pad, 8), "Set A at 28 px (the size in the game's top bar), then the same pixels enlarged 3 times",
           fill=(235, 225, 200), font=f)
    for i, n in enumerate(A):
        x = pad + i * cw
        s2.paste(small[n], (x + (cw - 28) // 2, 40), small[n])
        big = small[n].resize((84, 84), Image.NEAREST)
        s2.paste(big, (x + (cw - 84) // 2, 40 + 28 + 20), big)
        d.text((x + cw // 2, 40 + 28 + 20 + 84 + 4), n, fill=(235, 225, 200), font=fs, anchor="ma")
    # and as they sit in a bar: packed tight on a dark strip and on a light strip, with numbers
    yb = 40 + 28 + 20 + 84 + 30
    for k, (strip, ink) in enumerate((((38, 34, 30), (240, 232, 210)), ((226, 216, 190), (50, 44, 36)))):
        yy = yb + k * 38
        d.rectangle((pad, yy - 4, W2 - pad, yy + 32), fill=strip)
        for i, n in enumerate(A):
            x = pad + 8 + i * 96
            s2.paste(small[n], (x, yy), small[n])
            d.text((x + 34, yy + 6), str((i * 37 + 12) % 250), fill=ink, font=f)
    _save_jpg(s2, os.path.join(SHEETS, "icons-topbar-28px.jpg"))


def main(argv):
    only = None
    if "--only" in argv:
        only = argv[argv.index("--only") + 1].split(",")
    names = only or list(ICONS)
    if "--sheets" not in argv:
        for n in names:
            render_icon(n)
    have = [n for n in ICONS if os.path.exists(os.path.join(MASTER, n + ".png"))]
    make_plated(have)
    write_manifest()
    if len(have) == len(ICONS) and "--no-sheets" not in argv:
        contact_sheets()


if __name__ == "__main__":
    main(sys.argv[1:])
