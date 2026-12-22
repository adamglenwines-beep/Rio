# H1 (stone and quay run): the two built stone walls of the Level 1 houses, from two CC0 photos in assets/textures
# (stone_wall and stone_wall_04, Poly Haven). Each becomes one picture and its own matching bumps:
#   godot/textures/level1_wall_<a|b>_c.webp  colour; alpha = the joints: 0 in the mortar, else the stone's own number 0.25..1
#   godot/textures/level1_wall_<a|b>_n.webp  bumps, with the joints filled nearly level with the stones
# The joints are filled with pale sandy mortar. Run:  python3 tools/textures/level1_walls.py
import os
import numpy as np
from PIL import Image
from scipy import ndimage as nd
from skimage.segmentation import watershed
from skimage.feature import peak_local_max
from skimage.morphology import convex_hull_image

R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
N = 1024
rng = np.random.default_rng(7)


def load(name, mode):
    im = Image.open(os.path.join(R, 'assets/textures', name)).convert(mode).resize((N, N), Image.LANCZOS)
    return np.asarray(im).astype(np.float64) / 255.0


def blur(a, s):
    return nd.gaussian_filter(a, s, mode='wrap') if a.ndim == 2 else np.dstack([nd.gaussian_filter(a[..., k], s, mode='wrap') for k in range(a.shape[2])])


def noise(s):
    n = blur(rng.standard_normal((N, N)), s)
    return n / n.std()


def wrap(a, k=128):
    return np.pad(a, k, mode='wrap')


def split(mask, gap, least):
    """The stones of a mask: one number each, 0 between them. A stone cut by the picture's edge is one stone."""
    k = 128
    m = wrap(mask, k)
    d = blur(nd.distance_transform_edt(m), 2.0)
    pk = peak_local_max(d, min_distance=gap, threshold_abs=5.0, exclude_border=False)
    seeds = np.zeros(m.shape, int)
    num = {}
    for y, x in pk:                                            # the same stone seen again over the edge gets the same number
        key = ((y - k) % N, (x - k) % N)
        hit = next((v for q, v in num.items() if min(abs(q[0] - key[0]), N - abs(q[0] - key[0])) < 5 and min(abs(q[1] - key[1]), N - abs(q[1] - key[1])) < 5), None)
        if hit is None:
            hit = len(num) + 1
            num[key] = hit
        seeds[y, x] = hit
    lab = watershed(-d, nd.grey_dilation(seeds, size=5), mask=m)[k:-k, k:-k]
    size = np.bincount(lab.ravel())
    lab[size[lab] < least] = 0
    return lab


def hulls(lab, k=128):
    """Each stone made whole: no bites out of its side."""
    big = wrap(lab, k)
    out = np.zeros_like(big)
    for v, sl in enumerate(nd.find_objects(big), 1):
        if sl is None:
            continue
        parts, n = nd.label(big[sl] == v)
        for q in range(1, n + 1):
            one = parts == q
            if one.sum() > 200:
                h = nd.binary_erosion(convex_hull_image(one), iterations=1)
                out[sl][h & (out[sl] == 0)] = v
    return out[k:-k, k:-k]


def make(tag, src, cut, wide, honey, spread, mean, by_colour=False):
    col = load('%s/%s_color.jpg' % (src, src), 'RGB')
    hgt = load('%s/%s_height.jpg' % (src, src), 'L')
    hgt = (hgt - hgt.min()) / (hgt.max() - hgt.min())
    local = hgt - blur(hgt, 26)                                # how far each spot stands over what is round it
    local /= local.std()
    if by_colour:                                              # (this photo's mortar is brown and dark, its stones pale and grey)
        g = blur(col.mean(2) - 1.6 * (col.max(2) - col.min(2)), 1.5)
        core = nd.binary_opening(g > cut, iterations=4)
        lab = hulls(split(core, 22, 500))
    else:
        core = nd.binary_opening(blur(local, 1.2) > cut, iterations=3)
        lab = split(core, 13, 260)
    # every spot belongs to its nearest stone; the joint is what lies near the line between two stones, or far from any
    big = np.pad(lab, 64, mode='wrap')
    dist, idx = nd.distance_transform_edt(big == 0, return_indices=True)
    own = big[idx[0], idx[1]][64:-64, 64:-64]
    dist = dist[64:-64, 64:-64]
    stone = 1.0 - np.clip((dist - wide + noise(5) * 0.7) / 2.4, 0, 1)
    edge = np.zeros((N, N), bool)
    for ax in (0, 1):
        for d in (1, -1):
            edge |= np.roll(own, d, ax) != own
    e = np.pad(edge, 64, mode='wrap')
    line = nd.distance_transform_edt(~e)[64:-64, 64:-64]
    stone = np.minimum(stone, np.clip((line - 1.6 + noise(4) * 0.5) / 2.0, 0, 1))
    stone = np.clip(blur(stone, 0.7), 0, 1)
    print(tag, 'stones', len(np.unique(lab)) - 1, 'joints %.0f%%' % (100 * (1 - stone.mean())))
    # colour: each stone keeps its photo grain, on a colour of its own between honey, sand and grey
    lum = col.mean(2)
    n = own.max() + 1
    m = nd.mean(lum, own, index=np.arange(n))
    grain = lum / np.maximum(m[own], 0.05)
    grain = 1.0 + (np.clip(grain, 0.45, 1.6) - 1.0) * 0.85
    if by_colour:                                              # where mortar lay inside a stone's outline, plain grain stands in for it
        ok = np.clip(blur((g > cut).astype(float), 1.5) * 2 - 1, 0, 1)
        grain = grain * ok + (1.0 + noise(1.3) * 0.05 + noise(5) * 0.04) * (1 - ok)
        grain = grain * (1.0 + noise(9) * 0.05)
    pal = np.array([[0.74, 0.61, 0.43], [0.80, 0.69, 0.51], [0.67, 0.57, 0.43], [0.64, 0.57, 0.46], [0.77, 0.69, 0.54], [0.66, 0.54, 0.39]])
    pick = rng.choice(len(pal), n, p=[0.27, 0.26, 0.17, 0.10, 0.15, 0.05])
    tone = 1.0 + rng.normal(0, spread, n)
    warm = pal[pick] * tone[:, None]
    photo = col / np.maximum(lum[..., None], 0.05)
    photo = 1.0 + (photo - 1.0) * 0.5
    st = warm[own] * grain[..., None]
    st = st * (1 - honey) + honey * (lum[..., None] * photo * 1.1) if honey else st
    st *= (0.80 + 0.20 * np.clip(line / 7.0, 0, 1))[..., None]                        # soft worn arrises
    mort = np.array([0.93, 0.84, 0.67]) * (1.0 + noise(1.0)[..., None] * 0.045 + noise(9)[..., None] * 0.05)
    out = mort * (1 - stone[..., None]) + st * stone[..., None]
    lip = np.clip(1 - np.abs(stone - 0.45) / 0.45, 0, 1) * np.clip(0.55 + noise(12) * 0.35, 0.1, 1)     # a thin shadow line, stronger here and there
    out *= (1 - 0.27 * lip)[..., None]
    out *= np.array(mean) / out.mean((0, 1))
    ids = 0.25 + 0.75 * rng.random(n)
    alpha = np.where(stone > 0.5, ids[own], 0.0)
    Image.fromarray((np.dstack([np.clip(out, 0, 1), alpha]) * 255 + 0.5).astype(np.uint8), 'RGBA').save(os.path.join(R, 'godot/textures/level1_wall_%s_c.webp' % tag), quality=92, alpha_quality=95, method=6, exact=True)
    # bumps: the stones a little pillowed, their own roughness from the photo, the mortar nearly level and sandy
    pillow = np.sqrt(np.clip(line / 13.0, 0, 1))
    rough = local * 1.0
    m2 = nd.mean(rough, own, index=np.arange(n))
    rough = np.clip(rough - m2[own], -1.2, 1.2)
    h = stone * (2.6 + 2.4 * pillow + 1.5 * rough) + (1 - stone) * (1.6 + 0.35 * noise(1.2) + 0.5 * noise(7))
    h = blur(h, 0.7)
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5
    nr = np.dstack([-gx * 0.75, gy * 0.75, np.ones_like(h)])
    nr /= np.linalg.norm(nr, axis=2, keepdims=True)
    Image.fromarray(((nr * 0.5 + 0.5) * 255 + 0.5).astype(np.uint8), 'RGB').save(os.path.join(R, 'godot/textures/level1_wall_%s_n.webp' % tag), quality=94, method=6)


old = np.asarray(Image.open(os.path.join(R, 'godot/textures/stone_wall_c.jpg')).convert('RGB')).astype(np.float64) / 255.0
mean = old.mean((0, 1))                                        # the same average as the old picture, so the other islands keep their colour
make('a', 'stone_wall', -0.25, 4.0, 0.25, 0.07, mean)
make('b', 'stone_wall_04', 0.30, 5.0, 0.0, 0.07, mean, True)
