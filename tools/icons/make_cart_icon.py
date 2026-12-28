#!/usr/bin/env python3
"""O12: the cart's icon for the pills and lists: the kit's hand cart (godot/kit/props/street/handcart.glb), drawn by Godot, on the plate all icons have. Run from the repo root (needs xvfb-run and Pillow)."""
import os, subprocess, sys, tempfile
from PIL import Image, ImageDraw, ImageFilter
TOP, BOTTOM, EDGE = (214, 203, 178), (190, 177, 148), (128, 114, 88)      # as in tools/kit/props/icons.py
out = os.path.join(tempfile.mkdtemp(), "cart.png")
subprocess.run(["xvfb-run", "-a", "godot", "--path", "godot", "--rendering-driver", "opengl3", "--rendering-method", "gl_compatibility", "-s", os.path.abspath("tools/icons/cart_icon.gd"), "--", out, "62", "24", "2.55"],
               check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=90)
im = Image.open(out).convert("RGBA")
im = im.crop(im.getbbox())
N = 256
s = 0.86 * N / max(im.size)
im = im.resize((round(im.width * s), round(im.height * s)), Image.LANCZOS)
master = Image.new("RGBA", (N, N))
x, y = (N - im.width) // 2, (N - im.height) // 2 + 6
shade = Image.new("L", (N, N), 0)
ImageDraw.Draw(shade).ellipse((x + im.width * 0.28, y + im.height - 34, x + im.width * 1.0, y + im.height + 8), fill=120)
black = Image.new("RGBA", (N, N), (50, 38, 22, 255))
black.putalpha(shade.filter(ImageFilter.GaussianBlur(9)))
master.alpha_composite(black)
master.alpha_composite(im, (x, y))
plate = Image.new("RGBA", (N, N), (0, 0, 0, 0))
g = Image.new("RGB", (1, N))
for q in range(N):
    g.putpixel((0, q), tuple(round(a + (b - a) * q / (N - 1)) for a, b in zip(TOP, BOTTOM)))
mask = Image.new("L", (N, N), 0)
ImageDraw.Draw(mask).rounded_rectangle((0, 0, N - 1, N - 1), 43, fill=255)
inner = Image.new("L", (N, N), 0)
ImageDraw.Draw(inner).rounded_rectangle((4, 4, N - 5, N - 5), 40, fill=255)
body = Image.new("RGB", (N, N), EDGE)
body.paste(g.resize((N, N)), (0, 0), inner)
body = body.convert("RGBA")
body.putalpha(mask)
body.alpha_composite(master)
master.save("godot/ui/icons/master/cart.png")
body.resize((96, 96), Image.LANCZOS).save("godot/ui/icons/cart.png")
