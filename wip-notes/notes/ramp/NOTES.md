# R1 notes (steps into ramps). Checkout /home/user/wt/ramp, branch wt-ramp
- [started] read code; design below
- files: scripts/ramps.gd (rule), scripts/ramp_tool.gd (glue: flights, offers, marks, preview), scripts/ramp_stone.gd (to do: stonework), data/ramps.json
- ways(s) gets kind "slope" (w.was = the steps); J (ramp_joins) records get "was"/"slope"/"grade"; lanes: lane_ramp(li) bytes; hh lanes get "ramp"/"only_ends"
- scratch: survey.gd (all flights of a save), trial.gd (quays tried along the shore)
- 16:10 UTC: built, committed; rule tests 100/100 (ui_test mended for the tenth tool); by hand 50 checks, 0 failed; first scripted game same two words.
- waiting: pcshot (PC renderer pictures, in the queue since 15:05), speedp (old and new side by side), final.sh (clicks and scripted game on the last code)
- [25 Dec 00:25] mending the doubter's five findings: committed; waiting for scratch ramp/mend/g1.sh (clicks, bollards, count); then measure.gd (window), the scripted game, rule tests
- [25 Dec] mend/: g2.sh (scripted game, all tests), g3.sh (speed), meas.sh (doubter's measure.gd, window, late save) queued; then done
- probe on the late save: nobody sinks; left: g2.sh (scripted game) and meas.sh, both in the queue
- done: scripted game old way line for line the same as v1.375 without R1; Adam's way (window) not run after the mend: queue

**From the lead, 25 Dec 05:45 UTC: runs now go to GitHub's machines.** `pl.sh` with vulkan does it by itself (same words, same folders, pictures and log come back at the end, no waiting in line, about 1 minute of setting up);
`$S/far.sh LIMIT LOG cmd...` does it for anything else over two minutes: all rule tests (`LOGS=$S/logs/mine J=4 $S/far.sh 1200 $S/logs/mine.log bash tools/run/tests.sh`), scripted games, stories, the picture check. Several at once are fine.
`HERE=1 $S/pl.sh ...` keeps a small scene here. How it works: the first part of $S/ENV.md. What still waits in line here may be stopped and started again that way.
- [25 Dec 06:35] second mend (mend2/): on a ramp its own height (quay_tool steps_y, Ramps.on); sill over the wedge behind its head (Ramps.join, PlotField.paved_y, ramp_stone); measured with mend2/heads.gd (heads.sh NAME), pictures mend2/pics.sh; committed
