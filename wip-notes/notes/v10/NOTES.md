# V10 notes (soft foot of painted houses)
- Code: godot/scripts/soft_foot.gd, shaders/soft_foot.gdshader, data/soft_foot.json; field_drawing.gd _draw_house_feet / _earth_foot; switch "softfoot" (data/stone_run.json), --oldfoot = old way.
- QA: tests/qa/soft_foot.gd (--info, --time, --out= --how=old,new --hours= --only= --paint). Wrappers here: hl.sh LOG args (headless), pc.sh NAME args (PC renderer on GitHub, 7 min), pictures land in v10/NAME.
- Looked first: most painted houses stand on a stone foot (plinth or base), plaster meets the ground only at poor and rich houses.
- Headless times 1st try: whole feet from nothing old 17 ms new 95 ms (whole redraw 725 -> 800): too dear, make _part cheaper. One house changed: 14 -> 4 ms.
- Faults found in pictures and mended: cut edges at corners with a step in the ground; strips not reaching round a leaning base; a tinted pane hanging in a gate (dirt was only worked out every 0.8 m: now also at both edges of each opening); soil under rounded ground (a middle row of points); dirt floating off a sloping corner; a cut end where a neighbour turns away.
- Cost: old commit against new, GitHub, six turns each: from nothing 668.7 -> 693.9 ms (+3.8%). Was +6 to 7% before: nearest_sample (plots.gd) fetches a lane's points once (67 -> 39 ms for 5967 spots, same answers); LaneStone.Foot.along asks each height once and builds its mesh at once (same picture, same hash).
- marks.gd on light.gd ends with rc 134 (abort on closing) before V10 too (tried twice each); on the whole game it says 69 differences in services_node before V10 too.
