# Ground textures (branch `ground-textures`, 10 Dec 2026) — not merged, not published

Built in a chat while other builds were running, so it sits on its own branch, off
`godot-v1` at `cd927cc`. No version bump, no web export, nothing live. When it is merged, fold
these notes into `godot/README.md` and `PROGRESS.md`.

## What changed
- The open ground of the path-drawing field, the hillside and the valley now uses three CC0 sets
  from the library instead of noise-painted colour only:
  - `Ground063` (stony scrub) where the ground was painted green,
  - `Ground081` (dry stony earth) where it was painted dry,
  - `Ground053` (red-brown soil) on the worked terrace strips.
- Each texture keeps the colour and brightness the ground already had at that spot and adds its
  own stones and grit, plus some of its own hue. Rock faces, sand, the shoreline and the green
  bush patches on the terraces are unchanged.
- Against tiling: every set is drawn at two sizes (4 m close up, 23 m and turned from far off),
  blended by distance from the camera.
- The normal maps tilt the light on ground that faces up, fading out with distance.
- Files: `shaders/field.gdshader`, `scripts/main.gd` (`_plot_field`), numbers in
  `data/ground.json`, textures `textures/Ground0{53,63,81}_{c,n}.jpg` (1024 px, about 2.8 MB
  together, mipmaps on).
- `-- --plainground` gives the old painted ground, for comparison. `"amount": 0` in
  `ground.json` does the same permanently.

## Things to know
- The shader reads each set's average colour from its smallest mip level, so **these textures
  must keep mipmaps switched on** in their import settings. (Fixed numbers for the averages came
  out about twice too dark in the browser renderer and washed the ground out.)
- Checked with browser-renderer screenshots only (`screenshots/ground/`). Forward+ would not
  start in the cloud workspace (no Vulkan surface), so it has **not been seen on the PC
  renderer**.
- Web build size not measured: no export was made. Expect roughly +3 MB.

## Honest state
- Close up (yards, lane edges, standing on a terrace) the ground now reads as real stony earth.
- From the far overview the change is small: the criss-cross pattern of the old ground is
  softer, little else.
- The green bush patches on the terraces are still smooth painted blobs and now look flatter
  next to the textured soil.
- Height maps are not used (no parallax on the ground), and the roughness maps are not used.

## To tune next
- `own_hue` and `contrast` in `ground.json` if the ground should show more of the textures' own
  colour from mid distance.
- Give the terrace bush rows a texture or real plants.
