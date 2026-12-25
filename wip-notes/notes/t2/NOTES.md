# T2 sailing notes (rules, sail, leaning, men). The wake is another helper's, in the same checkout (NOTES-wake.md); commit with ci.sh "message" (only my files)
Files: scripts/wind.gd + data/wind.json, scripts/sailing.gd (rules), scripts/sailing_boat.gd (drawing), field_harbour.gd _sea_clock/_under_sail/_lane, sea.gd set_float_lean, big_rig `pulled`,
data/big_boats.json "sailing", tests/sailing_test.gd, tests/qa/sailing_bench.gd (no game), tests/qa/sailing.gd (game).
Quick looks: pre.sh OUT boat fps from to "yaw,pitch,dist,height" row   (software preview, 30 s, no men);  sb.sh NAME boat views fps from to  (bench, PC renderer, with men);
## State, 25 Dec (builder on Opus)
- sailing_test, wakes_test green again. day list of the late save (--more): 0 faults in 7201 looks at 11 boats (out/day1.log).
- Changed: hoist_least 3 s + hoist_part 1.8 (faster speeds), flogging sail in big_rig.gdshader (wild), wake torn instead of an even pane (wake.gdshader), sailing.gd --late.
- Commands here: film.sh, late.sh, wb.sh (wake bench), list.sh, t.gd (timing old/new). Runs go to GitHub by themselves (2 to 15 minutes).

## State at the end (25 Dec, 12:00) - last commit 1930637b, tree clean
- Late-save pictures were grey because 3D was switched off when they were taken; mended in tests/qa/sailing.gd. out/s1 (g3.jpg by day and dusk, g4.jpg dusk and night) looked at: good.
- Last films with the last code: out/m1, out/m2, joined in out/first.mp4; sheet out/z2.jpg.
- 111 of 111 rule tests; fresh start PASS with both words as v1.399; save and load; day list 0 faults.
- Timing: out/turns3.log (no picture: frame 2.47 -> 2.63 ms, +6 to 7%), out/turnsd.log (drawn: +1% from 150 m, +3% from 30 m).
- Left: before/after sheets against 85697405 (CHECKS.md 5b and 6). README.txt is a draft.
## Routine helper (after try 1), 25 Dec ~12:10
Running: farfull (t1.out), out/turns4.log, out/turnsd2.log, out/w1,w2 (bench), out/w0,w0on,w0d,w0don (game, without/with wake), out/m1old (--oldbigboats, script oldpics.gd), out/m3 (tartana arrive, leudo leave). Then sheets in docs/progress/plots-checks-cliffs/, readme.md.
- t1.out: 111/111, stories 12/12, fresh PASS with right words, redraw PASS, playtimes 0 errors; CLEAN START FAILS "7 left over" (sailing statics, Wakes _clock); base 85697405 passes (out/newgame_base.log). Code not changed.
