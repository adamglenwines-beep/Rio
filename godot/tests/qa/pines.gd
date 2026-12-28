extends RefCounted
## TREE1 (28 Dec 2026): the stone pines with the old needles, those of round 1 and the new ones, in turns in one and the same game: pictures from Adam's usual height, close by and far off, and what each
## view costs (triangles, draw calls, with --time=<seconds> how long a picture takes; "turn 1, turn 2 ..." so that the machine's own ups and downs can be seen).
##   --play --plotdraw --askplots --qa=res://tests/qa/pines.gd --qasave=late [--out=<dir>] [--time=20] [--turns=3] [--only=usual,mid,close,far]
const QA := preload("res://tests/qa/qa.gd")
const PV := preload("res://tests/qa/plants_views.gd")


## Every pine that stands: [spot, size].
static func pines(tr: IslandTrees) -> Array:
	var out := []
	for b in tr._all():
		if b.kind != "stone_pine":
			continue
		for i in b.at.size():
			if (b.mms[0] as MultiMesh).get_instance_transform(i).origin.y > -40.0:
				out.append([b.at[i], b.size[i]])
	return out


func run(m) -> void:
	var tree: SceneTree = m.get_tree()
	var vp: Viewport = m.get_viewport()
	vp.disable_3d = true
	for i in 12:
		await tree.process_frame
	m.field.finish_steps()
	vp.disable_3d = false
	await measure(m, float(QA.arg("time", "0")), int(QA.arg("turns", "1")), QA.arg("out"))
	print("Pines: views done")
	tree.quit()


## The views, one after the other. The test on Adam's PC (pc_test.gd) calls this too: await load("res://tests/qa/pines.gd").new().measure(m, 8.0, 2)
func measure(m, secs: float, turns: int, out := "") -> void:
	var tree: SceneTree = m.get_tree()
	var vp: Viewport = m.get_viewport()
	QA.prep(m, 11.0)
	if m.get_node_or_null("IslandMarks"):
		m.get_node("IslandMarks").visible = false
	var tr: IslandTrees = m.field.trees
	var was := IslandTrees.pine_look
	var all := pines(tr)
	var best := [-1, Vector2.ZERO]                              # the pine with the most others round it
	var alone := [-1.0, Vector2.ZERO]                           # and the one that stands freest on its wood's edge
	for a in all:
		var n: int = all.filter(func(b): return (a[0] as Vector2).distance_to(b[0]) < 40.0).size()
		if n > best[0]:
			best = [n, a[0]]
	for a in all:
		if (a[0] as Vector2).distance_to(best[1]) < 80.0:
			var d: float = all.reduce(func(s, b): return minf(s, 99.0 if b[0] == a[0] else (a[0] as Vector2).distance_to(b[0])), 99.0)
			if minf(d, 14.0) * float(a[1]) > alone[0]:
				alone = [minf(d, 14.0) * float(a[1]), a[0]]
	print("Pines: %d stand, %d within 40 m of the thickest place" % [all.size(), best[0]])
	var s: Vector3 = m.sun.global_transform.basis.z
	var yaw := rad_to_deg(atan2(s.x, s.z)) + 55.0
	for v in [["usual", best[1], 150.0, -45.0], ["mid", best[1], 60.0, -35.0], ["close", alone[1], 24.0, -14.0], ["far", best[1], 380.0, -35.0]]:
		if not v[0] in QA.arg("only", "usual,mid,close,far").split(","):
			continue
		var p: Vector2 = v[1]
		QA.look(m, Vector3(p.x, m.field.height(p.x, p.y) + 6.0, p.y), yaw, v[3], v[2], 42.0)
		if out != "":
			await QA.snap(m, "%s/%s-first.png" % [out, v[0]])           # (thrown away: the grass of this place has to be made first)
		for turn in turns:
			for look in [0, 1, 2]:
				tr.set_pine(look)
				if out != "" and turn == 0:
					await QA.snap(m, "%s/%s-%s.png" % [out, v[0], ["old", "round1", "new"][look]])
				for i in 3:
					await tree.process_frame
				var line := "Pines: %s, %s, turn %d: %d triangles, %d draw calls" % [v[0], ["old", "round1", "new"][look], turn + 1, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]
				if secs > 0.0:
					line += ", " + await PV.time(tree, vp, secs)
				print(line)
	tr.set_pine(was)
