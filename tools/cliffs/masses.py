"""D1 (plots, checks and cliffs run): the great shapes of the sea cliffs, hewn out of flat faces.

A cliff is divided into buttresses. In each one the beds are straight planes in space that lean one way, so that every edge and every crack
runs straight, whether the ground is steep or gentle. A buttress is divided along its beds into slabs of very uneven width, and each slab
now and then across them. Every piece is a flat face laid against the ground there, standing out or back by up to a few metres and turned
a little, so that one edge of it catches the light and the other throws a shadow. Between some buttresses a gully goes in to the ground.

field(x, y, z) says how far inside this rock a place is (metres, less than 0 outside) and which piece it belongs to.
Numbers: data/cliff_look.json solid.masses
"""
import numpy as np
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

BIG = 4000.0


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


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
        s.sb, s.cb = np.zeros(R), np.zeros(R)
        pieces, strips, s.first = [], [], []
        order = np.argsort(own, kind='stable')
        cuts = np.searchsorted(own[order], np.arange(R + 1))
        for a in range(R):
            m = order[cuts[a]:cuts[a + 1]]
            s.one(a, P[m], n[m], steep[m], pieces, strips, r)
        # pieces: normal, constant, u from, to, t from, to, tilt of its ends, slope, tone, how broken
        s.p = np.array([p for p in pieces])
        s.s_u = np.array([v[0] for v in strips])                     # key of the strip's first edge: buttress * BIG + u
        s.s_k = np.array([v[1] for v in strips])
        s.s_p = np.array([v[2] for v in strips])                     # its first piece
        s.s_r = np.array([v[3] for v in strips])
        s.p_t = np.array([p[-1] for p in pieces])                    # key of a piece: strip * BIG + t from
        s.pair = r.random((64, 64, 3))
        print('   buttresses %d, slabs %d, flat faces %d' % (R, len(strips), len(pieces)))

    def plan(s, x, y, z):
        """A place moved down along the beds to the level of the sea, so that the seams between buttresses lean as the beds do."""
        I = s.I
        k = s.cot * y
        w = 0.7 * I.k1(x / 11.0, y / 11.0 + 3.0, z / 11.0) + 1.5 * I.n3(x / 37.0 + 9.0, y / 37.0, z / 37.0)
        return np.stack([x - I.at(s.ex, x, z) * k + w, z - I.at(s.ez, x, z) * k - w], 1)

    def one(s, a, P, n, steep, pieces, strips, r):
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
                broad = r.random() < 0.35 + 0.4 * calm
            else:
                for _ in range(r.integers(1, 4)):
                    e.append(e[-1] + r.uniform(*M['narrow']) * (1.0 + 0.8 * calm))
                broad = True
        e = np.array(e)
        turn = r.normal(0, np.radians(M['turned']))                  # the whole buttress turned a little about the upright
        beside = []                                                  # the faces of the slab before this one
        saw = (1.0 if r.random() < 0.5 else -1.0)
        off = r.normal(0, M['off'][0])
        up = 1.0 if r.random() < 0.5 else -1.0
        mean = n.mean(0)
        for k in range(len(e) - 1):
            m = np.nonzero((u >= e[k]) & (u < e[k + 1]))[0]
            wide = e[k + 1] - e[k]
            sid = len(strips)
            strips.append((a * BIG + e[k] + 0.5 * BIG, r.uniform(-1, 1) * M['aslant'], len(pieces), a))
            kap = strips[-1][1]
            up = -up
            so = up * r.uniform(M['off'][1] * 0.25, M['off'][1]) * min(1.0, wide / 4.0 + 0.3)
            tt_of = v + kap * (u - 0.5 * (e[k] + e[k + 1]))
            tv = v[m] + kap * (u[m] - 0.5 * (e[k] + e[k + 1]))
            if len(m) < 5:
                ends = [(-BIG * 0.4, BIG * 0.4, np.arange(len(P)) if len(m) == 0 else m)]
                if len(m) == 0:
                    ends = [(-BIG * 0.4, BIG * 0.4, np.argsort(np.abs(u - 0.5 * (e[k] + e[k + 1])))[:12])]
            else:
                ends = s.ends(P[m], n[m], tv, m, r)
            tilt = saw * np.radians(r.uniform(*M['saw'])) * min(1.0, 5.0 / wide + 0.35)
            below = None
            here = []
            for j, (t0, t1, q) in enumerate(ends):
                nn = (0.75 - 0.3 * calm) * n[q].mean(0) + (0.25 + 0.3 * calm) * mean
                nn /= np.linalg.norm(nn)
                w = turn + tilt + np.radians(r.normal(0, 2.0))
                nn = nn + np.array([t[0], 0.0, t[1]]) * np.tan(w) * np.hypot(nn[0], nn[2])
                nn[1] += r.normal(0, 0.05)
                nn /= np.linalg.norm(nn)
                b = P[q] @ nn
                kk = M['gentle'] + (1.0 - M['gentle']) * float(smoothstep(M['sheer'][0], M['sheer'][1], float(np.mean(steep[q]))))
                least = float(np.percentile(b, 50)) + M['least']
                if below is None:
                    at = float(np.percentile(b, 65)) + (M['out'] + off + so + 0.4 * M['back'] * (len(ends) - 1)) * kk
                else:
                    # higher up the slab lies further back, so that there is a ledge and no roof; now and then it hangs over a little
                    x = P[q[np.argsort(tt_of[q])[:max(3, len(q) // 12)]]].mean(0)
                    step = max(M['back'] * r.uniform(0.3, 1.8) * kk, M['step']) if r.random() < 0.9 else -M['step']
                    at = nn @ x + (below[1] - below[0] @ x) - step
                    at = min(at, float(np.percentile(b, 65)) + (M['out'] + off + abs(so) + M['back']) * kk)
                at = max(at, least)
                # beside the slab before it stands at least a step out or back, or the edge between them would be a ragged line
                if beside:
                    x = P[q[np.argsort(np.abs(u[q] - e[k]))[:max(3, len(q) // 12)]]].mean(0)
                    tx = float(tt_of[q].mean())
                    n0, c0 = min(beside, key=lambda v: 0.0 if v[0] <= tx < v[1] else min(abs(v[0] - tx), abs(v[1] - tx)))[2:]
                    by = (at - nn @ x) - (c0 - n0 @ x)
                    if abs(by) < M['step']:
                        at += (M['step'] if by >= 0 or at - M['step'] < least else -M['step']) - by
                below = (nn, at)
                here.append((t0, t1, nn, at))
                rough = float(np.clip(r.random() ** 2.2 + 0.6 * (wide < 3.0) * r.random() + 0.35 * (1.0 - kk), 0, 1))
                pieces.append((nn[0], nn[1], nn[2], at, e[k], e[k + 1], t0, t1, kap, float(np.clip(r.normal(0, 1), -2, 2)), rough, sid * BIG + t0 + 0.5 * BIG))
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

    # ---- asking
    def frame(s, a, x, y, z):
        d0, d1, d2 = x - s.at0[a, 0], y - s.at0[a, 1], z - s.at0[a, 2]
        al = d0 * s.e[a, 0] + d2 * s.e[a, 1]
        return al * s.sb[a] - d1 * s.cb[a], al * s.cb[a] + d1 * s.sb[a]

    def region(s, who):
        """The buttress of a piece."""
        return s.s_r[(s.p_t[who] // BIG).astype(int)]

    def pattern(s, who, x, y, z):
        """Where a place lies in the pattern of fine slabs and cracks: across the beds, and along them measured on the piece's own face, so
        that nothing is stretched on a slope. Every piece has its own part of the pattern."""
        a = s.region(who)
        p = s.p[who]
        d0, d1, d2 = x - s.at0[a, 0], y - s.at0[a, 1], z - s.at0[a, 2]
        al = d0 * s.e[a, 0] + d2 * s.e[a, 1]
        w = d0 * s.o[a, 0] + d2 * s.o[a, 1]
        u = al * s.sb[a] - d1 * s.cb[a]
        up = d1 * np.hypot(p[:, 0], p[:, 2]) - w * p[:, 1]
        return u + 23.0 * p[:, 9], al * s.cb[a] + up * s.sb[a] + 50.0 * p[:, 9]

    def lay(s, who, way, x, y, z):
        """The same as metres along the level line and up the face, which is what the shader wants (its beds all lean alike). way: 0 on the
        piece's own face, 1 on the side of a step, 2 on a ledge, 3 where it looks straight out all the same."""
        u, t = s.pattern(who, x, y, z)
        b = np.radians(s.M['lean'][0])
        a = s.region(who)
        d0, d2 = x - s.at0[a, 0], z - s.at0[a, 2]
        al, w = d0 * s.e[a, 0] + d2 * s.e[a, 1], d0 * s.o[a, 0] + d2 * s.o[a, 1]
        o = 31.0 * s.p[who, 9]
        k, v = u * np.sin(b) + t * np.cos(b), t * np.sin(b) - u * np.cos(b)
        return np.choose(way, [k, w + o, al + o, al + o]), np.choose(way, [v, y, -w, y])

    def seam(s, x, y, z):
        """Metres to the next buttress."""
        q = s.plan(x, y, z)
        _, i = s.tree.query(q, k=2)
        pa, pb = s.mid[i[:, 0]], s.mid[i[:, 1]]
        return (((q - pb) ** 2).sum(1) - ((q - pa) ** 2).sum(1)) / (2.0 * np.hypot(*(pa - pb).T) + 1e-6) * s.sb[i[:, 0]]

    def inside(s, a, x, y, z, fine):
        """How far inside the pieces of buttress a, and in which piece."""
        I, M = s.I, s.M
        u, t = s.frame(a, x, y, z)
        if fine:
            k1, k2 = I.k1(x / 5.0, y / 5.0, z / 5.0), I.k2(x / 5.0, y / 5.0, z / 5.0)
            u = u + M['worn'][0] * k1 + M['worn'][1] * I.k2(x / 1.7, y / 1.7, z / 1.7)
            t = t + M['worn'][0] * 1.6 * k2 + M['worn'][1] * 1.6 * I.k1(x / 1.7, y / 1.7, z / 1.7)
            chip = M['chip'] * np.clip(I.k2(x / 2.6 + 0.3, y / 2.6, z / 2.6 + 0.7) - 0.4, 0.0, 1.3)
        else:
            chip = 0.0
        key = a * BIG + 0.5 * BIG
        first = np.searchsorted(s.s_u, a * BIG + 1.0)                # the buttress's first and last strip
        last = np.searchsorted(s.s_u, (a + 1) * BIG - 1.0) - 1
        k0 = np.clip(np.searchsorted(s.s_u, key + u, side='right') - 1, first, last)
        best = np.full(len(x), -1e9)
        who = np.zeros(len(x), int)
        np_ = len(s.p)
        for dk in (0, -1, 1):
            k = np.clip(k0 + dk, first, last)
            p0 = s.p[s.s_p[k]]
            tt = t + p0[:, 8] * (u - 0.5 * (p0[:, 4] + p0[:, 5]))
            j0 = np.clip(np.searchsorted(s.p_t, k * BIG + 0.5 * BIG + tt, side='right') - 1, 0, np_ - 1)
            for dj in ((0, -1, 1) if dk == 0 else (0,)):
                j = np.clip(j0 + dj, 0, np_ - 1)
                if dj:
                    same = (np.floor(s.p_t[j] / BIG) == k)
                    j = np.where(same, j, j0)
                p = s.p[j]
                face = p[:, 3] - (p[:, 0] * x + p[:, 1] * y + p[:, 2] * z)
                lo = np.where(k == first, 1e3, u - p[:, 4])
                hi = np.where(k == last, 1e3, p[:, 5] - u)
                side = np.minimum(lo, hi)
                end = np.minimum(tt - p[:, 6], p[:, 7] - tt)
                side = np.minimum(side, end)
                f = np.minimum(face, side)
                if fine:
                    f = np.minimum(f, (face + side) * 0.7071 - chip)
                m = f > best
                best = np.where(m, f, best)
                who = np.where(m, j, who)
        return best, who

    def field(s, x, y, z, base, fine=True):
        """base: how far inside the smooth ground the place is. Returns how far inside the rock, the piece, metres to the next buttress."""
        M = s.M
        q = s.plan(x, y, z)
        _, i = s.tree.query(q, k=2)
        a, b = i[:, 0], i[:, 1]
        pa, pb = s.mid[a], s.mid[b]
        gap = np.hypot(*(pa - pb).T) + 1e-6
        bd = (((q - pb) ** 2).sum(1) - ((q - pa) ** 2).sum(1)) / (2.0 * gap) * s.sb[a]
        f, who = s.inside(a, x, y, z, fine)
        f = np.minimum(f, bd)
        m = bd < 6.0
        if m.any():
            g, w2 = s.inside(b[m], x[m], y[m], z[m], fine)
            g = np.minimum(g, -bd[m])
            o = g > f[m]
            f[m] = np.where(o, g, f[m])
            who[m] = np.where(o, w2, who[m])
            # a gully between some of them, open like a V
            lo, hi = np.minimum(a, b)[m] % 64, np.maximum(a, b)[m] % 64
            r = s.pair[lo, hi]
            deep = np.where(r[:, 0] < M['gullies'], 0.0, 9.0)
            k = M['open'][0] + (M['open'][1] - M['open'][0]) * r[:, 1]
            f[m] = np.minimum(f[m], (M['floor'] + deep + bd[m] * k + base[m]) / np.sqrt(1.0 + k * k))
        return f, who, bd
