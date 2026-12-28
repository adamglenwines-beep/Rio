"""TREE1, round 2 (29 Dec 2026): the stone pine's crown out of whole boughs (pine_tex2.py) in place of single sprigs. Trunk, the places of the 67 clumps and the three crowns
(godot/data/pine_crowns.json) are those of round 1. A clump is a cushion: bulging boughs lie on it like tiles, a few stand upright in it, flat below; light on top, dark at its foot.
From the repo root: python3 tools/kit/props/pine2.py godot/kit/props/trees_pine3   (first pine_tex2.py; no Blender needed). Notes: TREES.md."""
import sys, math, types, numpy as np
import pine
from pine import trees, V, unit, UP, GA, Leaves
E = .004                                                             # a hair inside the cell
CELLS = [dict(uv=[(i % 4) / 4 + E, (i // 4) / 2 + E, (i % 4 + 1) / 4 - E, (i // 4 + 1) / 2 - E], wide=1.35 if 3 < i < 7 else 1., foot=.5) for i in range(8)]

def tile(L, mid, d, size, cell, cid, dome, roll, tint, warm, bulge=.2):
    """a bough lying across d, its middle pushed out: four triangles"""
    x = unit(np.cross(d, V(math.cos(roll), math.sin(roll), .13))); y = np.cross(d, x); u0, v0, u1, v1 = CELLS[cell]['uv']; b = len(L.v)
    for p, q in ((-.5, -.5), (.5, -.5), (.5, .5), (-.5, .5), (0, 0)):
        z = mid + (x * p + y * q) * size + d * (bulge * size if p == 0 else 0); L.v.append(z); L.n.append(dome(z)); L.u.append((u0 + (u1 - u0) * (p + .5), v1 + (v0 - v1) * (q + .5))); L.t.append((tint * (1 + warm), tint, tint * (1 - warm))); L.id.append(cid)
    L.f += [[b, b + 1, b + 4], [b + 1, b + 2, b + 4], [b + 2, b + 3, b + 4], [b + 3, b, b + 4]]

def crown(puffs, ctr, seed, far):
    r = np.random.RandomState(seed); L = Leaves(CELLS)
    for i, (px, py, pz, _) in enumerate(puffs):
        c = V(px, py, pz); top = i < 52; o = unit(c - ctr); ax = unit(o * .45 + UP * .9); foot = c - UP * .25; g = r.uniform(.93, 1.07)
        def dome(q): return unit(unit((q - foot) * V(.8, .8, 1.3)) * .6 + o * .35 + UP * .55)
        def rough(q, e=None): return unit(dome(q) + e)               # (each bough catches the light a little differently: no smooth cap)
        if top:
            n = 3 if far else 4; a0 = r.uniform(0, 6.3)
            for k in range(n):                                       # one on top, the others round it, leaning outward
                if k == 0: d = unit(ax + r.normal(0, .15, 3)); s = r.uniform(1.0, 1.2); m = c + d * .12 + r.normal(0, .06, 3)
                else: a = a0 + 6.283 * k / (n - 1) + r.normal(0, .25); b = V(math.cos(a), math.sin(a), 0); d = unit(ax + b * r.uniform(.30, 1.0)); s = r.uniform(.9, 1.2); m = c + b * r.uniform(.38, .68) - UP * r.uniform(.0, .20)
                tile(L, m, d, s * (1.25 if far else 1), 3 if r.rand() < .3 else r.randint(3), i, lambda q, e=r.normal(0, .22, 3): rough(q, e), r.uniform(0, 6.3), g * r.uniform(.90, 1.08), r.uniform(-.03, .03), r.uniform(.04, .16))
        n = (4 if far else 11) if top else (2 if far else 4); a0 = r.uniform(0, 6.3)
        for k in range(n):                                           # boughs standing up out of it and leaning outward: tufts against the sky and against the dark
            a = a0 + 6.283 * k / n + r.normal(0, .2); b = V(math.cos(a), math.sin(a), 0); w = r.uniform(.1, .5) if k % 2 else r.uniform(.45, .95); d = unit(UP + b * w + o * .25); x = unit(np.cross(d, b) + b * r.normal(0, .35)); x = unit(x - d * x.dot(d)); s = r.uniform(.8, 1.05) * (1.35 if far else 1)
            L.card(c + b * r.uniform(.05, .45) - UP * r.uniform(-.06, .16) - d * .12 * s, d, x, s, [4, 5, 6, 6][r.randint(4)], i, lambda q, e=r.normal(0, .22, 3): rough(q, e), g * r.uniform(.90, 1.08), r.rand() < .5)
        if i in (9, 23, 38, 47, 58) and not far: h = unit(V(px, py, .01)); d = unit(h + UP * .15); L.card(c + d * .25, d, unit(np.cross(d, UP)), .8, 7, i, dome, .8)
    return L

if __name__ == '__main__':
    t, _ = trees.stone_pine(); P = [tuple(float(v) for v in p) for p in t.puffs]; parts = []; norm = None
    for nm, far in (('Leaves', False), ('LeavesFar', True)):
        L = crown(P, t.centre, 7, far); X = np.array(L.v); o = pine.shade(P, X, .62)
        if norm is None: norm = np.percentile(o, [6, 94])
        o = np.clip((o - norm[0]) / (norm[1] - norm[0]), 0, 1); c0 = np.array([P[i][:3] for i in L.id]); h = np.clip((X[:, 2] - c0[:, 2] + .45) / 1.0, 0, 1)      # dark at the foot of each cushion
        c = (.30 + .70 * o) * (.66 + .34 * h); parts.append((nm, L, c[:, None] * np.array(L.t) / 1.15)); print(nm, len(L.f), 'triangles', len(L.v), 'points')
    pine.glb(sys.argv[1] + '/pine3.glb', parts)
