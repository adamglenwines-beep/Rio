extends RefCounted
## GOAL1: what the goal box says of a grown town, in each of its towns, and how long the looking takes (--qasave=<slot>).
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/goal_time.gd

func run(m) -> void:
	var f: PlotField = m.field
	for i in 20:
		await m.get_tree().process_frame
	f.finish_steps()
	Growth.speed = "paused"
	for t in Towns.ids():
		f.show_town(t)
		f.game_ui.update()
		var homes: Dictionary = f.game_ui.bar_facts.get("homes", {})
		var ms := []
		for k in 6:
			var t0 := Time.get_ticks_usec()
			GoalBox.rows(f, homes)
			ms.append(snappedf((Time.get_ticks_usec() - t0) / 1000.0, 0.01))
		var asked := {}
		var kept := []
		for k in 8:
			var t3 := Time.get_ticks_usec()
			GoalBox.rows(f, homes, asked)
			kept.append(snappedf((Time.get_ticks_usec() - t3) / 1000.0, 0.01))
			OS.delay_msec(500)
		print("Goal time: with what it remembers, one look each half second: %s" % str(kept))
		var each := []
		for need in ["water", "food", "fuel", "faith"]:
			var t1 := Time.get_ticks_usec()
			GoalBox._need(f, t, need)
			each.append("%s %.1f" % [need, (Time.get_ticks_usec() - t1) / 1000.0])
		var t2 := Time.get_ticks_usec()
		for k in 20:
			f.game_ui.goal_rows.tell()
		var tell := (Time.get_ticks_usec() - t2) / 20000.0
		t2 = Time.get_ticks_usec()
		f.game_ui._bar_ask()
		print("Goal time: %s, %d families, goal %d: %s | ms %s; %s; a look with nothing new %.2f; _bar_ask %.1f" % [str(Towns.book(t).name), Play.families(t), int(Towns.book(t).goal), f.how_to_play(), str(ms), str(each), tell, (Time.get_ticks_usec() - t2) / 1000.0])
		print("Goal time:   %s" % str(f.game_ui.goal_rows.rows.map(func(r): return "%s %s %s" % [r.words, r.go, r.need])))
	m.get_tree().quit()
