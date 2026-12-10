# Dockhouse, levels 1 to 5 (branch `kit-dockhouse`, 10 Dec 2026)

The warehouse at the end of a dock or pier (Adam's harbour idea, `claude/harbour-dockhouse.md`).
Built with the "gozzo treatment": modelled piece by piece, image textures from the CC0 library in
`assets/textures/`, baked contact shading, and checked by renders over several fix rounds.
**New files only; nothing in the game uses it yet.**

| Node | What it is | Triangles |
| --- | --- | --- |
| `Level1` | Landing store: timber pier head 6 x 7 m, rubble store with a slate lean-to roof, a hand hoist (gallows beam, block and tackle). All hand-carried materials. | 5,118 |
| `Level2` | Timber pier head 8 x 8.5 m, stone store with an arched sea door, a landward door and a terracotta roof, one jib crane with a hand winch. | 10,878 |
| `Level3` | Stone quay head 10 x 10 m with steps to the water; two-storey warehouse (stone below, plaster above), loft door with a hoist beam, two jib cranes. | 14,078 |
| `Level4` | Stone quay head 13 x 12.5 m; three-arch warehouse with quoins; two jib cranes and a treadwheel crane lifting cut stone; stone blocks and tree trunks; lantern posts. | 24,426 |
| `Level5` | Merchant warehouse in the Amsterdam manner (Adam's idea): four storeys, gable to the sea, loading doors stacked up the front, hoist beam under a hood at the gable peak lifting a pallet into the upper floors, upper front leaning out about 13 cm; cranes and treadwheel kept. | 33,364 |

File: `godot/kit/props/dockhouse/dockhouse.glb` (one file, one child node per level; show one).
About 9.5 MB: 2.7 MB textures, the rest geometry. List: `godot/data/kit_dockhouse.json`.
Pictures: `godot/screenshots/kit-dockhouse/` (`all-levels-*.jpg` sheets, plus each level from
the sea, the shore, the side and above).

## Pivot and orientation (different from the small props)
- Origin = middle of the **landward edge**, at **sea level** (z = 0). The pier head runs out to sea
  along +Y in Blender, **-Z in Godot**. A dock, pier or the shore joins it at the landward edge.
- Deck / quay top **1.2 m** above sea level (`DECK_Z`). Piles and quay walls go down to **-2.6 m**
  (`BED_Z`), so it can stand in water up to that depth.
- Buildings face the sea (main doors and cranes on the sea side); levels 2 to 5 also have a
  landward door for porters.

## Slots and textures
All slots except `DockInterior` carry embedded textures (colour 1024 or 512 px, normal 512 or
256 px) and are listed under `textured_slots` in the manifest, so `prop_kit.gd` keeps them as
imported. `DockInterior` is a flat near-black (the dark inside behind open doors and windows).

| Slot | Texture (assets/textures) | Used for |
| --- | --- | --- |
| DockRubble | stone_wall | store walls (levels 1-3) |
| DockQuay | stone_wall_04 | quay walls, ground floor of levels 4-5 |
| DockPaving | Bricks111B | quay paving |
| DockCutStone | coral_fort_wall_02 | coping, arch stones, quoins, sills, bollards, crane plinths, stone blocks |
| DockPlaster | red_plaster_weathered (desaturated, warmed) | upper storeys |
| DockDeck | WoodFloor044 (greyed) | pier deck planks |
| DockTimber | Planks012 (lightened) | beams, piles, cranes, crates, pallets, barrels |
| DockDoor | PaintedWood009B | green doors and shutters |
| DockRoof / DockSlate | RoofingTiles007 / RoofingTiles003 | terracotta roofs / level 1 slate |
| DockRope, DockIron, DockBark, DockSack | Rope001, Metal041B, Bark001, Fabric044 | rope, ironwork, log bark, sacks |

Tints, saturation and tile size for each are in `TEX` at the top of `dockhouse.py`.

## How to rebuild
`python3 tools/kit/props/dockhouse.py` (about 10 s) writes the .glb and the manifest.
`python3 tools/kit/props/dockhouse_render.py OUT_DIR [--quick] [--only Level2] [--views sea34,top]`
renders from the exported file, standing in a sea plane with a strip of shore behind.

## Before the game can show it
- `prop_kit.gd` does not read `kit_dockhouse.json` yet (left out on purpose: another build was
  running, and this branch only adds files). Add it to the list of extra manifests, like
  `kit_textured.json`. The pivot is at sea level, not on the ground, so it must be placed with its
  landward edge on the shore line.
- No gameplay: nothing loads or unloads, the cranes do not move.

## Checked
- Blender renders of the exported file (four views per level, three fix rounds; see below).
- Loaded in Godot 4.7.2 (browser-type renderer, headless): all five levels, every slot with its
  texture and vertex colour, slot names exact, Godot's automatic distance versions present
  (1 to 5 per surface; large flat surfaces such as the deck have none, which is fine).
- Not seen in the game or on Adam's PC.

## Fix rounds
1. All four levels drew on top of each other in the preview (render script bug). Timber and deck
   too dark; piles read as stone columns (now timber); landward doors added to levels 2 and 3.
2. Shading variation between planks was used as an offset but is a multiplier, so varied pieces
   came out black (crane masts, crates, coping). The level 1 roof sat below the wall tops. Plaster
   switched to the weathered texture.
3. Plaster streaks read as wood from a distance (larger tile, less contrast); file trimmed from
   10 MB by halving small textures and dropping bevels on small planks; level 5 added; its hoist
   beam first pointed into the building; material names had a `.001` suffix in Godot, and the fix
   for that briefly dropped the textures from levels 2-5.

## Honest read
- Strongest: levels 3 to 5 from the city-builder camera; the arches, quoins, cranes and treadwheel
  read clearly. Level 1 is convincing as a humble hand-built landing.
- Weaker: the level 1 slate roof is a plain slab (no edge detail); the gable hoist hood on level 5
  is small; ropes are thin at game distance; the treadwheel crane's own mast is partly hidden
  behind the wheel from the sea side. The size (9.5 MB) adds to the browser download.
