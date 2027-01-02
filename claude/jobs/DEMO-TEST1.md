# DEMO-TEST1

From Adam's sheet Feedback-v2.xlsx (2 Jan 2027), its JOB LIST tab, word for word. The sheet is in `claude/jobs/demo/`.

- **Status:** Done, v1.614
- **Priority (as stated by Adam):** -
- **Size (as judged by Claude):** S
- **Session:** 1 Faults, order 9
- **Version run:** v1.614

## Adam's words (Details)

Sea floor at Cala - always on, remove Test Switch for this

## What Claude found / how to do it

Keep the sea floor at Cala on and remove its test switch. Three other sea floor switches depend on it: keep the best look on.

## Done when

The switch is gone and the floor looks as it does now with it on.

## Log

- 2 Jan 2027: put in the repo from the sheet. Nothing built yet.
- 2 Jan 2027, **v1.614.** Two switches had this name: "Sea floor at Cala" (SEA2, the boulders and weed) and "Sea floor at Cala: dark beds" (V12b, which "Sea: a floor with depth" and "Sea: floors of all islands" follow). Both were on. Both buttons are gone from Test tools and both stay on, so the floor looks as it did. Their flags still turn them off for a test (--nosea2, --oldfloor). Claude's pick: both, as both bear the name; if Adam meant only one, the other comes back with one line (data/stone_run.json no_button).
  Checked: sea_beds_test, ui_test, the 14 stories. Not seen on screen.
