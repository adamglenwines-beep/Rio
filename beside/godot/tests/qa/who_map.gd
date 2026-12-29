extends RefCounted
## O12: the map's own view of the player's choices, tried with a real mouse and real keys on the late town: "Deliver to" (open, hover, choose, Esc, right click, Nearest), one house's arrow, and the pills beside
## the arrows in every state (click, right click, Control, the last one, a cart at steps, near and far, hovering). With --out=<dir>: pictures.
##   xvfb-run ... godot --path godot --rendering-driver opengl3 ... -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/who_map.gd [--out=<dir>] [--only=view,pills] [--good=fish]
const QA := preload("res://tests/qa/qa.gd")
var m
var f: PlotField
var bad := 0
var n := 0
var tid := 0


func _ok(c: bool, what: String) -> bool:
	n += 1
	bad += 0 if c else 1
	print("QA who_map: %s %s" % ["ok  " if c else "FAIL", what])
	return c


func _frames(k: int) -> void:
	for i in k:
		await m.get_tree().process_frame


func _move(at: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = m.get_viewport().get_final_transform() * at
	ev.global_position = ev.position
	Input.warp_mouse(at)
	Input.parse_input_event(ev)
	await _frames(3)


func _click(at: Vector2, button := MOUSE_BUTTON_LEFT, ctrl := false) -> void:
	await _move(at)
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = button
		ev.position = m.get_viewport().get_final_transform() * at
		ev.global_position = ev.position
		ev.pressed = pressed
		ev.ctrl_pressed = ctrl
		Input.parse_input_event(ev)
		await _frames(2)
	await _frames(2)


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await _frames(2)


func _snap(name: String) -> void:
	if QA.arg("out") == "":
		return
	m.get_viewport().disable_3d = false
	RoofTiles.pump(-1.0)
	await _frames(3)
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(QA.arg("out"))
	m.get_viewport().get_texture().get_image().save_jpg(QA.arg("out") + "/" + name + ".jpg", 0.92)
	m.get_viewport().disable_3d = true


func _look(at: Vector2, dist: float, yaw := 30.0, pitch := -58.0) -> void:
	m.cam.set_view({"target": Vector3(at.x, f.height(at.x, at.y), at.y), "yaw": yaw, "pitch": pitch, "dist": dist, "fov": 45.0})
	await _frames(20)


func run(m_) -> void:
	m = m_
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	m.sun_follows = false
	m._set_time(12.5)
	m.get_viewport().disable_3d = true
	await _frames(20)
	for t in LiveFish.towns:                                    # the town with a mule and the most ways
		if f.town_mules(t) > 0 and (LiveFish.towns[t].plan.links as Array).size() > (LiveFish.towns[tid].plan.links as Array).size() or f.town_mules(tid) == 0:
			tid = t
	for t in LiveFish.towns:
		f.live_replan(t)
	f.show_town(tid)
	var parts := QA.arg("only", "view,pills").split(",")
	if "view" in parts:
		await _view()
	if "pills" in parts:
		await _pills()
	print("QA who_map: done, %d checks, %d faults" % [n, bad])
	m.get_tree().quit(1 if bad else 0)


# ---------------------------------------------------------------- Deliver to

func _maker() -> Dictionary:
	var best := {}
	var most := 0
	for h in f.plots.houses:
		if int(h.get("town", 0)) != tid or not h.has("pid") or f.live_good_of(str(h.get("use", "home"))) != QA.arg("good", "fish"):
			continue
		var P := CarryChoices.places(f, h)
		var kinds := {}
		for p in P:
			if str(p.why) == "":
				kinds[str(p.kind) + str(p.pace)] = true
		var free: Array = P.filter(func(p): return str(p.why) == "")
		if CarryChoices.start_of(f, h) != h.m and free.size() + kinds.size() * 2 > most:
			most = free.size() + kinds.size() * 2
			best = h
	return best


func _on_house(h: Dictionary) -> Vector2:                       # a spot of the screen where this house is the one under the mouse
	var cam: Camera3D = m.get_viewport().get_camera_3d()
	for y in [3.0, 5.0, 1.5, 7.0]:
		for o in [Vector2.ZERO, Vector2(2, 0), Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2)]:
			var c: Vector2 = h.get("c", h.m) + o
			var s := cam.unproject_position(Vector3(c.x, maxf(0.0, f.height(c.x, c.y)) + y, c.y))
			var hh = f.house_under(s)
			if hh != null and f.house_id(hh) == f.house_id(h):
				return s
	return Vector2(-1, -1)


func _open(h: Dictionary) -> bool:
	f.close_picker()
	await _click(_on_house(h))
	var w = f.picker_box.find_child("Work", true, false)          # UI3: the button is in the box of the work: pointing at the work's picture opens it
	if w != null:
		await _move((w as Control).get_global_rect().get_center())
		await _frames(5)
	var b = f.picker_box.find_child("DeliverTo", true, false)
	if not _ok(f.picker.visible and b != null, "a click on the house opens its card with the button"):
		return false
	await _click((b as Control).get_global_rect().get_center())
	await _frames(20)
	return _ok(f.deliver_view.is_open() and not f.picker.visible, "the button opens the choosing (%.0f ms), the card is closed" % f.deliver_view.ms)


func _tile(id: String) -> Control:
	return f.deliver_view._item(id).tile


func _view() -> void:
	var h := _maker()
	if not _ok(not h.is_empty(), "a maker with places to choose from"):
		return
	var hid := f.house_id(h)
	var P := CarryChoices.places(f, h)
	print("QA who_map: places: ", P.map(func(p): return "%s %s %.0f %s" % [p.kind, p.pace, p.effort, p.why]))
	var mid: Vector2 = h.m
	var free: Array = P.filter(func(p): return str(p.why) == "")
	for p in free:
		mid += p.at
	mid /= free.size() + 1.0
	await _look(mid, 150.0)
	var stood: Vector3 = m.cam.target
	if not await _open(h):
		return
	_ok((m.cam.target as Vector3).distance_to(stood) < 0.1, "the view stands where it stood before the card slid it: %.2f m off" % (m.cam.target as Vector3).distance_to(stood))
	var V: DeliverView = f.deliver_view
	await _snap("1-deliver-to")
	_ok(V.items.size() == P.size() + 1, "a mark for each place, and Nearest")
	_ok(bool(V._item("").gold) and V.items.filter(func(it): return it.gold).size() == 1, "Nearest has the ring: nothing is chosen")
	_ok(SpreadBoxes.covered(V.items.filter(func(it): return it.seen), []) == 0, "no mark covers another")
	_ok(f.tool_hint().begins_with("Where shall the"), "the line at the bottom: %s" % f.tool_hint())
	var far: Dictionary = free[-1] if free.size() > 1 else free[0]
	await _move(_tile(far.name_at).get_global_rect().get_center())
	_ok(V.hot == str(far.name_at), "the mouse on a mark: it is the hot one")
	await _snap("1b-hover")
	await _key(KEY_ESCAPE)
	_ok(not V.is_open() and CarryChoices.chosen(f, h) == "" and Track.good == "", "Esc: back, nothing changed")
	await _open(h)
	await _click(Vector2(400, 700) if f.deliver_view.at_mouse(Vector2(400, 700)) == "-" else Vector2(300, 600), MOUSE_BUTTON_RIGHT)
	_ok(not V.is_open() and CarryChoices.chosen(f, h) == "", "right click: back, nothing changed")
	var no: Array = P.filter(func(p): return str(p.why) != "")
	if not no.is_empty():
		await _open(h)
		if V._item(no[0].name_at).seen:
			await _click(_tile(no[0].name_at).get_global_rect().get_center())
			_ok(V.is_open() and CarryChoices.chosen(f, h) == "", "one that cannot take it (%s) cannot be chosen" % no[0].why)
		await _key(KEY_ESCAPE)
	await _open(h)                                             # the choice, on the mark
	await _click(_tile(far.name_at).get_global_rect().get_center())
	await _frames(10)
	_ok(not V.is_open() and CarryChoices.chosen(f, h) == str(far.name_at) and CarryChoices.goes_to(f, h) == str(far.name_at), "one click chooses: it goes there now")
	var L: Array = f.track_view.last.lines
	_ok(Track.good != "" and not L.is_empty() and L.all(func(l): return str(l.key).begins_with("land:" + hid)), "only its own arrow: %s" % str(L.map(func(l): return l.key)))
	await _snap("2-after-the-click")
	await _key(KEY_ESCAPE)
	await _frames(6)
	_ok(Track.good == "", "Esc: the map as before")
	await _open(h)
	_ok(bool(V._item(far.name_at).gold) and not bool(V._item("").gold), "opened again: the ring is on the chosen place")
	var sp := Vector2(-1, -1)                                    # the choice on a building itself
	for p in free:
		var s: Vector2 = V._item(p.name_at).p
		for o in [Vector2.ZERO, Vector2(8, 6), Vector2(-8, 6), Vector2(0, -10)]:
			if sp.x < 0.0 and V.at_mouse(s + o) == str(p.name_at) and not V.items.any(func(it): return (it.tile as Control).get_global_rect().has_point(s + o)):
				sp = s + o
				far = p
	if _ok(sp.x >= 0.0, "a building that can be clicked itself"):
		await _click(sp)
		_ok(CarryChoices.chosen(f, h) == str(far.name_at), "a click on the building chooses it")
	if Track.good == "":
		Track.toggle("stone")
	await _frames(6)
	await _open(h)
	await _click(_tile("").get_global_rect().get_center())
	await _frames(6)
	_ok(not Choices.any(Towns.book(tid)), "Nearest: nothing is kept in the book")
	await _click(Vector2(20, 500))
	await _frames(6)
	_ok(V.only_now() == "", "a click elsewhere: every arrow again (%s)" % Track.good)
	Track.stop()
	f.close_picker()


# ---------------------------------------------------------------- the pills

func _pill(id: String) -> Control:
	return f.who_pills.pills.get(id)


func _at(P, kind: int) -> Vector2:
	return P.global_position + P.middle(kind)


func _pills() -> void:
	var W := CarryChoices.ways(f, tid)
	var good := QA.arg("good", "fish")
	print("QA who_map: ways %s, mules %d, carts %s" % [str(W.keys().map(func(g): return "%s %d (steps %d)" % [g, W[g].size(), W[g].values().filter(func(w): return w.steps).size()])), f.town_mules(tid), f.town_has_carts(tid)])
	Track.stop()
	Track.toggle(good)
	var mid := Vector2.ZERO
	for k in W[good]:
		mid += (W[good][k].a + W[good][k].b) * 0.5
	mid /= W[good].size()
	await _look(mid, 150.0)
	await _frames(20)
	var S: WhoPills = f.who_pills
	_ok(not S.pills.is_empty(), "%d arrows with a pill (made in %.1f ms)" % [S.pills.size(), S.ms])
	_ok(S.pills.values().all(func(p): return not p.visible), "from afar: a map nobody touched is clean")
	await _snap("3-afar-untouched")
	var P = null
	for q in S.pills.values():                                  # the mouse on an arrow
		var s: Vector2 = m.get_viewport().get_camera_3d().unproject_position(q.at)
		if Rect2(100, 120, 1300, 600).has_point(s) and (P == null or not q.way.steps and P.way.steps):
			P = q
	await _move(m.get_viewport().get_camera_3d().unproject_position(P.at))
	await _frames(12)
	_ok(P.visible, "hovering over an arrow shows its pill")
	await _click(_at(P, 1))
	_ok(int(P.may.get("mule", 0)) == 1, "from the arrow to the pill and a click: mule first")
	await _move(Vector2(1300, 860))
	await _frames(60)
	_ok(P.visible and S.pills.values().filter(func(p): return p.visible).size() == 1, "afterwards only the changed one shows")
	await _snap("3b-afar-one")
	await _click(_at(P, 1), MOUSE_BUTTON_RIGHT)
	_ok(P.may.is_empty() and not Choices.any(Towns.book(tid)), "right click: back to normal")
	await _look(mid, 72.0)
	await _frames(40)
	var seen: Array = S.pills.values().filter(func(p): return p.visible)
	_ok(seen.size() > 1, "close by: %d pills show by themselves" % seen.size())
	var boxes := seen.map(func(p): return {"c": p.c, "size": p.size})
	_ok(SpreadBoxes.covered(boxes, []) == 0, "no pill covers another")
	await _snap("4-close-untouched")
	P = null
	for q in seen:
		if P == null or (q.way.can.cart and not P.way.can.cart):
			P = q
	for step in [1, -1, 0]:
		await _click(_at(P, 1))
		_ok(int(P.may.get("mule", 0)) == step, "a click: the mule is %s" % {1: "first", -1: "forbidden", 0: "allowed"}[step])
	await _click(_at(P, 1))
	await _click(_at(P, 1))                                      # mule forbidden
	if P.way.can.cart:
		await _click(_at(P, 2))
		await _click(_at(P, 2))                                  # cart forbidden
	await _click(_at(P, 0))
	_ok(int(P.may.get("porter", 0)) == 1, "porter first")
	await _snap("4b-states")
	await _click(_at(P, 0))
	_ok(int(P.may.get("porter", 0)) == 0 and P.shook.has("porter"), "the last one cannot be forbidden: it shakes and is allowed again")
	await _click(_at(P, 0), MOUSE_BUTTON_RIGHT)
	_ok(P.may.is_empty(), "right click: all three back")
	await _click(_at(P, 1), MOUSE_BUTTON_LEFT, true)
	_ok(S.pills.values().filter(func(p): return p.good == P.good and p.town == P.town).all(func(p): return int(p.may.get("mule", 0)) == 1) and Choices.of(Towns.book(tid)).who[P.good].size() == W[P.good].size(), "Control: every way of %s" % P.good)
	await _snap("5-control")
	await _click(_at(P, 0), MOUSE_BUTTON_RIGHT, true)
	_ok(not Choices.any(Towns.book(tid)), "Control and right: the whole good back")
	for q in S.pills.values():
		if q.visible and q.way.steps:
			await _click(_at(q, 2))
			_ok(q.may.is_empty() and q.shook.has("cart") and q._get_tooltip(q.middle(2)) != "", "a cart at steps cannot be clicked: %s" % q._get_tooltip(q.middle(2)))
			break
	# everybody forbidden (his mules may be gone since): the arrow stays, so that he can put it back
	for q in S.pills.values().slice(0, 1):
		for kind in ["porter", "mule", "cart"]:
			Choices.set_may(Towns.book(tid), q.good, q.key, kind, -1)
		var id := "%d|%s|%s" % [q.town, q.good, q.key]
		f.live_replan(tid)
		await _frames(90)
		_ok(S.pills.has(id) and S.pills[id].may.size() == 3, "a way nobody may take keeps its arrow and its pill")
		CarryChoices.back(f, tid, good, "", true)
		await _frames(10)
	# a town as he might leave it: near and far
	var i := 0
	for q in S.pills.values():
		if q.visible and i < 3:
			await _click(_at(q, [2, 1, 0][i] if not (q.way.steps and i == 0) else 1))
			if i == 2:
				await _click(_at(q, 0))
				await _click(_at(q, 1))
			i += 1
	await _move(Vector2(1300, 860))
	await _frames(20)
	await _snap("4c-close-changed")
	await _look(mid, 150.0)
	await _frames(40)
	await _snap("3c-afar-changed")
	for q in S.pills.values().duplicate():
		if q.changed and q.visible:
			await _click(_at(q, 1), MOUSE_BUTTON_RIGHT, true)
			break
	_ok(not Choices.any(Towns.book(tid)), "all back")
	await _key(KEY_ESCAPE)
	await _frames(6)
	_ok(Track.good == "" and S.pills.is_empty(), "Esc: no arrows, no pills")
