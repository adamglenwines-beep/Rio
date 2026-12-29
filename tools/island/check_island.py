"""Prints the checks for an island's fixed ground (weekend-run-plan.md, J2), from the files the game
reads: godot/data/islands/<name>.json and the .bin it names.
    python3 tools/island/check_island.py giannutri palmaria
For each island: land area, highest point, the height and distance to the coast at each site, spring
and resource (land resources must be on land, sea resources at sea or on the shore), the fall of the
ground across a 19 m circle at each spring (a well and its round piazza go there), and the largest
joined-up area of ground with a slope under 15% within 80 m of the main cove (the first site).
Heights are the heights before terraces are cut (the first grid in the file).
Springs are read from the island's own "springs" list if it has one, else from
godot/data/households.json -> springs.island (where Capraia's are)."""
import json, os, sys
import numpy as np
from scipy import ndimage

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
SEA_KINDS = ("fishing", "shellfish", "anchovies")
GENTLE = 0.15          # slope counted as buildable
NEAR = 80.0            # metres from the main cove
RING = 9.5             # the well's paved ring, metres radius


def check(name):
    d = os.path.join(ROOT, "godot", "data", "islands")
    cfg = json.load(open(os.path.join(d, name + ".json")))
    half, cell = float(cfg["half"]), float(cfg["cell"])
    n = int(round(2 * half / cell)) + 1
    path = os.path.join(d, cfg["file"])
    size = os.path.getsize(path)
    ok = size == n * n * 12
    print("== %s ==  half %g, cell %g, grid %d x %d; %s is %d bytes (%s); %s.json is %d bytes" % (
        cfg["name"], half, cell, n, n, cfg["file"], size, "right size" if ok else "WRONG SIZE, expected %d" % (n * n * 12),
        name, os.path.getsize(os.path.join(d, name + ".json"))))
    if not ok:
        return False
    h, tw, sd = np.fromfile(path, "<f4").reshape(3, n, n)
    xs = np.linspace(-half, half, n); X, Z = np.meshgrid(xs, xs)
    gz, gx = np.gradient(h, cell); slope = np.hypot(gx, gz)
    land = sd > 0
    lab, count = ndimage.label(land)
    k = np.unravel_index(np.argmax(h), h.shape)
    print("land %d m2 in %d piece(s); highest point %.1f m at [%d, %d]; terraced ground %d m2; land touches the edge of the grid: %s" % (
        land.sum() * cell * cell, count, h.max(), X[k], Z[k], (tw > 0.5).sum() * cell * cell,
        "YES (bad)" if land[0].any() or land[-1].any() or land[:, 0].any() or land[:, -1].any() else "no"))

    def at(a, x, z):
        fx, fz = (x + half) / cell, (z + half) / cell
        return float(ndimage.map_coordinates(a, [[fz], [fx]], order=1, mode="nearest")[0])

    good = True
    print("sites:")
    for key, s in cfg["sites"].items():
        x, z = s["at"]
        c = at(sd, x, z)
        fine = abs(c) <= 4.0
        good &= fine
        print("  %-22s [%4d,%4d]  height %5.1f m, %5.1f m from the coast  %s" % (key, x, z, at(h, x, z), c, "ok" if fine else "NOT ON THE COAST"))
    main = list(cfg["sites"].values())[0]["at"]

    springs = cfg.get("springs")
    if springs is None:
        springs = json.load(open(os.path.join(ROOT, "godot", "data", "households.json")))["springs"].get("island", [])
    print("springs (height, metres from the water, fall across a 19 m circle, slope at the spot, metres from the main cove):")
    for i, (x, z) in enumerate(springs):
        ring = np.hypot(X - x, Z - z) <= RING
        fall = float(h[ring].max() - h[ring].min())
        wet = bool((~land[ring]).any())
        dm = float(np.hypot(x - main[0], z - main[1]))
        steep = cfg.get("steep_well", [45, 2.0])          # CT2: a land that is all slopes: [metres from the water, fall across the circle] its first well may have
        well = 20 <= at(sd, x, z) <= steep[0] and at(h, x, z) >= 1.5 and fall <= steep[1] and not wet
        print("  [%4d,%4d]  height %5.1f m, %5.1f m from the water, fall %4.1f m, slope %3.0f%%, %3.0f m from the main cove  %s" % (
            x, z, at(h, x, z), at(sd, x, z), fall, 100 * at(slope, x, z), dm,
            "fit for a well and piazza" if well else ("ring reaches the sea" if wet else ("on land" if at(sd, x, z) > 0 else "IN THE SEA"))))
        if i == 0 and "springs" in cfg:                  # the first spring of an island's own list is the main cove's well
            good &= well
        good &= at(sd, x, z) > 0

    print("resources:")
    for r in cfg["resources"]:
        x, z = r["at"]
        c = at(sd, x, z)
        sea = r["kind"] in SEA_KINDS
        m = np.hypot(X - x, Z - z) <= r["radius"]
        share = float(land[m].mean())
        if sea:
            fine = c < 3.0 and share < 0.75
            note = "at sea or on the shore" if fine else "TOO FAR INLAND"
        else:
            fine = c > 0
            note = "on land" if fine else "IN THE SEA"
        good &= fine
        print("  %-9s %-28s [%4d,%4d] r %2d  height %5.1f m, %6.1f m from the coast, %3.0f%% of its circle is land, mean slope there %3.0f%%  %s" % (
            r["kind"], r["name"], x, z, r["radius"], at(h, x, z), c, 100 * share,
            100 * float(slope[m & land].mean()) if (m & land).any() else 0, note))

    near = np.hypot(X - main[0], Z - main[1]) <= NEAR
    gentle = land & near & (slope < GENTLE) & (h > 0.3)
    lab, count = ndimage.label(gentle)
    biggest = int(np.bincount(lab[lab > 0]).max()) * cell * cell if count else 0
    print("within %d m of the main cove [%d, %d]: land %d m2; slope under %d%%: %d m2 in all, largest joined-up area %d m2; median slope of the land there %.0f%%" % (
        NEAR, main[0], main[1], (land & near).sum() * cell * cell, GENTLE * 100, gentle.sum() * cell * cell, biggest,
        100 * float(np.median(slope[land & near]))))
    print("all checks pass" if good else "SOME CHECK FAILED (see the capitals above)")
    return good


if __name__ == "__main__":
    names = sys.argv[1:] or ["giannutri", "palmaria"]
    results = [check(nm) for nm in names]
    sys.exit(0 if all(results) else 1)
