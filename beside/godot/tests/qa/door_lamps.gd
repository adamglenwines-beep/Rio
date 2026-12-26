extends RefCounted
## U3: the lamps beside house doors light the ground at night. Counts them, takes pictures with the light and without it, and times both.
##   godot --path godot ... -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/door_lamps.gd --out=DIR [--hours=21.5] [--time=8]
## Without a window it only counts: every lamp by a door has its light, and none has lost its house.
const QA := preload("res://tests/qa/qa.gd")


func run(m) -> void:
	var f = m.field
	QA.prep(m, 21.5)
	f.set_tool("select")
	for i in 3:
		await m.get_tree().process_frame
	var lamps := 0
	var bare := 0
	var spots := []
	for key in f.house_nodes:
		var n: Node3D = f.house_nodes[key]
		for w in n.find_children("Wall*", "Node3D", true, false):
			for c in w.get_children():
				if str(c.name).begins_with("DoorLight"):
					lamps += 1
					var p: Vector3 = (c as Node3D).global_position
					var ground: float = f.walk_y(Vector2(p.x, p.z)) if f.has_method("walk_y") else PlotField.height(p.x, p.z)
					spots.append([p, p.y - ground, w.global_transform.basis.z])
					if not (c as OmniLight3D).visible:
						bare += 1
	var lit: int = m.get_tree().get_nodes_in_group(DoorLamps.GROUP).size()
	var heights: Array = spots.map(func(s): return snappedf(s[1], 0.1))
	heights.sort()
	print("DOORLAMPS %d houses, %d lamps by their doors, %d lights in the scene, %d not lit at half past nine, over the ground from %s to %s m" % [f.house_nodes.size(), lamps, lit, bare, str(heights[0]) if not heights.is_empty() else "-", str(heights[-1]) if not heights.is_empty() else "-"])
	# the rock of the other islands has a light of its own by day only (main.gd _rock_fill): it glowed at night
	var at_night := float(m.field_mat.get_shader_parameter("rock_fill_other"))
	var on_cliffs: Array = Cliffs.mats.values().map(func(c): return float(c.get_shader_parameter("rock_fill_other")) if c.get_shader_parameter("rock_fill_other") != null else 0.0)
	m._set_time(12.0)
	var at_noon := float(m.field_mat.get_shader_parameter("rock_fill_other"))
	m._set_time(21.5)
	print("DOORLAMPS the other islands' rock: a light of its own of %.2f at noon, %.2f at half past nine at night, on the cliffs %s" % [at_noon, at_night, str(on_cliffs)])
	var dark := at_noon > 0.1 and at_night < 0.001 and on_cliffs.all(func(v): return v < 0.001)
	print("DOORLAMPS ", "PASS" if lamps > 0 and lit == lamps and bare == 0 and dark else "FAIL")
	if DisplayServer.get_name() == "headless" or spots.is_empty():
		m.get_tree().quit()
		return
	Engine.time_scale = 0.0
	# where most lamps stand together
	var best := 0
	var most := -1
	for i in spots.size():
		var k := 0
		for s in spots:
			k += 1 if (s[0] as Vector3).distance_to(spots[i][0]) < 22.0 else 0
		if k > most:
			most = k
			best = i
	var at: Vector3 = spots[best][0]
	var out_of: Vector3 = spots[best][2]
	var yaw := rad_to_deg(atan2(out_of.x, out_of.z))
	print("DOORLAMPS most together: %d within 22 m of (%.1f, %.1f)" % [most, at.x, at.z])
	var near := _open(f, spots, [12.0, 9.0], [-20.0, -28.0], 14.0)      # (a lane with a clear view of its lamps, not one seen through a wall)
	var mid := _open(f, spots, [40.0], [-34.0, -42.0], 30.0)
	var far := _open(f, spots, [130.0], [-30.0, -38.0], 70.0)           # (from the side most of the doors face)
	var views := [["close", at - Vector3(0, 1.4, 0), yaw + 28.0, -14.0, 9.0], ["40m", at, yaw + 20.0, -34.0, 40.0], ["130m", at, yaw + 10.0, -42.0, 130.0]]
	if not near.is_empty():
		views[0] = ["close"] + near
	if not mid.is_empty():
		views[1] = ["40m"] + mid
	if not far.is_empty():
		views[2] = ["130m"] + far
	if QA.arg("only") != "":                                            # --only=130m: just that view
		views = views.filter(func(v): return v[0] == QA.arg("only"))
	for v in views:
		print("DOORLAMPS view ", v)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--view="):                            # name,x,z,yaw,pitch,dist
			var p: PackedStringArray = a.trim_prefix("--view=").split(",")
			views.append([p[0], Vector3(float(p[1]), PlotField.height(float(p[1]), float(p[2])) + 1.0, float(p[2])), float(p[3]), float(p[4]), float(p[5])])
	for h in QA.arg("hours", "21.5").split(","):
		m._set_time(float(h))
		for v in views:
			QA.look(m, v[1], v[2], v[3], v[4])
			for with in [false, true]:
				DoorLamps.on = with
				DoorLamps.light(m.get_tree(), DoorLamps.lit, true)
				await QA.snap(m, "%s/%s-%s-%s.jpg" % [QA.arg("out", "user://"), v[0], h.replace(".", ""), "new" if with else "old"], 6)
				print("DOORLAMPS picture ", v[0], " ", h, " ", with)
			for t in QA.arg("tries").split(",", false):             # --tries=0.6/5.5/1.3,...: other numbers side by side (energy/range/attenuation)
				var n: PackedStringArray = t.split("/")
				DoorLamps.cfg.energy = float(n[0])
				for l in m.get_tree().get_nodes_in_group(DoorLamps.GROUP):
					l.omni_range = float(n[1])
					l.omni_attenuation = float(n[2])
				DoorLamps.light(m.get_tree(), DoorLamps.lit, true)
				await QA.snap(m, "%s/%s-%s-try-%s.jpg" % [QA.arg("out", "user://"), v[0], h.replace(".", ""), t.replace("/", "_")], 6)
	var rounds := int(QA.arg("time", "0"))
	RenderingServer.viewport_set_measure_render_time(m.get_viewport().get_viewport_rid(), true)
	for v in views if rounds > 0 else []:
		QA.look(m, v[1], v[2], v[3], v[4])
		var sum := {false: 0.0, true: 0.0}
		for r in rounds:
			for with in [false, true]:
				DoorLamps.on = with
				DoorLamps.light(m.get_tree(), DoorLamps.lit, true)
				await m.get_tree().process_frame
				await m.get_tree().process_frame
				var t := Time.get_ticks_usec()
				for i in 3:
					await m.get_tree().process_frame
				sum[with] += (Time.get_ticks_usec() - t) / 3000.0
		print("DOORLAMPS time ", v[0], ": without %.0f ms a frame, with %.0f ms (in the cloud, no graphics card)" % [sum[false] / rounds, sum[true] / rounds])
	m.get_tree().quit()


## A place to look from: the lamp with the most others round it that can be seen past every house. [at, yaw, pitch, distance], or nothing.
func _open(f, spots: Array, dists: Array, pitches: Array, round: float) -> Array:
	var boxes := []
	for key in f.house_nodes:
		var b := AABB()
		for g in (f.house_nodes[key] as Node3D).find_children("*", "MeshInstance3D", true, false):
			var a: AABB = (g as MeshInstance3D).global_transform * (g as MeshInstance3D).get_aabb()
			b = a if b.size == Vector3.ZERO else b.merge(a)
		boxes.append(b.grow(-0.7))
	var best := []
	var most := 0
	for s in spots:
		for d in dists:
			for pitch in pitches:
				for turn in [-35.0, -15.0, 15.0, 35.0]:
					var yaw := rad_to_deg(atan2(s[2].x, s[2].z)) + float(turn)
					var at: Vector3 = s[0] - Vector3(0, 1.0, 0)
					var eye := at + Basis.from_euler(Vector3(deg_to_rad(pitch), deg_to_rad(yaw), 0)) * Vector3(0, 0, d)
					var seen := 0
					for o in spots:
						if (o[0] as Vector3).distance_to(s[0]) > round:
							continue
						var to: Vector3 = o[0] + (o[2] as Vector3) * 0.8      # a step out from its wall
						if (o[2] as Vector3).dot(eye - to) > 0.0 and not boxes.any(func(b): return b.intersects_segment(eye, to) != null):
							seen += 1
						elif o == s:
							seen = -99
					if seen > most:
						most = seen
						best = [at, yaw, pitch, d]
	return best
