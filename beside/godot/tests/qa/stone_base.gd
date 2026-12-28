extends RefCounted
## N25 (28 Dec 2026): the stone base under a building on a slope is there with no tool in hand (it went with the spring rings' map layer).
## A small mule stable on a slope in a new town. --play --qa=res://tests/qa/stone_base.gd (headless will do); --out=<dir>: a picture of it;
## --cost (with --qasave=<slot>): draw calls and triangles of a late town with and without the stonework.
const QA := preload("res://tests/qa/qa.gd")

func run(m) -> void:
	var f = m.field
	var out := QA.arg("out", "")
	if QA.has("cost"):
		await _cost(m, f)
		return
	f.set_tool("select")
	f.new_game()
	f.place_service("fountain", Vector2(66, -66))
	Towns.book(0).purse = 5000
	for k in ["stone", "wood", "lime"]:
		Towns.book(0).stock[k] = 500
	f.refresh()
	f.finish_steps()
	var half := Vector2(2.35, 2.8)
	var best := Vector2.ZERO
	var drop := 0.0
	for ix in range(-25, 26):
		for iz in range(-25, 26):
			var p := Vector2(66, -66) + Vector2(ix, iz) * 2.0
			var lo := INF
			var hi := -INF
			for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2.ZERO]:
				var h := PlotField.height(p.x + c.x * half.x, p.y + c.y * half.y)
				lo = minf(lo, h)
				hi = maxf(hi, h)
			if hi - lo > drop and hi - lo < 2.6 and lo > 3.0 and f.place_service("small_mule_stable", p, true, true) == "":
				drop = hi - lo
				best = p
	print("QA spot %s drop %.2f: %s" % [best, drop, f.place_service("small_mule_stable", best, true)])
	f.refresh()
	f.finish_steps()
	f.set_tool("select")
	for i in 30:
		await m.get_tree().process_frame
	var s: Dictionary = f.services[-1]
	var mesh: Mesh = f.stonework_mi.mesh
	var foot := float(s.get("base_low", s.y))
	var box := mesh.get_aabb() if mesh else AABB()
	var ok: bool = s.kind == "small_mule_stable" and float(s.y) - foot > 1.0 and not f.springs_mi.visible and f.stonework_mi.is_visible_in_tree() 		and box.position.y < foot and box.has_point(Vector3(s.at.x, float(s.y) - 1.0, s.at.y))
	print("QA stone base: %s (floor %.2f, low side %.2f, stonework %s)" % ["ok" if ok else "FAILED", float(s.y), foot, box])
	if out == "":
		m.get_tree().quit(0 if ok else 1)
		return
	QA.prep(m, 11.0)
	# the lowest ground at the building's edge: that is where to look from
	var low := Vector2.ZERO
	var ly := INF
	for k in 16:
		var d := Vector2.from_angle(TAU * k / 16.0)
		var h := PlotField.height(best.x + d.x * 4.0, best.y + d.y * 4.0)
		if h < ly:
			ly = h
			low = d
	QA.look(m, Vector3(best.x, float(s.y) - 0.8, best.y), rad_to_deg(atan2(low.x, low.y)) + 35.0, -12.0, 17.0)
	await QA.snap(m, out + "/stable.jpg", 5)
	m.get_tree().quit(0 if ok else 1)


## One late town, the same view, with and without the stonework: draw calls and triangles.
func _cost(m, f) -> void:
	QA.prep(m, 11.0)
	f.set_tool("select")
	print("QA cost: loaded")
	for i in 3:
		await m.get_tree().process_frame
	for v in [["wide", Vector3(70, 6, -72), -34.0, 150.0], ["near", Vector3(66, 8, -66), -28.0, 40.0]]:
		QA.look(m, v[1], 40.0, v[2], v[3])
		for on in [false, true]:
			f.stonework_mi.visible = on
			for i in 4:
				await m.get_tree().process_frame
			await RenderingServer.frame_post_draw
			print("QA cost %s stonework %s: %d draw calls, %d triangles" % [v[0], on, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	var t := 0
	for i in f.stonework_mi.mesh.get_surface_count():
		t += f.stonework_mi.mesh.surface_get_array_len(i) / 3
	print("QA cost stonework mesh: %d surfaces, %d triangles" % [f.stonework_mi.mesh.get_surface_count(), t])
	m.get_tree().quit()
