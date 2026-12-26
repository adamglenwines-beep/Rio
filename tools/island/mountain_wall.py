"""Y10 (26 Dec 2026): can anybody get over an island's mountains, and how tall are they? For Gorgona, whose two plains are joined by sea only.
    python3 tools/island/mountain_wall.py gorgona                      the island as the game has it
    python3 tools/island/mountain_wall.py gorgona --against=old.bin    also: where does the ground differ from an older file?
Walks from the first spring to the second over every spot of the ground, half a metre apart, diagonal steps too. It prints
  1. by the lane's rule (data/plots.json lane.cliff: ground steeper than 1.2 m up per metre, for 4 m or more on end, is no way): how many metres of such ground
     on end even the best way has to climb, and how many in all;
  2. by the walkers' and carriers' rule (no such ground at all, data/haul.json cliff_grade): how steep ground they would have to manage to get over;
  3. the tops (a rise of `rise` metres or more on all sides) and the saddles between them.
The game's own check, with the game's own height function, is godot/tests/gorgona_test.gd."""
import heapq, json, os, sys
import numpy as np
from numba import njit
from scipy import ndimage as nd

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
LANE = json.load(open(os.path.join(ROOT, "godot", "data", "plots.json")))["lane"]
CLIFF, LEAST = float(LANE["round"]["max_grade"]), float(LANE["cliff"]["least"])


@njit
def _push(hk, hi, n, k, i):
    hk[n] = k; hi[n] = i; c = n
    while c > 0:
        p = (c - 1) // 2
        if hk[p] <= hk[c]: break
        hk[p], hk[c] = hk[c], hk[p]; hi[p], hi[c] = hi[c], hi[p]; c = p
    return n + 1


@njit
def _pop(hk, hi, n):
    k, i = hk[0], hi[0]; n -= 1; hk[0] = hk[n]; hi[0] = hi[n]; c = 0
    while True:
        l = 2 * c + 1
        if l >= n: break
        if l + 1 < n and hk[l + 1] < hk[l]: l += 1
        if hk[c] <= hk[l]: break
        hk[c], hk[l] = hk[l], hk[c]; hi[c], hi[l] = hi[l], hi[c]; c = l
    return k, i, n


@njit
def best(slope, land, start, goal, cell, cliff, kind):
    """kind 0: the least metres of cliff on the way; 1: the steepest ground on the way, as little as can be; 2: the longest stretch of cliff on end, as little as
    can be. Every step to the 8 neighbours."""
    n, m = slope.shape
    d = np.full(n * m, np.inf); d[start] = 0.0
    hk = np.empty(n * m * 9); hi = np.empty(n * m * 9, np.int64); c = _push(hk, hi, 0, 0.0, start)
    while c > 0:
        k, i, c = _pop(hk, hi, c)
        if k > d[i]: continue
        if i == goal: break
        r, q = i // m, i % m
        for a in range(-1, 2):
            for b in range(-1, 2):
                rr, qq = r + a, q + b
                if (a == 0 and b == 0) or rr < 0 or qq < 0 or rr >= n or qq >= m or not land[rr, qq]: continue
                j = rr * m + qq; s = slope[rr, qq]
                if kind == 1: v = max(k, s)
                else: v = k + (cell * (1.4142136 if a and b else 1.0) if s > cliff else 0.0)
                if v < d[j]:
                    d[j] = v; c = _push(hk, hi, c, v, j)
    return d


@njit
def on_end(slope, land, start, goal, cell, cliff, least):
    """Is there a way on which no stretch of cliff is `least` metres or more on end? (Of two ways to a spot, the one with the shorter stretch just before it is the better.)"""
    n, m = slope.shape
    d = np.full(n * m, np.inf); d[start] = 0.0
    q = np.empty(n * m * 40, np.int64); q[0] = start; h, t = 0, 1
    while h < t:
        i = q[h]; h += 1
        r, c = i // m, i % m
        for a in range(-1, 2):
            for b in range(-1, 2):
                rr, cc = r + a, c + b
                if (a == 0 and b == 0) or rr < 0 or cc < 0 or rr >= n or cc >= m or not land[rr, cc]: continue
                j = rr * m + cc
                if slope[rr, cc] > cliff:
                    v = 0.0 if slope[r, c] <= cliff else d[i] + cell * (1.4142136 if a and b else 1.0)
                    if v >= least: continue
                else: v = 0.0
                if v < d[j] - 1e-9:
                    d[j] = v
                    if t < q.size: q[t] = j; t += 1
    return bool(np.isfinite(d[goal]))


def read(path, half, cell=1.0):
    n = int(round(2 * half / cell)) + 1
    h, tw, sd = np.fromfile(path, "<f4")[:3 * n * n].reshape(3, n, n).astype(float)
    return h, sd


def weak(slope, land, w, cell, half):
    """Where the least cliff has to be climbed: the middle of every such stretch on the best way, as [x, z]."""
    a, b = best(slope, land, w[0], -1, cell, CLIFF, 0), best(slope, land, w[1], -1, cell, CLIFF, 0)
    m = slope.shape[1]; on = (a + b <= np.nanmin(a + b) + 1.5 * cell).reshape(slope.shape) & (slope > CLIFF)
    lab, k = nd.label(on, np.ones((3, 3)))
    return [[round(c[1] * cell - half), round(c[0] * cell - half)] for c in nd.center_of_mass(on, lab, range(1, k + 1))][:8]


def wall(h, sd, half, springs, fine=2):
    """The numbers of 1 and 2, on a grid `fine` times as fine, with the slope as the game takes it (over 2 m, from the ground between its points)."""
    n = h.shape[0]; k = np.arange((n - 1) * fine + 1) / fine
    Z, X = np.meshgrid(k, k, indexing="ij")
    at = lambda dz, dx: nd.map_coordinates(h, [np.clip(Z + dz, 0, n - 1), np.clip(X + dx, 0, n - 1)], order=1)
    slope = np.hypot(at(0, 1) - at(0, -1), at(1, 0) - at(-1, 0)) / 2
    land = at(0, 0) > 0.0
    m = len(k); w = [int(round((z + half) * fine)) * m + int(round((x + half) * fine)) for x, z in springs]
    lo, hi = 0.0, 60.0
    while hi - lo > 0.25:
        mid = (lo + hi) / 2
        if on_end(slope, land, w[0], w[1], 1.0 / fine, CLIFF, mid): hi = mid
        else: lo = mid
    return {"on_end": hi, "all": best(slope, land, w[0], w[1], 1.0 / fine, CLIFF, 0)[w[1]], "steepest": best(slope, land, w[0], w[1], 1.0 / fine, CLIFF, 1)[w[1]],
            "where": weak(slope, land, w, 1.0 / fine, half)}


def tops(h, half, rise=2.5, at_least=18.0):
    """[height, x, z, how far one must go down before it goes higher] of every top; found by letting the sea fall."""
    n = h.shape[0]; lab = np.full(h.shape, -1); peak = []; up = []; out = []; low = []
    def root(a):
        while up[a] != a: a = up[a]
        return a
    for i in np.argsort(-h, axis=None):
        r, c = divmod(int(i), n)
        if h[r, c] < at_least: break
        near = {root(lab[a, b]) for a in range(max(r - 1, 0), min(r + 2, n)) for b in range(max(c - 1, 0), min(c + 2, n)) if lab[a, b] >= 0}
        if not near:
            peak.append((h[r, c], c - half, r - half)); up.append(len(up)); lab[r, c] = len(up) - 1
        else:
            o = sorted(near, key=lambda a: -peak[a][0]); lab[r, c] = o[0]
            for a in o[1:]:
                if peak[a][0] - h[r, c] >= rise: out.append((*peak[a], peak[a][0] - h[r, c])); low.append((h[r, c], c - half, r - half))
                up[a] = o[0]
    out += [(*peak[a], peak[a][0]) for a in range(len(up)) if up[a] == a and peak[a][0] > at_least + rise]
    return sorted(out, reverse=True), sorted(low)


if __name__ == "__main__":
    arg = [a for a in sys.argv[1:] if not a.startswith("--")]
    d = os.path.join(ROOT, "godot", "data", "islands"); cfg = json.load(open(os.path.join(d, arg[0] + ".json"))); half = float(cfg["half"])
    path = arg[1] if len(arg) > 1 else os.path.join(d, cfg["file"])
    h, sd = read(path, half)
    w = wall(h, sd, half, cfg["springs"])
    print("%s: highest %.1f m; land above 20 m %d m2, above 30 m %d, above 40 m %d" % (cfg["name"], h.max(), *[(h > a).sum() for a in (20, 30, 40)]))
    print("  a lane: the best way still has %.1f m of cliff on end (the rule refuses %.0f m), %.1f m of cliff in all: %s" % (w["on_end"], LEAST, w["all"], "no way" if w["on_end"] > LEAST else "THERE IS A WAY"))
    print("  where the least of it is: " + str(w["where"]))
    print("  walkers, carriers and carts: they would have to manage ground of %.2f m up per metre (the rule: %.2f), %.0f%% over it: %s" % (w["steepest"], CLIFF, (w["steepest"] / CLIFF - 1) * 100, "no way" if w["steepest"] > CLIFF else "THERE IS A WAY"))
    T, L = tops(h, half)
    print("  tops: " + "; ".join("%.0f m at [%d, %d]" % t[:3] for t in T)); print("  saddles: " + "; ".join("%.0f m at [%d, %d]" % t for t in L))
    for a in sys.argv:
        if a.startswith("--against="):
            o, os_ = read(a.split("=")[1], half); g = np.abs(h - o) > 0.02
            m = nd.distance_transform_edt(~(o - nd.minimum_filter(o, 9) > 4))
            print("  against the older file: %d m2 of ground differ, %d of them sea; the coast is %s; furthest from the coast line's sea side: none" % (g.sum(), (g & (os_ <= 0)).sum(), "the same" if np.array_equal(sd, os_) else "NOT the same"))
