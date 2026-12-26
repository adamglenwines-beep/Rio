extends RefCounted
## P1: pictures and a film of crews on foot from their boats, on a saved town (PC renderer):
##   godot --path godot --rendering-method forward_plus ... --fixed-fps 10 --resolution 960x540 -- --play --plotdraw --askplots --qasave=late --qaramp
##     --qa=res://tests/qa/foot_shots.gd --out=/tmp/x --lines=/tmp/before.json,/tmp/now.json [--film] [--only=map,pier]
## --lines: files of dry_feet.gd --lines: the ways of the boats' crews from each are drawn over the same picture from above: map-0.png (red), map-1.png (green).
## --qaramp: a boat ramp for one fishing house, as in dry_feet.gd. --film: a picture for each frame: a pier's crew, then a ramp's, there and back.
const QA := preload("res://tests/qa/qa.gd")
const FEET := preload("res://tests/qa/dry_feet.gd")
var m
var f: PlotField
var out := ""


func run(m_) -> void:
	m = m_
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	out = QA.arg("out", "/tmp/foot")
	DirAccess.make_dir_recursive_absolute(out)
	QA.prep(m, 10.0)
	for i in 6:
		await m.get_tree().process_frame
	if QA.has("qaramp"):
		await _ramp()
	MoversView.on = false                                      # only the boats' people
	for tid in LiveFish.towns:
		for L in LiveFish.towns[tid].get("plan", {}).get("landings", []):
			print("QA feet: ", L.house, " ", L.park, " ", L.at, " to ", L.to, " eff ", L.eff, " hour ", L.hour, " ", f.moorings().spot("fish:%s:0" % L.house).get("at"))
	if QA.has("times"):
		await _times()
	else:
		if QA.arg("lines") != "":
			await _maps()
		if QA.has("film"):
			await _film()
	print("QA feet: done")
	m.get_tree().quit()


func _ramp() -> void:
	m.get_viewport().disable_3d = true
	var c = FEET.new()
	c.m = m
	c.f = f
	await c._ramp()
	m.get_viewport().disable_3d = false


## --times: when each boat's crew sets out with its fish and is back, in seconds of the day (no window needed).
func _times() -> void:
	m.get_viewport().disable_3d = true
	Growth.speed = "slow"
	var said := {}
	var was := Records.today
	while Records.today < was + 2:
		await m.get_tree().process_frame
		for tid in LiveFish.towns:
			for what in ["loads", "returns"]:
				for ld in LiveFish.towns[tid].get(what, []):
					var k := "%s %s %s %s %s %.2f" % [what, ld.who, ld.carrier, ld.from, ld.to, ld.left]
					if not said.has(k) and (str(ld.from).begins_with("land:") or str(ld.to).begins_with("land:")):
						said[k] = true
						print("QA feet: %s arrive %.2f, hour now %.2f, clock %.1f day %d" % [k, float(ld.arrive), f.live_hour(), Coin.clock, Records.today])


func _view(v: String) -> void:                                # x,z,yaw,pitch,dist
	var a := v.split_floats(",")
	QA.look(m, Vector3(a[0], maxf(0.0, PlotField.height(a[0], a[1])), a[1]), a[2], a[3], a[4])


func _maps() -> void:
	var k := 0
	_view(QA.arg("map", "84,-74,0,-88,95"))
	await QA.snap(m, out + "/map-plain.png", 20)
	for file in QA.arg("lines").split(",", false):
		var root := Node3D.new()
		m.add_child(root)
		for w in JSON.parse_string(FileAccess.get_file_as_string(file)):
			if not _boats_way(w):
				continue
			_line(root, w.path, Color(0.95, 0.12, 0.1) if k == 0 else Color(0.1, 0.85, 0.2))
		await QA.snap(m, out + "/map-%d.png" % k, 14)
		if QA.arg("close") != "":
			_view(QA.arg("close"))
			await QA.snap(m, out + "/close-%d.png" % k, 14)
			_view(QA.arg("map", "84,-74,0,-88,95"))
		root.queue_free()
		k += 1


## From a boat ashore, or back to it.
func _boats_way(w: Dictionary) -> bool:
	var s: String = w.why
	return w.isle == "capraia" and (s.begins_with("person, ") or s.begins_with("child, ")) and (s.contains(" from (") or s.contains(" to (")) and not s.contains("water")


func _line(root: Node3D, path: Array, col: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for back in 2:                                            # a dark edge under it
		var half := 0.42 if back == 0 else 0.24
		st.set_color(Color(0.05, 0.05, 0.05) if back == 0 else col)
		for i in range(1, path.size()):
			var a := Vector2(path[i - 1][0], path[i - 1][1])
			var b := Vector2(path[i][0], path[i][1])
			var n := a.direction_to(b).orthogonal() * half
			var e := a.direction_to(b) * half * 0.8
			var y := 30.0 + back * 0.2
			var q := [a - e - n, a - e + n, b + e + n, b + e - n]
			for j in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(Vector3(q[j].x, y, q[j].y))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test = true
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


## --film --takes="house|x,z,yaw,pitch,dist|seconds|out;...": waits until that house's crew sets out with its fish ("out") or turns back from the store ("back"),
## then a picture a frame. "ramp" as a shot: a boat ramp is built here. --pace=2: how much faster than the game's slowest speed.
func _film() -> void:
	var n := 0
	for shot in QA.arg("takes").split(";", false):
		if shot == "ramp":
			await _ramp()
			continue
		var p := shot.split("|")
		_view(p[1])
		m.get_viewport().disable_3d = true
		Growth.speed = "slow"
		Engine.time_scale = 4.0
		var left := 40000
		while left > 0 and not _under_way(p[0], p[3] == "out"):
			left -= 1
			await m.get_tree().process_frame
		Growth.speed = "paused"
		Engine.time_scale = 1.0
		m.get_viewport().disable_3d = false
		for i in 10:
			await m.get_tree().process_frame
		Growth.speed = "slow"
		Engine.time_scale = float(QA.arg("pace", "2"))
		print("QA feet: %s from picture %d, clock %.1f, boat %s" % [shot, n, Coin.clock, f.moorings().spot("fish:%s:0" % p[0]).get("how")])
		var t0 := Time.get_ticks_msec()
		for i in maxi(1, roundi(float(p[2]) * float(QA.arg("fps", "12")))):
			await m.get_tree().process_frame
			await RenderingServer.frame_post_draw
			m.get_viewport().get_texture().get_image().save_jpg("%s/f%04d.jpg" % [out, n], 0.93)
			n += 1
		print("QA feet: %.1f s of film in %.0f s" % [float(p[2]), (Time.get_ticks_msec() - t0) / 1000.0])
	Growth.speed = "paused"


## Is this house's crew on its way with fish (or back from it), no more than a little while yet?
func _under_way(house: String, fish: bool) -> bool:
	for tid in LiveFish.towns:
		for ld in LiveFish.towns[tid].get("loads" if fish else "returns", []):
			var h := f.live_hour()
			if str(ld.from if fish else ld.to) == "land:" + house and h >= float(ld.left) and h < lerpf(float(ld.left), float(ld.arrive), 0.45):
				return true
	return false
