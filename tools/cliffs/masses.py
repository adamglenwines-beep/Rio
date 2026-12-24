"""D1 (plots, checks and cliffs run): the great shapes of the sea cliffs, hewn out of flat faces.

A cliff is divided into buttresses. In each one the beds are straight planes in space that lean one way, so that every edge and every crack
runs straight, whether the ground is steep or gentle. A buttress is divided along its beds into slabs of very uneven width, and each slab
now and then across them. Every piece is a flat face laid against the ground there, standing out or back by up to a few metres and turned
a little, so that one edge of it catches the light and the other throws a shadow. Between some buttresses a gully goes in to the ground.

solid.py says how far inside this rock a place is. Numbers: data/cliff_look.json solid.masses
"""
import numpy as np
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

import solid

BIG = 4000.0


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def flat(P, n, by, mean):
    """The flat face that lies best along the ground at these places: which way it looks. by: how much of it is that, the rest the whole buttress."""
    k = n.mean(0)
    k /= np.linalg.norm(k)
    if len(P) > 8:
        d = P - P.mean(0)
        _, _, v = np.linalg.svd(d.T @ d)
        v = v[2] if v[2] @ k > 0 else -v[2]
        if v @ k > 0.7:
            k = v
    k = by * k + (1.0 - by) * mean / np.linalg.norm(mean)
    return k / np.linalg.norm(k)


class Masses:
    def __init__(s, I, C):
        s.I, s.M = I, C
        M = C
        r = np.random.default_rng(I.seed + 31)
        # ---- which way the beds go: along the cliffs, the same way round as the island's own measure (along.py)
        sz, sx = np.gradient(gaussian_filter(I.S, 3.0), I.cell)
        k = np.hypot(sx, sz) + 1e-6
        s.ex, s.ez = sx / k, sz / k
        hw = gaussian_filter(I.h, M['smooth'] / I.cell)
        s.gz, s.gx = np.gradient(hw, I.cell)
        # ---- the bare face as points about a metre apart
        k = np.arange(-I.half + 1.0, I.half - 1.0, 1.0)
        z, x = [a.ravel() for a in np.meshgrid(k, k, indexing='ij')]
        w = (I.at(I.want, x, z) > 0.05) & (I.at(I.steep, x, z) > 0.08) & (I.at(I.sd, x, z) > -1.5)
        x, z = x[w], z[w]
        rise = np.hypot(I.at(I.gx, x, z), I.at(I.gz, x, z)) / I.cell
        many = np.clip(np.ceil(rise / 1.2), 1, 14).astype(int)
        i = np.repeat(np.arange(len(x)), many)
        x, z = x[i] + r.uniform(-0.5, 0.5, len(i)), z[i] + r.uniform(-0.5, 0.5, len(i))
        y = I.at(I.hs, x, z, 3)
        n = np.stack([-I.at(s.gx, x, z), np.ones(len(x)), -I.at(s.gz, x, z)], 1)
        n /= np.linalg.norm(n, axis=1, keepdims=True)
        steep = I.at(I.steep, x, z)
        P = np.stack([x, y, z], 1)
        s.O, s.N = I.free(P)                                         # room before the ground and behind it
        # ---- buttresses: middles spread unevenly over the bare face
        s.cot = 1.0 / np.tan(np.radians(M['lean'][0]))
        q = s.plan(x, y, z)
        far = M['wide'][0] + (M['wide'][1] - M['wide'][0]) * r.random(len(x)) ** 1.3
        free = np.ones(len(x), bool)
        tree = cKDTree(q)
        keep = []
        for j in r.permutation(len(x)):
            if free[j]:
                keep.append(j)
                free[tree.query_ball_point(q[j], far[j])] = False
        s.mid = q[np.array(keep)]
        s.tree = cKDTree(s.mid)
        R = len(s.mid)
        _, own = s.tree.query(q)
        s.e, s.o, s.at0 = np.zeros((R, 2)), np.zeros((R, 2)), np.zeros((R, 3))
        s.sb, s.cb, s.out = np.zeros(R), np.zeros(R), np.zeros((R, 3))
        pieces, strips, s.first = [], [], []
        order = np.argsort(own, kind='stable')
        cuts = np.searchsorted(own[order], np.arange(R + 1))
        for a in range(R):
            m = order[cuts[a]:cuts[a + 1]]
            s.one(a, m, P[m], n[m], steep[m], pieces, strips, r)
        # pieces: normal, constant, u from, to, t from, to, tilt of its ends, slope, tone, how broken
        s.p = np.array([p for p in pieces])
        s.s_u = np.array([v[0] for v in strips])                     # key of the strip's first edge: buttress * BIG + u
        s.s_k = np.array([v[1] for v in strips])
        s.s_p = np.array([v[2] for v in strips])                     # its first piece
        s.s_r = np.array([v[3] for v in strips])
        s.p_t = np.array([p[11] for p in pieces])                    # key of a piece: strip * BIG + t from; and last the buttress
        s.pair = r.random((64, 64, 3))
        s.frames(R, r)
        print('   buttresses %d, slabs %d, flat faces %d' % (R, len(strips), len(pieces)))

    def plan(s, x, y, z):
        """A place moved down along the beds to the level of the sea, so that the seams between buttresses lean as the beds do."""
        I = s.I
        k = s.cot * y
        w = 0.7 * I.noise(0, x / 11.0, y / 11.0 + 3.0, z / 11.0, False) + 0.9 * I.noise(1, x / 37.0 + 9.0, y / 37.0, z / 37.0, True)
        return np.stack([x - I.at(s.ex, x, z) * k + w, z - I.at(s.ez, x, z) * k - w], 1)

    def one(s, a, own, P, n, steep, pieces, strips, r):
        """The slabs of one buttress."""
        M, I = s.M, s.I
        c = P.mean(0)
        s.at0[a] = c
        g = n[:, [0, 2]].mean(0)
        t = np.array([-g[1], g[0]])
        e0 = np.array([I.at(s.ex, P[:, 0], P[:, 2]).mean(), I.at(s.ez, P[:, 0], P[:, 2]).mean()])
        if np.hypot(*t) < 0.08:
            t = e0
        t = t / (np.hypot(*t) + 1e-9)
        if t @ e0 < 0:
            t = -t
        o = np.array([-t[1], t[0]])
        if o @ g < 0:
            o = -o
        s.e[a], s.o[a] = t, o
        lean = np.radians(M['lean'][0] + M['lean'][1] * float(np.clip(I.n1(c[:1] / 90.0, 0.5, c[2:] / 90.0)[0] + 0.35 * r.normal(), -1.6, 1.6)))
        s.sb[a], s.cb[a] = np.sin(lean), np.cos(lean)
        d = P - c
        al = d[:, [0, 2]] @ t
        u = al * s.sb[a] - d[:, 1] * s.cb[a]
        v = al * s.cb[a] + d[:, 1] * s.sb[a]
        # widths: a broad slab or two, then a narrow one or a few together
        e = [u.min() - r.uniform(0.0, 6.0)]
        broad = r.random() < 0.6
        calm = 1.0 - float(smoothstep(M['sheer'][0], M['sheer'][1], float(np.mean(steep))))       # low outcrops on a slope: few and broad slabs, little out of line
        while e[-1] < u.max():
            if broad:
                e.append(e[-1] + r.uniform(*M['broad']))
                broad = r.random() < M['many'] + 0.3 * calm
            else:
                for _ in range(r.integers(1, 3)):
                    e.append(e[-1] + r.uniform(*M['narrow']) * (1.0 + 0.8 * calm))
                broad = True
        e = np.array(e)
        turn = r.normal(0, np.radians(M['turned']))                  # the whole buttress turned a little about the upright
        beside = []                                                  # the faces of the slab before this one
        saw = (1.0 if r.random() < 0.5 else -1.0)
        up = 1.0 if r.random() < 0.5 else -1.0
        level = r.uniform(*M['level'])                               # how far out this buttress stands, as a share of the room there is
        mean = n.mean(0)
        s.out[a] = mean / np.linalg.norm(mean)
        O, N = s.O[own], s.N[own]
        for k in range(len(e) - 1):
            m = np.nonzero((u >= e[k]) & (u < e[k + 1]))[0]
            wide = e[k + 1] - e[k]
            sid = len(strips)
            strips.append((a * BIG + e[k] + 0.5 * BIG, r.uniform(-1, 1) * M['aslant'], len(pieces), a))
            kap = strips[-1][1]
            up = -up
            tt_of = v + kap * (u - 0.5 * (e[k] + e[k + 1]))
            if len(m) == 0:
                m = np.argsort(np.abs(u - 0.5 * (e[k] + e[k + 1])))[:12]
            if len(m) < 5:
                ends = [(-BIG * 0.4, BIG * 0.4, m)]
            else:
                ends = s.ends(P[m], n[m], tt_of[m], m, r)
            tilt = saw * np.radians(r.uniform(*M['saw'])) * min(1.0, 5.0 / wide + 0.35)
            # a slab stands out or back as a whole; a narrow one now and then lies right at the back, a slot in the face
            share = level + up * r.uniform(0.35, 1.0) * M['swing']
            if wide < 4.0 and r.random() < M['slot']:
                share = 0.0
            here = []
            for j, (t0, t1, q) in enumerate(ends):
                nn = flat(P[q], n[q], 0.7 - 0.3 * calm, mean)
                w = turn + tilt + np.radians(r.normal(0, 2.0))
                nn = nn + np.array([t[0], 0.0, t[1]]) * np.tan(w) * np.hypot(nn[0], nn[2])
                nn[1] += r.normal(0, 0.04)
                nn /= np.linalg.norm(nn)
                b = P[q] @ nn
                kk = M['gentle'] + (1.0 - M['gentle']) * float(smoothstep(M['sheer'][0], M['sheer'][1], float(np.mean(steep[q]))))
                # how far out it may stand, by what is free before the ground (boats, the brow, the grass beside it), and how far in, by how far the ground gives way
                hi = float(np.percentile(b + O[q], M['fits'][0]))
                lo = float(np.percentile(b - N[q], 100.0 - M['fits'][1]))
                if lo > hi:
                    at = 0.35 * lo + 0.65 * hi
                    lo = hi = at
                else:
                    c0 = 0.5 * (hi + lo)
                    half = min(0.5 * (hi - lo), 0.5 * M['most'] * kk)
                    c0 = min(c0 + 0.25 * (hi - c0), hi - half)
                    lo, hi = c0 - half, c0 + half
                    at = lo + (hi - lo) * float(np.clip(share + r.normal(0, 0.12), 0.0, 1.0))
                # beside the slab before it stands at least a step out or back, or the edge between them would be a ragged line
                if beside:
                    x = P[q[np.argsort(np.abs(u[q] - e[k]))[:max(3, len(q) // 12)]]].mean(0)
                    tx = float(tt_of[q].mean())
                    n0, c0 = min(beside, key=lambda v: 0.0 if v[0] <= tx < v[1] else min(abs(v[0] - tx), abs(v[1] - tx)))[2:]
                    by = (at - nn @ x) - (c0 - n0 @ x)
                    if abs(by) < M['step']:
                        at += (M['step'] if (by >= 0 and at + M['step'] < hi + 0.4) or at - M['step'] < lo - 0.4 else -M['step']) - by
                # higher up the slab lies further back, so that there is a ledge and no roof
                if here and r.random() < 0.92:
                    x = P[q[np.argsort(tt_of[q])[:max(3, len(q) // 12)]]].mean(0)
                    at = max(min(at, nn @ x + (here[-1][3] - here[-1][2] @ x) - M['ledge'] * r.uniform(0.1, 1.0) * kk), lo - 0.4)
                here.append((t0, t1, nn, at))
                rough = float(np.clip(r.random() ** 2.2 + 0.6 * (wide < 3.0) * r.random() + 0.35 * (1.0 - kk), 0, 1))
                pieces.append((nn[0], nn[1], nn[2], at, e[k], e[k + 1], t0, t1, kap, float(np.clip(r.normal(0, 1), -2, 2)), rough, sid * BIG + t0 + 0.5 * BIG, a))
            beside = here

    def ends(s, P, n, t, m, r):
        """Cut a slab across where the ground bends, and now and then anyway. Returns [from, to, its points]."""
        M = s.M
        todo = [(-BIG * 0.4, BIG * 0.4, np.arange(len(m)))]
        done = []
        while todo:
            t0, t1, q = todo.pop(0)
            tq = t[q]
            lo, hi = np.percentile(tq, 2), np.percentile(tq, 98)
            long = hi - lo
            nn = n[q].mean(0)
            nn /= np.linalg.norm(nn)
            b = P[q] @ nn
            bent = np.percentile(b, 95) - np.percentile(b, 5)
            cut = long > 2.2 * M['short'] and (bent > M['bent'] or r.random() < min(long / M['long'], 0.9) * 0.6)
            if cut:
                best, at = 1e9, 0.5 * (lo + hi)
                for f in np.linspace(lo + M['short'], hi - M['short'], 7):
                    a, c = q[tq < f], q[tq >= f]
                    if len(a) < 4 or len(c) < 4:
                        continue
                    v = 0.0
                    for g in (a, c):
                        ng = n[g].mean(0)
                        ng /= np.linalg.norm(ng)
                        v += np.var(P[g] @ ng) * len(g)
                    v *= r.uniform(0.7, 1.3)
                    if v < best:
                        best, at = v, f
                a, c = q[tq < at], q[tq >= at]
                if len(a) >= 3 and len(c) >= 3:
                    todo.append((t0, at, a))
                    todo.append((at, t1, c))
                    continue
            done.append((t0, t1, q))
        done.sort(key=lambda v: v[0])
        return [(a, b, m[q]) for a, b, q in done]

    def frames(s, R, r):
        """The measures of each buttress for its pictures: U along it, V up its face, W out of it, and how the beds run on the face. They are
        rounded as the skin's points carry them (make_cliffs.py finish), so that the game's shader works with the very same numbers."""
        s.fr = np.zeros((R, 13))
        s.know = np.zeros((R, 4))                                    # what the points carry: way round, tilt, bed, chance
        for a in range(R):
            U = np.array([s.e[a, 0], 0.0, s.e[a, 1]])
            W = s.out[a] - U * (s.out[a] @ U)
            W /= np.linalg.norm(W)
            th = np.arctan2(U[2], U[0])
            level = np.array([-U[2], 0.0, U[0]])
            ph = np.arctan2(W[1], W @ level)                         # how far the face looks up, seen from the level line's one side
            th, ph = np.round(th, 4), np.round(ph, 4)
            U = np.array([np.cos(th), 0.0, np.sin(th)])
            W = np.array([-np.sin(th) * np.cos(ph), np.sin(ph), np.cos(th) * np.cos(ph)])
            V = np.array([np.sin(th) * np.sin(ph), np.cos(ph), -np.cos(th) * np.sin(ph)])
            if V[1] < 0:
                V = -V
            bed = np.arctan2(s.sb[a], s.cb[a] * V[1])
            bed = np.round(bed / np.pi * 255.0) / 255.0
            ch = np.round(r.random() * 255.0) / 255.0
            s.know[a] = th, ph, bed, ch
            s.fr[a] = [*U, *V, *W, np.cos(bed * np.pi), np.sin(bed * np.pi), 40.0 * ch, 40.0 * ((ch * 7.31) % 1.0)]

    def pack(s):
        """All of it for solid.py."""
        size = 8.0
        lo = s.mid.min(0) - 60.0
        n = np.ceil((s.mid.max(0) + 60.0 - lo) / size).astype(int)
        at, many, of = np.zeros(n, int), np.zeros(n, int), []
        for i in range(n[0]):
            for j in range(n[1]):
                c = lo + (np.array([i, j]) + 0.5) * size
                d, _ = s.tree.query(c, k=2)
                q = s.tree.query_ball_point(c, d[1] + 1.5 * size)
                at[i, j], many[i, j] = len(of), len(q)
                of += q
        return solid.Mass(s.mid, at, many, np.array(of), lo, size, s.e, s.o, s.at0, s.sb, s.cb, s.fr, s.p, s.s_u, s.s_k, s.s_p, s.p_t, s.pair, s.cot)
