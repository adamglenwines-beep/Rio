# DEMO-TIME1

From Adam's sheet Feedback-v2.xlsx (2 Jan 2027), its JOB LIST tab, word for word. The sheet is in `claude/jobs/demo/`.

- **Status:** Ready
- **Priority (as stated by Adam):** -
- **Size (as judged by Claude):** S
- **Session:** 1 Faults, order 5
- **Version run:** not yet

## Adam's words (Details)

If time paused, when it is unpaused it goes back to 1 x speed (regardless of speed it was on prior to

## What Claude found / how to do it

DECIDED by Adam, 2 Jan: unpausing always returns to 1x, never the old speed. Today the code deliberately goes back to the old speed (pause_or_go in field_screens.gd). Space bar and pause button must do the same. Clicking 5x or 10x while paused still starts at that speed.

## Done when

Pause at 1x, 5x and 10x, then unpause: always 1x. Same after loading a paused save.

## Log

- 2 Jan 2027: put in the repo from the sheet. Nothing built yet.
