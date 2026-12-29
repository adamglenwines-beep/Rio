extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## T2: the wake of a tartana and a leudo, in a small new town with a dock (no save needed). Both boats go round a course on open water at the
## speeds the game gives them, stop for a while, and go on; the camera goes with them. A picture is kept of every `every`th frame.
##   pl.sh ... godot --path godot --rendering-method forward_plus ... --fixed-fps 12 -- --play --qa=res://tests/qa/wakes.gd --out=/tmp/x
## --looks=close,behind,150m,shallow,stop  --hour=13 (or 19.6)  --kinds=tartana,leudo  --every=1  --nowakes
## Speeds the game gives them (late save, 24 Dec): fishing tartana 1.55 m/s, tartana to an outpost up to 3.4, trading leudo up to 2.1. --v= any other.
## --speeds: no pictures: how fast the big boats of a late save go in a day (headless, --fixed-fps 10, --qasave=late).

var m
var f
var sea := Vector2.ZERO
var land := Vector2.ZERO                # water near the shore, beside the dock
var land_dir := Vector2.RIGHT
var boats := {}


func run(main) -> void:
	m = main
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	if QA.has("speeds"):
		await _speeds()
	else:
		QA.prep(m, float(QA.arg("hour", "13")))
		_harbour()
		for i in 6:
			await m.get_tree().process_frame
		Growth.speed = "slow"
		for k in QA.arg("kinds", "tartana,leudo").split(","):
			for s in QA.arg("looks", "close,behind,150m,stop").split(","):
				await _film(k, s)
	print("QA wakes: done")
	m.get_tree().quit()


func _harbour() -> void:
	f.new_game()
	f.place_service("fountain", Vector2(66, -66))
	for k in ["stone", "wood"]:
		Towns.book(0).stock[k] = 500
	Towns.book(0).purse = 5000
	var dock := Vector2(76, -86)
	for q in [Vector2(76, -86), Vector2(84, -84), Vector2(90, -70), Vector2(80, -96)]:
		if f.place_service("dock", f.place_spot("dock", q)) == "":
			dock = q
			break
	f.refresh()
	f.finish_steps()
	for s in f.services:
		s.erase("site")
	f.refresh()
	for s in f.services:
		if str(s.get("id", s.get("kind", ""))) == "dock":
			land = s.at
			land_dir = (s.get("dir", Vector2.RIGHT) as Vector2).normalized()
			print("QA wakes: dock at %s, out to %s, reach %.1f" % [str(land), str(land_dir), f.dock_reach(s)])
	if land == Vector2.ZERO:
		print("QA wakes: no dock found; ", f.services[0] if not f.services.is_empty() else {})
	var best := INF
	for x in range(-240, 400, 12):
		for z in range(-420, 200, 12):
			var p := Vector2(x, z)
			var ok := p.distance_to(dock) < best and p.distance_to(dock) > 80.0
			for k in 16 if ok else 0:
				for r: float in [18.0, 40.0, 62.0]:
					var q := p + Vector2.from_angle(TAU * k / 16.0) * r
					ok = ok and PlotField.height(q.x, q.y) < -4.0
			if ok:
				best = p.distance_to(dock)
				sea = p


## Where the boat is after `t` seconds and which way it points: [at, heading]. A straight run, then a bend, at `v` metres a second.
func _course(shot: String, t: float, v: float) -> Array:
	var d := v * t
	if shot == "stop":                                         # slows down to nothing over 4 s, from 4 s on
		var u := clampf((t - 4.0) / 4.0, 0.0, 1.0)
		d = v * (minf(t, 4.0) + 4.0 * (u - u * u * 0.5))
	if shot == "shallow":                                      # along the shore past the dock's end
		var s := Vector2(-land_dir.y, land_dir.x)
		return [land + land_dir * float(QA.arg("off", "20")) + s * (d - 30.0), s]
	var r := 14.0
	var lead := 14.0 + 4.0 * v
	if d < lead:
		return [sea + Vector2(-20, -30 + d), Vector2(0, 1)]
	var a := minf((d - lead) / r, 2.4)
	var on := (d - lead) - a * r
	var h := Vector2(sin(a), cos(a))
	return [sea + Vector2(-20 + r - r * cos(a), -30 + lead + r * sin(a)) + h * on, h]


func _film(kind: String, shot: String) -> void:
	var out := QA.arg("out", "/tmp/wakes")
	var v := float(QA.arg("v", {"tartana": "1.55", "leudo": "2.1"}.get(kind, "1.4")))
	var c := _course(shot, 0.0, v)
	var b := PropKit.add(f, kind, Vector3(c[0].x, 0.0, c[0].y), rad_to_deg(atan2(c[1].x, c[1].y)), "Sailing" if kind in BigBoats.KINDS else "Afloat", {})   # (V14: --kinds=gozzo)
	f.float_boat.call(b)
	var long: float = {"tartana": 13.0, "leudo": 19.0}.get(kind, 5.0)
	var fps := float(QA.arg("fps", "12"))
	var secs := float(QA.arg("secs", "14" if shot in ["stop", "close"] else "10"))
	var every := int(QA.arg("every", "1"))
	var t0 := Time.get_ticks_msec()
	DirAccess.make_dir_recursive_absolute(out)
	for i in int((secs + 4.0) * fps):                          # the first four seconds are not filmed, nor drawn
		var t := i / fps
		c = _course(shot, t, v)
		var yaw := atan2(c[1].x, c[1].y)
		m.valley_sea.set_float_base(b, Transform3D(Basis(Vector3.UP, yaw).scaled(b.scale), Vector3(c[0].x, 0.0, c[0].y)))
		var at := Vector3(c[0].x, 1.0, c[0].y) - Vector3(c[1].x, 0, c[1].y) * long * 0.55
		var turn := rad_to_deg(yaw)
		match shot:
			"close", "stop":
				QA.look(m, at, 118.0, -24.0, long * 2.2)
			"behind":
				QA.look(m, at, turn + 200.0, -14.0, long * 1.7)
			"shallow":
				QA.look(m, at, turn + 60.0, -38.0, long * 2.6)
			"top":
				QA.look(m, at, 100.0, -80.0, long * 2.6)
			_:
				QA.look(m, at, 120.0, -40.0, float(shot.trim_suffix("m")))
		m.get_viewport().disable_3d = i < 4 * fps or i % every != 0
		await m.get_tree().process_frame
		if DisplayServer.get_name() == "headless":            # (a quick try of the script: no pictures)
			continue
		if i >= 4 * fps and i % every == 0:
			await RenderingServer.frame_post_draw
			(m.get_viewport().get_texture().get_image() as Image).save_jpg("%s/%s-%s-%03d.jpg" % [out, kind, shot, int((i - 4 * fps) / every)], 0.9)
	var w: Dictionary = m.get_node("Wakes").wakes.get(b.get_instance_id(), {}) if m.has_node("Wakes") else {}
	print("QA wakes: %s %s, %.1f m/s, %.0f s; how strong %.2f, drawn %s" % [kind, shot, v, (Time.get_ticks_msec() - t0) / 1000.0, float(w.get("strong", -1)), str(w.get("mi") != null)])
	m.valley_sea.floats = m.valley_sea.floats.filter(func(x): return x.node != b)
	b.queue_free()
	await m.get_tree().process_frame


func _speeds() -> void:
	m.get_viewport().disable_3d = true
	Growth.speed = "slow"
	var was := {}
	var got := {}
	var from: int = Records.today
	var n := 0
	while Records.today < from + 2 and n < 12000:
		await m.get_tree().process_frame
		n += 1
		var dt: float = m.get_process_delta_time()
		for x in m.valley_sea.floats:
			if not is_instance_valid(x.node):
				continue
			var kind := BigBoats.kind_of(x.node)
			if not kind in ["tartana", "leudo"]:
				continue
			var at := Vector2(x.base.origin.x, x.base.origin.z)
			var h := Vector2(x.base.basis.z.x, x.base.basis.z.z).normalized()
			var id: int = x.node.get_instance_id()
			if was.has(id) and (at - was[id]).length() < 60.0:
				var v: float = (at - was[id]).dot(h) / dt
				if absf(v) > 0.05:
					(got.get_or_add("%s %s" % [kind, x.node.get_meta("place", x.node.get_meta("route", x.node.name))], []) as Array).append(v)
			was[id] = at
	for k in got:
		var a: Array = got[k]
		a.sort()
		print("QA wakes: %s: %d frames under way; astern %.0f%%; middle %.2f, nine tenths %.2f, most %.2f m/s" % [k, a.size(), 100.0 * a.filter(func(q): return q < 0.0).size() / a.size(), a[a.size() / 2], a[a.size() * 9 / 10], a[-1]])
	print("QA wakes: wakes kept %d" % (m.get_node("Wakes").wakes.size() if m.has_node("Wakes") else -1))
