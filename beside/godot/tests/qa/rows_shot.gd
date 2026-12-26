extends "res://tests/qa/stories.gd"
## Part B: the named layouts of rows.gd in the game itself: a picture of the plan from above, and one of the houses once they stand, with the
## old rows and with the tidier ones, from the same places.
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot --rendering-method forward_plus --rendering-driver vulkan \
##     --resolution 1600x900 -- --play --plotdraw --askplots --nostages --qa=res://tests/qa/rows_shot.gd --rowshots=/tmp/shots --only=sharp,rowend
## Flags: --only=names  --numbers=2,14 (made-up layouts of layouts.gd instead)  --ways=old,new  --days=N (days until the picture of the built houses; 0 = the plan only)  --noplan (only the houses)
##   --steps=ends,corners (which steps of Part B are on; without it, those the data has on)

const ROWS := preload("res://tests/qa/rows.gd")


func run(main) -> void:
	m = main
	f = m.field
	shots = QA.arg("rowshots", "user://shots")
	DirAccess.make_dir_recursive_absolute(shots)
	var only := QA.arg("only")
	var ways := QA.arg("ways", "old,new").split(",")
	QA.row_steps(f.plots)
	shot_days = int(QA.arg("days", "6"))
	Growth.speed = "slow"
	Play.ready()
	Play.cfg.arrivals.first_families = 400
	m.get_viewport().disable_3d = true
	var n := 0
	var none := 0
	var rows := ROWS.new()
	var list: Array = rows._list(0, [], null).filter(func(p): return QA.arg("numbers") == "" and (only == "" or str(p.name) in only.split(",")))
	for k in QA.arg("numbers").split(",", false):               # the made-up layouts of layouts.gd, by number
		var kind: String = rows.KINDS[int(k) % rows.KINDS.size()]
		list.append(rows._layout(kind, RandomNumberGenerator.new(), int(k)).merged({"name": "%s-%s" % [k, kind]}))
	for p in list:
		var lo: Vector2 = p.shape[0]
		var hi: Vector2 = p.shape[0]
		for q in p.shape:
			lo = lo.min(q)
			hi = hi.max(q)
		place = p.get("look", (lo + hi) * 0.5)
		place_dist = float(p.get("dist", (hi - lo).length() * 1.15 + 8.0))
		place_yaw = float(p.get("yaw", 60.0))
		for way in ways:
			PlotRows.off = way == "old"
			await _town([], false)
			f.place_service("fountain", p.get("well", Vector2(lo.x - 8.0, (lo.y + hi.y) * 0.5)))   # (a well at the side: no house is too far from water)
			for k in (p.lanes as Array).size():
				f.plots.add_path(p.lanes[k], k in p.get("closed", []))
			f.refresh()
			f.finish_steps()
			await _frames(2)
			var ids := await _draw_quick(p.shape)
			var planned := _planned().size()
			var tag := "%s-%s" % [p.name, way]
			PlotDraw.picked = -1
			f.set_tool("select")
			if not QA.has("noplan"):
				await _plan_shot(tag + "-plan")
			if shot_days > 0:
				f.zd_approve_all()
				f.finish_steps()
				await _until_homes(planned)
				await _shot(tag + "-built")
			var low := INF
			var high := -INF
			for h in _planned():
				low = minf(low, f.height(h.m.x, h.m.y))
				high = maxf(high, f.height(h.m.x, h.m.y))
			if shot_days > 0:
				for pid in Play.fixed:
					low = minf(low, f.height(Play.fixed[pid].m.x, Play.fixed[pid].m.y))
					high = maxf(high, f.height(Play.fixed[pid].m.x, Play.fixed[pid].m.y))
			n += 1
			none += int(planned == 0)
			print("Rows, %s, %s rows: %d houses planned, %d stand; doors from %.1f to %.1f m over the sea" % [p.name, way, planned, Play.fixed.size(), low, high])
	print("Rows: %d layouts drawn, %d with no house" % [n, none])
	m.get_tree().quit(int(none > 0))
