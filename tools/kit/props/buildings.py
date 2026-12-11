"""Borgo buildings pack (11 Dec 2026): Blender-built models for things the game drew with code.

  store_house      the magazzino: rubble-stone store, part plastered, plank double door, coppi roof
  chapel           small gabled oratory with a bell-cote (level-2 faith)
  church_rustic    plain stone parish church with a low square bell tower (level-3 faith)
  church           the finer parish church: banded Ligurian Gothic front, tall bell tower
  site_*           building-site kit: footing, bare wall, ragged wall top, scaffold bay, ladder,
                   roof timbers, and a file of loose props (mortar tub, stone, timber, sand ...)
  townsite_*       town founding site: stake and rope, the well shaft begun, stone heaps, a chest

Built with the "gozzo treatment" (see BUILDINGS.md and WELLS.md): image textures from the CC0
library, contact shading baked into the vertex colour "AO" (COLOR_0), real modelled detail.

Textures are NOT inside the .glb files. Each .glb points at shared .jpg files, nearly all of them
already in the game (dockhouse, harbour, wells and godot/textures); only the roof slate and the
terracotta tile are new (godot/kit/props/buildings/tex/). As in wells.py, Blender exports the
mesh only and this script writes the materials and packs the .glb itself.

Blender axes: X right, front faces -Y (= +Z in Godot), Z up. Pivots are described per piece in
godot/data/kit_buildings.json.

Run:  python3 tools/kit/props/buildings.py [--only store_house,chapel]
Writes godot/kit/props/buildings/*.glb, godot/kit/props/buildings/tex/*.jpg and
godot/data/kit_buildings.json. New files only.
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

GROUP = "buildings"
OUT_DIR = os.path.join(C.OUT_ROOT, GROUP)
TEX_OUT = os.path.join(OUT_DIR, "tex")
MANIFEST = os.path.join(C.GODOT, "data", "kit_buildings.json")
TEXLIB = os.path.join(C.ROOT, "assets", "textures")
PI = math.pi

# ================================================================ materials and textures
# New texture files: name -> (library set, saturation, tint, contrast, px)
NEW_TEX = {
    "BldSlate": ("Rock060", 0.30, (1.62, 1.62, 1.56), 0.75, 512),
    "BldCoppo": ("GlazedTerracotta001", 0.80, (0.98, 0.95, 1.02), 0.8, 512),
}
_DH = "../dockhouse/dockhouse_Dock%s_%s.jpg"
_GT = "../../../textures/%s"
_QS = dict(c="../harbour_tex/QuayStone_color.jpg", n="../harbour_tex/QuayStone_normal.jpg",
           r="../harbour_tex/QuayStone_roughness.jpg", src="rock_face_03")
_PL = dict(c=_GT % "Plaster003_c.jpg", n=_GT % "Plaster003_n.jpg", r=_GT % "Plaster003_r.jpg", src="Plaster003",
           tile=3.0, nscale=0.8)
_EA = dict(c="../wells/tex/Paving_Earth_c.jpg", n="../wells/tex/Paving_Earth_n.jpg",
           r="../wells/tex/Paving_Earth_r.jpg", src="Ground067")

# material -> texture files (relative to godot/kit/props/buildings/), linear colour factor, roughness,
# normal strength, metres per texture repeat, library set, UV style (box / wood / roof / paving)
MATS = {
    "BldRubble":       dict(c=_DH % ("Rubble", "c"), n=_DH % ("Rubble", "n"), rough=0.92, tile=2.4, src="stone_wall"),
    "BldPlinth":       dict(c=_DH % ("Rubble", "c"), n=_DH % ("Rubble", "n"), rough=0.94, tile=2.4, src="stone_wall",
                            factor=(0.74, 0.72, 0.70)),
    "BldPlasterOchre": dict(_PL, factor=(0.88, 0.64, 0.36)),
    "BldPlasterCream": dict(_PL, factor=(0.96, 0.80, 0.58)),
    "BldPlasterRose":  dict(_PL, factor=(0.90, 0.62, 0.50)),
    "BldPlasterWhite": dict(_PL, factor=(1.0, 0.96, 0.88)),
    "BldMortar":       dict(_PL, factor=(0.66, 0.65, 0.62), tile=1.5),
    "BldStone":        dict(_QS, factor=(0.90, 0.79, 0.62), tile=1.5, nscale=0.7),
    "BldFieldstone":   dict(_QS, factor=(0.66, 0.57, 0.45), tile=0.9),
    "BldFieldstoneGrey": dict(_QS, factor=(0.56, 0.54, 0.50), tile=0.9),
    "BldStoneDark":    dict(_QS, factor=(0.30, 0.33, 0.35), tile=1.5, nscale=0.7),
    "BldMarble":       dict(c="../wells/tex/WellMarble_c.jpg", n="../wells/tex/WellMarble_n.jpg",
                            r="../wells/tex/WellMarble_r.jpg", rmul=0.8, tile=1.4, src="Marble007", nscale=0.6),
    "BldSlate":        dict(c="tex/BldSlate_c.jpg", n="tex/BldSlate_n.jpg", rough=0.82, tile=1.3, src="Rock060",
                            uv="roof"),
    "BldCoppo":        dict(c="tex/BldCoppo_c.jpg", n="tex/BldCoppo_n.jpg", rough=0.85, tile=0.9,
                            src="GlazedTerracotta001"),
    "BldTimber":       dict(c=_DH % ("Timber", "c"), n=_DH % ("Timber", "n"), rough=0.8, tile=1.8, src="Planks012",
                            uv="wood"),
    "BldTimberDark":   dict(c=_DH % ("Timber", "c"), n=_DH % ("Timber", "n"), rough=0.75, tile=1.8, src="Planks012",
                            uv="wood", factor=(0.50, 0.40, 0.33)),
    "BldDoorGreen":    dict(c=_DH % ("Door", "c"), n=_DH % ("Door", "n"), rough=0.7, tile=1.6, src="PaintedWood009B",
                            uv="wood", factor=(0.80, 0.86, 0.78)),
    "BldIron":         dict(c=_DH % ("Iron", "c"), n=_DH % ("Iron", "n"), rough=0.55, metal=0.35, tile=0.9,
                            src="Metal041B", nscale=0.6),
    "BldRope":         dict(c=_DH % ("Rope", "c"), n=_DH % ("Rope", "n"), rough=0.9, tile=0.25, src="Rope001"),
    "BldSack":         dict(c=_DH % ("Sack", "c"), n=_DH % ("Sack", "n"), rough=0.95, tile=0.9, src="Fabric044"),
    "BldCloth":        dict(c=_DH % ("Sack", "c"), n=_DH % ("Sack", "n"), rough=0.95, tile=0.6, src="Fabric044",
                            factor=(0.78, 0.20, 0.14), double=True),
    "BldEarth":        dict(_EA, factor=(0.72, 0.64, 0.55), tile=2.0),
    "BldSand":         dict(_EA, factor=(1.0, 0.90, 0.68), tile=1.2),
    "BldBronze":       dict(factor=(0.42, 0.30, 0.13), rough=0.45, metal=0.7, tile=1.0, src="flat colour (bell bronze)"),
    "BldGlass":        dict(factor=(0.045, 0.07, 0.12), rough=0.15, tile=1.0, src="flat colour (dark window glass)"),
    "BldDark":         dict(factor=(0.016, 0.014, 0.012), rough=1.0, tile=1.0, src="flat colour (dark inside)"),
    "Paving_Flags":    dict(c="../wells/tex/Paving_Flags_c.jpg", n="../wells/tex/Paving_Flags_n.jpg",
                            r="../wells/tex/Paving_Flags_r.jpg", tile=3.2, src="Bricks111B", uv="paving"),
}
PAVING_HEIGHT = {"Paving_Flags": "kit/props/wells/tex/Paving_Flags_h.jpg"}


def _save(arr, path, q):
    Image.fromarray((np.clip(arr, 0, 1) * 255 + 0.5).astype(np.uint8)).save(path, quality=q, optimize=True)


def make_textures():
    os.makedirs(TEX_OUT, exist_ok=True)
    for name, (folder, sat, tint, con, px) in NEW_TEX.items():
        src = os.path.join(TEXLIB, folder, folder + "_%s.jpg")
        a = np.asarray(Image.open(src % "color").convert("RGB").resize((px, px), Image.LANCZOS)).astype(np.float32) / 255
        lum = (a * np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)).sum(-1, keepdims=True)
        a = (lum + (a - lum) * sat) * np.array(tint, dtype=np.float32)
        mean = a.mean((0, 1), keepdims=True)
        a = mean + (a - mean) * con
        _save(a, os.path.join(TEX_OUT, name + "_c.jpg"), 84)
        Image.open(src % "normal").convert("RGB").resize((px // 2, px // 2), Image.LANCZOS).save(
            os.path.join(TEX_OUT, name + "_n.jpg"), quality=86, optimize=True)


def register_slots():
    for s in MATS:
        C.COLOURS[s] = ((0.6, 0.6, 0.6), 0.8, {})


# ================================================================ part with UV flags

class BPart(Part):
    """Part whose faces remember 'fix' (1 = texture laid by world position, no random offset per
    piece: used for walls, so neighbouring wall pieces line up)."""

    def __init__(self, name):
        super().__init__(name)
        self.fixl = self.bm.faces.layers.int.new("fix")
        self._tone = self.bm.faces.layers.float.new("tone")
        self.fix = 0
        self.bevel_min = 0.0          # bevels smaller than this are left off (big buildings)

    def box(self, mat, lo, hi, bevel=0.0, m=None, segments=1):
        super().box(mat, lo, hi, bevel if bevel >= self.bevel_min else 0.0, m, segments)

    def add(self, mat, verts, faces, m=None, smooth=False, uvs=None):
        mi = self._mi(mat)
        bv = [self.bm.verts.new((m @ Vector(q)) if m is not None else Vector(q)) for q in verts]
        tone = (self.tone - 1.0) if self.tone is not None else 0.0
        for f in faces:
            try:
                face = self.bm.faces.new([bv[i] for i in f])
            except ValueError:
                continue
            face.material_index = mi
            face.smooth = smooth
            face[self._tone] = tone
            face[self.fixl] = self.fix
        return bv


def uv_map(ob, rng):
    me = ob.data
    bm = bmesh.new()
    bm.from_mesh(me)
    uvl = bm.loops.layers.uv.active or bm.loops.layers.uv.new("UVMap")
    fix = bm.faces.layers.int.get("fix")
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
        slot = names[f0.material_index]
        spec = MATS[slot]
        tile = spec["tile"]
        style = spec.get("uv", "box")
        fixed = fix is not None and f0[fix]
        u0, v0 = (0.0, 0.0) if fixed else (rng.random(), rng.random())
        ax = None
        if style == "wood":
            best, bl = None, -1.0
            for f in island:
                for e in f.edges:
                    ln = e.calc_length()
                    if ln > bl:
                        bl, best = ln, e
            ax = (best.verts[1].co - best.verts[0].co).normalized()
        for f in island:
            n = f.normal
            if style == "paving":
                for l in f.loops:
                    l[uvl].uv = (l.vert.co.x / tile + 0.5, l.vert.co.y / tile + 0.5)
                continue
            if style == "roof" and 0.2 < abs(n.z) < 0.9995:
                nh = Vector((n.x, n.y, 0.0)).normalized()
                ridge = Vector((-nh.y, nh.x, 0.0))
                slope = n.cross(ridge).normalized()
                for l in f.loops:
                    l[uvl].uv = (l.vert.co.dot(ridge) / tile + u0, l.vert.co.dot(slope) / tile + v0)
                continue
            if style == "wood" and abs(n.dot(ax)) < 0.9:
                vd = n.cross(ax).normalized()
                for l in f.loops:
                    l[uvl].uv = (l.vert.co.dot(ax) / tile + u0, l.vert.co.dot(vd) / tile + v0)
                continue
            a = max(range(3), key=lambda i: abs(n[i]))
            others = [i for i in range(3) if i != a]
            ua, va = (others if a == 2 else (others[0], 2))
            for l in f.loops:
                l[uvl].uv = (l.vert.co[ua] / tile + u0, l.vert.co[va] / tile + v0)
    lim = math.radians(38)
    for f in bm.faces:
        f.smooth = True
    for e in bm.edges:
        e.smooth = len(e.link_faces) == 2 and e.calc_face_angle(0.0) < lim
    bm.to_mesh(me)
    bm.free()
    a = me.attributes.get("fix")
    if a is not None:
        me.attributes.remove(a)


def finish(p, parent, rng, name=None):
    ob = p.finish(parent, name)
    uv_map(ob, rng)
    return ob


# ================================================================ small geometry helpers

def beam(p, slot, a, b, w, h=None, bevel=0.008, roll=0.0):
    """Square timber from a to b, w wide, h deep."""
    a, b = Vector(a), Vector(b)
    d = b - a
    h = w if h is None else h
    q = d.normalized().to_track_quat("X", "Z")
    mt = Matrix.Translation(a) @ q.to_matrix().to_4x4() @ Matrix.Rotation(roll, 4, "X")
    p.box(slot, (0, -w / 2, -h / 2), (d.length, w / 2, h / 2), bevel=bevel, m=mt)


def rod(p, slot, a, b, r, segs=8, r2=None, cap=(True, True)):
    a, b = Vector(a), Vector(b)
    d = b - a
    q = d.normalized().to_track_quat("Z", "Y")
    p.cyl(slot, r, d.length, segs=segs, m=Matrix.Translation(a) @ q.to_matrix().to_4x4(), r2=r2, cap=cap)


def prism(p, slot, pts2d, y0, y1, m=None, back=True):
    """Extrude a polygon drawn in the x-z plane from y0 to y1 (closed solid; back=False leaves
    off the face at y1, for stones bedded in a wall)."""
    tmp = bmesh.new()
    n = len(pts2d)
    front = [tmp.verts.new((x, y0, z)) for x, z in pts2d]
    backv = [tmp.verts.new((x, y1, z)) for x, z in pts2d]
    tmp.faces.new(front)
    bf = tmp.faces.new(list(reversed(backv)))
    for i in range(n):
        j = (i + 1) % n
        tmp.faces.new((front[i], backv[i], backv[j], front[j]))
    bmesh.ops.recalc_face_normals(tmp, faces=tmp.faces)
    if not back:
        tmp.faces.remove(bf)
    big = [f for f in tmp.faces if len(f.verts) > 4]
    if big:
        bmesh.ops.triangulate(tmp, faces=big, quad_method="BEAUTY", ngon_method="EAR_CLIP")
    p.add_bm(slot, tmp, m)


def arc(cx, cz, r, a0, a1, n):
    return [(cx + r * math.cos(a0 + (a1 - a0) * i / n), cz + r * math.sin(a0 + (a1 - a0) * i / n)) for i in range(n + 1)]


def circle(cx, cz, r, n=24):
    return [(cx + r * math.cos(2 * PI * i / n), cz + r * math.sin(2 * PI * i / n)) for i in range(n)]


def rect(l, r, z0, z1):
    return [(l, z0), (r, z0), (r, z1), (l, z1)]


def arch_hole(x, w, z0, spring, n=12):
    """Round-arched opening: sill at z0, half-circle sprung at `spring`."""
    return [(x - w / 2, z0), (x + w / 2, z0)] + arc(x, spring, w / 2, 0, PI, n)


def seg_arc(x, w, spring, rise, n=10):
    """Points of a shallow (segmental) arch from the right springing to the left; also returns
    its centre height, radius and half angle."""
    R = (w * w / 4 + rise * rise) / (2 * rise)
    cz = spring + rise - R
    ha = math.asin(w / 2 / R)
    return arc(x, cz, R, PI / 2 - ha, PI / 2 + ha, n), cz, R, ha


def outline(L, H, gable=0.0, doors=(), z0=0.0):
    """Wall outline: bottom left, along the bottom (with a notch per door: list of point lists
    running left jamb foot .. right jamb foot), up the right side, gable peak, down the left."""
    pts = [(0.0, z0)]
    for d in sorted(doors, key=lambda d: d[0][0]):
        pts += d
    pts += [(L, z0), (L, H)]
    if gable > 0:
        pts.append((L / 2, H + gable))
    pts.append((0.0, H))
    return pts


def door_notch(x, w, spring, kind="arch", rise=0.25, z0=0.0, n=12):
    l, r = x - w / 2, x + w / 2
    if kind == "arch":
        top = list(reversed(arc(x, spring, w / 2, 0, PI, n)))
    elif kind == "seg":
        top = list(reversed(seg_arc(x, w, spring, rise, n)[0]))
    else:
        top = [(l, spring), (r, spring)]
    return [(l, z0)] + top + [(r, z0)]


def _seg_dist(q, a, b):
    ax, az = a
    bx, bz = b
    dx, dz = bx - ax, bz - az
    L2 = dx * dx + dz * dz
    t = 0.0 if L2 < 1e-12 else max(0.0, min(1.0, ((q[0] - ax) * dx + (q[1] - az) * dz) / L2))
    return math.hypot(q[0] - ax - t * dx, q[1] - az - t * dz)


def wall_poly(p, slot, outl, holes=(), m=None, rim=0.4, reveal=None, grid=0.9, matfn=None, back=False,
              rim_slot=None, zcuts=None, skip_bottom=True, fix=1, skip_sides=False):
    """Flat wall face with holes. Drawn in the x-z plane at y = 0, facing -y; `rim` is how far the
    outer edge goes back (+y), `reveal` how far the sides of each hole go back. The face is cut on
    a grid so the baked shading has points to live on. matfn(x, z) -> slot for a front face (bands)."""
    reveal = rim if reveal is None else reveal
    tmp = bmesh.new()
    edges = []
    for loop in [outl, *holes]:
        vs = [tmp.verts.new((x, 0.0, z)) for x, z in loop]
        edges += [tmp.edges.new((vs[i], vs[(i + 1) % len(vs)])) for i in range(len(vs))]
    bmesh.ops.triangle_fill(tmp, use_beauty=True, use_dissolve=False, edges=edges)
    for f in tmp.faces:
        if f.normal.y > 0:
            f.normal_flip()
    xs = [q[0] for q in outl]
    zs = [q[1] for q in outl]
    x0, x1, z0, z1 = min(xs), max(xs), min(zs), max(zs)
    cuts = []
    if grid:
        nx = max(1, round((x1 - x0) / grid))
        cuts += [((x0 + (x1 - x0) * i / nx, 0, 0), (1, 0, 0)) for i in range(1, nx)]
    if zcuts is None and grid:
        nz = max(1, round((z1 - z0) / grid))
        zcuts = [z0 + (z1 - z0) * i / nz for i in range(1, nz)]
    cuts += [((0, 0, z), (0, 0, 1)) for z in (zcuts or [])]
    for co, no in cuts:
        res = bmesh.ops.bisect_plane(tmp, geom=tmp.verts[:] + tmp.edges[:] + tmp.faces[:], dist=1e-5, plane_co=co, plane_no=no)
        for g in res["geom_cut"]:
            if isinstance(g, bmesh.types.BMEdge):
                g.seam = True
    # merge the fill's slivers back into one piece per grid cell (the cuts stay)
    bmesh.ops.dissolve_limit(tmp, angle_limit=0.01, use_dissolve_boundaries=False, verts=tmp.verts[:], edges=tmp.edges[:],
                             delimit={"SEAM"})
    big = [f for f in tmp.faces if len(f.verts) > 4]
    if big:
        bmesh.ops.triangulate(tmp, faces=big, quad_method="BEAUTY", ngon_method="EAR_CLIP")
    for f in tmp.faces:
        f.normal_update()
        if f.normal.y > 0:
            f.normal_flip()
    tmp.faces.ensure_lookup_table()
    front = list(tmp.faces)
    bedges = [e for e in tmp.edges if len(e.link_faces) == 1]
    hole_segs = [(h[i], h[(i + 1) % len(h)]) for h in holes for i in range(len(h))]
    newf = []
    for e in bedges:
        a, b = e.verts
        mid = ((a.co.x + b.co.x) / 2, (a.co.z + b.co.z) / 2)
        is_hole = any(_seg_dist(mid, s0, s1) < 1e-4 for s0, s1 in hole_segs)
        if not is_hole and skip_bottom and abs(a.co.z - z0) < 1e-5 and abs(b.co.z - z0) < 1e-5:
            continue
        if not is_hole and skip_sides and abs(a.co.x - b.co.x) < 1e-5 and (abs(a.co.x - x0) < 1e-5 or abs(a.co.x - x1) < 1e-5):
            continue                      # the neighbouring wall covers this end
        d = reveal if is_hole else rim
        if back:
            d = rim
        if d <= 0:
            continue
        a2 = tmp.verts.new((a.co.x, d, a.co.z))
        b2 = tmp.verts.new((b.co.x, d, b.co.z))
        q = tmp.faces.new((a, b, b2, a2))
        q.normal_update()
        fc = e.link_faces[0].calc_center_median()
        if q.normal.dot(fc - Vector((mid[0], 0, mid[1]))) > 0:
            q.normal_flip()
        newf.append(q)
    side = set(newf)
    if back:
        for f in front:
            vs = [tmp.verts.new((v.co.x, rim, v.co.z)) for v in reversed(f.verts)]
            nf = tmp.faces.new(vs)
            side.add(nf)
    pfix, p.fix = p.fix, fix

    def mf(f):
        if f in side:
            return rim_slot or slot
        if matfn:
            c = f.calc_center_median()
            return matfn(c.x, c.z)
        return slot
    p.add_bm(slot, tmp, m, matfn=mf)
    p.fix = pfix


def ragged(pts, rng, flags, step=0.22, amp=0.09):
    """Polygon with some sides (flags[i] for the side from pts[i]) broken into a ragged edge."""
    out = []
    n = len(pts)
    for i in range(n):
        a, b = Vector(pts[i]), Vector(pts[(i + 1) % n])
        out.append(tuple(a))
        if not flags[i]:
            continue
        d = b - a
        k = max(2, int(d.length / step))
        nrm = Vector((-d.y, d.x)).normalized()
        ph = rng.uniform(0, 50)
        for j in range(1, k):
            t = (j + rng.uniform(-0.25, 0.25)) / k
            off = noise.noise(Vector((ph + j * 0.6, 0.3, 0.0))) * amp * 2.2 + rng.uniform(-0.35, 0.35) * amp
            q = a + d * t + nrm * off
            out.append((q.x, q.y))
    return out


def blob(cx, cz, rx, rz, rng, n=22):
    """Irregular patch outline (what is left of a coat of limewash)."""
    ph = rng.uniform(0, 40)
    out = []
    for i in range(n):
        a = 2 * PI * i / n
        k = 1.0 + 0.32 * noise.noise(Vector((ph + math.cos(a) * 1.3, math.sin(a) * 1.3, 0.0))) + rng.uniform(-0.09, 0.09)
        out.append((cx + rx * k * math.cos(a), cz + rz * k * math.sin(a)))
    return out


def vring(p, slots, cx, cz, r0, r1, a0, a1, n, m, y0=-0.03, y1=0.06, rng=None, gap=0.006, tone=0.07, alt=0.0, closed=False):
    """Ring (or part ring) of arch stones in the wall plane. slots: one name or a list to alternate."""
    if isinstance(slots, str):
        slots = [slots]
    for k in range(n):
        b0 = a0 + (a1 - a0) * k / n + gap / r1
        b1 = a0 + (a1 - a0) * (k + 1) / n - gap / r1
        rr = r1 * (1.0 + (alt if k % 2 else 0.0))
        pts = [(cx + r0 * math.cos(b0), cz + r0 * math.sin(b0)), (cx + rr * math.cos(b0), cz + rr * math.sin(b0)),
               (cx + rr * math.cos((b0 + b1) / 2), cz + rr * math.sin((b0 + b1) / 2)),
               (cx + rr * math.cos(b1), cz + rr * math.sin(b1)), (cx + r0 * math.cos(b1), cz + r0 * math.sin(b1)),
               (cx + r0 * math.cos((b0 + b1) / 2), cz + r0 * math.sin((b0 + b1) / 2))]
        if abs(b1 - b0) < 0.3:                    # small stones: straight sides are enough
            pts = [pts[0], pts[1], pts[3], pts[4]]
        if rng:
            p.tone = 1.0 + rng.uniform(-tone, tone)
        prism(p, slots[k % len(slots)], pts, y0, y1, m, back=closed)
    p.tone = None


def blocks(p, slots, m, x, z0, z1, w, rng, h=0.34, y0=-0.03, y1=0.06, alt=0.14, side=1, tone=0.07, bevel=0.012):
    """A pile of dressed blocks up a jamb or corner in the wall frame: centre line x, alternately
    wide and narrow towards `side`."""
    if isinstance(slots, str):
        slots = [slots]
    n = max(1, round((z1 - z0) / h))
    hh = (z1 - z0) / n
    for k in range(n):
        ww = w + (alt if k % 2 else 0.0)
        lo, hi = (x - w / 2, x - w / 2 + ww) if side > 0 else (x + w / 2 - ww, x + w / 2)
        if rng:
            p.tone = 1.0 + rng.uniform(-tone, tone)
        p.box(slots[k % len(slots)], (lo, y0, z0 + k * hh + 0.004), (hi, y1, z0 + (k + 1) * hh - 0.004), bevel=bevel, m=m)
    p.tone = None


def quoins(p, slot, cx, cy, sx, sy, z0, z1, rng, h=0.36, long=0.55, short=0.32, proud=0.03, bevel=0.02):
    """Corner stones at (cx, cy); sx, sy point from the corner into the building."""
    n = max(1, round((z1 - z0) / h))
    hh = (z1 - z0) / n
    for k in range(n):
        lx, ly = (long, short) if k % 2 else (short, long)
        lx *= rng.uniform(0.9, 1.1)
        ly *= rng.uniform(0.9, 1.1)
        xa, xb = sorted((cx - sx * proud, cx + sx * lx))
        ya, yb = sorted((cy - sy * proud, cy + sy * ly))
        p.tone = 1.0 + rng.uniform(-0.08, 0.07)
        p.box(slot, (xa, ya, z0 + k * hh + 0.005), (xb, yb, z0 + (k + 1) * hh - 0.005), bevel=bevel)
    p.tone = None


def frame(a, b, down, pitch):
    """Matrix for one roof slope: x runs along the ridge from a, y runs down the slope, z is out of
    the roof. `down` is the level direction the slope falls towards."""
    a, b = Vector(a), Vector(b)
    dn = Vector((down[0], down[1], 0.0)).normalized()
    y = dn * math.cos(pitch) - Vector((0, 0, 1)) * math.sin(pitch)
    x = (b - a).normalized()
    if x.cross(y).z < 0:
        a, b = b, a
        x = -x
    z = x.cross(y)
    mt = Matrix(((x.x, y.x, z.x, a.x), (x.y, y.y, z.y, a.y), (x.z, y.z, z.z, a.z), (0, 0, 0, 1)))
    return mt, (b - a).length


def slate_slope(p, mt, width, run, rng, cw=0.5, ch=0.32, slot="BldSlate", boards=True, clip=None):
    """Real rows of slates: each slate is its own lapped slab with its own shade.
    clip(x, y) -> True keeps a slate (for triangular slopes)."""
    n = max(1, round(run / ch))
    ch = run / n
    for j in range(n):
        yu, yl = j * ch, (j + 1) * ch
        x = -cw * (0.5 if j % 2 else 0.0) - rng.uniform(0.0, 0.12) * cw
        while x < width - 1e-4:
            w = cw * rng.uniform(0.82, 1.18)
            xa, xb = max(0.0, x), min(width, x + w)
            x += w
            if xb - xa < 0.04:
                continue
            if clip and not clip((xa + xb) / 2, (yu + yl) / 2):
                continue
            yl2 = yl + 0.03 + rng.uniform(-0.012, 0.016) if j < n - 1 else yl + rng.uniform(-0.01, 0.02)
            zl = 0.03 + rng.uniform(-0.004, 0.007)
            p.tone = 1.0 + rng.uniform(-0.15, 0.11)
            p.add(slot, [(xa, yu, 0.004), (xb, yu, 0.004), (xb, yl2, zl), (xa, yl2, zl), (xa, yl2, -0.01), (xb, yl2, -0.01)],
                  [(0, 1, 2, 3), (3, 2, 5, 4)], m=mt)
    p.tone = None
    if boards:
        p.box("BldTimber", (0, 0, -0.075), (width, run - 0.015, 0.0), m=mt)


def coppo_slope(p, mt, width, run, rng, slot="BldCoppo", px=0.25, cl=0.42):
    """Real rows of half-round terracotta tiles (coppi): cover tiles over a dark channel sheet."""
    ncol = max(1, round(width / px))
    px = width / ncol
    ncr = max(1, round(run / cl))
    cl = run / ncr
    p.tone = 0.58
    p.add(slot, [(0, 0, 0.014), (width, 0, 0.014), (width, run, 0.014), (0, run, 0.014)], [(0, 1, 2, 3)], m=mt)
    for c in range(ncol):
        xc = (c + 0.5) * px
        for j in range(ncr):
            yu = max(0.0, j * cl - 0.05)
            yl = (j + 1) * cl + (0.0 if j < ncr - 1 else 0.03)
            ru, rl = 0.060, 0.082
            dx = rng.uniform(-0.008, 0.008)
            zl = 0.022 + rng.uniform(-0.003, 0.006)
            U = [(xc + dx * 0.3 + ru * math.cos(PI * i / 4), yu, 0.012 + ru * 0.9 * math.sin(PI * i / 4)) for i in range(5)]
            Lw = [(xc + dx + rl * math.cos(PI * i / 4), yl, zl + rl * 0.9 * math.sin(PI * i / 4)) for i in range(5)]
            Lw[0] = (Lw[0][0], yl, 0.012)
            Lw[4] = (Lw[4][0], yl, 0.012)
            p.tone = 1.0 + rng.uniform(-0.16, 0.12)
            p.add(slot, U + Lw, [(i, 5 + i, 6 + i, i + 1) for i in range(4)] + [(9, 8, 7, 6, 5)], m=mt, smooth=True)
    p.tone = None
    p.box("BldTimber", (0, 0, -0.075), (width, run - 0.02, 0.0), m=mt)


def ridge_tiles(p, a, b, rng, r=0.115, seg=0.46, slot="BldCoppo"):
    a, b = Vector(a), Vector(b)
    L = (b - a).length
    n = max(1, round(L / seg))
    d = (b - a) / n
    for k in range(n):
        p.tone = 1.0 + rng.uniform(-0.14, 0.1)
        rod(p, slot, a + d * k - d.normalized() * 0.03, a + d * (k + 1), r, segs=6, r2=r * 0.86, cap=(k == 0, True))
    p.tone = None


def plank_door(p, m, x, w, z0, spring, rng, top=None, slot="BldTimber", recess=0.2, leaves=2, ledges=3, handle=True):
    """Plank door in the wall frame: boards with shaded joints, ledges, iron strap hinges with
    studs, a ring handle. top(x) -> height of the opening at x (arched tops); default flat."""
    top = top or (lambda xx: spring)
    l, r = x - w / 2, x + w / 2
    p.box("BldDark", (l - 0.02, recess + 0.045, z0), (r + 0.02, recess + 0.06, max(top(x), spring) + 0.02), m=m)
    lw = w / leaves
    for lf in range(leaves):
        la, lb = l + lf * lw + 0.012, l + (lf + 1) * lw - 0.012
        nb = max(2, round((lb - la) / 0.2))
        for k in range(nb):
            xa = la + (lb - la) * k / nb + 0.004
            xb = la + (lb - la) * (k + 1) / nb - 0.004
            p.tone = 1.0 + rng.uniform(-0.13, 0.09)
            xm = (xa + xb) / 2
            prism(p, slot, [(xa, z0 + 0.02), (xb, z0 + 0.02), (xb, top(xb) - 0.01), (xm, top(xm) - 0.01), (xa, top(xa) - 0.01)],
                  recess, recess + 0.045, m)
        p.tone = None
        hinge_x, sgn = (la, 1) if lf == 0 else (lb, -1)
        zl = [z0 + 0.28 + (spring - z0 - 0.5) * i / (ledges - 1) for i in range(ledges)]
        for i, zz in enumerate(zl):
            p.tone = 0.9
            p.box(slot, (la + 0.03, recess - 0.028, zz - 0.07), (lb - 0.03, recess, zz + 0.07), bevel=0.006, m=m)
            p.tone = None
            if i in (0, ledges - 1):
                xe = hinge_x + sgn * (lb - la) * 0.72
                pts = [(hinge_x, zz - 0.03), (xe - sgn * 0.08, zz - 0.022), (xe, zz), (xe - sgn * 0.08, zz + 0.022), (hinge_x, zz + 0.03)]
                prism(p, "BldIron", pts, recess - 0.04, recess - 0.028, m)
                for s in range(4):
                    xs = hinge_x + sgn * (0.06 + (lb - la) * 0.6 * s / 3)
                    p.box("BldIron", (xs - 0.012, recess - 0.05, zz - 0.012), (xs + 0.012, recess - 0.04, zz + 0.012), m=m)
                a = (m or Matrix()) @ Vector((hinge_x - sgn * 0.004, recess - 0.035, zz - 0.07))
                b = (m or Matrix()) @ Vector((hinge_x - sgn * 0.004, recess - 0.035, zz + 0.07))
                rod(p, "BldIron", a, b, 0.016, segs=6)
    if handle:
        hx = x + (0.12 if leaves == 2 else w / 2 - 0.14)
        hz = z0 + 1.05
        p.box("BldIron", (hx - 0.045, recess - 0.012, hz - 0.07), (hx + 0.045, recess, hz + 0.07), m=m)
        ring = [(hx + 0.055 * math.cos(2 * PI * i / 10), recess - 0.03, hz - 0.045 + 0.055 * math.sin(2 * PI * i / 10)) for i in range(10)]
        p.sweep("BldIron", ring, radius=0.008, segs=4, m=m, closed=True)


def panel_door(p, m, x, w, z0, spring, rng, slot="BldTimberDark", recess=0.3, rows=3, arch=True):
    """Church door: two leaves with raised panels and studs; an arched head board above."""
    l, r = x - w / 2, x + w / 2
    top = spring + (w / 2 if arch else 0.0)
    p.box("BldDark", (l - 0.02, recess + 0.07, z0), (r + 0.02, recess + 0.09, top), m=m)
    for sd in (-1, 1):
        la, lb = (l + 0.02, x - 0.012) if sd < 0 else (x + 0.012, r - 0.02)
        p.tone = 1.0 + rng.uniform(-0.05, 0.05)
        p.box(slot, (la, recess, z0 + 0.02), (lb, recess + 0.07, spring), bevel=0.01, m=m)
        for k in range(rows):
            za = z0 + 0.14 + (spring - z0 - 0.2) * k / rows
            zb = z0 + 0.14 + (spring - z0 - 0.2) * (k + 1) / rows - 0.1
            p.tone = 1.08 + rng.uniform(-0.05, 0.05)
            p.box(slot, (la + 0.11, recess - 0.035, za), (lb - 0.11, recess, zb), bevel=0.02, m=m)
            for sx in (la + 0.055, lb - 0.055):
                p.box("BldIron", (sx - 0.016, recess - 0.016, za - 0.07), (sx + 0.016, recess, za - 0.038), m=m)
        p.tone = None
        hx = x + sd * 0.13
        ring = [(hx + 0.06 * math.cos(2 * PI * i / 10), recess - 0.03, z0 + 1.1 + 0.06 * math.sin(2 * PI * i / 10)) for i in range(10)]
        p.sweep("BldBronze", ring, radius=0.011, segs=4, m=m, closed=True)
    if arch:      # fixed head: boards fanning in the half-circle, on a stone transom
        pts = [(l + 0.02, spring + 0.06)] + [(q[0], q[1]) for q in reversed(arc(x, spring + 0.06, w / 2 - 0.03, 0.02, PI - 0.02, 12))]
        p.tone = 0.92
        prism(p, slot, pts[1:], recess + 0.01, recess + 0.07, m)
        p.tone = None


def bars(p, m, x, z0, w, h, y=0.1, nv=3, nh=1, arch_r=0.0, r=0.011):
    mm = m or Matrix()
    for k in range(1, nv + 1):
        xx = x - w / 2 + w * k / (nv + 1)
        zt = z0 + h + (math.sqrt(max(arch_r * arch_r - (xx - x) ** 2, 0.0)) if arch_r else 0.0)
        rod(p, "BldIron", mm @ Vector((xx, y, z0)), mm @ Vector((xx, y, zt)), r, segs=5, cap=(False, False))
    for k in range(1, nh + 1):
        zz = z0 + h * k / (nh + 1)
        rod(p, "BldIron", mm @ Vector((x - w / 2, y, zz)), mm @ Vector((x + w / 2, y, zz)), r, segs=5, cap=(False, False))


def shutter(p, m, xa, xb, z0, z1, rng, slot="BldDoorGreen", y1=0.0):
    """A plank shutter lying open flat against the wall, between xa and xb."""
    n = max(2, round((xb - xa) / 0.16))
    for k in range(n):
        p.tone = 1.0 + rng.uniform(-0.1, 0.08)
        p.box(slot, (xa + (xb - xa) * k / n + 0.003, y1 - 0.035, z0), (xa + (xb - xa) * (k + 1) / n - 0.003, y1 - 0.008, z1), m=m)
    p.tone = 0.88
    for zz in (z0 + 0.1, z1 - 0.16):
        p.box(slot, (xa + 0.02, y1 - 0.055, zz), (xb - 0.02, y1 - 0.035, zz + 0.07), m=m)
        p.box("BldIron", (xa, y1 - 0.062, zz + 0.022), (xa + (xb - xa) * 0.6, y1 - 0.055, zz + 0.048), m=m)
    p.tone = None


def bell(p, at, s=1.0, yoke=True, axis="x"):
    """Bronze bell hanging with its mouth at `at` (the bottom), about 0.75*s tall."""
    prof = [(0.42, 0.0), (0.44, 0.05), (0.36, 0.17), (0.29, 0.38), (0.25, 0.56), (0.19, 0.68), (0.08, 0.74), (0.0, 0.75)]
    mt = Matrix.Translation(Vector(at))
    p.lathe("BldBronze", [(r * s, z * s) for r, z in prof], segs=14, m=mt)
    p.lathe("BldDark", [(0.0, 0.03 * s), (0.4 * s, 0.03 * s)], segs=14, m=mt, smooth=False)
    p.sphere("BldIron", 0.075 * s, segs=6, rings=4, m=mt @ Matrix.Translation((0, 0, -0.03 * s)))
    if yoke:
        hw = 0.62 * s
        a, b = ((-hw, 0, 0.84 * s), (hw, 0, 0.84 * s)) if axis == "x" else ((0, -hw, 0.84 * s), (0, hw, 0.84 * s))
        beam(p, "BldTimberDark", mt @ Vector(a), mt @ Vector(b), 0.16 * s, 0.2 * s)
        for sd in (-0.2, 0.2):
            c = (sd * s, 0, 0) if axis == "x" else (0, sd * s, 0)
            p.box("BldIron", (c[0] - 0.02 * s, c[1] - 0.02 * s, 0.7 * s), (c[0] + 0.02 * s, c[1] + 0.02 * s, 0.96 * s), m=mt)


def cross(p, at, s=1.0, slot="BldIron", t=0.05, facing="y"):
    """Latin cross standing on `at`, s = height."""
    mt = Matrix.Translation(Vector(at))
    w = 0.56 * s
    p.box(slot, (-t / 2, -t / 2, 0), (t / 2, t / 2, s), bevel=t * 0.15, m=mt)
    if facing == "y":
        p.box(slot, (-w / 2, -t / 2, s * 0.62), (w / 2, t / 2, s * 0.62 + t), bevel=t * 0.15, m=mt)
    else:
        p.box(slot, (-t / 2, -w / 2, s * 0.62), (t / 2, w / 2, s * 0.62 + t), bevel=t * 0.15, m=mt)


def barrel(p, m, rng, h=0.82, r=0.27, slot="BldTimber"):
    prof = [(r * 0.84, 0), (r * 0.95, h * 0.17), (r, h * 0.5), (r * 0.95, h * 0.83), (r * 0.84, h)]
    p.tone = 1.0 + rng.uniform(-0.08, 0.06)
    p.lathe(slot, prof, segs=16, m=m, rfn=lambda i, j, a, rr: rr * (1.0 - 0.014 * (i % 2)))
    p.lathe(slot, [(0, 0.03), (r * 0.84, 0.03)], segs=16, m=m, smooth=False)
    p.lathe(slot, [(0, h - 0.035), (r * 0.82, h - 0.035)], segs=16, m=m, smooth=False)
    p.tone = None
    for zf in (0.1, 0.3, 0.7, 0.9):
        rr = r * (0.84 + 0.16 * math.sin(PI * zf)) + 0.004
        p.cyl("BldIron", rr, 0.04, segs=16, m=m @ Matrix.Translation((0, 0, h * zf - 0.02)), cap=(False, False))


def sack(p, m, rng, s=1.0):
    ph = rng.uniform(0, 6)
    p.tone = 1.0 + rng.uniform(-0.1, 0.08)
    p.sphere("BldSack", (0.30 * s, 0.19 * s, 0.14 * s), segs=10, rings=6, m=m @ Matrix.Translation((0, 0, 0.125 * s)),
             deform=lambda d: 1.0 + 0.07 * math.sin(d.x * 7 + d.y * 3 + ph) - 0.10 * max(0.0, -d.z) ** 2)
    for sx in (-1, 1):       # tied ears
        p.sphere("BldSack", (0.05 * s, 0.03 * s, 0.04 * s), segs=5, rings=3,
                 m=m @ Matrix.Translation((sx * 0.3 * s, rng.uniform(-0.1, 0.1) * s, 0.17 * s)))
    p.tone = None


def crate(p, m, rng, s=(0.55, 0.42, 0.38)):
    sx, sy, sz = s
    p.tone = 1.0 + rng.uniform(-0.1, 0.08)
    p.box("BldTimber", (-sx / 2, -sy / 2, 0), (sx / 2, sy / 2, sz), bevel=0.008, m=m)
    p.tone = 0.86
    for z in (0.04, sz - 0.09):
        p.box("BldTimber", (-sx / 2 - 0.012, -sy / 2 - 0.012, z), (sx / 2 + 0.012, sy / 2 + 0.012, z + 0.05), m=m)
    p.tone = None


def rock(p, slot, size, rng, m=None, jitter=0.03, bevel=0.04, cuts=0, tone=0.1):
    """One rough stone: a block with every corner knocked out of true and the edges chipped off.
    Centred on x/y, sitting on z = 0. jitter is kept for the call sites; the corners move by a
    share of the stone's own size."""
    tmp = bmesh.new()
    bmesh.ops.create_cube(tmp, size=1.0)
    if cuts:
        bmesh.ops.subdivide_edges(tmp, edges=list(tmp.edges), cuts=1, use_grid_fill=True)
    sz = Vector(size)
    for v in tmp.verts:
        k = 0.13 if not cuts else 0.09
        v.co = Vector((v.co.x * sz.x * (1 + rng.uniform(-k, k)), v.co.y * sz.y * (1 + rng.uniform(-k, k)),
                       v.co.z * sz.z * (1 + rng.uniform(-k * 0.8, k * 0.5))))
        v.co += Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), 0)) * jitter * 0.6
    bmesh.ops.bevel(tmp, geom=list(tmp.edges), offset=min(bevel * 0.5, min(size) * 0.2), segments=1, affect="EDGES", profile=0.5)
    for v in tmp.verts:
        v.co.z += sz.z / 2
    p.tone = 1.0 + rng.uniform(-tone * 1.4, tone)
    p.add_bm(slot, tmp, m)
    p.tone = None


def lash(p, at, axis, r, rng, turns=3, slot="BldRope", rr=0.012):
    """Rope lashing wound round a pole of radius r at `at`; axis = the pole's direction."""
    ax = Vector(axis).normalized()
    u = ax.orthogonal().normalized()
    v = ax.cross(u)
    at = Vector(at)
    pts = []
    n = turns * 7
    for i in range(n + 1):
        a = 2 * PI * i / 7 + rng.uniform(0, 0.1)
        pts.append(at + ax * ((i / n - 0.5) * turns * rr * 2.1) + (u * math.cos(a) + v * math.sin(a)) * (r + rr * 0.8))
    p.sweep(slot, pts, radius=rr, segs=4, caps=False)


def pole(p, a, b, r, rng, slot="BldTimber", taper=0.85, segs=7):
    p.tone = 1.0 + rng.uniform(-0.1, 0.1)
    rod(p, slot, a, b, r, segs=segs, r2=r * taper)
    p.tone = None


def plinth(p, x0, x1, y0, y1, out=0.0, depth=1.2, slot="BldPlinth"):
    """The plain stone base that goes down into the ground so no gap shows on a slope."""
    f, p.fix = p.fix, 1
    p.box(slot, (x0 - out, y0 - out, -depth), (x1 + out, y1 + out, 0.0))
    p.fix = f


def threshold(p, x0, x1, y0, y1, top=0.07, slot="Paving_Flags", side="BldStone", skirt=-0.3):
    """Flat stone apron for the parallax shader: one flat top face (world-scale UVs) and plain
    stone sides going down into the ground."""
    nx = max(1, round((x1 - x0) / 0.5))
    ny = max(1, round((y1 - y0) / 0.5))
    rows = [[(x0 + (x1 - x0) * i / nx, y0 + (y1 - y0) * j / ny, top) for j in range(ny + 1)] for i in range(nx + 1)]
    p.grid(slot, rows, smooth=False)
    f, p.fix = p.fix, 1
    for (a, b) in (((x0, y0), (x1, y0)), ((x1, y0), (x1, y1)), ((x1, y1), (x0, y1)), ((x0, y1), (x0, y0))):
        p.add(side, [(a[0], a[1], skirt), (b[0], b[1], skirt), (b[0], b[1], top), (a[0], a[1], top)], [(0, 1, 2, 3)])
    p.fix = f


# wall frames: outer face of each side of a box footprint (x0..x1, y0..y1), running left to right
def wf_front(x0, y0):
    return M((x0, y0, 0))


def wf_right(x1, y0):
    return M((x1, y0, 0), (0, 0, 90))


def wf_back(x1, y1):
    return M((x1, y1, 0), (0, 0, 180))


def wf_left(x0, y1):
    return M((x0, y1, 0), (0, 0, 270))


# ================================================================ MODELS
# (model functions are defined below; each returns {node name: object} or one object)

def store_house(parent, rng):
    p = BPart("store_house")
    W, D, H, RISE, T = 5.2, 4.4, 2.4, 1.0, 0.45
    x0, x1, y0, y1 = -W / 2, W / 2, -D / 2, D / 2
    plinth(p, x0, x1, y0, y1)
    mf, mr, mb, ml = wf_front(x0, y0), wf_right(x1, y0), wf_back(x1, y1), wf_left(x0, y1)
    # ---- walls of rubble stone
    DX, DW, DS, DR = 2.0, 1.9, 1.70, 0.30
    arcp, cz, R, ha = seg_arc(DX, DW, DS, DR)
    WX, WW, WZ0, WZ1 = 4.33, 0.56, 1.22, 1.84
    wall_poly(p, "BldRubble", outline(W, H, doors=[door_notch(DX, DW, DS, "seg", DR)]), [rect(WX - WW / 2, WX + WW / 2, WZ0, WZ1)],
              m=mf, rim=T, reveal=0.3, grid=0.8, skip_sides=True)
    vent = rect(2.08, 2.32, 1.55, 2.15)
    wall_poly(p, "BldRubble", outline(D, H, gable=RISE), [vent], m=mr, rim=T, reveal=0.3, grid=0.8, skip_sides=True)
    wall_poly(p, "BldRubble", outline(W, H), [], m=mb, rim=T, grid=0.8, skip_sides=True)
    lwin = rect(1.9, 2.5, 1.2, 1.85)
    wall_poly(p, "BldRubble", outline(D, H, gable=RISE), [lwin], m=ml, rim=T, reveal=0.3, grid=0.8, skip_sides=True)
    # ---- plaster that has stayed on (a thin proud layer with ragged edges)
    mo = Matrix.Translation((0, -0.02, 0))
    kw = dict(rim=0.02, reveal=0.02, grid=0.8, skip_bottom=False)
    wall_poly(p, "BldPlasterOchre", ragged([(3.47, 0.62), (W, 0.45), (W, H), (3.42, H)], rng, [1, 0, 0, 1]),
              [rect(WX - WW / 2 - 0.1, WX + WW / 2 + 0.1, WZ0 - 0.1, WZ1 + 0.2)], m=mf @ mo, **kw)
    wall_poly(p, "BldPlasterOchre", ragged([(0.0, 1.05), (0.6, 1.25), (0.6, H), (0.0, H)], rng, [1, 0, 0, 0]), [], m=mf @ mo, **kw)
    wall_poly(p, "BldPlasterOchre", ragged([(0.0, 0.5), (D, 0.95), (D, H), (D / 2, H + RISE), (0, H)], rng, [1, 0, 0, 0, 0]),
              [rect(1.98, 2.42, 1.45, 2.3)], m=mr @ mo, **kw)
    hole = [(2.6 + 0.55 * math.cos(a) * rng.uniform(0.7, 1.2), 1.3 + 0.4 * math.sin(a) * rng.uniform(0.7, 1.2))
            for a in [2 * PI * i / 11 for i in range(11)]]
    wall_poly(p, "BldPlasterOchre", ragged([(0.0, 0.75), (W, 0.4), (W, H), (0, H)], rng, [1, 0, 0, 0]), [hole], m=mb @ mo, **kw)
    wall_poly(p, "BldPlasterOchre", ragged([(0.0, 2.0), (D, 1.95), (D, H), (D / 2, H + RISE), (0, H)], rng, [1, 0, 0, 0, 0], amp=0.07),
              [], m=ml @ mo, **kw)
    # ---- dressed stone: corners, door arch and jambs, window surround
    for cx, cy, sx, sy in ((x0, y0, 1, 1), (x1, y0, -1, 1), (x1, y1, -1, -1), (x0, y1, 1, -1)):
        quoins(p, "BldStone", cx, cy, sx, sy, 0.0, H, rng, long=0.5, short=0.3)
    vring(p, "BldStone", DX, cz, R, R + 0.3, PI / 2 - ha, PI / 2 + ha, 9, mf, rng=rng, alt=0.06)
    blocks(p, "BldStone", mf, DX - DW / 2 - 0.15, 0.0, DS, 0.3, rng, side=-1)
    blocks(p, "BldStone", mf, DX + DW / 2 + 0.15, 0.0, DS, 0.3, rng, side=1)
    plank_door(p, mf, DX, DW, 0.07, DS, rng, top=lambda xx: cz + math.sqrt(max(R * R - (xx - DX) ** 2, 0.0)), slot="BldDoorGreen")
    p.box("BldStone", (WX - WW / 2 - 0.1, -0.07, WZ0 - 0.09), (WX + WW / 2 + 0.1, 0.14, WZ0), bevel=0.012, m=mf)
    p.box("BldStone", (WX - WW / 2 - 0.12, -0.035, WZ1), (WX + WW / 2 + 0.12, 0.1, WZ1 + 0.18), bevel=0.012, m=mf)
    p.box("BldDark", (WX - WW / 2, 0.28, WZ0), (WX + WW / 2, 0.3, WZ1), m=mf)
    bars(p, mf, WX, WZ0, WW, WZ1 - WZ0, y=0.1, nv=3, nh=1)
    shutter(p, mf, WX - WW / 2 - 0.6, WX - WW / 2 - 0.03, WZ0 - 0.02, WZ1 + 0.02, rng, y1=-0.02)
    # vent slit on the right wall, shuttered window on the left
    p.box("BldDark", (2.08, 0.26, 1.55), (2.32, 0.28, 2.15), m=mr)
    p.box("BldStone", (2.0, -0.035, 2.15), (2.4, 0.1, 2.3), bevel=0.012, m=mr)
    p.box("BldStone", (2.02, -0.05, 1.47), (2.38, 0.12, 1.55), bevel=0.01, m=mr)
    p.box("BldDark", (1.9, 0.26, 1.2), (2.5, 0.28, 1.85), m=ml)
    p.box("BldStone", (1.8, -0.06, 1.11), (2.6, 0.14, 1.2), bevel=0.012, m=ml)
    p.box("BldTimber", (1.82, -0.03, 1.85), (2.58, 0.12, 1.99), bevel=0.01, m=ml)
    shutter(p, ml, 1.91, 2.2, 1.21, 1.84, rng, y1=0.12)
    shutter(p, ml, 2.2, 2.49, 1.21, 1.84, rng, y1=0.12)
    # ---- roof: low pitch, rows of coppi, rafter ends showing under the eave
    zr = H + RISE
    pitch = math.atan2(RISE, D / 2)
    for s in (-1, 1):
        mt, width = frame((x0 - 0.3, 0, zr), (x1 + 0.3, 0, zr), (0, s), pitch)
        run = (D / 2 + 0.4) / math.cos(pitch)
        coppo_slope(p, mt, width, run, rng)
        k = 0.3
        while k < width - 0.2:
            p.tone = 1.0 + rng.uniform(-0.1, 0.06)
            p.box("BldTimber", (k - 0.045, run - 0.85, -0.2), (k + 0.045, run - 0.05, -0.075), bevel=0.006, m=mt)
            k += 0.52
        p.tone = None
    ridge_tiles(p, (x0 - 0.32, 0, zr + 0.06), (x1 + 0.32, 0, zr + 0.06), rng)
    # ---- stone threshold (flat top for the parallax shader) and goods by the door
    dx = x0 + DX
    threshold(p, dx - 1.4, dx + 1.4, y0 - 0.95, y0 + 0.2)
    barrel(p, M((x0 + 3.55, y0 - 0.34, 0.0), (0, 0, 20)), rng)
    sack(p, M((x0 + 4.45, y0 - 0.3, 0.0), (0, 0, 8)), rng)
    sack(p, M((x0 + 4.62, y0 - 0.62, 0.0), (0, 0, -28)), rng)
    sack(p, M((x0 + 4.5, y0 - 0.42, 0.24), (4, 0, 70)), rng, s=0.92)
    crate(p, M((x0 + 0.42, y0 - 0.3, 0.0), (0, 0, 5)), rng)
    crate(p, M((x0 + 0.4, y0 - 0.3, 0.38), (0, 0, -12)), rng, s=(0.42, 0.34, 0.26))
    return finish(p, parent, rng)


def arch_window(p, m, x, w, z0, spring, rng, T=0.3, ring="BldStone", glass=True, sill=True, nbars=2, ring_w=0.14, n=9):
    """Dressing for a round-arched window hole made with arch_hole(): thin stone arch, sill,
    dark glass set back, iron bars."""
    r = w / 2
    vring(p, ring, x, spring, r, r + ring_w, 0, PI, n, m, y0=-0.025, y1=0.05, rng=rng)
    if sill:
        p.box("BldStone", (x - r - 0.12, -0.07, z0 - 0.1), (x + r + 0.12, 0.12, z0), bevel=0.012, m=m)
    if glass:
        prism(p, "BldGlass", arch_hole(x, w + 0.04, z0, spring, 8), T - 0.06, T - 0.04, m)
    if nbars:
        bars(p, m, x, z0, w, spring - z0, y=T * 0.45, nv=nbars, nh=2, arch_r=r)


def rose(p, m, cx, cz, r, rng, ring="BldStone", ring_w=0.3, spokes=12, T=0.4, n_ring=20, tracery="BldMarble"):
    """Rose window: ring of arch stones, dark glass, a wheel of stone spokes round a hub."""
    vring(p, ring, cx, cz, r, r + ring_w, 0, 2 * PI, n_ring, m, y0=-0.05, y1=0.09, rng=rng)
    prism(p, "BldGlass", circle(cx, cz, r + 0.03, 20), T - 0.08, T - 0.06, m)
    ya, yb = T * 0.35, T * 0.35 + 0.09
    hub = r * 0.2
    vring(p, tracery, cx, cz, hub * 0.5, hub, 0, 2 * PI, 8, m, y0=ya - 0.02, y1=yb + 0.02, gap=0.0)
    vring(p, tracery, cx, cz, r * 0.66, r * 0.66 + 0.07, 0, 2 * PI, spokes, m, y0=ya, y1=yb, gap=0.0)
    mm = m or Matrix()
    for k in range(spokes):
        a = 2 * PI * (k + 0.5) / spokes
        beam(p, tracery, mm @ Vector((cx + hub * 0.9 * math.cos(a), (ya + yb) / 2, cz + hub * 0.9 * math.sin(a))),
             mm @ Vector((cx + (r + 0.02) * math.cos(a), (ya + yb) / 2, cz + (r + 0.02) * math.sin(a))), 0.075, bevel=0.0)


def steps(p, cx, yf, widths, depth=0.34, rise=0.16, back=0.3, slot="BldStone", rng=None):
    """Steps up to a door: widths from the bottom step up; yf = wall face; they run out to -y."""
    n = len(widths)
    for k, w in enumerate(widths):
        if rng:
            p.tone = 1.0 + rng.uniform(-0.05, 0.05)
        p.box(slot, (cx - w / 2, yf - depth * (n - k), -0.3 if k == 0 else rise * k - 0.02), (cx + w / 2, yf + back, rise * (k + 1)), bevel=0.025)
    p.tone = None


def gable_coping(p, m, L, H, rise, T, rng, x_stop=0.0, slot="BldStone", t=0.07, over=0.05):
    """Stone slabs lying along the two rakes of a parapet gable (wall frame m; rake from (0, H) up
    to (L/2, H + rise)); x_stop leaves a gap either side of the peak (for a bell-cote)."""
    mm = m or Matrix()
    for sd in (-1, 1):
        a = Vector((L / 2 - sd * (L / 2 + 0.06), T / 2, H - 0.06 * rise / (L / 2)))
        b = Vector((L / 2 - sd * x_stop, T / 2, H + rise * (1 - x_stop / (L / 2))))
        n = max(1, round((b - a).length / 0.8))
        for k in range(n):
            q0 = a.lerp(b, k / n)
            q1 = a.lerp(b, (k + 1) / n)
            p.tone = 1.0 + rng.uniform(-0.07, 0.06)
            up = Vector((0, 0, t / 2 + 0.005))
            beam(p, slot, mm @ (q0 + up), mm @ (q1 + up) - (mm.to_3x3() @ (q1 - q0)).normalized() * 0.012, T + 2 * over, t, bevel=0.012)
    p.tone = None


def chapel(parent, rng):
    p = BPart("chapel")
    W, D, H, RISE, T, PAR = 5.6, 7.5, 3.6, 1.6, 0.5, 0.2
    x0, x1, y0, y1 = -W / 2, W / 2, -D / 2, D / 2
    plinth(p, x0, x1, y0, y1)
    E = 0.05                                    # the front stands a touch wider than the side walls
    mf, mr, mb, ml = wf_front(x0 - E, y0), wf_right(x1, y0), wf_back(x1, y1), wf_left(x0, y1)
    LF = W + 2 * E
    cx = LF / 2
    # ---- plastered front with a parapet gable, round-arched door, oculus
    DW, DZ, DS = 1.36, 0.32, 1.95
    OZ, OR = 3.98, 0.4
    wall_poly(p, "BldPlasterCream", outline(LF, H + PAR, gable=RISE, doors=[door_notch(cx, DW, DS)]), [circle(cx, OZ, OR, 20)],
              m=mf, rim=T, reveal=T, grid=0.8, back=True)
    for sd in (-1, 1):                              # corner pilasters with stone feet and plain caps
        xa = cx + sd * (LF / 2 - 0.27)
        p.box("BldPlasterWhite", (xa - 0.27, -0.05, 0.55), (xa + 0.27, 0.02, H + PAR - 0.3), m=mf)
        p.box("BldStone", (xa - 0.31, -0.09, 0.0), (xa + 0.31, 0.02, 0.55), bevel=0.015, m=mf)
        p.box("BldPlasterWhite", (xa - 0.32, -0.09, H + PAR - 0.3), (xa + 0.32, 0.02, H + PAR - 0.12), bevel=0.012, m=mf)
        # stone base between pilaster and door
        l, r = sorted((cx + sd * (DW / 2 + 0.2), cx + sd * (LF / 2 - 0.58)))
        p.box("BldStone", (l, -0.045, 0.0), (r, 0.02, 0.5), bevel=0.012, m=mf)
        # raking moulding under the coping
        a = mf @ Vector((cx + sd * (LF / 2 - 0.02), -0.045, H + PAR - 0.07))
        b = mf @ Vector((cx + sd * 0.72, -0.045, H + PAR + RISE * (1 - 0.72 / (LF / 2)) - 0.07))
        beam(p, "BldPlasterWhite", a, b, 0.09, 0.13, bevel=0.012)
    gable_coping(p, mf, LF, H + PAR, RISE, T, rng, x_stop=0.72)
    vring(p, "BldStone", cx, DS, DW / 2, DW / 2 + 0.24, 0, PI, 11, mf, rng=rng, alt=0.05)
    blocks(p, "BldStone", mf, cx - DW / 2 - 0.11, DZ, DS, 0.22, rng, side=-1, alt=0.1)
    blocks(p, "BldStone", mf, cx + DW / 2 + 0.11, DZ, DS, 0.22, rng, side=1, alt=0.1)
    plank_door(p, mf, cx, DW, DZ, DS, rng, top=lambda xx: DS + math.sqrt(max((DW / 2) ** 2 - (xx - cx) ** 2, 0.0)),
               slot="BldTimberDark", recess=0.26)
    vring(p, "BldStone", cx, OZ, OR, OR + 0.17, 0, 2 * PI, 14, mf, y0=-0.03, y1=0.06, rng=rng)
    prism(p, "BldGlass", circle(cx, OZ, OR + 0.03, 16), 0.2, 0.22, mf)
    for a, b in (((cx - OR, 0.12, OZ), (cx + OR, 0.12, OZ)), ((cx, 0.12, OZ - OR), (cx, 0.12, OZ + OR))):
        rod(p, "BldIron", mf @ Vector(a), mf @ Vector(b), 0.014, segs=5, cap=(False, False))
    steps(p, 0.0, y0, [2.5, 1.9], rng=rng)
    threshold(p, -1.9, 1.9, y0 - 2.2, y0 - 0.6, top=0.04)
    # ---- bell-cote on the gable: two piers and a little arch holding one bell, a cross on top
    BZ0, BZ1, BPK, BW = 4.9, 6.28, 6.68, 0.74
    zk = H + PAR + RISE * (1 - BW / (LF / 2))
    bc = [(cx - BW, zk), (cx, H + PAR + RISE), (cx + BW, zk), (cx + BW, BZ1), (cx, BPK), (cx - BW, BZ1)]
    wall_poly(p, "BldPlasterCream", bc, [arch_hole(cx, 0.68, 5.42, 5.8, 10)], m=mf, rim=T, grid=0, back=True, skip_bottom=False)
    p.box("BldStone", (cx - 0.42, -0.04, 5.34), (cx + 0.42, T + 0.04, 5.42), bevel=0.012, m=mf)
    for sd in (-1, 1):
        a = mf @ Vector((cx + sd * (BW + 0.1), T / 2, BZ1 - 0.02))
        b = mf @ Vector((cx - sd * 0.02, T / 2, BPK + 0.035))
        p.tone = 1.0 + rng.uniform(-0.06, 0.06)
        beam(p, "BldSlate", a, b, T + 0.14, 0.05, bevel=0.008)
    p.tone = None
    bell(p, mf @ Vector((cx, T / 2, 5.47)), s=0.6)
    p.box("BldStone", (cx - 0.1, T / 2 - 0.1, BPK), (cx + 0.1, T / 2 + 0.1, BPK + 0.14), bevel=0.02, m=mf)
    cross(p, mf @ Vector((cx, T / 2, BPK + 0.12)), s=0.62, t=0.04)
    # ---- side walls: plaster over a rubble foot, one small arched window each, a plain eave moulding
    for mm in (mr, ml):
        wall_poly(p, "BldPlasterCream", outline(D, H), [arch_hole(D / 2, 0.56, 1.85, 2.6, 10)], m=mm, rim=T, reveal=0.3,
                  grid=0.9, skip_sides=True)
        wall_poly(p, "BldRubble", ragged([(0, 0), (D, 0), (D, rng.uniform(0.45, 0.8)), (0, rng.uniform(0.45, 0.8))], rng, [0, 0, 1, 0]),
                  [], m=mm @ Matrix.Translation((0, -0.03, 0)), rim=0.03, grid=0.9)
        arch_window(p, mm, D / 2, 0.56, 1.85, 2.6, rng)
        p.box("BldPlasterWhite", (0.0, -0.07, H - 0.2), (D, 0.02, H - 0.04), bevel=0.01, m=mm)
        p.box("BldPlasterWhite", (0.0, -0.04, H - 0.3), (D, 0.02, H - 0.2), m=mm)
    # ---- back: plain gable with a small round window
    wall_poly(p, "BldPlasterCream", outline(W, H, gable=RISE), [circle(W / 2, 3.95, 0.28, 14)], m=mb, rim=T, reveal=0.3, grid=0.9,
              skip_sides=True)
    wall_poly(p, "BldRubble", ragged([(0, 0), (W, 0), (W, 0.6), (0, 0.75)], rng, [0, 0, 1, 0]), [],
              m=mb @ Matrix.Translation((0, -0.03, 0)), rim=0.03, grid=0.9)
    vring(p, "BldStone", W / 2, 3.95, 0.28, 0.4, 0, 2 * PI, 10, mb, y0=-0.025, y1=0.05, rng=rng)
    prism(p, "BldGlass", circle(W / 2, 3.95, 0.3, 12), 0.2, 0.22, mb)
    # ---- slate roof with a terracotta ridge
    zr = H + RISE
    pitch = math.atan2(RISE, W / 2)
    ya, yb = y0 + T - 0.02, y1 + 0.22
    for s in (-1, 1):
        mt, width = frame((0, ya, zr), (0, yb, zr), (s, 0), pitch)
        slate_slope(p, mt, width, (W / 2 + 0.28) / math.cos(pitch), rng, cw=0.48, ch=0.33)
    ridge_tiles(p, (0, ya + 0.3, zr + 0.05), (0, yb + 0.02, zr + 0.05), rng)
    return finish(p, parent, rng)


def fan_roof(p, apex, corners, rng, closed=True, cw=0.45, ch=0.3, hips="BldCoppo", hip_r=0.085, under=True):
    """Slate roof rising from an eave polyline (corners, anticlockwise seen from above) to one
    point: tower caps and apse roofs. Real slates on every face, terracotta tiles down the hips."""
    apex = Vector(apex)
    cs = [Vector(c) for c in corners]
    n = len(cs)
    for i in range(n if closed else n - 1):
        c1, c2 = cs[i], cs[(i + 1) % n]
        d = (c2 - c1)
        w = d.length
        d.normalize()
        out = Vector((d.y, -d.x, 0.0))
        apo = (c1 - apex).dot(out)
        pitch = math.atan2(apex.z - c1.z, apo)
        run = apo / math.cos(pitch)
        mt, width = frame(apex - d * w / 2, apex + d * w / 2, (out.x, out.y), pitch)
        slate_slope(p, mt, width, run, rng, cw=cw, ch=ch, boards=False,
                    clip=lambda x, y, ww=width, rr=run: abs(x - ww / 2) <= (y / rr) * ww / 2 + 0.02)
        p.tone = 0.6
        dn = Vector((0, 0, 0.015))
        p.add("BldSlate", [apex - dn, c1 - dn, c2 - dn], [(0, 1, 2)])
        if under:
            p.add("BldTimber", [apex - dn * 6, c2 - dn * 6, c1 - dn * 6], [(0, 1, 2)])
            p.add("BldTimber", [c1 - dn, c2 - dn, c2 - dn * 6, c1 - dn * 6], [(0, 1, 2, 3)])
        p.tone = None
    for i in range(n):
        ridge_tiles(p, cs[i] + Vector((0, 0, 0.03)), apex + Vector((0, 0, 0.03)), rng, r=hip_r, seg=0.4, slot=hips)


def square(cx, cy, half, z):
    return [(cx - half, cy - half, z), (cx + half, cy - half, z), (cx + half, cy + half, z), (cx - half, cy + half, z)]


def apse(p, cy, R, h, slot, rng, nseg=5, win=None, base=None, T=0.4):
    """Half-round (many-sided) apse on the back wall at y = cy. Returns the eave corners."""
    pts = [(R * math.cos(PI * k / nseg), cy + R * math.sin(PI * k / nseg)) for k in range(nseg + 1)]
    for k in range(nseg):
        a, b = Vector(pts[k]), Vector(pts[k + 1])
        d = (b - a)
        L = d.length
        d.normalize()
        nrm = Vector((d.y, -d.x))
        mt = Matrix(((d.x, -nrm.x, 0, a.x), (d.y, -nrm.y, 0, a.y), (0, 0, 1, 0), (0, 0, 0, 1)))
        holes = []
        if win and k in win[0]:
            holes = [arch_hole(L / 2, win[1], win[2], win[3], 8)]
        wall_poly(p, slot, outline(L, h), holes, m=mt, rim=0.0, reveal=0.25, grid=1.1)
        if holes:
            arch_window(p, mt, L / 2, win[1], win[2], win[3], rng, T=0.25, nbars=0, n=7, ring_w=0.12)
        if base:
            p.box(base[0], (-0.04, -0.06, 0.0), (L + 0.04, 0.0, base[1]), m=mt)
        p.box("BldStone", (-0.06, -0.09, h - 0.16), (L + 0.06, 0.0, h - 0.02), m=mt)
    return pts


def church_rustic(parent, rng):
    p = BPart("church_rustic")
    p.bevel_min = 0.025
    W, D, H, T, PAR, E = 8.0, 14.0, 6.0, 0.6, 0.22, 0.05
    RISE = W / 2 * math.tan(math.radians(30))
    x0, x1, y0, y1 = -W / 2, W / 2, -D / 2, D / 2
    TS = 3.4                                           # tower side
    tcx, tcy = x1 + TS / 2, y0 + 2.5 + TS / 2
    plinth(p, x0, x1, y0, y1)
    plinth(p, tcx - TS / 2, tcx + TS / 2, tcy - TS / 2, tcy + TS / 2)
    mf, mr, mb, ml = wf_front(x0 - E, y0), wf_right(x1, y0), wf_back(x1, y1), wf_left(x0, y1)
    LF = W + 2 * E
    cx = LF / 2
    # ---- stone front: parapet gable, arched door, rose window
    DW, DZ, DS = 1.9, 0.32, 2.6
    RZ, RR = 5.45, 0.95
    wall_poly(p, "BldRubble", outline(LF, H + PAR, gable=RISE, doors=[door_notch(cx, DW, DS)]), [circle(cx, RZ, RR, 24)],
              m=mf, rim=T, reveal=T, grid=1.1)
    p.add("BldRubble", [(0, T, H), (LF, T, H), (LF, T, H + PAR), (cx, T, H + PAR + RISE), (0, T, H + PAR)], [(4, 3, 2, 1, 0)], m=mf)
    mo = Matrix.Translation((0, -0.015, 0))
    quoins(p, "BldStone", x0 - E, y0, 1, 1, 0.0, H + PAR - 0.1, rng, h=0.42, long=0.7, short=0.4)
    quoins(p, "BldStone", x1 + E, y0, -1, 1, 0.0, H + PAR - 0.1, rng, h=0.42, long=0.7, short=0.4)
    gable_coping(p, mf, LF, H + PAR, RISE, T, rng, t=0.09)
    apex = H + PAR + RISE
    p.box("BldStone", (cx - 0.22, T / 2 - 0.2, apex - 0.02), (cx + 0.22, T / 2 + 0.2, apex + 0.3), bevel=0.03, m=mf)
    cross(p, mf @ Vector((cx, T / 2, apex + 0.28)), s=0.95, slot="BldStone", t=0.13)
    vring(p, "BldStone", cx, DS, DW / 2, DW / 2 + 0.34, 0, PI, 13, mf, rng=rng, alt=0.05)
    vring(p, "BldStone", cx, DS, DW / 2 + 0.36, DW / 2 + 0.47, -0.02, PI + 0.02, 9, mf, y0=-0.09, y1=0.02, rng=rng)
    blocks(p, "BldStone", mf, cx - DW / 2 - 0.16, DZ, DS, 0.32, rng, side=-1, h=0.4)
    blocks(p, "BldStone", mf, cx + DW / 2 + 0.16, DZ, DS, 0.32, rng, side=1, h=0.4)
    plank_door(p, mf, cx, DW, DZ, DS, rng, top=lambda xx: DS + math.sqrt(max((DW / 2) ** 2 - (xx - cx) ** 2, 0.0)),
               slot="BldTimberDark", recess=0.32, ledges=4)
    rose(p, mf, cx, RZ, RR, rng, ring="BldStone", spokes=8, T=T, n_ring=18, tracery="BldStone")
    steps(p, 0.0, y0, [3.3, 2.6], rng=rng)
    threshold(p, -2.6, 2.6, y0 - 3.0, y0 - 0.62, top=0.04)
    # ---- side walls: rubble with what is left of the plaster, arched windows, buttresses
    for mm, wins, butts in ((mr, [7.7, 11.2], [9.45, 13.0]), (ml, [3.0, 7.0, 11.0], [1.0, 5.0, 9.0])):
        hs = [arch_hole(xw, 0.7, 3.0, 4.1, 10) for xw in wins]
        wall_poly(p, "BldRubble", outline(D, H), hs, m=mm, rim=T, reveal=0.32, grid=1.1, skip_sides=True)
        zb = rng.uniform(1.6, 2.4)
        wall_poly(p, "BldPlasterCream", ragged([(0.5, zb), (D - 0.6, zb + rng.uniform(-0.6, 0.9)), (D - 0.6, H - 0.18), (0.5, H - 0.18)], rng,
                                               [1, 1, 0, 1], amp=0.14, step=0.3),
                  [arch_hole(xw, 1.02, 2.86, 4.1, 8) for xw in wins], m=mm @ Matrix.Translation((0, -0.02, 0)), rim=0.02, reveal=0.02,
                  grid=1.1, skip_bottom=False)
        for xw in wins:
            arch_window(p, mm, xw, 0.7, 3.0, 4.1, rng, T=0.32)
        for xb in butts:
            xa, xc = xb - 0.38, xb + 0.38
            f, p.fix = p.fix, 1
            p.box("BldRubble", (xa, -0.6, 0.0), (xc, 0.0, 3.9), m=mm)
            p.add("BldRubble", [(xa, -0.6, 3.9), (xc, -0.6, 3.9), (xc, 0, 3.9), (xa, 0, 3.9), (xa, 0, 4.7), (xc, 0, 4.7)],
                  [(0, 1, 5, 4), (0, 4, 3), (1, 2, 5)], m=mm)
            p.fix = f
            p.box("BldStone", (xa - 0.04, -0.64, 3.84), (xc + 0.04, -0.3, 3.93), bevel=0.012, m=mm)
        p.box("BldStone", (0.0, -0.09, H - 0.18), (D, 0.02, H - 0.02), bevel=0.012, m=mm)
    # ---- back gable and a many-sided apse with its own slate roof
    wall_poly(p, "BldRubble", outline(W, H, gable=RISE), [], m=mb, rim=T, grid=1.1, skip_sides=True)
    quoins(p, "BldStone", x1, y1, -1, -1, 0.0, H - 0.2, rng, h=0.42, long=0.7, short=0.4)
    quoins(p, "BldStone", x0, y1, 1, -1, 0.0, H - 0.2, rng, h=0.42, long=0.7, short=0.4)
    AR, AH = 2.6, 4.3
    pts = apse(p, y1, AR, AH, "BldRubble", rng, nseg=5, win=([1, 3], 0.45, 2.2, 3.0))
    k = (AR + 0.22) / AR
    fan_roof(p, (0, y1, AH + 1.55), [(q[0] * k, y1 + (q[1] - y1) * k, AH) for q in pts], rng, closed=False, cw=0.42, ch=0.3)
    # ---- nave roof: slate, terracotta ridge
    zr = H + RISE
    pitch = math.atan2(RISE, W / 2)
    ya, yb = y0 + T - 0.02, y1 + 0.22
    for s in (-1, 1):
        mt, width = frame((0, ya, zr), (0, yb, zr), (s, 0), pitch)
        slate_slope(p, mt, width, (W / 2 + 0.3) / math.cos(pitch), rng, cw=0.56, ch=0.4)
    ridge_tiles(p, (0, ya + 0.3, zr + 0.05), (0, yb + 0.02, zr + 0.05), rng)
    # ---- low square bell tower beside the nave
    TH, TT = 8.6, 0.5
    for i, mm in enumerate((wf_front(tcx - TS / 2, tcy - TS / 2), wf_right(tcx + TS / 2, tcy - TS / 2),
                            wf_back(tcx + TS / 2, tcy + TS / 2), wf_left(tcx - TS / 2, tcy + TS / 2))):
        hs = [arch_hole(TS / 2, 1.0, 6.75, 7.5, 10)]
        if i in (0, 1):
            hs.append(rect(TS / 2 - 0.11, TS / 2 + 0.11, 3.4, 4.3))
        wall_poly(p, "BldRubble", outline(TS, 6.2), hs[1:], m=mm, rim=TT, reveal=0.3, grid=1.2, skip_sides=True)
        for hh in hs[1:]:
            p.box("BldDark", (hh[0][0], 0.3, hh[0][1]), (hh[2][0], 0.32, hh[2][1]), m=mm)
        wall_poly(p, "BldRubble", outline(TS, TH, z0=6.2), hs[:1], m=mm, rim=TT, grid=1.2, back=True, skip_sides=True)
        vring(p, "BldStone", TS / 2, 7.5, 0.5, 0.72, 0, PI, 9, mm, rng=rng)
        p.box("BldStone", (TS / 2 - 0.62, -0.07, 6.66), (TS / 2 + 0.62, TT, 6.75), bevel=0.012, m=mm)
        if i in (0, 1):
            p.box("BldStone", (TS / 2 - 0.22, -0.035, 4.3), (TS / 2 + 0.22, 0.1, 4.46), bevel=0.012, m=mm)
    hf = TS / 2
    p.box("BldStone", (tcx - hf - 0.06, tcy - hf - 0.06, 6.2), (tcx + hf + 0.06, tcy + hf + 0.06, 6.36), bevel=0.015)
    p.box("BldStone", (tcx - hf - 0.1, tcy - hf - 0.1, TH - 0.16), (tcx + hf + 0.1, tcy + hf + 0.1, TH + 0.02), bevel=0.02)
    p.tone = 0.6
    p.box("BldStone", (tcx - hf + 0.3, tcy - hf + 0.3, 6.5), (tcx + hf - 0.3, tcy + hf - 0.3, 6.62))
    p.tone = None
    for cxq, cyq, sx, sy in ((tcx - hf, tcy - hf, 1, 1), (tcx + hf, tcy - hf, -1, 1), (tcx + hf, tcy + hf, -1, -1), (tcx - hf, tcy + hf, 1, -1)):
        quoins(p, "BldStone", cxq, cyq, sx, sy, 0.0, 6.2, rng, h=0.44, long=0.6, short=0.36, bevel=0.0)
    beam(p, "BldTimberDark", (tcx - hf + 0.2, tcy, 7.78), (tcx + hf - 0.2, tcy, 7.78), 0.16, 0.2)
    bell(p, (tcx, tcy, 6.9), s=1.05, yoke=False)
    p.box("BldIron", (tcx - 0.03, tcy - 0.03, 7.6), (tcx + 0.03, tcy + 0.03, 7.8))
    fan_roof(p, (tcx, tcy, TH + 1.9), square(tcx, tcy, hf + 0.24, TH - 0.02), rng, cw=0.42, ch=0.3)
    p.sphere("BldStone", 0.13, segs=8, rings=5, m=M((tcx, tcy, TH + 1.98)))
    cross(p, (tcx, tcy, TH + 2.05), s=0.8, t=0.04)
    return finish(p, parent, rng)


def church(parent, rng):
    p = BPart("church")
    p.bevel_min = 0.025
    W, D, H, T, PAR, E = 9.6, 16.0, 8.0, 0.6, 0.25, 0.05
    RISE = W / 2 * math.tan(math.radians(30))
    x0, x1, y0, y1 = -W / 2, W / 2, -D / 2, D / 2
    TS = 4.0
    tcx, tcy = x1 + TS / 2, y0 + 7.0
    plinth(p, x0, x1, y0, y1)
    plinth(p, tcx - TS / 2, tcx + TS / 2, tcy - TS / 2, tcy + TS / 2)
    mf, mr, mb, ml = wf_front(x0 - E, y0), wf_right(x1, y0), wf_back(x1, y1), wf_left(x0, y1)
    LF = W + 2 * E
    cx = LF / 2
    WALL = "BldPlasterRose"
    BASE, BW, BD = 0.62, 0.40, 0.26                    # stone base, white band, dark band
    HB = H + PAR

    def band(z):
        k = (z - BASE) % (BW + BD)
        return "BldMarble" if k < BW else "BldStoneDark"

    def bcuts(za, zb):
        out, z = [], BASE
        while z < zb - 0.01:
            for dz in (BW, BD):
                if za < z < zb:
                    out.append(z)
                z += dz
        return out
    # ---- banded front (white marble and dark stone), plastered gable
    PW, PZ, PS = 2.2, 0.54, 3.2
    RZ, RR = 6.5, 1.1
    wall_poly(p, WALL, outline(LF, HB, gable=RISE, doors=[door_notch(cx, PW, PS)]), [circle(cx, RZ, RR, 28)], m=mf, rim=T,
              reveal=T, grid=1.6, zcuts=bcuts(0, HB) + [HB, HB + 0.9, HB + 1.8],
              matfn=lambda x, z: "BldStone" if z < BASE else (band(z) if z < HB else WALL))
    p.add(WALL, [(0, T, H), (LF, T, H), (LF, T, HB), (cx, T, HB + RISE), (0, T, HB)], [(4, 3, 2, 1, 0)], m=mf)
    for sd in (-1, 1):                                 # banded corner strips
        xa = cx + sd * (LF / 2 - 0.3)
        zz, kk = BASE, 0
        p.box("BldStone", (xa - 0.36, -0.12, 0.0), (xa + 0.36, 0.02, BASE), bevel=0.02, m=mf)
        while zz < HB - 0.3:
            dz = BW if kk % 2 == 0 else BD
            p.box("BldMarble" if kk % 2 == 0 else "BldStoneDark", (xa - 0.3, -0.07, zz), (xa + 0.3, 0.02, min(zz + dz, HB - 0.3)), m=mf)
            zz += dz
            kk += 1
        p.box("BldStone", (xa - 0.36, -0.12, HB - 0.3), (xa + 0.36, 0.02, HB - 0.1), bevel=0.02, m=mf)
        # raking moulding and the row of little hanging blocks under it (Lombard band)
        zra = lambda dx: HB + RISE * (1 - dx / (LF / 2))
        a = mf @ Vector((cx + sd * (LF / 2 - 0.02), -0.06, zra(LF / 2 - 0.02) - 0.09))
        b = mf @ Vector((cx + sd * 0.1, -0.06, zra(0.1) - 0.09))
        beam(p, "BldStone", a, b, 0.12, 0.16, bevel=0.012)
        dxx = 0.35
        while dxx < LF / 2 - 0.5:
            xq = cx + sd * dxx
            p.box("BldMarble", (xq - 0.1, -0.05, zra(dxx) - 0.44), (xq + 0.1, 0.02, zra(dxx) - 0.2), m=mf)
            dxx += 0.42
    p.box("BldStone", (0.36, -0.1, HB - 0.1), (LF - 0.36, 0.02, HB + 0.04), bevel=0.012, m=mf)
    gable_coping(p, mf, LF, HB, RISE, T, rng, t=0.09)
    apex = HB + RISE
    p.box("BldStone", (cx - 0.25, T / 2 - 0.22, apex - 0.02), (cx + 0.25, T / 2 + 0.22, apex + 0.32), bevel=0.03, m=mf)
    cross(p, mf @ Vector((cx, T / 2, apex + 0.3)), s=1.1, slot="BldMarble", t=0.14)
    vring(p, "BldStone", cx, HB + 1.15, 0.36, 0.52, 0, 2 * PI, 12, mf, y0=-0.03, y1=0.05, rng=rng)
    prism(p, "BldGlass", circle(cx, HB + 1.15, 0.37, 14), -0.012, 0.0, mf)
    # portal: striped arch and jambs, marble columns carrying a projecting outer arch, panelled doors, steps
    R0 = PW / 2
    vring(p, ["BldMarble", "BldStoneDark"], cx, PS, R0, R0 + 0.42, 0, PI, 15, mf, rng=rng, tone=0.04)
    vring(p, "BldStone", cx, PS, R0 + 0.42, R0 + 0.7, 0, PI, 11, mf, y0=-0.42, y1=0.0, rng=rng)
    blocks(p, ["BldMarble", "BldStoneDark"], mf, cx - R0 - 0.21, PZ, PS, 0.42, rng, side=-1, h=0.33, alt=0.0, tone=0.04)
    blocks(p, ["BldMarble", "BldStoneDark"], mf, cx + R0 + 0.21, PZ, PS, 0.42, rng, side=1, h=0.33, alt=0.0, tone=0.04)
    for sd in (-1, 1):
        xc = cx + sd * (R0 + 0.56)
        mc = mf @ Matrix.Translation((xc, -0.21, 0))
        p.box("BldStone", (-0.22, -0.22, PZ), (0.22, 0.22, PZ + 0.24), bevel=0.025, m=mc)
        p.lathe("BldMarble", [(0.17, PZ + 0.24), (0.17, PZ + 0.3), (0.125, PZ + 0.38), (0.115, PS - 0.34), (0.14, PS - 0.28), (0.2, PS - 0.2)],
                segs=12, m=mc)
        p.box("BldStone", (-0.24, -0.23, PS - 0.2), (0.24, 0.23, PS), bevel=0.02, m=mc)
    panel_door(p, mf, cx, PW, PZ, PS, rng, recess=0.36)
    p.box("BldMarble", (cx - R0, 0.3, PS), (cx + R0, 0.46, PS + 0.09), m=mf)
    cross(p, mf @ Vector((cx, 0.34, PS + 0.25)), s=0.5, slot="BldBronze", t=0.045)
    steps(p, 0.0, y0, [5.6, 4.8, 4.0], depth=0.38, rise=0.18, rng=rng)
    threshold(p, -3.6, 3.6, y0 - 3.7, y0 - 1.1, top=0.04)
    rose(p, mf, cx, RZ, RR, rng, ring=["BldMarble", "BldStoneDark"], spokes=12, T=T, n_ring=24, ring_w=0.32)
    vring(p, "BldStone", cx, RZ, RR + 0.33, RR + 0.42, 0, 2 * PI, 16, mf, y0=-0.09, y1=0.0, rng=rng)
    # ---- plastered side walls: pilaster strips, tall arched windows, stone base, eave with brackets
    for mm, wins, strips in ((mr, [2.5, 11.1, 14.0], [0.3, 4.6, 9.6, 12.55, 15.7]), (ml, [2.3, 6.1, 9.9, 13.7], [0.3, 4.2, 8.0, 11.8, 15.7])):
        wall_poly(p, WALL, outline(D, H), [arch_hole(xw, 0.72, 3.5, 5.6, 10) for xw in wins], m=mm, rim=T, reveal=0.34, grid=1.3,
                  skip_sides=True)
        for xw in wins:
            arch_window(p, mm, xw, 0.72, 3.5, 5.6, rng, T=0.34, ring="BldMarble", ring_w=0.16)
        for xs in strips:
            p.box("BldMarble", (xs - 0.26, -0.06, 0.7), (xs + 0.26, 0.02, H - 0.4), m=mm)
        p.box("BldStone", (0.0, -0.08, 0.0), (D, 0.02, 0.7), bevel=0.015, m=mm)
        p.box("BldMarble", (0.0, -0.1, H - 0.4), (D, 0.02, H - 0.24), bevel=0.01, m=mm)
        p.box("BldStone", (0.0, -0.16, H - 0.14), (D, 0.02, H), bevel=0.012, m=mm)
        xq = 0.25
        while xq < D:
            p.box("BldStone", (xq - 0.07, -0.13, H - 0.28), (xq + 0.07, 0.0, H - 0.14), m=mm)
            xq += 0.62
    # ---- back gable, apse
    wall_poly(p, WALL, outline(W, H, gable=RISE), [], m=mb, rim=T, grid=1.3, skip_sides=True)
    p.box("BldStone", (0.0, -0.08, 0.0), (W, 0.02, 0.7), bevel=0.015, m=mb)
    AR, AH = 3.2, 6.0
    pts = apse(p, y1, AR, AH, WALL, rng, nseg=5, win=([0, 2, 4], 0.5, 3.0, 4.3), base=("BldStone", 0.7))
    k = (AR + 0.25) / AR
    fan_roof(p, (0, y1, AH + 1.9), [(q[0] * k, y1 + (q[1] - y1) * k, AH) for q in pts], rng, closed=False, cw=0.45, ch=0.32)
    # ---- nave roof
    zr = H + RISE
    pitch = math.atan2(RISE, W / 2)
    ya, yb = y0 + T - 0.02, y1 + 0.24
    for s in (-1, 1):
        mt, width = frame((0, ya, zr), (0, yb, zr), (s, 0), pitch)
        slate_slope(p, mt, width, (W / 2 + 0.34) / math.cos(pitch), rng, cw=0.64, ch=0.46)
    ridge_tiles(p, (0, ya + 0.3, zr + 0.05), (0, yb + 0.02, zr + 0.05), rng)
    # ---- bell tower: plastered shaft with stone corners, banded belfry with paired openings, small cap
    T1, T2, TT = 12.0, 15.6, 0.6
    hf = TS / 2
    for i, mm in enumerate((wf_front(tcx - hf, tcy - hf), wf_right(tcx + hf, tcy - hf), wf_back(tcx + hf, tcy + hf), wf_left(tcx - hf, tcy + hf))):
        hs = [arch_hole(hf - 0.62, 0.86, 12.95, 14.2, 10), arch_hole(hf + 0.62, 0.86, 12.95, 14.2, 10)]
        if i != 3:
            hs += [rect(hf - 0.13, hf + 0.13, 4.4, 5.5), rect(hf - 0.13, hf + 0.13, 8.4, 9.5)]
        wall_poly(p, WALL, outline(TS, T1), hs[2:], m=mm, rim=TT, reveal=0.3, grid=2.0, skip_sides=True,
                  zcuts=[0.7, 3.0, 6.0, 9.0], matfn=lambda x, z: "BldStone" if z < 0.7 else WALL)
        for hh in hs[2:]:
            p.box("BldDark", (hh[0][0], 0.3, hh[0][1]), (hh[2][0], 0.32, hh[2][1]), m=mm)
        wall_poly(p, WALL, outline(TS, T2, z0=T1), hs[:2], m=mm, rim=TT, grid=2.0, back=True, skip_sides=True,
                  zcuts=bcuts(T1, T2), matfn=lambda x, z: band(z))
        for xo in (hf - 0.62, hf + 0.62):
            vring(p, "BldStone", xo, 14.2, 0.43, 0.6, 0, PI, 7, mm, rng=rng)
        p.lathe("BldMarble", [(0.11, 12.95), (0.085, 13.05), (0.08, 14.05), (0.13, 14.2)], segs=8, m=mm @ Matrix.Translation((hf, TT / 2, 0)))
        p.box("BldStone", (hf - 1.12, -0.08, 12.84), (hf + 1.12, TT, 12.95), bevel=0.012, m=mm)
        if i != 3:
            for zz in (5.5, 9.5):
                p.box("BldStone", (hf - 0.25, -0.035, zz), (hf + 0.25, 0.1, zz + 0.16), bevel=0.012, m=mm)
    for za, zb, out in ((5.9, 6.08, 0.06), (T1 - 0.2, T1, 0.1), (T2 - 0.34, T2 - 0.16, 0.08), (T2 - 0.16, T2 + 0.02, 0.2)):
        p.box("BldStone", (tcx - hf - out, tcy - hf - out, za), (tcx + hf + out, tcy + hf + out, zb), bevel=0.02)
    p.tone = 0.6
    p.box("BldStone", (tcx - hf + 0.3, tcy - hf + 0.3, 12.6), (tcx + hf - 0.3, tcy + hf - 0.3, 12.75))
    p.tone = None
    for cxq, cyq, sx, sy in ((tcx - hf, tcy - hf, 1, 1), (tcx + hf, tcy - hf, -1, 1), (tcx + hf, tcy + hf, -1, -1), (tcx - hf, tcy + hf, 1, -1)):
        quoins(p, "BldStone", cxq, cyq, sx, sy, 0.7, T1 - 0.2, rng, h=0.47, long=0.62, short=0.38, bevel=0.0)
        px, py = cxq + sx * 0.12, cyq + sy * 0.12
        p.box("BldStone", (px - 0.24, py - 0.24, T2), (px + 0.24, py + 0.24, T2 + 0.4), bevel=0.02)
        p.cyl("BldStone", 0.26, 0.85, segs=4, m=M((px, py, T2 + 0.4), (0, 0, 45)), r2=0.03, smooth=False)
    beam(p, "BldTimberDark", (tcx - hf + 0.2, tcy, 14.5), (tcx + hf - 0.2, tcy, 14.5), 0.2, 0.24)
    bell(p, (tcx, tcy, 13.15), s=1.5, yoke=False)
    p.box("BldIron", (tcx - 0.04, tcy - 0.04, 14.2), (tcx + 0.04, tcy + 0.04, 14.5))
    fan_roof(p, (tcx, tcy, T2 + 2.2), square(tcx, tcy, hf + 0.02, T2 + 0.02), rng, cw=0.42, ch=0.3)
    p.sphere("BldMarble", 0.17, segs=8, rings=5, m=M((tcx, tcy, T2 + 2.32)))
    cross(p, (tcx, tcy, T2 + 2.42), s=0.95, t=0.05)
    return finish(p, parent, rng)


# ================================================================ building-site kit
RUN = 2.4            # every run piece is this long (along +X from its pivot)


def clamp(p, x=None, z=None):
    for v in p.bm.verts:
        if x is not None:
            v.co.x = min(max(v.co.x, x[0]), x[1])
        if z is not None:
            v.co.z = min(max(v.co.z, z[0]), z[1])


def stone_course(p, rng, x0, x1, za, zb, T, slot="BldFieldstone", gaps=0.0, hvar=0.05, lmin=0.26, lmax=0.52, bevel=0.035):
    """One course of rough stones along x, each the full thickness of the wall."""
    x = x0
    while x < x1 - 0.02:
        w = rng.uniform(lmin, lmax)
        if x1 - (x + w) < lmin * 0.7:
            w = x1 - x
        if rng.random() >= gaps:
            h = (zb - za) - rng.uniform(0.0, hvar)
            rock(p, slot, (w - 0.012, T * rng.uniform(0.93, 1.04), h), rng,
                 m=M((x + w / 2, rng.uniform(-0.012, 0.012), za), (0, 0, rng.uniform(-2.5, 2.5))), jitter=0.016, bevel=bevel)
        x += w


def site_footing(parent, rng):
    p = BPart("site_footing")
    T = 0.55
    p.fix = 1
    p.box("BldPlinth", (0, -T / 2 + 0.03, -1.2), (RUN, T / 2 - 0.03, 0.2))
    p.fix = 0
    stone_course(p, rng, 0, RUN, -0.04, 0.25, T, lmin=0.4, lmax=0.75, hvar=0.03, bevel=0.045)
    stone_course(p, rng, 0, RUN, 0.25, 0.5, T * 0.94, lmin=0.34, lmax=0.62, hvar=0.06, bevel=0.045)
    clamp(p, x=(0.0, RUN), z=(-1.2, 0.5))
    return finish(p, parent, rng)


def site_wall(parent, rng):
    p = BPart("site_wall")
    T = 0.4
    p.fix = 1
    p.box("BldRubble", (0, -T / 2, 0.0), (RUN, T / 2, 0.9))
    p.fix = 0
    stone_course(p, rng, 0, RUN, 0.86, 1.0, T * 1.02, hvar=0.05, lmin=0.2, lmax=0.4, bevel=0.03)
    for sd in (-1, 1):                      # a few stones standing a little proud of each face
        for k in range(5):
            w, h = rng.uniform(0.22, 0.4), rng.uniform(0.12, 0.2)
            rock(p, "BldFieldstone", (w, 0.1, h), rng,
                 m=M((0.25 + k * 0.47 + rng.uniform(-0.06, 0.06), sd * (T / 2 - 0.022), rng.uniform(0.06, 0.62))), jitter=0.012, bevel=0.03)
    clamp(p, x=(0.0, RUN), z=(0.0, 1.0))
    return finish(p, parent, rng)


def site_wall_top(parent, rng):
    p = BPart("site_wall_top")
    T = 0.4
    p.fix = 1
    p.box("BldRubble", (0.06, -T / 2 + 0.06, 0.0), (RUN - 0.06, T / 2 - 0.06, 0.1))
    p.fix = 0
    stone_course(p, rng, 0, RUN, 0.0, 0.2, T * 1.02, hvar=0.04, gaps=0.0, bevel=0.03)
    stone_course(p, rng, 0, RUN, 0.2, 0.4, T * 1.0, hvar=0.07, gaps=0.42, bevel=0.03)
    rock(p, "BldFieldstone", (0.3, 0.22, 0.14), rng, m=M((0.75, 0.02, 0.2), (0, 9, 30)), jitter=0.016, bevel=0.03)
    clamp(p, x=(0.0, RUN), z=(0.0, 0.4))
    return finish(p, parent, rng)


def site_scaffold(parent, rng):
    out = {}
    DEEP, HI = 0.8, 2.0
    yo, yi = -DEEP + 0.05, -0.1
    # one bay: the pair of standing poles at its start, ledgers, cross pieces, plank deck, brace
    p = BPart("Bay")
    for y in (yo, yi):
        pole(p, (0, y, 0), (0, y, HI), 0.05, rng, taper=1.0, segs=8)
        pole(p, (-0.14, y - 0.07, 1.82), (RUN + 0.14, y - 0.07, 1.82), 0.04, rng, taper=0.9)
        lash(p, (0, y - 0.035, 1.82), (0.6, 0, 1), 0.075, rng)
    pole(p, (-0.1, yo - 0.07, 1.0), (RUN + 0.1, yo - 0.07, 1.0), 0.033, rng, taper=0.9)
    lash(p, (0, yo - 0.035, 1.0), (0.6, 0, 1), 0.07, rng)
    for x in (0.09, 1.25):
        pole(p, (x, yo - 0.16, 1.9), (x, 0.28, 1.9), 0.038, rng, taper=0.92)
        lash(p, (x, yo - 0.07, 1.86), (1, 0.5, 0), 0.06, rng, turns=2)
    pole(p, (0.06, yo - 0.13, 0.12), (RUN - 0.04, yo - 0.13, 1.76), 0.033, rng, taper=0.9)
    lash(p, (0.03, yo - 0.07, 0.12), (0, 0.4, 1), 0.075, rng, turns=2)
    for k in range(3):
        y = yo + 0.11 + k * 0.235
        p.tone = 1.0 + rng.uniform(-0.12, 0.1)
        p.box("BldTimber", (-0.05 + rng.uniform(-0.02, 0.03), y - 0.11, 1.955), (RUN + 0.04 + rng.uniform(-0.03, 0.02), y + 0.11, 1.998),
              bevel=0.006, m=M((0, 0, 0), (0, 0, rng.uniform(-0.4, 0.4))))
    p.tone = None
    clamp(p, z=(0.0, HI))
    out["Bay"] = finish(p, node("Bay", parent), rng, "Bay_mesh")
    # the pair of poles that closes the last bay of a run
    p = BPart("End")
    p._mi("BldRope")       # rope first here, timber first in Bay: see BUILDINGS.md (vertex colour and first surfaces)
    for y in (yo, yi):
        pole(p, (0, y, 0), (0, y, HI), 0.05, rng, taper=1.0, segs=8)
        lash(p, (0, y - 0.035, 1.82), (0.6, 0, 1), 0.075, rng)
    lash(p, (0, yo - 0.035, 1.0), (0.6, 0, 1), 0.07, rng)
    clamp(p, z=(0.0, HI))
    out["End"] = finish(p, node("End", parent), rng, "End_mesh")
    return out


def site_ladder(parent, rng):
    p = BPart("site_ladder")
    foot, top = Vector((0, -1.21, 0.0)), Vector((0, -0.05, 3.83))
    for sd in (-1, 1):
        pole(p, foot + Vector((sd * 0.23, 0, 0)), top + Vector((sd * 0.19, 0, 0)), 0.032, rng, taper=0.85)
    for k in range(12):
        t = (k + 0.8) / 13
        c = foot.lerp(top, t)
        w = 0.23 + (0.19 - 0.23) * t + 0.05
        p.tone = 1.0 + rng.uniform(-0.1, 0.1)
        rod(p, "BldTimber", c + Vector((-w, 0, 0)), c + Vector((w, 0, 0)), 0.017, segs=6)
    p.tone = None
    return finish(p, parent, rng)


def site_rafters(parent, rng):
    p = BPart("site_rafters")
    HALF = 3.0
    rise = HALF * math.tan(math.radians(30))
    for sd in (-1, 1):
        p.tone = 1.0 + rng.uniform(-0.08, 0.06)
        p.box("BldTimber", (0, sd * (HALF - 0.1) - 0.08, -0.07), (RUN, sd * (HALF - 0.1) + 0.08, 0.05), bevel=0.008)
    p.tone = 0.95
    p.box("BldTimber", (0, -0.055, rise - 0.2), (RUN, 0.055, rise - 0.02), bevel=0.008)
    for i, x in enumerate((0.3, 0.9, 1.5, 2.1)):
        for sd in (-1, 1):
            p.tone = 1.0 + rng.uniform(-0.12, 0.08)
            beam(p, "BldTimber", (x, sd * (HALF + 0.28), 0.1 - 0.28 * math.tan(math.radians(30))), (x, sd * 0.02, rise + 0.09), 0.085, 0.14)
        if i % 2 == 0:
            p.tone = 1.0 + rng.uniform(-0.1, 0.05)
            p.box("BldTimber", (x + 0.045, -1.35, 0.92), (x + 0.115, 1.35, 1.04), bevel=0.006)
    for k in range(4):                       # the first roofing laths nailed on, front side only
        d = 0.35 + k * 0.42
        y = -(HALF + 0.2) + d * math.cos(math.radians(30))
        z = 0.1 - 0.2 * math.tan(math.radians(30)) + d * math.sin(math.radians(30)) + 0.095
        p.tone = 1.0 + rng.uniform(-0.1, 0.12)
        p.box("BldTimber", (0.0, y - 0.03, z), (RUN, y + 0.03, z + 0.03), m=M((0, 0, 0), (0, 0, 0)))
    p.tone = None
    return finish(p, parent, rng)


def bucket(p, m, rng, r=0.16, h=0.28, bail=True):
    p.tone = 1.0 + rng.uniform(-0.06, 0.06)
    p.lathe("BldTimber", [(r * 0.8, 0), (r, h), (r * 0.9, h), (r * 0.74, 0.03), (0, 0.03)], segs=12, m=m,
            rfn=lambda i, j, a, rr: rr * (1.0 - 0.02 * (i % 2)), cap_bottom=True)
    p.tone = None
    for zf in (0.2, 0.75):
        rr = r * (0.8 + 0.2 * zf) + 0.003
        p.cyl("BldIron", rr, 0.028, segs=12, m=m @ Matrix.Translation((0, 0, h * zf)), cap=(False, False))
    if bail:
        pts = [(r * math.cos(t), 0, h - 0.02 + r * 1.15 * math.sin(t)) for t in [PI * i / 8 for i in range(9)]]
        p.sweep("BldIron", pts, radius=0.007, segs=4, m=m)


def mound(p, slot, r, h, rng, m=None, segs=14, rings=5, lump=0.16):
    ph = Vector((rng.uniform(0, 30), rng.uniform(0, 30), 0))
    rows = []
    for j in range(rings + 1):
        t = j / rings
        rr = r * (1 - t) ** 0.8 + 0.001
        zz = h * (1 - (1 - t) ** 1.7)
        rows.append([(rr * math.cos(2 * PI * i / segs) * (1 + lump * noise.noise(ph + Vector((math.cos(2 * PI * i / segs) * 1.2, math.sin(2 * PI * i / segs) * 1.2, t)))),
                      rr * math.sin(2 * PI * i / segs) * (1 + lump * noise.noise(ph + Vector((math.sin(2 * PI * i / segs) * 1.2, t, 3.0)))),
                      zz - (0.03 if j == 0 else 0.0)) for i in range(segs)])
    verts = [q for row in rows for q in row]
    faces = []
    for j in range(rings):
        for i in range(segs):
            i2 = (i + 1) % segs
            faces.append((j * segs + i, j * segs + i2, (j + 1) * segs + i2, (j + 1) * segs + i))
    p.add(slot, verts, faces, m=m, smooth=True)


def shovel(p, a, b, rng):
    a, b = Vector(a), Vector(b)
    pole(p, a, b, 0.018, rng, taper=1.0, segs=6)
    d = (a - b).normalized()
    q = d.to_track_quat("Z", "Y").to_matrix().to_4x4()
    p.box("BldIron", (-0.09, -0.006, -0.02), (0.09, 0.006, 0.24), m=Matrix.Translation(a - d * 0.02) @ q)


def coppo_tile(p, m, rng, L=0.42):
    ru, rl = 0.062, 0.085
    U = [(ru * math.cos(PI * i / 4), 0, ru * 0.9 * math.sin(PI * i / 4)) for i in range(5)]
    Lw = [(rl * math.cos(PI * i / 4), L, rl * 0.9 * math.sin(PI * i / 4)) for i in range(5)]
    p.tone = 1.0 + rng.uniform(-0.16, 0.12)
    p.add("BldCoppo", U + Lw, [(i, 5 + i, 6 + i, i + 1) for i in range(4)] + [(9, 8, 7, 6, 5), (0, 1, 2, 3, 4)], m=m, smooth=True)
    p.tone = None


def site_props(parent, rng):
    out = {}

    def done(p, name):
        out[name] = finish(p, node(name, parent), rng, name + "_mesh")
    # mortar tub with a hoe
    p = BPart("MortarTub")
    p.lathe("BldTimber", [(0.40, 0), (0.47, 0.3), (0.44, 0.3), (0.38, 0.04), (0, 0.04)], segs=18,
            rfn=lambda i, j, a, rr: rr * (1.0 - 0.016 * (i % 2)), cap_bottom=True)
    for z in (0.06, 0.22):
        p.cyl("BldIron", 0.40 + 0.07 * z / 0.3 + 0.004, 0.03, segs=18, m=M((0, 0, z)), cap=(False, False))
    rows = [[(0.43 * (j / 3) * math.cos(2 * PI * i / 18), 0.43 * (j / 3) * math.sin(2 * PI * i / 18),
              0.215 + 0.018 * noise.noise(Vector((i * 0.9, j * 1.3, 4.0)))) for j in range(4)] for i in range(18)]
    p.grid("BldMortar", rows, close_u=True, flip=True)
    pole(p, (0.12, -0.05, 0.23), (-0.95, 0.35, 0.72), 0.02, rng, taper=1.0, segs=6)
    p.box("BldIron", (-0.1, -0.006, -0.19), (0.1, 0.006, 0.02), m=M((0.14, -0.06, 0.24), (62, 0, 20)))
    for q in ((0.62, 0.2, 0.0), (0.7, -0.1, 0.0)):
        p.sphere("BldMortar", (0.11, 0.09, 0.03), segs=7, rings=3, m=M(q))
    done(p, "MortarTub")
    # stack of dressed stone blocks
    p = BPart("StoneStack")
    for x in (-0.5, 0.5):
        p.box("BldTimber", (x - 0.04, -0.4, 0.0), (x + 0.04, 0.4, 0.05), bevel=0.006)
    for lay, n in enumerate((6, 5, 3)):
        for k in range(n):
            cx_ = (k % 3 - 1) * 0.54 + rng.uniform(-0.02, 0.02) + (0.12 if lay == 1 else 0.0)
            cy_ = (k // 3 - 0.5) * 0.36 + rng.uniform(-0.015, 0.015)
            p.tone = 1.0 + rng.uniform(-0.09, 0.08)
            p.rbox("BldStone", (0.5, 0.32, 0.22), rng, bevel=0.018, jitter=0.006, m=M((cx_, cy_, 0.05 + lay * 0.225), (0, 0, rng.uniform(-3, 3))))
    p.tone = None
    done(p, "StoneStack")
    # timber stack on bearers
    p = BPart("TimberStack")
    for x in (-1.0, 1.0):
        p.box("BldTimber", (x - 0.06, -0.42, 0.0), (x + 0.06, 0.42, 0.09), bevel=0.006)
    z = 0.09
    for lay, n in enumerate((5, 4, 3)):
        for k in range(n):
            p.tone = 1.0 + rng.uniform(-0.14, 0.1)
            y = (k - (n - 1) / 2) * 0.16 + rng.uniform(-0.01, 0.01)
            dx = rng.uniform(-0.1, 0.1)
            p.box("BldTimber", (-1.5 + dx, y - 0.068, z), (1.5 + dx, y + 0.068, z + 0.13), bevel=0.008, m=M((0, 0, 0), (0, 0, rng.uniform(-0.6, 0.6))))
        z += 0.13
        if lay < 2:
            for x in (-0.9, 0.9):
                p.tone = 0.9
                p.box("BldTimber", (x - 0.03, -0.4, z), (x + 0.03, 0.4, z + 0.03))
            z += 0.03
    p.tone = None
    for k in range(4):
        pole(p, (-1.4, 0.55 + k * 0.1, 0.045 + (0.08 if k == 3 else 0)), (1.6, 0.5 + k * 0.11, 0.04 + (0.08 if k == 3 else 0)), 0.045, rng, taper=0.8)
    done(p, "TimberStack")
    # heap of sand with a shovel
    p = BPart("SandHeap")
    mound(p, "BldSand", 0.95, 0.52, rng)
    shovel(p, (0.2, -0.1, 0.33), (0.75, -0.55, 1.25), rng)
    done(p, "SandHeap")
    # wooden wheelbarrow
    p = BPart("Wheelbarrow")
    for sd in (-1, 1):
        p.tone = 1.0 + rng.uniform(-0.08, 0.06)
        beam(p, "BldTimber", (sd * 0.2, -0.78, 0.2), (sd * 0.36, 0.95, 0.58), 0.05, 0.06)
        beam(p, "BldTimber", (sd * 0.3, 0.42, 0.0), (sd * 0.31, 0.42, 0.46), 0.045, 0.05)
        pts = [(-0.42, 0.34), (0.5, 0.42), (0.62, 0.72), (-0.6, 0.62)]
        prism(p, "BldTimber", pts, -0.015, 0.015, M((sd * 0.3, 0, 0), (0, 0, 90)) @ M((0, 0, 0), (0, 0, 0)))
    p.tone = 0.92
    p.box("BldTimber", (-0.3, -0.42, 0.33), (0.3, 0.5, 0.36), m=M((0, 0, 0), (-4.9, 0, 0)))
    p.box("BldTimber", (-0.3, -0.62, 0.34), (0.3, -0.59, 0.64), m=M((0, 0, 0), (-18, 0, 0)))
    p.tone = None
    p.lathe("BldTimber", [(0.0, -0.025), (0.2, -0.025), (0.2, 0.025), (0.0, 0.025)], segs=14, m=M((0, -0.78, 0.21), (0, 90, 0)), smooth=False)
    p.lathe("BldIron", [(0.2, -0.03), (0.213, -0.03), (0.213, 0.03), (0.2, 0.03)], segs=14, m=M((0, -0.78, 0.21), (0, 90, 0)))
    rod(p, "BldIron", (-0.24, -0.78, 0.21), (0.24, -0.78, 0.21), 0.015, segs=6)
    mound(p, "BldSand", 0.3, 0.2, rng, m=M((0, 0.02, 0.36)), segs=10, rings=3)
    done(p, "Wheelbarrow")
    # pile of roof tiles (coppi)
    p = BPart("TilePile")
    p._mi("BldTimber")
    for sx, n in ((-0.3, 9), (-0.1, 11), (0.1, 10), (0.3, 6)):
        for k in range(n):
            coppo_tile(p, M((sx + rng.uniform(-0.006, 0.006), -0.21 + rng.uniform(-0.012, 0.012), 0.0 + k * 0.028), (0, 0, rng.uniform(-1.5, 1.5))), rng)
    for q, r in (((0.52, -0.12, 0.0), (0, 0, 24)), ((0.5, -0.3, 0.075), (-9, 0, 96)), ((-0.56, 0.0, 0.0), (0, 0, -40))):
        coppo_tile(p, M(q, r), rng)
    p.box("BldTimber", (-0.42, -0.24, -0.0), (0.42, -0.18, 0.02))
    done(p, "TilePile")
    return out


# ================================================================ town founding site

def townsite_stake(parent, rng):
    out = {}
    p = BPart("Stake")
    p._mi("BldRope")
    lean = M((0, 0, 0), (3.5, -2.5, 0))
    p.tone = 1.0 + rng.uniform(-0.05, 0.05)
    p.lathe("BldTimber", [(0.02, -0.02), (0.04, 0.1), (0.036, 0.86), (0.024, 0.9)], segs=7, m=lean, cap_top=True)
    p.tone = None
    lash(p, lean @ Vector((0, 0, 0.74)), (0, 0, 1), 0.04, rng, turns=3, rr=0.01)
    # a rag tied on as a flag
    rows = []
    for i in range(6):
        u = i / 5
        rows.append([(0.035 + u * 0.3, 0.035 * math.sin(u * 5.5 + 0.5) * (0.4 + u), 0.84 - v * 0.17 * (1 - 0.25 * u) - 0.05 * u * u) for v in (0.0, 0.5, 1.0)])
    p.grid("BldCloth", rows, m=lean, smooth=True)
    out["Stake"] = finish(p, node("Stake", parent), rng, "Stake_mesh")
    p = BPart("Rope")
    L, sag = 3.7, 0.2
    pts = [(L * i / 16, 0.0, 0.74 - sag * (1 - (2 * i / 16 - 1) ** 2)) for i in range(17)]
    p.sweep("BldRope", pts, radius=0.011, segs=5)
    out["Rope"] = finish(p, node("Rope", parent), rng, "Rope_mesh")
    return out


def townsite_shaft(parent, rng):
    p = BPart("townsite_shaft")
    # the hole: a dark floor a little above the ground and an earth side
    n = 18
    p.add("BldDark", [(0.86 * math.cos(2 * PI * i / n), 0.86 * math.sin(2 * PI * i / n), 0.05) for i in range(n)], [tuple(range(n))])
    p.tone = 0.5
    p.lathe("BldEarth", [(0.95, 0.42), (0.86, 0.05)], segs=n)
    p.tone = None
    k, a = 0, 0.0
    while a < 2 * PI - 0.2:                        # ring of rough stones round it
        w = rng.uniform(0.42, 0.66)
        da = w / 1.12
        if 2 * PI - (a + da) < 0.3:
            da = 2 * PI - a
        am = a + da / 2
        rock(p, "BldFieldstone", (0.44 + rng.uniform(-0.05, 0.08), da * 1.12 - 0.02, rng.uniform(0.27, 0.4)), rng,
             m=M((1.12 * math.cos(am), 1.12 * math.sin(am), -0.03), (0, 0, math.degrees(am) + rng.uniform(-6, 6))), jitter=0.03, bevel=0.05, cuts=1)
        if k in (1, 2, 3, 6):                      # a second course begun on one side
            rock(p, "BldFieldstone", (0.4, da * 0.95, rng.uniform(0.2, 0.27)), rng,
                 m=M((1.12 * math.cos(am + 0.2), 1.12 * math.sin(am + 0.2), 0.3), (0, 0, math.degrees(am) + rng.uniform(-8, 8))), jitter=0.025, bevel=0.045, cuts=1)
        a += da
        k += 1
    # spoil heap with a shovel and a few stones
    mound(p, "BldEarth", 1.15, 0.62, rng, m=M((-2.35, 0.75, 0.0)), segs=16, rings=5, lump=0.22)
    shovel(p, (-1.95, 0.35, 0.36), (-1.45, -0.1, 1.3), rng)
    for q in ((-1.45, 1.6, 0.0), (-3.2, 0.0, 0.0), (-2.7, 1.85, 0.0), (-1.3, 0.2, 0.0)):
        rock(p, "BldFieldstone", (rng.uniform(0.2, 0.34), rng.uniform(0.16, 0.26), rng.uniform(0.1, 0.18)), rng, m=M(q, (0, 0, rng.uniform(0, 180))), jitter=0.02)
    # tripod of three poles lashed at the top, pulley, rope and bucket
    top = Vector((0, 0, 2.95))
    feet = []
    for i in range(3):
        a = 2 * PI * i / 3 + 0.5
        f = Vector((1.78 * math.cos(a), 1.78 * math.sin(a), 0.0))
        d = (top - f).normalized()
        side = Vector((-math.sin(a), math.cos(a), 0)) * 0.06
        pole(p, f, top + d * 0.32 + side, 0.062, rng, taper=0.72, segs=8)
        feet.append((f, d))
    lash(p, top + Vector((0, 0, 0.03)), (0, 0, 1), 0.13, rng, turns=5, rr=0.014)
    pz = 2.42
    p.sweep("BldRope", [top + Vector((0, 0, -0.02)), Vector((0.0, 0.0, pz + 0.16))], radius=0.012, segs=5)
    mp = M((0, 0, pz), (90, 0, 25))
    p.lathe("BldTimber", [(0.0, -0.022), (0.1, -0.022), (0.11, -0.012), (0.09, 0.0), (0.11, 0.012), (0.1, 0.022), (0.0, 0.022)], segs=12, m=mp)
    for sy in (-0.032, 0.032):
        p.box("BldIron", (-0.018, -0.14, sy - 0.004), (0.018, 0.17, sy + 0.004), m=mp)
    rod(p, "BldIron", mp @ Vector((0, 0, -0.04)), mp @ Vector((0, 0, 0.04)), 0.009, segs=5)
    dirx = Vector((math.cos(math.radians(25)), math.sin(math.radians(25)), 0))
    bz = 0.72
    f0, d0 = feet[0]
    tie = f0 + d0 * 1.15
    rp = [Vector((0, 0, bz + 0.5)) - dirx * 0.1, Vector((0, 0, pz)) - dirx * 0.1]
    rp += [Vector((0, 0, pz)) + dirx * 0.1 * math.cos(t) * -1 + Vector((0, 0, 0.1 * math.sin(t))) for t in [PI * i / 6 for i in range(1, 6)]]
    rp += [Vector((0, 0, pz)) + dirx * 0.1, (Vector((0, 0, pz)) + dirx * 0.1).lerp(tie, 0.5) + Vector((0, 0, -0.12)), tie]
    p.sweep("BldRope", rp, radius=0.012, segs=5)
    lash(p, tie, d0, 0.06, rng, turns=4, rr=0.012)
    bucket(p, Matrix.Translation(Vector((0, 0, bz)) - dirx * 0.1) @ M(rot=(0, 0, 40)), rng, r=0.19, h=0.32)
    for i, (q, r) in enumerate((((1.7, -1.5, 0.0), (0, 0, 14)), ((1.78, -1.28, 0.0), (0, 0, 9)), ((1.9, -1.4, 0.045), (0, 0, 28)))):
        p.tone = 1.0 + rng.uniform(-0.1, 0.1)
        p.box("BldTimber", (-1.1, -0.1, 0.0), (1.1, 0.1, 0.045), bevel=0.006, m=M(q, r))
    p.tone = None
    return finish(p, parent, rng)


def stone_heap(p, n, radius, rng, slots=("BldFieldstone", "BldFieldstoneGrey")):
    placed = []
    for k in range(n):
        s = (rng.uniform(0.3, 0.56), rng.uniform(0.24, 0.4), rng.uniform(0.17, 0.3))
        r = (s[0] + s[1]) / 4
        for _ in range(30):
            a, d = rng.uniform(0, 2 * PI), radius * math.sqrt(rng.random()) * (1.0 if k < n * 0.55 else 0.55)
            x, y = d * math.cos(a) * 1.25, d * math.sin(a) * 0.85
            z = 0.0
            for (px, py, pr, pt) in placed:
                if math.hypot(x - px, y - py) < 0.62 * (r + pr):
                    z = max(z, pt - 0.07)
            if z < 0.28 * (1 + radius) or _ > 20:
                break
        placed.append((x, y, r, z + s[2]))
        rock(p, slots[0] if (k * 7) % 3 else slots[1], s, rng, m=M((x, y, z - 0.02), (rng.uniform(-6, 6), rng.uniform(-6, 6), rng.uniform(0, 180))),
             jitter=0.035, bevel=0.05, tone=0.13)


def townsite_stone(parent, rng):
    out = {}
    for name, n, rad in (("Heap1", 7, 0.42), ("Heap2", 18, 0.72), ("Heap3", 40, 1.05)):
        p = BPart(name)
        p._mi("BldFieldstoneGrey" if name == "Heap2" else "BldFieldstone")
        stone_heap(p, n, rad, rng)
        out[name] = finish(p, node(name, parent), rng, name + "_mesh")
    return out


def townsite_coin(parent, rng):
    p = BPart("townsite_coin")
    p._mi("BldDark")
    W, Dp, Hb = 0.64, 0.4, 0.27
    mx = M((0, 0, 0), (0, 0, 90))                     # prism frame: local x -> world y, extrude along world -x
    for k in range(3):                               # body: three boards a side round a core
        p.tone = 1.0 + rng.uniform(-0.1, 0.08)
        za, zb = 0.02 + k * (Hb - 0.02) / 3, 0.02 + (k + 1) * (Hb - 0.02) / 3 - 0.004
        p.box("BldTimberDark", (-W / 2, -Dp / 2, za), (W / 2, Dp / 2, zb), bevel=0.006)
    p.tone = None
    lid = [(-Dp / 2, Hb + 0.004)] + [(-(Dp / 2) * math.cos(PI * i / 8), Hb + 0.004 + 0.13 * math.sin(PI * i / 8)) for i in range(1, 8)] + [(Dp / 2, Hb + 0.004)]
    p.tone = 1.04
    prism(p, "BldTimberDark", lid, -W / 2, W / 2, mx)
    p.tone = None
    band = [(q[0] * 1.03, Hb + 0.004 + (q[1] - Hb - 0.004) * 1.06) for q in lid]
    for x in (-W / 2 + 0.05, 0.0, W / 2 - 0.05):
        prism(p, "BldIron", band, x - 0.022, x + 0.022, mx)
        for sy in (-1, 1):
            p.box("BldIron", (x - 0.022, sy * Dp / 2 - 0.006, 0.0), (x + 0.022, sy * Dp / 2 + 0.006, Hb), m=None)
        for zz in (0.06, 0.2):
            p.box("BldIron", (x - 0.009, -Dp / 2 - 0.012, zz), (x + 0.009, -Dp / 2 - 0.004, zz + 0.018))
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.box("BldIron", (sx * W / 2 - 0.012 * (1 + sx), sy * Dp / 2 - 0.012 * (1 + sy) - 0.0, 0.0),
                  (sx * W / 2 + 0.012 * (1 - sx), sy * Dp / 2 + 0.012 * (1 - sy), Hb))
        ring = [(sx * (W / 2 + 0.012), 0.06 * math.cos(2 * PI * i / 10), 0.17 - 0.035 + 0.055 * math.sin(2 * PI * i / 10) * -1 * 0 + 0.0 - 0.05 * (1 - math.cos(2 * PI * i / 10)) * 0) for i in range(10)]
        ring = [(sx * (W / 2 + 0.014 + 0.012 * (1 - math.cos(2 * PI * i / 10)) / 2), 0.06 * math.sin(2 * PI * i / 10), 0.19 - 0.06 * (1 - math.cos(2 * PI * i / 10))) for i in range(10)]
        p.sweep("BldIron", ring, radius=0.008, segs=4, closed=True)
        p.box("BldIron", (sx * W / 2 - 0.006, -0.03, 0.17), (sx * W / 2 + 0.016 * sx + 0.006 * sx, 0.03, 0.21))
    p.box("BldIron", (-0.05, -Dp / 2 - 0.014, 0.13), (0.05, -Dp / 2, 0.24), bevel=0.004)
    p.box("BldIron", (-0.018, -Dp / 2 - 0.022, 0.2), (0.018, -Dp / 2 - 0.006, 0.32))
    p.box("BldDark", (-0.008, -Dp / 2 - 0.0155, 0.155), (0.008, -Dp / 2 - 0.0135, 0.185))
    return finish(p, parent, rng)


PIECES = [
    ("store_house", store_house, dict(
        desc="The magazzino (store house): rubble-stone store with ochre plaster still on part of the walls, dressed "
             "corner stones, a wide green plank double door under a shallow stone arch, a small barred window with "
             "one shutter, a low roof of half-round terracotta tiles (coppi) with rafter ends under the eave, a stone "
             "threshold, and a barrel, sacks and crates beside the door.",
        pivot="centre of the footprint at ground level", ground=False, ao_dist=0.8,
        plinth="plain stone base from y = -1.2 to 0 under the whole footprint",
        apron={"material": "Paving_Flags", "what": "threshold slab in front of the door", "top_y_m": 0.07,
               "tile_m": 3.2, "height_map": PAVING_HEIGHT["Paving_Flags"]})),
    ("chapel", chapel, dict(
        desc="Small Ligurian chapel (oratory): pale plastered gable front with corner pilasters, a round-arched "
             "plank door in a stone surround, a round window above it, a bell-cote with one bronze bell and an iron "
             "cross on the gable, slate roof with a terracotta ridge, one small arched window in each side wall, "
             "two stone steps.",
        pivot="centre of the footprint at ground level", ground=False, ao_dist=0.9,
        plinth="plain stone base from y = -1.2 to 0 under the whole footprint",
        apron={"material": "Paving_Flags", "what": "paved apron in front of the steps", "top_y_m": 0.04,
               "tile_m": 3.2, "height_map": PAVING_HEIGHT["Paving_Flags"]})),
    ("church_rustic", church_rustic, dict(
        desc="Rustic parish church: plain rubble-stone gable front with dressed corner stones, an arched plank door, "
             "a wheel (rose) window and patches of old limewash; nave 8 x 14 m with buttresses, arched windows and "
             "what is left of the plaster; a many-sided apse behind; a low square bell tower (about 11 m) on the "
             "right with one bell; slate roofs with terracotta ridge and hip tiles.",
        pivot="centre of the NAVE footprint (8 x 14 m) at ground level; the tower stands outside it on +X",
        ground=False, ao_dist=1.1, rays=28,
        plinth="plain stone base from y = -1.2 to 0 under the nave and the tower (not under the apse or the steps)",
        apron={"material": "Paving_Flags", "what": "paved apron in front of the steps", "top_y_m": 0.04,
               "tile_m": 3.2, "height_map": PAVING_HEIGHT["Paving_Flags"]})),
    ("church", church, dict(
        desc="Parish church in the Ligurian Gothic manner: front banded in white marble and dark stone, plastered "
             "gable with a row of hanging blocks under the coping, a rose window with stone tracery, an arched "
             "portal with striped arch stones, marble columns, panelled doors and three steps; rose-plastered nave "
             "9.6 x 16 m with pilaster strips and tall arched windows; many-sided apse; a bell tower about 18 m "
             "tall with a banded belfry, paired openings on every side, corner pinnacles and a small slate cap.",
        pivot="centre of the NAVE footprint (9.6 x 16 m) at ground level; the tower stands outside it on +X",
        ground=False, ao_dist=1.2, rays=28,
        plinth="plain stone base from y = -1.2 to 0 under the nave and the tower (not under the apse or the steps)",
        apron={"material": "Paving_Flags", "what": "paved apron in front of the steps", "top_y_m": 0.04,
               "tile_m": 3.2, "height_map": PAVING_HEIGHT["Paving_Flags"]})),
    ("site_footing", site_footing, dict(
        desc="Building site: a 2.4 m run of rough stone footing, 0.55 m thick: two courses of big stones showing 0.5 m "
             "above the ground, plain stone going 1.2 m below it.",
        pivot="start of the run, on the wall's centre line, at ground level; the run goes along +X; the outer face looks to +Z",
        run_length_m=RUN, ground=False, scale_axis="x (scale the last piece of a wall to fit)")),
    ("site_wall", site_wall, dict(
        desc="Building site: a 2.4 m run of bare rubble-stone wall, exactly 1.0 m high and 0.4 m thick, with an uneven "
             "top course of separate stones and a few stones standing proud of each face. Both faces are finished.",
        pivot="start of the run, on the wall's centre line, at its foot; the run goes along +X; the outer face looks to +Z",
        run_length_m=RUN, stack_step_m=1.0, ground=False,
        scale_axis="x for the last piece; stack copies 1.0 m apart in Y as the wall rises (stretching in Y also works but "
                   "stretches the stones)",
        notes="Stand the first one on the footing at y = 0.5.")),
    ("site_wall_top", site_wall_top, dict(
        desc="Building site: a 2.4 m run of ragged, unfinished top course, 0.4 m high, to sit on the highest site_wall.",
        pivot="start of the run, on the wall's centre line, at its foot; the run goes along +X",
        run_length_m=RUN, ground=False, scale_axis="x")),
    ("site_scaffold", site_scaffold, dict(
        desc="Building site: scaffolding of chestnut poles lashed with rope. 'Bay' is one bay 2.4 m long, 2.0 m high and "
             "0.8 m deep: the pair of standing poles at its start, two ledgers, a guard pole at 1.0 m, two cross pieces "
             "that run into the wall, a deck of three planks with its top at 2.0 m, a diagonal brace. 'End' is the pair "
             "of standing poles that closes the last bay.",
        pivot="start of the bay at ground level, on the line of the WALL FACE the scaffold stands against; the bay goes "
              "along +X and stands out to +Z (from z = 0 to 0.8); the cross pieces reach 0.28 m back into the wall (-Z)",
        run_length_m=RUN, stack_step_m=2.0, scale_axis="x for the last bay",
        notes="Use both nodes together (they are not alternatives): one Bay per 2.4 m, then one End at the far end of "
              "the run. Stack a second set at y = 2.0 for a higher wall; the guard pole of the upper bay is then the "
              "rail of the deck below.",
        variant_desc={"Bay": "one bay with the poles at its start", "End": "closing pair of poles for the end of a run"})),
    ("site_ladder", site_ladder, dict(
        desc="Building site: a 4 m pole ladder leaning at about 73 degrees, 12 rungs.",
        pivot="on the ground under the top of the ladder: x = middle of the ladder, z = 0 is the wall face it leans on; "
              "the foot stands 1.2 m out on +Z, the top reaches y = 3.83")),
    ("site_rafters", site_rafters, dict(
        desc="Building site: a 2.4 m run of roof timbers over a 6 m span, 30 degree pitch: two wall plates, a ridge "
             "piece, four pairs of rafters 0.6 m apart, two collar ties, and the first four roofing laths on the +Z side.",
        pivot="start of the run (x = 0), middle of the span (z = 0), at eave level (y = 0 is the top of the walls); the "
              "run goes along +X, the span lies along Z from -3 to +3, the ridge is 1.73 m above the pivot",
        run_length_m=RUN, ground=False, scale_axis="x for the last piece; z for other spans (scale z by span / 6; scale "
                                                    "y by the same number to keep the pitch)")),
    ("site_props", site_props, dict(
        desc="Building site: loose things to stand about. Each child node is one prop with its own pivot.",
        pivot="each child: its own centre at ground level (all six share the file's origin; move each where it is wanted)",
        notes="A wheelbarrow was made rather than a carrying basket (gerla).",
        variant_desc={"MortarTub": "staved wooden tub of mortar with a hoe leaning in it",
                      "StoneStack": "stack of 14 dressed stone blocks in three layers",
                      "TimberStack": "sawn beams 3 m long stacked on bearers, with four poles beside them",
                      "SandHeap": "heap of sand with a shovel stuck in it",
                      "Wheelbarrow": "wooden wheelbarrow with an iron-tyred wheel, half full of sand",
                      "TilePile": "roof tiles (coppi) stacked in four piles, three lying loose"})),
    ("townsite_stake", townsite_stake, dict(
        desc="Town founding site: a wooden stake about 0.9 m tall with a red rag tied on, and the rope to the next stake.",
        pivot="foot of the stake at ground level; the rope leaves the stake along +X",
        notes="Use both nodes: 16 stakes in a ring of radius 9.5 m; turn each so its +X points at the next stake (the "
              "rope is 3.7 m long, the distance between neighbours).",
        variant_desc={"Stake": "the stake with its rag", "Rope": "3.7 m of sagging rope from this stake to the next, tied at 0.74 m"})),
    ("townsite_shaft", townsite_shaft, dict(
        desc="Town founding site: the well shaft begun. A ring of rough stones round a dark hole 1.7 m across with a "
             "second course started, a heap of spoil with a shovel, loose stones and planks, and a timber tripod about "
             "3.2 m high with a pulley, a rope tied off to one leg and a bucket hanging over the hole.",
        pivot="centre of the hole at ground level",
        notes="The hole is a dark disc 5 cm above the ground inside the ring (the game's ground would hide a real hole).")),
    ("townsite_stone", townsite_stone, dict(
        desc="Town founding site: delivered building stone in three sizes of heap; show one, bigger as more arrives.",
        pivot="centre of the heap at ground level (the three heaps share one centre)",
        variant_desc={"Heap1": "7 stones", "Heap2": "18 stones", "Heap3": "40 stones"})),
    ("townsite_coin", townsite_coin, dict(
        desc="Town founding site: a small iron-bound chest (the town's coin), 0.64 x 0.4 m, with a curved lid, three iron "
             "bands, a lock and ring handles.",
        pivot="centre of the chest at ground level; the lock faces +Z")),
]

ABOUT = ("Buildings pack: Blender-built models that replace things the game used to draw with code (plain boxes). "
         "Four buildings (the store house, a chapel, two parish churches), a building-site kit whose pieces are laid "
         "along the walls of a house going up (site_*), and the town founding site (townsite_*). Nothing in the game "
         "uses them yet. Metres; +Y up; fronts face +Z in Godot. Each entry says where its pivot is. 'size_m': w = x, "
         "d = depth (Godot z), h = height; 'aabb_godot' is the box Godot reports for the file. The four buildings "
         "each stand on a plain stone base that goes 1.2 m below the ground, so no gap shows on sloping ground. Files "
         "with 'variants' hold several child nodes: for site_props and townsite_stone show the one wanted; for "
         "site_scaffold and townsite_stake use both nodes together (see their notes). Run pieces are 2.4 m long from "
         "their pivot along +X: repeat them along a wall and scale the last one in X to fit. Material names are "
         "exact (no .001). Textures are separate shared .jpg files, not inside the .glb: only the roof slate and the "
         "terracotta tile are new (kit/props/buildings/tex/); the rest are reused from kit/props/dockhouse/, "
         "kit/props/harbour_tex/, kit/props/wells/tex/ and textures/, so do not delete or rename those. Several "
         "materials share one texture and differ only in a colour factor ('material_factors'). Keep the imported "
         "materials: do not repaint with flat colours. Contact shading is baked into the vertex colour (COLOR_0), to "
         "be multiplied into the albedo. 'Paving_Flags' is the flat stone apron in front of each building's door: "
         "its UVs are flat and world-scale (u = x / tile_m + 0.5, v = -z / tile_m + 0.5 in Godot axes), so the game's "
         "parallax paving shader can be swapped in on that surface; 'paving_height_maps' gives the height map.")


#@@MODELS@@


# ================================================================ contact shading

def bake(obj, ground=True, dist=0.7, rays=32, strength=0.95, floor=0.3):
    """common.bake_ao, but a ray that hits the BACK of a face carries on through it. Wall corners
    sit inside corner stones and door frames; without this they bake black and smear a dark
    triangle across the wall."""
    from mathutils.bvhtree import BVHTree
    bpy.context.view_layer.update()
    me = obj.data
    vs = [v.co.copy() for v in me.vertices]
    ps = [list(q.vertices) for q in me.polygons]
    if ground:
        g = 60.0
        base = len(vs)
        vs += [Vector((-g, -g, 0)), Vector((g, -g, 0)), Vector((g, g, 0)), Vector((-g, g, 0))]
        ps.append([base, base + 1, base + 2, base + 3])
    tree = BVHTree.FromPolygons(vs, ps, epsilon=0.0)
    hemi = C._hemi_dirs(rays)
    attr = me.color_attributes.get("AO") or me.color_attributes.new("AO", "FLOAT_COLOR", "CORNER")
    cache = {}
    vals = [1.0] * len(me.loops)
    for poly in me.polygons:
        fn = poly.normal
        for li in poly.loop_indices:
            vi = me.loops[li].vertex_index
            n = me.vertices[vi].normal if poly.use_smooth else fn
            key = (vi, round(fn.x, 1), round(fn.y, 1), round(fn.z, 1))
            if key in cache:
                vals[li] = cache[key]
                continue
            n = fn
            pt = me.vertices[vi].co
            t = Vector((1, 0, 0)) if abs(n.x) < 0.9 else Vector((0, 1, 0))
            t = (t - n * t.dot(n)).normalized()
            b = n.cross(t)
            org = pt + n * 0.004
            occ = 0.0
            for (x, y, z) in hemi:
                d = t * x + b * y + n * z
                o, left = org, dist
                for _ in range(4):
                    hit = tree.ray_cast(o, d, left)
                    if hit[0] is None:
                        break
                    if hit[1].dot(d) > 0.0:          # back of a face: we were inside something; go on
                        left -= hit[3] + 0.002
                        if left <= 0:
                            break
                        o = hit[0] + d * 0.002
                        continue
                    occ += 1.0 - ((dist - left + hit[3]) / dist) ** 0.5 * 0.6
                    break
            a = max(floor, 1.0 - strength * occ / rays)
            cache[key] = a
            vals[li] = a
    tone = me.attributes.get("tone")
    if tone is not None:
        for poly in me.polygons:
            tt = 1.0 + tone.data[poly.index].value
            for li in poly.loop_indices:
                vals[li] *= tt
        me.attributes.remove(tone)
    data = []
    for a in vals:
        data.extend((a, a, a, 1.0))
    attr.data.foreach_set("color", data)
    me.color_attributes.active_color = attr
    obj["ao_baked"] = True
    return obj


# ================================================================ export and manifest

def gltf_materials(names):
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
        if "r" in s and not s.get("metal") and "rough" not in s:
            pbr["metallicRoughnessTexture"] = tex(s["r"])     # grey image: G = roughness; metal factor is 0
        m = {"name": nm, "pbrMetallicRoughness": pbr}
        if "n" in s:
            m["normalTexture"] = {**tex(s["n"]), "scale": s.get("nscale", 1.0)}
        if s.get("double"):
            m["doubleSided"] = True
        mats.append(m)
    return mats, textures, [{"uri": u, "name": os.path.basename(u)[:-4]} for u in images]


def pack_glb(gltf_path, glb_path):
    """Turn Blender's mesh-only .gltf + .bin into one .glb whose materials use outside textures."""
    g = json.load(open(gltf_path))
    binp = os.path.join(os.path.dirname(gltf_path), g["buffers"][0]["uri"])
    data = open(binp, "rb").read()
    names = [m["name"] for m in g["materials"]]
    g["materials"], g["textures"], g["images"] = gltf_materials(names)
    if not g["textures"]:
        del g["textures"], g["images"]
    else:
        g["samplers"] = [{"magFilter": 9729, "minFilter": 9987, "wrapS": 10497, "wrapT": 10497}]
    # vertex colour: 16 bits a channel -> 8 (the baked shading does not need more); rebuild the buffer
    col = {pr["attributes"]["COLOR_0"] for me in g["meshes"] for pr in me["primitives"] if "COLOR_0" in pr["attributes"]}
    chunks, off = [], 0
    for i, bv in enumerate(g["bufferViews"]):
        raw = data[bv.get("byteOffset", 0):bv.get("byteOffset", 0) + bv["byteLength"]]
        acc = [a for a in g["accessors"] if a.get("bufferView") == i]
        if len(acc) == 1 and g["accessors"].index(acc[0]) in col and acc[0]["componentType"] == 5123:
            raw = (np.frombuffer(raw, dtype="<u2").astype(np.float32) / 257.0 + 0.5).astype(np.uint8).tobytes()
            acc[0]["componentType"] = 5121
            bv.pop("byteStride", None)
        raw += b"\0" * (-len(raw) % 4)
        bv["byteOffset"] = off
        bv["byteLength"] = len(raw)
        chunks.append(raw)
        off += len(raw)
    data = b"".join(chunks)
    g["buffers"] = [{"byteLength": len(data)}]
    g["asset"]["generator"] = "Borgo tools/kit/props/buildings.py (Blender mesh export + own materials)"
    js = json.dumps(g, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    data += b"\0" * (-len(data) % 4)
    with open(glb_path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(data)))
        f.write(struct.pack("<II", len(js), 0x4E4F534A) + js)
        f.write(struct.pack("<II", len(data), 0x004E4942) + data)


def export(roots, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    tmpd = tempfile.mkdtemp(prefix="kit_buildings_")
    gp = os.path.join(tmpd, "b.gltf")
    bpy.ops.object.select_all(action="DESELECT")
    for root in roots:
        for o in C._descendants(root):
            o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=gp, export_format="GLTF_SEPARATE", use_selection=True,
                              export_apply=True, export_yup=True,
                              export_vertex_color="NAME", export_vertex_color_name="AO",
                              export_all_vertex_colors=False,
                              export_active_vertex_color_when_no_material=False,
                              export_tangents=False)
    pack_glb(gp, path)


def _size(objs):
    lo, hi = C.bounds(objs)
    return {"w": round(hi.x - lo.x, 2), "d": round(hi.y - lo.y, 2), "h": round(hi.z - lo.z, 2),
            "min_y": round(lo.z, 2), "max_y": round(hi.z, 2),
            "aabb_godot": {"min": [round(lo.x, 2), round(lo.z, 2), round(-hi.y, 2)],
                           "max": [round(hi.x, 2), round(hi.z, 2), round(-lo.y, 2)]}}


def main():
    only = None
    if "--only" in sys.argv:
        only = sys.argv[sys.argv.index("--only") + 1].split(",")
    make_textures()
    entries = {}
    if os.path.exists(MANIFEST):
        entries = json.load(open(MANIFEST)).get("groups", {}).get(GROUP, {})
    for name, fn, info in PIECES:
        if only and name not in only:
            continue
        register_slots()
        C.clear_scene()
        register_slots()
        rng = random.Random(sum(map(ord, name)) * 31 + 7)
        root = node(name)
        res = fn(root, rng)
        variants = None
        if isinstance(res, dict):
            variants = res
            objs = list(res.values())
        else:
            objs = [res]
        for ob in objs:
            bake(ob, ground=info.get("ground", True), dist=info.get("ao_dist", 0.7), rays=info.get("rays", 32))
        path = os.path.join(OUT_DIR, name + ".glb")
        if variants:                 # variant nodes are the file's top nodes, as in the other prop kits
            tops = [ob.parent for ob in objs]
            for t in tops:
                t.parent = None
            bpy.data.objects.remove(root)
            root = None
        else:
            tops = [root]
        export(tops, path)
        ent = {
            "file": os.path.relpath(path, C.GODOT).replace(os.sep, "/"),
            "description": info["desc"],
            "pivot": info["pivot"],
            "front": info.get("front", "+Z in Godot"),
            "size_m": _size(tops),
            "tris": C.tri_count(tops),
            "file_kb": round(os.path.getsize(path) / 1024),
            "materials": C.slots_of(tops),
        }
        for k in ("run_length_m", "notes", "plinth", "apron", "stack_step_m", "scale_axis"):
            if k in info:
                ent[k] = info[k]
        if variants:
            ent["variants"] = {}
            for vn, ob in variants.items():
                ent["variants"][vn] = {"node": vn, "description": info.get("variant_desc", {}).get(vn, ""),
                                       "size_m": _size([ob]), "tris": C.tri_count([ob]),
                                       "materials": C.slots_of([ob])}
        else:
            ent["node"] = objs[0].name
        entries[name] = ent
        print(name, "tris", ent["tris"], "kb", ent["file_kb"], ent["size_m"]["w"], ent["size_m"]["d"], ent["size_m"]["h"],
              flush=True)
    order = [n for n, _, _ in PIECES]
    entries = {k: entries[k] for k in order if k in entries}
    data = {
        "about": ABOUT,
        "textured_slots": sorted(k for k, v in MATS.items() if "c" in v),
        "texture_sources": {k: v["src"] for k, v in MATS.items()},
        "texture_files": {k: {x: os.path.normpath(os.path.join("kit/props/buildings", v[x])).replace(os.sep, "/")
                              for x in ("c", "n", "r") if x in v} for k, v in MATS.items()},
        "material_factors": {k: list(v["factor"]) for k, v in MATS.items() if "factor" in v},
        "tile_m": {k: v["tile"] for k, v in MATS.items() if "c" in v},
        "paving_height_maps": PAVING_HEIGHT,
        "new_textures": ["kit/props/buildings/tex/%s_%s.jpg" % (n, s) for n in NEW_TEX for s in ("c", "n")],
        "groups": {GROUP: entries},
    }
    with open(MANIFEST, "w") as f:
        json.dump(data, f, indent=1)
        f.write("\n")


if __name__ == "__main__":
    main()
