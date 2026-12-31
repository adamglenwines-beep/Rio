extends RefCounted
## v1.603: a new game as Adam met it on 31 Dec 2026: the first piazza, then at once Plots, or Roads and a first road and then Plots. Many times over; before the mend the game closed within the first tries.
##   godot --headless --path godot -- --play --plotdraw --askplots --qa=res://tests/qa/first_plots.gd [--times=20] [--only=plots|roads]
func run(m) -> void:
	var times := 20
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--times="):
			times = int(a.trim_prefix("--times="))
		elif a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	for i in 10:
		await m.get_tree().process_frame
	var bad := 0
	for k in times:
		var f: PlotField = m.field
		f.new_game()
		for i in 20:
			await m.get_tree().process_frame
		f = m.field
		Households._graphs.clear()                                 # (as in a game just opened: no walking map is kept from the round before)
		Households._graph_order.clear()
		Households._asked.clear()
		var home: Array = f.springs().filter(func(q: Vector2) -> bool: return Island.which_at(q) == 0)
		var at: Vector2 = home[k % home.size()]
		var why: String = f.place_service("fountain", at)
		var roads := only == "roads" or (only == "" and k % 2 == 1)
		if roads:
			f.cart_mode = k % 4 == 3
			f.set_tool("draw")
			for i in 60:
				await m.get_tree().process_frame
			f.plots.add_path([at + Vector2(8, 0), at + Vector2(22, 4), at + Vector2(36, 2)], false, false)
			f.refresh_soon(true)
			for i in 60:
				await m.get_tree().process_frame
		var squares := 0
		if only != "roads":
			f.cart_mode = false
			f.set_tool("zone")
			for i in 900:
				await m.get_tree().process_frame
				if f.well_view != null and f.well_view.ground.version > 0:
					break
			squares = f.well_view.ground._cells.size()
			bad += int(squares == 0 or f.well_view.ground.version == 0)
		bad += int(why != "")
		print("First plots: round %d, %s: '%s', %d squares of ground, %d points of lanes" % [k + 1, "roads" if roads else "plots", why, squares, f.households._p.size()])
	print("First plots: %s, %d rounds" % ["PASS" if bad == 0 else "FAIL", times])
	m.get_tree().quit(bad)
