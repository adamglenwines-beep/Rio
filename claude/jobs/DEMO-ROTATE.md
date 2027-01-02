# DEMO-ROTATE

From Adam's sheet Feedback-v2.xlsx (2 Jan 2027), its JOB LIST tab, word for word. The sheet is in `claude/jobs/demo/`.

- **Status:** Done, v1.615 (five questions for Adam)
- **Priority (as stated by Adam):** -
- **Size (as judged by Claude):** M
- **Session:** 1 Faults, order 6
- **Version run:** v1.615

## Adam's words (Details)

Re-instate R to always be for camera - make new way to rotate building to be hold Shift and use mousewheel (Shift should be default way to "shift" function, eg shift + click for more than 4 building plot corners). Should be able to rotate building much more than current 4 directions

## What Claude found / how to do it

This reverses v1.607, where R turns what is in hand. Now: R is always camera. Shift + mousewheel turns what is in hand, in small steps, not 4 directions. Shift + click for more than 4 plot corners (the code allows 5 today). Update the key hints and the guide.

## Done when

R never turns a building. Any angle can be placed, and doors, paving and roads still fit.

## Log

- 2 Jan 2027: put in the repo from the sheet. Nothing built yet.
- 2 Jan 2027, built (helper, branch claude/demo-rotate, on v1.613).
  - **Made to happen first:** in v1.613, R turned what was in hand and then did not tilt the camera (`orbit_camera.gd` asked `PlotField.hand_turns`); R and T turned a building only a quarter at a time (`place_turn` 0 to 3).
  - **Cause:** v1.607 gave R to the thing in hand; the Build tool kept a building's turn as whole quarters only.
  - **What changed:**
    - R is always the camera's (tilt), whatever is in hand. T does nothing now. The R/T keys are gone from `plot_field.gd` and `field/field_plots.gd`.
    - **Shift + mouse wheel** turns what is in hand, one step a notch (`PlotField.turn_in_hand`). While something in hand turns, Shift + wheel does not zoom (`orbit_camera.gd`); with nothing in hand it zooms as before. The wheel alone always zooms.
    - A building turns **15 degrees a notch, to any angle**. The number is `data/play.json` place `turn_step_deg` (with its about line): **Claude's pick, easy to change.** The rule is `PlaceRules.turned`. The turn is kept as the old quarters (`place_turn`) plus what is left over (`place_rest`); a building that is not square keeps it in its `face`, the same field a building beside a lane already used since R8. So its footprint, door, terrace (N26), door steps, the paving before its door, the walking outlines and the model all go by that angle through the code that was already there for lane-facing buildings. Beside a lane it still turns to the lane first, and the hand turn is added on top. On a quay `OnQuay.fit` takes the extra angle too.
    - Stairs, a one-house plot's front, a plot of four corners and decorations turn with Shift + wheel too, one of their own steps a notch, as R and T did (decorations: 45 degrees or another colour; a four-corner plot: a quarter).
    - Shift + click for more than 4 plot corners: already so in the Plots tool (`zd_click(..., shift)`); left as it is.
    - Words: the key hints (decorations, plot of four corners) say Shift+Wheel; the tips in `stairs.json`, `single_plot.json`, `own_plots.json`, `on_quay.json`, `decorations.json`, `play.json`; `docs/manual/README.md` (keys table, Build, Logistics, questions) and `docs/guide/README.md` (one house at a time, and a new row for the step in the numbers table).
  - **Checked:** rule tests `r_key` (rewritten: R tilts with anything in hand; Shift + wheel turns and does not zoom only while something turns; the angle rule: 24 ways round, back to square, either way; a 30-degree footprint and door; a quarter kept as a facing stands where the old quarter stood), `decor`, `on_quay`, `game_start`, `chart`, `heathens`, `sea_camera`, `town_window`, `ui`: all pass. New check `tests/qa/free_turn.gd` on EFFORT1.save: store house, wood store, shrine and chapel, beside a lane and in the open, turned 30 degrees with real Shift + wheel notches and placed: ghost turned and allowed, placed, standing at that angle, footprint and door turned, model at that angle, no more corners on a lane than unturned, no script error; R tilts and turns nothing (79 checks, 0 failed). `tests/qa/one_plot.gd --part=FIT` (another front by Shift + wheel: wrong 0) and `tests/qa/terraces1.gd --do=show` (stairs turned by Shift + wheel: all six right).
  - **Not proved:** played by hand on Adam's PC (a real mouse wheel on Windows; on a Mac, Shift turns the wheel sideways, which is also taken). `fresh_start.sh` and `stories.sh` were not run (plots themselves did not change). Whether houses of later levels, carts and walkers look right round a building at an odd angle over days of play. At a bend of a lane a large building (the chapel) can reach 0.8 m onto the lane, turned or not: that was so before this job.
  - **Questions for Adam:**
    1. Is 15 degrees a notch right? (`turn_step_deg` in `play.json`; 5, 10, 30 or 45 also come back square.)
    2. Beside a lane a building first lines up with the lane, and Shift + wheel turns it from there, so it can stand crooked to the lane. Claude's pick, to check with Adam: keep it so (what you turn is what you get). Or should a building beside a lane stay square to the lane?
    3. Decorations still turn 45 degrees a notch (their own number in `decorations.json`, `turn`). Should they turn in the same small steps as buildings? Claude's pick, to check with Adam: left at 45 for now.
    4. A plot of four corners (chapel, store house, cottage with a plot) still turns a quarter a notch, because its walls and gate are laid out square to its sides. Free angles there would be a job of its own. Should it be one?
    5. Holding Shift also shows the upgrade marks over houses (as before). Is that in the way while you turn a building?
- 2 Jan 2027, **v1.615.** Joined to godot-v1 on top of v1.614. Checked again after the join: r_key, decor, on_quay, game_start, chart, heathens, sea_camera, town_window, ui, time_after_pause, plot_draw; the 14 stories.
