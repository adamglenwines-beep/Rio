"""D1 (plots, checks and cliffs run): the stone of the cliffs. Three pictures of real sea cliffs from Poly Haven (CC0, photographed by Amal Kumar):
marble_cliff_05 (smooth grey faces, 20 m across), marble_cliff_04 (steep beds, 12.7 m) and marble_cliff_06 (broken rock, 8.1 m).

    python3 tools/cliffs/scans.py <folder with the files from polyhaven.com>

makes from <name>_Diffuse.jpg, <name>_nor_gl.jpg and <name>_Displacement.png the game's textures/cliff_<smooth|beds|broken>_<c|n>.webp and
tools/cliffs/scan_slow.png, the slow bumps of the first one, which go into the rock's own shape. Only needed again for other pictures.
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, grey_closing

HERE = os.path.dirname(os.path.abspath(__file__))
SLOW = os.path.join(HERE, 'scan_slow.png')
Image.MAX_IMAGE_PIXELS = None


def slow(C):
    """The slow bumps in metres, and the size of one dot. C: metres the picture covers, and the metres from its lowest place to its highest."""
    h = np.asarray(Image.open(SLOW)).astype(np.float64) / 65535.0 * C[1]
    return h - h.mean(), C[0] / h.shape[1]


def main(folder):
    to = os.path.join(HERE, '..', '..', 'godot', 'textures')
    for name, of, size, even in (('smooth', 'marble_cliff_05', 2048, 6.0), ('beds', 'marble_cliff_04', 1024, 6.0), ('broken', 'marble_cliff_06', 1024, 6.0)):
        c = Image.open(os.path.join(folder, of + '_Diffuse.jpg')).convert('RGB').resize((size, size), Image.BOX)
        c = np.asarray(c).astype(float) / 255.0
        lin = c ** 2.2
        # its own large light and dark places are taken out by two thirds: they would be seen to repeat
        big = np.stack([gaussian_filter(lin[..., q], size / even, mode='wrap') for q in range(3)], -1)
        lin = lin / big ** 0.67 * lin.mean((0, 1)) ** 0.67
        grey = (lin * [0.3, 0.55, 0.15]).sum(-1, keepdims=True)
        lin = lin / grey.mean() * 0.42                               # all three equally light; the shader gives them the island's greys
        pic = np.clip(lin, 0, 1)
        if name == 'smooth':
            # its thin dark cracks are taken out of the colour and kept by themselves (alpha: 1 = none, 0 = quite dark), so that the shader can leave
            # great stretches of a face calm and gather the cracks elsewhere
            g = np.pad((lin * [0.3, 0.55, 0.15]).sum(-1), 24, mode='wrap')
            k = np.arange(-9, 10)
            whole = gaussian_filter(grey_closing(gaussian_filter(g, 1.0), footprint=k[:, None] ** 2 + k[None, :] ** 2 <= 81), 3.0)
            line = np.clip(g / (whole * 0.86), 0.12, 1.0)
            pic = np.clip(lin / line[24:-24, 24:-24, None], 0, 1)
            pic = np.concatenate([pic, line[24:-24, 24:-24, None] ** 2.2], -1)        # (goes through the same curve below)
        Image.fromarray((pic ** (1 / 2.2) * 255 + 0.5).astype(np.uint8)).save(os.path.join(to, 'cliff_%s_c.webp' % name), quality=84, alpha_quality=40, method=5)
        n = Image.open(os.path.join(folder, of + '_nor_gl.jpg')).convert('RGB').resize((size, size), Image.BOX)
        n = np.asarray(n).astype(float) / 127.5 - 1.0
        n /= np.linalg.norm(n, axis=2, keepdims=True)
        Image.fromarray(((n * 0.5 + 0.5) * 255 + 0.5).astype(np.uint8)).save(os.path.join(to, 'cliff_%s_n.webp' % name), quality=84, method=5)
        print(name, [os.path.getsize(os.path.join(to, 'cliff_%s_%s.webp' % (name, k))) for k in 'cn'])
    h = np.asarray(Image.open(os.path.join(folder, 'marble_cliff_05_Displacement.png'))).astype(float)
    h = gaussian_filter(h, 0.12 / (20.0 / h.shape[1]), mode='wrap')[4::8, 4::8]
    h = (h - h.min()) / (h.max() - h.min())
    Image.fromarray((h * 65535).astype(np.uint16)).save(SLOW, optimize=True)


if __name__ == '__main__':
    main(sys.argv[1])
