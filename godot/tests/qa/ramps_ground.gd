extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## R2: a piazza's steps down to open ground made into a ramp in the game itself: the click, the words, walking on it, a lane drawn to its foot that
## lets a cart up, back to the same steps, a lane that is there first, a level changed, a quay built over its foot, a save and a load, a new game.
## (The buttons and the pointer are looked at by tests/qa/ramps.gd.) No window needed, some two minutes:
##   godot --headless --path godot -- --play --qa=res://tests/qa/ramps_ground.gd
## Prints what failed, then "Ramps on open ground, played: N checks, M failed".
const SLOT := "ramps-on-ground"
static var loading := {}
var m
var f
var checks := 0
var bad := 0


func run(main) -> void:
	m = main
	f = m.field
	var was := loading
	loading = {}
	if was.is_empty():
		await _bare()
		await _lane_first()
		await _levels()
		await _quay()
		await _town([])
		_click()
		loading = {"checks": checks, "bad": bad, "stands": _stands()}
		check(_ramp().has("o"), "a ramp to be saved")
		f.save_game(SLOT)
		f.load_game(SLOT)
		return
	checks = int(was.checks)
	bad = int(was.bad)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path(SLOT)))
	await _frames(6)
	check(_stands() == was.stands, "the same after a save and a load:\n%s\n%s" % [was.stands, _stands()])
	_click()
	check(_ramp().is_empty() and _flights().size() == 1, "and it can be steps again")
	_click()
	f.new_game()
	await _frames(4)
	check(Ramps.made.is_empty() and f.ramps().on_ground().is_empty(), "a new game has no ramps")
	print("Ramps on open ground, played: %d checks, %d failed" % [checks, bad])
	m.get_tree().quit(0 if bad == 0 else 1)


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		bad += 1
		print("FAILED: %s (the game says: %s)" % [what, _said()])


func _said() -> String:
	return str(f.game_ui.toast_label.text) if f.game_ui else ""


func _frames(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


func _town(lanes: Array) -> void:
	f.set_tool("select")
	f.new_game()
	f.place_service("fountain", Vector2(66, -66))
	Towns.book(0).purse = 5000
	for k in ["stone", "wood", "lime"]:
		Towns.book(0).stock[k] = 900
	for L in lanes:
		f.plots.add_path(L, false)
	await _settle()


func _settle() -> void:
	f.refresh()
	f.finish_steps()
	await _frames(4)


func _flights() -> Array:
	return f.pad_stairs(f.services[0])


func _ramp() -> Dictionary:
	var l: Array = f.ramps().on_ground()
	return l[0] if not l.is_empty() else {}


## A click on the piazza's steps, or on the ramp they have become.
func _click() -> void:
	var r := _ramp()
	var p := Vector2.ZERO
	var y := 0.0
	if r.is_empty():
		var st: Array = _flights()[0]
		p = (st[0] as Vector2).lerp(st[2], 0.5)
		y = (float(st[1]) + float(f.services[0].pad_y)) * 0.5
	else:
		p = Ramps._line(r, float(r.s1) + 1.0) - (r.f as Vector2) * float(r.wide) * 0.5
		y = Ramps.y_at(r, p)
	f._ray = [Vector3(p.x, y + 30.0, p.y), Vector3(0, -1, 0)]
	f._click_pos = p
	f.ramps().click()
	f.finish_steps()


func _stands() -> String:
	var r := _ramp()
	return str([var_to_str(Ramps.made.map(func(k): return [k.of, k.at, k["in"], k.get("foot"), k.get("turn"), k.get("slant"), k.get("clear"), k.get("ends")])), _flights(), r.get("pts"), r.get("ys"), r.get("met")])


func _cart(a: Vector2, b: Vector2) -> bool:
	var H: Households = f.walk_map()                             # (along the lanes and the paving alone: from door to door they may also cut across)
	var i := -1
	var j := -1
	for k in H._p.size():
		if H._pz[k] == -1 and (j < 0 or H._p[k].distance_to(b) < H._p[j].distance_to(b)):
			j = k
		if H._pz[k] >= 0 and not H._nb[k][0].is_empty() and (i < 0 or H._p[k].distance_to(a) < H._p[i].distance_to(a)):
			i = k
	return i >= 0 and j >= 0 and not is_inf(H.spread([[i, 0.0]], 0.2)[0][j])


## Walked from place to place, 5 cm at a time: the biggest step up or down.
func _jump(pts: Array) -> float:
	if pts.size() < 2:
		return INF
	var jump := 0.0
	var was: float = f.walk_y(pts[0])
	for i in pts.size() - 1:
		var n := maxi(1, ceili((pts[i] as Vector2).distance_to(pts[i + 1]) / 0.05))
		for k in range(1, n + 1):
			var y: float = f.walk_y((pts[i] as Vector2).lerp(pts[i + 1], float(k) / n))
			jump = maxf(jump, absf(y - was))
			was = y
	return jump


## Does a way go in or out through the ramp's side?
func _by_side(way: PackedVector2Array, r: Dictionary) -> bool:
	for k: float in [0.0, 1.0]:
		var a := Ramps._line(r, float(r.s1) + 0.2) - (r.f as Vector2) * float(r.wide) * k
		var b := Ramps._line(r, float(r.s2) - 0.2) - (r.f as Vector2) * float(r.wide) * k
		for i in range(1, way.size()):
			if Geometry2D.segment_intersects_segment(way[i - 1], way[i], a, b) != null:
				return true
	return false


func _bare() -> void:
	var W: Dictionary = RampTool.words()
	await _town([])
	var before := str(_flights())
	var st: Array = _flights()[0]
	check(_flights().size() == 1 and _ramp().is_empty(), "one flight down to the beach")
	var F := {}
	for g in f.ramps().flights():
		if g.of == "pad":
			F = g
	check(f.ramps().say(F).ends_with("Carts will use it once a lane or path reaches its foot.") and f.ramps().say(F).begins_with("Click to make these steps a ramp"), "pointed at, it says what a click does: %s" % f.ramps().say(F))
	_click()
	var r := _ramp()
	check(r.has("o") and _said() == str(W.made_alone), "a click makes them a ramp, and the words say what is still missing")
	check(_flights().is_empty(), "the steps are gone")
	check(float(r.grade) <= 0.2005, "1 in 5: there is room (%.3f)" % float(r.grade))
	check(_jump(r.pts) < 0.09, "one walks down it without a step (%.2f m)" % _jump(r.pts))
	check(absf(f.walk_y(r.tip) - float(r.land)) < 0.03 and absf(Ramps.surface(r, r.s2, float(r.wide) * 0.5) - f.walk_y(r.tip)) < 0.12, "its foot comes down on the ground as it lies")
	var draws: int = f.services_node.find_children("GroundRamp", "", true, false).size()
	check(draws == 1, "it is drawn, once (%d)" % draws)
	for s: float in [r.s1, (r.s1 + r.s2) * 0.5, r.s2 - 0.4, r.s2 + 0.4]:
		check(m.hill_grass.cover.wear_at(Ramps._line(r, s) - r.f * 1.2) > 0.9, "nothing grows %.1f m along it" % s)
	check(m.hill_grass.cover.wear_at(Ramps._line(r, r.s2 - 1.0) - r.f * 1.2) > 0.9, "nothing grows on it")
	var by := Ramps._line(r, (float(r.s1) + float(r.s2)) * 0.5)
	var on_it: Array = f.walk_map().hooks(by + r.f * 1.0, f.walk_y(by + r.f * 1.0)).map(func(h): return f.walk_map()._p[int(h[0])])
	check(on_it.all(func(p): return not Geometry2D.is_point_in_polygon(p, Ramps.shape(r))), "nobody beside it climbs over its wall: %s" % str(on_it))
	F = f.ramps().flights().filter(func(g): return g.of == "pad" and g.has("ramp"))[0]
	check(f.ramps().say(F).begins_with("A ramp, climbing 1 in 5. Click to have its steps back."), "pointed at, it says it is a ramp: %s" % f.ramps().say(F))
	# a lane drawn to its foot: led there, and the cart comes up
	var lead: Dictionary = f.entrance_lead((r.tip as Vector2) + Vector2(1.0, 0.6), true)
	check(lead.get("name") == "ramp" and (lead.point as Vector2).distance_to(r.tip) < 0.6, "a lane drawn near its foot is led to it")
	var shape := Ramps.shape(r)
	var on: Vector2 = Ramps._line(r, float(r.s2) + 8.0) - r.f * float(r.wide) * 0.5
	f.plots.add_path([lead.point, on], false)
	await _settle()
	r = _ramp()
	check(r.has("o") and Ramps.shape(r) == shape, "with a lane at its foot the ramp stays where it was: %s %s" % [str(shape), str(Ramps.shape(r))])
	check(f.pad_flights_all(f.services[0]).size() == 1, "and no second flight comes where the lane heads for the piazza")
	var end: Vector2 = f.plots.lines[0].pts[-1]
	check(_cart(f.services[0].at, end), "a cart gets from the piazza to the lane now")
	var way := Movers.route(f.walk_map(), Vector2(66, -72), end, 0.2)
	check(not _by_side(way, r) and Array(way).any(func(p): return Geometry2D.is_point_in_polygon(p, shape)), "over the ramp, from its head to its foot")
	check(_jump(Array(way)) < 0.2, "and without a step on the way (%.2f m)" % _jump(Array(way)))
	check(f.ramps().say(f.ramps().flights().filter(func(g): return g.of == "pad")[0]) == str(W["is"]) % "5", "the words say no more that a lane is missing: %s %s" % [f.ramps().say(f.ramps().flights().filter(func(g): return g.of == "pad")[0]), str(r.met)])
	_click()
	check(_ramp().is_empty() and str(_flights()) == before, "a click on it gives the very same steps back, with the lane there too:\n%s\n%s" % [before, str(_flights())])
	check(_said() == str(W.undone_off), "and the game says so, and that the lane ends off the steps now")
	check(not _cart(f.services[0].at, end), "and the cart stops again: %s" % str(Movers.route(f.walk_map(), Vector2(66, -72), end, 0.2)))
	_click()
	check(Ramps.shape(_ramp()) == shape or _ramp().has("o"), "a ramp once more")
	check(Ramps.made.size() == 1, "with one mark for it")


## A lane that came to the steps' foot first, at a slant, as in Adam's picture.
func _lane_first() -> void:
	await _town([[Vector2(68.9, -79.7), Vector2(62, -82.3), Vector2(56, -83.5), Vector2(52, -85)]])
	var before := str(_flights())
	var end: Vector2 = f.plots.lines[0].pts[-1]
	check(not _cart(f.services[0].at, end), "steps: no cart from that lane")
	var feet: float = f.lane_ys[0][20]
	_click()
	var r := _ramp()
	check(r.has("o") and _said() == str(RampTool.words().made), "with a lane at their foot: a ramp carts can use")
	if r.is_empty():
		return
	check(r.met.get("cart", false) and not r.has("unmet"), "the lane meets it at its foot")
	check(_cart(f.services[0].at, end), "a cart gets up it")
	if QA.has("tell"):
		var H: Households = f.walk_map()
		for h in H.hooks(Vector2(66, -72), H.y_of(Vector2(66, -72))):
			print("  from the piazza: %s height %.2f, place %d, network %d" % [H._p[int(h[0])], H._y[int(h[0])], H._pz[int(h[0])], H._net[int(h[0])]])
		var steep := 0.0
		for i in range(1, f.lane_ys[0].size()):
			steep = maxf(steep, absf(f.lane_ys[0][i] - f.lane_ys[0][i - 1]) / f.plots.lines[0].pts[i].distance_to(f.plots.lines[0].pts[i - 1]))
		print("  the lane is as steep as %.2f" % steep)
		var d: Array = H.spread([[H._p.find(r.tip), 0.0]], 0.2)[0]
		for i in H._p.size():
			if H._p[i].distance_to(r.tip) < 9.0:
				print("  from its foot: %d %s height %.2f, place %d, %s" % [i, H._p[i], H._y[i], H._pz[i], str(d[i])])
	for grade: float in [-1.0, 0.2]:
		for to: Vector2 in [end, f.plots.lines[0].pts[f.plots.lines[0].pts.size() / 2]]:
			var way := Movers.route(f.walk_map(), Vector2(66, -72), to, grade)
			check(way.size() > 1 and not _by_side(way, r), "over its foot, not through its side (to %s, %.1f): %s" % [to, grade, str(way)])
			check(_jump(Array(way)) < 0.36, "no jump on the way (%.2f m)" % _jump(Array(way)))
	check(f.lane_ys[0][20] == feet, "the lane keeps its heights")
	_click()
	check(str(_flights()) == before and Ramps.made.size() <= 1, "steps again, the same:\n%s\n%s" % [before, str(_flights())])


func _levels() -> void:
	await _town([])
	_click()
	var pts := str(_ramp().get("pts"))
	var s: Dictionary = f.services[0]
	var y := float(s.pad_y)
	var said: String = f.nudge_piazza(s, true)
	f.finish_steps()
	await _frames(4)
	var r := _ramp()
	check(r.is_empty() or (float(r.y) > y + 0.06 and float(r.grade) <= 0.2505 and absf(float(r.land) - f.walk_y(r.tip)) < 0.03), "the piazza raised (%s): a ramp from its new height, or steps" % said)
	f.nudge_piazza(f.services[0], false)
	f.finish_steps()
	await _frames(4)
	check(str(_ramp().get("pts")) == pts, "lowered again: the ramp as it was")
	for i in 30:
		if f.nudge_piazza(f.services[0], false) != "":
			break
		f.finish_steps()
	await _frames(2)
	r = _ramp()
	check(r.is_empty() or float(r.y) - float(r.low) > 0.24, "as low as it goes: still a ramp that goes down, or none")
	if r.is_empty():
		print("  as low as it goes: %s" % _said())
	check(f.services_node.find_children("GroundRamp", "", true, false).size() == f.ramps().on_ground().size(), "nothing left in the air")
	f.remove_service(f.services[0].at, f.services[0])
	f.finish_steps()
	await _frames(2)
	if f.services.is_empty():
		check(Ramps.made.is_empty(), "the piazza taken away: its ramp is forgotten")




func _quay() -> void:
	await _town([])
	_click()
	check(_ramp().has("o"), "a ramp on the beach")
	var why: String = f.quays().build(f.quays().look([Vector2(50, -90), Vector2(62, -88), Vector2(78, -80)]))
	await _settle()
	var slope: Array = f.quays().ways(f.quays().standing()[0]).filter(func(w): return str(w.kind) == "slope")
	check(why == "" and _ramp().is_empty() and slope.size() == 1, "a quay built where it came down: it is a ramp on the quay now (%s; %s)" % [str(Ramps.made), str(slope.size())])
	check(_flights().is_empty(), "and no steps beside it")
