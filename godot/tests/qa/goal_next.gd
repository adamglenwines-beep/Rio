extends RefCounted
## GOAL2: after the last goal the goal box shows the town's next level. In a real town and a real window: does it want what the town's own panel wants, does a real click open that panel, does it all fit in the box; and is the
## highest level said on one day only, also after saving and loading.
##   godot --path godot --resolution 1600x900 -- --play --plotdraw --askplots --qasave=<slot> --qa=res://tests/qa/goal_next.gd [--out=<dir>]
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=goal2_check --qa=res://tests/qa/goal_next.gd --step=load        (after it: the town it saved at the highest level, loaded again)
## It counts every goal of the town as reached. It saves only to the slot "goal2_check".
const QA := preload("res://tests/qa/qa.gd")
var m
var f
var ui: GameUI
var fails := 0


func ok(yes: bool, what: String) -> void:
	print("Goal next: %s %s" % ["ok:  " if yes else "WRONG:", what])
	fails += 0 if yes else 1


func frames(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


func snap(name: String) -> void:
	if QA.arg("out") == "":
		return
	await QA.snap(m, "%s/%s.png" % [QA.arg("out"), name], 6)


func click(at: Vector2) -> void:
	at = m.get_viewport().get_final_transform() * at
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		Input.parse_input_event(e)
		await frames(2)


func again() -> void:
	ui.update()
	await frames(4)


func said() -> String:
	return "%s | %s | %s" % [ui.goal_head.text, str((ui.goal_rows.level.get("items", []) as Array).map(func(i): return "%s %d/%d" % [i.id, i.have, i.want])), str(ui.goal_rows.rows.map(func(r): return r.words))]


func box() -> Control:
	return ui.goal_rows.find_child("NextLevel", true, false)


## Everything in the box lies inside it, and no two of its wants over each other.
func fits(what: String) -> void:
	var card: Rect2 = ui.goal_card.get_global_rect()
	var bad := []
	var seen := []
	for r in ui.goal_rows.find_children("W_*", "", true, false):
		var q: Rect2 = r.get_global_rect()
		if not card.encloses(q) or seen.any(func(o): return o.intersects(q)):
			bad.append(r.name)
		seen.append(q)
	ok(bad.is_empty() and m.get_viewport().get_visible_rect().encloses(card), "%s: all of it fits (%s) %s" % [what, card, bad])


func panel_opens(what: String) -> void:
	await click(box().get_global_rect().get_center())
	await frames(6)
	var card = f.picker_box.find_child("WellCard", true, false)
	ok(f.picker.visible and card != null, "%s: a click opens the town's own panel" % what)
	if card == null:
		return
	var lines := []
	for l in card.find_children("*", "Label", true, false):
		if str(l.text).begins_with("•  "):
			lines.append(str(l.text).trim_prefix("•  "))
	var mine := Array(str(ui.goal_rows.level.tip).split("\n", false))
	ok(lines == mine, "%s: it wants the same as the box: %s" % [what, str(lines)])
	await snap(what + "-panel")
	f.close_picker()
	await frames(3)


func run(main) -> void:
	m = main
	f = m.field
	ui = f.game_ui
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	await frames(6)
	f.finish_steps()
	await frames(20)
	var tid := Towns.active
	var b := Towns.book(tid)
	if QA.arg("step") == "load":
		await _loaded(b)
		return
	var top := (Towns.cfg.town_levels.levels as Array).size()
	print("Goal next: %s, level %d, %d families, goal %d of %d" % [b.name, int(b.level), Play.families(tid), int(b.goal), Coin.goals_of().size()])
	b.goal = 0
	await again()
	ok(box() == null and ui.goal_body.visible, "a goal is open: the box as before: %s" % said())
	b.goal = Coin.goals_of().size()
	await again()
	print("Goal next: as it is: " + said())
	ok(box() != null and not ui.goal_body.visible and ui.goal_head.text.contains(Towns.level_name(int(b.level) + 1)), "every goal reached: the next level is named")
	fits("now")
	await snap("now")
	await panel_opens("now")
	var was := int(b.level)
	for lv in [1, 4, 5]:                                        # (each has other things to ask for; the fifth level the most)
		b.level = lv
		b["stock"]["stone"] = int(b.stock.get("stone", 0))
		await again()
		print("Goal next: at level %d: %s" % [lv, said()])
		fits("level-%d" % lv)
		await snap("level-%d" % lv)
		if lv != 1:
			await panel_opens("level-%d" % lv)
	b.level = top
	f._households_turn()                                       # (the game itself counts the families, and writes the day down)
	ok(int(b.get("top_day", -1)) == Records.today and int(b.level) == top, "the game writes down the day it came to the highest level")
	await again()
	print("Goal next: the highest: " + said())
	ok(box() != null and (ui.goal_rows.level.items as Array).is_empty(), "the highest level is said on that day")
	await snap("top")
	SaveGame.save(f, "goal2_check")
	Records.today += 1
	await again()
	print("Goal next: the day after: " + said())
	ok(box() == null, "the day after it is not said again")
	ok(ui.goal_card.visible == not ui.goal_rows.rows.is_empty(), "then only what holds the families up (%d lines), and no empty box" % ui.goal_rows.rows.size())
	await snap("top-day-after")
	ui.goal_rows.rows = []
	ui.goal_rows._fill()
	await frames(2)
	ok(not ui.goal_card.visible, "nobody goes without: no box at all")
	b.level = was
	b.erase("top_day")
	await again()
	Towns.books[99] = b.duplicate(true)                        # (a second town: whose level it is, is said)
	ui._fill_goal()
	ok(ui.goal_head.text == "%s, next: %s" % [b.name, Towns.level_name(int(b.level) + 1)], "with two towns: '%s'" % ui.goal_head.text)
	Towns.books.erase(99)
	var t0 := Time.get_ticks_usec()
	for i in 100:
		ui.goal_rows.tell()
	var t1 := Time.get_ticks_usec()
	for i in 100:
		GoalBox.level(ui.bar_facts.level)
	print("Goal next: a look with nothing new %.3f ms, the next level alone %.3f ms" % [(t1 - t0) / 100000.0, (Time.get_ticks_usec() - t1) / 100000.0])
	print("Goal next: %d wrong" % fails)
	m.get_tree().quit(1 if fails > 0 else 0)


func _loaded(b: Dictionary) -> void:
	await again()
	ok(int(b.get("top_day", -1)) == Records.today and box() != null, "saved and loaded on that day: it still stands there: %s" % said())
	Records.today += 1
	await again()
	ok(box() == null, "loaded a day later: it is not said again: %s" % said())
	print("Goal next: %d wrong" % fails)
	m.get_tree().quit(1 if fails > 0 else 0)
