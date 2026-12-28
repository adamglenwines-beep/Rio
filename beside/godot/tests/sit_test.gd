extends SceneTree
## Tests for models that sit on a slope on their own base (scripts/sit.gd, K5). Run from the repo root:
##   godot --headless --path godot -s tests/sit_test.gd

const S := preload("res://scripts/sit.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/households.json")).services.outpost.sit
	var kit: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/kit_camp.json")).groups.camp.outpost_camp
	var base := -float(kit.size_m.min_y)
	ok(base >= float(cfg.most_drop), "the camp's base (%.1f m) is at least as deep as the most it may stand proud (%.1f m)" % [base, float(cfg.most_drop)])
	ok(absf(float(kit.size_m.w) * 0.5 - float(cfg.half[0])) < 0.2 and absf(float(kit.size_m.d) * 0.5 - float(cfg.half[1])) < 0.2, "the floor's half sizes match the model")
	var flat := func(_x, _z): return 3.0
	var f: Dictionary = S.place(Vector2(10, 10), cfg, flat)
	ok(is_equal_approx(f.y, 3.0) and is_equal_approx(f.yaw, 0.0) and is_zero_approx(f.gap), "flat ground: at ground level, not turned")
	for deg in [5.0, 10.0, 20.0, 35.0]:
		for dirn in [Vector2(1, 0), Vector2(0, -1), Vector2(-0.6, 0.8)]:
			var k := tan(deg_to_rad(deg))
			var slope := func(x, z): return 10.0 - (Vector2(x, z) - Vector2(10, 10)).dot(dirn) * k   # falls towards dirn
			var r: Dictionary = S.place(Vector2(10, 10), cfg, slope)
			var front := Vector2(sin(r.yaw), cos(r.yaw))
			ok(front.dot(dirn) > 0.99, "%d degrees: the front faces downhill" % int(deg))
			ok(float(r.gap) <= float(cfg.most_drop) + 0.001 and float(r.gap) <= base, "%d degrees: the base covers the downhill side (%.2f m shows)" % [int(deg), float(r.gap)])
			var lowest := 1e9
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					var c: Vector2 = Vector2(10, 10) + Vector2(front.y, -front.x) * float(cfg.half[0]) * sx + front * float(cfg.half[1]) * sz
					lowest = minf(lowest, float(slope.call(c.x, c.y)))
			ok(float(r.y) - base <= lowest + 0.001, "%d degrees: no corner of the base hangs in the air" % int(deg))
	# the search for flatter ground near the click
	var bumpy := func(x, z): return 20.0 - 0.9 * absf(x - 18.0)   # a ridge with a level line along x = 18
	var steep_here: Dictionary = S.place(Vector2(10, 10), cfg, bumpy)
	var moved: Vector2 = S.best(Vector2(10, 10), cfg, bumpy, func(_p): return true)
	ok(moved.distance_to(Vector2(10, 10)) <= float(cfg.search) + 0.001, "the search stays within %d m of the click" % int(cfg.search))
	ok(float(S.place(moved, cfg, bumpy).drop) < float(steep_here.drop) - 1.0, "it finds ground that falls less (%.1f m instead of %.1f m)" % [float(S.place(moved, cfg, bumpy).drop), float(steep_here.drop)])
	ok(S.best(Vector2(10, 10), cfg, flat, func(_p): return true) == Vector2(10, 10), "on flat ground it stays where it was clicked")
	ok(S.best(Vector2(10, 10), cfg, bumpy, func(_p): return false) == Vector2(10, 10), "and where no other spot is allowed")
	# stall legs on sloping paving
	var LG: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/households.json")).services.stall_legs
	var tilt := func(x, z): return 5.0 + 0.12 * x - 0.05 * z
	var lg: Dictionary = S.legs(Vector2(0, 0), LG.feet, tilt)
	var worst := 0.0
	var touching := 0
	for i2 in (LG.feet as Array).size():
		var g := float(lg.gaps[i2])
		ok(is_equal_approx(float(lg.y) - g, float(tilt.call(float(LG.feet[i2][0]), float(LG.feet[i2][1])))), "leg %d reaches exactly down to the ground" % i2)
		worst = maxf(worst, g)
		touching += 1 if g < 0.001 else 0
	ok(touching >= 1 and worst > 0.2, "the stall stands at its highest foot and the others get longer legs (longest %.2f m)" % worst)
	var lf: Dictionary = S.legs(Vector2(3, 3), LG.feet, flat)
	ok(is_equal_approx(lf.y, 3.0) and float((lf.gaps as Array).max()) < 0.001, "on level paving nothing changes")
	print("Sit tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
