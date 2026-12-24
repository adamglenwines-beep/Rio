extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## R1: pictures of steps and of the ramps they become, in a small new town: two flights down to a quay, one from the piazza and one from a lane,
## and a stepped lane. Needs a window and the PC renderer (--rendering-method forward_plus --rendering-driver vulkan):
##   -- --play --qa=res://tests/qa/ramps_shot.gd --out=<dir> [--quay=x,z;x,z;...] [--hour=11.5] [--only=name,name] [--frames=8]
## Each view is taken as "<name>-before.png" and "<name>-after.png".
const VIEWS := {                          # name: [x, z, up, yaw, pitch, dist, field of view]
	"above": [63, -80, 1.0, 180, 52, 34, 45], "water": [62, -82, 1.5, 172, 13, 30, 45], "side": [66, -80, 1.0, 235, 14, 15, 45],
	"lane": [76, -58.5, 2.6, 200, 28, 16, 45], "lane_side": [76, -58, 2.6, 150, 12, 9, 45], "quay2": [55, -83, 1.0, 130, 22, 13, 45], "steps": [75, -48, 5.0, 180, 30, 22, 45], "steps_side": [75, -48, 5.0, 210, 12, 14, 45]}
var m
var f


func run(main) -> void:
	m = main
	f = m.field
	m.get_viewport().disable_3d = true
	f.set_tool("select")
	f.new_game()
	f.place_service("fountain", Vector2(66, -66))
	Towns.book(0).purse = 9000
	for k in ["stone", "wood", "lime"]:
		Towns.book(0).stock[k] = 2000
	f.plots.add_path([Vector2(72, -58), Vector2(86, -58), Vector2(93, -46), Vector2(95, -28), Vector2(92, -8), Vector2(92, 12)], false)
	f.plots.add_path([Vector2(72, -58), Vector2(46, -86)], false)
	f.plots.add_path([Vector2(93, -46), Vector2(84, -48), Vector2(64, -48)], false)   # (climbs a little steeper than 1 in 5 for some way)
	f.refresh()
	var p := []
	for c in QA.arg("quay", "50,-90;62,-88;78,-80").split(";"):
		p.append(Vector2(float(c.split(",")[0]), float(c.split(",")[1])))
	print("Quay: '%s'" % f.quays().build(f.quays().look(p)))
	f.refresh()
	f.finish_steps()
	for i in 10:
		await m.get_tree().process_frame
	QA.prep(m, float(QA.arg("hour", "11.5")))
	m.get_viewport().disable_3d = false
	await _all("before")
	for F in f.ramps().flights():
		var r: Dictionary = f.ramps().offer(F)
		print("Flight at %s: %s" % [F.at, r.get("why", "1 in %.1f, %.1f m, turned %d" % [1.0 / float(r.get("grade", 1)), float(r.get("long", 0)), int(r.get("turn", 0))])])
		if not r.has("why"):
			Ramps.add({"of": F.of, "at": F.at})
	for li in f.plots.lines.size():
		var pts: PackedVector2Array = f.plots.lines[li].pts
		var i := 0
		while i < pts.size() - 1:
			if Ramps._slope(pts, f.lane_ys[li], i) > f.STEP_GRADE:
				var st := Ramps.stretch(pts, f.lane_ys[li], i, f.STEP_GRADE)
				var why: String = f.ramps().too_steep(li, st[0], st[1])
				print("Lane %d, steps from %s to %s: %s" % [li, pts[st[0]], pts[st[1]], "a ramp" if why == "" else why])
				if why == "":
					Ramps.add({"of": "lane", "at": pts[(int(st[0]) + int(st[1])) / 2], "a": pts[st[0]], "b": pts[st[1]]})
				i = int(st[1])
			i += 1
	f.refresh(false)
	f.finish_steps()
	print("Ramps that stand: %d (%s)" % [Ramps.made.size(), str(f.note)])
	await _all("after")
	m.get_tree().quit()


func _all(when: String) -> void:
	if QA.arg("when", when) != when:
		return
	for n in VIEWS:
		if QA.arg("only") != "" and not n in QA.arg("only").split(","):
			continue
		var v: Array = VIEWS[n]
		QA.look(m, Vector3(v[0], v[2], v[1]), v[3], -float(v[4]), v[5], v[6])
		await QA.snap(m, "%s/%s-%s.png" % [QA.arg("out", "/tmp/ramps"), n, when], int(QA.arg("frames", "8")))
		print("Picture: %s %s" % [n, when])
