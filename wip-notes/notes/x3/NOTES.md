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
