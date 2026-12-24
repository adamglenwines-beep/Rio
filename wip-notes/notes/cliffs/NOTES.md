# FROM THE LEAD, 24 Dec 09:35 UTC: I am publishing your commit 596e7775 now, with one change of mine in cliff_look.json
At 40 m the thinner bushes showed the round lumps inside them ("green eggs"), which the picture Adam approved hardly has. So: bush leaves [240, 90, 36], copies [0.04, 0.16], inside 0.3 (dark middle). Please take these
numbers over in wt-cliffs, do not thin the bushes any further, and hand in what you have measured. Anything you still mend after 596e7775 goes out as a follow-up.

# FROM THE LEAD, 24 Dec 08:00 UTC: Adam has seen try 4 and says "Cliffs approved, great work"
The look stays exactly as it is in cliffs-try4-before-after.jpg (commit 112b860b). No more changes to the look; mend only plain faults (something in the air, in a lane, in a boat's way, a crash).
Finish the checks quickly and hand in: the cliffs are the NEXT version to be published, on by default, on all four islands. Speed: win time back only where it cannot be seen; if it is still slower than v1.339 after that,
it is published all the same with the numbers. So do not wait for a long timing: two turns each are enough; commit what you have now, and say what is not measured.

# Notes on the sea cliffs (chunk D1)

## Try 1 (23 Dec 2026, about 7 hours of machine time, half of it waiting)

### What was built
The cell blocks are out. The ground is now taken as a solid, the rock is pushed out of it in 3D and meshed evenly over the face itself
(surface nets, a point every 0.75 m; Gorgona 1.0 m, Palmaria 0.8 m), so a sheer face gets as many points as a gentle one. Checked first: the old
skin did stand on a flat half-metre grid seen from above, which gave the "organ pipes".

- **Whole face first.** Slow ribs and hollows (26 x 60 m, 0.9 m), leaning faces (14 x 26 m, 1 m), a few deep clefts (30 m apart, up to 95 m long, 4 m deep),
  the smooth ground turned into flat plates that meet at edges (6 x 15 m).
- **Beds.** One family, 70 degrees steep, whose lean drifts slowly with the place. The slabs are one tile of 40 x 80 m (slabs of very uneven width, thin-bedded
  strips, four cracks that run the whole length). The same tile pushes the rock out (coarse part) and is a picture (`textures/cliff_slabs.webp`: slope,
  openness, grey) for what is too fine for the points, so shape and picture always agree.
- **Shader** `shaders/cliff_solid.gdshader`: normals from the solid (no facets), greys by slab and stretch, streaks down the face, cream, a little
  rust, stains, a stained band at the water, moss in the wider cracks, stone grain drawn out along the beds.
- **Light.** By day the rock takes only a share of the sky's blue light and has a little warm light of its own; at night it is lit as everything is; under a
  low sun it is a little cooler by itself, or grey stone looked like brick (`Cliffs.daylight`).
- **Foot.** Low broken blocks in the skin itself (2 to 4 m out, under real cliffs only), and on it loose angular blocks (`scripts/cliff_stone.gd`: eight shapes, about
  35 triangles each, in the rock's own colours). The same blocks, small, where the rock ends in the grass.
- **Bushes** of their own (`scripts/cliff_bush.gd`): cushions with a hanging tail, along the top edge, on ledges, in cracks. One mesh with three
  drawings, by distance.
- **No plain grey strip.** The ground draws rock only under the skin (a map of how much each metre is rock); elsewhere, however steep, grass, earth and
  small stones.
- **Built things.** Rock still sinks away where something is built. New: the low rock at the water also makes room for piers, docks, breakwalls, quays, boat ramps
  and berths (`Cliffs.keep_clear`, the same shapes as `SeaRocks`), and no rock stands nearer than 1.6 m to a square where a boat's middle may pass.
- `--blockcliffs` shows the blocks of v1.339 (data `kit/cliffs/<island>_blocks.res`, moved, not copied); `--oldcliffs` as before.

### Numbers
| | v1.339 | now |
|---|---|---|
| triangles, Capraia / Gorgona / Palmaria / Giannutri | 169,562 / 137,676 / 44,924 / 39,198 | 85,226 / 95,706 / 25,356 / 21,358 |
| all four | 391,360 | 227,646 |
| pieces (drawing orders) | 63 / 43 / 25 / 34 | 33 / 20 / 12 / 17 |
| files | 5.90 MB | 5.08 MB, and 0.52 MB for the slab picture; the old 5.90 MB stay in the repo under another name (no growth) |

Drawing orders and million triangles in the frame, PC renderer, 1600x900: see COUNTS at the end.

### Commands
- Bake: `tools/cliffs/bake.sh` (all four, 5 minutes on a quiet machine), `tools/cliffs/bake.sh capraia` (one). Gives the same files to the last byte each time.
- Only pack again (after `spare` or `copies`): `godot --headless --path godot -s res://tools/pack_cliffs.gd -- --from=<work folder>`; keep the work folder with
  `CLIFF_WORK=<dir>` in front of bake.sh.
- Pictures: `tests/qa/cliff_views.gd` (its head comment lists the options), started with
  `/tmp/claude-0/s/327723596098/scratchpad/cliffs/lab/game2.sh new|old <absolute out dir> <absolute log> [--only=...] [--view=...] [--look=...]` (takes the heavy lock).
  Under load ten views do not fit into ten minutes: five at a time.
- Quick look at the rock alone, OpenGL, no lock: `MESH=res://kit/cliffs/capraia.res T=300 lab/quick.sh gl <name> --plants=1 --frames=3 --view=name,x,y,z,yaw,pitch,dist,hour`.
- How near rock and blocks stand to boats: `python3 py/boats2.py`.
- `py/layout.py` lays out `cliff_look.json solid` with its texts. Change numbers in the file by hand or by script, then run it.

### The fixed views (x, y, z looked at; yaw, pitch; metres off; hour)
- west-150-noon / -evening: -66,20,-60; -70,-14; 150; 11.5 / 17.5 (the west cliff of Capraia at its sheerest)
- west-40-noon / -evening: -69,20,-60; -75,-8; 40; 11.5 / 17.5
- cala-150-noon / -evening: 8,12,120; 50,-20; 150; 11.5 / 17.5 (the coast by Cala)
- cala-40-noon / -evening: 6,12,124; 50,-16; 40; 11.5 / 17.5
- west-20-evening: -70,14,-62; -80,-6; 20; 16.5
- terraces-noon: 16,14,80; 45,-30; 70; 11.5
Old pictures: `cliffs/old/<view>.jpg`; new ones: `cliffs/new/<view>.jpg`.

### Tried, and not better
- Stronger ribs and faces: turns to lumps and draped cloth. Narrow deep clefts: saw-tooth edges at this point spacing.
- Longer slabs with their own chance offsets; distance from the rock's edge measured along the face: lines wobble, spots.
- Normals turned twice as far by the slab picture: muddier, bluish creases.
- Godot's own `generate_lods()`: hardly any reduced copies for slabs with sharp edges (see claude/engine-facts.md).

### What to try next
- Relief that shows from 20 m: real steps of 0.3 to 0.6 m at the edges of the great slabs only (cut in as planes, not as a height), with points put on the edge itself.
- On gentle rock (right half of cala-40) let the beds be cut by the slope as flat planes, so that lines run straight, not like folds.
- A higher, wilder foot as in photo 1 where no boat ever comes (3 to 5 m high), perhaps as its own noise with sharp crests.

## Try 1 finished (23 Dec, 22:10 UTC, by a second helper)
- The safety copy commit 425bd4dc IS the finished try 1 (tree clean). The last edits were colours and shader only (earth over the rock's rim, no mirrored sky); no new
  bake was needed (`solid.shape` unchanged since the .res files were packed).
- All ten pictures in `new/` are from this state; the old ones in `old/`. Sheets old|new: tmp/s1.jpg, s2.jpg, s3.jpg (`py/sh2.py out width columns files...`).
- Pictures need no lock on a small new town: `lab/game3.sh new <out> <log> --only=...` (game2.sh without the lock).
- An experiment with ribs 1.7 m, faces 1.9 m, clefts 5 m (tmp/e01.jpg, right) changes next to nothing: the shape numbers must go up much more, or steps be cut in.
- Rule tests: cottages 55, gorgona 17, quay 29, piers 36, breakwall 15, docks 27: 0 failed.
- COUNTS (PC renderer, noon, drawing orders / million triangles in the whole frame, v1.339 -> now): west-150 592/1.081 -> 579/0.826; west-40 826/1.322 -> 811/1.157;
  cala-150 676/1.152 -> 657/0.818; cala-40 569/1.281 -> 550/0.978.
- TIMING: `lab/turns.sh N` (old and new taking turns). Only one turn each got through, with the machine at load 17: work of the processor for a frame, old -> new:
  west-150 2.20 -> 2.11 s, west-40 3.02 -> 2.46, cala-150 2.96 -> 3.34, cala-40 2.33 -> 2.14. Noise is as large as the differences (west-150 old gave 2.95 the second time):
  no sign of slower, not proven. Do it again on a quiet machine before merging.
- Falls short beside photo 1: see "What to try next" above; also: too smooth and even (long parallel lines drawn on a round body, like wood or cloth on gentle rock at
  cala-40), cracks too evenly spaced, no big step, hollow or broken part in a face; the foot is a thin row of blocks; the bushes few; the west face warm brown in the evening.

## Try 2 (23 Dec, from 22:12 UTC)
- New way: tools/cliffs/masses.py. Cliff = buttresses (own straight bed frame each) > slabs > parts, each a flat plane fitted to the ground; gullies between some. Meshed by
  dual contouring (sharp edges), thinned by godot/tools/thin_cliffs.gd (called by make_cliffs.py), points doubled at edges. Plates, ribs, drift, V are gone.
- lab: `lab/go.sh name` (bakes Capraia with look_new.json into b2/, quick OpenGL sheet tmp/it_<name>.jpg; TILE=1 also remakes the slab picture); numbers: `py/layout2.py key=value ...`
  (writes look_new.json AND the repo's cliff_look.json with its texts from py/abouts.py). Into the game: copy b2/capraia.* to pk/ and run pack_cliffs.gd --from=pk. In the game, PC renderer:
  `lab/pc3.sh outname view,view` (tmp/outname/).
- lab.sh vk goes through the shared lock (keep it so).

### Try 2: numbers, commands, what falls short (23 Dec, 23:30 UTC)
| | v1.339 | try 1 | try 2 |
|---|---|---|---|
| triangles, Capraia / Gorgona / Palmaria / Giannutri | 169,562 / 137,676 / 44,924 / 39,198 | 85,226 / 95,706 / 25,356 / 21,358 | 117,893 / 89,742 / 34,760 / 23,006 |
| all four | 391,360 | 227,646 | 265,401 |
| pieces (drawing orders) | 63 / 43 / 25 / 34 | 33 / 20 / 12 / 17 | 29 / 17 / 13 / 17 |
| files | 5.90 MB | 5.08 MB + 0.52 MB | 9.65 MB + 0.52 MB (points are doubled at every sharp edge); the 5.90 MB of v1.339 stay as *_blocks.res |

- In the frame, PC renderer, drawing orders / million triangles, v1.339 -> try 2 at noon: west-150 592/1.081 -> 573/0.851; west-40 826/1.322 -> 810/1.245; cala-150 676/1.152 -> 656/0.842;
  cala-40 569/1.281 -> 547/1.016.
- Rock above water comes no nearer than 1.0 m to a square where a boat's middle may be (`python3 py/boats2.py bake3`), 1.6 m for 99 of 100 points.
- Rule tests: cottages 55, gorgona 17, quay 29, piers 36, breakwall 15, docks 27: 0 failed.
- Bake all four: `CLIFF_WORK=<dir> tools/cliffs/bake.sh` (about 2.5 minutes). One, with pictures from the game: `lab/all.sh <name> <view,view>` (NOBAKE=1: pictures only; tmp/<name>/ and the sheet tmp/<name>.jpg).
- Pictures: new/ = try 2, try1/ = try 1, old/ = v1.339. Work folder of the bake: bake3/.
- A blue-grey stone that stuck to the west wall was one of the game's own fallen rocks (main.gd _island_boulders); those over 2 m up are left out now.
- Flags --blockcliffs and --oldcliffs looked at in the game: still right (592 / 1.081 M at west-150-noon with --blockcliffs, exactly v1.339).
- TIMING of try 2: NOT done. The shared lock was held by other helpers for most of an hour; only one turn of the old version got through (work per frame 2.06 / 2.06 / 2.60 / 2.28 s for west-150,
  west-40, cala-150, cala-40 at noon) and none of the new. `lab/turns.sh 3` on a quieter machine. Counts are all below v1.339.
- The game closes with "Aborted" (rc 134) after the pictures, in v1.339 as well.
- Falls short beside photo 1: foot still thin and low (boats' hulls and quays leave 1.6 to 3 m); gullies few and shallow, big shape from 150 m still one even wall; small loose-looking teeth in the narrow
  clefts (cala-40, middle) and on gentle rock (cala-40, lower right); some seams wavy with a green moss line that follows them (west-20, cala-40 left); streaks bend like cloth at the far left of west-40
  and upper right of cala-40; west face still brown in the low sun; cala in the evening dark and bluish; Gorgona's top is spiky (its ground is).
- Next: two or three deep gullies placed by hand on the west face; no teeth (clefts narrower than 1.5 steps closed or widened); moss only where a seam is also a ledge; seams between parts straight.

## Try 3 (24 Dec, from 00:13 UTC)
- NEW WAY, works: the rock's fine shape is no longer in triangles but in two pictures of each island's own rock (which way the true rock looks, straight in space; streaks and open air), a dot every ~10 cm,
  plus three CC0 scans of real sea cliffs from Poly Haven (marble_cliff_05, _04, _06; metres-true sizes) at 1 cm a dot. Files: tools/cliffs/{solid.py (numba), atlas.py, scans.py, masses.py, make_cliffs.py}.
  strata.py and cliff_slabs.webp are out. `pip install numba` was needed. Capraia bakes in under 3 minutes: 55,800 triangles (v1.339: 169,600).
- lab/b3.sh name [box]: bake with look_new.json into b3/ and quick pictures (OpenGL, tmp/it_<name>.jpg); NOBAKE=1 pictures only. lab/in3.sh name views: into the game, PC renderer, sheet tmp/<name>.jpg.
  py/setn3.py key=json ...: changes look_new.json. The repo's cliff_look.json is a copy of look_new.json until the end; then py/layout3.py lays it out with its texts.

### Try 3: numbers, commands (24 Dec, 02:10 UTC)
| | v1.339 | try 2 | try 3 |
|---|---|---|---|
| triangles, Capraia / Gorgona / Palmaria / Giannutri | 169,562 / 137,676 / 44,924 / 39,198 | 117,893 / 89,742 / 34,760 / 23,006 | 67,721 / 66,476 / 20,435 / 16,822 |
| all four | 391,360 | 265,401 | 171,454 |
| pieces (drawing orders) | 63 / 43 / 25 / 34 | 29 / 17 / 13 / 17 | 29 / 17 / 13 / 17 |
| files | 5.90 MB | 9.65 + 0.52 MB | 5.1 MB .res + 7.2 MB pictures of the rock + 2.9 MB pictures of stone = 15.2 MB; the 5.9 MB of v1.339 stay as *_blocks.res |
- In the frame at noon, drawing orders / million triangles, v1.339 -> try 3: west-150 592/1.081 -> 573/0.841; west-40 826/1.322 -> 810/1.182; cala-150 676/1.152 -> 656/0.839; cala-40 569/1.281 -> 547/0.980.
- Rock above water: nearest square where a boat's middle may be 1.4 m (all four islands), loose blocks 1.9 m (`python3 py/boats2.py b3`).
- What made the difference, in the order it helped: fine shape in a picture of directions instead of triangles; scans of real cliffs at their true size; great cracks nearly the whole height (every 3rd or 4th);
  gullies between nearly all buttresses, darker inside and with bushes; the foot's hollow spread over 24 m of height (8 m made a dark flat stripe above the water); grey taken from photo 1
  (its rock measures 125,131,132; ours was 160,140,113 at cala-40 at noon).
- Bake all: `tools/cliffs/bake.sh` (needs numba). In the lab: `lab/bake4.sh name isles...` (into b3/, log tmp/b4_<name>.log), `I="capraia gorgona palmaria giannutri" lab/in3.sh name views` (into the game + pictures).
  `lab/pk3.sh isles...` only puts b3/ into the game. `python3 py/setn3.py key=json ...` then `python3 py/layout3.py` (writes the repo's cliff_look.json with its texts).
- Quick look in the PC renderer without the game: `NOBAKE=1 R3=vk X="--plants=1" R=1280x720 F=8 lab/b3.sh name` (2.2 GB instead of 4.3).

### A word from the lead (24 Dec, 02:34 UTC), for whoever makes the next change
- Seen in tmp/gp.jpg: Capraia's rock is very good. **Gorgona's high walls look like a row of upright organ pipes** (many narrow ribs, all standing straight up, all the same width, a spiky top). The plan names organ
  pipes as a fault. There the beds should lean (one slant for the whole wall, 60 to 75 degrees, not 90), the ribs be fewer and broader with some large smooth faces between them, and some cracks cross them. The top
  edge calmer if that can be done in the skin alone (the ground itself stays as it is). Giannutri and Palmaria: look at them from their own beaches too, not only from above.
- Code read by the lead: fine.
- Rule tests on try 3: cottages 55, gorgona 17, quay 29, piers 36, breakwall 15, docks 27: 0 failed (`lab/rt.sh`).
- Pictures: new/ = try 3, try2/ = try 2. In the repo: docs/progress/plots-checks-cliffs/cliffs-try3-before-after.jpg.
- Falls short beside photo 1: the west face between its gullies is still fairly even, few cracks run its whole height; from 20 m the fine cracks of the scan look drawn on, not cut in; smooth rounded parts
  here and there look like cloth (far left of west-40, left of cala-40); the foot is low (hulls need 1.4 m) and its loose stones lie in small heaps; evening: west brownish pink, cala dark and a little green-blue
  (look.evening); a dark blue patch in one cleft of cala-40 (left); bushes are clumps with big pointed leaves at 20 m; Gorgona is a row of spikes because its ground is.
- Next: look.evening nearer [0.82, 0.98, 1.12]; crack share great up on sheer faces only; sharper corners (shape.round, worn) on smooth buttresses; own leaf picture for bushes close by.
- Timing: `lab/turns3.sh 2` (through pl.sh, old and new taking turns).
- TIMING, one turn each at noon, processor seconds for a frame (west-150, west-40, cala-150, cala-40): v1.339 1.89 / 2.19 / 2.53 / 2.29; try 3 with its pictures unpacked 2.19 / 2.16 / 2.98 / 2.41; as it is in the
  repo (BPTC, which a real card unpacks for nothing but the cloud by program) 4.85 / 5.76 / 5.88 / 7.09. The rock's shader alone (`lab/bs.sh`, 960x540): v1.339 0.77 to 1.15 s, try 3 0.79 s unpacked, 4.1 s packed.
  For a fair timing in the cloud: compress/mode=1 in kit/cliffs/*.import and textures/cliff_*.import, import, time (`lab/fair.sh`), then git checkout the .import files and import again.
- Video memory for the pictures: about 90 MB packed, about 350 MB unpacked.

## Try 4 (24 Dec, from 03:36 UTC): flat slabs
- Found by py/why.py: only half the west face was flat faces; the rest followed the smooth offset of the ground (limits at the foot, brow, rim) = the "cloth". The other half of the cloth look was PAINT: broad soft dark
  streaks looked like folds (compare X="--plain=1").
- Mended: (1) under the rock the ground gives way up to 2.6 m (drawing only: a second map in .cover, vertex alpha, shaders/field.gdshader + cliff_gone.gdshaderinc), so planes and gullies may cut in; (2) each flat face is
  placed inside the room it has (masses.py one(): room before, Isle.free; behind, into); (3) cracks sit at the slabs' edges (shape.seam); (4) rim distance smoothed, no flutes at the brow; (5) spikes of the ground cut off
  (shape.spike, Gorgona); (6) stains run straight down each slab (solid.runs, stains); (7) scan's fine cracks apart in alpha of cliff_smooth_c.webp (look.lines_by); (8) sun's light on rock tinted in light(); (9) bushes of sprigs.
- lab/f4.sh name: quick loop, two test stretches only, about 3 minutes. V="--view=..." X="--plain=1" NOBAKE=1.
- Then, after looking in the game: (10) rock hanging by a thread is taken off (make_cliffs.loose, no_islets: two chunks hung in the air at the north headland; Capraia 53 m3, Gorgona 194 m3); (11) five trees stood on needles
  of ground that the rock had cut off and hung in the air: no longer drawn (Cliffs.hangs, plants.tree_sink); the rules are not touched; (12) bushes are not placed on rock that was taken off.
- "Gorgona a row of cones" in cala-150: that is NOT the cliffs. It is the island as it is drawn before it is charted (X3: rocks hidden, chart shader), dot for dot the same in v1.339. To see its real rock: `--nochart`.
  From close by (isl2/gw, gs) Gorgona is now great flat walls with slanted cracks, no organ pipes, no spikes.
- Numbers of the final bake: see the table. `lab/chain6.sh` = pack, ten views, other islands, the two old-rock switches. py/loose.py, py/fins.py, py/lo.py look for loose rock; py/where.py finds high faces to picture.

| | v1.339 | try 3 | try 4 |
|---|---|---|---|
| triangles, Capraia / Gorgona / Palmaria / Giannutri | 169,562 / 137,676 / 44,924 / 39,198 | 67,721 / 66,476 / 20,435 / 16,822 | 78,725 / 58,492 / 19,344 / 17,394 |
| all four | 391,360 | 171,454 | 173,955 |
| pieces (drawing orders) | 63 / 43 / 25 / 34 | 29 / 17 / 13 / 17 | 28 / 17 / 14 / 16 |
| files | 5.90 MB | 15.2 MB | 5.3 MB .res + 7.9 MB pictures of the rock + 3.3 MB pictures of stone = 16.5 MB (+1.3 MB on try 3); v1.339's 5.9 MB stay as *_blocks.res |
- Whole frame, drawing orders / million triangles, noon, v1.339 -> try 4: west-150 592/1.081 -> 570/0.841; west-40 826/1.322 -> 808/1.187; cala-150 676/1.152 -> 654/0.843; cala-40 569/1.281 -> 548/0.987.
- Rule tests: cottages 55, gorgona 17, quay 29, piers 36, breakwall 15, docks 27: 0 failed (piers ends with 134 on closing, the known abort that the main branch has mended).
- Rock above water: nearest square where a boat's middle may be 1.4 to 1.5 m, blocks 1.9 to 2.0 m (bake before the last; the last only took rock away).
- Switches checked by picture: --blockcliffs shows v1.339's blocks, --oldcliffs the old ledges. A fault of my own mended: with --oldcliffs (or the button in Test tools) the ground stayed sunk; now `gives` in field.gdshader.
- Trodden ground painted over rock (lab/trod.gd, tmp/trod/c.jpg): the rock goes, the ground comes up again, no hole. Not yet looked at in a real late town.
- TIMING of try 4: NOT done (each PC renderer run waited 10 to 40 minutes for its turn). Ready: lab/chain7.sh (unpacks the pictures, new/old/new, puts the settings back; it waits for the line ALL in tmp/chain6.out).
  New costs since try 3: the ground looks 11 times into three small maps at each point that lies under rock (points, not dots); the rock's shader has its own light(); triangles about as try 3, well under v1.339.
- Pictures: new/ = try 4 (PC renderer), new_other_islands/ = Gorgona west and south, Palmaria, Giannutri with --nochart (two trees float in gw.jpg there; mended after, see tmp/glgw/gw.jpg), try3/ = try 3.
- Falls short: see the last list given to the lead: slabs' greys end in straight lines where two lie flush (cala-40, the dark one); evening west still pinkish, cala dull; the lit face at the cala still a little beige;
  bushes at 20 m show round dark lumps inside; foot low; a few thin roofs on Gorgona's tops; cala-40's foot a net of fine cracks.
- Next: 0.2 to 0.4 m step between flush slabs or a softer edge of masses' grey (atlas.pieces .14); drop the bush lumps nearest copy; look at a late town above a cliff; time it.
