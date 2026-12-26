extends SceneTree
## KA7 (27 Dec 2026): where houses hold the hill back behind a piazza (scripts/pad_fronts.gd). Run from the repo root:
##   godot --headless --path godot -s tests/pad_fronts_test.gd

const F := preload("res://scripts/pad_fronts.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


## A house `wide` m wide and 7 deep, its front `off` m from the middle in direction a.
func house(at: Vector2, a: float, off: float, wide: float, shift := 0.0) -> PackedVector2Array:
	var o := Vector2.from_angle(a)
	var s := o.orthogonal()
	var c := at + o * off + s * shift
	return PackedVector2Array([c - s * wide * 0.5, c + s * wide * 0.5, c + s * wide * 0.5 + o * 7.0, c - s * wide * 0.5 + o * 7.0])


func _init() -> void:
	var at := Vector2(40, -25)
	var rim := func(_a: float) -> float: return 12.0
	ok(F.find(at, rim, []).is_empty(), "no houses, no fronts")
	ok(F.find(at, rim, [[house(at, 1.0, 15.5, 8.0), 2.4]]).is_empty(), "a house too far behind the edge does not count")
	for a: float in [0.0, 0.7, 2.0, 3.1, 4.5, 6.2]:                # (6.2 and 0: over the turn's end)
		var h := house(at, a, 11.75, 8.0)
		var fs := F.find(at, rim, [[h, 2.4]])
		ok(fs.size() == 1, "one house, one front (%.1f)" % a)
		if fs.size() != 1:
			continue
		var f: Dictionary = fs[0]
		ok(absf((float(f.a1) - float(f.a0)) - 2.0 * atan(4.0 / 11.75)) < 0.01, "as wide as the house: %.3f" % (float(f.a1) - float(f.a0)))
		ok(absf(F.far(f, a) - 11.75) < 0.02, "how far off its middle is")
		ok(F.which(fs, a) == 0 and F.which(fs, a + PI) == -1 and F.which(fs, a - TAU) == 0, "which front lies there")
		var poly := PackedVector2Array(h)
		for e in [[f.a0, 1.0], [f.a1, -1.0]]:
			ok(Geometry2D.is_point_in_polygon(F.into(at, f, e[0], e[1]), poly), "the wall runs into the house")
			ok(absf((at + Vector2.from_angle(e[0]) * F.far(f, e[0])).distance_to(h[1 if e[1] > 0.0 else 0])) < 0.05, "from its corner")
	var two := [[house(at, 1.0, 11.75, 6.0, -3.02), 2.4], [house(at, 1.0, 11.95, 6.0, 3.02), 2.4]]
	ok(F.find(at, rim, two).size() == 1, "two houses with a crack between them are one front")
	two[1][0] = house(at, 1.0, 11.95, 6.0, 4.0)
	ok(F.find(at, rim, two).size() == 2, "with a metre between them they are two")
	var ring := []
	for i in 12:
		ring.append([house(at, TAU * i / 12.0, 11.75, 7.4), 2.4])
	var all := F.find(at, rim, ring)
	ok(all.size() == 1 and absf(float(all[0].a1) - float(all[0].a0) - TAU) < 0.001, "houses all round it")
	ok(F.which(all, -2.0) == 0 and F.far(all[0], -2.0) > 11.0, "and every direction finds them")
	print("Fronts at a piazza: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
