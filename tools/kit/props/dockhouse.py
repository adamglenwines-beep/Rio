"""Borgo dockhouse: the warehouse at the end of a dock or pier, levels 1 to 5 (10 Dec 2026).

Built with the "gozzo treatment": modelled piece by piece, with image textures from Adam's CC0
library (assets/textures/) embedded in the .glb, baked contact shading in COLOR_0, and checked
by renders over several rounds.

One file, four child nodes, one per level (the game shows one):
  Level1  landing store: timber pier head, rubble-stone store with a slate lean-to roof, a hand
          hoist (gallows beam, block and tackle). Everything a person could carry to site.
  Level2  dockhouse: larger timber pier head, stone store with an arched loading door and a
          terracotta roof, one timber jib crane with a hand winch.
  Level3  stone quay head, two-storey warehouse (stone below, plaster above, loft door with a
          hoist beam), two jib cranes, steps down to the water.
  Level4  big stone quay, three-arch warehouse with quoins, two jib cranes and a treadwheel crane
          for heavy goods (stone blocks, tree trunks), lantern posts.
  Level5  merchant warehouse in the Amsterdam manner (Adam's idea): four storeys, gable to the sea,
          loading doors stacked up the front, a hoist beam at the gable peak lifting goods straight
          into the upper floors, upper front leaning out slightly; cranes and treadwheel kept.

Pivot and orientation (differs from the small props, because this piece stands in the sea):
  origin = middle of the landward edge, at SEA LEVEL (z = 0). The pier head runs out to sea
  along +Y in Blender (-Z in Godot); its landward edge (y = 0) is where a dock, pier or the
  shore joins it. Deck / quay top at DECK_Z above sea level. Piles and quay walls go down to
  BED_Z, so the piece can sit in water up to that deep.

Run:  python3 tools/kit/props/dockhouse.py
Writes godot/kit/props/dockhouse/dockhouse.glb and godot/data/kit_dockhouse.json. New files only.
"""
import json
import math
import os
import random
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as C  # noqa: E402  (imports bpy first)
from common import M, Part, node, bake_ao  # noqa: E402
import bpy  # noqa: E402
import bmesh  # noqa: E402
import numpy as np  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402
from PIL import Image  # noqa: E402

GROUP = "dockhouse"
OUT_DIR = os.path.join(C.OUT_ROOT, GROUP)
MANIFEST = os.path.join(C.GODOT, "data", "kit_dockhouse.json")
TEXLIB = os.path.join(C.ROOT, "assets", "textures")
TEX_DIR = os.path.join(tempfile.gettempdir(), "kit_dockhouse_tex")

DECK_Z = 1.2        # top of deck / quay above sea level (m)
BED_Z = -2.6        # bottom of piles and quay walls
TEX_PX = 1024       # colour texture size embedded in the file
NRM_PX = 512        # normal map size

# slot: (texture folder, metres per texture repeat, tint (multiplied), saturation, roughness,
#        normal strength, preview colour)
TEX = {
    "DockRubble":  ("stone_wall",        2.4, (1.00, 0.97, 0.92), 0.85, 0.9, 1.0, (0.62, 0.57, 0.48)),
    "DockQuay":    ("stone_wall_04",     2.8, (1.10, 1.03, 0.92), 0.70, 0.9, 1.0, (0.45, 0.43, 0.40)),
    "DockPaving":  ("Bricks111B",        2.2, (1.06, 1.02, 0.96), 0.45, 0.85, 0.8, (0.55, 0.52, 0.47)),
    "DockCutStone": ("coral_fort_wall_02", 1.6, (1.02, 0.99, 0.93), 0.55, 0.85, 0.8, (0.76, 0.72, 0.64)),
    "DockPlaster": ("red_plaster_weathered", 4.2, (1.42, 1.18, 0.86), 0.16, 0.9, 0.6, (0.86, 0.74, 0.55)),
    "DockDeck":    ("WoodFloor044",      2.0, (1.02, 0.97, 0.90), 0.28, 0.85, 1.0, (0.55, 0.50, 0.44)),
    "DockTimber":  ("Planks012",         1.8, (1.85, 1.62, 1.38), 0.75, 0.8, 1.0, (0.36, 0.28, 0.20)),
    "DockDoor":    ("PaintedWood009B",   1.6, (0.95, 1.00, 0.95), 0.80, 0.7, 1.0, (0.20, 0.36, 0.28)),
    "DockRoof":    ("RoofingTiles007",   1.9, (1.02, 0.96, 0.92), 0.70, 0.85, 1.2, (0.60, 0.32, 0.20)),
    "DockSlate":   ("RoofingTiles003",   1.4, (1.10, 1.08, 1.06), 1.00, 0.8, 1.0, (0.25, 0.25, 0.26)),
    "DockRope":    ("Rope001",           0.25, (1.00, 0.95, 0.85), 0.80, 0.9, 1.0, (0.60, 0.50, 0.34)),
    "DockIron":    ("Metal041B",         0.9, (0.35, 0.33, 0.32), 0.60, 0.6, 0.6, (0.12, 0.11, 0.10)),
    "DockBark":    ("Bark001",           1.0, (0.95, 0.90, 0.82), 0.60, 0.95, 1.2, (0.35, 0.30, 0.24)),
    "DockSack":    ("Fabric044",         0.9, (1.00, 0.92, 0.78), 1.00, 0.95, 0.8, (0.70, 0.62, 0.48)),
}
WOOD = {"DockDeck", "DockTimber", "DockDoor", "DockBark"}   # grain runs along the piece's long side
ROOFS = {"DockRoof", "DockSlate"}                          # rows run along the eaves
FLAT = {"DockInterior": ((0.035, 0.03, 0.028), 1.0, {})}   # dark inside of open doors (no texture)


# ================================================================ textures

SMALL = {"DockRope", "DockIron", "DockBark", "DockSack", "DockDoor", "DockSlate", "DockCutStone", "DockPaving"}


def _load_tex(slot):
    folder, tile, tint, sat, rough, nstr, _ = TEX[slot]
    px = TEX_PX // 2 if slot in SMALL else TEX_PX
    os.makedirs(TEX_DIR, exist_ok=True)
    src = os.path.join(TEXLIB, folder, folder + "_color.jpg")
    im = Image.open(src).convert("RGB").resize((px, px), Image.LANCZOS)
    a = np.asarray(im).astype(np.float32) / 255.0
    lum = (a * np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)).sum(-1, keepdims=True)
    a = lum + (a - lum) * sat
    a = np.clip(a * np.array(tint, dtype=np.float32), 0, 1)
    cpath = os.path.join(TEX_DIR, slot + "_c.jpg")
    Image.fromarray((a * 255 + 0.5).astype(np.uint8)).save(cpath, quality=88)
    npath = os.path.join(TEX_DIR, slot + "_n.jpg")
    Image.open(os.path.join(TEXLIB, folder, folder + "_normal.jpg")).convert("RGB").resize(
        (NRM_PX if slot not in SMALL else NRM_PX // 2,) * 2, Image.LANCZOS).save(npath, quality=90)
    ci = bpy.data.images.load(cpath)
    ci.name = slot + "_c"
    ni = bpy.data.images.load(npath)
    ni.name = slot + "_n"
    ni.colorspace_settings.name = "Non-Color"
    return ci, ni


_tex_mats = {}


def tex_material(slot):
    if slot in _tex_mats:
        return _tex_mats[slot]
    ci, ni = _load_tex(slot)
    rough, nstr = TEX[slot][4], TEX[slot][5]
    for old in list(bpy.data.materials):          # the flat preview took the name: move it aside
        if old.name == slot:
            old.name = "_flat_" + slot
    m = bpy.data.materials.new(slot)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = rough
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = ci
    nt.links.new(t.outputs["Color"], bsdf.inputs["Base Color"])
    tn = nt.nodes.new("ShaderNodeTexImage")
    tn.image = ni
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nm.inputs["Strength"].default_value = nstr
    nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    if slot == "DockIron":
        bsdf.inputs["Metallic"].default_value = 0.35
    _tex_mats[slot] = m
    return m


def register_slots():
    for s, v in TEX.items():
        C.COLOURS[s] = (v[6], v[4], {})
    C.COLOURS.update(FLAT)


# ================================================================ UVs

def box_uv(ob, rng):
    """World-scale UVs: each connected piece gets a planar projection per face, chosen by the
    face's main axis. Wood runs its grain along the piece's long side; roofs run tile rows
    along the eaves; walls keep courses horizontal. A random offset per piece hides repeats."""
    me = ob.data
    bm = bmesh.new()
    bm.from_mesh(me)
    uvl = bm.loops.layers.uv.active or bm.loops.layers.uv.new("UVMap")
    names = [m.name.split(".")[0] for m in me.materials]
    bm.faces.ensure_lookup_table()
    seen = set()
    for f0 in bm.faces:
        if f0.index in seen:
            continue
        island, stack = [], [f0]
        seen.add(f0.index)
        while stack:
            f = stack.pop()
            island.append(f)
            for e in f.edges:
                for g in e.link_faces:
                    if g.index not in seen and g.material_index == f.material_index:
                        seen.add(g.index)
                        stack.append(g)
        vs = {v for f in island for v in f.verts}
        lo = Vector(map(min, zip(*[v.co for v in vs])))
        hi = Vector(map(max, zip(*[v.co for v in vs])))
        ext = hi - lo
        u0, v0 = rng.random(), rng.random()
        for f in island:
            slot = names[f.material_index] if f.material_index < len(names) else ""
            tile = TEX[slot][1] if slot in TEX else 1.0
            n = f.normal
            ax = max(range(3), key=lambda i: abs(n[i]))
            others = [i for i in range(3) if i != ax]
            if slot in ROOFS and abs(n.z) > 0.25:
                nh = Vector((n.x, n.y, 0.0))
                if nh.length < 1e-4:
                    nh = Vector((0, 1, 0))
                nh.normalize()
                ridge = Vector((-nh.y, nh.x, 0.0))
                slope = n.cross(ridge).normalized()
                fu = lambda p: p.dot(ridge)
                fv = lambda p: p.dot(slope)
            elif slot in WOOD:
                ua = max(others, key=lambda i: ext[i])
                va = [i for i in others if i != ua][0]
                fu = lambda p, ua=ua: p[ua]
                fv = lambda p, va=va: p[va]
            else:
                if ax == 2:
                    ua, va = others
                else:
                    ua, va = others[0], 2
                fu = lambda p, ua=ua: p[ua]
                fv = lambda p, va=va: p[va]
            for l in f.loops:
                p = l.vert.co
                l[uvl].uv = (fu(p) / tile + u0, fv(p) / tile + v0)
    bm.to_mesh(me)
    bm.free()


def finish(p, parent, rng):
    ob = p.finish(parent)
    for i, m in enumerate(ob.data.materials):
        base = m.name.split(".")[0].replace("_flat_", "")
        if base in TEX:
            ob.data.materials[i] = tex_material(base)
    box_uv(ob, rng)
    return ob


# ================================================================ geometry helpers

def beam(p, slot, a, b, w, h=None, bevel=0.01, roll=0.0):
    """Square timber from point a to point b, w wide, h deep."""
    a, b = Vector(a), Vector(b)
    d = b - a
    L = d.length
    h = w if h is None else h
    q = d.normalized().to_track_quat("X", "Z")
    mt = Matrix.Translation(a) @ q.to_matrix().to_4x4() @ Matrix.Rotation(roll, 4, "X")
    p.box(slot, (0, -w / 2, -h / 2), (L, w / 2, h / 2), bevel=bevel, m=mt)


def rod(p, slot, a, b, r, segs=8, smooth=True):
    a, b = Vector(a), Vector(b)
    d = b - a
    q = d.normalized().to_track_quat("Z", "Y")
    p.cyl(slot, r, d.length, segs=segs, m=Matrix.Translation(a) @ q.to_matrix().to_4x4(), smooth=smooth)


def prism(p, slot, pts2d, y0, y1, m=None):
    """Extrude a 2D polygon in the x-z plane from y0 to y1 (closed solid)."""
    tmp = bmesh.new()
    n = len(pts2d)
    front = [tmp.verts.new((x, y0, z)) for x, z in pts2d]
    back = [tmp.verts.new((x, y1, z)) for x, z in pts2d]
    tmp.faces.new(front)
    tmp.faces.new(list(reversed(back)))
    for i in range(n):
        j = (i + 1) % n
        tmp.faces.new((front[i], back[i], back[j], front[j]))
    bmesh.ops.recalc_face_normals(tmp, faces=tmp.faces)
    big = [f for f in tmp.faces if len(f.verts) > 4]
    if big:
        bmesh.ops.triangulate(tmp, faces=big, quad_method="BEAUTY", ngon_method="EAR_CLIP")
    p.add_bm(slot, tmp, m)


def wall(p, slot, L, H, T, openings=(), m=None, gable=0.0, dressing=None, rng=None):
    """Wall in its own frame: runs along x from 0 to L, up to H, outer face at y = 0 facing -y,
    thickness T into +y. openings: dicts x (centre), w, z0 (bottom), h (to the top or crown),
    arch (bool). gable: height of a triangular gable above H. dressing: slot for arch rings."""
    ops = sorted(openings, key=lambda o: o["x"])
    xs = 0.0
    for o in ops:
        l, r = o["x"] - o["w"] / 2, o["x"] + o["w"] / 2
        if l - xs > 1e-3:
            p.box(slot, (xs, 0, 0), (l, T, H), m=m)
        if o["z0"] > 1e-3:
            p.box(slot, (l, 0, 0), (r, T, o["z0"]), m=m)
        top = o["z0"] + o["h"]
        if o.get("arch"):
            rad = o["w"] / 2
            spring = top - rad
            pts = [(l, spring), (l, H), (r, H), (r, spring)]
            for k in range(1, 12):
                a = math.pi * k / 12
                pts.append((o["x"] + rad * math.cos(a), spring + rad * math.sin(a)))
            prism(p, slot, pts, 0, T, m)
            if dressing:
                ring(p, dressing, o["x"], spring, rad, m, rng)
        else:
            p.box(slot, (l, 0, top), (r, T, H), m=m)
            if dressing:
                p.box(dressing, (l - 0.12, -0.03, top), (r + 0.12, 0.04, top + 0.24), bevel=0.015, m=m)
                p.box(dressing, (l - 0.06, -0.06, o["z0"] - 0.08), (r + 0.06, 0.12, o["z0"]), bevel=0.012, m=m) \
                    if o["z0"] > 0.2 else None
        xs = r
    if L - xs > 1e-3:
        p.box(slot, (xs, 0, 0), (L, T, H), m=m)
    if gable > 0:
        prism(p, slot, [(0, H), (L, H), (L / 2, H + gable)], 0, T, m)


def ring(p, slot, cx, spring, rad, m, rng, depth=0.3, n=11):
    """Stone voussoirs around an arch, standing 3 cm proud of the wall."""
    for k in range(n):
        a0 = math.pi * k / n + 0.004
        a1 = math.pi * (k + 1) / n - 0.004
        d = depth * (1.0 + (0.12 if k % 2 else 0.0))
        pts = [(cx + rad * math.cos(a0), spring + rad * math.sin(a0)),
               (cx + (rad + d) * math.cos(a0), spring + (rad + d) * math.sin(a0)),
               (cx + (rad + d) * math.cos(a1), spring + (rad + d) * math.sin(a1)),
               (cx + rad * math.cos(a1), spring + rad * math.sin(a1))]
        prism(p, slot, pts, -0.03, 0.05, m)


def plank_door(p, m, x, w, h, z0=0.0, open_frac=0.0, arch=False, rng=None):
    """Two-leaf plank door set 0.2 m into the opening (frame of the wall). open_frac swings the
    right leaf in. Dark interior box behind."""
    depth = 0.2
    leaf = w / 2
    p.box("DockInterior", (x - w / 2, depth + 0.06, z0), (x + w / 2, depth + 0.1, z0 + h), m=m)
    for side in (-1, 1):
        ang = (open_frac * 80.0 if side == 1 else 0.0)
        hinge = Vector((x + side * w / 2, depth, z0))
        rot = M(rot=(0, 0, -side * ang))
        mt = (m or Matrix()) @ Matrix.Translation(hinge) @ rot
        nb = 4
        for k in range(nb):
            u0 = -side * (k * leaf / nb)
            u1 = -side * ((k + 1) * leaf / nb - 0.008)
            lo, hi = sorted((u0, u1))
            top = h - (0.0 if not arch else 0.0)
            if rng:
                p.tone = 1.0 + rng.uniform(-0.08, 0.06)
            p.box("DockDoor", (lo, -0.03, 0), (hi, 0.0, top), m=mt)
        p.tone = None
        for zz in (0.35, h - 0.45):
            lo, hi = sorted((0.0, -side * (leaf - 0.05)))
            p.box("DockIron", (lo, -0.045, zz), (hi, -0.03, zz + 0.05), m=mt)


def barred_window(p, m, x, z0, w, h):
    p.box("DockInterior", (x - w / 2, 0.25, z0), (x + w / 2, 0.29, z0 + h), m=m)
    for k in range(1, 4):
        xx = x - w / 2 + w * k / 4
        rod(p, "DockIron", (m or Matrix()) @ Vector((xx, 0.12, z0)), (m or Matrix()) @ Vector((xx, 0.12, z0 + h)), 0.012, 6)
    rod(p, "DockIron", (m or Matrix()) @ Vector((x - w / 2, 0.12, z0 + h * 0.5)), (m or Matrix()) @ Vector((x + w / 2, 0.12, z0 + h * 0.5)), 0.012, 6)


def gable_roof(p, x0, x1, y0, y1, z, rise, ov=0.35, slot="DockRoof", rng=None, ridge_x=True):
    """Pitched roof, ridge along x (ridge_x) over the rectangle, eaves at z. Tile layer on top of
    a board layer (timber underside), half-round ridge tiles and tile ends along the eaves."""
    cy = (y0 + y1) / 2
    half = (y1 - y0) / 2
    pitch = math.atan2(rise, half)
    run = (half + ov) / math.cos(pitch)
    L0, L1 = x0 - ov, x1 + ov
    for side in (-1, 1):
        # local frame: x along ridge, y down the slope from ridge, z out of the roof
        # build the slab in a frame where the ridge is at y=0 and the eave at y=side*run
        rot = Matrix.Rotation(-side * pitch, 4, "X")
        base = Matrix.Translation((0, cy, z + rise)) @ rot
        lo_y, hi_y = (0.0, run) if side > 0 else (-run, 0.0)
        p.box("DockTimber", (L0, lo_y, -0.09), (L1, hi_y, -0.02), m=base)
        p.box(slot, (L0, lo_y, -0.02), (L1, hi_y, 0.03), m=base)
        # tile ends along the eave
        if slot == "DockRoof":
            nx = int((L1 - L0) / 0.24)
            for k in range(nx):
                xx = L0 + (k + 0.5) * (L1 - L0) / nx
                ye = side * (run - 0.06)
                a = base @ Vector((xx, ye, 0.03))
                b = base @ Vector((xx, ye + side * 0.08, 0.03))
                rod(p, slot, a, b, 0.065, 7)
    # ridge: a run of half-round tiles
    n = int((L1 - L0) / 0.42) + 1
    for k in range(n):
        xa = L0 + k * (L1 - L0) / n
        xb = xa + (L1 - L0) / n + 0.03
        rod(p, slot if slot == "DockRoof" else "DockSlate", (xa, cy, z + rise + 0.02),
            (min(xb, L1), cy, z + rise + 0.02), 0.1 if slot == "DockRoof" else 0.07, 8)


def lean_to(p, x0, x1, y0, y1, z_low, z_high, ov=0.3, slot="DockSlate"):
    """Single-pitch roof falling from y0 (high) to y1 (low)."""
    run = math.hypot(y1 - y0 + 2 * ov, z_high - z_low)
    pitch = math.atan2(z_high - z_low, y1 - y0)
    base = Matrix.Translation((0, y0 - ov, z_high + ov * math.tan(pitch))) @ Matrix.Rotation(-pitch, 4, "X")
    p.box("DockTimber", (x0 - ov, 0, -0.09), (x1 + ov, run, -0.02), m=base)
    p.box(slot, (x0 - ov, 0, -0.02), (x1 + ov, run, 0.025), m=base)
    # slate edge courses: a few slabs sticking out irregularly at the eave
    return pitch


# ---------------------------------------------------------------- pier head and quay

def timber_deck(p, x0, x1, y0, y1, rng, pile_dx=2.4, pile_dy=2.3):
    top = DECK_Z
    th = 0.07
    # planks run across (along x), laid along y
    y = y0
    while y < y1 - 0.05:
        w = rng.uniform(0.2, 0.26)
        w = min(w, y1 - y)
        e0 = x0 + rng.uniform(-0.04, 0.03)
        e1 = x1 + rng.uniform(-0.03, 0.04)
        p.tone = 1.0 + rng.uniform(-0.14, 0.08)
        lift = rng.uniform(-0.006, 0.006)
        p.box("DockDeck", (e0, y, top - th + lift), (e1, y + w - 0.014, top + lift))
        y += w
    p.tone = None
    # stringers along y under the planks
    nx = max(2, int(round((x1 - x0) / 1.2)))
    for i in range(nx + 1):
        x = x0 + 0.1 + i * (x1 - x0 - 0.2) / nx
        p.box("DockTimber", (x - 0.07, y0, top - th - 0.22), (x + 0.07, y1, top - th), bevel=0.01)
    # fascia boards round the three sea sides
    p.box("DockTimber", (x0 - 0.06, y0, top - 0.32), (x0, y1 + 0.06, top - 0.04), bevel=0.008)
    p.box("DockTimber", (x1, y0, top - 0.32), (x1 + 0.06, y1 + 0.06, top - 0.04), bevel=0.008)
    p.box("DockTimber", (x0 - 0.06, y1, top - 0.32), (x1 + 0.06, y1 + 0.06, top - 0.04), bevel=0.008)
    # piles, caps and cross bracing
    cols = max(2, int(round((x1 - x0) / pile_dx)) + 1)
    rows = max(2, int(round((y1 - y0) / pile_dy)) + 1)
    pxs = [x0 + 0.12 + i * (x1 - x0 - 0.24) / (cols - 1) for i in range(cols)]
    pys = [y0 + 0.4 + j * (y1 - y0 - 0.55) / (rows - 1) for j in range(rows)]
    capz = top - th - 0.22
    for py in pys:
        p.box("DockTimber", (x0 - 0.02, py - 0.1, capz - 0.2), (x1 + 0.02, py + 0.1, capz), bevel=0.01)
        for px in pxs:
            lean = Vector((rng.uniform(-0.03, 0.03), rng.uniform(-0.03, 0.03), 0))
            rod(p, "DockTimber", Vector((px, py, BED_Z)) + lean, (px, py, capz - 0.2), 0.13 + rng.uniform(-0.01, 0.015), 9)
        for i in range(cols - 1):
            a, b = pxs[i], pxs[i + 1]
            beam(p, "DockTimber", (a, py - 0.15, capz - 0.3), (b, py - 0.15, -0.6), 0.06, 0.16)
    # mooring posts at the seaward corners and along the sides
    for (px, py) in [(x0 - 0.18, y1 - 0.3), (x1 + 0.18, y1 - 0.3), (x0 - 0.18, (y0 + y1) / 2), (x1 + 0.18, (y0 + y1) / 2)]:
        rod(p, "DockTimber", (px, py, BED_Z), (px, py, top + 0.55), 0.12, 9)
        p.cyl("DockIron", 0.125, 0.04, segs=10, m=M((px, py, top + 0.5)))
        rope_wrap(p, px, py, top + 0.28, 0.125, rng)


def rope_wrap(p, x, y, z, r, rng, turns=3):
    path = []
    for i in range(turns * 10 + 1):
        a = i / 10 * math.tau + rng.random()
        path.append((x + (r + 0.016) * math.cos(a), y + (r + 0.016) * math.sin(a), z + i * 0.0035))
    p.sweep("DockRope", path, radius=0.016, segs=5, caps=True)


def stone_quay(p, x0, x1, y0, y1, rng, steps_side=-1):
    """Stone quay head: battered rubble walls down to the bed, cut coping stones along the sea
    edges, slab paving on top, stone bollards and iron rings. steps_side: -1 left, +1 right."""
    top = DECK_Z
    cop = 0.32
    bat = 0.25            # how far the walls lean in from bed to top
    # body: a battered block (wider at the bed)
    pts_body = [(x0 - bat, y0, BED_Z), (x1 + bat, y0, BED_Z), (x1 + bat, y1 + bat, BED_Z), (x0 - bat, y1 + bat, BED_Z),
                (x0, y0, top - cop), (x1, y0, top - cop), (x1, y1, top - cop), (x0, y1, top - cop)]
    p.add("DockQuay", pts_body, [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)])
    # coping: individual cut stones along the three sea edges
    def coping(a, b, outward):
        a, b = Vector(a), Vector(b)
        L = (b - a).length
        d = (b - a).normalized()
        s = 0.0
        while s < L - 0.05:
            ln = min(rng.uniform(0.7, 1.15), L - s)
            c0 = a + d * s
            c1 = a + d * (s + ln - 0.012)
            o = Vector(outward)
            lo = Vector(map(min, c0 + o * 0.08, c1 - o * 0.42))
            hi = Vector(map(max, c0 + o * 0.08, c1 - o * 0.42))
            p.tone = 1.0 + rng.uniform(-0.1, 0.07)
            p.box("DockCutStone", (lo.x, lo.y, top - cop), (hi.x, hi.y, top + rng.uniform(-0.005, 0.008)), bevel=0.025)
            s += ln
        p.tone = None
    coping((x0, y0, 0), (x0, y1, 0), (-1, 0, 0))
    coping((x1, y0, 0), (x1, y1, 0), (1, 0, 0))
    coping((x0 + 0.42, y1, 0), (x1 - 0.42, y1, 0), (0, 1, 0))
    # paving
    p.box("DockPaving", (x0 + 0.34, y0, top - 0.1), (x1 - 0.34, y1 - 0.34, top - 0.005))
    # steps down to the water along one side, cut into the wall face
    sx = x0 if steps_side < 0 else x1
    n = 7
    for k in range(n):
        zt = top - 0.3 - k * ((top + 0.4) / n)
        ya = y0 + 1.6 + k * 0.32
        p.tone = 1.0 + rng.uniform(-0.08, 0.06)
        if steps_side < 0:
            p.box("DockCutStone", (sx - 0.95 - bat * 0.3, ya, zt - 0.3), (sx - 0.05, ya + 0.36, zt), bevel=0.02)
        else:
            p.box("DockCutStone", (sx + 0.05, ya, zt - 0.3), (sx + 0.95 + bat * 0.3, ya + 0.36, zt), bevel=0.02)
    p.tone = None
    side_wall_x = (sx - 0.95, sx) if steps_side < 0 else (sx, sx + 0.95)
    p.box("DockQuay", (side_wall_x[0] - bat * 0.3, y0 + 1.6 + n * 0.32, BED_Z), (side_wall_x[1] + bat * 0.3, y0 + 1.6 + n * 0.32 + 0.35, top - 0.3))
    # bollards and rings
    for (bx, by) in [(x0 + 0.45, y1 - 0.5), (x1 - 0.45, y1 - 0.5), (x1 - 0.45, (y0 + y1) / 2 + 0.6), (x0 + 0.45, y1 - 3.2)]:
        bollard(p, bx, by, top)
    for (rx, ry, nx_) in [(x0, y1 - 1.4, -1), (x1, y1 - 1.4, 1), (x1, y0 + 2.5, 1)]:
        a = Vector((rx + nx_ * 0.1, ry, top - 0.55))
        path = [(a.x + nx_ * 0.0, a.y + 0.11 * math.cos(t / 12 * math.tau), a.z - 0.11 * math.sin(t / 12 * math.tau) - 0.1) for t in range(13)]
        p.sweep("DockIron", path, radius=0.014, segs=5, caps=False, closed=True)


def bollard(p, x, y, z):
    prof = [(0.17, 0), (0.17, 0.06), (0.13, 0.1), (0.11, 0.35), (0.12, 0.45), (0.16, 0.52), (0.15, 0.58), (0.0, 0.6)]
    p.lathe("DockCutStone", prof, segs=12, m=M((x, y, z - 0.01)), cap_bottom=False)


# ---------------------------------------------------------------- cranes

def winch(p, m, rng):
    """Hand winch: two cheek boards, a drum with rope, crank handles."""
    for side in (-1, 1):
        prism(p, "DockTimber", [(-0.35, 0), (0.35, 0), (0.12, 0.9), (-0.12, 0.9)], side * 0.32 - 0.04, side * 0.32 + 0.04, m)
    mt = m @ Matrix.Translation((0, -0.4, 0.72)) @ Matrix.Rotation(-math.pi / 2, 4, "X")
    p.cyl("DockTimber", 0.11, 0.8, segs=12, m=mt)
    # rope wound on the drum
    path = []
    for i in range(70):
        a = i / 10 * math.tau
        path.append(m @ Vector((0.125 * math.cos(a), -0.28 + i * 0.008, 0.72 + 0.125 * math.sin(a))))
    p.sweep("DockRope", path, radius=0.013, segs=5)
    for side in (-1, 1):
        y = side * 0.45
        beam(p, "DockIron", m @ Vector((0, y, 0.72)), m @ Vector((0, y, 0.42)), 0.03, 0.03)
        rod(p, "DockTimber", m @ Vector((0, y, 0.42)), m @ Vector((0, y + side * 0.22, 0.42)), 0.025, 6)
    p.box("DockTimber", (-0.5, -0.42, 0), (0.5, 0.42, 0.06), m=m)


def pallet(p, m, rng, load="crates"):
    for k in range(3):
        y = -0.45 + k * 0.45
        p.box("DockTimber", (-0.6, y - 0.05, 0), (0.6, y + 0.05, 0.1), m=m)
    for k in range(7):
        x = -0.55 + k * 1.1 / 6
        p.tone = 1.0 + rng.uniform(-0.1, 0.08)
        p.box("DockTimber", (x - 0.07, -0.55, 0.1), (x + 0.07, 0.55, 0.13), m=m)
    p.tone = None
    if load == "crates":
        for i, (cx, cy) in enumerate([(-0.28, -0.25), (0.28, -0.25), (-0.28, 0.25), (0.28, 0.25), (0.0, 0.0)]):
            z = 0.13 if i < 4 else 0.53
            crate(p, m @ M((cx, cy, z), (0, 0, rng.uniform(-4, 4))), rng)
    elif load == "sacks":
        for i in range(6):
            cx, cy = (-0.3 + (i % 2) * 0.6, -0.3 + (i // 2 % 3) * 0.3)
            sack(p, m @ M((cx, cy, 0.13 + (0.0 if i < 4 else 0.25)), (0, 0, rng.uniform(-10, 10))), rng)
    elif load == "barrels":
        for cx, cy in [(-0.28, -0.27), (0.28, -0.27), (-0.28, 0.27), (0.28, 0.27)]:
            barrel(p, m @ M((cx, cy, 0.13)), rng)


def crate(p, m, rng, s=(0.5, 0.42, 0.4)):
    p.tone = 1.0 + rng.uniform(-0.12, 0.1)
    sx, sy, sz = s
    p.box("DockTimber", (-sx / 2, -sy / 2, 0), (sx / 2, sy / 2, sz), bevel=0.01, m=m)
    for z in (0.04, sz - 0.08):
        p.box("DockTimber", (-sx / 2 - 0.012, -sy / 2 - 0.012, z), (sx / 2 + 0.012, sy / 2 + 0.012, z + 0.05), m=m)
    p.tone = None


def barrel(p, m, rng, h=0.78, r=0.25):
    prof = [(r * 0.86, 0), (r * 0.95, h * 0.15), (r, h * 0.5), (r * 0.95, h * 0.85), (r * 0.86, h)]
    p.tone = 1.0 + rng.uniform(-0.1, 0.08)
    p.lathe("DockTimber", prof, segs=14, m=m, cap_bottom=True, cap_top=True,
            rfn=lambda i, j, a, rr: rr * (1.0 - 0.012 * (i % 2)))
    p.tone = None
    for zf in (0.12, 0.3, 0.7, 0.88):
        z = h * zf
        rr = r * (0.9 + 0.1 * math.sin(math.pi * zf)) + 0.004
        p.cyl("DockIron", rr, 0.035, segs=14, m=m @ Matrix.Translation((0, 0, z - 0.017)), cap=(False, False))


def sack(p, m, rng):
    p.sphere("DockSack", (0.26, 0.17, 0.13), segs=10, rings=6, m=m @ Matrix.Translation((0, 0, 0.12)),
             deform=lambda d: 1.0 + 0.08 * math.sin(d.x * 7 + d.y * 3))


def stone_block(p, m, rng, size=(1.3, 0.8, 0.7)):
    p.tone = 1.0 + rng.uniform(-0.08, 0.06)
    p.rbox("DockCutStone", size, rng, bevel=0.05, jitter=0.015, cuts=1, m=m)
    p.tone = None


def log(p, m, rng, L=4.5, r=0.24):
    rr = r * rng.uniform(0.85, 1.12)
    p.cyl("DockBark", rr, L, segs=11, m=m @ Matrix.Rotation(math.pi / 2, 4, "Y") @ Matrix.Translation((0, 0, -L / 2)),
          cap=(False, False), r2=rr * 0.85)
    for end, rad in ((-L / 2, rr), (L / 2, rr * 0.85)):
        p.cyl("DockTimber", rad * 0.96, 0.01, segs=11, m=m @ Matrix.Translation((end - (0.005 if end > 0 else 0.005), 0, 0)) @ Matrix.Rotation(math.pi / 2, 4, "Y"))


def hanging_load(p, hook, rng, kind="pallet"):
    """Hook at point `hook`; four slings down to a load 1.0 m below."""
    hook = Vector(hook)
    p.sweep("DockIron", [hook + Vector((0, 0, 0)), hook + Vector((0.05, 0, -0.08)), hook + Vector((0.02, 0, -0.16)),
                         hook + Vector((-0.04, 0, -0.12))], radius=0.018, segs=6)
    base = hook + Vector((0, 0, -1.25))
    if kind == "pallet":
        pallet(p, Matrix.Translation(base), rng, "crates")
        corners = [(-0.58, -0.53), (0.58, -0.53), (-0.58, 0.53), (0.58, 0.53)]
        for cx, cy in corners:
            p.sweep("DockRope", [hook + Vector((0, 0, -0.1)), base + Vector((cx, cy, 0.1))], radius=0.012, segs=4)
    else:
        stone_block(p, Matrix.Translation(base + Vector((0, 0, -0.1))), rng, (1.1, 0.7, 0.6))
        for cx in (-0.35, 0.35):
            p.sweep("DockIron", [hook + Vector((0, 0, -0.1)), base + Vector((cx, -0.36, 0.5)), base + Vector((cx, -0.36, -0.1)),
                                 base + Vector((cx, 0.36, -0.1)), base + Vector((cx, 0.36, 0.5)), hook + Vector((0, 0, -0.1))],
                    radius=0.015, segs=5)


def jib_crane(p, x, y, heading, rng, H=4.6, reach=3.4, load="pallet", lift=1.6):
    """Timber post crane (gru a bandiera): mast on a stone plinth, an inclined jib and strut,
    a pulley at the tip, rope from a hand winch. heading: jib direction in degrees (0 = +x)."""
    base = Matrix.Translation((x, y, DECK_Z)) @ Matrix.Rotation(math.radians(heading), 4, "Z")
    p.box("DockCutStone", (-0.55, -0.55, -0.02), (0.55, 0.55, 0.34), bevel=0.04, m=base)
    p.box("DockCutStone", (-0.42, -0.42, 0.34), (0.42, 0.42, 0.44), bevel=0.03, m=base)
    p.tone = 1.0 + rng.uniform(-0.08, 0.04)
    p.box("DockTimber", (-0.14, -0.14, 0.44), (0.14, 0.14, H), bevel=0.02, m=base)
    p.tone = None
    for z in (0.62, H * 0.5, H - 0.25):
        p.box("DockIron", (-0.155, -0.155, z), (0.155, 0.155, z + 0.06), m=base)
    p.cyl("DockIron", 0.16, 0.08, segs=12, m=base @ Matrix.Translation((0, 0, H)))
    tip = base @ Vector((reach, 0, H + 0.25))
    root = base @ Vector((0.1, 0, H - 0.3))
    beam(p, "DockTimber", root, tip, 0.18, 0.22)
    beam(p, "DockTimber", base @ Vector((0.12, 0, H - 2.1)), base @ Vector((reach * 0.62, 0, H - 0.0)), 0.13, 0.15)
    # tie rod back to the mast top
    rod(p, "DockIron", base @ Vector((0, 0, H + 0.04)), base @ Vector((reach * 0.92, 0, H + 0.26)), 0.018, 6)
    # sheaves
    for v in ((reach - 0.02, 0, H + 0.08), (0.24, 0, H - 0.55)):
        p.cyl("DockIron", 0.1, 0.05, segs=12, m=base @ Matrix.Translation(v) @ Matrix.Rotation(math.pi / 2, 4, "X") @ Matrix.Translation((0, 0, -0.025)))
    # winch at the foot, facing along the jib
    winch(p, base @ Matrix.Translation((-0.9, 0, 0.0)), rng)
    hook = base @ Vector((reach - 0.02, 0, H - lift))
    path = [base @ Vector((-0.9, 0.0, 0.85)), base @ Vector((0.18, 0, H - 0.55)), base @ Vector((reach - 0.06, 0, H - 0.0)),
            base @ Vector((reach + 0.08, 0, H + 0.05)), hook + Vector((0, 0, 0.02))]
    p.sweep("DockRope", path, radius=0.013, segs=5)
    if load:
        hanging_load(p, hook, rng, load)


def treadwheel_crane(p, x, y, heading, rng, R=1.9, W=1.25, H=7.0, reach=5.2):
    """Treadwheel crane for heavy goods: a big walking wheel in a timber frame turns the drum;
    a tall slewing mast carries a long jib out over the water. Lifts stone and tree trunks."""
    base = Matrix.Translation((x, y, DECK_Z)) @ Matrix.Rotation(math.radians(heading), 4, "Z")
    ax_z = R + 0.35
    # frame: two A-frames either side of the wheel (wheel turns about local y)
    for side in (-1, 1):
        yy = side * (W / 2 + 0.22)
        beam(p, "DockTimber", base @ Vector((-R - 0.2, yy, 0.0)), base @ Vector((0, yy, ax_z + 0.12)), 0.2, 0.2)
        beam(p, "DockTimber", base @ Vector((R + 0.2, yy, 0.0)), base @ Vector((0, yy, ax_z + 0.12)), 0.2, 0.2)
        beam(p, "DockTimber", base @ Vector((-R - 0.4, yy, 0.1)), base @ Vector((R + 0.4, yy, 0.1)), 0.22, 0.2)
        beam(p, "DockTimber", base @ Vector((-R * 0.55, yy, ax_z * 0.45)), base @ Vector((R * 0.55, yy, ax_z * 0.45)), 0.14, 0.14)
    for xx in (-R - 0.3, R + 0.3):
        beam(p, "DockTimber", base @ Vector((xx, -W / 2 - 0.3, 0.1)), base @ Vector((xx, W / 2 + 0.3, 0.1)), 0.2, 0.2)
    # axle
    rod(p, "DockTimber", base @ Vector((0, -W / 2 - 0.45, ax_z)), base @ Vector((0, W / 2 + 0.75, ax_z)), 0.17, 12)
    # wheel: two rims, spokes, treads
    for side in (-1, 1):
        yy = side * W / 2
        rim = [base @ Vector((R * math.cos(a), yy, ax_z + R * math.sin(a))) for a in [k / 32 * math.tau for k in range(32)]]
        p.sweep("DockTimber", rim, segs=4, closed=True, caps=False,
                profile=[(-0.07, -0.09), (0.07, -0.09), (0.07, 0.09), (-0.07, 0.09)], up=base.to_3x3() @ Vector((0, 1, 0)))
        for k in range(8):
            a = k / 8 * math.tau + 0.2
            beam(p, "DockTimber", base @ Vector((0.0, yy, ax_z)), base @ Vector((R * 0.97 * math.cos(a), yy, ax_z + R * 0.97 * math.sin(a))), 0.1, 0.12)
    nt = 30
    for k in range(nt):
        a = k / nt * math.tau
        c = Vector((R * 0.93 * math.cos(a), 0, ax_z + R * 0.93 * math.sin(a)))
        p.tone = 1.0 + rng.uniform(-0.1, 0.06)
        beam(p, "DockTimber", base @ (c + Vector((0, -W / 2, 0))), base @ (c + Vector((0, W / 2, 0))), 0.05, 0.14,
             roll=a)
    p.tone = None
    # slewing mast and jib beside the wheel, on a stone plinth
    mx = 0.0
    my = W / 2 + 1.2
    mb = base @ Matrix.Translation((mx, my, 0))
    p.box("DockCutStone", (-0.7, -0.7, -0.02), (0.7, 0.7, 0.4), bevel=0.05, m=mb)
    p.box("DockTimber", (-0.2, -0.2, 0.4), (0.2, 0.2, H), bevel=0.025, m=mb)
    for z in (0.7, H * 0.45, H - 0.3):
        p.box("DockIron", (-0.22, -0.22, z), (0.22, 0.22, z + 0.07), m=mb)
    for side in (-1, 1):   # raking shores round the foot
        beam(p, "DockTimber", mb @ Vector((side * 1.15, 0, 0.4)), mb @ Vector((side * 0.18, 0, 2.6)), 0.14, 0.14)
        beam(p, "DockTimber", mb @ Vector((0, side * 1.15, 0.4)), mb @ Vector((0, side * 0.18, 2.6)), 0.14, 0.14)
    tip = mb @ Vector((reach, 0, H + 0.9))
    beam(p, "DockTimber", mb @ Vector((0.15, 0, H - 0.4)), tip, 0.24, 0.28)
    beam(p, "DockTimber", mb @ Vector((0.18, 0, H - 2.8)), mb @ Vector((reach * 0.6, 0, H + 0.4)), 0.17, 0.17)
    beam(p, "DockTimber", mb @ Vector((-0.2, 0, H - 0.4)), mb @ Vector((-1.6, 0, H - 0.1)), 0.2, 0.22)
    p.box("DockCutStone", (-2.0, -0.3, H - 0.55), (-1.4, 0.3, H + 0.1), bevel=0.04, m=mb)   # counterweight
    rod(p, "DockIron", mb @ Vector((0, 0, H + 0.1)), mb @ Vector((reach * 0.94, 0, H + 0.9)), 0.022, 6)
    p.cyl("DockIron", 0.12, 0.06, segs=12, m=mb @ Matrix.Translation((reach - 0.05, -0.03, H + 0.7)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
    hook = mb @ Vector((reach - 0.05, 0, H - 1.6))
    path = [base @ Vector((0, W / 2 + 0.6, ax_z)), mb @ Vector((0.25, 0, H - 0.5)), mb @ Vector((reach - 0.1, 0, H + 0.75)),
            mb @ Vector((reach + 0.06, 0, H + 0.6)), hook + Vector((0, 0, 0.02))]
    p.sweep("DockRope", path, radius=0.02, segs=5)
    hanging_load(p, hook, rng, "stone")


def hoist_beam(p, m, out=1.1, rng=None):
    """Beam out of the wall above a loft door, with a pulley block and a hanging rope."""
    beam(p, "DockTimber", m @ Vector((0, 0.3, 0)), m @ Vector((0, -out, 0)), 0.2, 0.22)
    beam(p, "DockTimber", m @ Vector((0, 0.0, -0.9)), m @ Vector((0, -out * 0.6, -0.08)), 0.1, 0.12)
    tip = m @ Vector((0, -out + 0.12, -0.14))
    p.box("DockTimber", (-0.07, -out + 0.05, -0.35), (0.07, -out + 0.19, -0.12), bevel=0.02, m=m)
    p.sweep("DockRope", [tip + Vector((0, 0, -0.2)), tip + Vector((0, 0, -2.4))], radius=0.013, segs=5)
    p.sweep("DockIron", [tip + Vector((0, 0, -2.4)), tip + Vector((0.05, 0, -2.48)), tip + Vector((0.01, 0, -2.56)), tip + Vector((-0.04, 0, -2.5))],
            radius=0.016, segs=5)


def lantern_post(p, x, y, z):
    p.cyl("DockIron", 0.06, 0.25, segs=8, m=M((x, y, z)))
    p.cyl("DockIron", 0.035, 2.6, segs=8, m=M((x, y, z)))
    p.box("DockIron", (x - 0.11, y - 0.11, z + 2.6), (x + 0.11, y + 0.11, z + 2.63))
    for dx, dy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        rod(p, "DockIron", (x + dx * 0.1, y + dy * 0.1, z + 2.63), (x + dx * 0.12, y + dy * 0.12, z + 2.95), 0.01, 5)
    p.cyl("DockIron", 0.17, 0.12, segs=8, m=M((x, y, z + 2.95)), r2=0.02)


def rope_coil(p, x, y, z, rng, r=0.28):
    path = []
    for i in range(46):
        a = i / 9 * math.tau
        rr = r - (i // 9) * 0.035
        path.append((x + rr * math.cos(a), y + rr * math.sin(a), z + 0.018 + 0.005 * (i // 9)))
    p.sweep("DockRope", path, radius=0.018, segs=5)


def fish_basket(p, x, y, z, rng):
    crate(p, M((x, y, z), (0, 0, rng.uniform(-15, 15))), rng, (0.55, 0.38, 0.18))


# ================================================================ the four levels

def store_walls(p, x0, x1, y0, y1, H, slot, rng, front_ops=(), back_ops=(), left_ops=(), right_ops=(),
                gable=0.0, T=0.5, dressing=None):
    """Four walls of a rectangular building on the deck. The front faces the sea (+y side)."""
    z = DECK_Z
    Lx, Ly = x1 - x0, y1 - y0
    # sea front: runs from x1 to x0 at y1, outer face towards +y
    wall(p, slot, Lx, H, T, front_ops, M((x1, y1, z), (0, 0, 180)), gable=gable, dressing=dressing, rng=rng)
    wall(p, slot, Lx, H, T, back_ops, M((x0, y0, z)), gable=gable, dressing=dressing, rng=rng)
    wall(p, slot, Ly - 2 * T, H, T, left_ops, M((x0, y1 - T, z), (0, 0, -90)), dressing=dressing, rng=rng)
    wall(p, slot, Ly - 2 * T, H, T, right_ops, M((x1, y0 + T, z), (0, 0, 90)), dressing=dressing, rng=rng)


def level1(parent, rng):
    p = Part("Level1_mesh")
    x0, x1, y0, y1 = -3.0, 3.0, 0.0, 7.0
    timber_deck(p, x0, x1, y0, y1, rng)
    # rubble-stone store, landward end, door facing the sea
    sx0, sx1, sy0, sy1 = -2.6, 1.0, 0.25, 3.25
    H = 2.6
    store_walls(p, sx0, sx1, sy0, sy1, H, "DockRubble", rng,
                front_ops=[dict(x=1.6, w=1.15, z0=0.0, h=1.95)],
                left_ops=[dict(x=1.0, w=0.45, z0=1.3, h=0.5)], T=0.45)
    # timber lintel over the door
    m_front = M((sx1, sy1, DECK_Z), (0, 0, 180))
    p.box("DockTimber", (1.6 - 0.8, -0.04, 1.95), (1.6 + 0.8, 0.45, 2.12), bevel=0.01, m=m_front)
    plank_door(p, m_front, 1.6, 1.15, 1.95, open_frac=0.55, rng=rng)
    barred_window(p, M((sx0, sy1 - 0.45, DECK_Z), (0, 0, -90)), 1.0, 1.3, 0.45, 0.5)
    # lean-to slate roof falling towards the sea, back wall built up to carry it
    p.box("DockRubble", (sx0, sy0, DECK_Z + H), (sx1, sy0 + 0.45, DECK_Z + H + 0.55))
    for xx in (sx0, sx1 - 0.45):
        # triangle in the y-z plane, extruded along x (rotated 90 degrees: local y -> world -x)
        prism(p, "DockRubble", [(sy0 + 0.45, DECK_Z + H), (sy0 + 0.45, DECK_Z + H + 0.55), (sy1, DECK_Z + H)],
              -(xx + 0.45), -xx, M(rot=(0, 0, 90)))
    lean_to(p, sx0, sx1, sy0, sy1, DECK_Z + H + 0.1, DECK_Z + H + 0.75, ov=0.3)
    # hand hoist at the sea end: two posts and a beam with a block and tackle
    gx, gy = 1.6, 6.65
    for xx in (gx - 1.0, gx + 1.0):
        beam(p, "DockTimber", (xx, gy, DECK_Z), (xx, gy, DECK_Z + 3.0), 0.16, 0.16)
        beam(p, "DockTimber", (xx, gy - 0.9, DECK_Z), (xx, gy, DECK_Z + 1.5), 0.1, 0.1)
    beam(p, "DockTimber", (gx - 1.2, gy, DECK_Z + 3.05), (gx + 1.2, gy + 0.0, DECK_Z + 3.05), 0.18, 0.2)
    beam(p, "DockTimber", (gx, gy - 0.1, DECK_Z + 3.05), (gx, gy + 1.0, DECK_Z + 3.05), 0.14, 0.16)
    blk = Vector((gx, gy + 0.85, DECK_Z + 2.7))
    p.box("DockTimber", (blk.x - 0.07, blk.y - 0.06, blk.z - 0.12), (blk.x + 0.07, blk.y + 0.06, blk.z + 0.12), bevel=0.02)
    p.sweep("DockRope", [blk + Vector((0, 0, 0.3)), blk + Vector((0, 0, 0.12))], radius=0.012, segs=5)
    p.sweep("DockRope", [blk + Vector((0, 0, -0.12)), blk + Vector((0, 0, -1.7))], radius=0.012, segs=5)
    p.sweep("DockRope", [blk + Vector((0.05, 0, -0.1)), Vector((gx + 0.95, gy - 0.12, DECK_Z + 1.0)), Vector((gx + 0.92, gy - 0.12, DECK_Z + 0.95))],
            radius=0.012, segs=5)
    fish_basket(p, gx, gy + 0.85, blk.z - 2.05, rng)
    p.sweep("DockRope", [Vector((gx, gy + 0.85, blk.z - 1.7))] + [Vector((gx + dx, gy + 0.85 + dy, blk.z - 1.88)) for dx, dy in ((0.0, 0.0),)],
            radius=0.01, segs=4)
    # hand-carried goods: crates, baskets, a barrel, rope
    fish_basket(p, -0.9, 4.3, DECK_Z, rng)
    fish_basket(p, -0.75, 4.75, DECK_Z, rng)
    fish_basket(p, -0.85, 4.5, DECK_Z + 0.18, rng)
    crate(p, M((1.9, 4.2, DECK_Z), (0, 0, 8)), rng)
    crate(p, M((2.35, 4.75, DECK_Z), (0, 0, -6)), rng)
    barrel(p, M((-2.3, 4.0, DECK_Z)), rng)
    rope_coil(p, -1.9, 6.3, DECK_Z, rng)
    return finish(p, parent, rng)


def level2(parent, rng):
    p = Part("Level2_mesh")
    x0, x1, y0, y1 = -4.0, 4.0, 0.0, 8.5
    timber_deck(p, x0, x1, y0, y1, rng)
    sx0, sx1, sy0, sy1 = -3.6, 1.6, 0.3, 4.3
    H = 3.2
    store_walls(p, sx0, sx1, sy0, sy1, H, "DockRubble", rng,
                front_ops=[dict(x=2.6, w=1.8, z0=0.0, h=2.6, arch=True)],
                left_ops=[dict(x=1.5, w=0.5, z0=1.6, h=0.6), dict(x=2.9, w=0.5, z0=1.6, h=0.6)],
                right_ops=[dict(x=1.6, w=0.5, z0=1.6, h=0.6)],
                back_ops=[dict(x=1.9, w=1.1, z0=0.0, h=2.0)],
                gable=0.0, T=0.5, dressing="DockCutStone")
    plank_door(p, M((sx0, sy0, DECK_Z)), 1.9, 1.1, 2.0, open_frac=0.3, rng=rng)
    m_front = M((sx1, sy1, DECK_Z), (0, 0, 180))
    plank_door(p, m_front, 2.6, 1.8, 2.6 - 0.9 + 0.0, open_frac=0.0, rng=rng)
    # arched door: doors fill the rectangular part, a fanlight board fills the arch head
    p.box("DockDoor", (2.6 - 0.9, 0.17, 1.7), (2.6 + 0.9, 0.2, 2.6), m=m_front)
    for (mm, xs) in ((M((sx0, sy1 - 0.5, DECK_Z), (0, 0, -90)), (1.5, 2.9)), (M((sx1, sy0 + 0.5, DECK_Z), (0, 0, 90)), (1.6,))):
        for xx in xs:
            barred_window(p, mm, xx, 1.6, 0.5, 0.6)
    # gables on the short sides: ridge runs along y (sea-ward), so build the roof rotated
    p.box("DockRubble", (sx0, sy0, DECK_Z + H), (sx1, sy0 + 0.5, DECK_Z + H + 0.02))
    rise = 1.35
    cx = (sx0 + sx1) / 2
    for yy, flip in ((sy0, 0), (sy1 - 0.5, 0)):
        prism(p, "DockRubble", [(sx0, DECK_Z + H), (sx1, DECK_Z + H), (cx, DECK_Z + H + rise)], yy, yy + 0.5)
    # roof with ridge along y: build ridge-along-x roof in a rotated frame
    roof_y(p, sx0, sx1, sy0, sy1, DECK_Z + H, rise, rng)
    # crane at the sea corner, jib over the water to the right
    jib_crane(p, 2.8, 7.2, 20, rng, H=4.4, reach=3.2, load="pallet", lift=1.7)
    # goods waiting
    pallet(p, M((-1.6, 6.2, DECK_Z), (0, 0, 4)), rng, "sacks")
    pallet(p, M((-2.8, 7.4, DECK_Z), (0, 0, -3)), rng, "barrels")
    crate(p, M((-0.2, 5.0, DECK_Z), (0, 0, 12)), rng)
    rope_coil(p, 0.4, 7.6, DECK_Z, rng)
    fish_basket(p, -3.0, 5.0, DECK_Z, rng)
    return finish(p, parent, rng)


def roof_y(p, x0, x1, y0, y1, z, rise, rng, slot="DockRoof", ov=0.35):
    """Gable roof whose ridge runs along y over x0..x1 (eaves on the x sides)."""
    tmp = Part("_roof")
    gable_roof(tmp, y0, y1, -x1, -x0, z, rise, ov=ov, slot=slot, rng=rng)
    # rotate the built roof 90 degrees about z: (x, y) -> (-y, x)
    rot = Matrix.Rotation(math.pi / 2, 4, "Z")
    tmp.transform(rot)
    mats = tmp.mats
    p.add_bm(mats[0], tmp.bm, matfn=lambda f: mats[f.material_index])


def level3(parent, rng):
    p = Part("Level3_mesh")
    x0, x1, y0, y1 = -5.0, 5.0, 0.0, 10.0
    stone_quay(p, x0, x1, y0, y1, rng, steps_side=-1)
    sx0, sx1, sy0, sy1 = -3.8, 3.8, 0.4, 5.6
    H1, H2 = 3.3, 2.95
    T = 0.55
    # ground floor in rubble with two arches to the sea; upper floor plastered
    store_walls(p, sx0, sx1, sy0, sy1, H1, "DockRubble", rng,
                front_ops=[dict(x=2.0, w=2.0, z0=0.0, h=2.9, arch=True), dict(x=5.6, w=2.0, z0=0.0, h=2.9, arch=True)],
                left_ops=[dict(x=2.1, w=0.55, z0=1.7, h=0.7)], right_ops=[dict(x=2.1, w=0.55, z0=1.7, h=0.7)],
                back_ops=[dict(x=3.8, w=1.6, z0=0.0, h=2.6, arch=True)],
                T=T, dressing="DockCutStone")
    plank_door(p, M((sx0, sy0, DECK_Z)), 3.8, 1.6, 1.8, open_frac=0.5, rng=rng)
    m_front = M((sx1, sy1, DECK_Z), (0, 0, 180))
    plank_door(p, m_front, 2.0, 2.0, 1.9, open_frac=0.7, rng=rng)
    p.box("DockDoor", (1.0, 0.17, 1.9), (3.0, 0.2, 2.9 - 1.0 + 0.0), m=m_front)
    plank_door(p, m_front, 5.6, 2.0, 1.9, open_frac=0.0, rng=rng)
    for mm in (M((sx0, sy1 - T, DECK_Z), (0, 0, -90)), M((sx1, sy0 + T, DECK_Z), (0, 0, 90))):
        barred_window(p, mm, 2.1, 1.7, 0.55, 0.7)
    # string course
    p.box("DockCutStone", (sx0 - 0.08, sy0 - 0.08, DECK_Z + H1), (sx1 + 0.08, sy1 + 0.08, DECK_Z + H1 + 0.16), bevel=0.02)
    z2 = DECK_Z + H1 + 0.16
    up_ops_front = [dict(x=3.8, w=1.3, z0=0.15, h=2.1), dict(x=1.4, w=0.8, z0=0.9, h=1.2), dict(x=6.2, w=0.8, z0=0.9, h=1.2)]
    mfu = M((sx1, sy1, z2), (0, 0, 180))
    wall(p, "DockPlaster", sx1 - sx0, H2, T, up_ops_front, mfu, dressing="DockCutStone")
    wall(p, "DockPlaster", sx1 - sx0, H2, T, [dict(x=3.8, w=0.8, z0=0.9, h=1.2)], M((sx0, sy0, z2)), dressing="DockCutStone")
    wall(p, "DockPlaster", sy1 - sy0 - 2 * T, H2, T, [dict(x=2.1, w=0.8, z0=0.9, h=1.2)], M((sx0, sy1 - T, z2), (0, 0, -90)), dressing="DockCutStone")
    wall(p, "DockPlaster", sy1 - sy0 - 2 * T, H2, T, [dict(x=2.1, w=0.8, z0=0.9, h=1.2)], M((sx1, sy0 + T, z2), (0, 0, 90)), dressing="DockCutStone")
    plank_door(p, mfu, 3.8, 1.3, 2.1, z0=0.15, open_frac=0.85, rng=rng)
    for (mm, xx) in ((mfu, 1.4), (mfu, 6.2), (M((sx0, sy0, z2)), 3.8), (M((sx0, sy1 - T, z2), (0, 0, -90)), 2.1), (M((sx1, sy0 + T, z2), (0, 0, 90)), 2.1)):
        shutters(p, mm, xx, 0.9, 0.8, 1.2, rng)
    hoist_beam(p, mfu @ Matrix.Translation((3.8, 0, 2.55)), out=1.2)
    roof_top = z2 + H2
    rise = 1.5
    cx = (sx0 + sx1) / 2
    for yy in (sy0, sy1 - T):
        prism(p, "DockPlaster", [(sx0, roof_top), (sx1, roof_top), (cx, roof_top + rise)], yy, yy + T)
    roof_y(p, sx0, sx1, sy0, sy1, roof_top, rise, rng)
    # cranes on both sea corners
    jib_crane(p, -3.7, 8.9, 150, rng, H=4.8, reach=3.4, load="pallet", lift=1.5)
    jib_crane(p, 3.7, 8.9, 30, rng, H=4.8, reach=3.4, load=None)
    # goods and a few cut stones
    pallet(p, M((0.6, 7.2, DECK_Z), (0, 0, 3)), rng, "crates")
    pallet(p, M((-0.9, 7.6, DECK_Z), (0, 0, -5)), rng, "sacks")
    pallet(p, M((2.0, 6.6, DECK_Z), (0, 0, 88)), rng, "barrels")
    stone_block(p, M((3.4, 6.5, DECK_Z), (0, 0, 4)), rng, (1.2, 0.75, 0.65))
    stone_block(p, M((3.5, 6.5, DECK_Z + 0.65), (0, 0, -3)), rng, (1.0, 0.7, 0.55))
    rope_coil(p, -2.2, 9.2, DECK_Z, rng)
    return finish(p, parent, rng)


def shutters(p, m, x, z0, w, h, rng):
    """A pair of green louvre-less plank shutters folded back against the wall, and a sill."""
    for side in (-1, 1):
        xx = x + side * (w / 2 + w / 4 + 0.03)
        p.box("DockDoor", (xx - w / 4, -0.05, z0), (xx + w / 4, -0.01, z0 + h), bevel=0.005, m=m)
    p.box("DockInterior", (x - w / 2, 0.3, z0), (x + w / 2, 0.34, z0 + h), m=m)


def level4(parent, rng):
    p = Part("Level4_mesh")
    x0, x1, y0, y1 = -6.5, 6.5, 0.0, 12.5
    stone_quay(p, x0, x1, y0, y1, rng, steps_side=1)
    sx0, sx1, sy0, sy1 = -5.4, 5.4, 0.4, 6.8
    H1, H2 = 3.6, 3.1
    T = 0.6
    arches = [dict(x=2.2, w=2.3, z0=0.0, h=3.2, arch=True), dict(x=5.4, w=2.3, z0=0.0, h=3.2, arch=True),
              dict(x=8.6, w=2.3, z0=0.0, h=3.2, arch=True)]
    store_walls(p, sx0, sx1, sy0, sy1, H1, "DockQuay", rng, front_ops=arches,
                back_ops=[dict(x=5.4, w=2.3, z0=0.0, h=3.2, arch=True)],
                left_ops=[dict(x=1.8, w=0.6, z0=1.9, h=0.8), dict(x=4.0, w=0.6, z0=1.9, h=0.8)],
                right_ops=[dict(x=1.8, w=0.6, z0=1.9, h=0.8), dict(x=4.0, w=0.6, z0=1.9, h=0.8)],
                T=T, dressing="DockCutStone")
    m_front = M((sx1, sy1, DECK_Z), (0, 0, 180))
    for i, a in enumerate(arches):
        plank_door(p, m_front, a["x"], a["w"], 2.05, open_frac=(0.8 if i == 1 else 0.0), rng=rng)
        p.box("DockDoor", (a["x"] - a["w"] / 2, 0.17, 2.05), (a["x"] + a["w"] / 2, 0.2, 2.05 + 0.03), m=m_front)
    for mm in (M((sx0, sy1 - T, DECK_Z), (0, 0, -90)), M((sx1, sy0 + T, DECK_Z), (0, 0, 90))):
        for xx in (1.8, 4.0):
            barred_window(p, mm, xx, 1.9, 0.6, 0.8)
    p.box("DockCutStone", (sx0 - 0.1, sy0 - 0.1, DECK_Z + H1), (sx1 + 0.1, sy1 + 0.1, DECK_Z + H1 + 0.18), bevel=0.02)
    z2 = DECK_Z + H1 + 0.18
    Lx, Ly = sx1 - sx0, sy1 - sy0 - 2 * T
    mfu = M((sx1, sy1, z2), (0, 0, 180))
    up_front = [dict(x=5.4, w=1.4, z0=0.15, h=2.2), dict(x=1.6, w=0.85, z0=0.9, h=1.35), dict(x=3.5, w=0.85, z0=0.9, h=1.35),
                dict(x=7.3, w=0.85, z0=0.9, h=1.35), dict(x=9.2, w=0.85, z0=0.9, h=1.35)]
    wall(p, "DockPlaster", Lx, H2, T, up_front, mfu, dressing="DockCutStone")
    wall(p, "DockPlaster", Lx, H2, T, [dict(x=x, w=0.85, z0=0.9, h=1.35) for x in (2.6, 5.4, 8.2)], M((sx0, sy0, z2)), dressing="DockCutStone")
    for mm in (M((sx0, sy1 - T, z2), (0, 0, -90)), M((sx1, sy0 + T, z2), (0, 0, 90))):
        wall(p, "DockPlaster", Ly, H2, T, [dict(x=x, w=0.85, z0=0.9, h=1.35) for x in (1.6, 3.6)], mm, dressing="DockCutStone")
        for x in (1.6, 3.6):
            shutters(p, mm, x, 0.9, 0.85, 1.35, rng)
    plank_door(p, mfu, 5.4, 1.4, 2.2, z0=0.15, open_frac=0.9, rng=rng)
    for x in (1.6, 3.5, 7.3, 9.2):
        shutters(p, mfu, x, 0.9, 0.85, 1.35, rng)
    for x in (2.6, 5.4, 8.2):
        shutters(p, M((sx0, sy0, z2)), x, 0.9, 0.85, 1.35, rng)
    hoist_beam(p, mfu @ Matrix.Translation((5.4, 0, 2.65)), out=1.3)
    # quoins up the four corners of the plaster storey
    for (qx, qy, sx, sy) in ((sx0, sy0, 1, 1), (sx1, sy0, -1, 1), (sx0, sy1, 1, -1), (sx1, sy1, -1, -1)):
        z = z2
        k = 0
        while z < z2 + H2 - 0.1:
            h = 0.32
            a = 0.5 if k % 2 == 0 else 0.3
            b = 0.3 if k % 2 == 0 else 0.5
            lo = (min(qx, qx + sx * a) - (0.03 if sx > 0 else -0.0), min(qy, qy + sy * b), z)
            p.box("DockCutStone", (min(qx - 0.03 * sx, qx + sx * a), min(qy - 0.03 * sy, qy + sy * b), z + 0.01),
                  (max(qx - 0.03 * sx, qx + sx * a), max(qy - 0.03 * sy, qy + sy * b), z + h - 0.01), bevel=0.012)
            z += h
            k += 1
    roof_top = z2 + H2
    rise = 1.9
    cx = (sx0 + sx1) / 2
    for yy in (sy0, sy1 - T):
        prism(p, "DockPlaster", [(sx0, roof_top), (sx1, roof_top), (cx, roof_top + rise)], yy, yy + T)
    roof_y(p, sx0, sx1, sy0, sy1, roof_top, rise, rng, ov=0.45)
    # cranes: two jibs on the sea corners, the treadwheel crane in the middle of the sea edge
    jib_crane(p, -5.2, 11.4, 150, rng, H=5.0, reach=3.6, load="pallet", lift=1.4)
    jib_crane(p, 5.2, 11.4, 30, rng, H=5.0, reach=3.6, load="pallet", lift=2.2)
    treadwheel_crane(p, -0.9, 9.6, 90, rng)
    # heavy goods: a pile of cut blocks and a stack of trunks
    for i, (bx, by, bz, rot) in enumerate([(2.6, 8.3, 0, 3), (2.7, 9.3, 0, -2), (2.7, 8.8, 0.7, 6), (4.1, 8.4, 0, -4)]):
        stone_block(p, M((bx, by, DECK_Z + bz), (0, 0, rot)), rng, (1.3, 0.8, 0.7))
    for i in range(5):
        row = 0 if i < 3 else 1
        k = i if i < 3 else i - 3
        log(p, M((-3.8 + (k - (1 if row == 0 else 0.5)) * 0.0, 7.6 + (k - 1) * 0.5 + row * 0.25, DECK_Z + 0.24 + row * 0.42), (0, 0, 90 + (i - 2) * 2)), rng)
    for (bx, by) in ((-3.1, 7.6), (-4.5, 7.6)):
        p.box("DockTimber", (bx - 0.08, by - 0.9, DECK_Z), (bx + 0.08, by + 0.9, DECK_Z + 0.08))
    pallet(p, M((4.4, 10.3, DECK_Z), (0, 0, 2)), rng, "crates")
    pallet(p, M((3.0, 11.0, DECK_Z), (0, 0, -4)), rng, "barrels")
    pallet(p, M((-3.6, 10.2, DECK_Z), (0, 0, 6)), rng, "sacks")
    rope_coil(p, 1.2, 11.7, DECK_Z, rng)
    for (lx, ly) in ((x0 + 0.5, 6.5), (x1 - 0.5, 6.5)):
        lantern_post(p, lx, ly, DECK_Z)
    return finish(p, parent, rng)


def merge_into(p, q, shear=None):
    """Copy Part q into p (materials kept). shear(Vector) -> Vector moves vertices first."""
    if shear:
        for v in q.bm.verts:
            v.co = shear(v.co.copy())
    mats = q.mats
    p.add_bm(mats[0], q.bm, matfn=lambda f: mats[f.material_index])


def gable_hoist(p, m, rng, out=1.35, load_z=None):
    """Amsterdam-style hoist at the gable peak: a stout beam out over the front, a small pitched
    hood over it, a pulley block, rope down to a load. m: frame at the beam root on the outer
    wall face (beam points along -y)."""
    beam(p, "DockTimber", m @ Vector((0, 0.5, 0)), m @ Vector((0, -out, 0)), 0.22, 0.26)
    beam(p, "DockTimber", m @ Vector((0, 0.0, -1.0)), m @ Vector((0, -out * 0.55, -0.1)), 0.12, 0.14)
    # hood: two small boards in a ridge over the beam
    for side in (-1, 1):
        hm = m @ Matrix.Translation((0, 0, 0.42)) @ Matrix.Rotation(math.radians(-38 * side), 4, "Y")
        lo_x, hi_x = (0.0, 0.36) if side > 0 else (-0.36, 0.0)
        p.box("DockTimber", (lo_x, -out - 0.12, -0.015), (hi_x, 0.12, 0.015), m=hm)
    tip = m @ Vector((0, -out + 0.14, -0.16))
    p.box("DockTimber", (-0.08, -out + 0.06, -0.42), (0.08, -out + 0.22, -0.13), bevel=0.02, m=m)
    p.cyl("DockIron", 0.07, 0.05, segs=10, m=Matrix.Translation(tip + Vector((0, 0, -0.14))) @ (m.to_3x3().to_4x4())
          @ Matrix.Rotation(math.pi / 2, 4, "Y") @ Matrix.Translation((0, 0, -0.025)))
    z_load = load_z
    p.sweep("DockRope", [tip + Vector((0, 0, -0.3)), Vector((tip.x, tip.y, z_load + 1.2))], radius=0.014, segs=5)
    # the hauling rope runs back in through the attic door
    p.sweep("DockRope", [tip + Vector((0.06, 0, -0.3)), m @ Vector((0.25, 0.2, -1.3))], radius=0.012, segs=5)
    hanging_load(p, Vector((tip.x, tip.y, z_load + 1.25)), rng, "pallet")


def level5(parent, rng):
    """Merchant warehouse in the Amsterdam manner: four storeys with the gable to the sea,
    loading doors stacked up the front, a hoist beam under a little hood at the peak lifting
    goods straight into the upper floors, and the upper front leaning out a little (built
    'op de vlucht', so loads clear the wall). Keeps the level 4 cranes and the treadwheel."""
    p = Part("Level5_mesh")
    x0, x1, y0, y1 = -6.5, 6.5, 0.0, 13.5
    stone_quay(p, x0, x1, y0, y1, rng, steps_side=1)
    q = Part("_bldg")
    sx0, sx1, sy0, sy1 = -4.6, 4.6, 0.4, 7.6
    H1, H2, NUP = 3.6, 2.95, 3
    T = 0.6
    Lx, Ly = sx1 - sx0, sy1 - sy0 - 2 * T
    cxw = Lx / 2                                     # centre of a wall along its own x
    arches = [dict(x=cxw - 2.9, w=2.0, z0=0.0, h=3.1, arch=True), dict(x=cxw, w=2.4, z0=0.0, h=3.3, arch=True),
              dict(x=cxw + 2.9, w=2.0, z0=0.0, h=3.1, arch=True)]
    store_walls(q, sx0, sx1, sy0, sy1, H1, "DockQuay", rng, front_ops=arches,
                back_ops=[dict(x=cxw, w=2.2, z0=0.0, h=3.1, arch=True)],
                left_ops=[dict(x=x, w=0.6, z0=1.9, h=0.8) for x in (1.6, 3.0, 4.4)],
                right_ops=[dict(x=x, w=0.6, z0=1.9, h=0.8) for x in (1.6, 3.0, 4.4)],
                T=T, dressing="DockCutStone")
    m_front = M((sx1, sy1, DECK_Z), (0, 0, 180))
    for i, a in enumerate(arches):
        plank_door(q, m_front, a["x"], a["w"], 2.0, open_frac=(0.85 if i == 1 else 0.0), rng=rng)
        q.box("DockDoor", (a["x"] - a["w"] / 2, 0.17, 2.0), (a["x"] + a["w"] / 2, 0.2, 2.03), m=m_front)
    plank_door(q, M((sx0, sy0, DECK_Z)), cxw, 2.2, 2.0, open_frac=0.4, rng=rng)
    for mm in (M((sx0, sy1 - T, DECK_Z), (0, 0, -90)), M((sx1, sy0 + T, DECK_Z), (0, 0, 90))):
        for xx in (1.6, 3.0, 4.4):
            barred_window(q, mm, xx, 1.9, 0.6, 0.8)
    q.box("DockCutStone", (sx0 - 0.1, sy0 - 0.1, DECK_Z + H1), (sx1 + 0.1, sy1 + 0.1, DECK_Z + H1 + 0.18), bevel=0.02)
    z2 = DECK_Z + H1 + 0.18
    Hup = H2 * NUP
    # upper storeys: one tall plastered shell with openings floor by floor
    def floor_ops(xs, w, h, zoff=0.9):
        return [dict(x=x, w=w, z0=f * H2 + zoff, h=h) for f in range(NUP) for x in xs]
    # front: loading doors stacked in the middle, a window either side, on every floor
    front_ops = [dict(x=cxw, w=1.3, z0=f * H2 + 0.15, h=2.2) for f in range(NUP)] + floor_ops((cxw - 2.6, cxw + 2.6), 0.85, 1.35)
    mfu = M((sx1, sy1, z2), (0, 0, 180))
    rise = 3.4                                       # steep gable, as on the canal houses
    wall_multi(q, "DockPlaster", Lx, Hup, T, front_ops, mfu, gable=rise, rng=rng)
    wall_multi(q, "DockPlaster", Lx, Hup, T, floor_ops((cxw - 2.4, cxw, cxw + 2.4), 0.85, 1.35), M((sx0, sy0, z2)), gable=rise, rng=rng)
    for mm in (M((sx0, sy1 - T, z2), (0, 0, -90)), M((sx1, sy0 + T, z2), (0, 0, 90))):
        wall_multi(q, "DockPlaster", Ly, Hup, T, floor_ops((1.4, 3.0, 4.6), 0.75, 1.3), mm, rng=rng)
        for f in range(NUP):
            for x in (1.4, 3.0, 4.6):
                shutters(q, mm @ Matrix.Translation((0, 0, f * H2)), x, 0.9, 0.75, 1.3, rng)
    for f in range(NUP):
        fm = mfu @ Matrix.Translation((0, 0, f * H2))
        plank_door(q, fm, cxw, 1.3, 2.2, z0=0.15, open_frac=(0.9 if f == 1 else 0.0), rng=rng)
        for x in (cxw - 2.6, cxw + 2.6):
            shutters(q, fm, x, 0.9, 0.85, 1.35, rng)
        bm_ = M((sx0, sy0, z2 + f * H2))
        for x in (cxw - 2.4, cxw, cxw + 2.4):
            shutters(q, bm_, x, 0.9, 0.85, 1.35, rng)
        # a cut-stone floor band on the front between storeys
        if f > 0:
            q.box("DockCutStone", (sx0 - 0.05, sy1 - 0.02, z2 + f * H2 - 0.07), (sx1 + 0.05, sy1 + 0.05, z2 + f * H2 + 0.07))
    # attic loading door in the gable, under the hoist
    za = z2 + Hup
    q.box("DockInterior", (-0.6, sy1 - 0.01, za + 0.25), (0.6, sy1 + 0.02, za + 1.95))
    for side in (-1, 1):   # its two leaves standing open against the gable
        xx = side * (0.6 + 0.31)
        q.box("DockDoor", (xx - 0.3, sy1 + 0.02, za + 0.25), (xx + 0.3, sy1 + 0.06, za + 1.95))
    q.box("DockCutStone", (-0.72, sy1 - 0.02, za + 1.95), (0.72, sy1 + 0.06, za + 2.15), bevel=0.01)
    # quoins
    for (qx, qy, sx, sy) in ((sx0, sy0, 1, 1), (sx1, sy0, -1, 1), (sx0, sy1, 1, -1), (sx1, sy1, -1, -1)):
        z, k = z2, 0
        while z < z2 + Hup - 0.1:
            a, b = (0.5, 0.3) if k % 2 == 0 else (0.3, 0.5)
            q.box("DockCutStone", (min(qx - 0.03 * sx, qx + sx * a), min(qy - 0.03 * sy, qy + sy * b), z + 0.01),
                  (max(qx - 0.03 * sx, qx + sx * a), max(qy - 0.03 * sy, qy + sy * b), z + 0.31), bevel=0.012)
            z += 0.32
            k += 1
    roof_y(q, sx0, sx1, sy0, sy1, za, rise, rng, ov=0.4)
    # hoist beam at the gable peak
    gable_hoist(q, M((0, sy1, za + 2.55), (0, 0, 180)), rng, out=1.45, load_z=z2 + H2 * 1.35)
    # lean the upper storeys out towards the sea (a few cm per storey), and the roof with them
    lean = 0.014
    merge_into(p, q, shear=lambda v: Vector((v.x, v.y + (lean * (v.z - z2) if (v.z > z2 and v.y > sy0 + 0.5) else 0.0), v.z)))
    # cranes and goods on the quay
    jib_crane(p, -5.2, 12.4, 150, rng, H=5.0, reach=3.6, load="pallet", lift=1.4)
    jib_crane(p, 5.2, 12.4, 30, rng, H=5.0, reach=3.6, load=None)
    treadwheel_crane(p, -3.9, 10.2, 90, rng)
    for i, (bx, by, bz, rot) in enumerate([(3.0, 9.3, 0, 3), (3.1, 10.3, 0, -2), (3.1, 9.8, 0.7, 6)]):
        stone_block(p, M((bx, by, DECK_Z + bz), (0, 0, rot)), rng, (1.3, 0.8, 0.7))
    pallet(p, M((1.0, 9.0, DECK_Z), (0, 0, 2)), rng, "crates")
    pallet(p, M((4.6, 11.4, DECK_Z), (0, 0, -4)), rng, "barrels")
    pallet(p, M((0.8, 10.6, DECK_Z), (0, 0, 6)), rng, "sacks")
    rope_coil(p, 1.9, 12.7, DECK_Z, rng)
    for (lx, ly) in ((x0 + 0.5, 7.4), (x1 - 0.5, 7.4)):
        lantern_post(p, lx, ly, DECK_Z)
    return finish(p, parent, rng)


def wall_multi(p, slot, L, H, T, openings, m, gable=0.0, rng=None):
    """Wall with openings on several floors: built as horizontal bands, each band a wall()
    with the openings that fall inside it, so every opening gets reveals, sill and lintel."""
    zs = sorted({0.0, H} | {o["z0"] for o in openings} | {o["z0"] + o["h"] for o in openings})
    for za, zb in zip(zs, zs[1:]):
        if zb - za < 1e-4:
            continue
        ops = [dict(x=o["x"], w=o["w"], z0=0.0, h=zb - za) for o in openings
               if o["z0"] <= za + 1e-4 and o["z0"] + o["h"] >= zb - 1e-4]
        wall(p, slot, L, zb - za, T, ops, m @ Matrix.Translation((0, 0, za)))
        # sills and lintels in cut stone at the band edges
    for o in openings:
        mm = m
        l, r = o["x"] - o["w"] / 2, o["x"] + o["w"] / 2
        p.box("DockCutStone", (l - 0.1, -0.03, o["z0"] + o["h"]), (r + 0.1, 0.04, o["z0"] + o["h"] + 0.2), bevel=0.012, m=mm)
        if o["z0"] > 0.3 or o["h"] < 2.0:
            p.box("DockCutStone", (l - 0.06, -0.06, o["z0"] - 0.07), (r + 0.06, 0.1, o["z0"]), bevel=0.01, m=mm)
    if gable > 0:
        prism(p, slot, [(0, H), (L, H), (L / 2, H + gable)], 0, T, m)


LEVELS = [
    ("Level1", level1, "Landing store: timber pier head 6 x 7 m, rubble-stone store with a slate lean-to roof, a hand hoist (block and tackle). Built from hand-carried materials."),
    ("Level2", level2, "Dockhouse: timber pier head 8 x 8.5 m, stone store 5.2 x 4 m with an arched loading door and a terracotta roof, one timber jib crane with a hand winch."),
    ("Level3", level3, "Stone quay head 10 x 10 m with steps to the water; two-storey warehouse 7.6 x 5.2 m (stone below, plaster above, loft door and hoist beam); two jib cranes."),
    ("Level4", level4, "Stone quay head 13 x 12.5 m; three-arch warehouse 10.8 x 6.4 m with quoins; two jib cranes and a treadwheel crane for heavy goods (cut stone, tree trunks); lantern posts."),
    ("Level5", level5, "Merchant warehouse in the Amsterdam manner: stone quay head 13 x 13.5 m; four storeys, gable to the sea, loading doors stacked up the front, hoist beam under a hood at the gable peak lifting into the upper floors, upper front leaning out slightly; jib cranes and treadwheel crane kept."),
]


def build(only=None):
    register_slots()
    C.clear_scene()
    _tex_mats.clear()
    roots = []
    for name, fn, _ in LEVELS:
        if only and name not in only:
            continue
        rng = random.Random(sum(map(ord, name)) * 31 + 7)
        root = node(name)
        ob = fn(root, rng)
        print(name, "faces", len(ob.data.polygons), flush=True)
        bake_ao(ob, ground=False, dist=0.9, rays=16, strength=0.9, floor=0.35)
        roots.append(root)
    return roots


def export(roots, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for r in roots:
        for o in C._descendants(r):
            o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_apply=True, export_yup=True,
                              export_vertex_color="NAME", export_vertex_color_name="AO",
                              export_all_vertex_colors=False,
                              export_active_vertex_color_when_no_material=False,
                              export_image_format="JPEG", export_image_quality=80,
                              export_tangents=False)


ABOUT = ("Dockhouse, levels 1 to 5 (child nodes Level1..Level5; show one). Pivot: middle of the landward "
         "edge at SEA LEVEL; the pier head runs out to sea along -Z in Godot (+Y in Blender). Deck / quay top "
         f"at {DECK_Z} m above sea level; piles and quay walls reach {BED_Z} m. Slots listed under "
         "'textured_slots' carry image textures (colour, normal) from assets/textures (CC0) embedded in the "
         ".glb: keep the imported material, do not repaint with a flat colour. 'AO' contact shading in COLOR_0.")


def main():
    only = None
    if "--only" in sys.argv:
        only = sys.argv[sys.argv.index("--only") + 1].split(",")
    roots = build(only)
    path = os.path.join(OUT_DIR, "dockhouse.glb")
    export(roots, path)
    bpy.context.view_layer.update()
    ent = {
        "file": os.path.relpath(path, C.GODOT).replace(os.sep, "/"),
        "description": "Warehouse at the end of a dock or pier, with its own pier head or quay; five levels.",
        "slots": C.slots_of(roots),
        "file_kb": round(os.path.getsize(path) / 1024),
        "levels": {},
    }
    for (name, _, desc), r in zip([l for l in LEVELS if not only or l[0] in only], roots):
        ent["levels"][name] = {"description": desc, "size_m": C.describe([r]), "tris": C.tri_count([r])}
    # prop_kit.gd reads child nodes as "variants" and the overall size as "size_m"
    ent["variants"] = {k: {"size_m": v["size_m"], "tris": v["tris"]} for k, v in ent["levels"].items()}
    ent["size_m"] = C.describe(roots)
    data = {"about": ABOUT, "textured_slots": sorted(TEX.keys()),
            "texture_sources": {s: TEX[s][0] for s in TEX}, "groups": {GROUP: {"dockhouse": ent}}}
    with open(MANIFEST, "w") as f:
        json.dump(data, f, indent=1)
        f.write("\n")
    print("wrote", path, ent["file_kb"], "KB", {k: v["tris"] for k, v in ent["levels"].items()})


if __name__ == "__main__":
    main()
