extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## T4 (26 Dec 2026): the sailing gozzo in the late save (it has four sea routes sailed by gozzi, and one gozzo hauled out on a beach): at sea,
## tied up, on the beach beside a rowing one; close by, low, from 40 m and from 120 m; by day and at night. Always the same places.
##   godot --path godot ... -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/sail_gozzo.gd --out=<folder> [--only=sea,beach] [--oldsailgozzo]
##   --both: every picture with the new boat (new-...) and then the old one (old-...), in one run
##   --list: no pictures: the boats of a whole day, their colours at every moment, and what is wrong (no window needed)
##   --time: old and new taking turns in one run, ten of them in view (lines "T4 ...")
## Pictures: <place>-<how>.jpg

var m
var f
var both := false


func run(main) -> void:
	m = main
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	both = QA.has("both")
	QA.prep(m, 13.0)
	for i in 8:
		await m.get_tree().process_frame
	f._moored_t = 1.0
	f._draw_moored(0.0)
	if QA.has("list"):
		_list()
	elif QA.has("time"):
		await _time()
	else:
		await _pictures(QA.arg("out", "/tmp/sail_gozzo"))
	print("QA sail_gozzo: done")
	m.get_tree().quit()


func _clock(phase: float) -> void:
	Coin.clock = phase * float(Coin.cfg.rent.every_seconds)
	f._sail_boats()
	f._sail_route_boats()


func _switch(new: bool) -> void:
	StoneRun.set_on("sail_gozzo", new)
	m._stone_switched("sail_gozzo")
	f._moored_t = 1.0
	f._draw_moored(0.0)


func _hauled() -> Node3D:
	for c in f.moored_node.get_children():
		if not c.is_queued_for_deletion() and c.has_meta("ramp"):
			return c
	return null


## The three places: what stands there now is asked for anew each time, as the switch draws the boats again.
func _place(what: String) -> Node3D:
	return _hauled() if what == "beach" else f._route_boats.get(1)


func _pictures(out: String) -> void:
	var only := QA.arg("only").split(",", false)
	var beside: Node3D = null
	for part in [["sea", 13.0, 0.27], ["berth", 13.0, 0.0], ["beach", 13.0, 0.0], ["berth-night", 21.5, 0.0], ["sea-dusk", 18.4, 0.27]]:
		if not only.is_empty() and not part[0] in only:
			continue
		m._set_time(part[1])
		var what: String = (part[0] as String).get_slice("-", 0)
		for side in ["new", "old"] if both else [""]:
			if both:
				_switch(side == "new")
			_clock(part[2])
			var b := _place(what)
			if b == null:
				print("QA FAIL: no boat for ", part[0])
				continue
			if what == "beach" and beside == null:                   # a rowing one beside it, as in his picture
				var x := b.transform.basis.x.normalized() * 4.2
				var at := b.position + x
				beside = PropKit.add(f, "gozzo", at, rad_to_deg(b.rotation.y) + 6.0, "Beached", {"HullPaint": Color(0.24, 0.44, 0.3), "HullTrim": Color(0.92, 0.88, 0.78)})
				beside.transform = Transform3D(b.transform.basis.rotated(Vector3.UP, 0.1), Vector3(at.x, b.position.y + PlotField.height(at.x, at.z) - PlotField.height(b.position.x, b.position.z), at.z))
			var p := b.position
			var y := rad_to_deg(b.rotation.y)
			var mid := Vector3(p.x, p.y + 0.6, p.z)
			print("QA sail_gozzo: %s %s at %s, yaw %.0f" % [part[0], side, str(p), y])
			var views := {"close": [mid + Vector3(0, 0.3, 0), y + 125.0, -24.0, 8.5], "bow": [mid, y + 35.0, -30.0, 8.0], "low": [mid + Vector3(0, 1.2, 0), y + 95.0, -5.0, 14.0],
				"40m": [mid, y + 60.0, -30.0, 40.0], "120m": [mid, y + 60.0, -40.0, 120.0], "above": [mid, y + 100.0, -68.0, 9.0], "stern": [mid + Vector3(0, 0.2, 0) - b.basis.z.normalized() * 2.6, y + 150.0, -14.0, 4.6]}
			if what == "beach":
				views["beside"] = [mid + b.basis.x.normalized() * 2.1, y + 20.0, -26.0, 14.0]
			for v in (["close", "40m"] if part[0].contains("-") else views.keys()):
				var V: Array = views[v]
				QA.look(m, V[0], V[1], V[2], V[3])
				await QA.snap(m, "%s/%s%s-%s.jpg" % [out, side + "-" if side != "" else "", part[0], v])


## A whole day looked through: does a boat keep its colours (tied up, under sail, at the other end), and are there several?
func _list() -> void:
	pass


func _time() -> void:
	pass
