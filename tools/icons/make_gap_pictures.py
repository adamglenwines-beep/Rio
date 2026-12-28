"""The small pictures on the buttons of "Fill a gap" (godot/ui/gaps/<fill>.jpg), cut from pictures of the game (FIX1, 28 Dec 2026).

1. In the PC renderer, 1280 x 720:  --play --plotdraw --askplots --qa=res://tests/qa/gaps_shots.gd --qasave=<a late town> --only=buttons --out=DIR
2. Look at them and choose; then from the root of the repo:
     python3 tools/icons/make_gap_pictures.py DIR pots=1 gear=0:640,380,560 ...
   fill=number of the gap, and if wanted :x,y,w = the middle and the width of the part to cut out (else the middle, 960 wide)
"""
import sys
from PIL import Image

SIZE = (272, 204)
for word in sys.argv[2:]:
    fill, rest = word.split('=')
    k, _, cut = rest.partition(':')
    im = Image.open('%s/%s-%s.jpg' % (sys.argv[1], fill, k)).convert('RGB')
    x, y, w = [float(v) for v in cut.split(',')] if cut else (im.width / 2, im.height / 2, 960)
    h = w * SIZE[1] / SIZE[0]
    x = min(max(x, w / 2), im.width - w / 2)
    y = min(max(y, h / 2), im.height - h / 2)
    im = im.crop((round(x - w / 2), round(y - h / 2), round(x + w / 2), round(y + h / 2))).resize(SIZE, Image.LANCZOS)
    im.save('godot/ui/gaps/%s.jpg' % fill, quality=90)
    print(fill, im.size)
