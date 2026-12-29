#!/usr/bin/env python3
"""EXE1: the program's own icon, made from the game's picture of a house (godot/ui/icons/master or home.png). Run from the repo root.
Writes godot/ui/borgo.png (the window and the taskbar) and godot/ui/borgo.ico (the file Borgo.exe in Windows' folder)."""
import os
from PIL import Image, ImageDraw, ImageChops

src = "godot/ui/icons/master/home.png"
if not os.path.exists(src):
    src = "godot/ui/icons/home.png"
a = Image.open(src).convert("RGBA")
w, h = a.size
m = round(h * 0.03)                                   # without the picture's own frame
side = h - 2 * m
x = round(w * 0.51 - side / 2)
a = a.crop((x, m, x + side, m + side)).resize((256, 256), Image.LANCZOS)
big = Image.new("L", (1024, 1024), 0)
ImageDraw.Draw(big).rounded_rectangle((0, 0, 1023, 1023), 180, fill=255)
a.putalpha(ImageChops.multiply(a.getchannel("A"), big.resize((256, 256), Image.LANCZOS)))
a.save("godot/ui/borgo.png", optimize=True)
a.save("godot/ui/borgo.ico", sizes=[(s, s) for s in (16, 24, 32, 48, 64, 128, 256)])
