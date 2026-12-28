extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
const SF := preload("res://tests/qa/soft_foot.gd")       # (its views of single walls can be asked for here too)
## Y3 (26 Dec 2026): the foot of the houses and the ends of the paving. --find: walls with paving before them that ends in open earth close by (headless).
## --out=DIR --only=a,b [--hours=11.5] [--samples=4] [--tag=new] [--bare]: pictures of the places in VIEWS; also --view=name,x,z,yaw,pitch,dist (a spot on the ground).

## name: x, z, yaw, pitch, distance
const VIEWS := {
	"street": [525.0, 101.4, -22, -42, 12.0], "street2": [531.0, 101.3, 25, -36, 8.0], "end": [538.0, 103.6, -12, -42, 10.0], "bare": [91.4, 21.6, 112, -42, 11.0],
	"east": [94.6, -36.5, 125, -40, 11.0], "street40": [525.0, 102.0, -25, -40, 40.0], "street100": [525.0, 102.0, -25, -45, 110.0], "low": [531.0, 101.6, 60, -12, 6.0],
	# places where a lane's paving really ends in open ground in the late save as it is (--find: "drawn edge"); for the first use --walls=0.16
	"real": [503.0, 101.0, 60, -50, 9.0], "real_low": [505.0, 100.8, -120, -30, 6.0], "north": [47.0, -82.5, 47, -50, 9.0], "north2": [51.5, -77.5, -43, -45, 10.0], "west": [88.2, 28.5, 90, -48, 10.0], "west_low": [88.0, 27.0, 170, -14, 5.0], "west2": [88.2, 28.5, -90, -48, 10.0],
}


func run(m) -> void:
	var f = m.field
	for i in 10:
		await m.get_tree().process_frame
	if QA.has("paint") or QA.arg("paint") != "":                                      # every house painted (the row in the sun by a lane with open earth beside it is of bare stone in the late save)
		for h in f.plots.houses:
			if h.kind != "annex" and not h.has("cottage") and h.m.x > 480.0:
				var id: String = f.house_id(h)
				LaneStone.cfg.wall_from = float(QA.arg("walls", "0.36"))                # (the lane there lies a hand over the ground and would get a low wall with caps: his street has none)
				f.households.house_levels[id] = int(QA.arg("paint", "2"))
		f.refresh()
		for i in 60:
			await m.get_tree().process_frame
	if QA.has("find"):
		_find(m, f)
	if QA.arg("out") != "":
		await _shots(m, f)
	m.get_tree().quit()


func _find(m, f) -> void:
	m._set_time(11.5)
	var sun := Vector3.ZERO
	for l in m.find_children("*", "DirectionalLight3D", true, false):
		if l.visible and sun == Vector3.ZERO:
			sun = l.global_transform.basis.z
	print("QA sun ", sun)
	for isle in f.marks.by:                                  # the pieces of paving before houses that end at open earth
		var M: Dictionary = f.marks.by[isle]
		var beside: Dictionary = f._beside_lanes(true, M)
		var met: Dictionary = f._met_edges(M.wedges)
		for w in M.wedges:
			var open: PackedByteArray = f._open_edges(w, beside, met, f.quays().standing())
			if not open.is_empty():
				print("QA open %s of %.1f,%.1f %.1f,%.1f %.1f,%.1f %.1f,%.1f look %d" % [open, w[0].x, w[0].y, w[1].x, w[1].y, w[2].x, w[2].y, w[3].x, w[3].y, f.soft_foot._look_at(w[0])])
	var seen := {}                                          # where a lane's own paving ends at open ground, as drawn: every 5 m, with how high it stands over the ground
	for n in m.find_children("*", "MeshInstance3D", true, false):
		if n.mesh == null or not n.mesh is ArrayMesh:
			continue
		for q in n.mesh.get_surface_count():
			var mt = n.mesh.surface_get_material(q)
			if mt == null:
				mt = n.get_active_material(q)
			if not mt is ShaderMaterial or float(mt.get_shader_parameter("sandy") if mt.get_shader_parameter("sandy") != null else 0.0) < 0.5:
				continue
			var A: Array = n.mesh.surface_get_arrays(q)
			for i in A[Mesh.ARRAY_VERTEX].size():
				if A[Mesh.ARRAY_TEX_UV][i].x > 1.3:
					var v: Vector3 = n.global_transform * (A[Mesh.ARRAY_VERTEX][i] as Vector3)
					var k := Vector2i(int(v.x / 5.0), int(v.z / 5.0))
					var st: float = (1.0 - A[Mesh.ARRAY_COLOR][i].g) * 0.4
					if not seen.has(k):
						seen[k] = [v, st, st, 0, f.soft_foot._look_at(Vector2(v.x, v.z))]
					seen[k][1] = minf(seen[k][1], st)
					seen[k][2] = maxf(seen[k][2], st)
					seen[k][3] += 1
	for k in seen:
		print("QA drawn edge %.1f,%.1f step %.2f to %.2f, %d corners, look %d" % [seen[k][0].x, seen[k][0].z, seen[k][1], seen[k][2], seen[k][3], seen[k][4]])
	for h in f.plots.houses:
		if h.has("cottage"):
			continue
		for i in (h.local as Array).size():
			var w: Dictionary = f._wall(h, i)
			if w.len < 2.0 or w.face == "party":
				continue
			var lit := (w.out as Vector2).normalized().dot(Vector2(sun.x, sun.z))
			var kinds := ""
			var edge := 99.0
			var n := int(w.len)
			for k in n + 1:
				var p: Vector2 = (w.p as Vector2).lerp(w.q, clampf(float(k) / n, 0.05, 0.95)) + (w.out as Vector2) * 0.45
				var s: Array = f.soft_foot.spot(p)
				kinds += str(s[0]).left(1) if s[0] != "" else "-"
				if s[0] == "paved":
					for q in range(1, 14):
						var g: Array = f.soft_foot.spot(p + (w.out as Vector2) * q * 0.4)
						if g[0] != "paved":
							if g[0] == "earth" and f.soft_foot.spot(p + (w.out as Vector2) * (q * 0.4 + 1.5))[0] == "earth":
								edge = minf(edge, q * 0.4)
							break
			if edge < 9.0 or ("p" in kinds and "e" in kinds):
				print("QA F %s l%d %.1f,%.1f wall %d %s len %.1f lit %.2f yaw %.0f edge %.1f %s mid %.1f,%.1f %s" % [h.use, int(h.level), h.m.x, h.m.y, i, w.face, w.len, lit, rad_to_deg(atan2(w.out.x, w.out.y)), edge, kinds,
					(w.p.x + w.q.x) * 0.5, (w.p.y + w.q.y) * 0.5, "bare" if f.house_bare(h) else "painted"])


func _shots(m, f) -> void:
	if QA.arg("samples", "4") == "4":
		m.get_viewport().msaa_3d = Viewport.MSAA_4X
	var views := VIEWS.duplicate()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--view="):
			var v := a.trim_prefix("--view=").split(",")
			views[v[0]] = [float(v[1]), float(v[2]), float(v[3]), float(v[4]), float(v[5])]
	var only := QA.arg("only")
	var first := true
	for hour in QA.arg("hours", "11.5").split(","):
		if first:
			QA.prep(m, float(hour))
		first = false
		m._set_time(float(hour))
		var at: Array = f.soft_foot.cfg.bare.at                # (KA1: --bare: every place without and with the foot of the bare stone houses)
		for tag in (["old", "new"] if QA.has("bare") else [QA.arg("tag", "new")]):
			if QA.has("bare"):
				f.soft_foot.cfg.bare.at = [] if tag == "old" else at
				f._feet_sig = 0
				await f._draw_house_feet()
			for v in (only.split(",") if only != "" else views.keys()):
				var W: Array = views.get(v, [])
				if W.is_empty():
					SF.new()._go(m, f, v)
				else:
					QA.look(m, Vector3(W[0], PlotField.height(W[0], W[1]) + 0.5, W[1]), W[2], W[3], W[4])
				await QA.snap(m, "%s/%s-%s-%s.jpg" % [QA.arg("out"), v, hour, tag], 6)
				print("QA picture %s %s %s" % [v, hour, tag])
		f.soft_foot.cfg.bare.at = at
	print("QA paving edge: done")
