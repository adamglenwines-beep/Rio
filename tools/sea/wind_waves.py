"""Y5 (26 Dec 2026): godot/textures/wind_waves_n.png, the waves the wind makes on the open sea, one to twelve metres long, seen from straight above.
One copy covers 96 m (data/water.json -> open -> tile) and repeats without a seam. Red and green = the slope across and along the wind (0.5 = level),
blue = the height (0.5 = the middle; the crests are narrow and high, the hollows wide and flat, as real wind waves are).
Up in the picture's v = the way the wind blows. The shader lays two copies over each other, turned and of two sizes.
The swell itself is not in it: that is the shape of the sea (scripts/sea.gd). Run: python3 tools/sea/wind_waves.py [--look FILE]"""
import sys
import numpy as np
from PIL import Image
N, T = 1024, 96.0
rng = np.random.default_rng(526)
f = np.fft.fftfreq(N) * N                                  # waves to a tile
kx, ky = np.meshgrid(f, f)
q = np.hypot(kx, ky)
q[0, 0] = 1
L = T / q                                                  # metres long
c = ky / q                                                 # 1 = with the wind
top = 7.0                                                  # most waves are about this long
size = np.exp(-1.1 * (L / top) ** 2) * q ** -1.55 * (L > 0.45)    # longer ones are cut off (the swell has those), shorter ones get lower
narrow = 5.0 + 6.0 * np.clip(L / top, 0, 1.4)             # the long ones keep to the wind, the short ones come from all over
spread = np.clip(c, 0, 1) ** narrow + 0.006 * (c > -0.2)
size[0, 0] = 0
H = size * spread * np.exp(2j * np.pi * rng.random((N, N))) * rng.rayleigh(1.0, (N, N))
h = np.fft.ifft2(H).real
s = h.std()
H, h = H / s, h / s
# the water slides towards the crests: narrow tops, wide hollows. As far as it goes without folding over.
big = 1 / (1 + (1.3 / L) ** 4)                             # (only the waves over a metre: sliding the shortest too made small knots)
dx = np.fft.ifft2(1j * kx / q * H * big).real
dy = np.fft.ifft2(1j * ky / q * H * big).real
gx, gy = np.meshgrid(np.arange(N, dtype=float), np.arange(N, dtype=float))


def at(a, x, y):
    x0, y0 = np.floor(x), np.floor(y)
    fx, fy = x - x0, y - y0
    i, j = x0.astype(int) % N, y0.astype(int) % N
    i1, j1 = (i + 1) % N, (j + 1) % N
    return (a[j, i] * (1 - fx) + a[j, i1] * fx) * (1 - fy) + (a[j1, i] * (1 - fx) + a[j1, i1] * fx) * fy


sharp = 2.3                                                # dots of the picture the water slides, for a wave one spread high
px, py = gx, gy
for _ in range(12):
    px, py = 0.5 * px + 0.5 * (gx - sharp * at(dx, px, py)), 0.5 * py + 0.5 * (gy - sharp * at(dy, px, py))
z = at(h, px, py)
z -= z.mean()
sx = (np.roll(z, -1, 1) - np.roll(z, 1, 1)) * 0.5
sy = (np.roll(z, -1, 0) - np.roll(z, 1, 0)) * 0.5
m = np.hypot(sx, sy)
r = np.sqrt((m ** 2).mean())
k = np.tanh(m / r / 2.2) * 2.2 / np.maximum(m / r, 1e-6)      # no single wave stands out: the eye would find it again in every copy
out = np.stack([0.5 + sx / r * k * 0.21, 0.5 + sy / r * k * 0.21, 0.5 + z / 6.5], -1)
Image.fromarray((np.clip(out, 0, 1) * 255).round().astype('uint8')).save('godot/textures/wind_waves_n.png')
print('spread:', (out.reshape(-1, 3).std(0) * 255).round(1), 'blue from', out[..., 2].min().round(2), 'to', out[..., 2].max().round(2))
if '--look' in sys.argv:
    v = np.clip(0.35 + (out[..., 1] - 0.5) * 1.3 + (out[..., 2] - 0.5) * 0.5, 0, 1)
    Image.fromarray((np.stack([v * .5, v * .8, v], -1) * 255).astype('uint8')).save(sys.argv[sys.argv.index('--look') + 1])
