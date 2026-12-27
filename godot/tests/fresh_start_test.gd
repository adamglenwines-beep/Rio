extends SceneTree
## C1 (v1.354): which way the scripted game is played (scripts/fresh_start.gd), and how its player lays a shape along a lane
## (scripts/fresh_plots.gd, data/fresh_start.json -> drawn). The game itself: tools/run/fresh_start.sh.
## Run from the repo root:  godot --headless --path godot -s tests/fresh_start_test.gd

const F := preload("res://scripts/fresh_start.gd")
const Hand := preload("res://scripts/fresh_plots.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	F.ready()
	# which way
	ok(F.his_way(["--freshstart"]), "--freshstart alone plays Adam's way")
	ok(F.his_way(["--freshquiet", "--freshstart", "--freshdays=24", "--production=fish,1", "--shots=/tmp/x"]), "so it does with a picture to take afterwards")
	ok(F.his_way(["--freshstart", "--pdsave=late"]) and F.goes_on(["--freshstart", "--pdsave=late"]), "and for a late save, which is written when it is over")
	ok(not F.his_way(["--freshstart", "--freshold"]), "--freshold: the old way")
	ok(not F.his_way(["--freshstart", "--noplotdraw"]), "--noplotdraw: the old way")
	ok(not F.his_way(["--freshstart", "--cornertest"]) and F.old_why(["--freshstart", "--cornertest"]).contains("--cornertest"), "an older check gets the town it was written for, and it is said")
	ok(not F.his_way(["--freshstart", "--piazzaall=/tmp/x"]), "also when its flag has something after it")
	ok(not F.his_way(["--plotdraw", "--askplots"]), "no scripted game: nothing to play")
	ok(not F.goes_on(["--freshstart", "--freshquiet", "--freshdays=9"]), "the game closes when it is over")
	ok(F.goes_on(["--freshstart", "--shots=/tmp/x"]) and F.goes_on(["--freshstart", "--switchtest"]) and F.goes_on(["--freshstart", "x--shots"]), "and stays open for what comes after it")

	# the numbers and the plan
	var D: Dictionary = F.cfg.drawn
	ok(float(D.along_least) <= float(D.along_some) and float(D.along_some) <= float(D.along_most), "the lengths of a shape are in order")
	ok(float((D.deep as Array).min()) > float((D.look_out as Array).max()), "a shape is deeper than the ground that was looked at")
	var plots: Array = (F.cfg.plan as Array).filter(func(s): return str(s.do) == "brush" or (str(s.do) == "lane" and s.has("brush_side")))
	ok(plots.size() == 7 and plots.all(func(s): return int(s.get("free", 0)) > 0), "every plot step says how many free places he wants (%d steps)" % plots.size())

	# along a lane
	var h = Hand.new()
	h.cfg = D
	var yes := func(n: int) -> Array: return range(n).map(func(_i): return true)
	var no := func(n: int) -> Array: return range(n).map(func(_i): return false)
	ok(h._runs(yes.call(20) + no.call(2) + yes.call(5) + no.call(1) + yes.call(12)) == [[0.0, 19.0], [28.0, 39.0]], "the free stretches of a lane, without the scrap in the middle: %s" % str(h._runs(yes.call(20) + no.call(2) + yes.call(5) + no.call(1) + yes.call(12))))
	ok(h._over(no.call(10) + yes.call(30), 4.0, 34.0) == [10.0, 34.0], "over the lane: as far as its other side is free")
	ok(h._over(no.call(28) + yes.call(8), 4.0, 34.0) == [], "and not for a scrap")
	ok(h._fewer([Vector2(0, 0), Vector2(6, 0.3), Vector2(12, -0.2), Vector2(18, 0)], float(D.back_off)) == [Vector2(0, 0), Vector2(18, 0)], "the back of a shape along a straight lane has two corners")
	ok(h._fewer([Vector2(0, 0), Vector2(6, 0), Vector2(12, 0), Vector2(16, 5), Vector2(20, 10)], float(D.back_off)).size() == 3, "and three where the lane bends")
	print("Fresh start tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
