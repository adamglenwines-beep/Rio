# Handoff: the roofs and shadows run (17 Dec 2026, unattended)

Brief: `claude/roofs-and-shadows-plan.md`. Every box in it is ticked or marked. **Please copy this file to the Rio project on
claude.ai.**

**Live now:** v1.269 · Paler roofs (switch off). (The second part of this run, v1.264 to v1.269, is at the end: "Part two".) https://adamglenwines-beep.github.io/Rio/godot-web/
(a hard refresh may be needed: Ctrl+F5).

## What was done

| version | chunk | what | switch (Test tools / flag) | on? |
|---|---|---|---|---|
| v1.242 | R1 | 3D tiled roofs (roof 2 of the mock-up) on planner houses | "Tiled roofs" / `--notiledroofs` | on since v1.243 |
| v1.243 | R2 | near ridged roof, far flat painted roof, swapped at 90 m | (same) | on |
| v1.244 | R3 | the show houses get the new roof; Blender models' clay (BldCoppo, dockhouse) and the spring hut: colour only | (same) | on |
| v1.245 | A1 | no haze by day (a trace kept far off) | "Haze" / `--haze` | on |
| v1.246 | G1 | darker, grassier ground, all islands; eases back at dusk | "Ground" / `--oldground` | on |
| v1.247 | B1 | bushes on the hillsides (no more trees) | "Hill bushes" / `--nobushes` | on |
| v1.248 | S1 | darker shade by day; three steps; soft dark edges (PC) | "Shade", "Soft dark edges" / `--shade=0`, `--noedges` | on (darker) |
| v1.249 | (yours) | fishing houses upgrade from a gozzo to a **tartana**, not a leudo | - | on |
| v1.250 | SEA1 | clear water and gentler shallows at Cala | "Clear sea at Cala" / `--nosea1` | on |
| v1.251 | K1 | rocks in the sea at Cala (8 models, 47 rocks) | "Sea rocks at Cala" / `--nosearocks` | on |
| v1.252 | SEA2 | boulders and weed on Cala's sea floor, crisper | "Sea floor at Cala" / `--nosea2` | on |
| v1.253 | W1 | bumps and damp on bare stone houses | "Stone walls: bumps" / `--nostonebumps` | on |
| v1.254 | W2 | a mix of three wall stones | "Stone walls: mix" / `--nostonemix` | on |
| (none) | T0 | the game measured as it was | - | - |
| v1.255 to v1.260 | T1 to T6 | the new time (walking per real second, larder of 2, sunrise meals, a sunrise is a week, every food live, variety) | "New time" / `--newtime` | **off** |
| v1.261 | T7 | tested; left off (why below) | | |
| v1.262 | T8 | the end of a sunrise measured; night work tried | `--spreadnight` | off |
| v1.263 | F1 | right-click a food in the food panel to show it on the map | - | on |
| (files) | V1 | one test villager in Blender | not in the game | - |

Details of each are in `godot/README.md` (a section a version) and `PROGRESS.md` ("Run: roofs and shadows").

## How to go back
- Each look chunk has its Test tools switch and flag (table above); the numbers are in `data/roofs.json`, `data/look.json`,
  `data/water.json` (`sea1`, `sea2`), `data/sea_rocks.json`, `data/time.json`.
- **The rollback point:** commit `1be9a18` (v1.241, the last before this run). To roll the live game back, ask a session to
  "roll main back to commit 1be9a18".
- The tartana change (v1.249, commit `6928b10`) is in `data/trades.json` (`fishing.fleet`); the version before it is v1.248, commit `4e25ec7`.

## What got worse
- **Building models' roofs** (store house, stables, cottages, church) are flat pictures in the new clay colour beside 3D
  tiles: flatter close up (`docs/progress/roofs/r3-town.jpg`).
- **G1** is browner than "grassier" close up (the dry-grass picture dominates); milder in the PC renderer.
- **B1** adds about 15 ms (cloud) to the ground cover's rebuild after each change; +8% triangles at 170 m.
- **SEA1:** from 170 m the outer edge of the gentler shelf shows as a faint soft curve in the deep water.
- **SEA2:** dark rings round the rocks' underwater parts; the floor is busier and greener than the target.
- **K1's rocks** are a little warm in colour in the browser renderer; the old boulders only come back after a restart
  if the switch is turned off.
- **The new time** is not switched on (T7): up to 13% slower end of a sunrise in the speed test, one family short in the
  30-day game, no house reached level 5 with it.
- ~~Older failing tests~~: explained on 18 Dec, neither was a game fault: `--f3test` was out of date (since v1.222 the
  builders finish an upgrade later; fixed, PASS) and `--berthtest` was run in a 1280 x 720 window (at 1600 x 900: PASS).

## Every "Claude's pick"
- Roofs: swap at 90 m (not 70: the ridges still showed a little at 70); the five clay colours of other palettes moved by
  the palette's average; chimney tops dulled to clay; the show houses' tiles bent with the house corner by corner; models
  colour only.
- A1: haze by day times 0.12, PC volumetric fog off by day. G1: the test's colours raised (1.3, 1.2, 0.9), grass and scrub a
  little greener, halfway back to the old at dusk. B1: 0.3 tries a m², patches, out to 240 m, drawn to 260 m (180 in the
  browser), no shadows. S1: "darker" = flat light 0.74, fills 0.55, sun 1.04, blur 1.0; "darkest" = 0.62, 0.45, 1.06, 0.9;
  soft dark edges 0.25.
- SEA1: half the test's shallows (reach 60 m, back by 90 m); the look full within 100 m of the cove, gone by 480 m. K1: eight
  models of 432 triangles; 47 rocks in about 24 groups, 0.25 to 2.4 m of water, an open channel at 30°, 12 m each side.
  SEA2: 7.5 cm a dot over 153.6 m. W2: shares 0.5 / 0.3 / 0.2; the third stone is Poly Haven's **stone_wall_04 (CC0)**.
- The new time: speeds person 4, mule 4.3, cart 5 effort a real second; landing 9:00 to 10:30; start in early April; lemons
  keep 2 sunrises; ready hours (anchovies 6:30, bread 7:30, shellfish and tuna 9:00, lemons 9:30, salted fish 8:00); the
  test towns' layouts (`godot/tools/t_towns.gd`); the variety bar ("no level sinks by more than one step without a reason").
- F1: right-clicking the food heading still shows fish. V1: under 3,000 triangles and one material (it has 1,032).

## Pictures (before and after)
- Roofs: `docs/progress/roofs/` (r1-before-after, r2-near-vs-far-50-70-100m, r2-flight-70-110m, r3-town, r3-town_w).
- The Cala look in the game: `docs/progress/cala-look-game/` (a1-*, g1-*, b1-bushes, s1-shade, s1-three-steps, sea1-*,
  k1-rocks, sea2-target-sea1-sea2, sea2-views, w1-stone, w2-stone-mix).
- The new time: `docs/progress/time/` (top bar month, house card with "Eating the spare" and the yellow marks).
- The villager: `docs/progress/people/` (v1-villager: close, beside a door, from the game's height, 8 stills of the walk).

## Please check on your PC (none of these can be checked in the cloud)
1. Frames a second with the new roofs on and off (Test tools "Tiled roofs"; every house is drawn again).
2. Whether the roofs flicker or crawl while the camera moves, close up and around 90 m (the swap).
3. Frames a second at Cala with the new sea on and off: Test tools "Clear sea at Cala", "Sea floor at Cala" and "Sea rocks
   at Cala" (stand the camera over the cove, note the frames a second shown in Test tools for each).
4. The same with "Hill bushes" and "Soft dark edges" on and off.
5. "Shade": as now, darker, darkest: which looks right by eye.
6. W2: which wall stones to keep: all three, or the first two?

## The new time (T section)
**T0 and T8 side by side** (cloud, headless; an ordinary end of a sunrise):

| | T0 (before) | T8, the new time off | T8, the new time on |
|---|---|---|---|
| day-100 save, two towns | 573 ms | 692 ms (two runs' average; runs differ by about 10%) | 784 ms |
| three towns (L6 game) | 752 ms | 772 ms | 788 ms |
| your day-905 save | - | 1121 ms (the families' day 472 of it) | - |

**The three test towns** (rules alone, 30 sunrises, the new time on): the small flat town and the big spread-out town
feed everyone (also with 60 m longer piers); the hilly town feeds everyone but a third of its family-days are on the spare
(no buffer); the badly laid out town shows the shortage clearly ("eating the spare" first, then hungry). A mixed town
(fish, bread, lemons) feeds everyone and shares the kinds round. Tables in PROGRESS.md (T0, v1.256, v1.257, v1.259).

**Switched on or off:** **off**, because the end of a sunrise is up to 13% slower than before in the speed test (the plan
asked for no slower), one family went short in the 30-day game, and no house reached level 5 with the variety rule. It is
complete; try it with Test tools "New time".

**The night work (T8):** each town's trades worked out during the night, one town a frame, used at sunrise only if exactly
the same: 30 sunrises play the same to the last coin and crate, but it could be used at only 17 of 60 town-sunrises (the
night's own jobs move the stock first), so it is left off (`--spreadnight`).

**The exact speed test lines for your PC** (run them in the game's own window, not F5; put your own Godot path in):
```
"C:\path\to\Godot_v4.7.2-stable_win64_console.exe" --headless --path godot -- --play --freshstart --freshquiet --pdsave=speed
```
```
"C:\path\to\Godot_v4.7.2-stable_win64_console.exe" --headless --path godot -- --play --speedtest=speed
```
```
"C:\path\to\Godot_v4.7.2-stable_win64_console.exe" --headless --path godot -- --play --newtime --speedtest=speed
```

**Questions (tick one each), after playing with "New time" on:**
1. Does the walking speed look right?  [ ] yes  [ ] too slow  [ ] too fast
2. Did you notice "eating the spare" in time to fix a shortage?  [ ] yes  [ ] too late  [ ] didn't see it
3. Does the food variety rule feel fair for moving up a level?  [ ] yes  [ ] too hard  [ ] too easy
4. Is "early June / late June" right in the top bar?  [ ] yes  [ ] change: ____
5. Is the end of a week still a freeze on your PC?  [ ] no  [ ] short  [ ] still long: ____ seconds

## The villager (V1)
A 1920s Ligurian fisherman, 1.7 m, 1,032 triangles, one material, 16 bones, a hand-made looping walk (the Universal Animation
Library was not in the repos and not fetched). Files in `godot/kit/people/test/`, loaded by nothing. A hundred on screen would
be about 0.1 M triangles, but 100 animated meshes are 100 draw calls with bone work: fine for tens close up; for crowds, swap
to the block people beyond about 60 m or bake the walk into a texture so one MultiMesh draws them.
**Your call:** keep this style, change it, or leave people as blocks?

## What I'd tune next
- The new time's end-of-sunrise cost (the live shopping step and the store runs) so it can meet "no slower", then switch it
  on; check level 5 with the variety rule.
- G1 greener close up; SEA2's dark rings; K1's rock colour; real 3D clay roofs on the Blender models.


---

## Part two (17 Dec 2026, evening, unattended): v1.264 to v1.269

| version | chunk | what | switch (Test tools / flag) | on? |
|---|---|---|---|---|
| v1.264 | Z1 | placeholder lighthouse | Build menu, Harbour | - |
| v1.265 | (yours) | the lighthouse is 12 m when built, with a free "Upgrade to 19.4 m" on its card (no way back) | - | - |
| v1.266 | OS1 to OS3 | osterias that each look different: new doors, signs, signboards, tables, barrel tables, lamps, extras; the game chooses them by wall, space and level | "Osteria fronts" / `--noshopfronts`; "Osteria: try another look" | **on** |
| v1.267 | P1 | Cala's piazza as the 3D model from the look test | "Cala piazza model" / `--piazzamodel` | **off** |
| v1.268 | Z2, Z3 | placeholder boatyards: shed, half-built gozzo (level 1) or tartana (level 2), props, ramp and rails by code | `--boatyardbox` gives the old box | on |
| v1.269 | RC1 | paler, softer roof clay | "Roof colour" / `--paleroofs` | **off** |

**Not done:** P2 (fixed entrances), P3 (the town round the model) and P4 (the harbour places marked in the sea wall). P2 and
P3 reach deep into the road and plot rules and did not fit in this run; for P4 I could not tell from the outline alone
which side is the sea, so I made no picture rather than a guessed one. They are the next job.

**Claude's picks:** the signboard wordings (as you agreed); OS1 to OS3 published as one version (the pieces cannot be seen
until the rule places them); the house-level list of pieces in `data/shop_fronts.json`; awning colours red, green, blue,
ochre; the boatyard keeps its own bare-rib hull (the finished hulls have masts); RC1 lightness +0.045 and colour x 0.86.

**What got worse / weak:** the osterias' painted lettering only reads close up; the open door's room is plain dark; a
corner house dresses only one side; no warm glow inside at night (the door lamps do glow). Turning the piazza model on in
an existing town lays the plots round it out again (houses move). No rule raises a boatyard to level 2 yet.

**For you to check on your PC:** frames a second in a town with several osterias (Osteria fronts on and off); whether
the piazza model at Cala looks good enough to switch on; whether the paler roofs are right (Roof colour switch).

**Tests:** lighthouse upgrade PASS; `--ostest` (late.save) PASS, 30 fronts, 26 looks; after a load PASS; fresh start PASS
after each version.
