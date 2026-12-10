# Borgo textured props test — 10 Dec 2026 (side chat, while another build ran)

Adam asked why some assets are excellent (the gozzo) and some poor (the focaccia), then gave the go-ahead to give the "gozzo treatment" to the focaccia plus one piece of Claude's choosing (the linen bolts). He then asked whether they had too many triangles and gave the go-ahead to thin the meshes and add distance versions.

## Why quality varied (the finding)
- **Attention:** the gozzo had its own prompt section, reference photos, three views and up to three fix rounds. The focaccia was one of 13 market pieces built in about 4 minutes, checked only on a group sheet.
- **Shape versus surface:** the kit is flat colour per slot plus baked shading. That suits things recognised by outline (boat, amphora, wine press) and fails on things recognised by surface (food, cloth, heaps).
- Blender was never the limit. Flat colour was the kit's own rule, and no prop had textures.

## What was built
- Branch **`kit-textured`** (commit `c964f42`), **not merged**, new files only. Nothing in the game uses the pieces yet.
- `display_focaccia_tex` (replaces `market/display_focaccia`): a slab in a baking tin, a slab cut into squares, stacked slabs; plain and rosemary tops; cut faces show crumb.
- `linen_bolts_tex` (replaces `goods/linen_bolts`): rolled bolts tied with twine in natural, raw, bleached, striped and indigo; spiral roll ends; one bolt partly unrolled over the pile; folded lengths behind.
- Both keep the footprint, pivot and Fill0–2 nodes of the piece they replace.
- Files: `tools/kit/props/textured.py`, `textured_render.py`, notes in `tools/kit/props/TEXTURED.md`, list in `godot/data/kit_textured.json`, pictures in `godot/screenshots/kit-textured/` (before/after pairs, fill levels, game-distance views, detail levels side by side, Godot check).

## Triangles and file size (after thinning)

| Piece | Fill0 / 1 / 2 | File |
| --- | --- | --- |
| Old flat focaccia | 348 / 780 / 1,428 | small |
| `display_focaccia_tex` | 818 / 1,974 / 2,598 | 1.4 MB |
| `display_focaccia_tex_far` | 252 / 464 / 714 | 136 KB |
| Old flat linen | 380 / 752 / 1,372 | small |
| `linen_bolts_tex` | 886 / 2,206 / 3,542 | 0.8 MB |
| `linen_bolts_tex_far` | 158 / 420 / 620 | 148 KB |

- The first build was about twice as heavy (5,376 and 6,558 at Fill2). Thinning made no difference Claude could see in close renders.
- For comparison: no published Manor Lords figures were found. Commercial medieval market packs list single props at about 100–5,000 polygons and whole stalls at about 2,500–10,000.
- `DETAIL` at the top of `textured.py` holds the mesh settings for both levels.

## Distance versions: decided 10 Dec (Adam agreed)
- **Keep the thinned pieces, rely on Godot's automatic reduced meshes, and leave the `_far` files unused on the branch.**
- Why: Godot builds reduced meshes itself when it imports a `.glb`, and uses them without any setup. Measured on these pieces in 4.7.2, its lowest level is about 420 triangles for the focaccia and about 700 for the linen at Fill2, as low as the hand-made `_far` files. The `_far` files only add smaller textures, and loading both would add to the download.
- This applies to the whole kit, the gozzo included: every prop is imported the same way.
- Not confirmed: whether the automatic versions actually switch in the browser build. If they do not, the `_far` files are the fallback (swapped by distance with Godot's visibility range).
- Lesson: check what the engine already does before building a replacement for it.

## How the textures are made
- Painted by the script with numpy from a height field (dimples, bubbles, threads); colour, normal map and roughness all come from that one field. Not photos, not hand painting, not Blender's bake.
- Linen uses one tiling weave for every cloth colour; the colour is multiplied into COLOR_0 with the baked shading.

## Before the game can show them
- `godot/scripts/prop_kit.gd` repaints every slot with a flat colour and forces roughness to at least 0.8. For slots `Focaccia`, `Linen`, `LinenStripe`, `LinenEnd` it must keep the imported material and only switch on vertex colour. It must also read `kit_textured.json` (skipping the `_far` entries).
- Then swap the two pieces in on the piazza market and the prop row. Merge only when no other session is building.

## Honest state
- Checked by Blender renders of the exported files and by loading all four files in Godot 4.7.2 (the first build was also screenshotted in the browser-type renderer: textures, normal maps and cloth colours arrive). Not seen in the game or on Adam's PC; colour under the game's lighting is unjudged.
- Focaccia: clear win, reads as focaccia close up and at town-view distance. Crust slightly busy and painted-looking; oil sheen weak.
- Linen: better than predicted. The hanging cloth is the weak part: it has folds but hangs stiffly.
- Claude could not view the reference photos it searched for; both pieces were made from knowledge of the subject, not compared against photos.
- Time: about 20 minutes for the focaccia and 25 for the linen, three rounds each (the linen needed two extra bug fixes on the hanging cloth); about 10 more for thinning and the distance versions.
- Adam has not reviewed how the pieces look.

## If this becomes the method
- Candidates from the same weak category: `display_bread`, `bread_board`, fish on `stall_fish`, `display_fruit`/`display_vegetables`, clay heap, lime bin, sacks, canopy cloth.
- The texture helpers and mesh settings in `textured.py` are reusable, so later pieces should be quicker. Build the "near" level only unless the browser check above fails.
