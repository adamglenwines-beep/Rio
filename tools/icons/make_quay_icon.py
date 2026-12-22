"""The Build card picture for the quay (Q1, stone and quay run): a paved stone quay with one bend, the water in front of it
and a gozzo, in the same card frame as the other pictures. Run from the repo root: python3 tools/icons/make_quay_icon.py"""
from PIL import Image, ImageDraw, ImageFilter
import random

S = 4                                           # drawn 4 times too big, then shrunk, for smooth edges
W, H = 256 * S, 192 * S
ref = Image.open("godot/ui/icons/slipway.png").convert("RGBA")
card = ref.getpixel((128, 12))
im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
d = ImageDraw.Draw(im)
d.rounded_rectangle([3 * S, 3 * S, W - 3 * S, H - 3 * S], radius=22 * S, fill=card)
rng = random.Random(4)


def iso(x, y, z=0.0):
    return (W / 2 + (x - y) * 11.0 * S, H * 0.52 + (x + y) * 5.9 * S - z * 12.5 * S)


def quad(pts, fill, line=None):
    d.polygon([iso(*p) for p in pts], fill=fill, outline=line)


shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
ImageDraw.Draw(shadow).polygon([iso(-5.4, -4.8, -1.3), iso(5.6, -4.8, -1.3), iso(5.6, 5.0, -1.3), iso(-5.4, 5.0, -1.3)], fill=(60, 45, 30, 90))
im.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(5 * S)))
d = ImageDraw.Draw(im)
a, b = 5.2, 4.6
quad([(-a, b, -.9), (a, b, -.9), (a, b, -1.35), (-a, b, -1.35)], (44, 128, 158))         # the block of water
quad([(a, -b, -.9), (a, b, -.9), (a, b, -1.35), (a, -b, -1.35)], (36, 112, 142))
quad([(-a, -b, -.9), (a, -b, -.9), (a, b, -.9), (-a, b, -.9)], (74, 168, 194))
deck = [(-a, -b), (a, -b), (a, -.6), (-.2, -.6), (-1.6, 1.4), (-1.6, b), (-a, b)]        # the paving, with its bend
edge = [deck[2], deck[3], deck[4], deck[5]]


def wall(p, q, base):
    n = max(2, round(((p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2) ** .5 / .75))
    for r in range(3):
        z1, z0 = -.3 * r, -.3 * (r + 1)
        off = .5 * (r % 2)
        for k in range(-1, n + 1):
            u0, u1 = max(0, (k + off) / n), min(1, (k + 1 + off) / n)
            if u1 <= u0:
                continue
            v = rng.uniform(.88, 1.1)
            c = tuple(min(255, int(x * v)) for x in base)
            A = (p[0] + (q[0] - p[0]) * u0, p[1] + (q[1] - p[1]) * u0)
            B = (p[0] + (q[0] - p[0]) * u1, p[1] + (q[1] - p[1]) * u1)
            quad([(*A, z1), (*B, z1), (*B, z0), (*A, z0)], c, (120, 102, 78))


wall(edge[0], edge[1], (186, 164, 128))
wall(edge[1], edge[2], (168, 146, 112))
wall(edge[2], edge[3], (152, 132, 102))
wall((-1.6, b), (-a, b), (186, 164, 128))
d.polygon([iso(*p) for p in deck], fill=(222, 204, 170))
mask = Image.new("L", (W, H), 0)
ImageDraw.Draw(mask).polygon([iso(*p) for p in deck], fill=255)
cob = im.copy()
c = ImageDraw.Draw(cob)
y = -b
while y < b:                                                                            # cobbles
    x = -a + rng.uniform(-.3, 0)
    while x < a:
        w = rng.uniform(.45, .7)
        v = rng.randint(-12, 10)
        c.polygon([iso(x + .04, y + .04), iso(x + w - .04, y + .04), iso(x + w - .04, y + .4), iso(x + .04, y + .4)], fill=(226 + v, 209 + v, 177 + v))
        x += w
    y += .44
im.paste(cob, (0, 0), mask)
d = ImageDraw.Draw(im)
for p, q in zip(edge, edge[1:]):                                                        # the cap stones along the water
    L = ((p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2) ** .5
    t = ((q[0] - p[0]) / L, (q[1] - p[1]) / L)
    m = (t[1] * .45, -t[0] * .45)
    if (p[0] + m[0]) + (p[1] + m[1]) > p[0] + p[1]:
        m = (-m[0], -m[1])
    n = max(2, round(L / .95))
    for k in range(n):
        A = (p[0] + t[0] * L * k / n, p[1] + t[1] * L * k / n)
        B = (p[0] + t[0] * L * (k + 1) / n, p[1] + t[1] * L * (k + 1) / n)
        v = rng.randint(-10, 8)
        quad([(*A, .06), (*B, .06), (B[0] + m[0], B[1] + m[1], .06), (A[0] + m[0], A[1] + m[1], .06)], (240 + v, 227 + v, 198 + v), (150, 130, 100))


def gozzo(x, y):                                                                        # bow in to the quay
    L, w = 2.5, .62
    def ring(k, z):
        out = []
        for i in range(25):
            u = i / 24 * 2 - 1
            out.append((x + w * k * (1 - abs(u) ** 2.4), y + u * L * .5 * k, z + .16 * u * u))
        for i in range(25):
            u = 1 - i / 24 * 2
            out.append((x - w * k * (1 - abs(u) ** 2.4), y + u * L * .5 * k, z + .16 * u * u))
        return [iso(*p) for p in out]
    d.polygon(ring(1.0, -.85), fill=(38, 74, 118))
    d.polygon(ring(1.05, -.55), fill=(238, 232, 218))
    d.polygon(ring(.9, -.52), fill=(134, 88, 54))
    for u in (-.45, .05, .5):
        quad([(x - w * .8, y + u - .1, -.45), (x + w * .8, y + u - .1, -.45), (x + w * .8, y + u + .1, -.45), (x - w * .8, y + u + .1, -.45)], (176, 126, 82))


gozzo(1.5, 1.6)
gozzo(3.4, 1.6)
im = im.resize((256, 192), Image.LANCZOS)
for p in ("godot/ui/icons/master/quay.png", "godot/ui/icons/quay.png"):
    im.save(p)
