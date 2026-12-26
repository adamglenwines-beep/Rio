"""V12b (26 Dec 2026): the net of sunlight on the sea floor, godot/kit/sea/sea_net.png (Adam's red marks in docs/reference/cala-sea-marked-2026-12-25.jpg; C in
cala-sea-floor-key.jpg). Parallel sunlight goes through a rippled surface, is bent, and is collected where it lands on a flat floor: rounded cells, soft fairly
wide lines, brightest where they meet.
    python3 tools/sea/caustics.py            reads godot/data/sea_beds.json -> nets; two minutes; the same numbers give the same picture
The picture is a sheet of `steps` nets, `across` beside each other and then the next row, the same water a moment later each time; the last leads back to the
first, and each repeats without a seam to all sides. Red is that moment, green the one after it: the shader wants both at once, and so gets them with one look
(KA10, 26 Dec 2026). scripts/sea_beds.gd makes one stack of them. Here the lines only part, meet and bend; that the whole net runs towards the beach is the
shader's work, with the ways of tools/sea/lace_ways.py. (Tried first: two still nets moving across each other, the darker of the two at each dot: it broke the
lines to crumbs.)
Grey 0 to 255 = 0 to `most` times the light of a floor without ripples; the average is exactly 1, so far off, where the lines run together, the sand is neither
lighter nor darker for it."""
import json, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage
from multiprocessing import Pool

G = os.path.dirname(os.path.abspath(__file__)) + '/../../godot/'
C = json.load(open(G + 'data/sea_beds.json'))['nets']
N, TILE, STEPS = C['dots'], C['tile'], C['steps']
CELL = TILE / N
rng = np.random.default_rng(C['seed'])
y, x = np.mgrid[0:N, 0:N] * CELL
waves = []
for i in range(C['waves']):                                   # ripples from all sides, each a whole number of times over the tile and round the loop
    lam = C['ripple'][0] * (C['ripple'][1] / C['ripple'][0]) ** rng.random()
    t = rng.uniform(0, 2 * np.pi)
    kx, ky = np.round(TILE / lam * np.cos(t)), np.round(TILE / lam * np.sin(t))
    k = np.hypot(kx, ky)
    if k > 0:
        waves.append((kx, ky, k, rng.uniform(0, 2 * np.pi), int(rng.integers(C['rounds'][0], C['rounds'][1] + 1))))


def net(step):
    gx, gy = np.zeros((N, N)), np.zeros((N, N))
    for kx, ky, k, ph, quick in waves:
        s = np.cos(2 * np.pi / TILE * (kx * x + ky * y) + ph - 2 * np.pi * quick * step / STEPS) * k ** -0.3
        gx += s * kx / k; gy += s * ky / k
    r = np.sqrt((gx ** 2 + gy ** 2).mean())
    out = np.zeros(N * N)                                     # the slope bends the light sideways: `throw` metres on average by the time it reaches the floor
    M = 6                                                     # rays along a side of a dot
    for a in range(M):
        for b in range(M):
            ox, oy = (a + 0.5) / M - 0.5, (b + 0.5) / M - 0.5
            sx = ndimage.shift(gx, (-oy, -ox), order=1, mode='grid-wrap'); sy = ndimage.shift(gy, (-oy, -ox), order=1, mode='grid-wrap')
            px = (x / CELL + ox + sx / r * C['throw'] / CELL) % N; py = (y / CELL + oy + sy / r * C['throw'] / CELL) % N
            i, j = np.floor(py).astype(int) % N, np.floor(px).astype(int) % N
            fy, fx = py - np.floor(py), px - np.floor(px)
            for di, wy in ((0, 1 - fy), (1, fy)):
                for dj, wx in ((0, 1 - fx), (1, fx)):
                    out += np.bincount((((i + di) % N) * N + (j + dj) % N).ravel(), (wy * wx).ravel(), N * N)
    return ndimage.gaussian_filter(out.reshape(N, N) / (M * M), C['soft'] / CELL, mode='wrap')


with Pool() as pool:
    all_ = pool.map(net, range(STEPS))
all_ = [np.minimum(a, C['most']) for a in all_]
all_ = [a / a.mean() for a in all_]
grey = [(np.clip(a / C['most'], 0, 1) * 255 + 0.5).astype(np.uint8) for a in all_]
ACROSS = C['across']
sheet = np.zeros((STEPS // ACROSS * N, ACROSS * N, 3), np.uint8)
for s in range(STEPS):
    i, j = s // ACROSS * N, s % ACROSS * N
    sheet[i:i + N, j:j + N, 0] = grey[s]; sheet[i:i + N, j:j + N, 1] = grey[(s + 1) % STEPS]
Image.fromarray(sheet).save(G + 'kit/sea/sea_net.png', optimize=True)
near = np.mean([np.corrcoef(all_[s].ravel(), all_[(s + 1) % STEPS].ravel())[0, 1] for s in range(STEPS)])
sheet = np.stack(all_)
print('%d nets of %d dots; 5th part %.2f, middle %.2f, 95th %.2f, 99.5th %.2f of the plain light; two neighbours are %.2f alike' % ((STEPS, N) + tuple(np.quantile(sheet, q) for q in (.05, .5, .95, .995)) + (near,)))
if '--look' in sys.argv:
    Image.fromarray((np.clip(np.hstack([np.tile(a, (2, 1)) for a in [all_[0], 0.5 * (all_[0] + all_[1]), all_[1], all_[3]]]) / C['most'], 0, 1) ** 0.7 * 255).astype(np.uint8)).save(sys.argv[sys.argv.index('--look') + 1])
