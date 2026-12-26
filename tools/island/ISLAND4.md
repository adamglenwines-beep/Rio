# Island 4: Gorgona (carrying-and-markets-plan.md, Part N, N1)

Made 15 Dec 2026 from Adam's sketch of 14 Dec (`docs/progress/island4/adam-sketch.png`, his blue lines in
`adam-blue-lines.png`). This file is about the ground only; putting it in the game is N2.

## Files

| File | What it is |
|---|---|
| `tools/island/make_island4.py` | The generator for this island. Giannutri and Palmaria have one ridge with a cliff side and a gentle side (`make_island2.py`); this island is a net of mountain crests with a plain each side, so it has its own small generator. Same file format, same coast rounding, same sea floor (`sea_floor.py`), same rock knolls. |
| `tools/island/gorgona_source.json` | What the island is built from: the coast, the two masks, and every number (its `_about` says what each means). |
| `tools/island/island4/` | Adam's coast and masks as given (`island4_sketch.json`, `mountains.png`, `banks.png`, `land.png`) and the first rough draft (`island4_draft.bin`, a size check only). |
| `godot/data/islands/gorgona.bin` (842,700 bytes), `gorgona_floor.bin` | The ground and the sea's depth map, as the game reads them. |
| `godot/data/islands/gorgona.json` | What the game reads about the island: size, springs, coves, resources. Same keys as `giannutri.json`. |
| `tools/island/island_size.py` | Prints how many families an island's ground could hold by one rough measure, and each island's share of the first one named. Also says whether the springs can be walked between. |
| `tools/island/island_maps.py` | Draws `docs/progress/island4/four-islands.png` (all four at one scale, springs and resources marked) and `gorgona-slopes.png` (the plains by slope). |

To make it again:

    python3 tools/island/make_island4.py tools/island/gorgona_source.json
    tools/cliffs/bake.sh gorgona                       (the rock on the steep ground; 3 minutes)
    godot --headless --path godot -s res://tools/bake_cliffs.gd   (only for the start flag --blockcliffs)
    python3 tools/sea/isle_beds.py; python3 tools/sea/shore_waves.py; python3 tools/sea/lace_ways.py   (only if the coast or the sea floor changed; they come out the same if not)
    python3 tools/island/mountain_wall.py gorgona      (can anybody get over? tops and saddles)
    python3 tools/island/check_island.py gorgona
    python3 tools/island/island_size.py capraia gorgona
    python3 tools/island/island_maps.py capraia giannutri palmaria gorgona

(Needs numpy, scipy and PIL.)

## What it is

- **Shape:** Adam's coast, about 234 m by 164 m, land 26,020 m2 (a little less than the traced 26,378
  because the generator rounds the coast's corners, as for every island). North is up.
- **Mountains (Y10, 26 Dec 2026: half as high as before; the first ones were a horn of 93 m on walls of 42 to 70 m):** a broad, uneven back
  from the south-west coast to the north-east arm, along his brown strokes, with tops of 46, 46 and 35 m (and lower ones of about 30 m to the west and on the north-east arm) and saddles of 41 and 32 m between them. All
  along both plains stands a wall of rock 21 to 30 m high; above it the slope leans back, and running water has cut valleys and ribs into
  it. On the south-west and the north the slopes end in cliffs over the sea, 3 to 20 m high. The numbers are in `gorgona_source.json`
  (mountains), the shapes in `mountains.py`.
- **Nobody can cross:** `python3 tools/island/mountain_wall.py gorgona` looks at every spot, half a metre apart, with slanting steps:
  every way a lane could take
  has 7.0 m or more of cliff on end, and 14.5 m in all (the game refuses 4 m on end). By the walkers' and carriers' rule (no ground steeper than 1.2 m up per metre) somebody would have to
  manage ground of 1.99 m up per metre. The game's own check of the same, in the game's own ground: `godot/tests/gorgona_test.gd`.
- **Two plains,** each with one spring. They rise from the shore by 13.5 cm a metre, easing off inland, with
  a little unevenness. Along Adam's blue lines there are low banks 1.2 m high and about 9 m to each side:
  easy to walk over (a bank costs a walk about 20 effort of the 140 a family has for water).
- **The springs were moved a few metres inland** so that each passes "fit for a well and piazza" (20 m or
  more from the water, under 2 m of fall across the piazza's circle): the sketch's [64, 37] is now [58, 31]
  and [-58, -42] is now [-55, -45]. The north-west plain is narrow, so the mountain's foot stands back 11 m
  from that spring.
- **Level 1 resources only,** at the sketch's spots: three fishing grounds (one off each plain, one off the
  north coast), a woods and a quarry rock for each plain. Each quarry rock has a knoll. The north-west woods
  and quarry are at the mountain's foot, on steep ground, as woods and quarries are on the other islands.
- **Names (Claude's picks, for Adam):** the island **Gorgona**; the south-east cove and town **Cala
  Scirocco** (the main one), the north-west **Cala Martina**. Both are real cove names on Gorgona.

## The checks

`python3 tools/island/check_island.py gorgona`:

```
== Gorgona ==  half 132, cell 1, grid 265 x 265; gorgona.bin is 842700 bytes (right size); gorgona.json is 3404 bytes
land 26020 m2 in 1 piece(s); highest point 46.3 m at [-21, -8]; terraced ground 0 m2; land touches the edge of the grid: no
sites:
  cala_scirocco          [  73,  45]  height   0.6 m,   1.3 m from the coast  ok
  cala_martina           [ -49, -64]  height   0.6 m,   1.1 m from the coast  ok
springs (height, metres from the water, fall across a 19 m circle, slope at the spot, metres from the main cove):
  [  58,  31]  height   5.4 m,  21.8 m from the water, fall  1.6 m, slope   8%,  21 m from the main cove  fit for a well and piazza
  [ -55, -45]  height   4.5 m,  21.0 m from the water, fall  0.9 m, slope   4%, 156 m from the main cove  fit for a well and piazza
resources:
  fishing   Fish                         [-127, -36] r 17  height -14.7 m,  -37.3 m from the coast,   0% of its circle is land, mean slope there   0%  at sea or on the shore
  fishing   Fish                         [ 104,  72] r 17  height -16.9 m,  -39.9 m from the coast,   0% of its circle is land, mean slope there   0%  at sea or on the shore
  fishing   Fish                         [ -12, -69] r 14  height -11.0 m,   -6.8 m from the coast,  19% of its circle is land, mean slope there 114%  at sea or on the shore
  woods     Woods                        [ -80,  -6] r 13  height   2.3 m,   10.5 m from the coast,  96% of its circle is land, mean slope there 113%  on land
  woods     Woods                        [  39,  -1] r 14  height   7.6 m,   48.2 m from the coast, 100% of its circle is land, mean slope there  91%  on land
  stone     Quarry rock                  [ -55, -21] r  8  height  19.5 m,   20.3 m from the coast, 100% of its circle is land, mean slope there 185%  on land
  stone     Quarry rock                  [  25,  23] r  8  height  11.7 m,   51.1 m from the coast, 100% of its circle is land, mean slope there  48%  on land
  anchovies Anchovy ground               [ -39, -87] r 14  height  -3.1 m,  -22.1 m from the coast,   0% of its circle is land, mean slope there   0%  at sea or on the shore
within 80 m of the main cove [73, 45]: land 9299 m2; slope under 15%: 2728 m2 in all, largest joined-up area 1183 m2; median slope of the land there 20%
all checks pass
```

`python3 tools/island/island_size.py capraia gorgona`:

```
Capraia: land 45433 m2; buildable (slope up to 0.46, 0.55 above 6 m) 19467 m2; of the buildable ground a family can walk to from a spring: in reach of a well (effort 140) 10429 m2, beyond 9038 m2; families by this measure: 702
  that walkable buildable ground by slope: gentle (under 0.08) 243 m2 (1%), sloping (0.08 to 0.36: houses shrink and may gain a floor) 11214 m2 (58%), steep but buildable (over 0.36) 8010 m2 (41%)
  can the first spring be walked to from the others (no sea, nothing steeper than 1.2)? YES
  and if a walker could manage half as steep again (1.8)? YES
Gorgona: land 26020 m2; buildable (slope up to 0.46, 0.55 above 6 m) 11255 m2; of the buildable ground a family can walk to from a spring: in reach of a well (effort 140) 9580 m2, beyond 0 m2; families by this measure: 479
  that walkable buildable ground by slope: gentle (under 0.08) 1076 m2 (11%), sloping (0.08 to 0.36: houses shrink and may gain a floor) 7802 m2 (81%), steep but buildable (over 0.36) 702 m2 (7%)
  can the first spring be walked to from the others (no sea, nothing steeper than 1.2)? no
  and if a walker could manage half as steep again (1.8)? no
Gorgona holds 68% of Capraia's most (479 of 702 families)
```

The plan gave about 643 for Capraia and 386 for the draft by this kind of measure; this script gives 702
and 420. The difference is in what counts as buildable (this script uses the game's present limits: 0.46 at
the shore, 0.55 above 6 m). The shares are the same: the draft is 60% of Capraia by both. Gorgona as made
is 68%, inside the 50 to 75% Adam asked for.

## What is a guess, what reads wrong

- **Heights are Claude's picks** (Adam asked for lower ones on 26 Dec 2026: Y10).
- **The blue lines were read as crests of low banks.** They could be stream gullies. At 1.2 m they are
  lower than the 2 to 3 m first thought of: higher banks made strips too steep for houses on the plains.
- **The plains are almost all "sloping"** (82% between 0.08 and 0.36; 11% gentle; 7% steep but buildable),
  so most houses there shrink a little and may gain a floor, as Adam asked. About 120 m2 well inside the
  plains is too steep for a house: nearly all of it the south-east quarry knoll.
- **Almost no cistern ground:** all the buildable ground is in reach of the two wells.
- **The north-west plain is small** (about a fifth of the buildable ground). Its woods lie at the far
  south-west end of its strip of low ground.

## Anchovy ground (F4, v1.214)

`godot/data/islands/gorgona.json` was given one anchovy ground at [-39, -87] by hand (in the sea off Cala
Martina). `make_island4.py` does not know it: if the island is made again, add it back.

## In the game (N2, v1.210)

- Place in the sea: (-40, -560) in `godot/data/sea.json`, last in the list. 561 m from Capraia's middle,
  615 m from Palmaria's, 920 m from Giannutri's.
- Scripted towns: `godot/data/play.json` -> `test_islands.gorgona` (south-east) and `gorgona_west`.
- Run: `godot --path godot -- --play --playtest --chart --playisland=gorgona --playisland=gorgona_west --gorgonatest`
- Rule test: `godot --headless --path godot -s tests/gorgona_test.gd`
