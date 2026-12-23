extends SceneTree
## D1 (plots, checks and cliffs run), step 1 of 3 of making the cliffs: writes each island's ground as the game sees it, for
## tools/cliffs/make_cliffs.py. Run all three with tools/cliffs/bake.sh. godot --headless --path godot -s res://tools/cliff_ground.gd -- --to=<dir>

func _init() -> void:
	var to := "/tmp/cliffs"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--to="):
			to = a.trim_prefix("--to=")
	DirAccess.make_dir_recursive_absolute(to)
	PlotField.land = "island"
	PlotField.hill = true
	PlotField.keep_heights = false
	Island.reset()
	Island.only_home = false
	Island.ready()
	PlotField.valley_parts(0.0, 0.0)
	for s in Island.isles:
		var n: int = s.n
		var top := PackedFloat32Array()                       # the ground as it is drawn, with its terraces
		top.resize(n * n)
		for k in n * n:
			top[k] = PlotField.terraced(s.h[k], s.tw[k])
		var f := FileAccess.open("%s/%s.ground" % [to, s.name], FileAccess.WRITE)
		for v in [float(n), float(s.half), float(s.cell), (s.at as Vector2).x, (s.at as Vector2).y]:
			f.store_float(v)
		f.store_buffer(top.to_byte_array())
		f.store_buffer((s.tw as PackedFloat32Array).to_byte_array())
		f.store_buffer((s.sd as PackedFloat32Array).to_byte_array())
		f.close()
		print("%s: %d by %d points" % [s.name, n, n])
	quit()
