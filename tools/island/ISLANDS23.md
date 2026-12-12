# Islands 2 and 3: Giannutri and Palmaria (weekend-run-plan.md, J2)

Made 11 Dec 2026 on branch `run/J2-assets`. Only new files; nothing is wired into the game.
Both islands are fixed ground files made the same way as Capraia's.

## Files

| File | What it is |
|---|---|
| `tools/island/make_island2.py` | A copy of `make_island.py` with small additions (below). `make_island.py` is untouched. |
| `tools/island/giannutri_source.json`, `palmaria_source.json` | What each island is built from (outline, ridge, coves, building ground). |
| `godot/data/islands/giannutri.bin` (696,972 bytes), `palmaria.bin` (446,988 bytes) | The ground: three float32 grids, exactly what `island.gd` reads. Capraia's is 1,778,700 bytes. |
| `godot/data/islands/giannutri.json` (about 4.6 kB), `palmaria.json` (about 3.5 kB) | What the game reads about each island; same keys as `capraia.json`, plus `springs`. |
| `tools/island/check_island.py` | Prints the checks below from the .bin and .json. |
| `docs/progress/island-giannutri-map.png`, `island-palmaria-map.png` | The generator's previews (north up, 2 pixels a metre). |
| `docs/progress/islands-2-3-maps.png` | Both side by side at the same scale, with sites, springs and resources marked. |

To make them again:

    python3 tools/island/make_island2.py tools/island/giannutri_source.json
    python3 tools/island/make_island2.py tools/island/palmaria_source.json
    python3 tools/island/check_island.py giannutri palmaria

(Needs numpy, scipy and PIL. `check_island.py capraia` also works; it reads Capraia's springs from `households.json`.)

## The numbers

| | Giannutri | Palmaria | Capraia (for comparison) |
|---|---|---|---|
| `half` / `cell` | 120 / 1.0 | 96 / 1.0 | 192 / 1.0 |
| Grid | 241 x 241 | 193 x 193 | 385 x 385 |
| Size of the land | about 178 m by 234 m | about 152 m by 186 m | about 210 m by 376 m |
| Land area | 15,277 m2 | 17,688 m2 | 45,433 m2 |
| Highest point | 23.3 m at [-1, 87] | 39.9 m at [-17, 29] | 74.4 m |
| Gentle ground (slope under 15%) within 80 m of the main cove, largest joined-up area | 4,018 m2 | 3,559 m2 | 1,482 m2 |
| Main cove | Cala dello Spalmatoio [13, -39] | Terrizzo [-6, -61] | port cove [74, -78] |
| Second cove | Cala Maestra [-65, -39] | Cala del Pozzale [43, 46] | Cala del Ceppo [61, 64] |
| Springs | [2, -56] (well spot), [-50, -42], [38, -66], [24, 60] | [-2, -36] (well spot), [30, 44], [36, -30], [50, 20] | in households.json |
| Start view (target x, y, z, yaw, pitch, distance, field of view) | [8, 2, -48, 48, -36, 100, 44] | [-4, 2, -46, 172, -36, 100, 44] | [78, 2, -54, 72, -36, 100, 44] |

`half`: Capraia's grid is 192 for land that reaches 188 (2% of sea margin at its capes). Giannutri's land
reaches 117, so 120. Palmaria's reaches 93; I used 96 rather than 95 so the ground is exactly four of
the game's 48 m tiles across. The sea bed does not reach its full depth at the nearest edge of
either grid (the same is true at Capraia's capes).

Giannutri's highest point is 31% of Capraia's (the brief asked for a third to a half; it is a low island).

### Output of `check_island.py giannutri palmaria`

```
== Giannutri ==  half 120, cell 1, grid 241 x 241; giannutri.bin is 696972 bytes (right size); giannutri.json is 4589 bytes
land 15277 m2 in 1 piece(s); highest point 23.3 m at [-1, 87]; terraced ground 994 m2; land touches the edge of the grid: no
sites:
  cala_dello_spalmatoio  [  13, -39]  height   0.4 m,   0.9 m from the coast  ok
  cala_maestra           [ -65, -39]  height   0.5 m,   2.1 m from the coast  ok
springs (height, metres from the water, fall across a 19 m circle, slope at the spot, metres from the main cove):
  [   2, -56]  height   2.3 m,  21.1 m from the water, fall  1.5 m, slope   8%,  20 m from the main cove  fit for a well and piazza
  [ -50, -42]  height   1.8 m,  12.5 m from the water, fall  2.6 m, slope  12%,  63 m from the main cove  on land
  [  38, -66]  height   3.6 m,  17.3 m from the water, fall  2.5 m, slope  13%,  37 m from the main cove  on land
  [  24,  60]  height   3.8 m,   8.5 m from the water, fall  8.3 m, slope  43%, 100 m from the main cove  ring reaches the sea
resources:
  stone     Quarry rock                  [   2,  90] r  9  height  21.7 m,   13.5 m from the coast, 100% of its circle is land, mean slope there  86%  on land
  woods     Woods                        [ -36, -66] r 12  height   5.3 m,   10.3 m from the coast,  98% of its circle is land, mean slope there  28%  on land
  woods     Woods                        [ -14,  72] r 14  height  20.9 m,   18.1 m from the coast, 100% of its circle is land, mean slope there  59%  on land
  fishing   Fishing ground               [  38, -20] r 22  height  -4.0 m,  -26.6 m from the coast,   0% of its circle is land, mean slope there   0%  at sea or on the shore
  fishing   Fishing ground               [ -88, -52] r 22  height  -4.0 m,  -21.3 m from the coast,   0% of its circle is land, mean slope there  62%  at sea or on the shore
  fishing   Fishing ground               [  16,  16] r 24  height  -4.0 m,  -29.8 m from the coast,   0% of its circle is land, mean slope there   0%  at sea or on the shore
  vines     Vine slopes                  [ -33,   8] r 14  height  10.2 m,   16.5 m from the coast, 100% of its circle is land, mean slope there  45%  on land
  vines     Vine slopes                  [   6,  62] r 12  height  10.2 m,   17.3 m from the coast, 100% of its circle is land, mean slope there  68%  on land
  shellfish Shellfish beds               [  21, -31] r  9  height  -1.8 m,   -9.4 m from the coast,   0% of its circle is land, mean slope there   0%  at sea or on the shore
  shellfish Shellfish beds               [ -71, -43] r  8  height  -0.7 m,   -4.9 m from the coast,  14% of its circle is land, mean slope there  19%  at sea or on the shore
  lemons    Lemon terraces               [  27,  76] r 11  height   8.9 m,   21.3 m from the coast, 100% of its circle is land, mean slope there  41%  on land
  fibre     Fibre field (placeholder)    [  56, -74] r 10  height   5.6 m,   14.5 m from the coast, 100% of its circle is land, mean slope there  15%  on land
within 80 m of the main cove [13, -39]: land 9309 m2; slope under 15%: 4361 m2 in all, largest joined-up area 4018 m2; median slope of the land there 17%
all checks pass
== Palmaria ==  half 96, cell 1, grid 193 x 193; palmaria.bin is 446988 bytes (right size); palmaria.json is 3480 bytes
land 17688 m2 in 1 piece(s); highest point 39.9 m at [-17, 29]; terraced ground 763 m2; land touches the edge of the grid: no
sites:
  terrizzo               [  -6, -61]  height   0.5 m,   1.2 m from the coast  ok
  pozzale                [  43,  46]  height   0.4 m,   0.7 m from the coast  ok
springs (height, metres from the water, fall across a 19 m circle, slope at the spot, metres from the main cove):
  [  -2, -36]  height   2.4 m,  26.2 m from the water, fall  1.4 m, slope   7%,  25 m from the main cove  fit for a well and piazza
  [  30,  44]  height   1.6 m,  13.6 m from the water, fall  3.3 m, slope  10%, 111 m from the main cove  on land
  [  36, -30]  height   4.6 m,  34.7 m from the water, fall  2.3 m, slope  11%,  52 m from the main cove  on land
  [  50,  20]  height   3.8 m,  10.3 m from the water, fall  7.0 m, slope  38%,  98 m from the main cove  on land
resources:
  stone     Portoro quarry               [  16,  70] r 10  height  15.0 m,   18.4 m from the coast, 100% of its circle is land, mean slope there  80%  on land
  stone     Quarry rock                  [ -14,  30] r 11  height  38.6 m,   15.9 m from the coast, 100% of its circle is land, mean slope there 129%  on land
  woods     Woods                        [  28,  -4] r 18  height  10.0 m,   34.6 m from the coast, 100% of its circle is land, mean slope there  34%  on land
  woods     Woods                        [ -36, -40] r 13  height   8.2 m,   30.7 m from the coast, 100% of its circle is land, mean slope there  68%  on land
  fishing   Fishing ground               [   2, -84] r 16  height  -4.0 m,  -17.7 m from the coast,   0% of its circle is land, mean slope there   0%  at sea or on the shore
  fishing   Fishing ground               [  86, -46] r 20  height  -4.0 m,  -17.9 m from the coast,   4% of its circle is land, mean slope there  47%  at sea or on the shore
  vines     Vine slopes                  [   8,  24] r 13  height  21.6 m,   38.2 m from the coast, 100% of its circle is land, mean slope there  57%  on land
  vines     Vine slopes                  [  46, -22] r 15  height   6.2 m,   28.7 m from the coast, 100% of its circle is land, mean slope there  18%  on land
  shellfish Shellfish beds               [  -6, -68] r  9  height  -0.8 m,   -5.8 m from the coast,  16% of its circle is land, mean slope there  15%  at sea or on the shore
within 80 m of the main cove [-6, -61]: land 11713 m2; slope under 15%: 3598 m2 in all, largest joined-up area 3559 m2; median slope of the land there 27%
all checks pass
```

What the main spring's line means: both main springs are 20 to 45 m from the water, over 1.5 m above the
sea, and the ground falls 1.5 m (Giannutri) and 1.4 m (Palmaria) across the 19 m circle a well's piazza
covers. The other springs are on land but not all are level enough for a piazza: on Giannutri
[-50, -42] at Cala Maestra falls 2.6 m across the circle and is 12.5 m from the water, and [24, 60]
is on a steep slope near the shore; on Palmaria [30, 44] at Pozzale falls 3.3 m and [50, 20] is on a slope.

## What is real, what is a guess

- **Giannutri's outline** is the trace given in `claude/weekend-run-plan.md`, used unchanged.
  `Rio-reference/islands/` did not exist when this was made, so the trace was not checked against a
  map picture. The generator rounds the corners (as for Capraia). Cala dello Spalmatoio comes out as
  the corner of the bay rather than a narrow inlet, because that is how the trace draws it; the site
  is at [13, -39] on the generated shore (the brief said about [15, -34], which is 3 m out in the water).
- **Palmaria's whole outline is a STAND-IN.** There was no map. I drew a triangle from what is known
  of the real island: a bay on the north for Terrizzo, a notch on the south-east for Pozzale, a small
  dent on the east (Cala della Fornace), a broken cliff coast on the west and south-west. Nothing in
  it is traced. It should be replaced when Adam gives a map; the same source file takes a new outline.
- **All heights** on both islands are Claude's picks (ridge lines and their heights, the cliffs, the
  gently sloping building ground). The real Giannutri would be about 7 m high at this scale and the
  real Palmaria about 19 m.
- **Every resource and every spring position** on both islands is Claude's guess for Adam to review.
  "Portoro quarry" is on Palmaria's south end at [16, 70]; the second stone spot is behind the west
  cliffs at [-14, 30]. Giannutri has one fibre spot marked as a placeholder, as Capraia has in the
  G-run branches, and one lemon terrace on the east slope of the south lobe, with the
  `placeholder_lemon_trees` block copied from Capraia's file on `run/G8` (it is not yet in `godot-v1`).
- **`marks`** (sign colours and words) are copied from Capraia's file on `run/G8`, which has the
  lemons and fibre entries. `crags.tries` and `boulders.tries` are Capraia's numbers scaled down by
  grid area (10,000 and 2,000 for Giannutri; 6,500 and 1,300 for Palmaria); boulders start above 4 m
  on Giannutri because it is low. `camera_far` and `ground` are Capraia's.
- **`start_view`** has not been seen in the game. The yaw was worked out from `orbit_camera.gd`
  (0 = camera south of the target, 90 = east of it): Giannutri's camera sits to the south-east over
  the bay, Palmaria's to the north over the Terrizzo bay. They may need a nudge.

## What the copied generator changes (`make_island2.py`)

Each addition is off unless the source file asks for it; Capraia's source would give the same ground.

1. No cove has to be called "ceppo": terraces keep clear of every cove with `"site": true`.
2. A cove may have `"both_sides": true`, so its valley is also cut on the cliff side of the ridge
   (Cala Maestra is on Giannutri's outer, cliff side).
3. `flats`: gently sloping building ground. Within `radius` of `at` the ground is lowered to at most
   `base` + `grade` x (metres from the point `from`), fading out at the edge; it never raises ground.
   When there are flats the whole height grid gets one light smoothing pass (1 m) afterwards.
4. `contour`: the spacing of the height lines in the preview (5 m for Giannutri).
5. The height grid is no longer saved to `/tmp`.
6. `coast_smooth`: how often the outline's corners are rounded (not used; 2 as before).

The generator still has one ridge line with a cliff side and a gentle side. Giannutri's ridge follows
the crescent from the north-east arm round the west to the south lobe, so the outer coast is the
cliff side and the bay is the gentle side.

## What reads wrong or is not done

- Nothing was run in Godot: the files have the right size and keys, but no one has seen these islands
  drawn in the game. Terraces, crags and boulders are untested there.
- Giannutri's south lobe is steep (slopes of 40 to 90% on most of it), like Capraia's upper slopes. The
  vines, lemons, woods and stone there are on steep ground.
- Giannutri's waist is narrow (about 35 m) with a 10 m ridge, so both its sides are steep.
- Cala Maestra's level patch is small: about 20 m across.
- Palmaria's building ground is a band along the north, about 70 m by 25 to 40 m; a 150 m lane has
  to bend or run east towards [45, -55].
- Real elevation data was not tried (the plan's "tried once"): both are built from the outline.
