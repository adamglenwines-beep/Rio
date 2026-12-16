# Cala del Ceppo look test (16 Dec 2026, chat with Adam)

**Test only. Never merge these branches into `godot-v1` or `main`.** They hold hard-coded test patches.

| Branch | What it shows |
|---|---|
| `test/cala-town` | v1.230 with the Cala piazza as one 3D model (raised to 2.3 m), and a scripted town: houses, harbour, markets. The game's own look. |
| `test/cala-look` | The same town with the look changes: ground colours, light, roofs, plants, rocks, sea, piazza floor. |

## Start it
- **Windows, to fly around:** double-click `play-test-town.bat`. It asks once for the Godot 4.7.2 program. It has not been tried on a
  Windows PC. `play-test-town.bat houses` leaves out the harbour and markets; `harbour` leaves out the markets.
- **Cloud pictures:** `gc.sh` (paths are for the old chat's workspace: change them). About 3 to 4 minutes a run. One run at a time;
  two at once ran out of memory.
- Both use environment variables: `ASSET=1` (piazza model), `CALA=1/2/3` (houses / + harbour / + markets), `LIGHT=1` (no haze, shadows to
  350 m, neutral shade; only meant for `test/cala-look`).

## Where the patches are
- `godot/scripts/plot_field.gd`: `_as_asset`, `_draw_asset`, `_shape_piazzas` (outline from `godot/data/ceppo_outline.json`), no pots, no lane joins.
- `godot/scripts/main.gd`: `_play_test` (`cala_stage`), `LIGHT` in `_apply_time`, `--alllevels` also sets `house_levels`.
- `godot/data/play.json` -> `test_cala` (lanes, stalls in code). `suggest.json` start = every. `map_layers.json` rings and labels off.
- `godot/kit/test/piazza_ceppo.glb` is built by `asset2.py` (town) or `asset3.py` (look, with coast rocks). Both need `bpy`, and `hts.py` for heights.

## Not tested
People walking, carts, saving, speed on a real graphics card, Windows start file.
