"""How many families an island's ground could hold, by one rough measure, to compare islands (plan Part N).
    python3 tools/island/island_size.py capraia gorgona
    python3 tools/island/island_size.py capraia tools/island/island4/island4_draft.bin:132:-58,-42:64,37
The measure (the same for every island):
  - buildable ground = land whose slope is at most plots.json slope.too_steep (the inland limit above
    slope.inland.from_height);
  - in reach of a well = the walk from a spring over open ground costs at most the water need's reach
    (households.json needs.water.reach), where a walk costs its metres + effort.climb x the height gained
    or lost, and may not cross the sea or ground steeper than plots.json lane.round.max_grade (a cliff);
  - families = 5 per 100 m2 of buildable ground in reach of a well + 2 per 100 m2 of buildable ground beyond
    (cistern ground).
It also prints whether the springs can be walked between (for an island whose plains must be joined
only by sea), and the plains' share of gentle, sloping and too-steep ground."""
import heapq, json, os, sys
import numpy as np

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
PL = json.load(open(os.path.join(ROOT, "godot", "data", "plots.json")))
HH = json.load(open(os.path.join(ROOT, "godot", "data", "households.json")))
GENTLE, STEEP, TOO = PL["slope"]["gentle"], PL["slope"]["steep"], PL["slope"]["too_steep"]
IN = PL["slope"]["inland"]
CLIFF = PL["lane"]["round"]["max_grade"]
REACH = float(HH["needs"]["water"]["reach"]); CLIMB = float(HH["effort"]["climb"])
PER_WELL, PER_BEYOND = 5.0, 2.0


def load(arg):
    if ":" in arg:                                           # a bare .bin: path:half:x,z:x,z
        parts = arg.split(":")
        half = float(parts[1]); springs = [[float(v) for v in p.split(",")] for p in parts[2:]]
        return os.path.basename(parts[0]), parts[0], half, 1.0, springs
    d = os.path.join(ROOT, "godot", "data", "islands")
    cfg = json.load(open(os.path.join(d, arg + ".json")))
    springs = cfg.get("springs") or HH["springs"].get("island", [])
    return cfg["name"], os.path.join(d, cfg["file"]), float(cfg["half"]), float(cfg["cell"]), springs


def walk(h, land, half, cell, springs):
    """The least effort from any spring to every square (Dijkstra over the 8 neighbours). A square whose
    ground is steeper than the cliff limit is no way through: the game's own test for a lane
    (plot_field.gd: the slope of the ground over 2 m, against plots.json lane.round.max_grade)."""
    n = h.shape[0]
    gz, gx = np.gradient(h, cell)
    land = land & (np.hypot(gx, gz) <= CLIFF)
    for x, z in springs:
        land[int(round((z + half) / cell)), int(round((x + half) / cell))] = True
    eff = np.full(h.shape, np.inf); src = np.full(h.shape, -1)
    pq = []
    for i, (x, z) in enumerate(springs):
        c, r = int(round((x + half) / cell)), int(round((z + half) / cell))
        eff[r, c] = 0.0; src[r, c] = i; heapq.heappush(pq, (0.0, r, c))
    nb = [(-1, 0, 1.0), (1, 0, 1.0), (0, -1, 1.0), (0, 1, 1.0), (-1, -1, 1.4142), (-1, 1, 1.4142), (1, -1, 1.4142), (1, 1, 1.4142)]
    while pq:
        e, r, c = heapq.heappop(pq)
        if e > eff[r, c]:
            continue
        for dr, dc, dd in nb:
            rr, cc = r + dr, c + dc
            if rr < 0 or cc < 0 or rr >= n or cc >= n or not land[rr, cc]:
                continue
            dh = abs(h[rr, cc] - h[r, c])
            ne = e + dd * cell + CLIMB * dh
            if ne < eff[rr, cc]:
                eff[rr, cc] = ne; src[rr, cc] = src[r, c]; heapq.heappush(pq, (ne, rr, cc))
    return eff, src


def measure(arg, quiet=False):
    name, path, half, cell, springs = load(arg)
    n = int(round(2 * half / cell)) + 1
    h, tw, sd = np.fromfile(path, "<f4")[:3 * n * n].reshape(3, n, n)
    gz, gx = np.gradient(h, cell); slope = np.hypot(gx, gz)
    land = sd > 0
    too = np.where(h > IN["from_height"], IN["too_steep"], TOO)
    build = land & (slope <= too)
    eff, src = walk(h, land, half, cell, springs)
    well = build & (eff <= REACH)
    walked = build & np.isfinite(eff)                           # buildable ground a family could walk to from a spring at all
    beyond = walked & ~well
    a = cell * cell
    fam = PER_WELL * well.sum() * a / 100.0 + PER_BEYOND * beyond.sum() * a / 100.0
    joined = []
    for i, (x, z) in enumerate(springs):
        c, r = int(round((x + half) / cell)), int(round((z + half) / cell))
        near = [int(src[r + dr, c + dc]) for dr in (-1, 0, 1) for dc in (-1, 0, 1)]
        joined.append(sorted(set(near)))
    reach_all, _ = walk(h, land, half, cell, springs[:1])
    cross = [bool(np.isfinite(reach_all[int(round((z + half) / cell)), int(round((x + half) / cell))])) for x, z in springs[1:]]
    global CLIFF                                                # the same question with half as much again allowed, as a margin
    keep = CLIFF; CLIFF = keep * 1.5
    wide, _ = walk(h, land, half, cell, springs[:1])
    CLIFF = keep
    cross_wide = [bool(np.isfinite(wide[int(round((z + half) / cell)), int(round((x + half) / cell))])) for x, z in springs[1:]]
    plain = walked
    g = (plain & (slope < GENTLE)).sum(); s = (plain & (slope >= GENTLE) & (slope <= STEEP)).sum(); st = (plain & (slope > STEEP)).sum()
    res = {"name": name, "land": land.sum() * a, "build": build.sum() * a, "well": well.sum() * a, "beyond": beyond.sum() * a, "families": fam,
           "cross": cross, "gentle": g * a, "sloping": s * a, "steepish": st * a, "eff": eff, "h": h, "sd": sd, "slope": slope, "half": half}
    if not quiet:
        print("%s: land %d m2; buildable (slope up to %.2f, %.2f above %g m) %d m2; of the buildable ground a family can walk to from a spring: in reach of a well (effort %g) %d m2, beyond %d m2; families by this measure: %d" % (
            name, res["land"], TOO, IN["too_steep"], IN["from_height"], res["build"], REACH, res["well"], res["beyond"], round(fam)))
        tot = max(1, g + s + st)
        print("  that walkable buildable ground by slope: gentle (under %.2f) %d m2 (%d%%), sloping (%.2f to %.2f: houses shrink and may gain a floor) %d m2 (%d%%), steep but buildable (over %.2f) %d m2 (%d%%)" % (
            GENTLE, g * a, round(100 * g / tot), GENTLE, STEEP, s * a, round(100 * s / tot), STEEP, st * a, round(100 * st / tot)))
        if len(springs) > 1:
            print("  can the first spring be walked to from the others (no sea, nothing steeper than %.1f)? %s" % (CLIFF, ", ".join("YES" if c else "no" for c in cross)))
            print("  and if a walker could manage half as steep again (%.1f)? %s" % (CLIFF * 1.5, ", ".join("YES" if c else "no" for c in cross_wide)))
    return res


if __name__ == "__main__":
    out = [measure(a) for a in sys.argv[1:]]
    if len(out) > 1:
        for r in out[1:]:
            print("%s holds %d%% of %s's most (%d of %d families)" % (r["name"], round(100 * r["families"] / out[0]["families"]), out[0]["name"], round(r["families"]), round(out[0]["families"])))
