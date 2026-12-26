#!/usr/bin/env python3
"""V11 (26 Dec 2026): the pictures of the six rooms behind lit windows.

Takes the six pictures of the mock-up (docs/mockups/windows-at-night/atlas_*.webp, made for this game by us; atlas.json says where the walls, floor,
ceiling and the three see-through layers of furniture lie), mends what was wrong in them, takes out what is too modern for about 1700 to 1850, and
packs them with wide borders into one picture of six layers, one below the other: godot/textures/windows/rooms.webp (Godot reads it as a "2D array").
Run from the root of the repo:  python3 tools/windows/make_rooms.py [--sheet FILE]     (--sheet: a small picture of all six, to look at)

What is changed, room by room:
  all       the walls' black notches at the edges are filled from beside them
  osteria   the black hole in the left wall's corner is panelling again; the enamel lamp shades are the kitchen's hanging lantern
  dining    the enamel shade is a lantern
  fisher    the enamel shade is a lantern
  bedroom   under the bed there is a dark floor instead of a hole; a crucifix hangs over the bed instead of the blue picture
  parlour   gramophone, armchairs and the standing lamp are gone: an oil lamp on the chest, and the kitchen's table and chairs; the desk lamp's
            green shade is an oil flame; the armchairs' shadows and a black strip on the left wall are plain wall
"""
import json, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SRC = "docs/mockups/windows-at-night/"
OUT = "godot/textures/windows/rooms.webp"
META = json.load(open(SRC + "atlas.json"))
R = META["rect"]
ROOMS = ["kitchen", "osteria", "dining", "fisher", "bedroom", "parlour"]     # the order of the layers: data/window_lights.json has the same
W, H, SCALE, EDGE = 2048, 1024, 0.66, 24                                     # size of a layer, how much smaller the pictures get, width of the border
PLACE = [["back", "left", "right", "A"], ["floor", "T", "ceil", "B"]]


def part(im, k):
    x, y, w, h = R[k]
    return im.crop((x, y, min(x + w, im.width), min(y + h, im.height)))


def put(im, k, p, at=(0, 0)):
    im.paste(p, (R[k][0] + at[0], R[k][1] + at[1]))


def fill_dark(im, k, below=14):
    """Notches that are quite black (nothing was painted there) take the colour of the nearest painted dot in their row."""
    a = np.array(part(im, k)).astype(np.float32)
    bad = a[..., :3].max(axis=2) < below
    if not bad.any() or bad.mean() > 0.5:
        return
    b = Image.fromarray((bad * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(9))
    bad = np.array(b) > 0
    for y in np.where(bad.any(axis=1))[0]:
        good = np.where(~bad[y])[0]
        if len(good) < 12:
            a[y] = a[y - 1] if y else a[y]
            continue
        xs = np.where(bad[y])[0]
        i = np.clip(np.searchsorted(good, xs), 0, len(good) - 1)
        j = np.clip(i - 1, 0, len(good) - 1)
        near = np.where(np.abs(good[i] - xs) < np.abs(good[j] - xs), good[i], good[j])
        a[y, xs] = a[y, near]
    soft = Image.fromarray(a.astype(np.uint8)).filter(ImageFilter.GaussianBlur(5))
    m = Image.fromarray((bad * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(3))
    p = Image.fromarray(a.astype(np.uint8))
    p.paste(soft, (0, 0), m)
    put(im, k, p)


def glow(p, at, size, colour):
    """A soft pool of warm light on a wall."""
    g = Image.new("L", p.size, 0)
    ImageDraw.Draw(g).ellipse([at[0] - size, at[1] - size, at[0] + size, at[1] + size], fill=130)
    g = g.filter(ImageFilter.GaussianBlur(size * 0.45))
    a, m = np.array(p).astype(np.float32), np.array(g)[..., None] / 255.0
    a[..., :3] = a[..., :3] + (255 - a[..., :3]) * m * np.array(colour, np.float32) / 255.0
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def oil_lamp(p, foot, s):
    """A brass oil lamp with a glass chimney and a flame, standing on `foot`, s dots high."""
    p = glow(p, (foot[0], foot[1] - s * 0.6), s * 1.5, (255, 190, 90))
    d = ImageDraw.Draw(p)
    x, y = foot
    d.ellipse([x - s * .22, y - s * .10, x + s * .22, y], fill=(96, 66, 28, 255))
    d.rectangle([x - s * .05, y - s * .32, x + s * .05, y - s * .05], fill=(128, 90, 38, 255))
    d.ellipse([x - s * .20, y - s * .48, x + s * .20, y - s * .24], fill=(140, 98, 40, 255))
    d.ellipse([x - s * .13, y - s * .92, x + s * .13, y - s * .44], fill=(255, 214, 140, 255))
    d.ellipse([x - s * .06, y - s * .76, x + s * .06, y - s * .48], fill=(255, 250, 225, 255))
    return p


def lantern(kitchen):
    """The kitchen's hanging lantern with its rod, cut out."""
    p = part(kitchen, "A")
    a = np.array(p)
    a[260:] = 0
    box = Image.fromarray(a).getbbox() if p.mode == "RGB" else Image.fromarray(a[..., 3]).getbbox()
    return Image.fromarray(a).crop(box), box


def clean_lamps(im, lamp, floor_of=250):
    """Every hanging lamp of this room's nearest layer becomes the lantern."""
    p = part(im, "A")
    a = np.array(p)
    cols = np.where(a[:floor_of, :, 3].max(axis=0) > 60)[0]
    if len(cols) == 0:
        return
    groups = np.split(cols, np.where(np.diff(cols) > 6)[0] + 1)
    a[:floor_of] = 0
    p = Image.fromarray(a)
    for g in groups:
        p.paste(lamp, (int((g[0] + g[-1]) / 2 - lamp.width / 2), 0))
    put(im, "A", p)


def mend(p, box):
    """Bare wall over what hung or stood in this box: each row runs from the colour left of it to the colour right of it."""
    x0, y0, x1, y1 = box
    a = np.array(p).astype(np.float32)
    l, r = a[y0:y1, x0 - 6:x0].mean(axis=1), a[y0:y1, x1:x1 + 6].mean(axis=1)
    t = np.linspace(0, 1, x1 - x0)[None, :, None]
    grain = np.random.default_rng(11).normal(0, 1.6, (y1 - y0, x1 - x0, 1))
    a[y0:y1, x0:x1] = l[:, None] * (1 - t) + r[:, None] * t + grain
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def build():
    im = {n: Image.open(SRC + "atlas_%s.webp" % n).convert("RGBA") for n in ROOMS}
    lamp, _ = lantern(im["kitchen"])
    # osteria: panelling over the hole in the left wall's corner
    p = part(im["osteria"], "left")
    w = p.width - 470
    clean = p.crop((6, 190, 6 + w, p.height)).transpose(Image.FLIP_LEFT_RIGHT)   # (the clean end of the same wall, the other way round)
    m = Image.new("L", clean.size, 0)
    ImageDraw.Draw(m).rectangle([14, 14, w, clean.height], fill=255)
    p.paste(clean, (470, 190), m.filter(ImageFilter.GaussianBlur(6)))
    put(im["osteria"], "left", p)
    for n in ["osteria", "dining", "fisher"]:
        clean_lamps(im[n], lamp)
    # bedroom: a dark floor under the bed, a crucifix over it
    p = part(im["bedroom"], "back")
    a = np.array(p).astype(np.float32)
    dark = a[..., :3].max(axis=2) < 16
    dark[:300] = False
    g = np.linspace(0.45, 1.0, p.height - 300)[:, None, None] * np.array([58, 34, 24], np.float32)
    a[300:, :, :3] = np.where(dark[300:, :, None], g, a[300:, :, :3])
    p = Image.fromarray(a.astype(np.uint8))
    p = mend(p, (258, 58, 338, 152))                                         # (the blue picture goes)
    d = ImageDraw.Draw(p)
    d.rectangle([297, 72, 304, 136], fill=(62, 38, 22, 255))
    d.rectangle([281, 90, 320, 97], fill=(62, 38, 22, 255))
    d.rectangle([299, 90, 302, 116], fill=(176, 140, 84, 255))
    put(im["bedroom"], "back", p)
    a = np.array(part(im["bedroom"], "T")).astype(np.float32)                # the head of the bed seen from above was a hole: two pillows on linen
    hole = (a[..., 3] > 128) & (a[..., :3].max(axis=2) < 24)
    hole[200:] = False
    ys, xs = np.where(hole)
    a[hole, :3] = (176, 160, 138)
    p = Image.fromarray(a.astype(np.uint8))
    d = ImageDraw.Draw(p)
    x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
    for q in [(x0 + 6, (x0 + x1) // 2 - 4), ((x0 + x1) // 2 + 4, x1 - 6)]:
        d.rounded_rectangle([q[0], y0 + 6, q[1], y1 - 2], 9, fill=(222, 206, 180, 255), outline=(150, 132, 110, 255))
    put(im["bedroom"], "T", p)
    # parlour: the kitchen's table and chairs; an oil lamp for the gramophone and for the desk lamp
    for k in ["A", "B", "T"]:
        p = part(im["kitchen"], k)
        if k == "B":                                                         # (without the kitchen's strings of onions)
            p.paste((0, 0, 0, 0), (0, 0, p.width, 230))
        put(im["parlour"], k, p)
    p = part(im["parlour"], "back")
    p = mend(p, (384, 214, 508, 303))
    p = oil_lamp(p, (450, 306), 78)
    put(im["parlour"], "back", p)
    p = part(im["parlour"], "left")                                          # the armchairs' shadows, and the dark strip at the far end
    p = mend(p, (255, 250, 550, p.height))
    a = np.array(p)
    a[:, 606:] = a[:, 606 - (p.width - 606):606][:, ::-1]
    put(im["parlour"], "left", Image.fromarray(a))
    p = part(im["parlour"], "right")
    p = mend(p, (268, 226, 338, 301))
    p = oil_lamp(p, (302, 303), 74)
    put(im["parlour"], "right", p)
    for n in ROOMS:
        for k in ["back", "left", "right", "floor", "ceil"]:
            fill_dark(im[n], k, 14 if k != "back" else 5)
    return im


def pack(im):
    """One layer: every part with a border that repeats its own edge, so that smaller copies (mipmaps) never mix two parts."""
    out, rects, y = Image.new("RGBA", (W, H)), {}, EDGE
    for row in PLACE:
        x, tall = EDGE, 0
        for k in row:
            p = part(im, k)
            w, h = int(R[k][2] * SCALE), int(R[k][3] * SCALE)
            a = np.array(p.resize((w, h), Image.LANCZOS))
            if k in "TAB":                                                   # see-through: the colour runs on under the clear part, or edges go dark
                a[a[..., 3] < 8] = 0
                rgb, al = a[..., :3].astype(np.float32), a[..., 3:].astype(np.float32) / 255
                num, den = Image.fromarray((rgb * al).astype(np.uint8)), Image.fromarray((al[..., 0] * 255).astype(np.uint8))
                nb = np.array(num.filter(ImageFilter.BoxBlur(14))).astype(np.float32)
                db = np.array(den.filter(ImageFilter.BoxBlur(14))).astype(np.float32)[..., None] / 255
                spread = np.where(db > .004, nb / np.maximum(db, .004), 60.0).clip(0, 255)
                a[..., :3] = np.where(al > .5, rgb, spread)
            a = np.pad(a, ((EDGE, EDGE), (EDGE, EDGE), (0, 0)), mode="edge")
            if k not in "TAB":
                a[..., 3] = 255
            out.paste(Image.fromarray(a), (x - EDGE, y - EDGE))
            rects[k] = [round(x / W, 6), round(y / H, 6), round(w / W, 6), round(h / H, 6)]
            x += w + EDGE * 2
            tall = max(tall, h)
        assert x - EDGE <= W + EDGE, (row, x)
        y += tall + EDGE * 2
    assert y - EDGE <= H, y
    return out, rects


if __name__ == "__main__":
    im = build()
    layers = [pack(im[n]) for n in ROOMS]
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    tall = Image.new("RGBA", (W, H * len(layers)))
    for i, (l, _) in enumerate(layers):
        tall.paste(l, (0, H * i))
    tall.save(OUT, quality=90, method=5, exact=True)
    print("rects", json.dumps(layers[0][1]))
    print("dots a metre", META["px"] * SCALE, "room", [META["rooms"][n] for n in ["kitchen"]], os.path.getsize(OUT) // 1024, "KB")
    for i, n in enumerate(ROOMS):                                            # the middle colour of each room as light, for windows far away
        a = np.array(part(im[n], "back").convert("RGB")).astype(np.float64) / 255
        b = np.array(part(im[n], "floor").convert("RGB")).astype(np.float64) / 255
        lin = lambda q: (lambda e: np.minimum(e ** 2.2, .95))(q)
        h = lambda q: (lambda c: (c / .8) / (1 - c))(lin(q)).reshape(-1, 3).mean(axis=0)
        print(n, "avg", [round(float(v), 3) for v in h(a) * .6 + h(b) * .4])
    if "--sheet" in sys.argv:
        s = Image.new("RGB", (1400, 1050), (90, 90, 120))
        for i, (l, _) in enumerate(layers):
            q = l.resize((700, 350))
            s.paste(q, ((i % 2) * 700, (i // 2) * 350), q)
        s.save(sys.argv[sys.argv.index("--sheet") + 1], quality=88)
