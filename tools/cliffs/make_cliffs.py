"""D1 (plots, checks and cliffs run), step 2 of 3: the sea cliffs as solid rock. tools/cliffs/bake.sh runs all three steps.

    python3 tools/cliffs/make_cliffs.py <folder with the .ground files> [island ...] [--box=x0,z0,x1,z1] [--tile]

The ground is taken as a solid. Where it is steep the rock is pushed out of it: slow ribs, hollows and leaning faces first, a cleft
here and there, then the slabs of strata.py. The skin of the result is laid with points spread evenly over the face itself (surface
nets), so a sheer wall gets as many points for its size as a slope. Written: <island>.clf (points, triangles and what each point knows)
and, with --tile, the picture of the slabs that the shader reads (godot/textures/cliff_slabs.webp).
Numbers: godot/data/cliff_look.json solid.
"""
import json
import multiprocessing
import os
import sys
import time

import numpy as np
from scipy.ndimage import distance_transform_edt, gaussian_filter, grey_closing, grey_opening, label, map_coordinates, maximum_filter, spline_filter
from scipy.interpolate import LinearNDInterpolator
from scipy.spatial import cKDTree

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import along  # noqa: E402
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
        s.S, s.Q, s.V = along.solve(s.h, float(C['shape']['turn']))
        # beds are flat planes in the ground, so their lines are straight whether the face is steep or gentle; following the slope a
        # little keeps them from being drawn out too long on the gentle parts
        s.V = s.V * float(C['shape']['follow'])
        s.V = s.V + np.minimum(s.sd - 0.6, 0.0)                     # out over the low rock at the water the pattern goes on, a metre for a metre
        s.S = s.S * float(C['way'].get(s.name, 1.0))
        s.low, s.px, s.split = tile
        hs = gaussian_filter(s.h, C['ease'])
        s.hs = spline_filter(hs, order=3)
        gz, gx = np.gradient(gaussian_filter(s.h, max(C['ease'], 1.4)))
        g = np.hypot(gx, gz)
        s.cos = 1.0 / np.sqrt(1 + g * g)
        s.gx, s.gz = gx, gz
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
        s.beta = np.radians(B['lean'])
        s.slope_map()
        u, t = s.ut(s.S, s.h + s.V)
        u2, t2 = s.ut(s.Q, s.h + s.V)
        lo = (min(u.min(), u2.min()) - 5, min(t.min(), t2.min()) - 12)
        hi = (max(u.max(), u2.max()) + 5, max(t.max(), t2.max()) + 12)
        s.faces = Planes(s.seed + 9, lo, hi, B['faces'][:2])
        s.bits = Planes(s.seed + 10, lo, hi, B['bits'][:2])
        s.blocks = Blocks(s.seed + 12)
        s.plates = None
        s.want = s.cover()
        s.make_plates()

    def slope_map(s):
        """Which of the two ways of laying the pattern a place takes: along the cliffs (0) or across them (1)."""
        hs = gaussian_filter(np.maximum(s.h, -4), 3.0)
        gz, gx = np.gradient(hs)
        g = np.hypot(gx, gz) + 1e-6
        sz, sx = np.gradient(s.S)
        st = np.abs(sx * -gz / g + sz * gx / g) / (np.hypot(sx, sz) + 1e-6)
        w = gaussian_filter(np.minimum(g, 1.0), 2.0) + 1e-3
        st = gaussian_filter(st * np.minimum(g, 1.0), 2.0) / w
        s.side = 1.0 - smoothstep(0.42, 0.58, st)

    # ---- looking things up (x, z in the island's own metres)
    def at(s, grid, x, z, order=1):
        return map_coordinates(grid, [(z + s.half) / s.cell, (x + s.half) / s.cell], order=order, mode='nearest', prefilter=False)

    def ut(s, S, y):
        """Across the beds and along them. The beds lean, and the way they lean drifts slowly from place to place."""
        c, d = np.cos(s.beta), np.sin(s.beta)
        return S * d - y * c, S * c + y * d

    def drift(s, x, y, z):
        B = s.C['shape']
        a, L = B['drift']
        b, M, c, N = B['wave']
        return a * s.n1(x / L, y / L, z / L) + b * s.n1(x / M + 7.3, y / (2.2 * M) + 3.1, z / M + 1.7) + c * s.n1(x / N, y / N + 5.0, z / N)

    def cover(s):
        """How much of a place is rock, seen from above: 0 none, 1 all."""
        C = s.C
        n = s.n
        z, x = np.meshgrid(np.arange(n) * s.cell - s.half, np.arange(n) * s.cell - s.half, indexing='ij')
        u, t = s.ut(s.S + s.drift(x, s.h, z), s.h + s.V)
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

    def rough(s, u, t, q, steep, y):
        """Where the face is broken (1) and where it is smooth (0): a slow change along it. Rock on a gentle slope is mostly broken, and
        so is the foot, where the sea works on it."""
        Z = s.C['shape']['zones']
        return np.maximum(np.maximum(smoothstep(Z[2], Z[3], s.n4(u / Z[0], t / Z[1], q / 60.0)), 0.85 * (1.0 - smoothstep(0.32, 0.55, steep))), smoothstep(s.C['foot']['up'], 1.0, y))

    # ---- the solid
    def rock(s, x, y, z, slabs=True):
        """How far the rock stands out of the smoothed ground here (metres). slabs False: the great shapes only."""
        B = s.C['shape']
        S, Q = s.at(s.S, x, z), s.at(s.Q, x, z)
        side = s.at(s.side, x, z)
        dr = s.drift(x, y, z)
        steep = s.at(s.steep, x, z)
        much = smoothstep(B['sheer'][0], B['sheer'][1], steep) * smoothstep(0.0, B['thin_edge'], s.at(s.inland, x, z))
        much = much * (B['notch'][0] + (1.0 - B['notch'][0]) * smoothstep(0.0, B['notch'][1], y))        # the sea has eaten into the foot
        v = y + s.at(s.V, x, z)
        out = 0.0
        lowest = 0.0
        ua, ta = s.ut(S + dr, v)
        ub, tb = s.ut(Q + dr, v)
        for u, t, w, q in ((ua, ta, 1.0 - side, Q), (ub, tb, side, S)):
            if not np.any(w > 0.001):
                continue
            ribs = s.n2(u / B['ribs'][0], t / B['ribs'][1], q / 40.0) * B['ribs'][2]
            faces = s.faces(u, t) * B['faces'][2]
            c = np.abs(s.n3(u / B['clefts'][0], t / B['clefts'][1], q / 50.0 + 11.0)) / B['clefts'][2]
            cleft = np.exp(-c * c / (c + 0.35)) * B['clefts'][3] * smoothstep(-0.4, 0.7, s.n3(u / 30.0 + 5.0, t / 45.0, q / 60.0))
            sl = 0.0
            if slabs:
                ro = s.rough(u, t, q, steep, y)
                sl = s.slabs(u, t) * (B['slabs'][0] + (B['slabs'][1] - B['slabs'][0]) * ro) + s.bits(u, t) * B['bits'][2] * ro * (1.0 + s.C['foot']['rubble'] * smoothstep(s.C['foot']['up'], 1.0, y))
            out = out + w * (ribs + faces - cleft + sl)
        k = B['gentle'] + (1.0 - B['gentle']) * much
        k = k * (B['lip'] + (1.0 - B['lip']) * smoothstep(0.0, 4.0, s.at(s.inland, x, z)))       # it comes thin out of the grass
        d = B['out'] * k + out * k
        d = soft_floor(d, 0.16, 0.22)
        return d

    def slabs(s, u, t, of=None):
        """The slab tile: every repeat is moved along its beds, so that no two stand alike side by side."""
        U, T = s.low.shape[1] * s.px, s.low.shape[0] * s.px
        t = t + np.mod(np.floor(u / U) * 0.6180339887, 1.0) * T
        return map_coordinates(s.low if of is None else of, [np.mod(t, T) / s.px - 0.5, np.mod(u, U) / s.px - 0.5], order=1, mode='grid-wrap')

    # ---- plates: the smooth ground becomes flat faces that meet at edges
    def in_beds(s, x, y, z):
        """A place measured across the beds, along them and into the cliff, in plates' sizes."""
        P = s.C['plates']['size']
        S, Q = s.at(s.S, x, z), s.at(s.Q, x, z)
        dr = s.drift(x, y, z)
        w = s.at(s.side, x, z) > 0.5
        u, t = s.ut(np.where(w, Q, S) + dr, y + s.at(s.V, x, z))
        return np.stack([u / P[0], t / P[1], np.where(w, S, Q) / P[2]], 1)

    def make_plates(s):
        """Places spread evenly over the bare face, each with the flat face that touches the ground there, turned and shifted a little."""
        P = s.C['plates']
        r = np.random.default_rng(s.seed + 21)
        # the bare face, as points about a metre and a half apart: walk up and down every spot of the map as far as its neighbours reach
        k = np.arange(-s.half + 1.0, s.half - 1.0, 1.0)
        z, x = [a.ravel() for a in np.meshgrid(k, k, indexing='ij')]
        w = (s.at(s.want, x, z) > 0.02) & (s.at(s.steep, x, z) > 0.1)
        x, z = x[w], z[w]
        rise = np.hypot(s.at(s.gx, x, z), s.at(s.gz, x, z)) / s.cell
        many = np.clip(np.ceil(rise / 1.5), 1, 12).astype(int)
        i = np.repeat(np.arange(len(x)), many)
        x, z = x[i] + r.uniform(-0.5, 0.5, len(i)), z[i] + r.uniform(-0.5, 0.5, len(i))
        y = s.at(s.hs, x, z, 3)
        a = s.in_beds(x, y, z)
        tree = cKDTree(a)
        free = np.ones(len(x), bool)
        keep = []
        for j in r.permutation(len(x)):
            if free[j]:
                keep.append(j)
                free[tree.query_ball_point(a[j], 1.0)] = False
        keep = np.array(keep)
        hw = gaussian_filter(s.h, P['smooth'] / s.cell)
        gz, gx = np.gradient(hw, s.cell)
        n = np.stack([-s.at(gx, x[keep], z[keep]), np.ones(len(keep)), -s.at(gz, x[keep], z[keep])], 1)
        n /= np.linalg.norm(n, axis=1, keepdims=True)
        n += r.normal(0, P['turned'], n.shape)
        n /= np.linalg.norm(n, axis=1, keepdims=True)
        p = np.stack([x[keep], y[keep], z[keep]], 1) + n * r.normal(0, P['shifted'], (len(keep), 1))
        s.plates = (cKDTree(a[keep]), p, n)
        print('   flat faces: %d' % len(keep))

    def flat(s, x, y, z):
        """Inside (more than 0) or outside the nearest flat face, in metres; close to where two meet, a little of both."""
        tree, p, n = s.plates
        d, i = tree.query(s.in_beds(x, y, z), k=3)
        w = np.exp(-(d - d[:, :1]) / s.C['plates']['soft'])
        X = np.stack([x, y, z], 1)[:, None, :]
        f = ((p[i] - X) * n[i]).sum(2)
        return (w * f).sum(1) / w.sum(1)

    def flatter(s, x, y, z, base):
        """What has to be added to the smooth ground (base: metres inside it) to make it flat faces: all of it well inside the rock."""
        P = s.C['plates']
        k = smoothstep(1.0, P['whole_in'], s.at(s.inland, x, z)) * smoothstep(0.2, 0.42, s.at(s.steep, x, z)) * P['much']
        d = np.zeros_like(base)
        i = k > 0.01
        if i.any():
            d[i] = k[i] * P['most'] * np.tanh((s.flat(x[i], y[i], z[i]) - base[i]) / P['most'])
        return d

    def solid(s, x, y, z, low=True):
        """More than 0 inside the rock (low = with the broken rock at its foot)."""
        hs = s.at(s.hs, x, z, 3)
        c = np.maximum(s.at(s.cos, x, z), 0.1)
        w = s.edge(x, y, z)
        base = (hs - y) * c
        near = np.abs(base) < 6.0
        d = np.zeros_like(base)
        if near.any():
            a, b, e = x[near], y[near], z[near]
            d[near] = s.rock(a, b, e) + s.flatter(a, b, e, base[near])
        f = base + d * w - 0.6 * (1.0 - w)
        f = np.minimum(f, s.at(s.top, x, z) + s.C['shape']['brow'] + 0.4 * (d - s.C['shape']['out']) - y)
        # never behind the ground itself, whose straight pieces stand out at a sharp brow
        g = (s.ground(x, z) - y) * c + 0.2 * w - 0.6 * (1.0 - w)
        f = np.maximum(f, g)
        foot = near & (np.abs(y) < 4.0)
        if foot.any():
            a, b, e = x[foot], y[foot], z[foot]
            k = f[foot]
            if low:
                k = np.maximum(k, s.shelf(a, b, e))
            # no rock where a hull may come: only what the ground itself does there
            f[foot] = np.minimum(k, np.maximum(g[foot], s.at(s.boats, a, e) - s.C['foot']['hull'] + 4.0 * smoothstep(2.5, 4.0, b)))
        return f

    def edge(s, x, y, z):
        """How much rock (cover), with a broken edge."""
        w = s.at(s.want, x, z)
        k = (w > 0.0) & (w < 1.0)
        if k.any():
            a, b, c = x[k], y[k], z[k]
            u, t = s.ut(s.at(s.S, a, c), b + s.at(s.V, a, c))
            r = 0.75 * s.n2(u / 1.7, t / 5.0, a / 40.0) + 0.45 * s.n3(a / 1.5, b / 1.5, c / 1.5)
            v = w[k]
            w[k] = np.maximum(smoothstep(0.25, 0.75, v + r * s.C['cover']['broken'] * 4.0 * v * (1.0 - v)), smoothstep(0.55, 0.85, v))
        return w

    def shelf(s, x, y, z):
        """The low broken rock at the foot of a cliff: blocks side by side, each with a flat top that leans its own way; high against
        the wall, lower and with water between them further out, here further out than there."""
        F = s.C['foot']
        S, sd = s.at(s.S, x, z), s.at(s.sd, x, z)
        out = F['out'][0] + (F['out'][1] - F['out'][0]) * smoothstep(-1.2, 0.5, s.n2(S / F['bays'], 2.0, 0.0))
        w = F['block']
        a, b = S / w[0] - 0.3 * sd / w[1], -sd / w[1]                 # rows of them, slanting
        cell, da, db, gap = s.blocks(a, b)
        r = s.blocks.r[tuple(cell.T)]
        k = np.clip((b + db) * w[1] / out, 0.0, 1.5)                 # how far out the block's middle lies
        top = F['high'][0] + (F['high'][1] - F['high'][0]) * np.minimum(k, 1.0) + F['rough'] * r[:, 0] * (1.0 - 0.35 * k)
        top = np.where(r[:, 1] < -1.0 + 2.0 * F['holes'] * k, -0.9, top)                       # some lie under water
        top = top - (da * (F['tilt'] * (0.8 + r[:, 2])) * w[0] + db * F['tilt'] * r[:, 3] * w[1])
        top = top - F['gap'] * np.exp(-(gap / 0.10) ** 2)
        top = top - 1.6 * np.maximum(-sd - out, 0.0) - 3.0 * np.maximum(F['boats'] - s.at(s.boats, x, z), 0.0)
        top = top + 0.10 * s.n3(x / 1.1, y / 1.1, z / 1.1)
        return (top - y) * 0.8 - 3.0 * (1.0 - s.at(s.tall, x, z))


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
    reach = 5.0
    band = (np.abs(F) < reach) & use[:, None, :]
    i, j, k = np.nonzero(band)
    F = np.clip(F, -reach, reach)
    F[i, j, k] = I.solid(gx[i], gy[j], gz[k])
    whole = use[:-1, :-1] & use[1:, :-1] & use[:-1, 1:] & use[1:, 1:]  # no rock wanted: nothing to lay a skin on
    s = F > 0
    # one point in every small cube the surface goes through, in the middle of where it cuts the cube's edges
    a = s[:-1, :-1, :-1]
    n1 = np.zeros(a.shape, int)
    P = np.zeros(a.shape + (3,))
    idx = [(0, 0, 0), (1, 0, 0), (0, 1, 0), (1, 1, 0), (0, 0, 1), (1, 0, 1), (0, 1, 1), (1, 1, 1)]
    sl = lambda d: tuple(slice(d[q], F.shape[q] - 1 + d[q]) for q in range(3))
    for p in idx:
        for ax in range(3):
            if p[ax]:
                continue
            q = list(p)
            q[ax] = 1
            f0, f1 = F[sl(p)], F[sl(q)]
            cut = (f0 > 0) != (f1 > 0)
            with np.errstate(divide='ignore', invalid='ignore'):
                r = np.where(cut, f0 / (f0 - f1), 0.0)
            n1 += cut
            for q2 in range(3):
                P[..., q2] += np.where(cut, p[q2] + (r if q2 == ax else 0.0), 0.0)
    has = (n1 > 0) & whole[:, None, :]
    number = np.full(a.shape, -1)
    number[has] = np.arange(has.sum())
    ci, cj, ck = np.nonzero(has)
    P = P[has] / n1[has][:, None]
    pos = np.c_[gx[ci] + P[:, 0] * step, gy[cj] + P[:, 1] * step, gz[ck] + P[:, 2] * step]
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
    # settle the points on the surface itself
    near = np.zeros(len(pos), bool)
    near[np.unique(q)] = True
    keep = np.nonzero(near)[0]
    new = np.full(len(pos), -1)
    new[keep] = np.arange(len(keep))
    pos = pos[keep]
    q = new[q]
    for _ in range(2):
        f, g = grad(I, pos, 0.18)
        st = np.clip(-f / np.maximum((g * g).sum(1), 0.05), -0.5 * step, 0.5 * step)
        pos = pos + g * st[:, None] * 0.9
    # the shorter way across each four-sided piece
    d0 = ((pos[q[:, 0]] - pos[q[:, 2]]) ** 2).sum(1)
    d1 = ((pos[q[:, 1]] - pos[q[:, 3]]) ** 2).sum(1)
    t = np.where((d0 < d1)[:, None], np.c_[q[:, 0], q[:, 1], q[:, 2], q[:, 0], q[:, 2], q[:, 3]], np.c_[q[:, 0], q[:, 1], q[:, 3], q[:, 1], q[:, 2], q[:, 3]])
    return pos, t.reshape(-1, 3)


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
        for r in pool.imap(one, [(x0, z0, size, step) for x0, z0 in tiles]):
            if r is not None:
                out.append(r)
    return out, sum(len(t[5]) for t in out)


def one(a):
    I = HERE_ISLE
    r = nets(I, *a)
    if r is None:
        return None
    pos, tri = r
    f, g = grad(I, pos, 0.3)
    nrm = -g / (np.linalg.norm(g, axis=1, keepdims=True) + 1e-9)
    return finish(I, pos, nrm, tri)


def finish(I, pos, nrm, tri):
    """What each point tells the shader."""
    x, y, z = pos.T
    C = I.C
    dr = I.drift(x, y, z)
    S = I.at(I.S, x, z) + dr
    Q = I.at(I.Q, x, z) + dr
    side = I.at(I.side, x, z)
    want = I.at(I.want, x, z)
    op = openness(I, pos, nrm, C)
    v = y + I.at(I.V, x, z)
    u, t = I.ut(np.where(side < 0.5, S, Q), v)
    col = np.stack([op, I.rough(u, t, np.where(side < 0.5, Q, S), I.at(I.steep, x, z), y), want, side], 1)
    uv = np.stack([S, Q], 1)
    # the broken rock at the foot, where it stands clear of the wall behind
    low = np.zeros(len(x))
    k = np.abs(y) < 4.0
    if k.any():
        low[k] = smoothstep(0.05, 0.3, I.shelf(x[k], y[k], z[k]) - I.solid(x[k], y[k], z[k], False))
    uv2 = np.stack([v, low], 1)
    p = pos + np.array([I.ax, 0, I.az])
    return p, nrm, col, uv, uv2, tri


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
        u, q = I.ut(np.where(c[:, 3] < 0.5, uv[:, 0], uv[:, 1]), uv2[:, 0])
        deep = I.slabs(u, q, I.split) + 0.8 * np.clip(0.75 - c[:, 0], 0, 1)       # in the slabs' own wide cracks and in clefts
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
        for p, n, c, u, u2, t in tiles:
            f.write(np.array([len(p), t.size], '<u4').tobytes())
            for a in (p, n, c, u, u2):
                f.write(np.asarray(a, '<f4').tobytes())
            f.write(np.asarray(t[:, ::-1], '<i4').tobytes())


def field_cache(I, step=0.8):
    """A coarse copy of the solid for the many looks of openness()."""
    def quick(q):
        x, y, z = q.T
        hs = I.at(I.h, x, z)
        c = np.maximum(I.at(I.cos, x, z), 0.1)
        base = (hs - y) * c
        near = np.abs(base) < 4.0
        out = base + 0.3
        if near.any():
            a, b, e = x[near], y[near], z[near]
            w = I.at(I.want, a, e)
            d = I.rock(a, b, e, False) + I.flatter(a, b, e, base[near])
            out[near] = np.minimum(base[near] + w * d, I.at(I.top, a, e) + I.C['shape']['brow'] + 0.4 * (d - I.C['shape']['out']) - b)
        return out
    return quick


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
        I.quick = field_cache(I)
        tiles, tris = bake(I, box)
        write_clf(os.path.join(folder, name + '.clf'), tiles)
        sp = spots(I, tiles)
        np.asarray(sp, '<f4').tofile(os.path.join(folder, name + '.spots'))
        (np.clip(I.want, 0, 1) * 255 + 0.5).astype(np.uint8).tofile(os.path.join(folder, name + '.cover'))
        print('   bushes along the top %d, in cracks and on ledges %d; stones on land %d, at the water %d' % tuple((sp[:, 6] == k).sum() for k in range(4)))
        print('%s: %d pieces, %d points, %d triangles, %.0f s' % (name, len(tiles), sum(len(t[0]) for t in tiles), tris, time.time() - t0))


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
