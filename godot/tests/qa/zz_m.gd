extends "res://tests/qa/terrace_crops.gd"
func _do_grow() -> void:
	var T := await _make_town()
	await _walls3()
	for age in [1, 12, 13, 20, 34, 48]:
		for w in Terraces.walls:
			w["since"] = Records.today - age
		Terraces.version += 1
		var t0 := Time.get_ticks_usec()
		f.trees.planted()
		var t1 := Time.get_ticks_usec()
		var w: Dictionary = Terraces.walls[1]
		var keys := {}
		f.terrace_view.walls[w.isle].own_vines_grow(w, keys)
		f.terrace_view.walls[w.isle].own_show(keys)
		var t2 := Time.get_ticks_usec()
		PlotField.near_all()
		print("Crops: M age %d: trees %.1f ms, vines %.1f ms (%d groups), near_all %.1f ms, sizes %s" % [age, (t1 - t0) / 1000.0, (t2 - t1) / 1000.0, keys.size(), (Time.get_ticks_usec() - t2) / 1000.0, str(Terraces.walls.map(func(x): return Terraces.growth(x.crop, x.since).size))])
