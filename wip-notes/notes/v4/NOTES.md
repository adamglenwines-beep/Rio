# V4 Sun shadows that follow the zoom - notes (checkout /home/user/wt/steps, branch wt-steps from e5d70711)
- Rule: godot/scripts/sun_reach.gd (sums only), numbers data/sun_shadows.json, main.gd _shadow_reach() (every frame, tells sun and moon only on a change). Switch "shadows" in data/stone_run.json, start word --oldshadows.
- Rule test tests/sun_reach_test.gd. Pictures and counts tests/qa/sun_shadows.gd (--at=name,x,z,yaw,tilt,d1/d2 --hours --ways=old,new --zoom=from,to,frames).
- Idea: from above (reach < 3.4 x nearest ground) ONE map (orthogonal, 4096) instead of four rings (2048 each): sharper AND each house drawn once. Else four rings: first ends at the nearest ground, third just behind the looked-at spot.
- Engine facts (read in 4.7.2's source, copies in v4/src): blur of ring n = blur x ring1/ring n; shadow_bias is times the map's length (so x110/reach); normal bias is in dots; pixel cost is the same whatever the reach;
  shadow maps redrawn every frame.
- Runs: see v4/p1.log etc. (GitHub's machines through pl.sh)
## State at the hand-over (first helper, past 230,000 tokens)
DONE and committed on wt-steps: rule, switch, start word, rule test (0 failed), picture/count/zoom/time script, caster count script (tests/qa/shadow_casters.gd).
Rule now: <= 30 m old four rings to 110 m, bit for bit; 30-45 m grows in; 45-55 m four rings; over 55 m ONE map (reach up to 2.7 x distance) unless the view is very flat (reach > 6.6 x nearest ground: four rings).
Over 60 m thin parts (shutters, trims, gutters, pipes; layer 2, Kit.add -> SunReach.sort_part, shadow_caster_mask) throw no shadow.
Numbers (late save, PC renderer, tilt 32, 9:00; shadow draw calls / thousand triangles): 40 m 5284/4241 old and 5332/4253 new; 100 m old 2238/1495, four rings 3913/2591, ONE map 1728/1356; 150 m old 401/169, ONE 1765/1283;
 250 m old 12/8, ONE 2602/1342. 17:30: 70 m old 3052/2360, ONE 1430/1210; 150 m old 1694/1057, ONE 1683/1212. Without the thin rule four rings cost 5395-6020 calls.
Pictures looked at: s1.jpg (noon, 100 and 150 m), s2.jpg (17:30, old / four rings / one map: no difference between the last two).
LEFT:
 1. Runs under way: f2 (pictures 9:00 and 17:00 with V4time lines), z2 (zoom 10 to 250 m, 60 pictures each way; `python3 $S/v4/zoomdiff.py $S/v4/z2`). (f1, z1 = the same one step earlier, before "from 55": ignore.) a3 = noon and moon, 20/100/150 m, low: look at it.
 2. Compare 20 m old and new number by number (a3 or p2: a-20-12-old/new.jpg), look at 40 m and low waterfront, look for stripes on roofs and terraces at 100-150 m (crop at full size) and for shadows loose from walls; at night (22) too. If needed: data edge.soft, lift_sun, lift_moon.
 3. THE EVENING: at 17:30 the hill's shadow lies over the whole main town (true, and from 70 m it always was so), but from 150 m he was used to glowing roofs: they are now dusky. Look at 16:30 and 17:00; tell Adam plainly / ask him.
 4. Sit through the time: at 150-250 m the old way drew almost no shadows, so the new one must cost something there (about 1,700 more calls; the total stays under what 40 m costs today). See V4time lines; if over 5 % look at what else can be left out (trees' leaves past 85 m are already 'far' shapes; people; boats' small parts; PropKit multimeshes): casters list `v4/casters.log`.
 5. Zoom: does the change from rings to one map at 55 m, or thin parts going at 60 m, show as a jump?
 6. Then CHECKS.md routine, sheets, README text.
Merging with V2 (wt-light): it touches _apply_time near ssao lines; V4 changed only `sun.shadow_blur` -> `_sun_blur` there, and one line in _process.
Mistakes to avoid: shell commands stop after 120 s unless the tool's timeout is set; go.sh passes QUIET=900 (the first picture takes over 5 minutes without a word).

## Second helper (26 Dec)
- Zoom looked at (z2, 10 to 250 m, 60 pictures each way): no step stands out, new follows old number for number (mean change 27.5 against 27.2). Same camera, rings against one map at 56 m and thin parts on/off at 61 m
  (run j1, sheet s6.jpg): no visible difference; at 100 m thin parts change 0.11 % of the dots by more than 16 of 255, at 17:30 nothing at all.
- 20 m old/new: same shadows (what differs is grass that was still being made in the first picture). Low waterfront 45 m and moonlight 150 m looked at (s3.jpg): good.
- f1, f2, z1 given up (GitHub did not start them in time); in their place: t1 = times at 9:00, e1 = evening 16:30/17:00/18:18, g2 = low and flat views, g3 = one step of the reach (way "wide").
- Low, flat, steep views (g2, s9.jpg), evening (e1, s8.jpg), one step of the reach (g3: 0.02-0.11 % of dots over 40 of 255) looked at: good. 16:30-17:30: the hill's shadow over the main town at 100-150 m where he had glowing roofs: true, tell him.
- First times (t1, software renderer, old and new in turns): 40 m +1.8 % (same work = the noise), 100 m +2.2 %, 150 m +7.6 %, 250 m +49 % (old drew no shadows there at all). Too dear from 150 m, so:
- NEW: SunReach.sheet(): each wall of a KitHouse has one unseen sheet (layer 8, SHADOWS_ONLY, one shared mesh) that throws its shadow over 60 m; the wall's parts (layer 4) throw none then. data sheet.*; way "parts" in the picture script = without sheets.
  Runs k1 (new, parts, old: pictures and counts) and k2 (times).
- k1 done: sheets halve the calls again (9:00: 100 m 1729 -> 934, 150 m 1766 -> 975, 250 m 2603 -> 1338), picture the same (at most 0.38 % of the dots differ by over 16 of 255; s12.jpg). k2 done: 100 m -2.0 %, 150 m +3.3 %, 250 m +40 % (software renderer).
  (The guess that stood here, that filling the map with the ground is what costs, was WRONG: see fourth helper.) The new frame at 250 m is no dearer than at 100 m.
- First sheets made: v4-from-150m.jpg, v4-zoom.jpg (scratch only). Building is DONE; what is left is CHECKS.md.

## Third helper (routine after try 1)
- All checks v4t1 (v4/t1.out): tests 116/116, stories 12/12, scripted game PASS (words c7ca3a93 as the other current chunks), picture check PASS, playtimes 0 errors, CLEAN START FAIL: left over sun_reach _sheet (not mended; fix: KEPT list in tests/qa/new_game.gd or clear in scripts/new_game.gd).
- Times v4/tm-{9,17.5}-{1,2,3}.log; pictures v4/day, v4/noonnight, v4/z9; sheets committed 71006aae; readme v4/readme.md. Redraw time: v4/redraw_time.log (second run; first stopped as silent, needs QUIET=1500).
- Redraw time: far.sh runs of stone.gd --time hang headless (await frame_post_draw); measured here with v4/rt.sh -> v4/rt.log. Third helper done, handed in.

## Fourth helper (try 2, mending what the judge found)
- shadow_casters.gd.uid committed.
- Low and nearly level (under 16 degrees down) the reach is now at least 240 m (data far.least/flat/steep; fades out to 26 degrees, so his usual tilts are as before). m3: 3438 calls against 3657 at 45 m, so no dearer. Hardly visible (lo.jpg).
- Why far out is dear in the cloud (m3, 250 m, 9:00): map of 2048, 3072 or 4096 dots a side: 1588, 1611, 1586 ms, empty 1117 ms. So NOT the size of the map or filling it. Taking things out: 1338 -> 722 calls 1524 ms, 467 calls 1200 ms: a jump
  somewhere between, i.e. a limit of the software renderer on how much it takes at once; not proved further.
- What the calls were (m3.log "J who"): a chimney is 3 calls each (159), roofs 2 (106) and their far tiles 1 (53), props one for every colour. So: SunReach.twin/box/prop: one unseen one-piece twin throws the shadow from over 60 m (layer SHEET,
  the thing itself WALL); far roof tiles are THIN; props under 1 m throw none over 160 m (layer SMALL). The twins are INTERNAL children: get_children() passes them by, find_children() does not (guards in cart_loads, house_plants, in_use_shape, track_view).
  Things whose material moves them or has holes (boats, sails, people) keep their own.
- Runs m4 (9:00) and m5 (17:30): new, parts (= no sheets and no twins), old: pictures, counts, times.
- Results (m4, m5): shadow draw calls 9:00 at 61/100/150/250 m: 593/640/666/806 (before this try 874/934/975/1338; old way 4235/2238/401/12); 17:30 at 100/150/250 m: 583/586/532 (old 2669/1694/19). Pictures with and without twins: 0.08 to 0.43 % of the dots
  differ by over 16 at 100 to 250 m (9:00), 0.00 % at 17:30; at 61 m 1.0 %, which is grass still being made in the first picture (d61.png). Times old/new: 100 m -1.6 % and -20 %, 150 m +2.8 % and -5 %, 250 m +52 % and +35 %, 160 m nearly level +9 % (was +41 %).
- Whole-town redraw, old/new in turns here (rt.log): old 374 379 387 400, new 399 400 383 392 ms: +2 %. Making the twins of all 57 kinds of model: 0.3 to 0.5 s once, at the first load.
- The cloud's cost at 250 m (m6): 2000 draws of a single tiny triangle +41 ms, a million tiny triangles +114 ms, the town +550 ms: so it is not the number of draws nor of triangles by themselves. m8 = the same with triangles large enough to be painted, spread over the whole map.
- All 116 rule tests passed (logs/v4b.log), clean start 0 left over (ng2.log; without --qasave), door_steps 0 failed.
- m8: triangles large enough to be painted, spread over the whole map: 600 thousand +90 ms, 500 thousand in 100 draws +50 ms; the town +500 ms. So size of the map, number of draws and number of triangles are all ruled out as the cause ALONE; the
  cause of the cloud's jump at 250 m is still not known (left to look at: the shaders of trees, terrace walls and terrain in the shadow pass). Only a timing on his card settles whether it matters.
- godot-v1 (v1.412, V4 published there as v1.410) merged into wt-steps; what is new against it: 13 files, 153 lines. After the merge: logs/v4c.log (all tests), ng3.log (clean start), m9 (pictures 9:00 and 22:00, new and old).
- m9 (merged code, run here): 58/62/100/150 m at 9:00: 2534/600/643/669 shadow calls; low 45 m 3407 (old 3620); at 22:00 the same sort of numbers. Tests after the merge 121/121, clean start PASS.

## Fifth helper (routine after try 2, Sonnet), started 21:19 UTC
- Under way: farfull v4t2 (t2.out); runs day, noonnight, z9, tm-{9,17.5}-{1,2,3} (go.sh; earlier ones moved to try1/). Next: zoomdiff z9, mk.py for sheets (add view f), clip of zoom, readme.md, commit sheets.
- Fifth helper DONE: all checks pass (t2.out), times tm-*.log, pictures day/noonnight/z9, sheets+clip committed, readme.md updated. Nothing left of the routine.
