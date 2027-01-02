# DEMO-TOOM1

From Adam's sheet Feedback-v2.xlsx (2 Jan 2027), its JOB LIST tab, word for word. The sheet is in `claude/jobs/demo/`.

- **Status:** ✅ done, v1.619 (questions for Adam)
- **Priority (as stated by Adam):** -
- **Size (as judged by Claude):** M
- **Session:** 2 Screens, order 2
- **Version run:** v1.619

## Adam's words (Details)

Restrict icons at start - only have those icons display that player has unlocked - eg before well built Roads, Buildings, Build (Town & Water, Work and Stores, Harbour), Terraces, Plots display as normal.
All others are desaturated / obvisoulsly greyed out. Hovering over them will say "Build a water supply first (either a Well or Cistern from the Build menu)

## What Claude found / how to do it

Grey out, do not hide. Use the hover words from Details. Do after ICONS1, as both change the same buttons. Check that a cistern really unlocks the rest, as your words say.

## Done when

In a new town only your listed buttons are bright. The rest light up once the water supply is built.

## What was built (v1.619)

- Until a well or a cistern stands (built, not only marked out), these stay bright: **Roads** (and Cart road inside it), **Plots**, **Approve plots**, **Change plots**, **Build**, **Terraces**.
  In Build: **Town and water**, **Work and stores**, **Harbour**.
- Everything else is greyed out and cannot be clicked, and its key does nothing: **Functions, Boxes, Logistics, Production**, and in Build **Food and market**, **Faith**, **Decorations** and **Fill a gap**.
  Hovering over one says: "Build a water supply first (either a Well or Cistern from the Build menu)".
- As soon as the first water supply stands, all light up. A loaded town with a well is bright from the start.
- The lists, the words and how grey: `godot/data/ui.json` "water_first". Code: `game_ui.gd` (`water_ready`, `locked`, `grey`).
- Checked in the code: a cistern counts as a water supply, as your words say.

## Checked

- ui_test, gaps_test, decor_test, cart_roads_test, marks_needed_test pass. The fresh-start game (played by real clicks: plots drawn, houses approved) ran its first 12 days as before.
- Pictures (cloud, quick renderer): a new town with the greyed buttons, a town with a well where all are bright. `docs/progress/demo-session2/toom1-new-town.jpg`.

## Not proved

- The hover words were not seen in a picture (they are set in the code). Not seen on your PC.

## Questions for Adam

1. Your list says "Buildings". I took it as **Approve plots** (the house button) and kept **Functions** greyed. Is that right?
2. Decorations and Fill a gap are greyed too. Should they be bright from the start?

## Log

- 2 Jan 2027: put in the repo from the sheet. Nothing built yet.
- 2 Jan 2027: built and published as v1.619.
