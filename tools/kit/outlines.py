#!/usr/bin/env python3
"""X4 (25 Dec 2026): a simple shape for each building model, for the white line round a building in use. See godot/tools/bake_outlines.gd (dump, this, pack).
Every loose part of a model is looked at by itself. A wall or a roof that is as good as its own wrapping is replaced by that wrapping (a tight skin with no
dents); one that is not stays as it is. What lies in or close to those is left out. Small things that stand near each other (tables and the pergola over
them, barrels at a wall) are wrapped up together, so that the white line goes round them and does not fill the gaps between them.
  python3 tools/kit/outlines.py <folder> [sheet.png]      needs numpy, scipy (and Pillow for the sheet, which shows model and shape from four sides)
"""
import json, sys
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import ConvexHull
from scipy import ndimage

BIG = 0.9          # square metres: from this size on a part (the two longer sides of its box) is a wall or a roof
NEAR = 0.14        # metres: small things this near to each other are wrapped up together
CLOSE = 0.09       # metres: small things that stick out of the walls and roofs less than this are left out
GRID = 0.04        # metres: how finely a wrapping is made,
MOST = 120         # and coarser step by step (up to three times) until it has at most this many triangles
ONTO = 0.15        # metres: small things that stick out of a wall or roof no more than this (tiles, shutters) are wrapped up with it
POLE = 3.5         # metres: a thing this high and thin (a flag pole) is wrapped up alone
SLACK = 1.06       # a wall or roof is replaced by its wrapping when, seen from several sides, that covers at most this much more
SLACK_ON = 1.08    # the same for a wall or roof together with the small things on it
APART = 0.88       # small things are wrapped up in two lots when those cover less than this share of one lot
LEAVES = 0.72      # a sheet painted with leaves shows them only on its inner part: that share of it counts, and never as a wall
STAND = 0.7        # metres: with its middle further than this from the wall a small thing stands before the house and does not hang on it
FOLDER = sys.argv[1]


def load(n):
    return (np.fromfile(f'{FOLDER}/{n}.at', np.float32).reshape(-1, 3).astype(float), np.fromfile(f'{FOLDER}/{n}.idx', np.int32).reshape(-1, 3))


def parts_of(at, ix):
    k, inv = np.unique(np.round(at * 500).astype(int), axis=0, return_inverse=True)
    inv = inv.ravel()
    t = inv[ix]
    n = len(k)
    g = coo_matrix((np.ones(len(t) * 2), (np.r_[t[:, 0], t[:, 1]], np.r_[t[:, 1], t[:, 2]])), shape=(n, n))
    lab = connected_components(g, directed=False)[1]
    P = np.zeros((n, 3))
    P[inv] = at
    return P, t, lab[t[:, 0]]


VIEWS = [(a, e) for e in (0.35, 0.8, 1.2) for a in np.arange(0.2, 6.2, 0.785)]


def flat(P, view):
    a, e = view
    r = np.array([np.cos(a), 0, -np.sin(a)])
    f = np.array([np.sin(a) * np.cos(e), np.sin(e), np.cos(a) * np.cos(e)])
    return np.stack([P @ r, P @ np.cross(f, r)], 1)


def shadow(P, T, view, lo, size, px):
    from PIL import Image, ImageDraw
    im = Image.new('1', size)
    D = ImageDraw.Draw(im)
    q = (flat(P, view) - lo) / px
    for t in T:
        D.polygon([tuple(q[i]) for i in t], fill=1, outline=1)
    return np.array(im)


def cover(P, T, views=VIEWS[::5], px=0.05, fill=False):
    """How much a shape covers, seen from several sides. fill: with its holes, as a wall's open windows."""
    s = 0
    for v in views:
        q = flat(P, v)
        lo = q.min(0) - px * 2
        im = shadow(P, T, v, lo, tuple(int(x) for x in np.ceil(np.ptp(q, axis=0) / px) + 5), px)
        s += (ndimage.binary_fill_holes(im) if fill else im).sum()
    return s


def wrap(Q):
    """The skin with no dents round the points Q: (corners, triangles)."""
    for g in (GRID, GRID * 1.5, GRID * 2, GRID * 3):
        K = np.unique(np.round(Q / g).astype(int), axis=0) * g
        if len(K) < 3:
            return None
        nx, how = np.linalg.svd(K - K.mean(0), full_matrices=True)[1:]
        if len(nx) < 3 or nx[2] < 0.01:                        # flat, a sloping sheet of roof too: a little thickness
            K = np.r_[K - how[2] * 0.01, K + how[2] * 0.01]
        try:
            H = ConvexHull(K)
        except Exception:
            return None
        if len(H.simplices) <= MOST:
            break
    use = np.unique(H.simplices)
    new = np.full(len(K), -1)
    new[use] = np.arange(len(use))
    return K[use], new[H.simplices]


def join(shapes):
    k = np.cumsum([0] + [len(w[0]) for w in shapes])
    return np.concatenate([w[0] for w in shapes]), np.concatenate([w[1] + j for w, j in zip(shapes, k)])


def together(Q):
    """Things near each other in one wrapping; in two (or more) where that leaves out much empty air, as between a pergola and a lamp under the roof."""
    W = wrap(np.concatenate(Q))
    if W is None:
        return []
    if len(Q) < 2:
        return [W]
    best = None
    mid = np.array([(q.min(0) + q.max(0)) / 2 for q in Q])
    for ax in range(3):
        o = np.argsort(mid[:, ax])
        for u in (0.03, 0.1, 0.25, 0.5, 0.75, 0.9, 0.97):
            k = min(len(Q) - 1, max(1, int(len(Q) * u)))
            a, b = wrap(np.concatenate([Q[i] for i in o[:k]])), wrap(np.concatenate([Q[i] for i in o[k:]]))
            if a is not None and b is not None:
                s = cover(*join([a, b]))
                if best is None or s < best[0]:
                    best = (s, o[:k], o[k:])
    if best is not None and best[0] < APART * cover(*W):
        return together([Q[i] for i in best[1]]) + together([Q[i] for i in best[2]])
    return [W]


def simple(n, leaves=()):
    P, t, lab = parts_of(*load(n))
    leafy = np.zeros(len(t), bool)
    for a, b in leaves:
        leafy[int(a):int(b)] = True
    P = P.copy()
    for c in np.unique(lab[leafy]):
        use = np.unique(t[lab == c])
        mid = (P[use].min(0) + P[use].max(0)) / 2
        P[use] = mid + (P[use] - mid) * LEAVES
    leafy = set(lab[leafy])
    out, solids, small, vines, walls = [], [], [], [], []
    for c in np.unique(lab):
        T = t[lab == c]
        use = np.unique(T)
        Q = P[use]
        s = np.sort(np.ptp(Q, axis=0))
        if c in leafy:
            vines.append(Q)
            continue
        if s[1] * s[2] < BIG:
            small.append(Q)
            continue
        walls.append(np.r_[Q.min(0), Q.max(0)])
        W = wrap(Q)
        if W is not None and (len(T) <= 4 or cover(*W) <= SLACK * cover(P, T, fill=True)):      # (a flat sheet is its own wrapping)
            solids.append([Q, []])
        elif W is not None:
            m = np.full(len(P), -1); m[use] = np.arange(len(use))
            out.append((Q, m[T]))
    left = []
    skins = [ConvexHull(wrap(S[0])[0]).equations for S in solids]
    for Q in small:                                               # each small thing: in or at which wall or roof?
        far = [(Q @ e[:, :3].T + e[:, 3]).max() for e in skins]
        i = int(np.argmin(far)) if far else -1
        if i < 0 or far[i] > ONTO:
            left.append((Q, -1))
        elif far[i] > CLOSE * 0.3:
            solids[i][1].append(Q)
    for i, (S, on) in enumerate(solids):
        W = wrap(S)
        if on:
            all_ = wrap(np.concatenate([S] + on))
            parts = [W] + [w for w in map(wrap, on) if w is not None]
            if cover(*all_) <= SLACK_ON * cover(*join(parts)):
                W = all_
            else:
                e = ConvexHull(W[0]).equations
                left += [(Q, i) for Q in on if (Q @ e[:, :3].T + e[:, 3]).max() > CLOSE]
        out.append(W)
    left += [(Q, -2) for Q in vines]                              # (the leaves of a pergola by themselves, not with the balcony over them)
    of = np.array([i for _, i in left])
    left = [Q for Q, _ in left]
    if left:                                                      # the rest: near each other, wrapped up together
        lo = np.array([q.min(0) for q in left]) - NEAR / 2
        hi = np.array([q.max(0) for q in left]) + NEAR / 2
        A = np.all((lo[:, None] <= hi[None]) & (lo[None] <= hi[:, None]), axis=2)
        A &= of[:, None] == of[None]                              # (stones on a wall not with the tiles above them)
        if walls:                                                 # what hangs on or stands at one side of the house not with what is at another side
            # (nor shutters and a balcony on the wall with the posts of a pergola before it)
            big = max(walls, key=lambda b: np.prod(np.maximum(b[3:] - b[:3], 0.1)))
            mid = (lo + hi) / 2
            out_by = np.stack([big[0] - mid[:, 0], mid[:, 0] - big[3], big[2] - mid[:, 2], mid[:, 2] - big[5]], 1)
            side = np.where(out_by.max(1) > 0, out_by.argmax(1), 4) + 5 * (out_by.max(1) > STAND)
            A &= side[:, None] == side[None]
        for i, q in enumerate(left):
            s = np.ptp(q, axis=0)
            if s[1] > POLE and max(s[0], s[2]) < 0.4:
                A[i, :] = A[:, i] = False
                A[i, i] = True
        lab2 = connected_components(coo_matrix(A), directed=False)[1]
        for c in np.unique(lab2):
            out += together([left[i] for i in np.where(lab2 == c)[0]])
    return (*join(out), P, t)


def main():
    L = json.load(open(f'{FOLDER}/list.json'))
    sheet = []
    for n, l in enumerate(L):
        A, I, P, t = simple(n, l.get('leaves', ()))
        over = under = 0
        px = 0.05
        for v in VIEWS:
            q = np.r_[flat(P, v), flat(A, v)]
            lo = q.min(0) - 0.6
            size = tuple(int(x) for x in np.ceil((np.ptp(q, axis=0) + 1.2) / px))
            full = shadow(P, t, v, lo, size, px)
            mine = shadow(A, I, v, lo, size, px)
            over = max(over, (ndimage.distance_transform_edt(~full) * mine).max() * px)
            under = max(under, (ndimage.distance_transform_edt(~mine) * full).max() * px)
            if len(sys.argv) > 2 and v in (VIEWS[1], VIEWS[10], VIEWS[13]) and l['size'] > 2.5:
                sheet.append((l['name'], full, mine))
        if len(I) >= len(t) * 0.8:
            A, I = P, t
        A.astype(np.float32).tofile(f'{FOLDER}/{n}.oat')
        I.astype(np.int32).tofile(f'{FOLDER}/{n}.oidx')
        l['n'] = n
        print(f"{n:3d} {l['name'][:40]:40s} {len(t):6d} -> {len(I):5d}   wider {over:.2f} m, short {under:.2f} m")
    json.dump(L, open(f'{FOLDER}/list.json', 'w'))
    if sheet:
        from PIL import Image, ImageDraw
        W = 6
        im = Image.new('RGB', (W * 300, (len(sheet) + W - 1) // W * 260), (60, 60, 60))
        D = ImageDraw.Draw(im)
        for i, (name, f, m) in enumerate(sheet):
            c = np.zeros(f.shape + (3,), np.uint8) + 60
            c[m] = (230, 230, 230)
            c[f & m] = (120, 160, 120)
            c[f & ~m] = (255, 0, 0)
            t = Image.fromarray(c[::-1])
            t.thumbnail((290, 235))
            im.paste(t, (i % W * 300 + 5, i // W * 260 + 20))
            D.text((i % W * 300 + 5, i // W * 260 + 4), name, fill=(255, 255, 255))
        im.save(sys.argv[2])


main()
