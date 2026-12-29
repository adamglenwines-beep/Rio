extends RefCounted
## WHY2 (30 Dec 2026): pictures of what the game says when something is wrong, for the version before and this one alike (in a window): the small town of why_small.gd, step by step, and two cards of a late town.
##   ... --rendering-method forward_plus ... -- --play --qa=res://tests/qa/why_shots.gd --out=<dir> [--qasave=late: the late town's cards instead]
const QA := preload("res://tests/qa/qa.gd")
const SMALL := preload("res://tests/qa/why_town.gd")
var m
var f: PlotField
var ui: GameUI
var out := ""


func run(m_) -> void:
	m = m_
	f = m.field
	ui = f.game_ui
	out = QA.arg("out", "user://why")
	m.get_viewport().disable_3d = true
	for i in 6:
		await m.get_tree().process_frame
	if (QA.arg("qasave", "") != ""):
		await _late()
	else:
		await _small()
	m.get_tree().quit()


func _look(at: Vector2, dist := 95.0) -> void:
	QA.look(m, f._g3(at, 0.0), 215.0, -34.0, dist)


## A picture with the house card of `hid` open, and the box beside it for `box` ("" = none).
func _card(name: String, hid: String, box := "") -> void:
	f.set_tool("select")
	f.close_picker()
	for h in f.plots.houses:
		if f.house_id(h) == hid:
			f.picked = h.m
			_look(h.m)
			f._fill_picker()
	await _frames(12)
	var c = f.picker_box.get_node_or_null("HomeCard")
	if c != null and box != "":
		c.open_side(box, true)
	await _snap(name)
	f.close_picker()


## A picture with the box under one of the numbers at the top.
func _top(name: String, id: String) -> void:
	f.set_tool("select")
	f.close_picker()
	ui.update()
	await _frames(3)
	ui.hover_pin = true
	ui._hover_id = id
	ui._hover_shown = ""
	ui._hover_t = 9.0
	ui._bar_hover(0.0)
	await _snap(name)
	ui.hover_pin = false
	ui._hover_id = ""
	ui.hover_panel.visible = false


func _frames(n: int) -> void:
	var was := Growth.speed
	Growth.speed = "paused"                                  # (the hours go by between the pictures, never while one is made)
	for i in n:
		await m.get_tree().process_frame
	Growth.speed = was


func _snap(name: String) -> void:
	var was := Growth.speed
	Growth.speed = "paused"
	m.get_viewport().disable_3d = (QA.arg("qasave", "") != "")          # (the late town: the cards alone; its houses take the cloud minutes a picture)
	await QA.snap(m, "%s/%s.png" % [out, name], 6)
	m.get_viewport().disable_3d = true
	Growth.speed = was
	print("Why shots: %s" % name)


func _small() -> void:
	var T = SMALL.new()
	T.f = f
	T.fs = SMALL.start(m)
	m.sun_follows = false
	m._set_time(10.0)
	var fs = T.fs
	for s in SMALL.STEPS:
		await fs._do(s)
	T.hours(3)
	await fs._do({"do": "place", "kind": "fish_stall", "at": [60.5, -68.5]})
	f.refresh(false)
	_look(Vector2(80, -57))
	await _card("1-no-fisher", str(T.without("food")[0].house))
	await fs._do({"do": "function", "trade": "fishing", "near": [88, -64], "keep_plain": 0})
	T.hours(2.0)
	for i in 30:
		if await fs._do({"do": "function", "trade": "woodcutter", "near": [74, -58], "keep_plain": 0}) == "":
			break
		T.hours(0.5)
	T.hours(2.0)
	Towns.book(0).level = 2                                   # (the first-time player's town grew at this moment)
	await fs._do({"do": "function", "trade": "fishing", "near": [88, -64], "keep_plain": 0})
	f.refresh()
	T.hours(2.0)
	f.refresh(false)
	var bought: Array = T.without("food").filter(func(q): return not (LiveFish.towns[0].larder.get("%s/%d" % [q.house, q.floor], []) as Array).is_empty())
	await _card("2-bought", str(bought[-1].house), "need_food")
	_look(Vector2(80, -57))
	await _top("3-food-number", "food")
	var d := Records.today
	while Records.today == d:
		T.hours(0.5)
	await fs._do({"do": "brush", "pts": [[85.4, -46.1], [96.7, -52.6], [86.8, -43.3], [99.7, -44.7], [87.2, -39.3], [100.1, -40.8], [87.6, -35.3], [100.6, -36.8]]})
	var i := 0
	while Play.families(0) + int(Play.waiting_by.get(0, 0)) < 6 and i < 200:
		T.hours(0.25)
		i += 1
	f.refresh(false)
	_look(Vector2(84, -52))
	f.set_tool("select")
	f.close_picker()
	ui.update()
	await _frames(3)
	ui.update()
	ui.toast_panel.visible = false
	await _snap("0-sign")                                    # nobody points at anything
	await _top("4-plots-free", "room")
	await _top("5-list", "stuck")
	ui.update()
	ui._bar_click("stuck")                                   # one click on the sign: where does it take him?
	await _frames(6)
	await _snap("6-clicked")
	f.close_picker()
	var new_: Array = T.without("food")
	await _card("10-newcomer", str(new_[-1].house), "need_food")
	var D := Records.today
	while Records.today == D:                                 # (the week with the newcomers is written down)
		T.hours(0.5)
	f.set_tool("select")
	f.game_ui.production.open("fish")
	await _frames(6)
	await _snap("11-production")
	f.game_ui.production.close()
	await fs._do({"do": "function", "trade": "quarry", "near": [78, -56], "keep_plain": 0})
	f.refresh(false)
	f.set_tool("select")
	ui.update()
	await _frames(3)
	await _snap("0-sign-waits")
	Towns.book(0).stock = {"stone": 20, "wood": 40}
	i = 0
	while T.without("fuel").is_empty() and i < 200:
		T.hours(0.5)
		i += 1
	var cold: Array = T.without("fuel")
	if not cold.is_empty():
		await _card("7-cold", str(cold[0].house), "need_fuel")
	Towns.book(0).purse = 300
	await fs._do({"do": "place", "kind": "wood_store", "at": [56, -62]})
	await _top("8-list-after-store", "stuck")
	await fs._do({"do": "place", "kind": "shrine", "at": [62, -54]})
	Upgrades.auto = false                                    # (the player's clicks move the houses up, as in a new game)
	await fs._do({"do": "function", "trade": "woodcutter", "near": [92, -40], "keep_plain": 0})
	i = 0
	while Upgrades.ready.is_empty() and i < 200:
		T.hours(1.0)
		i += 1
	Towns.book(0).purse = 60
	Towns.book(0).stock = {"stone": 3, "wood": 6}
	f.refresh(false)
	if not Upgrades.ready.is_empty():
		f._ready_seen = 0
		f._draw_ready_marks() if f.has_method("_draw_ready_marks") else null
		await _card("9-ready", str(Upgrades.ready.keys()[0]), "up")


func _late() -> void:
	Play.ready()
	Play.cfg["autosave"] = false
	m.sun_follows = false
	m._set_time(10.0)
	Growth.speed = "paused"
	for i in 400:
		f._play_tick(float(Coin.cfg.rent.every_seconds) / 480.0)
	f.refresh(false)
	var tid := Towns.active
	var missing := func(q): return (q.needs as Dictionary).values().filter(func(n): return not bool(n.met)).size()
	var fams: Array = (f.fams_by.get(tid, []) as Array).filter(func(q): return int(q.floor) == 0)
	fams.sort_custom(func(a, b): return [-missing.call(a), str(a.house)] < [-missing.call(b), str(b.house)])
	await _card("late-most", str(fams[0].house))
	var some: Array = fams.filter(func(q): return missing.call(q) == 1 and (q.needs as Dictionary).size() > 7)
	if not some.is_empty():
		await _card("late-one", str(some[0].house))
	await _top("late-list", "stuck")
	await _top("late-food", "food")
