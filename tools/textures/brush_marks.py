#!/usr/bin/env python3
"""BRUSH1 (30 Dec 2026): bakes the brush marks of the painted walls into one small picture, godot/textures/brush_marks.png. Made from nothing: a broad
lime brush lays some 450 strokes over each other, all roughly the same way; the shader (shaders/brush.gdshaderinc) turns the picture for every house
and lays it twice, criss-cross.

    python3 tools/textures/brush_marks.py            writes the picture and says how steep it is
    python3 tools/textures/set_imports.py            then: how Godot packs it (kind "plain_exact" in data/pictures.json); then open the project once

The picture repeats without a seam. Across the picture = along the stroke. Red and green: how steep the lime lies along and across the stroke
(0.5 = flat; the whole range is 2 x RANGE). Blue: how thick it lies (0.5 = the average). NOT a normal map: its smaller copies are plain averages, so
that it goes flat by itself with distance, as a wall does.
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, gaussian_filter1d

LONG, WIDE = 6.0, 2.4                  # metres one picture covers, along and across the strokes (data/brush.json has the same two numbers)
W, H = 512, 1024                       # dots
RANGE = 0.25                           # the steepest slope the picture can hold (data/brush.json: steep)
STROKES = 450
RELIEF = 0.048                         # how steep the strokes are across, on average (root mean square)
UNEVEN = 0.028                         # and the wall under them
OUT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "godot", "textures", "brush_marks.png"))


def main():
    rng = np.random.default_rng(1912)
    dx, dy = LONG / W, WIDE / H
    lime = np.zeros((H, W))
    for _ in range(STROKES):
        length = rng.uniform(0.7, 2.0)
        width = rng.uniform(0.075, 0.16)
        turn = rng.normal(0.0, 0.085)                                    # radians: no two strokes quite alike
        bend = rng.normal(0.0, 0.035)
        cx, cy = rng.uniform(0, LONG), rng.uniform(0, WIDE)
        hx = int((length * 0.62) / dx) + 2
        hy = int((width * 0.7 + abs(turn) * length * 0.6 + abs(bend) * length) / dy) + 2
        ix = np.arange(int(cx / dx) - hx, int(cx / dx) + hx)
        iy = np.arange(int(cy / dy) - hy, int(cy / dy) + hy)
        x = (ix + 0.5) * dx - cx
        y = ((iy + 0.5) * dy - cy)[:, None]
        s = x[None, :] / (length * 0.5)                                  # -1 .. 1 along the stroke
        t = (y - turn * x[None, :] - bend * length * (s * s - 0.33)) / (width * 0.5)      # -1 .. 1 across it
        # the bristles: ridges that run the whole stroke, coarse and fine
        n = 256
        hair = rng.normal(size=n)
        hair = sum(gaussian_filter1d(hair, g) / gaussian_filter1d(hair, g).std() * k for g, k in ((3.0, 0.22), (8.0, 0.60), (20.0, 1.0), (42.0, 0.8)))
        look = np.interp(np.clip((t * 0.5 + 0.5) * (n - 1), 0, n - 1), np.arange(n), hair)
        ragged = np.interp(np.clip((t * 0.5 + 0.5) * (n - 1), 0, n - 1), np.arange(n), np.roll(hair, 91))
        rim = np.exp(-((np.abs(t) - 0.86) / 0.13) ** 2)                  # lime pushed out to both sides
        full = 1.0 - 0.45 * (s * 0.5 + 0.5)                              # the brush gives less and less
        a = np.clip((1.02 - np.abs(t)) / 0.12, 0, 1) * np.clip((0.88 + ragged * 0.07 - np.abs(s)) / 0.16, 0, 1)
        a = a * a * (3 - 2 * a) * rng.uniform(0.6, 0.95)
        new = full * (0.9 + 0.42 * look + 0.5 * rim) + rng.normal(0.0, 0.5)
        at = np.ix_(iy % H, ix % W)
        lime[at] = lime[at] * (1 - a) + new * a
    lime = gaussian_filter(lime, (1.1, 0.6), mode="wrap")
    lime -= lime.mean()
    slope = lambda h: ((np.roll(h, -1, 1) - np.roll(h, 1, 1)) / (2 * dx), (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / (2 * dy))
    lime *= RELIEF / slope(lime)[1].std()                                # now in metres
    wall = np.zeros((H, W))
    for size, k in ((0.10, 1.0), (0.24, 1.6)):                           # the wall itself, not quite even: soft waves of 0.4 to 1.5 m
        w = gaussian_filter(rng.normal(size=(H, W)), (size / dy, size / dx), mode="wrap")
        wall += w / slope(w)[1].std() * k
    wall *= UNEVEN / slope(wall)[1].std()
    gx, gy = slope(lime + wall)
    thick = lime / lime.std() * 0.17
    pic = np.stack([gx / (2 * RANGE) + 0.5, gy / (2 * RANGE) + 0.5, thick + 0.5], -1)
    pic -= pic.mean((0, 1)) - 0.5                                        # on the whole neither steep nor thick: a wall stays as light as it was
    cut = float((np.abs(pic - 0.5) > 0.5).mean())
    pic = np.floor(np.clip(pic, 0, 1) * 255 + rng.random(pic.shape)).clip(0, 255).astype(np.uint8)      # (a breath of grain hides the steps of 8 bits)
    Image.fromarray(pic).save(OUT, optimize=True)
    print("%s: %d x %d, %.0f kB; slopes along %.3f, across %.3f; thickest over thinnest %.1f mm; %.2f%% cut off; average %s" % (
        os.path.basename(OUT), W, H, os.path.getsize(OUT) / 1000, gx.std(), gy.std(), (lime.max() - lime.min()) * 1000, cut * 100, (pic.mean((0, 1)) / 255).round(4)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
