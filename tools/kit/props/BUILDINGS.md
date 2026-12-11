# Buildings pack (branch `run/F4-assets`, 11 Dec 2026)

Blender-built models for things the game draws with code today (plain boxes): the store house, a
chapel, the two parish churches, the pieces of a house going up, and the town founding site.
**New files only; nothing in the game uses them yet, and no game script was changed.**

| File | Size w x d x h (m) | Bottom .. top (m) | Triangles | File | Child nodes |
| --- | --- | --- | --- | --- | --- |
| `store_house.glb` | 5.87 x 5.82 x 4.76 | -1.2 .. 3.56 | 9,792 | 742 KB | |
| `chapel.glb` | 6.23 x 9.94 x 8.62 | -1.2 .. 7.42 | 6,773 | 507 KB | |
| `church_rustic.glb` | 12.36 x 19.75 x 12.65 | -1.2 .. 11.45 | 14,477 | 1,024 KB | |
| `church.glb` | 14.17 x 23.05 x 20.17 | -1.2 .. 18.97 | 19,341 | 1,391 KB | |
| `site_footing.glb` | 2.4 x 0.61 x 1.7 | -1.2 .. 0.5 | 408 | 35 KB | |
| `site_wall.glb` | 2.4 x 0.48 x 1.0 | 0 .. 1.0 | 804 | 68 KB | |
| `site_wall_top.glb` | 2.4 x 0.47 x 0.38 | 0 .. 0.38 | 496 | 42 KB | |
| `site_scaffold.glb` | 2.68 x 1.19 x 2.0 | 0 .. 2.0 | 1,732 | 133 KB | `Bay`, `End` |
| `site_ladder.glb` | 0.56 x 1.22 x 3.85 | 0 .. 3.84 | 288 | 22 KB | |
| `site_rafters.glb` | 2.4 x 6.62 x 2.0 | -0.12 .. 1.88 | 620 | 52 KB | |
| `site_props.glb` | (six props) | 0 .. 1.26 | 3,094 | 241 KB | `MortarTub`, `StoneStack`, `TimberStack`, `SandHeap`, `Wheelbarrow`, `TilePile` |
| `townsite_stake.glb` | 3.79 x 0.13 x 0.92 | 0 .. 0.9 | 401 | 30 KB | `Stake`, `Rope` |
| `townsite_shaft.glb` | 6.48 x 3.96 x 3.28 | 0 .. 3.25 | 4,854 | 319 KB | |
| `townsite_stone.glb` | 2.73 x 2.1 x 0.83 | 0 .. 0.78 | 2,860 | 238 KB | `Heap1`, `Heap2`, `Heap3` |
| `townsite_coin.glb` | 0.71 x 0.43 x 0.41 | 0 .. 0.41 | 704 | 55 KB | |

**Whole pack: 5.12 MB** (models 5.02 MB, the four new texture files 0.10 MB). The aim was under 6 MB.

Files: `godot/kit/props/buildings/` (models), `godot/kit/props/buildings/tex/` (new textures), the
list `godot/data/kit_buildings.json`, pictures `godot/screenshots/buildings/` (one per model,
`-back` views of the four buildings, `lineup.jpg` and `lineup_site.jpg`; the grey box is 1.8 m tall).

```
python3 tools/kit/props/buildings.py                      # build everything and the list (about 20 s)
python3 tools/kit/props/buildings.py --only chapel,church
python3 tools/kit/props/buildings_render.py OUT_DIR [--quick] [--only chapel] [--views hero,back,top,low,side]
python3 tools/kit/props/buildings_render.py OUT_DIR --lineup
godot --headless --path godot --import                   # after a rebuild
godot --headless --path godot --script ../tools/kit/props/buildings_check.gd    # compares the files with the list
```

## What each piece is
- **Store house (magazzino):** rubble-stone walls with ochre plaster still on part of them (a thin
  layer with ragged edges), dressed corner stones, a wide green plank double door under a shallow
  stone arch with strap hinges and a ring handle, a small barred window with one open shutter, a
  vent slit and a shuttered window on the sides, a low roof of half-round terracotta tiles (every
  tile modelled) with rafter ends under the eave, a stone threshold, a barrel, sacks and crates.
- **Chapel:** pale plastered gable front with corner pilasters, round-arched plank door in a stone
  surround, round window, bell-cote with one bronze bell and an iron cross, slate roof (every slate
  modelled) with a terracotta ridge, one small arched window each side, two steps.
- **Rustic church:** plain rubble front with dressed corners, arched plank door, wheel window; nave
  8 x 14 m with buttresses and what is left of the plaster; many-sided apse; low square bell tower
  (wall top 8.6 m, roof 10.5 m, cross 11.4 m) on the right.
- **Church:** front banded in white marble and dark stone, plastered gable with a row of hanging
  blocks, rose window with tracery, arched portal with striped stones, two marble columns, panelled
  doors, three steps; rose-plastered nave 9.6 x 16 m with marble strips and tall windows; apse; bell
  tower with a banded belfry, paired openings, pinnacles and a slate cap (walls 15.6 m, cap 17.8 m,
  cross 19 m).
- **Site and town-site pieces:** see "Placing them" below.

## Placing them (for the session that wires them in)
Metres, +Y up, fronts face +Z in Godot. Material names are exact (no `.001`).

**The four buildings**
- Pivot: centre of the footprint at ground level. For the two churches it is the centre of the
  **nave** (8 x 14 m and 9.6 x 16 m); the tower stands outside the nave on +X (rustic: x 4 to 7.4,
  2.5 to 5.9 m back from the front; church: x 4.8 to 8.8, 5 to 9 m back). The apse sticks out 2.6 m
  / 3.2 m behind the nave; steps and the paved apron stick out in front (see each `aabb_godot`).
- Each stands on a plain stone base from y = -1.2 to 0 under the nave / walls and under the tower.
  **Not** under the apse, the steps or the apron: on a slope those need level ground or will float
  on the downhill side (the steps and apron sides do go down 0.3 m).
- `Paving_Flags` is the flat stone apron in front of the door (store house: the threshold slab,
  top at 0.07 m; the others: top at 0.04 m). Flat faces, world-scale UVs
  (`u = x / 3.2 + 0.5`, `v = -z / 3.2 + 0.5` in Godot axes), so the parallax paving shader can be
  swapped in; the height map is `kit/props/wells/tex/Paving_Flags_h.jpg` (the wells pack's files).

**Building-site kit.** Every run piece is **2.4 m long from its pivot along +X**. Repeat along a
wall and scale the last one in X to fit.
- `site_footing`, `site_wall`, `site_wall_top`: pivot at the start of the run **on the wall's centre
  line**; outer face to +Z (both faces are finished, so either way round works). Footing: y -1.2 to
  0.5, 0.55 m thick. Wall: exactly 1.0 m high, 0.4 m thick: stand the first on the footing at y = 0.5
  and **stack copies 1.0 m apart** as the wall rises (stretching in Y also works but stretches the
  stones). `site_wall_top` (0.38 m) sits on the highest one.
- `site_scaffold`: pivot at the start of the bay at ground level **on the line of the wall face**;
  the bay stands out to +Z (z 0 to 0.8, plus pole ends to 0.91) and its two cross pieces reach
  0.28 m back into the wall. `Bay` and `End` are **used together**, not alternatives: one `Bay` per
  2.4 m, then one `End` (the closing pair of poles) at the far end. The deck's top is at y = 2.0;
  stack a second set at y = 2.0 for a higher wall. Note `prop_kit.gd`'s `add()` keeps one variant
  and removes the others; for this file and `townsite_stake` ask for each node in turn.
- `site_ladder`: pivot on the ground under the ladder's top; z = 0 is the wall face it leans on, the
  foot is 1.2 m out on +Z, the top at y = 3.83.
- `site_rafters`: pivot at the start of the run, **middle of the span, at eave level** (y = 0 is the
  top of the walls). Span 6 m along Z, ridge 1.73 m up, four rafter pairs 0.6 m apart. For another
  span scale Z by span / 6 (and Y by the same to keep the 30 degree pitch). The laths are on the
  +Z slope only.
- `site_props`: six props, each child node centred on the file's origin: show one and move it.

**Town founding site**
- `townsite_stake`: `Stake` (0.9 m, red rag) and `Rope` (3.7 m, sagging, tied at 0.74 m, leaving
  along +X). 16 stakes on a ring of radius 9.5 m; turn each so +X points at the next stake.
- `townsite_shaft`: pivot at the centre of the hole. The "hole" is a dark disc 5 cm **above** the
  ground inside the stone ring, because the game's ground would cover a real hole. Spoil heap on
  -X, planks on +X, tripod feet 1.8 m out.
- `townsite_stone`: `Heap1`, `Heap2`, `Heap3` (7, 18, 40 stones) share one centre: show one.
- `townsite_coin`: the chest; lock faces +Z.

## Vertex colour: one thing the game must do (measured here, Godot 4.7.2)
Contact shading and the small shade differences between planks, slates, tiles and stones are baked
into the vertex colour (`COLOR_0`). **Godot's importer switches "vertex colour as albedo" on for
every material except the one on the FIRST surface of each mesh** (`buildings_check.gd` lists
them; this is also why the wells pack found it off for `Paving_` only: the apron was built first).
A material is shared by the whole file, so it is enough that it is not first somewhere.
- The pack is arranged so the first surface is one that does not matter (the buried base, the dark
  hole, a keyhole, a rope) or the material also appears later in the file. What is left without it:
  `site_ladder` and `site_rafters` (one material each: they only lose the slight shade difference
  between timbers), the flat body of `site_wall` / `site_wall_top`, the rope of `townsite_stake`.
- Simplest for the wiring session: set `vertex_color_use_as_albedo = true` on every material of a
  loaded piece (or multiply `COLOR.rgb` into the albedo when swapping in a shader).
- This fact is not yet in `claude/engine-facts.md` (left alone so as not to collide with other
  sessions): worth adding there.

## Textures (the "gozzo treatment", kept small)
Textures are **not inside the `.glb` files**; each points at shared `.jpg` files, as the wells pack
does (`buildings.py` exports the mesh from Blender, then writes the materials and packs the `.glb`).
Almost everything is reused, so the pack costs 0.1 MB of textures.

| Material | Texture set | Files | New? |
| --- | --- | --- | --- |
| `BldSlate` (roof slates) | Rock060, lightened and greyed | `buildings/tex/BldSlate_{c,n}.jpg` 512 / 256 px | **new** |
| `BldCoppo` (terracotta tiles, ridges) | GlazedTerracotta001, calmed | `buildings/tex/BldCoppo_{c,n}.jpg` 512 / 256 px | **new** |
| `BldRubble`, `BldPlinth` | stone_wall | `dockhouse/dockhouse_DockRubble_{c,n}.jpg` | reused |
| `BldPlasterOchre`, `…Cream`, `…Rose`, `…White`, `BldMortar` | Plaster003 | `textures/Plaster003_{c,n,r}.jpg` | reused |
| `BldStone`, `BldStoneDark`, `BldFieldstone`, `BldFieldstoneGrey` | rock_face_03 | `harbour_tex/QuayStone_{color,normal,roughness}.jpg` | reused |
| `BldMarble` | Marble007 | `wells/tex/WellMarble_{c,n,r}.jpg` | reused |
| `BldTimber`, `BldTimberDark` | Planks012 | `dockhouse/dockhouse_DockTimber_{c,n}.jpg` | reused |
| `BldDoorGreen` | PaintedWood009B | `dockhouse/dockhouse_DockDoor_{c,n}.jpg` | reused |
| `BldIron`, `BldRope`, `BldSack`, `BldCloth` | Metal041B, Rope001, Fabric044 | `dockhouse/dockhouse_Dock{Iron,Rope,Sack}_{c,n}.jpg` | reused |
| `BldEarth`, `BldSand` | Ground067 | `wells/tex/Paving_Earth_{c,n,r}.jpg` | reused |
| `Paving_Flags` | Bricks111B | `wells/tex/Paving_Flags_{c,n,r}.jpg` (+ `_h` for parallax) | reused |
| `BldBronze`, `BldGlass`, `BldDark` | flat colours | none | |

Materials that share a texture differ only in a colour factor (all at or below 1; listed in the
manifest as `material_factors`). **Because of the reuse, do not delete, rename or re-make** those
dockhouse, harbour, wells and `textures/Plaster003` files without rebuilding this pack.
The four new `.import` files have `compress/mode=1`, `compress/lossy_quality=0.85`,
`mipmaps/generate=true`. No hand-made far or low-detail copies (Godot makes its own).

## How it is built (for whoever changes it)
- Walls are flat faces with real holes (`wall_poly`), cut on a grid so the baked shading has
  points to live on, then the slivers merged again. Bands on the church front are the same face
  split at each course. Plaster on the stone buildings is a 2 cm layer with a ragged outline.
- Roofs: every slate and every terracotta tile is its own piece with its own shade (`slate_slope`,
  `coppo_slope`, `fan_roof` for tower caps and apses).
- The contact shading is `bake()` in `buildings.py`: like `common.bake_ao`, but a ray that hits the
  back of a face carries on. Without that, wall corners buried in corner stones bake black.
- Vertex colour is stored at 8 bits a channel (saves about 10% of each file).

## Reference photos compared against (private repo `Rio-reference`, nothing copied)
- `photos/vernazza-harbour-church.jpg`: Santa Margherita: plain stone and plaster, round-arched
  openings in a row, a separate tower with an open belfry and a small cap. Source of the plain
  character of all three, and of the towers.
- `roofs/weathered-slate-roofs-terracotta-ridges.jpg`: pale grey slates in rows with terracotta
  ridge and hip tiles: the chapel and church roofs and the slate colour.
- `roofs/slate-close-up-thick-irregular-slates.jpg`: lapped slates of uneven width with chipped
  lower edges: how `slate_slope` lays them.
- `plaster-walls/limewash-corner-over-rubble-stone.jpg`: plaster ending in a ragged edge over
  rubble: the store house and the rustic church's sides.
- `dry-stone-walls/wall-being-built-layers.jpg`: a wall going up course by course, angular flat
  stones: the site wall, its ragged top and the stone heaps.
- `TOWN-NOTES.md` (roofs: grey slate with terracotta ridges, some all-terracotta; San Giovanni
  Battista's rose window).
- The banded front is from general knowledge of Ligurian Gothic (San Pietro at Portovenere, San
  Lorenzo in Genoa); **there is no photo of a banded church, a chapel with a bell-cote, a
  magazzino or a building site in the reference folders.**
- `godot/scripts/church.gd` and `_churches` in `main.gd` for the two churches' layout; `_start_site`
  and `_draw_town_site` in `plot_field.gd` for what the site pieces replace.

## Choices made without asking
- Sizes follow the brief, not the old piazza scene, where they differ (the old parish church was
  10 m wide with 9.2 m walls and a domed tower; this one is 9.6 m, 8 m walls and a pyramid cap).
- The old parish front was classical (pilasters, pediment); the brief asked for banded Ligurian
  Gothic, so that is what was built. Forecourt things (pebble mosaic, cypresses, benches, low
  walls) were left out: they are separate props.
- Store house roof: terracotta. Chapel and churches: slate with terracotta ridges (per TOWN-NOTES).
- Chapel front peach-cream, church nave and tower rose, both within the Sheila palette's range.
- Towers on the right (+X), as in the old scene.
- A wheelbarrow, not a carrying basket (there is no wicker texture in the shared set).
- The scaffold has an extra `End` node; without it the last bay of a run would have no poles.
- `site_wall` is finished on both faces, so the game need not know which side is outside.

## Fix rounds
1. First renders: black strips beside the corner stones (each wall's end face lay in the plane of
   the next wall) and dark triangles at corners (shading baked from points buried in other
   stones). Fixed by leaving those end faces out and by the new `bake()`. Chapel bell-cote
   overlapped the gable in one plane: reshaped to sit on the rake.
2. Churches came out at 24,000 and 31,500 triangles and 4.1 MB: wall faces merged per grid cell,
   small bevels dropped on the big buildings, arch stones simplified, ridge tiles lightened,
   tower and front no longer double-skinned where it cannot be seen. Now 14,500 and 19,300.
   Loose stones looked like pillows (smooth bevels): replaced by blocks with knocked-about corners.
   Limewash patches on the rustic front looked like stickers: removed.
3. Variant nodes moved to the top of their files (as the other kits have them); material order
   arranged for the vertex-colour quirk above; church side strips changed from grey plaster to
   marble.

## Honest read
- Strongest: the store house (roof, door, plaster edge) and the tiled / slated roofs generally;
  the scaffold, rafters and well shaft read as hand-built.
- Still looks made by code:
  - **Plastered walls are very flat and clean**: the chapel and the church nave have no stains,
    cracks or patched areas; only the baked shading under eaves and round openings breaks them up.
  - **Rubble walls are a picture on a flat face.** Corner stones, arches and sills are modelled,
    the wall between them is not; close up at a low angle it is flat. The texture repeats every
    2.4 m, which shows on the rustic church's long sides and tower.
  - Corner stones on the towers are plain boxes (no chamfer) and too regular.
  - Windows are a dark pane behind bars: no leading, no depth beyond the reveal.
  - The church's side strips, base band and eave are plain boxes; the "hanging arches" under the
    gable are just blocks, not little arches. The rose tracery is straight spokes.
  - Steps and the paved apron are sharp-edged rectangles; the apron ends in a hard edge on grass.
  - Stone heaps: stones are similar in size and a few sit a little above their neighbours.
  - The rag on the stake is stiff; the sand and spoil heaps are smooth mounds.
  - `site_wall` copies are identical, so a long wall shows the same top stones every 2.4 m (turning
    alternate copies end for end would hide it); stretching it in Y stretches the stones.
- Not seen in the game: only Blender renders of the exported files and a headless Godot import
  and check. Colours against the game's sky and palette are untested.

## What I would tune next
1. A wash of stains and a few plaster patches on the chapel and church walls (a second UV set or
   vertex-colour tint), and some modelled stones standing proud of the rubble faces.
2. Real little arches under the church gable and a moulded portal.
3. See them in the game beside the code-built houses and correct scale and colour there.
