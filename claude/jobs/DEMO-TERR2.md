# DEMO-TERR2

From Adam's sheet Feedback-v2.xlsx (2 Jan 2027), its JOB LIST tab, word for word. The sheet is in `claude/jobs/demo/`.

- **Status:** Done, v1.614
- **Priority (as stated by Adam):** -
- **Size (as judged by Claude):** S
- **Session:** 1 Faults, order 7
- **Version run:** v1.614

## Adam's words (Details)

Appears no way to delete a terrace

## What Claude found / how to do it

It can be done, but is hidden: Roads, then "Delete a path", then click the terrace wall. Half the cost comes back. Add a clear Delete button to the Terraces tool.

## Done when

A new player finds it from the Terraces tool.

## Log

- 2 Jan 2027: put in the repo from the sheet. Nothing built yet.
- 2 Jan 2027, **v1.614.** The Terraces tool has its own **Delete** button (the bin icon), after Height. It picks the delete tool; a click on a terrace wall then deletes it, half its cost comes back. Esc: done. Words: data/terraces.json say.delete, say.delete_tip.
  Checked: `tests/qa/terrace_height.gd --do=delete` with real clicks (a wall built, Delete pressed, a click on the wall: "Deleted the wall: 3 stone came back"), ui_test, the 14 stories (13: terrace walls pulled down). Not seen on screen.
