# The sea's pictures: what makes them
Each script is started from the top folder and gives the same picture again from the same numbers. Godot takes the new picture in the next time it starts.

- `python3 tools/sea/cala_beds.py` (about 30 s): the sea floor at Cala del Ceppo, from `godot/data/sea_beds.json` -> `cala`: `godot/kit/sea/cala_beds_c.png` (colour), `_h.png` (height of the
  stones), `_s.png` (from when until when the sun reaches each spot, and how it slopes). `--look FILE` also writes a small picture of the floor lit at noon, without water. It says which big boulders found no room.
- `python3 tools/sea/caustics.py` (about 10 s): the net of sunlight, 16 moments of one net below each other, from `sea_beds.json` -> `nets`: `godot/kit/sea/sea_net.png`.
- `python3 tools/sea/cala_floor.py`: the floor at Cala before V12b (`--oldfloor`).
- `python3 tools/sea/foam_age.py`, `ripple_short.py`: the foam's picture and the short ripples.
After a run: `godot --headless --path godot -s tests/sea_beds_test.gd`.
