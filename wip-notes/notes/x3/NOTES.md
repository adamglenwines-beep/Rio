# X3 notes (hill plants), checkout /home/user/wt/plants
- 08:45 read all. Today on the late save: Capraia 10,943 candidates (stones too; same number as the mock-up's "today"), 8,747 stand in 701 pieces
  (tuft 3373/97, weed 2033/96, scrub 290/69, bush 1795/196, stone 1256/243); Giannutri 6,432 candidates, 4,855 stand. replant 118 ms, with new candidates 3,075 ms (two islands).
- Plan: scripts/hill_plants.gd (meshes, derived list), data/hill_plants.json, shaders/hill_plant.gdshader, textures/hill_leaves.webp from tools/textures/hill_leaves.py; switch "plants" in data/stone_run.json, --oldplants.
- start picture runs with the tool's run_in_background, never with & (they die); a lost run: gh run download <id> -R adamglenwines-beep/Rio
- 09:15 committed on wt-plants: everything built (first try), test tests/hill_plants_test.gd 264/0. Counts late save: Capraia 6,470 (old 7,491), Giannutri 4,152 (4,207), 0 in wrong places; replant 74 ms (old 127).
- Runs: x3/shots.sh NAME SAVE --view=... (GitHub pictures into x3/out/NAME), x3/timing.sh NAME N, x3/sc.sh (small scene of all kinds, here, 30 s), x3/gl.sh (slow, do not).
- Out on GitHub since 09:14: n1 (new), o1 (old), t1 (timing).
- 10:20 thinned the straw tufts (drifts), rosemary dusty with a top from above. Final places are VIEWS in qa. Runs n3 o3 t3 done or out, n4 t4 = the final state.
- 10:40 found: plant shadows seen from 64 m up cost +25% at 120 m (cloud); mended with far.shadow_up 36. Final runs out: p4, t5, n5. Then final_sheet.py o3 n5, answer.
- 11:35 finished: final timing t6, sheet done, CHECKS.md and README-x3.md written.
- Routine after try 1 done (Sonnet): farfull x3t1 all pass, timing t9, pictures n9/o9, sheets (sheet9.py) committed, readme.md written, small9.sh (ground, button), sl9.sh (save/load), anew9 (beside 7ba0b005).
- 13:00 judge1: looked at all four islands, midday/evening/night/morning, old beside new, timed 8 own views, lane and houses drawn and taken away again. All right but for: rosemary's flat tops hover like a lid from low and close (judge1/rosemary.jpg), 17 plants stand inside the boulders at the ends of terrace walls, one of them an agave at (7.5,-25.9) (judge1/agave.jpg; count: judge1/rocks.gd). Sheets judge1/s1..s10.jpg.
- 13:05 try 2: rosemary redrawn (own top picture, cell 2,1), tops lie lower (shape.top_at), no plant in a boulder (TerraceWalls.boulders, HillPlants._off_boulders), straw paler; scripts in x3/try2 (go.sh pictures, rocks.sh, count.sh)
- 13:35 try 2 done: rocks 0 in boulders, fingerprint same after save/load (3606041590), timing t10, sheet x3-hill-plants-close.jpg (try2/close.py). Left: the routine of CHECKS.md (all tests, the two older sheets again).
- 13:39 routine after try 2 (Sonnet): farfull x3t2 all pass, timing t11, pictures n11 + sheets committed; running: t12 (every round), p11 (close), sl11 (save/load)
- 14:06 routine after try 2 done: sheets committed (ab03791a), readme.md, t11/t12 timing, sl12/sl13 local 3606041590 (far sl11 gave SCRIPT ERROR)

## Judge, round 2 (25 Dec, 14:50 UTC), scratch x3/judge2
- Own pictures (new/, close/, sheets s1 to s4, k1 to k4): last round's five faults are mended. Counts, boulders, save and load, build and take away: confirmed.
- The step of 25 to 30% at 95 to 120 m (cloud): tip2.gd shows it is there with ONE bush as with all, and gone when the plants cast no shadow ("all, no shadows" = "none"). So it is the plants' shadow
  shader, as a fixed step. tip3.gd tries far.shadow_m 60 and 45 in place of 80.
- tip3.gd (old / 80 / 60 / 45 m of plant shadows, ms): d110 1292/1395/1117/1119, c120 1180/1459/1426/1150, d95 1207/1457/1146/1150, u120 (85,-25,30,-32,120) 1202/1451/1457/1440 (no shadow there at 45: a step of the renderer).
  So far.shadow_m 80 -> 45 in data/hill_plants.json takes the step away in 3 of 4 places; 40 and 60 m pictures look the same (judge2/t3.jpg).
- The "one number" differs between machines (3124789659 on GitHub, 3606041590 here) though all 16,909 plants, written out, are the same to the letter (dump*.txt): last bits only. Round before hashing.
- Verdict: pass, with those as small mends.
