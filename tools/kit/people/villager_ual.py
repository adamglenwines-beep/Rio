"""V1, second try (18 Dec 2026): the test villager on the skeleton of Quaternius' Universal Animation Library (CC0; the two
zips Adam supplied), so every animation of the library fits him. A 1920s Ligurian fisherman, as in villager.py: collarless
off-white shirt with the sleeves rolled, dark waistcoat, red wool sash, dark trousers rolled to the calf, dark shoes, red
wool cap. Modelled in the library's T-pose on its own joints, one material (colours in the vertex colours), scaled from the
mannequin's 1.83 m to about 1.70 m.
Run: python3 tools/kit/people/villager_ual.py <path to UAL1_Standard.glb>   (needs bpy)
Writes godot/kit/people/test/villager.glb (with the animations listed in KEEP)."""
import math, os, sys
import bpy, bmesh
from mathutils import Vector

UAL = sys.argv[-1]
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "..", "godot", "kit", "people", "test")
os.makedirs(OUT, exist_ok=True)
KEEP = ["Walk_Loop", "Walk_Formal_Loop", "Idle_Loop", "Idle_Talking_Loop", "Sitting_Idle_Loop", "PickUp_Table", "Push_Loop"]
HEIGHT = 1.70

SKIN = (0.70, 0.50, 0.38)
SHIRT = (0.86, 0.83, 0.76)
VEST = (0.20, 0.19, 0.20)
SASH = (0.62, 0.14, 0.10)
TROUSERS = (0.24, 0.25, 0.30)
SHOE = (0.12, 0.09, 0.07)
CAP = (0.58, 0.13, 0.10)
HAIR = (0.13, 0.10, 0.08)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=UAL)
rig = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
for o in list(bpy.data.objects):
    if o.type == "MESH":
        bpy.data.objects.remove(o)
for a in list(bpy.data.actions):
    if a.name not in KEEP:
        bpy.data.actions.remove(a)
J = {b.name: (rig.matrix_world @ b.head_local, rig.matrix_world @ b.tail_local) for b in rig.data.bones}
def H(n): return J[n][0]
def T(n): return J[n][1]

bm = bmesh.new()
col = bm.loops.layers.color.new("Col")
dl = bm.verts.layers.deform.verify()
groups = []
def gi(n):
    if n not in groups:
        groups.append(n)
    return groups.index(n)


def add(verts, faces, colour, weights):
    """weights: a bone name, or a function of the point giving {bone: weight}"""
    vs = [bm.verts.new(v) for v in verts]
    for v in vs:
        w = {weights: 1.0} if isinstance(weights, str) else weights(v.co)
        for b, x in w.items():
            if x > 0:
                v[dl][gi(b)] = x
    for f in faces:
        try:
            face = bm.faces.new([vs[i] for i in f])
        except ValueError:
            continue
        for l in face.loops:
            l[col] = (*colour, 1.0)


def limb(p0, p1, r0, r1, colour, weights, seg=8, rings=2, cap0=True, cap1=True, flat=1.0):
    """a tapered tube from p0 to p1 (any direction); flat squashes it front to back (y)"""
    ax = (p1 - p0).normalized()
    up = Vector((0, 0, 1)) if abs(ax.z) < 0.9 else Vector((1, 0, 0))
    u = ax.cross(up).normalized()
    v = ax.cross(u).normalized()
    verts, faces = [], []
    for k in range(rings + 1):
        t = k / rings
        c = p0.lerp(p1, t)
        r = r0 + (r1 - r0) * t
        for i in range(seg):
            a = 2 * math.pi * i / seg
            d = u * math.cos(a) + v * math.sin(a)
            d.y *= flat
            verts.append(c + d * r)
    for k in range(rings):
        for i in range(seg):
            j = (i + 1) % seg
            faces.append([k * seg + i, k * seg + j, (k + 1) * seg + j, (k + 1) * seg + i])
    if cap0:
        verts.append(p0.copy()); ci = len(verts) - 1
        faces += [[ci, (i + 1) % seg, i] for i in range(seg)]
    if cap1:
        verts.append(p1.copy()); ci = len(verts) - 1
        faces += [[ci, rings * seg + i, rings * seg + (i + 1) % seg] for i in range(seg)]
    add(verts, faces, colour, weights)


def ball(c, r, colour, weights, seg=10, rings=6, sx=1.0, sy=1.0, sz=1.0, zmin=-1.0):
    verts, faces = [], []
    for k in range(rings + 1):
        ph = -math.pi / 2 + math.pi * k / rings
        z = max(math.sin(ph), zmin)
        rr = math.cos(ph)
        for i in range(seg):
            a = 2 * math.pi * i / seg
            verts.append(Vector((c.x + math.cos(a) * rr * r * sx, c.y + math.sin(a) * rr * r * sy, c.z + z * r * sz)))
    for k in range(rings):
        for i in range(seg):
            j = (i + 1) % seg
            faces.append([k * seg + i, k * seg + j, (k + 1) * seg + j, (k + 1) * seg + i])
    add(verts, faces, colour, weights)


def blend(a, b, p0, p1):
    """weights that go from bone a at p0 to bone b at p1 (soft joints)"""
    def f(co):
        d = p1 - p0
        t = max(0.0, min(1.0, (co - p0).dot(d) / max(d.length_squared, 1e-6)))
        return {a: 1.0 - t, b: t}
    return f


for s in ("l", "r"):
    hip, knee, ankle = H("thigh_" + s), H("calf_" + s), H("foot_" + s)
    toe = H("ball_" + s)
    # legs: trousers to below the knee, rolled; a bare shin; a shoe
    limb(hip + Vector((0, 0, 0.03)), knee, 0.082, 0.066, TROUSERS, "thigh_" + s, rings=2)
    roll = knee.lerp(ankle, 0.42)
    limb(knee + Vector((0, 0, 0.04)), roll, 0.068, 0.060, TROUSERS, blend("thigh_" + s, "calf_" + s, knee + Vector((0, 0, 0.05)), knee - Vector((0, 0, 0.05))), rings=2, cap1=False)
    limb(roll + Vector((0, 0, 0.02)), roll - Vector((0, 0, 0.03)), 0.067, 0.067, TROUSERS, "calf_" + s, cap0=False)
    limb(roll, ankle + Vector((0, 0, 0.02)), 0.050, 0.040, SKIN, "calf_" + s, seg=6, rings=1)
    sh0 = Vector((ankle.x, ankle.y + 0.05, 0.045))
    limb(sh0, Vector((toe.x, toe.y - 0.06, 0.04)), 0.055, 0.045, SHOE, "foot_" + s, seg=6, rings=1, flat=1.0)
    # arms (T-pose, along x): a shirt sleeve rolled above the elbow, a bare forearm, a hand
    sho, elb, wri = H("upperarm_" + s), H("lowerarm_" + s), H("hand_" + s)
    limb(sho, elb.lerp(sho, 0.12), 0.062, 0.052, SHIRT, "upperarm_" + s, rings=2)
    limb(elb.lerp(sho, 0.16), elb.lerp(sho, 0.06), 0.060, 0.060, SHIRT, "upperarm_" + s)
    limb(elb.lerp(sho, 0.10), wri, 0.044, 0.034, SKIN, blend("upperarm_" + s, "lowerarm_" + s, elb.lerp(sho, 0.1), elb.lerp(wri, 0.1)), seg=6, rings=3)
    ball(wri + (wri - elb).normalized() * 0.05, 0.045, SKIN, "hand_" + s, seg=6, rings=4, sx=1.3, sz=0.7)
pel, sp1, sp2, sp3, nk, hd = H("pelvis"), H("spine_01"), H("spine_02"), H("spine_03"), H("neck_01"), H("Head")
def torso(co):
    z = co.z
    if z < sp1.z:
        return {"pelvis": 1.0}
    if z < sp2.z:
        t = (z - sp1.z) / (sp2.z - sp1.z)
        return {"spine_01": 1 - t, "spine_02": t}
    if z < sp3.z:
        t = (z - sp2.z) / (sp3.z - sp2.z)
        return {"spine_02": 1 - t, "spine_03": t}
    return {"spine_03": 1.0}
limb(Vector((0, 0, 0.86)), Vector((0, 0, 1.06)), 0.165, 0.160, TROUSERS, torso, rings=2, flat=0.72)        # seat
limb(Vector((0, 0, 1.04)), Vector((0, 0, 1.15)), 0.168, 0.165, SASH, torso, cap0=False, cap1=False, flat=0.74)
limb(Vector((0, 0, 1.13)), Vector((0, 0, 1.47)), 0.165, 0.185, SHIRT, torso, rings=3, flat=0.70)
limb(Vector((0, 0, 1.14)), Vector((0, 0, 1.43)), 0.173, 0.191, VEST, torso, rings=3, cap0=False, cap1=False, flat=0.72)
limb(Vector((0, 0, 1.45)), Vector((0, 0, 1.50)), 0.188, 0.07, SHIRT, "spine_03", cap0=False, flat=0.70)       # shoulders
limb(Vector((0, 0, 1.47)), Vector((0, -0.005, 1.585)), 0.052, 0.050, SKIN, blend("neck_01", "Head", nk, hd), seg=6, rings=2)
c = Vector((0, -0.01, 1.665))
ball(c, 0.105, SKIN, "Head", seg=10, rings=7, sz=1.15, sy=0.95)
ball(c + Vector((0, 0.035, 0.015)), 0.104, HAIR, "Head", seg=8, rings=5, sy=0.85, zmin=-0.2)
ball(c + Vector((0, -0.105, 0.0)), 0.022, SKIN, "Head", seg=6, rings=3)                                       # nose (the front is -y)
limb(c + Vector((0, 0.005, 0.055)), c + Vector((0, 0.01, 0.125)), 0.11, 0.09, CAP, "Head", seg=10, rings=1)    # the red cap
ball(c + Vector((0, 0.08, 0.125)), 0.065, CAP, "Head", seg=8, rings=4, sz=0.8)                               # its slouch to the back

me = bpy.data.meshes.new("Villager")
bm.to_mesh(me)
bm.free()
ob = bpy.data.objects.new("Villager", me)
bpy.context.scene.collection.objects.link(ob)
for g in groups:
    ob.vertex_groups.new(name=g)
for p in me.polygons:
    p.use_smooth = True
mat = bpy.data.materials.new("Villager")
mat.use_nodes = True
nt = mat.node_tree
bsdf = nt.nodes.get("Principled BSDF")
vc = nt.nodes.new("ShaderNodeVertexColor")
vc.layer_name = "Col"
nt.links.new(vc.outputs["Color"], bsdf.inputs["Base Color"])
bsdf.inputs["Roughness"].default_value = 0.9
me.materials.append(mat)
ob.parent = rig
m = ob.modifiers.new("Rig", "ARMATURE")
m.object = rig
k = HEIGHT / 1.83
rig.scale = rig.scale * k
if rig.animation_data:
    rig.animation_data.action = bpy.data.actions.get("Walk_Loop")
me.calc_loop_triangles()
print("triangles", len(me.loop_triangles), "vertices", len(me.vertices), "bones", len(rig.data.bones), "animations", [a.name for a in bpy.data.actions])
path = os.path.join(OUT, "villager.glb")
bpy.ops.export_scene.gltf(filepath=path, export_animations=True, export_animation_mode="ACTIONS", export_skins=True,
	export_vertex_color="MATERIAL", export_apply=False)
print("wrote", path)
