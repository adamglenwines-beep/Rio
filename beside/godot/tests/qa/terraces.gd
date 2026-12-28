extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## D2 (plots, checks and cliffs run): the farm terraces' walls: pictures of the same places at several hours in one run, what they
## cost to draw, and timings. Load a late save first with --qasave=<slot>.
## --view=name,x,z,yaw,pitch,dist (as often as wanted; x and z in the sea's metres)  --hours=11.5,17.5  --out=<dir>  --frames=N
## --scan=name,x,z,pitch,dist,count : the same spot from `count` sides  --pieces : how many wall pieces and triangles there are
## --marks : beside each picture a second one, <name>_mark.png, with the walls in plain magenta: tools/check/wall_contrast.py measures with it how much the walls stand out from the ground
## --cost : draw calls and triangles of each view with the walls and without them  --turns=N : the frame time of each view with the walls and without, N times

func run(m) -> void:
	var out := QA.arg("out", "/tmp/terraces")
	QA.prep(m, float(QA.arg("hours", "11.5").split(",")[0]))
	for i in 10:
		await m.get_tree().process_frame
	var views := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--view="):
			var b: PackedStringArray = a.trim_prefix("--view=").split(",")
			views.append([b[0], Vector2(float(b[1]), float(b[2])), float(b[3]), float(b[4]), float(b[5])])
		elif a.begins_with("--scan="):
			var b: PackedStringArray = a.trim_prefix("--scan=").split(",")
			for k in int(b[5]):
				var yaw := 360.0 * k / int(b[5])
				views.append(["%s_%d" % [b[0], int(yaw)], Vector2(float(b[1]), float(b[2])), yaw, float(b[3]), float(b[4])])
	var walls: Array = [m.terrace_walls] + m.terrace_walls_more
	if QA.has("pieces"):
		_pieces(walls)
	for hour in QA.arg("hours", "11.5").split(","):
		m._set_time(float(hour))
		for v in views:
			_look(m, v)
			await QA.snap(m, "%s/%s_%s.%s" % [out, v[0], str(hour).replace(".", "h"), QA.arg("as", "jpg")], int(QA.arg("frames", "5")))
			print("QA terraces: %s at %s" % [v[0], hour])
			if QA.has("marks"):
				var worn := _mark(walls)
				await QA.snap(m, "%s/%s_%s_mark.png" % [out, v[0], str(hour).replace(".", "h")], int(QA.arg("frames", "5")))
				for mi in worn:
					mi.material_override = worn[mi]
	if QA.has("cost"):
		for v in views:
			_look(m, v)
			for on in [true, false, true]:
				for tw in walls:
					tw.visible = on
				for i in 4:
					await m.get_tree().process_frame
				await RenderingServer.frame_post_draw
				print("QA cost: %s, walls %s: %d draw calls, %d triangles, %d objects" % [v[0], "drawn" if on else "hidden", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
					RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)])
	for turn in int(QA.arg("turns", "0")):
		for v in views:
			_look(m, v)
			var said := []
			for on in [true, false]:                                   # with the walls (and vines) and without them
				for tw in walls:
					tw.visible = on
				for k in 3:
					await m.get_tree().process_frame
				var fr := []
				var c0 := _cpu()
				for k in int(QA.arg("timed", "9")):
					var t1 := Time.get_ticks_usec()
					await m.get_tree().process_frame
					await RenderingServer.frame_post_draw
					fr.append((Time.get_ticks_usec() - t1) / 1000.0)
				var cpu := (_cpu() - c0) / float(fr.size())
				fr.sort()
				said.append("%s: middle frame %.0f ms, quickest %.0f, processor %.0f ms a frame" % ["walls drawn" if on else "hidden", fr[fr.size() / 2], fr[0], cpu])
			for tw in walls:
				tw.visible = true
			print("QA time: %s turn %d: %s" % [v[0], turn, "; ".join(said)])
	print("QA terraces: done")
	m.get_tree().quit()


## Milliseconds the processor has spent on this game so far, all threads together. On a busy machine without a graphics card this says
## more about the cost of a picture than the clock does.
func _cpu() -> float:
	var f := FileAccess.open("/proc/self/stat", FileAccess.READ)
	if f == null:
		return 0.0
	var a := f.get_line().get_slice(") ", 1).split(" ")
	return (float(a[11]) + float(a[12])) * 10.0


func _look(m, v: Array) -> void:
	QA.look(m, Vector3(v[1].x, maxf(PlotField.height(v[1].x, v[1].y), 0.0), v[1].y), v[2], v[3], v[4])


## How many pieces of each kind, and their triangles near and at the plainest reduced version.
func _pieces(walls: Array) -> void:
	var sum := [0, 0, 0]
	for tw in walls:
		var kinds := {}
		for bt in tw._batches:
			var mesh: Mesh = bt.mm.mesh
			var name := mesh.resource_name if mesh.resource_name != "" else "made by code, %.2f m tall" % mesh.get_aabb().size.y
			var tri := 0
			for s in mesh.get_surface_count():
				var a := mesh.surface_get_arrays(s)
				tri += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] != null and a[Mesh.ARRAY_INDEX].size() > 0 else a[Mesh.ARRAY_VERTEX].size()) / 3
			var k: Array = kinds.get(name, [0, 0, tri])
			k[0] += 1
			k[1] += bt.xf.size()
			kinds[name] = k
			sum[0] += 1
			sum[1] += bt.xf.size()
			sum[2] += bt.xf.size() * tri
		print("QA pieces: %s %s" % [tw.isle, tw.count])
		for name in kinds:
			print("QA pieces:   %s: %d batches, %d pieces of %d triangles" % [name, kinds[name][0], kinds[name][1], kinds[name][2]])
	print("QA pieces: all together %d batches, %d pieces, %d triangles near" % sum)


## Every stretch of wall in plain magenta, whatever the light; returns what they wore. The walls of single stones are put in their place by their
## own shader, so their magenta is that shader with another colour.
func _mark(walls: Array) -> Dictionary:
	var worn := {}
	var made := {}
	var plain := StandardMaterial3D.new()
	plain.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	plain.albedo_color = Color(1, 0, 1)
	plain.disable_fog = true
	for tw in walls:
		for mi in tw.get_children():
			if not mi is MultiMeshInstance3D or mi.multimesh.mesh == TerraceLook.shade():
				continue
			var was: Material = mi.material_override
			var now: Material = plain
			if was is ShaderMaterial and was.shader.resource_path.ends_with("terrace_wall.gdshader"):
				if not made.has(was):
					var sh := Shader.new()
					sh.code = was.shader.code.replace("render_mode skip_vertex_transform", "render_mode unshaded, fog_disabled, skip_vertex_transform").replace("	ALBEDO = c;", "	ALBEDO = vec3(1.0, 0.0, 1.0);")
					made[was] = was.duplicate()
					made[was].shader = sh
				now = made[was]
			worn[mi] = was
			mi.material_override = now
	return worn
