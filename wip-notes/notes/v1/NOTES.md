(first line will be: memory before / after)
# V1 notes (24 Dec, 16:10 UTC)
- wt/v: data/pictures.json (list), tools/textures/set_imports.py (writes .import), tests/pictures_test.gd, tests/qa/pictures.gd (one run, several texture sets swapped in).
- v1/old = copy of the checkout at c79013ce with its imports (before). v1/mips = only .import + .godot/imported of the mips-only state (to be made after the first import).
- v1/pictures.packed.json = the data file for commit 2 (packing). Commit 1 = mips only.
- Averages: water bed_mean constant, roofs.json models.clay constants (old values). noise.png is smooth: its smaller copies are alike to level 4.
- import.sh NAME = import through room.sh. runwhere.sh = where things are in slots fresh/late (headless).
