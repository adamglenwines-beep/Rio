# V12b notes (first helper, 25 Dec 22:00 UTC; handed over at 290,000 tokens, not finished; one more try or two allowed: what is there counts as try 1)
## What stands (all committed on wt-sea)
- godot/data/sea_beds.json: every number, with about lines: cala (the floor picture), nets (the net's picture), look (settings of the shader, same names).
- tools/sea/cala_beds.py (25 s) -> godot/kit/sea/cala_beds_c.png (colour), _h.png (height), _s.png (R,G = from when until when the sun reaches the spot, B,A = slope). `--look FILE` = small picture without water.
  tools/sea/caustics.py (10 s) -> godot/kit/sea/sea_net.png, 16 moments of the net below each other; scripts/sea_beds.gd stacks them (Texture2DArray). After a run of either Godot takes the new picture in by itself.
- shaders/water.gdshader: blocks #ifndef OLD_FLOOR (uniforms beds_*, net_*; one lookup for slope and shadow; net; darker water over dark stone; ragged shelf edge beds_rag).
- scripts/sea_beds.gd (SeaBeds.on/numbers/nets), scripts/sea_mend.gd words(): OLD_FLOOR = the floor before V12b; the old sea (--oldsea) sets OLD_SEA and OLD_FLOOR both.
- switch "sea_beds" in data/stone_run.json, button "Sea floor at Cala: dark beds", start word --oldfloor. pictures.json has the rules for the new pictures; tests/qa/new_game.gd KEPT has "sea_beds cfg", "sea_beds _nets".
- tests/sea_beds_test.gd (40 checks, 0 failed), tests/sea_mend_test.gd (82, 0; one line changed for the second word).
## How to look (2.5 min each, on GitHub; start in the background, two at a time are fine)
- `bash v12b/bench.sh NAME --noblock --only=cala66,cala100,calatarget,calaeast --takes="new:|oldfloor:"` -> v12b/bench/NAME: the sea alone with K1's rocks and two gozzi (5.6 m) to measure by.
  Other numbers without editing: --takes="a:beds_deep=0.5,net_amount=0.8/0.4|b:..." (a/b = a pair). Views: tests/qa/sea_repairs.gd VIEWS.
- `bash v12b/try.sh NAME "new:|oldfloor:|old:" views...` -> v12b/out/NAME: the whole game, late save (7 to 12 min).  old: = the sea before V12.
- `python3 v12b/measure.py PIC VIEW ...` = brightness of sand, beds, gaps and net by depth, places taken from the floor picture. `python3 v12b/sheet.py OUT W pics` = a sheet. proj.py = world to screen.
## Measured (bench, cala66, midday; old = V12's floor)
| depth 1.5-3 m | sand | bed / sand | gaps | net 95th |
| target | 118-121 (36-53,141,135) | 0.55-0.8 | 0.4-0.5 | 1.35 |
| old | 159 (131,171,121) | 0.65 (single stones) | 0.64 | 1.16 |
| a3 | 113 (51,130,112) | 0.49 | 0.47 | 1.40 |      3-5 m: old 134, bed 0.86, now 109, bed 0.54, gaps 0.50, darkest tenth 0.45; 5-8 m: old 118 bed 0.94, now 103, bed 0.65
a4 (not measured yet) made stone and film lighter and beds_deep 0.75 -> 0.68, to bring beds to 0.55-0.65.
## Picture lookups in the sea shader, at most, over Cala's floor
| | before | now |
| steps through the height | 14 | 14 | colour 1 | 1 | slope 4 | 1 (with the shadow) | near net 2 | 2 | two larger nets 4 | 0 | sum 25 | 18 |   Elsewhere: net 2 before, 2 now.
## Tried and thrown away
- Two still nets moving across each other, the darker of the two (the plan's way): the lines broke to crumbs. Now 16 moments of one real net, each melting into the next, every place a little ahead of its neighbour.
- Heights of the stones in 8 directions (the plan's way) not needed: the sun always runs the same arc, so "from hour to hour" says it all in one lookup.
- A flat near-black weed ground with bright green tops (a1, a2): looked like lettuce on a dark cloth. Now closer grey-olive stones, weed with light and dark in it.
- K1's rocks: their feet were a dark disc in a1: now pale, without a shaded side.
- The smooth pale curve off the beach is the edge of a shelf 2 m deep with 5 m beside it (70,90 to 78,80); beds_rag makes it go in and out (not yet looked at hard).
## The whole game looked at once (out/w1, sheet w1.jpg; floor one step older than the last commit)
Good: at 66, 100, 150 m both beds and the lane between them read at once; the net is on the sand and gone in the deep; 8:00 and 17:00 keep it; the low view at 8 and 12 is much livelier than before; Porto Vecchio and Giannutri have a soft net and look no worse.
Measured cala66: sand 1.5-3 m 115 (51,133,113), net 95th 1.37; cala100: bed 0.57 / 0.59 / 0.73 (1.5-3 / 3-5 / 5-8 m), darkest tenth 0.43 / 0.48 / 0.58. (The sand's 5th part of 0.56 at 3-5 m is bed counted as sand by a small shift of the place.)
Not good yet: at 66 m the east bed is cut by the picture's lower edge and the west bed is far, so the lane shows as one broad green field: one more bed or a few big stones between (84,92) and (95,104), outside K1's way, would make it wind; the sand at 3 to 8 m is
greener than the target (blue 113 against 135); single big boulders do not stand out by themselves at 66 m; low at 17:30 is dark and flat.
## Left to do, in this order
1. Look at out/w1 (the whole game, "new", 14 views: cala66 100 150 target east, 8:00, 17:00, low 8 / 12 / 17:30, evening, night, porto40, gianbay for the net elsewhere). It was sent with the floor one step older: 3 boulders less far from K1's way, straight edge
   of the east bed towards K1's way. That edge is mended since (its own wander, noise 3.2 m, seed 13): look at it in calatarget.
2. Only 9 of 13 single boulders find room (too shallow or on others): move those that fail (print them), so that 3 or 4 stand by themselves on the sand at a bed's edge; the lit top of a big one should be about 2.4 times its dark side.
3. Low views (84,72 yaw 160 pitch -12, 40 m, 8, 12, 17:00): V12's judge found them flat and a little green: try mend.sky / mend.sky_most stronger (water.json), same views, and look that no pale patch comes back (V12's CHECKS.md).
4. Move two numbers from code to data: 0.45 in main.gd _floor_light() (sky_clear) and 0.48 / 0.57 (weed_edge in the shader) -> water.json mend.
5. The net elsewhere (net_amount second number 0.4): Porto Vecchio and Giannutri must not get worse. Net at night and dusk: gone with sun_up.
6. A film of 10 s from 100 m (cala100, --row=120 with --fixed-fps 12) : does the net move calmly? And a slow flight from 40 to 150 m: twinkling dots?
7. A pier over a bed: no stone through its deck (tops are 1.25 m under the water, tested; one picture is wanted).
8. DESIGN.md (sea floor at Cala), tools/sea has no README: the plan wants a line for each generator (docstrings are there).
9. Speed: whole old game (commit 487818ca) against the new: copy v12/time3.sh, set the commit; not inside one run.
10. The five questions are asked by a fresh helper (the judge). Then CHECKS.md for the routine helper is to be finished (a draft is there).

# Second helper (25 Dec 22:35 UTC): try 2 done, handed in as ready; what is left is the routine in CHECKS.md and the judge's five questions
- Made in try 2: 12 big boulders with places of their own (sand round them, crisp faces, ochre tops, a painted darker north side), pockets of sand and weedy parts in the beds, weed fading out at K1's way instead of a cut edge, sand and
  water bluer (cala.sand, look.beds_blue), net cells 0.65 times as large (tile 4.4), once round in 36 s, hardly any net on a stone's top, beds_deep 0.6, no shade at the feet of K1's rocks; mend.sky 0.9, sky_most 0.25 (whole sea),
  sky_high and weed_edge moved into water.json.
- Measured, whole game (out/w2): see the table in the hand-in; bench at one hour, camera going back by 0.8% a picture (bench/z1): the picture changes less than on the old floor (4.5-5.0 against 6.1-7.8 of 255 a dot), so no twinkling.
- The net's likeness to itself (film f1, 24 s a round): 0.84 after half a second, 0.64 after one, 0.37 after two; made 1.5 times slower since.
- Tried and thrown away in try 2: beds 32% with wide pockets (too broken); tops in yellow-green (looked like green glass under the water); a deeper row of beds south of the lane: the floor drops to 16 m there, nothing would be seen.
- No room for a boulder at the landing side of the west bed (66-68, 93-97): others stand there, or K1's way.

# Routine helper (Sonnet, try 1), started 22:44
- running: farfull v12bt1 (v12b/t1.out), pictures out/p1 p2, bench/s1, film bench/k1; timing run 51856492056 already going (v12b/time_1.log)
- done: farfull v12bt1 all pass; sheets committed b425f22f; timing 1 = run 51856492056 (3 old, 2 new; log v12b/time_1.saved). Running: one more round (v12b/time2.txt, time_2.log, ~35 min)
