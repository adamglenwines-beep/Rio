#!/usr/bin/env python3
"""DECO1: lays the pictures of tests/qa/decor_sheet.gd on asset sheets for Adam and Gemini, and makes the small pictures of the menu.
  python3 tools/run/decor_sheets.py sheets DIR            -> docs/mockups/decorations/sheet-N-<name>.png
  python3 tools/run/decor_sheets.py menu DIR              -> godot/ui/decor/<kind>.png (DIR made with --clear)"""
import json, os, sys
from PIL import Image, ImageChops, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
KINDS = json.load(open(os.path.join(ROOT, "godot/data/decorations.json")))["kinds"]
SHEETS = [
    ("1-lights-bunting-pots", ["bunting", "bunting_pale", "bulbs", "lamp_post", "lamp_arm", "lamp_wall_long", "lamp_wall", "pot_lemon", "pot_bay"]),
    ("2-trees", ["tree_lemon", "tree_olive", "tree_pine", "tree_cypress", "tree_oleander", "tree_palm", "tree_fig", "tree_carob", "pole"]),
]
NAMES = {"pole": "Wooden post for lines"}


def sheets(src):
    font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 34)
    w, h, foot, edge = 740, 678, 74, 40
    n = 0
    for name, kinds in SHEETS:
        im = Image.new("RGB", (w * 3 + edge * 2, (h + foot) * 3 + edge * 2), Image.open(f"{src}/{kinds[0]}.png").convert("RGB").getpixel((3, 3)))
        d = ImageDraw.Draw(im)
        for i, k in enumerate(kinds):
            n += 1
            x, y = edge + (i % 3) * w, edge + (i // 3) * (h + foot)
            p = Image.open(f"{src}/{k}.png").convert("RGB")
            box = ImageChops.difference(p, Image.new("RGB", p.size, p.getpixel((3, 3)))).convert("L").point(lambda a: 255 if a > 6 else 0).getbbox()
            p = p.crop(box)
            k2 = min((w - 90) / p.width, (h - 50) / p.height)
            p = p.resize((round(p.width * k2), round(p.height * k2)), Image.LANCZOS)
            im.paste(p, (x + (w - p.width) // 2, y + (h - p.height) // 2))
            t = f"{n}  {NAMES.get(k) or KINDS[k]['name']}"
            d.text((x + w / 2, y + h + foot / 2 - 8), t, font=font, fill=(45, 45, 45), anchor="mm")
        out = os.path.join(ROOT, f"docs/mockups/decorations/sheet-{name}.png")
        im.save(out, optimize=True)
        print(out, im.size, os.path.getsize(out) // 1024, "KB")


def menu(src):
    os.makedirs(os.path.join(ROOT, "godot/ui/decor"), exist_ok=True)
    for f in sorted(os.listdir(src)):
        if not f.endswith(".png") or f == "pole.png":
            continue
        p = Image.open(f"{src}/{f}").convert("RGBA")
        p = p.crop(p.getchannel("A").point(lambda a: 255 if a > 12 else 0).getbbox())
        if f in ("lamp_post.png", "lamp_arm.png"):            # (the whole post would be a thread at this size: its head)
            p = p.crop((0, 0, p.width, int(p.width * (1.9 if f == "lamp_arm.png" else 2.2))))
        if f == "bulbs.png":                                # (the two bulbs, not the whole wire)
            p = p.crop((int(p.width * 0.22), 0, int(p.width * 0.86), p.height))
        s = max(p.size)
        q = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        q.paste(p, ((s - p.width) // 2, (s - p.height) // 2))
        q.resize((128, 128), Image.LANCZOS).save(os.path.join(ROOT, "godot/ui/decor", f), optimize=True)


{"sheets": sheets, "menu": menu}[sys.argv[1]](sys.argv[2])
