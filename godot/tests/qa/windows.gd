extends RefCounted
## V11 (26 Dec 2026): windows at night. Counts how many are lit hour by hour, takes pictures the old way and the new from the same places, times both.
##   godot --path godot ... -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/windows.gd --out=DIR [--hours=19.5,22,2] [--only=6m,40m]
##     [--view=name,x,y,z,yaw,pitch,dist] [--ways=old,new] [--time=8]
## Without a window it only counts and says where it would look from.
const QA := preload("res://tests/qa/qa.gd")


func run(m) -> void:
	var f = m.field
	QA.prep(m, 19.5)
	f.set_tool("select")
	for i in 3:
		await m.get_tree().process_frame
	var panes := []
	var told := 0
	var blind := 0                                            # behind closed shutters: nobody can see whether they are lit
	var homes := {}                                           # house -> its panes that can be seen
	var boxes := []
	for key in f.house_nodes:
		var n: Node3D = f.house_nodes[key]
		if not n.has_meta("info"):
			continue
		homes[key] = []
		told += 1 if n.has_meta("window_facts") else 0
		var b := AABB()
		for g in n.find_children("*", "MeshInstance3D", true, false):
			var a: AABB = (g as MeshInstance3D).global_transform * (g as MeshInstance3D).get_aabb()
			b = a if b.size == Vector3.ZERO else b.merge(a)
			if WindowRooms._surface((g as MeshInstance3D).mesh) >= 0:
				var e = (g as MeshInstance3D).get_instance_shader_parameter("evening")
				var ins = (g as MeshInstance3D).get_instance_shader_parameter("inside")
				var fw: Vector3 = (g as MeshInstance3D).global_transform.basis.z.normalized()
				var gm := g as MeshInstance3D
				var up := 0 if gm.position.y < Kit.dim("ground_h") * 0.5 else 1 + int(round((gm.position.y - Kit.dim("ground_h")) / Kit.dim("upper_h")))
				for w in n.get_meta("info").walls:
					if w.node == gm.get_parent() and WindowRooms._shut(w, gm.position.x, up):
						blind += 1
						e = null
				if e != null:
					homes[key].append(e)
					panes.append([(g as Node3D).global_position + Vector3(0, 1.6, 0), fw, e, ins, WindowRooms._kind((g as MeshInstance3D).mesh)])
		boxes.append(b.grow(-0.7))
	print("WINDOWS %d houses of the kit, %d of them told who lives there, %d panes that can be seen, %d more behind closed shutters, %d lights in front of windows" % [f.house_nodes.size(), told, panes.size(), blind, m.get_tree().get_nodes_in_group(WindowRooms.GLOW).size()])
	for h: float in [19.5, 20.5]:
		var dark := 0
		for k in homes:
			var any := false
			for e in homes[k]:
				any = any or WindowLights.lit_at(e, h) > 0.5
			dark += 0 if any else 1
		print("WINDOWS at %5.2f: %d of %d houses show no light at all" % [h, dark, homes.size()])
	var order: Array = WindowLights.cfg.rooms.order
	for h: float in [12.0, 17.8, 18.5, 19.5, 20.5, 21.5, 22.0, 23.0, 0.5, 2.0, 4.5, 5.5, 7.0]:
		var lit := 0
		var by := {}
		for p in panes:
			if WindowLights.lit({"on": p[2].x, "off": p[2].y, "up": p[2].z, "out": p[2].w}, h) > 0.5:
				lit += 1
				var r: String = order[int(p[3].x)]
				by[r] = int(by.get(r, 0)) + 1
		print("WINDOWS at %5.2f: %4d lit of %d (%d in a hundred) %s" % [h, lit, panes.size(), 100 * lit / maxi(1, panes.size()), str(by)])
	for p in panes:                                             # where the osterias' shop fronts are, to look at them
		if order[int(p[3].x)] == "osteria" and p[4] == "shop":
			print("WINDOWS an osteria's front: --view=ost,%.1f,%.1f,%.1f,%.0f,-5,8" % [p[0].x, p[0].y, p[0].z, rad_to_deg(atan2(p[1].x, p[1].z)) + 15.0])
	var views := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--view="):
			var p: PackedStringArray = a.trim_prefix("--view=").split(",")
			views.append([p[0], Vector3(float(p[1]), float(p[2]), float(p[3])), float(p[4]), float(p[5]), float(p[6])])
	if views.is_empty():
		for w in [["6m", 6.0, -6.0, 5.0], ["15m", 15.0, -12.0, 10.0], ["40m", 40.0, -28.0, 22.0], ["100m", 100.0, -34.0, 60.0]]:
			var v := _open(panes, boxes, w[1], w[2], w[3])
			if not v.is_empty():
				views.append([w[0]] + v)
	for v in views:
		print("WINDOWS --view=%s,%.1f,%.1f,%.1f,%.0f,%.0f,%.0f" % [v[0], v[1].x, v[1].y, v[1].z, v[2], v[3], v[4]])
	if DisplayServer.get_name() == "headless":
		m.get_tree().quit()
		return
	Engine.time_scale = 0.0
	var ways := QA.arg("ways", "old,new").split(",")
	var only := QA.arg("only")
	for h in QA.arg("hours", "19.5").split(",", false):
		m._set_time(float(h))
		for v in views:
			if only != "" and not v[0] in only.split(","):
				continue
			QA.look(m, v[1], v[2], v[3], v[4])
			for way in ways:
				StoneRun.set_on("rooms", way == "new")
				WindowRooms.switched()
				await QA.snap(m, "%s/%s-%s-%s.jpg" % [QA.arg("out", "user://"), v[0], h.replace(".", ""), way], 6)
	var rounds := int(QA.arg("time", "0"))
	m._set_time(19.5)
	for v in views if rounds > 0 else []:
		QA.look(m, v[1], v[2], v[3], v[4])
		var sum := {"old": 0.0, "new": 0.0}
		for r in rounds:
			for way in ["old", "new"] if r % 2 == 0 else ["new", "old"]:
				StoneRun.set_on("rooms", way == "new")
				WindowRooms.switched()
				await m.get_tree().process_frame
				await m.get_tree().process_frame
				var t := Time.get_ticks_usec()
				for i in 3:
					await m.get_tree().process_frame
				sum[way] += (Time.get_ticks_usec() - t) / 3000.0
		print("WINDOWS time %s: old %.0f ms a frame, new %.0f ms (in the cloud, no graphics card)" % [v[0], sum.old / rounds, sum.new / rounds])
	m.get_tree().quit()


## A place to look from: where the most panes face the camera and no house stands between. [at, yaw, pitch, distance]
func _open(panes: Array, boxes: Array, d: float, pitch: float, round: float) -> Array:
	var best := []
	var most := 0
	for i in range(0, panes.size(), maxi(1, panes.size() / 160)):
		var s: Array = panes[i]
		for turn in [-28.0, 24.0]:
			var yaw := rad_to_deg(atan2(s[1].x, s[1].z)) + float(turn)
			var eye: Vector3 = s[0] + Basis.from_euler(Vector3(deg_to_rad(pitch), deg_to_rad(yaw), 0)) * Vector3(0, 0, d)
			if PlotField.height(eye.x, eye.z) > eye.y - 1.0:
				continue
			var seen := 0
			for o in panes:
				if (o[0] as Vector3).distance_to(s[0]) > round:
					continue
				var to: Vector3 = o[0] + (o[1] as Vector3) * 0.9
				if (o[1] as Vector3).dot((eye - to).normalized()) > 0.4 and not boxes.any(func(b): return b.intersects_segment(eye, to) != null):
					seen += 3 if WindowLights.lit({"on": o[2].x, "off": o[2].y, "up": 99.0, "out": 100.0}, 19.5) > 0.5 else 1
			if seen > most:
				most = seen
				best = [s[0], yaw, pitch, d]
	return best
