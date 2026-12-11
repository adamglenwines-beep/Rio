# Town centre: the well, levels 1 to 5 (branch `run/W1-assets`, 11 Dec 2026)

The well at the heart of every town, growing with the town. One `.glb` per level; each holds the
well or fountain **and** the round apron of ground right round it. The game lays the wider piazza
paving itself. **New files only; nothing in the game uses them yet.**

| File | What it is | Height | Footprint radius | Apron (material, top) | Triangles |
| --- | --- | --- | --- | --- | --- |
| `well_1.glb` | Basic well: rough stone ring (three uneven courses), two forked posts, windlass pole with crank, rope and bucket, second bucket, stepping stones | 1.83 m | 2.94 m | `Paving_Earth`, beaten earth, 3 cm | 9,742 |
| `well_2.glb` | Stone well-head: dressed drum 1.24 m across and 0.97 m high on a base slab, moulded coping, wrought-iron overthrow with scrolls and pulley, bucket on its rope, stone trough | 2.48 m | 2.95 m | `Paving_Rough`, irregular stone, 3 cm | 6,602 |
| `well_3.glb` | Small fountain: round basin 2.6 m across, wall 0.52 m, square pillar with two iron spouts | 1.99 m | 2.98 m | `Paving_Flags`, stone flags, 3 cm | 5,456 |
| `well_4.glb` | Carved fountain: octagonal basin 3.2 m across with panels, diamond bosses and corner piers, on one step; turned column, four spouts, pine-cone finial | 2.54 m | 3.00 m | `Paving_Cobble` inside a stone kerb ring; cobbles 5 cm, kerb 11 cm | 8,304 |
| `well_5.glb` | Ornate fountain: two scalloped bowls over a moulded, gadrooned round basin 3.5 m across, on two round steps; water falls from every lobe | 3.08 m | 3.26 m | `Paving_Marble`, chequered dais 14 cm high with a marble kerb | 18,164 |

Files: `godot/kit/props/wells/` (models), `godot/kit/props/wells/tex/` (new textures), list
`godot/data/kit_wells.json`, pictures `godot/screenshots/wells/` (`well_1.jpg` .. `well_5.jpg`,
`lineup.jpg`; the grey box is 1.8 m tall).

```
python3 tools/kit/props/wells.py                       # build all five, textures and the list (10 s)
python3 tools/kit/props/wells.py --only well_3
python3 tools/kit/props/wells_render.py OUT_DIR [--quick] [--only well_1] [--views hero,top,low]
python3 tools/kit/props/wells_render.py OUT_DIR --lineup
```

## Placing them (for the session that wires them in)
- Pivot: centre of the well at ground level. +Y up, metres. Front faces +Z in Godot, but all five
  look the same from every side, so any rotation is fine.
- Each file is one mesh, one surface per material. Material names are exact (no `.001`).
- The apron's edge is turned down 5 to 6 cm into the ground so no gap shows. On levels 1 and 2 the
  edge is uneven on purpose (earth, rough stones); levels 3 to 5 are round.
- The ground under it should be flat for a radius of about 3.3 m.
- **Parallax swap:** the apron surface is the one whose material name begins `Paving_`. Its UVs are
  flat and world-scale: `u = x / tile + 0.5`, `v = y / tile + 0.5` (Blender axes; tile = metres per
  texture repeat, in the list as `tile_m`). The list gives each apron's texture set and height map.
  With the game's `ground.gdshader` (which uses world x,z itself), `tex_scale = 1 / tile_m`.
  Level 4 uses the game's own `textures/cobble.jpg` + `cobble_n.jpg` + `cobble_h.jpg`, so the
  existing `cobble_warm` material can go straight on it.
- Height maps (512 px) for the other four aprons are in `wells/tex/*_h.jpg`. The `.glb` files do
  not use them; they are there for the parallax shader.
- `WellWater` (basin water) and `WellWaterDark` (down the well shaft) are opaque and glossy with a
  small ripple normal map; `WellFall` is the falling water (flat pale teal ribbons). All three can
  be swapped for a water shader. Nothing moves.
- Contact shading is baked into the vertex colour (`COLOR_0`). Godot's import turned on "vertex colour
  as albedo" for every material **except the `Paving_` one** (checked headless; reason not found).
  So: if the imported apron material is kept, set `vertex_color_use_as_albedo = true` on it; if the
  parallax shader is swapped in, multiply `COLOR.rgb` into its albedo. Otherwise the apron has no
  contact shadow round the well.

## Piazza paving for the game to tile (names only, nothing built)
| Level | Texture set (`assets/textures/`) | Ready-made files |
| --- | --- | --- |
| 1 beaten earth | `Ground067` (lightened, greyed) | `wells/tex/Paving_Earth_{c,n,r,h}.jpg` |
| 2 rough paving | `stone_wall` | `textures/stone_wall_{c,n}.jpg` (already in the game) + `wells/tex/Paving_Rough_h.jpg` |
| 3 stone paving | `Bricks111B` (lightened, warmed) | `wells/tex/Paving_Flags_{c,n,r,h}.jpg` |
| 4 cobbles | `cobblestone_floor_001` | `textures/cobble.jpg`, `cobble_n.jpg`, `cobble_h.jpg` (the game's lane cobbles) |
| 5 marble / patterned | `floor_tiles_06` (lightened, warmed); calmer alternative for the wide area: `pavement_05` | `wells/tex/Paving_Marble_{c,n,r,h}.jpg` |

## Textures (the "gozzo treatment", kept small)
Textures are **not inside the `.glb` files**; each `.glb` points at shared `.jpg` files. Blender
cannot write that, so `wells.py` exports the mesh only, then writes the materials and packs the
`.glb` itself (`pack_glb`). Tints for reused textures are colour factors in the material.

| Material | Texture set | Files | New? |
| --- | --- | --- | --- |
| `WellStone` (dressed stone), `WellRubble` (level 1 ring, ochre tint) | rock_face_03 | `kit/props/harbour_tex/QuayStone_{color,normal,roughness}.jpg` | reused |
| `WellTimber`, `WellRope`, `WellIron` | Planks012, Rope001, Metal041B | `kit/props/dockhouse/dockhouse_Dock{Timber,Rope,Iron}_{c,n}.jpg` | reused |
| `Paving_Rough` | stone_wall | `textures/stone_wall_{c,n}.jpg` | reused |
| `Paving_Cobble` | cobblestone_floor_001 | `textures/cobble.jpg`, `cobble_n.jpg` | reused |
| `Paving_Earth`, `Paving_Flags`, `Paving_Marble` | Ground067, Bricks111B, floor_tiles_06 | `wells/tex/…_c` 1024 px, `_n` `_r` `_h` 512 px | new |
| `WellMarble` (level 5 fountain and kerb) | Marble007 | `wells/tex/WellMarble_{c,n,r}.jpg`, 512 px | new |
| `WellWater`, `WellWaterDark` | made by the script | `wells/tex/WellWater_n.jpg`, 256 px | new |

**Because of the reuse, do not delete, rename or re-make** `harbour_tex/QuayStone_*`,
`dockhouse/dockhouse_Dock{Timber,Rope,Iron}_*`, `textures/stone_wall_*` or `textures/cobble*`
without rebuilding the wells. (The dockhouse files are the ones Godot pulled out of
`dockhouse.glb`; if that model is ever rebuilt with different slot names, change the paths in
`MATS` in `wells.py`.)

Every new texture's `.import` has `compress/mode=1` and `compress/lossy_quality=0.85`.

## Reference photos used (private repo `Rio-reference`, nothing copied from it)
- `style-target-v3/sheila-video-07-00m25s.jpg`: the piazza fountain. The source for level 5 (two
  scalloped bowls, moulded round basin, water falling from the lobes) and for the level 4 apron
  (cobbles inside a round stone kerb).
- `style-target-v3/sheila-video-contact-sheet-2.jpg` (same fountain, wider) and
  `sheila-video-contact-sheet-3.jpg` (frame 10: the round patterned paving disc seen from above,
  with its kerb; frames 11 and 12: how small the fountain is from the game's camera).
- `photos/portofino-piazza-aerial.jpg`: a real harbour piazza from above (pale, warm, plain paving).
- `TOWN-NOTES.md` (flat ground is rare; a piazza is a milestone) and `style-target-v3/README.md`.
- There is **no photo of a well or a simple village fountain** in the reference repo, and
  `NewRef` is an empty file. Levels 1 to 4 are from general knowledge of Italian village wells
  (stone drum with an iron overthrow and pulley; pillar fountain; octagonal panelled basin), not
  from a photo. Nothing labelled "Riomaggiore square" or "Luca" beyond the Sheila frames was found.

## Choices made without asking
- One mesh per file, no variants; the five levels are five files (as asked), not child nodes.
- Level 2 has a small stone trough and level 1 a second bucket and stepping stones, to give the
  apron something lived-in.
- Level 5's basin was brought down to 3.5 m across to stay inside the brief's size range.
- Water is opaque (no transparency sorting problems in the browser).

## Fix rounds
1. First renders came out black: the render script renamed the vertex colour, which the importer
   had already wired in. Fixed in the render script only.
2. Level 1's ring used the dry-stone-wall texture, so every stone showed several smaller stones:
   changed to the rock texture with an ochre tint. Stone warmed towards the palette; earth and
   flags lightened; marble chequer contrast lowered; dark gap round the level 4 and 5 column feet
   closed; falling water changed from wires to flat ribbons; level 5 made a little smaller.
3. Ribbons made less pointed.

## Honest read
- Strongest: level 2 (the iron overthrow and jointed drum) and level 5 (reads as the Sheila
  fountain). The five are clearly different from one another, also from above.
- Looks made by code: the falling water is stiff ribbons, identical on every lobe; level 1's
  stones are all much the same size; the level 3 pillar is plain; the level 4 panels are simple
  raised slabs with a diamond, not real carving; mouldings are clean, with no chips or stains.
- Level 4's cobbles look dark next to the pale kerb in the Blender render: they use the game's
  cobble texture untinted (a material factor cannot brighten). In the game the `cobble_warm`
  shader tint will lift them once swapped in.
- The dressed stone is a rock texture, so it has no tool marks; joints are real geometry.
- The apron edges of levels 1 to 3 are cut shapes; they rely on the game's piazza paving (or
  ground) meeting them. Level 1 on grass will show a hard earth edge.
- Not seen in the game, only in Blender renders of the exported files and a headless Godot import.
