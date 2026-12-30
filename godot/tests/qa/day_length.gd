extends RefCounted
## WINTER1: dark earlier in winter and later in summer, in a real town and a real window, with real clicks.
##   godot --path godot --resolution 1600x900 -- --play --plotdraw --askplots --qasave=<slot> --qa=res://tests/qa/day_length.gd [--out=<dir>] [--part=button|dusk|pics|feast|boats]
##   button   the button in Test tools, Look, clicked through its four states at half past five in the afternoon, the game paused: words, light, lamps; and nothing of the town has changed
##   dusk     a winter's and a summer's evening go by in real frames: when do the lamps and the windows come on, does the light ever jump, do people work as long as ever
##   pics     the same view at the same hours, winter beside summer (--hours=, --dist=)
##   feast    the evening of lights on the water, in the summer's third week
##   boats    boats that would be home at twelve minutes past five: who waits for daylight, in winter and in summer
## Nothing is saved.
const QA := preload("res://tests/qa/qa.gd")
var m
var f
var fails := 0


func ok(yes: bool, what: String) -> void:
	print("Day length: %s %s" % ["ok:  " if yes else "WRONG:", what])
	fails += 0 if yes else 1


func frames(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


func run(main) -> void:
	m = main
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	await frames(20)
	match QA.arg("part", "button"):
		"button":
			await _button()
		"dusk":
			await _dusk()
		"pics":
			await _pics()
		"feast":
			await _feast()
		"boats":
			await _boats()
	print("Day length: %d WRONG" % fails)
	m.get_tree().quit(1 if fails else 0)


## The game's clock put at this hour of today (the rules do not play what lies between).
func clock(hour: float) -> void:
	Coin.clock = NewTime.real_at(hour)
	await frames(4)


func click(c: Control) -> void:
	var at: Vector2 = m.get_viewport().get_screen_transform() * c.get_global_rect().get_center()
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		Input.parse_input_event(e)
		await frames(2)


func _button() -> void:
	m.get_viewport().disable_3d = true
	var s: LightSliders = m.get_node("LightSliders")
	var u: GameUI = f.game_ui
	print("Day length: %s, sunset %s" % [RealCarry.season_words(Records.today), DayLength.sunset_words()])
	await clock(17.5)
	ok(m.sun_follows and absf(m.time_h - 17.5) < 0.03, "the clock says 17:30 (%.2f), and the sun goes by it" % m.time_h)
	u.set_test(true)
	u.test_tabs.current_tab = u.test_tabs.get_node("Look").get_index()
	await frames(6)
	var was := [Coin.purse, Play.homes.size(), Records.today, Coin.clock]
	var seen := {}
	for i in 4:
		seen[DayLength.mode] = [m.light_h, DoorLamps.lit, m.sun.light_energy if m.sun.visible else 0.0, s.dusk_btn.text]
		print("  %s" % str([DayLength.mode, seen[DayLength.mode]]))
		if QA.arg("out") != "" and i == 0:
			m.get_viewport().disable_3d = false
			await QA.snap(m, QA.arg("out") + "/button.png", 8)
			m.get_viewport().disable_3d = true
		await click(s.dusk_btn)
		await frames(4)
	ok(seen.size() == 4 and DayLength.mode == "seasons", "four clicks: all four, and back where it began")
	ok(s.dusk_btn.text == seen.seasons[3], "its words come back too")
	ok(seen.winter[1] > 0.99 and seen.winter[2] == 0.0, "as in winter: at half past five it is dark, the lamps are lit")
	ok(seen.summer[1] < 0.01 and seen.summer[2] > 0.5, "as in summer: the sun shines, no lamp")
	ok(is_equal_approx(seen.same[0], m.time_h), "always the same: the light of 17:30, as before")
	ok(was == [Coin.purse, Play.homes.size(), Records.today, Coin.clock], "nothing of the town has changed")
	ok(u.test_tabs.get_global_rect().encloses(s.dusk_btn.get_global_rect()), "the button lies inside its window")
	u.set_test(false)


func _dusk() -> void:
	m.get_viewport().disable_3d = true
	for how in [QA.arg("how", "winter")]:                     # (one a run: the clock put back would leave the town's day where it was)
		DayLength.mode = how
		LieOff.again()
		var off := DayLength.evening()
		Growth.speed = "paused"
		await clock(16.0 + minf(off, 0.0) - 0.1)
		Growth.speed = "fastest"
		print("Day length: %s: begins at %.2f" % [how, m.time_h])
		var most := 0.0
		var was: float = m.light_h
		var lamp := -1.0
		var glows := {}
		var walk := 0
		var t0 := Time.get_ticks_msec()
		while m.time_h < minf(19.6 + off * 0.6, 20.4) and m.time_h > 12.0 and Time.get_ticks_msec() - t0 < 70000:
			await frames(1)
			most = maxf(most, absf(m.light_h - was))
			was = m.light_h
			if lamp < 0.0 and DoorLamps.lit > 0.5:
				lamp = m.time_h
			for g in m.get_tree().get_nodes_in_group(WindowRooms.GLOW):
				if g.visible and not glows.has(g):
					glows[g] = m.time_h
			if m.time_h > 17.0 and m.time_h < 17.9:
				for T in LiveFish.towns.values():
					walk = maxi(walk, (T.get("loads", []) as Array).size())
		var at: Array = glows.values()
		at.sort()
		print("Day length: %s: lamps %.2f, %d windows from %.2f to %.2f (half of them by %.2f), the light's largest step %.3f h, people under way after five: %d" % [how, lamp, at.size(), at[0] if at else 0.0, at[-1] if at else 0.0, at[at.size() / 2] if at else 0.0, most, walk])
		ok(absf(lamp - DayLength.clock(17.73)) < 0.1, "%s: the lamps come on with the dark (%.2f)" % [how, lamp])
		ok(at.size() > 0 and absf(at[at.size() / 2] - 18.4 - off) < 0.7, "%s: and the windows" % how)
		ok(most < 0.2, "%s: the light never jumps" % how)
		ok(walk > 0, "%s: people still carry after five o'clock" % how)
	Growth.speed = "paused"
	DayLength.mode = "seasons"


func _middle() -> Vector2:
	return Towns.book(int(QA.arg("town", "0"))).at


func _pics() -> void:
	QA.prep(m, 12.0)
	var at := _middle()
	var h := PlotField.height(at.x, at.y)
	QA.look(m, Vector3(at.x, h + 2.0, at.y), float(QA.arg("yaw", "35")), -float(QA.arg("pitch", "16")), float(QA.arg("dist", "75")))
	for hour in QA.arg("hours", "16.5,17.5,18.5,19.5").split(","):
		for how in QA.arg("modes", "winter,same,summer").split(","):
			DayLength.mode = how
			m._set_time(float(hour))
			await QA.snap(m, "%s/%s-%s.png" % [QA.arg("out"), hour, how], 12)
			print("shot ", hour, " ", how, " light ", m.light_h)


func _feast() -> void:
	Records.today = 7
	ok(Feast.is_day(7) and DayLength.evening() == 1.5, "it is the evening, and the sun sets at %s" % DayLength.sunset_words())
	await clock(17.6)
	var why: String = Feast.why_not(f, 0)
	ok(why == "", "there is something to see (%s)" % why)
	Growth.speed = "fast"
	var at := Vector2.INF
	for hour in [18.6, 19.4, 20.4, 21.4]:
		var t0 := Time.get_ticks_msec()
		while m.time_h < hour and m.time_h > 12.0 and Time.get_ticks_msec() - t0 < 60000:
			await frames(1)
		Growth.speed = "paused"
		await frames(3)
		if at == Vector2.INF:
			at = Feast.middle(f, 0)
			if at == Vector2.INF:
				return
			m.get_node("UI").visible = false
			f.game_ui.visible = false
			f.get_node("PlotUI").visible = false
			if m.sea_map:
				m.sea_map.visible = false
		var P: Dictionary = Feast.plans.get(0, {})
		if P.has("front"):
			var o: Vector2 = P.front.out if P.front.out is Vector2 else Vector2(0, 1)
			QA.look(m, Vector3(at.x, 1.5, at.y), rad_to_deg(atan2(o.x, o.y)) + 25.0, -14.0, 34.0)
		await QA.snap(m, "%s/feast-%.1f.png" % [QA.arg("out"), hour], 8)
		print("shot feast %.1f light %.2f lamps %.2f people %d" % [m.time_h, m.light_h, DoorLamps.lit, f.feast._folk.size()])
		Growth.speed = "fast"


## Boats made to be home at 17:12 (--home=0.7 of the day): in winter that is after dark and they wait until morning, else they come straight in. The button in the middle of the day counts for that same evening.
func _boats() -> void:
	m.get_viewport().disable_3d = true
	SeaSpeed.ready()
	SeaSpeed.cfg.route.home = float(QA.arg("home", "0.7"))
	var L = load("res://tests/qa/light_house.gd").new()
	L.m = m
	L.f = f
	DayLength.mode = "same"
	await clock(NewTime.hour_at(0.3 * float(Coin.cfg.rent.every_seconds)))
	L._routes()
	var lies := func() -> int: return Routes.list.filter(func(r): return r.has("go") and r.go.has("lies")).size()
	var count := {}
	for how in ["same", "winter", "summer", "winter"]:
		DayLength.mode = how
		LieOff.again()
		LieOff.look(f, Coin.clock)
		var n: int = lies.call()
		print("Day length: %s: dark from %.3f of the day, %d of %d boats will wait" % [how, DayLength.dark_from(), n, Routes.list.size()])
		count[how] = n
		var wrong := Routes.list.filter(func(r): return bool(r.get("sails", true)) and r.has("go") and r.go.has("lies") != (float(r.go.get("usual", r.go.back_to)) + float(r.go.get("late", 0.0)) > DayLength.dark_from()))
		ok(wrong.is_empty(), "%s: exactly those wait that would be home after dark" % how)
	ok(count.summer < count.same and count.same < count.winter, "fewer in summer, more in winter (%d, %d, %d)" % [count.summer, count.same, count.winter])
	await L._to(0.73)
	ok(not L._where().is_empty(), "winter, %.2f o'clock: %d lie off the harbour, their lamp %s" % [m.time_h, L._where().size(), "lit" if DoorLamps.lit > 0.9 else "dark"])
	ok(DoorLamps.lit > 0.9, "and it is dark")
	await frames(40)
	var lamps := 0
	for k in f._route_boats:
		lamps += 1 if is_instance_valid(f._route_boats[k]) and f._route_boats[k].has_node("OffLamp") else 0
	ok(lamps >= L._where().size(), "%d of them have their lamp up" % lamps)
	await L._to(0.12)
	ok(L._where().is_empty(), "in the morning all are in")
