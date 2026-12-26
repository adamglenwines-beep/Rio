# Y7 notes (26 Dec)
- Built (commit on wt-y7): Sea.tick() is the one clock (scripts/sea.gd): slows to 0 within rolling.pause.eases (data/water.json, 0.4 s) when Play.on and GameClock.paused(). water.gdshader t = roll_time (was TIME);
  ramp_wash.gdshader t = global sea_now (project.godot shader_globals, set in Sea.tick). Clouds' shadows: Sea.now() + Sea.stood, so they go on.
- Test: tests/sea_pause_test.gd. Pictures: tests/qa/sea_pause.gd through y7/pic.sh old|new NAME (copy in y7/pause.gd for the old version). Runs: old/, new/, film/ + .log/.out
- Results: see CHECKS.md, last part. In a pause 0 to 178 dots of water change in 3 s (they are plants in front of it), before: all of it. The clock costs 0.002 ms a frame.
- pause.gd must go along to GitHub: export EXTRA=$S/y7/pause.gd (first two runs hung without it).
- Still moves in a pause: smoke, plants, clouds' shadows (also over the still water), flicker of window lamps.
- 06:09 routine helper (Sonnet): farfull y7t1 (t1.out), pictures old/new re-run (builder's kept in old.builder, new.builder), timing time2.log started
- t1: ALL DONE, all passed (138/138 rules, 12/12 stories, fresh PASS word aa6ae890 as y3j/y4j, redraw PASS, clean start PASS)
- routine done: sheets y7-pause.jpg, y7-moments.jpg, y7-pause.mp4 committed; readme.md updated; timing time2.log 3 rounds
