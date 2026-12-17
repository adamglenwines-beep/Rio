"""V1 (roofs and shadows run, 17 Dec 2026): one test villager, a 1920s Ligurian fisherman, about 1.7 m tall, with a
skeleton and a walk that loops. Files and pictures only: nothing in the game loads it.
Clothes: a collarless off-white shirt with the sleeves rolled, a dark waistcoat, a red wool sash at the waist, dark
trousers rolled to the calf, dark shoes, a red wool cap. One material (colours in the vertex colours), well under 3,000
triangles. The walk is made by hand (the Universal Animation Library is not in the repo and could not be fetched here):
24 frames at 24 a second, one full stride, the last frame the same as the first so it loops with no jump.
Run: python3 tools/kit/people/villager.py   (needs bpy)  ->  godot/kit/people/test/villager.glb"""
import math, os
import bpy, bmesh
from mathutils import Vector, Matrix, Euler

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "..", "godot", "kit", "people", "test")
os.makedirs(OUT, exist_ok=True)

SKIN = (0.72, 0.52, 0.40)
SHIRT = (0.86, 0.83, 0.76)
VEST = (0.20, 0.19, 0.20)
SASH = (0.62, 0.14, 0.10)
TROUSERS = (0.24, 0.25, 0.30)
SHOE = (0.12, 0.09, 0.07)
CAP = (0.58, 0.13, 0.10)
HAIR = (0.13, 0.10, 0.08)

bpy.ops.wm.read_factory_settings(use_empty=True)
bm = bmesh.new()
col_layer = bm.loops.layers.color.new("Col")
deform = bm.verts.layers.deform.verify()
groups = []                         # bone names, in vertex-group order


def gi(name):
    if name not in groups:
        groups.append(name)
    return groups.index(name)


def part(verts, faces, colour, bone, w2=None):
    """add a piece: verts (list of Vector), faces (index lists), all its vertices on `bone` (or a blend with w2=(bone, weight by z))"""
    vs = [bm.verts.new(v) for v in verts]
    bm.verts.ensure_lookup_table()
    for v in vs:
        if w2 is None:
            v[deform][gi(bone)] = 1.0
        else:
            b2, f = w2
            t = f(v.co)
            v[deform][gi(bone)] = 1.0 - t
            v[deform][gi(b2)] = t
    for f in faces:
        try:
            face = bm.faces.new([vs[i] for i in f])
        except ValueError:
            continue
        for l in face.loops:
            l[col_layer] = (colour[0], colour[1], colour[2], 1.0)


def tube(z0, z1, r0, r1, colour, bone, seg=8, cx=0.0, cy=0.0, sx=1.0, sy=1.0, cap0=True, cap1=True, w2=None, rings=1):
    """a tapered tube from z0 to z1 (radius r0 to r1), elliptic by sx, sy; `rings` cuts along it"""
    verts = []
    faces = []
    n = rings + 1
    for k in range(n):
        t = k / rings
        z = z0 + (z1 - z0) * t
        r = r0 + (r1 - r0) * t
        for i in range(seg):
            a = 2 * math.pi * i / seg
            verts.append(Vector((cx + math.cos(a) * r * sx, cy + math.sin(a) * r * sy, z)))
    for k in range(rings):
        for i in range(seg):
            j = (i + 1) % seg
            faces.append([k * seg + i, k * seg + j, (k + 1) * seg + j, (k + 1) * seg + i])
    if cap0:
        verts.append(Vector((cx, cy, z0)))
        c = len(verts) - 1
        for i in range(seg):
            faces.append([c, (i + 1) % seg, i])
    if cap1:
        verts.append(Vector((cx, cy, z1)))
        c = len(verts) - 1
        for i in range(seg):
            faces.append([c, rings * seg + i, rings * seg + (i + 1) % seg])
    part(verts, faces, colour, bone, w2)


def box(c, s, colour, bone):
    x, y, z = c
    a, b, h = s[0] / 2, s[1] / 2, s[2] / 2
    v = [Vector((x + dx * a, y + dy * b, z + dz * h)) for dz in (-1, 1) for dy in (-1, 1) for dx in (-1, 1)]
    f = [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]
    part(v, f, colour, bone)


def sphere(c, r, colour, bone, seg=10, rings=6, sz=1.0, sx=1.0, sy=1.0, zmin=-1.0):
    verts = []
    faces = []
    for k in range(rings + 1):
        ph = -math.pi / 2 + math.pi * k / rings
        z = math.sin(ph)
        if z < zmin:
            z = zmin
        rr = math.cos(ph)
        for i in range(seg):
            a = 2 * math.pi * i / seg
            verts.append(Vector((c[0] + math.cos(a) * rr * r * sx, c[1] + math.sin(a) * rr * r * sy, c[2] + z * r * sz)))
    for k in range(rings):
        for i in range(seg):
            j = (i + 1) % seg
            faces.append([k * seg + i, k * seg + j, (k + 1) * seg + j, (k + 1) * seg + i])
    part(verts, faces, colour, bone)


# heights (metres): feet at 0, knee 0.48, hip 0.88, waist 1.0, chest 1.28, shoulder 1.40, neck 1.47, head top 1.70
for side, x in (("L", 0.095), ("R", -0.095)):
    # leg: trousers rolled to the calf, a bare shin, a shoe
    tube(0.56, 0.90, 0.070, 0.082, TROUSERS, "thigh." + side, cx=x, rings=2)
    tube(0.30, 0.56, 0.058, 0.068, TROUSERS, "shin." + side, cx=x, rings=1, cap0=False)
    tube(0.27, 0.31, 0.066, 0.066, TROUSERS, "shin." + side, cx=x, cap0=True, cap1=False)        # the roll
    tube(0.07, 0.28, 0.040, 0.050, SKIN, "shin." + side, cx=x, seg=6)
    box((x, 0.045, 0.04), (0.095, 0.24, 0.08), SHOE, "foot." + side)
    # arm: rolled sleeve, a bare forearm, a hand
    sx = 0.215 if side == "L" else -0.215
    tube(1.12, 1.39, 0.050, 0.060, SHIRT, "upperarm." + side, cx=sx, rings=1)
    tube(1.08, 1.14, 0.058, 0.058, SHIRT, "upperarm." + side, cx=sx, cap1=False)               # the roll
    tube(0.86, 1.10, 0.034, 0.044, SKIN, "forearm." + side, cx=sx, seg=6)
    sphere((sx, 0.0, 0.82), 0.045, SKIN, "forearm." + side, seg=6, rings=4, sz=1.3)
# hips and trousers seat
tube(0.84, 1.00, 0.16, 0.155, TROUSERS, "hips", sy=0.72, rings=1)
# sash, shirt, waistcoat
tube(0.98, 1.08, 0.162, 0.160, SASH, "spine", sy=0.74, cap0=False, cap1=False)
tube(1.06, 1.40, 0.160, 0.175, SHIRT, "chest", sy=0.70, rings=2)
tube(1.07, 1.36, 0.168, 0.181, VEST, "chest", sy=0.72, cap0=False, cap1=False, seg=8, rings=2)
tube(1.38, 1.44, 0.172, 0.10, SHIRT, "chest", sy=0.70, cap0=False)                            # shoulders
# neck, head, hair, cap
tube(1.42, 1.50, 0.050, 0.048, SKIN, "neck", seg=6)
sphere((0.0, 0.01, 1.585), 0.098, SKIN, "head", seg=10, rings=7, sz=1.18, sy=0.95)
sphere((0.0, -0.035, 1.600), 0.096, HAIR, "head", seg=8, rings=5, sz=1.0, sy=0.85, zmin=-0.2)
box((0.0, 0.10, 1.585), (0.03, 0.03, 0.035), SKIN, "head")                                    # nose
tube(1.635, 1.70, 0.104, 0.085, CAP, "head", seg=10, cy=-0.01)                                # the red cap
sphere((0.0, -0.08, 1.70), 0.06, CAP, "head", seg=8, rings=4, sz=0.8)                         # its slouch to the back

me = bpy.data.meshes.new("Villager")
bm.to_mesh(me)
bm.free()
mat = bpy.data.materials.new("Villager")
mat.use_nodes = True
nt = mat.node_tree
bsdf = nt.nodes.get("Principled BSDF")
ca = nt.nodes.new("ShaderNodeVertexColor")                # the colours live in the vertex colours: the exporter keeps them
ca.layer_name = "Col"
nt.links.new(ca.outputs["Color"], bsdf.inputs["Base Color"])
bsdf.inputs["Roughness"].default_value = 0.9
me.materials.append(mat)
ob = bpy.data.objects.new("Villager", me)
bpy.context.scene.collection.objects.link(ob)
for g in groups:
    ob.vertex_groups.new(name=g)
# move the deform weights into the object's groups (bmesh layer indices are the group indices)
me.color_attributes.active_color = me.color_attributes["Col"]
for p in me.polygons:
    p.use_smooth = True

# skeleton
arm = bpy.data.armatures.new("Rig")
rig = bpy.data.objects.new("Rig", arm)
bpy.context.scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
B = {}


def bone(name, head, tail, parent=None):
    b = arm.edit_bones.new(name)
    b.head = Vector(head)
    b.tail = Vector(tail)
    if parent:
        b.parent = B[parent]
    B[name] = b


bone("root", (0, 0, 0), (0, 0.2, 0))
bone("hips", (0, 0, 0.90), (0, 0, 1.00), "root")
bone("spine", (0, 0, 1.00), (0, 0, 1.12), "hips")
bone("chest", (0, 0, 1.12), (0, 0, 1.42), "spine")
bone("neck", (0, 0, 1.42), (0, 0, 1.50), "chest")
bone("head", (0, 0, 1.50), (0, 0, 1.70), "neck")
for side, x in (("L", 0.095), ("R", -0.095)):
    bone("thigh." + side, (x, 0, 0.90), (x, 0, 0.50), "hips")
    bone("shin." + side, (x, 0, 0.50), (x, 0, 0.08), "thigh." + side)
    bone("foot." + side, (x, 0, 0.08), (x, 0.16, 0.03), "shin." + side)
    sx = 0.215 if side == "L" else -0.215
    bone("upperarm." + side, (sx, 0, 1.40), (sx, 0, 1.11), "chest")
    bone("forearm." + side, (sx, 0, 1.11), (sx, 0, 0.84), "upperarm." + side)
bpy.ops.object.mode_set(mode="OBJECT")
ob.parent = rig
mod = ob.modifiers.new("Rig", "ARMATURE")
mod.object = rig

# the walk: one stride in 24 frames, the last the same as the first
scene = bpy.context.scene
scene.render.fps = 24
scene.frame_start = 1
scene.frame_end = 25
rig.animation_data_create()
action = bpy.data.actions.new("Walk")
rig.animation_data.action = action
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="POSE")
for pb in rig.pose.bones:
    pb.rotation_mode = "XYZ"
for f in range(1, 26):
    t = (f - 1) / 24.0 * 2 * math.pi
    s = math.sin(t)
    c = math.cos(t)
    P = rig.pose.bones
    swing = math.radians(26)
    P["thigh.L"].rotation_euler = Euler((-s * swing, 0, 0))
    P["thigh.R"].rotation_euler = Euler((s * swing, 0, 0))
    P["shin.L"].rotation_euler = Euler((max(0.0, c) * math.radians(38) + math.radians(4), 0, 0))
    P["shin.R"].rotation_euler = Euler((max(0.0, -c) * math.radians(38) + math.radians(4), 0, 0))
    P["foot.L"].rotation_euler = Euler((-max(0.0, s) * math.radians(14), 0, 0))
    P["foot.R"].rotation_euler = Euler((-max(0.0, -s) * math.radians(14), 0, 0))
    P["upperarm.L"].rotation_euler = Euler((s * math.radians(22), 0, math.radians(-4)))
    P["upperarm.R"].rotation_euler = Euler((-s * math.radians(22), 0, math.radians(4)))
    P["forearm.L"].rotation_euler = Euler((-math.radians(12) - max(0.0, -s) * math.radians(16), 0, 0))
    P["forearm.R"].rotation_euler = Euler((-math.radians(12) - max(0.0, s) * math.radians(16), 0, 0))
    P["hips"].location = Vector((0, abs(c) * 0.025 - 0.012, 0))            # (bone space: y is along the bone: up)
    P["hips"].rotation_euler = Euler((0, s * math.radians(4), 0))
    P["chest"].rotation_euler = Euler((math.radians(3), -s * math.radians(6), 0))
    P["head"].rotation_euler = Euler((math.radians(-2), s * math.radians(2), 0))
    for name in ["thigh.L", "thigh.R", "shin.L", "shin.R", "foot.L", "foot.R", "upperarm.L", "upperarm.R", "forearm.L", "forearm.R", "chest", "head"]:
        P[name].keyframe_insert("rotation_euler", frame=f)
    P["hips"].keyframe_insert("rotation_euler", frame=f)
    P["hips"].keyframe_insert("location", frame=f)
bpy.ops.object.mode_set(mode="OBJECT")
try:                                                     # (Blender 5 keeps the curves in the action's layers)
    curves = action.fcurves
except AttributeError:
    curves = [fc for ly in action.layers for st in ly.strips for cb in st.channelbags for fc in cb.fcurves]
for fc in curves:
    for kp in fc.keyframe_points:
        kp.interpolation = "LINEAR"

me.calc_loop_triangles()
print("triangles", len(me.loop_triangles), "vertices", len(me.vertices), "bones", len(arm.bones))
path = os.path.join(OUT, "villager.glb")
bpy.ops.export_scene.gltf(filepath=path, export_animations=True, export_skins=True, export_vertex_color="MATERIAL", export_frame_range=True)
print("wrote", path)
