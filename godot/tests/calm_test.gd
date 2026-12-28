extends SceneTree
## W1 (v1.225): calm water behind breakwalls: the same berth open, half sheltered and calm as a wall is drawn, and the
## unloading time of a fishing boat and a trading boat in each.
##   godot --headless --path . -s tests/calm_test.gd

var checks := 0
var fails := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	Calm.ready()
	Breakwall.ready()
	# a straight shore along y = 0, land at y < 0; the berth 20 m out
	var berth := Vector2(0, 20)
	var walls := []
	var blocked := func(q: Vector2) -> bool:
		if q.y < 0.0:
			return true
		for w in walls:
			for sh in Breakwall.shapes(w, 0.5):
				if Geometry2D.is_point_in_polygon(q, PackedVector2Array(sh)):
					return true
		return false
	var s0 := Calm.open_share(berth, blocked)
	ok(Calm.band(s0) == "open", "an open shore: the berth is open water (%.2f of the view is open sea)" % s0)
	walls.append([Vector2(-40, 0), Vector2(-40, 45), Vector2(10, 45)])    # an L from the shore round one side and over the top
	var s1 := Calm.open_share(berth, blocked)
	ok(Calm.band(s1) == "half", "an L drawn round it: half sheltered (%.2f open)" % s1)
	walls.append([Vector2(40, 0), Vector2(40, 45), Vector2(14, 45)])      # the other arm, leaving a narrow mouth
	var s2 := Calm.open_share(berth, blocked)
	ok(Calm.band(s2) == "calm", "and the other arm, a narrow mouth left: calm (%.2f open)" % s2)
	ok(s0 > s1 and s1 > s2, "the view out to sea shrinks as the wall is drawn")
	var fish := []
	var trade := []
	for b in ["open", "half", "calm"]:
		fish.append(Calm.unload_h(b))
		trade.append(Calm.speed(b))
	print("W1: a fishing boat unloads in %.2f / %.2f / %.2f hours (open, half, calm); a trading boat's crane and hands load %.2f / %.2f / %.2f times as fast" % [fish[0], fish[1], fish[2], trade[0], trade[1], trade[2]])
	ok(fish[0] > fish[1] and fish[1] > fish[2], "a fishing boat unloads faster the calmer the water")
	ok(is_equal_approx(trade[0], 1.0) and trade[1] > 1.0 and trade[2] > trade[1], "a trading boat loads faster too, and open water is as before (no town loses)")
	ok(Calm.words("calm") == "Calm water: boats unload quickly" and Calm.words("open") == "Open water: slow to unload", "the cards' words")
	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails else 0)
