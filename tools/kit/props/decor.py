"""Borgo prop kit, group G: the decorations (DECO2, 30 Dec 2026): lamps, flags, bulbs and the wooden post, after the sheet Adam had refined.

Run:  python3 tools/kit/props/decor.py            then  godot --headless --path godot --import
Writes godot/kit/props/decor/decor.glb, one node for each piece; scripts/decor_view.gd reads it and gives the materials. Needs numpy only, no Blender.
Godot makes the simpler copies for far away itself when it takes the file in.

Metres; here z is up and the front is -y (in Godot: y up, front +z). Pivots: posts bottom centre; wall lamps in the middle of their plate, on the wall; flags and bulbs where they hang on the line.
Every piece is ONE surface, so one draw call for all of its kind. What a part is, is told by the vertex colour (shaders/decor_iron.gdshader):
  r = how open it lies to the light (worked out here with rays), g = a sharp edge that wears bright, a = 0 iron, 0.5 the other stuff (stone of a plinth, wood of the post), 1 glass.
Flags: r = 1 tassel, g = 1 lace, b = shade, a = how far it hangs down (it swings with that); second UV = metres from the slanted edge, and share of the height."""
import json
import math
import os
import struct

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "../../../godot/kit/props/decor/decor.glb")
TAU = 2 * math.pi
IRON, OTHER, GLASS = 0.0, 0.5, 1.0
V = lambda *a: np.array(a, float)


def unit(v):
    return v / max(1e-12, float(np.linalg.norm(v)))


# ---------------------------------------------------------------- building
class Piece:
    def __init__(s, name):
        s.name = name; s.parts = []

    def soup(s, P, T, uv, what, crease=38.0, flip=None):
        """P: points, T: triangles (numbers of points), uv: one for each corner. Turned the right way round by the volume it holds (flip: as told)."""
        P = np.array(P, float); T = np.array(T, int); uv = np.array(uv, float).reshape(-1, 3, 2)
        a, b, c = P[T[:, 0]], P[T[:, 1]], P[T[:, 2]]
        ok = np.linalg.norm(np.cross(b - a, c - a), axis=1) > 1e-11; T, uv = T[ok], uv[ok]
        if flip is None:
            q = P - P.mean(0); flip = np.einsum("ij,ij->i", q[T[:, 0]], np.cross(q[T[:, 1]], q[T[:, 2]])).sum() < 0
        if flip:
            T = T[:, ::-1]; uv = uv[:, ::-1]
        s.parts.append((P, T, uv, what, crease))

    def loft(s, rows, sect, what=IRON, at=(0, 0, 0), crease=38.0, caps=(True, True), tile=2.0):
        """rows: (how wide, height[, a section of its own]); sect: the points of a ring of size 1."""
        n = len(sect); P, T, uv = [], [], []; at = V(*at); v = 0.0; vs = []
        for j, row in enumerate(rows):
            S = row[2] if len(row) > 2 else sect
            if j:
                v += math.hypot(row[0] - rows[j - 1][0], row[1] - rows[j - 1][1])
            vs.append(v)
            P += [at + V(x * row[0], y * row[0], row[1]) for x, y in S]
        big = TAU * float(np.mean([r[0] for r in rows]))
        for j in range(len(rows) - 1):
            for i in range(n):
                k = (i + 1) % n; q = [j * n + i, j * n + k, (j + 1) * n + k, (j + 1) * n + i]; u0, u1 = i / n * big, (i + 1) / n * big
                T += [(q[0], q[1], q[2]), (q[0], q[2], q[3])]; w = [(u0, vs[j]), (u1, vs[j]), (u1, vs[j + 1]), (u0, vs[j + 1])]; uv += [w[0], w[1], w[2], w[0], w[2], w[3]]
        for end, j in ((0, 0), (1, len(rows) - 1)):
            if caps[end] and rows[j][0] > 1e-4:
                c = len(P); P.append(at + V(0, 0, rows[j][1]))
                for i in range(n):
                    k = (i + 1) % n; t = (c, j * n + k, j * n + i) if end == 0 else (c, j * n + i, j * n + k); T.append(t); uv += [(P[q][0], P[q][1]) for q in t]
        s.soup(P, T, np.array(uv) * tile, what, crease)

    def sweep(s, path, sect, what=IRON, side=(1, 0, 0), size=None, closed=False, crease=38.0, tile=2.0):
        """A bar along a path. sect: points (along `side`, across it), in metres; size: how thick at each point (1 = as given)."""
        path = [V(*p) for p in path]; m, n = len(path), len(sect); P, T, uv = [], [], []; l = 0.0; ls = []
        for j, p in enumerate(path):
            a, b = path[(j - 1) % m if closed else max(0, j - 1)], path[(j + 1) % m if closed else min(m - 1, j + 1)]
            t = unit(b - a); x = V(*side); x = unit(x - t * float(x @ t)); y = np.cross(t, x); k = 1.0 if size is None else size[j]
            P += [p + (x * u + y * w) * k for u, w in sect]
            l += 0 if j == 0 else float(np.linalg.norm(p - path[j - 1])); ls.append(l)
        ring = np.cumsum([0] + [math.dist(sect[i], sect[(i + 1) % n]) for i in range(n)])
        for j in range(m if closed else m - 1):
            g = (j + 1) % m; l1 = ls[j] + float(np.linalg.norm(path[g] - path[j]))
            for i in range(n):
                k = (i + 1) % n; q = [j * n + i, j * n + k, g * n + k, g * n + i]; T += [(q[0], q[1], q[2]), (q[0], q[2], q[3])]
                w = [(ring[i], ls[j]), (ring[i + 1], ls[j]), (ring[i + 1], l1), (ring[i], l1)]; uv += [w[0], w[1], w[2], w[0], w[2], w[3]]
        if not closed:
            for j, rev in ((0, True), (m - 1, False)):
                for i in range(1, n - 1):
                    t = (j * n, j * n + i, j * n + i + 1); T.append(t[::-1] if rev else t); uv += [(0, 0)] * 3
        s.soup(P, T, np.array(uv) * tile, what, crease)

    def box(s, lo, hi, bevel=0.004, what=IRON, tile=2.0, frame=None):
        """A block with its edges taken off. frame: (middle, x, y, z) to stand it askew."""
        lo, hi = V(*lo), V(*hi); c, h = (lo + hi) / 2, (hi - lo) / 2; P, T, key = [], [], {}
        for sg in np.ndindex(2, 2, 2):
            g = V(*sg) * 2 - 1
            for ax in range(3):
                q = h - bevel; q[ax] = h[ax]; key[(sg, ax)] = len(P); P.append(c + g * q)
        def quad(*k):
            a = [key[q] for q in k]; T.extend([(a[0], a[1], a[2]), (a[0], a[2], a[3])])
        for ax in range(3):
            u, w = (ax + 1) % 3, (ax + 2) % 3
            def sgn(a, b, d):
                r = [0, 0, 0]; r[ax], r[u], r[w] = a, b, d; return tuple(r)
            for a in (0, 1):
                quad(*[(sgn(a, b, d), ax) for b, d in ((0, 0), (1, 0), (1, 1), (0, 1))])
            for b in (0, 1):
                for d in (0, 1):
                    quad((sgn(0, b, d), u), (sgn(1, b, d), u), (sgn(1, b, d), w), (sgn(0, b, d), w))
        for sg in np.ndindex(2, 2, 2):
            T.append(tuple(key[(sg, ax)] for ax in range(3)))
        P = np.array(P); T = np.array(T)
        a, b, d = P[T[:, 0]], P[T[:, 1]], P[T[:, 2]]; out = np.einsum("ij,ij->i", np.cross(b - a, d - a), (a + b + d) / 3 - c) < 0; T[out] = T[out][:, ::-1]
        uv = []
        for t in T:
            n = np.abs(np.cross(P[t[1]] - P[t[0]], P[t[2]] - P[t[0]])); k = int(np.argmax(n)); e = [q for q in range(3) if q != k]; uv += [(P[q][e[0]], P[q][e[1]]) for q in t]
        if frame is not None:
            o, X, Y, Z = frame; P = np.array([o + X * p[0] + Y * p[1] + Z * p[2] for p in P])
        s.soup(P, T, np.array(uv) * tile, what, 20.0, flip=False)

    def bolt(s, at, out, r=0.009, h=0.006):
        """The round head of a rivet, looking `out`."""
        at, z = V(*at), unit(V(*out)); x = unit(np.cross(z, V(0.3, 0.1, 1))); y = np.cross(z, x); P, T = [], []
        for k, (q, u) in enumerate(((1.0, -0.2), (0.85, 0.6))):
            P += [at + (x * math.cos(TAU * i / 6) + y * math.sin(TAU * i / 6)) * r * q + z * h * u for i in range(6)]
        P.append(at + z * h)
        for i in range(6):
            k = (i + 1) % 6; T += [(i, k, 6 + k), (i, 6 + k, 6 + i), (6 + i, 6 + k, 12)]
        s.soup(P, T, [(P[q][0] * 2, P[q][2] * 2) for t in T for q in t], IRON, 70.0, flip=False)

    def done(s, ao=0.16, low=0.35, wear=1.0):
        """Normals (an edge sharper than `crease` stays an edge), shade and worn edges; equal corners become one."""
        P, N, U, C, F, at = [], [], [], [], [], 0
        alltri = np.concatenate([p[0][p[1]] for p in s.parts])
        for pts, T, uv, what, crease in s.parts:
            weld = {}; idx = np.array([weld.setdefault(tuple(np.round(p, 5)), len(weld)) for p in pts]); tri = idx[T]; W = np.array(list(weld.keys()))
            a, b, c = W[tri[:, 0]], W[tri[:, 1]], W[tri[:, 2]]; fn = np.cross(b - a, c - a); area = np.linalg.norm(fn, axis=1); fn = fn / np.maximum(area, 1e-12)[:, None]
            near = [[] for _ in weld]
            for f, t in enumerate(tri):
                for k in range(3):
                    p, q, r = W[t[k]], W[t[(k + 1) % 3]], W[t[(k + 2) % 3]]; near[t[k]].append((f, math.acos(max(-1, min(1, float(unit(q - p) @ unit(r - p)))))))
            lim = math.cos(math.radians(crease)); worn = np.zeros(len(W))
            for i, L in enumerate(near):                      # how sharp an outer edge runs here
                m = unit(sum((fn[f] * g for f, g in L), np.zeros(3))); n2 = {int(q) for f, _ in L for q in tri[f]} - {i}
                if n2:
                    worn[i] = max(0.0, min(1.0, 2.2 * np.mean([-float(unit(W[q] - W[i]) @ m) for q in n2]) - 0.25)) * wear
            for f, t in enumerate(tri):
                for k in range(3):
                    n = unit(sum((fn[g] * w for g, w in near[t[k]] if float(fn[g] @ fn[f]) > lim), np.zeros(3)))
                    P.append(W[t[k]]); N.append(n); U.append(uv[f][k]); C.append((1.0, worn[t[k]] if what != GLASS else 0.0, 0.0, what)); F.append(len(P) - 1)
        P, N, U, C = np.array(P), np.array(N), np.array(U), np.array(C)
        key = np.round(np.concatenate([P * 2e4, N * 50, U * 1e3, C * 50], 1)).astype(np.int64); _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
        P, N, U, C, F = P[first], N[first], U[first], C[first], inv.reshape(-1)[np.array(F)].reshape(-1, 3)
        if ao:
            C[:, 0] = low + (1 - low) * open_to(P, N, alltri, ao)
        s.P, s.N, s.U, s.C, s.F = P, N, U, C, F; s.U2 = None
        return s


def open_to(P, N, tri, far, rays=40):
    """The share of the sky over each point that nothing nearer than `far` hides."""
    a, e1, e2 = tri[:, 0], tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]; out = np.zeros(len(P))
    dirs = []
    for i in range(rays):
        z = math.sqrt((i + 0.5) / rays); q = i * 2.39996; r = math.sqrt(1 - z * z); dirs.append(V(r * math.cos(q), r * math.sin(q), z))
    for i, (p, n) in enumerate(zip(P, N)):
        near = np.linalg.norm(a - p, axis=1) < far + np.maximum(np.linalg.norm(e1, axis=1), np.linalg.norm(e2, axis=1)); A, E1, E2 = a[near], e1[near], e2[near]
        x = unit(np.cross(n, V(0.31, 0.17, 0.93) if abs(n[2]) < 0.9 else V(1, 0, 0))); y = np.cross(n, x); o = p + n * 0.0012; D = np.array([x * d[0] + y * d[1] + n * d[2] for d in dirs]); free = 0.0
        for d in D:
            h = np.cross(d, E2); det = np.einsum("ij,ij->i", E1, h); ok = np.abs(det) > 1e-14; f = np.where(ok, 1 / np.where(ok, det, 1), 0); q = o - A; u = f * np.einsum("ij,ij->i", q, h); r = np.cross(q, E1); v = f * (r @ d); t = f * np.einsum("ij,ij->i", E2, r)
            hit = ok & (u >= 0) & (v >= 0) & (u + v <= 1) & (t > 1e-5) & (t < far); free += 1.0 if not hit.any() else 0.75 * float(t[hit].min()) / far
        out[i] = free / rays
    return out


# ---------------------------------------------------------------- sections and lines
circle = lambda n, o=0.0: [(math.cos(TAU * (i + o) / n), math.sin(TAU * (i + o) / n)) for i in range(n)]
flat = lambda w, t: [(-w / 2, -t / 2), (w / 2, -t / 2), (w / 2, t / 2), (-w / 2, t / 2)]


def square(c=0.05):
    """A square of half-width 1, its corners cut off by c."""
    return [(1, -1 + c), (1, 1 - c), (1 - c, 1), (-1 + c, 1), (-1, 1 - c), (-1, -1 + c), (-1 + c, -1), (1 - c, -1)]


def fluted(n, deep):
    return [(x * (1 - (deep if i % 2 else 0)), y * (1 - (deep if i % 2 else 0))) for i, (x, y) in enumerate(circle(n * 2))]


def through(pts, step=4, closed=False):
    """A soft line through these points (y, z), in the plane of the arm."""
    p = [V(*q) for q in pts]; p = [2 * p[0] - p[1]] + p + [2 * p[-1] - p[-2]]; out = []
    for i in range(1, len(p) - 2):
        for k in range(step):
            t = k / step; a, b, c, d = p[i - 1:i + 3]; out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out + [p[-2]]


def curl(mid, r, a, turns, shrink=0.32, n=13):
    """Points of a scroll round mid: from its outer end (at the angle a, in degrees) inwards; turns below 0: clockwise."""
    return [V(mid[0] + r * (1 - (1 - shrink) * k / (n - 1)) * math.cos(math.radians(a) + TAU * turns * k / (n - 1)), mid[1] + r * (1 - (1 - shrink) * k / (n - 1)) * math.sin(math.radians(a) + TAU * turns * k / (n - 1))) for k in range(n)]


def bar(p, line, at, w=0.020, t=0.010, thin=(True, True)):
    """A flat forged bar along (y, z) points before the wall; it gets thinner in its curls."""
    m = len(line); size = [min(1.0, 0.55 + 0.45 * min(i / 5, 1) if thin[0] else 1.0, 0.55 + 0.45 * min((m - 1 - i) / 5, 1) if thin[1] else 1.0) for i in range(m)]
    p.sweep([(at[0], at[1] - y, at[2] + z) for y, z in line], flat(w, t), size=size)


# ---------------------------------------------------------------- lamps
def lantern(p, at, lo, hi, tall, eave, dome, hang, struts=True, bars=0.010):
    """A four-sided lantern. at: the middle of its foot; lo, hi: half-widths of the glass below and above; tall: of the glass; eave: half-width of the roof; dome: its height. Returns what the shader has to know of the glass."""
    x, y, z = at; k = eave / 0.182; sq = square(0.05); up = z + 0.036 * k
    p.loft([(lo * 1.02, z), (lo * 1.12, z + 0.006 * k), (lo * 1.12, z + 0.020 * k), (lo * 1.0, z + 0.024 * k)], sq, at=(x, y, 0))                                    # the pan
    p.loft([(lo * 1.0, z + 0.022 * k), (lo * 1.07, z + 0.026 * k), (lo * 1.09, up + 0.012 * k), (lo * 0.98, up + 0.014 * k)], sq, at=(x, y, 0), caps=(False, False))   # the rail round the foot of the glass
    top = up + tall
    p.loft([(hi * 0.94, top - 0.020 * k), (hi * 1.045, top - 0.018 * k), (hi * 1.06, top + 0.004 * k)], sq, at=(x, y, 0), caps=(False, False))                         # and round its head
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.sweep([(x + sx * lo, y + sy * lo, up - 0.004), (x + sx * hi, y + sy * hi, top)], flat(bars, bars), side=(1, 0, 0))
    g0, g1 = lo * 0.985, hi * 0.985; P, T, uv = [], [], []
    for r, h in ((g0, up), (g1, top)):
        P += [V(x + a * r, y + b * r, h) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for i in range(4):
        q = (i, (i + 1) % 4, 4 + (i + 1) % 4, 4 + i); T += [(q[0], q[1], q[2]), (q[0], q[2], q[3])]; uv += [(0, 0), (1, 0), (1, 1), (0, 0), (1, 1), (0, 1)]
    p.soup(P, T, uv, GLASS, 20.0)
    d = dome / 0.110; r = lambda q: q * k; H = lambda q: top + q * k * d                              # the roof: an edge that stands out, then the curved hood, then steps
    p.loft([(r(0.168), top - 0.004 * k), (r(0.180), top - 0.001 * k), (r(0.182), top + 0.009 * k), (r(0.168), top + 0.015 * k), (r(0.156), H(0.022)), (r(0.151), H(0.042)), (r(0.140), H(0.066)), (r(0.122), H(0.089)), (r(0.099), H(0.106)), (r(0.080), H(0.113)), (r(0.076), H(0.118)), (r(0.056), H(0.121)), (r(0.054), H(0.131)), (r(0.034), H(0.134))], sq, at=(x, y, 0), crease=42.0)
    for a, b in ((0, -1), (0, 1), (-1, 0), (1, 0)):
        p.bolt((x + a * r(0.164), y + b * r(0.164), top + 0.020 * k), (a, b, 0.5), 0.0075 * k, 0.007 * k)
    b = H(0.131); q = lambda *w: [(r(f), b + r(g)) for f, g in w]
    if hang:                                                 # the eye it hangs by
        p.loft(q((0.030, 0), (0.022, 0.012), (0.030, 0.020), (0.030, 0.027), (0.016, 0.036), (0.013, 0.050)), circle(10), at=(x, y, 0))
        p.sweep([(x, y + r(0.018) * math.cos(TAU * i / 10), b + r(0.062) + r(0.018) * math.sin(TAU * i / 10)) for i in range(10)], [(c * r(0.0055), s * r(0.0055)) for c, s in circle(4)], closed=True, crease=80.0)
        eye = b + r(0.076)
    else:
        p.loft(q((0.030, 0), (0.021, 0.014), (0.031, 0.026), (0.031, 0.034), (0.014, 0.046), (0.013, 0.056), (0.022, 0.070), (0.022, 0.078), (0.008, 0.094), (0.010, 0.104), (0.0, 0.130)), circle(10), at=(x, y, 0), caps=(True, False)); eye = b
    if struts:                                               # four curved feet from the corners of the pan to the knob under it
        for sx in (-1, 1):
            for sy in (-1, 1):
                p.sweep([(x + sx * lo * f, y + sy * lo * f, z + g * k) for f, g in through([(0.98, 0.004), (0.96, -0.018), (0.80, -0.030), (0.56, -0.032), (0.38, -0.046), (0.16, -0.062)], 2)], flat(0.012 * k, 0.010 * k), side=(sy, -sx, 0))
    return dict(at=[x, up, -y], low=g0, high=g1, tall=tall), eye


def bracket(p, at):
    """The scroll work that carries the lantern: at = the middle of its back, on the wall or on the post. The lantern hangs 0.59 before it."""
    bar(p, [*curl((0.064, 0.292), 0.044, 190, -1.2)[::-1], *through([(0.020, 0.250), (0.034, 0.192), (0.090, 0.166), (0.180, 0.188), (0.290, 0.262), (0.395, 0.348), (0.485, 0.386), (0.570, 0.376), (0.620, 0.338), (0.606, 0.308), (0.580, 0.314), (0.578, 0.336)], 4)], at, 0.026, 0.016)
    bar(p, [*curl((0.072, 0.060), 0.050, 190, -1.25)[::-1], *through([(0.020, 0.016), (0.052, -0.044), (0.120, -0.062), (0.190, -0.028), (0.232, 0.050), (0.262, 0.140), (0.308, 0.216)], 3), *curl((0.352, 0.222), 0.036, 130, -1.15)], at, 0.022, 0.012)
    bar(p, [*through([(0.224, 0.030), (0.222, 0.092), (0.196, 0.128)], 3)[:-1], *curl((0.180, 0.106), 0.024, 40, 1.0, n=9)], at, 0.016, 0.009, (False, True))
    bar(p, [*through([(0.016, -0.010), (0.034, -0.085), (0.070, -0.165), (0.088, -0.240)], 3)[:-1], *curl((0.050, -0.262), 0.040, 20, -1.2)], at, 0.020, 0.011, (False, True))
    for y, z in ((0.016, 0.232), (0.014, 0.020)):              # where it is held to the plate
        p.box((at[0] - 0.015, at[1] - y - 0.014, at[2] + z - 0.012), (at[0] + 0.015, at[1] + 0.004, at[2] + z + 0.012), 0.003)


def link(p, x, y, z0, z1, thick=0.0055):
    """The ring between the lantern's eye and the arm: from z0 (inside its foot) to z1 (inside its head)."""
    c, r = (z0 + z1) / 2, (z1 - z0) / 2 + thick
    p.sweep([(x + r * math.cos(TAU * i / 14), y, c + r * math.sin(TAU * i / 14)) for i in range(14)], [(a * thick, b * thick) for a, b in circle(5)], side=(0, 1, 0), closed=True, crease=80.0)


O8 = circle(8, 0.5)
C = circle(14)


def plinth(p):
    p.box((-0.22, -0.22, -0.12), (0.22, 0.22, 0.12), 0.014, OTHER, tile=1.6)


def ring_at(r, z, out=0.012, h=0.016):
    return [(r, z - h), (r + out, z - h * 0.45), (r + out, z + h * 0.45), (r, z + h)]


def lamp_post():
    p = Piece("LampPost"); plinth(p)
    p.loft([(0.182, 0.118), (0.182, 0.188), (0.170, 0.200), (0.160, 0.204), (0.158, 0.232), (0.146, 0.246), (0.124, 0.272), (0.116, 0.300), (0.106, 0.612), (0.116, 0.626), (0.138, 0.648), (0.142, 0.668), (0.136, 0.684), (0.104, 0.696)], O8, crease=30.0)
    for i in range(8):                                       # a raised rib on each edge of the foot, so that its sides lie deeper
        a = TAU * (i + 0.5) / 8; p.sweep([(0.1150 * math.cos(a), 0.1150 * math.sin(a), 0.306), (0.1052 * math.cos(a), 0.1052 * math.sin(a), 0.606)], flat(0.020, 0.012), side=(-math.sin(a), math.cos(a), 0))
    p.loft([(0.090, 0.690), (0.094, 0.708), (0.090, 0.722), (0.062, 0.740), (0.050, 0.762), (0.060, 0.782), (0.074, 0.826), (0.080, 0.880), (0.074, 0.946), (0.060, 1.020), (0.052, 1.066), (0.064, 1.076), (0.066, 1.094), (0.048, 1.108)], C, crease=32.0)
    p.loft([(0.047, 1.100), (0.043, 1.960)], fluted(12, 0.13), crease=50.0, caps=(False, False))
    p.loft([(0.043, 1.950), *ring_at(0.043, 1.985), (0.0365, 2.860), *ring_at(0.0365, 2.885, 0.012), (0.036, 2.930), *ring_at(0.036, 2.955, 0.010, 0.012), (0.039, 2.985), (0.052, 3.010), (0.070, 3.032), (0.073, 3.056), (0.060, 3.070), (0.046, 3.084), (0.036, 3.110),
            (0.034, 3.235), (0.046, 3.246), (0.050, 3.262), (0.032, 3.274), (0.024, 3.300), (0.028, 3.330), (0.028, 3.345)], C, crease=32.0, caps=(False, True))
    glass, _ = lantern(p, (0, 0, 3.345), 0.098, 0.146, 0.325, 0.188, 0.132, False)
    return p.done(), glass


def lamp_arm():
    p = Piece("LampArm"); plinth(p)
    p.loft([(0.176, 0.118), (0.176, 0.170), (0.164, 0.182), (0.152, 0.186), (0.150, 0.214), (0.136, 0.230), (0.112, 0.252), (0.106, 0.272), (0.112, 0.286), (0.110, 0.302), (0.092, 0.312)], circle(8, 0.5), crease=30.0)
    p.loft([(0.092, 0.306), (0.080, 0.690)], fluted(12, 0.12), crease=50.0, caps=(False, False))
    p.loft([(0.080, 0.684), (0.092, 0.694), (0.096, 0.716), (0.088, 0.732), (0.070, 0.742), (0.068, 0.768), (0.078, 0.780), (0.078, 0.794), (0.056, 0.812), (0.049, 0.850), *ring_at(0.048, 0.880), (0.043, 1.760), *ring_at(0.043, 1.785), (0.039, 2.640), *ring_at(0.039, 2.665, 0.013, 0.018),
            (0.036, 3.010), (0.0355, 3.440), *ring_at(0.0355, 3.470, 0.014, 0.018), (0.034, 3.520), (0.046, 3.534), (0.046, 3.552), (0.022, 3.568), (0.018, 3.584), (0.032, 3.606), (0.036, 3.628), (0.028, 3.652), (0.012, 3.672), (0.014, 3.684), (0.0, 3.735)], C, crease=32.0, caps=(False, False))
    at = (0, -0.030, 3.115); bracket(p, at)
    for z in (0.020, -0.262 + 0.02):
        p.loft([(0.037, at[2] + z - 0.016), (0.045, at[2] + z - 0.012), (0.045, at[2] + z + 0.012), (0.037, at[2] + z + 0.016)], circle(10), caps=(False, False))
    glass, eye = lantern(p, (0, -0.64 + 0.02, 2.800), 0.096, 0.142, 0.315, 0.182, 0.124, True)
    p.loft([(0.010, 2.744), (0.018, 2.740), (0.026, 2.748), (0.026, 2.758), (0.014, 2.768), (0.020, 2.790), (0.020, 2.802)], circle(8), at=(0, -0.62, 0)); knob(p, (0, -0.62, 2.744))
    link(p, 0, -0.62, eye - 0.008, at[2] + 0.302)
    return p.done(), glass


def knob(p, at):
    p.loft([(0.0, -0.040), (0.013, -0.034), (0.013, -0.022), (0.008, -0.016), (0.010, 0.0)], circle(8), at=at, caps=(False, True))


def lamp_wall_long():
    p = Piece("LampWallLong"); p.box((-0.031, -0.016, -0.410), (0.031, 0.0, 0.410), 0.004)
    for z in (-0.375, 0.375, -0.13):
        p.bolt((0, -0.016, z), (0, -1, 0), 0.0105, 0.007)
    bracket(p, (0, -0.012, 0)); y = -0.602
    glass, eye = lantern(p, (0, y, -0.315), 0.096, 0.142, 0.315, 0.182, 0.124, True)
    p.loft([(0.010, -0.371), (0.018, -0.375), (0.026, -0.367), (0.026, -0.357), (0.014, -0.347), (0.020, -0.325), (0.020, -0.313)], circle(8), at=(0, y, 0)); knob(p, (0, y, -0.371))
    link(p, 0, y, eye - 0.008, 0.302)
    return p.done(), glass


def lamp_wall():
    p = Piece("LampWall"); p.box((-0.044, -0.013, -0.170), (0.044, 0.0, 0.170), 0.0035)
    for x in (-0.028, 0.028):
        for z in (-0.148, 0.148):
            p.bolt((x, -0.013, z), (0, -1, 0), 0.0075, 0.0055)
    a, b = V(0, -0.010, 0.128), V(0, -0.440, 0.150); d = unit(b - a); X = V(1, 0, 0)
    p.box((-0.0065, 0, -0.011), (0.0065, float(np.linalg.norm(b - a)), 0.011), 0.002, frame=(a, -X, d, np.cross(-X, d)))
    a2, b2 = V(0, -0.010, -0.112), V(0, -0.262, 0.138); d2 = unit(b2 - a2)
    p.box((-0.0055, 0, -0.009), (0.0055, float(np.linalg.norm(b2 - a2)), 0.009), 0.002, frame=(a2, -X, d2, np.cross(-X, d2)))
    p.sweep([(0, -0.458 - 0.019 * math.cos(TAU * i / 12), 0.151 + 0.019 * math.sin(TAU * i / 12)) for i in range(12)], flat(0.013, 0.005), closed=True, crease=50.0)            # the eye at the end of the arm
    glass, eye = lantern(p, (0, -0.460, -0.196), 0.048, 0.067, 0.205, 0.087, 0.066, True, struts=False, bars=0.009)
    link(p, 0, -0.460, eye - 0.004, 0.137, 0.0038)
    p.loft([(0.026, -0.203), (0.034, -0.200), (0.034, -0.194)], square(0.08), at=(0, -0.460, 0))
    return p.done(ao=0.10), glass


# ---------------------------------------------------------------- the wooden post for lines
def pole():
    """A peeled chestnut post, a little bent, with iron pins and wire wound round its head. A line is tied to it 4.0 m up."""
    p = Piece("Pole"); lean = lambda z: 0.022 * math.sin(z * 1.3); rows = [(-0.5, 0.090), (0.0, 0.089), (0.5, 0.085), (1.3, 0.080), (2.2, 0.075), (3.1, 0.070), (3.8, 0.066), (4.165, 0.064), (4.180, 0.057)]
    n = 14; P, T, uv = [], [], []
    for z, r in rows:
        for i in range(n):
            a = TAU * i / n; k = r * (1 + 0.035 * math.sin(2 * a + z * 0.8) + 0.02 * math.sin(5 * a + z * 0.3)); P.append(V(k * math.cos(a) + lean(z), k * math.sin(a), z))
    for j in range(len(rows) - 1):
        for i in range(n):
            k = (i + 1) % n; q = [j * n + i, j * n + k, (j + 1) * n + k, (j + 1) * n + i]; T += [(q[0], q[1], q[2]), (q[0], q[2], q[3])]; w = [(rows[j][0], i / n), (rows[j][0], (i + 1) / n), (rows[j + 1][0], (i + 1) / n), (rows[j + 1][0], i / n)]; uv += [w[0], w[1], w[2], w[0], w[2], w[3]]
    c = len(P); P.append(V(lean(4.18), 0, 4.183)); e = (len(rows) - 1) * n
    for i in range(n):
        T.append((e + i, e + (i + 1) % n, c)); uv += [(0.02, 0.0), (0.05, 0.0), (0.035, 0.02)]
    p.soup(P, T, uv, OTHER, 40.0)
    for z, a in ((3.55, 0.1), (3.05, math.pi - 0.2), (2.45, 0.35), (1.95, math.pi + 0.3), (1.40, 0.0)):   # pins, driven in a little upward
        d = V(math.cos(a), math.sin(a), 0.12); o = V(lean(z), 0, z)
        p.sweep([o + d * 0.055, o + d * 0.150], [(x * 0.0055, y * 0.0055) for x, y in circle(5)], side=(0, 0, 1), crease=80.0)
        p.sweep([o + d * 0.148, o + d * 0.156], [(x * 0.012, y * 0.012) for x, y in circle(6)], side=(0, 0, 1), crease=50.0)
    wire = [(x * 0.0042, y * 0.0042) for x, y in circle(4)]
    for z, t in ((4.085, 0.10), (4.097, -0.12), (4.110, 0.05)):
        p.sweep([(lean(z) + 0.0705 * math.cos(TAU * i / 14), 0.0705 * math.sin(TAU * i / 14), z + 0.010 * math.sin(TAU * i / 14 + t * 20)) for i in range(14)], wire, side=(0, 0, 1), closed=True, crease=80.0)
    for sx in (-1, 1):                                       # its two ends, bent to hooks
        o = V(lean(4.09) + sx * 0.068, 0, 4.092); p.sweep([o + V(sx * x, -0.01, z) for x, z in ((0, 0), (0.022, -0.012), (0.044, 0.002), (0.050, 0.030), (0.040, 0.048))], wire, side=(0, 1, 0), crease=80.0)
    return p.done(ao=0.12, low=0.4), None


# ---------------------------------------------------------------- flags and bulbs
FLAG_W, FLAG_H = 0.135, 0.330


def flag(name, lace):
    """A pennant sewn round the line, with a tassel at its tip. lace: a scalloped edge, and a small white tassel on the line beside it."""
    P, N, U, U2, Q, F = [], [], [], [], [], []

    def grid(pts, w, close=False):
        """pts: rows of (place, normal, uv, uv2, colour)"""
        b = len(P)
        for row in pts:
            for a in row:
                for L, q in zip((P, N, U, U2, Q), a):
                    L.append(q)
        for j in range(len(pts) - 1):
            for i in range(w - 1):
                q = b + j * w + i
                for t in ((q, q + 1, q + w + 1), (q, q + w + 1, q + w)):
                    if np.linalg.norm(np.cross(P[t[1]] - P[t[0]], P[t[2]] - P[t[0]])) > 1e-9:
                        F.append(t)

    y0 = -0.014; down = lambda z: min(1.0, max(0.0, -z / 0.45))
    fold = []                                                # the sleeve round the line
    for a in range(-20, 201, 44):
        t = math.radians(a); y, z = -0.0145 * math.cos(t), 0.0145 * math.sin(t) - 0.001
        fold.append([(V(x * (FLAG_W + 0.002), y, z), V(0, -math.cos(t), math.sin(t)), (x * FLAG_W, z - 0.2), (0.02, 0.0), (0, 0, 0.92, down(z))) for x in (-1, 0, 1)])
    grid(fold, 3)
    rows = []
    for v in (0.0, 0.16, 0.36, 0.58, 0.80, 0.965):
        z = -0.006 - v * FLAG_H; w = FLAG_W * (1 - v) + 0.003; row = []
        for x in (-1, -0.33, 0.33, 1):
            row.append((V(x * w, 0.010 * math.sin(v * 3.0) + 0.006 * math.sin(x * 2.4 + v * 2), z), V(0.10 * math.cos(x * 2.4), -1, 0.0), (x * w, z), ((1 - abs(x)) * w * 0.925, v), (0, 0, 1.0 - 0.12 * (v < 0.05), down(z))))
        rows.append(row)
    grid(rows, 4)
    tip = -0.006 - 0.965 * FLAG_H

    def tassel(x, z, k, white):
        R = [(0.0025, 0.012), (0.0085, 0.002), (0.0085, -0.006), (0.0050, -0.012), (0.0125, -0.028), (0.0190, -0.064), (0.012, -0.066)]; n = 7
        grid([[(V(x + r * k * math.cos(TAU * i / n), r * k * math.sin(TAU * i / n) + 0.004, z + h * k), V(math.cos(TAU * i / n), math.sin(TAU * i / n), 0.25), (i / n, h), (0.02, 0.5), (1, 1.0 if white else 0, 0.62 if j == 3 or j == 6 else 1.0, down(z + h * k) if x == 0 else 0.05)) for i in range(n + 1)] for j, (r, h) in enumerate(R)], n + 1)
    tassel(0.0, tip - 0.008, 1.0, False)
    if lace:
        for sx in (-1, 1):
            a, b = V(sx * (FLAG_W + 0.003), 0, -0.010), V(sx * 0.006, 0, tip + 0.004); d = unit(b - a); o = V(-d[2], 0, d[0]) * sx; o = o if o[0] * sx > 0 else -o; m = 11; L = float(np.linalg.norm(b - a)); s = L / m
            for i in range(m):
                q = len(P)
                for u, w in ((0.0, -0.004), (0.10, 0.007), (0.36, 0.0135), (0.64, 0.0135), (0.90, 0.007), (1.0, -0.004)):
                    e = a + d * s * (i + u) + o * w; v = -e[2] / FLAG_H; P.append(V(e[0], 0.010 * math.sin(v * 3.0) + 0.006 * math.sin(sx * 2.4 + v * 2) - 0.002, e[2])); N.append(V(0, -1, 0)); U.append((e[0], e[2])); U2.append((w + 0.01, v)); Q.append((0, 1, 0.94, down(e[2])))
                F.extend([(q, q + k, q + k + 1) for k in range(1, 5)])
        x = 0.185; b = len(P)
        for dx, z in ((-0.0022, 0.004), (0.0022, 0.004), (-0.0022, -0.022), (0.0022, -0.022)):
            P.append(V(x + dx, 0.0, z)); N.append(V(0, -1, 0)); U.append((dx, z)); U2.append((0.02, 0.5)); Q.append((1, 1, 0.9, 0.05))
        F.extend([(b, b + 1, b + 3), (b, b + 3, b + 2)]); tassel(x, -0.030, 0.62, True)
    p = Piece(name); p.P, p.N, p.U, p.U2, p.C, p.F = np.array(P), np.array([unit(n) for n in N]), np.array(U, float), np.array(U2, float), np.array(Q, float), np.array(F)
    return p, None


def tie(name, behind, wide, loose=True):
    """How a line is made fast: wound twice round a post (behind: how far its middle lies behind the first point of the line, wide: how far out the line lies there), a knot, and two loose ends. x runs along the line.
    Colour: white, a = 1: laid rope (shaders/decor_rope.gdshader); each copy brings the colour of its line."""
    p = Piece(name); w = 0.0085 if loose else 0.0055
    P, N, U, F = [], [], [], []

    def line(pts, k, closed=False, end=1.0, n=4):
        pts = [V(*q) for q in pts]; b = len(P); m = len(pts); gone = 0.0
        for j, q in enumerate(pts):
            a, c = pts[(j - 1) % (m - 1) if closed else max(0, j - 1)], pts[(j + 1) % (m - 1) if closed else min(m - 1, j + 1)]
            t = unit(c - a); x = unit(np.cross(t, V(0, 0, 1) if abs(t[2]) < 0.95 else V(1, 0, 0))); y = np.cross(x, t); gone += 0 if j == 0 else float(np.linalg.norm(q - pts[j - 1]))
            for i in range(n + 1):
                u = x * math.cos(TAU * i / n) + y * math.sin(TAU * i / n); P.append(q + u * w * k * (end if j >= m - 2 else 1.0)); N.append(u); U.append((i / n, gone))
        for j in range(m - 1):
            for i in range(n):
                q = b + j * (n + 1) + i; F.extend([(q, q + n + 2, q + n + 1), (q, q + 1, q + n + 2)])
    if wide:
        for k in range(2):
            line([(-behind + wide * math.cos(TAU * i / 12), wide * math.sin(TAU * i / 12), -0.006 - 2.0 * w * k + 0.004 * math.sin(TAU * i / 12 + k * 2)) for i in range(13)], 0.95, True)
    if loose:
        o = max(0.0, wide - behind) + 0.010
        for k in range(2):
            line([(o + 0.010 * k - 0.004 + 0.004 * math.sin(TAU * i / 8), 0.0125 * math.sin(TAU * i / 8), 0.0125 * math.cos(TAU * i / 8)) for i in range(9)], 0.85, True)
        for sg, h in ((-1, 0.31), (1, 0.21)):
            line([(o + sg * 0.012 * math.sin(u * 4 + 1), sg * (0.010 + 0.014 * math.sin(u * 3.2)), -u * h + 0.006 * (1 - u)) for u in np.linspace(0, 1, 7)], 0.74, False, 1.7)
    p.P, p.N, p.U, p.U2, p.F = np.array(P), np.array(N), np.array(U), None, np.array(F); p.C = np.ones((len(P), 4))
    a, b, c = p.P[p.F[:, 0]], p.P[p.F[:, 1]], p.P[p.F[:, 2]]                             # (the right way round, all of them alike)
    if (np.einsum("ij,ij->i", np.cross(b - a, c - a), p.N[p.F[:, 0]]) < 0).mean() > 0.5:
        p.F = p.F[:, ::-1]
    return p


def bulb():
    """Two pieces: what one can touch (cap, socket, the wire that glows) and the thin glass round it. Colour: r g b as painted, a = 1: the glowing wire."""
    p = Piece("BulbIn"); n = circle(7)
    p.loft([(0.011, 0.021), (0.0165, 0.013), (0.0165, 0.0)], n, caps=(True, False))
    p.loft([(0.0165, 0.001), (0.0215, -0.004), (0.0215, -0.036), (0.0240, -0.039), (0.0240, -0.046), (0.017, -0.048)], n, crease=30.0, caps=(False, False))
    k = len(p.parts)
    p.loft([(0.0170, -0.047), (0.0170, -0.058), (0.0130, -0.062)], n, crease=30.0, caps=(False, True))
    g = len(p.parts)
    p.loft([(0.0060, -0.060), (0.0042, -0.090)], circle(4), crease=100.0, caps=(False, True)); w = len(p.parts)
    p.sweep([(-0.003, 0, -0.088), (-0.019, 0.003, -0.120), (-0.012, 0.010, -0.096), (-0.004, 0.008, -0.126), (0.004, -0.008, -0.096), (0.012, -0.010, -0.126), (0.019, -0.003, -0.104), (0.003, 0, -0.088)], [(x * 0.0016, y * 0.0016) for x, y in circle(3)], side=(0, 1, 0), crease=80.0)
    col = [(0.050, 0.042, 0.036, 0)] * k + [(0.36, 0.26, 0.12, 0)] * (g - k) + [(0.55, 0.50, 0.42, 0)] * (w - g) + [(0.70, 0.45, 0.20, 1)]
    for i, q in enumerate(p.parts):                          # (their colour goes the same way as what a part is)
        p.parts[i] = (*q[:3], float(i + 1), q[4])
    p.done(ao=0.0, wear=0.0); p.C = np.array([col[int(round(c[3])) - 1] for c in p.C])
    q = Piece("BulbGlass"); q.loft([(0.0145, -0.055), (0.0165, -0.066), (0.0270, -0.082), (0.0420, -0.098), (0.0510, -0.118), (0.0520, -0.134), (0.0450, -0.156), (0.0290, -0.171), (0.0100, -0.178), (0.0, -0.179)], circle(11), what=GLASS, crease=80.0, caps=(False, False)); q.done(ao=0.0)
    return p, q


# ---------------------------------------------------------------- writing
def write(path, pieces):
    blob = bytearray(); J = {"asset": {"version": "2.0", "generator": "tools/kit/props/decor.py"}, "scene": 0, "scenes": [{"nodes": []}], "nodes": [], "meshes": [], "accessors": [], "bufferViews": [], "materials": [{"name": "Decor"}]}

    def acc(a, comp, typ, target, norm=False, box=False):
        while len(blob) % 4:
            blob.append(0)
        J["bufferViews"].append({"buffer": 0, "byteOffset": len(blob), "byteLength": a.nbytes, "target": target}); blob.extend(a.tobytes()); d = {"bufferView": len(J["bufferViews"]) - 1, "componentType": comp, "count": len(a), "type": typ}
        if norm:
            d["normalized"] = True
        if box:
            d["min"], d["max"] = [float(x) for x in a.min(0)], [float(x) for x in a.max(0)]
        J["accessors"].append(d); return len(J["accessors"]) - 1

    turn = lambda a: np.stack([a[:, 0], a[:, 2], -a[:, 1]], 1).astype("<f4")
    for p in pieces:
        at = {"POSITION": acc(turn(p.P), 5126, "VEC3", 34962, box=True), "NORMAL": acc(turn(p.N), 5126, "VEC3", 34962), "TEXCOORD_0": acc(p.U.astype("<f4"), 5126, "VEC2", 34962)}
        if p.U2 is not None:
            at["TEXCOORD_1"] = acc(p.U2.astype("<f4"), 5126, "VEC2", 34962)
        at["COLOR_0"] = acc(np.clip(np.round(p.C * 255), 0, 255).astype("u1"), 5121, "VEC4", 34962, norm=True)
        J["meshes"].append({"name": p.name, "primitives": [{"attributes": at, "indices": acc(p.F.ravel().astype("<u4"), 5125, "SCALAR", 34963), "material": 0}]})
        J["scenes"][0]["nodes"].append(len(J["nodes"])); J["nodes"].append({"name": p.name, "mesh": len(J["meshes"]) - 1})
        print("%-14s %5d triangles %5d points   from %s to %s" % (p.name, len(p.F), len(p.P), np.round(p.P.min(0), 3), np.round(p.P.max(0), 3)))
    while len(blob) % 4:
        blob.append(0)
    J["buffers"] = [{"byteLength": len(blob)}]; j = json.dumps(J, separators=(",", ":")).encode(); j += b" " * (-len(j) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(j) + 8 + len(blob)) + struct.pack("<I4s", len(j), b"JSON") + j + struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))


if __name__ == "__main__":
    made, glass = [], {}
    for fn in (lamp_post, lamp_arm, lamp_wall_long, lamp_wall, pole):
        p, g = fn(); made.append(p)
        if g:
            glass[p.name] = {k: [round(float(q), 4) for q in v] if isinstance(v, list) else round(float(v), 4) for k, v in g.items()}
    made += [flag("Flag", False)[0], flag("FlagLace", True)[0], *bulb(), tie("TiePole", 0.05, 0.0735), tie("TiePost", 0.045, 0.046), tie("TieHook", 0.0, 0.0), tie("WirePole", 0.05, 0.0715, False), tie("WirePost", 0.045, 0.043, False)]
    write(OUT, made); print("glass (for data/decorations.json, light.glass):\n" + json.dumps(glass))
