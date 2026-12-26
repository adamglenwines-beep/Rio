"""wall_contrast.py FOLDER... : how much the terrace walls stand out from the ground, in pictures taken with godot/tests/qa/terraces.gd --marks --as=png
(NAME.png and NAME_mark.png, the walls in magenta). Vines (green) are left out. Lightness is L* (0 black to 100 white); a gap of about 2 can just be seen.
 wall, ground  their mean lightness; the ground is what lies up to a stone's throw round the walls, but not right at them (there is shade)
 gap           wall minus ground
 colour        how far apart they are in colour and lightness together (CIE Lab)
 lines         how strong the light and dark lines along the walls are: the spread of lightness (standard deviation) in the walls and close round them
"""
import glob, os, sys
import numpy as np
from PIL import Image


def lab(a):
    a = a / 255.0
    a = np.where(a <= 0.04045, a / 12.92, ((a + 0.055) / 1.055) ** 2.4)
    xyz = a @ np.array([[0.4124, 0.2126, 0.0193], [0.3576, 0.7152, 0.1192], [0.1805, 0.0722, 0.9505]]) / np.array([0.9505, 1.0, 1.089])
    f = np.where(xyz > 0.008856, np.cbrt(xyz), 7.787 * xyz + 16 / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)


def grow(m, n):
    for _ in range(n):
        k = m.copy()
        k[1:] |= m[:-1]; k[:-1] |= m[1:]; k[:, 1:] |= m[:, :-1]; k[:, :-1] |= m[:, 1:]
        m = k
    return m


def measure(path):
    p = np.asarray(Image.open(path).convert("RGB")).astype(float)
    k = np.asarray(Image.open(path[:-4] + "_mark.png").convert("RGB")).astype(int)
    wall = (k[..., 0] > 140) & (k[..., 2] > 140) & (k[..., 1] < 90)
    if wall.sum() < 200:
        return None
    # how thick a wall is in the picture says how far out to look for the ground
    thick = max(2, int(np.median([c for c in np.diff(np.flatnonzero(np.diff(np.pad(wall, ((1, 1), (0, 0))).astype(int).T.ravel())))[::2]])))
    green = p[..., 1] > p[..., 0] * 1.12
    near, out = max(1, thick // 3), max(3, thick)
    band = grow(wall, near) & ~green
    ground = grow(wall, near + out) & ~grow(wall, near) & ~green
    L = lab(p)
    w, g = L[wall & ~green].mean(0), L[ground].mean(0)
    return w[0], g[0], w[0] - g[0], np.linalg.norm(w - g), L[band][:, 0].std(), thick


for d in sys.argv[1:]:
    print(d)
    for f in sorted(glob.glob(d + "/*.png")):
        if f.endswith("_mark.png") or not os.path.exists(f[:-4] + "_mark.png"):
            continue
        r = measure(f)
        print("  %-14s" % os.path.basename(f)[:-4] + ("too few walls" if r is None else " wall %5.1f  ground %5.1f  gap %+5.1f  colour %5.1f  lines %5.1f  (a wall is %d pixels high)" % r))
