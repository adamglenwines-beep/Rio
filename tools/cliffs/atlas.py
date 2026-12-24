"""D1 (plots, checks and cliffs run): the pictures of each island's rock. The skin is cut into charts, pieces that nearly look one way, each
belonging to one buttress; every chart is laid flat and all of them side by side on one square picture. make_cliffs.py fills it."""
import os

import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components


def edges(tri):
    """The pairs of triangles that share an edge."""
    e = np.sort(np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]]), 1)
    t = np.tile(np.arange(len(tri)), 3)
    k = e[:, 0].astype(np.int64) * (tri.max() + 1) + e[:, 1]
    o = np.argsort(k, kind='stable')
    k, t = k[o], t[o]
    m = k[1:] == k[:-1]
    return t[:-1][m], t[1:][m]


def charts(pos, tri, nt, area, reg, fr, least):
    """Which chart each triangle belongs to. Returns for each its number, and for every chart its buttress and which of its six sides it is."""
    U, V, W = fr[reg, 0:3], fr[reg, 3:6], fr[reg, 6:9]
    d = np.stack([(nt * U).sum(1), (nt * V).sum(1), (nt * W).sum(1)], 1)
    ax = np.where(d[:, 2] > 0.5, 2, np.abs(d).argmax(1))
    side = ax * 2 + (np.take_along_axis(d, ax[:, None], 1)[:, 0] < 0)
    a, b = edges(tri)
    kind = reg * 6 + side
    # a triangle by itself goes with its neighbours
    for _ in range(3):
        n = len(tri)
        same = (kind[a] == kind[b]) * 1.0
        alone = np.bincount(a, same, n) + np.bincount(b, same, n) < 1
        for i, j in ((a, b), (b, a)):
            m = alone[i] & ~alone[j]
            kind[i[m]] = kind[j[m]]
    for _ in range(12):
        m = kind[a] == kind[b]
        many, part = connected_components(coo_matrix((np.ones(m.sum()), (a[m], b[m])), shape=(len(tri), len(tri))), False)
        size = np.bincount(part, area, many)
        small = size < least
        if not small.any():
            break
        # the smaller ones go to the neighbour they share most edges with
        i, j = part[a], part[b]
        k = np.concatenate([np.stack([i, j], 1), np.stack([j, i], 1)])
        k = k[(k[:, 0] != k[:, 1]) & small[k[:, 0]] & (size[k[:, 0]] <= size[k[:, 1]])]
        if len(k) == 0:
            break
        u, c = np.unique(k, axis=0, return_counts=True)
        o = np.lexsort((-c, u[:, 0]))
        u = u[o][np.r_[True, np.diff(u[o][:, 0]) > 0]]
        of = np.zeros(many, int)
        of[part] = kind
        go = of.copy()
        go[u[:, 0]] = of[u[:, 1]]
        kind = go[part]
    # what would be folded over in its chart gets one of its own
    own = fr[kind // 6]
    ax = np.stack([own[:, 0:3], own[:, 3:6], own[:, 6:9]], 1)[np.arange(len(tri)), kind % 6 // 2]
    bad = (nt * ax).sum(1) * (1 - 2 * (kind % 2)) < 0.06
    kind = np.where(bad, reg * 6 + np.abs(d).argmax(1) * 2 + (np.take_along_axis(d, np.abs(d).argmax(1)[:, None], 1)[:, 0] < 0), kind)
    m = (kind[a] == kind[b]) & (bad[a] == bad[b])
    many, part = connected_components(coo_matrix((np.ones(m.sum()), (a[m], b[m])), shape=(len(tri), len(tri))), False)
    of = np.zeros(many, int)
    of[part] = kind
    return part, of // 6, of % 6


AXES = {0: (6, 3), 1: (6, 3), 2: (0, 6), 3: (0, 6), 4: (0, 3), 5: (0, 3)}      # what a chart is laid flat along: two of U, V, W


def lay_out(parts, fr, size, gap, finest):
    """Lays the charts side by side. Returns for every piece of the skin its points (doubled where charts meet), the way they look, their
    places on the picture (0 to 1), triangles, how many charts, buttresses; and the metres of one dot."""
    from scipy.fft import irfft2, next_fast_len, rfft2
    flat = []
    for w, (pos, n, tri, (part, reg, side)) in enumerate(parts):
        o = np.argsort(part, kind='stable')
        at = np.searchsorted(part[o], np.arange(len(reg) + 1))
        for c in range(len(reg)):
            t = tri[o[at[c]:at[c + 1]]]
            v, inv = np.unique(t, return_inverse=True)
            p, q = AXES[side[c]]
            a, b = fr[reg[c], p:p + 3], fr[reg[c], q:q + 3]
            xy = np.stack([pos[v] @ a, pos[v] @ b], 1)
            xy -= xy.min(0)
            if xy[:, 0].max() < xy[:, 1].max():                      # all lying down, so that they pack well
                xy = np.stack([xy[:, 1], xy[:, 0].max() - xy[:, 0]], 1)
            flat.append((w, c, v, inv.reshape(-1, 3), xy, o[at[c]:at[c + 1]]))
    grain = 4                                                        # dots to a step of the packing
    N = size // grain

    def masks(dot):
        out = []
        for f in flat:
            xy = f[4] / dot / grain
            e = (gap / grain)
            h, w = int(np.ceil(xy[:, 1].max() + 2 * e)) + 1, int(np.ceil(xy[:, 0].max() + 2 * e)) + 1
            m = np.zeros((h, w), bool)
            for t in xy[f[3]] + e:
                x0, y0 = np.floor(t.min(0) - e).astype(int)
                x1, y1 = np.floor(t.max(0) + e).astype(int) + 1
                if (x1 - x0) * (y1 - y0) <= 9:
                    m[max(y0, 0):y1, max(x0, 0):x1] = True
                    continue
                gx, gy = np.meshgrid(np.arange(x0, x1) + 0.5, np.arange(y0, y1) + 0.5)
                ok = np.ones(gx.shape, bool)
                ar = (t[1, 0] - t[0, 0]) * (t[2, 1] - t[0, 1]) - (t[2, 0] - t[0, 0]) * (t[1, 1] - t[0, 1])
                for k in range(3):
                    p, q = t[k], t[(k + 1) % 3]
                    d = ((q[0] - p[0]) * (gy - p[1]) - (q[1] - p[1]) * (gx - p[0])) * np.sign(ar) / (np.hypot(*(q - p)) + 1e-9)
                    ok &= d > -(e + 0.71)
                yy, xx = np.nonzero(ok)
                yy, xx = yy + y0, xx + x0
                k = (yy >= 0) & (xx >= 0) & (yy < h) & (xx < w)
                m[yy[k], xx[k]] = True
            out.append(m)
        return out

    def pack(ms):
        L = next_fast_len(N + max(max(m.shape) for m in ms))
        full = np.ones((L, L), np.float32)
        full[:N, :N] = 0
        at = [None] * len(ms)
        FO = rfft2(full, workers=2)
        wait = 0
        row = 0
        for i in sorted(range(len(ms)), key=lambda i: -ms[i].sum()):
            m = ms[i]
            k = np.zeros((L, L), np.float32)
            k[:m.shape[0], :m.shape[1]] = m
            if wait:
                FO = rfft2(full, workers=2)
            hit = irfft2(FO * np.conj(rfft2(k, workers=2)), (L, L), workers=2)
            free = hit[:N - m.shape[0] + 1, :N - m.shape[1] + 1] < 0.5
            if not free.any():
                return None
            j = int(free.ravel().argmax())
            y, x = divmod(j, free.shape[1])
            at[i] = (x, y)
            full[y:y + m.shape[0], x:x + m.shape[1]] += m
            wait = 1
        return at

    room = sum(m.sum() for m in masks(0.12)) * (0.12 * grain) ** 2
    dot = max(np.sqrt(room / (size * size) / 0.86), finest)
    while True:
        ms = masks(dot)
        at = pack(ms)
        if at is not None:
            break
        dot *= 1.05
    out = []
    for w, (pos, n, tri, (part, reg, side)) in enumerate(parts):
        P, Q, UV, T, R, many = [], [], [], np.zeros_like(tri), [], 0
        for i, f in enumerate(flat):
            if f[0] != w:
                continue
            P.append(pos[f[2]])
            Q.append(n[f[2]])
            UV.append((f[4] / dot + gap + np.array(at[i]) * grain) / size)
            R.append(np.full(len(f[2]), reg[f[1]]))
            T[f[5]] = f[3] + many
            many += len(f[2])
        out.append((np.concatenate(P), np.concatenate(Q), np.concatenate(UV), T, len(reg), np.concatenate(R)))
    return out, dot


def save(n, m, to, blur):
    """Fills the empty dots between the charts from the nearest full one, takes the steps off thin cracks (blur, in dots) and writes the two
    pictures."""
    full = m[:, :, 3] > 0
    j = distance_transform_edt(~full, return_distances=False, return_indices=True)
    n = n[j[0], j[1]]
    m = m[j[0], j[1]]
    for a in (n, m):
        for q in range(3):
            a[..., q] = gaussian_filter(a[..., q], blur)
    n /= np.linalg.norm(n, axis=2, keepdims=True) + 1e-6
    a = Image.fromarray((np.clip(n * 0.5 + 0.5, 0, 1) * 255 + 0.5).astype(np.uint8))
    b = Image.fromarray((np.clip(m[:, :, :3], 0, 1) * 255 + 0.5).astype(np.uint8))
    for im, k, q in ((a, 'n', 88), (b, 'm', 80)):
        im.save('%s_%s.webp' % (to, k), quality=q, method=4)
    print('   the picture is %d%% full, %s' % (100 * full.mean(), ' and '.join('%.1f MB' % (os.path.getsize('%s_%s.webp' % (to, k)) / 1e6) for k in 'nm')))
