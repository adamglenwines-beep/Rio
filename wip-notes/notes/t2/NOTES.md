# T2 sailing notes (rules, sail, leaning, men). The wake is another helper's, in the same checkout (NOTES-wake.md); commit with ci.sh "message" (only my files)
Files: scripts/wind.gd + data/wind.json, scripts/sailing.gd (rules), scripts/sailing_boat.gd (drawing), field_harbour.gd _sea_clock/_under_sail/_lane, sea.gd set_float_lean, big_rig `pulled`,
data/big_boats.json "sailing", tests/sailing_test.gd, tests/qa/sailing_bench.gd (no game), tests/qa/sailing.gd (game).
Quick looks: pre.sh OUT boat fps from to "yaw,pitch,dist,height" row   (software preview, 30 s, no men);  sb.sh NAME boat views fps from to  (bench, PC renderer, with men);
## State, 25 Dec (builder on Opus)
- sailing_test, wakes_test green again. day list of the late save (--more): 0 faults in 7201 looks at 11 boats (out/day1.log).
- Changed: hoist_least 3 s + hoist_part 1.8 (faster speeds), flogging sail in big_rig.gdshader (wild), wake torn instead of an even pane (wake.gdshader), sailing.gd --late.
- Commands here: film.sh, late.sh, wb.sh (wake bench), list.sh, t.gd (timing old/new). Runs go to GitHub by themselves (2 to 15 minutes).
