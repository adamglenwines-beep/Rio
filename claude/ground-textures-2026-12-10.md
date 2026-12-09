# Ground textures, wear and low plants — live as Godot v1.36 (10 Dec 2026)

**Status (07:30, 10 Dec):** merged into `godot-v1` and `main` and published as "Borgo · Godot test v1.36 · Ground, wear and low plants", after Adam said the other build had finished. The sections below were written while it was still a separate branch (`ground-textures`); read "not merged" there as history. The other chats' branches `kit-plants` and `kit-textured` are still unmerged and were not touched.

**Checked at publish:** the exported browser build was loaded in headless Chrome: it starts, shows the v1.36 label, the paths test shows the textured ground, plants and the "Ground plants" button, with no errors. Browser download is about 86.6 MB (was 83.4 MB). In the browser build the bare-earth patches look pinker than in the desktop screenshots, and the stone pattern visibly repeats close up (one copy every 4 m). Still not seen on the PC renderer.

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
  `data/ground.json`, textures `textures/Ground0{53,63,81}_{c,nh}.jpg` (1024 px, mipmaps on;
  see the second pass below).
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
- No parallax on the ground, and the roughness maps are not used.

## To tune next
- `own_hue` and `contrast` in `ground.json` if the ground should show more of the textures' own
  colour from mid distance.
- Give the terrace bush rows a texture or real plants.

---

# Second pass, same branch (10 Dec 2026, about 04:30): height blending, wear, low plants

Adam's go-ahead: all three, low cover only (no trees, vines or crops), wear placement left to
Claude. Still not merged, no version bump, no web export.

## What changed
- **Height blending.** Where green and dry ground meet, the kind that stands higher at that
  spot wins, so stones stay proud of the earth round them instead of fading out evenly. Each
  set's height map now rides in the blue channel of its normal file (`*_nh.jpg`: normal in red
  and green, height in blue), so no extra texture slots are used.
- **Wear.** A top-down map (1 m squares, +-140 m) of trodden ground: beside lanes (fading over
  3 m), round houses (2.5 m), in back yards, and at a lower level inside closed blocks. The
  ground shader turns it into pale packed earth with a noise-broken edge; the stones of the
  ground below are the last thing covered. It is painted from where lanes and houses are, not
  from people walking (there are none yet), and repainted on every refresh, so it follows growth.
- **Low plants.** Tufts of dry grass, leafy weeds and low scrub, built in code (no textures),
  swaying slightly, drawn in 32 m squares that are skipped beyond 120 m (PC) or 90 m (browser).
  None on worn ground, lanes, paving, rock, sand or terrace walls; a few weeds only on worked
  terraces; scrub gathers in the valley's dark patches. About 35,000 plants round a village on
  PC settings; the browser build gets about a third.
- New: `scripts/ground_cover.gd`, `shaders/ground_plant.gdshader`. Changed:
  `shaders/field.gdshader`, `data/ground.json` (`wear`, `plants`, `blend_*`), a few lines in
  `scripts/main.gd` (`_plot_field`) and two hooks in `scripts/plot_field.gd` (`after_refresh`,
  `panel_extra`).
- Panel button **"Ground plants: on/off"** in the paths test. Flags for screenshots:
  `--noplants`, `--nowear`, `--plainground` (all three off, old ground).

## Checked
- Browser-renderer screenshots of flat, hillside and valley, before and after
  (`screenshots/ground/cover-*.jpg`); no script or shader errors; `--grow=12`, `--clicktest`
  and `--plainground` run clean.
- Time added to each refresh in the cloud workspace: about 0.15 to 0.9 s (the first one on a
  land is the slowest; the valley is the slowest land).

## Not checked
- The PC renderer (Forward+), and the frame rate with 35,000 plants on Adam's PC. If it is slow:
  the panel button, or lower `plants.per_m2` / `range_pc` in `ground.json`.
- A real browser build (no export made), so the plant count and speed there are untested.

## Honest state
- Worn earth round the town and along lanes is the clearest gain from far off: the town now
  sits on trodden ground instead of on an even lawn.
- Plants help the middle distance (scrub dots the slopes). Close up they are sparse and plainly
  low-poly: tufts are flat blades, scrub is lumpy domes with no leaves. Far short of Manor Lords.
- Plants cast no shadows, so they float a little in low sun.
- Height blending is subtle; it shows only close up, at the edges between green and dry ground.
- With `--plainground` the ground is very close to the old one but not identical (the green/dry
  mix is worked out slightly differently now).
- Wear does not know about doors, so a blank side wall gets as much as a front door.

## To tune next
- Give scrub a leaf texture or cut-out leaf cards; add shadows for scrub only.
- More and smaller tufts close to the camera, fewer far off.
- Wear stronger at doors and along the routes between doors, wells and the piazza, once people
  walk.
- The green bush rows on the terraces are still painted.
