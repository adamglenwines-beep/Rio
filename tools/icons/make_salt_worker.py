"""The salt worker's picture (O14, 28 Dec 2026): a heap of salt with a wooden rake across it.

    python3 tools/icons/make_salt_worker.py && python3 tools/icons/make_function_icons.py        (from the repo root; needs Pillow and numpy)

Writes godot/ui/icons/master/salt_worker.png, 512 x 512, see-through.
"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
N, K = 512, 2
M = N * K
rng = np.random.default_rng(4)
yy, xx = np.mgrid[0:500, 0:500]
g = np.zeros((500, 500))
for cx, cy, h, r in [(215, 215, 270, 190), (375, 300, 165, 120)]:
    d, q = np.hypot(xx - cx, yy - cy), np.arctan2(yy - cy, xx - cx)
    rr = r * (1 + 0.03 * np.sin(5 * q + cx) + 0.02 * np.sin(11 * q))
    g = np.maximum(g, h * (np.sqrt(np.clip(1 - d / rr, 0, 1) ** 2 + 0.004) - 0.063))
grain = np.asarray(Image.fromarray((rng.random((90, 90)) * 255).astype(np.uint8)).resize((500, 500), Image.BICUBIC)).astype(float) / 255
g = np.where(g > 1, g + grain * 6, 0)
gy, gx = np.gradient(g)
light = np.array([-.62, -.30, .72])
light /= np.linalg.norm(light)
lam = np.clip((-gx * light[0] - gy * light[1] + light[2]) / np.sqrt(gx ** 2 + gy ** 2 + 1), 0, 1)
S, flat = 1.9, 0.5
im = np.zeros((M, M, 4))
for y in range(500):
    for x in range(500):
        if g[y, x] > 1:
            X, Y = int(20 + x * S), int(470 + y * S * flat - g[y, x] * 0.86 * S)
            if 0 <= X < M - 3 and 0 <= Y < M:
                im[max(0, Y):min(M, Y + 9), X:X + 3, :3] = np.array([138, 154, 182]) * (1 - lam[y, x]) + np.array([255, 253, 247]) * lam[y, x]
                im[max(0, Y):min(M, Y + 9), X:X + 3, 3] = 255
heap = Image.fromarray(im.clip(0, 255).astype(np.uint8), "RGBA")


def beam(a, b, w, col):
    """A round piece of wood from a to b, light on its upper side."""
    global heap
    a, b = np.array(a, float), np.array(b, float)
    n = np.array([-(b - a)[1], (b - a)[0]])
    n /= np.linalg.norm(n)
    n = n if n[1] < 0 else -n
    top = Image.new("RGBA", (M, M), (0, 0, 0, 0))
    dr = ImageDraw.Draw(top)
    for i in range(12):
        u = i / 11 * 2 - 1                      # from the lower edge to the upper
        k = 0.55 + 0.5 * (0.5 + 0.5 * u)
        o, half = n * u * w * 0.5 * 0.92, w / 12 + 1
        dr.line([tuple(a + o), tuple(b + o)], fill=tuple(int(min(255, c * k)) for c in col) + (255,), width=int(half * 2))
    shade = Image.new("RGBA", (M, M), (60, 70, 95, 0))
    shade.putalpha(Image.composite(top.getchannel("A"), Image.new("L", (M, M), 0), heap.getchannel("A")).transform((M, M), Image.AFFINE, (1, 0, -10, 0, 1, -26)).filter(ImageFilter.GaussianBlur(9)).point(lambda v: int(v * 0.5)))
    shade.putalpha(Image.fromarray(np.minimum(np.asarray(shade.getchannel("A")), np.asarray(heap.getchannel("A")))))
    heap = Image.alpha_composite(Image.alpha_composite(heap, shade), top)


wood = (196, 138, 78)
beam((930, 60), (330, 800), 52, wood)
beam((150, 700), (520, 940), 74, (176, 118, 64))
heap.resize((N, N), Image.LANCZOS).save(os.path.join(ROOT, "godot", "ui", "icons", "master", "salt_worker.png"), optimize=True)
