#!/bin/bash
# D1 (plots, checks and cliffs run): makes the sea cliffs of the islands. Run it after changing the numbers in
# godot/data/cliff_look.json solid (all but "look" and the plants' sizes, which the game reads itself), or an island's ground.
#   tools/cliffs/bake.sh                 all four islands (about fifteen minutes on a busy machine)
#   tools/cliffs/bake.sh capraia         only that one
#   tools/cliffs/bake.sh vernazza        another land of godot/data/lands.json (CT1), always by itself
# Needs python3 with numpy, scipy, Pillow and numba (pip install numpy scipy Pillow numba), and godot on the path. Writes
# godot/kit/cliffs/<island>.res and its two pictures <island>_n.webp and <island>_m.webp. The three steps: godot/tools/cliff_ground.gd writes
# the ground as the game sees it, make_cliffs.py makes the rock (masses.py its great shapes, solid.py the rest, atlas.py lays out the pictures;
# godot/tools/thin_cliffs.gd takes out points it can spare), and godot/tools/pack_cliffs.gd packs it for the game.
# The pictures of the stone itself (godot/textures/cliff_*.webp) are made once, by tools/cliffs/scans.py.
set -e
top=$(cd "$(dirname "$0")/../.." && pwd)
work=${CLIFF_WORK:-$(mktemp -d)}
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1
timeout 300 godot --headless --path "$top/godot" -s res://tools/cliff_ground.gd -- --to="$work" --land="${1:-capraia}"
rm -f "$work"/*.clf
python3 "$top/tools/cliffs/make_cliffs.py" "$work" "$@"
python3 "$top/tools/cliffs/take_out.py" "$work" "$@"          # N10: single outcrops that are not wanted
cp "$work"/*_[nm].webp "$top/godot/kit/cliffs/"
timeout 600 godot --headless --path "$top/godot" -s res://tools/pack_cliffs.gd -- --from="$work"
timeout 900 godot --headless --path "$top/godot" --import > /dev/null 2>&1 || true
if [ -z "$CLIFF_WORK" ]; then rm -rf "$work"; fi
