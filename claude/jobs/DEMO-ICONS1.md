# DEMO-ICONS1

From Adam's sheet Feedback-v2.xlsx (2 Jan 2027), its JOB LIST tab, word for word. The sheet is in `claude/jobs/demo/`.

- **Status:** ✅ done, v1.618 (a look: Adam judges)
- **Priority (as stated by Adam):** -
- **Size (as judged by Claude):** M
- **Session:** 2 Screens, order 1
- **Version run:** v1.618

## Adam's words (Details)

Change buid icons in bottom row - see ICONS1 tab for pic

## Notes to self / Adam to do

Look at the first version and say what to change.

## What Claude found / how to do it

See ICONS1 tab. Cart road moves inside Roads. The church-like icon moves into Build, next to Decorations. The red "What does this one do?" icon looks like Edit plots: click a suggested plot, then drag its corners. Leave it where it is until Adam decides.

## Done when

Bottom row matches the picture. Every moved tool still works.

## Pictures

- [DEMO-ICONS1-1.png](demo/pictures/DEMO-ICONS1-1.png)

## What was built (v1.618)

- The bottom row is now, left to right: **Roads, Approve plots, Change plots, Functions, Boxes, Build, Terraces, Logistics, Production**. That is the order of the ICONS1 picture.
  (Plots still shows only with the Test switch Draw plots on, right after Roads.)
- **Cart road** has no button on the row any more. Click **Roads**: the row above it has a **Cart road** button beside Delete a path. Click it again to go back to a footpath. The key **K** still picks it.
- **Fill a gap** has no button on the row any more. Click **Build**: its picture (the little garden wall) is the last tab, right after Decorations. The key **U** still picks it.
- **Change plots** (the red "What does this one do?") stays where it was, beside Approve plots. It is Change plots: click a plot the game suggests, then drag its corners, merge or delete, before you approve it.
- Where: the order in `godot/data/ui.json` "tools" (a new `in` word for a tool that lives inside another); code in `game_ui.gd` (`_gaps_tab`, `inner_shown`, the Roads row).

## Checked

- ui_test (the new order), gaps_test, decor_test, cart_roads_test, carts_test, marks_needed_test pass. The click scripts for the cart road and the gaps now press Roads or Build first.
- Pictures at 1600 x 900 (cloud, quick renderer, not the PC one): the row, Roads open with Cart road, Build open with the gap tab. No faults in the screen check. `docs/progress/demo-session2/icons1.jpg`.

## Not proved

- Not seen on your PC. The Cart road button shows words, not its picture.

## Questions for Adam

1. Change plots: keep it on the row, move it, or take it out? (It is the red "What does this one do?" in your picture.)
2. The Cart road button inside Roads: words "Cart road", or only its picture?

## Log

- 2 Jan 2027: put in the repo from the sheet. Nothing built yet.
- 2 Jan 2027: built and published as v1.618.
