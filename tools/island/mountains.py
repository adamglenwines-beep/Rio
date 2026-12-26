"""Y10 (26 Dec 2026): Gorgona's mountains, for make_island4.py. (Before, every flank rose evenly to a crest 42 to 93 m up: a horn on an island 160 m across.)
From the plain: a skirt of fallen stones, then a wall of rock (`wall`), above it the slope leans back and rounds off into a broad back. From the sea the same with
a sea cliff (`sea`). The back's height comes from the tops (`tops`: x, z, height, how broad) and the saddles between them (`saddle`). Running water then cuts valleys
into it (`water`), so that the back has ribs and hollows as real hills have, never so deep that a way up opens. Every number: gorgona_source.json, mountains."""
import numpy as np
from numba import njit
from scipy import ndimage as nd


def _soft(rng, shape, size):
    f = nd.gaussian_filter(rng.standard_normal(shape), size)
    return f / f.std()


def _least(a, b, k):
    """The smaller of the two, with the corner between them rounded over about k metres of height."""
    v = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b * (1 - v) + a * v - k * v * (1 - v)


@njit
def _rain(z, free, cell, k, m, steps):
    """Running water: every spot drains to its lowest neighbour; the more ground drains through a spot, the deeper it cuts. free = where it may cut (0 = never)."""
    n, w = z.shape
    for _ in range(steps):
        order = np.argsort(-z.ravel())
        area = np.ones(n * w) * cell * cell; to = np.full(n * w, -1); far = np.ones(n * w)
        for i in order:
            r, c = i // w, i % w; best = 0.0
            for a in range(-1, 2):
                for b in range(-1, 2):
                    rr, cc = r + a, c + b
                    if (a == 0 and b == 0) or rr < 0 or cc < 0 or rr >= n or cc >= w: continue
                    dd = cell * (1.4142136 if a and b else 1.0); s = (z[r, c] - z[rr, cc]) / dd
                    if s > best: best = s; to[i] = rr * w + cc; far[i] = dd
            if to[i] >= 0: area[to[i]] += area[i]
        for i in order[::-1]:
            r, c = i // w, i % w
            if to[i] < 0 or free[r, c] <= 0: continue
            j = to[i]; f = k * free[r, c] * area[i] ** m / far[i]
            z[r, c] = (z[r, c] + f * z[j // w, j % w]) / (1 + f)
    return z


def build(M, X, Z, cell, plain, sd, u, clear, crest):
    """The metres to put on the plain. u = metres inside the mountain's foot (from the strokes); clear = metres to the nearest spring; crest = slow noise."""
    rng = np.random.default_rng(M["seed"]); size = 1.0 / cell; shape = X.shape
    soft = lambda s: _soft(rng, shape, s * size)
    ramp = lambda a, b, v: (lambda t: t * t * (3 - 2 * t))(np.clip((v - a) / (b - a), 0, 1))
    region = (u > 0) & (clear > M["spring_clear"])
    deep = nd.distance_transform_edt(region) * cell                                      # metres to the plain, all through the mountain
    deep = nd.gaussian_filter(deep, 1.0) * region
    # the back: tops with saddles between them
    B = M["back"]
    dx, dz = B["bend"] * soft(16), B["bend"] * soft(16)
    back = B["saddle"] + B["saddle_wander"] * np.clip(crest, -1.6, 1.6)
    for x, z, high, broad in B["tops"]:
        d = np.hypot(X + dx - x, Z + dz - z) / broad
        back = back + np.maximum(high - back, 0) * np.exp(-d ** 2.2)
    back += B["uneven"] * (soft(5.5) * 0.8 + soft(2.6) * 0.35)
    # the flank over the plain: skirt, wall, shoulder
    near = 1 - ramp(6.0, M["ends"], deep)                                                  # where the mountain meets a plain at the shore, its sea cliff is as high as its wall, or a way round would open
    def flank(d, F, strong=0.0):
        skirt = np.clip(F["skirt"] * (1 + 0.8 * soft(5)), 0.0, 3 * F["skirt"])           # the wall stands out and back: bays with a slope of stones in them, and buttresses
        high = np.maximum(F["high"] + F["wander"] * (0.75 * soft(14) + 0.45 * soft(5)), F["least"])
        high = np.maximum(high, strong * M["wall"]["high"])
        high = np.minimum(high, np.maximum(back * F["share"], F["least"]))                # never the whole of a low saddle: its back stays round
        run = high / (F["steep"] * (1 + F["steep_by"] * np.clip(soft(8), -1.5, 1.5)) * (1 - strong) + M["wall"]["steep"] * strong)
        a = np.clip(d - skirt, 0, None)
        up = F["skirt_rise"] * np.minimum(d, skirt)
        face = np.minimum(a / run, 1.0)
        S = F["shelf"]                                                                      # here and there the wall stands back on a shelf half way up
        shelf = ramp(0.2, 1.0, soft(9)) * S["deep"]
        mid = S["at"] + 0.12 * soft(11)
        a2 = np.where(a < run * mid, a, np.maximum(a - shelf, run * mid))
        face = np.minimum(a2 / run, 1.0)
        face = face - F["bulge"] * np.sin(2 * np.pi * face) / (2 * np.pi)                    # steepest half way up: a slanting way across it is too steep too
        over = np.maximum(a2 - run, 0)
        return up + high * face + F["shoulder"] * F["round"] * (1 - np.exp(-over / F["round"]))
    land = flank(deep, M["wall"]); dc = np.maximum(sd, 0)
    bay = nd.gaussian_filter(np.maximum(sd, 0), 0.7)
    sea = flank(bay, M["sea"], near)
    mt = _least(_least(land, back, M["rounding"]), sea, M["rounding"] * (1 - 0.9 * near))   # (a rounded corner where wall and sea cliff meet would be a way up)
    mt = np.where(region, np.maximum(mt, 0), 0.0)
    # running water
    W = M["water"]
    if W["steps"]:
        z = plain + mt; z0 = z.copy()
        wet = np.where(sd > 0, z + 0.4 * soft(3) * region, -1.0)
        free = region * (sd > 0) * ramp(1.0, 5.0, deep)
        cut = z0 - _rain(wet, free.astype(float), cell, W["cut"], W["power"], int(W["steps"]))
        cut = np.clip(nd.gaussian_filter(cut, 0.7), 0, None)
        most = W["deepest_wall"] + (W["deepest"] - W["deepest_wall"]) * ramp(W["from"][0], W["from"][1], deep)   # hardly at all in the walls over the plains
        cut = most * (1 - np.exp(-cut / most))
        mt = np.maximum(mt - cut * region, 0)
    slope = np.hypot(*np.gradient(mt, cell))
    mt += M["rough"] * soft(1.8) * ramp(0.7, 1.6, slope) * ramp(2, 6, deep)                 # broken rock where it is steep
    mt = nd.gaussian_filter(np.maximum(mt, 0), 0.7)
    return mt * region * ramp(0, 2.0, dc) * ramp(M["spring_clear"], M["spring_clear"] + 3.0, clear)
