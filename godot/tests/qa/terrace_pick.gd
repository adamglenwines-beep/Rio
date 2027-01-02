extends RefCounted
## DEMO-TERRPICK (3 Jan 2027): in the game itself, with a saved town: somebody who picks at a terrace or field is seen reaching out there (scripts/picker_view.gd), near the
## camera. The clock is set to the middle of a picker's picking and the camera goes there. Prints "Terrace pick: PASS" or a FAIL line.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=<slot> --qa=res://tests/qa/terrace_pick.gd
const QA := preload("res://tests/qa/qa.gd")


func _frames(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame


func _end(yes: bool, words: String) -> void:
	print("Terrace pick: %s" % ("PASS: " + words if yes else "FAIL: " + words))
	(Engine.get_main_loop() as SceneTree).quit(0 if yes else 1)


func run(m) -> void:
	var f = m.field
	Play.cfg["autosave"] = false
	MoversView.on = true
	f.set_speed("paused")
	var t := -1
	for i in 600:                                              # until who walks where today is known
		await _frames(1)
		if f.movers != null and not f.movers.trips.is_empty():
			break
	var mv: MoversView = f.movers
	var pick := {}
	var goods := {}
	for tr in mv.trips if mv != null else []:
		if str(tr.get("why", "")) == "gather":
			goods[str(tr.good)] = int(goods.get(str(tr.good), 0)) + 1
			if pick.is_empty() and PickerView.move_of(str(tr.good)) != "":
				pick = tr
	print("Terrace pick: pickers today: %s" % str(goods))
	if pick.is_empty():                                        # none in this town: a flat field of lemons, grown, and a house beside it made a lemon grower family
		var made := _grower(f)
		print("Terrace pick: made one: %s" % made)
		for i in 900:
			await _frames(1)
			for tr in mv.trips:
				if str(tr.get("why", "")) == "gather" and PickerView.move_of(str(tr.good)) != "":
					pick = tr
			if not pick.is_empty():
				break
	if pick.is_empty():
		_end(false, "nobody picks at a terrace in this town today")
		return
	var go := float(pick.len) / maxf(0.1, float(pick.speed))
	Coin.clock = float(pick.start) + go + float(pick.stay) * 0.5
	var w := Movers.where(pick, Coin.clock)
	var at := Vector3((w.at as Vector2).x, PlotField.height((w.at as Vector2).x, (w.at as Vector2).y), (w.at as Vector2).y)
	QA.look(m, at, 30.0, -35.0, 12.0)
	await _frames(30)
	var pv: PickerView = mv.pickers
	var near_one := false
	var clip := ""
	for c in pv.get_children():
		if (c as Node3D).visible and (c as Node3D).global_position.distance_to(at) < 2.0:
			near_one = true
			var ap: AnimationPlayer = c.find_children("*", "AnimationPlayer", true, false)[0]
			clip = ap.current_animation if ap.is_playing() else ""
	print("Terrace pick: %s picker at %s, %d reaching in this picture, the one there plays '%s'; %d in hand" % [str(pick.good), str(w.at), pv.shown, clip, Gather.count(pick, Coin.clock, int(pick.n), float(pick.get("beat", 0.0)))])
	if QA.arg("shot") != "":                                   # (--shot=<file.png>: a picture of it, with a window)
		QA.look(m, at + Vector3(0, 0.9, 0), float(QA.arg("yaw", "90")), -8.0, 6.0)
		await QA.snap(m, QA.arg("shot"), 3)
		QA.look(m, at + Vector3(0, 0.9, 0), float(QA.arg("yaw", "90")) + 180.0, -8.0, 6.0)
		await QA.snap(m, QA.arg("shot").replace(".png", "_far.png"), 3)
	_end(near_one and clip != "", "%s picked at the terrace with %s" % [str(pick.good), clip] if near_one else "no picker moves where the %s are picked" % str(pick.good))


func _grower(f) -> String:
	var t: TerraceTool = f.terraces()
	for h in f.plots.houses:
		if h.kind == "annex" or str(h.get("use", "home")) != "home" or Uses.can(h, "lemon_grower") != "":
			continue
		for r in range(6, 40, 3):
			for k in 16:
				var p: Vector2 = (h.m as Vector2) + Vector2(r, 0).rotated(TAU * k / 16.0)
				if Island.which(p.x, p.y) < 0 or not FlatFields.plan(p, "lemons", t._stands(p)).ok:
					continue
				t.crop = "lemons"
				if t.sow(p) != "":
					continue
				FlatFields.list[-1]["since"] = Terraces.GROWN
				FlatFields.version += 1
				var why := Uses.choose(f.plots.houses, h, "lemon_grower")
				f.refresh(f.plan_stale())
				return "field at %s, house at %s: %s" % [str(p), str(h.m), why if why != "" else "lemon grower"]
	return "no house with flat ground for lemons near it"
