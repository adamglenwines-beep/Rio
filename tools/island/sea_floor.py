"""The sea floor round an island (ocean run W1, claude/ocean-run-plan.md). Used by make_island.py and
make_island2.py when the source file has a "sea_floor" block; without one they keep the old gentle
4 m shelf. Only the sea changes: every spot on land keeps its height, so towns, lanes and terraces
are not touched, and the coastline stays where it was.

Ligurian coasts drop steeply and the water is very clear, so the shape is (numbers in the source
file, metres):
  - a shelf a few metres wide (shelf_width, wider in the coves by cove_shelf, narrower under the
    west cliffs by cliff_narrow) sloping down to shelf_depth;
  - then a quick drop over drop_width metres to the deep floor, which wanders between deep_min and
    deep_max;
  - rocky lumps on the floor (lumps, lump_size), never higher than lump_top under the surface and
    never right at the water's edge, so no new rocks break the surface and the coast is unchanged;
  - far out (from flat_from metres off the coast) the floor settles on the island's `sea_depth`, the
    depth of the one flat sea bed the game lays under the whole sea.
The noise has its own seed (seed + 101), so the land's noise is drawn exactly as before.

The island's own grid ends only a few metres past its tips, so the floor is worked out over a wider
square: the grid plus `margin` metres of sea all round (the same margin as sea.json -> shore_margin,
which the game's shore map covers). apply() writes the inner part into the height grid and returns
the whole square sampled at the middle of each 1 m square, which the game reads as its depth map
(godot/data/islands/<name>_floor.bin, half floats, row = z)."""
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage


def sm(e0, e1, v):
    t = np.clip((v - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def floor(src, X, Z, sd, beach, side):
    F = src["sea_floor"]
    bed = float(src["sea_depth"])
    rng = np.random.default_rng(int(src["noise"]["seed"]) + 101)

    def noise(scale):
        f = ndimage.gaussian_filter(rng.standard_normal(X.shape), scale)
        return f / (f.std() + 1e-9)                                        # about -2..2, mostly -1..1

    n_shelf = np.clip(noise(F["wander_size"]) * 0.5, -1, 1)               # how wide the shelf is here
    n_deep = np.clip(noise(F["wander_size"] * 2.0) * 0.5 + 0.5, 0, 1)     # how deep the floor is here
    n_drop = np.clip(noise(F["wander_size"] * 0.7) * 0.5, -1, 1)
    cove = np.clip(ndimage.gaussian_filter(beach, 3) * 1.6, 0, 1)
    cliff = np.clip(side, 0, 1)
    d = np.maximum(-sd, 0.0)                                               # metres out from the coast

    sw = F["shelf_width"] * (1 + 0.5 * n_shelf) * (1 - F["cliff_narrow"] * cliff) + F["cove_shelf"] * cove
    sd_ = F["shelf_depth"] * (1 + 0.15 * n_shelf)
    dw = F["drop_width"] * (1 + 0.35 * n_drop) * (1 - 0.4 * cliff) + F["cove_drop"] * cove
    deep = F["deep_min"] + (F["deep_max"] - F["deep_min"]) * n_deep
    shelf = sd_ * (1 - (1 - np.clip(d / np.maximum(sw, 0.5), 0, 1)) ** 1.6)
    depth = shelf + (deep - sd_) * sm(0, 1, (d - sw) / np.maximum(dw, 1.0))

    # rocky lumps: knobbly mounds standing up from the floor
    rough = noise(F["lump_size"]) * 0.65 + noise(F["lump_size"] * 0.4) * 0.35
    lump = np.maximum(rough - 0.55, 0) * F["lumps"] * (1 - 0.6 * cove)
    lump *= sm(F["lump_from"], F["lump_from"] + 4, d)
    lumped = depth - lump
    top = np.minimum(depth, F["lump_top"])                                 # never above lump_top under the surface
    depth = np.maximum(lumped, top)

    # far out, settle on the flat sea bed the game lays under the whole sea
    far = sm(F["flat_from"], F["flat_from"] + F["flat_width"], d)
    depth = depth * (1 - far) + bed * far
    depth = np.where(far >= 0.999, bed, depth)

    # SEA1 (roofs and shadows run, 17 Dec 2026; first tried on test/cala-sea): wider, gentler shallows round chosen spots
    # (source: sea_floor -> shelf_spots). Inside `full` metres of `at` the floor is never deeper than
    # edge + (bed - edge) x (d / reach) ^ power, d metres out from the coast: a long slope with no hard line. It fades back
    # to the floor above by `fade` metres. Only the sea changes: land (d = 0) keeps its height, so the coast stays put.
    for sp in F.get("shelf_spots", []):
        ax, az = sp["at"]
        r = np.hypot(X - ax, Z - az)
        w = 1.0 - sm(sp["full"], sp["fade"], r)
        g = sp["edge"] + (bed - sp["edge"]) * np.clip(d / sp["reach"], 0, 1) ** sp["power"]
        depth = np.where(d > 0, depth * (1 - w) + np.minimum(depth, g) * w, depth)
    return -depth


def apply(src, h, sd, beach_fn, side, half, cell, outline, ss):
    """h: the finished heights (land final; sea to be replaced). beach_fn(X, Z): the coves' beach
    weight on any grid. Returns (new h, the depth map's heights as float16, its size)."""
    F = src["sea_floor"]
    M = int(F["margin"])
    assert abs(cell - 1.0) < 1e-6, "the depth map assumes 1 m squares"
    He = half + M
    ne = int(round(2 * He / cell)) + 1
    xs = np.linspace(-He, He, ne)
    Xe, Ze = np.meshgrid(xs, xs)
    img = Image.new("L", (ne * ss, ne * ss), 0)
    ImageDraw.Draw(img).polygon([((x + He) / cell * ss + ss / 2, (z + He) / cell * ss + ss / 2) for x, z in outline], fill=255)
    land_hi = np.asarray(img) > 127
    sd_hi = ndimage.distance_transform_edt(land_hi) - ndimage.distance_transform_edt(~land_hi)
    sd_e = sd_hi[ss // 2::ss, ss // 2::ss][:ne, :ne] * cell / ss
    side_e = np.pad(side, M, mode="edge")
    f = floor(src, Xe, Ze, sd_e, beach_fn(Xe, Ze), side_e)
    n = h.shape[0]
    inner = f[M:M + n, M:M + n]
    h2 = np.where(sd > 0, h, np.minimum(inner, -0.02))
    f[M:M + n, M:M + n] = h2
    mid = 0.25 * (f[:-1, :-1] + f[1:, :-1] + f[:-1, 1:] + f[1:, 1:])
    return h2, mid.astype("<f2"), mid.shape[0]
