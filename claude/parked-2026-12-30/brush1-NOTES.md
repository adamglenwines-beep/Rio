# BRUSH1 notes
- Plan: baked picture (tools/textures/brush_marks.py) RG = slopes, B = lime thickness; 2 looks (house's own two directions), mixed by noise already read. Include shaders/brush.gdshaderinc, global uniform brush_k + brush_tex, data/brush.json, Look.hand(). Switch in Test tools.
- Savings in plaster.gdshader: brick picture only read where plaster is gone; painted walls worked out once (first pass near too), no change in picture.
- weathered_plaster.gdshader (chapel...) gets the same include.
- 1st version pictures a1..a3 (good; too faint on rich houses), 2nd version = fresh .9 worn 1.45 fade .03-.06 (b1..b4 on their way). No third version.
- same.sh (same.out/log): old v1.575 against new without marks: must be equal. Mean light of walls unchanged (a: at most 0.2 of 255).
- Local bench: bench.gd, creep.gd (GL). Rule test tests/brush_test.gd 2015 ok. PC test: pc/brush_test.gd (days -26).
- Left: docs (DESIGN, guide), readme/brush1.md, pictures sheets, farbare, check words, PC test --short run.
- b1 pictures in (town270, good), b2 (late) on its way; c1 church, c3 row of pictures, c4 creep (b3/b4 died: silent). farbare started 01:34 on the state before "churches keep own paint": repeat tests+redraw after.
- same.sh done: painted walls dot for dot equal with marks off; only brick patches differ by a few levels in single dots.
- sheet.py makes sheets. Honest: usual height shows next to nothing.
- Sheets made in docs/progress. Compared with the picture he liked (private/brush1/compare-brush1.jpg): ours is smoother, broader, longer strokes; his shorter, finer, grainier. Two versions used up: say so, offer house.size smaller / shorter strokes in the tool.
- farbare all PASS (words as expected) except clean start: mended (weathering _mats in KEPT), part.sh repeats it. Waiting: c1 church, c3 row, c4 creep.
- c1 church strip was 3% darker than old: light model (burley) mended, c5 checks it. c3/c4 died silent: resent as c6 (row) c7 (creep) with QUIET=1200. part = clean start + 224 tests again.
- 04:10 UTC after the pause: merged godot-v1 (b528463e, v1.580). c5: rustic church same as old now (197.2/169.8/128.5). part: 224/224, clean start 0 left. c6/c7 only died because the first picture takes over 300 s in silence: again as c8/c9 with QUIET=1200. farbare again on merged = full2.out; new words expected 3b7d28ba09a16b5a5573883a8773b4c5 / ed2148b1b5233d36496f83ec2c61a690.

## For COLOUR1 and PAINT1 (built on this shader)
- The house colour is one number per wall material: `tint` in godot/shaders/plaster.gdshader (raw colour; `limewash()` mutes and shades it, so the wall never shows exactly the number). Set in main.gd `_house_wall_mat` and `_extra_one` from `spec.tint`. BRUSH1 did not touch it: COLOUR1 only needs data/trades.json, PAINT1 only new `spec.tint` / `set_shader_parameter("tint", ...)`.
- The marks come AFTER the colour: they multiply it by a factor whose mean is 1 (`br.z`) and lean the wall (NORMAL). So a new colour keeps its marks, and its mean brightness is the shader's own. Compare colours with the marks off (`--nobrush`, or Test tools, Look, Brush marks) to be free of them.
- The hand comes from the house's seed and wear only (scripts/brush.gd `Brush.paint(material, seed, wear)`), never from the colour: repainting does not change the strokes. A new wall material needs that call, or it has no marks (strength 0 is the default).
- For a "fresh paint" look: call Brush.paint again with a lower wear. Numbers: data/brush.json.
- Very pale colours: lightness of the thick lime (`lighter` 0.32) can wash out near white in full sun; look at the palest colour of the study at noon.
- `ground_tint` / `ground_h` (a ground floor in another colour) works with the marks as it is.
- Placed buildings (chapel, churches, boatyard ...) take their colour from the model's material (weathering.gd), not from trades.json.
- c8/c9 measured (row in brush1-moving.jpg; at 34 m the marks follow the wall, correlation .8; at 46 m they are +-1 of 255). Merged v1.583: checks again = full3.out.
