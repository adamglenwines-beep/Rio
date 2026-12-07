# Borgo: Godot test scene (V1)

A small, flat, hand-laid Ligurian scene to judge the look in a real engine before moving the
game: a round piazza with a fountain, one lane, and six houses. No generator, terrain, sea,
trees or gameplay. Built with Godot 4.7.2.

## See it
- **Browser:** https://adamglenwines-beep.github.io/Rio/godot-web/ (uses Godot's simpler
  "Compatibility" renderer, so it is flatter than the PC version).
- **On a PC (the view that counts):** download Godot 4.7 (free, no install) from
  https://godotengine.org/download, choose Import, pick `godot/project.godot`, then press F5.
  This uses the full Forward+ renderer with ambient occlusion and soft shadows.
- Drag to look around, right-drag or WASD to move, wheel to zoom, keys or buttons 1–6 for views.

## How it is made
- Everything is built in code when the scene starts. `scripts/main.gd` lists the six houses
  (size, floors, colour, which bays have doors, shops and balconies) and places the props.
- `scripts/house.gd` builds a house: walls with real recessed openings, stone surrounds, louvred
  shutters, balconies on corbels, plinth, string course, quoins, cornice, tiled hip roof.
- `scripts/props.gd`: pots, fountain, benches, lanterns, washing lines, awning, bougainvillea.
- `shaders/plaster.gdshader`: one limewash tint per house with tone varying inside each wall
  (mottling, faded patches, damp at the foot, brick showing where plaster has gone).
- `shaders/roof.gdshader`: stylised terracotta barrel tiles.
- Textures are from the CC0 library in `assets/textures` (ambientCG / Poly Haven), resized.

## Checking the look from the command line
`godot --path godot -- --shots=/some/folder` saves one PNG per preset view and quits.
`godot --headless --path godot --export-release Web` rebuilds `godot-web/`.
