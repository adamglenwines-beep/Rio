"""Borgo building kit: the shared numbers and helpers every piece script uses.

Kit rules (decided by Adam, 8 Dec 2026; see DESIGN.md "Building kit"):
- Bays are 2.4 m (normal) or 1.8 m (narrow) wide; the game stretches every bay on a wall by the
  same factor, at most about 7%, so any wall from about 4 m up is filled exactly.
- Floor heights: ground 3.3 m, upper 2.95 m.
- Corners are made pieces at 90, 105, 120 and 135 degrees (convex).
- Depths: shutters almost flush with the wall, window frame and glass 0.25 m back, ground-floor
  doors and arches 0.4-0.5 m back. Wall thickness 0.45 m.
- Pivot: bottom-centre of the wall's OUTER face. In Blender the piece faces -Y and the wall runs
  into +Y. After glTF export that is: faces +Z in Godot.
- Material names are slots the game fills per house (see SLOTS below).

Everything here is plain Python + bpy (Blender as a module): `pip install bpy`.
"""
import json
import math
import os

import bpy  # must come first: it makes bmesh and mathutils importable
import bmesh
from mathutils import Matrix, Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_DIR = os.path.join(ROOT, "godot", "kit")
KIT_JSON = os.path.join(ROOT, "godot", "data", "kit.json")

# ---------------------------------------------------------------- the shared numbers

BAY_W = 2.4            # normal bay
BAY_N = 1.8            # narrow bay
GROUND_H = 3.3
UPPER_H = 2.95
WALL_T = 0.45          # wall thickness (only reveals show it)
REVEAL = 0.25          # window frame and glass sit this far back
DOOR_REVEAL = 0.42     # ground-floor doors and arches sit this far back
MAX_STRETCH = 0.07
CORNER_LEG = 0.30      # a corner piece covers this much of each wall
CORNER_ANGLES = [90, 105, 120, 135]
CORNER_ANGLES_SHARP = [100, 112.5]   # extra angles for the blunt nose of a wedge house (v1.19); file names drop the .5

HEIGHTS = {"ground": GROUND_H, "upper": UPPER_H}

DIMS = {
    "bay_widths": [BAY_W, BAY_N], "ground_h": GROUND_H, "upper_h": UPPER_H, "wall_t": WALL_T,
    "reveal_window": REVEAL, "reveal_door": DOOR_REVEAL, "max_stretch": MAX_STRETCH,
    "corner_leg": CORNER_LEG, "corner_angles": CORNER_ANGLES, "corner_angles_sharp": CORNER_ANGLES_SHARP,
}

# Material slots: name -> (preview colour, roughness, what the game puts there)
SLOTS = {
    "Plaster": ((0.80, 0.30, 0.22), 0.9, "the house's wall shader (limewash tint, wear)"),
    "Trim": ((0.82, 0.78, 0.68), 0.75, "painted surrounds, string course, cornice, painted quoins"),
    "Sill": ((0.72, 0.70, 0.66), 0.8, "stone window sills"),
    "Frame": ((0.86, 0.84, 0.78), 0.55, "painted window and glazed-door frames"),
    "Glass": ((0.03, 0.04, 0.05), 0.08, "window glass (lights up at dusk)"),
    "Interior": ((0.05, 0.04, 0.035), 1.0, "the dark room behind an opening"),
    "Shutter": ((0.25, 0.47, 0.27), 0.6, "the house's shutter colour"),
    "Iron": ((0.06, 0.06, 0.06), 0.5, "hinges, railings, bars, brackets"),
    "Door": ((0.24, 0.40, 0.27), 0.65, "painted timber doors (house door colour)"),
    "Stone": ((0.70, 0.68, 0.63), 0.85, "door surrounds, steps, plinth, balcony slab and corbels"),
    "Terracotta": ((0.72, 0.38, 0.24), 0.85, "pots, window boxes, roof-tile details"),
    "Plant": ((0.22, 0.40, 0.16), 0.9, "leaves"),
    "Flower": ((0.85, 0.22, 0.40), 0.8, "flowers (colour chosen per house)"),
    "Wood": ((0.42, 0.30, 0.20), 0.85, "bare weathered timber"),
    "Cloth": ((0.92, 0.90, 0.86), 0.9, "washing"),
    "Lamp": ((1.0, 0.8, 0.5), 0.4, "lamp glass (glows at dusk)"),
    "Copper": ((0.36, 0.27, 0.20), 0.6, "gutters and drainpipes (weathered copper or zinc)"),
    "Rubble": ((0.62, 0.58, 0.52), 0.95, "rubble stone under hillside houses (the game's textured stone, v1.42)"),
    "Rock": ((0.55, 0.50, 0.43), 0.96, "cliff rock pieces (v1.50); the game draws it with shaders/rock.gdshader"),
    "Leaf": ((1.0, 1.0, 1.0), 1.0, "vine rows (v1.49): the colour is in the mesh; the game draws it with the ground plant shader"),
}


# ---------------------------------------------------------------- scene and materials

def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def material(name):
    """A preview material for a slot: its colour multiplied by the mesh's vertex colour."""
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    col, rough, _ = SLOTS[name]
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = rough
    if name == "Iron":
        bsdf.inputs["Metallic"].default_value = 0.6
    if name == "Lamp":
        bsdf.inputs["Emission Color"].default_value = (*col, 1.0)
        bsdf.inputs["Emission Strength"].default_value = 2.0
    attr = nt.nodes.new("ShaderNodeVertexColor")
    attr.layer_name = "Col"
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    mix.blend_type = "MULTIPLY"
    mix.inputs[0].default_value = 1.0
    mix.inputs[6].default_value = (*col, 1.0)
    nt.links.new(attr.outputs["Color"], mix.inputs[7])
    nt.links.new(mix.outputs[2], bsdf.inputs["Base Color"])
    return m


# ---------------------------------------------------------------- mesh building

class Part:
    """Collects shapes into one mesh (one glTF node), one material index per slot name.
    Every face carries a grey 'shade' in its vertex colour (1 = the slot's own colour), which
    the game multiplies into the slot colour: cheap tone variation, and later baked shading."""

    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.col = self.bm.loops.layers.float_color.new("Col")   # linear, so 0.9 means 90%
        self.mats = []

    def _mi(self, mat):
        if mat not in self.mats:
            self.mats.append(mat)
        return self.mats.index(mat)

    def _paint(self, faces, mat, shade, smooth=False):
        mi = self._mi(mat)
        # shade: a grey level, or an (r, g, b) tint for the few pieces that carry their own colours
        c = (shade[0], shade[1], shade[2], 1.0) if isinstance(shade, (tuple, list)) else (shade, shade, shade, 1.0)
        for f in faces:
            f.material_index = mi
            f.smooth = smooth
            for lp in f.loops:
                lp[self.col] = c

    def _absorb(self, tmp, mat, shade, smooth=False, edges=None):
        """Move a temporary bmesh's geometry into this part. edges: per face of tmp, True where
        the face is a chamfered edge (stored as alpha 0 in the vertex colour: paint wears there)."""
        tmp.verts.ensure_lookup_table()
        new = [self.bm.verts.new(v.co) for v in tmp.verts]
        faces = []
        worn = []
        for k, f in enumerate(tmp.faces):
            try:
                nf = self.bm.faces.new([new[v.index] for v in f.verts])
            except ValueError:
                continue
            faces.append(nf)
            if edges is not None and edges[k]:
                worn.append(nf)
        tmp.free()
        self._paint(faces, mat, shade, smooth)
        for f in worn:
            for lp in f.loops:
                c = lp[self.col]
                lp[self.col] = (c[0], c[1], c[2], 0.0)
        return faces

    def box(self, mat, lo, hi, bevel=0.0, rot=None, pivot=None, shade=1.0):
        """Axis-aligned box from lo to hi, optional chamfer, a rotation about its own centre
        (rot) and a further rotation about a point (pivot = (matrix, about))."""
        tmp = bmesh.new()
        bmesh.ops.create_cube(tmp, size=1.0)
        size = Vector(hi) - Vector(lo)
        centre = (Vector(hi) + Vector(lo)) * 0.5
        bmesh.ops.scale(tmp, vec=size, verts=tmp.verts)
        edges = None
        if bevel > 0:
            b = min(bevel, min(size) * 0.45)
            bmesh.ops.bevel(tmp, geom=list(tmp.edges), offset=b, segments=1,
                            affect="EDGES", profile=0.5)
            tmp.normal_update()
            # the chamfer faces are the ones not square to an axis: flag them as worn edges
            edges = [max(abs(f.normal.x), abs(f.normal.y), abs(f.normal.z)) < 0.99 for f in tmp.faces]
        if rot is not None:
            bmesh.ops.rotate(tmp, verts=tmp.verts, cent=(0, 0, 0), matrix=rot)
        bmesh.ops.translate(tmp, vec=centre, verts=tmp.verts)
        if pivot is not None:   # one (matrix, about) or a list of them, applied in order
            for mtx, about in ([pivot] if isinstance(pivot, tuple) else pivot):
                bmesh.ops.rotate(tmp, verts=tmp.verts, cent=about, matrix=mtx)
        tmp.verts.index_update()
        return self._absorb(tmp, mat, shade, edges=edges)

    def poly(self, mat, pts, facing=None, shade=1.0):
        """One flat polygon. facing: a direction its front should look along (it is flipped if
        it does not)."""
        vs = [self.bm.verts.new(p) for p in pts]
        f = self.bm.faces.new(vs)
        f.normal_update()
        if facing is not None and f.normal.dot(Vector(facing)) < 0:
            f.normal_flip()
            f.normal_update()
        self._paint([f], mat, shade)
        return f

    def quad(self, mat, pts, facing=None, shade=1.0):
        return self.poly(mat, pts, facing, shade)

    def prism(self, mat, outline, axis, a0, a1, shade=1.0, caps=True):
        """Extrude a 2D outline along an axis. outline = [(u, v), ...] (counter-clockwise or
        not: faces are turned outwards). axis 'x': points are (y, z); 'y': (x, z); 'z': (x, y)."""
        def P(u, v, a):
            if axis == "x":
                return (a, u, v)
            if axis == "y":
                return (u, a, v)
            return (u, v, a)
        cu = sum(p[0] for p in outline) / len(outline)
        cv = sum(p[1] for p in outline) / len(outline)
        centre = Vector(P(cu, cv, (a0 + a1) * 0.5))
        n = len(outline)
        faces = []
        for i in range(n):
            p, q = outline[i], outline[(i + 1) % n]
            pts = [P(p[0], p[1], a0), P(q[0], q[1], a0), P(q[0], q[1], a1), P(p[0], p[1], a1)]
            mid = sum((Vector(x) for x in pts), Vector()) / 4
            faces.append(self.poly(mat, pts, facing=mid - centre, shade=shade))
        if caps:
            for a in (a0, a1):
                pts = [P(p[0], p[1], a) for p in outline]
                faces.append(self.poly(mat, pts, facing=Vector(P(cu, cv, a)) - centre, shade=shade))
        return faces

    def cyl(self, mat, base, top, r0, r1=None, segs=8, shade=1.0, caps=True, smooth=True):
        """Cylinder or cone frustum between two points."""
        r1 = r0 if r1 is None else r1
        base, top = Vector(base), Vector(top)
        ax = (top - base).normalized()
        ref = Vector((1, 0, 0)) if abs(ax.x) < 0.9 else Vector((0, 1, 0))
        u = ax.cross(ref).normalized()
        w = ax.cross(u)
        ring0 = [base + (u * math.cos(a) + w * math.sin(a)) * r0 for a in (math.tau * k / segs for k in range(segs))]
        ring1 = [top + (u * math.cos(a) + w * math.sin(a)) * r1 for a in (math.tau * k / segs for k in range(segs))]
        mid = (base + top) * 0.5
        side = []
        for k in range(segs):
            k2 = (k + 1) % segs
            pts = [ring0[k], ring0[k2], ring1[k2], ring1[k]]
            c = sum(pts, Vector()) / 4
            f = self.poly(mat, pts, facing=c - mid, shade=shade)
            side.append(f)
        for f in side:
            f.smooth = smooth
        if caps:
            if r0 > 1e-5:
                self.poly(mat, ring0, facing=-ax, shade=shade)
            if r1 > 1e-5:
                self.poly(mat, ring1, facing=ax, shade=shade)

    def blob(self, mat, centre, size, shade=1.0, seed=0, subdiv=1):
        """A lumpy low-poly ball (leaves, flowers)."""
        import random
        rnd = random.Random(seed)
        tmp = bmesh.new()
        bmesh.ops.create_icosphere(tmp, subdivisions=subdiv, radius=0.5)
        for v in tmp.verts:
            k = 1.0 + rnd.uniform(-0.18, 0.18)
            v.co = Vector((v.co.x * size[0] * k, v.co.y * size[1] * k, v.co.z * size[2] * k)) + Vector(centre)
        tmp.verts.index_update()
        return self._absorb(tmp, mat, shade)

    def finish(self):
        me = bpy.data.meshes.new(self.name)
        self.bm.normal_update()
        self.bm.to_mesh(me)
        self.bm.free()
        for m in self.mats:
            me.materials.append(material(m))
        # the glTF exporter only writes the colour attribute that is marked active
        ca = me.color_attributes.get("Col")
        if ca is not None:
            me.color_attributes.active_color = ca
            me.color_attributes.render_color_index = list(me.color_attributes).index(ca)
        ob = bpy.data.objects.new(self.name, me)
        bpy.context.scene.collection.objects.link(ob)
        return ob


# ---------------------------------------------------------------- baked shading

AO_REACH = 0.45        # how far a surface looks for something shading it (metres)
AO_STRENGTH = 0.8      # 0 = no baked shading, 1 = fully black in a closed corner
AO_MAX_AREA = 0.9      # faces bigger than this (the plain wall) are left alone: vertex shading smears on them
_AO_DIRS = None


def _ao_dirs():
    """A fixed fan of directions over a hemisphere (around +Z), cosine-weighted."""
    global _AO_DIRS
    if _AO_DIRS is None:
        _AO_DIRS = []
        for ring, (n, tilt) in enumerate(((1, 0.0), (6, 0.55), (9, 1.05))):
            for k in range(n):
                a = math.tau * (k + 0.5 * ring) / n
                _AO_DIRS.append(Vector((math.sin(tilt) * math.cos(a), math.sin(tilt) * math.sin(a), math.cos(tilt))))
    return _AO_DIRS


def bake_ao(objs, base=(), wall=False):
    """Darken the vertex colours where a piece shades itself: inside window reveals, under sills,
    cornices and balcony slabs, between louvre slats. Each object is shaded by itself and by the
    objects named in base (the parts that are always shown), not by its alternatives.
    wall=True: the piece hangs on a wall that is not part of it, so shade it by that wall too."""
    from mathutils.bvhtree import BVHTree

    def polys_of(o):
        vs = [v.co.copy() for v in o.data.vertices]
        return vs, [list(pl.vertices) for pl in o.data.polygons]

    def key(o):
        return o.name.split(".")[0]       # Blender adds .001 when a name is already taken

    geo = {key(o): polys_of(o) for o in objs}
    dirs = _ao_dirs()
    for o in objs:
        verts, polys = [], []
        names = [key(o)] + [b for b in base if b != key(o) and b in geo]
        for nm in names:
            vs, ps = geo[nm]
            off = len(verts)
            verts += vs
            polys += [[i + off for i in pl] for pl in ps]
        if wall and "Closed" not in o.name:
            off = len(verts)
            verts += [Vector((-4, 0.003, -4)), Vector((4, 0.003, -4)), Vector((4, 0.003, 6)), Vector((-4, 0.003, 6))]
            polys.append([off, off + 1, off + 2, off + 3])
        if not polys:
            continue
        tree = BVHTree.FromPolygons(verts, polys, all_triangles=False)
        me = o.data
        col = me.color_attributes.get("Col")
        if col is None:
            continue
        cache = {}
        for pl in me.polygons:
            if pl.area > AO_MAX_AREA:
                continue
            nrm = pl.normal
            # a frame to turn the fan of directions onto this face
            ref = Vector((0, 0, 1)) if abs(nrm.z) < 0.9 else Vector((1, 0, 0))
            tx = nrm.cross(ref).normalized()
            ty = nrm.cross(tx)
            centre = pl.center
            for li in pl.loop_indices:
                vco = me.vertices[me.loops[li].vertex_index].co
                ck = (round(vco.x, 4), round(vco.y, 4), round(vco.z, 4), round(nrm.x, 2), round(nrm.y, 2), round(nrm.z, 2))
                ao = cache.get(ck)
                if ao is None:
                    start = vco.lerp(centre, 0.08) + nrm * 0.012
                    occ = 0.0
                    for d in dirs:
                        wd = tx * d.x + ty * d.y + nrm * d.z
                        hit = tree.ray_cast(start, wd, AO_REACH)
                        if hit[0] is not None:
                            occ += 1.0 - hit[3] / AO_REACH
                    ao = 1.0 - AO_STRENGTH * occ / len(dirs)
                    cache[ck] = ao
                c = col.data[li].color
                col.data[li].color = (c[0] * ao, c[1] * ao, c[2] * ao, c[3])


def export(objs, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_apply=True, export_yup=True,
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False,
                              export_active_vertex_color_when_no_material=True)


def slots_of(objs):
    names = []
    for o in objs:
        for m in o.data.materials:
            if m.name not in names:
                names.append(m.name)
    return names


def tri_count(objs):
    n = 0
    for o in objs:
        o.data.calc_loop_triangles()
        n += len(o.data.loop_triangles)
    return n


# ---------------------------------------------------------------- kit.json

def write_kit_json(pieces):
    """Rewrite the generated parts of godot/data/kit.json (dims, slots, pieces) and keep the
    hand-edited part (rules)."""
    data = {}
    if os.path.exists(KIT_JSON):
        with open(KIT_JSON) as f:
            data = json.load(f)
    old = {p["id"]: p for p in data.get("pieces", [])}
    for p in pieces:
        old[p["id"]] = p
    out = {
        "about": "Borgo building kit. 'dims', 'slots' and 'pieces' are written by tools/kit/make_kit.py; "
                 "'rules' is edited by hand and read by godot/scripts/facade.gd.",
        "dims": DIMS,
        "slots": {k: v[2] for k, v in SLOTS.items()},
        "pieces": sorted(old.values(), key=lambda p: p["id"]),
        "rules": data.get("rules", {}),
    }
    os.makedirs(os.path.dirname(KIT_JSON), exist_ok=True)
    with open(KIT_JSON, "w") as f:
        json.dump(out, f, indent=1)
        f.write("\n")


# ---------------------------------------------------------------- preview renders

def render_setup(res=(1000, 1000), samples=40, sun_rot=(55, 0, -40), ground=True):
    sc = bpy.context.scene
    if ground:
        bpy.ops.mesh.primitive_plane_add(size=60, location=(0, -4, 0))
        g = bpy.context.object
        gm = bpy.data.materials.new("Ground")
        gm.use_nodes = True
        gm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.55, 0.52, 0.47, 1)
        g.data.materials.append(gm)
    sun = bpy.data.lights.new("Sun", "SUN")
    sun.energy = 4.0
    sun.angle = math.radians(1.5)
    sun.color = (1.0, 0.92, 0.80)
    so = bpy.data.objects.new("Sun", sun)
    so.rotation_euler = tuple(math.radians(a) for a in sun_rot)
    sc.collection.objects.link(so)
    world = bpy.data.worlds.new("W")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.68, 0.85, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.8
    sc.world = world
    sc.render.engine = "CYCLES"
    sc.cycles.samples = samples
    sc.cycles.device = "CPU"
    sc.cycles.use_denoising = True
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.view_settings.view_transform = "AgX"
    sc.render.image_settings.file_format = "JPEG"
    sc.render.image_settings.quality = 88
    cam = bpy.data.cameras.new("Cam")
    cam.lens = 50
    co = bpy.data.objects.new("Cam", cam)
    sc.collection.objects.link(co)
    sc.camera = co
    return co


def render_shot(cam, loc, target, path, lens=50):
    cam.data.lens = lens
    cam.location = loc
    d = Vector(target) - Vector(loc)
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
