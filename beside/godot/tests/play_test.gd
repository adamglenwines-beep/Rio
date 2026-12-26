extends SceneTree
## Tests for the first playable's rules (scripts/play.gd). Run from the repo root:
##   godot --headless --path godot -s tests/play_test.gd

const P := preload("res://scripts/play.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


## A square plot 6 m wide with its front middle at (x, 0), allowed `floors` storeys.
func plot(x: float, floors := 3, kind := "strip") -> Dictionary:
	return {"kind": kind, "m": Vector2(x, 0), "c": Vector2(x, 3), "seed": int(x) + 5, "floors": floors, "key": "p%d" % int(x),
		"poly": [Vector2(x - 3, 0), Vector2(x + 3, 0), Vector2(x + 3, 6), Vector2(x - 3, 6)]}


func _init() -> void:
	P.ready()
	P.reset()
	var plan := [plot(0), plot(10), plot(20), plot(30)]
	var annex := plot(13, 2, "annex")
	annex["owner"] = 1
	annex.poly = [Vector2(13, 6), Vector2(16, 6), Vector2(16, 9), Vector2(13, 9)]
	annex.c = Vector2(14.5, 7.5)
	plan.append(annex)

	# 1. nothing is built until a plot is approved
	var g: Dictionary = P.settle(plan, Vector2.ZERO, Callable(), 2)
	ok(g.houses.is_empty() and g.empty.size() == 5, "no approved plot: no houses")
	ok(P.waiting == 2 and P.room == 0, "the two families wait")

	# 2. the brush approves the plots it passes over, and only those
	ok(P.brush(plan, Vector2(10, 3), 4.0, true) == 1, "brush over one plot approves one")
	ok(P.is_approved(plan[1]) and not P.is_approved(plan[0]) and not P.is_approved(plan[2]), "only the plot under the brush")
	ok(P.brush(plan, Vector2(10, 3), 4.0, true) == 0, "brushing it again changes nothing")
	var cap1 := func(_h): return 1
	g = P.settle(plan, Vector2.ZERO, cap1)
	ok(g.houses.size() == 2 and g.houses[0].families == 1 and g.houses[0].floors == 2, "one waiting family builds a two-storey house there, and its added piece follows")
	ok(g.houses[1].kind == "annex" and int(g.houses[1].owner) == 0, "the added piece points at its house")
	ok(P.waiting == 1 and P.room == 0, "the other still waits: one family per house at level 1")

	# 3. families stay put when a nearer plot is approved later
	P.brush(plan, Vector2(0, 3), 4.0, true)
	g = P.settle(plan, Vector2.ZERO, cap1)
	ok(P.homes.get(P.plot_id(plan[1]), 0) == 1 and P.homes.get(P.plot_id(plan[0]), 0) == 1 and P.waiting == 0, "the first family stays; the waiting one takes the new plot")
	ok(P.families() == 2, "two families housed")

	# 4. a plot with a family cannot be taken back; an empty one can
	P.brush(plan, Vector2(20, 3), 4.0, true)
	ok(P.brush(plan, Vector2(10, 3), 4.0, false) == 0 and P.is_approved(plan[1]), "a lived-in plot stays approved")
	ok(P.brush(plan, Vector2(20, 3), 4.0, false) == 1 and not P.is_approved(plan[2]), "an empty plot is taken back")

	# 5. room: a second family floor only when the cap allows
	g = P.settle(plan, Vector2.ZERO, cap1)
	ok(P.room == 0, "no room at one family per house")
	g = P.settle(plan, Vector2.ZERO, func(_h): return 2)
	ok(P.room == 2, "room for one more family in each house at two per house")
	g = P.settle(plan, Vector2.ZERO, func(_h): return 2, 1)
	ok(P.families() == 3 and P.room == 1, "an arrival takes one of them")
	var three := false
	for h in g.houses:
		three = three or (h.kind != "annex" and int(h.floors) == 3)
	ok(three, "that house is now three storeys")

	# 6. a plot that disappears: its families wait, then settle again
	var fewer := [plan[0], plan[2], plan[3]]
	g = P.settle(fewer, Vector2.ZERO, func(_h): return 2)
	ok(P.families() + P.waiting == 3, "nobody is lost when a plot goes")
	ok(not P.homes.has(P.plot_id(plan[1])), "the lost plot holds nobody")

	# 7. the arrival clock
	var A: Dictionary = P.cfg.arrivals
	ok(is_equal_approx(P.arrival_seconds(0, 0.0, "slow"), float(A.seconds)), "the first families come at the plain pace")
	var n := int(A.first_families)
	ok(P.arrival_seconds(n, 1.0, "slow") < P.arrival_seconds(n, 0.5, "slow") and P.arrival_seconds(n, 0.5, "slow") < P.arrival_seconds(n, 0.0, "slow") or P.arrival_seconds(n, 0.0, "slow") == 0.0, "better-served towns fill faster")
	ok(is_equal_approx(P.arrival_seconds(n, 1.0, "slow"), float(A.seconds) / float(A.rate_all_needs)), "all needs met: the fast rate")
	ok(P.arrival_seconds(n, 1.0, "paused") == 0.0, "paused: nobody comes")
	ok(P.arrival_seconds(n, 1.0, "fast") < P.arrival_seconds(n, 1.0, "slow"), "fast is faster")

	# 8. a new game forgets everything
	P.reset()
	ok(P.approved.is_empty() and P.homes.is_empty() and P.waiting == 0, "reset")

	print("Play tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
