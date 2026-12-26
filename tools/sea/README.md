# The sea's pictures: what makes them
Each script is started from the top folder and gives the same picture again from the same numbers. Godot takes the new picture in the next time it starts.

- `python3 tools/sea/cala_beds.py` (about 30 s): the sea floor at Cala del Ceppo, from `godot/data/sea_beds.json` -> `cala`: `godot/kit/sea/cala_beds_c.png` (colour), `_h.png` (height of the
  stones), `_s.png` (from when until when the sun reaches each spot, and how it slopes). `--look FILE` also writes a small picture of the floor lit at noon, without water. It says which big boulders found no room.
- `python3 tools/sea/caustics.py` (about 45 s): the net of sunlight, 64 moments of one net on one sheet, from `sea_beds.json` -> `nets`: `godot/kit/sea/sea_net.png` (red: a moment, green: the next).
  Then `godot --headless --path godot --import`.
- `python3 tools/sea/lace_ways.py` (3 s): which way and how fast that net runs over the floor, from the picture of the waves and the depths, `sea_beds.json` -> `ways`: `godot/data/islands/<name>_lace.bin`.
  After `shore_waves.py`, run this too. `--look DIR`: pictures with arrows.
- `python3 tools/sea/cala_floor.py`: the floor at Cala before V12b (`--oldfloor`).
- `python3 tools/sea/foam_age.py`, `ripple_short.py`: the foam's picture and the short ripples.
After a run: `godot --headless --path godot -s tests/sea_beds_test.gd`.
