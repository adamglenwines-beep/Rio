#!/usr/bin/env python3
"""KA10 (26 Dec 2026): which way, and how fast, the net of sunlight runs over the sea floor: the way the waves go, slantwise in to every shore, slower where it is shallow.

From the picture of the waves (data/islands/<name>_waves.bin, tools/sea/shore_waves.py: a wave runs to where the time of its coming grows) and the depths. For every
island one small picture, a square every `ways.cell` metres over the same ground as its depth file: metres a second to the east and to the south, 0 to 255 = -1 to 1.
Numbers: data/sea_beds.json -> ways. Run it again after shore_waves.py or a change of those numbers (tests/sea_beds_test.gd says so if you forget).
    python3 tools/sea/lace_ways.py [--look DIR]        three seconds        Written: godot/data/islands/<name>_lace.bin"""
import json, os, sys, zlib
import numpy as np
from scipy import ndimage as nd

D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'godot', 'data')
W = json.load(open(os.path.join(D, 'sea_beds.json')))['ways']; CELL = int(W['cell'])


def island(name, look):
    f = os.path.join(D, 'islands', name + '_sea1_floor.bin')
    if not os.path.exists(f): f = os.path.join(D, 'islands', name + '_floor.bin')
    h = np.fromfile(f, '<f2').astype(float); n = int(round(len(h) ** 0.5)); h = h.reshape(n, n)
    T = np.frombuffer(zlib.decompress(open(os.path.join(D, 'islands', name + '_waves.bin'), 'rb').read()), '<f2').reshape(n, n, 2)[..., 0].astype(float)
    gz, gx = np.gradient(T); l = np.hypot(gx, gz) + 1e-9
    sea = (h < 0).astype(float)
    way = [nd.gaussian_filter(g / l * sea, W['even']) for g in (gx, gz)]                     # one place like its neighbours, or the net would be pulled out of shape
    far = [nd.gaussian_filter(g / l * sea, W['even'] * 4) for g in (gx, gz)]                 # (inland and where two trains of waves meet: the way of the wider surroundings)
    way = [a + 0.05 * b for a, b in zip(way, far)]; l = np.hypot(*way) + 1e-9
    deep = np.clip((np.maximum(-h, 0) - W['slow_to']) / (W['fast_from'] - W['slow_to']), 0, 1)
    pace = nd.gaussian_filter(W['pace'][0] + (W['pace'][1] - W['pace'][0]) * deep, W['even'] * 0.5)
    v = np.stack([way[0] / l * pace, way[1] / l * pace], 2)
    v = v.reshape(n // CELL, CELL, n // CELL, CELL, 2).mean((1, 3))
    np.clip(np.round(v * 127.5 + 127.5), 0, 255).astype(np.uint8).tofile(os.path.join(D, 'islands', name + '_lace.bin'))
    d = h.reshape(n // CELL, CELL, n // CELL, CELL).mean((1, 3)); seen = (d < 0) & (d > -8)
    J = [np.gradient(v[..., k], CELL) for k in (0, 1)]; pull = np.sqrt(sum(a ** 2 for j in J for a in j))
    off = nd.distance_transform_edt(d < 0); oz, ox = np.gradient(nd.gaussian_filter(off, 1.5)); inward = -(v[..., 0] * ox + v[..., 1] * oz) / (np.hypot(*np.moveaxis(v, 2, 0)) * np.hypot(ox, oz) + 1e-9)
    print(f'{name}: {n // CELL} squares; where the net is seen {np.hypot(*np.moveaxis(v, 2, 0))[seen].mean():.2f} m a second, towards land on {100 * (inward[seen] > 0).mean():.0f}%; '
          f'pulled out of shape by {100 * np.quantile(pull[seen], .5):.1f}% a second in the middle, {100 * np.quantile(pull[seen], .95):.1f}% at worst (95th)')
    if look:
        import cv2
        k = 3; im = np.zeros((n, n, 3), np.uint8); im[h > 0] = (60, 90, 120); im[h <= 0] = (120, 60, 20); im[(h <= 0) & (h > -8)] = (170, 130, 40)
        im = cv2.resize(im, None, fx=k, fy=k, interpolation=0)
        for z in range(0, n // CELL, 2):
            for x in range(0, n // CELL, 2):
                if -14 < d[z, x] < 1:
                    a = np.array([x + .5, z + .5]) * CELL * k; cv2.arrowedLine(im, tuple(map(int, a)), tuple(map(int, a + v[z, x] * 34)), (255, 255, 255), 1, cv2.LINE_AA, tipLength=.4)
        cv2.imwrite(os.path.join(look, name + '_lace.png'), im)


if __name__ == '__main__':
    only = [a[7:] for a in sys.argv if a.startswith('--only=')]                       # CT1: as in shore_waves.py
    for i in json.load(open(os.path.join(D, 'sea.json')))['islands'] + [{'name': k} for k in json.load(open(os.path.join(D, 'lands.json')))['other']]:
        if only and i['name'] not in only: continue
        island(i['name'], sys.argv[sys.argv.index('--look') + 1] if '--look' in sys.argv else None)
