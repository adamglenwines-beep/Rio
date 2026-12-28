extends "res://tests/qa/stairs_stop.gd"
## N14, N15 with N5c: how long does the picture stand still when a gap is filled, its filling changed, taken away or taken back? Real clicks; lines begin with "Stop" (stairs_stop.gd says what
## the columns are). With --wholeclick the click works everything out at once, as before.
##   godot --headless --path godot --resolution 1600x900 -- --play --plotdraw --askplots --qa=res://tests/qa/gaps_stop.gd --qasave=late [--rounds=3] [--each]
const Gaps := preload("res://tests/qa/gaps.gd")


func drawn() -> int:
	var all := []
	var V = f.gaps().view
	if V._root != null and is_instance_valid(V._root):
		for c in V._root.get_children():
			if not c.is_queued_for_deletion():
				all.append(c.get_instance_id())
	return hash(all)


func pictures_at(q: Vector2) -> void:
	await P._in_look(q, 24.0)
	f.gaps().ground.forget()
	await P._in_click(P._in_at(q))
	await frames(4)


func press(what: String) -> void:
	if not await P._in_press(what):
		print("Stop: WRONG: no button %s (%s)" % [what, f.note])


func run(m_) -> void:
	m = m_
	f = m.field
	P = m.play("play_test")
	await frames(12)
	m.get_viewport().disable_3d = true
	Engine.max_fps = 60
	PlotField.spread = true
	MoversView.on = true
	Play.ready()
	Play.cfg["autosave"] = false
	Growth.speed = "slow"
	f.finish_steps()
	await frames(6)
	for t in Towns.books:
		Towns.book(int(t)).stock["stone"] = 900
		Towns.book(int(t)).purse = 9000
	var G = f.gaps()
	f.set_tool("gaps")
	await frames(3)
	var Q = Gaps.new()
	Q.m = m
	Q.f = f
	Q.P = P
	Q.G = G
	var all: Array = Q.find().filter(func(g): return str(g.why) == "")
	var small := all.filter(func(g): return float(g.area) <= 15.0)
	var large := all.filter(func(g): return float(g.area) > 15.0)
	large.sort_custom(func(a, b): return a.area > b.area)
	FreezeLog.fine_on = true
	m.get_tree().process_frame.connect(tick)
	await watch("nothing", func(): await frames(20))
	for r in int(QA.arg("rounds", "3")):
		for e in [["a small pocket", small, "gear", "pots"], ["a larger gap", large, "court", "vegetables"]]:
			if (e[1] as Array).size() <= r:
				continue
			var q: Vector2 = Q.spot(e[1][r])
			f.set_tool("gaps")
			var n: int = G.Fills.made.size()
			await pictures_at(q)
			await watch("%s filled" % e[0], func(): await press("Fill_" + e[2]))
			if G.Fills.made.size() != n + 1:
				print("Stop: WRONG: nothing built")
				continue
			await pictures_at(q)
			await watch("  another filling, %s" % e[0], func(): await press("Fill_" + e[3]))
			if str(G.Fills.at(q).get("fill", "")) != e[3]:
				print("Stop: WRONG: not changed")
			await watch("  back by Ctrl+Z, %s" % e[0], func(): await P.game.play("drawn_plots")._pd_keyc(KEY_Z, true))
			if str(G.Fills.at(q).get("fill", "")) != e[2]:
				print("Stop: WRONG: not taken back")
			await pictures_at(q)
			await watch("  the bin, %s" % e[0], func(): await press("Bin"))
			await pictures_at(q)
			await press("Fill_" + e[2])
			await frames(60)
			f.set_tool("delete")
			await P._in_move(P._in_at(q))
			await frames(6)
			await watch("  deleted, %s" % e[0], func(): await press_at(P._in_at(q)))
			if G.Fills.made.size() != n:
				print("Stop: WRONG: still there")
	table()
	m.get_tree().quit()
