extends "res://tests/qa/why_town.gd"
## GOAL1 (30 Dec 2026): the food number at the top in a town's first days, hour by hour: what the game's rules count, and what is shown. The number shown
## is never less than the families that have eaten or have fish at home, and no note says that food fell.
##   godot --headless --path godot -- --play --qa=res://tests/qa/first_food.gd [--days=2]
const QA := preload("res://tests/qa/qa.gd")

func run(m) -> void:
	f = m.field
	for i in 6:
		await m.get_tree().process_frame
	fs = start(m)
	for s in STEPS:
		await fs._do(s)
	var i := 0
	var bad := 0
	while Records.today < int(QA.arg("days", "2")):
		hours(0.5)
		i += 1
		if i == 5:
			print("First food: a fishing house: '%s'" % await fs._do({"do": "function", "trade": "fishing", "near": [88, -64], "keep_plain": 0}))
		if i == 14:
			print("First food: a stall: '%s'" % await fs._do({"do": "place", "kind": "fish_stall", "at": [60.5, -68.5]}))
		if i == int(QA.arg("hamlet", "18")):                       # (it grew at such a moment in three of the four first-time games: nobody buys at the door any more)
			Towns.book(0).level = 2
		f.refresh(false)
		f.game_ui.update()
		var T: Dictionary = LiveFish.towns.get(0, {})
		var n: Array = f.game_ui._need_count("food")
		var C := WhyFacts.of(f, 0)
		var why := {}
		for fam in C.fams:
			var A := WhyGo.cause(C, fam, "food")
			if not A.is_empty():
				why[A.cause] = int(why.get(A.cause, 0)) + 1
		print("First food: day %d %05.2f level %d: %d families; the rules say %s; shown '%s' (%s); ate at sunrise %d; larders with something %d; at makers' doors %d; without: %s" % [Records.today, f.day_hour(), int(Towns.book(0).level), Play.families(0), str(n), f.game_ui.bar_parts.food.a.text, " | ".join(PackedStringArray(f.food_panel_lines(0).map(func(l): return str(l.text)))),
			(T.get("fed", {}) as Dictionary).size(), (T.get("larder", {}) as Dictionary).keys().filter(func(k): return not (T.larder[k] as Array).is_empty()).size(), (f.trade_by.get(0, {}).get("door_had", {}).get("fish", {}) as Dictionary).size(), str(why)])
		var fed := {}
		for d in [T.get("fed", {}), T.get("larder", {})]:
			for k in d:
				if not (d[k] is Array and (d[k] as Array).is_empty()):
					fed[k] = true
		var shown := str(f.game_ui.bar_parts.food.a.text).replace("~", "").to_int()
		if int(n[1]) > 0 and shown < int(floor(100.0 * mini(fed.size(), int(n[1])) / int(n[1]))):
			bad += 1
			print("First food: WRONG: %d%% is shown and %d of %d have food" % [shown, fed.size(), int(n[1])])
		if str(f.game_ui.toast_label.text).begins_with("Food ") and Records.today == 0:
			bad += 1
			print("First food: WRONG: a note says '%s'" % f.game_ui.toast_label.text)
	print("First food: done, %d wrong" % bad)
	m.get_tree().quit(1 if bad > 0 else 0)
