# Textured props (branch `kit-textured`, 10 Dec 2026)

Two pieces remade with image textures, as a test of whether food and cloth can reach the
standard of the gozzo. New files only; nothing in the game uses them yet.

| Piece | Replaces | Triangles (all three fills) | File |
| --- | --- | --- | --- |
| `display_focaccia_tex` | `market/display_focaccia` | 10,918 | 1.6 MB |
| `linen_bolts_tex` | `goods/linen_bolts` | 11,926 | 1.1 MB |

Both keep the footprint, pivot and `Fill0`-`Fill2` nodes of the piece they replace, so they can
be swapped in. List: `godot/data/kit_textured.json`. Pictures: `godot/screenshots/kit-textured/`.

## How they are made

`python3 tools/kit/props/textured.py [--only NAME]` builds both (a few seconds).
`python3 tools/kit/props/textured_render.py focaccia|linen OUT_DIR [--quick]` renders previews
from the exported `.glb` files, next to the old flat-colour piece.

- The textures are painted by the script with numpy, not baked from Blender materials and not
  photographs. Each starts from a height field (dimples, bubbles, threads); colour, the normal
  map and roughness are all derived from it, so they agree with each other.
- Focaccia: one 1024 px atlas (two slab tops, plain and rosemary, plus the cut crumb face), with
  colour, normal and roughness maps. The mesh follows a blurred copy of the same height field,
  so the dimples are real dents as well as shading.
- Linen: a 512 px weave that tiles, a striped version, and a small image for roll ends and the
  edges of folded cloth. One weave serves every cloth colour: the colour (natural, raw,
  bleached, indigo) is multiplied into COLOR_0 together with the baked shading.
  `LINEN_TINTS` at the top of the linen section holds the colours.

## What the game needs before it can show them

`godot/scripts/prop_kit.gd` repaints every slot with a flat colour and forces roughness to 0.8
or more. For the slots `Focaccia`, `Linen`, `LinenStripe` and `LinenEnd` it must keep the
material as imported (textures, normal map, roughness) and only switch on
`vertex_color_use_as_albedo`. It must also read `kit_textured.json`. That change was left out
on purpose: another build was running, and this branch only adds files.

## Checked

- Blender renders from the exported files (pictures folder).
- Loaded in Godot 4.7.2 with the browser-type renderer (`godot-check-*.png`): textures, normal
  maps and cloth colours all arrive. That test scene has crude lighting of its own, so it says
  nothing about colour in the game.
- Not seen in the game, and not seen on Adam's PC.

## Honest read

- Focaccia: the big win. Reads as focaccia close up and from the town view. The crust is a
  little busy and painted-looking, and the oil sheen is weaker than a photo.
- Linen: better than expected. The rolls, spiral ends, ties and folded stack work; the stripes
  do a lot. The cloth hanging over the pile is the weak part: it has folds but still hangs
  stiffly, like card.
- Cost: roughly ten times the file size and several times the triangles of the flat pieces.
