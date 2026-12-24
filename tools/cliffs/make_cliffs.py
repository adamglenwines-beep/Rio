"""D1 (plots, checks and cliffs run), step 2 of 3: the sea cliffs as solid rock. tools/cliffs/bake.sh runs all three steps.

    python3 tools/cliffs/make_cliffs.py <folder with the .ground files> [island ...] [--look=<json>] [--box=x0,z0,x1,z1/...]

Needs numpy, scipy, Pillow and numba (pip install numba). The ground is taken as a solid. Where it is steep the rock is laid on it: buttresses,
slabs along the beds, ledges, gullies (masses.py), cracks and broken edges (solid.py). The ground as it is drawn gives way under the rock (Isle.into),
so that flat faces and gullies may cut into it; the rules never see that. The skin is laid over a slightly worn down copy of
that rock, evenly over the face itself, so that no piece of it is thinner than its points can carry, and godot/tools/thin_cliffs.gd takes out the
points it can spare. What the points cannot carry goes into two pictures for each island (atlas.py), a dot every 10 cm or so: which way the true
rock looks there, how much open air it sees, and the streaks. Written: <island>.clf, .spots, .cover (two
maps, a byte for each square metre: where the rock covers the ground, and how far the drawn ground sinks there) and <island>_n.webp, _m.webp.
Numbers: godot/data/cliff_look.json solid.
"""
import json
import os
import subprocess
import sys
import time

import numpy as np
from scipy.ndimage import distance_transform_edt, gaussian_filter, grey_closing, grey_dilation, grey_opening, label, map_coordinates, maximum_filter, minimum_filter, spline_filter
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import along  # noqa: E402
import atlas  # noqa: E402
import masses  # noqa: E402
import scans  # noqa: E402
import solid  # noqa: E402

SINK = 24.0                                                          # the ground gives way by at most this under the rock (metres; 255 in the map; field.gdshader)
GODOT = os.path.join(HERE, '..', '..', 'godot')


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def disc(r):
    k = int(np.ceil(r))
    a = np.arange(-k, k + 1)
    return a[:, None] ** 2 + a[None, :] ** 2 <= r * r + 0.1


class Noise3:
    """Smooth random numbers in space, repeating every 32 steps; spread about 1."""
    def __init__(s, seed):
        r = np.random.default_rng(seed)
        g = r.standard_normal((32, 32, 32)).astype(np.float32)
        s.c = spline_filter(g, order=3, mode='grid-wrap')

    def __call__(s, a, b, c):
        a, b, c = np.broadcast_arrays(a, b, c)
        return map_coordinates(s.c, [np.mod(a, 32), np.mod(b, 32), np.mod(c, 32)], order=3, mode='grid-wrap', prefilter=False) * 1.55


class Isle:
    def __init__(s, file, C):
        s.C = C
        raw = np.fromfile(file, '<f4').astype(float)
        s.n = n = int(raw[0])
        s.half, s.cell, s.ax, s.az = raw[1], raw[2], raw[3], raw[4]
        k = n * n
        s.h = raw[5:5 + k].reshape(n, n)
        s.tw = raw[5 + k:5 + 2 * k].reshape(n, n)
        s.sd = raw[5 + 2 * k:5 + 3 * k].reshape(n, n)
        s.name = os.path.basename(file).split('.')[0]
        s.seed = sum(ord(c) * (i + 1) for i, c in enumerate(s.name)) % 1000 + int(C['seed'])
        s.S, s.Q, _ = along.solve(s.h, float(C['shape']['turn']))
        s.S = s.S * float(C['way'].get(s.name, 1.0))
        hs = gaussian_filter(s.h, C['ease'])
        s.hs = spline_filter(hs, order=3)
        gz, gx = np.gradient(gaussian_filter(s.h, max(C['ease'], 1.4)))
        s.cos = 1.0 / np.sqrt(1 + gx * gx + gz * gz)
        s.gx, s.gz = gx, gz
        s.chance = np.random.default_rng(s.seed + 5).standard_normal((4, 32, 32, 32)).astype(np.float32)
        # as cliffs.gd's steepness: over a couple of metres
        e = 1.25
        z, x = np.meshgrid(np.arange(n, dtype=float), np.arange(n, dtype=float), indexing='ij')
        H = lambda dz, dx: map_coordinates(s.h, [z + dz, x + dx], order=1, mode='nearest')
        a, b = H(0, -e) - H(0, e), H(-e, 0) - H(e, 0)
        s.steep = 1.0 - 2 * e / np.sqrt(a * a + b * b + 4 * e * e)
        s.n1, s.n2, s.n3, s.n4 = (Noise3(s.seed + i) for i in range(4))
        # the rock may not rise above the highest ground near it, or it would stand up like a fin at the brow of a sheer face
        s.top = gaussian_filter(maximum_filter(s.h, 11), 0.8)
        # low broken rock at the water, only under real cliffs
        F = C['foot']
        tall = gaussian_filter(maximum_filter(np.where(s.sd > 0, s.h, 0.0), int(2 * F['look'] + 1)), 4.0)
        s.tall = smoothstep(F['under'][0], F['under'][1], tall)
        s.boats = distance_transform_edt(raw[5 + 3 * k:5 + 4 * k].reshape(n, n) < 0.5) * s.cell       # metres to where boats may sail
        # hulls: a smooth line that comes nowhere nearer than the squares where boats may sail
        s.boats = np.minimum(s.boats, gaussian_filter(s.boats, 1.5) - 0.15)
        s.beta = np.radians(C['masses']['lean'][0])
        s.want = s.cover()
        # metres to the last grass and earth beside the rock, in space: it says how thick the rock may be
        z, x = np.nonzero((s.want < 0.35) & (maximum_filter(s.want, 3) >= 0.35) & (s.h > 1.5))
        t = cKDTree(np.stack([x * s.cell - s.half, s.h[z, x], z * s.cell - s.half], 1))
        k = 1.5
        lo = np.array([-s.half, -4.0, -s.half])
        m = (int(2 * s.half / k) + 2, int((s.h.max() + 14.0) / k) + 2, int(2 * s.half / k) + 2)
        i = np.stack(np.meshgrid(*[np.arange(q) for q in m], indexing='ij'), -1).reshape(-1, 3)
        rim = t.query(lo + i * k, distance_upper_bound=25.0)[0]
        # (evened out: its ragged edge would stand as flutes in the rock above and below it, like a curtain)
        rim = np.maximum(gaussian_filter(np.minimum(rim, 25.0).reshape(m), 2.0 / k) - 0.7, 0.0).astype(np.float32)
        s.rim_at, s.rim_step, s.rim = lo, k, rim
        # ---- under the rock the ground gives way (the game draws it lower there: "sink"), so that a flat face and a gully may cut into it
        B = C['shape']
        z, x = np.meshgrid(np.arange(n) * s.cell - s.half, np.arange(n) * s.cell - s.half, indexing='ij')
        d = s.beside(np.stack([x.ravel(), s.h.ravel(), z.ravel()], 1)).reshape(n, n)
        # spikes of the ground, thinner than any rock would stand by itself, are cut off (Gorgona is full of them): no higher than this
        s.level = gaussian_filter(grey_opening(s.h, footprint=disc(B['spike'][0] / s.cell)), 1.0) + B['spike'][1]
        s.into = np.clip((d - B['into'][1]) * B['into'][2], 0.0, B['into'][0]) * smoothstep(0.4, 2.5, s.h) * smoothstep(0.62, 0.8, minimum_filter(s.want, 3))
        s.into = gaussian_filter(s.into, 0.8) * (s.want > 0.55)
        c = np.maximum(s.cos, 0.12)
        s.down = np.maximum(s.into / c, np.where(s.into > 0.3, s.h - s.level + 0.8, 0.0))                 # metres straight down
        # evenly, and from an evened ground: its squares are a metre wide, and where the skin follows them on a steep slope they stand out as flutes
        s.down = np.clip(s.h - gaussian_filter(s.h, 1.8) + gaussian_filter(s.down, 1.8), -0.3, 20.0) * smoothstep(0.0, 0.3, s.into)
        # drawn still a little lower than the skin may be cut, or it would come through between two of the skin's points
        s.sink = np.clip(np.ceil((np.maximum(grey_dilation(s.down, (3, 3)), 0.0) + B['into'][3] / c) * smoothstep(0.0, 0.4, s.into) / SINK * 255.0), 0, 255)
        s.sink = np.maximum(s.sink, np.ceil(s.down / SINK * 255.0))
        s.masses = masses.Masses(s, C['masses'])
        r = np.random.default_rng(s.seed + 12)
        nb = np.concatenate([0.5 + r.uniform(-0.42, 0.42, (64, 64, 2)), r.uniform(-1, 1, (64, 64, 4))], 2)
        s.G = solid.Ground(s.h - s.down, s.hs, s.cos, spline_filter(s.top, order=3), s.want, s.boats, s.sd, s.tall, gx, gz, s.masses.ex, s.masses.ez, s.S,
                           s.half, s.cell, n, rim, lo, k, s.chance, nb, np.where(s.into > 0.3, s.level, 999.0))
        s.M = s.masses.pack()
        low, px = scans.slow(B['scan'])
        s.P = solid.Shape(np.array([B['lip'], B['lip_by'], B['most'], *B['notch'], *B['crown'], B['brow']], float), np.array(B['worn'], float), float(B['chip']),
                          np.array([B['round'], B['soft'], B['slack']], float), np.array(C['masses']['gully'], float), np.array(B['crack'] + B['seam'], float), np.array(B['joint'], float),
                          np.array([F['bays'], *F['out'], *F['high'], *F['block'], F['rough'], F['holes'], *F['tilt'], F['gap'], F['boats'], *F['bare']], float),
                          np.array([F['hull'], F['mast']], float), low, px, 20.0, float(B['by_scan']), float(C['cover']['broken']))

    def beside(s, p):
        """Metres to the last grass or earth beside the rock."""
        return map_coordinates(s.rim, ((p - s.rim_at) / s.rim_step).T, order=1, mode='nearest')

    def free(s, p):
        """How far rock may stand out of the ground at these places, and how far it may be cut into it: as solid.py's "room"."""
        B, F = s.C['shape'], s.C['foot']
        x, y, z = p.T
        d = s.beside(p)
        room = np.minimum(B['lip'] + B['lip_by'] * d, B['most'])
        wild = smoothstep(F['bare'][0], F['bare'][1], s.noise(1, s.at(s.S, x, z) / F['bays'], 2.0, 0.3, True))
        foot = B['notch'][0] + (B['notch'][1] - B['notch'][0]) * wild
        room = np.minimum(room, foot + (B['most'] - foot) * smoothstep(0.0, B['notch'][2], y))
        room = np.minimum(room, B['crown'][0] + B['crown'][1] * np.maximum(s.at(s.top, x, z) - y, 0.0))
        room = np.minimum(room, np.maximum(s.at(s.boats, x, z) - F['hull'] + F['mast'] * np.maximum(y - 2.5, 0.0), 0.1))
        return room, 0.85 * s.at(s.into, x, z)

    def noise(s, k, x, y, z, smooth):
        """The same chance numbers as solid.py's."""
        x, y, z = np.broadcast_arrays(x, y, z)
        fx, fy, fz = np.floor(x), np.floor(y), np.floor(z)
        a, b, c = x - fx, y - fy, z - fz
        if smooth:
            a, b, c = a * a * (3 - 2 * a), b * b * (3 - 2 * b), c * c * (3 - 2 * c)
        i, j, l = fx.astype(int), fy.astype(int), fz.astype(int)
        v = 0.0
        for p in (0, 1):
            for q in (0, 1):
                for r in (0, 1):
                    v = v + s.chance[k][(i + p) & 31, (j + q) & 31, (l + r) & 31] * (a if p else 1 - a) * (b if q else 1 - b) * (c if r else 1 - c)
        return v * 1.7

    # ---- looking things up (x, z in the island's own metres)
    def at(s, grid, x, z, order=1):
        return map_coordinates(grid, [(z + s.half) / s.cell, (x + s.half) / s.cell], order=order, mode='nearest', prefilter=False)

    def ut(s, S, y):
        """Across the beds and along them. The beds lean, and the way they lean drifts slowly from place to place."""
        c, d = np.cos(s.beta), np.sin(s.beta)
        return S * d - y * c, S * c + y * d

    def cover(s):
        """How much of a place is rock, seen from above: 0 none, 1 all."""
        C = s.C
        n = s.n
        z, x = np.meshgrid(np.arange(n) * s.cell - s.half, np.arange(n) * s.cell - s.half, indexing='ij')
        u, t = s.ut(s.S, s.h)
        K = C['cover']
        ragged = s.n2(u / K['patch'][0], t / K['patch'][1], s.Q / 60.0) * K['ragged'] + s.n2(x / 2.6, s.h / 6.0, z / 2.6) * K['ragged'] * 0.35
        w = smoothstep(K['steep'][0], K['steep'][1], s.steep + ragged)
        w[s.h < C['deepest'] - 1.0] = 0.0
        d = distance_transform_edt(s.tw <= 0.02) * s.cell
        free = smoothstep(K['terrace_clear'], K['terrace_clear'] + 1.5, d)
        w = np.maximum(w, grey_closing(w, footprint=disc(K['least'][2]))) * free     # no windows of grass in the middle of a face
        # no crumbs and no thin rings: only rock at least a few metres across
        k = grey_opening(w, footprint=disc(K['least'][0]))
        lab, many = label(k > 0.4)
        if many:
            size = np.bincount(lab.ravel())
            size[0] = 0
            k[(size[lab] < K['least'][1]) & (lab > 0)] = 0.0
        w = np.minimum(w, k)
        s.inland = gaussian_filter(np.minimum(distance_transform_edt(w > 0.5) * s.cell, 12.0), 0.8)   # metres in from the rock's edge
        w = gaussian_filter(w, 1.1)                                  # it fades over a few metres, so that its edge can go under the grass
        w[s.tw > 0.02] = 0.0
        # and the low rock in front of the cliffs' feet
        F = C['foot']
        far = F['out'][1] + 2.0
        return np.maximum(w, smoothstep(-far - 1.0, -far, s.sd) * smoothstep(3.0, 1.5, s.sd) * smoothstep(0.02, 0.3, s.tall))

def loose(F, gx, gy, gz, h, step, out=None):
    """Rock that hangs on the wall by no more than a thread (as a slab does where the ground is a needle). What lies more than 0.45 m inside the
    rock is taken for itself; pieces of it that never reach the ground's own inside come off. Without out: the places of those pieces. With
    out (the places found in all squares): they are taken out of the numbers."""
    if out is None:
        core = F > 0.45
        part, many = label(core)
        holds = np.zeros(many + 1, bool)
        holds[np.unique(part[gy[None, :, None] < h[:, None, :] - 3.0])] = True
        for q in (part[0], part[-1], part[:, :, 0], part[:, :, -1]):   # it goes on outside: another square knows better
            holds[np.unique(q)] = True
        holds[0] = True
        i, j, k = np.nonzero(~holds[part])
        return np.c_[gx[i], gy[j], gz[k]]
    ii = np.round((out - np.array([gx[0], gy[0], gz[0]])) / step).astype(int)
    ii = ii[((ii >= 0) & (ii < np.array(F.shape))).all(1)]
    if len(ii):
        m = np.ones(F.shape, bool)
        m[tuple(ii.T)] = False
        d = distance_transform_edt(m) * step
        F = np.where((d < 1.0) & (F > 0.0), -0.3, F).astype(np.float32)
    return F


def nets(I, x0, z0, size, step, off=None):
    """The skin of the solid in one square: points, triangles, and the lattice of numbers it was laid by. The squares share their edges to
    the last digit."""
    C = I.C
    m = int(round(size / step))
    o = int(np.ceil(7.0 / step))                                     # so much more is worked out all round: the open air is looked for in it
    gx = x0 + (np.arange(m + 1 + 2 * o) - o) * step
    gz = z0 + (np.arange(m + 1 + 2 * o) - o) * step
    X, Z = np.meshgrid(gx, gz, indexing='ij')
    w = I.at(I.want, X.ravel(), Z.ravel()).reshape(X.shape)
    h = I.at(I.h, X.ravel(), Z.ravel()).reshape(X.shape)
    use = w > 0.02
    mid = slice(o - 1, o + m + 2)
    if not use[mid, mid].any() or h[mid, mid][use[mid, mid]].max() < C['deepest']:
        return None
    lo = max(np.floor((h[use].min() - 3.0) / step) * step, np.floor(C['deepest'] / step) * step)
    hi = h[use].max() + 6.0
    gy = lo + np.arange(int(np.ceil((hi - lo) / step)) + 2) * step
    F = solid.lattice(I.G, I.M, I.P, gx, gy, gz, use, 2.0)
    F = gaussian_filter(F, C['worn'] / step, mode='nearest', truncate=3.5)
    if off is None:
        return loose(F, gx, gy, gz, h, step)
    F = loose(F, gx, gy, gz, h, step, off)
    G0 = np.array([gx[0], gy[0], gz[0]])
    big = F
    F, use = F[mid][:, :, mid], use[mid, mid]
    G = np.array([gx[o - 1], gy[0], gz[o - 1]])
    whole = use[:-1, :-1] & use[1:, :-1] & use[:-1, 1:] & use[1:, 1:]  # no rock wanted: nothing to lay a skin on
    s = F > 0
    # one point in every small cube the surface goes through, in the middle of where it cuts the cube's edges
    shape = tuple(q - 1 for q in F.shape)
    add, cnt = np.zeros((np.prod(shape), 3)), np.zeros(np.prod(shape))
    cuts = []
    for ax, (e1, e2) in ((0, (1, 2)), (1, (2, 0)), (2, (0, 1))):
        d = [0, 0, 0]
        d[ax] = 1
        f0 = F[tuple(slice(0, F.shape[q] - d[q]) for q in range(3))]
        f1 = F[tuple(slice(d[q], F.shape[q]) for q in range(3))]
        ii = np.stack(np.nonzero((f0 > 0) != (f1 > 0)), 1)
        a0, a1 = f0[tuple(ii.T)], f1[tuple(ii.T)]
        q = ii.astype(float)
        q[:, ax] += a0 / (a0 - a1)
        for b1 in (0, -1):
            for b2 in (0, -1):
                c = ii.copy()
                c[:, e1] += b1
                c[:, e2] += b2
                ok = ((c >= 0) & (c < np.array(shape))).all(1)
                k = np.ravel_multi_index(tuple(c[ok].T), shape)
                for t in range(3):
                    add[:, t] += np.bincount(k, q[ok, t], len(cnt))
                cnt += np.bincount(k, minlength=len(cnt))
        cuts.append((ax, e1, e2, ii, a0 > 0))
    has = (cnt.reshape(shape) > 0) & whole[:, None, :]
    number = np.full(shape, -1)
    number[has] = np.arange(has.sum())
    k = np.nonzero(has.ravel())[0]
    pos = G + add[k] / cnt[k][:, None] * step
    quads = []
    # every edge of the lattice that the surface cuts gives one four-sided piece between the four cubes round it
    for ax, e1, e2, ii, side in cuts:
        ok = np.ones(len(ii), bool)
        for q in range(3):
            if q == 1:
                ok &= (ii[:, q] >= (0 if q == ax else 1)) & (ii[:, q] < F.shape[q] - 1)
            else:
                ok &= (ii[:, q] >= 1) & (ii[:, q] < m + 1)          # the last row belongs to the next square
        ii, side = ii[ok], side[ok]
        off = np.zeros((4, 3), int)
        off[1, e1] = off[2, e1] = off[2, e2] = off[3, e2] = -1
        v = np.stack([number[tuple((ii + t).T)] for t in off], 1)
        v[~side] = v[~side][:, ::-1]
        quads.append(v)
    q = np.concatenate(quads)
    q = q[(q >= 0).all(1)]
    if len(q):
        q = no_crumbs(q, pos, (x0, x0 + size, z0, z0 + size), step, C['cover']['least'][1])
    if len(q) == 0:
        return None
    keep = np.unique(q)
    new = np.full(len(pos), -1)
    new[keep] = np.arange(len(keep))
    pos, q = pos[keep], new[q]
    # settle the points on the surface itself, then out of the ground wherever it would show through
    n = solid.slope(big, G0, step, pos, 0.5 * step)
    for _ in range(2):
        f = np.array([solid.tri(big, G0, step, *p) for p in pos])
        e = 0.25 * step
        up = np.array([solid.tri(big, G0, step, *p) for p in pos + n * e])
        k = np.clip((f - up) / e, 0.3, 2.0)
        pos = pos + n * np.clip(f / k, -0.4 * step, 0.4 * step)[:, None]
    x, y, z = pos.T
    w = smoothstep(0.35, 0.8, I.at(I.want, x, z))
    g = np.array([solid.ground(I.G, a, b) for a, b in zip(x, z)])
    c = np.maximum(I.at(I.cos, x, z), 0.1)
    pos = pos + n * np.clip(((g - y) * c + 0.2) * w, 0.0, 1.2)[:, None]
    # of the two ways across a four-sided piece, the shorter one
    d0 = ((pos[q[:, 0]] - pos[q[:, 2]]) ** 2).sum(1)
    d1 = ((pos[q[:, 1]] - pos[q[:, 3]]) ** 2).sum(1)
    t = np.where((d0 < d1)[:, None], np.c_[q[:, 0], q[:, 1], q[:, 2], q[:, 0], q[:, 2], q[:, 3]], np.c_[q[:, 0], q[:, 1], q[:, 3], q[:, 1], q[:, 2], q[:, 3]])
    return pos, t.reshape(-1, 3), (big, G0, step)


def no_crumbs(q, pos, box, step, least):
    """Leave out loose bits of skin smaller than this (square metres), unless they go on in the next square."""
    many, part = connected_components(coo_matrix((np.ones(q.size), (np.repeat(np.arange(len(q)), 4), q.ravel())), shape=(len(q), len(pos))).T @
                                      coo_matrix((np.ones(q.size), (np.repeat(np.arange(len(q)), 4), q.ravel())), shape=(len(q), len(pos))), False)
    part = part[q[:, 0]]
    size = np.bincount(part, minlength=many) * step * step
    x, z = pos[q[:, 0], 0], pos[q[:, 0], 2]
    on = np.zeros(many, bool)
    on[part[(x < box[0] + 2 * step) | (x > box[1] - 2 * step) | (z < box[2] + 2 * step) | (z > box[3] - 2 * step)]] = True
    return q[(size[part] >= least) | on[part]]


def bake(I, box=None):
    size = float(I.C['tile'])
    step = size / round(size / float(I.C['step_isle'].get(I.name, I.C['step'])))                     # a whole number of steps to a piece, so that neighbours meet
    at = [(x, z) for x in np.arange(-I.half, I.half, size) for z in np.arange(-I.half, I.half, size)
          if box is None or any(x + size > b[0] and x < b[2] and z + size > b[1] and z < b[3] for b in box)]
    off = [r for r in (nets(I, x, z, size, step) for x, z in at) if r is not None and len(r)]
    off = I.off = np.unique(np.concatenate(off).round(3), axis=0) if off else np.zeros((0, 3))
    print('   %.0f m3 of rock that hung by a thread taken off' % (len(off) * step ** 3))
    return no_islets(I, [r for r in (nets(I, x, z, size, step, off) for x, z in at) if r is not None])


def no_islets(I, tiles):
    """Leave out pieces of the finished skin that touch neither the rest nor the ground."""
    if not tiles:
        return tiles
    first = np.cumsum([0] + [len(t[0]) for t in tiles])
    p = np.concatenate([t[0] for t in tiles])
    t = np.concatenate([a[1] + k for a, k in zip(tiles, first)])
    key = np.unique(np.round(p / 0.02).astype(np.int64), axis=0, return_inverse=True)[1].ravel()
    q = key[t]
    many, part = connected_components(coo_matrix((np.ones(2 * len(q)), (np.r_[q[:, 0], q[:, 1]], np.r_[q[:, 1], q[:, 2]])), shape=(key.max() + 1,) * 2), False)
    over = np.full(many, 1e9)
    np.minimum.at(over, part[key], p[:, 1] - I.at(I.h, p[:, 0], p[:, 2]))
    big = np.bincount(part[q[:, 0]], minlength=many)
    bad = (over > 0.3) & (big < big.max())
    out = []
    for a in tiles:
        k = part[key[first[len(out)]:first[len(out)] + len(a[0])]]
        out.append((a[0], a[1][~bad[k[a[1][:, 0]]]]) + tuple(a[2:]))
    print('   %d loose pieces of skin left out' % bad[np.unique(part[q[:, 0]])].sum())
    return [a for a in out if len(a[1])]


def thin(tiles, folder, by):
    """Godot takes out the points each piece can spare and makes its reduced copies (tools/thin_cliffs.gd). Returns for every piece the
    lists of triangles, the whole one first."""
    raw = os.path.join(folder, 'thin%d.raw' % os.getpid())
    with open(raw, 'wb') as f:
        f.write(np.uint32(len(tiles)).tobytes())
        for p, t in tiles:                                          # (Godot's triangles go round the other way)
            f.write(np.array([len(p), t.size], '<u4').tobytes())
            f.write(p.astype('<f4').tobytes())
            f.write(t.astype('<i4').tobytes())
    subprocess.run(['timeout', '600', 'godot', '--headless', '--path', GODOT, '-s', 'res://tools/thin_cliffs.gd', '--', '--file=' + raw,
                    '--by=' + ','.join(str(v) for v in by)], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    b = np.fromfile(raw + '.out', '<i4')
    os.remove(raw)
    os.remove(raw + '.out')
    out, k = [], 0
    for _ in tiles:
        many, k, L = b[k], k + 1, []
        for _ in range(many):
            L.append(b[k + 1:k + 1 + b[k]].reshape(-1, 3))
            k += 1 + b[k]
        out.append(L)
    return out


def finish(I, raw, folder):
    """Thin the skin out, cut it into charts and lay them out on the island's picture, make the reduced copies, fill the picture."""
    C = I.C
    t0 = time.time()
    first = thin([(p, t[:, ::-1]) for p, t, _ in raw], folder, [C['spare'] * float(C['step_isle'].get(I.name, C['step'])) / C['step']])
    A = C['atlas']
    parts = []
    for (pos, _, L), (tri,) in zip(raw, first):
        keep = np.unique(tri)
        new = np.full(len(pos), -1)
        new[keep] = np.arange(len(keep))
        pos, tri = pos[keep], new[tri]
        n = solid.slope(L[0], L[1], L[2], pos, 0.6)                  # which way the rock looks, a little smoothed
        mid = pos[tri].mean(1)
        _, who, _, _ = solid.many(I.G, I.M, I.P, mid, False)
        P = pos[tri]
        nt = np.cross(P[:, 2] - P[:, 0], P[:, 1] - P[:, 0])
        area = 0.5 * np.linalg.norm(nt, axis=1) + 1e-9
        reg = I.M.p[np.maximum(who, 0), 12].astype(int)
        ch = atlas.charts(pos, tri, nt / (2 * area[:, None]), area, reg, I.M.fr, float(A['least']))
        parts.append((pos, n, tri, ch))
    whole = sum(0.5 * np.linalg.norm(np.cross(p[t[:, 2]] - p[t[:, 0]], p[t[:, 1]] - p[t[:, 0]]), axis=1).sum() for p, _, t, _ in parts)
    size = int(A['size'].get(I.name, A['size']['other']))
    pieces, dot = atlas.lay_out(parts, I.M.fr, size, int(A['gap']), float(A['finest']))
    print('   %.0f m2 of rock, %d charts, a dot every %.3f m; %.0f s' % (whole, sum(q[4] for q in pieces), dot, time.time() - t0), flush=True)
    copies = thin([(p[0], p[3]) for p in pieces], folder, [0.0] + C['copies'])
    # the picture: where each dot lies, then what the true rock is like there
    ip, inn, ir = np.zeros((size, size, 3), np.float32), np.zeros((size, size, 3), np.float32), np.full((size, size, 2), -1, np.int32)
    imn, imm = np.zeros((size, size, 3), np.float32), np.zeros((size, size, 4), np.float32)
    D = ball(int(C['shade']['rays']))
    for (pos, n, uv, tri, _, reg), (_, _, L) in zip(pieces, raw):
        ir[...] = -1
        solid.paint(size, tri.astype(np.int64), uv * size, pos, n, reg.astype(np.int64), ip, inn, ir)
        k = np.nonzero(ir[:, :, 0].ravel() >= 0)[0]
        p, q = ip.reshape(-1, 3)[k].astype(float), inn.reshape(-1, 3)[k].astype(float)
        q /= np.linalg.norm(q, axis=1, keepdims=True) + 1e-9
        r = solid.look(I.G, I.M, I.P, L[0], L[1], L[2], p, q, float(A['reach']), D, np.array(C['shade']['steps'], float))
        # the great pieces differ a little in grey
        _, who, _, bd = solid.many(I.G, I.M, I.P, p - q * 0.2, False)
        tone = float(A['pieces']) * I.M.p[np.maximum(who, 0), 9]
        # and between two buttresses, where water runs down and plants hold, it is darker
        tone -= A['gully'][0] * smoothstep(A['gully'][1], 0.0, np.abs(bd)) * smoothstep(0.75, 0.35, r[:, 4])
        st = solid.stains(I.G, I.M, p, who, q)
        nn = r[:, :3] / (np.linalg.norm(r[:, :3], axis=1, keepdims=True) + 1e-9)
        imn.reshape(-1, 3)[k] = nn
        imm.reshape(-1, 4)[k] = np.stack([0.5 + 0.28 * st[:, 0] + tone, 0.5 + 0.28 * np.maximum(st[:, 1], 0.0) + 0.12 * r[:, 5] - 0.5 * st[:, 2], r[:, 3] * r[:, 4], np.ones(len(k))], 1)
    atlas.save(imn, imm, os.path.join(folder, I.name), float(A['blur']))
    out = []
    for (pos, n, uv, _, _, reg), lists in zip(pieces, copies):
        x, y, z = pos.T
        f, who, low, bd = solid.many(I.G, I.M, I.P, pos - n * 0.15, False)
        ro = np.clip(I.M.p[np.maximum(who, 0), 10] * 0.8 + 0.5 * smoothstep(3.0, 0.5, np.abs(bd)) + 0.25 * smoothstep(6.0, 1.0, y), 0, 1)
        kn = I.masses.know[reg]
        col = np.stack([kn[:, 2], ro, I.at(I.want, x, z), kn[:, 3]], 1)
        # COLOR: the way the beds run, broken, how much rock, chance; UV2: the way round and the tilt of the buttress; the broken foot in with "broken"
        col[:, 1] = np.where(low > 0.5, 1.0, np.minimum(ro, 0.9))
        out.append((pos + np.array([I.ax, 0, I.az]), n, col, uv, kn[:, :2], lists))
    print('   the picture filled; %.0f s' % (time.time() - t0), flush=True)
    return out


def ball(many):
    """Directions spread over a ball."""
    k = np.arange(many) + 0.5
    ph = np.arccos(1 - 2 * k / many)
    th = np.pi * (1 + 5 ** 0.5) * k
    return np.random.default_rng(1).permutation(np.c_[np.cos(th) * np.sin(ph), np.cos(ph), np.sin(th) * np.sin(ph)])


def surface(I, x, z, up=8.0, down=1.5, step=0.2):
    """Where a line from above first meets the rock or the ground: height and which way the face looks."""
    h = np.array([solid.ground(I.G, a, b) for a, b in zip(x, z)])
    y = h + up
    left = np.ones(len(x), bool)
    ask = lambda x, y, z: solid.many(I.G, I.M, I.P, np.stack([x, y, z], 1), False)[0]
    for k in range(int((up + down) / step)):
        q = np.nonzero(left)[0]
        left[q[ask(x[left], y[left], z[left]) > 0]] = False
        y[left] -= step
        if not left.any():
            break
    y = np.maximum(y, h)
    e = 0.5
    n = np.stack([ask(x - e, y, z) - ask(x + e, y, z), ask(x, y - e, z) - ask(x, y + e, z), ask(x, y, z - e) - ask(x, y, z + e)], 1)
    return y, n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-9)


def spots(I, tiles):
    """Where bushes grow (along the top edge, on ledges, in deep cracks) and where fallen stones lie: x, y, z, the way the face
    looks (3), kind (0 bush at the edge, 1 bush in a crack or on a ledge, 2 stone at the rock's edge on land, 3 stone at the water)."""
    C = I.C
    P = C['plants']
    r = np.random.default_rng(I.seed + 77)
    out = []
    # a scatter of places over the whole island, 1.2 m apart
    k = np.arange(-I.half + 1.0, I.half - 1.0, 1.2)
    z, x = [a.ravel() for a in np.meshgrid(k, k, indexing='ij')]
    x = x + r.uniform(-0.55, 0.55, x.shape)
    z = z + r.uniform(-0.55, 0.55, z.shape)
    gx, gz = I.at(I.gx, x, z), I.at(I.gz, x, z)
    g = np.hypot(gx, gz) + 1e-6
    ux, uz = gx / g, gz / g
    w = I.at(I.want, x, z)
    h = I.at(I.h, x, z)
    above = I.at(I.want, x + 2.6 * ux, z + 2.6 * uz)
    below = I.at(I.want, x - 2.6 * ux, z - 2.6 * uz)
    drop = h - I.at(I.h, x - 4.0 * ux, z - 4.0 * uz)
    clump = I.n4(x / 7.0, 3.0, z / 7.0)
    tw = I.at(I.tw, x, z)
    top = (w > 0.1) & (w < 0.9) & (above < 0.15) & (drop > P['brow_drop']) & (h > 4.0) & (tw < 0.01)
    top &= r.random(len(x)) < np.clip(P['brow'] * (0.5 + 0.8 * clump), 0, 1)
    edge = (w > 0.02) & (w < 0.7) & (tw < 0.01) & (h > 0.4)
    low = edge & (above > 0.6) & (r.random(len(x)) < P['stones'])
    side = edge & ~top & ~low & (r.random(len(x)) < P['stones'] * 0.35)
    for m, kind in ((top, 0), (low | side, 2)):
        if m.any():
            y, n = surface(I, x[m], z[m])
            out.append(np.c_[x[m] + I.ax, y, z[m] + I.az, n, np.full(m.sum(), kind)])
    # stones on the low rock at the water, closer together
    k = np.arange(-I.half + 1.0, I.half - 1.0, P['shore_every'])
    z, x = [a.ravel() for a in np.meshgrid(k, k, indexing='ij')]
    x = x + r.uniform(-0.45, 0.45, x.shape) * P['shore_every']
    z = z + r.uniform(-0.45, 0.45, z.shape) * P['shore_every']
    m = (I.at(I.tall, x, z) > 0.5) & (I.at(I.sd, x, z) > -C['foot']['out'][1]) & (I.at(I.sd, x, z) < 0.5) & (I.at(I.boats, x, z) > C['foot']['boats']) & (r.random(len(x)) < P['shore_stones'])
    if m.any():
        y, n = surface(I, x[m], z[m])
        ok = (y > -0.6) & (y < 2.6) & (n[:, 1] > 0.75)              # none clings to the face
        n *= np.clip(2.0 * (I.at(I.boats, x[m], z[m]) - C['foot']['hull']), 0.4, 9.0)[:, None]       # as long as the longest block that keeps clear of a hull
        out.append(np.c_[x[m] + I.ax, y, z[m] + I.az, n, np.full(m.sum(), 3)][ok])
    # ledges and cracks: from the skin's own points, where it is hollow
    for p, n, c, uv, uv2, t in tiles:
        a, b, e = p[:, 0] - I.ax, p[:, 1], p[:, 2] - I.az
        inner = (I.at(I.inland, a, e) > 1.0) & (b > 4.5)
        q = np.stack([a, b, e], 1)
        hollow = np.mean([solid.many(I.G, I.M, I.P, q + n * 0.6 + d * 1.3, False)[0] > 0 for d in ball(20)], 0)
        some = np.clip(0.35 + 0.9 * I.n4(a / 9.0, b / 9.0, e / 9.0), 0, 1.6)      # here a few together, there none
        ledge = inner & (n[:, 1] > 0.72) & (r.random(len(p)) < P['ledge'] * (0.5 + some))
        crack = inner & (hollow > P['deep']) & (n[:, 1] > -0.1) & (r.random(len(p)) < P['crack'] * some)
        # and thicker in the gullies between two buttresses
        between = np.abs(solid.many(I.G, I.M, I.P, q - n * 0.2, False)[3])
        crack |= inner & (between < P['gully'][1]) & (hollow > P['gully'][2]) & (n[:, 1] > 0.0) & (r.random(len(p)) < P['gully'][0] * (0.4 + some))
        m = ledge | crack
        if m.any():
            # half in the rock, so that they grow out of it
            out.append(np.c_[p[m] - n[m] * 0.25, n[m], np.full(m.sum(), 1)])
    out = np.concatenate(out) if out else np.zeros((0, 7))
    if len(I.off) and len(out):                                      # nothing grows on rock that was taken off
        out = out[cKDTree(I.off).query(out[:, :3] - np.array([I.ax, 0, I.az]))[0] > 1.3]
    return out


def write_clf(path, tiles):
    with open(path, 'wb') as f:
        f.write(np.uint32(len(tiles)).tobytes())
        for p, n, c, u, u2, lists in tiles:
            f.write(np.array([len(p), len(lists)], '<u4').tobytes())
            for a in (p, n, c, u, u2):
                f.write(np.asarray(a, '<f4').tobytes())
            for t in lists:
                f.write(np.uint32(t.size).tobytes())
                f.write(np.asarray(t, '<i4').tobytes())


def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    opt = dict((a[2:].split('=') + ['1'])[:2] for a in sys.argv[1:] if a.startswith('--'))
    folder = args[0]
    C = json.load(open(opt.get('look', os.path.join(GODOT, 'data', 'cliff_look.json'))))['solid']
    box = [[float(v) for v in b.split(',')] for b in opt['box'].split('/')] if 'box' in opt else None
    for name in args[1:] or ['capraia', 'gorgona', 'palmaria', 'giannutri']:
        t0 = time.time()
        I = Isle(os.path.join(folder, name + '.ground'), C)
        raw = bake(I, box)
        print('   %d triangles; %.0f s' % (sum(len(t[1]) for t in raw), time.time() - t0), flush=True)
        tiles = finish(I, raw, folder)
        write_clf(os.path.join(folder, name + '.clf'), tiles)
        sp = spots(I, tiles)
        np.asarray(sp, '<f4').tofile(os.path.join(folder, name + '.spots'))
        np.concatenate([(np.clip(I.want, 0, 1) * 255 + 0.5).astype(np.uint8), I.sink.astype(np.uint8)]).tofile(os.path.join(folder, name + '.cover'))
        print('   bushes along the top %d, in cracks and on ledges %d; stones on land %d, at the water %d' % tuple((sp[:, 6] == k).sum() for k in range(4)))
        print('%s: %d pieces, %d points, %d triangles, %.0f s' % (name, len(tiles), sum(len(t[0]) for t in tiles), sum(len(t[5][0]) for t in tiles), time.time() - t0), flush=True)


if __name__ == '__main__':
    main()
