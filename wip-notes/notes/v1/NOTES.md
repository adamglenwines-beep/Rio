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
