#!/usr/bin/env python3
"""V5 (26 Dec 2026): makes godot/textures/cloud_shadow.png, the picture the shadows of the clouds are cut from (shaders/cloud_shadow.gdshader).

A square of soft grey hills that runs on without a seam at every edge. One wave of it is a bit more than a quarter of the square: with data/look.json v5
(a square of 1500 m) that gives patches of 150 to 400 m. Every grey is equally common, so the numbers in the data say what they seem to say.
Run from the root of the checkout: python3 tools/clouds/make_cloud_shadow.py [seed]
"""
import sys
import numpy as np
from PIL import Image

N = 256
WAVES = 3.4        # waves to a square
seed = int(sys.argv[1]) if len(sys.argv) > 1 else 11
rng = np.random.default_rng(seed)
f = np.fft.fftfreq(N) * N
r = np.hypot(*np.meshgrid(f, f))
# most of it in waves of one size, less and less in smaller ones (they make the edges uneven), nothing in very large ones; dies out well before one dot
power = np.where(r < WAVES, (r / WAVES) ** 3, (np.maximum(r, 1e-6) / WAVES) ** -4.4) * np.exp(-(r / 20.0) ** 2)
power[0, 0] = 0.0
field = np.fft.ifft2(np.fft.fft2(rng.standard_normal((N, N))) * power).real
rank = np.empty(N * N)
rank[np.argsort(field, axis=None)] = np.linspace(0.0, 255.0, N * N)
Image.fromarray(np.round(rank.reshape(N, N)).astype(np.uint8), "L").save("godot/textures/cloud_shadow.png", optimize=True)
