#!/usr/bin/env python3
"""N41 (28 Dec 2026): makes godot/textures/milky_way.png, the band of the Milky Way in the night sky (shaders/sky.gdshader). Made by us, from sums alone: no photo is in it.

The picture is the band unrolled: from left to right once round the sky (the bright heart in the middle, both ends meet), from bottom to top BAND degrees to either
side of the band's middle line. It fades to black at the upper and lower edge. The separate stars are not in it: the shader draws them.
Run from the root of the checkout: python3 tools/sky/make_milky_way.py [seed]
"""
import sys
import numpy as np
from PIL import Image

W, H = 4096, 640
BAND = 28.0                                    # degrees to either side (shaders/sky.gdshader has the same number)
rng = np.random.default_rng(int(sys.argv[1]) if len(sys.argv) > 1 else 5)
fx, fy = np.meshgrid(np.fft.rfftfreq(W) * W / 360.0, np.fft.fftfreq(H) * H / (2 * BAND))      # waves to a degree


def hills(size, slope, stretch=1.0):
	"""Soft hills without a seam, about 1 high; the largest `size` degrees across, smaller ones weaker by `slope`; stretch: longer along the band."""
	r = np.hypot(fx * stretch, fy) * size
	p = np.where(r < 1.0, r ** 2, np.maximum(r, 1e-6) ** -slope)
	f = np.fft.irfft2(np.fft.rfft2(rng.standard_normal((H, W))) * p, s=(H, W))
	return (f - f.mean()) / f.std()


def ridges(size, slope, stretch=1.0):
	"""The same, folded: thin dark threads and branches (0 to 1, 1 on a thread)."""
	return np.exp(-np.abs(hills(size, slope, stretch)) * 1.7)


def step(a, b, x):
	t = np.clip((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


def bump(x, w):
	return np.exp(-(x / w) ** 2)


along, off = np.meshgrid((np.arange(W) + 0.5) / W * 360.0 - 180.0, BAND - (np.arange(H) + 0.5) / H * 2 * BAND)
b = off + hills(26, 2.4) * 1.2 + hills(6, 2.3) * 0.55                                   # nothing runs straight
heart = bump(along, 34.0)                                                             # 1 near the bright heart
# the light: a broad faint glow, the band itself, the swelling at the heart; broken up into star clouds
wide = 3.5 + 1.5 * heart
glow = 0.085 * np.exp(-np.abs(b) / 6.0) * (0.55 + 0.45 * heart)
band = np.exp(-(np.abs(b) / wide) ** 1.7) * (0.26 + 0.30 * bump(along - 38, 55) + 0.44 * heart)
swell = 1.0 * np.exp(-((along - 1.0) / 10.0) ** 2 - ((b + 1.6) / 2.9) ** 2)
clouds = np.exp(0.50 * hills(9, 2.1, 0.8) + 0.26 * hills(2.4, 1.7) + 0.10 * hills(0.4, 1.0) - 0.2)
light = glow + (band + swell) * clouds
# the dust: one long dark lane that wanders about the middle and splits the band, with branches and torn edges, and loose dark clouds beside it
lane_at = 0.9 + 0.8 * hills(38, 2.2)
lane = bump(b - lane_at, 1.15 + 0.8 * step(-1.5, 1.5, hills(14, 2.0))) * (0.35 + 0.65 * step(-110, -10, along) * step(150, 60, along))
torn = np.clip(1.0 + 0.5 * hills(6, 2.05), 0.0, 2.2)
threads = ridges(7, 1.9, 0.7) * bump(b - lane_at, 5.0)
loose = step(0.55, 1.9, hills(10, 2.1)) * bump(b - 0.5, 6.0)
dust = 2.9 * lane * torn + 0.9 * threads ** 1.4 + 1.7 * loose
dust = dust * (0.45 + 0.55 * np.exp(-np.abs(np.abs(along) - 0) / 120.0))
# colours: cream at the heart, bluer away from it; dust takes the blue first, so the edges of a lane are brown
warm = np.clip(0.92 * heart + 0.18 * hills(12, 1.8), 0.0, 1.0)[..., None]
colour = np.array([0.66, 0.78, 1.0]) * (1 - warm) + np.array([1.0, 0.80, 0.72]) * warm
rgb = light[..., None] * colour * np.exp(-dust[..., None] * np.array([0.80, 1.0, 1.16]))
# a few glowing clouds of gas, rosy or blue, near the middle line
for i in range(26):
	l, o, w = rng.normal(8, 45), rng.normal(0.3, 2.2), rng.uniform(0.15, 0.45)
	tint = np.array([1.0, 0.50, 0.66]) if rng.random() < 0.6 else np.array([0.52, 0.66, 1.0])
	d = np.hypot((along - l), b - o) / w
	rgb += (np.exp(-d ** 1.4) * rng.uniform(0.10, 0.30) * np.exp(0.5 * hills(1.6, 1.4)))[..., None] * tint
rgb *= (1.0 - step(BAND * 0.62, BAND * 0.96, np.abs(off)))[..., None]
rgb = 1.0 - np.exp(-rgb / 1.1)                                                       # bright places stay soft, nothing burns out
srgb = np.where(rgb < 0.0031308, rgb * 12.92, 1.055 * np.maximum(rgb, 1e-9) ** (1 / 2.4) - 0.055)
srgb = srgb * 255.0 + rng.uniform(-0.5, 0.5, srgb.shape[:2])[..., None]                     # a grain finer than one level, so that no steps show in the dark
Image.fromarray(np.clip(np.round(srgb), 0, 255).astype(np.uint8), "RGB").save("godot/textures/milky_way.png", optimize=True)
