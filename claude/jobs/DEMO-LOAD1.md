# DEMO-LOAD1

From Adam's sheet Feedback-v2.xlsx (2 Jan 2027), its JOB LIST tab, word for word. The sheet is in `claude/jobs/demo/`.

- **Status:** ✅ done, v1.620 (two questions for Adam)
- **Priority (as stated by Adam):** -
- **Size (as judged by Claude):** S
- **Session:** 2 Screens, order 4
- **Version run:** v1.620

## Adam's words (Details)

Have series of tips displayed at start up on loading screen

## What Claude found / how to do it

The loading screen with an old painting is already in (v1.607). This adds the tips. Short tips, one at a time.

## Done when

A different tip shows each time. Text is readable over the painting.

## What was built (2 Jan 2027)

- One short tip on a soft dark band near the foot of the loading painting. 25 tips, in `godot/data/loading.json` under `tips` (with the band's size, darkness and timing).
- A different tip each time the game opens or a town loads: never the one shown last (kept in `user://loading_last_tip.txt`). While it loads, the next tip fades in after 6 seconds.
- Each tip was checked against the game: the tool keys in `data/ui.json`, the camera keys (`orbit_camera.gd`), Space, Esc, Backspace, Ctrl+S, F1, F3, Tab, M, Menu, Hints. None is about Cart road or Fill a gap (they are being moved).
- Code: `godot/scripts/loading_screen.gd`. Test: `godot/tests/loading_screen_test.gd`.

## What was checked

- `loading_screen_test`: 76 checks pass. 25 tips, each one short line; 200 picks never the same twice in a row, and every tip comes in time; the next tip after a while; every tip fits a screen narrower than 1200 points.
- A picture: `docs/progress/demo-session2/load1-tip.jpg` (gl_compatibility renderer in the cloud, not the PC renderer). The words read well over a light painting.
- The game opened in the cloud with no script error, and a tip was picked and kept.

## Not proved

- Whether the load on Adam's PC lasts long enough to see a second tip. Most of the building happens in one go, when the screen cannot change.

## Questions for Adam

- Are these the right tips? Which to drop, change or add? (The list is in `godot/data/loading.json`.)
- 6 seconds a tip, and the size of the words: right?

## Log

- 2 Jan 2027: put in the repo from the sheet. Nothing built yet.
- 2 Jan 2027: built on branch claude/demo-loadgulls (session 2, Screens). Not yet published.
- 2 Jan 2027: published as v1.620.
