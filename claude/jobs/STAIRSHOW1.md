# STAIRSHOW1: Stairs that fit are shown while pointing

Adam's wish, 31 Dec 2026. Being built the same evening on branch `claude/stairs-that-fit`. Needs first: nothing.

- [ ] **Today** straight stairs that do not fit at a terrace wall show red, and only a click on the red looks for stairs along the wall.
  1. While he only points: if straight stairs do not fit but stairs along the wall do (left or right), those show at once in green with their price, and one click builds them.
  2. Red only when no way fits, with the reason, as now.
  3. If both sides fit, the choice is steady: no jumping to and fro when the mouse moves a little. The keys that turn stairs still work.
  4. A shape he chose with a key stays his choice; if it does not fit, words say which way would.
  5. Smooth: the search takes up to 24 ms, so it runs only when the mouse rests for a moment, or its answer is kept for the same bit of wall. While it looks, nothing red.
- **Where:** `godot/scripts/stairs_tool.gd` (`_turned`), `stair_plan.gd` (`_other`, `_no_way`), `data/stairs.json` (`along_wall`).
- *Done when* tests cover: only along the wall fits, nothing fits, straight fits, his own choice kept; and `tests/qa/terraces1.gd` no longer expects a click on red.
