# Speed test, round 2 — handoff (started 19 Dec 2026)

Goal: same end-of-day timing as `rio-test/docs/progress/pc-speed/report.md` (v1.235, 17 Dec), on two more versions,
so there is one table: v1.235 / v1.241 (9bc211b, speed fixes F1–F4 only) / v1.271 (7b8fd09, newest godot-v1).

Setup (in this folder `SpeedTest/v2`):
- `v1241/` and `v1271/`: clones checked out at those commits, `config/name` set to "Borgo Speed Test",
  stop-watches from `rio-test/docs/progress/pc-speed/tools/stopwatches.diff` applied with `git apply --3way`.
- Save: `rio-test/docs/progress/pc-speed/late.save` copied as Slot 1 into `%APPDATA%\Godot\app_userdata\Borgo Speed Test\saves`.
- Godot: `C:\Adam\Games\Godot\Godot_v4.7.2-stable_win64_console.exe`, run in the game's own window (Adam asked for the desktop program, not headless).
- Flags: `--speedprobe=slot --probedays=N --probeout=<file>` (see report line ~201).

## Progress
- [x] clones made and diff applied. Conflicts: newer code has its own T3/T4/F2 timing in plot_field.gd, so plot_field.gd is
  left UNCHANGED (no Q3 sub-splits there); main.gd merged keeping both sides (`keepboth.py`). freeze_log.gd, households.gd applied clean.
- [x] save: `Borgo Speed Test/saves/1.save` already equals late.save (checked with cmp)
- Run command (from `v2`): `Godot_v4.7.2-stable_win64_console.exe --path v1241/godot -- --play --speedprobe=1 --probedays=3 --probeout=probe-v1241-1.txt > out/v1241-window-1.log`
- Note: another Godot process (pid 24892, likely Adam's editor) was running during runs; Manor Lords closed.
- [x] v1.241 × 3 runs (logs `out/v1241-window-1..3.log`; Godot segfaults on quit, after the numbers — harmless)
  End of day ms, day 1 / day 2 (2 rebuilds) / day 3: run1 3055/5286/2625, run2 2776/4692/2379, run3 2793/4875/2354.
  v1.235 same test (report): 7524/14092/7189. So v1.241 is about 2.7–3× faster.
- v1271 main.gd: keepboth left a duplicate old `if` line at 655 → removed it (parse error otherwise).
- [x] v1.271 × 3 runs
- [x] table in `v2/results.md` — DONE. Possible next: repeat questions 2–5 of the brief on v1.271; push results to the `pc-speed` branch if Adam wants.

## Notes
- Fresh clones must be imported first (`--headless --path <copy>/godot --import`) or the game fails with
  "Could not find type PlotField" and hangs; run 1 was lost to this (15-min timeout). Also add a timeout to every run.
