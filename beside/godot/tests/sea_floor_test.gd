extends SceneTree
## Ocean run W1: the islands' sea floor (tools/island/sea_floor.py) and their depth files.
##   godot --headless --path godot --script res://tests/sea_floor_test.gd

var checks := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAILED: ", what)


func _initialize() -> void:
	Island.ready()
	var mg := float(Island.sea.get("shore_margin", 32.0))
	for isl in Island.isles:
		var nm := str(isl.name)
		if bool(isl.get("stand_in", false)):
			continue
		var side := int(round(2.0 * (float(isl.half) + mg)))
		var path := "res://data/islands/%s_floor.bin" % nm
		ok(FileAccess.file_exists(path) and FileAccess.get_file_as_bytes(path).size() == side * side * 2,
			"%s: its depth file covers its square and %d m of sea round it (%d x %d)" % [nm, int(mg), side, side])
		var h: PackedFloat32Array = isl.h
		var sd: PackedFloat32Array = isl.sd
		var near := [0.0, 0]
		var out20 := [0.0, 0]
		var deepest := 0.0
		var risen := 0
		var low_land := 0
		for k in h.size():
			if sd[k] > 0.0:
				if h[k] < 0.0:
					low_land += 1
				continue
			if h[k] >= 0.0:
				risen += 1
			deepest = maxf(deepest, -h[k])
			if sd[k] > -2.5 and sd[k] < -1.5:
				near[0] += -h[k]
				near[1] += 1
			if sd[k] > -20.5 and sd[k] < -19.5:
				out20[0] += -h[k]
				out20[1] += 1
		ok(risen == 0, "%s: no sea floor breaks the surface (%d spots do)" % [nm, risen])
		ok(low_land == 0, "%s: no land sank under the sea (%d spots)" % [nm, low_land])
		var m2: float = near[0] / maxi(near[1], 1)
		var m20: float = out20[0] / maxi(out20[1], 1)
		ok(m2 < 3.0, "%s: a shallow shelf at the shore (2 m out: %.1f m deep on average)" % [nm, m2])
		ok(m20 > 12.0, "%s: a steep drop to deep water (20 m out: %.1f m deep on average)" % [nm, m20])
		ok(deepest <= 30.5, "%s: the deepest floor is %.1f m (at most 30)" % [nm, deepest])
		ok(is_equal_approx(float(isl.cfg.sea_depth), 24.0) or float(isl.cfg.sea_depth) > 10.0, "%s: the flat sea bed far out is %.0f m down" % [nm, float(isl.cfg.sea_depth)])
	# X4: the port cove keeps water shallow enough to build out over (at most max_depth)
	WaterBuild.ready()
	var maxd := float(WaterBuild.cfg.max_depth)
	var shallow := 0
	for dz in range(-24, 25, 2):
		for dx in range(-24, 25, 2):
			var p := Vector2(74 + dx, -78 + dz)
			var y := Island.parts(p.x, p.y).x
			if y < -0.3 and y > -maxd:
				shallow += 1
	ok(shallow >= 20, "the port cove has water 0.3 to %.1f m deep to build out over (%d spots of 2 m)" % [maxd, shallow])
	# K2: boats can still get out of the port cove (sailable water near it)
	var deep_near := false
	for r in range(20, 80, 5):
		for a in 16:
			var p := Vector2(74, -78) + Vector2.from_angle(a * TAU / 16.0) * r
			if Island.parts(p.x, p.y).x < -float(SeaLanes.cfg.get("depth", 0.7)) - 3.0:
				deep_near = true
	ok(deep_near, "deep water within 80 m of the port cove")
	print("Sea floor tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
