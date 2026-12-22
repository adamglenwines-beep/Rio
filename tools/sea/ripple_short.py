"""F2 (v1.314): godot/textures/ripple_short_n.png, the small waves' slopes (red = x, green = z, 0.5 = level), tileable.
The older ripple_n.png is mostly rows in one direction; two copies of it laid across each other weave like cloth. This one
adds up a few hundred small waves of every size and of many directions round one main one, so its crests are short and no
two run alike, and a second copy turned over it has no rows to cross. Run: python3 tools/sea/ripple_short.py"""
import numpy as np
from PIL import Image
N = 512
rng = np.random.default_rng(22)
k = np.fft.fftfreq(N) * N
kx, ky = np.meshgrid(k, k)
q = np.hypot(kx, ky)
ang = np.arctan2(kx, ky)                                   # 0 = travelling along z
along = np.cos(ang)
spread = np.clip(along, 0, 1) ** 3 + 0.07                  # one clear way with a soft spread: much wider and it makes diamonds
with np.errstate(divide='ignore', invalid='ignore'):
    size = np.exp(-(np.log(q / 10.0) / 0.85) ** 2)         # most waves about 11 to a tile, some twice or half that
size[0, 0] = 0
amp = np.sqrt(size * spread) / np.maximum(q, 1) ** 1.1
h = np.fft.ifft2(amp * np.exp(2j * np.pi * rng.random((N, N))) * rng.rayleigh(1.0, (N, N))).real
H = np.fft.fft2(h)
sx = np.fft.ifft2(1j * kx * H).real
sz = np.fft.ifft2(1j * ky * H).real
s = np.sqrt((sx ** 2 + sz ** 2).mean())
# crests a little sharper than troughs, as wind waves are
hn = h / h.std()
g = 1 + 0.22 * np.clip(hn, -1.5, 2.5)
sx, sz = sx * g, sz * g
sx -= sx.mean(); sz -= sz.mean()
# no single wave may stand out: the eye finds it again in every copy
m = np.hypot(sx, sz) / s
c = np.tanh(m / 1.9) * 1.9 / np.maximum(m, 1e-6)
sx, sz = sx * c, sz * c
k = 0.30 / s
out = np.stack([0.5 + sx * k * 0.71, 0.5 + sz * k * 0.71, np.ones_like(h)], -1)
Image.fromarray((np.clip(out, 0, 1) * 255).round().astype('uint8')).save('godot/textures/ripple_short_n.png')
print('spread of red, green:', (out[..., 0].std() * 255).round(1), (out[..., 1].std() * 255).round(1))
