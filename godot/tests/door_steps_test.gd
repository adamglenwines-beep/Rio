extends SceneTree
## X1, X2 (25 Dec 2026): the ways up to house doors (scripts/door_steps.gd). Run from the repo root:
##   godot --headless --path godot -s tests/door_steps_test.gd

const S := preload("res://scripts/door_steps.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


## A door in a wall along x, facing +z, its floor `drop` over a lane (pave: that falls by `slope` a metre along x; lane: whose middle runs `room` metres off the wall).
func door(drop: float) -> Dictionary:
	return {"at": Vector2.ZERO, "dir": Vector2(1, 0), "out": Vector2(0, 1), "fy": 10.0, "drop": drop, "upf": 0, "seed": 7, "key": 99, "u0": -3.0, "u1": 3.0, "half": 0.45}


func pave(drop: float, slope := 0.0) -> Callable:
	return func(p: Vector2) -> float: return 10.0 - drop - slope * p.x


func lane(room: float) -> Callable:
	return func(p: Vector2) -> float: return absf(room - p.y)


func _init() -> void:
	S.ready()
	_kinds()
	_rows()
	_flights()
	_narrow()
	_in_the_way()
	_walk()
	print("door_steps_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _kinds() -> void:
	ok(S.kind_of(1, 0.049) == "level", "4.9 cm is level with the lane")
	ok(S.kind_of(1, 0.05) == "low", "5 cm has a low step")
	ok(S.kind_of(1, 0.62) == "low", "62 cm still has a low step")
	ok(S.kind_of(1, 0.5, 1) != "low", "a door on an upper floor never has a low step")
	ok(S.kind_of(1, 0.03, 1) == "threshold", "an upper door level with its lane has only a threshold")
	var rails := 0
	for seed in 4000:
		ok(S.kind_of(seed, 0.63) == "plain", "none under 0.8 m has a rail")
		ok(S.kind_of(seed, 1.71) == "rail", "over 1.7 m always a rail")
		var k := S.kind_of(seed, 1.2)
		rails += int(k == "rail")
		ok(k == S.kind_of(seed, 1.2) and k == S.kind_of(seed, 0.8) and k == S.kind_of(seed, 1.7), "a house keeps its kind, whatever the height")
	ok(rails > 1800 and rails < 2200, "about half have a rail: %d of 4000" % rails)
	ok(S.kind_of(3, 2.0, 0, false) == "plain", "with the switch off no rails")
	ok(S.kind_of(3, 0.3, 0, true, false) == "plain", "with the other off no low steps")
	ok(S.kind_of(3, 0.07, 0, true, false) == "level", "and up to 8 cm a threshold, as before")


func _rows() -> void:
	for i in range(5, 63):
		var drop := i / 100.0
		var r := S.rows(drop)
		ok(r.size() == mini(3, ceili(drop / 0.185 - 0.001)) and float(r[0].rise) < 0.21, "rows at %.2f" % drop)
		ok(is_equal_approx(float(r[-1].y) + float(r[-1].rise), drop), "the rows come down to the lane at %.2f" % drop)
		for k in range(1, r.size()):
			ok(float(r[k].front) > float(r[k - 1].front) and float(r[k].half) > float(r[k - 1].half), "each row wider and further out")
		ok(float(r[-1].front) <= 1.09, "not further out than it should")
		for slope: float in [0.0, 0.1, 0.2, 0.3]:                # on a sloping lane it reaches the ground at every corner
			var D := door(drop)
			var W := S.fit(D, "low", [], pave(drop, slope), lane(4.0))
			var last: Dictionary = W.rows[-1]
			for x: float in [-1.0, 1.0]:
				ok(float(W.foot) <= float(pave(drop, slope).call(Vector2(x * float(last.half), 0))) - 0.05, "the last slab reaches the ground at %.2f, slope %.1f" % [drop, slope])


func _flights() -> void:
	for i in range(63, 260, 4):
		var drop := i / 100.0
		for slope: float in [-0.2, -0.1, 0.0, 0.1, 0.2]:
			var D := door(drop)
			var F := S.fit(D, S.kind_of(5, drop), [], pave(drop, slope), lane(4.0))
			ok(bool(F.ok), "a flight from %.2f reaches the lane (slope %.1f)" % [drop, slope])
			var last: Dictionary = F.parts[-1]
			ok(float(last.y) - float(last.g) < 0.36, "its last step is no higher than two (%.2f, slope %.1f: %.2f)" % [drop, slope, float(last.y) - float(last.g)])
			if slope != 0.0:
				ok(float(F.sgn) == -signf(slope), "it goes down where the lane comes up to meet it (%.2f, %.1f)" % [drop, slope])
			for k in range(1, (F.parts as Array).size()):
				ok(float(F.parts[k - 1].y) - float(F.parts[k].y) < 0.22, "no step too high")


## The middle 1.2 m of a lane stays free, at every width there is and every height.
func _narrow() -> void:
	for room: float in [1.45, 1.5, 1.6, 1.8, 2.2, 3.0]:
		for i in range(5, 260, 3):
			var drop := i / 100.0
			var D := door(drop)
			var W := S.fit(D, S.kind_of(5, drop), [], pave(drop, 0.08), lane(room))
			var far := 0.0
			for b in S.blocks(D, W):
				far = maxf(far, (b.c as Vector2).y + float(b.hz))
			ok(far <= room - 0.6 + 0.035, "%.2f m up beside a lane %.1f m away: %s stands out %.2f" % [drop, room, W.kind, far])


func _in_the_way() -> void:
	ok(S.into(S.box(Vector2.ZERO, Vector2(1, 0), 1, 1, 0, 1), S.box(Vector2(1.9, 0), Vector2(1, 0), 1, 1, 0, 1)) > 0.05, "two blocks that meet")
	ok(S.into(S.box(Vector2.ZERO, Vector2(1, 0), 1, 1, 0, 1), S.box(Vector2(2.1, 0), Vector2(1, 0), 1, 1, 0, 1)) == 0.0, "two that do not")
	ok(S.into(S.box(Vector2.ZERO, Vector2(1, 0), 1, 1, 0, 1), S.box(Vector2(0, 0), Vector2(1, 0), 1, 1, 1.1, 2)) == 0.0, "one over the other")
	ok(S.into(S.box(Vector2.ZERO, Vector2(1, 0), 1, 1, 0, 1), S.box(Vector2(2.3, 0), Vector2(1, 1).normalized(), 1, 1, 0, 1)) > 0.0, "a turned one's corner")
	# a neighbour's door on the side the flight would go down: it goes the other way
	var D := door(1.0)
	var F := S.fit(D, "rail", [], pave(1.0, 0.05), lane(3.0))
	var beside := S.box(Vector2(float(F.sgn) * 2.0, 0.4), Vector2(1, 0), 0.5, 0.4, 9.0, 11.1, "door")
	var G := S.fit(D, "rail", [beside], pave(1.0, 0.05), lane(3.0))
	ok(G.sgn == -F.sgn and G.kind == "rail" and float(G.bad) == 0.0, "the other way down past a neighbour's door")
	# both sides taken a little further off: a shorter landing
	var two := [S.box(Vector2(-2.27, 0.4), Vector2(1, 0), 0.5, 0.4, 9.0, 11.1, "door"), S.box(Vector2(2.27, 0.4), Vector2(1, 0), 0.5, 0.4, 9.0, 11.1, "door")]
	var one := S.fit(D, "rail", [], pave(1.0, 0.0), lane(3.0))
	var H := S.fit(D, "rail", two, pave(1.0, 0.0), lane(3.0))
	ok(float(H.parts[0].wide) < float(one.parts[0].wide), "then a shorter landing")
	ok((H.parts as Array).size() > 1, "and still a way down")
	# hemmed in altogether: there is still a way up
	var many := []
	for x in range(-8, 9):
		many.append(S.box(Vector2(x * 0.5, 0.4), Vector2(1, 0), 0.25, 0.4, 5.0, 12.0, "door"))
	var K := S.fit(D, "rail", many, pave(1.0, 0.0), lane(3.0))
	ok((K.parts as Array).size() > 1 and float(K.bad) > 0.0, "no door is left without a way up")
	var low := S.fit(door(0.4), "low", [S.box(Vector2(1.7, 0.4), Vector2(1, 0), 0.85, 0.4, 9.0, 11.1, "steps")], pave(0.4), lane(3.0))
	ok(float(low.bad) == 0.0 and float(low.rows[-1].half) <= 0.88, "a low step makes itself smaller beside a neighbour's")
	ok(float(S.fit(door(0.4), "low", [], pave(0.4), lane(3.0)).rows[-1].half) > 1.0, "which it would not do alone")


func _walk() -> void:
	var D := door(0.5)
	var W := S.fit(D, "low", [], pave(0.5), lane(2.0))
	ok(is_equal_approx(S.height(D, W, Vector2(0, 0.1)), 10.0), "at the door they stand on its floor")
	ok(S.height(D, W, Vector2(0, 5.0)) == -INF, "and in the lane on no step")
	var was := 10.0
	for i in 40:
		var y := S.height(D, W, Vector2(0, i * 0.04))
		if y == -INF:
			y = 9.5
		ok(y <= was + 0.001 and was - y < 0.2, "down one step at a time")
		was = y
	# a way from the front of the house to the well: from its door now, no longer than before, and it meets the old way
	var path := PackedVector2Array([Vector2(-2, 0)])
	for i in 40:
		path.append(Vector2(-2 + i * 0.5, 2.0))
	var cum := PackedFloat32Array([0.0])
	for i in range(1, path.size()):
		cum.append(cum[i - 1] + path[i].distance_to(path[i - 1]))
	var way := S.way(D, W)
	for ends in 2:
		var b := S.bend(path, cum, {(path[0]): way}) if ends == 0 else {}
		if ends == 1:
			var back := path.duplicate()
			back.reverse()
			var bc := PackedFloat32Array([0.0])
			for i in range(1, back.size()):
				bc.append(bc[i - 1] + back[i].distance_to(back[i - 1]))
			b = S.bend(back, bc, {(path[0]): way})
			ok(b.path[(b.path as PackedVector2Array).size() - 1].distance_to(way[0]) < 0.001, "a way home ends at the door")
		else:
			ok(b.path[0].distance_to(way[0]) < 0.001, "a way out begins at the door")
			ok(b.path[-1] == path[-1], "and ends where it did")
		var n: int = (b.path as PackedVector2Array).size()
		ok(n == (b.cum as PackedFloat32Array).size(), "as many distances as points")
		ok(is_equal_approx(b.cum[n - 1], cum[cum.size() - 1]), "it takes as long as before: %.3f and %.3f" % [b.cum[n - 1], cum[cum.size() - 1]])
		var fast := 0.0
		for i in range(1, n):
			ok(b.cum[i] > b.cum[i - 1], "always onwards")
			fast = maxf(fast, b.path[i].distance_to(b.path[i - 1]) / maxf(0.0001, b.cum[i] - b.cum[i - 1]))
		ok(fast < 1.5, "nobody runs: %.2f times the usual pace at most" % fast)
	ok(S.bend(path, cum, {}).is_empty(), "nobody else's way is touched")
