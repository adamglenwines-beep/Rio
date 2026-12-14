"""The Build card picture for the piazzetta (B5, v1.192): a small paved square with two stalls,
drawn in the same card frame as the pictures rendered from the models. Run from the repo root:
python3 tools/icons/make_piazzetta_icon.py"""
from PIL import Image, ImageDraw, ImageFilter

S = 4                                           # drawn 4 times too big, then shrunk, for smooth edges
W, H = 256 * S, 192 * S
ref = Image.open("godot/ui/icons/slipway.png").convert("RGBA")
card = ref.getpixel((128, 12))                  # the frame's own cream
im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
d = ImageDraw.Draw(im)
d.rounded_rectangle([3 * S, 3 * S, W - 3 * S, H - 3 * S], radius=22 * S, fill=card)


def iso(x, y, z=0.0):
    """A point of the little scene (metres) on the picture."""
    return (W / 2 + (x - y) * 15.5 * S, H * 0.50 + (x + y) * 8.2 * S - z * 15 * S)


def quad(pts, fill):
    d.polygon([iso(*p) for p in pts], fill=fill)


shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
ImageDraw.Draw(shadow).polygon([iso(-5.6, -4.4, -0.9), iso(5.6, -4.4, -0.9), iso(5.6, 4.4, -0.9), iso(-5.6, 4.4, -0.9)], fill=(60, 45, 30, 90))
im.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(5 * S)))
d = ImageDraw.Draw(im)
a, b = 5.0, 3.9                                 # half the square's sides
quad([(-a - .5, -b - .5, -.5), (a + .5, -b - .5, -.5), (a + .5, b + .5, -.5), (-a - .5, b + .5, -.5)], (176, 160, 112))   # the grass and earth round it
quad([(-a - .5, b + .5, -.5), (a + .5, b + .5, -.5), (a + .5, b + .5, -.9), (-a - .5, b + .5, -.9)], (140, 112, 78))
quad([(a + .5, -b - .5, -.5), (a + .5, b + .5, -.5), (a + .5, b + .5, -.9), (a + .5, -b - .5, -.9)], (120, 96, 68))
quad([(-a, b, 0), (a, b, 0), (a, b, -.5), (-a, b, -.5)], (172, 160, 140))        # the low wall round the level ground
quad([(a, -b, 0), (a, b, 0), (a, b, -.5), (a, -b, -.5)], (150, 138, 120))
quad([(-a, -b, 0), (a, -b, 0), (a, b, 0), (-a, b, 0)], (226, 214, 190))          # the paving
for i in range(-4, 5):                          # the joints of the paving
    d.line([iso(i * 1.0, -b), iso(i * 1.0, b)], fill=(204, 190, 164), width=S)
for j in range(-3, 4):
    d.line([iso(-a, j * 1.0), iso(a, j * 1.0)], fill=(204, 190, 164), width=S)
quad([(-a, -b, 0), (a, -b, 0), (a, -b + .35, 0), (-a, -b + .35, 0)], (198, 186, 164))   # a kerb of bigger stones
quad([(-a, b - .35, 0), (a, b - .35, 0), (a, b, 0), (-a, b, 0)], (198, 186, 164))
quad([(-a, -b, 0), (-a + .35, -b, 0), (-a + .35, b, 0), (-a, b, 0)], (198, 186, 164))
quad([(a - .35, -b, 0), (a, -b, 0), (a, b, 0), (a - .35, b, 0)], (198, 186, 164))


def stall(x, y, red):
    w, dp, h = 2.6, 1.7, 1.9
    for px, py in [(x, y), (x + w, y), (x, y + dp), (x + w, y + dp)]:
        d.line([iso(px, py, 0), iso(px, py, h)], fill=(96, 70, 48), width=2 * S)
    quad([(x + .1, y + .5, .8), (x + w - .1, y + .5, .8), (x + w - .1, y + dp, .8), (x + .1, y + dp, .8)], (150, 112, 74))   # the table
    quad([(x + .1, y + dp, .8), (x + w - .1, y + dp, .8), (x + w - .1, y + dp, .55), (x + .1, y + dp, .55)], (120, 88, 58))
    n = 6
    for k in range(n):                          # the striped awning
        x0, x1 = x - .2 + (w + .4) * k / n, x - .2 + (w + .4) * (k + 1) / n
        col = red if k % 2 == 0 else (244, 236, 220)
        quad([(x0, y - .2, h + .35), (x1, y - .2, h + .35), (x1, y + dp + .2, h - .1), (x0, y + dp + .2, h - .1)], col)
        dark = tuple(int(c * .82) for c in col)
        quad([(x0, y + dp + .2, h - .1), (x1, y + dp + .2, h - .1), (x1, y + dp + .2, h - .4), (x0, y + dp + .2, h - .4)], dark)


stall(-3.6, -2.6, (196, 62, 50))
stall(0.6, -0.4, (60, 112, 150))
out = im.resize((256, 192), Image.LANCZOS)
frame = ref.split()[3]                          # the same rounded outline as the other cards
out.putalpha(Image.composite(out.split()[3], Image.new("L", (256, 192), 0), frame.point(lambda v: 255 if v > 8 else 0)))
out.save("godot/ui/icons/master/piazzetta.png")
out.save("godot/ui/icons/piazzetta.png")
print("wrote godot/ui/icons/piazzetta.png and its master")
