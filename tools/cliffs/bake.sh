#!/bin/bash
# D1 (plots, checks and cliffs run): makes the sea cliffs of the islands. Run it after changing the numbers in
# godot/data/cliff_look.json solid (all but "look" and the plants' sizes, which the game reads itself), or an island's ground.
#   tools/cliffs/bake.sh                 all four islands (about five minutes)
#   tools/cliffs/bake.sh capraia         only that one
# Needs python3 with numpy, scipy and Pillow, and godot on the path. Writes godot/kit/cliffs/<island>.res and
# godot/textures/cliff_slabs.webp. The three steps: godot/tools/cliff_ground.gd writes the ground as the game sees it, make_cliffs.py
# makes the rock (masses.py its great shapes, strata.py its fine pattern; godot/tools/thin_cliffs.gd takes out points it can spare), and
# godot/tools/pack_cliffs.gd packs it for the game.
set -e
top=$(cd "$(dirname "$0")/../.." && pwd)
work=${CLIFF_WORK:-$(mktemp -d)}
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1
timeout 300 godot --headless --path "$top/godot" -s res://tools/cliff_ground.gd -- --to="$work"
rm -f "$work"/*.clf
python3 "$top/tools/cliffs/make_cliffs.py" "$work" "$@" --tile
timeout 600 godot --headless --path "$top/godot" --import > /dev/null 2>&1 || true
timeout 600 godot --headless --path "$top/godot" -s res://tools/pack_cliffs.gd -- --from="$work"
if [ -z "$CLIFF_WORK" ]; then rm -rf "$work"; fi
