# Clear sea at Cala del Ceppo: SEA1 and SEA2 (test copy only)

17 Dec 2026, overnight run. **This is a test.** Nothing here is in your game: no new version, nothing published, no water
code, island files or settings changed on `godot-v1` or `main`. All of it is on the branch `test/cala-sea` (made from
`test/cala-look-2`). Only this page and its pictures are on `godot-v1`. Moving it into the game is a later job that needs
your yes.

All pictures are from the cloud (no graphics card), the Cala test town at level 2, 10 am unless it says late (5 pm).
The cameras are the same every time: **target** (about the target picture's height and angle over the harbour),
**170 m**, **80 m** and **close**.

## The four at the target's view
Top left the target picture, top right the game as it was, bottom left SEA1, bottom right SEA1 + SEA2.

![target, before, SEA1, SEA2](cala-sea/compare-target-view.jpg)

Closer, the same four (before, SEA1, SEA2, target):

![close crops](cala-sea/compare-crops.jpg)

## SEA1 · Colour, wider shallows, light on the bottom from further up
**What changed**
- **Wider, gentler shallows round Cala.** The floor now slopes gently out for about 120 m instead of a 6 m shelf and a drop
  to 15 to 30 m. The shape is in the island's source file (`tools/island/capraia_source.json` -> `sea_floor` ->
  `shelf_spots`, one spot for Cala; worked out in `tools/island/sea_floor.py`). It fades back to the old floor between 60 m
  and 180 m from the harbour. **Land is untouched:** every land height, the terraces and the distance to the coast are
  bit for bit the same as before (checked over all 45,433 land squares); only sea squares changed. In the 1 m depth map
  six squares that straddle the waterline moved by under 5 mm (they are an average of land and sea corners).
- **Colour:** a softer, greener deep blue and clear green-blue shallows of its own (`data/water.json` -> `sea1`), and the
  water fades the floor a little faster, so deeper water turns blue sooner.
- **Net of light:** two larger, softer nets take over from the near one as the camera pulls back, so it still shows at
  the target's height; it fades only when a screen dot covers about 0.9 m. Still strongest in shallow water, fading with
  depth. Far off the floor's pictures are flattened less, so their broad light and dark shapes stay.
- Three tries: 1 too green all over (deep water (20, 134, 106) on screen); 2 too vivid a blue; 3 kept.

**Pictures**

| | before | SEA1 |
|---|---|---|
| target view | ![](cala-sea/target-before.jpg) | ![](cala-sea/target-sea1.jpg) |
| 80 m | ![](cala-sea/m80-before.jpg) | ![](cala-sea/m80-sea1.jpg) |
| 170 m | ![](cala-sea/m170-before.jpg) | ![](cala-sea/m170-sea1.jpg) |
| close | ![](cala-sea/close-before.jpg) | ![](cala-sea/close-sea1.jpg) |
| late, target view | ![](cala-sea/target-before-late.jpg) | ![](cala-sea/target-sea1-late.jpg) |
| late, 170 m | ![](cala-sea/m170-before-late.jpg) | ![](cala-sea/m170-sea1-late.jpg) |

**Colour, measured on screen** (target view; the target's own numbers are from the plan, for guidance):

| | open sea | middle depth | near the piers |
|---|---|---|---|
| target picture | (51, 102, 134) | (58, 140, 132) | cove (54, 107, 96) |
| before | (0, 39, 70) far out, (0, 53, 81) in the bay | (0, 48, 79) | (31, 98, 83) |
| SEA1 | (6, 49, 94) far out, (16, 101, 109) in the bay | (28, 123, 109) | (75, 126, 99) |

**Harbour changes** (the rules were not changed; these are what the wider shallows do to them at Cala). Measured from the
middle of the piazza out to sea, in each direction (0° = east, 90° = south), how far out the water first reaches each depth:

| direction | 2 m (a tartana can lie) before / after | 3.5 m (any boat) before / after | 12 m (deepest a breakwall may stand) before / after |
|---|---|---|---|
| -10° | 27 / 44 m | 34 / 59 m | 40 / 92 m |
| 0° | 23 / 36 m | 30 / 51 m | 34 / 90 m |
| 10° | 20 / 29 m | 27 / 46 m | 30 / 89 m |
| 20° | 18 / 23 m | 24 / 40 m | 29 / 87 m |
| 30° | 16 / 20 m | 22 / 36 m | 26 / 84 m |
| 40° | 16 / 20 m | 22 / 31 m | 25 / 80 m |
| 50° | 18 / 22 m | 22 / 33 m | 25 / 78 m |
| 60° | 23 / 24 m | 24 / 35 m | 25 / 82 m |
| 70° | 26 / 26 m | 26 / 38 m | 27 / 85 m |
| 80° | 26 / 27 m | 26 / 42 m | 28 / 89 m |
| 90° | 22 / 32 m | 28 / 47 m | 31 / 93 m |
| 100° | 25 / 39 m | 32 / 62 m | 36 / 96 m |

- **Piers have to be longer** for the bigger boats: a berth for a tartana (2 m) is 0 to 17 m further out; a berth for any
  boat (3.5 m) is 9 to 30 m further out. Pier lengths in the rules go up to 100.8 m, so they still fit. (The depths at the
  test town's own pier heads were not measured; with the Pier tool picked the water is shaded by depth band, which shows
  it in the game.)
- **Deep berths lost:** water deep enough for any boat used to start 22 to 34 m from the piazza's middle; it now starts 31 to
  62 m out. Every berth spot in between is now too shallow for the biggest boats (they need 3.5 m).
- **A breakwall can now stand much further out** (it may not stand in water deeper than 12 m): 78 to 96 m instead of
  25 to 40 m.
- **Boats sail closer in:** the sea lanes need 0.7 m of water, which the new floor gives from the very edge.
- **Building over water:** no rule reads the depth except through piers and berths, so nothing else changes.

## SEA2 · Real boulders and weed on the bottom
**What changed**
- **A modelled piece of floor** for Cala, 102.4 m square at 10 cm a dot (Claude's pick), made by
  `tools/look_test/cala_floor.py`: about 1,400 boulders of 0.25 to 4 m (half of them 1 to 4 m), smaller stones, pale gravel
  and weed patches. Denser near the shore rocks and the sea wall, with open pale patches between. Colours come from the
  game's own pictures (rock_pebble for stone, Ground081 for sand and gravel, Ground063 for weed), with a yellow-green film
  on the boulders' tops as in the target.
- **Two pictures from straight above:** colour (with how much shows) and height. No sun shadows are painted in: the shader
  shades each boulder from the height picture by where the sun is. The water shader shows them as its floor with the same
  bending, fading, boat shadows and net of light as before.
- **Right at a slant:** the line of sight is stepped back up through the height picture (14 steps), so a boulder is met
  where it really stands, not painted flat.
- **Rocks that stick out of the water carry on below it:** the Cala model's rocks are read where they meet the sea
  (`tools/look_test/rocks_at_sea.py`), and the floor picture continues each one down to the floor, widening as it goes.
- **No boat sails through a boulder:** every boulder's top stays at least 0.8 m under the surface (boats need 0.7 m).
- **No border:** it fades out over the last 10 m of its square, and between 9 m and 14 m of depth, into the ordinary floor.
- Two tries: 1 boulders read as dark soft blobs; 2 paler stone, the algae film and stronger sun shading (kept).

| | SEA1 | SEA1 + SEA2 |
|---|---|---|
| target view | ![](cala-sea/target-sea1.jpg) | ![](cala-sea/target-sea2.jpg) |
| 80 m | ![](cala-sea/m80-sea1.jpg) | ![](cala-sea/m80-sea2.jpg) |
| 170 m | ![](cala-sea/m170-sea1.jpg) | ![](cala-sea/m170-sea2.jpg) |
| close | ![](cala-sea/close-sea1.jpg) | ![](cala-sea/close-sea2.jpg) |
| late, target view | ![](cala-sea/target-sea1-late.jpg) | ![](cala-sea/target-sea2-late.jpg) |
| late, 170 m | ![](cala-sea/m170-sea1-late.jpg) | ![](cala-sea/m170-sea2-late.jpg) |

The floor pictures themselves (colour, and height: white = 2.5 m):

![floor colour](cala-sea/sea2-floor-picture.jpg) ![floor height](cala-sea/sea2-height-picture.jpg)

Three pictures a moment apart while the camera moves (to look for shimmer): none seen; the boulders hold still, only the
waves and the boat move.

![moving row](cala-sea/sea2-moving-row.jpg)

**For the whole coast of every island:** the shallow floor (less than 14 m of water) is about 11,100 m² round Capraia,
9,800 round Giannutri, 8,100 round Palmaria and 16,600 round Gorgona with today's narrow shelf: about 45,600 m², which is
about 4.6 million dots at 10 cm (about 23 MB as raw colour and height; roughly 8 to 10 MB to download, packed). With wider
shallows everywhere it would be about three times that. One picture per island would waste most of it on deep sea and
land (a square round Capraia at 10 cm is 20 million dots). **Claude's pick:** a set of about 8 boulder pieces (each
10 m square, made the same way), laid along every coast by a rule (rotated and mixed by noise, denser by rocks), with only
Cala and a few showpiece coves given pictures of their own. That is about 2 million dots (about 10 MB) for every island,
and it can carry the same "rocks carry on below the water" step.

## What is still weaker than the target
- The target's water is lighter and greyer; ours is still darker, with less red in it (open sea (6, 49, 94) against
  (51, 102, 134)). Our pictures have less light overall than the target.
- The target's net of light is bright and fine and lies on the boulders too; ours is fainter, and close up it does not
  show on the boulders (they are drawn over it).
- Close up the boulders are soft; the target's are crisp, with bright sunlit tops.
- The edge of the wider shallows (east of the harbour, in the 170 m view) shows as a softer turquoise-to-navy change where
  the old floor comes back.
- No waves washing in round the rocks and no new sparkles on the water: those are later jobs (not asked here).

## Cost (frame time, cloud, no graphics card: the cloud draws on its processor, so these are only a rough guide)

| view | both off | SEA1 on | SEA2 on | both on |
|---|---|---|---|---|
| target | 1877 ms | 1924 ms (+2.5%) | 2014 ms (+7%) | 2016 ms (+7%) |
| 170 m | 2244 ms | 2273 ms (+1%) | 2282 ms (+2%) | 2268 ms (+1%) |
| close | 1891 ms | 1836 ms (-3%: the cloud's own noise) | 1885 ms (0%) | 1979 ms (+5%) |

Memory: the two floor pictures are 1024 × 1024 (colour 4 MB and height 1 MB in memory, plus a third for their smaller
copies); about 2.2 MB on disk. The wider shallows cost nothing to draw.

**Your PC has the last word.** To try it there:
1. In the Claude app, ask a Claude Code session on your PC to check out the branch `test/cala-sea` of the Rio repository
   into a new folder (it must not touch your usual copy).
2. In that folder, double-click `tools/look_test/play-test-town.bat` **with** `sea`: open a Command Prompt in
   `tools/look_test` and type `play-test-town.bat sea`. It asks once for the Godot 4.7.2 program. The frame time shows on
   screen. The first start prepares pictures for some minutes.
3. Fly round Cala. In Test tools, "Sea test: SEA1" and "Sea test: SEA2" switch the colour and light, and the floor, off
   and on, so you can compare and watch the frame time.
4. `play-test-town.bat` without `sea` is the sea as before (the wider shallows need a restart to come and go).

## Questions for you (tick one in each)
1. **The new colour and the light net from higher up (SEA1):**
   - [ ] keep it
   - [ ] change it (say how: lighter, bluer, greener, less light net, ...)
   - [ ] leave it
2. **The wider, gentler shallows round Cala** (piers longer for big boats, deep berths near the piazza lost):
   - [ ] keep it
   - [ ] keep it, but narrower (say how far out)
   - [ ] leave it
3. **The modelled floor with boulders and weed (SEA2):**
   - [ ] keep it
   - [ ] change it (say how: more boulders, fewer, paler, crisper, ...)
   - [ ] leave it
4. **For the whole coast:**
   - [ ] a set of boulder pieces laid along every coast (Claude's pick)
   - [ ] pictures of its own for every coast (bigger download)
   - [ ] Cala only, for now
