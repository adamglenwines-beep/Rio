extends RefCounted
## AS1 (28 Dec 2026): the potted plants in a town, from Adam's usual height (-far), nearer (-mid) and close up (-near), at the places where most of them stand; and what each view
## costs: triangles, draw calls, and with --time=<seconds> how long a picture takes. For comparing an older version, start that one with this very file.
##   --play --plotdraw --askplots --qa=res://tests/qa/plants_views.gd --qasave=late --out=<dir> [--spots=2] [--time=20] [--only=far,mid,near] [--hour=11]
const QA := preload("res://tests/qa/qa.gd")


## The n places with the most plants close together (told by the pieces themselves: the group "house_plants"), each with the wall most of them look out from.
static func places(tree: SceneTree, n: int) -> Array:
	var all := []
	for p in tree.get_nodes_in_group("house_plants"):
		var q := p as Node3D
		if q != null and q.is_visible_in_tree():
			all.append([q.global_position, q.global_transform.basis.z])
	var out := []
	while out.size() < n and not all.is_empty():
		var best := [0.0, Vector3.ZERO, Vector3.BACK]
		for i in range(0, all.size(), maxi(1, all.size() / 400)):
			var a = all[i]
			var sum := 0.0
			for b in all:
				var d := (a[0] as Vector3).distance_to(b[0])
				if d < 14.0 and (a[1] as Vector3).dot(b[1]) > 0.7:
					sum += 1.0 - d / 14.0
			if sum > best[0] and not out.any(func(o): return (o[1] as Vector3).distance_to(a[0]) < 40.0):
				best = [sum, a[0], a[1]]
		if best[0] == 0.0:
			break
		out.append(best)
	return out


static func time(tree: SceneTree, vp: Viewport, secs: float) -> String:
	var rid := vp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for i in 10:
		await tree.process_frame
	var ms := []
	var gpu := []
	var t0 := Time.get_ticks_usec()
	var t := t0
	while Time.get_ticks_usec() - t0 < int(secs * 1000000.0) or ms.size() < 5:
		await tree.process_frame
		var u := Time.get_ticks_usec()
		ms.append((u - t) / 1000.0)
		t = u
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
	ms.sort()
	gpu.sort()
	return "%d pictures, a usual one %.2f ms, the graphics card's share %.2f ms (best quarter %.2f and %.2f)" % [ms.size(), ms[ms.size() / 2], gpu[gpu.size() / 2], ms[ms.size() / 4], gpu[gpu.size() / 4]]


func run(m) -> void:
	var tree: SceneTree = m.get_tree()
	var vp: Viewport = m.get_viewport()
	vp.disable_3d = true
	for i in 12:
		await tree.process_frame
	m.field.finish_steps()
	vp.disable_3d = false
	QA.prep(m, float(QA.arg("hour", "11")))
	if m.get_node_or_null("IslandMarks"):
		m.get_node("IslandMarks").visible = false
	var out := QA.arg("out")
	var k := 0
	for P in places(tree, int(QA.arg("spots", "2"))):
		k += 1
		var yaw := rad_to_deg(atan2(P[2].x, P[2].z))
		for v in [["far", 75.0, 42.0, 20.0], ["mid", 26.0, 30.0, 14.0], ["near", 8.0, 14.0, 10.0]]:
			if not v[0] in QA.arg("only", "far,mid,near").split(","):
				continue
			QA.look(m, P[1] + (P[2] as Vector3) * 0.3, yaw + float(v[3]), -float(v[2]), float(v[1]), 42.0)
			if out != "":
				await QA.snap(m, "%s/%d-%s.png" % [out, k, v[0]])
			for i in 2:
				await tree.process_frame
			var line := "Plants: %d-%s: %d triangles, %d draw calls" % [k, v[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]
			if float(QA.arg("time", "0")) > 0.0:
				line += ", " + await time(tree, vp, float(QA.arg("time")))
			print(line)
	print("Plants: views done")
	tree.quit()
