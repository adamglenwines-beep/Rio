"""D1 (plots, checks and cliffs run), step 2 of 3: the sea cliffs as solid rock. tools/cliffs/bake.sh runs all three steps.

    python3 tools/cliffs/make_cliffs.py <folder with the .ground files> [island ...] [--box=x0,z0,x1,z1] [--tile]

The ground is taken as a solid. Where it is steep the rock is laid on it in flat faces (masses.py): buttresses, slabs along the beds,
ledges, gullies, and broken beds at the foot. The skin of the result is laid by dual contouring, which keeps sharp edges sharp, and
godot/tools/thin_cliffs.gd takes out the points a flat face does not need. strata.py makes the fine pattern on the slabs. Written: <island>.clf (points, triangles and what each point knows)
and, with --tile, the picture of the slabs that the shader reads (godot/textures/cliff_slabs.webp).
Numbers: godot/data/cliff_look.json solid.
"""
import json
import multiprocessing
import os
import subprocess
import sys
import time

import numpy as np
from scipy.ndimage import distance_transform_edt, gaussian_filter, grey_closing, grey_opening, label, map_coordinates, maximum_filter, spline_filter
from scipy.interpolate import LinearNDInterpolator
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import along  # noqa: E402
import masses  # noqa: E402
import strata  # noqa: E402

GODOT = os.path.join(HERE, '..', '..', 'godot')


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def disc(r):
    k = int(np.ceil(r))
    a = np.arange(-k, k + 1)
    return a[:, None] ** 2 + a[None, :] ** 2 <= r * r + 0.1


def soft_floor(x, lo, k):
    """x, but never under lo; the bend is k wide."""
    return lo + k * np.logaddexp(0.0, (x - lo) / k)


class Noise3:
    """Smooth random numbers in space, repeating every 32 steps; spread about 1."""
    def __init__(s, seed):
        r = np.random.default_rng(seed)
        g = r.standard_normal((32, 32, 32)).astype(np.float32)
        s.c = spline_filter(g, order=3, mode='grid-wrap')

    def __call__(s, a, b, c):
        a, b, c = np.broadcast_arrays(a, b, c)
        return map_coordinates(s.c, [np.mod(a, 32), np.mod(b, 32), np.mod(c, 32)], order=3, mode='grid-wrap', prefilter=False) * 1.55


class Kinks3:
    """The same, but straight between its steps: for edges that are broken, not worn round."""
    def __init__(s, seed):
        s.c = np.random.default_rng(seed).standard_normal((32, 32, 32)).astype(np.float32)

    def __call__(s, a, b, c):
        a, b, c = np.broadcast_arrays(a, b, c)
        return map_coordinates(s.c, [np.mod(a, 32), np.mod(b, 32), np.mod(c, 32)], order=1, mode='grid-wrap', prefilter=False) * 1.6


class Planes:
    """Leaning faces: random heights at scattered places, straight between them, so there are flat faces and creases, no bumps."""
    def __init__(s, seed, lo, hi, size):
        r = np.random.default_rng(seed)
        na = int((hi[0] - lo[0]) / size[0]) + 4
        nb = int((hi[1] - lo[1]) / size[1]) + 4
        a, b = np.meshgrid(np.arange(na) - 1.5, np.arange(nb) - 1.5, indexing='ij')
        a = a + 0.5 * (np.arange(nb) % 2)[None, :] + r.uniform(-0.33, 0.33, a.shape)
        b = b + r.uniform(-0.33, 0.33, b.shape)
        s.lo, s.size = lo, size
        s.f = LinearNDInterpolator(np.c_[a.ravel(), b.ravel()], r.normal(0, 1, a.size), fill_value=0.0)
        k = 0.12
        ga = np.arange(-1.0, na - 2.0, k)
        gb = np.arange(-1.0, nb - 2.0, k)
        s.k = k
        G = s.f(*np.meshgrid(ga, gb, indexing='ij'))
        s.G = gaussian_filter(G, 0.7).astype(np.float32)

    def __call__(s, a, b):
        x = ((a - s.lo[0]) / s.size[0] + 1.0) / s.k
        y = ((b - s.lo[1]) / s.size[1] + 1.0) / s.k
        return map_coordinates(s.G, [x, y], order=1, mode='nearest')


class Isle:
    def __init__(s, file, C, tile):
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
        s.low, s.px, s.split = tile
        hs = gaussian_filter(s.h, C['ease'])
        s.hs = spline_filter(hs, order=3)
        gz, gx = np.gradient(gaussian_filter(s.h, max(C['ease'], 1.4)))
        g = np.hypot(gx, gz)
        s.cos = 1.0 / np.sqrt(1 + g * g)
        s.gx, s.gz = gx, gz
        s.k1, s.k2 = Kinks3(s.seed + 5), Kinks3(s.seed + 6)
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
        B = C['shape']
        # hulls: a smooth line that comes nowhere nearer than the squares where boats may sail
        s.boats = np.minimum(s.boats, gaussian_filter(s.boats, 1.5) - 0.15)
        s.beta = np.radians(C['masses']['lean'][0])
        s.bits = Planes(s.seed + 10, (-200.0, -200.0), (200.0, 200.0), B['bits'][:2])
        s.blocks = Blocks(s.seed + 12)
        s.want = s.cover()
        # the last grass and earth beside the rock, as places in space: how far away it is says how thick the rock may be
        z, x = np.nonzero((s.want < 0.35) & (maximum_filter(s.want, 3) >= 0.35) & (s.h > 1.5))
        s.rim = cKDTree(np.stack([x * s.cell - s.half, s.h[z, x], z * s.cell - s.half], 1))
        s.masses = masses.Masses(s, C['masses'])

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

    def ground(s, x, z):
        """The ground exactly as the game lays it: every square cut from its first corner to the opposite one."""
        a, b = (x + s.half) / s.cell, (z + s.half) / s.cell
        i, j = np.clip(np.floor(a).astype(int), 0, s.n - 2), np.clip(np.floor(b).astype(int), 0, s.n - 2)
        a, b = np.clip(a - i, 0, 1), np.clip(b - j, 0, 1)
        h00, h10, h01, h11 = s.h[j, i], s.h[j, i + 1], s.h[j + 1, i], s.h[j + 1, i + 1]
        return h00 + np.where(a >= b, a * (h10 - h00) + b * (h11 - h10), b * (h01 - h00) + a * (h11 - h01))

    # ---- the solid
    def rock(s, x, y, z, base, fine=True):
        """How far inside the rock a place is, and which piece of it that is. base: how far it is inside the smooth ground."""
        B = s.C['shape']
        f, who, bd = s.masses.field(x, y, z, base, fine)
        if fine:
            u, t = s.masses.pattern(who, x, y, z)
            ro = s.rough(who, y, bd)
            if B['by_slabs'] > 0:
                f = f + s.slabs(u, t) * (B['slabs'][0] + (B['slabs'][1] - B['slabs'][0]) * ro) * B['by_slabs']
            f = f - np.abs(s.bits(np.mod(u, 380.0) - 190.0, np.mod(t, 380.0) - 190.0)) * B['bits'][2] * ro * (1.0 + s.C['foot']['rubble'] * smoothstep(s.C['foot']['up'], 1.0, y))
        # thin where it comes out of the grass, and never very thick; the sea has eaten into the foot
        room = B['lip'] + B['lip_by'] * s.rim.query(np.stack([x, y, z], 1), distance_upper_bound=B['most'] / B['lip_by'])[0]
        foot = B['notch'][0] + (B['notch'][1] - B['notch'][0]) * s.wild(s.at(s.S, x, z))
        room = np.minimum(room, foot + (B['most'] - foot) * smoothstep(0.0, B['notch'][2], y))
        # close under a summit or a brow it stands out less, or the top of a crag would be a mushroom
        room = np.minimum(room, B['crown'][0] + B['crown'][1] * np.maximum(s.at(s.top, x, z) - y, 0.0))
        return np.minimum(f, base + room), who

    def rough(s, who, y, bd):
        """Where the rock is broken (1) and where it is smooth (0): by the piece, more so beside the gullies and at the foot."""
        F = s.C['foot']
        return np.clip(s.masses.p[who, 10] + 0.5 * smoothstep(3.0, 0.5, np.abs(bd)) + 0.6 * smoothstep(F['up'], 1.0, y), 0, 1)

    def slabs(s, u, t, of=None):
        """The slab tile: every repeat is moved along its beds, so that no two stand alike side by side."""
        U, T = s.low.shape[1] * s.px, s.low.shape[0] * s.px
        t = t + np.mod(np.floor(u / U) * 0.6180339887, 1.0) * T
        return map_coordinates(s.low if of is None else of, [np.mod(t, T) / s.px - 0.5, np.mod(u, U) / s.px - 0.5], order=1, mode='grid-wrap')

    def solid(s, x, y, z, low=True, fine=True, piece=False):
        """More than 0 inside the rock (low = with the broken rock at its foot; fine = with the slabs' own small shapes)."""
        hs = s.at(s.hs, x, z, 3)
        c = np.maximum(s.at(s.cos, x, z), 0.1)
        w = s.edge(x, y, z)
        base = (hs - y) * c
        near = (np.abs(base) < 9.0) & (w > 0.001)
        f = np.where(base > 0, base, base)
        who = np.full(len(x), -1)
        if near.any():
            f[near], who[near] = s.rock(x[near], y[near], z[near], base[near], fine)
        d = f - base
        f = base + d * w - 0.6 * (1.0 - w)
        f = np.minimum(f, (s.at(s.top, x, z) + s.C['shape']['brow'] - y) * 0.9)
        # never behind the ground itself, whose straight pieces stand out at a sharp brow
        g = (s.ground(x, z) - y) * c + 0.2 * w - 0.6 * (1.0 - w)
        f = np.maximum(f, g)
        foot = near & (y < 16.0) & (y > -4.0)
        if foot.any():
            a, b, e = x[foot], y[foot], z[foot]
            k = f[foot]
            if low:
                k = np.maximum(k, s.shelf(a, b, e))
            # no rock where a hull may come, and little over a passing mast: only what the ground itself does there
            f[foot] = np.minimum(k, np.maximum(g[foot], s.at(s.boats, a, e) - s.C['foot']['hull'] + s.C['foot']['mast'] * np.maximum(b - 2.5, 0.0)))
        return (f, who) if piece else f

    def edge(s, x, y, z):
        """How much rock (cover), with a broken edge."""
        w = s.at(s.want, x, z)
        k = (w > 0.0) & (w < 1.0)
        if k.any():
            a, b, c = x[k], y[k], z[k]
            u, t = s.ut(s.at(s.S, a, c), b)
            r = 0.75 * s.n2(u / 1.7, t / 5.0, a / 40.0) + 0.45 * s.n3(a / 1.5, b / 1.5, c / 1.5)
            v = w[k]
            w[k] = np.maximum(smoothstep(0.25, 0.75, v + r * s.C['cover']['broken'] * 4.0 * v * (1.0 - v)), smoothstep(0.55, 0.85, v))
        return w

    def wild(s, S):
        """How much broken rock lies at the foot here: 0 none, the cliff drops straight into the sea; 1 a wild apron of it."""
        F = s.C['foot']
        return smoothstep(F['bare'][0], F['bare'][1], s.n2(S / F['bays'], 2.0, 0.0))

    def shelf(s, x, y, z):
        """The broken rock at the foot of a cliff: the same steep beds as in the wall, broken off low, so that each block stands up on one
        side and slopes away on the other; high against the wall, lower further out, here a wild apron and there none."""
        F = s.C['foot']
        S, sd = s.at(s.S, x, z), s.at(s.sd, x, z)
        m = s.wild(S)
        out = F['out'][0] + (F['out'][1] - F['out'][0]) * m
        w = F['block']
        a, b = (S - 0.35 * y) / w[0] - 0.25 * sd / w[1], -sd / w[1]
        cell, da, db, gap = s.blocks(a, b)
        r = s.blocks.r[tuple(cell.T)]
        k = np.clip((b + db) * w[1] / out, 0.0, 1.6)                 # how far out the block's middle lies
        top = (F['high'][0] + (F['high'][1] - F['high'][0]) * m) * np.maximum(1.0 - k, 0.0) + 0.1 + F['rough'] * m * r[:, 0] * (1.0 - 0.4 * k) + 0.6 * np.maximum(sd, 0.0)
        top = np.where(r[:, 1] < -1.0 + 2.0 * F['holes'] * k, -0.9, top)                       # some lie under water
        top = top - (da * F['tilt'][0] * (1.0 + 0.6 * r[:, 2]) * w[0] + db * F['tilt'][1] * r[:, 3] * w[1])
        top = top - F['gap'] * np.maximum(1.0 - gap / 0.12, 0.0)
        top = top - 1.6 * np.maximum(-sd - out, 0.0) - 3.0 * np.maximum(F['boats'] - s.at(s.boats, x, z), 0.0)
        return (top - y) * 0.75 - 3.0 * (1.0 - s.at(s.tall, x, z)) - 0.8 * (1.0 - smoothstep(0.0, 0.12, m))


class Blocks:
    """Broken pieces lying side by side: scattered middles, every place belongs to the nearest one."""
    def __init__(s, seed):
        r = np.random.default_rng(seed)
        s.at = 0.5 + r.uniform(-0.42, 0.42, (64, 64, 2))
        s.r = r.uniform(-1, 1, (64, 64, 4))

    def __call__(s, a, b):
        """Whose piece a place belongs to, how far its middle is (across, along), and how far the next piece."""
        i, j = np.floor(a).astype(int), np.floor(b).astype(int)
        best = np.full(len(a), 1e9)
        next_ = best.copy()
        cell = np.zeros((len(a), 2), int)
        da, db = np.zeros(len(a)), np.zeros(len(a))
        for u in (-1, 0, 1):
            for v in (-1, 0, 1):
                p, q = (i + u) % 64, (j + v) % 64
                x = i + u + s.at[p, q, 0] - a
                y = j + v + s.at[p, q, 1] - b
                d = np.hypot(x, y)
                m = d < best
                next_ = np.where(m, best, np.minimum(next_, d))
                best = np.where(m, d, best)
                cell[m] = np.stack([p, q], 1)[m]
                da, db = np.where(m, x, da), np.where(m, y, db)
        return cell, da, db, next_ - best


def nets(I, x0, z0, size, step):
    """The skin of the solid in one square: points, triangles. The squares share their edges to the last digit."""
    C = I.C
    m = int(round(size / step))
    gx = x0 + (np.arange(m + 3) - 1) * step
    gz = z0 + (np.arange(m + 3) - 1) * step
    X, Z = np.meshgrid(gx, gz, indexing='ij')
    w = I.at(I.want, X.ravel(), Z.ravel()).reshape(X.shape)
    h = I.at(I.h, X.ravel(), Z.ravel()).reshape(X.shape)
    use = w > 0.02
    if not use.any() or h[use].max() < C['deepest']:
        return None
    lo = max(np.floor((h[use].min() - 3.0) / step) * step, np.floor(C['deepest'] / step) * step)
    hi = h[use].max() + 5.0
    ny = int(np.ceil((hi - lo) / step)) + 2
    gy = lo + np.arange(ny) * step
    # only close to the ground: work out where first
    c = np.maximum(I.at(I.cos, X.ravel(), Z.ravel()).reshape(X.shape), 0.1)
    F = (h[:, None, :] - gy[None, :, None]) * c[:, None, :]
    reach = 7.5
    band = (np.abs(F) < reach) & use[:, None, :]
    i, j, k = np.nonzero(band)
    F = np.clip(F, -reach, reach)
    F[i, j, k] = I.solid(gx[i], gy[j], gz[k])
    whole = use[:-1, :-1] & use[1:, :-1] & use[:-1, 1:] & use[1:, 1:]  # no rock wanted: nothing to lay a skin on
    s = F > 0
    # one point in every small cube the surface goes through. Where the surface cuts the cube's edges, and which way it looks there, tells
    # where a corner or an edge of the rock lies inside the cube: the point goes there, so that edges are sharp
    shape = tuple(q - 1 for q in F.shape)
    n1 = np.zeros(shape, int)
    G = np.array([gx[0], gy[0], gz[0]])
    M = np.zeros(shape, int).ravel()
    at, nr, to = [], [], []
    for ax in range(3):
        d = [0, 0, 0]
        d[ax] = 1
        f0 = F[tuple(slice(0, F.shape[q] - d[q]) for q in range(3))]
        f1 = F[tuple(slice(d[q], F.shape[q]) for q in range(3))]
        ii = np.stack(np.nonzero((f0 > 0) != (f1 > 0)), 1)
        if len(ii) == 0:
            continue
        a0, a1 = f0[tuple(ii.T)], f1[tuple(ii.T)]
        lo, hi = np.zeros(len(ii)), np.ones(len(ii))
        for _ in range(3):
            r = lo + (hi - lo) * np.clip(a0 / (a0 - a1), 0.05, 0.95)
            q = G + ii * step
            q[:, ax] += r * step
            v = I.solid(*q.T)
            m0 = (v > 0) == (a0 > 0)
            lo, a0 = np.where(m0, r, lo), np.where(m0, v, a0)
            hi, a1 = np.where(m0, hi, r), np.where(m0, a1, v)
        r = lo + (hi - lo) * np.clip(a0 / (a0 - a1 + 1e-12), 0.0, 1.0)
        q = G + ii * step
        q[:, ax] += r * step
        _, g = grad(I, q, 0.06)
        g = -g / (np.linalg.norm(g, axis=1, keepdims=True) + 1e-9)
        e1, e2 = [k for k in range(3) if k != ax]
        for b1 in (0, -1):
            for b2 in (0, -1):
                c = ii.copy()
                c[:, e1] += b1
                c[:, e2] += b2
                ok = ((c >= 0) & (c < np.array(shape))).all(1)
                at.append(q[ok])
                nr.append(g[ok])
                to.append(np.ravel_multi_index(tuple(c[ok].T), shape))
    if not to:
        return None
    at, nr, to = np.concatenate(at), np.concatenate(nr), np.concatenate(to)
    M = np.bincount(to, minlength=len(M))
    n1 = M.reshape(shape)
    a = np.zeros(shape, bool)
    has = (n1 > 0) & whole[:, None, :]
    number = np.full(shape, -1)
    number[has] = np.arange(has.sum())
    k = number.ravel()[to]
    at, nr, k = at[k >= 0], nr[k >= 0], k[k >= 0]
    many = has.sum()
    cnt = np.bincount(k, minlength=many)
    mid = np.stack([np.bincount(k, at[:, q], many) for q in range(3)], 1) / cnt[:, None]
    rhs = nr * ((at - mid[k]) * nr).sum(1, keepdims=True)
    b = np.stack([np.bincount(k, rhs[:, q], many) for q in range(3)], 1)
    A = np.zeros((many, 3, 3))
    for q in range(3):
        for w1 in range(3):
            A[:, q, w1] = np.bincount(k, nr[:, q] * nr[:, w1], many)
        A[:, q, q] += 0.12 * cnt
    pos = mid + np.linalg.solve(A, b[:, :, None])[:, :, 0]
    base = G + np.stack(np.nonzero(has), 1) * step
    pos = np.clip(pos, base - 0.05 * step, base + 1.05 * step)
    quads = []
    # every edge of the lattice that the surface cuts gives one four-sided piece between the four cubes round it
    for ax, (e1, e2) in ((0, (1, 2)), (1, (2, 0)), (2, (0, 1))):
        d = [0, 0, 0]
        d[ax] = 1
        f0 = s[tuple(slice(0, F.shape[q] - d[q]) for q in range(3))]
        f1 = s[tuple(slice(d[q], F.shape[q]) for q in range(3))]
        ii = np.stack(np.nonzero(f0 != f1), 1)
        ok = np.ones(len(ii), bool)
        for q in range(3):
            if q == 1:
                ok &= (ii[:, q] >= (0 if q == ax else 1)) & (ii[:, q] < F.shape[q] - 1)
            else:
                ok &= (ii[:, q] >= 1) & (ii[:, q] < m + 1)          # the last row belongs to the next square
        ii = ii[ok]
        side = f0[ii[:, 0], ii[:, 1], ii[:, 2]]
        off = np.zeros((4, 3), int)
        off[1, e1] = -1
        off[2, e1] = -1
        off[2, e2] = -1
        off[3, e2] = -1
        v = np.stack([number[tuple((ii + o).T)] for o in off], 1)
        v[~side] = v[~side][:, ::-1]
        quads.append(v)
    q = np.concatenate(quads)
    q = q[(q >= 0).all(1)]
    if len(q) == 0:
        return None
    q = no_crumbs(q, pos, (x0, x0 + size, z0, z0 + size), step, C['cover']['least'][1])
    if len(q) == 0:
        return None
    # settle the points on the surface itself
    near = np.zeros(len(pos), bool)
    near[np.unique(q)] = True
    keep = np.nonzero(near)[0]
    new = np.full(len(pos), -1)
    new[keep] = np.arange(len(keep))
    pos = pos[keep]
    q = new[q]
    # of the two ways across a four-sided piece, the one that lies closer to the rock
    d0 = np.abs(I.solid(*(0.5 * (pos[q[:, 0]] + pos[q[:, 2]])).T))
    d1 = np.abs(I.solid(*(0.5 * (pos[q[:, 1]] + pos[q[:, 3]])).T))
    t = np.where((d0 < d1)[:, None], np.c_[q[:, 0], q[:, 1], q[:, 2], q[:, 0], q[:, 2], q[:, 3]], np.c_[q[:, 0], q[:, 1], q[:, 3], q[:, 1], q[:, 2], q[:, 3]])
    return pos, t.reshape(-1, 3)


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


def grad(I, p, e):
    x, y, z = p.T
    f = I.solid(x, y, z)
    g = np.stack([(I.solid(x + e, y, z) - I.solid(x - e, y, z)), (I.solid(x, y + e, z) - I.solid(x, y - e, z)), (I.solid(x, y, z + e) - I.solid(x, y, z - e))], 1) / (2 * e)
    return f, g


def openness(I, pos, nrm, C):
    """How much of the sky and the open air a point sees (0 to 1): what makes clefts dark and ribs stand out."""
    A = C['shade']
    r = np.random.default_rng(3)
    many = int(A['rays'])
    # directions spread over a ball, the same for every point; those behind the face do not count
    k = np.arange(many) + 0.5
    ph = np.arccos(1 - 2 * k / many)
    th = np.pi * (1 + 5 ** 0.5) * k
    D = np.c_[np.cos(th) * np.sin(ph), np.cos(ph), np.sin(th) * np.sin(ph)]
    steps = np.array(A['steps'])
    seen = np.zeros(len(pos))
    total = np.zeros(len(pos))
    for d in D:
        c = nrm @ d
        w = np.clip(c, 0, None) * (1.0 + 0.6 * d[1])                 # more light comes from above
        ok = w > 0.02
        if not ok.any():
            continue
        p = pos[ok] + nrm[ok] * 0.15
        free = np.ones(ok.sum())
        for st in steps:
            q = p + d * st
            f = I.quick(q)
            free = np.minimum(free, np.clip(1.0 - (f + 0.02 * st) / (0.22 * st), 0.0, 1.0))
        seen[ok] += w[ok] * free
        total[ok] += w[ok]
    return seen / np.maximum(total, 1e-6)


def bake(I, box=None):
    C = I.C
    out = []
    size = float(C['tile'])
    step = size / round(size / float(C['step_isle'].get(I.name, C['step'])))                     # a whole number of steps to a piece, so that neighbours meet
    tiles = []
    x = -I.half
    while x < I.half:
        z = -I.half
        while z < I.half:
            if box is None or (x + size > box[0] and x < box[2] and z + size > box[1] and z < box[3]):
                tiles.append((x, z))
            z += size
        x += size
    global HERE_ISLE
    HERE_ISLE = I
    with multiprocessing.get_context('fork').Pool(max(1, min(3, os.cpu_count() - 1))) as pool:
        for r in pool.imap(one, [(x0, z0, size, step) for x0, z0 in tiles], chunksize=1):
            if r is not None:
                out.append(r)
    return out


def one(a):
    I = HERE_ISLE
    r = nets(I, *a)
    if r is None:
        return None
    return r


def thin(tiles, folder, C, by):
    """Godot takes out the points each piece can spare and makes its reduced copies (tools/thin_cliffs.gd). Returns for every piece the
    lists of triangles, the whole one first."""
    raw = os.path.join(folder, 'thin.raw')
    with open(raw, 'wb') as f:
        f.write(np.uint32(len(tiles)).tobytes())
        for p, t in tiles:
            f.write(np.array([len(p), t.size], '<u4').tobytes())
            f.write(p.astype('<f4').tobytes())
            f.write(t[:, ::-1].astype('<i4').tobytes())
    subprocess.run(['timeout', '600', 'godot', '--headless', '--path', GODOT, '-s', 'res://tools/thin_cliffs.gd', '--', '--file=' + raw,
                    '--by=' + ','.join(str(v) for v in [C['spare'] * by] + C['copies'])], check=True, stdout=subprocess.DEVNULL)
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


def finish_one(a):
    I = HERE_ISLE
    return finish(I, *a)


def finish(I, pos, lists):
    """What each point tells the shader. Points are doubled where faces meet at an edge or where one piece of rock ends and the next
    begins, so that each face keeps its own light, its own grey and its own cracks right up to its edge."""
    C = I.C
    x, y, z = pos.T
    tri = np.concatenate(lists)
    lod = np.repeat(np.arange(len(lists)), [len(t) for t in lists])
    P = pos[tri]
    nt = np.cross(P[:, 2] - P[:, 0], P[:, 1] - P[:, 0])
    area = np.linalg.norm(nt, axis=1) + 1e-12
    nt = nt / area[:, None]
    mid = P.mean(1)
    long = np.max([np.linalg.norm(P[:, i] - P[:, (i + 1) % 3], axis=1) for i in range(3)], 0)
    f, who = I.solid(*mid.T, piece=True)
    who = np.maximum(who, 0)
    # a sliver's own face says little: ask the rock
    thin_ = area / long < 0.12
    ref = nt.copy()
    if thin_.any():
        _, g = grad(I, mid[thin_], 0.15)
        ref[thin_] = -g / (np.linalg.norm(g, axis=1, keepdims=True) + 1e-9)
    # the light on a corner: the mean of the faces that meet there, but only of those that look nearly the same way
    vert = tri.ravel()
    key = lod.repeat(3) * (len(pos) + 1) + vert
    o = np.argsort(key, kind='stable')
    ks = key[o]
    start = np.nonzero(np.r_[True, ks[1:] != ks[:-1]])[0]
    size = np.diff(np.r_[start, len(ks)])
    g0 = np.repeat(np.arange(len(start)), size)
    rep = size[g0]
    i1 = np.repeat(np.arange(len(ks)), rep)
    off = np.arange(len(i1)) - np.repeat(np.cumsum(rep) - rep, rep)
    i2 = start[g0[i1]] + off
    fa, fb = o[i1] // 3, o[i2] // 3
    w = ((ref[fa] * ref[fb]).sum(1) > np.cos(np.radians(C['crease']))) * np.minimum(area[fb], 4.0)
    w = np.maximum(w, (fa == fb) * 1e-6)
    n = np.stack([np.bincount(o[i1], w * ref[fb][:, q], len(vert)) for q in range(3)], 1)
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-12
    # what looks another way than its piece's own face: the side of a step, or a ledge. The pattern lies on them another way
    reg = I.masses.region(who)
    e = I.masses.e[reg]
    o = I.masses.o[reg]
    ways = np.abs(np.stack([nt[:, 0] * o[:, 0] + nt[:, 2] * o[:, 1], nt[:, 0] * e[:, 0] + nt[:, 2] * e[:, 1], nt[:, 1]], 1))
    wall = np.where((nt * I.masses.p[who, :3]).sum(1) > 0.6, 0, np.array([3, 1, 2])[ways.argmax(1)])
    t3 = np.repeat(np.arange(len(tri)), 3)
    m = len(lists[0]) * 3                                       # the corners of the whole piece; its reduced copies take of these points
    key = who * 4 + wall
    nq = np.round(n * 1.6).astype(int) + 4
    v, tkey, N, inv = points(vert[:m], key[t3[:m]], nq[:m], n[:m])
    if len(vert) > m:
        # a reduced copy's triangle belongs to a piece of rock that all its corners know, the one that looks its way best
        q = np.arange(m, len(vert))
        c0, c1 = np.searchsorted(v, vert[q]), np.searchsorted(v, vert[q], side='right')
        rep = c1 - c0
        i1 = np.repeat(q, rep)
        i2 = np.repeat(c0, rep) + np.arange(len(i1)) - np.repeat(np.cumsum(rep) - rep, rep)
        good = (N[i2] * n[i1]).sum(1) + 0.3 * (tkey[i2] == key[t3[i1]])
        # for each corner and each kind of rock there the best point
        o = np.lexsort((-good, tkey[i2], i1))
        first = np.r_[True, (np.diff(i1[o]) > 0) | (np.diff(tkey[i2][o]) != 0)]
        i1, i2, good = i1[o][first], i2[o][first], good[o][first]
        o = np.lexsort((i1, tkey[i2], t3[i1]))
        i1, i2, good = i1[o], i2[o], good[o]
        T, K = t3[i1], tkey[i2]
        g = np.cumsum(np.r_[True, (np.diff(T) != 0) | (np.diff(K) != 0)]) - 1
        three = np.bincount(g) == 3
        mark = np.bincount(g, good)
        head = np.nonzero(np.r_[True, np.diff(g) > 0])[0]
        w = np.nonzero(three)[0]
        o = w[np.lexsort((-mark[w], T[head[w]]))]
        o = o[np.r_[True, np.diff(T[head[o]]) > 0]] if len(o) else o
        more = np.full(len(vert) - m, -1)
        for c in range(3):
            more[i1[head[o] + c] - m] = i2[head[o] + c]
        left = np.nonzero(more < 0)[0] + m
        if len(left):                                            # none: points of its own
            v2, k2, N2, inv2 = points(vert[left], key[t3[left]], nq[left], n[left])
            more[left - m] = inv2 + len(v)
            v, tkey, N = np.concatenate([v, v2]), np.concatenate([tkey, k2]), np.concatenate([N, N2])
        inv = np.concatenate([inv, more])
    whose, way = tkey // 4, tkey % 4
    p = pos[v]
    x, y, z = p.T
    op = openness(I, pos, vertex_normals(pos, lists[0]), C)[v]
    want = I.at(I.want, x, z)
    a, b = I.masses.lay(whose, way, x, y, z)
    ro = I.rough(whose, y, I.masses.seam(x, y, z))
    low = np.zeros(len(x))
    kk = np.abs(y) < 7.0
    if kk.any():
        low[kk] = smoothstep(0.05, 0.3, I.shelf(x[kk], y[kk], z[kk]) - I.solid(x[kk], y[kk], z[kk], False))
    col = np.stack([op, ro, want, 0.5 + 0.25 * I.masses.p[whose, 9]], 1)
    uv2 = np.stack([(way > 0) * 1.0, low], 1)
    p = p + np.array([I.ax, 0, I.az])
    new = inv.reshape(-1, 3)
    return p, N, col, np.stack([a, b], 1), uv2, [new[lod == q] for q in range(len(lists))]


def points(vert, key, nq, n):
    """One point for all corners at the same place, of the same rock and looking nearly the same way: place, rock, normal, and which point
    each corner takes. They are in the order of their places."""
    # faces of one piece that meet at no more than a blunt angle share one point
    _, g = np.unique(np.stack([vert, key], 1), axis=0, return_inverse=True)
    g = g.ravel()
    mean = np.stack([np.bincount(g, n[:, q]) for q in range(3)], 1)
    mean /= np.linalg.norm(mean, axis=1, keepdims=True) + 1e-12
    worst = np.ones(len(mean))
    np.minimum.at(worst, g, (n * mean[g]).sum(1))
    nq = np.where((worst > 0.8)[g][:, None], 0, nq)
    k = np.stack([vert, key, nq[:, 0] * 100 + nq[:, 1] * 10 + nq[:, 2]], 1)
    _, first, inv = np.unique(k, axis=0, return_index=True, return_inverse=True)
    inv = inv.ravel()
    N = np.stack([np.bincount(inv, n[:, q], len(first)) for q in range(3)], 1)
    return vert[first], key[first], N / (np.linalg.norm(N, axis=1, keepdims=True) + 1e-12), inv


def vertex_normals(pos, tri):
    P = pos[tri]
    n = np.cross(P[:, 2] - P[:, 0], P[:, 1] - P[:, 0])
    N = np.stack([np.bincount(tri.ravel(), np.repeat(n[:, q], 3), len(pos)) for q in range(3)], 1)
    return N / (np.linalg.norm(N, axis=1, keepdims=True) + 1e-12)


def surface(I, x, z, up=5.0, down=1.5, step=0.2):
    """Where a line from above first meets the rock or the ground: height and which way the face looks."""
    h = I.ground(x, z)
    y = h + up
    left = np.ones(len(x), bool)
    for k in range(int((up + down) / step)):
        f = I.solid(x[left], y[left], z[left])
        q = np.nonzero(left)[0]
        left[q[f > 0]] = False
        y[left] -= step
        if not left.any():
            break
    y = np.maximum(y, h)
    _, g = grad(I, np.stack([x, y, z], 1), 0.5)
    n = -g / (np.linalg.norm(g, axis=1, keepdims=True) + 1e-9)
    return y, n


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
        ok = (y > -0.6) & (y < 2.6) & (n[:, 1] > 0.4)               # none clings to the face
        n *= np.clip(2.0 * (I.at(I.boats, x[m], z[m]) - C['foot']['hull']), 0.4, 9.0)[:, None]       # as long as the longest block that keeps clear of a hull
        out.append(np.c_[x[m] + I.ax, y, z[m] + I.az, n, np.full(m.sum(), 3)][ok])
    # ledges and cracks: from the skin's own points
    for p, n, c, uv, uv2, t in tiles:
        a, b, e = p[:, 0] - I.ax, p[:, 1], p[:, 2] - I.az
        inner = (I.at(I.inland, a, e) > 1.5) & (b > 5.0)
        ledge = inner & (n[:, 1] > 0.78) & (c[:, 0] > 0.45) & (r.random(len(p)) < P['ledge'])
        u, q = I.ut(uv[:, 0], uv[:, 1])
        deep = I.slabs(u, q, I.split) * (uv2[:, 0] == 0) + 0.8 * np.clip(0.75 - c[:, 0], 0, 1)       # in the slabs' own wide cracks and in clefts
        some = np.clip(0.35 + 0.9 * I.n4(a / 9.0, b / 9.0, e / 9.0), 0, 1.6)      # here a few together, there none
        crack = inner & (deep > P['deep']) & (n[:, 1] > -0.1) & (r.random(len(p)) < P['crack'] * some)
        m = ledge | crack
        if m.any():
            # half in the rock, so that they grow out of it
            out.append(np.c_[p[m] - n[m] * 0.12, n[m], np.full(m.sum(), 1)])
    return np.concatenate(out) if out else np.zeros((0, 7))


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
    look = json.load(open(opt.get('look', os.path.join(GODOT, 'data', 'cliff_look.json'))))
    C = look['solid']
    B = C['slabs']
    t0 = time.time()
    P = strata.make(B)
    maps = strata.maps(P, B)
    print('slabs: %.1f s' % (time.time() - t0))
    if 'tile' in opt:
        write_tile(maps, C, opt.get('png', os.path.join(GODOT, 'textures', 'cliff_slabs.webp')))
    if opt.get('mesh', '1') == '0':
        return
    box = [float(v) for v in opt['box'].split(',')] if 'box' in opt else None
    for name in args[1:] or ['capraia', 'gorgona', 'palmaria', 'giannutri']:
        t0 = time.time()
        split = maximum_filter(gaussian_filter(np.clip(P['crack'], 0, 1), 0.08 / P['px'], mode='wrap'), int(0.7 / P['px']), mode='wrap')
        I = Isle(os.path.join(folder, name + '.ground'), C, (maps[0], P['px'], split))
        I.quick = lambda q: I.solid(*q.T, True, False)
        raw = bake(I, box)
        lists = thin(raw, folder, C, float(C['step_isle'].get(name, C['step'])) / float(C['step']))
        if 'count' in opt:
            print('   %d triangles, %d after thinning' % (sum(len(t[1]) for t in raw), sum(len(t[0]) for t in lists)))
            continue
        print('   %d triangles, %d after thinning; %.0f s' % (sum(len(t[1]) for t in raw), sum(len(t[0]) for t in lists), time.time() - t0), flush=True)
        with multiprocessing.get_context('fork').Pool(max(1, min(3, os.cpu_count() - 1))) as pool:
            tiles = pool.map(finish_one, [(p, L) for (p, _), L in zip(raw, lists)], chunksize=1)
        write_clf(os.path.join(folder, name + '.clf'), tiles)
        sp = spots(I, tiles)
        np.asarray(sp, '<f4').tofile(os.path.join(folder, name + '.spots'))
        (np.clip(I.want, 0, 1) * 255 + 0.5).astype(np.uint8).tofile(os.path.join(folder, name + '.cover'))
        print('   bushes along the top %d, in cracks and on ledges %d; stones on land %d, at the water %d' % tuple((sp[:, 6] == k).sum() for k in range(4)))
        print('%s: %d pieces, %d points, %d triangles, %.0f s' % (name, len(tiles), sum(len(t[0]) for t in tiles), sum(len(t[5][0]) for t in tiles), time.time() - t0))


def write_tile(maps, C, path):
    from PIL import Image
    _, du, dt, ao, tone = maps
    k = float(C['slabs']['slope_max'])
    a = np.stack([np.clip(0.5 + 0.5 * du / k, 0, 1), np.clip(0.5 + 0.5 * dt / k, 0, 1), ao, tone], -1)
    im = Image.fromarray((a * 255 + 0.5).astype(np.uint8), 'RGBA')
    if path.endswith('.webp'):
        im.save(path, quality=88, alpha_quality=80, exact=True, method=5)
    else:
        im.save(path, optimize=True)
    print('wrote', path, os.path.getsize(path))


if __name__ == '__main__':
    main()
