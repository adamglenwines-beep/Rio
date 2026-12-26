extends SceneTree
## Q1 (stone and quay run): the quay's rules on made-up shores.
##   godot --headless --path . -s tests/quay_test.gd

var checks := 0
var fails := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


## A straight shore along y = 0: land at y > 0 rising `up` metres a metre, sea at y < 0.
func shore(up: float, stop := Callable()) -> Dictionary:
	return {"ground": func(p: Vector2) -> float: return p.y * (up if p.y > 0.0 else 0.15),
		"stop": func(p: Vector2) -> String: return str(stop.call(p)) if stop.is_valid() else ""}


func _init() -> void:
	Quay.ready()
	var W: Dictionary = Quay.cfg.words
	var flat := Quay.plan([Vector2(0, -2), Vector2(20, -2)], 1.2, shore(0.1))
	ok(flat.why == "", "a gentle shore takes a quay: " + str(flat.why))
	ok(absf(float(flat.area) - 20.0 * 12.0) < 6.0, "it goes 12 m back at most (%.0f m2)" % float(flat.area))
	var turned := Quay.plan([Vector2(20, -2), Vector2(0, -2)], 1.2, shore(0.1))
	ok(absf(float(turned.area) - float(flat.area)) < 0.5, "whichever way it is drawn")
	var lane := Quay.plan([Vector2(0, -2), Vector2(20, -2)], 1.2, shore(0.1, func(p: Vector2) -> String: return "lane" if p.y > 6.0 and p.y < 10.0 else ""))
	ok(absf(float(lane.area) - 20.0 * 8.0) < 4.0, "it stops at a lane (%.0f m2)" % float(lane.area))
	var hill := Quay.plan([Vector2(0, -2), Vector2(20, -2)], 1.2, shore(0.33))
	ok(hill.why == "" and absf(float(hill.area) - 20.0 * 7.0) < 8.0, "it stops where the ground rises over the deck (%.0f m2)" % float(hill.area))
	var cut := Quay.plan([Vector2(0, -2), Vector2(20, -2)], 1.2, shore(0.33, func(p: Vector2) -> String: return "piazza" if p.y > 8.0 else ""))
	ok(float(cut.area) > float(hill.area) + 40.0, "but it cuts into the slope to reach a piazza (%.0f m2)" % float(cut.area))
	ok(Quay.plan([Vector2(0, -2), Vector2(20, -2)], 1.2, shore(3.0)).why == str(W.steep), "a cliff is refused")
	ok(Quay.plan([Vector2(0, -45), Vector2(20, -45)], 1.2, shore(0.1)).why == str(W.deep), "deep water is refused")
	ok(Quay.plan([Vector2(0, -20), Vector2(20, -20)], 1.2, shore(0.1)).why == str(W.afloat), "a quay out at sea is refused")
	ok(Quay.plan([Vector2(0, 12), Vector2(20, 12)], 1.2, shore(0.1)).why == str(W.inland), "a quay inland is refused")
	ok(Quay.plan([Vector2(0, -2), Vector2(4, -2)], 1.2, shore(0.1)).why.contains("too short"), "a very short one is refused")
	ok(Quay.plan([Vector2(0, -2), Vector2(100, -2)], 1.2, shore(0.1)).why.contains("too long"), "a very long one is refused")
	ok(Quay.plan([Vector2(0, -2), Vector2(12, -2), Vector2(2, -4)], 1.2, shore(0.1)).why == str(W.sharp), "a sharp corner is refused")
	var house := [Vector2(8, 3), Vector2(13, 3), Vector2(13, 8), Vector2(8, 8)]
	var in_house := func(p: Vector2) -> String: return "house" if Geometry2D.is_point_in_polygon(p, PackedVector2Array(house)) else ""
	var by := Quay.plan([Vector2(0, -2), Vector2(20, -2)], 1.2, shore(0.1, in_house))
	ok(by.why == "", "it goes round a house")
	var over := false
	for q in Quay.parts(by.poly):
		for i in 20:
			for j in 20:
				var p := Vector2(8.1 + i * 0.25, 3.1 + j * 0.25)
				over = over or (in_house.call(p) != "" and Geometry2D.is_point_in_polygon(p, PackedVector2Array(q)))
	ok(not over, "and does not cover it")
	ok(Quay.plan([Vector2(0, 0), Vector2(20, 0)], 1.2, shore(0.1, func(p: Vector2) -> String: return "house" if absf(p.x - 10.0) < 2.0 else "")).why == str(W.crosses) % "house", "one that runs through a house is refused")
	var ramp := Quay.plan([Vector2(0, -2), Vector2(20, -2)], 1.2, shore(0.1, func(p: Vector2) -> String: return "boat ramp" if p.x > 17.0 else ""))
	ok(ramp.why == "" and absf((ramp.pts[-1] as Vector2).x - 17.0) < 0.25, "it stops cleanly beside a ramp (%s)" % str(ramp.pts[-1]))
	# bends, both ways, and what the pieces cover
	for bend: float in [6.0, -5.0]:
		var B := {"ground": func(p: Vector2) -> float: return (p.y - (bend * clampf(absf(p.x - 12.0) / 12.0, 0.0, 1.0) - bend)) * 0.12, "stop": func(_p: Vector2) -> String: return ""}
		var P := Quay.plan([Vector2(0, -1), Vector2(12, -1 - bend), Vector2(24, -1)], 1.2, B)
		ok(P.why == "", "a bend of %.0f m: %s" % [bend, str(P.why)])
		var sum := 0.0
		for q in Quay.parts(P.poly):
			sum += Quay.size(PackedVector2Array(q))
		ok(absf(sum - float(P.area)) < 0.5, "its pieces make the whole (%.1f of %.1f)" % [sum, float(P.area)])
		ok(P.pts.all(func(q): return (P.poly as Array).has(q)), "its corners are where they were clicked")
		ok(not Geometry2D.triangulate_polygon(PackedVector2Array(P.poly)).is_empty(), "it can be paved")
		ok(str(Quay.plan([Vector2(0, -1), Vector2(12, -1 - bend), Vector2(24, -1)], 1.2, B)) == str(P), "and is the same every time")
	var c := Quay.cost(256.0)
	ok(int(c.stone) == 26 and int(c.coin) == 77, "price of 256 m2: %s" % str(c))
	ok(int(Quay.back(c, 0.5).stone) == 13, "half comes back")
	print("Quay tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
