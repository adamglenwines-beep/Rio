"""Borgo textured props: pieces whose look lives in the surface, not the outline.

The rest of the prop kit is flat colour per slot plus baked contact shading. That suits boats
and barrels and fails on food and cloth. The pieces here carry image textures (colour, normal,
roughness) that this script paints with numpy from a height field, then embeds in the .glb.

Pieces:
  display_focaccia_tex  table display, same footprint and fill levels as market/display_focaccia
  linen_bolts_tex       ground stockpile, same footprint and fill levels as goods/linen_bolts

Run:  python3 tools/kit/props/textured.py [--only NAME] [--render DIR]
Writes godot/kit/props/textured/*.glb and godot/data/kit_textured.json. New files only.
"""
import json
import math
import os
import random
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as C  # noqa: E402  (imports bpy first)
from common import M, Part, node, bake_ao  # noqa: E402
import bpy  # noqa: E402
import numpy as np  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

GROUP = "textured"
OUT_DIR = os.path.join(C.OUT_ROOT, GROUP)
MANIFEST = os.path.join(C.GODOT, "data", "kit_textured.json")
TEX_DIR = os.path.join(tempfile.gettempdir(), "kit_textured_tex")
TAU = math.tau


# ---------------------------------------------------------------- texture helpers

def srgb(*c):
    return np.array(c, dtype=np.float32)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def lerp(a, b, t):
    return a + (b - a) * t


def band_noise(h, w, phys_w, phys_h, beta, fmin, fmax, seed):
    """Tileable noise with a 1/f^beta spectrum between fmin and fmax cycles per metre,
    isotropic in metres even when the pixels are not square. Mean 0, std 1."""
    rs = np.random.RandomState(seed)
    fy = np.fft.fftfreq(h, d=phys_h / h)[:, None]
    fx = np.fft.fftfreq(w, d=phys_w / w)[None, :]
    f = np.sqrt(fx * fx + fy * fy)
    amp = np.where(f > 0, np.power(np.maximum(f, 1e-9), -beta), 0.0)
    amp *= (f >= fmin) & (f <= fmax)
    spec = amp * np.exp(1j * TAU * rs.rand(h, w))
    n = np.real(np.fft.ifft2(spec))
    return ((n - n.mean()) / (n.std() + 1e-12)).astype(np.float32)


def blur(a, phys_w, phys_h, sigma):
    """Gaussian blur, sigma in metres (wraps at the edges)."""
    h, w = a.shape
    fy = np.fft.fftfreq(h, d=phys_h / h)[:, None]
    fx = np.fft.fftfreq(w, d=phys_w / w)[None, :]
    g = np.exp(-2 * (math.pi * sigma) ** 2 * (fx * fx + fy * fy))
    return np.real(np.fft.ifft2(np.fft.fft2(a) * g)).astype(np.float32)


def normal_from_height(hm, px_w, px_h, strength=1.0):
    """hm in metres, row 0 at the bottom (v = 0). OpenGL convention (green up), as glTF wants."""
    dx = (np.roll(hm, -1, 1) - np.roll(hm, 1, 1)) / (2 * px_w)
    dy = (np.roll(hm, -1, 0) - np.roll(hm, 1, 0)) / (2 * px_h)
    n = np.stack([-dx * strength, -dy * strength, np.ones_like(hm)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return (n * 0.5 + 0.5).astype(np.float32)


def to_image(name, arr, colour=True):
    """arr: (h, w, 3) floats 0..1, row 0 at the bottom. Saved as PNG and loaded into Blender."""
    os.makedirs(TEX_DIR, exist_ok=True)
    h, w, _ = arr.shape
    img = bpy.data.images.new(name, w, h, alpha=False)
    rgba = np.ones((h, w, 4), dtype=np.float32)
    rgba[..., :3] = np.clip(arr, 0, 1)
    if not colour:
        img.colorspace_settings.name = "Non-Color"
    img.pixels.foreach_set(rgba.ravel())
    img.filepath_raw = os.path.join(TEX_DIR, name + ".png")
    img.file_format = "PNG"
    img.save()
    return img


def textured_material(name, albedo, normal=None, orm=None, rough=0.7, normal_strength=1.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = rough
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = albedo
    nt.links.new(t.outputs["Color"], bsdf.inputs["Base Color"])
    if normal is not None:
        tn = nt.nodes.new("ShaderNodeTexImage")
        tn.image = normal
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nm.inputs["Strength"].default_value = normal_strength
        nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    if orm is not None:
        to = nt.nodes.new("ShaderNodeTexImage")
        to.image = orm
        sep = nt.nodes.new("ShaderNodeSeparateColor")
        nt.links.new(to.outputs["Color"], sep.inputs["Color"])
        nt.links.new(sep.outputs["Green"], bsdf.inputs["Roughness"])
    return m


def swap_materials(ob, mats):
    """Part.finish gives every slot a flat preview material; put the textured ones in."""
    for i, m in enumerate(ob.data.materials):
        base = m.name.split(".")[0]
        if base in mats:
            ob.data.materials[i] = mats[base]


def tint_colours(ob, tints):
    """Multiply a per-slot colour into the baked AO colour (COLOR_0), so one tiling cloth
    texture can serve several cloth colours."""
    me = ob.data
    attr = me.color_attributes["AO"]
    n = len(me.loops)
    col = np.empty(n * 4, dtype=np.float32)
    attr.data.foreach_get("color", col)
    col = col.reshape(n, 4)
    names = [m.name.split(".")[0] for m in me.materials]
    for poly in me.polygons:
        t = tints.get(names[poly.material_index])
        if t is None:
            continue
        for li in poly.loop_indices:
            col[li, 0] *= t[0]; col[li, 1] *= t[1]; col[li, 2] *= t[2]
    attr.data.foreach_set("color", col.ravel())


# ================================================================ focaccia

FW, FD, FT = 0.40, 0.27, 0.031       # one slab: width, depth, thickness (m)
ATLAS = 1024
TILE_ROWS = 448                      # each top tile is 1024 x 448 px
STRIP_ROWS = 128                     # bottom strip: baked underside (left), cut crumb (right)
MU, MV = 40 / 1024, 28 / 448         # margin of a tile that wraps down the crust edge


class FocacciaTile:
    """Paints one slab top (with its wrapped-over crust edge) and keeps the height field."""

    def __init__(self, seed, rosemary):
        rs = np.random.RandomState(seed)
        w, h = ATLAS, TILE_ROWS
        mxp, myp = int(MU * w), int(MV * h)
        iw, ih = w - 2 * mxp, h - 2 * myp
        self.px_w, self.px_h = FW / iw, FD / ih            # metres per pixel
        pw, ph = w * self.px_w, h * self.px_h              # physical size of the whole tile
        X = ((np.arange(w) - mxp + 0.5) * self.px_w)[None, :].repeat(h, 0).astype(np.float32)
        Y = ((np.arange(h) - myp + 0.5) * self.px_h)[:, None].repeat(w, 1).astype(np.float32)
        inside = (X >= 0) & (X <= FW) & (Y >= 0) & (Y <= FD)
        edge_d = np.minimum(np.minimum(X, FW - X), np.minimum(Y, FD - Y))   # metres to the rim

        # --- finger dimples on a jittered staggered grid
        Dm = np.zeros((h, w), np.float32)
        sp = 0.052
        j = 0
        y = 0.028
        while y < FD - 0.02:
            x = 0.030 + (sp / 2 if j % 2 else 0)
            while x < FW - 0.022:
                cx, cy = x + rs.uniform(-0.013, 0.013), y + rs.uniform(-0.012, 0.012)
                r = rs.uniform(0.0105, 0.0165)
                el, an = rs.uniform(1.0, 1.7), rs.uniform(0, math.pi)
                dx, dy = X - cx, Y - cy
                u = dx * math.cos(an) + dy * math.sin(an)
                v = -dx * math.sin(an) + dy * math.cos(an)
                Dm = np.maximum(Dm, np.exp(-((u / (r * el)) ** 2 + (v / r) ** 2)) * rs.uniform(0.6, 1.0))
                x += sp
            y += sp * 0.87
            j += 1

        low = band_noise(h, w, pw, ph, 2.4, 5, 30, seed + 1)
        big = band_noise(h, w, pw, ph, 2.0, 3, 12, seed + 5)
        mid = band_noise(h, w, pw, ph, 1.6, 25, 110, seed + 2)
        fine = band_noise(h, w, pw, ph, 1.0, 150, 900, seed + 3)
        grain = band_noise(h, w, pw, ph, 0.4, 400, 1200, seed + 4)
        bubbles = np.clip(mid - 0.25, 0, None) * (1 - Dm) ** 2
        blister = smooth(1.3, 2.3, bubbles + 0.25 * low)

        H = (3.0 * low + 2.6 * bubbles - 9.5 * Dm + 0.25 * fine) * 0.001        # metres
        H *= inside

        # --- colour
        pale = srgb(0.92, 0.77, 0.44)
        oil = srgb(0.88, 0.69, 0.27)
        gold = srgb(0.87, 0.66, 0.30)
        brown = srgb(0.58, 0.33, 0.12)
        dark = srgb(0.40, 0.21, 0.08)
        rim = smooth(0.030, 0.0, edge_d)
        b = smooth(-0.8, 1.7, 0.75 * low + 0.9 * bubbles + 0.45 * mid + 0.7 * big + 1.5 * rim - 1.3 * Dm)
        col = lerp(gold, brown, b[..., None])
        col = lerp(col, dark, (blister * 0.85)[..., None])
        col = lerp(col, pale, (smooth(0.38, 0.92, Dm) * 0.85)[..., None])
        pool = smooth(0.70, 0.98, Dm) * smooth(-0.5, 0.8, mid)
        col = lerp(col, oil, (pool * 0.75)[..., None])
        col *= (1 + 0.03 * fine + 0.015 * grain)[..., None]
        cav = np.clip((blur(H, pw, ph, 0.004) - H) / 0.002, -1, 1)      # crevices a little darker
        col *= (1 - 0.16 * np.clip(cav, 0, 1) + 0.05 * np.clip(-cav, 0, 1))[..., None]
        rough = 0.40 + 0.16 * b - 0.24 * smooth(0.3, 0.9, Dm) + 0.05 * fine

        # --- the crust edge that wraps down the side (the tile margin)
        side_t = np.clip(-edge_d / (max(mxp * self.px_w, myp * self.px_h)), 0, 1)   # 0 at rim, 1 at base
        side = lerp(srgb(0.70, 0.45, 0.17), srgb(0.47, 0.27, 0.10), smooth(0.2, 1.0, side_t)[..., None])
        side = side * (1 + 0.10 * mid + 0.05 * fine)[..., None]
        outside = ~inside
        col[outside] = side[outside]
        rough[outside] = 0.68

        # --- coarse salt
        sx = rs.uniform(0.012, FW - 0.012, 260)
        sy = rs.uniform(0.012, FD - 0.012, 260)
        for cx, cy in zip(sx, sy):
            r = rs.uniform(0.0007, 0.0014)
            ix, iy = int(cx / self.px_w) + mxp, int(cy / self.px_h) + myp
            k = 7
            ys, xs = slice(max(0, iy - k), iy + k + 1), slice(max(0, ix - k), ix + k + 1)
            an = rs.uniform(0, math.pi)
            dx, dy = X[ys, xs] - cx, Y[ys, xs] - cy
            u = np.abs(dx * math.cos(an) + dy * math.sin(an))
            v = np.abs(-dx * math.sin(an) + dy * math.cos(an))
            a = np.clip(1.6 - np.maximum(u, v) / r * 1.2, 0, 1)             # small square crystals
            tone = rs.uniform(0.88, 1.0)
            col[ys, xs] = lerp(col[ys, xs], srgb(0.98, 0.96, 0.90) * tone, (a * 0.92)[..., None])
            H[ys, xs] += a * 0.0006
            rough[ys, xs] = lerp(rough[ys, xs], 0.32, a)

        # --- rosemary sprigs
        if rosemary:
            for _ in range(13):
                px_, py_ = rs.uniform(0.03, FW - 0.03), rs.uniform(0.03, FD - 0.03)
                base = rs.uniform(0, TAU)
                for _n in range(rs.randint(4, 8)):
                    an = base + rs.uniform(-1.1, 1.1)
                    L = rs.uniform(0.012, 0.019)
                    ox, oy = px_ + rs.uniform(-0.004, 0.004), py_ + rs.uniform(-0.004, 0.004)
                    ex, ey = ox + L * math.cos(an), oy + L * math.sin(an)
                    k = int(0.016 / min(self.px_w, self.px_h))
                    ix, iy = int(ox / self.px_w) + mxp, int(oy / self.px_h) + myp
                    ys, xs = slice(max(0, iy - k), iy + k + 1), slice(max(0, ix - k), ix + k + 1)
                    dx, dy = X[ys, xs] - ox, Y[ys, xs] - oy
                    t = np.clip((dx * (ex - ox) + dy * (ey - oy)) / (L * L), 0, 1)
                    d = np.hypot(dx - t * (ex - ox), dy - t * (ey - oy))
                    wd = 0.0012 * (1 - 0.6 * np.abs(t - 0.45))
                    a = np.clip(1.5 - d / wd, 0, 1)
                    g = lerp(srgb(0.16, 0.24, 0.10), srgb(0.33, 0.30, 0.13), rs.uniform(0, 1))
                    g = g * (1 + 0.5 * np.clip(1 - d / (wd * 0.4), 0, 1))[..., None]
                    col[ys, xs] = lerp(col[ys, xs], g, a[..., None])
                    H[ys, xs] += a * 0.0007
                    rough[ys, xs] = lerp(rough[ys, xs], 0.6, a)

        self.H = H
        self.Hs = blur(H, pw, ph, 0.005)            # what the mesh follows
        self.col = np.clip(col, 0, 1)
        self.rough = np.clip(rough, 0.12, 1)
        self.normal = normal_from_height(H - 0.6 * self.Hs, self.px_w, self.px_h, 1.15)
        self.mxp, self.myp, self.iw, self.ih = mxp, myp, iw, ih

    def height(self, x, y):
        """Smoothed surface offset (m) at slab position x, y."""
        ix = min(self.iw - 1, max(0, int(x / self.px_w))) + self.mxp
        iy = min(self.ih - 1, max(0, int(y / self.px_h))) + self.myp
        return float(self.Hs[iy, ix])


def focaccia_textures():
    tiles = [FocacciaTile(11, False), FocacciaTile(29, True)]
    alb = np.zeros((ATLAS, ATLAS, 3), np.float32)
    nrm = np.zeros((ATLAS, ATLAS, 3), np.float32)
    nrm[...] = (0.5, 0.5, 1.0)
    orm = np.zeros((ATLAS, ATLAS, 3), np.float32)
    orm[..., 0] = 1.0
    orm[..., 1] = 0.8
    for i, t in enumerate(tiles):
        r0 = ATLAS - (i + 1) * TILE_ROWS
        alb[r0:r0 + TILE_ROWS] = t.col
        nrm[r0:r0 + TILE_ROWS] = t.normal
        orm[r0:r0 + TILE_ROWS, :, 1] = t.rough
        t.v0, t.v1 = r0 / ATLAS, (r0 + TILE_ROWS) / ATLAS

    # --- bottom strip, right half: the cut face (crumb). 0.40 m long, one slab thick.
    h, w = STRIP_ROWS, ATLAS // 2
    pw, ph = FW, FT
    a = band_noise(h, w, pw, ph, 1.2, 60, 500, 71)
    b = band_noise(h, w, pw, ph, 1.5, 25, 160, 72)
    c = band_noise(h, w, pw, ph, 0.6, 300, 1500, 73)
    holes = smooth(0.55, 1.25, 0.75 * a + 0.55 * b)
    crumb = lerp(srgb(0.95, 0.88, 0.66), srgb(0.62, 0.48, 0.26), (holes * 0.9)[..., None])
    crumb *= (1 + 0.04 * c)[..., None]
    vv = (np.arange(h) / (h - 1))[:, None]
    top = smooth(0.84, 0.97, vv)
    bot = smooth(0.14, 0.02, vv)
    crumb = lerp(crumb, srgb(0.78, 0.52, 0.20), (top * 0.95)[..., None].repeat(w, 1))
    crumb = lerp(crumb, srgb(0.52, 0.31, 0.12), (bot * 0.95)[..., None].repeat(w, 1))
    hh = (-holes * 0.0012 + 0.0002 * c).astype(np.float32)
    alb[:h, w:] = np.clip(crumb, 0, 1)
    nrm[:h, w:] = normal_from_height(hh, pw / w, ph / h, 1.0)
    orm[:h, w:, 1] = 0.88
    # --- left half: the baked underside
    u = band_noise(h, w, pw, ph, 1.4, 20, 300, 74)
    under = srgb(0.50, 0.31, 0.12) * (1 + 0.12 * u)[..., None]
    alb[:h, :w] = np.clip(under, 0, 1)
    orm[:h, :w, 1] = 0.8

    imgs = (to_image("focaccia_albedo", alb), to_image("focaccia_normal", nrm, False),
            to_image("focaccia_orm", orm, False))
    return tiles, imgs


def slab(p, m, tile, rect=None, step=0.016, rng=None, thick=1.0):
    """One piece of focaccia cut from a slab. rect = (x0, x1, y0, y1) in slab metres; sides on
    the slab's rim get the rounded crust, the other sides are straight cut faces.
    The piece is centred on its own middle, base at z = 0."""
    x0, x1, y0, y1 = rect or (0.0, FW, 0.0, FD)
    rng = rng or random.Random(0)
    eps = 1e-6
    cl, cr, cf, cb = x0 <= eps, x1 >= FW - eps, y0 <= eps, y1 >= FD - eps
    T = FT * thick
    nx = max(2, round((x1 - x0) / step))
    ny = max(2, round((y1 - y0) / step))

    def axis(a0, a1, n, c0, c1, size, margin):
        """(position, slab coordinate, wrap level, uv along this axis)"""
        out = []
        if c0:
            out += [(a0 + 0.0025, a0, 2, 0.004), (a0 - 0.0030, a0, 1, margin * 0.5)]
        for i in range(n + 1):
            a = a0 + (a1 - a0) * i / n
            out.append((a, a, 0, margin + a / size * (1 - 2 * margin)))
        if c1:
            out += [(a1 + 0.0030, a1, 1, 1 - margin * 0.5), (a1 - 0.0025, a1, 2, 0.996)]
        return out

    xs = axis(x0, x1, nx, cl, cr, FW, MU)
    ys = axis(y0, y1, ny, cf, cb, FD, MV)

    def pillow(d):
        return 0.52 + 0.48 * (1 - (1 - min(1.0, d / 0.026)) ** 2)

    def surf(x, y):
        e = 1.0
        if cl: e *= pillow(x - x0)
        if cr: e *= pillow(x1 - x)
        if cf: e *= pillow(y - y0)
        if cb: e *= pillow(y1 - y)
        return max(0.008, T * e + tile.height(x, y) * 0.9)

    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    verts, uvs = [], []
    for (py, sy, ly, v) in ys:
        for (px, sx, lx, u) in xs:
            lvl = max(lx, ly)
            z = surf(sx, sy) if lvl == 0 else (0.30 * T if lvl == 1 else 0.0)
            # a wrap ring only moves outwards along its own axis
            verts.append((px - cx, py - cy, z))
            uvs.append((u, tile.v0 + v * (tile.v1 - tile.v0)))
    W_ = len(xs)
    faces = [(j * W_ + i, j * W_ + i + 1, (j + 1) * W_ + i + 1, (j + 1) * W_ + i)
             for j in range(len(ys) - 1) for i in range(W_ - 1)]
    p.add("Focaccia", verts, faces, m, True, uvs)

    # cut faces, walked anticlockwise seen from above so "travel x up" points outwards
    def cut(points):
        length = math.dist(points[0], points[-1])
        s0 = rng.uniform(0, max(0.0, FW - length))
        vs, uv, fs = [], [], []
        for k, (x, y) in enumerate(points):
            s = s0 + math.dist(points[0], (x, y))
            u = 0.5 + 0.5 * min(0.999, s / FW)
            vs += [(x - cx, y - cy, 0.0), (x - cx, y - cy, surf(x, y))]
            uv += [(u, 0.002), (u, STRIP_ROWS / ATLAS - 0.002)]
            if k:
                fs.append((2 * k - 2, 2 * k, 2 * k + 1, 2 * k - 1))
        p.add("Focaccia", vs, fs, m, False, uv)

    lin = lambda a, b, n: [a + (b - a) * i / n for i in range(n + 1)]
    if not cf: cut([(x, y0) for x in lin(x0, x1, nx)])
    if not cr: cut([(x1, y) for y in lin(y0, y1, ny)])
    if not cb: cut([(x, y1) for x in lin(x1, x0, nx)])
    if not cl: cut([(x0, y) for y in lin(y1, y0, ny)])
    # underside
    p.add("Focaccia", [(x0 - cx, y0 - cy, 0), (x0 - cx, y1 - cy, 0), (x1 - cx, y1 - cy, 0), (x1 - cx, y0 - cy, 0)],
          [(0, 1, 2, 3)], m, False, [(0.05, 0.02), (0.05, 0.10), (0.42, 0.10), (0.42, 0.02)])


def tray(p, m, w=0.44, d=0.31, rim=0.020):
    """A blackened iron baking tin (teglia): thin base and a low flared rim."""
    t = 0.0025
    p.box("Iron", (-w / 2, -d / 2, 0), (w / 2, d / 2, t), m=m)
    for (lo, hi) in (((-w / 2 - t, -d / 2 - t, 0), (w / 2 + t, -d / 2, rim)), ((-w / 2 - t, d / 2, 0), (w / 2 + t, d / 2 + t, rim)),
                     ((-w / 2 - t, -d / 2, 0), (-w / 2, d / 2, rim)), ((w / 2, -d / 2, 0), (w / 2 + t, d / 2, rim))):
        p.box("Iron", lo, hi, m=m)


def board(p, rng, x0=-0.46, x1=0.46, y0=-0.33, y1=0.33, top=0.022, n=3):
    """Display board of three planks, as the other table displays."""
    w = (y1 - y0) / n
    for i in range(n):
        p.tone = rng.uniform(0.9, 1.08)
        p.box("Wood", (x0 + rng.uniform(0, 0.006), y0 + i * w + 0.0015, 0), (x1 - rng.uniform(0, 0.006), y0 + (i + 1) * w - 0.0015, top), bevel=0.003)
    p.tone = None


def display_focaccia_tex():
    tiles, imgs = focaccia_textures()
    mat = textured_material("Focaccia", imgs[0], imgs[1], imgs[2])
    A, B = tiles
    z = 0.022
    roots = []
    third, half = FW / 3, FD / 2
    cells = [(i * third, (i + 1) * third, j * half, (j + 1) * half) for j in range(2) for i in range(3)]
    for L in range(3):
        rng = random.Random(60 + L)
        root = node(f"Fill{L}")
        p = Part(f"Fill{L}_focaccia")
        board(p, random.Random(6))

        # front left: a slab still in its baking tin (Fill0: half of it sold)
        tm = M((-0.23, -0.155, z), (0, 0, 1.5))
        tray(p, tm)
        if L == 0:
            slab(p, tm @ M((-FW / 4, 0, 0.0025)), A, (0, FW / 2, 0, FD), rng=rng)
        else:
            slab(p, tm @ M((0, 0, 0.0025)), A, rng=rng)

        # back left: a slab cut into six, some sold, one piece lifted onto its neighbours
        keep = ([1, 4], [0, 1, 3, 4], [0, 1, 2, 3, 4])[L]
        for k in keep:
            x0, x1, y0, y1 = cells[k]
            px = -0.225 + ((x0 + x1) / 2 - FW / 2) * 1.035 + rng.uniform(-0.002, 0.002)
            py = 0.16 + ((y0 + y1) / 2 - FD / 2) * 1.04 + rng.uniform(-0.002, 0.002)
            slab(p, M((px, py, z), (0, 0, rng.uniform(-3, 3))), B, cells[k], rng=rng)
        if L == 2:
            slab(p, M((-0.19, 0.20, z + FT * 0.98), (7, -4, 24)), B, cells[5], rng=rng)

        # front right: whole slabs stacked
        if L >= 1:
            n = (0, 1, 2)[L]
            for i in range(n):
                top = i == n - 1
                slab(p, M((0.225 + rng.uniform(-0.008, 0.008), -0.16 + rng.uniform(-0.006, 0.006), z + FT * 0.9 * i),
                          (0, 0, rng.uniform(-5, 5))), B if (i % 2 == 0) == (n == 1) else A, rng=rng,
                     step=0.016 if top else 0.045)

        # back right: half a slab and loose squares
        if L == 2:
            slab(p, M((0.16, 0.16, z), (0, 0, -3)), A, (0, FW / 2, 0, FD), rng=rng)
            slab(p, M((0.345, 0.215, z), (0, 0, 8)), A, (FW / 2, FW * 5 / 6, half, FD), rng=rng)
            slab(p, M((0.335, 0.085, z), (0, 0, -11)), A, (FW * 5 / 6, FW, 0, half), rng=rng)
            slab(p, M((0.34, 0.20, z + FT * 0.98), (-5, 3, 38)), A, (FW * 5 / 6, FW, half, FD), rng=rng)
        elif L == 1:
            slab(p, M((0.20, 0.17, z), (0, 0, 6)), A, (FW / 2, FW * 5 / 6, 0, FD), rng=rng)
            slab(p, M((0.345, 0.14, z), (0, 0, -9)), A, (FW * 5 / 6, FW, 0, half), rng=rng)
        else:
            slab(p, M((0.22, 0.05, z), (0, 0, -14)), B, (FW * 2 / 3, FW, half, FD), rng=rng)

        ob = p.finish(parent=root, name=f"Fill{L}_mesh")
        bake_ao(ob, dist=0.07, rays=20, strength=0.9, floor=0.35)
        swap_materials(ob, {"Focaccia": mat})
        roots.append(root)
    return roots


# ================================================================ run

PIECES = [
    C.Piece("display_focaccia_tex", display_focaccia_tex,
            "Table display: focaccia genovese with painted textures. A slab in its baking tin, a slab cut "
            "into squares, stacked slabs. Fill0-2. Same footprint as market/display_focaccia."),
]

ABOUT = ("Borgo textured props. Made by tools/kit/props/textured.py in Blender. Same conventions as the other "
         "prop manifests (metres, pivot bottom-centre, pieces face +Z in Godot, 'AO' baked in COLOR_0, fill "
         "levels are child nodes), except that the slots listed under 'textured_slots' carry image textures "
         "(colour, normal, roughness) embedded in the .glb: the game must keep the material's textures and "
         "roughness, and must not repaint those slots with a flat colour.")


def build_all(only=None):
    C.COLOURS.setdefault("Focaccia", ((0.80, 0.58, 0.26), 0.5, {}))
    os.makedirs(OUT_DIR, exist_ok=True)
    data = {"about": ABOUT, "textured_slots": ["Focaccia", "Linen", "LinenStripe", "LinenEnd"], "groups": {GROUP: {}}}
    if os.path.exists(MANIFEST):
        data = json.load(open(MANIFEST))
        data["about"] = ABOUT
    for pc in PIECES:
        if only and pc.name not in only:
            continue
        C.clear_scene()
        roots = pc.build()
        path = os.path.join(OUT_DIR, pc.name + ".glb")
        export(roots, path)
        bpy.context.view_layer.update()
        ent = {
            "file": os.path.relpath(path, C.GODOT).replace(os.sep, "/"),
            "description": pc.desc,
            "slots": C.slots_of(roots),
            "size_m": C.describe(roots),
            "tris": C.tri_count(roots),
            "file_kb": round(os.path.getsize(path) / 1024),
            "variants": {r.name: {"size_m": C.describe([r]), "tris": C.tri_count([r])} for r in roots},
        }
        data["groups"][GROUP][pc.name] = ent
        print(f"wrote {GROUP}/{pc.name}.glb  tris={ent['tris']}  kb={ent['file_kb']}  size={ent['size_m']}")
    with open(MANIFEST, "w") as f:
        json.dump(data, f, indent=1)
        f.write("\n")


def export(roots, path):
    bpy.ops.object.select_all(action="DESELECT")
    for r in roots:
        for o in C._descendants(r):
            o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_apply=True, export_yup=True,
                              export_vertex_color="NAME", export_vertex_color_name="AO",
                              export_all_vertex_colors=False,
                              export_active_vertex_color_when_no_material=False,
                              export_image_format="JPEG", export_image_quality=90,
                              export_tangents=True)


if __name__ == "__main__":
    only = None
    if "--only" in sys.argv:
        only = sys.argv[sys.argv.index("--only") + 1].split(",")
    build_all(only)
