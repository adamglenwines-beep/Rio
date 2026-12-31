# Borgo: things already measured about Godot (read before building)

> **22 Dec 2026: PC only, no live link (Adam).** Ignore everything below about the browser version, the web export,
> `godot-web/`, its size limit, the Pages deploy and the live link. The rule is in `CLAUDE.md`, "Workflow".

Facts found by testing, so no chat or Code run has to find them again or build around a problem that is not there. Add to this file when something new is measured; say how it was measured.

## Runs on GitHub's machines (measured 25 Dec 2026, chunk C3)
**Use them for every run of the game that takes more than two minutes or needs the PC renderer.** 4 cores and 16 GB each, free (the repo is public), up to 20 at once, no waiting in line. The trial's numbers:
`docs/reports/pictures-on-github.md` (15 pictures of a late town: 7.5 minutes there, 33 here with the queue; the pictures are the same).

- From the root of a checkout, saved in git or not: `python3 tools/ci/pictures.py --minutes 45 --log $S/a.log --scratch $S -- <the command, word for word as it would run here>`. `$S` is a folder of your own outside the
  repo. What the run writes under it, and new files in the checkout, come back to the same places. The command's own exit code comes back too; **98 means GitHub could not be used**, so run it here.
- Pictures: `... -- xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot --rendering-method forward_plus --rendering-driver vulkan --resolution 1600x900 --audio-driver Dummy -- --play --plotdraw --askplots
  --qasave=late --qa=res://tests/qa/terraces.gd --out=$S/pics --view=...`. All rule tests: `LOGS=$S/logs J=4 python3 tools/ci/pictures.py ... -- bash tools/run/tests.sh`.
- Sent along: `godot/` and `tools/`, the scripts and text files under `--scratch` that the command names (and those they name), and the saves in your `XDG_DATA_HOME` that the command names. `--take PATH` for anything more.
- Start several at once in the background; old beside new is two runs at the same time. Let each write into a folder of its own.
- A run needs about a minute to set up, 2.5 when nothing was kept yet. What is kept (Godot, the import) is shared only between runs of the **same branch**, which is why all use `pictures/run2`.
- The repo's default branch is not `main`, so a workflow cannot be started by hand (`workflow_dispatch`); a push starts it. `pictures.py --tidy` deletes the branch when a piece of work is done.
- **Anyone can see the repo and its runs.** No photos of other people, nothing from `Rio-reference`, and look inside a save before it goes there.
- No timing from there is ever Adam's PC's. For old against new, time both in one run.
- **Old against new, times:** `--beside COMMIT` (or `--beside FOLDER` of another checkout) puts that version there as `beside/godot`, imported as well, so one run on one quiet machine can start both in turns. The
  same redraw timed six times differed by 2% there, and by up to 100% in a busy cloud session.
- A picture run of the whole game takes 9.4 GB there as here; the machine has 16, so one such run a machine.

## Far versions of models: Godot makes them itself (measured 10 Dec 2026, Godot 4.7.2)
**Do not build hand-made "far" or low-detail copies of kit pieces.** Adam dropped that requirement for the plants pack on 10 Dec 2026.

- When a `.glb` is imported, Godot builds reduced versions of every mesh automatically (its "mesh LOD") and swaps them in by how small the object is on screen. No setup is needed and nothing has to be placed differently.
- **Measured on the plants pack** (17 files, 67 variants): 3 to 6 automatic levels per piece. The lowest level averages about 20% of the full triangle count: ivy 6%, pot clusters, urns, wall pots and succulents 13 to 14%, balcony, doorstep, sill and window-box sets 15 to 23%, flower pots, herbs and painted pots 28 to 32%, geraniums 35%.
- **Measured on the textured props** (other chat, same day): lowest level about 420 triangles for the focaccia and about 700 for the linen, as low as their hand-made `_far` files.
- **It works in the browser build too.** Tested with the browser-type renderer (Compatibility, OpenGL): `pot_cluster.glb` with all its variants drew 23,032 triangles at 2 m, 22,387 at 15 m, 14,088 at 40 m, 8,033 at 100 m and 5,481 at 250 m.
- The `_far` files in `godot/kit/props/textured/` are unused. `prop_kit.gd` skips any piece whose name ends in `_far`.
- How to re-measure: `RenderingServer.mesh_get_surface(mesh.get_rid(), surface)["lods"]` lists the levels; `RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)` gives triangles drawn in a frame.

**What it does not solve (not measured, Claude's judgement):** a town with pots on every sill is thousands of separate objects, and fewer triangles does not mean fewer objects drawn. When plants are placed in numbers, give small pieces a distance cut-off (Godot's visibility range) and batch identical ones. Adam: "we'll tweak later".

**Not checked:** how the reduced flowers look. Only their triangle counts were measured.

## The island ground (measured 11 Dec 2026, v1.65)
- A 385 x 385 grid read from a file and built into 34 tile meshes in GDScript takes about 0.7 s (120,000 triangles,
  terraces cut). Normals come from the grid itself, not from extra height calls.
- **Godot's visibility range swaps near and far ground tiles without holes** if the far copy sits about 0.35 m lower.
  With every tile on its far copy (`--coarse=60`) the terraces soften but nothing breaks.
- **`Label3D` with the depth test on is cut in half by nearby ground** (letters doubled). `no_depth_test = true` and a
  short `visibility_range_end` is what the signs use.
- **A script error makes a picture run hang until its timeout.** Before a long run:
  `godot --headless --path godot --check-only --script scripts/main.gd`.
- The public elevation tiles (AWS terrarium, zoom 13) can be reached from the cloud workspace, but for Capraia they
  hold a sliver 740 m wide and 224 m high: not usable.

## Other measured facts
- `gl_compatibility` shows black strips at the foot of houses on a slope; the PC renderer does not (29 Dec 2026, FAULTS4).
- **How pictures are made ready is in one list now: `godot/data/pictures.json`** (V1, 24 Dec 2026). The old rule here (every picture lossy, never packed for the
  card) was for the browser's download, which is gone. Each picture seen in 3D has smaller copies (mipmaps) and is packed for the card, unless it holds
  numbers instead of looks. After adding a picture: open the project once, run `python3 tools/textures/set_imports.py`, import again;
  `tests/pictures_test.gd` notices a forgotten one. The section "Mipmaps and packed pictures" below has what was measured.
- **The browser build can be run here.** Headless Chromium with software WebGL opens `godot-web/` in about 2 to 3
  minutes: `node tools/run/web_check.cjs out.png 200`. So "does the export start" no longer has to be taken on trust.
- **Unused assets still go into the browser download.** The export takes every resource in the project. On 10 Dec the plants and textured packs added about 17 MB (83 MB to 100 MB). Adam chose to include them anyway. `exclude_filter` in `godot/export_presets.cfg` is where to leave a folder out.
- **A new script with a `class_name`** needs `godot --headless --path godot --import` once before it can be used.
- **Headless Godot hangs with `--shots`.** Use `xvfb-run`, wrapped in `timeout`. A script error also leaves Godot running until the timeout.
- **`ArrayMesh` has no `surface_get_lods` in scripts.** Use the `RenderingServer` call above.
- **The live site cannot be reached from a cloud shell.** Rely on the "pages build and deployment" run for the commit (`gh run list`).
- **Half-float textures made in code are smoothed correctly by the browser renderer** (measured 10 Dec 2026, v1.39): the shore map is an `Image` in `FORMAT_RH` read with `filter_linear`, and the foam line comes out smooth in Compatibility and Forward+. Build it as `FORMAT_RF` from a `PackedFloat32Array`, then `convert(Image.FORMAT_RH)`.
- **Walking every triangle of the valley ground in GDScript is affordable once**: about 160,000 triangles tested against the water level, plus a two-sweep distance spread over a 1024 x 128 map, took about 0.2 s in the cloud workspace.
- **The PC renderer's water mirrors the painted sky strongly** (measured 10 Dec 2026, v1.41, software Vulkan stills). With roughness 0.08 and specular 0.5 the sea showed hard-edged dark and pink patches: the sky's clouds, mirrored. Turning off screen reflections, SDFGI, fog or the ripples did not remove them; roughness 0.25 with specular 0.25 did. Screen reflections of boats and the quay only became clear with metallic near 1, which brought the patches back.
- **Chaining an edit script after a command that can fail (`a && python edit.py`) silently skips the edit.** Check the log for the new behaviour before judging pictures.

## World-laid (triplanar) materials need flat faces (measured 10 Dec 2026, v1.42)
- The rubble stone material lays its picture by the direction each face points. A wall modelled
  with small bumps (faces a few degrees apart) showed as square patches of mismatched stone.
  Keep faces that take such a material truly flat, or give the model its own texture coordinates.

## Two grey or colour textures can share one file (v1.47, 10 Dec 2026)
- The ground material was at nine textures. Rather than test the browser's limit, rock (colour)
  and pebbles (grey, in the alpha) were packed into one PNG, read as `.rgb` and `.a`. Works in
  both renderers. A PNG at 1024 px with alpha is about 2.5 MB.
- A colour texture divided by its own average (`textureLod(tex, uv, 20.0)`, mipmaps on) varies
  in colour as well as brightness. To keep the colour underneath, use the brightness of that
  ratio for the light and dark, and mix in only a little of the colour swing.
- New textures import uncompressed and without smaller copies by default: run `python3 tools/textures/set_imports.py` after adding one (V1).

## Sheared MultiMesh pieces; colour multipliers above 1 (v1.48, 10 Dec 2026)
- A MultiMesh instance can take any basis, not only turn and scale: the terrace wall pieces use
  a sheared "up" (foot to top edge of a leaning wall). Draws correctly in both renderers.
- A `tint` above 1 on `plaster_tex.gdshader` gave a clearly different colour in the PC renderer
  than in the browser one (more orange). Keep multipliers at or below 1 and recolour the
  texture file instead.
- 3,924 pieces of about 400 triangles in 330 MultiMesh batches with a visibility range added
  0.3 to 0.4 million triangles to the widest views and no measurable re-planning time.

## Repeated pieces: counting them and making them cheap (measured 10 Dec 2026, v1.49)
- `RENDER_TOTAL_PRIMITIVES_IN_FRAME` does **not** multiply MultiMesh instances in the browser
  renderer. 7,400 vine pieces and 3,900 wall pieces barely moved it while frame time rose by
  half. Measure frame time instead: `--timing` prints "Frame time in <view>".
- Godot's reduced versions (mesh LOD) **do** work for MultiMesh, chosen per batch, but at the
  default they switch at about 1 pixel per edge, i.e. hundreds of metres for metre-sized
  pieces. `GeometryInstance3D.lod_bias` below 1 switches sooner (0.1 = ten times sooner). On the
  terrace walls that took frame time from +25% to about +5%.
- Reduction deletes small separate lumps whole (a row of three leaf lumps became dots). A piece
  that must survive reduction should be one connected skin. Pieces of under about 80 triangles
  got no reduced versions at all.
- A box with a bevel is about 44 triangles; five plain faces are 10. It matters at thousands
  of copies.

## Per-object shader numbers and spare texture coordinates (measured 10 Dec 2026, v1.51)
- **`instance uniform` (a shader number set per object with `set_instance_shader_parameter`)
  works in the browser renderer but only for 4,096 objects** ("Too many instances using shader
  instance variables ... Maximum items supported by this hardware is: 4096"). A town has far
  more wall pieces. Do not build on it for anything placed per house piece.
- What works instead: write the facts into the model. Blender UV layers come through the
  `.glb` import as `UV` and `UV2` and can carry any two pairs of numbers per piece at no
  running cost. **The glTF exporter flips the second number of each pair (v becomes 1 - v)**;
  store `1 - value` in Blender to read `value` in Godot.
- Not measured: what a shader reads as UV2 on a mesh that has none. `mesh_builder.gd` writes an
  explicit all-zero UV2 on code-built meshes so the question does not arise.
- A texture can be read in the vertex stage (`textureLod(..., 0.0)`) at the object's origin
  (`MODEL_MATRIX[3]`) to get a stable random number per object, in both renderers.

## GDScript numbers (10 Dec 2026, v1.52)
- `PackedFloat32Array` stores 32-bit numbers, ordinary `float` variables are 64-bit. Comparing a
  number with the copy of itself just stored in a `PackedFloat32Array` can fail (the copy is
  rounded). It broke a shortest-path search; use `PackedFloat64Array` where values are compared.

## glTF import and vertex colour (12 Dec 2026, v1.79)
- Godot's glTF importer leaves `vertex_color_use_as_albedo` **off** for the material on the first surface of each
  mesh, and on for a material used on a later surface anywhere in the same file (measured by the helper session that
  built `kit/props/buildings/`). Baked contact shading in vertex colours is lost on those surfaces unless the flag
  is set after loading. `prop_kit.gd` (`_mat`) sets it on every material it hands out, so models loaded through
  `PropKit.add` are fine; a model loaded another way needs the same line.

## Several islands in one sea (measured 12 Dec 2026, J1 and J2)
- **Uniform arrays and `#include` work in both renderers.** `shaders/isles.gdshaderinc` is included by the ground
  and water shaders and takes `uniform vec4 isle_box[4]` set from GDScript with an Array of Vector4. A loop of three
  steps per pixel made no measurable difference to frame time.
- **A top-down map need not cover the sea between islands.** The dug-ground, wear and shore maps hold each island's
  square side by side (`Island.pack`, `Island.to_map`); the shader moves a spot to its square before reading the
  map. Capraia's square keeps its place, and its pictures came out the same pixel for pixel on land.
- **Building two more islands' ground at start-up costs about 0.4 s** (95,000 triangles in 48 m tiles plus one
  coarse piece each), and their shore maps about 0.1 s. Start-up to the scene being built, headless, same machine:
  v1.75 about 3.1 s, three islands about 3.5 s.
- **Hiding a whole island's tiles by script is enough for a far version**: each other island is a group of
  full-detail tiles plus one mesh with a point every 4 m; `main.gd` (`_far_islands`) shows one or the other by the
  camera's distance, with a margin so it does not flicker. No holes, because the whole island swaps at once.
- **`ShoreMap.build` skips meshes that are hidden**, so the shore must be worked out before any island is swapped
  to its far version (it is: the swap starts with the first frame).
- **The plots' raster is one grid over every lane, and a flood over it is slow in GDScript**: with a town on
  Capraia and one on Giannutri (500 m apart) working the plan out took about 3 s instead of 0.6 s. Each island's
  lanes now have their own window in the raster (`Plots._wins`): the same step takes about 0.8 s, close to the two
  towns' own times added up.

## Frame time: where it goes (measured 12 Dec 2026, K6, v1.99 → v1.100)
- **The game's own scripts are a small part of a frame.** Timed part by part with `--scripttime` (headless, the
  scripted two-town game with a route boat and six show boats, 26 houses), in ms a call: day tick 0.03, fishing
  boats 0.02, route boats 0.06, trade ships, voyages, outposts and wall courses under 0.01 each, the top bar and
  panels 2.2 but only twice a second (about 0.07 ms a frame averaged). All together under half a millisecond.
- **One part was wasteful: building sites.** Each site, each frame, counted the town's jobless families (a walk
  over every house plus a sort) to set the carrying speed: 1.59 ms a call with a handful of sites. Counted once
  per town and kept for half a second it is 0.23 ms.
- **The headless frame total (6.9 ms) is the engine's own frame pacing, not work**: it did not move when the
  scripts got cheaper. Do not use it as a measure.
- **`Performance.TIME_PROCESS` includes drawing** when a window is open; it cannot separate scripts from drawing.
- **The cloud shell's browser draws in software** (no graphics card): 1.2 to 1.8 seconds a frame at 1280x720 for
  700,000 to 2 million triangles. That says nothing about a real PC except which view is heaviest: the town
  close-up and the boats view draw about 2 million triangles and 2,000 objects, the wide sea view 0.7 million
  and 1,300. Frame time on a real graphics card can only be read on Adam's machine (Test tools shows it).
- `tools/run/web_bench.cjs` runs the exported build in headless Chromium with game flags and reads the game's
  "Frame time" lines; `WEB_ROOT=dir` points it at another build for a before/after.

## Shortest-way searches in GDScript (measured 14 Dec 2026, v1.194)
- **Keep distances in `PackedFloat64Array`, not `PackedFloat32Array`.** With 32-bit numbers a sum is rounded when
  stored, the same way is then found "shorter" again and again, and the search never ends (4 million queue
  entries and growing on a 385 by 385 grid). With 64-bit numbers the same search takes 50 ms.
- A whole island's cart-road map (5 m smoothing, slope and class of 148,000 cells) takes about 130 ms in GDScript.

## Sending mouse and key events from a test (measured 14 Dec 2026, v1.192)
- **A test can play the game by input events only**, in a real window (`xvfb-run`, not `--headless`). The
  pattern is `tests/play/play_test.gd` `_in_move`, `_in_click`, `_in_key` (in `main.gd` until v1.358; from a script in
  `tests/qa/` ask for them with `m.play("play_test")._in_click(at)`): a pointer move must go in through
  `get_viewport().push_input(event, true)`; button presses and keys through `Input.parse_input_event`. Wait two
  frames after each. This reaches panel buttons and the ground alike.
- **The Build button is a toggle**: a second click on it puts the tool away. A test must not click it when the
  Build tool is already held.
- **It is slow here**: the real window draws about one frame a second in the cloud shell, so `--b5test` (about
  600 frames after the scripted game) takes 15 minutes. Give such a run a 25 to 30 minute limit.
- **A thing is in the Build menu only if `play.json` `services` names it.** `ui.json` `build_groups` and
  `households.json` alone are not enough (this hid the piazzetta from v1.186 to v1.191).

## A handler keeps a copy of a local variable as it was when the handler was made (measured 14 Dec 2026, v1.196)
- In GDScript a `func():` written inside a function copies each local variable it uses at the moment it is
  made. So `var b: Button` followed by `b = _button(..., func(): b.text = "on")` leaves the handler holding
  an empty `b`: the click stops with an error at that line. Tested in Godot 4.7.2 with a five-line script.
- Twelve Test tools switches had this fault and did nothing visible when clicked. Rule: a button that its own
  handler must reach is a member of the script (`var x_btn: Button` at the top), not a local.

## Clicks sent by a test need a real window (measured 14 Dec 2026, v1.198)
- A test that sends mouse events (`--b5test`, `--piertest`) does nothing under `--headless`: "the Build button
  did not answer". Run it under xvfb. For quick tries with no window, call the rules directly (`--pierrules`).
- Over the sea the camera's `ground_under` gives the point on the sea bed, not on the water. A tool used over
  water must take the point where the pointer's ray meets the water (y = 0), or deep water puts the click
  metres from where the player sees it (`_ground_under`, the pier tool).
- A placed thing with no `y` stops `services_changed` with an error, and everything after it in the list is
  not drawn. Give every new placed thing a `y`.

## Where the time goes in the game (measured 14 Dec 2026, v1.197, plan S1; full report `claude/speed-review.md`)
- Times are from the cloud shell with no window; proportions carry over to a PC, milliseconds do not.
- **One whole redraw (`PlotField.refresh(false)`) costs about 15 ms a house**: 211 ms at 22 houses, 1,164 ms
  at 76 houses in three towns. It grows with houses and towns, not with days played.
- Every caller redraws every town: end of rent day, ship or route news (a second one the same night),
  each arriving family, `approve_all_upgrades`, and a brush stroke when a family is waiting.
- Inside one redraw at three towns: families' day 263 ms, `_uphill` 236 ms (it rebuilds two 4.4 MB maps of
  the whole island), yards 175, buildings 166, town life 158, houses 41.
- `refresh()` with replanning is about 2.4 times a plain redraw (2,810 ms at three towns).
- Every other night job together is under 15 ms. Per frame the rules cost about 3 ms. Do not look there.
- Autosave grows with `records.days` (93% of the save file): 65 ms at day 94, 388 ms at day 400, then level
  because `records.json` `keep_days` is 400.
- A house going up (a "Site") is about 360 nodes and about 61 draw calls. Sites only progress on real
  frames (`_build_sites`), so a scripted game that calls `_play_tick` alone piles them up: node counts from
  such a run are not real.
- Playing 300 more days and then loading the save in a new process gave the same redraw time. The "slower
  the longer you play" build-up was not found in the rules.
- `main.parallax_mats` gains an entry on every paving rebuild and is never cleared (2,236 after 400 days).
- R1, R3 and R6 did not change the plain redraw (within 8%). R1 made replanning 15% slower, R6 20% faster.

- **Picture runs of the scripted game need `--play`** (16 Dec 2026). Without it the run never reaches its pictures.
  This works in a cloud session in about 6 minutes (Godot 4.7.2); keep the slash at the end of the folder:
  `xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1600x900 -- --play --freshstart --freshquiet --arrowshots=/tmp/arr/`
  (It ended with exit code 134 at quit until v1.341. That was a real crash, mended 23 Dec 2026: last section of this file.)

## Trees with leaf cards (measured 16 Dec 2026, v1.230)
- **Godot's automatic reduced versions delete leaf cards whole.** At game distance all five trees were bare branches. So
  leaves are the one exception to "no hand-made far copies": `LeavesFar` (one card in three, 1.65 times as big) is made
  by `tools/kit/props/trees.py`, swapped in by visibility range, and both leaf meshes have `lod_bias = 128`. Trunks use
  Godot's own reduced versions.
- **Leaves must have no shine.** With roughness 0.62 and some specular, trees seen with the sun behind the camera went
  white from about 60 m. `metallic_specular = 0`, `roughness = 1`.
- **Cut-out leaves thin out when small on screen** (the averaged alpha falls under the cut-off). The far material cuts at
  0.22 instead of 0.5.

## Leaf cards and Godot's own reduced versions, again (17 Dec 2026, T2)
- On the three new trees (lemon, date palm, oleander: alpha-scissor leaf cards), letting Godot's own reduced versions
  work (`lod_bias` 1) deleted the leaf cards altogether in the views tested: the trees showed bare branches. Frame time
  fell to that of no new trees at all, for that reason. Leaves keep `lod_bias` 128 (full); the saving came from changing
  to the lighter `LeavesFar` sooner (45 m instead of 85 m): a lemon grove at 45 m cost 6.1 s a frame on the cloud's
  software renderer with full leaves, 3.25 s with far leaves, 2.93 s with no new trees.

## Click tests must run at 1600 x 900 (found 18 Dec 2026)
- The game lays its screen out at 1600 x 900 and scales it to the window. Tests that send clicks (`_in_click`) use the
  controls' laid-out positions, so in a smaller window (1280 x 720) the clicks land elsewhere: `--berthtest` then said
  "the Build button did not answer" (the button sat at y 840 to 880 in a 720-high window). Run every click test with
  `xvfb-run -s "-screen 0 1600x900x24"` and `--resolution 1600x900`. At that size `--berthtest` passes.

## A static var named `changed` cannot be read from another script (found 19 Dec 2026, v1.273)
- `SomeClass.changed`, where `changed` is a static var of that script, reads as the signal `changed` that every script
  file (a Resource) has. A signal is always true, so `if SomeClass.changed:` always runs. Inside the class it reads the var.
  It had the sea rocks built again every frame. Do not name a static var after a signal or property of Resource.

## What costs on a GTX 1050 Ti at 1920 x 1080 (measured 19 Dec 2026, `docs/progress/smooth/report.md`)
- The cost follows the number of dots and the work per dot, not the number of things: 2,800 draw calls took 71 ms where
  the sea filled the view, 6,900 took 48 ms close in the town.
- `if` round picture look-ups in a shader does save time on this card: the sea's share fell by more than half.
- SSAO (half size) 7 to 11 ms; MSAA 4x to 2x 3 to 5 ms; FSR at 77% 8 to 12 ms; the sun's shadows 4 to 8 ms; the shadow
  filter's quality, a 2048 shadow map, anisotropic 8x to 2x: under 2 ms, about the noise.

## Godot's script profiler works without the editor (found 19 Dec 2026, v1.274)
- `godot -d --profiling --path godot -- --play --speedtest=9 < /dev/null` prints, for each long frame, every function with its
  calls, total time and own time. It makes scripts about twice as slow; trust the ranking, not the times.
- What it found: almost no single slow line, but the same sum repeated thousands of times. Remembering answers gave the
  same results 3 to 5 times sooner.
- A headless run that meets a parse error does not stop by itself. Watch its output and end it.

## The browser renderer reads a plain number in a shader differently from a colour (found 20 Dec 2026, v1.294)
- A shader that divides a picture's colour by that picture's average needs the average handed over **as a colour**
  (`uniform vec3 x : source_color`, set with a `Color`). Handed over as a plain `vec3`, the PC renderer (Forward+) gave
  the right result and the browser renderer (Compatibility) read it about three times too dark, so the stones came out
  nearly white. Measured with one flat test surface in both renderers: plain `vec3` 50 against 141; as a colour 141 and 141.
- So: any number in a shader that stands for a colour gets `source_color`, and every look is checked in the browser
  renderer too, not only on the PC renderer. v1.292 and v1.293 went out with pale wall stones in the browser for this reason.
- Colours given to copies of a mesh (MultiMesh instance colours) are not converted either: use `srgb_to_linear()`.
- When building the browser version from a script, never cut its output short (`| head`): the export stops half way
  and leaves the old `index.pck` in place with no error.

## A nameless function kept to the end crashes Godot as it closes (found 23 Dec 2026, A4)
- **Every game since v1.216 crashed after its last frame**: exit code 134, "Aborted", sometimes "corrupted size vs. prev_size in fastbins".
  In the cloud with and without a window, in both renderers; by the same code most likely on Adam's PC too (not tried there), after the
  window has gone. Everything was saved and written by then, so nothing was lost, but a real crash looked the same.
- The cause: a nameless function (`func(...): ...`) that is still held when the scripts are taken down. Tried in Godot 4.7.2 with
  scripts of five lines, three runs each:
  - kept in a **static variable of another script** than the one it is written in, straight, in a list, or handed to a function that keeps
    it (`SeaLanes.setup(func(x, z): ...)`): crashes every time;
  - connected to a signal of **RenderingServer** (`frame_post_draw.connect(func(): ...)`, as freeze_log.gd did): crashes every time, as
    that part of the engine goes after the scripts. So does a script's object kept with `Engine.set_meta(...)`;
  - safe: a **named** function in all those places (`SeaLanes.setup(PlotField.height, r)`), an object in a static variable, a nameless
    function kept by the script it is written in, and those on the signals of buttons and other nodes, which go first.
- In the whole game a kept one does not always show (the order in which the scripts go decides). So the rule: **what a static variable or
  the drawing engine keeps gets a name.** `tests/closing_test.gd` opens the whole game with a small town, names what is still kept, and
  looks at the exit code.
- **Every run now ends with 0.** 134 (stopped itself) or 139 (memory that was gone) is a fault again.
- How it was found, for the next one: `gdb -batch -ex run -ex bt --args <the Godot file> --headless --path godot --quit-after 30 -- --play`.
  Godot's own functions have no names there, but the memory near the pointers held the script's path and the signal's name in plain letters.
  `valgrind` works too: half a minute for a tiny project.

## Extra numbers for each corner of a model, without changing the model (found 23 Dec 2026, E2)
- `VERTEX_ID` with `texelFetch(picture, ivec2(VERTEX_ID % wide, VERTEX_ID / wide), 0)` works in the vertex part of a shader on a MultiMesh, in both
  renderers. So a small picture (`FORMAT_RGBAH`, one dot for each corner) can hand every corner a second place, and one number of the
  instance says when it counts. That is how a figure's arms go round a load while the figure itself stays as it was (`shaders/people.gdshader`,
  `kit/people/holds.res`). The picture belongs to one mesh: import or bake the mesh again and its corners may be numbered differently.
- A MultiMesh keeps an instance's four custom numbers as half floats: a whole number and a fraction can share one (2 x which hold + how far
  between two moments of the walk), as long as the whole numbers stay small (steps of 1/256 up to 8).
- `Color.to_html()` cuts everything above 1.0. Two tints brighter than white get the same text, so it is no key for a store of materials:
  a pale flour sack was given the plain sack's cloth (`PropKit._mat`).
- Setting one instance's place, colour and custom numbers takes about 0.6 microseconds here; working out where somebody on a lane is
  (`Movers.where`) 5, and placing his load 4. So the number of people counts, not the number of numbers handed over.

## Reduced copies of a mesh made by hand (found 23 Dec 2026, the solid cliffs)
- `ImporterMesh.generate_lods()` measures how the faces are lit as well as their shape. Rock made of flat slabs with sharp edges
  hardly got any copies from it: the first one was 0.5 to 0.7 m "off", so it came in only beyond 250 m.
- `SurfaceTool.generate_lod(error, 3)` measures the shape alone and keeps the mesh's outline, so pieces side by side still meet. The
  error counts in shares of the mesh's longest side: give metres divided by that side. Leaving out points that change the rock by less
  than 5 cm took away six triangles out of ten with no change to be seen from 16 m.
- Such copies go into `ArrayMesh.add_surface_from_arrays(..., lods)` as {error in metres: triangles}. Godot takes a copy when its error is
  smaller than a dot of the screen divided by `lod_bias`. See `tools/pack_cliffs.gd`.
- A copy is only a list of triangles over the mesh's points, so it may use quite other points than the first one: a bush can be hundreds
  of small leaves close by, fewer and bigger ones further off, and a few plain lumps far away, all in one mesh with one drawing order
  (`scripts/cliff_bush.gd`).
- A static var that holds a function (`SeaLanes._h`) makes a headless run end with an error (134) on closing. Empty it before `quit()`.

## Pictures in the cloud: a display can go on holding a lock (found 23 Dec 2026)
- `xvfb-run` can leave its Xvfb running when the game ends with an error on closing. Started as `flock <file> xvfb-run ...`, that Xvfb goes on
  holding the lock (once for 14 minutes). Start it as `flock -o <file> ...`: then only flock itself holds it.

## A picture that is moved along at every repeat shows a dotted line there (found 23 Dec 2026)
- Where a shader shifts each repeat of a tile (`uv.y + fract(floor(uv.x) * 0.618)`), a card works out the wrong size of the picture right on
  the seam, also with `textureGrad`. Cure: let the tile be one flat colour in its last few columns, and let the shader put that colour there
  itself within a dot and a half of the seam (the cliffs' shader did so until 24 Dec 2026).

## A rock's own fine shape in a picture instead of in triangles (found 24 Dec 2026, the solid cliffs)
- One picture that says which way the fine rock looks, straight in the world's own directions (not in the skin's, "object space"), needs no
  tangents and hides the triangles: in the shader `NORMAL = (VIEW_MATRIX * vec4(picture * 2 - 1, 0)).xyz`. The skin is cut into charts laid side by
  side on one picture of 3072 dots, about 9 cm a dot for 44,000 m2 of rock. It works only for things that never turn or get stretched.
- Import settings that suit it: `compress/mode=2`, `high_quality=true` (BPTC) for pictures of directions; `high_quality=false` for colours (four times
  quicker to import, half the video memory); `mipmaps/generate=true`; `detect_3d/compress_to=0`, or the editor changes the settings again by itself.
- `render_mode specular_disabled` does not stop the sky being mirrored: with a low `ROUGHNESS` it also needs `SPECULAR = 0.0`.

## Pictures packed for the card (BPTC) are slow in the cloud only (found 24 Dec 2026, the solid cliffs)
- A real card unpacks `compress/mode=2` pictures by itself, at no cost, and they take a quarter of the video memory. The cloud has no card: it unpacks
  every dot it reads by program. One frame of the rock alone took 4.1 s of processor time with them and 0.79 s with the same pictures unpacked
  (`compress/mode=1`); the v1.339 rock took 0.77 to 1.15 s.
- So: before comparing speed in the cloud, unpack the BC7 ones (kind `fine_bumps` in `godot/data/pictures.json`). The other packed kinds do no harm (V1, below).

## Mipmaps and packed pictures (V1, 24 Dec 2026)
- **`textureLod(tex, uv, 20.0)` is not a safe way to ask for a picture's average.** Without mipmaps it gives the one dot in the middle (the pebbles: 0.222 0.212 0.172
  instead of 0.233 0.196 0.156). With them, and packed for the card (BC1), the one-dot copy is rounded to few colours: up to 14% off, blue most, always
  darker. Write the average down instead: `shaders/picture_means.gdshaderinc` (checked by `tests/pictures_test.gd`). It also saves the reads.
- The larger copies hardly shift when packed: the average of a whole picture moves by 0 to 2 levels of 255 (down to the copy of 8 dots).
- **A normal map packed as one (`compress/normal_map=1`, BC5) has only red and green.** Godot's own materials and `NORMAL_MAP` cope. A shader that turns the
  bumps by itself must not use `.b`, or must work it out: `z = sqrt(max(0.0, 1.0 - dot(xy, xy)))`.
- `Image.resize(1, 1, INTERPOLATE_BILINEAR)` does not give an average either, but the middle dot.
- **In the cloud, without a graphics card, packed pictures and smaller copies are dearer to draw:** old game against new taking turns on one machine: packing 6 to 7% of a frame in the
  town and nothing at the open sea, smaller copies about 9% at the open sea. A card does both by itself, so this says nothing about Adam's PC (compare it with that in mind when old and new
  pictures are timed in the cloud). BC7 (`high_quality=true`) is dearer still. Godot packs BC1/BC3/BC5 in well under a second a picture.
- A dot of an unpacked picture takes 4 bytes on the card even if the file has no alpha (3 bytes counted by `get_data()`); BC1 half a byte, BC3, BC5 and BC7 one.
- Turning mipmaps on makes numbers work that did nothing before: the sea's blur with depth (`blur_rate`) had never touched the pebbles, whose picture had no
  smaller copies, and suddenly smeared them. And without that blur they are still softer than before from about 40 m on (see below). Look for `dFdx(..) * exp2(..)` and a third number in `texture()`.
- **A `Color` given to a plain `vec3` uniform (one without `source_color`) arrives as 0, without a word.** Give a `Vector3`. The sea's pebbles were divided by
  nothing for that reason until the pictures were held against the old shaders as well as the old pictures (`--shaders`, 25 Dec 2026).
- **A picture of bumps packed as one (BC5) keeps its full strength in the smaller copies, where a plain one goes flat.** With rows that repeat (tiles, slates) that shows:
  the dockhouse's roof seen from 40 m had dark rows and changed 21 levels of 255 instead of 13 when the camera moved 5 cm. Those four pictures (`roof_bumps`
  in `godot/data/pictures.json`) are not packed for that reason. On rubble walls and paving the joints are a touch darker; left so, it reads as stone.
- **A picture that is asked for at a low slant (the sea towards the horizon) is blurred as much sideways as in depth by its smaller copies**, and what is compared with a number
  afterwards (`smoothstep(0.66, 0.86, noise)`: white caps, glints) hardly reaches it any more. Three ways, measured on the open sea (25 Dec 2026, cloud, old and new taking
  turns): reading along the slant (`filter_linear_mipmap_anisotropic`) for all of the sea's reads of noise.png: looks right, a frame +27%; a bias worked out once for each dot
  from the slant (`NOISE` in `water.gdshader`): looks right, no dearer; reads that decide a yes or no at full size (`textureLod(.., 0.0)`).
- `textureGrad` with the gradients times 0.4 reads a picture from a finer copy: pebbles under the water stay single stones from 40 m (80% of the detail they had without
  smaller copies, less sparkle). Anisotropic filtering did not help there (measured by the judge).
- `QA.snap` takes its quick way only when the 3D picture is drawn at full size. The game's own setting draws at 0.77, and then every waited frame is a whole one.
- **Old against new in one run:** `tests/qa/pictures.gd` fills the textures in use from another checkout's `.godot/imported`
  (`CompressedTexture2D.load(path)` on the resource the game already holds). Nothing else differs, and one start is enough. Visit every place once
  before the first picture: grass and foam are laid bit by bit.

## One more material can make every frame 30 percent slower, in the cloud only (found 25 Dec 2026, the new big boats)
- In the late save from 45 m over a harbour, the new boats' yard, sails and ropes cost 300 to 500 ms a frame, all or nothing: the same for one boat as for five, with an empty picture shader, with every corner folded into one point,
  without shadows; nothing with a plain material, nothing from 130 m, nothing in a small town.
- The cloud's software card (llvmpipe) keeps its translated shaders in a store of limited size. Once a view needs more than fit, it translates some of them again **every frame**. Seen with gdb: the driver's thread was in the
  compiler (libLLVM) in 6 of 16 looks with the rigs in view and in none of 14 without, with ten times the page faults, while the four painting threads (`llvmpipe-0` to `-3`) had the same work as before. A real card translates once.
- So when a new material costs the same however little of it is seen, compare the time of the painting threads (`/proc/self/task/*/stat`), not the frame, before making the picture poorer.
- Seen again with the fisherman's net (H2, 25 Dec 2026), late save from 150 m: drawing the splash drops of 7 boats, a few dots, made a frame 345 ms longer, with the same work for the painting threads (1,833 and 1,834 ms).
  With the drops not drawn, another view order still gave 330 to 400 ms more, all or nothing, again with the same painting work. What tips it over there was not found. `tests/qa/net.gd --why` and `--time` print the threads' work.
- In a Godot shader `findLSB()` of a `uint` gives a `uint`: write `int(findLSB(x))`. A shader that does not compile is no error for `--check-only`; only a run that draws shows it.

## Boats at sea and a moving figure without a skeleton (24 Dec 2026, H1)
- **Whatever moves a floating thing must run before the sea does.** The sea (scripts/sea.gd) lifts boats on the waves in its `_process`; the
  field set the sailing boats down again, flat at sea level, later in the same frame, so a swell ran over every boat under way. Boats at rest
  never showed it. Mended with `process_priority = 1` on the sea.
- **A figure can be blended between ready-made poses with no skeleton:** one mesh a pose, the way to the next pose in CUSTOM0 (and its normal
  in CUSTOM1), and one instance uniform for how far on it is. Every boat shares the same meshes and materials; nothing is made in play.
- **Godot's own reduced versions work for such a set:** made once with `ImporterMesh.generate_lods` for one pose, the same index lists fit all
  the poses, as they share their points. Swapping the mesh then never changes which triangles are drawn.
- **The sea is drawn solid**, so whatever dips into it is cut off at the surface. To show a thin thing under water, draw it a second time as a
  see-through pass and set its depth a little nearer to the eye (`POSITION.z` in vertex(), shaders/oar_under.gdshader). It costs no copy of the depth picture.
- **A rope between something that moves and something that stands still** needs no work each frame: put the fixed end's place in the world in
  CUSTOM1 and let the vertex shader pull each corner towards it by its share of the length (shaders/rope.gdshader).

## What a picture costs in the cloud, which has no graphics card (measured 24 Dec 2026)
- **A still picture is finished after one whole frame**: with `Engine.time_scale = 0`, fourteen frames were alike bit for bit. A whole frame of a small town at
  1600x900 takes 1.5 to 2 seconds there. Only two things need more frames: what is made a few a frame once the camera has moved (near roofs, grass), and the sky's
  light after a change of hour (about ten frames). `QA.snap()` in `godot/tests/qa/qa.gd` lets the first go by with the 3D view switched off (`disable_3d`), takes
  the second at a quarter of the size, and then two whole frames: about 5 to 15 seconds a picture instead of 30 or more.
- So a test that waits for frames before it looks should switch the 3D view off while it waits (`get_viewport().disable_3d = true`).
- The packed rock pictures (BPTC) make every frame there about a quarter slower. `tools/run/unpack_here.gd` writes the imported copies in `.godot/` again without
  the packing; nothing in the repo changes and the picture is the same to the last level.

## A step of a quarter in the cloud's frame times that is not the thing you are timing (measured 25 Dec 2026, X3)
- In the cloud (the PC renderer drawn by the processor, llvmpipe) a frame of the late save from 120 m takes about 1.4 s in some places and about 1.9 s in others, and one more
  shader in view can tip a place from the first to the second. The hill plants seemed 20 to 30% dearer in 3 of 8 places and no dearer in the other 5; one card of 30 cm with their
  shader beside the old plants cost the same 0.4 s, and half of the plants, or the shader without its picture tricks, cost no less. In two places the old plants were in the slow
  group already. The likely reason (not proven) is that the software renderer keeps only so many made-up shaders and makes them again every frame once there are more.
- Later the same day a second look found most of the step in the leaf-shaped **shadows** of a few bushes nearer than 80 m (without them 1,873 ms, with them 2,331, no plants 1,948). Bushes further than 45 m
  from the camera cast none since v1.403. At one of four places the step stays with no plant shadow at all: that one is the software renderer's.
- So before mending something that is dearer in one view only: time it in several views, and time one tiny thing with the same shader. `godot/tests/qa/hill_plants.gd --time=N`
  takes as many `--view=` as you like.

## A long movement played by the graphics card (24 Dec 2026, H2)
- **A person and a cloth can play a movement of half a minute with no skeleton and no work in play:** where every point is at some 500 moments
  goes into one picture of half floats, and the vertex shader reads four moments and runs a smooth curve through them. The script only sends which four
  and how much each counts (8 numbers a boat a frame). Moments need not be evenly spaced: close together in the throw, far apart in the waiting.
- Such a point's number goes into UV2; Godot's reduced versions (`generate_lods` on one pose) still fit, as they share the points.
- `varying` values cannot be passed to a shader function as `out` arguments: give it plain variables and copy them after the call.
- An include may not write to a varying inside its own function; declare them in the shader itself.
- **A film run can go on where it was stopped:** `RenderingServer.render_loop_enabled = false` plays frames without drawing them, and
  `RenderingServer.force_draw(false, seconds)` moves the shaders' TIME on by that much in one go (tests/qa/net.gd).
- With the PC renderer `PROJECTION_MATRIX[1][1]` is below 0 in a shader (Vulkan's picture is upside down). Whoever works out how big something is
  on the screen from it must take `abs()`: ours came out negative and the drops were never drawn.
- **A mesh swapped on a boat must carry the `hull_skin` note** (Sea.hull_shape): without it the sea stands inside the boat.

## How many things may have shader numbers of their own (measured 26 Dec 2026, V11)
- In the PC renderer too, `set_instance_shader_parameter` works for about 4,095 things at once as Godot comes: of 4,300 panes made in a test, 205 were refused ("Too many instances using shader
  instance variables"). Each thing takes 16 places in one store, however few numbers it uses. The late save has 629 window panes for 53 houses, so the end was near at about 340 such houses.
- `rendering/limits/global_shader_variables/buffer_size` in `project.godot` is that store. It is 262144 since V11 (it comes as 65536): room for about 16,000 things, for 3 MB more. The same test
  then made all 4,300 without a word.
- A `vec3` uniform without `source_color` is taken as light, not as paint: `vec3(0.07, 0.08, 0.09)` in a shader is ten times as bright as `Color(0.07, 0.08, 0.09)` in a material.

## Drawing programs are made ready ahead only if the project's smoothing is the one really used (V2, 25 Dec 2026; read in its source and counted)
- Godot makes the drawing programs ("pipelines") of every mesh when it comes into the scene, all kinds that a frame may need, also the plain-depth one that is only used
  while the corner shade is off. But it makes them for the edge smoothing in **`rendering/anti_aliasing/quality/msaa_3d` of the project settings**, not for `viewport.msaa_3d`.
  The project says 4 samples, "Picture: smooth" sets 2: so every program made ahead was for nothing, and each was made a second time in the middle of the first
  picture that needed it, while the picture waited. Late save: 155 of them at the first pictures, 2 more on seeing the next town, 33 when the shade went off for the first time.
- `scripts/quality.gd` now sets the project setting too, for the session (Godot reads it anew every frame): 0 are made in a picture, in all three cases.
- What still happens: from its first use Godot also makes a quicker variant of each, on other processor threads, and draws with the general one until it is there. Nothing waits
  for it. Without a graphics card the same threads paint, so there the first such picture still takes about 700 ms longer.
- To count: `RenderingServer.get_rendering_info(RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW)` = made while a picture waited (should stay 0 in play); `..._SPECIALIZATION` = variants
  in the background; `..._MESH`, `..._SURFACE` = made ahead.

## What Godot 4.7 paints, and what it hides (V2, 25 Dec 2026; read in its source and counted with `tools/run/dots/`)
- **In the cloud the soft dark in corners (SSAO) is missing from every PC-renderer picture at the game's own setting "Picture: smooth".** The program
  that draws there without a graphics card (llvmpipe) smooths edges with 1 or 4 samples, not with 2. Godot then draws with 1 but adds up 2, reads
  nothing and finds no corners: with and without SSAO the pictures were the same, bit for bit. With 4 samples or none it works. A GTX 1050 Ti has 2, so
  there it shows. For pictures that have to do with shade set `get_viewport().msaa_3d = Viewport.MSAA_4X` first (as `tests/qa/less_painting.gd` does).
- With SSAO on (or SSR, SDFGI, SSIL), Godot's first pass over the scene does not only find depths: it works out every dot's direction and roughness, so
  it runs each material nearly whole, for everything that is not yet hidden at that moment. With SSAO off the first pass is depth only. So switching it
  off saves more than the effect itself: 7 to 11 ms on a GTX 1050 Ti (measured 19 Dec 2026).
- In that pass, in the colours and in the sun's shadows things are painted in the order: `render_priority` of the material (0, 1, 2 ...; below 0 comes
  LAST for solid things), then shader, material and shape, and only among equals near before far. So what hides what is left to chance: the sea was
  painted under the whole island. Raising `render_priority` of what lies behind (ground 1, sea 2, sea bed 3) does not change the picture and makes no
  more draw calls. Counted on the late save: 21 to 38 % fewer dots in the first pass from 40 to 200 m (1 to 5 % in a low view), 15 to 32 % fewer in the shadows.
  **Not settled:** without a graphics card the painting threads worked 4 to 14 % less, and the other threads less too, but the whole picture took 5 to 6 %
  LONGER (8 rounds in turns, from 200 m and low), all of it in the colour pass, whose dots are the same. Why is not known; it is not shader translation. Time it
  on a real card. Off: `order`, `"on": false` in `godot/data/less_painting.json`.
- In the colour pass the depth is known and only the front dot is painted, whatever the shader. `discard` costs nothing there.
- SSAO fades out by itself from 50 to 300 m from the camera and does nothing beyond (project settings, `ssao/fadeout_from`, `fadeout_to`), but its whole cost stays.
- A sky whose shader reads LIGHT0_... or has numbers of its own is worked into its light picture over eight frames each time any of them changes
  (`set_shader_parameter` with the same value counts too). Lights with `sky_mode` "light only" do not set it off.

## Painting models with Blender on GitHub's machines (measured 26 Dec 2026, T4)
**Blender on GitHub's machines works, and is worth it** (T4, 26 Dec 2026; measured). The runner has no Blender, but `uv pip install bpy==5.3.1` (with
`--extra-index-url https://download.blender.org/pypi/`, Python 3.13 made by `uv venv`) is there **7 seconds** after the start of the step. The same painting of a sheet of 1024 dots
(mast, rudder, tiller and oars of the sailing gozzo; Cycles on the processor) took **64 s there** with 4 threads and **241 s in our own cloud machine** with 3 threads while other runs were going; from asking to having
the pictures back: 2 minutes. The result is the same picture. How: `tools/ci/pictures.py` with a script that installs Blender when there is none and then runs the painting script, such as `tools/kit/props/gozzo_new/sail_bake.py`. The scripts must find everything from the repo (no paths of one machine), and nothing private may go along: the repo and its runs are public.

## Pictures from the cloud lack what a real card draws at 2 samples (found 25 and 26 Dec 2026, V2 and V5)
The project smooths edges with 2 samples; the cloud's drawing program knows 1 or 4. At 2 it leaves out the corner shade (SSAO) and reads the picture of depths as empty,
so everything that is laid over the finished picture by its depth (cloud shadows) falls in the wrong place or not at all. **For such pictures start with `--samples=4`**; they take longer, so ask for a few views only.
A real card has 2 samples and does both. What rests on the depth picture has to be looked at once on Adam's PC.
**Since Godot 4.8 (v1.533) the depths are read rightly here at 2 samples too**, so the cloud shadows lie where they should (measured 28 Dec 2026: the place each dot was taken for, painted in
colours, was flat sea with 4.7.2 and the true island with 4.8). **Pictures of a 4.7.2 version beside a 4.8 one: take both at 4 samples**, or 10 to 30 % of the dots differ for this reason alone.

## A run in the cloud can hang as the game closes (seen 24 to 26 Dec 2026)
With the software card (llvmpipe) a game that has made all its pictures sometimes does not end, or ends with an abort (rc 134; v1.339 always). The pictures are good. Give every run a time limit and judge it by its pictures and
its own last line, not by the way it ended. Stop the `godot` process itself: its wrapper alone leaves it running.

## Two processors that write into one Dictionary at the same moment close the game (found 26 Dec 2026)
- `PlotField.height()` remembers every spot it is asked for in one Dictionary. `FootWays.steepest()` asked it from `Households._ask_ahead`, which works on all
  processors at once. From v1.394 to v1.430 the game could therefore close by itself, without a message, when lanes, piers or buildings changed. It was rare: once in about 60 long runs.
- Shown by a small script: 64 jobs that ask for remembered heights crash 8 times of 8, `height_afresh()` 0 of 8.
- Rule: a function that runs in a `WorkerThreadPool` group task reads only, or takes a `Mutex` for what it writes. Look at what it *calls*, too. `tests/foot_ways_test.gd` watches this one.
- Reading a data file the first time it is needed is writing as well: read it before the threads begin.
- Seen again on 31 Dec 2026 (v1.603): a list that is made when first asked for (`Households._kept.grid`) was first asked for by all processors at once, in a new town. v1.602 crashed in 11 of 11 runs of up to 60 tries each, v1.603 in none
  of 340 tries. Memory that was spoiled this way can also bring the game down a little later, in something harmless. `tests/side_by_side_test.gd` watches this one.

## When a graphics driver stops answering: how to read Godot's last lines (26 Dec 2026)
- Once, on Adam's PC, the screen went black while v1.433 showed an empty island, and Windows wrote that the NVIDIA driver had stopped responding (event 4101, the only one in its list). Short black flashes had been seen there
  before that day, also while the editor prepared pictures. So driver, cable, card or power supply come first; the cause is **not known**.
- `godot.log` then ends with "Last known breadcrumb" lines, **newest first**. Only the panels (UI), the sky's reflection and the last hand-over to the screen (BLIT) leave such a mark in Godot 4.7.2: **the island, the sea and
  the shadows leave none, so the list can neither blame nor clear them.** `--accurate-breadcrumbs` makes the order exact, for a run that is meant to catch it.
- Looked through for it: every loop in our shaders has a fixed end, and every count the game hands to them is held to the length of its list. Keep it so: no `while`, no count from the game without a limit.
- The game's own diary (`user://freeze_logs`) tells whether it slowed down first. Here it did not: 28 ms a picture, steady memory, then nothing.

## A person's movement kept as bones instead of finished points (Y9, a test, 26 Dec 2026)
- A baked movement (a picture that says where each point is at each moment) of one man for 9.5 s is 6.2 MB. The same movement as bones that turn, bent by the vertex shader, is **0.59 MB**: 52 bones of the figure, 32 extra for the shirt, 32 for the
  trousers and 8 recorded folds. 99 % of points within 11 mm, worst 43 mm. A blind judge could not tell them apart from 1.7 m.
- Bones of the figure alone are not enough: loose trousers stay up to 154 mm off. Extra bones for the clothes cost less memory than more folds. Fit the skin first and alone, then the clothes. Put the kept moments closer together where he is swift.
- Drawing one man took 8.5 ms in place of 6.5 with a processor standing in for a graphics card. **Not measured on a real card.** On in the game since v1.441 for the man who tosses the rope; start word `--pointtoss` for the old way; tool `tools/kit/people/bones/pack_bones.py`.

## Two traps when testing (28 Dec 2026, HI1 and TREE1)
- The sea's paint IS its `material_override` (`scripts/sea.gd`): a test that paints things grey must put back the material that was there, not `null`. Tests 010, 012 and 015 on Adam's PC did not, and timed a blank sea from halfway on.
- `lod_bias` 128 does not protect leaf cards from Godot's simplifying; only `generate_lods=false` in the model's `.import` file does.

## Leaves: stored once, and without Godot's simpler copies (28 Dec 2026, v1.524)
- **Godot's simpler copies take whole leaf cards off a tree**, because a card is only two triangles. It showed from about 300 m at High, 150 m at As now and 60 m at Low. This is the one exception to "do not build hand-made far copies": leaves get a copy of our own (every other card, 1.41 times as large).
- **A front and a back card can be stored once** and drawn from both sides (`cull_disabled` and `if (!FRONT_FACING) NORMAL = -NORMAL`): the same look for half the triangles.
- A mesh rebuilt with `add_surface_from_arrays` leaves Godot's own copies behind, so no import setting is needed.

## From Godot 4.7.2 to 4.8 (K6, measured 28 Dec 2026; the whole story: `docs/reports/godot-4.8.md`)
- No script had to change. The scripted game gives the same word on both, so the rules come out the same to the last number.
- **`.import` files:** the first import by 4.8 adds 1 to 3 lines to those of pictures and models (`compress/high_quality_mode`, `mipmaps/preserve_alpha_test_coverage`, `mipmaps/alpha_test_threshold`,
  `mesh_library/create_categories_from_hierarchy`), all "as before". A new picture or model imported by 4.7.2 lacks them: import once with 4.8 and commit what it adds. No `.uid` file changes.
- `project.godot` is not touched by `--import`. Opening the editor's window writes it anew, in its own order and without our comments; 4.7.2 does that as well. Throw such a change away.
- **The way back works:** 4.7.2 opens a folder that 4.8 has imported, imports nothing again, plays, and loads a town saved by 4.8 (tried without a window).
- Each engine draws the same view twice alike to the last dot (`--fixed-fps 60`, paused). Between the two, at 4 samples, 1 to 4 % of the dots differ by more than 8 of 255 and some 0.01 to 0.02 % by more than 24: the grain
  of ground, rock, quay and roofs.
- The rules take about 7 % less computing (3.34 to 3.09 ms a picture on the late save, five turns in the cloud). A picture drawn without a card takes as long as before.
- **Which engine runs what:** `tools/run/godot_pick.sh` stands in for the command `godot` and looks at `config/features` in `project.godot`: "4.7" gets 4.7.2, all else 4.8. So old beside new needs nothing special.

## Closing the game while a job waits in line (29 Dec 2026, v1.553)
- Closing the game while a low-priority `WorkerThreadPool` job (the default of `add_task`, and of `load_threaded_request`) still waits in line makes Godot 4.8 wait for ever. `exit_languages_threads` wakes
  each worker once; a worker counts as idle only if both lines are empty at that moment, and only about a third of the workers may take low-priority jobs, so the others go back to sleep uncounted.
- Before closing, add one last empty job and wait for it (`main.gd`). `tools/run/quit_check.sh late town270` closes the game in every way at six moments: v1.552 hung 9 times in 60, since then 0.
- **A camera with its middle set to one side (`set_frustum`): the sun's shadows seem to be laid out as if it looked straight ahead** (29 Dec 2026, WINDOW1, Forward+). A picture taken in strips had a dark triangle in the outer ones. Mended by making each strip's view as wide as the whole picture's diagonal.
- **Two games in the PC renderer without a graphics card do not fit in 16 GB** (29 Dec 2026): about 7 GB each with a late town. One after the other.

## What a picture costs the processor (FPS2, 29 Dec 2026; the whole story: `docs/reports/processor.md`)
- **Fewer things is not always quicker.** The engine already draws equal pieces (same mesh and same material) in one go. Many small wall pieces of houses packed into fewer, bigger things: half as many things, but draw calls went
  up from 3,281 to 4,281 and a far view took 7.3 ms in place of 6.1 (cloud). One mesh of all 12,899 wall pieces would take 300 to 500 MB of the card's memory.
- **Never read a `MultiMesh.buffer` back while the town is running.** Godot stops and waits for the card. Keep your own copy of the numbers.
- **Git on Windows changes the line ends of text files** (LF becomes CR LF). A mark worked out from a file's raw bytes (`FileAccess.get_md5`) is then another one on Adam's PC than in the cloud. Take the "\r" out first, as `kept_ways.gd` does (`words_mark`).
- **More cores do not help work that builds many small arrays and dictionaries in GDScript.** Finding ways on 2, 3, 4 or 6 cores at once went 0.8, 0.6, 0.9 and 0.9 times as fast (cloud, 4 cores). Pure sums over packed arrays do gain from a second core
  (`SeaTraffic._meets_all`).
- **Ask less often before computing faster.** The ways of 271 families asked about 101,603 bits of way, of which 7,185 were different.
- `FreezeLog.now()` reads the kernel's own count on Linux. On some rented machines that goes in steps of 4 ms: set `FreezeLog._linux = false` for finer numbers.

## With F5, a game cannot ask Godot to open it again (31 Dec 2026)
- `OS.set_restart_on_exit` does nothing when the game was started from Godot's own window (its documentation says so). Why: Godot opens the new game at the very end of closing, and its window stops the old one as soon as that no longer
  talks to it. Read in Godot's source (`main.cpp`, `editor_run.cpp`), and seen with a stand-in for that window.
- A process that the game starts itself while it still runs (`OS.create_process` in `_exit_tree`) lives on. `EngineDebugger.is_active()` says whether the game was started that way.
