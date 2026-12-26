# Y2 notes (berthing times)
Rule in one place: godot/scripts/berthing.gd + data/berthing.json. `hour + row` of a landing = the second the boat ARRIVES; `L.ashore` (field_daily.gd) = berth later; LiveFish.lands(L) is read everywhere.
Boats: fishing_day.gd _of -> FishTrips.day(lands + berth, ..., haul morning, up = haul home, rests). D.home = fish ashore = crew walks off. D.up / S.up_share = time on land coming home (own number, the morning's is as before). D.rests / S.rests = lies at a quay without a toss, crew aboard.
beach_haul.gd plan(): 20 s / 16 s always: pace of a heave .89-1.08 (ramp .8-1.1), rest = breathers; >11 heaves: runs up farther.
Tips: game_ui.gd berth_tip / use_tip.
Tests: tests/berthing_test.gd, beach_haul_test.gd, tests/qa/berthing.gd (a counted day + pictures), toss_day.gd and haul_bench.gd adapted.
Runs: y2/count.sh a|b|c, y2/days.sh a|b|c, y2/both.sh (old and new town, two days), y2/pic.sh beach|ramp|quay|pier; logs in logs/y2.
Found: a ramp's boat has key "ramp:..", not "fish:..": berth_of handles it.
Done: all of the building, tests, counted days (count3_a/b, count2_c), save.log, new.log PASS, fresh game old/new/new, sheet, README text. Left: CHECKS.md 1, 6, 9 (all rule tests at once, timing, picture of the tips).
## Routine helper (Sonnet), after try 1
- t1.out all green (132 tests, 12/12 stories, fresh aa6ae890.., clean start PASS, redraw PASS). Timing logs/y2/turns.log: no difference. Tips pictured y2/tips/ (Fishing brush tip runs off screen).
- Old/new pictures: y2/on.gd + on.sh, far.sh with EXTRA=on.gd QUIET=600, logs/y2/on5_*; out y2/on/{old,new}. (--film is main.gd's own switch: use --y2clip.) Next: sheet y2/sheet2.py -> docs/progress/..., clip, readme y2/readme.md done.
- Sheets done: docs/progress/plots-checks-cliffs/y2-old-new.jpg, y2-from-high.jpg, y2-beach.mp4 (y2/sheet2.py, y2/clip/), y2-berthing.jpg as it was. readme.md rewritten. Note: old game hauled BEFORE the landing (old pictures at the same clock show the boat already up).
