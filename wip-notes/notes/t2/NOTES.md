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
- DONE: sheets and film committed; readme.md written; timing out/turns4.log, out/turnsd2.log. Old pictures: basepics.gd against 85697405 (out/base). --oldbigboats shows the pre-T1 boats, not the game before T2.

## Try 2 (25 Dec, builder on Opus): after the judge. Commits on wt-sails after 59e001f0
- Clean start: names in KEPT (tests/qa/new_game.gd); out/newgame3.log "0 left over: PASS".
- Side ropes (big_rig.gdshader loosed(), loose(); data sailing.side_ropes): cast off one after the other, the end drops to the deck, goes round ahead of the man, is made fast at the mast. Looked at in out/r1.jpg (leudo), out/r2.jpg (tartana, one step earlier).
- Numbers from sailing.gd and the shader into data/big_boats.json "sailing": flap, half_set, flutter_s, sheet_s, lean_with, lean_rest, tiller.turn_s, lying.flutter.
- Cheaper: field_harbour._sails() asks SailingBoat.rests()/waits() before anything about the way; wakes hand on the trail only when laid, look at a floating thing once, at an idle boat one frame in nine.
- Timing (out/three1.log, 5 turns, one machine): old 2.47, new 2.60, new without wakes 2.54 ms (+5.3%; try 1: +6%). Whole redraw 395 / 395 ms. Drawn: out/turnsd3.log.
- Film with all twelve pieces: join.sh, join.py (cuts), pictures out/f-<boat>-<view>.
- 111 of 111 rule tests (logs/t2b.log), stories 12 of 12, fresh start PASS with v1.399's words, redraw check PASS, day list 0 faults at normal and fastest speed, save and load goes on (yard 0.91 -> 0.95).
- Not from T2 (for Z1 or the berths): near moored boats long mooring ropes lie straight over the water and end at nothing, beside the outpost boat's buoy at (94, -117) in the late save; the same in the old version.
- out/play2.log (--playtimes=late): 0 script errors (the works were not compared with those before the load). Drawn timing: out/turnsd3.log.

## Routine helper (after try 2), 25 Dec
Running in background: farfull t2t2 (t2.out), turns (out/turns5.log, out/turnsd4.log, 3+ rounds), go2.sh (all pictures anew + join.sh film). Old try-1 pictures/sheets moved to out/try1/. Then: python3 sheets/make.py, look, readme.md, commit.
- Routine done: t2.out all PASS; out/turns5.log, out/turnsd4.log; sheets+film remade and committed a580dacd; readme.md final. Old try-1 pictures in out/try1/.
