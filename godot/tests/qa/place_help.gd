extends "res://tests/qa/sea_trips.gd"
## PL1 (28 Dec 2026): the helps of the Build tool with real clicks and keys: the level chosen while placing, the right-click in the Build menu, the arrows to the others of a kind.
##   godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/place_help.gd
## --out=<dir>: pictures of the panels; with --seen (PC renderer) the town is in them; --parts=PRICE,...

const SLOT := "placehelp"

func title() -> String:
	return "Place help"


func parts() -> Array:
	return ["PRICE", "ROOM", "RAISE", "BACK", "POOR", "OTHERS_LEVELS", "ESC", "VISIT", "ARROWS", "SAVE", "LOOKS"]


## With --seen: the town behind it, seen from the side as one plays (at = the middle of the picture); else only the panels.
func _panel(tag: String, at := Vector2.INF, dist := 75.0, yaw := 30.0) -> void:
	if out == "":
		return
	if not QA.has("seen"):
		await super._panel(tag)
		return
	var c: Dictionary = {"target": m.cam.target, "yaw": rad_to_deg(m.cam.yaw), "pitch": rad_to_deg(m.cam.pitch), "dist": m.cam.dist, "fov": m.cam.fov}
	if at != Vector2.INF:
		QA.look(m, Vector3(at.x, maxf(f.height(at.x, at.y), 0.0), at.y), yaw, -42.0, dist)
	m.sun_follows = false
	m._set_time(14.0)
	m.get_viewport().disable_3d = false
	await QA.snap(m, out.path_join(tag + ".png"))
	m.get_viewport().disable_3d = true
	m.cam.set_view(c)
	await _frames(3)


func run(main) -> void:
	main.get_viewport().disable_3d = true
	main.field.set_speed("paused")                             # (or the town itself uses goods while the price is counted)
	await super.run(main)


func help() -> PlaceHelp:
	return f.place_help


func ui_(nm: String) -> Control:
	return f.game_ui.find_child(nm, true, false) as Control


func _rich(tid := -1) -> void:
	var b := Towns.book(tid)
	b.purse = 5000
	for g in ["stone", "wood", "lime"]:
		b.stock[g] = maxi(int(b.stock.get(g, 0)), 400)
	f._status()


func _have(tid: int) -> Dictionary:
	var b := Towns.book(tid)
	return {"coin": int(b.purse), "stone": int(b.stock.get("stone", 0)), "wood": int(b.stock.get("wood", 0))}


## Where a dockhouse of level `yes` has room (and one of level `no` has none, if that is given): a place to point at, or INF.
func _joint(yes: int, no := 0) -> Vector2:
	for s in f.services:
		if not (str(s.kind) in ["pier", "dock", "quay"]) or s.has("site") or int(s.get("town", 0)) != Towns.active:
			continue
		var L := Piers.line_of(s, PlotField.dock_length() - Piers.head())
		var tries := Piers.joints(L).map(func(c): return c[0]) if str(s.kind) != "quay" else []
		if str(s.kind) == "quay":
			for h in f.quays().hosts(s):
				for k in 12:
					tries.append(Quay.beside(h.line, float(h.line.len) * (k + 0.5) / 12.0, 6.7)[0])
		for q: Vector2 in tries:
			var a: Dictionary = f.dockhouse_spot(q, yes)
			if not bool(a.ok):
				continue
			if no > 0 and bool(f.dockhouse_spot(q, no).ok):
				continue
			return q
	return Vector2.INF


## The pointer over a spot on the water or the ground, from right above.
func _point(q: Vector2, dist := 60.0) -> void:
	await pt._in_look(q, dist)
	await pt._in_move(_on(q) + Vector2(3, 0))
	await pt._in_move(_on(q))
	await _frames(2)


func _on(q: Vector2) -> Vector2:
	return m.get_viewport().get_camera_3d().unproject_position(Vector3(q.x, maxf(f.height(q.x, q.y), 0.0), q.y))


func _hold(kind: String) -> void:
	await _frames(3)
	var said: String = await pt._in_build(kind)
	if said != "":                                             # (the very first pictures after a load may miss a click)
		await _frames(40)
		said = await pt._in_build(kind)
	check(said == "", "Build, then the card of the %s (%s)" % [kind, said])
	await _frames(3)


## A dockhouse at level 3: its room and its price, all in one click, and the same as placing it and raising it twice.
func _PRICE() -> void:
	var q := Vector2.INF
	for tid in Towns.ids():
		f.show_town(tid)
		q = _joint(3)
		if q != Vector2.INF:
			break
	check(q != Vector2.INF, "a pier with room for a level 3 dockhouse")
	if q == Vector2.INF:
		return
	_rich()
	await _hold("dockhouse")
	check(ui_("Level_1") != null and ui_("Level_5") != null and ui_("Level_6") == null, "five buttons for five levels")
	await _point(q)
	check(int(f._ghost.get("level", 0)) == 1 and str(f._ghost.why) == "", "level 1 is in hand and has room (%s)" % f._ghost.get("why", "?"))
	await pt._in_press("Level_3")
	await _point(q)
	check(int(f._ghost.get("level", 0)) == 3 and str(f._ghost.why) == "", "a click on 3: level 3 is in hand (%s)" % f._ghost.get("why", "?"))
	if not f._ghost.has("kind"):
		return
	var sq := PlotField.service_shape(f._ghost)
	var W: Array = PlotField.dockhouse_size(3)
	check(absf((sq[0] as Vector2).distance_to(sq[1]) - float(W[0])) < 0.01 and absf((sq[1] as Vector2).distance_to(sq[2]) - float(W[1])) < 0.01, "at its real size, %s x %s m" % W)
	check(f.note.contains("300 coin") and f.note.contains("20 stone"), "with the whole price: %s" % f.note)
	await _panel("level3", q)
	var tid: int = Towns.active
	var was := _have(tid)
	var n: int = f.services.size()
	await pt._in_click(_on(q))
	await _frames(3)
	check(f.services.size() == n + 1 and str(f.services[-1].kind) == "dockhouse" and int(f.services[-1].get("level", 1)) == 3, "one click builds it at level 3 (%s)" % f.note)
	var now := _have(tid)
	check(was.coin - now.coin == 300 and was.stone - now.stone == 20, "it cost %d coin and %d stone" % [was.coin - now.coin, was.stone - now.stone])
	check(PlaceRules.price("dockhouse", 5) == {"coin": 80 + 80 + 140 + 220 + 320, "stone": Coin.cost_stone("dockhouse") + 6 + 10 + 16 + 24}, "level 5 costs all its steps: %s" % PlaceRules.price("dockhouse", 5))
	# the same by the old way
	if f.services.size() > n:
		var s: Dictionary = f.services[-1]
		f.remove_service(s.at, s)
		PlaceRules.pick("dockhouse", 1)
		_rich()
		was = _have(tid)
		var why: String = f.place_service("dockhouse", q)
		if why == "":
			f.raise_dockhouse(f.services[-1])
			f.raise_dockhouse(f.services[-1])
			var old := _have(tid)
			check(was.coin - old.coin == 300 and was.stone - old.stone == 20, "placed and raised twice it costs the same (%d, %d)" % [was.coin - old.coin, was.stone - old.stone])
			f.remove_service(f.services[-1].at, f.services[-1])
		else:
			check(false, "the old way: " + why)
	await pt._in_key(KEY_ESCAPE)


## A place with room for level 1 and none for a bigger one.
func _ROOM() -> void:
	var q := Vector2.INF
	var no := 0
	for tid in Towns.ids():
		for lv in [2, 3, 4, 5]:
			f.show_town(tid)
			q = _joint(1, lv)
			no = lv
			if q != Vector2.INF:
				break
		if q != Vector2.INF:
			break
	check(q != Vector2.INF, "a joint with room for level 1 and not for level %d" % no)
	if q == Vector2.INF:
		return
	_rich()
	await _hold("dockhouse")
	await pt._in_key(KEY_1)
	await _point(q)
	check(str(f._ghost.why) == "", "level 1 fits (%s)" % f._ghost.why)
	var cam0: Vector3 = m.cam.target
	await pt._in_key((KEY_1 + no - 1) as Key)
	check(PlaceRules.picked("dockhouse") == no and int(f._ghost.level) == no and str(f._ghost.why) != "", "the key %d: level %d does not fit: %s" % [no, no, f._ghost.why])
	check((m.cam.target as Vector3).distance_to(cam0) < 0.01, "and the camera stays where it is")
	await _panel("noroom", q)
	var tid: int = Towns.active
	var was := _have(tid)
	var n: int = f.services.size()
	await pt._in_click(_on(q))
	check(f.services.size() == n and _have(tid) == was, "a click there builds nothing and costs nothing (%s)" % f.note)
	await pt._in_key(KEY_1)
	await _point(q)
	await pt._in_click(_on(q))
	await _frames(3)
	check(f.services.size() == n + 1 and int(f.services[-1].get("level", 1)) == 1, "back to 1, and it is built (%s)" % f.note)
	if f.services.size() > n:
		f.remove_service(f.services[-1].at, f.services[-1])
	await pt._in_key(KEY_ESCAPE)


## FIX1 (28 Dec 2026): the same place, but the bigger one is asked for later, on its card: where there is no room for it the card says so, and nothing is paid.
func _RAISE() -> void:
	var q := Vector2.INF
	var no := 0
	for lv in [2, 3, 4, 5]:
		for tid in Towns.ids():
			f.show_town(tid)
			q = _joint(lv - 1, lv)
			no = lv
			if q != Vector2.INF:
				break
		if q != Vector2.INF:
			break
	check(q != Vector2.INF, "a joint with room for level %d and not for level %d" % [no - 1, no])
	if q == Vector2.INF:
		return
	_rich()
	PlaceRules.pick("dockhouse", no - 1)
	var n: int = f.services.size()
	check(f.place_service("dockhouse", q) == "" and f.services.size() == n + 1, "a dockhouse of level %d stands there" % (no - 1))
	if f.services.size() == n:
		return
	var s: Dictionary = f.services[-1]
	var tid: int = int(s.town)
	_rich(tid)
	f._fill_service_popup(s)
	await _frames(4)
	var b := f.picker_box.find_child("RaiseLevel", true, false) as Button
	check(b != null and b.disabled, "its card: the upgrade to level %d is dark" % no)
	if b != null:
		b.mouse_entered.emit()
		await _frames(3)
		await _panel("raise_noroom")
		check(f.picker_box.find_child("NoRoom", true, false) != null, "and its box says what is in the way")
		b.mouse_exited.emit()
	var was := _have(tid)
	var why: String = f.raise_store(s)
	check(why != "" and int(s.get("level", 1)) == no - 1 and _have(tid) == was, "raised all the same: refused, nothing paid (%s)" % why)
	f.close_picker()
	f.remove_service(s.at, s)
	# where there is room it goes up as before, all the way
	for t2 in Towns.ids():
		f.show_town(t2)
		q = _joint(5)
		if q != Vector2.INF:
			break
	check(q != Vector2.INF, "a joint with room for level 5")
	if q != Vector2.INF:
		PlaceRules.pick("dockhouse", 1)
		_rich()
		if f.place_service("dockhouse", q) == "":
			s = f.services[-1]
			for lv in range(2, 6):
				_rich(int(s.town))
				check(f.raise_store(s) == "" and int(s.level) == lv, "with room it is raised to level %d" % lv)
			f.remove_service(s.at, s)
	PlaceRules.pick("dockhouse", 1)


## FIX1: what comes back for a building does not depend on how it got its level: half the coin of level 1 (coin.json refund_share), placed high or raised later; and it is what its button says.
func _BACK() -> void:
	for kind in ["dockhouse", "store_house"]:
		var top := 3 if kind == "dockhouse" else 2
		var got := []
		for how in ["placed", "raised"]:
			var q := Vector2.INF
			PlaceRules.pick(kind, top)
			for tid in Towns.ids():
				f.show_town(tid)
				_rich()
				q = _joint(top) if kind == "dockhouse" else _ground(kind)
				if q != Vector2.INF:
					break
			check(q != Vector2.INF, "room for a %s of level %d" % [kind, top])
			if q == Vector2.INF:
				break
			if how == "raised":
				PlaceRules.pick(kind, 1)
			var why: String = f.place_service(kind, q if kind == "dockhouse" else f.place_spot(kind, q))
			check(why == "", "a %s is %s (%s)" % [kind, how, why])
			if why != "":
				break
			var s: Dictionary = f.services[-1]
			while int(s.get("level", 1)) < top and f.raise_store(s) == "":
				pass
			var was := _have(int(s.town))
			var words: String = f._back_words(s)
			f.remove_service(s.at, s)
			var now := _have(int(s.town))
			got.append([int(s.get("level", 1)), now.coin - was.coin, now.stone - was.stone, now.wood - was.wood])
			check(words == "%d coin" % (now.coin - was.coin), "its button said %s, and that came back" % words)
		check(got.size() == 2 and got[0] == got[1] and got[0][0] == top and got[0][1] == floori(Coin.cost(kind) * float(Coin.cfg.refund_share)), "a %s of level %d gives back the same, placed so or raised later: [level, coin, stone, timber] %s" % [kind, top, got])
		PlaceRules.pick(kind, 1)


## Not enough for the level he has picked.
func _POOR() -> void:
	var q := Vector2.INF
	for tid in Towns.ids():
		f.show_town(tid)
		q = _joint(2)
		if q != Vector2.INF:
			break
	if q == Vector2.INF:
		check(false, "a joint for level 2")
		return
	var tid: int = Towns.active
	_rich()
	await _hold("dockhouse")
	for what in ["coin", "stone"]:
		_rich()
		if what == "coin":
			Towns.book(tid).purse = 100                               # (level 1 is 80, level 2 is 160)
		else:
			Towns.book(tid).stock["stone"] = Coin.cost_stone("dockhouse") + 1
		f.game_ui.update()
		await _frames(3)
		check((ui_("Level_1").get_meta("lacks") as Array).is_empty() and ui_("Level_2").get_meta("lacks") == [what], "too little %s: level 2 is grey, level 1 is not" % what)
		await pt._in_press("Level_2")
		await _point(q)
		check(str(f._ghost.why).contains(what), "in hand it is red: %s" % f._ghost.why)
		await _panel("poor_" + what, q)
		var was := _have(tid)
		var n: int = f.services.size()
		await pt._in_click(_on(q))
		check(f.services.size() == n and _have(tid) == was, "a click builds nothing and takes nothing")
		await pt._in_press("Level_1")
		await _point(q)
		await pt._in_click(_on(q))
		await _frames(3)
		check(f.services.size() == n + 1 and int(f.services[-1].get("level", 1)) == 1, "level 1 he can have (%s)" % f.note)
		if f.services.size() > n:
			f.remove_service(f.services[-1].at, f.services[-1])
		await _frames(2)
	await pt._in_key(KEY_ESCAPE)
	_rich()


## Ground near the town where this kind can stand, looked for from the well outwards.
func _ground(kind: String) -> Vector2:
	var w: Vector2 = Towns.book(Towns.active).at
	for r in range(8, 90, 4):
		for k in 16:
			var q := w + Vector2.from_angle(TAU * k / 16.0) * float(r)
			var at: Vector2 = f.place_spot(kind, q)
			if f.place_service(kind, at, false, true) == "":
				return q
	return Vector2.INF


## The store house, the lighthouse and the boatyard have levels too; a shrine has looks, not levels (LOOKS).
func _OTHERS_LEVELS() -> void:
	f.show_town(Towns.ids()[0])
	_rich()
	for kind in ["store_house", "lighthouse"]:
		PlaceRules.pick(kind, 1)
		await _hold(kind)
		check(ui_("Level_2") != null and ui_("Level_3") == null, "the %s has two levels" % kind)
		await pt._in_key(KEY_2)
		var q := _ground(kind)
		check(q != Vector2.INF, "ground for a %s" % kind)
		if q == Vector2.INF:
			continue
		await _point(q)
		await _panel(kind + "2", q)
		var tid: int = Towns.active
		var was := _have(tid)
		var n: int = f.services.size()
		var foot := int(f._ghost.footing)
		await pt._in_click(_on(q))
		await _frames(3)
		var now := _have(tid)
		check(f.services.size() == n + 1 and int(f.services[-1].get("level", 1)) == 2, "it is built at level 2 (%s)" % f.note)
		var P := PlaceRules.price(kind, 2, foot)
		check(was.coin - now.coin == int(P.get("coin", 0)) and was.stone - now.stone == int(P.get("stone", 0)) and was.wood - now.wood == int(P.get("wood", 0)), "for %s (it cost %d, %d, %d)" % [PlaceRules.price_words(kind, 2, foot), was.coin - now.coin, was.stone - now.stone, was.wood - now.wood])
		if kind == "store_house" and f.services.size() > n:
			var L: Dictionary = StoreFacts.of(f, f.services[-1]) if StoreFacts.new().has_method("of") else {}
			print("  its space: ", StoreRules.space(kind, int(f.services[-1].level)), " ", L.get("most", ""))
	await _hold("boatyard")
	check(ui_("Level_2") != null and ui_("Level_3") == null, "the boatyard has two levels")
	var y := _ground("boatyard")
	if y != Vector2.INF:
		await pt._in_press("Level_2")
		await _point(y)
		check(help().frame().size() == 2 and help().tag.visible, "its frame stands where the shed will be, behind the water's edge")
		await _panel("boatyard2", y)
		var ny: int = f.services.size()
		await pt._in_click(_on(y))
		await _frames(3)
		check(f.services.size() == ny + 1 and str(f.services[-1].kind) == "boatyard" and int(f.services[-1].get("level", 1)) == 2, "and it is built at level 2 (%s)" % f.note)
	else:
		print("  no shore for a boatyard here")
	await _hold("chapel")
	check(ui_("Level_1") == null and not help().choosing(), "a chapel has no levels: no buttons, nothing beside it")
	await _frames(3)
	check(not help().tag.visible, "and no plate with levels")
	var yaw0: float = m.cam.yaw
	var t0: Vector3 = m.cam.target
	await pt._in_key(KEY_2)
	check((m.cam.target as Vector3).distance_to(t0) > 0.5 or absf(m.cam.yaw - yaw0) > 0.01, "with it in hand the number keys are the camera's, as ever")
	await pt._in_key(KEY_ESCAPE)


## Esc in the middle, and what is remembered.
func _ESC() -> void:
	_rich()
	await _hold("dockhouse")
	await pt._in_press("Level_4")
	var was := _have(Towns.active)
	var n: int = f.services.size()
	await pt._in_key(KEY_ESCAPE)
	await _frames(3)
	check(f.tool == "select" and ui_("Level_4") == null and not help()._layer.visible and help().list.is_empty(), "Esc: the tool, the buttons and the arrows are gone")
	check(f.services.size() == n and _have(Towns.active) == was, "and nothing was built or paid")
	await _hold("dockhouse")
	check(PlaceRules.picked("dockhouse") == 4, "the next dockhouse is level 4 again")
	check(PlaceRules.picked("shrine") == 1, "a shrine is not")
	await pt._in_key(KEY_ESCAPE)


func _open_group(kind: String) -> Control:
	if f.tool != "place":
		await pt._in_click((f.game_ui.tool_buttons["place"] as Control).get_global_rect().get_center())
	for g in f.game_ui.build_groups():
		if (g.kinds as Array).has(kind) and ui_("Card_" + kind) == null:
			await pt._in_press("Group_" + str(g.id))
	await _frames(3)
	return ui_("Card_" + kind)


func _right(c: Control) -> void:
	await pt._in_click(c.get_global_rect().get_center(), MOUSE_BUTTON_RIGHT)
	await _frames(3)


func _VISIT() -> void:
	f.show_town(Towns.ids()[0])
	var tid: int = Towns.active
	var kind := ""
	var most := 0
	for k in f.service_order():
		var n: int = PlaceRules.others(f.services, f.plots.houses, k, tid).size()
		if n > most and n <= 12:
			most = n
			kind = k
	check(most >= 2, "%s has %d of a kind (%s)" % [Towns.book(tid).name, most, kind])
	var elsewhere: int = f.services.filter(func(s): return str(s.kind) == kind and int(s.get("town", 0)) != tid).size()
	print("  in other towns: ", elsewhere)
	var c := await _open_group(kind)
	var n0: int = f.services.size()
	var seen := []
	for i in most + 1:
		await _right(c)
		c = ui_("Card_" + kind)
		var t: Vector3 = m.cam.target
		seen.append(Vector2(t.x, t.z).snapped(Vector2(0.1, 0.1)))
		check(c.get_node("Visit").visible and c.get_node("Visit/N").text == "%d of %d" % [i % most + 1, most], "the button says %s" % c.get_node("Visit/N").text)
		check(not help().glow.is_empty(), "and it glows")
		if i == 1:
			if QA.has("seen"):
				PlaceRules.cfg.visit.seconds = 1000.0                   # (it stands at its brightest for the picture)
				help().glow.left = 833.0
			await _panel("visit", Vector2(t.x, t.z))
			PlaceRules.cfg.visit.seconds = 2.4
	var all: Array = PlaceRules.others(f.services, f.plots.houses, kind, tid)
	var once := {}
	for q in seen.slice(0, most):
		once[q] = true
		check(all.any(func(o): return (o.at as Vector2).distance_to(q) < 0.2), "the camera stands over one of them")
	check(once.size() == most and seen[most] == seen[0], "each once, and then the first again")
	check(f.services.size() == n0 and f.tool == "place", "nothing was placed by it")
	# none of a kind
	var none := ""
	for k in f.service_order():
		if PlaceRules.others(f.services, f.plots.houses, k, tid).is_empty():
			none = k
	if none != "":
		c = await _open_group(none)
		var t0: Vector3 = m.cam.target
		await _right(c)
		c = ui_("Card_" + none)
		check(c.get_node("Visit/N").text == "0" and (m.cam.target as Vector3).distance_to(t0) < 0.01 and help().glow.is_empty(), "no %s: 0, and the camera stays" % none)
		await _panel("visit_none", Vector2(t0.x, t0.z))
	c = await _open_group(kind)
	await pt._in_press("Card_" + kind)
	check(f.place_kind == kind and f.tool == "place" and not f.game_ui.cards_open, "a left click still takes it in hand")
	await pt._in_key(KEY_ESCAPE)
	await _frames(2)
	check(help().round_.is_empty(), "Esc: the round is forgotten")


func _ARROWS() -> void:
	f.show_town(Towns.ids()[0])
	_rich()
	var tid: int = Towns.active
	var kind := "store_house"
	var best := 0
	for k in ["store_house", "market_stall", "fish_stall", "shrine", "wood_store"]:
		var n: int = PlaceRules.others(f.services, f.plots.houses, k, tid).size()
		if n > best:
			best = n
			kind = k
	await _hold(kind)
	var all: Array = PlaceRules.others(f.services, f.plots.houses, kind, tid)
	var w: Vector2 = Towns.book(tid).at
	await _point(w + Vector2(6, 6), 140.0)
	await _frames(20)
	var want := mini(5, all.size())
	check(help().list.size() == want and help().arrows.size() == want, "%d arrows to %d %s" % [help().arrows.size(), all.size(), kind])
	var here: Vector2 = help()._for[3]
	var far: Array = all.map(func(o): return (o.at as Vector2).distance_to(here))
	far.sort()
	check(help().list.all(func(o): return (o.at as Vector2).distance_to(here) <= float(far[want - 1]) + 0.01), "to the nearest ones")
	check(help().list.all(func(o): return int(o.s.get("town", 0)) == tid), "of this town only")
	var each := []
	for i in 40:
		help()._face.queue_redraw()
		await m.get_tree().process_frame
		await m.get_tree().process_frame
		each.append([help().ms, help().parts])
	each.sort_custom(func(a, b): return a[0] < b[0])
	print("  one drawing of it all: %.2f ms (middle of 40; arrows and tag %s)" % [each[20][0], each[20][1]])
	await _panel("arrows", w, 120.0)
	await _point(w + Vector2(6, 6), 14.0)
	await _frames(20)
	var view := Rect2(Vector2.ZERO, help()._face.size)
	check(help().arrows.any(func(a): return a.out) and help().arrows.all(func(a): return not a.out or view.has_point(a.to)), "close by, those out of view stop at the edge")
	await _panel("arrows_near", w, 32.0)
	await pt._in_key(KEY_ESCAPE)
	await _frames(3)
	check(help().arrows.is_empty() and not help()._layer.visible, "Esc: no arrows")


## Saved, and loaded in the middle of placing: the building keeps its level, the tool is put away, and it goes on working.
func _SAVE() -> void:
	if after.is_empty():
		var q := Vector2.INF
		for tid in Towns.ids():
			f.show_town(tid)
			q = _joint(2)
			if q != Vector2.INF:
				break
		_rich()
		await _hold("dockhouse")
		await pt._in_press("Level_2")
		await _point(q)
		await pt._in_click(_on(q))
		await _frames(3)
		check(int(f.services[-1].get("level", 1)) == 2, "a level 2 dockhouse (%s)" % f.note)
		await pt._in_press("Level_3")
		f.save_game(SLOT)
		loading = {"slot": SLOT, "at": f.services[-1].at, "tid": Towns.active}
		return
	await _frames(10)
	var mine: Array = f.services.filter(func(s): return str(s.kind) == "dockhouse" and (s.at as Vector2).distance_to(after.at) < 0.1)
	check(mine.size() == 1 and int(mine[0].get("level", 1)) == 2, "after the load it is still level 2")
	check(PlaceRules.picked("dockhouse") == 1, "a loaded game begins at level 1")
	f.show_town(int(after.tid))
	await _hold("dockhouse")
	check(ui_("Level_5") != null, "and the levels are there again")
	await pt._in_key(KEY_2)
	check(PlaceRules.picked("dockhouse") == 2, "the key works too")
	await pt._in_key(KEY_ESCAPE)


## SHR1: a shrine comes in three looks at one price. Each is picked by its picture, placed with a click, and is still itself after a load.
func _LOOKS() -> void:
	var L := PlaceRules.looks("shrine")
	if after.is_empty():
		f.show_town(Towns.ids()[0])
		_rich()
		var tid: int = Towns.active
		var made := []
		for k in [2, 3, 1]:
			await _hold("shrine")
			check(ui_("Level_1") != null and ui_("Level_3") != null and ui_("Level_4") == null, "three pictures to choose from")
			await pt._in_press("Level_%d" % k)
			check(PlaceRules.picked("shrine") == k, "a click on picture %d picks it" % k)
			var q := _ground("shrine")
			check(q != Vector2.INF, "room for a shrine")
			if q == Vector2.INF:
				return
			await _point(q)
			await _panel("look%d_in_hand" % k, q, 26.0)
			var was := _have(tid)
			var n: int = f.services.size()
			await pt._in_click(_on(q))
			await _frames(3)
			check(f.services.size() == n + 1 and str(f.services[-1].kind) == "shrine", "one click places it (%s)" % f.note)
			if f.services.size() == n:
				continue
			var s: Dictionary = f.services[-1]
			check(int(s.get("look", 1)) == k and not s.has("level"), "it is look %d and has no level: %s" % [k, s])
			check(f.note.contains(str(L[k - 1].name)), "and it says so: %s" % f.note)
			var now := _have(tid)
			check(was.coin - now.coin == Coin.cost("shrine") and was.stone - now.stone == Coin.cost_stone("shrine"), "for the price of one shrine (%d coin, %d stone)" % [was.coin - now.coin, was.stone - now.stone])
			made.append([s.at, k])
			await pt._in_key(KEY_ESCAPE)
			await _frames(30)
			await _panel("look%d_placed" % k, s.at, 13.0, 30.0 if not s.has("face") else rad_to_deg(PlotField.svc_yaw(s)) + 25.0)
		_looks_there(made)
		f.save_game(SLOT)
		loading = {"slot": SLOT, "at": made, "tid": tid}
		return
	await _frames(40)
	_looks_there(after.at)
	check(PlaceRules.picked("shrine") == 1, "a loaded game begins with the first look")


## Every shrine stands there in its own look: the mesh of that look, and nothing of the others.
func _looks_there(made: Array) -> void:
	for q in made:
		var mine: Array = f.services.filter(func(s): return str(s.kind) == "shrine" and (s.at as Vector2).distance_to(q[0]) < 0.1)
		check(mine.size() == 1 and int(mine[0].get("look", 1)) == int(q[1]), "the shrine at %s is look %d" % [q[0], q[1]])
		var want := Kit.mesh(str(PlaceRules.looks("shrine")[int(q[1]) - 1].kit), str(PlaceRules.looks("shrine")[int(q[1]) - 1].node))
		var seen := 0
		for x in m.find_children("*", "MeshInstance3D", true, false):
			var g: Vector3 = (x as MeshInstance3D).global_position
			if (x as MeshInstance3D).mesh == want and Vector2(g.x, g.z).distance_to(q[0]) < 0.5:
				seen += 1
		check(want != null and seen >= 1, "and is drawn so (%d)" % seen)
