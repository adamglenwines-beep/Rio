"""K1 (roofs and shadows run, 17 Dec 2026): eight sea rocks for Cala del Ceppo, made the same way as the test town's
rocks (rock() in tools/look_test/asset3.py on branch test/cala-sea): a subdivided cube pushed out to the nearest of
17 random cutting planes, a little noise, vertex colour lighter on top and darker in the cracks, sharp edges split.
Each rock is its own small model, about 1 m across (scaled in the game), so it can be used again and again.
Run: python3 tools/kit/rocks/sea_rocks.py   (needs bpy: pip install bpy)
Writes godot/kit/props/rocks/sea_rock_1.glb .. sea_rock_8.glb."""
import math, random, os
import bpy
from mathutils import Vector, noise

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "..", "godot", "kit", "props", "rocks")
N = 6                       # cube subdivisions per face: 6 x 6 x 6 faces x 2 = 432 triangles a rock


def cube(n):
    v = []; f = []; idx = {}
    def vi(p):
        k = tuple(round(q, 4) for q in p)
        if k not in idx:
            idx[k] = len(v); v.append(p)
        return idx[k]
    for ax in range(3):
        for s in (-1, 1):
            for i in range(n):
                for j in range(n):
                    q = []
                    for a, b in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)):
                        p = [0, 0, 0]; p[ax] = s; p[(ax + 1) % 3] = -1 + 2 * a / n; p[(ax + 2) % 3] = -1 + 2 * b / n
                        q.append(vi(tuple(p)))
                    f.append(q if s > 0 else q[::-1])
    return v, f


def rock(seed):
    random.seed(seed)
    CV, CF = cube(N)
    PL = []
    for i in range(17):
        n_ = Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(0, 1))).normalized()
        PL.append((n_, random.uniform(.62, 1.0)))
    off = Vector((random.random() * 40, random.random() * 40, 0))
    # flatter and wider than tall, as sea-worn rocks are; the base reaches well down so it sits in the floor
    dim = Vector((random.uniform(.62, .85), random.uniform(.42, .62), random.uniform(.40, .58)))
    t = random.uniform(.72, 1.0); w = random.uniform(-.05, .05)
    V = []; C = []
    for q in CV:
        q = Vector(q).normalized()
        r = min(d_ / max(q.dot(n_), .05) for n_, d_ in PL); r = min(r, 1.25)
        r *= 1 + .07 * noise.noise(q * 3.1 + off) + .035 * noise.noise(q * 8 + off)
        p = Vector((q.x * r * dim.x, q.y * r * dim.y, q.z * r * dim.z))
        V.append(p)
        up = max(0.0, min(1.0, 0.5 + q.z * 0.7))
        c = t * (1 + .25 * noise.noise(q * 2 + off)) * (0.62 + 0.45 * up)
        C.append((c + w * .5, c, c - w))
    # rest it: the lowest point at z = -0.25 of its height below 0 (the game sinks it into the sea floor further)
    zmin = min(p.z for p in V)
    V = [Vector((p.x, p.y, p.z - zmin)) for p in V]
    return V, CF, C


bpy.ops.wm.read_factory_settings(use_empty=True)
os.makedirs(OUT, exist_ok=True)
for k in range(8):
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob)
    V, F, C = rock(500 + k * 37)
    me = bpy.data.meshes.new("SeaRock%d" % (k + 1))
    me.from_pydata([tuple(v) for v in V], [], F)
    mat = bpy.data.materials.new("SeaRock")
    me.materials.append(mat)
    ca = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    ca.data.foreach_set("color", [x for c in C for x in (*c, 1)])
    me.color_attributes.active_color = ca
    me.color_attributes.render_color_index = 0
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    ob = bpy.data.objects.new("SeaRock%d" % (k + 1), me)
    bpy.context.scene.collection.objects.link(ob)
    es = ob.modifiers.new("e", "EDGE_SPLIT"); es.split_angle = math.radians(38)
    ob.select_set(True)
    path = os.path.join(OUT, "sea_rock_%d.glb" % (k + 1))
    bpy.ops.export_scene.gltf(filepath=path, export_apply=True, export_vertex_color="ACTIVE", use_selection=True)
    me.calc_loop_triangles()
    print("wrote", path, len(me.loop_triangles), "triangles")
