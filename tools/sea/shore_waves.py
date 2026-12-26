#!/usr/bin/env python3
"""V14 (26 Dec 2026), a living shore: when does a wave arrive, and how strong is it there?

For every island one picture, laid out exactly like its depth file (data/islands/<name>_floor.bin, 1 m squares, the island with 32 m of sea round it):
  first number   seconds: the crest of a wave passes this spot so much later than it passed the starting line (whole beats taken off). Where the number grows
                 slowly the waves run fast. Lines of equal seconds ARE the crests, so waves turn to face the beach by themselves: they run slower in shallow water.
  second number  0.. 1: how much of the swell comes in here: 1 on open coast that faces it, little in a cove, behind a headland, on the far side of an island.
The islands' ground never changes shape, so this is worked out once, here; walls and quays built in play are laid over it by scripts/shore_waves.gd.

The first wave of data/water.json (rolling, the preset in use) is the swell: its direction, its length and its beat. Change those and run this again
(godot/tests/shore_waves_test.gd says so if you forget).   python3 tools/sea/shore_waves.py [--look DIR]        about 20 seconds
Written: godot/data/islands/<name>_waves.bin (half floats, packed with zlib), and <name>_beach.bin: the height of the land by the water, smoothed. The ground
is made of 1 m squares and falls in small stairs at the water's edge; the white edge of a wave on the sand would follow each of them (--beach: only these)."""
import json, math, os, sys, zlib
import numpy as np
from numba import njit
from scipy import ndimage as nd

HERE = os.path.dirname(os.path.abspath(__file__)); G = os.path.join(HERE, '..', '..', 'godot'); D = os.path.join(G, 'data')
water = json.load(open(os.path.join(D, 'water.json'))); sea = json.load(open(os.path.join(D, 'sea.json')))
N = water['live']['bake']; ROLL = water['rolling']; P = {**ROLL, **ROLL['presets'][ROLL['preset']]}


def swell():
    """direction (x, z), waves a metre, turns a second, start, as scripts/sea.gd set_waves() has them for the first wave"""
    a = math.radians(P['waves'][0][0]); k = 2 * math.pi / P['waves'][0][1]
    return (math.sin(a), -math.cos(a)), k, math.sqrt(9.81 * k) * P['speed'], 0.0


@njit
def sweep(T, fixed, slow, land):
    h, w = T.shape
    for turn in range(60):
        most = 0.0
        for way in range(4):
            ys = range(h) if way in (0, 1) else range(h - 1, -1, -1)
            for y in ys:
                xs = range(w) if way in (0, 2) else range(w - 1, -1, -1)
                for x in xs:
                    if fixed[y, x] or land[y, x]:
                        continue
                    a = min(T[y, x - 1] if x > 0 else 1e9, T[y, x + 1] if x < w - 1 else 1e9)
                    b = min(T[y - 1, x] if y > 0 else 1e9, T[y + 1, x] if y < h - 1 else 1e9)
                    s = slow[y, x]
                    if abs(a - b) >= s:
                        t = min(a, b) + s
                    else:
                        t = 0.5 * (a + b + math.sqrt(2 * s * s - (a - b) ** 2))
                    if t < T[y, x] - 1e-5:
                        most = max(most, T[y, x] - t); T[y, x] = t
        if most < 1e-4:
            break
    return turn


@njit
def open_share(land, dirs, weights, reach):
    """the share of the swell's directions from which nothing stands in the way (land = 1 m squares)"""
    h, w = land.shape; out = np.zeros((h, w), np.float32)
    for y in range(h):
        for x in range(w):
            if land[y, x]:
                continue
            for i in range(len(weights)):
                free = True; r = 3.0
                while r < reach:
                    px = int(x - dirs[i, 0] * r); py = int(y - dirs[i, 1] * r)
                    if px < 0 or py < 0 or px >= w or py >= h:
                        break
                    if land[py, px]:
                        free = False; break
                    r += 1.0
                if free:
                    out[y, x] += weights[i]
    return out


def soft(a, ok, s):
    """blurred, counting only the squares where ok"""
    return nd.gaussian_filter(np.where(ok, a, 0.0), s) / np.maximum(nd.gaussian_filter(ok.astype(float), s), 1e-6)


def beach(name, half, margin):
    """the land's height round the waterline without its stairs: one half float for each square, packed"""
    side = int(round(2 * (half + margin))); f = os.path.join(D, 'islands', name + '_sea1_floor.bin')
    if not os.path.exists(f): f = os.path.join(D, 'islands', name + '_floor.bin')
    g = np.fromfile(f, np.float16).astype(float).reshape(side, side); m = N['beach_most']
    low = nd.gaussian_filter(np.clip(g, -m, m), N['beach_soft']).astype('<f2')
    pack = zlib.compress(low.tobytes(), 9); open(os.path.join(D, 'islands', name + '_beach.bin'), 'wb').write(pack); print(f'{name}: beach {len(pack) // 1024} KB')


def island(name, at, half, margin):
    side = int(round(2 * (half + margin))); f = os.path.join(D, 'islands', name + '_sea1_floor.bin')
    if not os.path.exists(f): f = os.path.join(D, 'islands', name + '_floor.bin')
    hgt = np.fromfile(f, np.float16).astype(float).reshape(side, side)
    pad = int(N['pad']); g = np.pad(hgt, pad, constant_values=-30.0); n = g.shape[0]
    land = g > 0.0
    lab, cnt = nd.label(land); size = nd.sum(land, lab, range(1, cnt + 1))          # (a single stone is no land)
    land = np.isin(lab, 1 + np.flatnonzero(size > 60))
    lo = np.array(at) - (half + margin) - pad
    X, Z = np.meshgrid(lo[0] + np.arange(n) + 0.5, lo[1] + np.arange(n) + 0.5)
    (dx, dz), k, om, ph = swell(); beat = 2 * math.pi / om
    b = ROLL['bend']; BX = X + b * (np.sin(Z * 0.023 + 1.1) + 0.5 * np.sin(Z * 0.061 + X * 0.013)); BZ = Z + b * (np.sin(X * 0.019 + 0.4) + 0.5 * np.sin(X * 0.053 - Z * 0.017))
    plain = (k * (dx * BX + dz * BZ) + ph - math.pi / 2) / om                          # when the crest of the drawn swell passes
    depth = np.maximum(nd.gaussian_filter(np.where(land, 0.0, np.maximum(-g, 0.0)), N['depth_soft']), 0.0)
    off = nd.distance_transform_edt(~land)
    speed = np.clip(P['speed'] * np.sqrt(9.81 * depth), N['slowest'], om / k)          # (as real waves: the shallower the slower; and, the shores here being steep,
    speed = np.minimum(speed, N['slowest'] + (om / k - N['slowest']) * np.clip(off / N['turn_from'], 0, 1) ** N['slows'])      # a little sooner than real ones, or they would hardly turn)
    straight = open_share(land, np.array([[dx, dz]]), np.array([1.0]), 900.0) > 0.5
    straight = nd.binary_erosion(straight, iterations=4, border_value=1)
    fixed = (off > N['turn_from']) & straight
    T = np.where(fixed, plain, 1e9); turns = sweep(T, fixed, 1.0 / speed, land)
    bad = T > 1e8; T[bad] = 0.0
    T = soft(T, ~land & ~bad, N['soft'])                                              # and on to the land: the time of the water next to it
    near = nd.distance_transform_edt(land | bad, return_distances=False, return_indices=True); ext = soft(T[near[0], near[1]], np.ones_like(land), 2.0)
    T = np.where(land, ext, T)
    span = np.radians(np.arange(-90, 91, 7.5)); wt = np.exp(-(np.degrees(span) / N['spread']) ** 2 / 2); wt /= wt.sum()
    base = math.atan2(dz, dx); dirs = np.stack([np.cos(base + span), np.sin(base + span)], 1)
    share = open_share(land, dirs, wt, 200.0)
    E = soft(share, ~land, N['share_soft']); E = np.where(land, soft(E[near[0], near[1]], np.ones_like(land), 2.0), E)
    E = N['least'] + (1 - N['least']) * np.clip(E / N['full'], 0, 1)
    cut = slice(pad, pad + side); T = T[cut, cut]; E = E[cut, cut]
    T -= beat * round(float(np.median(T)) / beat)
    out = np.stack([T, np.round(E * 255) / 255], 2).astype('<f2')
    pack = zlib.compress(out.tobytes(), 9); open(os.path.join(D, 'islands', name + '_waves.bin'), 'wb').write(pack)
    print(f'{name}: {side} m, beat {beat:.2f} s, {turns} turns, seconds {T.min():.1f} to {T.max():.1f}, open {E[~land[cut, cut]].mean():.2f}, {len(pack) // 1024} KB')
    return T, E, hgt, beat


if __name__ == '__main__':
    mg = sea['shore_margin']; show = sys.argv[sys.argv.index('--look') + 1] if '--look' in sys.argv else None
    for i in sea['islands']:
        half = json.load(open(os.path.join(D, 'islands', i['name'] + '.json')))['half'] if 'half' not in i else i['half']
        beach(i['name'], half, mg)
        if '--beach' in sys.argv: continue
        T, E, hgt, beat = island(i['name'], i.get('at', [0, 0]), half, mg)
        if show:
            from PIL import Image
            ph = (-T / beat) % 1.0; near = np.clip((45 - nd.distance_transform_edt(hgt < 0)) / 30, 0, 1); lum = (np.exp(-ph * 9) * near) * E
            im = np.stack([40 + 215 * lum, 80 + 175 * lum, 130 * np.ones_like(lum) + 100 * lum], 2); im[hgt > 0] = np.stack([220 * E, 140 * E + 50, 90 * np.ones_like(E)], 2)[hgt > 0]
            Image.fromarray(im.clip(0, 255).astype(np.uint8)).resize((T.shape[1] * 2,) * 2).save(os.path.join(show, i['name'] + '_waves.png'))
