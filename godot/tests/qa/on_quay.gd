extends RefCounted
## KA9 (28 Dec 2026): every placed building once on a straight, a curved and a cornered quay, with the real mouse, in a new town of the script's own. Looks whether it stands
## wholly on the paving with its door free, whether people get to that door, whether berths and ways on are what they were, and whether all of it is the same after a save and a load.
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1600x900 -- --play --plotdraw --askplots
##     --qa=res://tests/qa/on_quay.gd [--shapes=straight,curved,cornered,wide,wide-curved] [--out=<dir>: pictures too, one shape at a time (PC renderer)]
const QA := preload("res://tests/qa/qa.gd")
const LANE := [Vector2(72, -58), Vector2(86, -58), Vector2(93, -46), Vector2(95, -28), Vector2(92, -8), Vector2(92, 20), Vector2(88, 42), Vector2(75, 58), Vector2(58.6, 67.6), Vector2(44.2, 77), Vector2(33, 88)]
const SHAPES := {
	"straight": [[Vector2(113.3, -31), Vector2(113, -4)], [false]],
	"curved": [[Vector2(101, 40), Vector2(108, 30), Vector2(110, 20), Vector2(108, 8)], [true, true, true]],
	# only here is the paving deep enough for the two churches (17 m)
	"wide": [[Vector2(46.8, 105.9), Vector2(68.0, 84.7)], [false]],
	"wide-curved": [[Vector2(46.1, 105.2), Vector2(57.4, 95.3), Vector2(67.3, 84.0)], [true, true]],
	"cornered": [[Vector2(41, 100.2), Vector2(46.8, 105.9), Vector2(68.0, 84.7)], [false, false]]}
const FROM := Vector2(92.5, -46)          # somebody on the lane
const SLOT := "on-quay"
static var loading := {}
var m
var f
var play
var out := ""
var checks := 0
var bad := 0
var quay := {}
var was := {}                               # the quay before anything stood on it
var tally := []


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		bad += 1
		print("QUAY FAILED: %s (the game says: %s)" % [what, str(f.note).replace("\n", " / ")])


func _frames(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


func run(main) -> void:
	m = main
	f = m.field
	play = m.play("play_test")
	out = QA.arg("out", "")
	m.get_viewport().disable_3d = true
	if not loading.is_empty():
		var L := loading
		loading = {}
		checks = L.checks
		bad = L.bad
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path(SLOT)))
		await _frames(20)
		check(_all() == L.all, "all stands as it did after a save and a load")
		if _all() != L.all:
			var i := 0
			while i < mini(_all().length(), (L.all as String).length()) and _all()[i] == L.all[i]:
				i += 1
			print("QUAY before: ...%s\nQUAY after: ...%s" % [(L.all as String).substr(maxi(0, i - 80), 300), _all().substr(maxi(0, i - 80), 300)])
		was = L.was
		quay = f.quays().standing()[-1]
		await _emptied(str(L.shape))
		_end()
		return
	f.set_tool("select")
	f.new_game()
	f.place_service("fountain", Vector2(66, -66))
	Towns.book(0).purse = 90000
	for k in ["stone", "wood", "lime"]:
		Towns.book(0).stock[k] = 9000
	Origins.gain(Towns.book(0), "portoro", 40)               # (the church wants some)
	f.plots.add_path(LANE, false)
	f.place_service("dock", Vector2(104, -52))
	f.refresh()
	f.finish_steps()
	f.show_town(0)
	Growth.speed = "paused"
	QuayLaying.on()
	QuayLaying.cfg["at_once"] = false
	await _frames(6)
	var shapes := QA.arg("shapes", "straight,curved,cornered,wide,wide-curved").split(",")
	for shape in shapes:
		await _quay(shape)
		if quay.is_empty():
			continue
		_with_stairs(shape)
		await _all_kinds(shape, shape == shapes[-1])
		if shape != shapes[-1]:
			for s in f.services.filter(func(s): return s.kind == "dock" and f.quays().holds(quay) != ""):
				f.remove_service(s.at, s)
			f.remove_service(quay.at, quay)
			f.finish_steps()
			check(f.quays().standing().is_empty(), "%s: the empty quay is taken away" % shape)
	_end()


func _end() -> void:
	print("On a quay: %d checks, %d failed: %s" % [checks, bad, "PASS" if bad == 0 else "FAIL"])
	m.get_tree().quit(0 if bad == 0 else 1)


func _at(q: Vector2) -> Vector2:
	return m.get_viewport().get_camera_3d().unproject_position(Vector3(q.x, maxf(PlotField.height(q.x, q.y), 0.0), q.y))


## The quay, drawn with clicks.
func _quay(shape: String) -> void:
	var S: Array = SHAPES[shape]
	await play._in_look((S[0][0] + S[0][-1]) * 0.5, 75.0, 0.0)
	var had: int = f.quays().standing().size()
	await play._in_build("quay")
	for i in S[0].size():
		if i > 0 and f.quays().curved != S[1][i - 1]:
			f.quays().bend(S[1][i - 1])
		await play._in_click(_at(S[0][i]))
	await play._in_key(KEY_ENTER)
	await _frames(6)
	f.finish_steps()
	var Q: Array = f.quays().standing()
	quay = Q[-1] if Q.size() > had else {}
	check(not quay.is_empty(), "%s: the quay is built" % shape)
	if quay.is_empty():
		return
	check(f.quays().joined(quay), "%s: a way leads on to it" % shape)
	if not shape.begins_with("wide"):                           # (the trade post wants a dock within 45 m)
		_dock()
	was = _quay_is()
	if shape in ["straight", "curved"]:
		var no: Dictionary = OnQuay.fit(f, "church", quay.at, 0)
		check(str(no.why) != "", "%s: too small for a church" % shape)
		print("QUAY %s: a church: %s" % [shape, no.why])
	print("QUAY %s: %.0f m2, ways on: %s" % [shape, quay.area, f.quays().ways(quay).map(func(w): return w.kind)])


func _quay_is() -> Dictionary:
	return {"poly": str(quay.poly), "ways": str(f.quays().ways(quay).filter(func(w): return w.kind != "level").map(func(w): return [w.kind, w.pts])), "a way on": f.quays().joined(quay), "berths": str(f.moorings().room_words(f.quays().hosts(quay)))}


func _all() -> String:
	return str(f.services.map(func(s): return [s.kind, s.at, s.get("face"), s.get("turn"), s.get("on_quay"), snappedf(float(s.get("y", 0.0)), 0.001), s.get("poly")])) + str(f.quays().ways(f.quays().standing()[-1]).map(func(w): return [w.kind, w.pts]))


func _kinds() -> Array:
	var out_ := []
	for g in f.game_ui.build_groups():
		for k in g.kinds:
			if OnQuay.knows(k) and not out_.has(k):
				out_.append(k)
	out_.sort_custom(func(a, b): return _size(a) > _size(b))
	return out_


func _size(kind: String) -> float:
	var R := OnQuay.room(kind)
	return (R[2] - R[0]) * (R[3] - R[1])


## A place on the quay where the game would let this kind stand, or INF.
func _place(kind: String) -> Vector2:
	var box := Quay.box_of(PackedVector2Array(quay.poly))
	var n := 16
	for k in n * n:
		var i := (k * 37) % (n * n)
		var p := box.position + box.size * Vector2((i % n + 0.5) / n, (i / n + 0.5) / n)
		if Geometry2D.is_point_in_polygon(p, PackedVector2Array(quay.poly)) and str(OnQuay.fit(f, kind, p, 0).why) == "" and f.place_service(kind, p, false, true) == "":
			return p
	return Vector2.INF


## N5: the player's own flight from the quay's edge and a building on the quay keep off each other, whichever comes first.
func _with_stairs(shape: String) -> void:
	var S = f.stairs()
	S.patience_ms = 1000.0
	var ring := PackedVector2Array(quay.poly)
	var tried := 0
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		var n := int(a.distance_to(b) / 1.5)
		for k in n:
			var q := a.lerp(b, (k + 0.5) / n)
			var F := _flight_at(q)
			if F.is_empty() or F.has("why") or F.on != "quay" or tried >= 4:
				continue
			# a building first: no flight where its door or wall is
			for kind in ["mill", "store_house"]:
				var at: Vector2 = (F.top as Vector2) - (F.way as Vector2) * 1.6
				var got := OnQuay.fit(f, kind, at, 0)
				if got.is_empty() or got.why != "" or f.place_service(kind, at) != "":
					continue
				f.finish_steps()
				var s: Dictionary = f.services[-1]
				var G := _flight_at(F.top)
				var free: bool = G.is_empty() or G.has("why") or not OnQuay.at_head(f, quay, G.top, G.way, float(G.half))
				check(free, "%s: no flight where a %s stands: %s" % [shape, kind, G.get("why", "none")])
				f.remove_service(s.at, s)
				f.finish_steps()
				# the flight first: the building goes beside it or says why
				F = _flight_at(F.top)
				if F.is_empty() or F.has("why"):
					continue
				S.build(F)
				f.finish_steps()
				var mine: Array = f.quays().ways(quay).filter(func(w): return w.has("own"))
				check(not mine.is_empty(), "%s: the flight is one of the quay's ways" % shape)
				var why: String = f.place_service(kind, at)
				if why == "":
					f.finish_steps()
					s = f.services[-1]
					check(not OnQuay.at_head(f, quay, F.top, F.way, float(F.half)), "%s: a %s keeps off the flight" % [shape, kind])
					check(f.quays().ways(quay).filter(func(w): return w.has("own")).size() == mine.size(), "%s: the flight is still a way on" % shape)
					f.remove_service(s.at, s)
				for w in mine:
					S.remove(w.own)
				f.finish_steps()
				tried += 1
				print("QUAY %s: a flight at %s and a %s: %s" % [shape, F.top, kind, why if why != "" else "beside it at %s" % s.at])
				F = _flight_at(F.top)
				if F.is_empty() or F.has("why"):
					break
	print("QUAY %s: %d flights tried with a building" % [shape, tried])
	check(_quay_is() == was, "%s: after the flights the quay is what it was" % shape)


func _flight_at(q: Vector2) -> Dictionary:
	f._hover = q
	f._hover_ok = true
	f._ray = [Vector3(q.x, PlotField.height(q.x, q.y) + 50.0, q.y), Vector3.DOWN]
	return f.stairs().look()


func _dock() -> void:
	if f.services.any(func(s): return s.kind == "dock" and (s.at as Vector2).distance_to(quay.at) < 38.0):
		return
	for r in range(20, 38, 3):
		for k in 48:
			var p: Vector2 = quay.at + Vector2.from_angle(TAU * k / 48.0) * r
			if f.place_service("dock", p, false, true) == "":
				f.place_service("dock", p)
				f.finish_steps()
				return
	print("QUAY no dock near the quay")


func _all_kinds(shape: String, last: bool) -> void:
	if shape in ["straight", "curved"]:                         # what does not fit is told before the click, and a click builds nothing
		for kind in (["church", "mill"] if shape == "straight" else ["church"]):
			var p: Vector2 = quay.at if kind == "church" else quay.at.move_toward(PackedVector2Array(quay.pts)[0], 60.0)
			var many: int = f.services.size()
			await play._in_look(p, 60.0, 0.0)
			await play._in_build(kind)
			await play._in_move(_at(p))
			await _frames(2)
			var no: Dictionary = f._ghost.duplicate()
			if kind == "church":
				check(str(no.why) != "" and str(f.note).contains(str(no.why)), "%s: the ghost of a church says why not: %s" % [shape, no.why])
				if out != "":
					await _ghost_picture(shape, "church", no)
				await play._in_click(_at(p))
				check(f.services.size() == many, "%s: and the click builds no church" % shape)
			else:                                                  # (at the quay's end by the water: it goes to the nearest spot with room)
				check(str(no.why) == "" and (no.at as Vector2).distance_to(p) > 0.5, "%s: a mill pointed at the edge moves in: %s %s" % [shape, no.why, no.at])
			await play._in_key(KEY_ESCAPE)
	var kinds := _kinds().filter(func(k): return shape == "cornered" or k.begins_with("church") == shape.begins_with("wide"))
	var put := []
	var rounds := []
	var asked := {}                                            # where the pointer was for each
	var n := 0
	for kind in kinds:
		var p := _place(kind)
		if p == Vector2.INF and not put.is_empty():
			rounds.append(put.map(func(s): return [s.kind, s.at, asked[s.at]]))
			await _emptied(shape)
			put = []
			p = _place(kind)
		if p == Vector2.INF:
			check(false, "%s: no room for a %s, even on the empty quay" % [shape, kind])
			continue
		await play._in_look(p, 60.0, 0.0)
		var why: String = await play._in_build(kind)
		check(why == "", "the card of a %s: %s" % [kind, why])
		await play._in_move(_at(p))
		await _frames(2)
		var g: Dictionary = f._ghost.duplicate()
		check(str(g.get("why", "none")) == "", "%s: the ghost of a %s says it may stand there: %s" % [shape, kind, g.get("why", "no ghost")])
		if out != "" and n % 6 == 0:
			await _ghost_picture(shape, kind, g)
		var many: int = f.services.size()
		var t0 := Time.get_ticks_usec()
		await play._in_click(_at(p))
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		await play._in_key(KEY_ESCAPE)
		f.finish_steps()
		check(f.services.size() == many + 1, "%s: the click builds the %s" % [shape, kind])
		if f.services.size() != many + 1:
			continue
		n += 1
		var s: Dictionary = f.services[-1]
		put.append(s)
		asked[s.at] = p
		_looks(shape, s, g)
		print("QUAY %s %s at %s, click %.0f ms" % [shape, kind, s.at, ms])
	rounds.append(put.map(func(s): return [s.kind, s.at, asked[s.at]]))
	for R in rounds:                                          # all of it once more, from the same spots of the pointer: it stands where it stood; and the pictures, without the screen's own things
		await _emptied(shape)
		for e in R:
			var why: String = f.place_service(e[0], e[2])
			check(why == "" and (f.services[-1].at as Vector2).distance_to(e[1]) < 0.05, "%s: the %s once more at %s: %s, %s" % [shape, e[0], e[1], why, f.services[-1].at])
		f.finish_steps()
		await _pictures(shape, f.services.filter(func(s): return s.has("on_quay")))
	if out != "":
		_end()
		return
	if last:
		loading = {"checks": checks, "bad": bad, "all": _all(), "shape": shape, "was": was}
		f.save_game(SLOT)
		f.load_game(SLOT)
		return                                                  # (the script starts again in the loaded game)
	await _emptied(shape)


func _looks(shape: String, s: Dictionary, g: Dictionary) -> void:
	var name := "%s, %s" % [shape, s.kind]
	var poly := PackedVector2Array(quay.poly)
	check((s.at as Vector2).distance_to(g.at) < 0.5 and absf(angle_difference(float(s.get("face", INF)), float(g.get("face", INF)))) < 0.05, "%s: it stands where its ghost stood" % name)
	check(s.has("on_quay") and absf(float(s.y) - float(quay.y_deck)) < 0.001 and not Stands.has(s), "%s: flat on the paving" % name)
	var own := OnQuay.door(s)[3] as PackedVector2Array
	check(Geometry2D.clip_polygons(own, poly).is_empty(), "%s: wholly on it" % name)
	var now := _quay_is()
	for k in now:
		check(now[k] == was[k], "%s: the quay's %s is what it was: %s -> %s" % [name, k, str(was[k]).left(300), str(now[k]).left(300)])
	check(f.cannot_remove(f.services.find(quay)) != "", "%s: the quay cannot be taken away" % name)
	check(f.placed_at(s.at) == f.services.size() - 1, "%s: a click on it is on the building" % name)
	# from the lane to its door, through nothing
	var D := OnQuay.door(s)
	var w: PackedVector2Array = Movers.route(f.walk_map(), FROM, s.at)
	if not OnQuay.has_door(s):
		D[2] = s.at                                             # (a stall: from any side up to it)
	check(w.size() > 1 and w[w.size() - 1].distance_to(D[2]) < (0.2 if OnQuay.has_door(s) else 2.3), "%s: whoever goes there ends at its door (%s)" % [name, w[w.size() - 1].distance_to(D[2]) if w.size() > 1 else "no way"])
	var solid := []
	var who := []
	for o in f.services:
		if o.has("on_quay"):
			who.append(str(o.kind))
			solid.append(PackedVector2Array(PlotField.turned_rect(o.at, 1.3, 0.7, PlotField.svc_yaw(o)) if Towns.is_stall(str(o.kind)) else PlotField.service_solid(o, -0.08)))
	var through := 0
	for i in w.size() - 1:
		for q in solid:
			if not Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([w[i], w[i + 1]]), q).is_empty():
				through += 1
				print("QUAY   through the %s: %s -> %s of %s, block %s" % [who[solid.find(q)], w[i], w[i + 1], w.size(), q])
	check(through == 0, "%s: the way there goes through nothing (%d)" % [name, through])
	var back: PackedVector2Array = Movers.route(f.walk_map(), s.at, FROM)
	check(back.size() > 1 and back[0].distance_to(D[2]) < (0.2 if OnQuay.has_door(s) else 2.3), "%s: and whoever leaves comes out of its door" % name)


func _emptied(shape: String) -> void:
	for i in range(f.services.size() - 1, -1, -1):
		if f.services[i].has("on_quay"):
			f.remove_service(f.services[i].at, f.services[i])
	f.finish_steps()
	if not was.is_empty():
		check(_quay_is() == was, "%s: the empty quay is what it was" % shape)


func _ghost_picture(shape: String, kind: String, g: Dictionary) -> void:
	f.preview_mi.visible = true
	m.sun_follows = false
	m._set_time(11.0)
	_eye(g, 24.0)
	m.get_viewport().disable_3d = false
	await QA.snap(m, "%s/ghost-%s-%s.jpg" % [out, shape, kind], 5)
	m.get_viewport().disable_3d = true
	await play._in_look(g.at, 60.0, 0.0)


func _eye(s: Dictionary, dist: float) -> void:
	var yaw := PlotField.svc_yaw(s)
	var d := PlotField.door_dir(str(s.kind), yaw)
	QA.look(m, Vector3(s.at.x + d.x * 1.5, float(quay.y_deck) + 1.0, s.at.y + d.y * 1.5), rad_to_deg(atan2(d.x, d.y)) + 35.0, -24.0, dist)


func _pictures(shape: String, put: Array) -> void:
	if out == "" or put.is_empty():
		return
	QA.prep(m, 11.0)
	m.get_viewport().disable_3d = false
	var mid := Vector2.ZERO
	for q in quay.poly:
		mid += q / quay.poly.size()
	QA.look(m, Vector3(mid.x, 1.5, mid.y), 60.0, -38.0, 62.0)
	await QA.snap(m, "%s/%s-all-%s.jpg" % [out, shape, put[0].kind], 5)
	for s in put:
		_eye(s, 17.0 + 1.1 * sqrt(_size(str(s.kind))))
		await QA.snap(m, "%s/%s-%s.jpg" % [out, shape, s.kind], 5)
