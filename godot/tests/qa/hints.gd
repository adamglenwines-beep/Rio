extends RefCounted
## HELP1 (30 Dec 2026): a new game played by somebody who does NOTHING until a hint comes, and then what the hint shows, with real clicks (in a window; --draw with the 3D picture on for the pictures). The goal box is never clicked.
## At every hint: is it alone, clear of every button, card and sign, on the screen, is its thing where it points, and does it go once it is done? At the end: which came and when, and what never did.
##   xvfb-run ... godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1600x900 -- --play --plotdraw --askplots --hints --qa=res://tests/qa/hints.gd [--out=<dir>] [--draw] [--families=10] [--days=12]
## --qasave=<slot>: a town saved before there were hints: none may come.
## --startscreen --hintsmenu: none beside the screen for a new game, the first one after Start, and the Menu's two buttons by real clicks: off (in the next new game too), on, Show them all again.
const QA := preload("res://tests/qa/qa.gd")
const Hand := preload("res://scripts/fresh_plots.gd")
const LANE := [[86, -58], [93, -46], [95, -28]]
const LANE2 := [[95, -28], [92, -8], [92, 12]]
var m
var f: PlotField
var ui: GameUI
var P
var hand
var hv: HintView
var fails := 0
var shots := 0
var seen := {}
var used := {}


func ok(yes: bool, what: String) -> void:
	print("Hints: %s %s" % ["ok:  " if yes else "WRONG:", what])
	fails += 0 if yes else 1


func frames(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


func snap(name: String) -> void:
	if QA.arg("out") == "":
		return
	m.get_viewport().disable_3d = not QA.has("draw")
	shots += 1
	await QA.snap(m, "%s/%02d-%s.png" % [QA.arg("out"), shots, name], 4)
	m.get_viewport().disable_3d = true


func hours(n: float) -> void:
	var step := float(Coin.cfg.rent.every_seconds) / 480.0
	Growth.speed = "slow"
	for i in int(n * 20.0):
		f._play_tick(step)
	Growth.speed = "paused"
	await frames(2)
	f.refresh(false)
	ui.update()


func look(at: Vector2, dist := 75.0) -> void:
	QA.look(m, f._g3(at, 0.0), 215.0, -48.0, dist)
	await frames(3)


## Real seconds go by and he does nothing. True when a hint is up.
func wait_for(s: float, other_than := "") -> bool:
	var end := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < end:
		await m.get_tree().process_frame
		if hv.visible and hv.now + hv.step != other_than:
			await frames(2)
			return true
	return false


func judge() -> void:
	var r := hv.plate.get_global_rect()
	var id := "%s, %s" % [hv.now, hv.step]
	var over := []
	var stack: Array = ui.get_children() + (m.sea_map.get_children() if m.sea_map != null else [])
	while not stack.is_empty():
		var c = stack.pop_back()
		if c is CanvasLayer or c is Control and (not (c as Control).visible or c == hv or c == hv.ring):
			continue
		if (c is Button or c is Label or c is Panel or c is PanelContainer) and (c as Control).get_global_rect().has_area():
			if (c as Control).get_global_rect().intersects(r):
				over.append(str(c.name))
			continue
		stack.append_array(c.get_children())
	for l in m.map_signs:
		if (l as Label3D).visible and not m.cam.is_position_behind(l.global_position) and l.transparency < 0.9 and r.has_point(m.cam.unproject_position(l.global_position)):
			over.append("sign " + (l as Label3D).text)
	ok(over.is_empty() and m.get_viewport().get_visible_rect().encloses(r), "%s: '%s' lies free on the screen %s%s" % [id, Hints.words(hv.now, hv.N), str(r), "" if over.is_empty() else ": over " + str(over)])
	ok(hv._tip.distance_to(hv._spot()) < (260.0 if (hv.N.at as Dictionary).has("tool") else 130.0), "%s: its arrow ends near the thing (%d px)" % [id, int(hv._tip.distance_to(hv._spot()))])


func run(m_) -> void:
	m = m_
	f = m.field
	ui = f.game_ui
	hv = ui.hint
	P = m.play("play_test")
	Play.ready()
	Play.cfg["autosave"] = false
	m.get_viewport().disable_3d = true
	await frames(8)
	if QA.has("hintsmenu"):
		await by_menu()
		print("Hints: done, %d wrong" % fails)
		m.get_tree().quit(0)
		return
	if QA.arg("qasave") != "":                                 # a town saved before there were hints: none, however long he does nothing
		ok(Play.families(0) > 0, "%s is loaded: %d families" % [QA.arg("qasave"), Play.families(0)])
		await frames(8)
		hv.played = 9999.0
		ok(not Hints.on, "its hints are off")
		ok(not await wait_for(25.0) and hv.log.is_empty(), "and none comes")
		print("Hints: done, %d wrong" % fails)
		m.get_tree().quit(0)
		return
	m.sun_follows = false
	m._set_time(9.0)
	Growth.speed = "paused"
	hand = Hand.new()
	FreshStart.ready()
	hand.m = m
	hand.f = f
	hand.cfg = FreshStart.cfg.drawn
	ok(Hints.on and Hints.done.is_empty(), "a new game has its hints on")
	await look(Vector2(72, -60))
	await P._in_move(Vector2(800, 500))
	var want := int(QA.arg("families", "10"))
	var last := ""
	var quiet := 0
	var end := Records.today + int(QA.arg("days", "12"))
	while Play.families(0) < want and Records.today < end and fails < 12:
		if f.tool == "place" and not Towns.wells(f.services).is_empty():                                  # (a hint does not move the camera: he looks at his piazza himself)
			await look(Towns.book(0).at, 60.0)
		var up := await wait_for(18.0 if Play.families(0) == 0 else 9.0, last)
		if up:
			quiet = 0
			await one()
			last = ""
			continue
		quiet += 1
		if Play.families(0) == 0 and int(Play.room_by.get(0, 0)) == 0:
			ok(false, "nothing has come for 18 seconds, and there is no home yet: %s" % str(ui.goal_rows.rows.map(func(r): return r.words)))
			break
		await hours(2.0)
		print("Hints: day %d %05.2f: %d families, %d free places, coin %d, stock %s | the box: %s" % [Records.today, f.day_hour(), Play.families(0), int(Play.room_by.get(0, 0)), int(Towns.book(0).purse), str(Towns.book(0).stock), str(ui.goal_rows.rows.map(func(r): return r.words))])
		if int(Play.room_by.get(0, 0)) == 0 and GoalBox._planned(-1) == 0 and (Hints.done.has("room") or f.tool == "zone"):     # (more plots: he can do that by now; the hint is not to come again)
			await shape(4)
			await P._in_press("Zone_hammer_all")
			await P._in_key(KEY_ESCAPE)
			await P._in_key(KEY_ESCAPE)
		elif int(Play.room_by.get(0, 0)) == 0 and GoalBox._planned(-1) == 0 and f.tool == "select":     # (the box says "draw more plots": he takes the tool, and the hint shows where)
			await P._wl_tool("zone")
			var g = Hints._ground(f)
			if g != null:                                              # (and he looks along his road)
				await look(g, 60.0)
	print("Hints: the end, day %d: %d families, coin %d, stock %s" % [Records.today, Play.families(0), int(Towns.book(0).purse), str(Towns.book(0).stock)])
	for e in hv.log:
		print("Hints log: %s" % str(e))
	ok(Play.families(0) >= want, "%d families" % Play.families(0))
	print("Hints: never came: %s" % str(Hints.cfg.hints.map(func(h): return h.id).filter(func(id): return not seen.has(id))))
	# clicked away, and it stays away
	Hints.done.erase("hover")
	hv.knows = false
	hv.played = 9999.0
	await P._in_key(KEY_ESCAPE)
	f.close_picker()
	await P._in_move(Vector2(800, 420))
	Hints.done.merge({"grow": true, "far": true, "steps": true, "homes": true, "stall": true, "room": true, "work": true}, true)
	if await wait_for(12.0) and hv.now == "hover":
		await judge()
		await snap("hover")
		var fams := f.plots.houses.size()
		await P._in_click(hv.plate.get_global_rect().get_center())
		await frames(3)
		ok(not hv.visible and Hints.done.has("hover") and f.plots.houses.size() == fams and f.picked == null, "a click on it: it is gone, and the ground under it took no click")
		ok(not await wait_for(6.0), "and it does not come back")
	else:
		ok(false, "'Rest the mouse on things' did not come (up: '%s')" % hv.now)
	# saved, loaded; and a town saved without
	SaveGame.save(f, "hints_test")
	var d := SaveGame.read("hints_test")
	ok((d.hints as Dictionary).get("on") == true and (d.hints.done as Array).has("well"), "the saved game knows them: %s" % str(d.hints))
	print("Hints: done, %d wrong" % fails)
	m.get_tree().quit(0)


## A hint is up: look at it, do what it shows, and it must go.
func one() -> void:
	var id := hv.now
	var step := hv.step
	seen[id] = true
	var key := id + step
	used[key] = int(used.get(key, 0)) + 1
	print("Hints: day %d %05.2f, played %.0f s, still %.1f s: %s, %s: '%s' (%d families; the box: %s)" % [Records.today, f.day_hour(), hv.played, hv.still, id, step, Hints.words(id, hv.N), Play.families(0), str(ui.goal_rows.rows.map(func(r): return r.words))])
	await judge()
	await snap("%s-%s" % [id, step])
	if used[key] > 3:
		ok(false, "%s, %s for the %dth time" % [id, step, used[key]])
		hv.away()
		return
	var b := hv._button()
	var at := hv._spot()
	if b != null and id != "hover":
		await P._in_click(b.get_global_rect().get_center())
	match key:
		"wellspot", "approvespot", "growspot", "workspot", "homesspot", "stallhouse", "stallspot":
			await P._in_click(at)
		"roadspot":
			await P._in_click(at)
			for q in LANE:
				await P._in_click(P._in_at(Vector2(q[0], q[1])))
			await P._in_key(KEY_ENTER)
		"plotsspot":
			await round_it(hv.N.at.map)
		"hoverspot":
			await P._in_move(b.get_global_rect().get_center())
			await m.get_tree().create_timer(1.5).timeout
		"roomroad":                                                 # (the Roads tool is in his hand now: he draws on from the first road's end)
			await look(Vector2(92, -10))
			for q in LANE2:
				await P._in_click(P._in_at(Vector2(q[0], q[1])))
			await P._in_key(KEY_ENTER)
			await P._in_key(KEY_ESCAPE)
		"roommore", "roomspot":
			await round_it(hv.N.at.map)
			await tick()
			ok(GoalBox._planned(-1) > 0, "homes fit where it showed: %d planned" % GoalBox._planned(-1))
			await P._in_press("Zone_hammer_all")
			await P._in_key(KEY_ESCAPE)
			await P._in_key(KEY_ESCAPE)
		"farspot", "stepsspot":
			hv.away()
	if key == "workcard" or key == "homesspot":
		if key == "homesspot":
			await frames(4)
			await P._in_press("Work", f.picker_box)
		await frames(4)
		await snap("choose")
		var good := str(hv.N.get("pic", ""))
		var use := "fishing" if key == "workcard" else WhyGo.maker_of(good)
		var fb := ui.find_child("Fn_" + use, true, false) as Control
		if fb == null:
			fb = m.get_tree().root.find_child("Fn_" + use, true, false) as Control
		ok(fb != null and fb.is_visible_in_tree(), "the work '%s' is there to be chosen" % use)
		if fb != null:
			await P._in_click(fb.get_global_rect().get_center())
		await frames(3)
		await P._in_key(KEY_ESCAPE)
		f.close_picker()
	elif key in ["growspot", "stallhouse"]:
		await frames(3)
		ok(f.picker.visible, "a click there opens the house")
		await P._in_key(KEY_ESCAPE)
		f.close_picker()
		if key == "stallhouse":                                    # (the box says what, a click on it puts it in the hand)
			WhyGo.go(f, {"do": "place", "kind": "fish_stall", "at": null})
	elif key == "stallspot":
		await P._in_key(KEY_ESCAPE)
	elif key == "approvebutton":
		await P._in_key(KEY_ESCAPE)
		await P._in_key(KEY_ESCAPE)
	ui.update()
	await frames(4)
	if id != "stall" and f.tool == "place" and Towns.is_well(str(f.place_kind)) and not Towns.wells(f.services).is_empty():
		await P._in_key(KEY_ESCAPE)
	await m.get_tree().create_timer(0.3).timeout
	ok(not (hv.visible and hv.now == id and hv.step == step), "%s, %s: done, and it is gone at once" % [id, step])


## Click round the ground a hint shows, up to the road beside it.
func round_it(g: Vector2) -> void:
	var near: Dictionary = f.plots.nearest(g)
	var out := (g - (near.point as Vector2)).normalized()
	var p0: Vector2 = near.point
	await look(g, 60.0)
	for q in [p0 + out * 3.0 - out.orthogonal() * 9.0, p0 + out * 3.0 + out.orthogonal() * 9.0, p0 + out * 14.0 + out.orthogonal() * 9.0, p0 + out * 14.0 - out.orthogonal() * 9.0]:
		await P._in_click(P._in_at(q))


func shape(n: int) -> void:
	var part: Dictionary = hand.next_part(0, n)
	if part.is_empty() and f.plots.paths.size() < 2:
		await P._wl_tool("draw")
		await look(Vector2(92, -10))
		for q in LANE2:
			await P._in_click(P._in_at(Vector2(q[0], q[1])))
		await P._in_key(KEY_ENTER)
		await P._in_key(KEY_ESCAPE)
		part = hand.next_part(0, n)
	if part.is_empty():
		print("Hints: no ground left beside the roads")
		return
	if f.tool != "zone":
		await P._wl_tool("zone")
	var mid := Vector2.ZERO
	for q in part.spots:
		mid += q / float((part.spots as Array).size())
	await look(mid, 60.0)
	for i in part.spots.size():                                 # (his shapes may have more than four corners: Shift from the fourth on, then the tick)
		await P._in_click(P._in_at(part.spots[i]), MOUSE_BUTTON_LEFT, i >= 3)
	await tick()
	ui.update()
	if PlotDraw.zones.values().all(func(z): return (z.houses as Dictionary).is_empty()):
		hand._tried.append(PackedVector2Array(part.spots))


## The Menu is opened, one of its buttons clicked, and the Menu put away.
func in_menu(name: String) -> void:
	if not ui.menu.visible:
		await P._in_click((ui.menu_btn as Control).get_global_rect().get_center())
		await frames(6)
	ok(await P._in_press(name), "Menu: '%s' is there to be clicked" % name)
	await frames(6)
	if ui.menu.visible:
		await P._in_click((ui.menu_btn as Control).get_global_rect().get_center())
		await frames(6)
	await P._in_move(Vector2(800, 420))


func by_menu() -> void:
	var scr := func(): return ui.get_node_or_null("StartScreen")
	ok(scr.call() != null, "the screen for a new game is open")
	ok(not await wait_for(20.0), "no hint comes while it is")
	ok(await P._in_press("Start", scr.call()), "Start")
	await frames(20)
	await P._in_move(Vector2(800, 420))
	ok(Hints.on and Hints.done.is_empty(), "the new game has its hints on")
	ok(await wait_for(25.0) and hv.now == "well", "the first one comes: '%s'" % hv.now)
	await snap("first")
	await in_menu("Hints")
	ok(not Hints.on and ui.hints_btn.text == str(Hints.cfg.menu.off), "a click: '%s'" % ui.hints_btn.text)
	ok(not await wait_for(20.0), "and none comes")
	await in_menu("NewGame")
	ok(scr.call() != null and await P._in_press("Start", scr.call()), "another new game")
	await frames(20)
	ok(not Hints.on and not await wait_for(20.0), "they are off in it too")
	await in_menu("Hints")
	ok(Hints.on and await wait_for(25.0), "on again: '%s' comes" % hv.now)
	var id := hv.now
	await P._in_click(hv.plate.get_global_rect().get_center())
	await frames(4)
	ok(Hints.done.has(id) and not hv.visible, "clicked away")
	await in_menu("HintsAgain")
	ok(Hints.done.is_empty() and await wait_for(25.0, "") and hv.now == id, "'Show them all again': '%s' comes back" % hv.now)


## The tick beside the shape: right after a click it lets clicks through for a moment (so that the next point can be put there), then it can be pressed.
func tick() -> void:
	if PlotDraw.drawing.is_empty():                             # (the fourth click finished it by itself: the hammer stands there now, and lets clicks through for the same moment)
		await _can_be_pressed("Zone_hammer_all")
		return
	await _can_be_pressed("Zone_tick")
	await P._in_press("Zone_tick")


func _can_be_pressed(name: String) -> void:
	for i in 240:
		var b := ui.find_child(name, true, false) as Button
		if b != null and b.is_visible_in_tree() and b.mouse_filter == Control.MOUSE_FILTER_STOP and not b.disabled:
			break
		await frames(1)
