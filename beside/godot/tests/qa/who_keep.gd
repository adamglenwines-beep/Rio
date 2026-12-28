extends RefCounted
## O12: what he has chosen is kept: two towns each with their own, the Delete tool on a chosen place (with real clicks, as he does it), and a save opened the ordinary way. Two starts, one after the other:
##   ... -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/who_keep.gd             (chooses, deletes, saves as "whokeep")
##   ... -- --play --plotdraw --askplots --qasave=whokeep --qa=res://tests/qa/who_keep.gd --again  (the save, loaded as any other)
const QA := preload("res://tests/qa/qa.gd")
const FILE := "user://whokeep.txt"
var m
var f: PlotField
var bad := 0
var n := 0
var hand                                  # who_map.gd: the mouse


func _ok(c: bool, what: String) -> bool:
	n += 1
	bad += 0 if c else 1
	print("QA who_keep: %s %s" % ["ok  " if c else "FAIL", what])
	return c


func _all() -> String:
	var out := {}
	for t in LiveFish.towns:
		out[t] = Choices.of(Towns.book(t))
	return var_to_str(out)


func run(m_) -> void:
	m = m_
	f = m.field
	hand = load("res://tests/qa/who_map.gd").new()
	hand.m = m
	hand.f = f
	Play.ready()
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	m.get_viewport().disable_3d = true
	await hand._frames(30)
	if QA.has("again"):
		await _again()
	else:
		await _first()
	print("QA who_keep: done, %d checks, %d faults" % [n, bad])
	m.get_tree().quit(1 if bad else 0)


## The makers of a town with a choice: [house, place that is not the one it goes to now].
func _makers(tid: int) -> Array:
	var out := []
	for h in f.plots.houses:
		if int(h.get("town", 0)) == tid and h.has("pid") and str(h.get("kind", "")) != "annex" and CarryChoices.goes_to(f, h) != "":
			for p in CarryChoices.places(f, h):
				if str(p.why) == "" and str(p.name_at) != CarryChoices.goes_to(f, h):
					out.append([h, p])
					break
	return out


func _first() -> void:
	for t in LiveFish.towns:
		f.live_replan(t)
	var towns: Array = LiveFish.towns.keys()
	_ok(towns.size() > 1, "%d towns" % towns.size())
	# 1. two towns: what is set in the one is not in the other, and a good with Control only here
	var was := {}
	for t in towns:
		was[t] = var_to_str(LiveFish.towns[t].plan).hash()
	var a: int = towns[0]
	var b := -1
	for t in towns.slice(1):
		if b < 0 and not CarryChoices.ways(f, t).is_empty():
			b = t
	if not _ok(b >= 0, "a second town with arrows"):
		return
	var good := ""                                             # one whose arrows are on the map in both towns
	for g in ["fish"] + CarryChoices.ways(f, b).keys():
		if good == "" and CarryChoices.ways(f, a).has(g) and CarryChoices.ways(f, b).has(g):
			Track.stop()
			Track.toggle(str(g))
			await hand._frames(6)
			var in_towns := {}
			for r in f.track_view.last.get("routes", []):
				in_towns[int(r.town)] = true
			if in_towns.has(a) and in_towns.has(b):
				good = str(g)
	if not _ok(good != "", "a good with arrows in both towns: %s" % good):
		return
	for i in 2:
		var t: int = [b, a][i]
		f.show_town(t)
		var at := Vector2.ZERO
		var W: Dictionary = CarryChoices.ways(f, t)[good]
		for k in W:
			at += (W[k].a + W[k].b) * 0.5
		await hand._look(at / W.size(), 72.0)
		await hand._frames(40)
		var P = null
		for q in f.who_pills.pills.values():
			P = q if q.visible and q.town == t and P == null else P
		if not _ok(P != null, "town %d: a pill for %s" % [t, good]):
			continue
		var other: int = [a, b][i]
		var before := var_to_str(Choices.of(Towns.book(other)))
		await hand._click(hand._at(P, 0), MOUSE_BUTTON_LEFT, true)
		_ok(Choices.of(Towns.book(t)).who[good].size() == W.size() and var_to_str(Choices.of(Towns.book(other))) == before, "town %d: Control on %s: its %d ways, and nothing in the other town" % [t, good, W.size()])
	Track.stop()
	# 2. the Delete tool on a chosen place
	var M := _makers(a)
	if not _ok(M.size() > 1, "%d makers with another place to go" % M.size()):
		return
	var h: Dictionary = M[0][0]
	var p: Dictionary = {}
	var spot := Vector2(-1, -1)
	for q in M:                                                 # (one that can be seen and clicked)
		for r in CarryChoices.places(f, q[0]):
			if spot.x >= 0.0 or str(r.why) != "" or str(r.name_at) == CarryChoices.goes_to(f, q[0]):
				continue
			await hand._look(r.at, 60.0, 30.0, -80.0)
			var s: Vector2 = m.get_viewport().get_camera_3d().unproject_position(Vector3(r.at.x, f.height(r.at.x, r.at.y) + 0.5, r.at.y))
			f._ground_under(s)
			var sv = f.service_near(f._hover) if f.has_method("service_near") else null
			if sv != null or f._hover.distance_to(r.at) < 2.5:
				h = q[0]
				p = r
				spot = s
	CarryChoices.send(f, h, p.name_at)
	_ok(CarryChoices.goes_to(f, h) == str(p.name_at), "%s sends to the %s" % [h.use, p.kind])
	var many: int = f.services.size()
	f.set_tool("delete")
	await hand._click(spot)
	await hand._frames(5)
	var box: Node = f.game_ui.get_node_or_null("AskBox")
	if box != null:                                             # the question: its first answer
		var bs := box.find_children("*", "Button", true, false)
		await hand._click((bs[0] as Control).get_global_rect().get_center())
	await hand._frames(40)
	f.set_tool("select")
	_ok(f.services.size() == many - 1, "the Delete tool took it away (%s)" % ("with a question" if box != null else "no question"))
	_ok(CarryChoices.chosen(f, h) == "" and CarryChoices.goes_to(f, h) != str(p.name_at), "its choice is forgotten: the nearest again (%s)" % CarryChoices.goes_to(f, h))
	_ok(not var_to_str(Choices.of(Towns.book(a))).contains(str(p.name_at).get_slice(":", 1)), "and nothing in the book names it any more")
	# 3. kept in a save
	M = _makers(a)
	CarryChoices.send(f, M[0][0], M[0][1].name_at)
	var mine := [f.house_id(M[0][0]), str(M[0][1].name_at)]
	f.save_game("whokeep")
	SaveGame.settle()
	await hand._frames(20)
	var fa := FileAccess.open(FILE, FileAccess.WRITE)
	fa.store_string(var_to_str([_all(), a, mine, good]))
	fa.close()


func _again() -> void:
	var K: Array = str_to_var(FileAccess.get_file_as_string(FILE))
	_ok(_all() == str(K[0]), "the save opened as any other: the same choices in every town")
	var h = null
	for hh in f.plots.houses:
		if f.house_id(hh) == str(K[2][0]) and int(hh.get("town", 0)) == int(K[1]):
			h = hh
	_ok(CarryChoices.chosen(f, h) == str(K[2][1]) and CarryChoices.goes_to(f, h) == str(K[2][1]), "the chosen place holds: it goes to %s" % K[2][1])
	hand.tid = int(K[1])
	await hand._look(h.m, 90.0)
	await hand._open(h)
	_ok(f.deliver_view.is_open() and bool(f.deliver_view._item(str(K[2][1])).gold), "and has the ring when he opens the choosing")
	await hand._key(KEY_ESCAPE)
	Track.toggle(str(K[3]))
	await hand._look(h.m, 72.0)
	await hand._frames(40)
	_ok(not f.who_pills.pills.is_empty() and f.who_pills.pills.values().all(func(q): return int(q.may.get("porter", 0)) == 1), "every pill of %s still shows what he set" % K[3])
	bad += int(hand.bad)
