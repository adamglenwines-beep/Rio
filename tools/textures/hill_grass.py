"""L1 (stone and quay run): dry grass seen from above, for the ground beyond the drawn blades. Our own drawing, no photo.
Red = light and dark (average 0.5), green = where clumps stand, blue = how straw-coloured each blade is. Tiles both ways.
Run from the repository root:  python3 tools/textures/hill_grass.py"""
import math
import random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

N, S = 1024, 2                       # size of the picture, and how much larger it is drawn
rnd = random.Random(12)
W = N * S
im = Image.new("RGB", (W, W), (70, 0, 90))
d = ImageDraw.Draw(im)


def blade(x, y, a, ln, wide, col):
    bend = rnd.uniform(-0.5, 0.5)
    p = [(x, y)]
    for k in range(1, 5):
        aa = a + bend * k / 4
        p.append((p[-1][0] + math.cos(aa) * ln / 4, p[-1][1] + math.sin(aa) * ln / 4))
    xs, ys = [q[0] for q in p], [q[1] for q in p]
    for ox in (-W, 0, W):
        for oy in (-W, 0, W):
            if max(xs) + ox < 0 or min(xs) + ox > W or max(ys) + oy < 0 or min(ys) + oy > W:
                continue
            for k in range(4):
                f = 0.65 + 0.35 * (k + 1) / 4                     # darker at the root
                d.line([(p[k][0] + ox, p[k][1] + oy), (p[k + 1][0] + ox, p[k + 1][1] + oy)],
                       fill=(int(col[0] * f), col[1], col[2]), width=max(1, round(wide * (1 - 0.15 * k))))


# thin short litter everywhere, then clumps of longer blades leaning out of one point, the darker ones first
for _ in range(16000):
    blade(rnd.uniform(0, W), rnd.uniform(0, W), rnd.uniform(0, math.tau), rnd.uniform(18, 46), 2,
          (rnd.randint(70, 150), 60, rnd.randint(60, 200)))
clumps = sorted([(rnd.random(), rnd.uniform(0, W), rnd.uniform(0, W), rnd.uniform(0.6, 1.5)) for _ in range(620)])
for lum, cx, cy, sz in clumps:
    hue = rnd.randint(60, 200)
    for _ in range(int(38 * sz)):
        a = rnd.uniform(0, math.tau)
        r = rnd.uniform(0, 16) * sz
        blade(cx + math.cos(a) * r, cy + math.sin(a) * r, a + rnd.uniform(-0.5, 0.5), rnd.uniform(40, 92) * sz, 3,
              (int(90 + 90 * lum + rnd.uniform(-25, 60)), 230, max(0, min(255, hue + rnd.randint(-40, 40)))))
a = np.asarray(im.resize((N, N), Image.LANCZOS)).astype(float)
a[..., 0] = np.clip(a[..., 0] * (127.5 / a[..., 0].mean()), 0, 255)
g = Image.fromarray(a[..., 1].astype("uint8"))
a[..., 1] = np.asarray(Image.fromarray(np.tile(np.asarray(g), (3, 3))).filter(ImageFilter.GaussianBlur(5)))[N:2 * N, N:2 * N]
Image.fromarray(a.astype("uint8")).save("godot/textures/hill_grass.webp", quality=88, method=6)
print("hill_grass.webp", a.mean((0, 1)).round(1), a.std((0, 1)).round(1))
