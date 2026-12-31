extends SceneTree
## v1.603: what is asked on every processor at once (Households._side_by_side) finds all it looks things up in made already. In a new town, with the first piazza just set
## down, nobody had asked yet: every processor made the same list at the same moment, and the game closed (Adam, 30 and 31 Dec 2026: Plots, right after the first piazza).
##   godot --headless --path godot -s tests/side_by_side_test.gd
const ROUNDS := 60
var checks := 0
var fails := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


## The lanes of a new town, known to nobody yet: each time others, so that nothing is kept from before.
func _new_town(k: int) -> Households:
	var pts := []
	var ys := []
	for i in 40:
		pts.append(Vector2(i * 1.5 + k * 0.01, sin(i * 0.4) * 6.0))
		ys.append(0.0)
	var hh := Households.new()
	hh.set_lanes([{"pts": pts, "ys": ys}])
	return hh


func _init() -> void:
	Households.ready()
	var hh := _new_town(0)
	ok(hh._kept.grid.is_empty(), "a new town has asked nothing yet (else this test shows nothing)")
	var spots := []
	for i in 64:
		spots.append([Vector2(i, 3.0 + i % 5), 0.0])
	var late := []                                              # one place for each of them to write to
	late.resize(spots.size())
	hh._side_by_side(spots, func(i: int) -> void: late[i] = hh._kept.grid.is_empty() or not hh._kept.has("two"))
	ok(not late.has(true) and not late.has(null), "the list of the lanes' points and the plain stretches are there before the first one starts (%d found them missing)" % late.count(true))
	var alone := _new_town(0)
	var want := spots.map(func(s: Array) -> Array: return alone._hooks_work(s[0], s[1]))
	var other := 0
	for k in ROUNDS:                                            # as in the game: each round a town where nobody has asked
		var h := _new_town(k + 1)
		h._side_by_side(spots, func(i: int) -> void: h._done[i] = h._hooks_work(h._jobs[i][0], h._jobs[i][1]))
		other += int(h._done.any(func(d) -> bool: return d == null) or h._done.size() != spots.size())
	ok(other == 0, "every one of them has its answer, in %d new towns" % ROUNDS)
	var again := _new_town(0)
	again._kept.grid.clear()
	again._side_by_side(spots, func(i: int) -> void: again._done[i] = again._hooks_work(again._jobs[i][0], again._jobs[i][1]))
	ok(str(again._done) == str(want), "and the answers are those of one processor alone")
	print("Side by side tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
