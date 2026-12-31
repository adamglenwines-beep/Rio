extends RefCounted
## GOAL1 (30 Dec 2026): a new game played by somebody who only does what the box at the top left says, with real clicks (in a window; --draw with the 3D picture on for the pictures, else only the screens).
## It clicks the first line of the box and then what that line has put in hand; it knows the ground, for a newcomer sees it. On a version before GOAL1 the same clicks are made without the box, for pictures beside each other.
##   xvfb-run ... godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1600x900 -- --play --plotdraw --askplots --qa=res://tests/qa/goal_box.gd [--out=<dir>] [--draw] [--days=6] (with --days=1 there is still ground for the last part: plots that no road reaches)
const QA := preload("res://tests/qa/qa.gd")
const Hand := preload("res://scripts/fresh_plots.gd")
const LANE := [[72, -58], [86, -58], [93, -46], [95, -28]]
const LANE2 := [[95, -28], [92, -8], [92, 12]]
var m
var f: PlotField
var ui: GameUI
var P
var hand
var fails := 0
var shots := 0
var new := false
var seen := []


func ok(yes: bool, what: String) -> void:
	print("Goal box: %s %s" % ["ok:  " if yes else "WRONG:", what])
	fails += 0 if yes else 1


func frames(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


func rows() -> Array:
	ui.update()
	return ui.goal_rows.rows if new else []


func said() -> String:
	return " / ".join(PackedStringArray(rows().map(func(r): return "%s%s%s%s" % ["[in hand] " if r.hand else "", r.words, "" if r.go.is_empty() else " >", "" if r.need.is_empty() else " " + str(r.need)])))


func tell(what: String) -> void:
	var s := said()
	seen.append(s)
	print("Goal box: day %d %05.2f, %s: %d families, %d free places, coin %d, stock %s | %s" % [Records.today, f.day_hour(), what, Play.families(0), int(Play.room_by.get(0, 0)), int(Towns.book(0).purse), str(Towns.book(0).stock), s])


func snap(name: String) -> void:
	if QA.arg("out") == "":
		return
	var was := Growth.speed
	Growth.speed = "paused"
	ui.update()
	m.get_viewport().disable_3d = not QA.has("draw")
	shots += 1
	await QA.snap(m, "%s/%02d-%s.png" % [QA.arg("out"), shots, name], 4)
	m.get_viewport().disable_3d = true
	Growth.speed = was


func hours(n: float) -> void:
	var step := float(Coin.cfg.rent.every_seconds) / 480.0
	Growth.speed = "slow"
	for i in int(n * 20.0):
		f._play_tick(step)
	Growth.speed = "paused"
	await frames(2)
	f.refresh(false)
	ui.update()


## A real click on the first line of the box. False: there is none, or nothing to click.
func click_first() -> bool:
	var R := rows()
	if R.is_empty() or (R[0].go as Dictionary).is_empty():
		return false
	var p: Control = ui.goal_rows.find_child("Goal_" + str(R[0].id), true, false)
	await P._in_click(p.get_global_rect().get_center())
	await frames(3)
	return true


func look(at: Vector2, dist := 75.0) -> void:
	QA.look(m, f._g3(at, 0.0), 215.0, -48.0, dist)
	await frames(3)


## What a click on the first line must have put in hand.
func take(id: String, tool: String, key: Key) -> void:
	if new:
		var R := rows()
		ok(not R.is_empty() and str(R[0].id) == id, "the box says: %s" % said())
		await click_first()
		ok(f.tool == tool, "a click on that line takes the tool '%s'" % f.tool)
	else:
		await P._in_key(key)
		if tool == "place":
			await P._in_build("fountain")
	ui.update()


func run(m_) -> void:
	m = m_
	f = m.field
	ui = f.game_ui
	P = m.play("play_test")
	new = "goal_rows" in ui
	Play.ready()
	Play.cfg["autosave"] = false
	m.get_viewport().disable_3d = true
	await frames(8)
	m.sun_follows = false
	m._set_time(9.0)
	Growth.speed = "paused"                                  # (the hours go by between the clicks: hours())
	hand = Hand.new()
	FreshStart.ready()
	hand.m = m
	hand.f = f
	hand.cfg = FreshStart.cfg.drawn
	await look(Vector2(72, -60))
	tell("the start")
	await snap("start")
	await take("well", "place", KEY_C)
	tell("the well in hand")
	await snap("well-in-hand")
	await P._in_click(P._in_at(Vector2(66, -66)))
	await frames(4)
	ok(not Towns.wells(f.services).is_empty(), "the well stands")
	if f.tool == "place":
		await P._in_key(KEY_ESCAPE)
	tell("the well stands")
	await snap("road")
	await take("road", "draw", KEY_L)
	tell("the road in hand")
	for q in LANE:
		await P._in_click(P._in_at(Vector2(q[0], q[1])))
	await P._in_key(KEY_ENTER)
	await frames(4)
	ok(f.plots.paths.size() == 1, "the road is drawn")
	await P._in_key(KEY_ESCAPE)
	ui.update()
	tell("the road is drawn")
	await snap("plots")
	if new:
		await take("plots", "zone", KEY_P)
		tell("the plots tool in hand")
		await snap("plots-in-hand")
	await shape(4, true)
	# the hours go by; whatever the box says is done
	await P._in_key(KEY_ESCAPE)
	var end := Records.today + int(QA.arg("days", "6"))
	var snaps := {}
	for turn in 24 * int(QA.arg("days", "6")) + 40:
		if Records.today >= end or Play.families(0) >= 13:
			break
		await hours(1.0)
		var R := rows()
		var key := " / ".join(PackedStringArray(R.map(func(r): return str(r.words))))
		if new and not snaps.has(key):
			snaps[key] = true
			tell("the box now")
			await snap("later")
		if new and not R.is_empty():
			await follow(R[0])
		if not new and Play.families(0) == 6 and int(Play.room_by.get(0, 0)) > 0 and not snaps.has("w"):
			snaps["w"] = true
			await hours(2.0)
			tell("homes wait")
			await snap("homes-wait")
		if not new and int(Play.room_by.get(0, 0)) == 0 and Play.families(0) < 9:
			await shape(4, false)
			await P._in_key(KEY_ESCAPE)
	tell("the end")
	if new:
		ok(Play.families(0) >= mini(8, 4 + 2 * QA.arg("days", "6").to_int()), "whoever only follows the box has %d families after %s days" % [Play.families(0), QA.arg("days", "6")])
	if new:
		await far_plots()
	print("Goal box: done, %d wrong" % fails)
	m.get_tree().quit(0)


## A shape by the lane, with real clicks: the corners, the tick, the big hammer.
func shape(n: int, pics: bool, tries := 0) -> void:
	var part: Dictionary = hand.next_part(0, n)
	if part.is_empty():
		print("Goal box: no ground left beside the lanes%s" % (": a second road" if f.plots.paths.size() < 2 else ""))
		if f.plots.paths.size() < 2:
			await P._wl_tool("draw")
			await look(Vector2(92, -10))
			for q in LANE2:
				await P._in_click(P._in_at(Vector2(q[0], q[1])))
			await P._in_key(KEY_ENTER)
			await P._in_key(KEY_ESCAPE)
			await shape(n, pics, tries + 1)
		return
	if f.tool != "zone":
		await P._wl_tool("zone")
	var mid := Vector2.ZERO
	for q in part.spots:
		mid += q / float((part.spots as Array).size())
	await look(mid, 60.0)
	for i in part.spots.size():                                 # (Shift from the fourth on: the shape waits for the tick)
		await P._in_click(P._in_at(part.spots[i]), MOUSE_BUTTON_LEFT, i >= 3)
	ui.update()
	if pics:
		tell("the corners are set")
		await snap("tick")
	await P._in_press("Zone_tick")
	ui.update()
	if PlotDraw.zones.values().all(func(z): return (z.houses as Dictionary).is_empty()):
		print("Goal box: nothing fits there: %s" % str(ui.toast_label.text))
		hand._tried.append(PackedVector2Array(part.spots))       # (he tries another piece of ground)
		if tries < 8:
			await shape(n, false, tries + 1)
		return
	tell("the shape is ticked")
	await snap("hammer")
	if new:
		ok(rows()[0].id == "hammer", "the box leads to the hammer: %s" % said())
	await P._in_press("Zone_hammer_all")
	ui.update()
	tell("approved, and the game says '%s'" % str(ui.toast_label.text))
	await snap("approved")


## Do what the line says: click it, then what it put in hand.
func follow(R: Dictionary) -> void:
	var go: Dictionary = R.go
	if go.is_empty() or (R.need as Dictionary).has("coin"):
		return
	if str(go.do) == "at" or bool(R.get("waits", false)):       # (nothing to do there but wait)
		return
	var before := said()
	if not await click_first():
		return
	match str(go.do):
		"plots":
			if R.id == "hammer":
				await P._in_press("Zone_hammer_all")
				ok(GoalBox.steps(f).all(func(r): return r.id != "hammer"), "the hammer that the line shows does it: %s" % said())
			else:
				await shape(3, false)
		"work", "use":
			ok(ui.function_menu.asked == str(go.use) or f.tool == "paint", "the square of '%s' is marked" % str(go.use))
			await snap("work")
			var b: Control = ui.function_menu.squares.get(str(go.use))
			if b != null and b.is_visible_in_tree() and f.tool == "use":
				await P._in_click(b.get_global_rect().get_center())
		"place":
			var k := str(go.kind)
			ok(f.tool == "place" and f.place_kind == k, "%s in hand" % k)
			var well: Vector2 = Towns.book(0).at
			for i in 400:
				var q: Vector2 = f.place_spot(k, well + Vector2.from_angle(i * 0.7) * (6.0 + i * 0.25))
				if f.place_service(k, q, false, true) == "":
					await look(q)
					await P._in_click(P._in_at(q))
					break
		"tool":
			pass
		"lane":
			ok(f.tool == "draw", "the road tool in hand")
			if go.get("at") is Vector2:                           # (from the nearest road to that place)
				var from := Vector2.INF
				for pa in f.plots.paths:
					for q in pa.pts:
						if (q as Vector2).distance_to(go.at) < from.distance_to(go.at):
							from = q
				await look(go.at, 60.0)
				await P._in_click(P._in_at(from))
				await P._in_click(P._in_at(from.move_toward(go.at, from.distance_to(go.at) - 5.0)))
				await P._in_key(KEY_ENTER)
	await frames(2)
	await P._in_key(KEY_ESCAPE)
	await P._in_key(KEY_ESCAPE)
	f.close_picker()
	await frames(2)
	f.refresh(false)
	tell("did '%s'" % before)


## Plots that no road reaches: the hammer passes over them, so the box asks for a road, and with the road it comes back to the hammer.
func far_plots() -> void:
	await P._wl_tool("zone")
	for i in 120:
		var c := Vector2(58 + (i % 10) * 8.0, -70 + (i / 10) * 9.0)
		if f.plots.lane_dist(c) < 16.0 or c.distance_to(Towns.book(0).at) < 36.0 or PlotField.height(c.x, c.y) < 1.5:
			continue
		await look(c, 60.0)
		for q in [Vector2(-7, -5), Vector2(7, -5), Vector2(7, 5), Vector2(-7, 5)]:
			await P._in_click(P._in_at(c + q))                      # (the fourth click finishes it)
		ui.update()
		if GoalBox._planned(-1) > 0:
			break
		await P._in_key(KEY_ESCAPE)
	if GoalBox._planned(-1) == 0:
		print("Goal box: no ground for plots away from every road: not looked at")
		return
	ok(rows()[0].id == "off", "plots without a road: %s" % said())
	await snap("no-road")
	for k in 3:
		if rows()[0].id == "off":
			await follow(rows()[0])
			ui.update()
	ok(rows()[0].id == "hammer", "with the road the hammer is next: %s" % said())
	await P._in_key(KEY_ESCAPE)
	await follow(rows()[0])
