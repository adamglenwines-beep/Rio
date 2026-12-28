extends RefCounted
## AS1 (28 Dec 2026): the potted plants in a town, from Adam's usual height (-far), nearer (-mid) and close up (-near), at the places where most of them stand; and what each view
## costs: triangles, draw calls, and with --time=<seconds> how long a picture takes. For comparing an older version, start that one with this very file.
##   --play --plotdraw --askplots --qa=res://tests/qa/plants_views.gd --qasave=late --out=<dir> [--spots=2] [--time=20] [--only=far,mid,near,swap-a,swap-b,creep-a,creep-b,creep-c] [--spot=2] [--sunny]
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


## How many of the plants near a place are seen from here (houses in between hide them), as a share.
static func seen(m, near: Array) -> float:
	m.cam.force_update_transform()
	return float(near.filter(func(q): return not m.field.house_between(q)).size()) / maxf(1.0, near.size())


## From which side and at which hour one sees most of a place's plants with the sun on them: [yaw, degrees down, hour].
static func best_view(m, P: Array, near: Array, dist: float, downs: Array) -> Array:
	var best := [-9.0, 0.0, 20.0, 11.0, 0.0]
	var yaw := rad_to_deg(atan2(P[2].x, P[2].z))
	var hours := {}
	for hour: float in [9.0, 11.0, 13.0, 15.0, 16.5]:
		m._set_time(hour)
		var d: Vector3 = m.sun.global_transform.basis.z.normalized()
		QA.look(m, P[1], rad_to_deg(atan2(d.x, d.z)), -rad_to_deg(asin(d.y)), 70.0)
		hours[hour] = seen(m, near) * maxf(0.0, d.dot(P[2]))
	var hour: float = hours.keys().reduce(func(a, b): return a if hours[a] >= hours[b] else b)
	for down: float in downs:
		for off: float in [0.0, 20.0, -20.0, 40.0, -40.0, 60.0, -60.0]:
			QA.look(m, P[1], yaw + off, -down, dist)
			var s := seen(m, near) + float(hours[hour]) - absf(off) * 0.002
			if s > best[0]:
				best = [s, yaw + off, down, hour, float(hours[hour])]
	return best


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
	QA.prep(m, 11.0)
	if m.get_node_or_null("IslandMarks"):
		m.get_node("IslandMarks").visible = false
	var out := QA.arg("out")
	var k := 0
	var all := tree.get_nodes_in_group("house_plants").filter(func(p): return p is Node3D and p.is_visible_in_tree())
	var list := []
	for P in places(tree, 12):
		var near := []
		for p: Node3D in all:
			if p.global_position.distance_to(P[1]) < 7.0 and p.global_transform.basis.z.dot(P[2]) > 0.7:
				near.append(p.global_position + p.global_transform.basis.z * 0.5 + Vector3(0, 0.2, 0))
		list.append([best_view(m, P, near, 26.0, [22.0, 32.0]), P, near])
	list.sort_custom(func(a, b): return a[0][0] * sqrt(a[2].size()) > b[0][0] * sqrt(b[2].size()))
	for L in list.slice(0, int(QA.arg("spots", "2"))):
		var P: Array = L[1]
		k += 1
		if QA.arg("spot") != "" and k != int(QA.arg("spot")):
			continue
		for v in [["far", 75.0, [42.0]], ["mid", 26.0, [22.0, 32.0]], ["near", 7.0, [8.0, 16.0]], ["swap-a", 23.0, [22.0]], ["swap-b", 28.0, [22.0]],
				["creep-a", 40.0, [30.0]], ["creep-b", 40.05, [30.0]], ["creep-c", 40.1, [30.0]]]:
			if not v[0] in QA.arg("only", "far,mid,near").split(","):
				continue
			var B := best_view(m, P, L[2], float(v[1]), v[2])
			m._set_time(float(B[3]))
			QA.look(m, P[1] + (P[2] as Vector3) * 0.3, B[1], -float(B[2]), float(v[1]), 42.0)
			# --sunny: the sun put by hand in front of the wall, a little to the side and 38 degrees up (not a real hour), the same for every version.
			if QA.has("sunny"):
				var w: Vector3 = (P[2] as Vector3).rotated(Vector3.UP, deg_to_rad(-30.0))
				var at := (w * cos(deg_to_rad(38.0)) + Vector3.UP * sin(deg_to_rad(38.0))).normalized()
				m.sun.look_at_from_position(m.sun.global_position, m.sun.global_position - at)
			if out != "":
				await QA.snap(m, "%s/%d-%s.png" % [out, k, v[0]])
			for i in 2:
				await tree.process_frame
			var line := "Plants: %d-%s: %d triangles, %d draw calls" % [k, v[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]
			if float(QA.arg("time", "0")) > 0.0:
				line += ", " + await time(tree, vp, float(QA.arg("time")))
			print(line + ", sun %.2f, hour %.1f" % [B[4], B[3]])
	print("Plants: views done")
	tree.quit()
