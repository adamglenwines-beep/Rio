# GOAT1 notes (branch wt-goat1, checkout /home/user/wt/goat1)
Adam: "CHEESE!!!". Brief: plan file, GOAT1 lines. Rules first, then look, version 1, no second try.
## Design (30 Dec)
- `scripts/goats.gd` rules: pens (services kind goat_pen with own_plot), goats per pen, crates (goats/4, rounded, at least 1), who works one (as SaltPans.share: one family a pen), grounds() for "near".
- `scripts/own_plot.gd` + `data/own_plots.json` kinds.goat_pen ("slope": ...): shed on its own small level floor, the rest NOT levelled; wall follows the ground.
- `scripts/goats_view.gd`, `goat_mesh.gd`/res, `shaders/goat.gdshader`: one MultiMesh, movement on the card, nothing worked out far away, stands still in a pause, not saved.
- trade `cheesemaker` (use), good `cheese`, sold at bread stall (`also`), keeps for ever, delicacy, trading ship 1 coin. FOOD.md tells VEG1.
- shed model: Blender script (tools/kit/props/buildings11.py) run on GitHub with bpy (see $S/clothes/far_build.sh). Goat: sculpted in Python like the mule.
## Done / left

## State, 30 Dec ~05:00 UTC
Built and in branch wt-goat1: rules (goats.gd, trades.gd), pen (own_plot.gd _pen), herd (goat_herd.gd), drawing (goats_view.gd, goat.gdshader, kit/people/goat.res), shed, rocks, cheese crate (buildings11.py), icons.
Checks: tests/goats_test.gd; tests/qa/goats.gd (--qasave=late --save=goatpen --days=4; then --qasave=goatpen --loaded; --land = steep empty country; --out=DIR pictures).
goat.bin is made by tools/kit/goat/goat.py (needs numpy, scikit-image, fast-simplification: $S/goat1/py), then tools/bake_goat.gd makes goat.res. Blender things on GitHub: $S/goat1/far_kit.sh (all | icons).
Left: look at pictures, merge godot-v1 (v1.584) and VEG1, speed old/new, whole check, tag goat1, delete $S/goat1/py.
