# DEMO-TIME1

From Adam's sheet Feedback-v2.xlsx (2 Jan 2027), its JOB LIST tab, word for word. The sheet is in `claude/jobs/demo/`.

- **Status:** Done, v1.614
- **Priority (as stated by Adam):** -
- **Size (as judged by Claude):** S
- **Session:** 1 Faults, order 5
- **Version run:** v1.614

## Adam's words (Details)

If time paused, when it is unpaused it goes back to 1 x speed (regardless of speed it was on prior to

## What Claude found / how to do it

DECIDED by Adam, 2 Jan: unpausing always returns to 1x, never the old speed. Today the code deliberately goes back to the old speed (pause_or_go in field_screens.gd). Space bar and pause button must do the same. Clicking 5x or 10x while paused still starts at that speed.

## Done when

Pause at 1x, 5x and 10x, then unpause: always 1x. Same after loading a paused save.

## Log

- 2 Jan 2027: put in the repo from the sheet. Nothing built yet.
- 2 Jan 2027, **v1.614.** Made to happen: `pause_or_go` (field_screens.gd) set the game going at `_speed_was`, the speed before the pause, so a pause at 10x went on at 10x. Mended: the pause button and Space always go on at 1x ("slow"). Clicking 5x or 10x while paused still starts at that speed. A paused save goes on at 1x too. The tip and the manual say "at 1x".
  Checked: new `tests/time_after_pause_test.gd` (11 checks: pause at 1x, 5x, 10x, then go on: 1x each time; 10x clicked while paused; a paused save), ui, game_clock, sea_pause, the 14 stories. Not tried by hand.
  Not changed, a question for Adam: screens that stop the game by themselves (a fault report, the photo view, the start screen) still put back the speed it had when they close. Should those go back to 1x too?
