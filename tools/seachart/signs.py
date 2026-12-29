"""The small drawings of the sea chart (CHART1): compass rose, towns, ships, waves and the scroll of the title. Called by draw_chart.py.
Each is ink on see-through ground; what has to hide the ink behind it (walls, sails) is filled with paper."""
import math
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from pen import SS, along, shaky, smooth_noise

INK = (52, 33, 20)
PAPER = (236, 223, 192)
RED = (176, 74, 48)              # the thin colours such charts were washed with
GREEN = (92, 122, 84)
BLUE = (70, 98, 122)
GOLD = (200, 156, 72)


def wash(col, much):
    """A colour as thin as water: so much of it, the rest is paper."""
    return tuple(int(round(p + (c - p) * much)) for c, p in zip(col, PAPER))


class Pic:
    def __init__(self, w, h, rng):
        self.w, self.h, self.rng = w, h, rng
        self.im = Image.new("RGBA", (w * SS, h * SS), INK + (0,))
        self.d = ImageDraw.Draw(self.im)

    def fill(self, pts, col, a=255):
        self.d.polygon([(x * SS, y * SS) for x, y in pts], fill=col + (a,))

    def line(self, pts, w=2.0, much=0.5, wave=14.0, ink=INK, taper=0.0):
        p = shaky(pts, self.rng, much, wave, 2.0)
        n = len(p)
        u = np.linspace(0, 1, n)
        ws = w * (1 + 0.22 * smooth_noise(self.rng, n, 9)) * (1 - taper * u)
        p = p * SS
        t = np.gradient(p, axis=0)
        q = np.stack([-t[:, 1], t[:, 0]], 1) / np.maximum(np.hypot(t[:, 0], t[:, 1]), 1e-6)[:, None]
        r = np.maximum(ws, 0.5)[:, None] * SS * 0.5
        self.d.polygon([tuple(v) for v in np.concatenate([p + q * r, (p - q * r)[::-1]])], fill=ink + (255,))

    def closed(self, pts, w=2.0, col=PAPER, **k):
        if col:
            self.fill(pts, col)
        for a, b in zip(pts, list(pts[1:]) + [pts[0]]):
            self.line([a, b], w, **k)

    def hatch(self, a, b, c, d, gap=5.0, w=1.2):
        """Lines from the edge a-b to the edge d-c, side by side."""
        a, b, c, d = [np.array(v, float) for v in (a, b, c, d)]
        n = max(int(np.hypot(*(b - a)) / gap), 1)
        for i in range(n):
            t = (i + 0.5 + self.rng.uniform(-0.15, 0.15)) / n
            self.line([a + (b - a) * t, d + (c - d) * t], w, 0.3)

    def small(self):
        """Made smaller with its see-through edges kept the right colour."""
        a = np.asarray(self.im).astype(np.float32)
        al = a[:, :, 3:4] / 255
        pre = np.concatenate([a[:, :, :3] * al, al], 2).reshape(self.h, SS, self.w, SS, 4).mean((1, 3))
        k = np.maximum(pre[:, :, 3:4], 1e-4)
        col = np.where(pre[:, :, 3:4] > 1e-4, pre[:, :, :3] / k, np.array(INK, np.float32))
        return Image.fromarray(np.concatenate([col, pre[:, :, 3:4] * 255], 2).clip(0, 255).astype(np.uint8), "RGBA")


# ------------------------------------------------------------------ the compass rose

def rose(out):
    rng = np.random.default_rng(8)
    n = 1024
    P = Pic(n, n, rng)
    c = n / 2

    def pt(deg, r):
        a = math.radians(deg - 90)
        return (c + math.cos(a) * r, c + math.sin(a) * r)

    def ring(r, w):
        P.line([pt(a, r) for a in np.linspace(0, 362, 120)], w, 0.7, 60)

    P.fill([pt(a, 330) for a in range(0, 360, 4)], PAPER)
    ring(330, 3.6)
    ring(318, 1.6)
    ring(276, 1.8)
    for a in range(0, 360, 5):                      # the ring of degrees
        P.line([pt(a, 276), pt(a, 318 if a % 10 == 0 else 300)], 1.5, 0.2)
    for a in range(0, 360, 10):
        if a % 20 == 0:
            for r in range(280, 318, 7):
                P.line([pt(a, r), pt(a + 5, r), pt(a + 10, r)], 1.1, 0.2)

    def star(first, step, r_out, r_in, colour):
        for a in np.arange(first, 360, step):
            tip, l, r = pt(a, r_out), pt(a - 11.25 * (2 if step == 90 else 1), r_in), pt(a + 11.25 * (2 if step == 90 else 1), r_in)
            P.fill([tip, l, (c, c)], PAPER)
            P.fill([tip, r, (c, c)], wash(colour, 0.8))
            for t in np.arange(0.1, 0.94, 0.055):          # its dark half: short strokes from the middle line to the edge
                u = (tip[0] + (c - tip[0]) * t, tip[1] + (c - tip[1]) * t)
                e = (tip[0] + (r[0] - tip[0]) * min(t * 1.12, 1), tip[1] + (r[1] - tip[1]) * min(t * 1.12, 1))
                P.line([u, e], 1.5, 0.2)
            for q in ([tip, l], [tip, r], [tip, (c, c)], [l, (c, c)], [r, (c, c)]):
                P.line(q, 2.2, 0.5)

    star(22.5, 45, 262, 60, RED)
    star(45, 90, 305, 74, GREEN)
    star(0, 90, 372, 82, BLUE)
    P.fill([pt(a, 30) for a in range(0, 360, 6)], GOLD)
    ring(30, 2.6)
    ring(20, 1.6)
    # the lily over the north
    x, y = c, c - 372
    leaf = [(x, y - 104), (x + 17, y - 66), (x + 13, y - 34), (x, y - 12), (x - 13, y - 34), (x - 17, y - 66)]
    P.closed(leaf, 2.4, GOLD)
    P.line([(x, y - 98), (x, y - 16)], 1.4)
    for s in (-1, 1):
        side = [(x + s * 6, y - 20), (x + s * 18, y - 44), (x + s * 36, y - 62), (x + s * 56, y - 58), (x + s * 60, y - 40), (x + s * 46, y - 30), (x + s * 48, y - 44), (x + s * 38, y - 46), (x + s * 26, y - 28), (x + s * 12, y - 10)]
        P.closed(side, 2.2, GOLD)
    P.closed([(x - 24, y - 20), (x + 24, y - 20), (x + 24, y - 10), (x - 24, y - 10)], 2.0, GOLD)
    # the cross over the east (Levante), as on every chart of the old Mediterranean masters
    x, y = c + 372 + 48, c
    for q in ([(x - 34, y - 7), (x + 34, y - 7), (x + 34, y + 7), (x - 34, y + 7)], [(x - 7, y - 34), (x + 7, y - 34), (x + 7, y + 34), (x - 7, y + 34)]):
        P.closed(q, 2.2, RED)
    f = ImageFont.truetype(os.path.join(out, "font", "IMFePIrm28P.ttf"), 62 * SS)
    for a, l in ((45, "G"), (135, "S"), (180, "O"), (225, "L"), (270, "P"), (315, "M")):
        q = pt(a, 398 if a % 90 == 0 else 366)
        P.d.text((q[0] * SS, q[1] * SS), l, font=f, fill=INK + (255,), anchor="mm")
    P.small().save(os.path.join(out, "rose.png"), optimize=True)


# ------------------------------------------------------------------ the towns: 9 drawings in a row of 3 by 3, from one hut to a harbour town

STAGES = [1, 3, 6, 10, 16, 24, 34, 46, 60]           # houses in each drawing (data/sea_chart.json says from how many real ones it is used)
CELL = 384


def house(P, x, y, w, h, deep, kind):
    """One house on the ground line y, its front to us and its side in shade."""
    r = P.rng
    roof = h * r.uniform(0.32, 0.46)
    s = deep
    lean = r.uniform(-0.8, 0.8)
    a, b = (x, y), (x + w, y)
    c, d = (x + w + lean, y - h), (x + lean, y - h)
    e, f = (x + w + s, y - s * 0.25), (x + w + s + lean, y - h - s * 0.12)
    P.fill([b, e, f, c], PAPER)
    P.hatch(b, c, f, e, 3.6, 1.25)
    P.line([b, e], 1.5)
    P.line([e, f], 1.6)
    P.closed([a, b, c, d], 1.7)
    if kind == "gable":                                  # its gable to us
        top = ((c[0] + d[0]) / 2, y - h - roof)
        back = (top[0] + s, top[1] - s * 0.12)
        P.fill([c, top, back, f], wash(RED, 0.62))
        P.hatch(c, top, back, f, 4.6, 1.1)
        P.closed([d, c, top], 1.7)
        P.line([top, back], 1.8)
        P.line([back, f], 1.6)
        P.line([(d[0] - 1.5, d[1] + 1), top], 1.9)
    else:                                                # its long side to us
        q1, q2 = (d[0] + s * 0.55, y - h - roof), (c[0] + s * 0.45, y - h - roof)
        P.fill([c, q2, f], PAPER)
        P.hatch(c, q2, q2, f, 3.6, 1.1)
        P.closed([(d[0] - 2, d[1]), (c[0] + 1, c[1]), q2, q1], 1.7, wash(RED, 0.55 + 0.25 * r.random()))
        P.hatch((d[0], d[1]), (c[0], c[1]), q2, q1, 5.0, 1.0)
        P.line([q2, f], 1.6)
    n = max(int(w / 11), 1)
    rows = 1 if h < 21 else 2
    for j in range(rows):
        for i in range(n):
            u = x + w * (i + 0.5) / n + r.uniform(-0.7, 0.7)
            v = y - h * (0.72 if j == 0 else 0.36)
            P.fill([(u - 1.6, v - 2.6), (u + 1.6, v - 2.6), (u + 1.6, v + 2.6), (u - 1.6, v + 2.6)], INK)


def tower(P, x, y, w, h):
    """The town's old watch tower, with its battlements."""
    P.fill([(x + w, y), (x + w + 7, y - 2), (x + w + 7, y - h - 1), (x + w, y - h)], PAPER)
    P.closed([(x, y), (x + w, y), (x + w - 0.5, y - h), (x + 0.5, y - h)], 1.8)
    P.hatch((x + w, y), (x + w, y - h), (x + w + 7, y - h - 1), (x + w + 7, y - 2), 3.4, 1.3)
    P.line([(x + w + 7, y - 2), (x + w + 7, y - h - 1)], 1.6)
    P.closed([(x - 2.5, y - h), (x + w + 9, y - h - 1), (x + w + 9, y - h - 7), (x - 2.5, y - h - 6)], 1.7)
    for i in range(4):
        u = x - 2 + i * (w + 8) / 3.5
        P.closed([(u, y - h - 6), (u + 3.6, y - h - 6), (u + 3.6, y - h - 11), (u, y - h - 11)], 1.3)
    P.fill([(x + w / 2 - 1.6, y - h * 0.72), (x + w / 2 + 1.6, y - h * 0.72), (x + w / 2 + 1.6, y - h * 0.58), (x + w / 2 - 1.6, y - h * 0.58)], INK)
    P.line([(x + w / 2 + 3, y - h - 8), (x + w / 2 + 3, y - h - 26)], 1.5)
    fl = [(x + w / 2 + 3, y - h - 26), (x + w / 2 + 19, y - h - 22), (x + w / 2 + 3, y - h - 17)]
    P.closed(fl, 1.3, RED)


def towns(out):
    sheet = Image.new("RGBA", (CELL * 3, CELL * 3), INK + (0,))
    for k, n in enumerate(STAGES):
        rng = np.random.default_rng(40 + k)
        P = Pic(CELL, CELL, rng)
        # rows of houses, the ones behind first and higher up the hill
        rows = [[1], [1, 2], [2, 4], [2, 3, 5], [3, 5, 8], [4, 6, 7, 7], [5, 8, 11, 10], [6, 9, 11, 11, 9], [7, 11, 14, 15, 13]][k]
        size = [1.3, 1.25, 1.12, 1.05, 1.0, 0.98, 0.94, 0.9, 0.86][k]
        base = 262.0
        wide = {}
        for j, m in enumerate(rows):
            wide[j] = m * 27.0 * size
        for j, m in enumerate(rows):
            up = (len(rows) - 1 - j) * 25.0 * size
            xs = CELL / 2 - wide[j] / 2 + rng.uniform(-6, 6)
            step = wide[j] / m
            order = sorted(range(m), key=lambda i: -abs(i - m / 2 + 0.3))      # the outer ones first
            if j == max(len(rows) - 3, 0) and k >= 4:
                tower(P, CELL / 2 + (-0.16 if k % 2 else 0.12) * wide[j], base - up - 8, 15 * size, (64 + 5 * k) * size)
            for i in order:
                w = step * rng.uniform(0.62, 0.92)
                h = rng.uniform(17, 27) * size * (1.0 + 0.05 * k * (1 if j else 0.6))
                house(P, xs + step * i + rng.uniform(-3, 3), base - up + rng.uniform(-3, 3) - 5 * math.cos((i + 0.5 - m / 2) / max(m, 2) * 3.0), w, h, 7.5 * size, "gable" if rng.random() < 0.42 else "long")
        W = max(wide.values()) / 2 + 12
        if k == 0:                                       # one hut and the well
            x = CELL / 2 + 30
            P.closed([(x, base), (x + 13, base), (x + 13, base - 8), (x, base - 8)], 1.7)
            P.line([(x + 1, base - 8), (x + 1, base - 22), (x + 12, base - 22), (x + 12, base - 8)], 1.6)
        # the ground they stand on, and from the sixth on a quay with a mole
        for q in range(3):
            P.line([(CELL / 2 - W * (1 - q * 0.16), base + 5 + q * 5), (CELL / 2 + W * (0.96 - q * 0.22), base + 6 + q * 5)], 1.5 - q * 0.3, 1.2, 22)
        if k >= 5:
            x0, x1 = CELL / 2 - W * 0.62, CELL / 2 + W * 0.7
            P.closed([(x0, base + 8), (x1, base + 8), (x1, base + 17), (x0, base + 17)], 1.7)
            P.hatch((x0, base + 8), (x1, base + 8), (x1, base + 17), (x0, base + 17), 7.0, 1.1)
            if k >= 6:
                m = [(x1, base + 10), (x1 + 34, base + 24), (x1 + 26, base + 46), (x1 + 17, base + 44), (x1 + 21, base + 29), (x1 - 6, base + 17)]
                P.closed(m, 1.7)
                P.hatch(m[1], m[2], m[3], m[4], 5.0, 1.1)
        sheet.paste(P.small(), (CELL * (k % 3), CELL * (k // 3)))
    sheet.save(os.path.join(out, "towns.png"), optimize=True)


# ------------------------------------------------------------------ the ships: 4 by 2, all sailing to the right; the lower row lies with its sails down

SHIP = 256


def hull(P, x0, x1, y, deep, col, sheer=8):
    n = 12
    top = [(x0 + (x1 - x0) * i / n, y - sheer * (2 * i / n - 0.9) ** 2) for i in range(n + 1)]
    low = [(x1 - 8 - (x1 - x0 - 18) * i / n, y + deep * math.sin(math.pi * (0.16 + 0.72 * i / n)) ** 0.6) for i in range(n + 1)]
    P.fill(top + low, wash(col, 0.42))
    P.line(top, 2.6)
    P.line([top[-1]] + low + [top[0]], 2.6)
    mid = [(a[0] * 0.98 + 0.02 * (x0 + x1) / 2, a[1] + deep * 0.34) for a in top[1:-1]]
    P.line(mid, 1.4)
    for i in range(1, n):                            # its shade
        P.line([(top[i][0], top[i][1] + deep * 0.42), (top[i][0] + 2, y + deep * 0.86)], 1.3, 0.3)


def lateen(P, foot, peak, clew, swell=16):
    """A three-cornered sail on its long yard."""
    a, b, c = [np.array(v, float) for v in (foot, peak, clew)]
    out_ = np.array([swell, 0.0])
    leech = [b + (c - b) * t + out_ * math.sin(math.pi * t) * 0.6 for t in np.linspace(0, 1, 8)]
    base = [c + (a - c) * t + np.array([0, 9.0]) * math.sin(math.pi * t) for t in np.linspace(0, 1, 7)]
    P.fill([tuple(v) for v in [a, b] + leech + base], PAPER)
    P.line([tuple(v) for v in leech], 2.0)
    P.line([tuple(v) for v in base], 2.0)
    for t in (0.25, 0.45, 0.65, 0.82):                # its cloths
        p = a + (b - a) * t
        q = a + (c - a) * t + np.array([0, 9.0]) * math.sin(math.pi * t)
        P.line([tuple(p), tuple((p + q) / 2 + out_ * 0.25), tuple(q)], 1.1, 0.4)
    d = (b - a) / np.hypot(*(b - a))
    P.line([tuple(a - d * 9), tuple(b + d * 9)], 3.0, 0.5)


def waves_under(P, x0, x1, y):
    for i in range(3):
        a = x0 + i * 9 - 10
        b = x1 - i * 15 + 12
        P.line([(u, y + i * 7 + 2.6 * math.sin(u / 7.5 + i)) for u in np.arange(a, b, 4)], 1.7 - 0.3 * i, 0.4)


def ship(P, kind, up):
    if kind == "gozzo":
        P.line([(122, 176), (126, 96)], 3.0)
        if up:
            lateen(P, (166, 160), (92, 74), (84, 160), -9)
        else:
            P.line([(84, 150), (168, 160)], 3.6, 0.8)
        hull(P, 72, 186, 176, 20, GREEN)
        for x in (104, 128, 152):
            P.line([(x, 175), (x - 13, 196)], 1.7)
        waves_under(P, 60, 196, 200)
    elif kind == "leudo":
        P.line([(134, 176), (144, 82)], 3.4)
        P.line([(196, 168), (230, 152)], 2.6)
        if up:
            lateen(P, (190, 152), (84, 40), (66, 154), -14)
            P.closed([(226, 152), (150, 84), (186, 156)], 1.9)
        else:
            P.line([(70, 146), (196, 160)], 4.4, 0.9)
        hull(P, 50, 204, 178, 26, RED)
        waves_under(P, 36, 214, 208)
    elif kind == "tartana":
        P.line([(134, 176), (138, 60)], 3.8)
        P.line([(200, 166), (238, 146)], 2.8)
        if up:
            lateen(P, (190, 148), (78, 26), (54, 156), -16)
            P.closed([(234, 146), (144, 62), (184, 154)], 1.9)
        else:
            P.line([(66, 140), (200, 158)], 4.8, 0.9)
        hull(P, 42, 210, 178, 30, BLUE, 12)
        P.closed([(48, 166), (76, 172), (76, 156), (46, 150)], 1.9)
        waves_under(P, 28, 222, 212)
    else:                                            # the trader from beyond the islands: two masts with square sails
        for x, t in ((92, 44), (150, 34)):
            P.line([(x, 176), (x + 2, t)], 3.8)
        P.line([(206, 164), (244, 140)], 2.8)
        for x, t in ((92, 44), (150, 34)):
            for j, (w, h0, h1) in enumerate(((20, 6, 32), (27, 40, 76), (31, 84, 118))):
                y0, y1 = t + h0, t + h1
                if up:
                    v = np.linspace(0, 1, 8)
                    right = [(x + w + 5 + 9 * math.sin(math.pi * e ** 0.8), y0 + (y1 - y0) * e) for e in v]
                    left = [(x - w + 3 + 7 * math.sin(math.pi * e ** 0.8), y0 + (y1 - y0) * e) for e in v[::-1]]
                    P.fill(right + left, PAPER)
                    P.line(right, 1.9)
                    P.line(left, 1.5)
                    P.line([right[-1], (x + 5, y1 - 4), left[0]], 1.6)
                    for e in (0.3, 0.55, 0.8):            # the shade in it
                        P.line([(x + w + 11 - 15 * e, y0 + 4), (x + w + 14 - 13 * e, y1 - 5)], 1.0, 0.3)
                P.line([(x - w - 1, y0), (x + w + 10, y0)], 2.6)
        if up:
            P.closed([(240, 141), (158, 60), (202, 158)], 1.8)
        P.fill([(153, 34), (178, 28), (153, 22)], RED)
        P.line([(152, 36), (152, 20)], 2.0)
        hull(P, 40, 216, 178, 32, GOLD, 14)
        P.closed([(44, 166), (80, 174), (80, 154), (42, 146)], 1.9)
        for x in (100, 122, 144, 166):
            P.fill([(x, 183), (x + 6, 183), (x + 6, 189), (x, 189)], INK)
        waves_under(P, 26, 228, 214)


def ships(out):
    sheet = Image.new("RGBA", (SHIP * 4, SHIP * 2), INK + (0,))
    for i, k in enumerate(("gozzo", "leudo", "tartana", "trader")):
        for j, up in enumerate((True, False)):
            P = Pic(SHIP, SHIP, np.random.default_rng(70 + i * 2 + j))
            ship(P, k, up)
            sheet.paste(P.small(), (SHIP * i, SHIP * j))
    sheet.save(os.path.join(out, "ships.png"), optimize=True)


# ------------------------------------------------------------------ the waves of the open sea (4 by 2) and the scroll of the title

def marks(out):
    sheet = Image.new("RGBA", (128 * 4, 64 * 2), INK + (0,))
    for i in range(8):
        rng = np.random.default_rng(90 + i)
        P = Pic(128, 64, rng)
        n = [3, 2, 4, 2, 3, 1, 2, 3][i]
        y = 22
        x = 14 + rng.uniform(0, 12)
        for j in range(2 if i % 3 else 1):
            for q in range(max(n - j, 1)):
                x0 = x + j * 13 + q * 24
                arc = [(x0 + 24 * u, y + j * 13 - 7.5 * math.sin(math.pi * u) ** 0.8 + 2 * u) for u in np.linspace(0, 1, 9)]
                P.line(arc, 2.1, 0.5, 10, taper=0.45)
        sheet.paste(P.small(), (128 * (i % 4), 64 * (i // 4)))
    sheet.save(os.path.join(out, "waves.png"), optimize=True)
    scroll(out)


def scroll(out):
    """A sheet with rolled ends, two olive branches under it; the words are set in the picture (the title never changes)."""
    rng = np.random.default_rng(5)
    W, H = 1280, 760
    P = Pic(W, H, rng)
    x0, x1, y0, y1 = 150, W - 150, 120, 520

    def bow(x, y):
        return y + 26 * ((x - W / 2) / (W / 2 - 150)) ** 2
    xs = np.linspace(x0, x1, 40)
    top = [(x, bow(x, y0)) for x in xs]
    low = [(x, bow(x, y1)) for x in xs]
    P.fill(top + low[::-1], PAPER)
    for s, xe in ((-1, x0), (1, x1)):                    # the rolled ends
        a, b = bow(xe, y0), bow(xe, y1)
        for r in (0, 1):
            w = 46
            q = [(xe, a - 26), (xe + s * w, a - 16), (xe + s * w, b + 30), (xe, b + 20)]
        P.closed(q, 3.4)
        P.hatch((xe + s * w, a - 12), (xe + s * w, b + 26), (xe + s * w * 0.5, b + 22), (xe + s * w * 0.5, a - 18), 8.0, 1.5)
        for yy, d in ((a - 21, -1), (b + 25, 1)):
            sp = [(xe + s * (w / 2 + (23 - t * 3.0) * math.cos(t * 1.35)), yy + d * (13 - t * 1.6) * math.sin(t * 1.35) * 0.9) for t in np.linspace(0, 6.4, 40)]
            P.fill(sp[:22], PAPER)
            P.line(sp, 2.6, 0.4)
    P.line(top, 3.6, 0.9, 50)
    P.line(low, 3.6, 0.9, 50)
    P.line([(x, y + 13) for x, y in top], 1.5, 0.6, 50)
    P.line([(x, y - 13) for x, y in low], 1.5, 0.6, 50)
    ro = os.path.join(out, "font", "IMFePIrm28P.ttf")
    it = os.path.join(out, "font", "IMFePIit28P.ttf")

    def words(t, y, f, size, gap=0.0):
        f = ImageFont.truetype(f, int(size * SS))
        long = sum(f.getlength(c) + gap * SS for c in t) - gap * SS
        x = W * SS / 2 - long / 2
        for c in t:
            P.d.text((x, y * SS), c, font=f, fill=INK + (255,), anchor="ls")
            x += f.getlength(c) + gap * SS
    words("Carta Nautica", 236, it, 96, 1)
    words("delle Isole", 312, it, 62, 1)
    words("DEL MAR LIGURE", 398, ro, 74, 6)
    words("con i suoi porti, cale e scogli", 466, it, 50, 0.5)
    # two olive branches, tied in the middle
    for s in (-1, 1):
        br = [(W / 2 + s * (14 + 300 * t), 590 + 34 * math.sin(t * 2.6) - 62 * t * t) for t in np.linspace(0, 1, 24)]
        P.line(br, 3.4, 0.6, 40, taper=0.6)
        for i in range(2, 23):
            x, y = br[i]
            for e in (-1, 1):
                if rng.random() < 0.14:
                    continue
                a = math.atan2(br[i][1] - br[i - 1][1], br[i][0] - br[i - 1][0]) + e * rng.uniform(0.5, 0.95)
                L = rng.uniform(30, 44) * (1.0 - 0.4 * i / 23)
                tip = (x + math.cos(a) * L, y + math.sin(a) * L)
                n = (-math.sin(a) * L * 0.15, math.cos(a) * L * 0.15)
                m = ((x + tip[0]) / 2, (y + tip[1]) / 2)
                P.fill([(x, y), (m[0] + n[0], m[1] + n[1]), tip, (m[0] - n[0], m[1] - n[1])], GREEN)
                P.line([(x, y), (m[0] + n[0], m[1] + n[1]), tip], 1.7, 0.2)
                P.line([(x, y), (m[0] - n[0], m[1] - n[1]), tip], 1.7, 0.2)
    P.closed([(W / 2 - 15, 578), (W / 2 + 15, 578), (W / 2 + 12, 604), (W / 2 - 12, 604)], 2.4, RED)
    for s in (-1, 1):
        P.line([(W / 2 + s * 6, 604), (W / 2 + s * 20, 634), (W / 2 + s * 12, 668)], 3.0, 0.8, taper=0.4)
    P.small().save(os.path.join(out, "scroll.png"), optimize=True)
