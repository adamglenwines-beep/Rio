"""The small pictures on the house functions' coloured squares (O17, 28 Dec 2026).

    python3 tools/icons/make_function_icons.py        (from the repo root; needs Pillow)

Takes the see-through masters of tools/kit/props/icons.py, drops their shadow, cuts them close and gives them a pale
edge with a dark hair line outside it, so that they stay clear on every colour, light or dark.
PICTURES: function (data/play.json) -> master. Writes godot/ui/icons/functions/<function>.png, 128 x 128.
"""
import os
from PIL import Image, ImageChops, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
MASTER = os.path.join(ROOT, "godot", "ui", "icons", "master")
OUT = os.path.join(ROOT, "godot", "ui", "icons", "functions")
PICTURES = {"home": "home", "fishing": "fishing", "shellfish": "shellfish", "anchovy": "anchovy", "lemon_grower": "lemon_grower",
            "woodcutter": "woodcutter", "quarry": "quarry", "winemaker": "winemaker", "osteria_house": "osteria",
            "fibre_gatherer": "fibre_gatherer", "clothing_workshop": "clothing_workshop", "clay_digger": "clay", "potter": "pottery",
            "baker": "bread", "olive_grower": "olives", "furniture_maker": "furniture", "salt_worker": "salt_worker"}
SHADOW = {"furniture": 225}                 # how solid the shadow is at its darkest, where that is more than 170 (it lies between thin legs)
SIDE = 128
PALE, PALE_W = (255, 249, 232), 7          # odd: the size of the filter that widens the shape, on the finished picture
DARK, DARK_W, DARK_A = (40, 30, 22), 5, 0.55


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, master in PICTURES.items():
        im = Image.open(os.path.join(MASTER, master + ".png")).convert("RGBA")
        dark = SHADOW.get(master, 170)
        a = im.getchannel("A").point(lambda v: max(0, min(255, int((v - dark) * 255 / (240 - dark)))))   # the shadow is see-through: it goes
        im.putalpha(a)
        im = im.crop(a.point(lambda v: 255 if v > 90 else 0).getbbox())
        room = SIDE - PALE_W - DARK_W - 2
        k = room / max(im.size)
        im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
        top = Image.new("RGBA", (SIDE, SIDE), (0, 0, 0, 0))
        top.paste(im, ((SIDE - im.width) // 2, (SIDE - im.height) // 2))
        shape = top.getchannel("A")
        pale = shape.filter(ImageFilter.MaxFilter(PALE_W)).filter(ImageFilter.GaussianBlur(0.8))
        dark = pale.filter(ImageFilter.MaxFilter(DARK_W)).filter(ImageFilter.GaussianBlur(1.0)).point(lambda v: int(v * DARK_A))
        out = Image.new("RGBA", (SIDE, SIDE), DARK + (0,))
        out.putalpha(dark)
        edge = Image.new("RGBA", (SIDE, SIDE), PALE + (0,))
        edge.putalpha(pale)
        out = Image.alpha_composite(Image.alpha_composite(out, edge), top)
        out.save(os.path.join(OUT, name + ".png"), optimize=True)
    print(len(PICTURES), "pictures in", OUT)


if __name__ == "__main__":
    main()
