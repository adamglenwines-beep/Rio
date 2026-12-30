"""make_town_ground.py: ground to build on with the real lie of the land of a real town (CT1, 30 Dec 2026).
    python3 tools/island/make_town_ground.py tools/island/vernazza_source.json
Takes real heights (a small picture of whole metres, see the source file's _about and tools/island/VERNAZZA.md), cuts a piece
out of the coast and makes it stand in the sea as an island: the front, towards the sea, is the real one; the back, where the real
land goes on, falls into the sea over an invented face of rock, and the open end of the valley is closed by an invented saddle.
Writes the same files as the other makers: godot/data/islands/<name>.bin (three float32 grids: height, how terraced (none),
metres to the coast, + on land), <name>_floor.bin (the depth map) and docs/progress/island-<name>-map.png.
--try: only prints and draws the preview into the folder named after it, and writes <name>.bin there."""
import json, os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
import sea_floor

src = json.load(open(sys.argv[1]))
here = os.path.dirname(os.path.abspath(sys.argv[1]))
half = int(src["half"]); cell = float(src["cell"]); SS = 4
M = int(src["sea_floor"]["margin"]); He = half + M
sm = lambda e0, e1, v: (lambda t: t * t * (3 - 2 * t))(np.clip((v - e0) / (e1 - e0), 0, 1))
rng = np.random.default_rng(src["noise"]["seed"])


def grid(step):                                                             # the square with its rim of sea, a point every `step` m
    xs = np.arange(int(round(2 * He / step)) + 1) * step - He
    return np.meshgrid(xs, xs)


def noise(shape, step, scales):
    out = np.zeros(shape)
    for s, a in scales:
        f = ndimage.gaussian_filter(rng.standard_normal(shape), s / step); out += a * f / f.std()
    return out


# ---- the real heights, at any spot of the game's square
R = src["real"]; S = src["scale"]
A = np.asarray(Image.open(os.path.join(here, R["heights"]))).astype(float)
A = ndimage.gaussian_filter(A, src["soften"])


def real(X, Z):
    east = R["middle"][0] + X * S["ground"]; north = R["middle"][1] - Z * S["ground"]
    return ndimage.map_coordinates(A, [(R["north"] - north) / R["square"] - 0.5, (east - R["west"]) / R["square"] - 0.5], order=3, mode="nearest")


# ---- where there is land: the real coast (half a metre up in the real heights) inside the cut; worked out four times finer than the grid
fine = cell / SS
Xf, Zf = grid(fine)
img = Image.new("L", Xf.shape[::-1], 0)
ImageDraw.Draw(img).polygon([((x + He) / fine, (z + He) / fine) for x, z in src["cut"]], fill=255)
inside = np.asarray(img) > 127
B = src["back"]
d_cut = (ndimage.distance_transform_edt(inside) - ndimage.distance_transform_edt(~inside)) * fine
d_cut = d_cut - B["wander"] * (0.5 + 0.5 * np.clip(noise(Xf.shape, fine, [(17, 0.8), (7, 0.45), (3, 0.2)]), -1.6, 1.6))      # metres in from the cut's own coast
land = (real(Xf, Zf) > 0.5) & (d_cut > 0)
lab, k = ndimage.label(land)
land = lab == 1 + int(np.argmax(ndimage.sum(land, lab, range(1, k + 1))))    # one piece: the skerries off the coast are left out
land = ndimage.binary_fill_holes(land)
land = ndimage.gaussian_filter(land.astype(float), 1.2 / fine) > 0.5
sd_f = (ndimage.distance_transform_edt(land) - ndimage.distance_transform_edt(~land)) * fine
X, Z = grid(cell)
sd = sd_f[::SS, ::SS]; d_cut = ndimage.gaussian_filter(d_cut, 1.0 / fine)[::SS, ::SS]; dc = np.maximum(sd, 0)

# ---- the ground
h = np.maximum(real(X, Z), 0.3) * S["height"]
# the open end of the valley: a saddle some way in from the back
r = B["soft"]
smax = lambda a, b: 0.5 * (a + b + np.sqrt((a - b) ** 2 + r * r)) - 0.5 * r * np.exp(-np.abs(a - b) / r)
smin = lambda a, b: -smax(-a, -b)
if "back_side" in src:
    saddle = B["saddle"] * np.exp(-((d_cut - B["saddle_at"]) / B["saddle_wide"]) ** 2) * (1 + 0.10 * noise(X.shape, cell, [(11, 1.0), (5, 0.5)]))
    back = np.array(src["back_side"], float)                                     # only on the back: a soft mask along the cut's land side
    bi = Image.new("L", X.shape[::-1], 0)
    ImageDraw.Draw(bi).polygon([((x + He) / cell, (z + He) / cell) for x, z in back], fill=255)
    on_back = ndimage.gaussian_filter((np.asarray(bi) > 127).astype(float), 8 / cell)
    h = np.where(on_back > 0.01, h * (1 - on_back) + smax(h, saddle) * on_back, h)
for q in src.get("rims", []):                                               # CT2: the same, gentler, for a valley that ends higher up: a low rim at its open end. round: where; high, at, wide as the saddle's
    bi = Image.new("L", X.shape[::-1], 0)
    ImageDraw.Draw(bi).polygon([((x + He) / cell, (z + He) / cell) for x, z in q["round"]], fill=255)
    on = ndimage.gaussian_filter((np.asarray(bi) > 127).astype(float), 8 / cell)
    also = q["high"] * np.exp(-((d_cut - q["at"]) / q["wide"]) ** 2) * (1 + 0.03 * noise(X.shape, cell, [(11, 1.0), (5, 0.5)]))
    h = np.where(on > 0.01, h * (1 - on) + smax(h, also) * on, h)
uneven = B["uneven"] * sm(0, 25, d_cut) * noise(X.shape, cell, [(12, 1.0), (5, 0.5)])                # (gullies and ribs in the face, not lumps on the hill above it)
up = B["rise"] * np.maximum(d_cut, 0)
if "ledge" in B:                                                             # CT2: a high face stands in steps: a sheer piece, then a ledge that slopes; the ledges rise and fall along the coast and are missing here and there
    L = B["ledge"]
    at = up + L["wander"] * noise(X.shape, cell, [(26, 1.0), (9, 0.4)])
    share = np.mod(at / L["every"], 1.0); deep = L["deep"] * sm(-0.9, 0.5, noise(X.shape, cell, [(22, 1.0)]))
    up = up + deep * L["every"] * (sm(0.0, 1.0, share) - share) * sm(0, 6, up)
face = B["foot"] + up + uneven + 0.8 * noise(X.shape, cell, [(3, 1.0)])
h = smin(h, np.maximum(face, 0.6))
# the springs: a little levelling, so a well and its piazza fit
for x, z in src["springs"]:
    w = np.exp(-(np.hypot(X - x, Z - z) / src["spring_pad"]) ** 4)
    at = float(ndimage.map_coordinates(h, [[(z + He) / cell], [(x + He) / cell]], order=1)[0])
    h = h * (1 - w) + (at + (h - at) * 0.3) * w
# the harbour's shore: low, so that boats can be drawn up and a quay lies at the height of its lane
H = src["harbour"]
beach = np.zeros(X.shape)
for x, z, rad in H["spots"]:
    beach = np.maximum(beach, 1 - sm(0.7 * rad, 1.15 * rad, np.hypot(X - x, Z - z)))
w = beach * (1 - sm(0.45 * H["beach_wide"], 1.6 * H["beach_wide"], dc))
h = h * (1 - w) + np.minimum(h, H["beach_low"] + H["beach_rise"] * dc) * w
# CT2: a slip: a small beach and from it a way cut up through the edge of the rock to the street behind, so the ground is no higher there than: `low` + `rise` a metre
# in from the water for the first `beach` metres (boats lie there), then `ramp` a metre along the line; within half of `wide` of the line, and up its banks `bank` a metre
for q in H.get("slips", []):
    off = np.full(X.shape, 1e9); on = np.zeros(X.shape); gone = 0.0; P = np.array(q["line"], float)
    for a, b in zip(P[:-1], P[1:]):
        ab = b - a; long = float(np.hypot(*ab))
        t = np.clip(((X - a[0]) * ab[0] + (Z - a[1]) * ab[1]) / (long * long), 0, 1)
        o = np.hypot(X - a[0] - t * ab[0], Z - a[1] - t * ab[1])
        on = np.where(o < off, gone + t * long, on); off = np.minimum(o, off); gone += long
    on = ndimage.gaussian_filter(on, 1.5)
    ragged = 1 + 0.35 * np.clip(noise(X.shape, cell, [(5, 1.0), (2.5, 0.4)]), -1.5, 1.5) * sm(q["beach"], q["beach"] + 8, on)      # (the cut's edges are uneven, not the beach)
    off = np.maximum(off - 0.5 * q["wide"] * ragged, 0)
    most = q["low"] + q["rise"] * np.minimum(dc, q["beach"]) + q["ramp"] * np.maximum(on - q["beach"], 0) + q["bank"] * off + 0.09 * off * off      # (steeper and steeper, so it cuts no deeper into the hillside than it must)
    r = 1.0; h = np.where(off < 40, smin(h, most), h)
    beach = np.maximum(beach, 1 - sm(0, 4, off))
h = np.maximum(h, 0.05)

# ---- the sea floor (sea_floor.py, as for the other islands), and the two files
side = 1 - ndimage.gaussian_filter(beach, 6)
f = sea_floor.floor(src, X, Z, sd, beach, side)
f = np.where(sd > 0, h, np.minimum(f, -0.02))
inner = slice(int(M / cell), int(M / cell) + int(2 * half / cell) + 1)
h, sdi = f[inner, inner], sd[inner, inner]
floor_map = (0.25 * (f[:-1, :-1] + f[1:, :-1] + f[:-1, 1:] + f[1:, 1:])).astype("<f2")
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
trying = sys.argv[sys.argv.index("--try") + 1] if "--try" in sys.argv else ""
data = trying or os.path.join(root, "godot", "data", "islands")
with open(os.path.join(data, src["name"] + ".bin"), "wb") as o:
    for g in (h, np.zeros(h.shape), sdi):
        o.write(g.astype("<f4").tobytes())
with open(os.path.join(data, src["name"] + "_floor.bin"), "wb") as o:
    o.write(floor_map.tobytes())
edge = np.concatenate([sdi[0], sdi[-1], sdi[:, 0], sdi[:, -1]]).max()
print("%s: grid %d, land %d m2, highest %.1f m, nearest the land comes to the square's edge: %.0f m, deepest %.1f m" % (src["name"], h.shape[0], (sdi > 0).sum() * cell * cell, h.max(), -edge, -floor_map.min()))

# preview: shaded relief, north up
gz, gx = np.gradient(h, cell); s = np.hypot(gx, gz)
lx = np.clip(0.72 + 0.5 * (-gx * 0.6 - gz * 0.6) / np.sqrt(1 + s * s), 0.3, 1.2)[..., None]
rgb = np.array([0.62, 0.62, 0.42]) * lx
rock = sm(0.8, 1.4, s)[..., None]; rgb = rgb * (1 - rock) + np.array([0.52, 0.47, 0.42]) * lx * rock
wet = sdi <= 0; dd = np.clip(-h[wet], 0, 40); k = sm(0, 1, dd / 3.0)[:, None]; k2 = sm(3, 16, dd)[:, None]
rgb[wet] = (np.array([0.45, 0.85, 0.80]) * (1 - k) + np.array([0.12, 0.45, 0.68]) * k) * (1 - k2) + np.array([0.04, 0.14, 0.40]) * k2
for lev in range(5, 200, 5):
    e = (h >= lev) ^ ndimage.binary_erosion(h >= lev); rgb[e & ~wet] *= 0.7 if lev % 25 == 0 else 0.85
pv = Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8)).resize((h.shape[0] * 2,) * 2, Image.LANCZOS)
d = ImageDraw.Draw(pv)
for x, z in src["springs"]:
    d.ellipse([(x + half) * 2 - 4, (z + half) * 2 - 4, (x + half) * 2 + 4, (z + half) * 2 + 4], fill=(40, 120, 255), outline=(255, 255, 255))
pv.save(os.path.join(trying, src["name"] + "-map.png") if trying else os.path.join(root, "docs", "progress", "island-" + src["name"] + "-map.png"))
