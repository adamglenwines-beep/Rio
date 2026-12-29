"""The pen of the sea chart (CHART1): strokes that swell and taper, a hand that is never quite steady, and lines of equal height.
Used by draw_chart.py. Needs numpy and PIL only."""
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SS = 4                                          # drawn this many times larger, then made smaller: soft edges


class Sheet:
    """One layer of ink (0 = paper, 255 = ink). k: dots a metre; the drawing is given in metres from its upper left corner."""

    def __init__(self, w, h, k):
        self.w, self.h, self.k = w, h, k
        self.im = Image.new("L", (int(round(w * k)) * SS, int(round(h * k)) * SS), 0)
        self.d = ImageDraw.Draw(self.im)

    def stroke(self, pts, widths, ink=255):
        """A line through pts (metres) whose width (metres) changes along it."""
        if len(pts) < 2:
            return
        p = np.asarray(pts, float) * self.k * SS
        w = np.broadcast_to(np.asarray(widths, float), (len(p),)) * self.k * SS * 0.5
        t = np.gradient(p, axis=0)
        n = np.stack([-t[:, 1], t[:, 0]], 1) / np.maximum(np.hypot(t[:, 0], t[:, 1]), 1e-6)[:, None]
        poly = np.concatenate([p + n * w[:, None], (p - n * w[:, None])[::-1]])
        self.d.polygon([tuple(q) for q in poly], fill=int(ink))
        for q, r in ((p[0], w[0]), (p[-1], w[-1])):
            if r > 1.0:
                self.d.ellipse([q[0] - r, q[1] - r, q[0] + r, q[1] + r], fill=int(ink))

    def dot(self, x, y, r, ink=255):
        a = self.k * SS
        self.d.ellipse([(x - r) * a, (y - r) * a, (x + r) * a, (y + r) * a], fill=int(ink))

    def poly(self, pts, ink):
        a = self.k * SS
        self.d.polygon([(x * a, y * a) for x, y in pts], fill=int(ink))

    def small(self):
        return self.im.resize((self.im.width // SS, self.im.height // SS), Image.BOX)


def smooth_noise(rng, n, step):
    """n numbers, about -1 to 1, that wander: a new wish every `step` numbers."""
    m = max(int(n / step) + 3, 4)
    v = rng.normal(0, 0.6, m)
    x = np.linspace(0, m - 2, n)
    i = x.astype(int)
    f = x - i
    f = f * f * (3 - 2 * f)
    return v[i] * (1 - f) + v[i + 1] * f


def along(pts, step):
    """The same line with a point every `step`."""
    p = np.asarray(pts, float)
    d = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])
    n = max(int(d[-1] / step) + 1, 2)
    s = np.linspace(0, d[-1], n)
    return np.stack([np.interp(s, d, p[:, 0]), np.interp(s, d, p[:, 1])], 1), d[-1]


def shaky(pts, rng, much, wave, step=0.8):
    """The same line, by hand."""
    p, long = along(pts, step)
    n = len(p)
    off = np.stack([smooth_noise(rng, n, wave / step), smooth_noise(rng, n, wave / step)], 1) * much
    return p + off


def at(a, x, y):
    """A grid's value between its points."""
    h, w = a.shape
    x = np.clip(x, 0, w - 1.001)
    y = np.clip(y, 0, h - 1.001)
    i, j = np.asarray(x).astype(int), np.asarray(y).astype(int)
    fx, fy = x - i, y - j
    return (a[j, i] * (1 - fx) + a[j, i + 1] * fx) * (1 - fy) + (a[j + 1, i] * (1 - fx) + a[j + 1, i + 1] * fx) * fy


def blur(a, r):
    """A soft copy (three box passes would do; PIL's own is quicker)."""
    lo, hi = float(a.min()), float(a.max())
    im = Image.fromarray(((a - lo) / max(hi - lo, 1e-9) * 1.0).astype(np.float32), "F")
    k = int(math.ceil(r * 3))
    g = np.exp(-0.5 * (np.arange(-k, k + 1) / r) ** 2)
    g /= g.sum()
    b = np.asarray(im)
    b = np.pad(b, k, mode="edge")
    b = np.apply_along_axis(lambda v: np.convolve(v, g, "valid"), 0, b)
    b = np.apply_along_axis(lambda v: np.convolve(v, g, "valid"), 1, b)
    return b * (hi - lo) + lo


def level(a, v):
    """The lines where the grid is v: a list of point rows (in grid steps). Closed ones end where they begin."""
    up = a > v
    segs = {}
    h, w = a.shape

    def cross(k):                               # an edge's name -> where the line goes through it
        o, y, x = k
        if o == 0:                              # from (x, y) to (x + 1, y)
            t = (v - a[y, x]) / (a[y, x + 1] - a[y, x])
            return (x + t, y)
        t = (v - a[y, x]) / (a[y + 1, x] - a[y, x])
        return (x, y + t)

    c = up[:-1, :-1].astype(int) + up[:-1, 1:] * 2 + up[1:, 1:] * 4 + up[1:, :-1] * 8
    for y, x in zip(*np.nonzero((c > 0) & (c < 15))):
        k = c[y, x]
        T, R, B, L = (0, y, x), (1, y, x + 1), (0, y + 1, x), (1, y, x)
        pairs = {1: [(L, T)], 2: [(T, R)], 3: [(L, R)], 4: [(R, B)], 5: [(L, T), (R, B)], 6: [(T, B)], 7: [(L, B)],
                 8: [(B, L)], 9: [(B, T)], 10: [(T, R), (B, L)], 11: [(B, R)], 12: [(R, L)], 13: [(R, T)], 14: [(T, L)]}[int(k)]
        for p, q in pairs:
            segs.setdefault(p, []).append(q)
            segs.setdefault(q, []).append(p)
    out = []
    while segs:
        ends = [k for k in segs if len(segs[k]) == 1]
        k = ends[0] if ends else next(iter(segs))
        row = [k]
        while segs.get(k):
            n = segs[k].pop()
            if not segs[k]:
                del segs[k]
            segs[n].remove(k)
            if not segs[n]:
                del segs[n]
            row.append(n)
            k = n
        out.append(np.array([cross(q) for q in row]))
    return out
