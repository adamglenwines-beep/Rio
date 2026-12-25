# R2 notes (ramps that end on open ground). Checkout /home/user/wt/ramp, branch wt-ramp, starts from a1b73bab
State: built, tested, pictured. What is left is in CHECKS.md.
- Rule: scripts/ramp_ground.gd (find). Tool and what stands: scripts/ramp_tool.gd ("R2: down from a piazza", on_ground, pins, of_pad, open_world, under_ramps, for_a_ramp, lead). Stones: scripts/ramp_stone.gd (r.ground). Numbers and words: data/ramps.json "open".
- A ramp's mark {"of":"pad","at","in","foot","turn","slant","clear","entry"} holds its flight in its place (pins), so that a lane drawn to its foot does not move the steps (PiazzaShape.entries would). "steps": the player had it away again, and the steps stay there.
- Walking map: a short lane with only_ends + ground + shape (PlotField._hh_lanes); a lane's points under it are "cut" (more than 25 cm under it); nobody hooks on through its side (Households.through_ramp).
- Keys: drawn_key() is in _lanes_open, the piazza's key in services_changed and _f2_key_ground.
- r.sh NAME SAVE SCRIPT = a run without a window (r2/NAME.log); pics.sh NAME args = pictures on GitHub's machines (r2/NAME/); sheet.py = a sheet.
- Merges with origin/godot-v1 (v1.403, with X3's hill plants) without a conflict; those plants ask the same trodden-ground map and give_way.
- Tried and dropped: refusing where the old lane would not reach the ramp (30 of 51 could not be made); a lane's points under any part of the foot cut out (left a stub nobody could get off).
- Routine after try 1 done (Sonnet helper, 25 Dec): all checks (r2t1; clean start failed once on _moorings, passed on rerun), turns (r2/turnsT.log), pictures (r2/t1x/), sheet committed 60f6c3f0, r2/readme.md. No film, no evening set.

## Try 2 (25 Dec, evening): what the first judge found, mended
- A mark now keeps the ramp's own numbers (RampGround.keep: turn, slant, clear, y, out, long, low, tilt, land, deep) and stand() makes the very same ramp from them; find() is only asked at the click and when the piazza's height or edge changes ("anew"), and then only on the same side.
- foot = the ramp's own foot, also in a mark that is steps again; ends = the ends of the lanes that were there before the click. Every other lane end near the ramp is "led" to it and makes no way in (RampTool.for_a_ramp, _led_here); crossings of the piazza's edge by such a lane within beside_lane do not either.
- Lanes led to the foot take the ramp's height and come back to their own (PlotField._lane_heights, lane_ys_own, lane_tilt = aslant with the ground; field_drawing and _on_lane_y use it).
- Drawing: LaneRoute has ramps as obstacles with a free spot at the foot; _no_ramp makes what still crosses one red. Building on one: RampTool.in_way in place_service.
- Other flights keep off a ramp (ramp_lines, off_steps). Pits: fill_pit, fill_neck in RampGround._backs.
- Dropped: easing the lane back over a fixed 6 m (made it steeper than 1 in 5); only pinning lanes within 1 m of height; ramps in LaneRoute.relax (zigzags).
- Scripts: r2/t2/lanes.gd (--seed=, many places), late.gd, jump = judge1/jump.gd, shot.gd + pic.sh (pictures), run.sh.
- Last commit a780dd20. Ramps.walled(r) = the ramp less its last stones (lane_in + 0.1 m): used for the obstacles of a lane being drawn, so a lane may turn sharply back from the foot.
- lanes.gd stops after 170 s, so the NUMBER of ramps differs from run to run (22 to 28 for one seed); only compare within one TOTAL.
- What was run on which commit: timing old/new (turns.log), wc pictures, R1's test first time: 5bb03843. new_game (pass): c4ed222f. First new_game run: 1 left over, _moorings, whose stopwatch AND a checksum differed; passed on the next run; not looked into further. fresh_start: between 5bb03843 and c4ed222f. All 112 rule tests, qa/ramps.gd, qa/ramps_ground.gd (159), late.gd: a780dd20.
