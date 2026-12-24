"""D1 (plots, checks and cliffs run): how far inside the rock is a place? The great shapes of masses.py and everything finer, worked out
place by place in numba (pip install numba), because the skin (make_cliffs.py) and its pictures (atlas.py) ask some hundred million times.

solid(G, x, y, z, fine) > 0 inside the rock. fine 0: only what the points of the skin can carry. 1: with chipped edges, cracks that fade out,
and joints: what the pictures of the skin are made of. Metres in the island's own square.
"""
import math
from collections import namedtuple

import numpy as np
from numba import njit, prange

BIG = 4000.0
Ground = namedtuple('Ground', 'h hs cos top want boats sd tall gx gz ex ez S half cell n rim rim_at rim_step nk nb level')
Mass = namedtuple('Mass', 'mid cell_at cell_n cell_i cell_lo cell_size e o at0 sb cb fr p s_u s_k s_p p_t pair cot')
# room: lip, lip_by, most, notch wall, notch apron, notch height, crown, crown_by, brow
Shape = namedtuple('Shape', 'room warp chip round gully crack joint foot mast low_tile low_px low_size low_by gapes')


@njit(cache=True, inline='always')
def bil(g, half, cell, x, z):
    n = g.shape[0]
    a = min(max((x + half) / cell, 0.0), n - 1.001)
    b = min(max((z + half) / cell, 0.0), n - 1.001)
    i, j = int(a), int(b)
    a -= i
    b -= j
    return (g[j, i] * (1 - a) + g[j, i + 1] * a) * (1 - b) + (g[j + 1, i] * (1 - a) + g[j + 1, i + 1] * a) * b


@njit(cache=True)
def cub(g, half, cell, x, z):
    """A smooth surface through numbers that were filtered for it (scipy spline_filter)."""
    n = g.shape[0]
    a = min(max((x + half) / cell, 1.0), n - 2.001)
    b = min(max((z + half) / cell, 1.0), n - 2.001)
    i, j = int(a), int(b)
    a -= i
    b -= j
    a2, b2 = a * a, b * b
    wa = ((1 - a) ** 3 / 6, (3 * a2 * a - 6 * a2 + 4) / 6, (-3 * a2 * a + 3 * a2 + 3 * a + 1) / 6, a2 * a / 6)
    wb = ((1 - b) ** 3 / 6, (3 * b2 * b - 6 * b2 + 4) / 6, (-3 * b2 * b + 3 * b2 + 3 * b + 1) / 6, b2 * b / 6)
    v = 0.0
    for q in range(4):
        r = 0.0
        jj = min(max(j + q - 1, 0), n - 1)
        for p in range(4):
            r += wa[p] * g[jj, min(max(i + p - 1, 0), n - 1)]
        v += wb[q] * r
    return v


@njit(cache=True, inline='always')
def ss(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3 - 2 * t)


@njit(cache=True)
def noise(N, k, x, y, z, smooth):
    """Random numbers on a lattice repeating every 32 steps, spread about 1; smooth: worn round, else straight between the steps."""
    fx, fy, fz = math.floor(x), math.floor(y), math.floor(z)
    a, b, c = x - fx, y - fy, z - fz
    if smooth:
        a, b, c = a * a * (3 - 2 * a), b * b * (3 - 2 * b), c * c * (3 - 2 * c)
    i, j, l = int(fx) & 31, int(fy) & 31, int(fz) & 31
    i1, j1, l1 = (i + 1) & 31, (j + 1) & 31, (l + 1) & 31
    v0 = (N[k, i, j, l] * (1 - a) + N[k, i1, j, l] * a) * (1 - b) + (N[k, i, j1, l] * (1 - a) + N[k, i1, j1, l] * a) * b
    v1 = (N[k, i, j, l1] * (1 - a) + N[k, i1, j, l1] * a) * (1 - b) + (N[k, i, j1, l1] * (1 - a) + N[k, i1, j1, l1] * a) * b
    return (v0 * (1 - c) + v1 * c) * 1.7


@njit(cache=True, inline='always')
def rnd(a, b, c):
    """A chance number from 0 to 1 that belongs to three whole numbers."""
    h = (int(a) * 73856093) ^ (int(b) * 19349663) ^ (int(c) * 83492791)
    h = (h ^ (h >> 13)) * 1274126177
    h = h ^ (h >> 16)
    return (h & 0xFFFFFF) / 16777215.0


@njit(cache=True, inline='always')
def smin(a, b, k):
    h = max(k - abs(a - b), 0.0) / k
    return min(a, b) - h * h * k * 0.25


@njit(cache=True)
def plan(G, M, x, y, z):
    """A place moved down along the beds to the level of the sea, so that the seams between buttresses lean as the beds do."""
    k = M.cot * y
    w = 0.7 * noise(G.nk, 0, x / 11.0, y / 11.0 + 3.0, z / 11.0, False) + 0.9 * noise(G.nk, 1, x / 37.0 + 9.0, y / 37.0, z / 37.0, True)
    return x - bil(G.ex, G.half, G.cell, x, z) * k + w, z - bil(G.ez, G.half, G.cell, x, z) * k - w


@njit(cache=True)
def two(M, qx, qz):
    """The nearest two middles of buttresses."""
    i = min(max(int((qx - M.cell_lo[0]) / M.cell_size), 0), M.cell_at.shape[0] - 1)
    j = min(max(int((qz - M.cell_lo[1]) / M.cell_size), 0), M.cell_at.shape[1] - 1)
    a, b, da, db = 0, 0, 1e18, 1e18
    s = M.cell_at[i, j]
    for q in range(s, s + M.cell_n[i, j]):
        k = M.cell_i[q]
        d = (M.mid[k, 0] - qx) ** 2 + (M.mid[k, 1] - qz) ** 2
        if d < da:
            b, db, a, da = a, da, k, d
        elif d < db:
            b, db = k, d
    return a, b, da, db


@njit(cache=True)
def tile(T, px, x, y):
    h, w = T.shape
    x, y = x / px - 0.5, y / px - 0.5
    fx, fy = math.floor(x), math.floor(y)
    a, b = x - fx, y - fy
    i, j = int(fx) % w, int(fy) % h
    i1, j1 = (i + 1) % w, (j + 1) % h
    return (T[j, i] * (1 - a) + T[j, i1] * a) * (1 - b) + (T[j1, i] * (1 - a) + T[j1, i1] * a) * b


@njit(cache=True)
def frame(M, a, x, y, z):
    """The three measures of a buttress: along it, up its face, out of it; and the same first two turned so that the second runs with the beds."""
    F = M.fr[a]
    u = F[0] * x + F[2] * z
    v = F[3] * x + F[4] * y + F[5] * z
    w = F[6] * x + F[7] * y + F[8] * z
    return u, v, w, u * F[10] - v * F[9] + F[11], u * F[9] + v * F[10] + F[12]


@njit(cache=True)
def inside(G, M, P, a, x, y, z, fine):
    """How far inside the pieces of buttress a, and in which piece."""
    d0, d1, d2 = x - M.at0[a, 0], y - M.at0[a, 1], z - M.at0[a, 2]
    al = d0 * M.e[a, 0] + d2 * M.e[a, 1]
    u = al * M.sb[a] - d1 * M.cb[a]
    t = al * M.cb[a] + d1 * M.sb[a]
    W = P.warp
    # edges of slabs are broken, not cut: they wander, in long bits and in short ones
    u0, t0 = u, t
    u = u + W[0] * noise(G.nk, 0, x / 5.0, y / 5.0, z / 5.0, False)
    t = t + W[0] * 1.6 * noise(G.nk, 2, x / 5.0, y / 5.0, z / 5.0, False)
    chip = 0.0
    if fine:
        k1 = noise(G.nk, 3, x / 1.3, y / 1.3, z / 1.3, False)
        k2 = noise(G.nk, 2, x / 0.45, y / 0.45, z / 0.45, False)
        u += W[1] * k1 + W[2] * k2
        t += W[1] * 1.3 * noise(G.nk, 1, x / 1.5, y / 1.5, z / 1.5, False) + W[2] * k2
        chip = P.chip * min(max(noise(G.nk, 2, x / 2.2 + 0.3, y / 2.2, z / 2.2 + 0.7, False) - 0.1, 0.0), 1.2)
    key = a * BIG + 0.5 * BIG
    first = np.searchsorted(M.s_u, a * BIG + 1.0)
    last = np.searchsorted(M.s_u, (a + 1) * BIG - 1.0) - 1
    k0 = min(max(np.searchsorted(M.s_u, key + u, side='right') - 1, first), last)
    best, who = -1e9, 0
    face_of = 0.0
    np_ = len(M.p)
    for dk in range(-1, 2):
        k = k0 + dk
        if k < first or k > last:
            continue
        q = M.p[M.s_p[k]]
        tt = t + q[8] * (u - 0.5 * (q[4] + q[5]))
        j0 = min(max(np.searchsorted(M.p_t, k * BIG + 0.5 * BIG + tt, side='right') - 1, 0), np_ - 1)
        for dj in range(-1, 2):
            if dj and dk:
                continue
            j = j0 + dj
            if j < 0 or j >= np_ or math.floor(M.p_t[j] / BIG) != k:
                continue
            q = M.p[j]
            face = q[3] - (q[0] * x + q[1] * y + q[2] * z)
            lo = 1e3 if k == first else u - q[4]
            hi = 1e3 if k == last else q[5] - u
            side = min(min(lo, hi), min(tt - q[6], q[7] - tt))
            f = smin(face, side, P.round[0])
            if fine:
                f = smin(f, (face + side) * 0.7071 - chip, 0.12)
            if f > best:
                best, who, face_of = f, j, face
    f = best
    # a great crack at the edge between two slabs, nearly the whole height, narrowing inward and along
    if f > -3.0 and f < 5.0:
        E = P.crack
        f0 = f
        for dk in range(0, 2):
            k = k0 + dk
            if k <= first or k > last or rnd(k, a, 41) > E[13]:
                continue
            r = rnd(k, a, 43)
            g = min(max(0.85 + 0.55 * noise(G.nk, 3, k * 4.13 + a * 1.7, t0 / 13.0, 9.5, True), 0.0), 1.0)
            if g <= 0.0:
                continue
            d = u - M.p[M.s_p[k], 4]
            deep = E[15] * g * (0.4 + 0.9 * rnd(k, a, 47))
            wide = E[14] * g * (0.3 + 1.2 * r * r) + (0.0 if fine else 0.36)
            f = min(f, max((abs(d) - wide * max(1.0 - 0.75 * max(f0, 0.0) / deep, 0.12 if fine else 0.4)) * 0.9, f0 - deep))
        f = cracks(G, M, P, a, who, f, x, y, z, u0, t0, fine)
    return f, who


@njit(cache=True)
def cracks(G, M, P, a, who, f, x, y, z, u, t, fine):
    """Long cracks along the beds that open and fade out again, one lip a little higher than the other; every few a great cleft that runs
    nearly the whole height; and joints across between two of them. Not fine: only the great ones, wide enough for the skin's points."""
    C, J = P.crack, P.joint
    rough = M.p[who, 10]
    # the cracks of a buttress lie at uneven distances
    every = C[0]
    s = u / every
    s += 0.35 * noise(G.nk, 1, u / (every * 2.7), a * 3.1, 0.0, True)
    wob = C[1] * noise(G.nk, 0, x / 3.1, y / 3.1, z / 3.1, False)
    if fine:
        wob += C[2] * noise(G.nk, 3, x / 0.7, y / 0.7, z / 0.7, False)
    f0 = f
    k = math.floor(s)
    for i in range(-3, 4):
        kk = k + i
        great = rnd(kk, a, 13) < C[9]
        if not (great or (fine and -2 < i < 2)):
            continue
        r = rnd(kk, a, 11)
        d = (s - (kk + 0.5 + 0.7 * (r - 0.5))) * every + wob + 0.05 * (rnd(kk, a, 5) - 0.5) * t
        some = noise(G.nk, 3, kk * 5.37 + a * 1.9, t / C[3], 0.5, True)
        some = 0.75 + 0.45 * some if great else some + C[4] + (rough - 0.4) * C[5]
        if some <= 0.0:
            continue
        g = min(some, 1.0)
        # one lip stands out, falling away to nothing further off
        way = 1.0 if rnd(kk, a, 7) > 0.5 else -1.0
        if d * way > 0.0:
            f += (C[12] if great else C[6]) * g * (0.4 + rnd(kk, a, 9)) * max(1.0 - d * way / ((2.6 if great else 0.7) * every), 0.0)      # (a flat slope, no ridge)
        wide = (C[10] if great else C[7]) * g * (0.35 + 1.3 * r * r)
        deep = (C[11] if great else C[8]) * g * (0.4 + rnd(kk, a, 3))
        if not fine:
            wide += 0.25
        # it narrows inward
        f = min(f, max((abs(d) - wide * max(1.0 - 0.6 * max(f0, 0.0) / deep, 0.2)) * 0.8, f0 - deep))
    if not fine:
        return f
    # joints across
    c = math.floor(s)
    jt = (t + 0.25 * u * (rnd(c, a, 21) - 0.5) + 1.7 * wob) / (J[0] * (0.5 + 1.2 * rnd(c, a, 23)))
    m = math.floor(jt)
    for i in range(-1, 2):
        r = rnd(m + i, c, a + 31)
        if r < J[1] * (0.4 + 1.2 * rough):
            d = (jt - (m + i + 0.5 + 0.6 * (rnd(m + i, c, a + 77) - 0.5))) * J[0]
            f = min(f, max((abs(d) - J[2] * (0.4 + r)) * 0.8, f0 - J[3] * (0.3 + rnd(m + i, c, a + 5))))
            if d > 0.0:
                f -= J[4] * rnd(m + i, c, a + 6) * max(1.0 - d / 1.2, 0.0)
    return f


@njit(cache=True)
def field(G, M, P, x, y, z, base, fine):
    """How far inside the rock, the piece, metres to the next buttress."""
    qx, qz = plan(G, M, x, y, z)
    a, b, da, db = two(M, qx, qz)
    gap = math.hypot(M.mid[a, 0] - M.mid[b, 0], M.mid[a, 1] - M.mid[b, 1]) + 1e-6
    bd = (db - da) / (2.0 * gap) * M.sb[a]
    f, who = inside(G, M, P, a, x, y, z, fine)
    f = min(f, bd)
    if bd < 7.0:
        g, w2 = inside(G, M, P, b, x, y, z, fine)
        g = min(g, -bd)
        if g > f:
            f, who = g, w2
        lo, hi = min(a, b) % 64, max(a, b) % 64
        r = M.pair[lo, hi]
        if r[0] < P.gully[0]:
            # a gully between some of them: one side steep, the other open
            k = P.gully[1] + (P.gully[2] - P.gully[1]) * r[1]
            side = (1.0 if r[2] > 0.5 else -1.0) * (1.0 if a < b else -1.0)
            d = bd * (1.0 if side > 0 else P.gully[4]) * k
            f = smin(f, (P.gully[3] + d + base) / math.sqrt(1.0 + k * k), P.round[1])
    return f, who, bd


@njit(cache=True)
def ground(G, x, z):
    """The ground exactly as the game lays it: every square cut from its first corner to the opposite one."""
    a, b = (x + G.half) / G.cell, (z + G.half) / G.cell
    i, j = min(max(int(math.floor(a)), 0), G.n - 2), min(max(int(math.floor(b)), 0), G.n - 2)
    a, b = min(max(a - i, 0.0), 1.0), min(max(b - j, 0.0), 1.0)
    h00, h10, h01, h11 = G.h[j, i], G.h[j, i + 1], G.h[j + 1, i], G.h[j + 1, i + 1]
    return h00 + (a * (h10 - h00) + b * (h11 - h10) if a >= b else b * (h01 - h00) + a * (h11 - h01))


@njit(cache=True)
def rim(G, x, y, z):
    """Metres to the last grass or earth beside the rock."""
    R = G.rim
    a = min(max((x - G.rim_at[0]) / G.rim_step, 0.0), R.shape[0] - 1.001)
    b = min(max((y - G.rim_at[1]) / G.rim_step, 0.0), R.shape[1] - 1.001)
    c = min(max((z - G.rim_at[2]) / G.rim_step, 0.0), R.shape[2] - 1.001)
    i, j, k = int(a), int(b), int(c)
    a, b, c = a - i, b - j, c - k
    v = 0.0
    for p in range(2):
        for q in range(2):
            for r in range(2):
                v += R[i + p, j + q, k + r] * (a if p else 1 - a) * (b if q else 1 - b) * (c if r else 1 - c)
    return v


@njit(cache=True)
def blocks(B, a, b):
    """Broken pieces lying side by side: whose piece a place belongs to, how far its middle is (across, along), how far the next piece."""
    i, j = int(math.floor(a)), int(math.floor(b))
    best, nxt = 1e9, 1e9
    ca, cb, da, db = 0, 0, 0.0, 0.0
    for u in range(-1, 2):
        for v in range(-1, 2):
            p, q = (i + u) % 64, (j + v) % 64
            x, y = i + u + B[p, q, 0] - a, j + v + B[p, q, 1] - b
            d = math.hypot(x, y)
            if d < best:
                best, nxt, ca, cb, da, db = d, best, p, q, x, y
            elif d < nxt:
                nxt = d
    return ca, cb, da, db, nxt - best


@njit(cache=True)
def wild(G, P, S):
    """How much broken rock lies at the foot here: 0 little, 1 a wild apron of it."""
    return ss(P.foot[13], P.foot[14], noise(G.nk, 1, S / P.foot[0], 2.0, 0.3, True))


@njit(cache=True)
def shelf(G, P, x, y, z, fine):
    """The broken rock at the foot of a cliff: long tilted ledges of the same beds, broken off low: each stands up on one side and slopes
    away on the other; high against the wall, lower further out."""
    F = P.foot
    S = bil(G.S, G.half, G.cell, x, z)
    sd = bil(G.sd, G.half, G.cell, x, z)
    m = wild(G, P, S)
    out = F[1] + (F[2] - F[1]) * m
    wa, wb = F[5], F[6]
    kx = noise(G.nk, 0, x / 2.1, y / 2.1, z / 2.1, False)
    a = (S - 0.55 * y + 0.25 * kx) / wa - 0.45 * sd / wb
    b = -(sd + 0.35 * noise(G.nk, 2, x / 2.4, y / 2.4, z / 2.4, False)) / wb
    ca, cb, da, db, gap = blocks(G.nb, a, b)
    r0, r1, r2, r3 = G.nb[ca, cb, 2], G.nb[ca, cb, 3], G.nb[ca, cb, 4], G.nb[ca, cb, 5]
    k = min(max((b + db) * wb / out, 0.0), 1.6)
    top = (F[3] + (F[4] - F[3]) * m) * max(1.0 - k, 0.0) ** 1.4 + 0.15 + F[7] * (0.35 + 0.65 * m) * r0 * (1.0 - 0.4 * k) + 0.5 * max(sd, 0.0)
    if r1 < -1.0 + 2.0 * F[8] * k:
        top = -0.9
    top -= da * F[9] * (1.0 + 0.6 * r2) * wa + db * F[10] * r3 * wb
    top -= F[11] * max(1.0 - gap / 0.14, 0.0)
    if fine:
        top += 0.18 * noise(G.nk, 3, x / 0.9, y / 0.9, z / 0.9, False) + 0.08 * noise(G.nk, 2, x / 0.35, y / 0.35, z / 0.35, False)
    top -= 1.6 * max(-sd - out, 0.0) + 3.0 * max(F[12] - bil(G.boats, G.half, G.cell, x, z), 0.0)
    return (top - y) * 0.75 - 3.0 * (1.0 - bil(G.tall, G.half, G.cell, x, z))


@njit(cache=True)
def solid(G, M, P, x, y, z, fine):
    """How far inside the rock; which piece; how much of it is the broken rock at the foot; metres to the next buttress."""
    hs = cub(G.hs, G.half, G.cell, x, z)
    c = max(bil(G.cos, G.half, G.cell, x, z), 0.1)
    w = bil(G.want, G.half, G.cell, x, z)
    if 0.0 < w < 1.0:
        r = 0.75 * noise(G.nk, 1, x / 1.9, y / 5.0, z / 1.9, True) + 0.45 * noise(G.nk, 2, x / 1.5, y / 1.5, z / 1.5, True)
        w = max(ss(0.25, 0.75, w + r * P.gapes * 4.0 * w * (1.0 - w)), ss(0.55, 0.85, w))
    base = (hs - y) * c
    f, who, bd, low = base, -1, 9.0, 0.0
    B = P.room
    topm = cub(G.top, G.half, G.cell, x, z)
    if abs(base) < 10.0 and w > 0.001:
        f, who, bd = field(G, M, P, x, y, z, base, fine)
        a = int(M.p[who, 12])
        if P.low_by > 0.0:
            _, _, _, s, t = frame(M, a, x, y, z)
            f += tile(P.low_tile, P.low_px, s, -t) * P.low_by * (0.6 + 0.8 * M.p[who, 10])
        room = min(B[0] + B[1] * rim(G, x, y, z), B[2])
        S = bil(G.S, G.half, G.cell, x, z)
        foot = B[3] + (B[4] - B[3]) * wild(G, P, S)
        room = min(room, P.round[2] + foot + (B[2] - foot) * ss(0.0, B[5], y))        # (the flat faces already keep to these two, nearly)
        room = min(room, P.round[2] + B[6] + B[7] * max(topm - y, 0.0))
        f = smin(f, base + room, P.round[1])
    f = base + (f - base) * w - 0.6 * (1.0 - w)
    f = min(f, (topm + B[8] - y) * 0.9)
    f = min(f, (bil(G.level, G.half, G.cell, x, z) - y + 0.5 * noise(G.nk, 1, x / 2.5, y / 2.5, z / 2.5, False)) * 0.9)
    g = (ground(G, x, z) - y) * c + 0.2 * w - 0.6 * (1.0 - w)
    f = max(f, g)
    if who >= 0 and -4.0 < y < 16.0:
        k = f
        if y < 9.0:
            s = shelf(G, P, x, y, z, fine)
            if s > k:
                low = ss(0.0, 0.3, s - k)
                k = s
        f = min(k, max(g, bil(G.boats, G.half, G.cell, x, z) - P.mast[0] + P.mast[1] * max(y - 2.5, 0.0)))
    return f, who, low, bd


@njit(cache=True, parallel=True)
def lattice(G, M, P, gx, gy, gz, use, clip):
    """The numbers on a lattice of places; far from the ground only whether it lies in or out."""
    F = np.empty((len(gx), len(gy), len(gz)), np.float32)
    for i in prange(len(gx)):
        for k in range(len(gz)):
            h = cub(G.hs, G.half, G.cell, gx[i], gz[k])
            c = max(bil(G.cos, G.half, G.cell, gx[i], gz[k]), 0.1)
            for j in range(len(gy)):
                b = (h - gy[j]) * c
                if use[i, k] and abs(b) < 8.5:
                    b = solid(G, M, P, gx[i], gy[j], gz[k], False)[0]
                F[i, j, k] = min(max(b, -clip), clip)
    return F


@njit(cache=True, parallel=True)
def many(G, M, P, p, fine):
    n = len(p)
    f, who, low, bd = np.empty(n), np.empty(n, np.int64), np.empty(n), np.empty(n)
    for i in prange(n):
        f[i], who[i], low[i], bd[i] = solid(G, M, P, p[i, 0], p[i, 1], p[i, 2], fine)
    return f, who, low, bd


@njit(cache=True, inline='always')
def tri(F, lo, step, x, y, z):
    a = min(max((x - lo[0]) / step, 0.0), F.shape[0] - 1.001)
    b = min(max((y - lo[1]) / step, 0.0), F.shape[1] - 1.001)
    c = min(max((z - lo[2]) / step, 0.0), F.shape[2] - 1.001)
    i, j, k = int(a), int(b), int(c)
    a, b, c = a - i, b - j, c - k
    return (((F[i, j, k] * (1 - a) + F[i + 1, j, k] * a) * (1 - b) + (F[i, j + 1, k] * (1 - a) + F[i + 1, j + 1, k] * a) * b) * (1 - c)
            + ((F[i, j, k + 1] * (1 - a) + F[i + 1, j, k + 1] * a) * (1 - b) + (F[i, j + 1, k + 1] * (1 - a) + F[i + 1, j + 1, k + 1] * a) * b) * c)


@njit(cache=True, parallel=True)
def slope(F, lo, step, p, e):
    """Which way is out, by the numbers on the lattice."""
    n = np.empty((len(p), 3))
    for i in prange(len(p)):
        x, y, z = p[i, 0], p[i, 1], p[i, 2]
        a = tri(F, lo, step, x - e, y, z) - tri(F, lo, step, x + e, y, z)
        b = tri(F, lo, step, x, y - e, z) - tri(F, lo, step, x, y + e, z)
        c = tri(F, lo, step, x, y, z - e) - tri(F, lo, step, x, y, z + e)
        r = math.sqrt(a * a + b * b + c * c) + 1e-9
        n[i, 0], n[i, 1], n[i, 2] = a / r, b / r, c / r
    return n


@njit(cache=True, parallel=True)
def look(G, M, P, F, lo, step, p, n, reach, D, far):
    """For each dot of the skin's picture: the true rock in front of it or behind it, which way that looks, how much open air it sees, and
    how sheltered it is from above. D: directions to look in, far: how far (metres)."""
    m = len(p)
    out = np.empty((m, 8), np.float32)               # normal, open near, open far, sheltered, depth, broken foot
    e = 0.05
    for i in prange(m):
        x, y, z = p[i]
        a, b, c = n[i]
        # along the way the skin looks: first how it is right here, then outward or inward till the rock begins or ends, then closer and closer
        way, d0, f0, d1, found, last = 0.0, 0.0, 0.0, 0.0, False, 0
        for k in range(18):
            if k == 0:
                d = 0.0
            elif not found:
                if k > 12:
                    break
                d = way * reach * k / 12.0
            else:
                d = 0.5 * (d0 + d1)
            g = solid(G, M, P, x + a * d, y + b * d, z + c * d, True)[0]
            if k == 0:
                f0, way = g, (1.0 if g > 0 else -1.0)
            elif (g > 0) != (f0 > 0):
                if not found:
                    last = k
                found = True
                d1 = d
            else:
                d0 = d
            if found and k >= last + 4:
                break
        d = 0.5 * (d0 + d1) if found else (-reach if way < 0 else 0.0)
        x, y, z = x + a * d, y + b * d, z + c * d
        nx, ny, nz, low = 0.0, 0.0, 0.0, 0.0
        for k in range(6):
            t = e if k < 3 else -e
            h, _, low, _ = solid(G, M, P, x + (t if k % 3 == 0 else 0.0), y + (t if k % 3 == 1 else 0.0), z + (t if k % 3 == 2 else 0.0), True)
            h = -h if k < 3 else h
            if k % 3 == 0:
                nx += h
            elif k % 3 == 1:
                ny += h
            else:
                nz += h
        r = math.sqrt(nx * nx + ny * ny + nz * nz)
        if r < 1e-4 or (nx * a + ny * b + nz * c) < -0.3 * r:
            nx, ny, nz, r = a, b, c, 1.0
        nx, ny, nz = nx / r, ny / r, nz / r
        # near: a few looks at the true rock; far: at the lattice
        seen, total = 0.0, 0.0
        for q in range(0, len(D), 3):
            w = D[q, 0] * a + D[q, 1] * b + D[q, 2] * c
            if w < 0.15:
                continue
            free = 1.0
            for s in (0.25, 0.6):
                h = solid(G, M, P, x + (D[q, 0] + 0.35 * a) * s, y + (D[q, 1] + 0.35 * b) * s, z + (D[q, 2] + 0.35 * c) * s, True)[0]
                free = min(free, min(max(0.5 - h / (0.5 * s), 0.0), 1.0))
            seen += w * free
            total += w
        near = seen / max(total, 1e-6)
        seen, total = 0.0, 0.0
        for q in range(len(D)):
            w = D[q, 0] * nx + D[q, 1] * ny + D[q, 2] * nz
            if w < 0.05:
                continue
            w *= 1.0 + 0.5 * D[q, 1]
            free = 1.0
            for s in far:
                h = tri(F, lo, step, x + D[q, 0] * s + a * 0.3, y + D[q, 1] * s + b * 0.3, z + D[q, 2] * s + c * 0.3)
                free = min(free, min(max(1.0 - (h + 0.05 * s) / (0.25 * min(s, 6.0)), 0.0), 1.0))
            seen += w * free
            total += w
        over = 0.0
        for s in (0.8, 1.6, 3.0, 5.0):
            over = max(over, min(max(tri(F, lo, step, x + a * 0.7, y + s, z + c * 0.7) + 0.25, 0.0), 0.5) * 2.0 * (1.0 - s / 9.0))
        out[i] = (nx, ny, nz, near, seen / max(total, 1e-6), over, d, low)
    return out


@njit(cache=True)
def runs(G, a, u, v, wide, long, share, seed):
    """Stains that begin at a spot on the face and run down from it, narrow, fading out (0 to 1): water has carried them there."""
    u = u + 0.2 * wide * noise(G.nk, 0, u / (4.0 * wide), v / 2.6, seed + 0.5, True)
    i0 = math.floor(u / wide)
    out = 0.0
    for i in range(i0 - 1, i0 + 2):
        j0 = math.floor(v / long + rnd(i, a, seed + 1))
        for j in range(j0, j0 + 2):
            if rnd(i, j * 7 + a, seed + 2) > share:
                continue
            top = (j + rnd(i, j, seed + 3) - rnd(i, a, seed + 1)) * long
            down = (top - v) / (long * (0.35 + 0.65 * rnd(i, j, seed + 4)))
            if down < 0.0 or down > 1.0:
                continue
            half = 0.5 * wide * (0.35 + 0.9 * rnd(i, j, seed + 5)) * (0.75 + 0.5 * down)
            d = abs(u - (i + 0.3 + 0.4 * rnd(i, j, seed + 6)) * wide) / half
            out = max(out, max(1.0 - d * d, 0.0) * ss(0.0, 0.06, down) * (1.0 - down) ** 0.8 * (0.4 + 0.6 * rnd(i, j, seed + 7)))
    return out


@njit(cache=True)
def streaks(G, a, u, v, y):
    """Streaks down a face: u along its level line, v up it. How dark or pale, how cream, how rusty (each about -1 to 1)."""
    # (nothing broad and soft among the dark ones: it would look like a fold in cloth. They are threads side by side)
    thread = ss(0.1, 0.5, noise(G.nk, 1, u * 5.3 + a * 3.7, v * 0.16, 0.5, True) + 0.25 * noise(G.nk, 2, u * 1.7, v * 0.5, 4.5, True))
    s3 = noise(G.nk, 3, u * 0.17 + a * 1.3, v * 0.03, 3.5, True)
    s4 = noise(G.nk, 2, u * 0.4 + a * 2.1, v * 0.06, 11.5, True) * (0.25 + 0.75 * thread) + 0.35 * noise(G.nk, 0, u * 3.1, v * 0.11, 2.5, True)
    dark = max(runs(G, a, u, v, 0.45, 7.0, 0.35, 100), thread * runs(G, a, u, v, 1.9, 15.0, 0.45, 200))
    pale = runs(G, a, u, v, 0.7, 10.0, 0.3, 300)
    return 0.12 * s3 - 1.1 * dark + 0.4 * pale * (0.4 + 0.6 * thread), s4 * 0.6 + 0.4 * pale, max(runs(G, a, u, v, 0.6, 8.0, 0.16, 400), thread * runs(G, a, u, v, 1.5, 12.0, 0.12, 500))


@njit(cache=True, parallel=True)
def stains(G, M, p, who, side):
    """The streaks at every dot; they run straight down the slab it belongs to (who), or down its side face (side: which way the skin looks)."""
    out = np.empty((len(p), 3), np.float32)
    for i in prange(len(p)):
        q = M.p[max(who[i], 0)]
        a, c = -q[2], q[0]
        r = math.hypot(a, c) + 1e-6
        a, c = a / r, c / r
        if abs(side[i, 0] * a + side[i, 2] * c) > 0.6:
            a, c = -c, a
        wob = 0.1 * noise(G.nk, 1, p[i, 0] / 2.3, p[i, 1] / 2.3, p[i, 2] / 2.3, True)
        out[i] = streaks(G, max(who[i], 0) % 97, p[i, 0] * a + p[i, 2] * c + wob, p[i, 1], p[i, 1])
    return out


@njit(cache=True)
def paint(size, tri_, uv, pos, nrm, reg, img_p, img_n, img_r):
    """Fill every triangle's dots with the place it lies at, the way it looks and its buttress."""
    for t in range(len(tri_)):
        i, j, k = tri_[t]
        ax, ay, bx, by, cx, cy = uv[i, 0], uv[i, 1], uv[j, 0], uv[j, 1], uv[k, 0], uv[k, 1]
        area = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay)
        if abs(area) < 1e-9:
            continue
        x0, x1 = int(max(math.floor(min(ax, bx, cx) - 1), 0)), int(min(math.ceil(max(ax, bx, cx) + 1), size - 1))
        y0, y1 = int(max(math.floor(min(ay, by, cy) - 1), 0)), int(min(math.ceil(max(ay, by, cy) + 1), size - 1))
        slack = 0.75 * max(abs(bx - ax) + abs(by - ay), abs(cx - ax) + abs(cy - ay), abs(cx - bx) + abs(cy - by)) / abs(area)
        slack = min(slack, 0.6)
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                px, py = x + 0.5, y + 0.5
                wb = ((px - ax) * (cy - ay) - (cx - ax) * (py - ay)) / area
                wc = ((bx - ax) * (py - ay) - (px - ax) * (by - ay)) / area
                wa = 1.0 - wb - wc
                m = min(wa, wb, wc)
                if m < -slack:
                    continue
                if m < 0.0 and img_r[y, x, 0] >= 0 and img_r[y, x, 1] == 0:
                    continue
                img_r[y, x, 0] = reg[i]
                img_r[y, x, 1] = 0 if m >= 0.0 else 1
                for q in range(3):
                    img_p[y, x, q] = wa * pos[i, q] + wb * pos[j, q] + wc * pos[k, q]
                    img_n[y, x, q] = wa * nrm[i, q] + wb * nrm[j, q] + wc * nrm[k, q]
