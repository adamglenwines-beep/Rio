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

# Mesh detail. The textures carry most of the look, so the meshes can be light. "near" is the
# normal piece; "far" is a separate low-detail file for distance (same nodes, small textures).
DETAIL = {
    "near": dict(slab_step=0.026, slab_hidden=0.2, bevel=0.003, roll_segs=12, roll_rings=3, ties=True, tie_segs=3,
                 cap_mid=True, drape_cols=8, drape_per=3, fold_nx=2, fold_ny=2, fold_arc=3, tex=1.0, maps=True),
    "far": dict(slab_step=0.2, slab_hidden=0.2, bevel=0.0, roll_segs=7, roll_rings=2, ties=False, tie_segs=3,
                cap_mid=False, drape_cols=3, drape_per=2, fold_nx=1, fold_ny=1, fold_arc=2, tex=0.25, maps=False),
}
Q = dict(DETAIL["near"])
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
    k = int(round(1 / Q["tex"]))
    if k > 1:                                     # box-filter down for the distance version
        h0, w0, _ = arr.shape
        arr = arr[:h0 - h0 % k, :w0 - w0 % k].reshape(h0 // k, k, w0 // k, k, 3).mean((1, 3))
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
    if not Q["maps"]:
        normal = orm = None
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

    imgs = (to_image("focaccia_albedo", alb), to_image("focaccia_normal", nrm, False) if Q["maps"] else None,
            to_image("focaccia_orm", orm, False) if Q["maps"] else None)
    return tiles, imgs


def slab(p, m, tile, rect=None, step=None, rng=None, thick=1.0):
    """One piece of focaccia cut from a slab. rect = (x0, x1, y0, y1) in slab metres; sides on
    the slab's rim get the rounded crust, the other sides are straight cut faces.
    The piece is centred on its own middle, base at z = 0."""
    x0, x1, y0, y1 = rect or (0.0, FW, 0.0, FD)
    rng = rng or random.Random(0)
    step = Q["slab_step"] if step is None else step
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
        p.box("Wood", (x0 + rng.uniform(0, 0.006), y0 + i * w + 0.0015, 0), (x1 - rng.uniform(0, 0.006), y0 + (i + 1) * w - 0.0015, top), bevel=Q["bevel"])
    p.tone = None


def display_focaccia_tex():
    tiles, imgs = focaccia_textures()
    mat = textured_material("Focaccia", imgs[0], imgs[1], imgs[2], rough=0.5)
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
                     step=None if top else Q["slab_hidden"])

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


# ================================================================ linen

WEAVE_TILE = 0.128                 # metres covered by one repeat of the weave texture
WEAVE_PX = 512
THREADS = 64                       # threads per repeat each way (2 mm pitch: coarse, so it reads)

# cloth colours, multiplied into COLOR_0 together with the baked shading (linear values)
LINEN_TINTS = {
    "natural": (0.60, 0.47, 0.29),     # unbleached flax
    "greige": (0.42, 0.36, 0.27),      # darker raw linen
    "bleached": (0.86, 0.83, 0.74),
    "indigo": (0.07, 0.13, 0.30),      # blue of Genoa
    # overnight 8: dyed cloth for the cloth and clothing stalls (madder, saffron, woad, walnut)
    "madder": (0.42, 0.07, 0.05),
    "saffron": (0.66, 0.42, 0.07),
    "woad": (0.10, 0.25, 0.20),
    "walnut": (0.25, 0.15, 0.08),
}


def linen_textures():
    n, T = WEAVE_PX, THREADS
    px = WEAVE_TILE / n
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    u, v = xx / n * T, yy / n * T
    iu, iv = np.floor(u).astype(int), np.floor(v).astype(int)
    fu, fv = u - iu, v - iv
    rs = np.random.RandomState(5)
    # every thread has its own thickness and tone; a few are slubs (thick, pale stretches)
    warp_w = 1 + 0.18 * rs.randn(T); weft_w = 1 + 0.18 * rs.randn(T)
    warp_t = 1 + 0.07 * rs.randn(T); weft_t = 1 + 0.07 * rs.randn(T)
    along_warp = band_noise(n, n, WEAVE_TILE, WEAVE_TILE, 1.2, 8, 60, 51)     # varies along a thread
    along_weft = band_noise(n, n, WEAVE_TILE, WEAVE_TILE, 1.2, 8, 60, 52)
    ww = np.clip(warp_w[iu % T] * (1 + 0.22 * along_warp[:, (iu[0] * n // T) % n][:, :] * 0 + 0.22 * blur(along_warp, WEAVE_TILE, WEAVE_TILE * 0.05, 0.004)), 0.5, 1.8)
    wf = np.clip(weft_w[iv % T] * (1 + 0.22 * blur(along_weft, WEAVE_TILE * 0.05, WEAVE_TILE, 0.004)), 0.5, 1.8)
    hw = np.sin(math.pi * fu) ** (1 / ww) * (0.55 + 0.45 * np.sin(math.pi * fv))
    hf = np.sin(math.pi * fv) ** (1 / wf) * (0.55 + 0.45 * np.sin(math.pi * fu))
    top = (iu + iv) % 2 == 0
    h = np.where(top, hw * ww, hf * wf)
    tone = np.where(top, warp_t[iu % T], weft_t[iv % T])
    # streaks: long uneven bands along both thread directions, the look of hand-spun linen
    sx = band_noise(n, n, WEAVE_TILE, WEAVE_TILE * 14, 1.0, 20, 200, 53)
    sy = band_noise(n, n, WEAVE_TILE * 14, WEAVE_TILE, 1.0, 20, 200, 54)
    streak = 1 + 0.055 * sx + 0.055 * sy
    val = (0.74 + 0.26 * np.clip(h, 0, 1.3) / 1.3) * tone * streak
    base = np.clip(val[..., None] * srgb(1.0, 0.985, 0.95), 0, 1)
    hm = (h * 0.00045 + 0.00012 * (sx + sy)).astype(np.float32)
    nrm = normal_from_height(hm, px, px, 1.0)

    # ticking: indigo stripes running along the cloth (they vary with u)
    period = WEAVE_TILE / 4
    d = np.abs(((xx * px) % period) - period / 2)
    mask = (d < 0.0035).astype(np.float32) + ((d > 0.0055) & (d < 0.0068)).astype(np.float32)
    mask = np.clip(mask * (0.86 + 0.14 * np.clip(h, 0, 1)), 0, 1)
    stripe = lerp(base, base * srgb(0.20, 0.30, 0.56), mask[..., None])

    # roll end (left 256 px) and the edges of folded cloth (right 256 px)
    e = 256
    yy, xx = np.mgrid[0:e, 0:e].astype(np.float32)
    cx, cy = (xx - e / 2 + 0.5) / (e / 2), (yy - e / 2 + 0.5) / (e / 2)
    r = np.hypot(cx, cy)
    th = np.arctan2(cy, cx)
    wob = band_noise(e, e, 1, 1, 1.5, 2, 12, 55)
    turns = 11
    ph = (r * (1 + 0.025 * wob)) * turns - th / TAU
    f = ph - np.floor(ph)
    gap = smooth(0.30, 0.05, f) * smooth(0.06, 0.12, r)
    fray = band_noise(e, e, 1, 1, 0.5, 40, 120, 56)
    endc = (0.93 - 0.50 * gap) * (1 + 0.035 * fray)
    endc = np.where(r < 0.06, 0.45, endc)
    end_img = np.zeros((e, 2 * e, 3), np.float32)
    end_img[:, :e] = np.clip(endc[..., None] * srgb(1.0, 0.985, 0.95), 0, 1)
    layers = 5
    fl = (yy / e * layers) % 1.0
    wob2 = band_noise(e, e, 1, 1, 1.6, 2, 14, 57)
    fl = ((yy / e + 0.012 * wob2) * layers) % 1.0
    lgap = smooth(0.20, 0.03, fl) + smooth(0.90, 1.0, fl) * 0.4
    edge = (0.92 - 0.48 * np.clip(lgap, 0, 1)) * (1 + 0.035 * fray)
    end_img[:, e:] = np.clip(edge[..., None] * srgb(1.0, 0.985, 0.95), 0, 1)

    imgs = {"weave": to_image("linen_weave", base), "normal": to_image("linen_normal", nrm, False) if Q["maps"] else None,
            "stripe": to_image("linen_stripe", stripe), "end": to_image("linen_end", end_img)}
    return {
        "Linen": textured_material("Linen", imgs["weave"], imgs["normal"], rough=0.93),
        "LinenStripe": textured_material("LinenStripe", imgs["stripe"], imgs["normal"], rough=0.93),
        "LinenEnd": textured_material("LinenEnd", imgs["end"], rough=0.95),
    }


def _slot(kind, tint):
    """Slot name carrying its tint, e.g. 'Linen@natural'. Folded back to the bare slot at the end."""
    name = f"{kind}@{tint}"
    C.COLOURS.setdefault(name, ((0.8, 0.75, 0.62), 0.93, {}))
    return name


def finish_cloth(ob, mats):
    """After bake_ao: multiply the tint into COLOR_0, then fold 'Slot@tint' back to 'Slot'
    (one material per texture, however many cloth colours there are)."""
    me = ob.data
    names = [m.name.split(".")[0] for m in me.materials]
    tint_colours(ob, {nm: LINEN_TINTS[nm.split("@")[1]] for nm in names if "@" in nm})
    bare = []
    for nm in names:
        b = nm.split("@")[0]
        if b not in bare:
            bare.append(b)
    remap = [bare.index(nm.split("@")[0]) for nm in names]
    idx = [remap[p.material_index] for p in me.polygons]
    keep = {b: (mats.get(b) or me.materials[names.index(b)]) for b in bare}
    me.materials.clear()
    for b in bare:
        me.materials.append(keep[b])
    me.polygons.foreach_set("material_index", idx)
    me.update()


def _section(r, flat, ledge_at, segs=None):
    """Cross-section of a rolled bolt in the YZ plane: a slightly squashed spiral whose radius
    steps where the cloth ends (the ledge), with a flattened underside. Returns (y, z, theta)."""
    segs = segs or Q["roll_segs"]
    pts = []
    step = 0.0045
    for k in range(segs + 1):
        th = ledge_at + TAU * k / segs
        rho = r - step / 2 + step * (1 - k / segs)      # thickest just after the ledge
        y, z = 1.07 * rho * math.cos(th), 0.90 * rho * math.sin(th)
        z = max(z, -flat * 0.90 * r)
        pts.append((y, z, th))
    return pts


def bolt(p, m, rng, tint, kind="Linen", L=0.62, r=0.072, flat=0.8, ledge_at=None, ties=True):
    """A bolt of linen rolled on itself, lying along X."""
    ledge_at = rng.uniform(0.9, 2.2) if ledge_at is None else ledge_at
    slot, end = _slot(kind, tint), _slot("LinenEnd", "bleached" if kind == "LinenStripe" else tint)
    sec = _section(r, flat, ledge_at)
    n = len(sec)
    rings = Q["roll_rings"]
    xs = [-L / 2 + L * i / (rings - 1) for i in range(rings)]
    swell = [1 + rng.uniform(-0.025, 0.025) for _ in xs]
    arc = [0.0]
    for k in range(1, n):
        arc.append(arc[-1] + math.dist(sec[k][:2], sec[k - 1][:2]))
    v0 = rng.uniform(0, 1)
    verts, uvs = [], []
    for i, x in enumerate(xs):
        for k, (y, z, th) in enumerate(sec):
            verts.append((x, y * swell[i], z * swell[i] if z > -flat * 0.9 * r + 1e-6 else z))
            uvs.append((x / WEAVE_TILE, v0 + arc[k] / WEAVE_TILE))
    faces = [(i * n + k, (i + 1) * n + k, (i + 1) * n + k + 1, i * n + k + 1) for i in range(rings - 1) for k in range(n - 1)]
    p.add(slot, verts, faces, m, True, uvs)
    # the ledge: the cut end of the cloth, a small step along the roll
    a, b = sec[0], sec[-1]
    lv = [(x, q[0] * swell[i], q[1] * swell[i]) for i, x in enumerate(xs) for q in (b, a)]
    lf = [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(rings - 1)]
    p.add(end, lv, lf, m, False, [(0.75, 0.5)] * len(lv))
    # the ends: the spiral of cloth layers, pushed in or out a little as real rolls are
    for e_, x in ((0, -L / 2), (1, L / 2)):
        sgn = -1 if e_ == 0 else 1
        tel = rng.uniform(-0.006, 0.010) * sgn
        i = 0 if e_ == 0 else rings - 1
        ring = [(x, q[0] * swell[i], q[1] * swell[i]) for q in sec[:-1]]
        zc = sum(q[2] for q in ring) / len(ring)
        mid = [(x + tel * 0.6, q[1] * 0.5, zc + (q[2] - zc) * 0.5) for q in ring]
        vs = ring + mid + [(x + tel, 0, zc)]
        k_ = len(ring)
        rm = max(1.07 * r, 1e-6)
        uv = [(0.25 + 0.238 * sgn * q[1] / rm, 0.5 + 0.476 * (q[2] - zc) / rm) for q in ring]
        uv += [(0.25 + 0.119 * sgn * q[1] / rm, 0.5 + 0.238 * (q[2] - zc) / rm) for q in ring]
        uv += [(0.25, 0.5)]
        if Q["cap_mid"]:
            fs = [(j, (j + 1) % k_, k_ + (j + 1) % k_, k_ + j) for j in range(k_)]
            fs += [(k_ + j, k_ + (j + 1) % k_, 2 * k_) for j in range(k_)]
        else:
            fs = [(j, (j + 1) % k_, 2 * k_) for j in range(k_)]
        if e_ == 1:
            fs = [tuple(reversed(f)) for f in fs]
        p.add(end, vs, fs, m, False, uv)
    if ties and Q["ties"]:
        for x in (-L * 0.3, L * 0.3):
            path = [(x + 0.002 * math.sin(k), q[0] * 1.012, q[1] * 1.012 + 0.0005) for k, q in enumerate(sec[:-1:1])]
            p.sweep("Rope", path, radius=0.0038, segs=Q["tie_segs"], m=m, closed=True, caps=False)


def _catmull(pts, per=6):
    out = []
    P = [pts[0]] + list(pts) + [pts[-1]]
    for i in range(1, len(P) - 2):
        p0, p1, p2, p3 = (Vector(q) for q in P[i - 1:i + 3])
        for k in range(per):
            t = k / per
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    out.append(Vector(pts[-1]))
    return out


def drape(p, m, rng, path_yz, tint, kind="Linen", width=0.52, cols=None, wave=0.022, thick=0.003):
    """A length of cloth following path_yz (points in the YZ plane), hanging in soft folds that
    grow with distance from where it leaves the roll. Two faces, 3 mm apart."""
    slot = _slot(kind, tint)
    cols = cols or Q["drape_cols"]
    path = _catmull([(0, y, z) for (y, z) in path_yz], per=Q["drape_per"])
    s = [0.0]
    for i in range(1, len(path)):
        s.append(s[-1] + (path[i] - path[i - 1]).length)
    total = s[-1]
    ph1, ph2 = rng.uniform(0, TAU), rng.uniform(0, TAU)
    rows = []
    for i, q in enumerate(path):
        a, b = path[max(0, i - 1)], path[min(len(path) - 1, i + 1)]
        t = (b - a).normalized()
        nrm = Vector((0, -t.z, t.y))
        if nrm.z - 0.3 * nrm.y < 0:          # always the side facing up and away from the pile
            nrm = -nrm
        amp = wave * smooth(0.04, 0.45, s[i] / total) * (1 - 0.45 * smooth(0.86, 1.0, s[i] / total))
        drift = 0.03 * math.sin(ph1 + 2.2 * s[i] / total) * smooth(0.1, 0.9, s[i] / total)
        narrow = 1 - 0.13 * smooth(0.2, 1.0, s[i] / total)          # folds take up some width
        row = []
        for c in range(cols + 1):
            fx = c / cols - 0.5
            w = amp * (math.sin(fx * 10 + ph1 + s[i] * 3) * 0.65 + math.sin(fx * 19 + ph2 - s[i] * 5) * 0.35)
            pt = q + nrm * (w + 1.0 * amp + 0.004) + Vector((fx * width * narrow + drift, 0, 0))   # folds only lift off the pile
            pt.z = max(pt.z, 0.004 + (thick if nrm.z > 0 else 0.0))
            row.append((pt, nrm))
        rows.append(row)
    nr, nc = len(rows), cols + 1
    v0 = rng.uniform(0, 1)
    for side in (0, 1):
        verts = [tuple(pt - nrm * (thick if side else 0.0)) for row in rows for (pt, nrm) in row]
        uvs = [((c / cols - 0.5) * width / WEAVE_TILE, v0 + s[i] / WEAVE_TILE) for i in range(nr) for c in range(nc)]
        faces = [(i * nc + c, i * nc + c + 1, (i + 1) * nc + c + 1, (i + 1) * nc + c) for i in range(nr - 1) for c in range(nc - 1)]
        vs_test = Vector(verts[nc]) - Vector(verts[0])
        up = vs_test.cross(Vector(verts[1]) - Vector(verts[0]))       # normal of (0, 1, nc+1, nc) is -up
        want_flip = (up.dot(rows[0][0][1]) > 0) != bool(side)
        if want_flip:
            faces = [tuple(reversed(f)) for f in faces]
        p.add(slot, verts, faces, m, True, uvs)


def folded(p, m, rng, tint, kind="Linen", w=0.36, d=0.27, h=0.032):
    """One folded length of cloth: rounded fold at the front (-Y), layered edges on the other sides."""
    slot, end = _slot(kind, tint), _slot("LinenEnd", "bleached" if kind == "LinenStripe" else tint)
    nxs, nys, arc_n = Q["fold_nx"], Q["fold_ny"], Q["fold_arc"]
    sag = [[rng.uniform(-0.002, 0.002) for _ in range(nxs + 1)] for _ in range(nys + 1 + 2 * arc_n)]
    # profile in YZ: bottom back -> bottom front -> round the fold -> top front -> top back
    prof = [(d / 2 - d * j / nys * (1 - h / 2 / d), 0.0) for j in range(nys + 1)]
    yf = -d / 2 + h / 2
    prof = [(d / 2 + (yf - d / 2) * j / nys, 0.0) for j in range(nys + 1)]
    prof += [(yf - h / 2 * math.sin(math.pi * k / arc_n), h / 2 - h / 2 * math.cos(math.pi * k / arc_n)) for k in range(1, arc_n)]
    prof += [(yf + (d / 2 - yf) * j / nys, h) for j in range(nys + 1)]
    arc = [0.0]
    for k in range(1, len(prof)):
        arc.append(arc[-1] + math.dist(prof[k], prof[k - 1]))
    verts, uvs = [], []
    v0 = rng.uniform(0, 1)
    for k, (y, z) in enumerate(prof):
        for i in range(nxs + 1):
            x = -w / 2 + w * i / nxs
            lift = sag[k % len(sag)][i] if z > h * 0.9 else 0.0
            verts.append((x, y, z + lift))
            uvs.append((x / WEAVE_TILE, v0 + arc[k] / WEAVE_TILE))
    n = nxs + 1
    faces = [(k * n + i, (k + 1) * n + i, (k + 1) * n + i + 1, k * n + i + 1) for k in range(len(prof) - 1) for i in range(nxs)]
    p.add(slot, verts, faces, m, True, uvs)
    # layered edges: back, and the two sides (a fan over the profile)
    p.add(end, [(-w / 2, d / 2, 0), (w / 2, d / 2, 0), (w / 2, d / 2, h), (-w / 2, d / 2, h)], [(1, 0, 3, 2)], m, False,
          [(0.52, 0.02), (0.98, 0.02), (0.98, 0.98), (0.52, 0.98)])
    for sx in (-1, 1):
        vs = [(sx * w / 2, y, z) for (y, z) in prof]
        uv = [(0.52 + 0.46 * (y + d / 2) / d, 0.02 + 0.96 * z / h) for (y, z) in prof]
        k_ = len(prof)
        fs = [(j, k_ - 1 - j, k_ - 2 - j, j + 1) for j in range(k_ // 2 - 1)]
        if sx == 1:
            fs = [tuple(reversed(f)) for f in fs]
        p.add(end, vs, fs, m, False, uv)


def linen_bolts_tex():
    mats = linen_textures()
    roots = []
    R, PITCH, DZ = 0.072, 0.158, 0.108
    plans = {0: [2], 1: [3, 2], 2: [4, 3, 2]}
    looks = [("natural", "Linen"), ("bleached", "LinenStripe"), ("greige", "Linen"), ("bleached", "Linen"),
             ("indigo", "Linen"), ("natural", "Linen"), ("bleached", "LinenStripe"), ("natural", "Linen"), ("greige", "Linen")]
    for L, layers in plans.items():
        rng = random.Random(90 + L)
        root = node(f"Fill{L}")
        p = Part(f"Fill{L}_linen")
        yc = -0.17                                   # middle of the bolt pile; folded cloth sits behind it
        bw = 0.76
        y_lo, y_hi = yc - layers[0] * PITCH / 2 - 0.05, 0.50
        prng = random.Random(3)
        nplank = 5
        for i in range(nplank):
            p.tone = prng.uniform(0.9, 1.08)
            a = y_lo + (y_hi - y_lo) * i / nplank
            p.box("Wood", (-bw / 2 + prng.uniform(0, 0.01), a + 0.002, 0.05), (bw / 2 - prng.uniform(0, 0.01), a + (y_hi - y_lo) / nplank - 0.002, 0.08), bevel=Q["bevel"])
        p.tone = None
        for bx in (-0.27, 0.27):
            p.box("Wood", (bx - 0.035, y_lo + 0.03, 0), (bx + 0.035, y_hi - 0.03, 0.05), bevel=Q["bevel"])

        k = 0
        front = []                                    # front-most bolt of each layer: (y, z centre)
        for li, cnt in enumerate(layers):
            for j in range(cnt):
                y = yc + (j - (cnt - 1) / 2) * PITCH + rng.uniform(-0.006, 0.006)
                flat = 0.8 if li == 0 else 0.93
                z = 0.08 + flat * 0.9 * R + li * DZ + (0.0 if li == 0 else 0.004)
                tint, kind = looks[k % len(looks)]
                k += 1
                top_front = (li == len(layers) - 1 and j == 0)
                if top_front and L >= 1:
                    tint, kind = "bleached", "LinenStripe"
                if j == 0:
                    front.append((y, z))
                bolt(p, M((rng.uniform(-0.035, 0.035), y, z), (0, 0, rng.uniform(-2.5, 2.5))), rng, tint, kind,
                     L=rng.uniform(0.58, 0.64), r=R * rng.uniform(0.96, 1.03), flat=flat,
                     ledge_at=math.radians(100) if top_front and L >= 1 else None, ties=not (top_front and L >= 1))

        if L >= 1:
            # the top bolt left partly unrolled: cloth down the front of the pile, over the board edge
            y_t, z_t = front[-1]
            path = [(y_t + 0.012, z_t + 0.9 * R + 0.004), (y_t - 0.055, z_t + 0.055)]
            for (yb, zb) in reversed(front[:-1]):
                path.append((yb - 0.066, zb + 0.060))
            path += [(y_lo - 0.014, 0.090), (y_lo - 0.040, 0.040), (y_lo - 0.075, 0.012), (y_lo - 0.12, 0.007)]
            drape(p, M((-0.10, 0, 0)), rng, path, "bleached", "LinenStripe", width=0.34)

        # folded lengths behind the pile
        folds = [("natural", "Linen"), ("bleached", "Linen"), ("indigo", "Linen"), ("bleached", "LinenStripe"), ("greige", "Linen")]
        for i in range((1, 3, 5)[L]):
            tint, kind = folds[i]
            folded(p, M((-0.15 + rng.uniform(-0.012, 0.012), 0.345 + rng.uniform(-0.01, 0.01), 0.08 + i * 0.0325),
                        (0, 0, rng.uniform(-6, 6))), rng, tint, kind)
        if L == 2:
            for i in range(2):
                tint, kind = (("greige", "Linen"), ("bleached", "Linen"))[i]
                folded(p, M((0.22, 0.36, 0.08 + i * 0.0325), (0, 0, 90 + rng.uniform(-5, 5))), rng, tint, kind, w=0.25, d=0.24)

        ob = p.finish(parent=root, name=f"Fill{L}_mesh")
        bake_ao(ob, dist=0.16, rays=20, strength=0.9, floor=0.3)
        finish_cloth(ob, mats)
        roots.append(root)
    return roots


# ================================================================ stall goods (overnight 8)

def _table_board(p, w, d, rng):
    """A low board the goods sit on, on the stall's table (pivot at the table top)."""
    p.tone = rng.uniform(0.92, 1.05)
    p.box("Wood", (-w / 2, -d / 2, 0.0), (w / 2, d / 2, 0.018), bevel=Q["bevel"])
    p.tone = None


def cloth_bolts_tex():
    """Table display for the cloth stall: dyed and undyed bolts with the weave texture, the top
    front bolt left partly unrolled over the front edge with its folded end hanging down."""
    mats = linen_textures()
    roots = []
    R = 0.052
    looks = ["madder", "natural", "indigo", "saffron", "bleached", "woad", "greige", "madder"]
    plans = {0: [2], 1: [3, 1], 2: [4, 3]}
    for L, layers in plans.items():
        rng = random.Random(400 + L)
        root = node(f"Fill{L}")
        p = Part(f"Fill{L}_cloth")
        _table_board(p, 0.88, 0.58, rng)
        k = 0
        front = None
        for li, cnt in enumerate(layers):
            for j in range(cnt):
                y = -0.20 + j * 0.122 + li * 0.061 + rng.uniform(-0.004, 0.004)
                z = 0.018 + 0.9 * R * 0.85 + li * 0.083
                tint = looks[k % len(looks)]
                k += 1
                kind = "LinenStripe" if (L == 2 and k == 5) else "Linen"
                top_front = li == len(layers) - 1 and j == 0
                if top_front:
                    front = (y, z)
                bolt(p, M((rng.uniform(-0.03, 0.03), y, z), (0, 0, rng.uniform(-3, 3))), rng, tint, kind,
                     L=rng.uniform(0.40, 0.46), r=R * rng.uniform(0.95, 1.04), flat=0.85,
                     ledge_at=math.radians(100) if (top_front and L >= 1) else None, ties=not (top_front and L >= 1))
        if L >= 1 and front:
            y_t, z_t = front
            tint = looks[(sum(layers) - layers[-1]) % len(looks)]
            path = [(y_t + 0.01, z_t + 0.9 * R), (y_t - 0.05, z_t + 0.03), (-0.29, 0.03), (-0.31, 0.0), (-0.32, -0.08), (-0.325, -0.19)]
            drape(p, M((0.0, 0, 0)), rng, path, tint, "Linen", width=0.30, wave=0.016)
        ob = p.finish(parent=root, name=f"Fill{L}_mesh")
        bake_ao(ob, dist=0.12, rays=20, strength=0.9, floor=0.3)
        finish_cloth(ob, mats)
        roots.append(root)
    return roots


def garments_tex():
    """Table display for the clothing stall: folded shirts, skirts and shawls in stacks, and a
    striped shawl over the front edge."""
    mats = linen_textures()
    roots = []
    looks = ["bleached", "indigo", "madder", "natural", "woad", "saffron", "walnut", "bleached", "indigo", "greige", "madder", "natural"]
    plans = {0: [2], 1: [3, 3], 2: [4, 3, 4]}
    for L, stacks in plans.items():
        rng = random.Random(500 + L)
        root = node(f"Fill{L}")
        p = Part(f"Fill{L}_garments")
        _table_board(p, 0.88, 0.58, rng)
        k = 0
        xs = {1: [0.0], 2: [-0.2, 0.2], 3: [-0.28, 0.0, 0.28]}[len(stacks)]
        for si, n in enumerate(stacks):
            for h in range(n):
                tint = looks[k % len(looks)]
                k += 1
                w, d = (0.26, 0.22) if si % 2 == 0 else (0.24, 0.24)
                folded(p, M((xs[si] + rng.uniform(-0.01, 0.01), 0.05 + rng.uniform(-0.01, 0.01), 0.018 + h * 0.03),
                            (0, 0, rng.uniform(-5, 5))), rng, tint, "Linen", w=w, d=d, h=0.028)
        if L == 2:
            path = [(0.10, 0.018 + 4 * 0.03), (-0.05, 0.05), (-0.29, 0.03), (-0.31, 0.0), (-0.315, -0.12), (-0.32, -0.22)]
            drape(p, M((-0.28, 0, 0)), rng, path, "bleached", "LinenStripe", width=0.22, wave=0.014)
        ob = p.finish(parent=root, name=f"Fill{L}_mesh")
        bake_ao(ob, dist=0.12, rays=20, strength=0.9, floor=0.3)
        finish_cloth(ob, mats)
        roots.append(root)
    return roots


SPICES = [("Saffron", (0.62, 0.16, 0.04)), ("Pepper", (0.06, 0.05, 0.04)), ("Cinnamon", (0.45, 0.22, 0.10)),
          ("Clove", (0.22, 0.10, 0.06)), ("Nutmeg", (0.55, 0.40, 0.25)), ("Turmeric", (0.72, 0.50, 0.06))]


def luxury_display():
    """Table display for the luxury stall: an open spice chest (six compartments heaped with
    spices), coloured glass bottles and goblets, and a piece of lace on a board."""
    for nm, col in SPICES:
        C.COLOURS.setdefault(nm, (col, 0.9, {}))
    C.COLOURS.setdefault("GlassGreen", ((0.10, 0.28, 0.14), 0.1, {}))
    C.COLOURS.setdefault("GlassBlue", ((0.08, 0.16, 0.38), 0.1, {}))
    C.COLOURS.setdefault("Brass", ((0.62, 0.45, 0.16), 0.35, {}))
    C.COLOURS.setdefault("Lace", ((0.90, 0.88, 0.82), 0.9, {}))
    roots = []
    for L in range(3):
        rng = random.Random(600 + L)
        root = node(f"Fill{L}")
        p = Part(f"Fill{L}_luxury")
        _table_board(p, 0.88, 0.58, rng)
        # the spice chest: walls, five dividers, a brass rim, the lid open and leaning back
        cx, cy, cw, cd, ch = -0.18, 0.02, 0.36, 0.24, 0.10
        z0 = 0.018
        p.box("Wood", (cx - cw / 2, cy - cd / 2, z0), (cx + cw / 2, cy + cd / 2, z0 + 0.012), bevel=Q["bevel"])
        for sx in (-1, 1):
            p.box("Wood", (cx + sx * cw / 2 - (0.012 if sx > 0 else 0), cy - cd / 2, z0), (cx + sx * cw / 2 + (0.012 if sx < 0 else 0), cy + cd / 2, z0 + ch), bevel=Q["bevel"])
        for sy in (-1, 1):
            p.box("Wood", (cx - cw / 2, cy + sy * cd / 2 - (0.012 if sy > 0 else 0), z0), (cx + cw / 2, cy + sy * cd / 2 + (0.012 if sy < 0 else 0), z0 + ch), bevel=Q["bevel"])
        p.box("Wood", (cx - 0.004, cy - cd / 2, z0), (cx + 0.004, cy + cd / 2, z0 + ch * 0.8))
        for xx in (-cw / 6, cw / 6):
            p.box("Wood", (cx + xx - cw / 6 - 0.003, cy - cd / 2, z0), (cx + xx - cw / 6 + 0.003, cy + cd / 2, z0 + ch * 0.8)) if False else None
        for gx in (-cw / 3, cw / 3):
            p.box("Wood", (cx + gx / 2 - 0.003, cy - cd / 2, z0), (cx + gx / 2 + 0.003, cy + cd / 2, z0 + ch * 0.8))
        for (lo_, hi_) in (((cx - cw / 2 - 0.003, cy - cd / 2 - 0.003), (cx + cw / 2 + 0.003, cy - cd / 2 + 0.010)),
                           ((cx - cw / 2 - 0.003, cy + cd / 2 - 0.010), (cx + cw / 2 + 0.003, cy + cd / 2 + 0.003)),
                           ((cx - cw / 2 - 0.003, cy - cd / 2), (cx - cw / 2 + 0.010, cy + cd / 2)),
                           ((cx + cw / 2 - 0.010, cy - cd / 2), (cx + cw / 2 + 0.003, cy + cd / 2))):
            p.box("Brass", (lo_[0], lo_[1], z0 + ch - 0.006), (hi_[0], hi_[1], z0 + ch + 0.003))   # a brass band round the open top
        lid = M((cx, cy + cd / 2, z0 + ch), (-100, 0, 0))
        p.box("Wood", (-cw / 2, 0, 0), (cw / 2, cd, 0.014), m=lid, bevel=Q["bevel"])
        filled = (3, 5, 6)[L]
        k = 0
        for row in (0, 1):
            for col in range(3):
                if k >= filled:
                    break
                nm = SPICES[k][0]
                k += 1
                mx = cx - cw / 3 + col * cw / 3
                my = cy - cd / 4 + row * cd / 2
                p.sphere(nm, radius=(cw / 6 - 0.012, cd / 4 - 0.012, 0.035), segs=10, rings=5, m=M((mx, my, z0 + ch * 0.55)),
                         deform=lambda d: 0.3 if d.z < 0 else 1.0 + 0.06 * math.sin(d.x * 9.0 + d.y * 7.0))   # a heap: flat below, lumpy on top
        # glassware on the right
        bottles = [(0.16, 0.10, "GlassGreen", 0.26), (0.28, 0.14, "GlassBlue", 0.22), (0.36, -0.02, "GlassGreen", 0.18)][: (0, 2, 3)[L]]
        for (bx, by, gl, bh) in bottles:
            prof = [(0.0, 0.0), (0.040, 0.0), (0.045, 0.01), (0.045, bh * 0.55), (0.030, bh * 0.72), (0.012, bh * 0.80), (0.011, bh * 0.98), (0.014, bh), (0.0, bh)]
            p.lathe(gl, prof, segs=12, m=M((bx, by, z0)), cap_bottom=False)
            p.cyl("Cork", 0.010, 0.02, segs=8, m=M((bx, by, z0 + bh)))
        if L == 2:
            for (gx, gy) in ((0.14, -0.16), (0.25, -0.18)):
                prof = [(0.0, 0.0), (0.035, 0.0), (0.035, 0.006), (0.006, 0.012), (0.005, 0.07), (0.030, 0.09), (0.042, 0.13), (0.040, 0.135), (0.0, 0.10)]
                p.lathe("GlassBlue", prof, segs=12, m=M((gx, gy, z0)))
            # lace on a small dark board: a scalloped white panel
            p.box("Wood", (-0.40, -0.26, z0), (-0.04, -0.10, z0 + 0.008))
            pts = []
            n = 24
            for i in range(n):
                t = i / n
                ang = TAU * t
                rr = 1.0 + 0.08 * math.cos(ang * 12)
                pts.append((-0.22 + 0.15 * rr * math.cos(ang), -0.18 + 0.06 * rr * math.sin(ang), z0 + 0.010))
            p.add("Lace", pts + [(-0.22, -0.18, z0 + 0.010)], [(i, (i + 1) % n, n) for i in range(n)], None, False)
        ob = p.finish(parent=root, name=f"Fill{L}_mesh")
        bake_ao(ob, dist=0.10, rays=20, strength=0.9, floor=0.3)
        roots.append(root)
    return roots


# ================================================================ run

PIECES = [
    C.Piece("cloth_bolts_tex", cloth_bolts_tex,
            "Overnight 8: table display for the cloth stall: bolts of dyed and undyed cloth (madder red, saffron, woad "
            "green, indigo, natural, bleached) with a visible weave, the top one unrolled over the front edge. Fill0-2."),
    C.Piece("garments_tex", garments_tex,
            "Overnight 8: table display for the clothing stall: folded shirts, skirts and shawls in coloured stacks, "
            "a striped shawl over the front edge at Fill2. Fill0-2."),
    C.Piece("luxury_display", luxury_display,
            "Overnight 8: table display for the luxury stall: an open spice chest with six spices, green and blue "
            "glass bottles and goblets, lace on a board. Fill0-2."),
    C.Piece("display_focaccia_tex", display_focaccia_tex,
            "Table display: focaccia genovese with painted textures. A slab in its baking tin, a slab cut "
            "into squares, stacked slabs. Fill0-2. Same footprint as market/display_focaccia."),
    C.Piece("linen_bolts_tex", linen_bolts_tex,
            "Ground stockpile: rolled bolts of linen tied with twine (natural, bleached, striped ticking, "
            "indigo), one left partly unrolled over the pile, folded lengths behind. Fill0-2."),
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
        for level, suffix in (("near", ""), ("far", "_far")):
            Q.clear(); Q.update(DETAIL[level])
            C.clear_scene()
            roots = pc.build()
            name = pc.name + suffix
            path = os.path.join(OUT_DIR, name + ".glb")
            export(roots, path)
            bpy.context.view_layer.update()
            ent = {
                "file": os.path.relpath(path, C.GODOT).replace(os.sep, "/"),
                "description": pc.desc if level == "near" else "Low-detail distance version of " + pc.name + " (same nodes and footprint).",
                "slots": C.slots_of(roots),
                "size_m": C.describe(roots),
                "tris": C.tri_count(roots),
                "file_kb": round(os.path.getsize(path) / 1024),
                "variants": {r.name: {"size_m": C.describe([r]), "tris": C.tri_count([r])} for r in roots},
            }
            if level == "near":
                ent["far"] = pc.name + "_far"
            else:
                ent["far_of"] = pc.name
            data["groups"][GROUP][name] = ent
            print(f"wrote {GROUP}/{name}.glb  tris={ent['tris']}  kb={ent['file_kb']}  " + str({k: v['tris'] for k, v in ent['variants'].items()}))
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
