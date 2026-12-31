# SHADOW1: joining note (31 Dec 2026, made in Claude Duet)

One shadow for a boat, not two. Branch `claude/shadow1`, one commit on `godot-v1` 9202ffb (v1.602). No version number, no change to the plan or to `godot/README.md`: whoever joins it writes those.

**What one sees.** In clear shallows a boat has one shadow, on the sea floor, where a sun's ray bent by the water puts it. In deep water it is a soft dark cloud beside the hull, without the lines of masts and yards. A boat in a hill's shade has none. Before and after: `docs/progress/shadow1/before-after.jpg`.

**Files**
- `godot/shaders/water.gdshader`: `sun_bent`, `boat_between`, `boat_under`; the floor shadow; `light()`.
- `godot/scripts/boat_shade.gd` (new): how high a boat stands, and whether the sun gets to it over the hills. Asked again only when the sun or the boat has moved.
- `godot/scripts/main_land.gd`: `_floor_light` hands that to the sea; `boat_cloud` is set as numbers; the flag `--twoshadows` = as before.
- `godot/data/water.json`, `floor`: `boat_one` (0 = as before), `boat_face`, `boat_cloud`.
- `godot/tests/boat_shade_test.gd` and `godot/tests/qa/boat_shadow.gd` (pictures; `--time` measures) are new.

**Checked:** 21 rule tests that this can reach passed on v1.602 (sea, boats, light map, pictures, piers). In pictures: gozzo at Cala at noon, in the early afternoon and in the hill's shade, tartana in 24 m, two boats in 6 m, and the port with its pier, which keeps its shadow. In the evening nothing differs in the place looked at, for it lay in the hill's shade.

**Not checked:** the whole check, the time on Adam's PC, a boat under sail.

**Known limits:** only hills are asked, not houses: a boat in a house's shade keeps its floor shadow, and that house's shadow gets thin where the boat's own would lie. As before, the sixteen boats nearest to the eye have a shadow on the floor; a seventeenth keeps the old one on the water.
