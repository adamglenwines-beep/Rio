#!/usr/bin/env python3
"""The pictures of the rooms behind lit windows (V11; since K8, 26 Dec 2026, from Adam's two sheets made with Gemini).

Takes docs/mockups/windows-at-night/gemini-rooms-1 and gemini-rooms-2 (six rooms each, two to a row: kitchen, fisher, osteria, bedroom, dining, parlour; every
room is back wall, left, right, near layer A, and below them floor, layer T from above, ceiling, far layer B), cuts them up, mends them and packs them into
twelve layers, one below the other: godot/textures/windows/rooms.webp (Godot reads it as a "2D array"). Each room has two versions, one from each sheet:
layer = 2 * room + version, rooms in the order of data/window_lights.json.
  python3 tools/windows/make_rooms.py [--sheet FILE]        run from the root of the repo; --sheet: a small picture of all twelve, to look at

BIGGER ORIGINALS: put them in place of gemini-rooms-1.jpg and gemini-rooms-2.webp (any of .png .jpg .webp) with the same layout, and run this. All places below
are in dots of the sheets as Adam first gave them (2000 x 1500 and 1152 x 864) and grow with the picture. A sheet narrower than ENOUGH is taken from its
"-enlarged" file beside it (made by enlarge.py).

What is mended in all rooms:
  ceilings   the sheets show flights of stairs; here plaster or boards with beams of the sheet's own wood, at the places where the walls show the beams' ends
  floors     the sheets have furniture and its shadows painted on most floors; here the clean ones, with a clean rug laid on
  grey       the grey behind the see-through layers is cut away, and the edge takes the colour of the thing itself
  corners    where two walls meet, both take the same light
  furniture  tables stand on legs under their tops; of the layer from above only the table tops are used, the seats round them would hang in the air; the shapes seen at a slant on the second sheet's T layers are only used for their tops
  too new    tin lamp shades are lanterns, globes and bowls are oil lamps; writing on the slate is wiped off, daylight in windows is night, leather benches are panelling
  light      each room gets the brightness, and half of the colour, of the pictures it replaces (LIGHT), so that lit windows look as they did from outside
"""
import glob, json, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as nd

SRC = "docs/mockups/windows-at-night/"
OUT = "godot/textures/windows/rooms.webp"
META = json.load(open(SRC + "atlas.json"))
R = META["rect"]                                                              # how large each part is while we work on it: 155 dots a metre
ROOMS = ["kitchen", "osteria", "dining", "fisher", "bedroom", "parlour"]      # the order of the rooms in data/window_lights.json
ON_SHEET = ["kitchen", "fisher", "osteria", "bedroom", "dining", "parlour"]
W, H, SCALE, EDGE = 2048, 1024, 0.66, 24                                      # size of a layer, how much smaller the pictures get, width of the border
PLACE = [["back", "left", "right", "A"], ["floor", "T", "ceil", "B"]]
WIDE, DEEP, HIGH = 4.8, 4.2, 2.75                                             # the room, metres
GREY = 59                                                                     # what lies behind the see-through layers
ENOUGH = {1: 3600, 2: 3600}
SHEET = {1: {"size": (2000, 1500), "room": (1000, 500), "back": (0, 0, 262, 160), "left": (263, 0, 232, 160), "right": (497, 0, 231, 160), "A": (729, 0, 262, 161),
    "floor": (0, 162, 262, 230), "T": (263, 162, 262, 230), "ceil": (527, 162, 201, 158), "B": (729, 161, 262, 160)},
    2: {"size": (1152, 864), "room": (576, 288), "back": (0, 0, 151, 92), "left": (151.5, 0, 134, 92), "right": (286, 0, 133, 92), "A": (420.5, 0, 150, 92),
    "floor": (0, 93.5, 151, 131), "T": (152, 93.5, 150, 131), "ceil": (303, 93.5, 116, 90), "B": (420.5, 93, 150, 91.5)}}
BEAMS = [0.115, 0.305, 0.495, 0.685, 0.875]                                   # how deep in the room the walls show the ends of beams (both sheets)
# the light of the six pictures from V11 that Adam approved: red, green, blue, over back wall 0.4, side walls 0.3, floor 0.15, ceiling 0.15 (light() below)
V11 = json.load(open(SRC + "light-of-v11.json"))
LIGHT = V11["light"]
LIGHT["fisher"] = [.72 * q for q in LIGHT["fisher"]]                          # (it was whitewashed; now it is bare stone)


# ---------------------------------------------------------------- light and paint
def light(c):
    """Painted dots (0 to 255) as light, as the game's shader works them out (window_rooms.gdshader, bright)."""
    c = np.asarray(c, np.float64)[..., :3] / 255
    q = np.minimum(np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4), .95)
    return q / .8 / (1 - q)


def paint(h):
    q = .8 * h / (1 + .8 * h)
    return (np.where(q <= .0031308, q * 12.92, 1.055 * np.maximum(q, 1e-9) ** (1 / 2.4) - .055) * 255).clip(0, 255)


def mean_light(P):
    m = {k: light(np.array(P[k])).reshape(-1, 3).mean(axis=0) for k in ["back", "left", "right", "floor", "ceil"]}
    return m["back"] * .4 + (m["left"] + m["right"]) * .15 + m["floor"] * .15 + m["ceil"] * .15


# ---------------------------------------------------------------- the sheets
def load(n):
    f = [p for p in sorted(glob.glob(SRC + "gemini-rooms-%d[-.]*" % n)) if p.endswith((".png", ".jpg", ".webp")) and "enlarged" not in p][0]
    im = Image.open(f)
    big = SRC + "gemini-rooms-%d-enlarged.webp" % n
    if im.width < ENOUGH[n] and os.path.exists(big):
        im = Image.open(big)
    return im.convert("RGB")


SHEETS = {}


def crop(n, room, k, box=None):
    """A part of a room as painted, or a box in it (x0, y0, x1, y1 in dots of the sheet, from the part's corner)."""
    if n not in SHEETS:
        SHEETS[n] = load(n)
    im, S, i = SHEETS[n], SHEET[n], ON_SHEET.index(room)
    f = im.width / S["size"][0]
    x, y, w, h = S[k]
    x, y = x + i % 2 * S["room"][0], y + i // 2 * S["room"][1]
    b = box or (0, 0, w, h)
    return im.crop(tuple(int(round(v * f)) for v in (x + b[0], y + b[1], x + b[2], y + b[3])))


def part(n, room, k):
    return crop(n, room, k).resize((R[k][2], R[k][3]), Image.LANCZOS)


def dots(n, k, on=None):
    """How many dots of our picture one dot of the sheet is, across and down."""
    on = on or k
    return R[on][2] / SHEET[n][k][2], R[on][3] / SHEET[n][k][3]


def cut(n, room, k, box, tol=9, wipe=(), size=None, turn=False, shade=None, shape=None):
    """A thing out of a see-through layer, without the grey; size: how many times as large (across, down). wipe: boxes in it that are cut away.
    shade: the soft shadow and glow round it goes too (the second sheet has much of that). shape: cut along these corners instead."""
    shade = n == 2 if shade is None else shade
    im = crop(n, room, k, box)
    f = im.width / (box[2] - box[0])
    a = np.array(im).astype(np.float32)
    off = np.abs(a - GREY).max(axis=2)
    bare = nd.gaussian_filter(off, f * .4) < tol
    if shade:
        s = nd.gaussian_filter(a, (f * .35, f * .35, 0))
        hi, lo = s.max(axis=2), s.min(axis=2)
        w = int(f * 1.2) | 1
        rough = nd.maximum_filter(hi, w) - nd.minimum_filter(hi, w)
        soft = (hi - lo < 17) & (hi > 27) & (hi < 84) & (rough < 13)
        lab, m = nd.label(soft | bare)
        real = np.zeros(m + 1, bool)
        real[np.unique(lab[bare])] = True
        real[0] = False
        bare |= nd.binary_dilation(real[lab], iterations=max(1, int(f * .4)), mask=(hi - lo < 24) & (hi > 27) & (hi < 90))
    for y in range(len(bare) - int(3 * f), len(bare)):                        # (the black line below a cell)
        if np.median(a[y].max(axis=1)) < 46:
            bare[y:] = True
            break
    for w in wipe:
        x0, y0, x1, y1 = [int(round(v * f)) for v in (w[0] - box[0], w[1] - box[1], w[2] - box[0], w[3] - box[1])]
        bare[max(y0, 0):max(y1, 0), max(x0, 0):max(x1, 0)] = True
    lab, m = nd.label(bare)                                                   # small grey spots belong to the thing
    big = np.bincount(lab.ravel()) > (2.2 * f) ** 2
    big[0] = False
    bare = big[lab]
    lab, m = nd.label(~bare)                                                  # and crumbs in the grey do not
    big = np.bincount(lab.ravel()) > (2.0 * f) ** 2
    big[0] = False
    bare = ~big[lab]
    inside = nd.distance_transform_edt(~bare)
    deep = inside > 1.3 * f                                                   # the edge was mixed with grey: it takes the colour of the nearest dot well inside
    if deep.any():
        d, (iy, ix) = nd.distance_transform_edt(~deep, return_indices=True)
        near = (~deep) & (d < 3.0 * f)
        full = nd.gaussian_filter(a[iy, ix], (f * .7, f * .7, 0))
        a[near] = full[near]
    if shape:
        m = Image.new("L", (a.shape[1] * 4, a.shape[0] * 4), 0)
        ImageDraw.Draw(m).polygon([((x - box[0]) * f * 4, (y - box[1]) * f * 4) for x, y in shape], fill=255)
        inside = np.array(m.resize((a.shape[1], a.shape[0]), Image.LANCZOS)) / 255.0
        a = np.array(im).astype(np.float32)
    al = inside if shape else ((nd.gaussian_filter((inside > .3 * f).astype(np.float32), f * .7) - .5) * 1.9 + .42).clip(0, 1)   # (a smooth line, no steps)
    q = Image.fromarray(np.dstack([a, al * 255]).clip(0, 255).astype(np.uint8), "RGBA")
    sx, sy = dots(n, k)
    s = size or (1, 1)
    q = q.resize((max(1, round((box[2] - box[0]) * sx * s[0])), max(1, round((box[3] - box[1]) * sy * s[1]))), Image.LANCZOS)
    return q.transpose(Image.FLIP_LEFT_RIGHT) if turn else q


def trim(q):
    b = q.getchannel("A").point(lambda v: 255 if v > 90 else 0).getbbox()
    return q.crop(b) if b else q


def stand(layer, q, x, foot=0.0, high=None, wide=None):
    """Put a thing in a standing layer: x = 0 (left) to 1 (right) of its middle, foot in metres above the floor, high/wide in metres."""
    q = trim(q)
    px = R["A"][2] / WIDE
    w, h = q.width, q.height
    if high:
        w, h = w * high * px / h, high * px
    if wide:
        w = wide * px
    q = q.resize((max(1, round(w)), max(1, round(h))), Image.LANCZOS)
    layer.alpha_composite(q, (max(0, round(x * layer.width - q.width / 2)), max(0, round(layer.height - foot * px - q.height))))


def lie(layer, q, x, z, wide=None, deep=None):
    """Put a thing in the layer seen from above: x of its middle, z = metres from the window of its middle."""
    q = trim(q)
    px, pz = layer.width / WIDE, layer.height / DEEP
    w, h = q.width if not wide else round(wide * px), q.height if not deep else round(deep * pz)
    q = q.resize((w, h), Image.LANCZOS)
    layer.alpha_composite(q, (max(0, round(x * layer.width - w / 2)), max(0, round((1 - z / DEEP) * layer.height - h / 2))))


def clear(k):
    return Image.new("RGBA", (R[k][2], R[k][3]))


def lamp(layer, kind, x, foot, high):
    """A hanging lamp with its chain up to the ceiling. kind: lantern (sheet 2) or oil (white glass shade, sheet 1)."""
    if kind == "lantern":
        q = cut(2, "fisher", "A", (66, 12, 84, 43), shape=[(74.5, 21.2), (80, 24.8), (79.3, 27), (78.9, 37.6), (80, 39.2), (80, 40.4), (71, 40.6), (70.7, 37.6), (70.6, 27), (70, 25.2)])
        rod = (30, 24, 20, 255)
    else:
        q = cut(1, "dining", "A", (110, 14, 150, 76), 22)
        rod = (92, 66, 36, 255)
    q = trim(q)
    px = R["A"][2] / WIDE
    d = ImageDraw.Draw(layer)
    cx, top = x * layer.width, layer.height - (foot + high) * px
    d.line([cx, 0, cx, top + 6], fill=rod, width=3)
    for y in range(4, int(top), 9):
        d.ellipse([cx - 2.6, y, cx + 2.6, y + 5], outline=rod)
    stand(layer, q, x, foot, high)


# ---------------------------------------------------------------- mending walls and floors
def at(n, k, box):
    sx, sy = dots(n, k)
    return [int(round(v)) for v in (box[0] * sx, box[1] * sy, box[2] * sx, box[3] * sy)]


def patch(p, n, k, src, to, soft=7, turn=False, im=None):
    """Cover the box `to` of a wall with the box `src` of the same wall (or of the picture im), with a soft edge."""
    a, b = at(n, k, src), at(n, k, to)
    q = (im or p).crop(tuple(a)).resize((b[2] - b[0], b[3] - b[1]), Image.LANCZOS)
    if turn:
        q = q.transpose(Image.FLIP_LEFT_RIGHT)
    m = Image.new("L", q.size, 0)
    d = ImageDraw.Draw(m)
    d.rectangle([soft if b[0] > 0 else 0, soft if b[1] > 0 else 0, q.width - (soft if b[2] < p.width else 0), q.height - (soft if b[3] < p.height else 0)], fill=255)
    p.paste(q, (b[0], b[1]), m.filter(ImageFilter.GaussianBlur(soft * .5)))


def night(p, n, k, box):
    """A window with daylight in it: dark blue panes, the bars as they are."""
    b = at(n, k, box)
    a = np.array(p).astype(np.float32)
    q = a[b[1]:b[3], b[0]:b[2]]
    g = q.mean(axis=2, keepdims=True)
    lit = np.clip((g - 95) / 60, 0, 1)
    a[b[1]:b[3], b[0]:b[2]] = q * (1 - lit) + (np.array([26, 32, 46]) + (g - 170) * .10) * lit
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def panes(p, n, k, box, across, down):
    """The dark panes get new bars."""
    b = at(n, k, box)
    d = ImageDraw.Draw(p)
    d.rectangle(b, fill=(24, 30, 42))
    for i in range(across + 1):
        x = b[0] + (b[2] - b[0]) * i / across
        d.rectangle([x - 2, b[1], x + 2, b[3]], fill=(168, 164, 146))
    for i in range(down + 1):
        y = b[1] + (b[3] - b[1]) * i / down
        d.rectangle([b[0], y - 2, b[2], y + 2], fill=(168, 164, 146))


def slate(p, n, k, box):
    """The writing on the slate is wiped off."""
    b = at(n, k, box)
    q = p.crop(tuple(b))
    a = np.array(q).astype(np.float32)
    low = np.percentile(a, 30, axis=(0, 1))
    smear = np.array(q.filter(ImageFilter.GaussianBlur(9))).astype(np.float32)
    p.paste(Image.fromarray((low * .8 + smear * .2 + 3).clip(0, 255).astype(np.uint8)), (b[0], b[1]))


def meet(P):
    """Where two walls meet, both take the same light: each row is brought to the middle of the two, fading out half a metre from the corner."""
    for a, side_a, b, side_b in [("back", 0, "left", 1), ("back", 1, "right", 0)]:
        A, B = np.array(P[a]).astype(np.float32), np.array(P[b]).astype(np.float32)
        ea = A[:, 3:12] if side_a == 0 else A[:, -12:-3]
        eb = B[:, 3:12] if side_b == 0 else B[:, -12:-3]
        ea, eb = [nd.gaussian_filter1d(e.mean(axis=1), 22, axis=0) + 4 for e in (ea, eb)]
        mid = np.sqrt(ea * eb)
        for X, e, side, k in [(A, ea, side_a, a), (B, eb, side_b, b)]:
            g = (mid / e).clip(.55, 1.8)[:, None]
            x = np.arange(X.shape[1]) if side == 0 else np.arange(X.shape[1])[::-1]
            t = (1 - np.clip(x / 78, 0, 1)) ** 2
            X *= g ** t[None, :, None]
            P[k] = Image.fromarray(X.clip(0, 255).astype(np.uint8))


def wood(n, room, size, across=True):
    """A length of the sheet's own wood: one tread of the stairs it gave us for a ceiling."""
    q = crop(n, room, "ceil", (4, 3, 197, 18) if n == 1 else (3, 2, 112, 11))
    q = q.resize(size if across else size[::-1], Image.LANCZOS)
    return q if across else q.transpose(Image.ROTATE_90)


def ceiling(n, beams, field, wood_of, boards=False, dark=0.40):
    """Plaster (the clean ceiling of sheet 1, in the colour `field`) or boards, and beams across it. n: whose wood."""
    w, h = R["ceil"][2], R["ceil"][3]
    if boards:
        q = Image.new("RGB", (w, h))
        rng, x, i = np.random.default_rng(5), 0, 0
        while x < w:
            b = int(26 + rng.integers(0, 7))
            s = np.array(wood(n, wood_of, (h + 120, b), True).transpose(Image.ROTATE_90)).astype(np.float32)
            o = int(rng.integers(0, 118))
            s = s[o:o + h] * rng.uniform(.82, 1.12)
            s[:, :2] *= .45
            q.paste(Image.fromarray(s.clip(0, 255).astype(np.uint8)), (x, 0))
            x += b
        a = np.array(q).astype(np.float32)
        a *= (np.array(field, np.float32) / a.reshape(-1, 3).mean(axis=0)) ** .7
    else:
        a = np.array(part(1, "dining", "ceil")).astype(np.float32)
        a = a / a.reshape(-1, 3).mean(axis=0)
        a = (1 + (a - 1) * .8) * np.array(field, np.float32)
    yy, xx = np.mgrid[0:h, 0:w]
    pool = np.exp(-(((xx / w - .5) * WIDE) ** 2 + ((yy / h) * DEEP - 1.6) ** 2) / 3.2)                       # the lamp's light
    a *= (.80 + .34 * pool)[..., None]
    if beams:
        bw = .20 / DEEP * h
        for z in BEAMS:
            y = z * h
            d = np.abs(yy[:, 0] - y) - bw / 2
            a *= (1 - .48 * np.exp(-np.clip(d, 0, None) / 7.0))[:, None, None]                                    # its shadow on both sides
        for i, z in enumerate(BEAMS):
            b = np.array(wood(n, wood_of, (w, round(bw)))).astype(np.float32)
            b = b[:, ::-1] if i % 2 else b
            b = b / b.mean() * np.array(field, np.float32).mean() * dark * (.80 + .34 * pool[round(z * h)][None, :, None])
            b *= np.interp(np.arange(len(b)), [0, 1.5, 4, len(b) - 5, len(b) - 2, len(b)], [.45, .8, 1.06, 1.0, .75, .4])[:, None, None]
            y = round(z * h - bw / 2)
            a[y:y + len(b)] = b
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def even(p, much):
    """Takes out part of the large differences between light and dark, not the small ones."""
    a = np.array(p).astype(np.float32)
    low = nd.gaussian_filter(a.mean(axis=2), 60)
    a *= ((low.mean() + 6) / (low + 6))[..., None] ** much
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def side(p, x0, x1, n, k):
    """Half of a floor is clean: the other half is its mirror. x0 to x1: the clean part, in dots of the sheet."""
    a = np.array(p)
    s = dots(n, "floor")[0]
    q = a[:, int(x0 * s):int(x1 * s)]
    row = np.concatenate([q[:, ::-1], q], axis=1)
    while row.shape[1] < p.width:
        row = np.concatenate([row, row], axis=1)
    return Image.fromarray(row[:, :p.width].copy())


def rug(floor, q, x, z, wide, deep):
    px, pz = floor.width / WIDE, floor.height / DEEP
    w, h = round(wide * px), round(deep * pz)
    q = q.resize((w, h), Image.LANCZOS).convert("RGBA")
    X, Y = round(x * floor.width - w / 2), round((1 - z / DEEP) * floor.height - h / 2)
    sh = Image.new("L", floor.size, 0)
    ImageDraw.Draw(sh).rectangle([X - 2, Y - 1, X + w + 3, Y + h + 4], fill=110)
    floor.paste((14, 8, 5), (0, 0), sh.filter(ImageFilter.GaussianBlur(3)))
    floor.paste(q.convert("RGB"), (X, Y))


def tint(q, colour, much=1.0, only=None):
    """Recolour a thing towards `colour`, keeping its light and dark. only: a test on its dots."""
    a = np.array(q).astype(np.float32)
    g = a[..., :3].mean(axis=2)
    m = np.ones(g.shape, bool) if only is None else only(a[..., 0], a[..., 1], a[..., 2])
    ref = g[m & (a[..., 3] > 128)].mean() if (m & (a[..., 3] > 128)).any() else 1
    m = nd.gaussian_filter(m.astype(np.float32), 1.2)[..., None] * much
    a[..., :3] = a[..., :3] * (1 - m) + (g / ref)[..., None] * np.array(colour, np.float32) * m
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


# ---------------------------------------------------------------- the twelve rooms
def walls(n, room):
    return {k: part(n, room, k) for k in ["back", "left", "right", "floor", "ceil"]} | {k: clear(k) for k in "TAB"}


def chairs(layer, xs, high=1.0, dark=.55):
    q = shade(cut(1, "dining", "B", (84, 92, 120, 160)), dark)
    for i, x in enumerate(xs):
        stand(layer, q.transpose(Image.FLIP_LEFT_RIGHT) if i % 2 else q, x, 0, high)


def shade(q, much):
    """The same thing, darker or lighter."""
    a = np.array(q).astype(np.float32)
    a[..., :3] *= much
    return Image.fromarray(a.clip(0, 255).astype(np.uint8), q.mode)


def on_floor(P, q, x, z):
    """A thing seen from above lies on the floor itself, with its shadow, not in the layer at table height."""
    q = trim(q)
    f = P["floor"]
    X, Y = round(x * f.width - q.width / 2), round((1 - z / DEEP) * f.height - q.height / 2)
    m = Image.new("L", f.size, 0)
    m.paste(q.getchannel("A"), (X + 3, Y + 5))
    f.paste((12, 8, 5), (0, 0), m.filter(ImageFilter.GaussianBlur(6)).point(lambda v: int(v * .7)))
    f.paste(q.convert("RGB"), (X, Y), q.getchannel("A"))


def table_top(P, n, room, box):
    """Only the top of a table, cut straight along its edges: the sheets paint seats and benches round it, and those would lie in the air at table
    height. Gives its two ends (0 to 1 across the room) and how far from the window its near and far edge are, metres."""
    q = crop(n, room, "T", box).convert("RGBA")
    b = at(n, "T", box)
    q = q.resize((b[2] - b[0], b[3] - b[1]), Image.LANCZOS)
    m = Image.new("L", q.size, 0)
    ImageDraw.Draw(m).rounded_rectangle([1, 1, q.width - 2, q.height - 2], 4, fill=255)
    q.putalpha(m.filter(ImageFilter.GaussianBlur(.8)))
    P["T"].alpha_composite(q, (b[0], b[1]))
    w, h = P["T"].size
    return b[0] / w, b[2] / w, (1 - b[3] / h) * DEEP, (1 - b[1] / h) * DEEP


def legs(P, D, ends, wood_from, high=.76, dark=.62):
    """A plain table under a top: a rail and two legs in the near layer, the same, darker, in the far one. wood_from: a strip of the top's own wood
    (sheet, room, box in T). The near layer is set at the table's near edge."""
    px = R["A"][2] / WIDE
    n, room, box = wood_from
    x0, x1 = ends[0] * R["A"][2] + 4, ends[1] * R["A"][2] - 4
    y0, y1 = R["A"][3] - high * px, R["A"][3]
    for k, d, e in [("B", dark * .55, 8), ("A", dark, 0)]:
        a, b = x0 + e, x1 - e
        w = round(b - a)
        rail, thick = round(.115 * px), round(.075 * px)
        s = np.array(crop(n, room, "T", box).resize((w, rail), Image.LANCZOS)).astype(np.float32)
        s *= (np.interp(np.arange(rail), [0, 2, 5, rail - 3, rail], [1.25, 1.2, .95, .85, .55]) * d)[:, None, None]
        s = Image.fromarray(s.clip(0, 255).astype(np.uint8))
        l = np.array(crop(n, room, "T", box).resize((round(y1 - y0), thick), Image.LANCZOS).transpose(Image.ROTATE_90)).astype(np.float32)
        l *= np.interp(np.arange(thick), [0, 2, thick * .4, thick], [.75, 1.1, 1.0, .5])[None, :, None] * np.linspace(d, d * .7, len(l))[:, None, None]
        m = Image.new("L", (thick, len(l)), 0)                                # they grow thinner towards the foot
        ImageDraw.Draw(m).polygon([(0, 0), (thick - 1, 0), (thick * .80, len(l)), (thick * .20, len(l))], fill=255)
        l = Image.fromarray(l.clip(0, 255).astype(np.uint8))
        for x in (a + 5, b - 5 - thick):
            P[k].paste(l, (round(x), round(y0)), m.filter(ImageFilter.GaussianBlur(.7)))
        P[k].paste(s, (round(a), round(y0)))
    D["A"] = round(ends[2] + .03, 2)


def soften_glare(p, n, k, box, seen):
    """A patch of painted daylight on a plain wall: from the wall's own brightness at its left (the columns `seen`) down to that at its right."""
    b, s = at(n, k, box), at(n, k, (seen[0], box[1], seen[1], box[3]))
    a = np.array(p).astype(np.float32)
    q = a[b[1]:b[3], b[0]:b[2]]
    paper = nd.gaussian_filter(nd.grey_closing(q, (9, 9, 1)), (5, 3, 0))      # the wall without the bars of the bed in front of it
    left = nd.gaussian_filter1d(np.median(a[s[1]:s[3], s[0]:s[2]], axis=1), 12, axis=0)[:, None]
    want = left * np.linspace(1, .74, q.shape[1])[None, :, None]
    much = np.clip(np.linspace(0, 2.2, q.shape[1]), 0, 1)
    much = (much * much * (3 - 2 * much))[None, :, None]                      # (it begins softly: no upright edge)
    a[b[1]:b[3], b[0]:b[2]] = q * np.minimum(want / np.maximum(paper, 1), 1) ** much
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


JUG, POTS = (49, 51, 60.5, 64), (83, 51.5, 100, 63.5)                         # what stands on tables (sheet 2, kitchen, layer A)


def build(room, v):
    """One room: its parts, and where its layers stand (A, B: metres behind the glass; T: how high the table is)."""
    n = v + 1
    P = walls(n, room)
    D = {"A": 1.4, "B": 2.5, "T": .76}
    if room == "kitchen":
        P["floor"] = part(2, "kitchen", "floor")
        if v == 0:
            P["floor"] = P["floor"].transpose(Image.FLIP_LEFT_RIGHT)
            P["ceil"] = ceiling(1, True, (158, 122, 80), "kitchen")
            legs(P, D, table_top(P, 1, "kitchen", (83.5, 104.8, 184.3, 156.3)), (1, "kitchen", (86, 149, 128, 155)), dark=.8)
            stand(P["A"], shade(cut(2, "kitchen", "A", POTS), .8), .62, .755, .20)
            chairs(P["B"], [.42, .60])
            stand(P["B"], cut(1, "kitchen", "B", (136, 90, 186, 160)), .88, 0, .95)
            lamp(P["A"], "lantern", .50, 1.45, .52)
        else:
            P["ceil"] = ceiling(2, True, (150, 128, 100), "kitchen")
            table_top(P, 2, "kitchen", (44.2, 58.6, 106.6, 90.2))
            stand(P["A"], cut(2, "fisher", "A", (46, 62.3, 102, 93)), .515, 0, .76, 2.0)
            stand(P["A"], cut(2, "kitchen", "A", (49, 49, 76, 64)), .44, .76, .36)
            stand(P["B"], cut(2, "kitchen", "B", (50, 52, 106, 92)), .87, 0, 1.0)
            stand(P["B"], cut(2, "kitchen", "B", (9, 8, 56, 35)), .15, 0, .75)
            lamp(P["A"], "oil", .50, 1.42, .62)
            D.update(A=1.34, B=3.0)
    elif room == "fisher":
        P["floor"] = part(2, "fisher", "floor")
        P["ceil"] = ceiling(n, True, (104, 88, 64) if v == 0 else (98, 82, 62), "kitchen", True, .85)
        if v == 0:
            P["floor"] = P["floor"].transpose(Image.FLIP_LEFT_RIGHT)
            on_floor(P, cut(1, "fisher", "T", (26, 64, 92, 128), wipe=[(81, 104, 93, 129)]), .17, 1.75)
            on_floor(P, cut(2, "fisher", "T", (101, 43, 133, 68)), .80, 1.5)
            legs(P, D, table_top(P, 1, "fisher", (83, 108.6, 170, 153.6)), (1, "fisher", (118, 110, 134, 114)), dark=.62)
            stand(P["A"], shade(cut(2, "kitchen", "A", JUG), .8), .60, .755, .27)
            stand(P["B"], cut(1, "fisher", "B", (26, 116, 90, 160)), .15, 0, .72)
            stand(P["B"], cut(1, "fisher", "B", (176, 104, 228, 160)), .86, 0, .95)
        else:
            on_floor(P, cut(2, "fisher", "T", (18, 40, 51, 72), wipe=[(41, 63, 52, 73)]), .17, 1.75)
            on_floor(P, cut(2, "fisher", "T", (101, 43, 133, 68)), .80, 1.5)
            table_top(P, 2, "fisher", (42.5, 64.6, 98.3, 90.2))
            stand(P["A"], cut(2, "fisher", "A", (46, 49, 102, 93)), .485, 0, 1.0)
            stand(P["B"], cut(2, "fisher", "B", (17, 66, 54, 92)), .15, 0, .72)
            stand(P["B"], cut(2, "fisher", "B", (90, 60, 134, 92)), .84, 0, .85)
            D["A"] = 1.33
        lamp(P["A"], "lantern", .50, 1.45, .52)
    elif room == "osteria":
        planks = boards()
        slate(P["back"], n, "back", (209, 37, 239, 79) if v == 0 else (119.5, 23, 136, 49))
        P["right"] = night(P["right"], n, "right", (170, 18, 222, 45) if v == 0 else (97, 11, 126, 25))
        if v == 0:
            P["floor"] = planks
            P["ceil"] = ceiling(1, True, (150, 112, 74), "osteria")
            for b in [(108.5, 84, 174.5, 128.5), (61, 117.5, 127, 159.5), (151, 117.5, 217, 159.5)]:
                table_top(P, 1, "osteria", b)
            t = cut(1, "osteria", "B", (102, 105.8, 178, 160))                # (without the top it was painted with: that is the layer from above)
            stand(P["B"], t, .540, 0, .76, 1.24)
            chairs(P["B"], [.17, .885], .98)
            stand(P["A"], t, .359, 0, .76, 1.24)
            stand(P["A"], t.transpose(Image.FLIP_LEFT_RIGHT), .702, 0, .76, 1.24)
            stand(P["A"], shade(cut(2, "kitchen", "A", JUG), .85), .42, .755, .27)
            stand(P["B"], shade(cut(2, "kitchen", "A", JUG), .75), .50, .755, .27)
            lamp(P["A"], "lantern", .30, 1.45, .52)
            lamp(P["A"], "lantern", .70, 1.45, .52)
            D.update(A=1.32, B=1.89)
        else:
            P["floor"] = planks.transpose(Image.FLIP_LEFT_RIGHT)
            P["ceil"] = ceiling(2, True, (140, 100, 64), "osteria")
            w = P["right"].copy()                                             # the leather benches become the panelling of the wall across
            patch(P["left"], 2, "left", (14, 54, 57, 92), (0, 54, 45, 92), 5, False, w)
            patch(P["left"], 2, "left", (14, 54, 57, 92), (42, 54, 90, 92), 5, True, w)
            patch(P["left"], 2, "left", (14, 54, 57, 92), (87, 54, 134, 92), 5, False, w)
            top = round_top(cut(2, "osteria", "T", (64.5, 42.5, 95.5, 63), wipe=[(60, 60, 100, 63)]))
            t = cut(2, "osteria", "B", (42, 50, 112, 92))
            for x, z in [(.27, 1.6), (.73, 1.6), (.50, 2.9)]:
                lie(P["T"], top, x, z, .92, .92)
                stand(P["A"] if z < 2 else P["B"], t, x, 0, .98, 2.05)
            lamp(P["A"], "oil", .27, 1.45, .58)
            lamp(P["A"], "oil", .73, 1.45, .58)
            for k, xs in [("back", (38.5, 80.5)), ("left", (36, 100.5)), ("right", (72,))]:
                for x in xs:                                                  # the painted bowls on the walls become oil lamps too
                    q = clear("A").resize(P[k].size)
                    lamp(q, "oil", x / SHEET[2][k][2], 1.86, .50)
                    P[k].paste(q, (0, 0), q)
            D.update(A=1.6, B=2.9)
    elif room == "bedroom":
        if v == 0:
            r = crop(1, "bedroom", "floor", (141, 119, 230, 171))
            P["floor"] = boards()
            rug(P["floor"], r, .70, 1.65, 1.75, 1.05)
            P["ceil"] = ceiling(1, True, (172, 128, 94), "bedroom")
            P["back"] = soften_glare(P["back"], 1, "back", (66, 14, 168, 113), (30, 60))
            patch(P["back"], 1, "back", (150, 98, 165, 111), (146, 108, 169, 121), 4)
            patch(P["right"], 1, "right", (20, 30, 70, 110), (76, 40, 118, 106), 9)
            q = crop(1, "dining", "left", (66, 40, 97, 84)).resize((100, 128), Image.LANCZOS)
            P["right"].paste(q, tuple(at(1, "right", (80, 48, 0, 0))[:2]))
            P["T"].alpha_composite(cut(1, "bedroom", "T", (58, 6, 160, 134), wipe=[(150, 0, 160, 120)]), at(1, "T", (58, 6, 0, 0))[:2])
            stand(P["A"], cut(1, "bedroom", "A", (178, 92, 230, 161)), .78, 0, 1.05)
            stand(P["B"], cut(1, "bedroom", "B", (60, 88, 160, 160)), .418, 0, 1.12)
            stand(P["B"], cut(1, "bedroom", "B", (182, 106, 222, 160)), .77, 0, .80)
            q = trim(cut(1, "bedroom", "A", (128, 14, 168, 64), 24))
            d = ImageDraw.Draw(P["A"])
            d.line([.56 * 745, 0, .56 * 745, 60], fill=(70, 48, 26, 255), width=3)
            stand(P["A"], q, .56, 1.80, .60)
            D.update(A=1.5, B=1.88, T=.6)
        else:
            r = crop(2, "bedroom", "floor", (72.5, 68, 141, 103))
            P["floor"] = side(part(2, "bedroom", "floor"), 100, 151, 2, "floor")
            patch(P["floor"], 2, "floor", (0, 105, 151, 131), (0, 62, 151, 107), 9)
            patch(P["floor"], 2, "floor", (0, 30, 151, 64), (0, 0, 151, 32), 9)
            rug(P["floor"], r, .68, 1.45, 1.9, 1.15)
            P["ceil"] = ceiling(2, False, (136, 122, 98), "bedroom")
            bed = cut(2, "bedroom", "T", (34, 22, 94, 59.5))
            lie(P["T"], bed, .415, 3.10, 1.84, 2.02)
            stand(P["B"], cut(2, "bedroom", "T", (34, 56, 94, 84)), .415, 0, .86, 1.90)
            stand(P["A"], cut(2, "bedroom", "A", (98, 53, 132, 92)), .84, 0, 1.12)
            stand(P["B"], cut(2, "bedroom", "B", (48, 52, 84, 92)), .82, 0, 1.0)
            lamp(P["A"], "oil", .50, 1.50, .60)
            D.update(A=1.55, B=2.08, T=.6)
    elif room == "dining":
        P["ceil"] = part(1, "dining", "ceil")
        if v == 0:
            P["floor"] = checks()
            table_top(P, 1, "dining", (77, 106.3, 186.6, 154.6))
            stand(P["A"], shade(cut(2, "dining", "T", (38, 86, 116, 116)), 1.15), .503, 0, .77, 2.12)
            chairs(P["B"], [.385, .615])
            stand(P["B"], cut(1, "dining", "B", (204, 82, 252, 160)), .86, 0, 1.3)
            lamp(P["A"], "oil", .50, 1.42, .66)
            D["A"] = 1.41
        else:
            panes(P["back"], 2, "back", (28.7, 18.9, 59.5, 69.8), 3, 4)
            P["ceil"] = ceiling(1, False, (132, 129, 112), "dining")
            lie(P["T"], cut(2, "dining", "T", (39, 58, 114, 91), wipe=[(39, 89, 114, 95)]), .50, 1.86, 2.15, 1.0)
            stand(P["A"], cut(2, "dining", "T", (38, 86, 116, 116)), .50, 0, .80, 2.25)
            q = cut(2, "dining", "B", (48, 54, 68, 92))
            stand(P["B"], q, .39, 0, 1.05)
            stand(P["B"], q.transpose(Image.FLIP_LEFT_RIGHT), .61, 0, 1.05)
            stand(P["B"], cut(2, "dining", "B", (112, 48, 148, 92)), .87, 0, 1.25)
            q = trim(cut(2, "dining", "A", (62, 12, 90, 42), shape=[(65.8, 30.2), (84.5, 30.2)] + [(75.15 + 9.2 * np.cos(i * np.pi / 16), 31.2 + 8.8 * np.sin(i * np.pi / 16)) for i in range(17)]))
            d = ImageDraw.Draw(P["A"])                                        # (a glass bowl on three chains)
            x, y = .50 * 745, R["A"][3] - 1.86 * 155
            d.line([x, 0, x, y - 62], fill=(120, 88, 46, 255), width=3)
            for e in (-42, 4, 42):
                d.line([x, y - 62, x + e, y + 2], fill=(150, 112, 60, 255), width=2)
            stand(P["A"], q, .50, 1.58, .28)
            D["A"] = 1.36
    else:
        herring = crop(2, "parlour", "ceil").resize((R["floor"][2], R["floor"][3]), Image.LANCZOS)
        if v == 0:
            P["floor"] = herring.transpose(Image.FLIP_LEFT_RIGHT)
            rug(P["floor"], crop(1, "bedroom", "floor", (141, 119, 230, 171)), .50, 1.85, 3.0, 1.9)
            legs(P, D, table_top(P, 1, "parlour", (83.8, 105.6, 185, 156.6)), (1, "parlour", (86, 107, 122, 113)), dark=.8)
            chairs(P["B"], [.42, .60])
        else:
            P["floor"] = herring
            P["ceil"] = ceiling(1, False, (82, 72, 54), "parlour")
            rug(P["floor"], crop(2, "bedroom", "floor", (72.5, 68, 141, 103)), .50, 1.85, 3.1, 1.9)
            q = crop(2, "dining", "left", (49, 25, 85, 52)).resize((200, 128), Image.LANCZOS)
            P["right"].paste(q, tuple(at(2, "right", (52, 28, 0, 0))[:2]))
            lie(P["T"], cut(2, "parlour", "T", (45, 60, 110, 91)), .513, 1.88, 1.95, 1.05)
            stand(P["A"], cut(1, "parlour", "A", (78, 90, 188, 161)), .513, 0, .92, 1.98)
            stand(P["B"], shade(cut(2, "parlour", "B", (44, 52, 77, 92)), .62), .16, 0, 1.15)
            q = cut(2, "parlour", "A", (40, 43, 73, 93))
            q = tint(q, (205, 168, 104), 1.0, lambda r, g, b: g > r + 14)
            stand(P["B"], q, .86, 0, 1.38)
            D["A"] = 1.36
        lamp(P["A"], "oil", .50, 1.42, .64)
    if room == "fisher":                                                      # (dark stone with a glaring patch: the large light and dark is evened out)
        for k in ["back", "left", "right", "floor"]:
            P[k] = even(P[k], .55)
    if room == "bedroom" and v == 0:
        P["back"] = even(P["back"], .35).point(lambda q: q if q < 150 else 150 + (q - 150) * .35)      # (the glare beside the bed)
    if room == "parlour" and v == 0:
        P["ceil"] = P["ceil"].point(lambda q: q * .84)
    meet(P)
    match(P, room)
    return P, D


def boards():
    """The bedroom's plank floor without what was painted on it: its clean lower part, laid twice more above."""
    p = side(part(1, "bedroom", "floor"), 172, 262, 1, "floor")
    patch(p, 1, "floor", (0, 176, 262, 230), (0, 112, 262, 176), 9)
    patch(p, 1, "floor", (0, 176, 262, 230), (0, 50, 262, 114), 9, True)
    patch(p, 1, "floor", (0, 120, 262, 176), (0, 0, 262, 56), 9)
    return p


def round_top(q):
    """Only the round top of a table: what sticks out beside it (chairs) is cut away."""
    q = trim(q)
    m = Image.new("L", (q.width * 2, q.height * 2), 0)
    ImageDraw.Draw(m).ellipse([4, 4, q.width * 2 - 4, q.height * 2 - 4], fill=255)
    m = np.minimum(np.array(m.resize(q.size, Image.LANCZOS)), np.array(q.getchannel("A")))
    q.putalpha(Image.fromarray(m))
    return q


def checks():
    """The dining room's chequered floor, laid anew from the clean corner of the painted one."""
    p = np.array(crop(1, "dining", "floor")).astype(np.float32)
    f = p.shape[1] / SHEET[1]["floor"][2]
    per_x, per_y = 25.15 * f, 24.85 * f
    y0, x0 = p.shape[0] - 2.0 * per_y - 2 * f, 2.6 * f
    yy, xx = np.mgrid[0:p.shape[0], 0:p.shape[1]].astype(np.float64)
    sy, sx = y0 + np.mod(yy - y0, 2 * per_y), x0 + np.mod(xx - x0, 2 * per_x)
    a = np.stack([nd.map_coordinates(p[..., c], [sy, sx], order=1, mode="nearest") for c in range(3)], axis=2)
    low = nd.gaussian_filter(a, (per_y, per_x, 0))
    a *= (a.reshape(-1, 3).mean(axis=0) / low) ** .8
    rng = np.random.default_rng(3)                                            # no two tiles quite alike
    t = rng.uniform(.88, 1.12, (40, 40))
    a *= t[(yy / (per_y / 2)).astype(int), (xx / (per_x / 2)).astype(int)][..., None]
    return Image.fromarray(a.clip(0, 255).astype(np.uint8)).resize((R["floor"][2], R["floor"][3]), Image.LANCZOS)


def match(P, room):
    """The brightness of the pictures from V11, and half of their colour; the walls' own light and dark stay."""
    want = np.array(LIGHT[room])
    for i in range(4):
        have = mean_light(P)
        g = (want / have)
        g = g ** .5 * (want.mean() / have.mean()) ** .5 if i == 0 else np.full(3, want.mean() / have.mean())
        for k in P:
            a = np.array(P[k]).astype(np.float64)
            a[..., :3] = paint(light(a) * g)
            P[k] = Image.fromarray(a.astype(np.uint8))


def pack(P):
    """One layer: every part with a border that repeats its own edge, so that smaller copies (mipmaps) never mix two parts."""
    out, rects, y = Image.new("RGBA", (W, H)), {}, EDGE
    for row in PLACE:
        x, tall = EDGE, 0
        for k in row:
            w, h = int(R[k][2] * SCALE), int(R[k][3] * SCALE)
            if k in "TAB":                                                   # see-through: the colour runs on under the clear part, or edges go dark
                a = np.array(P[k]).astype(np.float32)
                al = a[..., 3:] / 255
                q = np.dstack([a[..., :3] * al, a[..., 3:]])
                q = np.dstack([np.array(Image.fromarray(q[..., c]).resize((w, h), Image.LANCZOS)) for c in range(4)])
                al = q[..., 3:].clip(0, 255) / 255
                rgb = np.where(al > .02, q[..., :3] / np.maximum(al, .02), 0).clip(0, 255)
                _, (iy, ix) = nd.distance_transform_edt(al[..., 0] < .5, return_indices=True)
                if (al > .5).any():
                    rgb = np.where(al >= .5, rgb, nd.gaussian_filter(rgb[iy, ix], (1, 1, 0)))
                a = np.dstack([rgb, al * 255]).clip(0, 255).astype(np.uint8)
            else:
                a = np.array(P[k].convert("RGBA").resize((w, h), Image.LANCZOS).filter(ImageFilter.UnsharpMask(1.0, 45, 2)))
                a[..., 3] = 255
            a = np.pad(a, ((EDGE, EDGE), (EDGE, EDGE), (0, 0)), mode="edge")
            out.paste(Image.fromarray(a), (x - EDGE, y - EDGE))
            rects[k] = [round(x / W, 6), round(y / H, 6), round(w / W, 6), round(h / H, 6)]
            x += w + EDGE * 2
            tall = max(tall, h)
        assert x - EDGE <= W + EDGE, (row, x)
        y += tall + EDGE * 2
    assert y - EDGE <= H, y
    return out, rects


if __name__ == "__main__":
    layers, tall = [], Image.new("RGBA", (W, H * len(ROOMS) * 2))
    for r in ROOMS:
        for v in (0, 1):
            P, D = build(r, v)
            l, rects = pack(P)
            tall.paste(l, (0, H * len(layers)))
            layers.append(l)
            m = mean_light(P)
            far = np.array(V11["far"][r]) * m / np.array(LIGHT[r]) * (.85 if r == "fisher" else 1)
            print(r, v + 1, "A %(A)s B %(B)s T %(T)s" % D, "light", m.round(3).tolist(), "before", np.round(LIGHT[r], 3).tolist(), "far", far.round(2).tolist(), "(these go into data/window_lights.json)")
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    tall.save(OUT, quality=90, method=5, exact=True)
    print("rects", json.dumps(rects), os.path.getsize(OUT) // 1024, "KB")
    if "--sheet" in sys.argv:
        s = Image.new("RGB", (1600, 2400), (90, 90, 140))
        for i, l in enumerate(layers):
            q = l.resize((800, 400), Image.LANCZOS)
            s.paste(q, ((i % 2) * 800, (i // 2) * 400), q)
        s.save(sys.argv[sys.argv.index("--sheet") + 1], quality=90)
