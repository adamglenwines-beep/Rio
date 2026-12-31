# HELP1 on `claude/help1-join`: ready for the last publish (31 Dec 2026)

Adam wants it out tonight and tries it himself. It goes out in one version with the boat shadows and the split job list (his yes, 31 Dec), after the crash fix `claude/newgame-fix`: the hints show in new towns only.
The branch: v1.602 (`9202ffb7`) with `claude/parked-help1` joined. Not published; the version number, README section, plan and handoff are not touched.

**The join.** One clash, in `DESIGN.md`: both sides' lines are kept (GOAL2's, then HELP1's). Two small changes on top:
- `game_ui.gd`: the hint buttons are a row of two like the Menu's other rows (FIT1), and `open_menu()` calls `update()`, so "Show them all again" is there at once, in a pause too.
- `tests/qa/hints.gd`: `--startscreen --hintsmenu` plays the Menu's buttons and the screen for a new game by real clicks.

**Checked on GitHub's machines (only what the join can reach).**
- `hints_test`: 66 checks, passed. The Menu's buttons and the screen for a new game by real clicks: all right (off stays off in the next new game).
- A clean new game: nothing left over. The screen for a new game: PASS, 29 of 29. Wells anywhere on Capraia and Manarola: PASS.
- Pictures in the PC renderer: the first four hints (well tool, spring, road tool, piazza) point at the right thing.
- A whole new game played only by what the hints show (`tests/qa/hints.gd`, up to 10 families): STILL RUNNING when this was written; branch `pictures/r604h-hints`.

**Not run: the whole check.** It runs once, on the joined copy of all of tonight's jobs.
Hints are off in every scripted game (`Hints.by_itself`, `main.gd`), so the scripted game must give the same words as before.
Places where another branch may clash: `new_game.gd` (one line in `forget()`), `main.gd` (three lines in `_ready()`), `save_game.gd` (two lines), `game_ui.gd`, `DESIGN.md`. Keep both sides.

**To write at the publish.** README section: `claude/parked-2026-12-30/readme-help1.md`. Then the PROGRESS line, HELP1's row in the handoff, and the box in the plan.

**Unfinished.** The comparison with and without hints (`claude/parked-2026-12-30/help1-NOTES.md`): four short plays by a Claude, little gain for one kind of player, none for the other. Adam judges that. Not timed on his PC.
In the Plots tool's one-plot way (PLOT1) the hints about clicking round the ground were not tried.

**What Adam tries, in a new game (Menu, Hints switches them):** do nothing for about 12 seconds at each step.
1. At the start: "Wells are built with this", at the Build tool; with the well in hand "Fresh water here: click it".
2. After the well: the Roads tool, then "Start here, at the piazza".
3. After a road: the Plots tool, then "Good ground: click round it", then the tick and the red hammer.
4. When the first family has come: "Here families get their work", then its house.
5. When there is a catch and nobody sells it: the way to the stall, step by step.
6. After about two and a half minutes: "Rest the mouse on things", if he has not done it.
A click on a hint puts it away for good; Menu, "Show them all again" brings them back. A town saved before has none.
