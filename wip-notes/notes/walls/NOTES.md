# FROM THE LEAD, 24 Dec 08:00 UTC: Adam has seen try 3 and wants to play it before he judges it
No more changes to the look before he has played it; mend only plain faults. Finish the checks quickly and hand in: the walls are published as a version of their own, right after the cliffs.
Do not wait for a long timing: two or three turns each are enough; say what is not measured.

# D2 terrace walls, notes (branch wt-walls, checkout /home/user/wt/walls)
- oldtree/ = godot-v1 at f307adca (v1.353) without the new walls, plus tests/qa/terraces.gd. pcview.sh old|new NAME WxH args = PC renderer on slot late. lab/lab.sh = small test scene (ground, walls, vines only).
- Try 1, first helper: walls of single stones by code (scripts/terrace_look.gd walls(), shaders/terrace_wall.gdshader), own shade strip that multiplies the ground's light, stones keep back beside lanes. Second helper: runs in the real game.
- FIXED VIEWS (do not change; tests/qa/terraces.gd, slot late, 1600x900, --hours=11.5,17.5): hill,44,8,60,-27,150  sixty,38,14,60,-24,60  near,36,16,66,-22,25  eighty,40,12,66,-25,80  palm,484,-208,120,-27,90 (Palmaria). Old ones in old/, new in new1/.
- First game look (pickn against picko, 640x360): much bolder at 25 and 60 m; at 150 m the stones broke up into black and white crumbs, in the evening purple-dark. So: calm_from/calm_to/far_joint (joints and tones fade far off), far_light on the top row, dusk (light from all round while the sun is low).
- pcnew.sh TREE NAME WxH args = the same views on a new island without a save: 1 to 3 minutes, no lock. Best loop for tuning (it1..it3). trio.py OUT dirs = sheet.
- it1: dusk 0.12 of the sun's own colour made evening walls pink and too bright; now a warm grey of its own [0.075, 0.068, 0.052]. it3: foot shade starts 0.2 m out.
- new1/ = the ten finished new pictures; old/ = the same before (being made). qa/hide.gd (GL window; headless keeps no MultiMesh places): walls hidden exactly where built, 0 wrong. qa/reach.gd on the late save (GL window): 846 stretches drawn, none reach into a lane, plot, yard, building or quay (old reach 0.12 m past the foot, new 0.26 m); beside something built stones keep back (wall.beside).
- Timing: timing.sh "1 2" "" "old new"; clock is useless while the machine is shared, use "processor ms a frame", walls drawn minus hidden.
- it4: dusk raised to [0.115, 0.104, 0.076] (evening face near was darker than the old wall). Shader made cheaper: patches in the vertex step, no fine bumps far off, hash without a sine, plain far version from about 40 m (far_detail 0.037; smaller = sooner).
- try1/ = the final pictures of try 1 (late save). lt2.sh = timing in the small lab scene (walls drawn against hidden, processor ms a frame, old and new taking turns).
- FINAL TRY 1: pictures try1/, before old/. Sheet docs/progress/plots-checks-cliffs/d2-terrace-walls.jpg.
- Cost, no save, terraces in view: 60 m 885 draw calls (was 930), 150 m 793 (was 850), triangles 1.44 against 1.45 million and 1.39 against 1.40; batches on all islands 204 (was 302). Whole-game processor ms a frame (960x540, 4 turns): 60 m new 2145-2403, old 2400-2557; 150 m new 1943-2170, old 2263-2497. Walls' own share in the lab (3 runs of 6 turns, drawn minus hidden): 60 m 303 against 224, 25 m 448 against 399, 150 m 157 against 85 ms, scatter +-90.
- Not tested: wall.beside (stones keep back) seen in a real built spot; only counted with a made-up built spot. Sunlit walls at 17.5 (all fixed views face away from the evening sun).
- Next to try: warmer / browner stone and rougher top row nearer the target; a second far version above 120 m; old kit pieces twall_2000_Run* are now used only with the cliffs switch off.

## Try 2 (24 Dec, 02:05 on)
- Fast loop: `lab/lab.sh gl new NAME 1600x900 --hours=11.5 --view=...` = 35 s, no lock (colours too orange there, shapes right). Then `pcnew.sh new NAME 960x540 ...` (colours right). grid.py OUT cols w files = sheet.
- Points at wall ends: TerraceWalls._trim (wall.end: cut, keep, lift, shortest) and a squared end of big blocks (TerraceLook._end). Loose stones gone.
- Diamonds and saw teeth in the ground were NOT the cliff skin: each terrace triangle had one flat normal, and rock/grass is chosen by steepness. main.gd _terrace_tri now blends to the hill's own normal (_hill_normal) where terraces fade out. Shape of the ground unchanged.
- Blue-grey rocks in wall faces were the flights of steps (StoneWall blocks, no warm light in shade): shaders/terrace_steps.gdshader, light shared in terrace_light.gdshaderinc.
- Foot shade was mostly hidden under the ground mesh: drawn 0.25 m nearer (shade.nearer), broader fall-off.
- cliff_look.json blocks "ends" and "steps.colour" are not read any more (not touched: other helper's file part). The lead can take them out.
- With the late save, final pictures: new2/ (pcview.sh).
- FINAL TRY 2: commit bda146f0. Pictures try2/ (late save, 1600x900), before old/, sheet in docs/progress. Rule tests islands, cottages, open_ground passed; qa/hide.gd 0 wrong; qa/reach.gd on the late save: 797 stretches, none reaches into anything.
- Cost without a save (old -> new): 60 m 930 -> 840 draw calls, 1.467 -> 1.433 M triangles; 150 m 850 -> 767, 1.406 -> 1.368 M.
- Time, small lab scene, 4 turns each, processor ms a frame (least): 150 m 816 -> 886, 60 m 1029 -> 1121, 25 m 1042 -> 1127 (walls' own share +50, +43, +10). Whole game, 1 run each of 4 turns: walls drawn, 60 m old 2101, new 1821; 150 m old 2078, new 1777: noise is bigger than the difference.
- Merges with godot-v1 without conflict; with wt-cliffs only claude/engine-facts.md conflicts.
- Left: a painted grey patch of wall on Palmaria (upper left, run too short for a wall); ends all alike; evening face at 25 m darker than v1.353's; no walls face the evening sun (all face east).

## Try 3 (24 Dec, 04:10 on)
- v.sh NAME --view=... = small GL scene, 40 s; vv.sh NAME = usual crops on one sheet c_NAME.jpg; setn.py block key=json = change a number in wall/top/shade only; crop.py.
- Ends: TerraceWalls._curl (wall.end turn_deg, radius, pieces, over, under): the wall turns up the slope in two short stretches (third mesh, half as long) and dives into the ground; TerraceWalls._rocks (wall.end.rocks) puts the breakwalls' boulders where the top row dives. Squared end stacks gone.
- Shortest wall now 5 stretches (10 m); TerraceWalls.walled() works out the squares with a wall before the ground's tiles are made: masonry is painted only there.
- Steps: single flat stones out of the wall (wall.stairs), only where it runs straight. Stones lie flatter, in level rows. Each wall has its own tone (wall_vary, wall_warm), slumps (slump).
- FINAL TRY 3: pictures try3/ (late save, 1600x900, same views), before old/, sheet docs/progress/plots-checks-cliffs/d2-terrace-walls.jpg. Commands: try3.sh (pictures), fin.sh (reach3, hide3), lt3.sh (timing, lt3out.txt).
- A short wall (under 9 stretches) with no terrace above or below it is left out (wall.end.alone). A bank with no wall takes the hill's light (main.gd _terrace_tri), so no patches of painted wall or bare rock.
- Checks: rule tests islands, cottages, open_ground passed; reach3 on the late save: 827 stretches and 138 rocks, none in a lane, plot, yard, building or quay; hide3: 0 wrong. Vines 1464 / 283 / 344 as before.
- Small scene old -> new: draw calls 60 m 314 -> 248, 150 m 239 -> 168, 25 m 213 -> 209; triangles 0.272 -> 0.243, 0.170 -> 0.133, 0.286 -> 0.276 million. Processor ms a frame (least), 2-3 runs of 3 turns each: 60 m 1182, 1095 -> 1202, 1245; 25 m 1198, 1115 -> 1162, 1215; 150 m 935, 832 -> 925, 940.
- Lightness 25 m: face midday 0.385 (v1.353) / 0.410 (try 2) / 0.419; evening 0.112 / 0.078 / 0.081.
- Next, if anybody goes on: rocks at the ends differ little from each other (two shapes); a stair or side wall closing a stack as in the target; grass growing out of the walls.
- Timing, third pair: 60 m 1360 -> 1412, 25 m 1358 -> 1448, 150 m 995 -> 1115. Mean of the three: +6%, +4%, +8% in the small scene; about 70 ms on the whole game's 2000 ms a frame = about 3 to 4% (worked out, not timed).

## Check (24 Dec, 05:20 to 08:45), all committed on wt-walls
- Scripts in chk/ : facts.gd (heights, terraces, vines equal), reach.gd (anything built), builds.gd (buildings put on terraces, dawn, night, Giannutri), time.gd and pair.gd (timing), seqa.sh, seqb.sh, seqp.sh, late.sh.
- Mended: walls, boulders and steps leave out placed buildings (TerraceWalls._stands); shade ends before what is built; rehide does nothing when nothing was built; the painted face glows no more at night
  (main.gd _apply_time); stones' unevenness left out from 55 m (wall.bump_to); the squares with a wall are worked out afresh when the scene is rebuilt ("Natural terraces" switch).
- Merges with godot-v1 without conflict; with wt-cliffs only claude/engine-facts.md.
