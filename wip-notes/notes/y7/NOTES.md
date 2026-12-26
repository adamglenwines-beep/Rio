# Y7 notes (26 Dec)
- Built (commit on wt-y7): Sea.tick() is the one clock (scripts/sea.gd): slows to 0 within rolling.pause.eases (data/water.json, 0.4 s) when Play.on and GameClock.paused(). water.gdshader t = roll_time (was TIME);
  ramp_wash.gdshader t = global sea_now (project.godot shader_globals, set in Sea.tick). Clouds' shadows: Sea.now() + Sea.stood, so they go on.
- Test: tests/sea_pause_test.gd. Pictures: tests/qa/sea_pause.gd through y7/pic.sh old|new NAME (copy in y7/pause.gd for the old version). Runs: old/, new/, film/ + .log/.out
