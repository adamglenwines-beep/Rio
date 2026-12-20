#!/usr/bin/env python3
"""Piazza look run, PL3 (20 Dec 2026): the two piazza floors, from free photo-scanned sets.

Downloads two CC0 texture sets from Poly Haven (polyhaven.com, licence CC0: free for any use, no credit
needed; credited anyway in CREDITS.md) and writes, for each floor, three pictures into
godot/textures/paving/:

  <floor>_c.jpg   colour
  <floor>_n.jpg   bumps (a normal map, OpenGL y)
  <floor>_m.png   a packed map made here: red = height (white = stone tops, black = joints),
                  green = a random grey for each separate stone (so the game can tint one stone
                  differently from the next), blue = how much of a joint the spot is (1 = joint).

slabs   = "Monastery Stone Floor" by Amal Kumar: large uneven flat stones, 1.8 m to a tile.
cobbles = "Cobblestone Floor 08" by Rob Tuytel: small rounded setts, 2 m to a tile.

The stones are found from the height picture: anything clearly lower than its neighbourhood is a joint,
each connected patch that is left is one stone. The picture is wrapped before this is done, so the map
tiles like the photographs do.

Run:  python3 tools/paving/make_paving.py        (needs Pillow, numpy, scipy; about 10 seconds)
"""
import os, sys, urllib.request
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "godot", "textures", "paving")
CACHE = os.path.join(HERE, "_download")
SETS = {
    # floor: (Poly Haven id, joint depth below the neighbourhood, neighbourhood in pixels, smallest stone in pixels,
    #         how far each stone is shrunk before the stones are counted, so two that touch through a gap in a joint come apart)
    "slabs": ("monastery_stone_floor", 0.03, 24, 160, 7),
    "cobbles": ("cobblestone_floor_08", 0.07, 22, 120, 2),
}
URL = "https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/{id}/{id}_{map}_1k.jpg"


def fetch(pid, which):
    os.makedirs(CACHE, exist_ok=True)
    path = os.path.join(CACHE, "%s_%s.jpg" % (pid, which))
    if not os.path.exists(path):
        urllib.request.urlretrieve(URL.format(id=pid, map=which), path)
    return Image.open(path)


def make(floor, pid, drop, hood, smallest, shrink):
    col = fetch(pid, "diff").convert("RGB")
    nrm = fetch(pid, "nor_gl").convert("RGB")
    h = np.asarray(fetch(pid, "disp").convert("L")).astype(np.float32) / 255.0
    n = h.shape[0]
    pad = 160
    hw = np.pad(h, pad, mode="wrap")
    smooth = ndi.gaussian_filter(hw, 1.5)
    local = ndi.gaussian_filter(hw, hood)
    low = local - smooth                       # how far below its neighbourhood
    joint = np.clip(low / drop, 0.0, 1.0)
    stone = joint < 0.5
    stone = ndi.binary_erosion(stone, iterations=shrink)
    labels, count = ndi.label(stone)
    sizes = ndi.sum(stone, labels, index=np.arange(1, count + 1))
    for i, sz in enumerate(sizes):             # crumbs are part of the joint
        if sz < smallest:
            labels[labels == i + 1] = 0
    # every spot takes the number of its nearest stone, so a joint is shared out between its neighbours
    idx = ndi.distance_transform_edt(labels == 0, return_distances=False, return_indices=True)
    near = labels[idx[0], idx[1]]
    # one grey for each stone, from where its middle lies in the tile (so the wrapped copies agree)
    cents = ndi.center_of_mass(np.ones_like(near), near, index=np.arange(1, count + 1))
    grey = np.zeros(count + 1, dtype=np.float32)
    for i, c in enumerate(cents):
        if np.isnan(c[0]):
            continue
        cy = int(round(c[0] - pad)) % n
        cx = int(round(c[1] - pad)) % n
        rng = np.random.default_rng((cy // 6) * 7919 + (cx // 6) * 104729 + 13)
        grey[i + 1] = rng.random()
    ids = grey[near]
    cut = slice(pad, pad + n)
    hgt = h
    hgt = (hgt - hgt.min()) / max(1e-6, hgt.max() - hgt.min())
    packed = np.dstack([hgt, ids[cut, cut], ndi.gaussian_filter(joint, 1.0)[cut, cut]])
    os.makedirs(OUT, exist_ok=True)
    col.save(os.path.join(OUT, floor + "_c.jpg"), quality=90)
    nrm.save(os.path.join(OUT, floor + "_n.jpg"), quality=90)
    Image.fromarray((np.clip(packed, 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, floor + "_m.png"), optimize=True)
    a = np.asarray(col).astype(np.float32) / 255.0
    lin = np.where(a <= 0.04045, a / 12.92, ((a + 0.055) / 1.055) ** 2.4)
    kept = len(np.unique(near[cut, cut]))
    print("%s: %d stones in the tile, joints %.0f%% of it, mean colour (linear) %s" % (
        floor, kept, 100.0 * float((packed[:, :, 2] > 0.5).mean()), [round(float(x), 3) for x in lin.reshape(-1, 3).mean(0)]))


if __name__ == "__main__":
    for floor, (pid, drop, hood, smallest, shrink) in SETS.items():
        make(floor, pid, drop, hood, smallest, shrink)
