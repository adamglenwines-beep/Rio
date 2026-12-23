"""D1 (plots, checks and cliffs run): how far along the cliffs a spot is.

A pattern that is to lie on a cliff without stretching needs to know two things about a place: how high it is, and how far along the
cliff it is. Height is known. This works out the second for a whole island at once: a number S on the map that grows by one for each
metre walked along the foot of the cliffs, as near as it can be made everywhere at once, and runs smoothly round corners. Q is the
same across the cliffs, for the few faces that look along the line of S (the ends of a headland, the sides of a knoll).
V is what has to be added to the height so that the sum grows by one for each metre climbed, on a gentle slope as on a wall.
"""
import heapq
import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.sparse import coo_matrix
from scipy.sparse.linalg import spsolve


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def solve(h, reach=18.0, step=2):
    """h: heights, one metre apart. reach: how slowly the direction of S may turn (metres): small follows every bend of a cliff, large
    goes straight on, as beds in the rock do. Returns S, Q and V on the same grid."""
    n = h.shape[0]
    hs = gaussian_filter(np.maximum(h, -4.0), 2.5)
    gz, gx = np.gradient(hs)
    g = np.hypot(gx, gz)
    w = smoothstep(0.45, 1.1, g) * (h > -3.0)
    tx, tz = -gz / (g + 1e-9), gx / (g + 1e-9)                       # along the contour
    c2, s2 = tx * tx - tz * tz, 2 * tx * tz
    C = gaussian_filter(w * c2, reach)[::step, ::step]
    D = gaussian_filter(w * s2, reach)[::step, ::step]
    W = gaussian_filter(w, reach)[::step, ::step] + 1e-6
    a = 0.5 * np.arctan2(D, C)
    ax, az = np.cos(a), np.sin(a)
    m = C.shape[0]
    # a line has no front or back: give every place the same way round as its neighbour, the rockiest places first
    sign = np.zeros((m, m), int)
    start = np.unravel_index(np.argmax(W), W.shape)
    heap = [(-W[start], start[0], start[1], 1)]
    while heap:
        _, i, j, s = heapq.heappop(heap)
        if sign[i, j]:
            continue
        sign[i, j] = s
        for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            p, q = i + di, j + dj
            if 0 <= p < m and 0 <= q < m and not sign[p, q]:
                t = s if (ax[p, q] * ax[i, j] + az[p, q] * az[i, j]) >= 0 else -s
                heapq.heappush(heap, (-W[p, q], p, q, t))
    ax, az = ax * sign, az * sign
    ws = gaussian_filter(w, 1.5)[::step, ::step]
    out = []
    for vx, vz in ((ax, az), (-az, ax)):
        out.append(_potential(vx * step, vz * step, ws + 0.004))
    e = (np.sqrt(1 + g * g) - g) / (g + 1e-6)
    vx, vz = gaussian_filter(gx * e, 1.5)[::step, ::step], gaussian_filter(gz * e, 1.5)[::step, ::step]
    out.append(_potential(vx * step, vz * step, ws + 0.02))
    return [_up(o, n, step) for o in out]


def _potential(vx, vz, w):
    m = w.shape[0]
    idx = np.arange(m * m).reshape(m, m)
    rows, cols, vals = [], [], []
    rhs = np.zeros(m * m)
    for a, b, v, ww in ((idx[:, :-1], idx[:, 1:], 0.5 * (vx[:, :-1] + vx[:, 1:]), 0.5 * (w[:, :-1] + w[:, 1:])),
                        (idx[:-1], idx[1:], 0.5 * (vz[:-1] + vz[1:]), 0.5 * (w[:-1] + w[1:]))):
        a, b, v, ww = a.ravel(), b.ravel(), v.ravel(), ww.ravel()
        rows += [a, b, a, b]
        cols += [a, b, b, a]
        vals += [ww, ww, -ww, -ww]
        np.add.at(rhs, b, ww * v)
        np.add.at(rhs, a, -ww * v)
    A = coo_matrix((np.concatenate(vals), (np.concatenate(rows), np.concatenate(cols))), shape=(m * m, m * m)).tocsc()
    A = A + coo_matrix((np.full(1, 1.0), ([m * m // 2 + m // 2], [m * m // 2 + m // 2])), shape=A.shape).tocsc()
    return spsolve(A, rhs).reshape(m, m)


def _up(o, n, step):
    k = np.arange(n) / step
    z, x = np.meshgrid(k, k, indexing='ij')
    return map_coordinates(o, [z, x], order=3, mode='nearest')
