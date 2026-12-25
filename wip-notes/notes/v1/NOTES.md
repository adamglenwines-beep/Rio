MEMORY OF A RUN HERE (PC renderer, 1600x900, slot fresh, VmHWM): see the end of these notes; packing takes only about 0.4 to 0.8 GB off, a run of slot fresh now takes about 9 GB either way (seat of 5600 is too small for it!).
# V1 notes (24 Dec, 17:00 UTC)
- Commits on wt-v: f30f54e9 mipmaps, 47f70e4f packing + picture_means.gdshaderinc. After it (not committed yet): the pebbles under water get no extra blur (water.gdshader pgx), engine-facts.
- wt/v: data/pictures.json (list), tools/textures/set_imports.py (writes .import), tests/pictures_test.gd, tests/qa/pictures.gd (one run, several texture sets swapped in), tools/textures/compare_sets.py (numbers).
- v1/old = copy of the checkout at c79013ce with its imports (before). v1/mips = .import + .godot/imported of the mips-only state.
- v1/three = pictures of run 1 (sets now, old, mips). ATTENTION: its first set (now) lacks grass and foam (they are laid bit by bit; first visit). So compare mips with old there. pictures.gd does a lap first since.
- Run 2: v1/pc-two.sh (sets now, old; places2.json), then v1/pc-old.sh (the untouched old checkout: v1/oldrun). Logs two.log, oldrun.log, memory in mem.log.
- All 100 rule tests passed at 47f70e4f (tlogs, tests.out).
- To do: look at run 2, sheets v1-close.jpg, v1-from-above.jpg, readme.md, engine-facts section, commit.

## 24 Dec 22:50 UTC, from the lead
The builder was cut off by a usage limit at about 17:48 and the machine was restarted. Everything it had is committed on wt-v (last commit 8f96710c). Read these notes and the commits first and go on from there; do not start from nothing.

## 25 Dec 03:05 UTC, from the lead
Going on now. godot-v1 has moved on to v1.391 (old switches taken out: some shaders are shorter there); do NOT merge it in, the lead does that. New since your notes: ENV.md's last part (a small own scene in the PC renderer needs only about 1.5 GB and
gets a seat at once; the whole game in the PC renderer needs 8.9 GB and waits long: so take all the pictures you still need in ONE such run). What is left is the list "To do" above: look at run 2 (if its pictures are gone, take them again in one run), sheets, readme.md, commit, hand in.

## 25 Dec 03:20: six.sh pc = the one last picture run (now against old, pictures AND shaders of the old checkout), out in v1/six, places6.json; six.sh gl = quick try. After it: sheets.py, readme.md, commit.
- 25 Dec 04:00: the first six.sh run was stopped: QA.snap's quick way does not apply at the game's own picture size (0.77), so it took 60 whole frames a place; pictures.gd waits by itself now (_settle). Running again. redraw.sh (headless, redraw old/new) waits in the queue: redraw.out. Rough readme.md and sheets.py are written.
- 25 Dec 04:35: FOUND by run six (now against the true old shaders): bed_mean was handed to the water shader as a Color, which arrives as 0 in a plain vec3, so shallow pebbles were far too bright. Mended in main.gd + test, committed. Pictures of v1/six with sea in them (dock, piazza, low, stone, above150) are OUT OF DATE for "now"; land, cliff, church, store, sky are fine. Next: seven.sh = the sea places again (out v1/seven), then sheets.py (takes pictures from seven where there, else six).
