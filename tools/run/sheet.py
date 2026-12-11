"""A contact sheet of pictures: python3 tools/run/sheet.py OUT.jpg COLS WIDTH pic1.png pic2.png ... (names are written on each)."""
import sys, os
from PIL import Image, ImageDraw
out, cols, width = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]); pics = sys.argv[4:]
w = width // cols; ims = [Image.open(p).convert("RGB") for p in pics]; h = int(w * ims[0].height / ims[0].width)
rows = (len(ims) + cols - 1) // cols
sheet = Image.new("RGB", (w * cols, h * rows), "white")
for i, im in enumerate(ims):
    t = im.resize((w, h), Image.LANCZOS); d = ImageDraw.Draw(t)
    name = os.path.splitext(os.path.basename(pics[i]))[0]
    d.rectangle([0, 0, 8 + 7 * len(name), 16], fill=(0, 0, 0)); d.text((4, 2), name, fill=(255, 255, 255))
    sheet.paste(t, ((i % cols) * w, (i // cols) * h))
sheet.save(out, quality=85)
