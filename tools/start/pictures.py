#!/usr/bin/env python3
"""START1: cuts the pictures of the screen a new game begins with to size: godot/ui/start/card_*.jpg and land_*.jpg.
   python3 tools/start/pictures.py DIR      DIR = what godot/tests/qa/start_cards.gd wrote (card_<key>.png, land_<land>.png)
Each is twice as fine as it is shown (data/game_start.json sizes), as the screen is scaled up on a big window."""
import json, os, sys
from PIL import Image
here = os.path.dirname(os.path.abspath(__file__))
godot = os.path.join(here, "..", "..", "godot")
sizes = json.load(open(os.path.join(godot, "data", "game_start.json")))["sizes"]
# what is cut out, in shares of the picture taken: middle across, middle down, how much of its width
CUT = {"card": (0.5, 0.56, 0.72), "land": (0.5, 0.52, 0.94)}
out = os.path.join(godot, "ui", "start")
os.makedirs(out, exist_ok=True)
for f in sorted(os.listdir(sys.argv[1])):
    kind = f.split("_")[0]
    if kind not in CUT or not f.endswith(".png"):
        continue
    m = Image.open(os.path.join(sys.argv[1], f)).convert("RGB")
    w, h = sizes[kind][0] * 2, sizes[kind][1] * 2
    cx, cy, share = CUT[kind]
    cw = m.width * share
    ch = cw * h / w
    x = min(max(cx * m.width - cw / 2, 0), m.width - cw)
    y = min(max(cy * m.height - ch / 2, 0), m.height - ch)
    m.crop((round(x), round(y), round(x + cw), round(y + ch))).resize((w, h), Image.LANCZOS).save(os.path.join(out, f[:-4] + ".jpg"), quality=88)
    print(f, "->", w, "x", h)
