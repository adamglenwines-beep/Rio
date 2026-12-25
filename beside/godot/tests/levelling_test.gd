extends SceneTree
## L1: piazza levelling. Run: godot --headless --path godot --script tests/levelling_test.gd
const L := preload("res://scripts/levelling.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


## Heights under a piazza at `at` on a plane rising `slope` metres per metre towards +x.
func plane(at: Vector2, slope: float) -> Array:
	return L.spots(at).map(func(p): return 10.0 + (p.x - at.x) * slope)


func _init() -> void:
	L.ready()
	L.on = true
	var at := Vector2(50, 20)
	ok(L.spots(at).size() > 20 and L.radius() > float(Towns.cfg.piazza_radius), "the ground under a piazza is read at many spots, out to a little past its rim")
	var flat := plane(at, 0.0)
	ok(L.cost(flat, L.default_y(flat)) == 0, "flat ground is levelled for nothing")
	var gentle := plane(at, 0.05)
	var steep := plane(at, 0.2)
	var steeper := plane(at, 0.4)
	var cg := L.cost(gentle, L.default_y(gentle))
	var cs := L.cost(steep, L.default_y(steep))
	var css := L.cost(steeper, L.default_y(steeper))
	ok(cg > 0 and cs > cg and css > cs, "levelling costs stone, more on steeper ground (%d, %d, %d stone)" % [cg, cs, css])
	ok(L.cost(plane(at, 5.0), 10.0) == int(L.cfg.stone_most), "and never more than %d" % int(L.cfg.stone_most))
	ok(is_equal_approx(L.default_y(steep), 10.0), "left alone, the piazza is built at the average height of the ground")
	var sp := L.spread(steep)
	ok(L.cost(steep, float(sp.hi)) > cs and L.cost(steep, float(sp.lo)) > cs, "building it at the top or the bottom of the slope takes more stone than in the middle")
	ok(is_equal_approx(L.clamp_y(steep, 99.0), float(sp.hi)) and is_equal_approx(L.clamp_y(steep, -99.0), float(sp.lo)), "the chosen height stays between the lowest and highest ground under it")
	ok(is_equal_approx(L.clamp_y([0.2, 3.0, 6.0], 0.3), float(L.cfg.above_sea)), "by the shore a piazza is not lowered into the waves")
	ok(is_equal_approx(L.clamp_y([0.2, 0.4, 0.6], 0.3), 0.4) and is_equal_approx(L.clamp_y([0.2, 0.4, 0.6], 0.5), 0.5), "on a flat shore it may stay at the ground's own height")
	# the rules see the flattened ground
	L.pads = [{"at": at, "r": L.radius(), "y": 10.0}]
	ok(L.apply(at.x + 5.0, at.y, 11.0) == 10.0 and L.apply(at.x - 5.0, at.y + 3.0, 9.0) == 10.0, "inside the platform the ground is flat at its height")
	ok(L.apply(at.x + L.radius() + 0.5, at.y, 12.1) == 12.1, "outside it the ground is the hill's own")
	L.pads = []
	ok(L.apply(at.x, at.y, 11.0) == 11.0, "no platform, no change")
	ok(not L.wants_wall(0.1) and L.wants_wall(0.6) and L.wants_wall(-0.6), "a small difference gets no wall; half a metre up or down does")
	ok(not L.wants_steps(0.6) and L.wants_steps(1.5), "steps go down where the drop is steep")
	L.on = false
	ok(L.cost(steep, 10.0) == 0, "switched off, levelling costs nothing")
	L.on = true
	# a founding site wants the levelling stone on top
	var site := Founding.new_site()
	var plain := int(Founding.wants(site).stone)
	site["level_stone"] = cs
	ok(int(Founding.wants(site).stone) == plain + cs, "a new town's site on a slope wants the levelling stone on top of its own (%d + %d)" % [plain, cs])
	# G3: what stands on a platform goes up and down with it
	var on_it := func(o): return (o.at as Vector2).distance_to(at) < 12.0
	var things := [{"kind": "shrine", "at": at + Vector2(4, 0), "y": 10.0}, {"kind": "stall", "at": at + Vector2(0, 5), "y": 10.05}, {"kind": "mill", "at": at + Vector2(9, 0), "y": 11.2}, {"kind": "oven", "at": at + Vector2(30, 0), "y": 10.0}, {"kind": "quay", "at": at}]
	L.carry(things, 10.0, 11.5, on_it)
	ok(is_equal_approx(things[0].y, 11.5) and is_equal_approx(things[1].y, 11.55), "a shrine and a stall go up with their piazza")
	ok(things[2].y == 11.2 and things[3].y == 10.0 and not things[4].has("y"), "a building on its own stone base, one beside the piazza and a thing without a height stay as they were")
	L.carry(things, 11.5, 9.0, on_it)
	ok(is_equal_approx(things[0].y, 9.0) and is_equal_approx(things[1].y, 9.05), "and down again")
	print("Levelling tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
