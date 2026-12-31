extends RefCounted
## BRUSH1: the marks are there when the game opens, and the button "Brush marks" (Menu, Test tools, Look) takes them away and puts them back, seen on the picture itself.
##   -- --play --qasave=<slot> --qa=res://tests/qa/brush_switch.gd --out=<folder> [--hour=10.5] [--dist=9] [--place=0]
## It looks for a long row of painted fronts in the sun with room before it by itself. Pictures: wall-open.jpg, wall-off.jpg, wall-again.jpg. Ends with PASS or FAIL.
const QA := preload("res://tests/qa/qa.gd")
var _places := []


func run(m) -> void:
	Growth.speed = "paused"
	Play.cfg["autosave"] = false
	var bad := []
	if not Brush.on:
		bad.append("the marks are off when the game opens")
	var b := m.find_child("BrushSwitch", true, false) as Button
	if b == null:
		print("BRUSHSWITCH FAIL: no button")
		m.get_tree().quit()
		return
	print("BRUSHSWITCH opens with: '%s'" % b.text.strip_edges())
	QA.prep(m, float(QA.arg("hour", "10.5")))
	m.field.set_tool("select")
	for i in 30:
		await m.get_tree().process_frame
	m.field.finish_steps()
	Engine.time_scale = 0.0
	var w := _front(m)
	print("BRUSHSWITCH looks at %s" % str(w))
	QA.look(m, Vector3(w.m.x, float(w.y) + 2.4, w.m.y), rad_to_deg(atan2(w.out.x, w.out.y)) + 25.0, -8.0, float(QA.arg("dist", "9")))
	var pics := []
	for i in mini(3, _places.size()):
		print("BRUSHSWITCH place %d: %s" % [i, str(_places[i])])
	for way in ["open", "off", "again"]:
		if way != "open":
			b.pressed.emit()
			print("BRUSHSWITCH pressed, now: '%s'" % b.text.strip_edges())
			if Brush.on == (way == "off"):
				bad.append("the button did not turn them for '%s'" % way)
		pics.append(await QA.snap(m, "%s/wall-%s.jpg" % [QA.arg("out"), way], 8))
	var gone := _apart(pics[0], pics[1])
	var back := _apart(pics[0], pics[2])
	print("BRUSHSWITCH dots that differ by more than 4 of 255: with and without %.2f %%, with and with again %.2f %%" % [gone, back])
	if gone < 3.0 or back > gone * 0.2:
		bad.append("the picture does not follow the button")
	print("BRUSHSWITCH ", "PASS" if bad.is_empty() else "FAIL: " + "; ".join(bad))
	m.get_tree().quit()


func _apart(a: Image, b: Image) -> float:
	var x := a.duplicate() as Image
	var y := b.duplicate() as Image
	x.convert(Image.FORMAT_RGB8)
	y.convert(Image.FORMAT_RGB8)
	var p := x.get_data()
	var q := y.get_data()
	var n := 0
	for i in range(0, p.size() - 2, 21):
		if absi(p[i] - q[i]) > 4 or absi(p[i + 1] - q[i + 1]) > 4 or absi(p[i + 2] - q[i + 2]) > 4:
			n += 1
	return 100.0 * n / (p.size() / 21.0)


## The painted front with the most painted wall beside it and free ground before it.
func _front(m) -> Dictionary:
	var f = m.field
	var walls := []
	for h in f.plots.houses:
		if not f.house_nodes.has(h.key) or f.house_bare(h):
			continue
		var node: Node3D = f.house_nodes[h.key]
		var a := node.to_global(Vector3(h.local[0].x, 0, h.local[0].y))
		var b := node.to_global(Vector3(h.local[1].x, 0, h.local[1].y))
		var d := Vector2(b.x - a.x, b.z - a.z)
		walls.append({"m": Vector2(a.x + b.x, a.z + b.z) * 0.5, "out": Vector2(-d.y, d.x).normalized(), "y": node.global_position.y, "len": d.length(), "floors": int(h.floors), "n": 0.0, "free": 16.0})
	for w in walls:
		for v in walls:
			var to: Vector2 = v.m - w.m
			if w.out.dot(v.out) > 0.93 and absf(to.dot(w.out)) < 3.5 and to.length() < 14.0:
				w.n += float(v.len) * float(v.floors)
		for h in f.plots.houses:
			var to: Vector2 = (h.m as Vector2) - (w.m as Vector2)
			if to.dot(w.out) > 1.0 and absf(to.dot((w.out as Vector2).orthogonal())) < 5.0:
				w.free = minf(w.free, to.dot(w.out) - 4.0)
	var sun := Vector3(0, 0, 1)
	for l in m.find_children("*", "DirectionalLight3D", true, false):
		if l.visible and l.light_energy > 0.2:
			sun = l.global_basis.z
			break
	for w in walls:                                            # best where the sun strikes the wall from the side
		var s: float = (w.out as Vector2).dot(Vector2(sun.x, sun.z).normalized())
		w["sun"] = s
		w["best"] = float(w.n) * clampf(float(w.free), 0.1, 14.0) * (1.0 if s > 0.25 else 0.05)
	walls.sort_custom(func(p, q): return float(p.best) > float(q.best))
	_places = walls
	return walls[mini(int(QA.arg("place", "0")), walls.size() - 1)]
