extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## R2: pictures of a raised piazza's steps down to open ground, and of the ramps they become: a small town of its own for each place. Each is looked
## at from above (25 m), from the side and from close by at its foot, first with its steps ("before": as in the game before R2), then as a ramp ("after").
##   godot --headless --path godot -- --play --plotdraw --askplots --qa=res://tests/qa/ramps_ground_shot.gd --numbers     (what comes of each; no pictures)
##   ... --rendering-method forward_plus --rendering-driver vulkan --resolution 1440x900 -- --play --qa=res://tests/qa/ramps_ground_shot.gd
##       --out=<dir> [--only=his,slope] [--views=above,side] [--hour=11.5] [--late=1: a lane drawn to the foot afterwards]
const PLACES := {                         # name: the well's spot, the lanes (points), a quay (corners)
	"his": {"well": [66, -66], "lanes": [[68.9, -79.7, 62, -82.3, 54, -83, 44, -80]]},                # as in Adam's picture: a lane that comes in at a slant
	"bare": {"well": [66, -66], "lanes": []},
	"slope": {"well": [45, -126], "lanes": []},
	"lane": {"well": [45, -117], "lanes": [], "straight": 16.0},                                      # a lane that goes straight on from the steps
	"down": {"well": [36, -81], "lanes": []},
	"quay": {"well": [66, -66], "lanes": [], "quay": [50, -90, 62, -88, 78, -80]}}
const VIEWS := {"above": [62, 25, 0.0], "side": [16, 17, 0.0], "foot": [24, 8, 40.0]}               # pitch, distance, turned so much towards its foot
var m
var f


func run(main) -> void:
	m = main
	f = m.field
	m.get_viewport().disable_3d = true
	f.set_tool("select")
	if QA.arg("wells") != "":                                   # --wells=54,-117;45,-126 [--straight=14]: other places, for the numbers
		for w in QA.arg("wells").split(";"):
			var P := {"well": [float(w.split(",")[0]), float(w.split(",")[1])], "lanes": []}
			if QA.arg("straight") != "":
				P["straight"] = float(QA.arg("straight"))
			await _place("at " + w, P)
		m.get_tree().quit()
		return
	for name: String in PLACES:
		if QA.arg("only") != "" and not name in QA.arg("only").split(","):
			continue
		await _place(name, PLACES[name])
	m.get_tree().quit()


func _place(name: String, P: Dictionary) -> void:
	m.get_viewport().disable_3d = true
	f.new_game()
	Households.cfg.springs[PlotField.land] = [P.well]
	var why: String = f.place_service("fountain", Vector2(P.well[0], P.well[1]))
	if why != "":
		print("PLACE %s: no well: %s" % [name, why])
		return
	Towns.book(0).purse = 9000
	for k in ["stone", "wood", "lime"]:
		Towns.book(0).stock[k] = 2000
	f.refresh()
	f.finish_steps()
	for L in P.lanes:
		var pts := []
		for i in range(0, L.size(), 2):
			pts.append(Vector2(L[i], L[i + 1]))
		f.plots.add_path(pts, false)
	if P.has("straight"):
		var st: Array = f.pad_flights_all(f.services[0])[0]
		f.plots.add_path([(st[0] as Vector2) + st[3] * 0.4, (st[0] as Vector2) + (st[3] as Vector2) * float(P.straight)], false)
	f.refresh()
	if P.has("quay"):
		var c := []
		for i in range(0, P.quay.size(), 2):
			c.append(Vector2(P.quay[i], P.quay[i + 1]))
		print("  quay: '%s'" % f.quays().build(f.quays().look(c)))
		f.refresh()
	f.finish_steps()
	for i in 10:
		await m.get_tree().process_frame
	var F := {}
	for g in f.ramps().flights():
		if g.of == "pad" or P.has("quay") and str(g.w.get("kind", "")) == "stairs":
			F = g
	if F.is_empty():
		print("PLACE %s: no steps" % name)
		return
	var r: Dictionary = f.ramps().offer(F)
	print("PLACE %s: steps at %s: %s | %s" % [name, (F.at as Vector2).snapped(Vector2(0.1, 0.1)), f.ramps().say(F), "" if r.has("why") else "turned %d slant %.2f, %.1f m clear, wall %.1f m, foot aslant %.2f, foot at %s, meets %s" % [int(r.turn), float(r.get("slant", 0)), float(r.clear), float(r.get("deep", 0)), float(r.get("tilt", 0)), str(Ramps._line(r, r.s2).snapped(Vector2(0.1, 0.1))), str(r.get("met"))]])
	if r.has("why"):
		return
	var shoot := not QA.has("numbers")
	if shoot:
		await _shoot(name, r, "before")
	_mark(F, r)
	f.refresh()
	f.finish_steps()
	for i in 10:
		await m.get_tree().process_frame
	print("  after: %d made, %d stand on open ground; %s" % [Ramps.made.size(), f.ramps().on_ground().size(), str(f.note)])
	if shoot:
		await _shoot(name, r, "after")


func _mark(F: Dictionary, r: Dictionary) -> void:
	var k := {"of": F.of, "at": F.at}
	if r.has("ground"):
		k["of"] = "pad"
		f.ramps()._keep(k, r)
		k["cart"] = r.met.get("cart", false)                        # (R2, 25 Dec: the mark as a click makes it since try 2)
		k["ends"] = f.ramps()._ends_near(k)
	Ramps.add(k)


func _shoot(name: String, r: Dictionary, when: String) -> void:
	if QA.arg("when", when) != when:
		return
	QA.prep(m, float(QA.arg("hour", "11.5")))
	m.get_viewport().disable_3d = false
	var e: Vector2 = r.e
	var fr: Vector2 = r.f
	var mid: Vector2 = Ramps._line(r, (float(r.s0) + float(r.s2)) * 0.5) - fr * float(r.wide) * 0.5
	var foot: Vector2 = Ramps._line(r, r.s2) - fr * float(r.wide) * 0.5
	for v in VIEWS:
		if QA.arg("views") != "" and not v in QA.arg("views").split(","):
			continue
		var V: Array = VIEWS[v]
		var at := foot if v == "foot" else mid
		var from := fr.rotated(deg_to_rad(float(V[2])) * signf(fr.cross(e))) if v != "side" else fr.rotated(deg_to_rad(20.0) * signf(fr.cross(e)))
		QA.look(m, Vector3(at.x, lerpf(float(r.low), float(r.y), 0.5 if v != "foot" else 0.1), at.y), rad_to_deg(atan2(from.x, from.y)), -float(V[0]), float(V[1]), 45)
		await QA.snap(m, "%s/%s-%s-%s.png" % [QA.arg("out", "/tmp/ramps"), name, v, when], int(QA.arg("frames", "8")))
		print("Picture: %s %s %s" % [name, v, when])
