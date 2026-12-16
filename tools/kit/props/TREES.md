# Trees (v1.230, 16 Dec 2026)

Stone pine, olive, cypress, fig and carob, made in Blender from Adam's reference picture (five side-by-side rounds).
In the game through `godot/scripts/island_trees.gd`; numbers in `godot/data/trees.json`; list in `godot/data/kit_trees.json`.

- Metres, pivot bottom centre. Three meshes in each `.gltf`: `Trunk`, `Leaves`, `LeavesFar` (why: `claude/engine-facts.md`).
- Bark: the CC0 photos Bark001 and Bark002, recoloured. Leaves: painted sprigs on flat cards, two faces per card with the
  same normals, so no card has a dark back. The baked shading is in the vertex colour.
- Build, from the repo root:
  `python3 tools/kit/props/trees_tex.py assets/textures godot/kit/props/trees` then
  `python3 tools/kit/props/trees.py godot/kit/props/trees`
- Weak: the fig's leaves look flat and star-like; cards seen edge-on are thin streaks; the olive's hollows are small.
