#!/usr/bin/env python3
"""UI1 (28 Dec 2026): the pictures of the new cards (docs/mockups/new-cards), made from what the game has already:
  godot/ui/cards/chart.png   the sea chart of the dock card, from the islands' own ground files (data/islands/*.bin, data/sea.json)
  godot/ui/cards/land.png    the same islands in white on nothing: dims an island nobody has been to
  godot/ui/cards/pics/*.png  the game's icons without their plates (ui/icons/master), cut close and put in the middle of a square
Run it from the root of the repo: python3 tools/cards/make_art.py   (numpy and Pillow; then import the project once.)
The chart covers `rect` of data/cards.json -> chart (metres: west, north, wide, high), at PX points a metre."""
import json, os, numpy as np
from PIL import Image

G = "godot/"
OUT = G + "ui/cards/"
X0, Z0, WIDE, HIGH = json.load(open(G + "data/cards.json"))["chart"]["rect"]
W = 1840                                        # twice the card's 920
PX = W / WIDE
H = int(round(HIGH * PX))
rng = np.random.default_rng(7)


def soft(w, h, cells):
    a = Image.fromarray((rng.random((max(2, int(cells * h / w)), cells)) * 255).astype("uint8"))
    return np.asarray(a.resize((w, h), Image.BICUBIC), dtype=float) / 255 - 0.5


def mix(a, b, t):
    t = np.clip(t, 0, 1)[..., None]
    return a * (1 - t) + np.asarray(b, float) * t


sea = np.zeros((H, W, 3)) + (120, 153, 158)
sea += (soft(W, H, 9) * 14 + soft(W, H, 23) * 12 + soft(W, H, 60) * 7 + soft(W, H, 150) * 3)[..., None]
veil = np.zeros((H, W))

for e in json.load(open(G + "data/sea.json"))["islands"]:
    c = json.load(open(G + "data/islands/%s.json" % e["name"]))
    half, cell = c["half"], c["cell"]
    n = int(round(2 * half / cell)) + 1
    raw = np.fromfile(G + "data/islands/%s.bin" % e["name"], dtype="<f4").reshape(3, n, n)
    wide = int(round(2 * half * PX))
    big = lambda a: np.asarray(Image.fromarray(a.astype("f4")).resize((wide, wide), Image.BICUBIC))
    h, sd = big(raw[0]), big(raw[2])
    hs = sum(np.roll(h, (i, j), (0, 1)) for i in range(-2, 3) for j in range(-2, 3)) / 25
    gz, gx = np.gradient(hs * PX)
    sun = np.array([-0.62, 0.55, -0.56])         # from the north-west, as a map is drawn
    nn = np.sqrt(gx * gx + gz * gz + 1.6)
    light = (-gx * sun[0] + 1.265 * sun[1] - gz * sun[2]) / nn / (1.265 * sun[1] / np.sqrt(1.6))
    x, z = int(round((e["at"][0] - half - X0) * PX)), int(round((e["at"][1] - half - Z0) * PX))
    x1, z1, x2, z2 = max(0, x), max(0, z), min(W, x + wide), min(H, z + wide)
    cut = (slice(z1 - z, z2 - z), slice(x1 - x, x2 - x))
    d, L, hh = sd[cut], light[cut], np.maximum(h, 0)[cut]
    S = sea[z1:z2, x1:x2]
    S = mix(S, (214, 236, 232), 0.62 * np.exp(-np.maximum(-d, 0) / 7.0))              # the light shallows round it
    for at, dark in [(9, .16), (16, .10)]:                                            # two thin lines along the coast
        S = mix(S, (60, 88, 94), dark * np.clip(1.4 - np.abs(-d - at) * PX, 0, 1))
    land = mix(np.zeros(d.shape + (3,)) + (217, 184, 122), (196, 158, 98), hh / 60)
    land = land * np.clip(0.66 + 0.34 * np.clip(L, 0, 1.7), 0.62, 1.16)[..., None]
    land = land * (0.86 + 0.14 * np.clip(d / 5, 0, 1))[..., None]
    a = np.clip(d * PX + 0.5, 0, 1)
    S = S * (1 - a[..., None]) + land * a[..., None]
    S = mix(S, (74, 56, 34), 0.8 * np.clip(1.6 - np.abs(d) * PX, 0, 1))               # the coast itself
    sea[z1:z2, x1:x2] = S
    veil[z1:z2, x1:x2] = np.maximum(veil[z1:z2, x1:x2], np.clip(d * PX + 1.5, 0, 1))

Image.fromarray(np.clip(sea, 0, 255).astype("uint8")).save(OUT + "chart.png", optimize=True)
v = np.zeros((H // 2, W // 2, 2), "uint8"); v[..., 0] = 255
v[..., 1] = np.asarray(Image.fromarray((veil * 255).astype("uint8")).resize((W // 2, H // 2), Image.BOX))
Image.fromarray(v, "LA").save(OUT + "land.png", optimize=True)

BIG = 144
src = G + "ui/icons/master/"
more = "tools/cards/more/"                        # goods without an icon: pictures of the game's own models (model_pics.gd)
for d, f in [(src, x) for x in sorted(os.listdir(src))] + [(more, x) for x in sorted(os.listdir(more))]:
    if not f.endswith(".png"):
        continue
    im = Image.open(d + f).convert("RGBA")
    a = np.asarray(im)[..., 3]
    ys, xs = np.where(a > 90)                    # (the soft shadow may be cut a little)
    m = 5
    im = im.crop((max(0, xs.min() - m), max(0, ys.min() - m), min(im.width, xs.max() + m), min(im.height, ys.max() + m)))
    s = max(im.size); q = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    q.paste(im, ((s - im.width) // 2, (s - im.height) // 2))
    q.resize((BIG, BIG), Image.LANCZOS).save(OUT + "pics/" + f, optimize=True)
print("chart", W, H, "pictures", len(os.listdir(OUT + "pics")))
