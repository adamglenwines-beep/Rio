"""The monsters and pictures of the sea chart (CHART3): a sea serpent, a whale with two spouts, a sea horse, a great polyp, a giant lobster and a sea hog; two
dolphins and a siren with two tails; and the two heads that blow the winds. In the manner of the charts of about 1540 to 1600 (Olaus Magnus, Ortelius): beasts
half out of the water, scales, bristles and snarling mouths, a thin wash of colour. All of it is drawn here, as lines, with the pen of signs.py. Called by draw_chart.py."""
import math
import os
import numpy as np
from PIL import Image
from pen import SS, along
from signs import BLUE, GOLD, GREEN, INK, PAPER, RED, Pic, wash

CELL = (560, 420)                # one drawing's room, in dots; the sheet is 4 by 2 of them (data/sea_chart.json, beasts, says how large it is on the chart)
WATER = 306                      # how far down in it the water lies
THICK, THIN = 2.3, 1.25          # the two pens: outlines, and shade


def spl(pts, closed=False, n=10):
    """A soft line through the points."""
    p = np.asarray(pts, float)
    m = len(p)
    out = []
    for i in range(m if closed else m - 1):
        a, b, c, d = [p[(i + k) % m] if closed else p[min(max(i + k, 0), m - 1)] for k in (-1, 0, 1, 2)]
        for t in np.linspace(0, 1, n, endpoint=False):
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    if not closed:
        out.append(p[-1])
    return np.array(out)


def shape(P, pts, col=PAPER, w=THICK, soft=True, closed=True, much=0.4):
    """An outline with its colour. closed=False: the first and last point are not joined by ink (it grows out of something there)."""
    q = spl(pts, closed) if soft else np.asarray(pts, float)
    if col:
        P.fill([tuple(v) for v in q], col)
    P.line(np.concatenate([q, q[:1]]) if closed else q, w, much)
    return q


def tone(P, edge, to, gap=4.4, w=THIN, bend=0.25, reach=(0.6, 1.15)):
    """Shade along an edge: strokes that start on it and run in the direction `to`, bent a little, some long and some short."""
    q, long = along(spl(edge), 1.0)
    d = np.array(to, float)
    side = np.array([-d[1], d[0]]) * bend
    s = gap * 0.5
    while s < long:
        a = q[int(s)]
        k = P.rng.uniform(*reach) * (0.45 + 0.55 * math.sin(math.pi * s / long) ** 0.6)
        P.line([a + d * k * u + side * k * math.sin(math.pi * u) for u in np.linspace(0, 1, 7)], w * 1.2, 0.15, taper=0.75)
        s += gap * P.rng.uniform(0.8, 1.2)


def watery(im, rng):
    """The colours as they dry on paper: here thin, there gathered; the ink stays as it is."""
    a = np.asarray(im).astype(np.float32)
    h, w = a.shape[:2]

    def cloud(n):
        c = Image.fromarray(rng.random((h // n + 3, w // n + 3)).astype(np.float32), "F")
        return np.asarray(c.resize((w, h), Image.BICUBIC))
    thin = np.clip(0.30 + 0.75 * (0.65 * cloud(46) + 0.35 * cloud(15) - 0.5) * 1.6, 0.0, 0.85)
    light = np.clip((a[:, :, :3].mean(2) - 95) / 40, 0, 1)
    k = (thin * light)[:, :, None]
    a[:, :, :3] = a[:, :, :3] * (1 - k) + np.array(PAPER, np.float32) * k
    return Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA")


def eye(P, x, y, r=5.0, look=-1, brow=True):
    P.fill([(x + r * 1.25 * math.cos(a), y + r * math.sin(a)) for a in np.linspace(0, 6.28, 20)], PAPER)
    P.line([(x + r * 1.25 * math.cos(a), y + r * math.sin(a)) for a in np.linspace(0, 6.4, 20)], 1.7, 0.2)
    P.fill([(x + look * r * 0.35 + r * 0.5 * math.cos(a), y + r * 0.5 * math.sin(a)) for a in np.linspace(0, 6.28, 12)], INK)
    if brow:
        P.line(spl([(x + look * r * 2.0, y - r * 0.5), (x, y - r * 1.75), (x - look * r * 2.2, y - r * 0.6)]), 2.6, 0.3)


def teeth(P, a, b, n, long, side):
    """Teeth from a to b, that point to `side` of that line."""
    a, b = np.array(a, float), np.array(b, float)
    t = (b - a) / n
    q = np.array([-t[1], t[0]]) / np.hypot(*t) * side
    for i in range(n):
        o = a + t * i
        k = long * P.rng.uniform(0.75, 1.15)
        P.closed([tuple(o), tuple(o + t * 0.5 + q * k), tuple(o + t * 0.9)], 1.2, PAPER, much=0.1)


class Body:
    """A body along a line of points (x, y, half its thickness)."""

    def __init__(self, P, pts):
        self.P = P
        q = spl(pts, n=16)
        d = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(q[:, :2], axis=0).T))])
        self.long = d[-1]
        self.s = np.arange(0, self.long, 1.5)
        self.p = np.stack([np.interp(self.s, d, q[:, k]) for k in range(3)], 1)
        t = np.gradient(self.p[:, :2], axis=0)
        self.t = t / np.maximum(np.hypot(*t.T), 1e-6)[:, None]
        self.n = np.stack([-self.t[:, 1], self.t[:, 0]], 1)

    def at(self, s, v, bow=0.0):
        """s: how far along, v: -1 to 1 across. bow: how far the middle of a cross line runs ahead."""
        i = int(np.clip(s / 1.5, 0, len(self.p) - 1))
        r = self.p[i, 2]
        return self.p[i, :2] + self.n[i] * r * v + self.t[i] * r * bow * (1 - v * v)

    def edge(self, v, a=0.0, b=1.0):
        i, j = int(a * len(self.p)), max(int(b * len(self.p)), 2)
        return self.p[i:j, :2] + self.n[i:j] * self.p[i:j, 2:3] * v

    def fill(self, col=PAPER):
        self.P.fill([tuple(v) for v in np.concatenate([self.edge(-1), self.edge(1)[::-1]])], col)

    def outline(self, w=THICK, a=0.0, b=1.0):
        self.P.line(self.edge(-1, a, b), w, 0.4)
        self.P.line(self.edge(1, a, b), w * 1.15, 0.4)

    def shade(self, side, reach=0.8, gap=4.4, w=THIN, a=0.0, b=1.0, bow=0.3):
        """Strokes round the body from its dark edge, long and short."""
        s = a * self.long
        while s < b * self.long:
            k = reach * self.P.rng.uniform(0.6, 1.15)
            self.P.line([self.at(s, side * (1 - k * u), bow) for u in np.linspace(0, 1, 7)], w * 1.25, 0.15, taper=0.75)
            s += gap * self.P.rng.uniform(0.8, 1.2)

    def bands(self, v0, v1, gap=9.0, w=THIN, a=0.0, b=1.0, bow=0.35):
        """The plates of a belly."""
        s = a * self.long
        while s < b * self.long:
            self.P.line([self.at(s, v, bow) for v in np.linspace(v0, v1, 6)], w, 0.15)
            s += gap

    def scales(self, size, lo=-0.9, hi=0.4, a=0.0, b=1.0, w=THIN, skip=0.12):
        """Rows of round scales, smaller where the body is thin and towards its edges."""
        s, row = a * self.long, 0
        while s < b * self.long:
            r = self.p[int(np.clip(s / 1.5, 0, len(self.p) - 1)), 2]
            m = max(int(round(math.pi * r / size)), 2)
            for k in range(m):
                th = -math.pi / 2 + math.pi * (k + (0.5 if row % 2 else 0.0)) / m
                v = math.sin(th)
                if not lo < v < hi or self.P.rng.random() < skip:
                    continue
                h = math.pi / m * 0.55
                self.P.line([self.at(s + size * 0.62 * math.cos(e * math.pi / 2), math.sin(np.clip(th + h * e, -1.5, 1.5))) for e in np.linspace(-1, 1, 6)], w, 0.1)
            s += size * 0.72
            row += 1

    def comb(self, side, high, step, col, a=0.0, b=1.0, lean=0.5, w=1.7):
        """A fin along one edge: rays that lean back, webbed between."""
        n = max(int((b - a) * self.long / step), 2)
        tips, feet = [], []
        for i in range(n + 1):
            s = (a + (b - a) * i / n) * self.long
            q = int(np.clip(s / 1.5, 0, len(self.p) - 1))
            k = high * (math.sin(math.pi * (0.12 + 0.8 * i / n)) ** 0.7) * self.P.rng.uniform(0.85, 1.12)
            f = self.at(s, side * 0.97)
            feet.append(f)
            tips.append(f + self.n[q] * side * k + self.t[q] * k * lean)
        web(self.P, feet, tips, col, w)


def web(P, feet, tips, col, w=1.7, dip=0.28):
    """Rays with skin between them: from each foot to its tip, hollow between two tips."""
    feet, tips = [np.asarray(v, float) for v in (feet, tips)]
    rim = [feet[0]]
    for i in range(len(tips)):
        rim.append(tips[i])
        if i < len(tips) - 1:
            m = (tips[i] + tips[i + 1]) / 2
            f = (feet[i] + feet[i + 1]) / 2
            for e, k in ((0.25, 0.8), (0.5, 1.0), (0.75, 0.8)):
                rim.append(tips[i] * (1 - e) + tips[i + 1] * e + (f - m) * dip * k)
    rim.append(feet[-1])
    P.fill([tuple(v) for v in rim + list(feet[::-1])], col)
    P.line(np.array(rim), w, 0.25)
    for a, b in zip(feet[1:-1], tips[1:-1]):
        P.line([a, b], THIN, 0.3, taper=0.4)


def fan(P, at, mid, wide, long, n, col, w=1.8, curl=0.0):
    """A fin or a tail that opens from one spot. mid: where it points (degrees, 0 = right, 90 = down); wide: how far it opens."""
    at = np.array(at, float)
    feet, tips = [], []
    for i in range(n):
        u = i / (n - 1) * 2 - 1
        d = math.radians(mid + u * wide / 2)
        k = long * (0.72 + 0.28 * abs(u)) if curl == 0 else long * (1 - curl * (u + 1) / 2)
        feet.append(at + np.array([-math.sin(math.radians(mid)), math.cos(math.radians(mid))]) * u * long * 0.09)
        tips.append(at + np.array([math.cos(d), math.sin(d)]) * k)
    web(P, feet, tips, col, w)


def sink(P, x0, x1, y, deep=200):
    """What is under the water is gone: the sheet is bare there again."""
    P.fill([(x, y + 3.0 * math.sin(x / 13.0)) for x in np.arange(x0, x1, 4)] + [(x1, y + deep), (x0, y + deep)], INK, 0)


def water(P, x0, x1, y, rows=4, seed=0.0):
    """The sea round a beast: long lines that swing, shorter further down, broken here and there."""
    for i in range(rows):
        a, b = x0 - 8 + i * 17 + P.rng.uniform(-6, 6), x1 + 8 - i * 21 + P.rng.uniform(-6, 6)
        xs = np.arange(a, b, 4)
        ys = y + i * 8.5 + 3.0 * np.sin(xs / 13.0 + i * 0.9 + seed)
        cut = [0] + sorted(int(v) for v in P.rng.uniform(0.15, 0.85, i) * len(xs)) + [len(xs)]
        for u, v in zip(cut, cut[1:]):
            if v - u > 6:
                P.line(np.stack([xs[u:v - 3], ys[u:v - 3]], 1), 1.8 - 0.22 * i, 0.4)


def ripple(P, x, y, r):
    """Rings where something goes into the water."""
    for k in (1.0, 1.5):
        P.line([(x + r * k * math.cos(a), y + r * k * 0.24 * math.sin(a)) for a in np.linspace(0.25, 2.9, 16)], 1.5, 0.3)


def spray(P, foot, bend, tip, n=5, w=1.7):
    """Water blown up: a bundle of lines that opens and falls over, drops at the end."""
    f, m, t = [np.array(v, float) for v in (foot, bend, tip)]
    side = np.array([t[0] - f[0], 0.0])
    side = side / max(abs(side[0]), 1)
    lines = []
    for i in range(n):
        u = i / (n - 1) * 2 - 1
        lines.append(spl([f + side * u * 3, m + side * u * 11 + np.array([0, -5.0 * u]), t + side * u * 17 + np.array([0, 9.0 * -u])], n=9))
    P.fill([tuple(v) for v in np.concatenate([lines[0], lines[-1][::-1]])], wash(BLUE, 0.22))
    for i, l in enumerate(lines):
        P.line(l, w if i in (0, n - 1) else THIN, 0.4)
    for i in range(7):
        x, y = t + side * P.rng.uniform(-20, 24) + np.array([0, P.rng.uniform(6, 36)])
        P.line([(x, y), (x + side[0] * 1.5, y + 5)], 1.8, 0.1, taper=0.6)


# ------------------------------------------------------------------ the monsters

def serpent(P):
    skin, comb = wash(GREEN, 0.42), wash(RED, 0.55)

    def arch(x, wide, high, r0, r1):
        a = np.linspace(math.pi, 0, 9)
        return Body(P, [(x + wide / 2 * math.cos(t), WATER + 26 - (high + 26) * math.sin(t) ** 0.85, r0 + (r1 - r0) * i / 8) for i, t in enumerate(a)])

    for x, wide, high, r0, r1 in ((462, 66, 52, 12, 9), (374, 92, 88, 19, 14), (264, 118, 132, 27, 21)):
        B = arch(x, wide, high, r0, r1)
        B.comb(-1, r0 * 0.75, r0 * 0.62, comb, 0.08, 0.92, 0.55)
        B.fill(skin)
        B.scales(9.5 * (r0 / 27) ** 0.5, -0.85, 0.42)
        B.bands(0.45, 1.0, 6.5)
        B.shade(1, 0.5, 5.0, a=0.35)
        B.outline()
    T = Body(P, [(508, WATER + 24, 8), (512, 276, 7), (524, 254, 5), (519, 232, 3)])
    T.fill(skin)
    T.outline(1.9)
    fan(P, (519, 233), 262, 120, 26, 5, comb)
    # the neck, that comes out of the water and bends forward
    N = Body(P, [(172, WATER + 40, 31), (170, 262, 30), (156, 208, 26), (160, 152, 24), (164, 112, 25), (138, 84, 24)])
    N.comb(1, 25, 15, comb, 0.2, 0.96, -0.5)
    N.fill(skin)
    N.scales(10, -0.42, 0.9, 0.05)
    N.bands(-0.45, -1.0, 7.5)
    N.shade(1, 0.45, 4.6)
    N.outline()
    # the head, its mouth open to the left
    shape(P, [(112, 118), (84, 124), (52, 120), (38, 126), (46, 137), (78, 146), (112, 142), (140, 122), (138, 108)], skin)          # the lower jaw
    P.fill([(128, 112), (52, 104), (48, 122), (84, 126), (120, 120)], wash(RED, 0.75))
    P.line(spl([(114, 116), (88, 113), (64, 120), (42, 108), (28, 116)]), 2.0, 0.2)                                       # the tongue
    P.line(spl([(42, 108), (32, 104)]), 1.6, 0.1)
    teeth(P, (54, 122), (102, 126), 6, 7.5, -1)
    shape(P, [(140, 116), (112, 110), (82, 101), (54, 104), (38, 98), (36, 84), (48, 77), (72, 77), (90, 62), (116, 53), (146, 58), (164, 80), (160, 106)], skin)
    teeth(P, (48, 103), (106, 108), 7, 8.0, 1)
    P.fill([(45, 87), (51, 84), (52, 89)], INK)
    P.line(spl([(42, 80), (52, 80), (55, 90)]), 1.5, 0.2)
    eye(P, 103, 77, 6.0)
    for k in range(5):
        P.line(spl([(76 + k * 6, 98 - k * 2), (79 + k * 6, 92 - k * 2), (78 + k * 6, 86 - k * 2)]), THIN, 0.2)
    tone(P, [(166, 84), (161, 108), (140, 117), (112, 111)], (-17, -11))
    tone(P, [(50, 140), (80, 147), (112, 141), (134, 126)], (5, -12), 4.0)
    tone(P, [(92, 62), (116, 54), (146, 58)], (3, 9), 5.0)
    fan(P, (146, 84), 318, 100, 44, 6, comb)                                                                             # the ear
    P.line(spl([(84, 146), (80, 160), (86, 172)]), 1.8, 0.3, taper=0.6)                                                  # and a beard
    P.line(spl([(96, 146), (94, 164), (102, 178)]), 1.8, 0.3, taper=0.6)
    sink(P, 90, 552, WATER)
    water(P, 116, 540, WATER, 4)
    for x, r in ((172, 34), (208, 24), (322, 22), (420, 16)):
        ripple(P, x, WATER + 3, r)


def whale(P):
    skin, red = wash(GREEN, 0.36), wash(RED, 0.5)
    B = Body(P, [(168, 246, 70), (214, 232, 92), (278, 236, 90), (340, 262, 68), (394, 284, 45), (438, 280, 30), (468, 246, 20), (478, 206, 13), (480, 186, 11)])
    fan(P, (481, 190), 206, 62, 68, 6, red, curl=0.25)                                                                   # the tail
    fan(P, (481, 190), 320, 62, 62, 6, red, curl=-0.25)
    B.comb(-1, 23, 17, red, 0.24, 0.8, 0.7)
    B.fill(skin)
    B.scales(17, -0.88, 0.45, 0.2, 0.96)
    B.shade(1, 0.62, 4.6, a=0.15)
    B.outline(a=0.1)
    # the lower jaw, then the red of the mouth, then the head over it
    shape(P, [(176, 262), (132, 272), (92, 266), (64, 252), (56, 262), (68, 288), (104, 308), (160, 318), (206, 306)], skin)
    P.fill([(176, 262), (152, 226), (100, 212), (64, 222), (72, 254), (110, 270), (150, 272)], wash(RED, 0.7))
    P.fill([tuple(v) for v in spl([(168, 262), (130, 246), (92, 246), (78, 254), (110, 268), (150, 270)], True)], wash(RED, 0.4))
    P.line(spl([(166, 260), (130, 246), (92, 245), (78, 254)]), 1.6, 0.3)
    teeth(P, (68, 256), (150, 273), 8, 13, -1)
    shape(P, [(182, 262), (166, 236), (134, 219), (98, 213), (66, 220), (48, 226), (36, 214), (38, 194), (54, 186), (76, 190), (96, 172), (116, 146), (150, 134), (192, 136), (222, 156), (228, 220), (212, 270)], skin)
    teeth(P, (62, 220), (150, 226), 8, 13, 1)
    P.line(spl([(46, 198), (56, 194), (60, 204), (52, 208)]), 1.7, 0.2)
    P.fill([(50, 200), (56, 199), (54, 205)], INK)
    eye(P, 126, 176, 8.0)
    for k in range(4):                                                                                                   # the folds of the nose
        P.line(spl([(74 + k * 9, 211 - k), (80 + k * 9, 203 - k * 3), (78 + k * 9, 194 - k * 5)]), THIN, 0.2)
    for k in range(9):
        P.line(spl([(146 + k * 5, 228 + k * 4), (158 + k * 5, 220 + k * 4), (166 + k * 5, 206 + k * 4)]), THIN, 0.2, taper=0.6)
    # the collar of fins behind the head
    feet = spl([(196, 128), (224, 158), (230, 208), (214, 262)], n=3)
    web(P, feet, [f + np.array([22 + 11 * math.sin(i * 0.9 + 0.4), -10 + 3.4 * i]) for i, f in enumerate(feet)], red)
    tone(P, [(228, 226), (214, 268), (182, 262)], (-34, -14), 4.2)
    tone(P, [(68, 288), (104, 309), (160, 319), (204, 307)], (5, -24), 4.2)
    tone(P, [(118, 145), (152, 134), (192, 136)], (4, 15), 5.0)
    for x, s in ((158, -1), (174, 1)):                                                                                   # its two spouts
        spray(P, (x, 134), (x + s * 13, 66), (x + s * 58, 68))
    P.closed([(151, 136), (155, 123), (164, 122), (168, 134)], 2.0, skin)
    P.closed([(167, 136), (170, 122), (179, 123), (183, 136)], 2.0, skin)
    fan(P, (268, 288), 128, 70, 64, 6, red)                                                                              # its hand
    sink(P, 40, 540, WATER + 8)
    water(P, 74, 470, WATER + 8, 4)
    ripple(P, 262, WATER + 13, 34)


def seahorse(P):
    skin, red, mane = wash(GREEN, 0.40), wash(RED, 0.55), wash(GOLD, 0.5)
    B = Body(P, [(240, 236, 50), (286, 278, 52), (346, 296, 42), (404, 290, 32), (446, 256, 26), (452, 206, 21), (430, 164, 16), (440, 122, 12), (466, 98, 9)])
    fan(P, (464, 100), 256, 80, 58, 6, red, curl=0.2)
    fan(P, (464, 100), 352, 80, 54, 6, red, curl=-0.2)
    B.comb(-1, 22, 15, red, 0.18, 0.86, 0.6)
    B.fill(skin)
    B.scales(13, -0.88, 0.4, 0.2, 0.98)
    B.bands(0.45, 1.0, 8.5, a=0.42, b=0.97)
    B.shade(1, 0.5, 4.6, a=0.2)
    B.outline(a=0.16)

    def leg(pts, web_at, to):
        L = Body(P, pts)
        L.fill(PAPER)
        L.shade(1, 0.7, 4.2)
        L.outline(2.0)
        fan(P, web_at, to, 96, 38, 5, red)

    leg([(232, 252, 24), (190, 240, 17), (152, 252, 11), (134, 276, 8)], (134, 272), 128)                                # the far leg
    # neck and breast of a horse
    neck = [(196, 62), (226, 66), (260, 98), (282, 148), (294, 206), (296, 240), (262, 262), (222, 280), (192, 238), (188, 196), (198, 164), (206, 142), (196, 120)]
    P.fill([tuple(v) for v in spl(neck, True)], PAPER)
    P.line(spl([(206, 142), (198, 164), (188, 196), (192, 238), (214, 276)]), THICK, 0.4)
    for k in range(17):                                                                                                  # its shade
        y = 150 + k * 7.4
        x = np.interp(y, [142, 164, 196, 238, 276], [207, 199, 189, 193, 215])
        P.line(spl([(x + 1, y), (x + 12, y + 5), (x + 20 + 10 * P.rng.random(), y + 4)]), THIN * 1.2, 0.2, taper=0.7)
    for k in range(9):                                                                                                   # where hide becomes scale
        x, y = 218 + k * 9.5, 280 - k * 4.4 + 5 * math.sin(k * 1.7)
        P.line(spl([(x - 6, y - 3), (x, y + 6), (x + 6, y - 5)]), 1.6, 0.2)
    P.line(spl([(214, 276), (228, 298), (250, 316)]), THICK, 0.3)
    leg([(226, 226, 25), (182, 204, 17), (142, 204, 12), (112, 226, 8)], (112, 222), 122)                                # the near leg
    # the mane: locks that blow back
    for x, y, a, k in ((206, 60, -38, 56), (224, 66, -30, 66), (240, 80, -22, 72), (254, 98, -12, 74), (266, 122, -2, 74), (275, 146, 8, 70), (282, 172, 18, 62), (286, 198, 28, 52)):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))

        def o(u, v):
            return (x + (u * c - v * s) * k, y + (u * s + v * c) * k)
        shape(P, [o(-0.12, -0.12), o(0.3, -0.24), o(0.66, -0.1), o(1.0, -0.24), o(0.84, 0.08), o(0.42, 0.16), o(-0.1, 0.2)], mane, 1.9)
        P.line(spl([o(0.0, 0.03), o(0.38, -0.06), o(0.74, 0.02), o(0.92, -0.1)]), THIN, 0.3)
        P.line(spl([o(0.05, 0.12), o(0.4, 0.06), o(0.66, 0.06)]), THIN, 0.3)
    # the head
    shape(P, [(210, 58), (190, 64), (172, 84), (152, 112), (132, 138), (120, 152), (120, 166), (130, 173), (138, 168), (142, 178), (154, 178), (166, 164), (184, 154), (204, 146), (218, 122), (224, 90), (222, 68)], PAPER)
    shape(P, [(200, 64), (198, 42), (208, 26), (218, 44), (218, 64)], PAPER, 2.0, closed=False)
    P.line(spl([(207, 60), (206, 46), (209, 36)]), THIN, 0.2)
    eye(P, 180, 96, 5.0)
    P.line(spl([(124, 156), (130, 152), (133, 158)]), 1.8, 0.2)
    P.fill([(126, 158), (131, 155), (130, 161)], INK)
    P.line(spl([(137, 168), (148, 164), (158, 156)]), 1.8, 0.2)
    P.line(spl([(172, 124), (188, 132), (204, 130), (212, 112)]), 1.5, 0.3)
    tone(P, [(222, 76), (224, 92), (218, 122), (204, 145)], (-13, 3), 4.2)
    tone(P, [(120, 153), (152, 113), (172, 85)], (5, 4), 5.0)
    for k in range(9):
        P.line([(212 - k * 5.4, 140 + k * 1.6), (205 - k * 5.4, 128 + k * 2.0)], THIN, 0.2, taper=0.6)
    for x, y, a in ((196, 62, 160), (190, 68, 140)):                                                                     # the forelock
        P.line(spl([(208, 50), (x - 4, y - 2), (x - 14, y + 18)]), 1.8, 0.3, taper=0.5)
    sink(P, 60, 540, WATER + 6)
    water(P, 126, 476, WATER + 6, 4, 1.0)
    ripple(P, 300, WATER + 12, 46)


def curl(x, y, a, long, r0, turn, tight=1.0):
    """An arm: it goes off at the angle a (degrees), bends and rolls up at its end. turn: 1 or -1."""
    pts, d = [], math.radians(a)
    n = 26
    for i in range(n):
        u = i / (n - 1)
        pts.append((x, y, r0 * (1 - u) ** 0.8 + 2.0))
        step = long / n * (1.0 - 0.45 * u)
        x += math.cos(d) * step
        y += math.sin(d) * step
        d += turn * (0.02 + 0.52 * tight * max(u - 0.36, 0) ** 1.15)
    return pts


def polyp(P):
    skin, red = wash(RED, 0.40), wash(RED, 0.62)

    def arm(x, y, a, long, r, turn, tight=1.0):
        B = Body(P, curl(x, y, a, long, r, turn, tight))
        B.fill(skin)
        B.shade(-turn, 0.62, 4.6)
        s = 8.0
        while s < B.long - 8:                                     # its suckers, on the inside of the bend
            k = B.p[int(s / 1.5), 2]
            c = B.at(s, turn * 0.72)
            q = max(k * 0.27, 1.5)
            P.fill([(c[0] + q * math.cos(t), c[1] + q * math.sin(t)) for t in np.linspace(0, 6.28, 10)], PAPER)
            P.line([(c[0] + q * math.cos(t), c[1] + q * math.sin(t)) for t in np.linspace(0, 6.5, 10)], 1.2, 0.1)
            s += max(k * 0.62, 5.0)
        B.outline(2.1)

    arm(312, 250, -40, 370, 21, -1, 1.7)
    arm(246, 250, -140, 370, 21, 1, 1.7)
    arm(330, 268, -14, 375, 23, -1, 1.75)
    arm(228, 268, -166, 375, 23, 1, 1.75)
    arm(284, 262, 168, 350, 24, 1, 1.5)
    arm(278, 262, 12, 350, 24, -1, 1.5)
    # the bag of its body
    M = [(236, 246), (226, 206), (208, 160), (212, 104), (244, 62), (284, 48), (322, 62), (350, 104), (352, 160), (334, 206), (324, 246), (280, 262)]
    q = shape(P, M, skin)
    for k in range(26):                                                                                                  # its shade, round the right side
        t = k / 25
        x0, y0 = [np.interp(t, np.linspace(0, 1, 7), v) for v in ((306, 330, 346, 354, 350, 338, 326), (54, 72, 100, 134, 168, 204, 244))]
        w = 20 + 26 * math.sin(t * 3.1) * P.rng.uniform(0.7, 1.15)
        P.line(spl([(x0 - 1, y0), (x0 - w * 0.5, y0 + 7), (x0 - w, y0 + 6)]), THIN * 1.25, 0.2, taper=0.75)
    for _ in range(38):                                                                                                  # warts
        x, y = P.rng.uniform(224, 316), P.rng.uniform(64, 164)
        if ((x - 276) / 60) ** 2 + ((y - 118) / 62) ** 2 < 1:
            r = P.rng.uniform(1.6, 4.2)
            P.line([(x + r * math.cos(a), y + r * math.sin(a)) for a in np.linspace(0.4, 5.2, 9)], 1.2, 0.1)
    for x, s in ((250, -1), (312, 1)):                                                                                   # two eyes that look at the one who comes
        for r, c in ((19, red), (13, PAPER)):
            e = [(x + r * 1.1 * math.cos(a), 196 + r * math.sin(a)) for a in np.linspace(0, 6.3, 26)]
            P.fill(e, c)
            P.line(e, 1.9, 0.2)
        P.fill([(x + 8 * math.cos(a), 197 + 4 * math.sin(a)) for a in np.linspace(0, 6.3, 16)], INK)
        P.line(spl([(x - s * 24, 188), (x, 176), (x + s * 26, 168)]), 3.4, 0.3)
    tone(P, [(238, 246), (280, 261), (322, 246)], (0, -17), 4.2)
    sink(P, 20, 548, WATER)
    water(P, 78, 484, WATER, 4, 0.5)
    for x in (150, 226, 338, 412):
        ripple(P, x, WATER + 4, 24)


def lobster(P):
    shell, claw = wash(RED, 0.52), wash(RED, 0.60)
    th = math.radians(-14)

    def o(x, y):                                                  # it lies a little aslant; its own middle is 0, 0, its head to the left
        return (300 + x * math.cos(th) - y * math.sin(th), 214 + x * math.sin(th) + y * math.cos(th))

    def limb(pts, col=shell, w=2.0):
        B = Body(P, [o(x, y) + (r,) for x, y, r in pts])
        B.fill(col)
        B.shade(1, 0.6, 4.6)
        B.outline(w)

    for s in (-1, 1):                                             # its feelers, thrown back in a wide bow
        P.line(spl([o(-104, s * 10), o(-168, s * 40), o(-186, s * 20), o(-228, s * 6)]) if s > 0 else spl([o(-104, -10), o(-150, -64), o(-96, -122), o(4, -142), o(92, -132)]), 2.2, 0.8, 30, taper=0.6)
        P.line(spl([o(-106, s * 5), o(-150, s * 12), o(-190, s * 34)]), 1.7, 0.5, taper=0.6)
        for i in range(4):                                        # eight legs
            x = -46 + i * 25
            limb([(x, s * 26, 6), (x + 2 + i * 9, s * 62, 5.5), (x - 4 + i * 15, s * 80, 4.5), (x - 14 + i * 21, s * (118 - i * 4), 0.7)], w=1.7)
    for s, k in ((1, 0.94), (-1, 1.12)):                          # the two claws, one larger
        limb([(-70, s * 26, 10), (-104, s * 60, 11), (-134, s * 72, 10), (-150, s * 74, 12)])

        def c(x, y):
            return o(-150 - x * k, s * (74 + y * k))
        shape(P, [c(20, 8), c(52, 26), c(84, 22), c(104, 6), c(74, 6), c(48, 2), c(34, -4)], claw)       # the finger that moves
        for i in range(4):
            P.closed([c(50 + i * 10, 4), c(54 + i * 10, -4), c(58 + i * 10, 5)], 1.2, PAPER, much=0.1)
        shape(P, [c(-6, -10), c(16, -30), c(54, -36), c(90, -22), c(112, -4), c(84, -8), c(56, -8), c(38, 2), c(24, 14), c(0, 14)], claw)
        for i in range(12):
            P.line([c(8 + i * 7, -23 - 6 * math.sin(i / 3.6)), c(11 + i * 7, -14 - 4 * math.sin(i / 3.6))], THIN, 0.2, taper=0.5)
        for i in range(6):
            P.line([c(4 + i * 5, 8 - i), c(8 + i * 5, 1 - i * 1.4)], THIN, 0.2)
    # the tail: rings, then the fan
    for i, a in enumerate((-46, -23, 0, 23, 46)):
        d = math.radians(a)
        e = (math.cos(d), math.sin(d))
        r = 58 if i != 2 else 64
        x0, y0 = 146, a * 0.24
        q = [(x0, y0 - 5), (x0 + e[0] * r * 0.6 + e[1] * 13, y0 + e[1] * r * 0.6 - e[0] * 13), (x0 + e[0] * r, y0 + e[1] * r), (x0 + e[0] * r * 0.6 - e[1] * 13, y0 + e[1] * r * 0.6 + e[0] * 13), (x0, y0 + 5)]
        shape(P, [o(*v) for v in q], shell, 1.9)
        for v in (-0.28, 0.0, 0.28):
            P.line([o(x0 + e[0] * r * 0.45 - e[1] * 13 * v * 2, y0 + e[1] * r * 0.45 + e[0] * 13 * v * 2), o(x0 + e[0] * r * 0.92 - e[1] * 5 * v, y0 + e[1] * r * 0.92 + e[0] * 5 * v)], THIN, 0.2)
    for i in range(6, -1, -1):
        x, r = 26 + i * 18.5, 37 - i * 3.3
        shape(P, [o(x - 6, -r), o(x + 14, -r * 0.98), o(x + 21, -r - 5), o(x + 23, -r * 0.5), o(x + 25, 0), o(x + 23, r * 0.5), o(x + 21, r + 5), o(x + 14, r * 0.98), o(x - 6, r)], shell, 2.0)
        for k in range(11):
            v = -0.1 + k * 0.1
            P.line([o(x + 5, r * v), o(x + 5 + 14 * P.rng.uniform(0.7, 1.1), r * v)], THIN, 0.2, taper=0.4)
    # the shield of its back
    shape(P, [o(-126, 0), o(-104, -12), o(-86, -28), o(-46, -41), o(0, -43), o(36, -39), o(42, 0), o(36, 39), o(0, 43), o(-46, 41), o(-86, 28), o(-104, 12)], shell)
    P.line(spl([o(14, -40), o(-4, -22), o(-10, 0), o(-4, 22), o(14, 40)]), 2.0, 0.3)
    P.line(spl([o(-112, 0), o(-60, 2), o(-12, 0)]), 1.5, 0.3)
    for k in range(20):
        x = -84 + k * 6.0
        y = np.interp(x, [-86, -46, 0, 36], [27, 40, 42, 38])
        P.line(spl([o(x, y), o(x + 2, y - 11), o(x, y - 20 * P.rng.uniform(0.7, 1.2))]), THIN * 1.2, 0.2, taper=0.7)
    for _ in range(30):
        x, y = P.rng.uniform(-80, 24), P.rng.uniform(-32, 16)
        c = o(x, y)
        P.fill([(c[0] + 1.4 * math.cos(a), c[1] + 1.4 * math.sin(a)) for a in np.linspace(0, 6.3, 8)], INK)
    for s in (-1, 1):
        c = o(-98, s * 20)
        P.fill([(c[0] + 6 * math.cos(a), c[1] + 6 * math.sin(a)) for a in np.linspace(0, 6.3, 14)], INK)
        P.fill([(c[0] - 1 + 2 * math.cos(a), c[1] - 2 + 2 * math.sin(a)) for a in np.linspace(0, 6.3, 8)], PAPER)
    # the sea it lies in
    for x0, x1, y in ((60, 160, 372), (196, 330, 366), (352, 470, 338), (400, 520, 322), (90, 230, 386), (250, 400, 384), (440, 530, 92), (470, 540, 104)):
        P.line([(x, y + 3 * math.sin(x / 13.0)) for x in range(x0, x1, 4)], 1.6, 0.4)


def seahog(P):
    skin, red = wash(GOLD, 0.40), wash(RED, 0.55)
    B = Body(P, [(486, 178, 11), (462, 212, 17), (424, 246, 30), (368, 250, 56), (300, 236, 78), (232, 226, 80), (184, 222, 66)])
    fan(P, (485, 180), 252, 60, 72, 6, red, curl=0.3)
    fan(P, (485, 180), 8, 66, 62, 6, red, curl=-0.3)
    # bristles along its back
    for k in range(38):
        s = B.long * (0.26 + 0.70 * k / 37)
        a = B.at(s, 0.97)
        i = int(s / 1.5)
        q = a + B.n[min(i, len(B.n) - 1)] * P.rng.uniform(16, 27) - B.t[min(i, len(B.t) - 1)] * P.rng.uniform(8, 18)
        P.line(spl([a, (a + q) / 2 + np.array([2.0, 0]), q]), 2.0, 0.2, taper=0.7)
    B.fill(skin)
    B.scales(17, -0.35, 0.9, 0.05, 0.86)
    B.shade(-1, 0.62, 4.6, bow=-0.3)
    B.outline(b=0.93)
    for x, y, a in ((316, 292, 118), (222, 290, 128)):                                                                   # two paws with claws
        L = Body(P, [(x + 14, y - 38, 27), (x - 4, y - 14, 19), (x - 28, y - 4, 13)])
        L.fill(skin)
        L.shade(-1, 0.6, 4.4)
        L.outline(2.0)
        for i in range(4):
            P.closed([(x - 36 + i * 6, y - 14 + i * 5), (x - 58 + i * 7, y - 8 + i * 7), (x - 37 + i * 6, y - 5 + i * 5)], 1.6, PAPER, much=0.1)
    # the head of a boar
    shape(P, [(176, 268), (134, 272), (104, 266), (80, 252), (74, 260), (92, 282), (128, 296), (178, 296)], skin)
    P.fill([(180, 268), (150, 240), (82, 238), (80, 252), (108, 268), (150, 274)], wash(RED, 0.75))
    teeth(P, (96, 262), (148, 272), 6, 8, -1)
    shape(P, [(188, 272), (170, 254), (138, 244), (104, 242), (76, 246), (54, 242), (44, 226), (48, 206), (62, 198), (84, 204), (108, 190), (128, 164), (158, 144), (196, 140), (226, 160), (234, 206), (222, 252)], skin)
    shape(P, [(52, 244), (42, 228), (46, 206), (58, 198), (66, 210), (66, 232), (62, 244)], wash(RED, 0.25), 2.1)             # its snout
    for y in (214, 229):
        P.fill([(52 + 3 * math.cos(a), y + 4 * math.sin(a)) for a in np.linspace(0, 6.3, 10)], INK)
    teeth(P, (112, 243), (160, 252), 6, 8, 1)
    for x, y, k in ((96, 262, 1.0), (124, 270, 0.8)):                                                                    # tusks that stand up
        shape(P, [(x - 7 * k, y), (x - 13 * k, y - 26 * k), (x - 26 * k, y - 48 * k), (x - 2 * k, y - 30 * k), (x + 7 * k, y)], PAPER, 1.9)
    eye(P, 134, 188, 6.5)
    for k in range(4):
        P.line(spl([(80 + k * 9, 238 - k), (84 + k * 9, 224 - k * 3), (80 + k * 9, 212 - k * 5)]), THIN, 0.2)
    tone(P, [(233, 206), (222, 252), (190, 271)], (-30, -8), 4.2)
    tone(P, [(92, 282), (128, 297), (176, 297)], (5, -19), 4.0)
    tone(P, [(108, 190), (128, 164), (158, 144)], (9, 7), 5.0)
    for k in range(12):
        x, y = 164 + (k % 4) * 13, 206 + (k // 4) * 17 - (k % 4) * 3
        P.line(spl([(x, y), (x + 7, y + 6), (x + 15, y + 7)]), 1.4, 0.2, taper=0.5)
    shape(P, [(176, 160), (170, 126), (186, 96), (204, 122), (208, 158)], skin, 2.1, closed=False)                       # ears
    P.line(spl([(186, 154), (182, 130), (187, 112)]), 1.5, 0.2)
    P.line(spl([(194, 154), (194, 134), (189, 114)]), THIN, 0.2)
    shape(P, [(206, 164), (212, 130), (234, 108), (242, 138), (234, 170)], skin, 2.1, closed=False)
    P.line(spl([(218, 160), (222, 136), (232, 122)]), 1.5, 0.2)
    sink(P, 40, 548, WATER + 10)
    water(P, 128, 478, WATER + 10, 4, 0.3)
    ripple(P, 204, WATER + 14, 26)
    ripple(P, 298, WATER + 14, 26)


# ------------------------------------------------------------------ the friendly ones

def dolphins(P):
    skin, red = wash(BLUE, 0.40), wash(RED, 0.5)

    def one(x, y, k, flip=1):
        def o(u, v):
            return (x + u * k, y + v * k)
        B = Body(P, [o(u, v) + (r * k,) for u, v, r in ((-62, -6, 27), (-32, -34, 34), (8, -46, 33), (48, -34, 25), (78, -6, 17), (90, 30, 11), (82, 62, 7))])
        fan(P, o(83, 58), 60, 70, 50 * k, 5, red, curl=0.2)
        fan(P, o(83, 58), 150, 70, 44 * k, 5, red, curl=-0.2)
        B.comb(-1, 30 * k, 12 * k, red, 0.22, 0.62, 0.5)
        B.fill(skin)
        B.scales(10.5 * k, -0.8, 0.2, 0.3, 0.98, skip=0.2)
        B.bands(0.5, 1.0, 7.0 * k, a=0.24, b=0.9)
        B.shade(1, 0.42, 4.6, a=0.1)
        B.outline(a=0.05)
        # the head as the old masters drew it: a high brow, a beak that curls, a wide mouth
        shape(P, [o(-58, 24), o(-82, 32), o(-104, 30), (o(-116, 22)), o(-112, 36), o(-90, 46), o(-62, 44), o(-40, 26)], skin, 2.0)
        P.fill([o(-60, 24), o(-84, 16), o(-112, 20), o(-104, 30), o(-80, 32)], wash(RED, 0.7))
        shape(P, [o(-52, 28), o(-78, 18), o(-104, 18), o(-122, 24), o(-132, 14), o(-124, 4), o(-106, 0), o(-94, -14), o(-80, -32), o(-56, -36), o(-36, -22), o(-32, 8)], skin)
        teeth(P, o(-108, 19), o(-72, 20), 5, 5.5 * k, 1)
        e = o(-76, -8)
        eye(P, e[0], e[1], 5.2 * k)
        P.line(spl([o(-122, 8), o(-114, 8), o(-111, 14)]), 1.4, 0.1)
        for i in range(5):
            P.line(spl([o(-60 + i * 5, 20 - i), o(-52 + i * 5, 10 - i), o(-52 + i * 5, -2 - i)]), THIN, 0.2, taper=0.5)
        tone(P, [o(-34, -18), o(-32, 8), o(-50, 27)], (-20 * k, -3 * k), 4.0)
        tone(P, [o(-108, 38), o(-90, 46), o(-62, 44)], (3 * k, -10 * k), 4.0)
        fan(P, o(-20, 8), 112, 70, 44 * k, 5, red)

    one(336, 176, 1.12)
    one(212, 236, 1.28)
    sink(P, 60, 540, 330)
    water(P, 150, 470, 318, 5, 0.2)
    ripple(P, 322, 322, 30)
    ripple(P, 432, 322, 22)
    for x, y in ((300, 306), (312, 292), (344, 300), (450, 300), (462, 290), (420, 296), (330, 284)):                    # drops
        P.line([(x, y), (x + 1.5, y + 6)], 1.9, 0.1, taper=0.6)


def siren(P):
    skin, red, hair, gold = wash(GREEN, 0.40), wash(RED, 0.5), wash(GOLD, 0.6), GOLD
    c = 280.0
    for s in (-1, 1):                                             # the two tails: out, down into the sea's edge, and up into her hands
        B = Body(P, [(c + s * 8, 236, 30), (c + s * 46, 278, 33), (c + s * 98, 288, 27), (c + s * 138, 254, 21), (c + s * 146, 204, 16), (c + s * 128, 160, 12), (c + s * 126, 126, 9)])
        fan(P, (c + s * 126, 130), 270 - s * 38, 62, 56, 5, red, curl=0.15 * s)
        fan(P, (c + s * 126, 130), 270 + s * 38, 62, 60, 5, red, curl=-0.15 * s)
        B.comb(s, 17, 13, red, 0.3, 0.86, 0.5)
        B.fill(skin)
        B.scales(12, -0.88, 0.88, 0.05, 0.97, skip=0.06)
        B.shade(s, 0.42, 4.6, a=0.1)
        B.outline(a=0.06)
    # her hair falls behind the shoulders
    for s in (-1, 1):
        shape(P, [(c, 58), (c + s * 24, 62), (c + s * 33, 92), (c + s * 36, 126), (c + s * 47, 156), (c + s * 42, 190), (c + s * 52, 214), (c + s * 30, 212), (c + s * 18, 170), (c, 130)], hair, 2.0)
        for k in range(4):
            P.line(spl([(c + s * (20 + k * 3), 88 + k * 4), (c + s * (24 + k * 4), 128), (c + s * (30 + k * 5), 160), (c + s * (27 + k * 5), 190), (c + s * (33 + k * 5), 208)]), THIN, 0.3)
    for s in (-1, 1):                                             # arms, that hold the tails
        A = Body(P, [(c + s * 28, 142, 11), (c + s * 58, 172, 9), (c + s * 86, 178, 7.5), (c + s * 114, 160, 6)])
        A.fill(PAPER)
        A.shade(s, 0.55, 4.6)
        A.outline(1.9)
    # her body
    B = [(c - 11, 112), (c - 13, 124), (c - 34, 134), (c - 31, 160), (c - 23, 188), (c - 28, 216), (c - 33, 240), (c, 262), (c + 33, 240), (c + 28, 216), (c + 23, 188), (c + 31, 160), (c + 34, 134), (c + 13, 124), (c + 11, 112)]
    P.fill([tuple(v) for v in spl(B, True)], PAPER)
    P.line(spl(B[:7]), 2.0, 0.3)
    P.line(spl(B[8:]), 2.2, 0.3)
    for k in range(17):                                                                                                  # her shaded side
        y = 146 + k * 5.4
        x = np.interp(y, [134, 160, 188, 216, 240], [33, 30, 22, 27, 32])
        P.line(spl([(c + x, y), (c + x - 6, y + 2), (c + x - 13 * P.rng.uniform(0.7, 1.2), y + 1)]), THIN, 0.2, taper=0.6)
    P.line(spl([(c - 1, 204), (c + 1, 209)]), 1.8, 0.1)
    for s in (-1, 1):                                             # two locks over her breast
        shape(P, [(c + s * 11, 96), (c + s * 21, 118), (c + s * 27, 142), (c + s * 21, 166), (c + s * 25, 186), (c + s * 10, 178), (c + s * 7, 154), (c + s * 11, 132), (c + s * 12, 114)], hair, 1.8)
        for k in range(3):
            P.line(spl([(c + s * (14 + k * 2), 116), (c + s * (13 + k * 4.5), 142), (c + s * (11 + k * 4), 164), (c + s * (15 + k * 3), 180)]), THIN, 0.2)
    q = [(c + s * x, y) for s, x, y in ((-1, 33, 238), (-1, 18, 250), (-1, 6, 244), (1, 6, 252), (1, 20, 246), (1, 33, 238))]      # her girdle of scales
    P.line(spl(q), 2.2, 0.3)
    for k in range(7):
        x = c - 27 + k * 9
        P.line(spl([(x - 5, 250), (x, 259), (x + 5, 250)]), 1.5, 0.2)
    # face, hair and crown
    shape(P, [(c - 17, 76), (c - 16, 96), (c - 9, 110), (c, 115), (c + 9, 110), (c + 16, 96), (c + 17, 76), (c + 10, 62), (c - 10, 62)], PAPER, 2.0)
    for s in (-1, 1):
        shape(P, [(c, 58), (c + s * 14, 60), (c + s * 22, 74), (c + s * 20, 98), (c + s * 15, 90), (c + s * 14, 76), (c + s * 4, 68)], hair, 1.8)
        P.line(spl([(c + s * 4, 63), (c + s * 14, 69), (c + s * 18, 84)]), THIN, 0.2)
        P.line(spl([(c + s * 4, 84), (c + s * 7.5, 81.5), (c + s * 11.5, 84)]), 1.7, 0.1)
        P.fill([(c + s * 7.5 + 1.7 * math.cos(a), 85 + 1.7 * math.sin(a)) for a in np.linspace(0, 6.3, 8)], INK)
        P.line(spl([(c + s * 3.5, 79), (c + s * 8, 76), (c + s * 12, 78)]), 1.4, 0.1)
    P.line(spl([(c + 1, 84), (c + 3, 94), (c - 1, 96)]), 1.3, 0.1)
    P.line(spl([(c - 5, 103), (c, 104.5), (c + 5, 103)]), 1.9, 0.1)
    for k in range(5):
        P.line([(c + 15 - k, 94 + k * 4), (c + 8 - k, 95 + k * 4)], 1.0, 0.1)
    P.closed([(c - 18, 62), (c - 23, 40), (c - 11, 51), (c, 34), (c + 11, 51), (c + 23, 40), (c + 18, 62)], 2.0, gold)
    P.line([(c - 18, 56), (c + 18, 56)], 1.4, 0.2)
    for x, y in ((c - 23, 39), (c, 33), (c + 23, 39)):
        P.fill([(x + 2.8 * math.cos(a), y + 2.8 * math.sin(a)) for a in np.linspace(0, 6.3, 10)], INK)
    for s in (-1, 1):                                             # hands
        x = c + s * 116
        shape(P, [(x - s * 6, 152), (x + s * 6, 146), (x + s * 22, 150), (x + s * 24, 158), (x + s * 8, 166), (x - s * 4, 166)], PAPER, 1.8)
        for k in range(3):
            P.line([(x + s * 9, 151 + k * 4.6), (x + s * 22, 151.5 + k * 3.4)], 1.2, 0.1)
    sink(P, 90, 480, WATER)
    water(P, 126, 434, WATER - 2, 4, 0.7)
    ripple(P, c - 72, WATER + 2, 34)
    ripple(P, c + 72, WATER + 2, 34)


BEASTS = [serpent, whale, seahorse, polyp, lobster, seahog, dolphins, siren]


def beasts(out):
    w, h = CELL
    sheet = Image.new("RGBA", (w * 4, h * 2), INK + (0,))
    for i, draw in enumerate(BEASTS):
        P = Pic(w, h, np.random.default_rng(120 + i))
        draw(P)
        im = watery(P.small(), P.rng)
        box = im.getchannel("A").getbbox()
        print(draw.__name__, "ink from", box)
        assert box[0] > 1 and box[1] > 1 and box[2] < w - 1 and box[3] < h - 1, "it runs out of its room"
        sheet.paste(im, (w * (i % 4), h * (i // 4)))
    sheet.save(os.path.join(out, "beasts.png"), optimize=True)


# ------------------------------------------------------------------ the winds: two heads in the corners that blow over the chart

class Turned:
    """The same pen, with the paper turned under it (and looked at in a mirror)."""

    def __init__(self, P, at, deg, flip):
        self.P, self.at, self.flip, self.rng = P, at, flip, P.rng
        self.c, self.s = math.cos(math.radians(deg)), math.sin(math.radians(deg))

    def o(self, p):
        x, y = float(p[0]), float(p[1])
        x, y = x * self.c - y * self.s, x * self.s + y * self.c
        return (self.at[0] + x * self.flip, self.at[1] + y)

    def fill(self, pts, *a, **k):
        self.P.fill([self.o(p) for p in pts], *a, **k)

    def line(self, pts, *a, **k):
        self.P.line([self.o(p) for p in pts], *a, **k)

    def closed(self, pts, w=2.0, col=PAPER, **k):
        self.P.closed([self.o(p) for p in pts], w, col, **k)


def head(P, hair):
    """A head from the side, its cheeks full of wind; it blows to the right. The mouth is at (88, 26)."""
    # clouds behind it
    for x, y, r in ((-96, -44, 34), (-118, 4, 38), (-98, 52, 36), (-52, 84, 34), (0, 96, 30), (-60, -86, 32), (-10, -104, 28)):
        a = np.linspace(0, 6.3, 34)
        P.fill([(x + r * math.cos(t), y + r * 0.86 * math.sin(t)) for t in a], PAPER)
    for x, y, r, a0, a1 in ((-10, -104, 28, 3.3, 6.3), (-60, -86, 32, 2.8, 5.2), (-96, -44, 34, 2.3, 4.6), (-118, 4, 38, 1.9, 4.3), (-98, 52, 36, 1.2, 3.7), (-52, 84, 34, 0.7, 3.0), (0, 96, 30, 0.1, 2.6)):
        for q, w in ((1.0, 2.6), (0.86, 1.6), (0.73, 1.3), (0.6, 1.1)):
            t = np.linspace(a0 + (1 - q) * 1.2, a1 - (1 - q) * 1.6, 16)
            P.line([(x + r * q * math.cos(v), y + r * 0.86 * q * math.sin(v)) for v in t], w, 0.5)
    # neck and face
    face = [(-6, 84), (-44, 62), (-62, 10), (-50, -44), (-10, -76), (34, -74), (58, -52), (64, -30), (62, -14), (76, -2), (84, 6), (78, 13), (70, 14), (80, 18), (90, 21), (88, 26), (90, 31), (80, 36), (74, 44), (72, 58), (56, 72), (26, 84)]
    q = spl(face, True)
    P.fill([tuple(v) for v in q], PAPER)
    P.line(spl(face[4:] + face[:1]), 2.7, 0.4)
    # the full cheek, washed red, with lines that go round it
    P.fill([(36 + 29 * math.cos(a), 30 + 27 * math.sin(a)) for a in np.linspace(0, 6.3, 30)], wash(RED, 0.22))
    P.line([(36 + 32 * math.cos(a), 30 + 30 * math.sin(a)) for a in np.linspace(-0.5, 3.5, 26)], 2.0, 0.4)
    for k, r in enumerate((26, 21, 16)):
        P.line([(37 + r * math.cos(a), 31 + r * 0.94 * math.sin(a)) for a in np.linspace(0.3 + k * 0.12, 2.5 - k * 0.22, 14)], 1.4, 0.3)
    tone(P, [(72, 58), (56, 72), (26, 84), (-6, 84), (-34, 70)], (-9, -17), 5.0, 1.4)
    tone(P, [(-34, 70), (-50, 50), (-52, 34)], (20, -6), 5.0, 1.4)
    # eye, brow, nose, lips
    P.line(spl([(38, -26), (50, -31), (60, -26)]), 2.6, 0.2)
    P.line(spl([(40, -18), (50, -13), (59, -18)]), 1.7, 0.2)
    P.fill([(53 + 4.4 * math.cos(a), -21 + 4.8 * math.sin(a)) for a in np.linspace(0, 6.3, 12)], INK)
    P.line(spl([(32, -38), (46, -48), (60, -40)]), 3.0, 0.3)
    P.line(spl([(66, 12), (62, 5), (68, 0)]), 1.7, 0.2)
    P.line(spl([(88, 26), (80, 26), (74, 28)]), 2.2, 0.1)
    # an ear and the curls
    shape(P, [(-14, -10), (-26, -16), (-32, -2), (-24, 14), (-12, 16), (-8, 6)], PAPER, 2.0)
    P.line(spl([(-16, -4), (-24, -4), (-22, 8), (-14, 10)]), 1.4, 0.2)
    for x, y, r, a0 in ((-34, 70, 15, 0.9), (-44, 48, 19, 0.6), (-58, 20, 20, 0.2), (-60, -12, 21, 0.0), (-50, -42, 22, 5.6), (-28, -64, 22, 5.2), (2, -78, 22, 4.8), (32, -76, 19, 4.4), (52, -62, 14, 4.2), (-24, -36, 18, 5.0), (4, -52, 17, 4.6), (30, -54, 13, 4.2), (-36, -8, 14, 5.8)):
        P.fill([(x + r * math.cos(a), y + r * math.sin(a)) for a in np.linspace(0, 6.3, 24)], hair)
        for q in (0.0, 0.5):
            t = np.linspace(0, 8.4 if q == 0 else 6.0, 34)
            P.line([(x + (r - q * 7) * (1 - 0.105 * v) * math.cos(a0 + 2.6 - v - q), y + (r - q * 7) * (1 - 0.105 * v) * math.sin(a0 + 2.6 - v - q)) for v in t], 2.1 if q == 0 else 1.3, 0.3)
    # what it blows: a sheaf of lines that opens
    for i in range(9):
        u = i / 4.0 - 1.0
        d = u * 0.30
        k0, k1 = 12 + 7 * (i % 2), (150 if i % 2 == 0 else 118) - 16 * abs(u) + P.rng.uniform(-8, 8)
        P.line([(90 + t * math.cos(d), 26 + t * math.sin(d) + 2.6 * math.sin(t / 15.0 + i)) for t in np.linspace(k0, k1, 22)], 1.9 if i % 2 == 0 else 1.4, 0.4, taper=0.65)


def winds(out):
    n = 448
    sheet = Image.new("RGBA", (n * 2, n), INK + (0,))
    for i, (deg, flip, hair, at) in enumerate(((30, 1, wash(GOLD, 0.55), (176, 184)), (-26, -1, wash(RED, 0.42), (272, 256)))):
        P = Pic(n, n, np.random.default_rng(150 + i))
        head(Turned(P, at, deg, flip), hair)
        im = watery(P.small(), P.rng)
        box = im.getchannel("A").getbbox()
        print("wind", i, "ink from", box)
        assert box[0] > 1 and box[1] > 1 and box[2] < n - 1 and box[3] < n - 1, "it runs out of its room"
        sheet.paste(im, (n * i, 0))
    sheet.save(os.path.join(out, "winds.png"), optimize=True)
