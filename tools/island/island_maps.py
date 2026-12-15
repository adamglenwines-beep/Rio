"""Maps for comparing the islands (plan Part N): all at one scale with springs and resources marked, and a
slope map of one island's buildable ground.
    python3 tools/island/island_maps.py capraia giannutri palmaria gorgona
Writes docs/progress/island4/four-islands.png and docs/progress/island4/<last island>-slopes.png."""
import json, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
import island_size as SZ

ROOT = SZ.ROOT
PX = 2                                                    # pixels a metre
COL = {"fishing": (40, 110, 200), "shellfish": (90, 160, 210), "woods": (40, 120, 50), "stone": (90, 90, 90), "vines": (130, 60, 130),
       "lemons": (210, 180, 30), "clay": (170, 90, 50), "fibre": (150, 150, 60), "olives": (110, 130, 60)}
def font(s):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",):
        if os.path.exists(p):
            return ImageFont.truetype(p, s)
    return ImageFont.load_default()

def relief(h, sd):
    gz, gx = np.gradient(h, 1.0)
    lx = np.clip(0.62 + 0.55 * (-gx * 0.6 - gz * 0.6) / np.sqrt(1.0 + gx * gx + gz * gz), 0.25, 1.25)
    rgb = np.array([0.66, 0.6, 0.45]) * lx[..., None]
    rock = np.clip((np.hypot(gx, gz) - 0.6) / 0.6, 0, 1)[..., None]
    rgb = rgb * (1 - rock) + np.array([0.52, 0.5, 0.48]) * lx[..., None] * rock
    sea = sd <= 0
    d = np.clip(-h[sea] / 16.0, 0, 1)[:, None]
    rgb[sea] = np.array([0.45, 0.8, 0.8]) * (1 - d) + np.array([0.1, 0.25, 0.5]) * d
    return rgb

def one(name):
    r = SZ.measure(name, quiet=True)
    cfg = json.load(open(os.path.join(ROOT, "godot", "data", "islands", name + ".json")))
    springs = cfg.get("springs") or SZ.HH["springs"].get("island", [])
    return r, cfg, springs

def draw_marks(dr, cfg, springs, half, ox, oy, f):
    P = lambda x, z: (ox + (x + half) * PX, oy + (z + half) * PX)
    for res in cfg["resources"]:
        x, y = P(*res["at"]); rr = res["radius"] * PX; c = COL.get(res["kind"], (60, 60, 60))
        dr.ellipse([x - rr, y - rr, x + rr, y + rr], outline=c, width=2)
        dr.text((x, y), res["kind"], fill=c, font=f, anchor="mm")
    for i, (x, z) in enumerate(springs):
        x, y = P(x, z)
        dr.ellipse([x - 5, y - 5, x + 5, y + 5], fill=(30, 140, 255), outline=(255, 255, 255), width=2)
        dr.text((x + 8, y), "spring", fill=(10, 50, 120), font=f, anchor="lm")

def main(names):
    out_dir = os.path.join(ROOT, "docs", "progress", "island4"); os.makedirs(out_dir, exist_ok=True)
    data = [one(nm) for nm in names]
    f, fb = font(13), font(18)
    sizes = [int(2 * r["half"] + 1) * PX for r, _, _ in data]
    W = sum(sizes) + 20 * (len(data) + 1); Hh = max(sizes) + 130
    im = Image.new("RGB", (W, Hh), (255, 255, 255)); dr = ImageDraw.Draw(im)
    ox = 20
    base = data[0][0]["families"]
    for (r, cfg, springs), s in zip(data, sizes):
        oy = 50 + (max(sizes) - s) // 2
        pic = Image.fromarray((np.clip(relief(r["h"], r["sd"]), 0, 1) * 255).astype(np.uint8)).resize((s, s), Image.LANCZOS)
        im.paste(pic, (ox, oy))
        draw_marks(dr, cfg, springs, r["half"], ox, oy, f)
        dr.text((ox + s // 2, 22), "%s" % cfg["name"], fill=(0, 0, 0), font=fb, anchor="mm")
        dr.text((ox + s // 2, oy + s + 14), "land %d m2, highest %d m" % (r["land"], round(float(r["h"].max()))), fill=(0, 0, 0), font=f, anchor="mm")
        dr.text((ox + s // 2, oy + s + 32), "holds %d families by the size measure (%d%% of %s)" % (
            round(r["families"]), round(100 * r["families"] / base), data[0][1]["name"]), fill=(0, 0, 0), font=f, anchor="mm")
        ox += s + 20
    dr.line([20, Hh - 22, 20 + 100 * PX, Hh - 22], fill=(0, 0, 0), width=4)
    dr.text((20 + 100 * PX + 8, Hh - 22), "100 m (all four at the same scale, north up)", fill=(0, 0, 0), font=f, anchor="lm")
    im.save(os.path.join(out_dir, "four-islands.png"))
    # the slope map of the last island
    r, cfg, springs = data[-1]
    h, sd, slope, eff = r["h"], r["sd"], r["slope"], r["eff"]
    land = sd > 0
    too = np.where(h > SZ.IN["from_height"], SZ.IN["too_steep"], SZ.TOO)
    walked = np.isfinite(eff)
    rgb = relief(h, sd)
    def tint(m, c, a=0.7):
        rgb[m] = rgb[m] * (1 - a) + np.array(c) * a
    build = land & walked & (slope <= too)
    tint(build & (slope < SZ.GENTLE), (0.55, 0.85, 0.45))
    tint(build & (slope >= SZ.GENTLE) & (slope <= SZ.STEEP), (0.95, 0.85, 0.35))
    tint(build & (slope > SZ.STEEP), (0.95, 0.6, 0.25))
    tint(land & walked & (slope > too), (0.8, 0.25, 0.2))
    edge = build & (eff <= SZ.REACH)
    line = edge ^ (edge & np.roll(edge, 1, 0) & np.roll(edge, -1, 0) & np.roll(edge, 1, 1) & np.roll(edge, -1, 1))
    rgb[line] = (0.1, 0.2, 0.7)
    k = 4; s = h.shape[0] * k
    im = Image.new("RGB", (s + 380, s), (255, 255, 255))
    im.paste(Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8)).resize((s, s), Image.NEAREST), (0, 0))
    dr = ImageDraw.Draw(im); f2 = font(15)
    for (x, z) in springs:
        x, y = (x + r["half"]) * k, (z + r["half"]) * k
        dr.ellipse([x - 7, y - 7, x + 7, y + 7], fill=(30, 140, 255), outline=(255, 255, 255), width=2)
    a = 1.0
    rows = [((140, 217, 115), "gentle, under %.2f: %d m2 (%d%%)" % (SZ.GENTLE, r["gentle"], 0)),
            ((242, 217, 89), "sloping, %.2f to %.2f: %d m2" % (SZ.GENTLE, SZ.STEEP, r["sloping"])),
            ((242, 153, 64), "steep but buildable: %d m2" % r["steepish"]),
            ((204, 64, 51), "too steep for a house (walkable): %d m2" % ((land & walked & (slope > too)).sum())),
            ((133, 128, 122), "mountain: nobody can walk there"),
            ((26, 51, 178), "blue line: edge of the wells' reach (effort %d)" % SZ.REACH)]
    tot = max(1.0, r["gentle"] + r["sloping"] + r["steepish"])
    rows[0] = (rows[0][0], "gentle, under %.2f: %d m2 (%d%%)" % (SZ.GENTLE, r["gentle"], round(100 * r["gentle"] / tot)))
    rows[1] = (rows[1][0], "sloping, %.2f to %.2f: %d m2 (%d%%)" % (SZ.GENTLE, SZ.STEEP, r["sloping"], round(100 * r["sloping"] / tot)))
    rows[2] = (rows[2][0], "steep but buildable: %d m2 (%d%%)" % (r["steepish"], round(100 * r["steepish"] / tot)))
    dr.text((s + 12, 20), "%s: the ground a family can walk to" % cfg["name"], fill=(0, 0, 0), font=fb)
    dr.text((s + 12, 46), "from a spring, by slope (plots.json)", fill=(0, 0, 0), font=f2)
    for i, (c, t) in enumerate(rows):
        dr.rectangle([s + 12, 84 + i * 30, s + 34, 102 + i * 30], fill=c)
        dr.text((s + 42, 93 + i * 30), t, fill=(0, 0, 0), font=f2, anchor="lm")
    dr.text((s + 12, 84 + len(rows) * 30 + 10), "Sloping ground is where houses shrink\na little and may gain a floor.", fill=(0, 0, 0), font=f2)
    im.save(os.path.join(out_dir, names[-1] + "-slopes.png"))
    print("wrote four-islands.png and %s-slopes.png in docs/progress/island4/" % names[-1])

if __name__ == "__main__":
    main(sys.argv[1:] or ["capraia", "giannutri", "palmaria", "gorgona"])
