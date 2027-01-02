# Measured facts about Godot: Models, pictures, materials, shaders and movement

A part of `claude/engine-facts.md`, moved here word for word on 3 January 2027 (ARCH2). That page is the index. A new fact: its section at the end of the file that fits, and a line in the index.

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

## A person's movement kept as bones instead of finished points (Y9, a test, 26 Dec 2026)
- A baked movement (a picture that says where each point is at each moment) of one man for 9.5 s is 6.2 MB. The same movement as bones that turn, bent by the vertex shader, is **0.59 MB**: 52 bones of the figure, 32 extra for the shirt, 32 for the
  trousers and 8 recorded folds. 99 % of points within 11 mm, worst 43 mm. A blind judge could not tell them apart from 1.7 m.
- Bones of the figure alone are not enough: loose trousers stay up to 154 mm off. Extra bones for the clothes cost less memory than more folds. Fit the skin first and alone, then the clothes. Put the kept moments closer together where he is swift.
- Drawing one man took 8.5 ms in place of 6.5 with a processor standing in for a graphics card. **Not measured on a real card.** On in the game since v1.441 for the man who tosses the rope; start word `--pointtoss` for the old way; tool `tools/kit/people/bones/pack_bones.py`.

## Leaves: stored once, and without Godot's simpler copies (28 Dec 2026, v1.524)
- **Godot's simpler copies take whole leaf cards off a tree**, because a card is only two triangles. It showed from about 300 m at High, 150 m at As now and 60 m at Low. This is the one exception to "do not build hand-made far copies": leaves get a copy of our own (every other card, 1.41 times as large).
- **A front and a back card can be stored once** and drawn from both sides (`cull_disabled` and `if (!FRONT_FACING) NORMAL = -NORMAL`): the same look for half the triangles.
- A mesh rebuilt with `add_surface_from_arrays` leaves Godot's own copies behind, so no import setting is needed.
