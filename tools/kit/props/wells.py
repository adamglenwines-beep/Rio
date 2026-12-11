"""Borgo town centre: the well at the heart of every town, levels 1 to 5 (11 Dec 2026).

One model per level, each a single .glb holding BOTH the well / fountain AND the ground apron
right round it (the game lays the wider piazza paving itself):
  well_1  basic well on beaten earth: rough stone ring, forked posts, windlass, rope and bucket
  well_2  stone well-head: dressed drum, iron overthrow with pulley, bucket; rough stone paving
  well_3  small fountain: low round basin, square pillar with two iron spouts; stone flags
  well_4  carved fountain: octagonal panelled basin on a step, carved column with four spouts;
          cobbles inside a stone kerb ring
  well_5  ornate fountain: two scalloped tiers over a moulded round basin on two steps;
          chequered marble dais

Built with the "gozzo treatment" (see WELLS.md): image textures from the CC0 library in
assets/textures/, contact shading baked into the vertex colour "AO" (COLOR_0), chamfers and
real joints between stones.

Textures are NOT inside the .glb files. Each .glb points at shared .jpg files:
  godot/kit/props/wells/tex/        new for this pack (paving sets, marble, water ripples)
  godot/kit/props/harbour_tex/      QuayStone (dressed stone)            } already in the game,
  godot/kit/props/dockhouse/        DockTimber, DockRope, DockIron       } reused, cost nothing
  godot/textures/                   stone_wall (rubble), cobble (level 4 cobbles)
Blender cannot write a .glb with outside textures, so the script exports mesh only and then
writes the materials and packs the .glb itself (pack_glb below).

Pivot: centre of the well at ground level (z = 0). Front faces -Y in Blender (+Z in Godot).
Apron materials are named Paving_* so the game can swap in its parallax paving shader; their
UVs are flat, world-scale: u = x / tile + 0.5, v = y / tile + 0.5 (tile = metres per repeat).

Run:  python3 tools/kit/props/wells.py [--only well_3,well_5]
Writes godot/kit/props/wells/well_N.glb, godot/kit/props/wells/tex/*.jpg and
godot/data/kit_wells.json. New files only.
"""
import json
import math
import os
import random
import struct
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as C  # noqa: E402  (imports bpy first)
from common import M, Part, node, bake_ao  # noqa: E402
import bpy  # noqa: E402
import bmesh  # noqa: E402
import numpy as np  # noqa: E402
from mathutils import Matrix, Vector, noise  # noqa: E402
from PIL import Image  # noqa: E402

GROUP = "wells"
OUT_DIR = os.path.join(C.OUT_ROOT, GROUP)
TEX_OUT = os.path.join(OUT_DIR, "tex")
MANIFEST = os.path.join(C.GODOT, "data", "kit_wells.json")
TEXLIB = os.path.join(C.ROOT, "assets", "textures")
PI = math.pi

# ================================================================ materials and textures
# New texture files made for this pack: name -> (library set, saturation, tint, colour px).
# Each gets <name>_c.jpg (colour), _n.jpg (normal, 512), _r.jpg (roughness, 512) and, for paving,
# _h.jpg (height, 512: for the game's parallax shader; the .glb itself does not use it).
NEW_TEX = {
    "Paving_Earth":  ("Ground067",      0.55, (1.62, 1.56, 1.46), 1024),
    "Paving_Flags":  ("Bricks111B",     0.50, (1.50, 1.42, 1.28), 1024),
    "Paving_Marble": ("floor_tiles_06", 0.55, (1.62, 1.50, 1.38), 1024),
    "WellMarble":    ("Marble007",      0.40, (1.62, 1.62, 1.60), 512),
}
EXTRA_HEIGHT = {"Paving_Rough": "stone_wall"}     # height map for a set whose colour is reused

# material -> where its textures are (relative to godot/kit/props/wells/), linear colour factor,
# roughness factor, normal strength, metres per texture repeat, library set, UV style
MATS = {
    "Paving_Earth":  dict(c="tex/Paving_Earth_c.jpg", n="tex/Paving_Earth_n.jpg", r="tex/Paving_Earth_r.jpg",
                          tile=3.0, src="Ground067", uv="paving"),
    "Paving_Rough":  dict(c="../../../textures/stone_wall_c.jpg", n="../../../textures/stone_wall_n.jpg",
                          factor=(1.0, 0.98, 0.94), rough=0.92, tile=3.2, src="stone_wall", uv="paving"),
    "Paving_Flags":  dict(c="tex/Paving_Flags_c.jpg", n="tex/Paving_Flags_n.jpg", r="tex/Paving_Flags_r.jpg",
                          tile=3.2, src="Bricks111B", uv="paving"),
    "Paving_Cobble": dict(c="../../../textures/cobble.jpg", n="../../../textures/cobble_n.jpg",
                          factor=(1.0, 0.95, 0.86), rough=0.9, tile=3.333, src="cobblestone_floor_001", uv="paving"),
    "Paving_Marble": dict(c="tex/Paving_Marble_c.jpg", n="tex/Paving_Marble_n.jpg", r="tex/Paving_Marble_r.jpg",
                          tile=2.0, src="floor_tiles_06", uv="paving", nscale=0.6),
    "WellRubble":    dict(c="../harbour_tex/QuayStone_color.jpg", n="../harbour_tex/QuayStone_normal.jpg",
                          r="../harbour_tex/QuayStone_roughness.jpg", factor=(0.80, 0.66, 0.47), tile=1.1,
                          src="rock_face_03", uv="stone"),
    "WellStone":     dict(c="../harbour_tex/QuayStone_color.jpg", n="../harbour_tex/QuayStone_normal.jpg",
                          r="../harbour_tex/QuayStone_roughness.jpg", factor=(1.0, 0.87, 0.68), tile=1.5,
                          src="rock_face_03", uv="stone", nscale=0.7),
    "WellMarble":    dict(c="tex/WellMarble_c.jpg", n="tex/WellMarble_n.jpg", r="tex/WellMarble_r.jpg",
                          rmul=0.75, tile=1.4, src="Marble007", uv="stone", nscale=0.6),
    "WellTimber":    dict(c="../dockhouse/dockhouse_DockTimber_c.jpg", n="../dockhouse/dockhouse_DockTimber_n.jpg",
                          rough=0.8, tile=1.8, src="Planks012", uv="wood"),
    "WellRope":      dict(c="../dockhouse/dockhouse_DockRope_c.jpg", n="../dockhouse/dockhouse_DockRope_n.jpg",
                          rough=0.9, tile=0.25, src="Rope001", uv="stone"),
    "WellIron":      dict(c="../dockhouse/dockhouse_DockIron_c.jpg", n="../dockhouse/dockhouse_DockIron_n.jpg",
                          rough=0.55, metal=0.35, tile=0.9, src="Metal041B", uv="stone", nscale=0.6),
    "WellWater":     dict(n="tex/WellWater_n.jpg", factor=(0.115, 0.30, 0.33), rough=0.08, tile=0.9,
                          src="made by the script (ripples)", uv="stone", nscale=0.35),
    "WellWaterDark": dict(n="tex/WellWater_n.jpg", factor=(0.02, 0.05, 0.06), rough=0.1, tile=0.9,
                          src="made by the script (ripples)", uv="stone", nscale=0.3),
    "WellFall":      dict(factor=(0.50, 0.78, 0.80), rough=0.15, tile=1.0, src="flat colour (falling water)",
                          uv="stone"),
}
WOOD = {"WellTimber"}


def _save(arr, path, q):
    Image.fromarray((np.clip(arr, 0, 1) * 255 + 0.5).astype(np.uint8)).save(path, quality=q, optimize=True)


def make_textures():
    os.makedirs(TEX_OUT, exist_ok=True)
    for name, (folder, sat, tint, px) in NEW_TEX.items():
        src = os.path.join(TEXLIB, folder, folder + "_%s.jpg")
        a = np.asarray(Image.open(src % "color").convert("RGB").resize((px, px), Image.LANCZOS)).astype(np.float32) / 255
        lum = (a * np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)).sum(-1, keepdims=True)
        a = (lum + (a - lum) * sat) * np.array(tint, dtype=np.float32)
        if name == "Paving_Marble":            # a little less contrast between the light and dark squares
            a = 0.70 + (a - 0.70) * 0.80
        _save(a, os.path.join(TEX_OUT, name + "_c.jpg"), 84)
        half = min(512, px)
        Image.open(src % "normal").convert("RGB").resize((half, half), Image.LANCZOS).save(
            os.path.join(TEX_OUT, name + "_n.jpg"), quality=86, optimize=True)
        Image.open(src % "roughness").convert("L").resize((half, half), Image.LANCZOS).save(
            os.path.join(TEX_OUT, name + "_r.jpg"), quality=84, optimize=True)
        if name.startswith("Paving_"):
            Image.open(src % "height").convert("L").resize((512, 512), Image.LANCZOS).save(
                os.path.join(TEX_OUT, name + "_h.jpg"), quality=86, optimize=True)
    for name, folder in EXTRA_HEIGHT.items():
        Image.open(os.path.join(TEXLIB, folder, folder + "_height.jpg")).convert("L").resize(
            (512, 512), Image.LANCZOS).save(os.path.join(TEX_OUT, name + "_h.jpg"), quality=86, optimize=True)
    # water ripples: a small tileable normal map made from a sum of waves
    n = 256
    y, x = np.mgrid[0:n, 0:n].astype(np.float32) / n * 2 * PI
    rs = np.random.RandomState(7)
    h = np.zeros((n, n), np.float32)
    for _ in range(26):
        kx, ky = rs.randint(-7, 8), rs.randint(-7, 8)
        k = math.hypot(kx, ky)
        if k < 1.5:
            continue
        h += np.sin(kx * x + ky * y + rs.uniform(0, 2 * PI)) / k ** 1.2
    h /= np.abs(h).max()
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 14
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 14
    nz = 1 / np.sqrt(gx * gx + gy * gy + 1)
    nm = np.stack([-gx * nz * 0.5 + 0.5, gy * nz * 0.5 + 0.5, nz * 0.5 + 0.5], -1)
    _save(nm, os.path.join(TEX_OUT, "WellWater_n.jpg"), 88)


def register_slots():
    for s in MATS:
        C.COLOURS[s] = ((0.6, 0.6, 0.6), 0.8, {})


# ================================================================ small geometry helpers

def new_part(name):
    p = Part(name)
    p.bm.faces.layers.int.new("cyl")      # faces marked 1 get UVs wrapped round the centre axis
    return p


def put(p, mat, tmp, m=None, cyl=False):
    """Add a temporary bmesh (a closed solid: its normals are made to point outwards)."""
    bmesh.ops.remove_doubles(tmp, verts=tmp.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(tmp, faces=tmp.faces)
    start = len(p.bm.faces)
    p.add_bm(mat, tmp, m)
    if cyl:
        lay = p.bm.faces.layers.int["cyl"]
        for i, f in enumerate(p.bm.faces):
            if i >= start:
                f[lay] = 1


def lathe(p, mat, prof, segs=32, rfn=None, m=None, phase=0.0, cyl=True, solid=True):
    """Turn a profile [(r, z), ...] round the Z axis. Start and end the profile on the axis
    (r = 0) or close it, so the result is a solid. rfn(angle, r, z) -> new r (lobes, flutes)."""
    tmp = bmesh.new()
    cols = []
    for i in range(segs):
        a = phase + 2 * PI * i / segs
        cols.append([tmp.verts.new(((rfn(a, r, z) if rfn else r) * math.cos(a),
                                    (rfn(a, r, z) if rfn else r) * math.sin(a), z)) for r, z in prof])
    for i in range(segs):
        c0, c1 = cols[i], cols[(i + 1) % segs]
        for j in range(len(prof) - 1):
            try:
                tmp.faces.new((c0[j], c1[j], c1[j + 1], c0[j + 1]))
            except ValueError:
                pass
    if not solid:
        bmesh.ops.remove_doubles(tmp, verts=tmp.verts, dist=1e-5)
        start = len(p.bm.faces)
        p.add_bm(mat, tmp, m)
        if cyl:
            lay = p.bm.faces.layers.int["cyl"]
            for i, f in enumerate(p.bm.faces):
                if i >= start:
                    f[lay] = 1
        return
    put(p, mat, tmp, m, cyl)


def arc_block(p, mat, r0, r1, z0, z1, a0, a1, bev=0.015, joint=0.012, step=0.16, m=None, rng=None, wob=0.0):
    """One curved stone of a ring: inner radius r0, outer r1, between angles a0 and a1. Edges are
    chamfered and the two ends are drawn in a little, so the joints between stones are real."""
    b = min(bev, (r1 - r0) * 0.3, (z1 - z0) * 0.3)
    prof = [(r0 + b, z0), (r1 - b, z0), (r1, z0 + b), (r1, z1 - b), (r1 - b, z1), (r0 + b, z1), (r0, z1 - b), (r0, z0 + b)]
    rc, zc = (r0 + r1) / 2, (z0 + z1) / 2
    g = joint * 0.35 / r1
    d = joint / r1
    n = max(1, int(math.ceil((a1 - a0) * r1 / step)))
    angs = [a0 + g] + [a0 + g + d + (a1 - a0 - 2 * g - 2 * d) * i / n for i in range(n + 1)] + [a1 - g]
    dz = rng.uniform(-wob, wob) if rng else 0.0
    dr = rng.uniform(-wob, wob) if rng else 0.0
    tmp = bmesh.new()
    rings = []
    for k, a in enumerate(angs):
        end = k == 0 or k == len(angs) - 1
        ring = []
        for (r, z) in prof:
            if end:
                r += (rc - r) / max(abs(rc - r), 1e-6) * min(joint, abs(rc - r) * 0.5)
                z += (zc - z) / max(abs(zc - z), 1e-6) * min(joint, abs(zc - z) * 0.5)
            if z > zc:
                z += dz
            if r > rc:
                r += dr
            ring.append(tmp.verts.new((r * math.cos(a), r * math.sin(a), z)))
        rings.append(ring)
    np_ = len(prof)
    for k in range(len(rings) - 1):
        for j in range(np_):
            tmp.faces.new((rings[k][j], rings[k][(j + 1) % np_], rings[k + 1][(j + 1) % np_], rings[k + 1][j]))
    tmp.faces.new(rings[0])
    tmp.faces.new(list(reversed(rings[-1])))
    put(p, mat, tmp, m, cyl=True)


def course(p, mat, r0, r1, z0, z1, n, rng, phase=0.0, tone=0.07, **kw):
    """A full ring of n curved stones, each a slightly different shade."""
    for i in range(n):
        p.tone = 1.0 + rng.uniform(-tone, tone)
        arc_block(p, mat, r0, r1, z0, z1, phase + 2 * PI * i / n, phase + 2 * PI * (i + 1) / n, rng=rng, **kw)
    p.tone = None


def octr(a, phase=PI / 8):
    """Radius of a regular octagon (corner radius 1) in direction a; corners at phase + k*45 deg."""
    t = (a - phase) % (PI / 4)
    return math.cos(PI / 8) / math.cos(t - PI / 8)


def disc(p, mat, radii, z, segs=48, shape=None, zfn=None, skirt=None, centre=True, cyl=False):
    """Flat polar sheet facing up. radii: ring radii, inner to outer. shape(a) scales the radius
    (outer rings most). zfn(x, y) adds height (ripples). skirt=(extra radius, z): a last ring
    turned down into the ground so the edge of an apron is hidden."""
    tmp = bmesh.new()
    rmax = radii[-1]
    rings = []
    rr = list(radii)
    for r in rr:
        ring = []
        for i in range(segs):
            a = 2 * PI * i / segs
            s = 1.0 + ((shape(a) - 1.0) * (r / rmax) ** 2 if shape else 0.0)
            x, y = r * s * math.cos(a), r * s * math.sin(a)
            ring.append(tmp.verts.new((x, y, z + (zfn(x, y) if zfn else 0.0))))
        rings.append(ring)
    if skirt:
        ring = []
        for i in range(segs):
            a = 2 * PI * i / segs
            s = shape(a) if shape else 1.0
            r = rmax * s + skirt[0]
            ring.append(tmp.verts.new((r * math.cos(a), r * math.sin(a), skirt[1])))
        rings.append(ring)
    for k in range(len(rings) - 1):
        for i in range(segs):
            j = (i + 1) % segs
            tmp.faces.new((rings[k][i], rings[k][j], rings[k + 1][j], rings[k + 1][i]))
    if centre:
        c = tmp.verts.new((0, 0, z + (zfn(0, 0) if zfn else 0.0)))
        for i in range(segs):
            tmp.faces.new((c, rings[0][i], rings[0][(i + 1) % segs]))
    start = len(p.bm.faces)
    p.add_bm(mat, tmp)
    if cyl:
        lay = p.bm.faces.layers.int["cyl"]
        for i, f in enumerate(p.bm.faces):
            if i >= start:
                f[lay] = 1


def rod(p, mat, a, b, r, segs=8, r2=None):
    a, b = Vector(a), Vector(b)
    d = b - a
    q = d.normalized().to_track_quat("Z", "Y")
    p.cyl(mat, r, d.length, segs=segs, m=Matrix.Translation(a) @ q.to_matrix().to_4x4(), r2=r2)


def flat_profile(w, t):
    return [(-w / 2, -t / 2), (w / 2, -t / 2), (w / 2, t / 2), (-w / 2, t / 2)]


def ripples(points, amp=0.005, wave=0.22, fade=3.0):
    """Height function: rings spreading from each point where water lands."""
    def f(x, y):
        h = 0.0
        for (px, py) in points:
            d = math.hypot(x - px, y - py)
            h += amp * math.cos(2 * PI * d / wave) * math.exp(-fade * d)
        return h
    return f


def stream(p, start, out_dir, reach, z_end, r=0.012, n=9, v0=0.0):
    """A thin falling stream of water from a spout: leaves `start` going along out_dir (unit, flat)
    and lands `reach` further out at height z_end."""
    sx, sy, sz = start
    pts = []
    for i in range(n + 1):
        t = i / n
        pts.append((sx + out_dir[0] * reach * t, sy + out_dir[1] * reach * t,
                    sz + v0 * t - (sz + v0 - z_end) * t * t))
    def prof(t):
        w, th = r * (1.8 - 0.4 * t), r * 0.45
        return [(th, 0), (0, w), (-th, 0), (0, -w)]
    p.sweep("WellFall", pts, profile=prof, up=(out_dir[0], out_dir[1], 0.3))
    return (pts[-1][0], pts[-1][1])


def bucket(p, m, hoops="WellIron", bail=True):
    """Staved wooden bucket, 0.33 m across the top, 0.28 m high, origin at the middle of its base."""
    def staves(a, r, z):
        return r * (1.0 - 0.018 * (0.5 + 0.5 * math.cos(a * 12)) ** 6) if r > 0.05 else r
    lathe(p, "WellTimber", [(0, 0), (0.13, 0), (0.165, 0.28), (0.150, 0.28), (0.120, 0.03), (0, 0.03)],
          segs=24, m=m, rfn=staves, cyl=False)
    for z in (0.055, 0.205):
        r = 0.13 + 0.035 * z / 0.28 + 0.002
        lathe(p, hoops, [(r - 0.004, z - 0.014), (r + 0.005, z - 0.014), (r + 0.006, z + 0.014), (r - 0.003, z + 0.014),
                         (r - 0.004, z - 0.014)], segs=16, m=m, cyl=False)
    if bail:
        pts = [(0.165 * math.cos(t), 0, 0.26 + 0.20 * math.sin(t)) for t in [PI * i / 10 for i in range(11)]]
        p.sweep("WellIron", pts, radius=0.007, segs=5, m=m)


# ================================================================ UVs, smoothing, finishing

def uv_map(ob, rng):
    me = ob.data
    bm = bmesh.new()
    bm.from_mesh(me)
    uvl = bm.loops.layers.uv.active or bm.loops.layers.uv.new("UVMap")
    cyl = bm.faces.layers.int.get("cyl")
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
        rref = max(math.hypot(v.co.x, v.co.y) for v in vs)
        u0, v0 = rng.random(), rng.random()
        for f in island:
            slot = names[f.material_index]
            spec = MATS[slot]
            tile = spec["tile"]
            n = f.normal
            if spec["uv"] == "paving":
                for l in f.loops:
                    l[uvl].uv = (l.vert.co.x / tile + 0.5, l.vert.co.y / tile + 0.5)
                continue
            if cyl is not None and f[cyl] and abs(n.z) < 0.8:
                k = max(1, round(2 * PI * rref / tile))
                angs = [math.atan2(l.vert.co.y, l.vert.co.x) for l in f.loops]
                if max(angs) - min(angs) > PI:
                    angs = [a + 2 * PI if a < 0 else a for a in angs]
                for l, a in zip(f.loops, angs):
                    l[uvl].uv = (a / (2 * PI) * k + u0, l.vert.co.z / tile + v0)
                continue
            ax = max(range(3), key=lambda i: abs(n[i]))
            others = [i for i in range(3) if i != ax]
            if slot in WOOD:
                ua = max(others, key=lambda i: ext[i])
                va = [i for i in others if i != ua][0]
            elif ax == 2:
                ua, va = others
            else:
                ua, va = others[0], 2
            for l in f.loops:
                l[uvl].uv = (l.vert.co[ua] / tile + u0, l.vert.co[va] / tile + v0)
    lim = math.radians(38)
    for f in bm.faces:
        f.smooth = True
    for e in bm.edges:
        e.smooth = len(e.link_faces) == 2 and e.calc_face_angle(0.0) < lim
    bm.to_mesh(me)
    bm.free()
    a = me.attributes.get("cyl")
    if a is not None:
        me.attributes.remove(a)


def finish(p, parent, rng):
    ob = p.finish(parent)
    uv_map(ob, rng)
    return ob


# ================================================================ level 1: basic well on beaten earth

def well_1(parent, rng):
    p = new_part("well_1")

    def edge(a):
        return 1.0 + 0.10 * noise.noise(Vector((math.cos(a) * 1.3, math.sin(a) * 1.3, 3.1))) \
            + 0.05 * noise.noise(Vector((math.cos(a) * 3.1, math.sin(a) * 3.1, 7.7)))
    disc(p, "Paving_Earth", [0.4, 0.62, 0.74, 0.86, 1.05, 1.35, 1.75, 2.2, 2.65], 0.03, segs=40, shape=edge,
         skirt=(0.12, -0.05),
         zfn=lambda x, y: 0.012 * noise.noise(Vector((x * 0.9, y * 0.9, 0.0))))
    # rough ring: three uneven courses of field stones
    z = 0.02
    for c, (n, h) in enumerate([(10, 0.22), (11, 0.20), (10, 0.17)]):
        ph = rng.uniform(0, 1)
        for i in range(n):
            a = 2 * PI * (i + ph) / n
            L = 2 * PI * 0.58 / n * rng.uniform(0.9, 1.04)
            hh = h * rng.uniform(0.82, 1.12)
            dp = rng.uniform(0.25, 0.31)
            p.tone = rng.uniform(0.9, 1.08)
            p.rbox("WellRubble", (dp, L, hh), rng, bevel=0.035, jitter=0.03, cuts=1,
                   m=M((0.585 * math.cos(a), 0.585 * math.sin(a), z + rng.uniform(-0.01, 0.01)),
                       (rng.uniform(-3, 3), rng.uniform(-3, 3), math.degrees(a) + rng.uniform(-6, 6))))
        z += h - 0.012
    p.tone = None
    top = z
    # inside: a dark lining and the water far down
    lathe(p, "WellRubble", [(0.47, 0.03), (0.47, top - 0.05)], segs=20, solid=False)
    for f in list(p.bm.faces)[-20:]:
        f.normal_flip()
    disc(p, "WellWaterDark", [0.2, 0.47], 0.16, segs=20)
    # a few flat stones to stand on, trodden into the earth
    for (x, y, s, r) in [(0.25, -1.05, (0.62, 0.42, 0.07), 12), (-0.5, -1.0, (0.4, 0.34, 0.06), -30),
                         (0.95, -0.55, (0.36, 0.3, 0.06), 50), (-1.05, 0.2, (0.42, 0.3, 0.05), 80)]:
        p.tone = rng.uniform(0.92, 1.06)
        p.rbox("WellRubble", s, rng, bevel=0.025, jitter=0.02, cuts=1, m=M((x, y, 0.015), (0, 0, r)))
    p.tone = None
    # two forked posts
    for sx in (-1, 1):
        x0 = sx * 1.0
        lean = sx * 0.035
        path = [(x0 + lean * t + 0.012 * math.sin(t * 7 + sx), 0.01 * math.sin(t * 5), 1.52 * t - 0.02) for t in
                [i / 6 for i in range(7)]]
        p.sweep("WellTimber", path, radius=lambda t: 0.075 - 0.02 * t, segs=8)
        tx, tz = path[-1][0], path[-1][2]
        for sy in (-1, 1):
            p.sweep("WellTimber", [(tx, 0, tz - 0.12), (tx + 0.005, sy * 0.075, tz + 0.04), (tx + 0.01, sy * 0.115, tz + 0.2),
                                   (tx + 0.01, sy * 0.13, tz + 0.33)], radius=lambda t: 0.05 - 0.012 * t, segs=7)
    # the windlass: a pole lying in the forks, with a crank
    barz = 1.62
    rod(p, "WellTimber", (-1.22, 0, barz), (1.25, 0, barz), 0.048, segs=10)
    p.sweep("WellTimber", [(1.25, 0, barz), (1.31, 0, barz), (1.32, 0.02, barz - 0.26), (1.33, 0.02, barz - 0.27),
                           (1.56, 0.02, barz - 0.27)], radius=0.022, segs=6)
    # rope wound on the pole, then down to the bucket
    helix = []
    for i in range(61):
        t = i / 60
        a = t * 2 * PI * 7 + PI / 2
        helix.append((-0.11 + 0.2 * t, 0.06 * math.cos(a), barz + 0.06 * math.sin(a)))
    p.sweep("WellRope", helix, radius=0.013, segs=5)
    bz = 0.70
    p.sweep("WellRope", [helix[-1], (0.10, -0.06, barz - 0.02), (0.05, -0.03, barz - 0.25), (0.0, 0.0, bz + 0.47)],
            radius=0.012, segs=5)
    p.sphere("WellRope", 0.026, segs=6, rings=4, m=M((0, 0, bz + 0.46)))
    bucket(p, M((0, 0, bz), (0, 0, 20)), hoops="WellRope")
    # a second bucket standing on the ground
    bucket(p, M((1.2, -0.85, 0.03), (0, 4, 65)), hoops="WellRope")
    return finish(p, parent, rng)


# ================================================================ level 2: stone well-head

def well_2(parent, rng):
    p = new_part("well_2")

    def edge(a):
        return 1.0 + 0.06 * noise.noise(Vector((math.cos(a) * 1.6, math.sin(a) * 1.6, 9.3))) \
            + 0.035 * math.cos(a * 7 + 1.0)
    disc(p, "Paving_Rough", [0.5, 0.9, 1.0, 1.15, 1.4, 1.8, 2.25, 2.7], 0.03, segs=40, shape=edge, skirt=(0.1, -0.05))
    # base slab, two courses of the drum, moulded coping
    course(p, "WellStone", 0.42, 0.86, 0.0, 0.13, 7, rng, phase=0.2, bev=0.02, wob=0.004)
    course(p, "WellStone", 0.42, 0.62, 0.13, 0.50, 6, rng, phase=0.0, wob=0.003)
    course(p, "WellStone", 0.42, 0.62, 0.50, 0.84, 6, rng, phase=PI / 6, wob=0.003)
    course(p, "WellStone", 0.40, 0.68, 0.84, 0.97, 8, rng, phase=0.1, bev=0.03, wob=0.003)
    disc(p, "WellWaterDark", [0.2, 0.42], 0.34, segs=20)
    # worn hollow where the buckets are set down: a small stone trough beside the well
    p.tone = 0.97
    p.box("WellStone", (0.95, -0.55, 0.02), (1.75, -0.13, 0.36), bevel=0.03)
    p.tone = None
    p.box("WellWaterDark", (1.03, -0.47, 0.30), (1.67, -0.21, 0.37))
    # iron overthrow: two flat bars rising from the coping, joined by a round arch
    R, ZS = 0.52, 1.72
    prof = flat_profile(0.05, 0.022)
    path = [(-R, 0, 0.95), (-R, 0, ZS)] + [(-R * math.cos(t), 0, ZS + R * math.sin(t)) for t in
                                           [PI * i / 16 for i in range(1, 16)]] + [(R, 0, ZS), (R, 0, 0.95)]
    p.sweep("WellIron", path, profile=prof, up=(0, 1, 0))
    for sx in (-1, 1):                       # feet and scrolls
        p.box("WellIron", (sx * R - 0.05, -0.04, 0.965), (sx * R + 0.05, 0.04, 0.985))
        sp = []
        for i in range(29):
            t = i / 28
            a = -PI / 2 + t * 2 * PI * 1.6
            rr = 0.15 * (1 - t) + 0.02
            sp.append((sx * (R - 0.165 + rr * math.cos(a) * 1.0), 0, ZS - 0.02 + 0.165 + rr * math.sin(a)))
        p.sweep("WellIron", sp, radius=0.011, segs=5)
        sp2 = []
        for i in range(21):
            t = i / 20
            a = PI / 2 - t * 2 * PI * 1.25
            rr = 0.085 * (1 - t) + 0.015
            sp2.append((sx * (R - 0.10 + rr * math.cos(a)), 0, ZS - 0.22 - 0.1 + rr * math.sin(a)))
        p.sweep("WellIron", sp2, radius=0.009, segs=5)
    # finial on top of the arch
    lathe(p, "WellIron", [(0, ZS + R), (0.03, ZS + R + 0.01), (0.012, ZS + R + 0.05), (0.035, ZS + R + 0.10),
                          (0.02, ZS + R + 0.15), (0, ZS + R + 0.24)], segs=8, cyl=False)
    # pulley hanging from the arch
    pz = ZS + R - 0.30
    rod(p, "WellIron", (0, 0, ZS + R - 0.01), (0, 0, pz + 0.10), 0.009, segs=6)
    for sy in (-1, 1):
        p.box("WellIron", (-0.016, sy * 0.028 - 0.004, pz - 0.02), (0.016, sy * 0.028 + 0.004, pz + 0.12))
    p.box("WellIron", (-0.016, -0.03, pz + 0.10), (0.016, 0.03, pz + 0.12))
    wheel = [(0, -0.02), (0.085, -0.02), (0.095, -0.012), (0.078, 0.0), (0.095, 0.012), (0.085, 0.02), (0, 0.02)]
    lathe(p, "WellTimber", wheel, segs=16, m=M((0, 0, pz), (90, 0, 0)), cyl=False)
    rod(p, "WellIron", (0, -0.035, pz), (0, 0.035, pz), 0.008, segs=6)
    # rope: from the bucket up over the pulley and down to a cleat on the right-hand bar
    bz = 1.08
    rp = [(-0.085, 0, bz + 0.47), (-0.085, 0, pz)] + \
         [(0.085 * math.cos(t), 0, pz + 0.085 * math.sin(t)) for t in [PI - PI * i / 8 for i in range(1, 8)]] + \
         [(0.085, 0, pz), (0.30, -0.02, 1.62), (R - 0.03, -0.03, 1.32)]
    p.sweep("WellRope", rp, radius=0.011, segs=5)
    p.sphere("WellRope", 0.024, segs=6, rings=4, m=M((-0.085, 0, bz + 0.46)))
    rod(p, "WellIron", (R - 0.02, -0.07, 1.36), (R - 0.02, -0.07, 1.20), 0.008, segs=5)
    rod(p, "WellIron", (R, -0.01, 1.28), (R - 0.02, -0.075, 1.28), 0.008, segs=5)
    coil = []
    for i in range(37):
        t = i / 36
        a = t * 2 * PI * 4
        coil.append((R - 0.02 + 0.022 * math.cos(a), -0.07 + 0.022 * math.sin(a), 1.32 - 0.07 * t))
    p.sweep("WellRope", coil, radius=0.010, segs=5)
    p.sweep("WellRope", [coil[-1], (R - 0.01, -0.10, 1.15), (R + 0.0, -0.11, 1.02)], radius=0.010, segs=5)
    bucket(p, M((-0.085, 0, bz), (0, 0, 35)))
    return finish(p, parent, rng)


# ================================================================ level 3: small fountain

def well_3(parent, rng):
    p = new_part("well_3")
    disc(p, "Paving_Flags", [1.0, 1.28, 1.36, 1.5, 1.75, 2.1, 2.5, 2.9], 0.03, segs=48, skirt=(0.08, -0.05))
    # basin: wall of curved stones with an overhanging coping
    course(p, "WellStone", 1.00, 1.24, 0.0, 0.40, 9, rng, phase=0.0, wob=0.003)
    course(p, "WellStone", 0.96, 1.31, 0.40, 0.52, 12, rng, phase=0.15, bev=0.028, wob=0.003)
    # pillar in the middle
    p.tone = 0.97
    p.box("WellStone", (-0.30, -0.30, 0.05), (0.30, 0.30, 0.56), bevel=0.025)
    p.tone = 1.03
    p.box("WellStone", (-0.25, -0.25, 0.56), (0.25, 0.25, 0.64), bevel=0.03)
    p.tone = 1.0
    p.box("WellStone", (-0.19, -0.19, 0.64), (0.19, 0.19, 1.50), bevel=0.02)
    p.tone = 1.04
    p.box("WellStone", (-0.27, -0.27, 1.50), (0.27, 0.27, 1.60), bevel=0.03)
    p.tone = 1.0
    lathe(p, "WellStone", [(0, 1.60), (0.22, 1.60), (0.20, 1.64), (0.055, 1.84), (0, 1.84)], segs=4, phase=PI / 4,
          cyl=False)
    p.sphere("WellStone", 0.085, segs=10, rings=6, m=M((0, 0, 1.90)))
    p.tone = None
    lands = []
    for sx in (-1, 1):
        # carved boss, iron pipe, stream
        lathe(p, "WellStone", [(0, 0), (0.10, 0), (0.10, 0.012), (0.075, 0.035), (0.03, 0.045), (0, 0.045)], segs=12,
              m=M((sx * 0.19, 0, 1.16), (0, sx * 90, 0)), cyl=False)
        pipe = [(sx * 0.21, 0, 1.16), (sx * 0.36, 0, 1.17), (sx * 0.44, 0, 1.15), (sx * 0.47, 0, 1.10)]
        p.sweep("WellIron", pipe, radius=0.017, segs=6)
        lands.append(stream(p, (sx * 0.47, 0, 1.105), (sx, 0), 0.16, 0.37, r=0.011))
    disc(p, "WellWater", [0.3 + 0.05 * i for i in range(15)], 0.37, segs=40, zfn=ripples(lands), cyl=False)
    return finish(p, parent, rng)


# ================================================================ level 4: carved octagonal fountain

def well_4(parent, rng):
    p = new_part("well_4")
    PH = PI / 8                               # corners at 22.5 degrees: a flat side faces the front
    disc(p, "Paving_Cobble", [1.85, 1.98, 2.1, 2.3, 2.55, 2.76], 0.05, segs=48, centre=False)
    course(p, "WellStone", 2.74, 3.0, -0.06, 0.11, 22, rng, phase=0.07, bev=0.022, wob=0.003)
    # the step
    lathe(p, "WellStone", [(0, 0.0), (1.98, 0.0), (1.98, 0.17), (1.955, 0.195), (0, 0.195)], segs=8, phase=PH, cyl=False)
    # basin: plinth, wall, coping, hollow inside
    Z0 = 0.195
    prof = [(0, Z0), (1.60, Z0), (1.60, Z0 + 0.10), (1.575, Z0 + 0.125), (1.52, Z0 + 0.15), (1.50, Z0 + 0.19),
            (1.50, Z0 + 0.60), (1.52, Z0 + 0.63), (1.60, Z0 + 0.655), (1.62, Z0 + 0.68), (1.62, Z0 + 0.74),
            (1.60, Z0 + 0.76), (1.36, Z0 + 0.76), (1.34, Z0 + 0.74), (1.34, Z0 + 0.20), (0, Z0 + 0.20)]
    lathe(p, "WellStone", prof, segs=8, phase=PH, cyl=False)
    top = Z0 + 0.76
    ap = 1.50 * math.cos(PI / 8)
    side = 2 * 1.50 * math.sin(PI / 8)
    for k in range(8):
        a = PH + k * PI / 4
        # corner pier with a little pyramid cap
        cx, cy = 1.555 * math.cos(a), 1.555 * math.sin(a)
        mt = M((cx, cy, 0), (0, 0, math.degrees(a)))
        p.tone = 1.04
        p.box("WellStone", (-0.105, -0.115, Z0), (0.105, 0.115, top + 0.035), bevel=0.014, m=mt)
        lathe(p, "WellStone", [(0, 0), (0.135, 0), (0.135, 0.03), (0.04, 0.10), (0, 0.10)], segs=4, phase=PI / 4,
              m=M((cx, cy, top + 0.035), (0, 0, math.degrees(a))), cyl=False)
        # raised panel on each side, with a diamond boss
        am = a + PI / 8
        mp = M((ap * math.cos(am), ap * math.sin(am), Z0 + 0.395), (0, 0, math.degrees(am)))
        p.tone = 1.05
        p.box("WellStone", (-0.012, -side * 0.33, -0.15), (0.03, side * 0.33, 0.15), bevel=0.02, m=mp)
        p.tone = 0.98
        lathe(p, "WellStone", [(0, 0), (0.105, 0), (0.09, 0.012), (0.03, 0.04), (0, 0.045)], segs=4,
              m=mp @ M((0.03, 0, 0), (0, 90, 0)), cyl=False)
    p.tone = None
    # column: octagonal base, turned shaft, cap and finial
    lathe(p, "WellStone", [(0, 0.38), (0.40, 0.38), (0.40, 1.02), (0.385, 1.04), (0.33, 1.06), (0.30, 1.10), (0, 1.10)],
          segs=8, phase=PH, cyl=False)
    shaft = [(0, 1.10), (0.27, 1.10), (0.29, 1.13), (0.27, 1.16), (0.22, 1.18), (0.20, 1.22), (0.235, 1.30),
             (0.265, 1.42), (0.26, 1.54), (0.21, 1.68), (0.155, 1.80), (0.135, 1.92), (0.15, 1.96), (0.19, 1.985),
             (0.15, 2.01), (0.16, 2.04), (0.25, 2.09), (0.26, 2.13), (0, 2.13)]
    lathe(p, "WellStone", shaft, segs=20)

    def cone(a, r, z):
        return r * (1.0 + 0.07 * math.cos(a * 8) * (1 if r > 0.03 else 0))
    lathe(p, "WellStone", [(0, 2.13), (0.10, 2.13), (0.07, 2.17), (0.11, 2.22), (0.14, 2.30), (0.12, 2.40),
                           (0.06, 2.50), (0, 2.54)], segs=16, rfn=cone)
    lands = []
    for k in range(4):
        a = k * PI / 2
        ca, sa = math.cos(a), math.sin(a)
        lathe(p, "WellStone", [(0, 0), (0.085, 0), (0.085, 0.015), (0.06, 0.04), (0.025, 0.05), (0, 0.05)], segs=10,
              m=M((0.25 * ca, 0.25 * sa, 1.48), (0, 90, math.degrees(a))), cyl=False)
        pipe = [(0.27 * ca, 0.27 * sa, 1.48), (0.43 * ca, 0.43 * sa, 1.49), (0.51 * ca, 0.51 * sa, 1.47),
                (0.54 * ca, 0.54 * sa, 1.42)]
        p.sweep("WellIron", pipe, radius=0.018, segs=6)
        lands.append(stream(p, (0.54 * ca, 0.54 * sa, 1.425), (ca, sa), 0.24, Z0 + 0.66, r=0.012))
    wz = Z0 + 0.66
    disc(p, "WellWater", [0.30 + 1.04 * i / 17 for i in range(18)], wz, segs=48,
         shape=lambda a: octr(a, PH), zfn=ripples(lands), centre=False)
    return finish(p, parent, rng)


# ================================================================ level 5: ornate two-tier fountain

def scallop(r_from, r_to, lobes=8, amp=0.10, phase=0.0):
    def f(a, r, z):
        if r <= r_from:
            return r
        w = min(1.0, (r - r_from) / (r_to - r_from))
        return r * (1.0 + amp * w * w * (abs(math.cos((a - phase) * lobes / 2)) ** 1.4 - 0.45))
    return f


def well_5(parent, rng):
    p = new_part("well_5")
    # marble dais, one low step up from the piazza
    disc(p, "Paving_Marble", [2.2, 2.34, 2.46, 2.7, 3.0], 0.14, segs=48, centre=False)
    course(p, "WellMarble", 2.98, 3.26, -0.06, 0.14, 24, rng, phase=0.05, bev=0.03, tone=0.04, wob=0.002)
    # two round steps
    course(p, "WellStone", 1.82, 2.34, 0.14, 0.30, 18, rng, phase=0.0, bev=0.022, tone=0.05, wob=0.002)
    course(p, "WellStone", 1.47, 1.98, 0.30, 0.46, 15, rng, phase=0.11, bev=0.022, tone=0.05, wob=0.002)
    # lower basin: foot moulding, gadrooned belly, rolled rim, hollow inside
    Z0 = 0.46

    def gad(a, r, z):
        if 0.60 < z < 0.92 and r > 1.4:
            w = math.sin(PI * (z - 0.60) / 0.32)
            return r + 0.028 * w * abs(math.cos(a * 14))
        return r
    prof = [(0, Z0), (1.650, Z0), (1.670, Z0 + 0.03), (1.650, Z0 + 0.07), (1.580, Z0 + 0.09), (1.540, Z0 + 0.12),
            (1.545, Z0 + 0.15), (1.590, Z0 + 0.20), (1.645, Z0 + 0.28), (1.670, Z0 + 0.36), (1.665, Z0 + 0.42),
            (1.630, Z0 + 0.46), (1.635, Z0 + 0.485), (1.710, Z0 + 0.50), (1.745, Z0 + 0.525), (1.745, Z0 + 0.555),
            (1.710, Z0 + 0.58), (1.510, Z0 + 0.58), (1.475, Z0 + 0.555), (1.450, Z0 + 0.18), (0, Z0 + 0.16)]
    lathe(p, "WellMarble", prof, segs=56, rfn=gad)
    wz0 = Z0 + 0.50
    # pedestal up to the middle bowl
    ped = [(0, 0.60), (0.36, 0.60), (0.36, 1.00), (0.38, 1.03), (0.34, 1.07), (0.27, 1.10), (0.24, 1.16),
           (0.285, 1.26), (0.30, 1.36), (0.25, 1.50), (0.17, 1.60), (0.15, 1.66), (0.19, 1.70), (0.16, 1.73), (0, 1.73)]
    lathe(p, "WellMarble", ped, segs=24)
    # middle bowl, eight lobes
    R1 = 0.98
    bowl1 = [(0, 1.70), (0.16, 1.70), (0.34, 1.73), (0.60, 1.79), (0.84, 1.88), (R1 - 0.02, 1.955), (R1, 1.985),
             (R1 - 0.015, 2.01), (R1 - 0.06, 2.01), (R1 - 0.09, 1.985), (0.62, 1.90), (0.3, 1.86), (0, 1.855)]
    sc1 = scallop(0.45, R1, amp=0.13)
    lathe(p, "WellMarble", bowl1, segs=64, rfn=sc1)
    wz1 = 1.975
    # upper stem and top bowl
    stem = [(0, 1.85), (0.17, 1.85), (0.19, 1.99), (0.15, 2.03), (0.12, 2.08), (0.15, 2.18), (0.16, 2.28),
            (0.11, 2.40), (0.085, 2.47), (0.11, 2.50), (0, 2.50)]
    lathe(p, "WellMarble", stem, segs=20)
    R2 = 0.55
    bowl2 = [(0, 2.48), (0.10, 2.48), (0.22, 2.50), (0.38, 2.55), (R2 - 0.02, 2.625), (R2, 2.65), (R2 - 0.012, 2.67),
             (R2 - 0.05, 2.67), (R2 - 0.07, 2.65), (0.34, 2.595), (0.15, 2.57), (0, 2.57)]
    sc2 = scallop(0.25, R2, amp=0.13, phase=PI / 8)
    lathe(p, "WellMarble", bowl2, segs=48, rfn=sc2)
    wz2 = 2.645
    # finial: a bud on a short stem, water welling over it
    lathe(p, "WellMarble", [(0, 2.56), (0.085, 2.56), (0.06, 2.62), (0.045, 2.70), (0.075, 2.74), (0.05, 2.77),
                            (0.08, 2.83), (0.10, 2.90), (0.075, 2.99), (0.03, 3.06), (0, 3.08)], segs=16)
    # water in all three, with falls from each lobe
    lands1, lands0 = [], []
    for k in range(8):
        a2 = PI / 8 + k * PI / 4
        ca, sa = math.cos(a2), math.sin(a2)
        tip = sc2(a2, R2, 0) + 0.0
        lands1.append(stream(p, (tip * ca, tip * sa, wz2 + 0.01), (ca, sa), 0.10, wz1, r=0.016, n=8, v0=0.03))
        a1 = k * PI / 4
        ca, sa = math.cos(a1), math.sin(a1)
        tip = sc1(a1, R1, 0)
        lands0.append(stream(p, (tip * ca, tip * sa, wz1 + 0.012), (ca, sa), 0.14, wz0, r=0.02, n=10, v0=0.04))
    disc(p, "WellWater", [0.30 + (1.48 - 0.30) * i / 18 for i in range(19)], wz0, segs=56, zfn=ripples(lands0, amp=0.006),
         centre=False)
    # (the bowls' water follows the lobes, so it is turned like the bowls themselves)
    lathe(p, "WellWater", [(0.15, wz1), (0.4, wz1), (0.6, wz1), (0.75, wz1), (R1 - 0.05, wz1 + 0.004)], segs=64,
          rfn=sc1, solid=False, cyl=False)
    lathe(p, "WellWater", [(0.07, wz2), (0.25, wz2), (0.4, wz2), (R2 - 0.04, wz2 + 0.004)], segs=48, rfn=sc2,
          solid=False, cyl=False)
    return finish(p, parent, rng)


# ================================================================ build, export, manifest

LEVELS = [
    ("well_1", well_1, 1, "Basic well on beaten earth: rough stone ring, two forked posts, a windlass pole with a "
                          "crank, rope and bucket, stepping stones.", "Paving_Earth"),
    ("well_2", well_2, 2, "Stone well-head: dressed stone drum on a base slab with a moulded coping, wrought-iron "
                          "overthrow with scrolls and a pulley, bucket on its rope, a stone trough.", "Paving_Rough"),
    ("well_3", well_3, 3, "Small fountain: low round stone basin with a coping, square pillar with two iron spouts "
                          "running into the water.", "Paving_Flags"),
    ("well_4", well_4, 4, "Carved fountain: octagonal panelled basin on a step, corner piers, turned column with "
                          "four spouts and a pine-cone finial; cobbles inside a stone kerb ring.", "Paving_Cobble"),
    ("well_5", well_5, 5, "Ornate fountain: two scalloped bowls over a moulded, gadrooned round basin on two "
                          "steps, water falling from every lobe; chequered marble dais with a marble kerb.",
     "Paving_Marble"),
]

# what the game should tile the WIDER piazza with at each level (names only; another session wires it)
PIAZZA = {
    1: dict(texture_set="Ground067", note="beaten earth; same set as the apron (lightened and greyed a little)",
            ready="kit/props/wells/tex/Paving_Earth_{c,n,r,h}.jpg"),
    2: dict(texture_set="stone_wall", note="rough, irregular stone paving; same set as the apron. Colour and normal "
            "are already in the game; the height map for parallax is new",
            ready="textures/stone_wall_{c,n}.jpg + kit/props/wells/tex/Paving_Rough_h.jpg"),
    3: dict(texture_set="Bricks111B", note="squared stone flags, pale and warm; same set as the apron",
            ready="kit/props/wells/tex/Paving_Flags_{c,n,r,h}.jpg"),
    4: dict(texture_set="cobblestone_floor_001", note="cobbles: the game's own lane cobbles ('cobble_warm' in main.gd), "
            "so the piazza and the lanes match; the apron uses the same files",
            ready="textures/cobble.jpg, cobble_n.jpg, cobble_h.jpg"),
    5: dict(texture_set="floor_tiles_06", note="chequered marble, lightened and warmed; same set as the apron. For a "
            "calmer piazza keep the chequer to the dais and tile the rest with pavement_05 (small setts)",
            ready="kit/props/wells/tex/Paving_Marble_{c,n,r,h}.jpg", alternative="pavement_05"),
}
HEIGHT_MAPS = {
    "Paving_Earth": "kit/props/wells/tex/Paving_Earth_h.jpg",
    "Paving_Rough": "kit/props/wells/tex/Paving_Rough_h.jpg",
    "Paving_Flags": "kit/props/wells/tex/Paving_Flags_h.jpg",
    "Paving_Cobble": "textures/cobble_h.jpg",
    "Paving_Marble": "kit/props/wells/tex/Paving_Marble_h.jpg",
}


def gltf_materials(names):
    """glTF material, texture and image lists for the named materials, pointing at shared files."""
    images, textures, mats = [], [], []

    def tex(uri):
        if uri not in images:
            images.append(uri)
            textures.append({"source": len(images) - 1, "sampler": 0})
        return {"index": images.index(uri)}
    for nm in names:
        s = MATS[nm]
        pbr = {"metallicFactor": s.get("metal", 0.0), "roughnessFactor": s.get("rough", s.get("rmul", 1.0))}
        if "factor" in s:
            pbr["baseColorFactor"] = [*s["factor"], 1.0]
        if "c" in s:
            pbr["baseColorTexture"] = tex(s["c"])
        if "r" in s and not s.get("metal"):
            pbr["metallicRoughnessTexture"] = tex(s["r"])     # grey image: G = roughness; metal factor is 0
        m = {"name": nm, "pbrMetallicRoughness": pbr}
        if "n" in s:
            m["normalTexture"] = {**tex(s["n"]), "scale": s.get("nscale", 1.0)}
        mats.append(m)
    return mats, textures, [{"uri": u, "name": os.path.basename(u)[:-4]} for u in images]


def pack_glb(gltf_path, glb_path):
    """Turn Blender's mesh-only .gltf + .bin into one .glb whose materials use outside textures."""
    g = json.load(open(gltf_path))
    binp = os.path.join(os.path.dirname(gltf_path), g["buffers"][0]["uri"])
    data = open(binp, "rb").read()
    names = [m["name"] for m in g["materials"]]
    g["materials"], g["textures"], g["images"] = gltf_materials(names)
    g["samplers"] = [{"magFilter": 9729, "minFilter": 9987, "wrapS": 10497, "wrapT": 10497}]
    g["buffers"] = [{"byteLength": len(data)}]
    g["asset"]["generator"] = "Borgo tools/kit/props/wells.py (Blender mesh export + own materials)"
    js = json.dumps(g, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    data += b"\0" * (-len(data) % 4)
    with open(glb_path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(data)))
        f.write(struct.pack("<II", len(js), 0x4E4F534A) + js)
        f.write(struct.pack("<II", len(data), 0x004E4942) + data)


def export(root, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    tmpd = tempfile.mkdtemp(prefix="kit_wells_")
    gp = os.path.join(tmpd, "w.gltf")
    bpy.ops.object.select_all(action="DESELECT")
    for o in C._descendants(root):
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=gp, export_format="GLTF_SEPARATE", use_selection=True,
                              export_apply=True, export_yup=True,
                              export_vertex_color="NAME", export_vertex_color_name="AO",
                              export_all_vertex_colors=False,
                              export_active_vertex_color_when_no_material=False,
                              export_tangents=False)
    pack_glb(gp, path)


ABOUT = ("Town centre: the well at the heart of every town, five levels, one .glb each (well_1 .. well_5). Each "
         "file holds the well or fountain AND the round apron of ground right round it; the game lays the wider "
         "piazza paving itself ('piazza_paving' says which CC0 texture set suits each level). Pivot: centre of "
         "the well at ground level; +Y up; metres; the front faces +Z in Godot. Each file is ONE mesh with one "
         "surface per material; material names are exact. The apron's material begins 'Paving_': its UVs are "
         "flat and world-scale (u = x / tile_m + 0.5, v = -z / tile_m + 0.5 in Godot axes), so the game's "
         "parallax paving shader can be swapped in on that surface; 'height_map' is the matching height map. "
         "Textures are separate shared .jpg files (not inside the .glb): new ones in kit/props/wells/tex/, the "
         "rest reused from textures/, kit/props/harbour_tex/ and kit/props/dockhouse/ (so do not delete or "
         "rename those). Keep the imported materials: do not repaint with flat colours. Contact shading is "
         "baked into the vertex colour (COLOR_0, 'AO'), multiplied into the albedo; Godot's import does not switch "
         "that on for the Paving_ surface, so set vertex_color_use_as_albedo there or multiply COLOR in the shader. 'WellWater' is the water "
         "surface (opaque, glossy, with a ripple normal map); 'WellFall' is falling water; both can be swapped "
         "for a water shader.")


def main():
    only = None
    if "--only" in sys.argv:
        only = sys.argv[sys.argv.index("--only") + 1].split(",")
    make_textures()
    entries = {}
    if os.path.exists(MANIFEST):
        entries = json.load(open(MANIFEST)).get("groups", {}).get(GROUP, {})
    for name, fn, level, desc, paving in LEVELS:
        if only and name not in only:
            continue
        register_slots()
        C.clear_scene()
        register_slots()
        rng = random.Random(sum(map(ord, name)) * 31 + 7)
        root = node(name)
        ob = fn(root, rng)
        bake_ao(ob, ground=True, dist=0.7, rays=40, strength=0.95, floor=0.32)
        path = os.path.join(OUT_DIR, name + ".glb")
        export(root, path)
        lo, hi = C.bounds([root])
        rad = max(math.hypot(v.co.x, v.co.y) for v in ob.data.vertices)
        pav = [v.co for f in ob.data.polygons if ob.data.materials[f.material_index].name == paving
               for v in [ob.data.vertices[i] for i in f.vertices] if v.co.z > 0]
        entries[name] = {
            "file": os.path.relpath(path, C.GODOT).replace(os.sep, "/"),
            "level": level,
            "description": desc,
            "size_m": C.describe([root]),
            "height_m": round(hi.z, 2),
            "footprint_radius_m": round(rad, 2),
            "tris": C.tri_count([root]),
            "file_kb": round(os.path.getsize(path) / 1024),
            "materials": C.slots_of([root]),
            "apron": {
                "material": paving,
                "texture_set": MATS[paving]["src"],
                "tile_m": MATS[paving]["tile"],
                "height_map": HEIGHT_MAPS[paving],
                "radius_m": round(max(math.hypot(c.x, c.y) for c in pav), 2),
                "top_y_m": round(max(c.z for c in pav), 3),
            },
            "piazza_paving": PIAZZA[level],
        }
        print(name, "tris", entries[name]["tris"], "kb", entries[name]["file_kb"], "h", entries[name]["height_m"],
              "r", entries[name]["footprint_radius_m"], flush=True)
    data = {
        "_about": ABOUT,
        "textured_slots": sorted(MATS.keys()),
        "texture_sources": {k: v["src"] for k, v in MATS.items()},
        "texture_files": {k: {x: v[x] for x in ("c", "n", "r") if x in v} for k, v in MATS.items()},
        "groups": {GROUP: entries},
    }
    with open(MANIFEST, "w") as f:
        json.dump(data, f, indent=1)
        f.write("\n")


if __name__ == "__main__":
    main()
