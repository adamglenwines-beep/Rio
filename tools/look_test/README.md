# Cala del Ceppo look test (16 Dec 2026, chat with Adam)

**Test only. Never merge these branches into `godot-v1` or `main`.** They hold hard-coded test patches.

| Branch | What it shows |
|---|---|
| `test/cala-town` | v1.230 with the Cala piazza as one 3D model (raised to 2.3 m), and a scripted town: houses, harbour, markets. The game's own look. |
| `test/cala-look` | The same town with the look changes: ground colours, light, roofs, plants, rocks, sea, piazza floor. |
| `test/cala-look-2` | M1 (17 Dec): the graphics mockup on top of `test/cala-look`. |
| `test/cala-sea` | SEA1 and SEA2 (17 Dec) on top of `test/cala-look-2`: clear sea at Cala. Report: `docs/reports/cala-sea.md` on `godot-v1`. |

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

## The sea test (`test/cala-sea`)
- **Windows:** `play-test-town.bat sea` starts with all of it on (and the frame time showing); `play-test-town.bat` without `sea`
  starts with the sea as before. In the game, Test tools has two switches, "Sea test: SEA1" (colour and the net of light) and
  "Sea test: SEA2" (the modelled floor), to compare old and new while flying round. The wider shallows are in the island file,
  so they are on only when the game was started with `sea`.
- **Cloud:** environment variables `SEA1=1` (wider shallows, colour, light) and `SEA2=1` (floor); flags `--seashelf`,
  `--sea1look`, `--sea2floor` do the parts one at a time. `--seacost` with `--shots` prints the frame time with each switch.
- **Files:** `tools/island/sea_floor.py` (`shelf_spots`, numbers in `tools/island/capraia_source.json`) makes
  `godot/data/islands/capraia_sea1.bin` and `capraia_sea1_floor.bin` (run `make_island.py`, then rename the two files, and put the
  old ones back). `tools/look_test/rocks_at_sea.py` reads the model's rocks at the waterline (`cala_rocks.json`);
  `tools/look_test/cala_floor.py` makes `godot/kit/test/cala_floor_c.png`, `cala_floor_h.png` and `cala_floor.json`.
  Shader: `sea1_*` and `sea2_*` in `godot/shaders/water.gdshader`; numbers in `godot/data/water.json` under `sea1` and `sea2`.

## The roof and shadow test (`test/cala-roofs`, 17 Dec 2026, chat with Adam)
On top of `test/cala-sea`. Plan for the real game: `claude/roofs-and-shadows-plan.md` on `godot-v1`.
- `godot/scripts/roof_test.gd` and `godot/shaders/roof_test.gdshader`; called from `kit_house.gd` (`roof_polygon`, the roof part of `build`).
- `ROOFTEST=0,1,2,3` builds every kind of roof on every house and `--shots` takes each view with each: 0 now, 1 flat painted,
  2 real 3D ridges (Adam's choice), 3 every tile a shape. Without `ROOFTEST` the roofs are as before.
- `LOOKS=name:hour:ambient x:fill x:shadow reach:ssao in sun:sun x:blur,...` takes each view with roof 2 in those lights.
  The darker shade shown to Adam: `f13:13:0.65:0.5:130:0.2:1.05:0.9`.
- `roof_pictures.sh` is the script used in the cloud (change its paths). Example views: `--views=tgt --cam=tgt,75,3,57.5,62,-50,50,42`.
- Not here: the near and far swap, slate, the church and other placed buildings. Not tried on a real graphics card.
