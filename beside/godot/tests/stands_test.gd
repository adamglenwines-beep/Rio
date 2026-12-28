extends SceneTree
## N26: how a placed building sits on a slope (scripts/stands.gd, data/stands.json).
##   godot --headless --path . -s tests/stands_test.gd
var n := 0
var bad := 0
const AT := Vector2(100, 100)


func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)


func _init() -> void:
	(func() -> void:
		_all()
		print("%d checks, %d failed" % [n, bad])
		quit(1 if bad else 0)).call_deferred()


## Ground that falls `per` metres each metre towards `dir`, 20 m high at AT.
func _slope(dir: Vector2, per: float) -> Callable:
	return func(p: Vector2) -> float: return 20.0 - (p - AT).dot(dir) * per


func _all() -> void:
	Households.ready()
	Stands.ready()
	var none := func(_p: Vector2) -> String: return ""
	for kind: String in Stands.cfg.kinds:
		ok(Households.cfg.services.has(kind), "%s is a building of the game" % kind)
		var s := {"kind": kind, "at": AT, "turn": 0}
		var F := Stands.frame(s)
		ok(Stands.plan(s, _slope(F[2], 0.02), none).is_empty(), "%s: nearly level ground changes nothing" % kind)
		for per: float in [0.12, 0.2, 0.28]:
			for way in [F[2], F[1], -F[2]]:
				var land := _slope(way, per)
				s["own_stand"] = Stands.plan(s, land, none)
				var T: Dictionary = s.own_stand
				var name := "%s, ground falls %.2f towards %s" % [kind, per, way]
				if T.is_empty():
					ok(false, "%s: it gets a stand" % name)
					continue
				ok(absf(float(T.y) - 20.0) < 0.011, "%s: its floor is halfway (%.2f)" % [name, T.y])
				ok(not (T.way as Dictionary).is_empty(), "%s: there is a way in" % name)
				ok(float(T.m[0]) >= float(Stands.cfg.kinds[kind].front) - 0.001 and float(T.m[1]) > 0.5, "%s: paving before it and behind it %s" % [name, T.m])
				if (T.way as Dictionary).is_empty():
					continue
				var W: Dictionary = T.way
				var foot: float = float(W.y) - int(W.n) * float(Stands.cfg.steps.rise) if str(W.kind) != "into" else float(W.y)
				var p: Vector2 = W.pts[0]
				ok(absf(land.call(p) - foot) < 0.35, "%s: %s of %d steps ends at the ground (%.2f m off)" % [name, W.kind, W.n, land.call(p) - foot])
				# somebody who comes from any side walks in by that way, and never through the building
				for k in 8:
					var from := AT + Vector2.from_angle(k * PI / 4.0) * 16.0
					var w := Stands.walked(PackedVector2Array([from, AT]), {AT: s})
					var q: PackedVector2Array = w.path
					ok(q[0] == from and q[q.size() - 1] == AT, "%s: the way begins and ends where it did" % name)
					var over := 0
					var in_by := false
					for i in q.size():
						in_by = in_by or q[i].distance_to(W.at) < 0.35
						if not in_by and PiazzaShape.edge_dist(T.poly, q[i]) < -0.02:
							over += 1
					ok(in_by and over == 0, "%s, from side %d: in by the way in, not over the wall (%d)" % [name, k, over])
	# what stands beside it keeps its room: a house wall 1 m before the door, then one on every side
	var s := {"kind": "chapel", "at": AT, "turn": 0}
	var F := Stands.frame(s)
	var wall := func(p: Vector2) -> String: return "house" if (p - AT).dot(F[2]) > F[0].y + 1.0 else ""
	s["own_stand"] = Stands.plan(s, _slope(F[1], 0.15), wall)
	ok(Array(s.own_stand.poly).all(func(p: Vector2) -> bool: return wall.call(p) == ""), "the terrace keeps off what stands before it")
	var tight := func(p: Vector2) -> String:
		var u := p - AT
		return "house" if absf(u.dot(F[1])) > F[0].x + 0.3 or absf(u.dot(F[2])) > F[0].y + 0.3 else ""
	s["own_stand"] = Stands.plan(s, _slope(F[2], 0.15), tight)
	ok(Stands.has(s) and Array(s.own_stand.poly).all(func(p: Vector2) -> bool: return tight.call(p) == ""), "between houses it is only the building's own floor")
	# a lane right before the door on a slope: still a way in, by steps in the little room there is, and the floor no lower than that asks for
	for room: float in [0.7, 1.0, 1.5, 2.2]:
		for per: float in [0.12, 0.2]:
			var lane := func(p: Vector2) -> String: return "lane" if (p - AT).dot(F[2]) > F[0].y + room or absf((p - AT).dot(F[1])) > F[0].x + 0.35 else ""
			var T := Stands.plan(s, _slope(F[2], per), lane)
			ok(not (T.way as Dictionary).is_empty() and float(T.y) <= 20.001 and float(T.y) >= 20.0 - (F[0].y + 0.4) * per - 0.02, "a lane %.1f m before the door, ground falls %.2f: floor %.2f, way in %s" % [room, per, T.y, T.way.get("kind", "none")])
	ok(not Stands.knows({"kind": "well", "at": AT}) and not Stands.knows({"kind": "chapel", "at": AT, "over_water": true}), "no terrace for a well, or for one over the water")
	var far := PackedVector2Array([AT + Vector2(40, 0), AT + Vector2(60, 0)])
	ok(Stands.walked(far, {AT: s}).is_empty(), "somebody who goes elsewhere is left alone")
	_planted()


## Ground he has planted stays his: the paving round a building keeps off it (Stands.town asks Terraces.planted_at).
func _planted() -> void:
	PlotField.land = "island"
	PlotField.hill = true
	Island.ready()
	PlotField.valley_parts(0.0, 0.0)
	Terraces.ready()
	var mid := Terraces.snap(Vector2(84, 20))
	var plan := Terraces.Draft.new(Terraces.run(mid, false, 12.0)[-1], Callable(), mid.K).to(Terraces.run(mid, true, 12.0)[-1])
	var w := Terraces.add(plan)
	w["built"] = 1.0
	for crop: String in ["", "vines"]:
		w["crop"] = crop
		var squares := 0
		for x in range(-40, 41):
			for z in range(-40, 41):
				squares += int(Terraces.planted_at(Vector2(84 + x, 20 + z)))
		ok(squares == (0 if crop == "" else roundi(Terraces.area(w))), "a terrace wall with '%s': %d squares are planted, its flat ground has %.0f" % [crop, squares, Terraces.area(w)])
