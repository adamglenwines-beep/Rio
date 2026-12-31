# LIGHT2 step 1 (timing only), 29 Dec 15:45 UTC
- Way: no game file is changed. Test script godot/tests/qa/light_map.gd makes a second copy of each main shader (as surfaces.gd did) with the reading at the end of fragment(): IRRADIANCE (Godot 4.4+: takes the place of the ambient light, scene_forward_clustered.glsl 1766).
- days -22. Copy for his PC: pc-tests/lightmap_test.gd; pc_test.gd needs -22 in its list.
- 16:20: committed 706906af, joined a0fb9824, rule tests ok. pc-tests/: lightmap_test.gd (copy) + lay_down.py (makes pc_test.gd know -22). request.json (late) + request-town270.json, on v1.553's commit (ready on his PC through 069/070).
- Runs on GitHub: t1/t2 (first try; 3 shaders failed on names at/up: mended with lm_ names), t1p (--plain: copies without the reading give 0.00 % other dots, and the test says NOT READ, as it should), t3 (late, mended), u1 (long way, v1.553, 320x180), u2 (town270, v1.553).
- 16:56: final script committed; u6 = last run of the final file.
# STEP 2 (began 29 Dec 22:35 UTC), helper no. 2. Plan of the build:
- scripts/shade_map.gd (class ShadeMap, node under main), shaders/shade_map_look.glsl + shade_map_work.glsl, data/shade_map.json, button in Test tools, Look (put in by light_sliders.gd), start word --shademap. main.gd _corner_shade asks ShadeMap.corners_left().
- All on the card: small views from above in tiles (as BookEye), depth -> height picture; compute in slices -> 3D texture; shaders get it as RUN-TIME COPIES (RenderingServer.material_set_shader on the material's RID: works for StandardMaterial3D too), so off = nothing touched.
- Fill and bounce lights: light_cull_mask only the sea's layer while on (forward+ checks the mask per thing); everywhere else they are said in the copy's IRRADIANCE (outside the box, at dusk, while fading = as today).
- light/data numbers from env/sun/fill/bounce every frame, so light.json (LIGHT3) can be anything.
- Godot source: light2/gd/ (4.8-stable). Delete at the end.
- 30 Dec 00:30: numbers now sky 1.1, sun 1.6, even 0.28. Mended: the far roofs (layer THIN) were not seen in a big town -> bit TOP; crowns of trees vanished when their layer changed (Godot forgets the near/far state) -> _set_layers. Picture runs i8 i12 i16 (late), j0 (town270), i0 (arch), w3 (ways). farbare running: full.out.
- PC: pc-tests/shademap_test.gd + lay_down.py (days -24), request-map.json, request-map-town270.json (version to fill in). t1 = its trial run, all as expected.
- 30 Dec 01:10: DONE. farbare all passed (full.out). Off again: only the moored boat differs (k0/x-usual-12-apart.jpg). Sheets light2-1..5, tries sheet. Not pushed.
## The first switch-on (30 Dec, branch wt-light2b; wt-light2b-threads = + one line in project.godot)
- Stops: a new shader used at once waits for its whole translation. Now made ahead (shade_map.gd _cook, numbers "ahead"). Shader.code does nothing until get_rid(). Its 8 parts fill Godot's helper pool; everything per picture that needs a helper then waits: twelve helpers.
- "land"/again 144-294 ms: probably the global texture sm_map changing for all 329 materials at once; now the box is made before anything is given out. Not timed on Adam's PC.
- Left: one picture at "given out" waits for 2 programs (cloud 2.7 s, his unknown): among gull.gdshader and the plain twin; not found.
