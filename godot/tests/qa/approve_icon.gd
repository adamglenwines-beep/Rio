extends RefCounted
## The icon "Approve plots" is in the tool bar only with Draw plots off; its key O takes the brush in hand either way, and approves and takes back; an old plot without a drawn shape is named with the key O.
##   godot --headless --path godot -- --play --qa=res://tests/qa/approve_icon.gd

var bad := 0
var n := 0


func check(yes: bool, what: String) -> void:
	print("%s %s" % ["ok:   " if yes else "WRONG:", what])
	n += 1
	bad += 0 if yes else 1


func run(m) -> void:
	var f = m.field
	var ui: GameUI = f.game_ui
	var P = m.play("play_test")
	var icon := ui.tool_buttons["approve"] as Control
	var row := icon.get_parent()
	var wide := {}
	for on: bool in [false, true, false]:
		f.zd_switch(on)
		f.set_tool("select")
		ui.update()
		for i in 6:
			await m.get_tree().process_frame
		check(icon.is_visible_in_tree() == not on, "Draw plots %s: the icon is %s" % ["on" if on else "off", "there" if icon.is_visible_in_tree() else "gone"])
		var seen: Array = row.get_children().filter(func(b): return b.visible)
		wide[on] = seen.map(func(b): return str(b.name))
		var gaps := {}
		for i in range(1, seen.size()):
			gaps[roundi(seen[i].position.x - seen[i - 1].position.x - seen[i - 1].size.x)] = true
		check(gaps.size() == 1, "no empty place between the icons: %s" % str(gaps.keys()))
		await P._in_key(KEY_O)
		check(f.tool == "approve", "the key O takes the brush in hand (%s)" % f.tool)
		await P._in_key(KEY_O)
		check(f.tool == "select", "O again puts it away (%s)" % f.tool)
	var rest := func(a: Array) -> Array: return a.filter(func(b): return b not in ["Tool_approve", "Tool_zone"])
	check(rest.call(wide[true]) == rest.call(wide[false]), "every other icon as before: %s" % str(rest.call(wide[true])))
	# an old plot that no drawn shape holds
	if not f._usable.any(func(h): return f.edit_can_pick(h)):
		var ln: Array = Play.cfg.test_island.lane
		f.plots.add_path(ln.map(func(q): return Vector2(q[0], q[1])), false)
		f.refresh()
	print("planned plots with the switch off: %d" % f._usable.filter(func(h): return f.edit_can_pick(h)).size())
	for h in f._usable:
		if f.edit_can_pick(h) and not h.has("cottage"):
			PlotEdit.keep_shape(h, h.poly)                    # changed by hand and not approved: it is in the save
			break
	f.zd_switch(true)
	var old = null
	for h in f._usable:
		if old == null and f.edit_can_pick(h) and not h.has("cottage"):
			old = h
	check(old != null and GoalBox.old_plots(f), "with Draw plots on an old planned plot still stands")
	if old != null:
		var keep := [Play.homes, Play.waiting_by, Play.room_by]
		Play.homes = {}
		Play.waiting_by = {}
		Play.room_by = {}
		var towns := Towns.on
		Towns.on = false                                         # (no well is placed here: the box would ask for that first)
		var ids: Array = GoalBox.steps(f).map(func(r): return str(r.id))
		Towns.on = towns
		check("old" in ids, "the goal box names the key O for it: %s" % str(ids))
		Play.homes = keep[0]
		Play.waiting_by = keep[1]
		Play.room_by = keep[2]
		await P._in_key(KEY_O)
		f._hover = old.c
		f._hover_ok = true
		var was := Play.waiting
		f._paint(false)
		check(Play.is_approved(old), "the brush approves it (%d waited)" % was)
		if int(Play.homes.get(Play.plot_id(old), 0)) == 0:
			f._hover = old.c
			f._hover_ok = true
			f._paint(true)
			check(not Play.is_approved(old), "with Shift it takes the approval back")
	print("Approve icon: %d checks, %d failed" % [n, bad])
	m.get_tree().quit(1 if bad > 0 else 0)
