# ARCH2: The big code files split again

One job from the old list, word for word. State on the day of the split: waits. Needs first: only if it helps, and only when no side branch waits to be joined.

## The job

<!-- old list 11-11 -->
- [ ] **ARCH2 · only if it helps, and later · The big code files split again.** Adam, 6:18 pm: "consider splitting files again (like before) if of benefit / gotten too large". `field_harbour.gd`, `game_ui.gd` and `field_live.gd` are over 100,000 bytes again. **Not while the parked side branches of `claude/handoff-2026-12-30-to-the-new-chat.md` wait to be joined:** moving code under them would make every one of them clash. After that by S2's rules, and only where coming jobs work in those files. Details: SPLIT, point 2.
<!-- end -->

## What the old list says about it elsewhere (a copy)

<!-- copy 603-603 -->
- **Splitting code files (S2), for ARCH2:** moving only, nothing changed. One file at a time, each its own version, one clear subject a file. Only when no helper has unfinished work in it and no side branch waits. The scripted game's words, the tests, the redraw check and the speed are exactly the same before and after; if one is not, undo that file and go on.
<!-- end -->

## What was done (3 Jan 2027)

Adam, 3 Jan: "an audit of our file and the file hierarchy and the file sizes [...] I'd like to look at doing this again if of benefit and safe to do so", and "Go ahead if safe". Moving only.

- **v1.628, the screen:** `scripts/game_ui.gd` (131 KB) is four files: `scripts/ui/ui_base.gd`, `ui_bar.gd` (top bar), `ui_menu.gd` (Menu), `game_ui.gd` (65 KB).
- **v1.629, the harbour:** breakwalls and boat ramps are in `scripts/field/field_shore.gd` (56 KB); `field_harbour.gd` has 59.
- **The notes** (no version): `DESIGN.md` is 12 KB, its parts in `docs/design/`; `godot/README.md` holds v1.610 on, older ones in `docs/version-notes/`; the run of 23 to 31 Dec went from `PROGRESS.md` to `docs/progress-archive/`; `claude/engine-facts.md` is an index, the facts in `claude/engine-facts/`. Word for word. What a new chat is told to read went from about 375 KB to about 50.
- **Older notes that name a function** in `game_ui.gd` or `field_harbour.gd`: search `godot/scripts` for the function.

**Left as they are:** `field_live.gd` (110 KB: the rules of carrying; no job of the week works mainly in it), `shaders/water.gdshader` (112 KB, one shader), `plots.gd`, `field_cards.gd` and `field_daily.gd` (just under 100 KB), the test and model scripts. Split them only when a job works in them for long.

**For Adam to decide, nothing was deleted:** `n.tmp` (a helper's leftover, 469 bytes); `docs/progress` (452 MB of pictures and films); `assets/textures` (568 MB: the sources of the game's textures); about 350 `pictures/...` branches of old test runs; the old switches M to P (`docs/reports/old-switches.md`).
