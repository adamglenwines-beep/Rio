# Country cottages (branch `kit-cottages`, 15 Dec 2026)

Three stand-alone houses for ground served by a cistern, each at level 1 and level 2, made in Blender from Adam's six
pictures. **New files only. Nothing in the game uses them yet** and no game script or game data was changed.

Adam's decisions: these are standard models that stand alone, not houses fitted to a plot. He places a cistern and the
cottages appear round it by themselves as families arrive, up to the cistern's limit. Suggested by Claude, not yet
confirmed: show the spots beforehand so he can remove any.

| File (level 1 / 2) | Whole size w x d (m) | Walls (m) | Triangles, house + props (1 / 2) |
| --- | --- | --- | --- |
| `cottage_leanto_1/_2` | 10.3 x 5.9 | 6.8 x 4.6 | 11,133 + 3,414 / 15,915 + 4,016 |
| `cottage_porch_1/_2` | 10.5 x 10.5 / 12.0 x 10.5 | 8.8 x 5.0 | 13,102 + 6,792 / 19,945 + 9,028 |
| `cottage_stair_1/_2` | 13.5 x 8.8 | 6.6 x 4.8, wing 2.9 | 20,384 + 8,378 / 26,004 + 9,306 |

- List: `godot/data/kit_cottages.json`. Pictures: `godot/screenshots/cottages/` (grey box = 1.8 m person).
- A pair shares its pivot and walls, so level 2 can replace level 1 on the spot. `cottage_porch_2` adds a bread oven
  that sticks out 1.4 m further on the left: keep that ground free from the start.
- Each file has two nodes: `House` and `Props`. Hide `Props` at a distance or on slower machines.
- Fronts face +Z. Stone base goes to y = -1.2 under the walls; the porch posts go 0.5 m down. The yard in front needs
  fairly level ground. Loose props do not follow a slope.

## To use them in the game
- Add `kit_cottages.json` to the lists `prop_kit.gd` reads, so the textures are kept.
- Set `vertex_color_use_as_albedo = true`. Here the vertex colour holds each tile's and board's own colour as well as
  the shading, so without it the roofs look flat and pale.
- `CotLeaf` is a cut-out texture (alpha scissor, double sided): keep the imported material.
- The plaster texture shows the same stones as `BldRubble`, laid out by position, so holes line up with bare wall.
- Level 1 town houses are bare stone until lime arrives at level 2. Two level 1 cottages have old plaster: Adam has
  been told; treat cottages as their own rule.

## Build
```
python3 tools/kit/props/cottages_tex.py      # textures
python3 tools/kit/props/cottages.py          # models and list
python3 tools/kit/props/cottages_render.py OUT_DIR [--quick] [--only a,b] [--views hero,back,right,close]
```

## Honest read
- Checked in Blender renders and in a bare Godot 4.7.2 project (browser-type renderer). **Not seen in the game**, under
  its light or on its hills, nor on Adam's PC.
- Heavy for small houses, above all the stair house. Eight round one cistern could be up to about 280,000 triangles close up before
  Godot's own distance versions. Measure before using many.
- Weaker than the pictures: rubble is a picture on a nearly flat wall; leaves are flat cards; no grass against the
  walls; the yard is the bare ground of the game.
- Left out on purpose: trees, terrace walls, paving, vines in the field and the chickens.
