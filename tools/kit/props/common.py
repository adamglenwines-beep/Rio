"""Shared helpers for the Borgo prop kit (bpy, Blender 5.x as a Python module).

Conventions (see README.md in this folder):
- Metres. Pivot at the bottom-centre of the piece on the ground (boats: hull centre at the
  waterline). In Blender the front faces -Y; after glTF export it faces +Z in Godot.
- Named material slots the game recolours (COLOURS below). Colours here are previews only.
- Vertex colour attribute "AO" (baked ambient occlusion, linear 0..1, multiply it into albedo).
  It is exported as glTF COLOR_0, and only on meshes where it was baked.
- Variants / fill levels are child nodes of one .glb (Fill0, Fill1, Open, Closed ...).

Copied and extended from tools/kit/make_bay.py (that file is not edited).
"""
import json
import math
import os
import random
import sys

import bpy  # must come first: it makes bmesh and mathutils importable
import bmesh
from mathutils import Matrix, Vector, noise
from mathutils.bvhtree import BVHTree

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
GODOT = os.path.join(ROOT, "godot")
OUT_ROOT = os.path.join(GODOT, "kit", "props")
MANIFEST = os.path.join(GODOT, "data", "kit_props.json")

# slot: (preview colour (linear-ish sRGB values), roughness, extras)
COLOURS = {
    "Wood": ((0.42, 0.30, 0.19), 0.75, {}),
    "WoodPaint": ((0.22, 0.42, 0.30), 0.6, {}),
    "Stone": ((0.56, 0.53, 0.49), 0.85, {}),
    "Iron": ((0.07, 0.07, 0.07), 0.55, {"metallic": 0.6}),
    "Terracotta": ((0.66, 0.33, 0.20), 0.8, {}),
    "Rope": ((0.62, 0.52, 0.36), 0.9, {}),
    "Cloth": ((0.66, 0.57, 0.42), 0.95, {}),
    "Wicker": ((0.60, 0.46, 0.27), 0.85, {}),
    "Glass": ((0.10, 0.12, 0.13), 0.08, {}),
    "LampGlow": ((1.0, 0.78, 0.45), 0.4, {"emit": 3.0}),
    "HullPaint": ((0.86, 0.86, 0.83), 0.45, {}),
    "HullTrim": ((0.10, 0.33, 0.62), 0.45, {}),
    "Fish": ((0.55, 0.60, 0.64), 0.35, {"metallic": 0.2}),
    "Plant": ((0.17, 0.33, 0.12), 0.8, {}),
    # slots added by this kit (listed in kit_props.json "slots")
    "Bark": ((0.27, 0.21, 0.15), 0.95, {}),
    "Fruit": ((0.25, 0.27, 0.12), 0.5, {}),
    "HullBottom": ((0.55, 0.12, 0.08), 0.6, {}),
    "Net": ((0.55, 0.42, 0.30), 0.9, {"net": True}),
    "Cork": ((0.72, 0.52, 0.32), 0.9, {}),
    "Water": ((0.16, 0.27, 0.27), 0.05, {}),
    "Marble": ((0.85, 0.84, 0.80), 0.35, {}),
    "Soil": ((0.20, 0.14, 0.10), 1.0, {}),
    "WaterMask": ((0.2, 0.5, 0.9), 1.0, {}),
}
SLOT_NOTES = {
    "Bark": "log bark (Wood is the cut end grain)",
    "Fruit": "olives / lemons in baskets (preview colour differs per piece)",
    "HullBottom": "antifouling below the boat's waterline",
    "Net": "fishing net: small embedded RGBA mesh texture, alpha-clipped, double-sided",
    "Cork": "cork net floats",
    "Water": "still water surface in wells, fountains and troughs",
    "Marble": "cafe table top",
    "Soil": "earth in planters",
    "WaterMask": "boat only: flat cap at the waterline inside the hull. Not for display: draw it depth-only / into a mask so the sea is not drawn inside the boat",
}

_colour_override = {}


def set_preview_colour(slot, rgb):
    _colour_override[slot] = rgb


def _net_image():
    img = bpy.data.images.get("net_mesh")
    if img:
        return img
    n = 64
    img = bpy.data.images.new("net_mesh", n, n, alpha=True)
    px = [0.0] * (n * n * 4)
    # diamond mesh: two diagonal strands per tile, knots where they cross
    for y in range(n):
        for x in range(n):
            a = (x + y) % 32
            b = (x - y) % 32
            d = min(a, 32 - a, b, 32 - b)
            alpha = 1.0 if d <= 1 else (0.5 if d == 2 else 0.0)
            i = (y * n + x) * 4
            px[i:i + 4] = [1.0, 1.0, 1.0, alpha]
    img.pixels = px
    img.filepath_raw = "//net_mesh.png"
    img.file_format = "PNG"
    img.pack()
    return img


def _lin(c):
    """Preview colours are written as sRGB (like a colour picker); materials want linear."""
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


_mat_cache = {}


def material(name):
    """One material per (slot, preview colour). The first one created in a scene gets the bare
    slot name; a differently-coloured preview of the same slot (only in contact-sheet scenes,
    where several pieces share a scene) gets Blender's .001 suffix."""
    col, rough, extra = COLOURS[name]
    col = tuple(_lin(c) for c in _colour_override.get(name, col))
    key = (name, col)
    m = _mat_cache.get(key)
    if m is not None:
        return m
    m = bpy.data.materials.new(name)
    _mat_cache[key] = m
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*col, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    if "metallic" in extra:
        bsdf.inputs["Metallic"].default_value = extra["metallic"]
    if "emit" in extra:
        bsdf.inputs["Emission Color"].default_value = (*col, 1.0)
        bsdf.inputs["Emission Strength"].default_value = extra["emit"]
    if extra.get("net"):
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = _net_image()
        tint = nt.nodes.new("ShaderNodeMix")
        tint.data_type = "RGBA"
        tint.blend_type = "MULTIPLY"
        tint.inputs[0].default_value = 1.0
        tint.inputs[6].default_value = (*col, 1.0)
        nt.links.new(tex.outputs["Color"], tint.inputs[7])
        nt.links.new(tint.outputs[2], bsdf.inputs["Base Color"])
        # alpha clip: the exporter writes alphaMode MASK for "1 - (alpha < cutoff)"
        lt = nt.nodes.new("ShaderNodeMath")
        lt.operation = "LESS_THAN"
        lt.inputs[1].default_value = 0.5
        inv = nt.nodes.new("ShaderNodeMath")
        inv.operation = "SUBTRACT"
        inv.inputs[0].default_value = 1.0
        nt.links.new(tex.outputs["Alpha"], lt.inputs[0])
        nt.links.new(lt.outputs[0], inv.inputs[1])
        nt.links.new(inv.outputs[0], bsdf.inputs["Alpha"])
        m.use_backface_culling = False
        try:
            m.surface_render_method = "DITHERED"
        except Exception:
            pass
    return m


# ---------------------------------------------------------------- geometry builder

def M(loc=(0, 0, 0), rot=(0, 0, 0), scale=None):
    """Matrix from location, Euler rotation in degrees (XYZ) and optional scale."""
    from mathutils import Euler
    mt = Matrix.Translation(Vector(loc)) @ Euler([math.radians(a) for a in rot], "XYZ").to_matrix().to_4x4()
    if scale is not None:
        if isinstance(scale, (int, float)):
            scale = (scale, scale, scale)
        mt = mt @ Matrix.Diagonal((*scale, 1.0))
    return mt


class Part:
    """Collects primitives into one bmesh, one material index per slot name."""

    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.new("UVMap")
        self.mats = []
        # Optional brightness for the faces added next (e.g. each barrel stave a slightly
        # different shade of wood). bake_ao multiplies it into the AO colour, then drops it.
        self.tone = None
        self._tone = None

    def _mi(self, mat):
        if mat not in self.mats:
            self.mats.append(mat)
        return self.mats.index(mat)

    # -- low level
    def add(self, mat, verts, faces, m=None, smooth=False, uvs=None):
        """verts: list of xyz; faces: list of index tuples; uvs: optional per-vertex (u, v)."""
        mi = self._mi(mat)
        if self.tone is not None and self._tone is None:
            self._tone = self.bm.faces.layers.float.new("tone")   # before any new face refs
        bv = []
        for p in verts:
            v = Vector(p)
            if m is not None:
                v = m @ v
            bv.append(self.bm.verts.new(v))
        for f in faces:
            try:
                face = self.bm.faces.new([bv[i] for i in f])
            except ValueError:
                continue
            face.material_index = mi
            face.smooth = smooth
            if self.tone is not None:
                face[self._tone] = self.tone - 1.0   # stored as offset: unset faces read 0
            if uvs is not None:
                for loop, i in zip(face.loops, f):
                    loop[self.uv].uv = uvs[i]
        return bv

    def add_bm(self, mat, tmp, m=None, smooth=False, matfn=None):
        """Copy a temporary bmesh in. matfn(face) -> slot overrides mat per face."""
        idx = {}
        verts = []
        for i, v in enumerate(tmp.verts):
            idx[v] = i
            verts.append(v.co.copy())
        faces = [tuple(idx[v] for v in f.verts) for f in tmp.faces]
        if matfn is None:
            self.add(mat, verts, faces, m, smooth)
        else:
            groups = {}
            for f, ft in zip(tmp.faces, faces):
                groups.setdefault(matfn(f) or mat, []).append(ft)
            for gm, fs in groups.items():
                self.add(gm, verts, fs, m, smooth)
        tmp.free()

    # -- primitives
    def box(self, mat, lo, hi, bevel=0.0, m=None, segments=1):
        tmp = bmesh.new()
        bmesh.ops.create_cube(tmp, size=1.0)
        size = Vector(hi) - Vector(lo)
        centre = (Vector(hi) + Vector(lo)) * 0.5
        bmesh.ops.scale(tmp, vec=size, verts=tmp.verts)
        if bevel > 0:
            b = min(bevel, min(size) * 0.45)
            bmesh.ops.bevel(tmp, geom=list(tmp.edges), offset=b, segments=segments,
                            affect="EDGES", profile=0.5)
        bmesh.ops.translate(tmp, vec=centre, verts=tmp.verts)
        self.add_bm(mat, tmp, m)

    def cbox(self, mat, size, bevel=0.0, m=None, segments=1):
        """Box of size (x, y, z) centred on x/y, sitting on z=0, then transformed by m."""
        sx, sy, sz = size
        self.box(mat, (-sx / 2, -sy / 2, 0), (sx / 2, sy / 2, sz), bevel, m, segments)

    def rbox(self, mat, size, rng, bevel=0.03, jitter=0.02, cuts=0, m=None, freq=3.0, smooth=False):
        """Rough box (stone): centred on x/y, sitting on z=0, chamfered, vertices displaced."""
        tmp = bmesh.new()
        bmesh.ops.create_cube(tmp, size=1.0)
        bmesh.ops.scale(tmp, vec=Vector(size), verts=tmp.verts)
        if cuts:
            bmesh.ops.subdivide_edges(tmp, edges=list(tmp.edges), cuts=cuts, use_grid_fill=True)
        if bevel > 0:
            b = min(bevel, min(size) * 0.4)
            bmesh.ops.bevel(tmp, geom=list(tmp.edges), offset=b, segments=1, affect="EDGES", profile=0.5)
        off = Vector((rng.uniform(-50, 50), rng.uniform(-50, 50), rng.uniform(-50, 50)))
        for v in tmp.verts:
            d = noise.noise_vector(v.co * freq + off)
            v.co += d * jitter
            v.co.z += size[2] / 2
        self.add_bm(mat, tmp, m, smooth)

    def cyl(self, mat, r, h, segs=12, m=None, r2=None, cap=(True, True), smooth=True):
        """Cylinder/frustum along +Z from 0 to h."""
        r2 = r if r2 is None else r2
        verts, faces = [], []
        for i in range(segs):
            a = 2 * math.pi * i / segs
            verts.append((r * math.cos(a), r * math.sin(a), 0))
            verts.append((r2 * math.cos(a), r2 * math.sin(a), h))
        for i in range(segs):
            j = (i + 1) % segs
            faces.append((2 * i, 2 * j, 2 * j + 1, 2 * i + 1))
        self.add(mat, verts, faces, m, smooth)
        if cap[0] and r > 0:
            self.add(mat, [(r * math.cos(2 * math.pi * i / segs), r * math.sin(2 * math.pi * i / segs), 0) for i in range(segs)],
                     [tuple(reversed(range(segs)))], m, False)
        if cap[1] and r2 > 0:
            self.add(mat, [(r2 * math.cos(2 * math.pi * i / segs), r2 * math.sin(2 * math.pi * i / segs), h) for i in range(segs)],
                     [tuple(range(segs))], m, False)

    def lathe(self, mat, profile, segs=16, m=None, smooth=True, cap_bottom=False, cap_top=False, rfn=None):
        """Surface of revolution about Z. profile: [(r, z), ...] bottom to top.
        rfn(i_seg, j_profile, angle, r) -> new r (for staves, weave)."""
        verts, faces = [], []
        n = len(profile)
        for i in range(segs):
            a = 2 * math.pi * i / segs
            for j, (r, z) in enumerate(profile):
                rr = rfn(i, j, a, r) if rfn else r
                verts.append((rr * math.cos(a), rr * math.sin(a), z))
        for i in range(segs):
            i2 = (i + 1) % segs
            for j in range(n - 1):
                faces.append((i * n + j, i2 * n + j, i2 * n + j + 1, i * n + j + 1))
        self.add(mat, verts, faces, m, smooth)
        if cap_bottom:
            r, z = profile[0]
            self.add(mat, [(r * math.cos(2 * math.pi * i / segs), r * math.sin(2 * math.pi * i / segs), z) for i in range(segs)],
                     [tuple(reversed(range(segs)))], m, False)
        if cap_top:
            r, z = profile[-1]
            self.add(mat, [(r * math.cos(2 * math.pi * i / segs), r * math.sin(2 * math.pi * i / segs), z) for i in range(segs)],
                     [tuple(range(segs))], m, False)

    def grid(self, mat, rows, m=None, smooth=True, close_u=False, flip=False, uvs=None):
        """Surface through a grid rows[i][j] of points (i along u, j along v)."""
        nu, nv = len(rows), len(rows[0])
        verts = [p for row in rows for p in row]
        faces = []
        iu = nu if close_u else nu - 1
        for i in range(iu):
            i2 = (i + 1) % nu
            for j in range(nv - 1):
                f = (i * nv + j, i2 * nv + j, i2 * nv + j + 1, i * nv + j + 1)
                faces.append(tuple(reversed(f)) if flip else f)
        uvl = None
        if uvs is not None:
            uvl = [uv for row in uvs for uv in row]
        self.add(mat, verts, faces, m, smooth, uvl)

    def sweep(self, mat, path, radius=0.02, segs=6, m=None, smooth=True, caps=True, twist=0.0,
              profile=None, up=None, closed=False):
        """Tube along path. radius may be float or fn(t) -> r. profile: list of (x, y) in the
        cross-section plane (overrides radius, may be fn(t) -> list)."""
        path = [Vector(p) for p in path]
        n = len(path)
        tang = []
        for i in range(n):
            if closed:
                a, b = path[(i - 1) % n], path[(i + 1) % n]
            else:
                a, b = path[max(i - 1, 0)], path[min(i + 1, n - 1)]
            t = b - a
            tang.append(t.normalized() if t.length > 1e-9 else Vector((0, 0, 1)))
        # parallel transport frame
        upv = Vector(up) if up is not None else (Vector((0, 0, 1)) if abs(tang[0].z) < 0.9 else Vector((1, 0, 0)))
        nrm = (upv - tang[0] * upv.dot(tang[0])).normalized()
        frames = []
        for i in range(n):
            if i > 0:
                nrm = nrm - tang[i] * nrm.dot(tang[i])
                if nrm.length < 1e-9:
                    nrm = frames[-1][0]
                nrm.normalize()
            frames.append((nrm.copy(), tang[i].cross(nrm)))
        verts, faces = [], []
        ring = None
        for i in range(n):
            t = i / max(n - 1, 1)
            if profile is not None:
                prof = profile(t) if callable(profile) else profile
            else:
                r = radius(t) if callable(radius) else radius
                prof = [(r * math.cos(2 * math.pi * k / segs), r * math.sin(2 * math.pi * k / segs)) for k in range(segs)]
            ring = len(prof)
            nn, bb = frames[i]
            ca, sa = math.cos(twist * t), math.sin(twist * t)
            for (x, y) in prof:
                xr, yr = x * ca - y * sa, x * sa + y * ca
                verts.append(path[i] + nn * xr + bb * yr)
        last = n if closed else n - 1
        for i in range(last):
            i2 = (i + 1) % n
            for k in range(ring):
                k2 = (k + 1) % ring
                faces.append((i * ring + k, i * ring + k2, i2 * ring + k2, i2 * ring + k))
        self.add(mat, verts, faces, m, smooth)
        if caps and not closed:
            self.add(mat, verts[:ring], [tuple(reversed(range(ring)))], m, False)
            self.add(mat, verts[-ring:], [tuple(range(ring))], m, False)

    def sphere(self, mat, radius=(0.1, 0.1, 0.1), segs=8, rings=5, m=None, smooth=True, deform=None):
        """UV-sphere-ish ellipsoid centred at origin. deform(Vector unit dir) -> scalar multiplier."""
        if isinstance(radius, (int, float)):
            radius = (radius, radius, radius)
        verts, faces = [(0, 0, -radius[2])], []
        for j in range(1, rings):
            phi = math.pi * j / rings - math.pi / 2
            for i in range(segs):
                th = 2 * math.pi * i / segs
                d = Vector((math.cos(phi) * math.cos(th), math.cos(phi) * math.sin(th), math.sin(phi)))
                k = deform(d) if deform else 1.0
                verts.append((d.x * radius[0] * k, d.y * radius[1] * k, d.z * radius[2] * k))
        verts.append((0, 0, radius[2]))
        top = len(verts) - 1
        for i in range(segs):
            i2 = (i + 1) % segs
            faces.append((0, 1 + i2, 1 + i))
        for j in range(rings - 2):
            for i in range(segs):
                i2 = (i + 1) % segs
                a = 1 + j * segs
                b = 1 + (j + 1) * segs
                faces.append((a + i, a + i2, b + i2, b + i))
        a = 1 + (rings - 2) * segs
        for i in range(segs):
            i2 = (i + 1) % segs
            faces.append((a + i, a + i2, top))
        self.add(mat, verts, faces, m, smooth)

    def drop_to_ground(self, z=0.0):
        """Move everything so the lowest point sits at height z."""
        if not self.bm.verts:
            return
        lo = min(v.co.z for v in self.bm.verts)
        for v in self.bm.verts:
            v.co.z += z - lo

    def transform(self, m):
        for v in self.bm.verts:
            v.co = m @ v.co

    def finish(self, parent=None, name=None):
        me = bpy.data.meshes.new(name or self.name)
        self.bm.normal_update()
        self.bm.to_mesh(me)
        self.bm.free()
        for mname in self.mats:
            me.materials.append(material(mname))
        ob = bpy.data.objects.new(name or self.name, me)
        bpy.context.scene.collection.objects.link(ob)
        if parent is not None:
            ob.parent = parent
        return ob


def node(name, parent=None):
    """An empty: used for variant nodes (Fill0, Open ...)."""
    ob = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(ob)
    ob.empty_display_size = 0.3
    if parent is not None:
        ob.parent = parent
    return ob


def instance(src, name, parent=None, mtx=None):
    """Linked duplicate: shares the mesh (the glTF file stores it once)."""
    ob = bpy.data.objects.new(name, src.data)
    bpy.context.scene.collection.objects.link(ob)
    if parent is not None:
        ob.parent = parent
    if mtx is not None:
        ob.matrix_basis = mtx
    return ob


# ---------------------------------------------------------------- ambient occlusion bake

def _hemi_dirs(n):
    dirs = []
    ga = math.pi * (3 - math.sqrt(5))
    for i in range(n):
        u = (i + 0.5) / n
        r = math.sqrt(u)          # cosine-weighted
        th = ga * i
        dirs.append((r * math.cos(th), r * math.sin(th), math.sqrt(max(0.0, 1 - u))))
    return dirs


def bake_ao(obj, others=(), ground=True, dist=0.5, rays=24, strength=1.0, floor=0.3):
    """Bake ambient occlusion into a face-corner colour attribute "AO" on obj's mesh.
    Occluders: obj itself, others, and a ground plane at z=0 (world)."""
    bpy.context.view_layer.update()
    vs, ps = [], []
    for o in [obj, *others]:
        mw = o.matrix_world
        base = len(vs)
        vs.extend(mw @ v.co for v in o.data.vertices)
        ps.extend([base + i for i in p.vertices] for p in o.data.polygons)
    if ground:
        g = 50.0
        base = len(vs)
        vs.extend([Vector((-g, -g, 0)), Vector((g, -g, 0)), Vector((g, g, 0)), Vector((-g, g, 0))])
        ps.append([base, base + 1, base + 2, base + 3])
    tree = BVHTree.FromPolygons(vs, ps, epsilon=0.0)
    me = obj.data
    mw = obj.matrix_world
    nm = mw.to_3x3().inverted().transposed()
    hemi = _hemi_dirs(rays)
    attr = me.color_attributes.get("AO") or me.color_attributes.new("AO", "FLOAT_COLOR", "CORNER")
    cache = {}
    vals = [1.0] * len(me.loops)
    for poly in me.polygons:
        fn = (nm @ poly.normal).normalized()
        for li in poly.loop_indices:
            vi = me.loops[li].vertex_index
            n = (nm @ me.vertices[vi].normal).normalized() if poly.use_smooth else fn
            key = (vi, round(n.x, 2), round(n.y, 2), round(n.z, 2))
            if key in cache:
                vals[li] = cache[key]
                continue
            p = mw @ me.vertices[vi].co
            t = Vector((1, 0, 0)) if abs(n.x) < 0.9 else Vector((0, 1, 0))
            t = (t - n * t.dot(n)).normalized()
            b = n.cross(t)
            org = p + n * 0.002
            occ = 0.0
            for (x, y, z) in hemi:
                d = t * x + b * y + n * z
                hit = tree.ray_cast(org, d, dist)
                if hit[0] is not None:
                    occ += 1.0 - (hit[3] / dist) ** 0.5 * 0.6
            a = max(floor, 1.0 - strength * occ / rays)
            cache[key] = a
            vals[li] = a
    tone = me.attributes.get("tone")
    if tone is not None:
        for poly in me.polygons:
            t = 1.0 + tone.data[poly.index].value
            for li in poly.loop_indices:
                vals[li] *= t
        me.attributes.remove(tone)
    data = []
    for a in vals:
        data.extend((a, a, a, 1.0))
    attr.data.foreach_set("color", data)
    me.color_attributes.active_color = attr
    obj["ao_baked"] = True
    return obj


# ---------------------------------------------------------------- scene / export

def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _colour_override.clear()
    _mat_cache.clear()


def _descendants(o):
    out = [o]
    for c in o.children:
        out.extend(_descendants(c))
    return out


def export(roots, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for r in roots:
        for o in _descendants(r):
            o.select_set(True)
    any_ao = any(o.type == "MESH" and "AO" in o.data.color_attributes
                 for r in roots for o in _descendants(r))
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_apply=True, export_yup=True,
                              export_vertex_color="NAME" if any_ao else "NONE",
                              export_vertex_color_name="AO",
                              export_all_vertex_colors=False,
                              export_active_vertex_color_when_no_material=False)


def bounds(objs):
    bpy.context.view_layer.update()
    lo = Vector((1e9, 1e9, 1e9))
    hi = Vector((-1e9, -1e9, -1e9))
    for r in objs:
        for o in _descendants(r):
            if o.type != "MESH":
                continue
            mw = o.matrix_world
            for v in o.data.vertices:
                p = mw @ v.co
                lo = Vector(map(min, lo, p))
                hi = Vector(map(max, hi, p))
    return lo, hi


def tri_count(objs, unique=False):
    """Triangles drawn (instances counted each time), or stored in the file (unique=True)."""
    n = 0
    seen = set()
    for r in objs:
        for o in _descendants(r):
            if o.type == "MESH":
                if unique and o.data.name in seen:
                    continue
                seen.add(o.data.name)
                n += sum(len(p.vertices) - 2 for p in o.data.polygons)
    return n


def slots_of(objs):
    s = []
    for r in objs:
        for o in _descendants(r):
            if o.type == "MESH":
                for m in o.data.materials:
                    if m and m.name not in s:
                        s.append(m.name)
    return s


def describe(objs):
    lo, hi = bounds(objs)
    size = hi - lo
    return {"w": round(size.x, 2), "d": round(size.y, 2), "h": round(size.z, 2),
            "min_z": round(lo.z, 2)}


# ---------------------------------------------------------------- group runner

class Piece:
    def __init__(self, name, build, desc, variants=None):
        """build() -> list of root objects (variant nodes, or a single mesh object)."""
        self.name, self.build, self.desc, self.variants = name, build, desc, variants


def run_group(group, pieces, argv=None):
    argv = sys.argv if argv is None else argv
    only = None
    if "--only" in argv:
        only = argv[argv.index("--only") + 1].split(",")
    out_dir = os.path.join(OUT_ROOT, group)
    entries = {}
    for pc in pieces:
        if only and pc.name not in only:
            continue
        clear_scene()
        roots = pc.build()
        path = os.path.join(out_dir, pc.name + ".glb")
        export(roots, path)
        bpy.context.view_layer.update()
        ent = {
            "file": os.path.relpath(path, GODOT).replace(os.sep, "/"),
            "description": pc.desc,
            "slots": slots_of(roots),
            "size_m": describe(roots),
            "tris": tri_count(roots),
            "tris_unique": tri_count(roots, unique=True),
            "ao_baked": any(o.get("ao_baked") for r in roots for o in _descendants(r)),
        }
        if len(roots) > 1 or roots[0].type == "EMPTY":
            ent["variants"] = {}
            for r in roots:
                ent["variants"][r.name] = {"size_m": describe([r]), "tris": tri_count([r]),
                                           "children": [c.name for c in r.children]}
        else:
            ent["node"] = roots[0].name
        entries[pc.name] = ent
        print(f"wrote {group}/{pc.name}.glb  tris={ent['tris']}  size={ent['size_m']}")
    if not only:
        write_manifest(group, entries)
    else:
        write_manifest(group, entries, merge=True)
    if "--render" in argv:
        render_dir = argv[argv.index("--render") + 1]
        return render_dir
    return None


def write_manifest(group, entries, merge=False):
    data = {}
    if os.path.exists(MANIFEST):
        with open(MANIFEST) as f:
            data = json.load(f)
    data.setdefault("about", (
        "Borgo prop kit (branch kit-props). Made by tools/kit/props/*.py in Blender. Metres. "
        "Pivot: bottom-centre on the ground (boats: hull centre at the waterline / ground). "
        "Pieces face +Z in Godot. Material names are slots the game recolours; colours in "
        "the files are previews. 'AO' = baked ambient occlusion in vertex colour COLOR_0 "
        "(linear, multiply into albedo) where ao_baked is true. Variants/fill levels are "
        "child nodes: show one. size_m: w = x, d = depth (Godot z), h = height."))
    slots = data.setdefault("slots", {})
    for k, (col, rough, extra) in COLOURS.items():
        slots[k] = {"preview_rgb": [round(c, 3) for c in col],
                    "note": SLOT_NOTES.get(k, "standard kit slot")}
    groups = data.setdefault("groups", {})
    if merge and group in groups:
        groups[group].update(entries)
    else:
        groups[group] = entries
    os.makedirs(os.path.dirname(MANIFEST), exist_ok=True)
    with open(MANIFEST, "w") as f:
        json.dump(data, f, indent=1)


# ---------------------------------------------------------------- contact sheet render

def _ao_preview_materials():
    """Multiply the AO attribute into base colour for previews (meshes without one get 1)."""
    for o in bpy.data.objects:
        if o.type == "MESH" and "AO" not in o.data.color_attributes:
            a = o.data.color_attributes.new("AO", "FLOAT_COLOR", "CORNER")
            a.data.foreach_set("color", [1.0] * (4 * len(o.data.loops)))
    for m in bpy.data.materials:
        if not m.use_nodes or m.get("ao_hooked"):
            continue
        nt = m.node_tree
        bsdf = nt.nodes.get("Principled BSDF")
        if bsdf is None:
            continue
        attr = nt.nodes.new("ShaderNodeAttribute")
        attr.attribute_name = "AO"
        mix = nt.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        mix.blend_type = "MULTIPLY"
        mix.inputs[0].default_value = 1.0
        inp = bsdf.inputs["Base Color"]
        if inp.is_linked:
            src = inp.links[0].from_socket
            nt.links.new(src, mix.inputs[6])
        else:
            mix.inputs[6].default_value = inp.default_value
        nt.links.new(attr.outputs["Color"], mix.inputs[7])
        nt.links.new(mix.outputs[2], inp)
        m["ao_hooked"] = True
        if os.environ.get("KIT_BACKFACE") and not m.name in ("Net", "Plant") and not m.name.startswith("_"):
            # debug: paint back faces magenta to catch flipped normals
            out = nt.nodes.get("Material Output")
            geo = nt.nodes.new("ShaderNodeNewGeometry")
            em = nt.nodes.new("ShaderNodeEmission")
            em.inputs[0].default_value = (1, 0, 1, 1)
            ms = nt.nodes.new("ShaderNodeMixShader")
            lp = nt.nodes.new("ShaderNodeLightPath")
            mul = nt.nodes.new("ShaderNodeMath")
            mul.operation = "MULTIPLY"
            nt.links.new(geo.outputs["Backfacing"], mul.inputs[0])
            nt.links.new(lp.outputs["Is Camera Ray"], mul.inputs[1])
            nt.links.new(mul.outputs[0], ms.inputs[0])
            nt.links.new(bsdf.outputs[0], ms.inputs[1])
            nt.links.new(em.outputs[0], ms.inputs[2])
            nt.links.new(ms.outputs[0], out.inputs["Surface"])


def _label(text, loc, size=0.2):
    cu = bpy.data.curves.new("lbl_" + text, "FONT")
    cu.body = text
    cu.size = size
    cu.align_x = "CENTER"
    ob = bpy.data.objects.new("lbl_" + text, cu)
    ob.location = loc
    bpy.context.scene.collection.objects.link(ob)
    mat = bpy.data.materials.get("_label") or bpy.data.materials.new("_label")
    mat.use_nodes = True
    mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.02, 0.02, 0.02, 1)
    cu.materials.append(mat)
    return ob


def resave_jpeg(path):
    """Blender's JPEGs fail to load in Godot's importer; re-encode them with PIL if present."""
    try:
        from PIL import Image
    except ImportError:
        return
    im = Image.open(path).convert("RGB")
    im.load()
    im.save(path, "JPEG", quality=88)


def setup_render_scene(res=(2000, 1000), samples=32):
    sc = bpy.context.scene
    ground = bpy.data.meshes.new("_ground")
    g = 200
    ground.from_pydata([(-g, -g, 0), (g, -g, 0), (g, g, 0), (-g, g, 0)], [], [(0, 1, 2, 3)])
    gm = bpy.data.materials.new("_ground")
    gm.use_nodes = True
    gm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.36, 0.36, 0.35, 1)
    gm.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.9
    gm["ao_hooked"] = True
    ground.materials.append(gm)
    go = bpy.data.objects.new("_ground", ground)
    sc.collection.objects.link(go)
    sun = bpy.data.lights.new("Sun", "SUN")
    sun.energy = 4.0
    sun.angle = math.radians(2.0)
    sun.color = (1.0, 0.9, 0.76)
    so = bpy.data.objects.new("Sun", sun)
    so.rotation_euler = (math.radians(50), 0, math.radians(-35))
    sc.collection.objects.link(so)
    world = bpy.data.worlds.new("W")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.68, 0.85, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.8
    sc.world = world
    sc.render.engine = "CYCLES"
    sc.cycles.samples = samples
    sc.cycles.device = "CPU"
    try:
        sc.cycles.use_denoising = True
    except Exception:
        pass
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.resolution_percentage = 100
    sc.view_settings.view_transform = "AgX"
    sc.render.image_settings.file_format = "JPEG"
    sc.render.image_settings.quality = 88
    cam = bpy.data.cameras.new("Cam")
    cam.lens = 50
    co = bpy.data.objects.new("Cam", cam)
    sc.collection.objects.link(co)
    sc.camera = co
    return co


def _corner_points(objs):
    pts = []
    for o in objs:
        if o.type != "MESH":
            continue
        mw = o.matrix_world
        vs = [mw @ v.co for v in o.data.vertices]
        if not vs:
            continue
        lo = Vector(map(min, zip(*vs))) if len(vs) > 1 else vs[0]
        hi = Vector(map(max, zip(*vs))) if len(vs) > 1 else vs[0]
        for cx in (lo.x, hi.x):
            for cy in (lo.y, hi.y):
                for cz in (lo.z, hi.z):
                    pts.append(Vector((cx, cy, cz)))
    return pts


def aim_and_fit(co, pts, direction, margin=0.04, lens=50):
    """Aim along -direction and move/zoom until the points fill the frame (perspective)."""
    from bpy_extras.object_utils import world_to_camera_view
    sc = bpy.context.scene
    d = Vector(direction).normalized()
    lo = Vector(map(min, zip(*pts)))
    hi = Vector(map(max, zip(*pts)))
    centre = (lo + hi) * 0.5
    co.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    co.data.lens = lens
    dist = (hi - lo).length * 1.2
    co.location = centre + d * dist
    co.data.clip_end = dist * 6 + 100
    for _ in range(12):
        bpy.context.view_layer.update()
        proj = [world_to_camera_view(sc, co, p) for p in pts]
        x0 = min(p.x for p in proj); x1 = max(p.x for p in proj)
        y0 = min(p.y for p in proj); y1 = max(p.y for p in proj)
        rm = co.matrix_world.to_3x3()
        right, up = rm.col[0], rm.col[1]
        # frame size at the aim depth
        depth = (centre - co.location).dot(-rm.col[2])
        fov_x = 2 * math.atan(co.data.sensor_width / 2 / co.data.lens)
        w = 2 * depth * math.tan(fov_x / 2)
        h = w * sc.render.resolution_y / sc.render.resolution_x
        co.location += right * ((x0 + x1) / 2 - 0.5) * w + up * ((y0 + y1) / 2 - 0.5) * h
        ext = max(x1 - x0, y1 - y0) / (1 - 2 * margin)
        co.location += -rm.col[2] * depth * (1 - ext)


def layout_and_render(items, out_path, views=None, row_width=16.0, res=(2000, 1000), samples=32,
                      person=True, gap=0.6, label_size=0.18, per_sheet=None, lens=50):
    """items: list of (label, [root objects]) already built at the origin. Lays them out in
    rows left to right, adds labels and a 1.8 m grey box person, renders one image per view
    (and per chunk of per_sheet items). views: {suffix: direction from target to camera}."""
    views = views or {"": (-0.45, -1.0, 0.95)}
    chunks = [items] if not per_sheet else [items[i:i + per_sheet] for i in range(0, len(items), per_sheet)]
    co = setup_render_scene(res, samples)
    all_objs = []
    for ci, chunk in enumerate(chunks):
        x, y, row_depth = 0.0, ci * 1000.0, 0.0
        chunk_objs = []
        if person:
            p = Part("_person")
            p.cbox("Stone", (0.45, 0.28, 1.8), bevel=0.02)
            po = p.finish(name=f"_person{ci}")
            po.location = (-0.7, y, 0)
            chunk_objs.append(po)
        for label, roots in chunk:
            lo, hi = bounds(roots)
            w_obj = hi.x - lo.x
            w = max(w_obj, len(label) * label_size * 0.62)    # leave room for the label
            if x > 0 and x + w > row_width:
                x = 0.0
                y += row_depth + gap + 1.6
                row_depth = 0.0
            for r in roots:
                r.location = r.location + Vector((x + (w - w_obj) / 2 - lo.x, y - lo.y, 0))
                chunk_objs.extend(_descendants(r))
            chunk_objs.append(_label(label, (x + w / 2, y - 0.35, 0.002), label_size))
            x += w + gap
            row_depth = max(row_depth, hi.y - lo.y)
        all_objs.append(chunk_objs)
    bpy.context.view_layer.update()
    _ao_preview_materials()
    os.makedirs(os.path.dirname(out_path) or ".", exist_ok=True)
    outs = []
    for ci, chunk_objs in enumerate(all_objs):
        for cj, objs in enumerate(all_objs):
            for o in objs:
                o.hide_render = cj != ci
        pts = _corner_points(chunk_objs)
        for o in chunk_objs:
            if o.type == "FONT":
                pts.append(o.location.copy())
        for suffix, direction in views.items():
            aim_and_fit(co, pts, direction, lens=lens)
            name = out_path[:-4]
            if len(chunks) > 1:
                name += f"-{ci + 1}"
            if suffix:
                name += "-" + suffix
            bpy.context.scene.render.filepath = name + ".jpg"
            bpy.ops.render.render(write_still=True)
            resave_jpeg(name + ".jpg")
            outs.append(name + ".jpg")
            print("rendered", name + ".jpg")
    return outs


def render_group_sheet(pieces, out_path, **kw):
    """Rebuild all pieces in one scene with every variant node laid out separately."""
    clear_scene()
    items = []
    for pc in pieces:
        roots = pc.build()
        if len(roots) == 1 and roots[0].type != "EMPTY":
            items.append((pc.name, roots))
        else:
            for r in roots:
                items.append((f"{pc.name}/{r.name.split('.')[0]}", [r]))
    return layout_and_render(items, out_path, **kw)


# ---------------------------------------------------------------- shared small props
# (used by more than one group: the boat carries a rope coil and a fish crate)

def rope_coil_into(p, m=None, r_out=0.2, turns=4.5, rope_r=0.011, layers=2, seed=0):
    """A loose flat coil of rope lying on z=0, with a short free tail."""
    rng = random.Random(seed)
    pts = []
    steps = int(turns * 22)
    for i in range(steps + 1):
        t = i / steps
        a = 2 * math.pi * turns * t
        layer = min(int(t * layers), layers - 1)
        rr = r_out - 2.2 * rope_r * (turns * t % (turns / layers)) * 0.9 + rng.uniform(-0.004, 0.004)
        z = rope_r + layer * rope_r * 1.7 + 0.0015 * math.sin(a * 3)
        pts.append(Vector((rr * math.cos(a), rr * math.sin(a), z)))
    # free end trailing off over the coil and onto the ground
    a = 2 * math.pi * turns
    end = pts[-1]
    d = Vector((-math.sin(a), math.cos(a), 0))
    for k in range(1, 8):
        q = end + d * (0.05 * k) + Vector((0, 0, -min(end.z - rope_r, 0.006 * k)))
        q.z = max(q.z, rope_r)
        pts.append(q)
    p.sweep("Rope", pts, radius=rope_r, segs=6, m=m, twist=math.pi * steps * 0.6)


def fish_into(p, m=None, length=0.3, rng=None, plump=1.0):
    """A simple fish lying on its side along +X (head at +X), resting on z=0."""
    rng = rng or random.Random(0)
    st = 9
    rows = []
    hmax = length * 0.13 * plump
    wmax = length * 0.06 * plump
    for i in range(st + 1):
        t = i / st
        x = -length / 2 + length * 0.82 * t
        prof = math.sin(math.pi * min(1.0, 0.12 + t * 0.92)) ** 0.7
        if t > 0.9:
            prof *= 1 - (t - 0.9) * 6
        h = hmax * max(prof, 0.06)
        w = wmax * max(prof, 0.06)
        row = []
        for k in range(6):
            a = 2 * math.pi * k / 6
            row.append((x, w * math.sin(a), h * math.cos(a)))
        rows.append(row)
    # grid rows run tail -> head; close around
    p.grid("Fish", rows, m=_lying(m, wmax), close_u=False, smooth=True, flip=False)
    mm = _lying(m, wmax)
    for i in range(st):
        a, b = rows[i], rows[i + 1]
        p.add("Fish", [a[-1], b[-1], b[0], a[0]], [(0, 1, 2, 3)], mm, True)
    p.add("Fish", rows[-1], [tuple(range(6))], mm, True)
    p.add("Fish", rows[0], [tuple(reversed(range(6)))], mm, True)
    # tail fin
    xt = -length / 2
    tail = [(xt + 0.01, 0, -hmax * 0.15), (xt - length * 0.16, 0, -hmax * 1.0), (xt - length * 0.12, 0, 0),
            (xt - length * 0.16, 0, hmax * 1.0), (xt + 0.01, 0, hmax * 0.15)]
    p.add("Fish", tail, [(0, 1, 2), (0, 2, 4), (4, 2, 3), (2, 1, 0), (4, 2, 0), (3, 2, 4)], mm, False)


def _lying(m, w):
    base = Matrix.Translation((0, 0, w * 0.9)) @ Matrix.Rotation(math.radians(90), 4, "X")
    return base if m is None else m @ base


def fish_crate_into(p, m=None, rng=None, fish=0, w=0.6, d=0.4, h=0.15):
    """Shallow wooden fish crate with hand slots in the ends; optional fish inside."""
    rng = rng or random.Random(1)
    t = 0.014
    p.box("Wood", (-w / 2, -d / 2, 0), (w / 2, d / 2, 0.014), m=m)
    for s in (-1, 1):
        y0 = s * (d / 2 - t / 2)
        p.box("Wood", (-w / 2, y0 - t / 2, 0.014), (w / 2, y0 + t / 2, h), bevel=0.003, m=m)
        x0 = s * (w / 2 - t / 2)
        # end board in two parts: a slot between them is the hand hold
        p.box("Wood", (x0 - t / 2, -d / 2 + t, 0.014), (x0 + t / 2, d / 2 - t, h - 0.05), bevel=0.003, m=m)
        p.box("Wood", (x0 - t / 2, -d / 2 + t, h - 0.022), (x0 + t / 2, d / 2 - t, h), bevel=0.003, m=m)
        for sy in (-1, 1):
            p.box("Wood", (x0 - t / 2, sy * (d / 2 - t) - (0.06 if sy > 0 else 0), h - 0.05),
                  (x0 + t / 2, sy * (d / 2 - t) + (0 if sy > 0 else 0.06), h - 0.022), m=m)
    # corner blocks so crates stack
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx, cy = sx * (w / 2 - t - 0.02), sy * (d / 2 - t - 0.02)
            p.box("Wood", (cx - 0.02, cy - 0.02, 0.014), (cx + 0.02, cy + 0.02, h + 0.012), m=m)
    for k in range(fish):
        L = rng.uniform(0.2, 0.3)
        x = rng.uniform(-w / 2 + L / 2 + 0.03, w / 2 - L / 2 - 0.03)
        y = rng.uniform(-d / 2 + 0.06, d / 2 - 0.06)
        z = 0.014 + (k // 5) * 0.03
        fm = M((x, y, z), (0, 0, rng.uniform(-20, 20) + (180 if rng.random() < 0.5 else 0)))
        fish_into(p, fm if m is None else m @ fm, L, rng, plump=rng.uniform(0.85, 1.1))


def mirror_x(part, weld=1e-5):
    """Duplicate everything in the part mirrored across x=0 and weld the centreline."""
    bm = part.bm
    geom = list(bm.verts) + list(bm.edges) + list(bm.faces)
    ret = bmesh.ops.duplicate(bm, geom=geom)
    verts = [e for e in ret["geom"] if isinstance(e, bmesh.types.BMVert)]
    faces = [e for e in ret["geom"] if isinstance(e, bmesh.types.BMFace)]
    for v in verts:
        v.co.x = -v.co.x
    bmesh.ops.reverse_faces(bm, faces=faces)
    centre = [v for v in bm.verts if abs(v.co.x) < weld]
    bmesh.ops.remove_doubles(bm, verts=centre, dist=weld)


def check_normals(obj, eps=1e-4, max_dist=2.0):
    """Rough check for faces whose normal points into the solid: cast a ray outwards from
    each face centre; if the first thing it meets is a face seen from behind, flag it.
    Thin open surfaces and parts buried inside other parts can be flagged harmlessly."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.faces.ensure_lookup_table()
    tree = BVHTree.FromBMesh(bm)
    bad = []
    for f in bm.faces:
        if f.calc_area() < 1e-7:
            continue
        c = f.calc_center_median()
        n = f.normal
        loc, hn, idx, d = tree.ray_cast(c + n * eps, n, max_dist)
        out_back = idx is not None and hn.dot(n) > 0.2
        if not out_back:
            continue
        # a correct outward face has solid behind it: the inward ray meets a face from behind
        loc2, hn2, idx2, d2 = tree.ray_cast(c - n * eps, -n, max_dist)
        in_back = idx2 is not None and hn2.dot(-n) > 0.2
        if out_back and not in_back:
            bad.append((obj.data.materials[f.material_index].name if obj.data.materials else "?", tuple(round(v, 2) for v in c)))
    bm.free()
    return bad
