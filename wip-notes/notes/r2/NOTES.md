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
