# Buildings pack 2 (branch `run/G3-assets`, 11 Dec 2026)

Four more Blender-built models, made exactly the way the first pack was (`BUILDINGS.md`, which
this builds on: read that first for the conventions, the textures and the vertex-colour quirk).
**New files only; nothing in the game uses them yet, and no game script or data file was changed.**

| File | Size w x d x h (m) | Bottom .. top (m) | Triangles | File | Limit asked |
| --- | --- | --- | --- | --- | --- |
| `osteria.glb` | 6.67 x 7.78 x 8.71 | -1.2 .. 7.51 | 12,745 | 955 KB (978,024 bytes) | 14,000 / 1 MB |
| `cellar_door.glb` | 4.5 x 0.88 x 1.94 | -0.2 .. 1.74 | 3,026 | 232 KB | 3,500 |
| `display_shellfish.glb` | 0.99 x 0.72 x 0.13 | 0 .. 0.13 | 2,056 | 199 KB | 2,500 |
| `trade_post.glb` | 8.91 x 6.35 x 7.9 | -1.2 .. 6.7 | 11,614 | 886 KB (907,732 bytes) | 12,000 / 1 MB |

Sizes are the whole file including what stands outside the walls (pergola, lean-to, flagpole).
The walls themselves are 6 x 5 m (osteria) and 6 x 4.5 m (trade post). **Whole pack: 2.3 MB, and
no new texture files.**

Files: models and their `.glb.import` in `godot/kit/props/buildings/`, the list
`godot/data/kit_buildings2.json` (group `buildings2`, same format as `kit_buildings.json`),
pictures in `godot/screenshots/buildings/` (the grey box is 1.8 m tall).

```
python3 tools/kit/props/buildings2.py                       # build all four and the list (about 10 s)
python3 tools/kit/props/buildings2.py --only osteria
python3 tools/kit/props/buildings2_render.py OUT_DIR [--quick] [--only osteria] [--views hero,back,low,close] [--tight]
python3 tools/kit/props/buildings2_render.py OUT_DIR --lineup
godot --headless --path godot --import                     # after a rebuild
godot --headless --path godot --script ../tools/kit/props/buildings2_check.gd   # compares the files with the list
```
`buildings2.py` imports its helpers from `buildings.py` (walls, tiles, UVs, the bake, the export).
The last check run said "all match" for all four.

## What each piece is and how to place it
Metres, +Y up, fronts face +Z in Godot. Material names are exact (no `.001`).

**`osteria`** (fronts a piazza)
- Two storeys (ground floor 3 m, upper 2.8 m), ochre plaster over rubble with a ragged bare-stone
  foot, a painted band between the floors, a wide round-arched door with green plank leaves standing
  open against the wall (a cask on a stand shows inside), green louvred shutters, an iron sign
  bracket with a plain board (no lettering), a low terracotta roof with rafter ends, a chimney.
  In front: a cask by the door, a pergola of chestnut poles with a vine, one table, two benches.
- Pivot: centre of the 6 x 5 m footprint at ground level. Stone base from y = -1.2 to 0 under the
  footprint only.
- **Keep 2.4 m in front of the wall clear and level** (z = 2.5 to 4.9): that is the terrace. The
  pergola posts go 0.6 m into the ground; the table, benches and cask do not.
- Door at x = -0.95; pergola posts x = 0.9 to 2.7 (leaves out to 3.2); the sign sticks out 0.87 m
  at 3.6 m up. Roof overhang 0.3 m at the sides, 0.45 m front and back.
- There is a plain door and windows in the back wall, so the back can face a lane.

**`cellar_door`** (prop, stands against a house's front wall)
- Pivot: ground level, centre of the door, **on the wall face**. The back is flat at z = 0 and
  everything stands out to +Z. Put the pivot on the wall's surface and turn it to face out.
- Stone surround 1.95 m wide, 1.72 m high, 0.25 m deep; threshold slab to 0.36 m; the ajar leaf
  to 0.42 m; casks on their rack at x = 1.16 to 2.62, reaching 0.83 m out; two demijohns and
  three bottles at x = -1.9 to -1.0. **Needs about 4.6 m of plain wall** (or let the casks pass
  the corner). The slab goes 0.2 m into the ground.
- It does not cut a hole in the wall: the dark behind the doors is a black panel.

**`display_shellfish`** (prop, stands on a market table)
- Pivot: centre of its underside. Footprint 0.99 x 0.72 m, 0.13 m high. Long side along X. Looks
  the same from both long sides. Left tray mussels, right tray scallops, seaweed, two lemons.

**`trade_post`** (shore end of a dock)
- One storey of rubble stone with dressed corners, timber tie beams and boarded gables. On the
  gable facing +Z: a wide plank double door (one leaf a little open), a loft door, and the ridge
  beam run out 1.3 m as a hoist with a block, a rope and hook; the rope's other end is tied off
  right of the door. Terracotta roof. Lean-to on +X with a counting table (ledger, balance, coin
  box, stool) and a side door. Crates, barrels and sacks left of the door. Flagpole 6.6 m with a
  plain red pennant.
- Pivot: centre of the 6 x 4.5 m shed footprint at ground level. Turn it so +Z looks along the dock.
- Lean-to: x = 3.0 to 5.1, z = -1.9 to 1.6. Goods and hoist: up to 1.55 m in front of the wall.
  Flagpole at x = -3.55, z = 2.7; the pennant flies towards +X.
- Stone base y = -1.2 to 0 under the shed; lean-to posts go 1.0 m down, the flagpole's stone
  0.5 m. The goods and the counting table need level ground.

**Vertex colour (same as pack 1):** set `vertex_color_use_as_albedo = true` on every material of a
loaded piece. Godot leaves it off for the first surface's material; here that is always
`BldPlinth` (buried) or `BldDark` (black), so nothing is lost if it is not done for those.
`BldVine`, `BldScallop`, `BldSeaweed` and `BldCloth` are double-sided.

## Materials
No new texture files. Reused from pack 1 (see the table in `BUILDINGS.md`): `BldRubble`,
`BldPlinth`, `BldPlasterCream`, `BldPlasterWhite`, `BldStone`, `BldStoneDark`, `BldCoppo`,
`BldTimber`, `BldTimberDark`, `BldDoorGreen`, `BldIron`, `BldRope`, `BldSack`, `BldCloth`,
`BldBronze`, `BldGlass`, `BldDark`. Added here:

| Material | What | Texture |
| --- | --- | --- |
| `BldPlasterAmber` | the osteria's warm ochre plaster | `textures/Plaster003` (reused) with a deeper colour factor |
| `BldWicker` | demijohn jackets | the dockhouse rope texture (reused) with a straw colour |
| `BldVine`, `BldGrape` | vine leaves, grape bunches | flat colours |
| `BldBottle` | green bottle glass | flat colour |
| `BldMussel`, `BldScallop`, `BldSeaweed`, `BldLemon` | the shellfish display | flat colours |

`BldPlasterAmber` was added because pack 1's `BldPlasterOchre` came out pale cream on a whole
house front; pack 1's material was left as it is.

## Reference photos compared against (private repo `Rio-reference`, nothing copied)
- `facades/ochre-facade-green-shutters-doors.jpg`: ochre plaster, green shutters, plaster broken
  away near the ground: the osteria's colours and its bare-stone foot.
- `facades/riomaggiore-shutters-worn-plaster.jpg`: green louvred shutters, some shut, some open,
  one leaf swung: why the shutters are louvred here (pack 1's are plank) and set differently.
- `plaster-walls/yellow-plaster-brick-stone-base.jpg`: yellow plaster ending in a ragged line over
  a stone base: the foot of the osteria walls.
- `photos/portofino-harbour-boats.jpg`, `photos/vernazza-harbour-boats.jpg`,
  `photos/riomaggiore-harbour-boats.jpg`: harbour fronts (awnings and tables at the water's edge,
  plain stone harbour buildings): scale and plainness of the trade post, the terrace idea.
- `TOWN-NOTES.md`: "ground floor was the cellar" (the cellar-door prop), fish near the harbour.
- **There is no photo of an osteria front, a pergola, a cellar door, a customs shed or a fish
  stall in the reference folders.** Those are from general knowledge of Ligurian villages.

## Choices made without asking
- Osteria in ochre (not rose); vine pergola rather than a cloth awning; ridge parallel to the front.
- The osteria door leaves stand open flat against the wall (not swung into the piazza), and a
  simple room is modelled behind the arch so the opening is not a black hole.
- A chimney, a back door and back windows were added (the back was a blank wall without them).
- The sign is a plain cream board with a red lozenge, hung side-on from an iron bracket.
- Trade post: gable faces the dock with the door under the hoist; the hoist is the ridge beam run
  out; gables boarded in timber ("stone-and-timber"); pennant red (pack 1's `BldCloth`); lean-to
  on +X. Walls are 3.2 m high so a person can walk under the lean-to (2.0 m clear).
- The cellar door's goods are split: casks to +X as asked, demijohns and bottles to -X.
- Two lemons on the shellfish display for a spot of colour; scallops laid on seaweed.
- Roof tiles here have three faces across instead of pack 1's four (same size and layout): it was
  the cheapest way under the triangle limits. Side by side with the store house it does not show.
- The extra goods, pergola and flagpole stand outside the stone base (see placing notes).
- `godot/README.md`, `PROGRESS.md` and `claude/engine-facts.md` were not touched (new files only).

## Fix rounds
1. First build was over the limits (osteria 15,433 triangles and 1,143 KB; trade post 14,123).
   Plaster came out pale cream; the bare patches in it looked like stickers; vine leaves were big
   flat pentagons; the shellfish trays were mostly black floor with a few shells.
   Fixed: lighter roof tiles, simpler hinges and bottles, fewer rope lashings; new ochre; bare
   patches removed and the stone foot made to rise at the corners instead; leaves smaller, folded
   and in bunches; a dark mound under the mussels, a seaweed bed under bigger scallops.
2. Trade post still over (12,268): doors rebuilt with plain strap hinges (one leaf now ajar),
   bevels dropped on posts, braces and frames. Mussels were too blue: darkened.
3. Back walls were blank: a second window and a barred window on the osteria's back, a shuttered
   window on the trade post's back. Plaster coats now overlap at the corners (a dark gap showed).
   Pergola pulled in to stay within 2.4 m of the wall and inside the house's width.

## Honest read
- Strongest: the trade post front (boarded gable, hoist, lintel, goods) and the osteria's front at
  a city-builder distance (open door with the cask inside, shutters, pergola). The cellar door reads
  clearly as a cellar.
- Still looks made by code:
  - **The osteria's plaster is one flat clean colour** on four walls: no stains, no patching, no
    fading under the eaves except the baked shading. The side walls are the plainest.
  - **Vine leaves are small folded diamonds.** Fine from above; near eye level they read as
    confetti, and there is no real canopy thickness. The grape bunches are lumps.
  - A thin dark line still shows on the osteria's corners where the two plaster coats meet.
  - The painted band is a plain box strip; the sign board is a plain rectangle.
  - Rubble walls are a picture on a flat face (as in pack 1); the trade post's back and left walls
    are large plain areas of it.
  - Gable boards are all the same width and end in a clean line; no gaps, no weathering.
  - The pennant is a stiff wavy triangle; ropes are even tubes; the coil by the door is a flat ring.
  - Cellar door: arch stones are chunky blocks with flat faces; the wedges under the casks are
    large plain triangles.
  - Mussels are angular (six triangles each) and lie on a smooth dark mound that shows between
    them; scallops are all one size family and very tidy. Seaweed is flat ribbons.
  - Inside the osteria door the room is a plain box (only seen at a low angle).
- Not seen in the game: only Blender renders of the exported files and a headless Godot import
  and check. Colours against the game's sky, palette and the other houses are untested, and so is
  the osteria's ochre beside the game's own house colours.

## What I would tune next
1. See the osteria beside the game's houses and match plaster colour and storey heights.
2. Some variation on the osteria plaster (vertex-colour stains under sills and eaves).
3. A fuller vine: larger leaf cards with a leaf-shaped cut-out texture would look far better than
   more diamonds, at the cost of one small texture.
