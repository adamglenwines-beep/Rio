"""Sea round one (22 Dec 2026): the foam picture the sea uses, godot/textures/foam_age.png, 1024 x 1024, tiles.
RED = how long each dot of foam lasts, evenly spread from 0 (goes first) to 1 (goes last), so the shader can wear
foam away with age just by raising a threshold: thick foam -> foam with holes -> a net of threads -> nothing, and a
threshold of t always leaves 1 - t of the area covered. GREEN = fine bubbles, for light and shade inside thick foam.
    python3 tools/sea/foam_age.py      (needs numpy, scipy, Pillow)"""
import os, numpy as np
from PIL import Image
from scipy.spatial import cKDTree
from scipy import ndimage
N = 1024
rng = np.random.default_rng(12)
def smooth(s, seed):
    r = np.random.default_rng(seed).standard_normal((N, N))
    f = ndimage.gaussian_filter(r, s, mode='wrap'); return f / f.std()
yy, xx = np.mgrid[0:N, 0:N].astype(np.float64)
def cells(n, seed, warp, ws):
    """0 on the threads between holes, rising to the middle of each hole; holes of very different sizes"""
    r = np.random.default_rng(seed); p = r.random((n, 2)) * N
    dens = smooth(90, seed + 50)                                   # crowd the points in places: small holes there
    keep = r.random(n) < 1 / (1 + np.exp(-1.6 * dens[p[:, 1].astype(int), p[:, 0].astype(int)]))
    p = p[keep]; t = cKDTree(p, boxsize=N)
    q = np.stack([(xx + warp * smooth(ws, seed + 1)) % N, (yy + warp * smooth(ws, seed + 2)) % N], -1).reshape(-1, 2)
    d, _ = t.query(q, k=2, workers=-1)
    e = (d[:, 1] - d[:, 0]).reshape(N, N)
    size = ndimage.gaussian_filter(e, 40, mode='wrap') * 2.2
    return np.clip(e / size, 0, 1.6)
big = cells(520, 1, 11, 14); mid = cells(2600, 2, 6, 8); small = cells(15000, 3, 2.5, 4)
thread = 1 - np.minimum(big, 1) ** 0.7                             # 1 on the big net's threads
f = thread * 1.0 + (1 - np.minimum(mid, 1) ** 0.8) * 0.55 + (1 - np.minimum(small, 1)) * 0.28
f += 0.38 * smooth(60, 7) + 0.16 * smooth(14, 8)                   # patches that last longer, so it breaks into islands
f = ndimage.gaussian_filter(f, 0.8, mode='wrap')
red = np.empty(N * N); red[np.argsort(f, axis=None)] = np.linspace(0, 1, N * N); red = red.reshape(N, N)
g = (1 - np.minimum(small, 1)) * 0.6 + 0.25 * smooth(1.6, 9) + 0.2 * smooth(6, 10)
g = (g - np.percentile(g, 2)) / (np.percentile(g, 98) - np.percentile(g, 2))
out = np.dstack([red, np.clip(g, 0, 1), np.zeros((N, N))])
here = os.path.dirname(os.path.abspath(__file__))
Image.fromarray((out * 255).astype(np.uint8)).save(here + '/../../godot/textures/foam_age.png')
