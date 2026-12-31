# HELP1 on `claude/help1-join`: ready for the last publish (31 Dec 2026)

Adam wants it out tonight and tries it himself. It goes out in one version with the boat shadows and the split job list (his yes, 31 Dec). The hints show in new towns only.
The branch: v1.604 (`920027a4`, with the crash fix and BRUSH1) with `claude/parked-help1` joined. Not published; the version number, README section, plan and handoff are not touched.

**The join.** One clash, in `DESIGN.md`: both sides' lines are kept (GOAL2's, then HELP1's). Changes on top:
- `game_ui.gd`: the hint buttons are a row of two like the Menu's other rows (FIT1), and `open_menu()` calls `update()`, so "Show them all again" is there at once, in a pause too.
- **Mended, `hints.gd`:** "Good ground for the stall" pointed just past the piazza's edge, so a click there was refused; it points at ground that takes the stall now, a little off the point too (`beside`). "Room for more homes here" pointed at land too steep for a house, or at a road's very end; it keeps to the planner's own rule now, and with no such ground it says to draw another road.
- `tests/qa/hints.gd`: it draws on and presses the tick as a player does; `--startscreen --hintsmenu` plays the Menu's buttons and the screen for a new game by real clicks.

**Checked on GitHub's machines (only what the join can reach).**
- `hints_test`: 66 checks, passed. The Menu's buttons and the screen for a new game by real clicks: all right (off stays off in the next new game).
- A clean new game: nothing left over (`pictures/r605h-cl1`; run again after the mends: `pictures/r606h-cl1`).
- Before v1.604 was joined: the screen for a new game, 29 of 29; wells anywhere on Capraia and Manarola: PASS.
- A whole new game played only by what the hints show, on the final code (in a window without a graphics card, not on GitHub): 10 families, 0 wrong. Seen: well, road, plots, approve, work, stall, room, hover. **Never needed there, so not seen on this version: homes, far, steps, grow.**
- Pictures in the PC renderer: the first four hints point at the right thing.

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

**With the four-click plots (also in the last publish):** the fourth click finishes a shape by itself, so the hint "Here is the tick" may hardly come any more. Look at it once the two are joined: `tests/qa/hints.gd` clicks four corners and then looks for the tick. The Plots words in `godot/data/hints.json` still fit.
