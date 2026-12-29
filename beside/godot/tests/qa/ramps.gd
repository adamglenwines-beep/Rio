extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## R1: steps made into ramps with the real mouse and keys: the Logistics button, what the game says of a flight under the pointer, the click, a
## cart that could not get down before and can now, back again, a refusal, a stepped lane, a save and a load, and a ramp that no longer fits. It
## starts a new game, so it needs no save; it needs a window, as real clicks do:
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility \
##     --resolution 1600x900 -- --play --qa=res://tests/qa/ramps.gd
## Prints what failed, then "Ramps by hand: N checks, M failed" (about a minute). Pictures are taken by tests/qa/ramps_shot.gd.

const QUAY := [Vector2(50, -90), Vector2(62, -88), Vector2(78, -80)]
const SLOT := "ramps-by-hand"
static var loading := {}               # what the script wants to know once the game is loaded (loading starts it again)
var m
var f
var checks := 0
var bad := 0


func run(main) -> void:
	m = main
	f = m.field
	m.get_viewport().disable_3d = true                          # (the clicks work without the picture, which takes seconds a frame here)
	var was := loading
	loading = {}
	if was.is_empty():
		await _town()
		await _quay_steps()
		await _lane_steps()
		await _refused()
		await _long_lane()
		loading = {"checks": checks, "bad": bad, "stands": _stands()}
		check(Ramps.made.size() == 2, "two ramps to be saved")
		f.save_game(SLOT)
		f.load_game(SLOT)
		return
	checks = int(was.checks)
	bad = int(was.bad)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path(SLOT)))
	await _frames(6)
	if _stands() != was.stands:
		print(was.stands, "\n", _stands())
	check(_stands() == was.stands, "the ramps are the same after a save and a load")
	await _lost()
	await _new_game()
	print("Ramps by hand: %d checks, %d failed" % [checks, bad])
	m.get_tree().quit(0 if bad == 0 else 1)


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		bad += 1
		print("FAILED: %s (the game says: %s)" % [what, str(f.note).replace("\n", " / ")])


func _frames(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


func P():
	return m.play("play_test")


func _town() -> void:
	f.set_tool("select")
	f.new_game()
	f.place_service("fountain", Vector2(66, -66))
	Towns.book(0).purse = 5000
	for k in ["stone", "wood", "lime"]:
		Towns.book(0).stock[k] = 900
	f.plots.add_path([Vector2(72, -58), Vector2(86, -58), Vector2(93, -46), Vector2(95, -28), Vector2(92, -8), Vector2(92, 12)], false)
	f.plots.add_path([Vector2(72, -58), Vector2(46, -86)], false)
	f.plots.add_path([Vector2(93, -46), Vector2(84, -48), Vector2(64, -48)], false)
	f.refresh()
	var why: String = f.quays().build(f.quays().look(QUAY))
	check(_quay().size() > 0, "a quay by the piazza: %s" % why)
	f.refresh()
	f.finish_steps()
	f.show_town(0)
	await _frames(4)
	f.game_ui.update()
	await _frames(2)


func _quay() -> Dictionary:
	return f.quays().standing()[0] if not f.quays().standing().is_empty() else {}


func _kinds() -> Array:
	return f.quays().ways(_quay()).map(func(w): return str(w.kind))


func _stands() -> String:
	return str([Ramps.made.map(func(r): return [r.of, r.at, r.get("a"), r.get("b")]), f.quays().ways(_quay()).map(func(w): return [str(w.kind), str(w.pts), str(w.ys)]), f.lane_ys.map(func(y): return "%.3f" % y[y.size() / 2]), range(f.plots.lines.size()).map(func(i): return Array(f.ramps().lane_ramp(i)).count(1))])


## Where a spot at a height is on the screen.
func _at(q: Vector2, y: float) -> Vector2:
	return m.get_viewport().get_camera_3d().unproject_position(Vector3(q.x, y, q.y))


func _way(kind: String) -> Dictionary:
	for w in f.quays().ways(_quay()):
		if str(w.kind) == kind:
			return w
	return {}


## Down a way over a ramp or steps, every 10 cm: the biggest jump, and how far it stands off the height given for it.
func _walked(pts: Array) -> float:
	var jump := 0.0
	var was: float = f.walk_y(pts[0])
	for i in pts.size() - 1:
		var n := maxi(1, ceili((pts[i] as Vector2).distance_to(pts[i + 1]) / 0.1))
		for k in range(1, n + 1):
			var y: float = f.walk_y((pts[i] as Vector2).lerp(pts[i + 1], float(k) / n))
			jump = maxf(jump, absf(y - was))
			was = y
	return jump


## Every way from the lanes and the piazza near by to spots on the quay round the ramp's head, and to the quay's own spot, on foot and with a cart:
## [how many, where one of them drops or climbs 0.35 m or more within 5 cm, beside this ramp].
func _drops(q: Dictionary, r: Dictionary) -> Array:
	var shape := Ramps.shape(r)
	var poly := PackedVector2Array(q.poly)
	var head: Vector2 = r.pts[0]
	var to := [q.at]
	for i in 200:
		var p := head + Vector2.from_angle(i * 2.4) * sqrt(i) * 0.6
		if Geometry2D.is_point_in_polygon(p, poly) and Quay.away(shape, p) > 0.9 and f.quays().things(q).all(func(t): return Quay.away(PackedVector2Array(t.poly), p) > 0.9) and to.all(func(o): return p.distance_to(o) > 1.5):
			to.append(p)
	var from := []
	for L in f.plots.lines:
		for i in range(0, L.pts.size(), 3):
			if (L.pts[i] as Vector2).distance_to(q.at) < 45.0:
				from.append(L.pts[i])
	for i in 16:
		from.append((f.services[0].at as Vector2) + Vector2.from_angle(i * 1.3) * (2.0 + i % 6))
	var n := 0
	var bad_at := []
	for a in from:
		for b in to.slice(0, 9):
			for grade: float in [-1.0, 0.2]:
				var way := Movers._fine(Movers.route(f.walk_map(), a, b, grade), 0.05)
				n += int(way.size() > 1)
				for i in range(1, way.size()):
					if Quay.away(shape, way[i]) < 2.5 and absf(f.walk_y(way[i]) - f.walk_y(way[i - 1])) > 0.35:
						bad_at.append([a, b, grade, way[i]])
						break
	return [n, bad_at]


func _quay_steps() -> void:
	var W: Dictionary = RampTool.words()
	var q := _quay()
	var on_quay: Vector2 = q.at
	var piazza := Vector2(66, -72)
	var before := str(f.quays().ways(q))
	var laid := str(f.quays().things(q))
	var stood: Array = f.quays().things(q).duplicate()
	await P()._in_look(Vector2(62, -80), 45.0)
	check(_kinds().has("stairs") and _kinds().has("steps"), "two flights down to it: %s" % str(_kinds()))
	check(not f._cart_way(piazza, on_quay), "a cart cannot get down to the quay")
	check(await P()._in_press("Tool_logistics") and f.tool == "logistics", "the button Logistics is on the screen and answers")
	check(f.game_ui.find_child("Logistics_ramp", true, false) != null and f.ramps().on, "in it one tool, picked already: Steps into a ramp")
	check(f.game_ui.strip_hint.text.contains(str(W.hint)), "it says what to do: %s" % f.game_ui.strip_hint.text)
	await P()._in_move(_at(Vector2(74, -70), 2.2))              # on the piazza, by no steps
	check(f.ramps().under().is_empty() and f.preview_mi.mesh.get_surface_count() == 0, "nothing lights up on the open piazza")
	var st := _way("stairs")
	var mid: Vector2 = (st.top as Vector2).lerp(st.head, 0.5)
	await P()._in_move(_at(mid, (float(st.ys[0]) + float(st.head_y)) * 0.5))
	check(not f.ramps().under().is_empty(), "the flight under the pointer is found")
	check(str(f.note).begins_with("Click to make these steps a ramp: 5.5 m long, climbing 1 in 5."), "and it says what it would become")
	check(f.preview_mi.mesh.get_surface_count() > 0, "the ramp is shown")
	await P()._in_click(_at(mid, (float(st.ys[0]) + float(st.head_y)) * 0.5))
	await _frames(4)
	check(_kinds().count("slope") == 1 and not _kinds().has("stairs"), "a click makes it a ramp: %s" % str(_kinds()))
	check(str(f.note).contains(str(W.made)) or str(f.game_ui.toast_label.text) == str(W.made), "and the game says so")
	check(f.pad_stairs(f.services[0]).is_empty(), "the piazza's steps are gone")
	check(f._cart_way(piazza, on_quay), "now a cart gets down to the quay")
	var r := _way("slope")
	check(_walked(r.pts) < 0.09, "one walks down it without a step (%.2f m at most)" % _walked(r.pts))
	var route := Movers.route(f.walk_map(), piazza, on_quay, 0.2)
	var shape := Ramps.shape(r)
	var side := false
	for i in route.size() - 1:                                  # over its ends only: never in at its open side
		var a: Vector2 = Ramps._line(r, r.s0) + r.f * 0.02
		var b: Vector2 = Ramps._line(r, r.s2) + r.f * 0.02
		side = side or Geometry2D.segment_intersects_segment(route[i], route[i + 1], a, b) != null
	check(not side and Array(route).any(func(p): return Geometry2D.is_point_in_polygon(p, shape)), "the cart takes the ramp from its head to its foot, not over its side")
	var drops := _drops(q, r)
	check(drops[0] > 50 and drops[1].is_empty(), "nobody steps off the ramp's head or its side on the way to the quay (%d trips, %s)" % [drops[0], str(drops[1].slice(0, 3))])
	for t in f.quays().things(q):
		check(Geometry2D.intersect_polygons(PackedVector2Array(t.poly), shape).is_empty(), "no gear stands in the ramp")
	var by: PackedVector2Array = Geometry2D.offset_polygon(shape, 1.19)[0]
	var now: Array = f.quays().things(q).map(func(t): return str(t))
	for t in stood:
		var bollard := str(t.props[0][0]) == "bollard_stone"
		var clear := Array(t.poly).all(func(v): return Quay.away(shape, v) > 2.4)
		check(now.has(str(t)) or not bollard and not clear, "%s stays where it stood" % ("a bollard" if bollard else "gear out of the ramp's way"))
	for t in f.quays().things(q):
		check(Geometry2D.intersect_polygons(PackedVector2Array(t.poly), by).is_empty(), "1.2 m free between the ramp and %s" % str(t.props[0][0]))
	var least := INF                                            # nobody sinks at its head: every centimetre from 1 m before it to 1 m past it
	for side2: float in [-0.5, 0.0, 0.5]:
		for k in 201:
			var d := (k - 100) * 0.01
			least = minf(least, f.walk_y(r.top + r["in"] * d + (r["in"] as Vector2).orthogonal() * side2) - (Ramps.height(r, d) if int(r.turn) == 0 else float(r.y)))
	check(least > -0.03, "nobody sinks at its head (%.2f m)" % least)
	await P()._in_move(_at(Ramps._line(r, r.s1 + 1.0) - r.f * 0.9, r.y - 0.2))
	check(str(f.note) == str(W["is"]) % "5", "pointed at, it says it is a ramp")
	await P()._in_click(_at(Ramps._line(r, r.s1 + 1.0) - r.f * 0.9, r.y - 0.2))
	await _frames(4)
	check(str(f.quays().ways(q)) == before and str(f.quays().things(q)) == laid, "a click on it gives the very same steps back, and all stands where it did")
	check(not f._cart_way(piazza, on_quay), "and the cart stops again")
	await P()._in_click(_at(mid, (float(st.ys[0]) + float(st.head_y)) * 0.5))   # a ramp once more, for the save
	await _frames(4)
	check(Ramps.made.size() == 1, "a ramp again")
	await P()._in_key(KEY_ESCAPE)
	check(f.tool == "select" and f.preview_mi.mesh.get_surface_count() == 0, "Esc ends it")
	await P()._in_click(_at(Ramps._line(r, r.s1 + 1.0) - r.f * 0.9, r.y - 0.2))
	check(Ramps.made.size() == 1, "without the tool a click leaves the ramp alone")
	await P()._in_key(KEY_ESCAPE)


func _lane_steps() -> void:
	await P()._in_look(Vector2(74, -62), 45.0)
	await P()._in_key(KEY_J)
	check(f.tool == "logistics", "its key, J")
	var a := _on_lane(Vector2(75.97, -58.34))
	var ys: PackedFloat32Array = f.lane_ys[0]
	var feet := str(f.plots.houses.map(func(h): return [h.m, h.get("floor_y", 0.0)]))
	await P()._in_click(a)
	await _frames(4)
	check(Ramps.made.size() == 2 and Array(f.ramps().lane_ramp(0)).count(1) >= 2, "a click on steps in a lane that are no steeper than 1 in 4")
	check(f.lane_ys[0] == ys and str(f.plots.houses.map(func(h): return [h.m, h.get("floor_y", 0.0)])) == feet, "the lane keeps its heights, and the doors beside it theirs")
	f.walk_y(Vector2(75.97, -58.34))
	check(not f.walk_steps, "people walk on it as on a slope")
	Ramps.made[1].at += Vector2(3, 0)                            # (as if the flight had grown since)
	Ramps.version += 1
	await P()._in_click(a)
	await _frames(4)
	check(Ramps.made.size() == 1 and f.ramps().lane_ramp(0).is_empty(), "a second click: steps again, though its middle lies elsewhere now")
	await P()._in_click(a)
	await _frames(4)


## A longer flight in a lane, 11 m of it: the steps stop a cart there, the ramp does not.
func _long_lane() -> void:
	await P()._in_look(Vector2(76, -50), 45.0)
	await P()._in_key(KEY_J)
	var n := Ramps.made.size()
	check(_lane_cart().is_empty(), "a cart cannot go up a stepped lane")
	await P()._in_click(_on_lane(Vector2(77.5, -48.1)))
	await _frames(4)
	check(Ramps.made.size() == n + 1 and _lane_cart().size() >= 2, "made a ramp, a cart goes up it")
	await P()._in_click(_on_lane(Vector2(77.5, -48.1)))
	await _frames(4)
	check(Ramps.made.size() == n and _lane_cart().is_empty(), "and steps again, it does not")
	await P()._in_key(KEY_ESCAPE)


## A cart's way along that lane, from below its steps to above them, on that lane alone (a detour would hide the steps).
func _lane_cart() -> PackedVector2Array:
	var H := Households.new()
	H.set_lanes([f._hh_lanes()[2]], [])
	return Movers.route(H, Vector2(85.0, -47.8), Vector2(70.5, -48.2), float(Carrying.cfg.cart_grade))


func _on_lane(q: Vector2) -> Vector2:
	return _at(q, f.walk_y(q))


func _refused() -> void:
	var n := Ramps.made.size()
	await P()._in_click(_on_lane(Vector2(69.6, -60.6)))
	check(Ramps.made.size() == n and str(f.game_ui.toast_label.text).begins_with("Too steep for a ramp"), "a lane that is too steep says so: %s" % str(f.game_ui.toast_label.text))
	await P()._in_click(_on_lane(Vector2(86, -57.5)))
	check(Ramps.made.size() == n and str(f.game_ui.toast_label.text) == str(RampTool.words().none), "a click where there are no steps")
	await P()._in_key(KEY_ESCAPE)


## The piazza's flight goes when its quay goes: the ramp with it. And something that takes its room gives the steps back, and the game says so.
func _lost() -> void:
	var s := _quay()
	var r := _way("slope")
	f._standing.append({"poly": [Ramps._line(r, r.s2 - 1.0), Ramps._line(r, r.s2 + 1.0), Ramps._line(r, r.s2 + 1.0) - r.f * 2.0, Ramps._line(r, r.s2 - 1.0) - r.f * 2.0], "m": r.top})   # (as if a house stood there)
	f._standing_no += 1
	var second: Dictionary = f.ramps()._offer_quay(s, r.was)
	f.ramps().tidy()
	check(second.has("o") == (Ramps.made.size() == 2), "with something in its way it lies elsewhere, or is steps again")
	f._standing.pop_back()
	f._standing_no += 1
	if Ramps.made.size() == 2:
		check(str(_way("slope").pts) == str(r.pts), "and where it was, when that is gone")
	# the piazza raised and lowered: the ramp is worked out again
	var piazza: Dictionary = f.services[0]
	var said: String = f.nudge_piazza(piazza, true)
	await _frames(4)
	var up := _way("slope")
	check(said == "" and not up.is_empty() and float(up.y) > float(r.y) + 0.05 and float(up.grade) <= 0.2501, "the piazza raised: a ramp from its new height (%s)" % said)
	f.nudge_piazza(piazza, false)
	await _frames(4)
	check(str(_way("slope").get("pts")) == str(r.pts), "lowered again: the ramp as it was")
	await _piazzetta()
	# a quay built beside it
	var why: String = f.quays().build(f.quays().look([Vector2(78, -80), Vector2(88, -74)]))
	f.refresh(false)
	await _frames(4)
	check(why == "" and f.quays().standing().size() == 2, "a quay beside it: %s" % why)
	check(Ramps.made.size() == 2 and not _way("slope").is_empty(), "a quay built beside it: the ramp stays")
	# all of the paving taken: the steps come back, and the game says so
	var was: Dictionary = r.was
	var in_: Vector2 = was["in"]
	var c: Vector2 = (was.get("head", was.top) as Vector2) + in_ * 2.9
	var side := in_.orthogonal() * 20.0
	var poly := []
	for k in 21:
		poly.append(c + side * (k - 10) * 0.1)
	f._standing.append({"poly": poly + [c + side + in_ * 12.0, c - side + in_ * 12.0], "m": c})
	f._standing_no += 1
	f.quays().forget()
	f.ramps().tidy()
	var t := str(f.game_ui.toast_label.text)
	check(Ramps.made.size() == 1 and _way("slope").is_empty() and t.begins_with("A ramp no longer fits where it was, so its steps are back."), "no room any more: %s" % t)
	check(not _way("stairs").is_empty(), "the steps are back")
	f._standing.pop_back()
	f._standing_no += 1
	f.quays().forget()
	var st := _way("stairs")
	Ramps.add({"of": "quay", "at": st.get("head", st.top)})
	f.refresh(false)
	check(Ramps.made.size() == 2 and not _way("slope").is_empty(), "a ramp once more")
	f.remove_service(s.at, s)
	await _frames(4)
	f.refresh(false)
	await _frames(4)
	check(Ramps.made.size() == 1, "the quay taken away: its ramp is forgotten")


## A piazzetta laid on the quay, by the ramp and in its place: a ramp that is one, or the steps back.
func _piazzetta() -> void:
	var at: Array = Ramps.made.duplicate(true)
	var laid := 0
	var gone := 0
	for x in range(56, 80, 4):
		for z in range(-90, -72, 3):
			var n: int = f.services.size()
			f.place_service("piazzetta", Vector2(x, z))
			f.refresh(false)
			if f.services.size() == n:
				continue
			laid += 1
			var g: Dictionary = f.services[-1]
			for w in f.quays().ways(_quay()):
				if str(w.kind) == "slope":
					check(float(w.y) - float(w.low) > 0.3 and float(w.long) > 1.0 and float(w.grade) <= 0.2501, "a piazzetta at %d, %d: the ramp is still one: %.2f m down in %.2f m" % [x, z, w.y - w.low, w.long])
					check(Array(Ramps.shape(w)).all(func(q): return not Towns.on_piazza(g.at, q)), "a piazzetta at %d, %d: the ramp does not lie on it" % [x, z])
			if Ramps.made.size() < at.size():
				gone += 1
				print("  a piazzetta at %d, %d: %s" % [x, z, str(f.game_ui.toast_label.text)])
			f.remove_service(g.at, g)
			f.refresh(false)
			if Ramps.made.size() < at.size():
				check(str(f.game_ui.toast_label.text).begins_with("A ramp no longer fits where it was, so its steps are back."), "and the game says so")
				Ramps.made = at.duplicate(true)
				Ramps.version += 1
				f.refresh(false)
	check(laid > 5, "piazzettas laid by the ramp: %d, and %d times the steps came back" % [laid, gone])
	print("Ramps: %d piazzettas laid on or by the quay, %d times the steps came back" % [laid, gone])
	check(Ramps.made.size() == at.size() and not _way("slope").is_empty(), "the ramp again when they are gone")
	await _frames(2)


func _new_game() -> void:
	f.set_tool("select")
	f.new_game()
	await _frames(4)
	check(Ramps.made.is_empty(), "a new game has no ramps")
