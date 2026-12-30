### The twenty dearest things we draw (TOP20, measuring only)

- **What:** everything the game draws was counted, thing by thing, and then timed on Adam's PC in two made towns from three heights: `docs/reports/top-20.md`. Nothing in the game was changed.
- **What it says:** window shutters are the dearest thing that could be made lighter (about 2.5 of 40 ms at the usual height, and nearly 2 of the processor). Feet of houses, grass and laid stones take about 1 each. Docks, shrines, barrels and single buildings cost too little to be measured.
- **Five suggestions** stand at the end, together about 3 ms at the usual height by estimate. None is built without his yes.
- **To count again:** `godot/tests/qa/top20_count.gd` (names in `top20_names.gd`), with `--dists=60,22,120 --out=<folder>`.
