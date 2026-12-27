# Part N batch 2: done. wt/sea, branch wt-n-faults, on v1.458
N43 698916af, N13 5bd0176c, N10 eadce95d, N38 773fbff6, N9 84ecc3be. All checks passed (full.out); afterwards only site_ground.gd's bank and colour changed.
Merge with v1.459: one small conflict in godot/tests/qa/new_game.gd (KEPT list: keep both sides).
Do not bake Capraia's cliffs anew on v1.459: bake.sh would cut all beds afresh; tools/cliffs/take_out.py is enough for a single outcrop.

## Mend after the judge (27 Dec, 07:05)
Fault was real: N9 froze a house's floor also when the player raises/lowers the piazza. Now nudge_piazza() notes what each floor would be worked out from just before (_floors_before), and _floors() lets
HouseFloor.follow() take the houses on the paving along by the same step (family or not); a house on a lane that went too is settled anew (or by as much, if it had kept its floor against a later road).
No other change (road, quay, terrace, "make bigger") moves a floor. Checked: judge/raise.gd here (m2.log): doors -0.05 at every height, lane house at 79.5,-57.1 also right. behind_row.gd now raises 2, lowers 3, raises 2, saves, loads.
Runs under way on GitHub: m3pic (old N9 beside new, pictures in n9m/), m3lev (piazza_level late save + piazza_clicks), all checks: full2.out.
Done, committed as "N9 mend". Everything passed: all checks (full2.out, same words of the scripted game as before), behind_row old FAIL (20 doors off) / new PASS incl. load, piazza_level on the late save 126/0 wrong, piazza_clicks 63/0.
After the full checks only behind_row.gd got its builders finished before the close pictures. Pictures: docs/progress/adam-feedback-2026-12-27/n09-with-the-piazza.jpg (n09-floor-stays.jpg still true).
Not done: a piazza made bigger moves no floor (houses must stand clear of it anyway).
