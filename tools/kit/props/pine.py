"""TREE1 (28 Dec 2026): the stone pine's needles, from Adam's own sprigs. Trunk and limbs stay those of trees.py (stone_pine.gltf is not touched), and so do the places of the 67 clumps.
From the repo root: python3 tools/kit/props/pine.py godot/kit/props/trees_pine2 godot/data/pine_crowns.json   (first pine_tex.py; no Blender needed). Notes: TREES.md.
Writes pine2.glb (Leaves, LeavesFar) and the table of the three crowns: where each clump stands in each of them, how big, turned how far, how light. The shader (pine_needles.gdshader) reads it."""
import sys, os, json, math, struct, types, numpy as np
sys.modules['bpy'] = types.ModuleType('bpy')                         # trees.py is only asked for its numbers here
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); import trees
from trees import V, unit
UP = V(0, 0, 1); GA = math.pi * (3 - 5 ** .5)
TIPS, BROAD, TUFT, BROWN, FRESH = [0, 1, 2, 3], [4, 5, 6, 7], [8, 9], 10, 11

class Leaves:
    def __init__(s, cells): s.c = cells; s.v = []; s.n = []; s.u = []; s.t = []; s.id = []; s.f = []
    def card(s, foot, d, x, h, cell, cid, dome, tint=1., flip=False, bend=0., seg=1, warm=0.):
        """a card standing on `foot` along d, x = its width, h = height in metres; bend: how far it leans over at the top"""
        c = s.c[cell]; w = h * c['wide']; u0, v0, u1, v1 = c['uv']; n = unit(np.cross(x, d)); b = len(s.v); fx = c['foot'] if not flip else 1 - c['foot']
        for j in range(seg + 1):
            t = j / seg; p = foot + d * h * t + n * bend * h * t * t
            for k in (0, 1):
                q = p + x * w * (k - fx); s.v.append(q); s.u.append((u0 + (u1 - u0) * (k if not flip else 1 - k), v1 + (v0 - v1) * t)); s.n.append(dome(q)); s.t.append((tint * (1 + warm), tint, tint * (1 - warm))); s.id.append(cid)
        for j in range(seg): a = b + 2 * j; s.f += [[a, a + 1, a + 3], [a, a + 3, a + 2]]
    def tuft(s, mid, d, size, cell, cid, dome, roll, tint=1., warm=0.):
        """a tuft seen from its tip: a card lying across d"""
        x = unit(np.cross(d, V(math.cos(roll), math.sin(roll), .3))); y = np.cross(d, x); s.card(mid - y * size * .5, y, x, size, cell, cid, dome, tint, warm=warm)

def crown(cells, puffs, ctr, seed, far=False):
    r = np.random.RandomState(seed); L = Leaves(cells); R = 4.45
    for i, (px, py, pz, _) in enumerate(puffs):
        c = V(px, py, pz); top = i < 52; o = unit(c - ctr); ax = unit(o * .55 + UP * .75); out = math.hypot(px, py) / R; foot = c - ax * .42
        side = unit(np.cross(ax, V(math.cos(i), math.sin(i), .2))); fro = np.cross(ax, side)
        def dome(q, foot=foot, o=o): return unit(unit(q - foot + UP * .1) * .8 + o * .5 + UP * .45)
        g = r.uniform(.93, 1.07); a0 = r.uniform(0, 6.3)
        # broad clumps leaning out like petals, one upright in the middle
        n = (4 if far else 5) if top else (3 if far else 4)
        for k in range(n):
            a = a0 + 2 * math.pi * k / n + r.uniform(-.25, .25); rad = side * math.cos(a) + fro * math.sin(a); lean = r.uniform(.75, 1.15)
            d = unit(ax + rad * lean); x = unit(np.cross(d, rad)) * (1 if r.rand() < .5 else -1); cell = BROAD[r.choice(4, p=[.36, .27, .27, .10])]
            L.card(foot + rad * .05, d, x, r.uniform(1.18, 1.42) * (1.12 if far else 1), cell, i, dome, g * r.uniform(.94, 1.05), r.rand() < .5, r.uniform(-.16, .02), 1 if far else 2)
        a = r.uniform(0, 6.3); x = unit(side * math.cos(a) + fro * math.sin(a)); L.card(foot, unit(ax + r.normal(0, .1, 3)), x, 1.3 if top else 1.05, BROAD[r.randint(3)], i, dome, g)
        # tufts on the outside of the clump, as one sees them from above
        n = (1 if far else 3) if top else (0 if far else 1)
        for k in range(n):
            a = a0 + .6 + GA * k; q = r.uniform(.25, .9); rad = side * math.cos(a) + fro * math.sin(a); d = unit(ax + rad * q)
            L.tuft(foot + d * r.uniform(.85, 1.05), d, r.uniform(.7, .95) * (1.35 if far else 1), TUFT[int(r.rand() < .3)], i, dome, r.uniform(0, 6.3), g * r.uniform(.9, 1.05))
        # the rim of the crown: single tips, reaching out and up
        if out > .72 and top:
            h = unit(V(px, py, 0))
            for k in range(2 if far else 4):
                d = unit(h + UP * r.uniform(.25, 1.0) + np.cross(UP, h) * r.uniform(-.8, .8)); x = unit(np.cross(d, UP + r.normal(0, .5, 3))); fresh = r.rand() < .22
                L.card(foot + d * r.uniform(.35, .55), d, x, r.uniform(.8, 1.0) * (1.2 if far else 1), FRESH if fresh else TIPS[r.randint(4)], i, dome, g * 1.03, r.rand() < .5)
        elif top and r.rand() < .45 and not far:                    # a light young shoot here and there on top
            d = unit(ax + r.normal(0, .25, 3)); L.card(foot + d * .5, d, side, .85, FRESH, i, dome, g)
        if i in (9, 23, 38, 47, 58) and not far:                    # the old brown sprig: five in a crown, low on a clump
            h = unit(V(px, py, .01)); d = unit(h + UP * .15); L.card(foot + d * .2, d, unit(np.cross(d, UP)), 1.05, BROWN, i, dome, .85)
    return L

def crowns(puffs, r):
    """three crowns: [x, y, z, size, turn, light, warm] for each clump. The first is today's, a little loosened."""
    out = []
    for v in range(3):
        n = 52; gone = set(); amp = [.10, .30, .34][v]
        while len(gone) < [3, 5, 5][v]:                              # a few thin places, none in the very middle, no two side by side
            i = r.randint(6, n)
            if all(np.linalg.norm(np.array(puffs[i][:2]) - puffs[j][:2]) > 1.6 for j in gone): gone.add(i)
        rows = []
        for i, (x, y, z, _) in enumerate(puffs):
            d = r.normal(0, amp, 3) * V(1, 1, .55); k = r.uniform(.86, 1.12) if i < n else r.uniform(.8, 1.05); w = [0, 2.2, 4.1][v]   # the whole crown turned on the limbs
            rows.append([x * math.cos(w) - y * math.sin(w) + d[0], x * math.sin(w) + y * math.cos(w) + d[1], z + d[2], 0. if i in gone else k, w + r.uniform(-.4, .4), 1., r.uniform(-.05, .06)])
        out.append(rows)
    return out

def shade(S, X, k): 
    t = types.SimpleNamespace(puffs=[p for p in S]); return trees.Tree.occ(t, X, k)

def glb(path, parts):
    acc, views, blob, meshes, nodes = [], [], b'', [], []
    def add(a, ct, ty, tgt, norm=False):
        nonlocal blob
        a = np.ascontiguousarray(a); blob += b'\0' * (-len(blob) % 4); views.append(dict(buffer=0, byteOffset=len(blob), byteLength=a.nbytes, target=tgt)); blob += a.tobytes(); q = dict(bufferView=len(views) - 1, componentType=ct, count=len(a), type=ty)
        if norm: q['normalized'] = True
        if ty == 'VEC3' and tgt == 34962 and ct == 5126: q.update(min=[float(v) for v in a.min(0)], max=[float(v) for v in a.max(0)])
        acc.append(q); return len(acc) - 1
    yup = lambda a: np.c_[a[:, 0], a[:, 2], -a[:, 1]].astype(np.float32)
    for nm, L, col in parts:
        at = dict(POSITION=add(yup(np.array(L.v)), 5126, 'VEC3', 34962), NORMAL=add(yup(np.array(L.n)), 5126, 'VEC3', 34962), TEXCOORD_0=add(np.array(L.u, np.float32), 5126, 'VEC2', 34962),
                  COLOR_0=add(np.round(np.c_[np.clip(col, 0, 1), np.array(L.id) / 255.] * 65535).astype(np.uint16), 5123, 'VEC4', 34962, True))
        meshes.append(dict(name=nm, primitives=[dict(attributes=at, indices=add(np.array(L.f, np.uint16).ravel(), 5123, 'SCALAR', 34963))])); nodes.append(dict(name=nm, mesh=len(meshes) - 1))
    blob += b'\0' * (-len(blob) % 4)
    js = json.dumps(dict(asset=dict(version='2.0', generator='tools/kit/props/pine.py'), scene=0, scenes=[dict(nodes=list(range(len(nodes))))], nodes=nodes, meshes=meshes, accessors=acc, bufferViews=views, buffers=[dict(byteLength=len(blob))])).encode(); js += b' ' * (-len(js) % 4)
    open(path, 'wb').write(struct.pack('<III', 0x46546C67, 2, 28 + len(js) + len(blob)) + struct.pack('<II', len(js), 0x4E4F534A) + js + struct.pack('<II', len(blob), 0x004E4942) + blob)

if __name__ == '__main__':
    out, table = sys.argv[1:3]; cells = json.load(open(HERE + '/pine_needles.json')); t, _ = trees.stone_pine(); P = [tuple(float(v) for v in p) for p in t.puffs]; ctr = t.centre
    C = crowns(P, np.random.RandomState(28)); parts = []; norm = None
    for nm, far in (('Leaves', False), ('LeavesFar', True)):
        L = crown(cells, P, ctr, 5, far); X = np.array(L.v); o = shade(P, X, .62)
        if norm is None: norm = np.percentile(o, [4, 96])
        o = np.clip((o - norm[0]) / (norm[1] - norm[0]), 0, 1); foot = np.array([P[i][:3] for i in L.id]) - ctr * 0; h = np.clip((np.linalg.norm(X - foot + V(0, 0, .3), axis=1)) / 1.35, 0, 1)
        c = (.16 + .84 * o ** 1.2) * (.26 + .78 * h ** 1.5); parts.append((nm, L, c[:, None] * np.array(L.t) / 1.15)); print(nm, len(L.f), 'triangles', len(L.f) // 2, 'squares', len(L.v), 'points')
    base = shade(P, np.array([p[:3] for p in P]) + V(0, 0, .5), .62)
    for v in C:
        S = [(q[0], q[1], q[2], p[3]) for q, p in zip(v, P) if q[3] > 0]; now = shade(S, np.array([q[:3] for q in v]) + V(0, 0, .5), .62)
        for q, a, b in zip(v, now, base): q[5] = float(np.clip((.3 + a) / (.3 + b), .75, 1.3))
    glb(out + '/pine2.glb', parts); yup = lambda q: [round(q[0], 3), round(q[2], 3), round(-q[1], 3)]
    json.dump(dict(about="TREE1 (28 Dec 2026), written by tools/kit/props/pine.py: the 67 clumps of the stone pine (home: where the model has them) and three crowns made of them: [across, up, along (metres), size (0: left out, a thin place), turn (radians), light, warm].",
                   home=[yup(p) for p in P], crowns=[[yup(q) + [round(x, 3) for x in q[3:]] for q in v] for v in C]), open(table, 'w'), separators=(',', ':'))
