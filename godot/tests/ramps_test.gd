extends SceneTree
## R1 (plots, checks and cliffs run): steps made into ramps: the rule itself (scripts/ramps.gd), without a town.
##   godot --headless --path godot -s tests/ramps_test.gd

var checks := 0
var failed := 0


func ok(what: String, good: bool, more := "") -> void:
	checks += 1
	if not good:
		failed += 1
		print("  FAILED: %s %s" % [what, more])


## A paving 0..x along its back edge (z = 0, the land behind it at z < 0) and z deep, the water along its front.
func paving(x: float, z: float) -> Dictionary:
	return {"poly": PackedVector2Array([Vector2(0, 0), Vector2(x, 0), Vector2(x, z), Vector2(0, z)]), "solid": [], "sea": PackedVector2Array([Vector2(0, z), Vector2(x, z)])}


func box(x: float, z: float, half := 0.5) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x - half, z - half), Vector2(x + half, z - half), Vector2(x + half, z + half), Vector2(x - half, z + half)])


func top(x: float, rise := 1.0) -> Array:
	return [Vector2(x, 0), Vector2(0, 1), rise]


## What must hold for every ramp there is.
func sound(what: String, r: Dictionary, W: Dictionary) -> void:
	ok(what + ": a ramp", r.has("o"), str(r.get("why", "")))
	if not r.has("o"):
		return
	ok(what + ": never steeper than 1 in 4", float(r.grade) <= 0.2501)
	ok(what + ": as wide as a cart needs", float(r.clear) >= 1.6 - 0.001)
	ok(what + ": level at its head, on the paving at its foot", is_equal_approx(Ramps.height(r, r.s0), r.y) and is_equal_approx(Ramps.height(r, r.s2), r.low))
	var S := Ramps.shape(r)
	for q in S:
		ok(what + ": all of it on the paving", Geometry2D.is_point_in_polygon(q, W.poly) or Quay.away(W.poly, q) < 0.06, str(q))
		for i in range(1, W.sea.size()):
			ok(what + ": clear of the water's edge", Geometry2D.get_closest_point_to_segment(q, W.sea[i - 1], W.sea[i]).distance_to(q) > 1.19, str(q))
	var s := float(r.s0)
	while s < float(r.s2):
		ok(what + ": 1.2 m of paving beside it", Geometry2D.is_point_in_polygon(Ramps._line(r, s) + r.f * 1.19, W.poly) or (r.both and Geometry2D.is_point_in_polygon(Ramps._line(r, s) - r.f * (r.wide + 1.19), W.poly)))
		s += 0.5
	for e in W.solid:
		ok(what + ": clear of what stands there", Geometry2D.intersect_polygons(S, e[0]).is_empty(), str(e[1]))
	var w := Ramps.way(r)
	for i in w[0].size():
		var y := Ramps.y_at(r, w[0][i])
		ok(what + ": the way over it lies on it", absf(y - float(w[1][i])) < 0.02 or i == w[0].size() - 1, "%s %s" % [w[0][i], y])


func _init() -> void:
	Ramps.ready()
	var W := paving(30, 12)                                    # plenty of room
	var r := Ramps.find([top(15)], 0.0, W)
	sound("a deep quay", r, W)
	ok("a deep quay: straight out, 1 in 5", int(r.turn) == 0 and is_equal_approx(r.grade, 0.2) and is_equal_approx(r.long, 5.0))
	ok("a deep quay: as wide as may be", is_equal_approx(r.clear, 1.9))
	W = paving(30, 5.0)                                         # not deep enough: along the back wall
	r = Ramps.find([top(8)], 0.0, W)
	sound("a shallow quay", r, W)
	ok("a shallow quay: turned, 1 in 5", int(r.turn) != 0 and is_equal_approx(r.grade, 0.2))
	ok("a shallow quay: a level landing as deep as the ramp is wide", is_equal_approx(float(r.s1) - float(r.s0), r.wide) and is_equal_approx(Ramps.height(r, r.s1), r.y))
	ok("a shallow quay: its back against the wall", Array(Ramps.shape(r)).slice(2).all(func(q): return absf(q.y) < 0.06))
	r = Ramps.find([top(3)], 0.0, W)
	sound("near one end", r, W)
	ok("near one end: to the side with room", r.has("e") and (r.e as Vector2).x > 0.9)
	r = Ramps.find([top(27)], 0.0, W)
	sound("near the other", r, W)
	ok("near the other: to the other side", r.has("e") and (r.e as Vector2).x < -0.9)
	W = paving(8.0, 5.0)                                       # 1.0 m up in 8 m: 1 in 5 does not fit, 1 in 4 does
	r = Ramps.find([top(1.2)], 0.0, W)
	sound("a short quay", r, W)
	ok("a short quay: steeper than 1 in 5, as long as fits", r.has("grade") and float(r.grade) > 0.2 and float(r.grade) <= 0.2501, str(r.get("grade")))
	W = paving(7.0, 4.0)                                       # ... and not even 1 in 4
	r = Ramps.find([top(3.5)], 0.0, W)
	ok("a tiny quay: refused, in words", not r.has("o") and str(r.why).begins_with("No room for a ramp here"), str(r))
	W = paving(30, 5.0)                                         # something in the way on one side: the other; on both: its name
	W.solid = [[box(12, 1), "building"]]
	r = Ramps.find([top(8)], 0.0, W)
	sound("a building on one side", r, W)
	ok("a building on one side: to the other", r.has("e") and (r.e as Vector2).x < -0.9)
	W.solid = [[box(11, 1), "door"], [box(5, 1), "door"]]
	r = Ramps.find([top(8)], 0.0, W)
	ok("a door on both sides: refused, and it says so", str(r.get("why", "")).contains("a house door is in the way"), str(r.get("why")))
	W.solid = []
	W.sea = PackedVector2Array([Vector2(0, 2.5), Vector2(30, 2.5)])
	r = Ramps.find([top(8)], 0.0, W)
	ok("a mooring close by: refused, and it says so", str(r.get("why", "")).contains("a mooring is in the way"), str(r.get("why")))
	W = paving(30, 5.0)
	W["shut"] = func(x: Dictionary) -> String: return "pier" if int(x.turn) == 1 else ""
	r = Ramps.find([top(15)], 0.0, W)
	ok("one side would shut something in: the other side", int(r.get("turn", 0)) == -1)
	var P := PackedVector2Array([Vector2(0, 0), Vector2(8, 0), Vector2(16, 1.6), Vector2(24, 4.2), Vector2(24, 11), Vector2(0, 7)])   # a back wall that is not straight
	W = {"poly": P, "solid": [], "sea": PackedVector2Array([Vector2(24, 11), Vector2(0, 7)])}
	r = Ramps.find([top(5, 1.4)], 0.0, W)
	sound("a crooked back wall", r, W)
	if r.has("o") and int(r.turn) != 0:
		var gap := 0.0
		for i in 20:
			var s := lerpf(r.s0, r.s2, i / 19.0)
			gap = maxf(gap, Quay.away(PackedVector2Array([Vector2(-5, -9), Vector2(29, -9), Vector2(24, 4.2), Vector2(16, 1.6), Vector2(8, 0), Vector2(-5, 0)]), Ramps._line(r, s) - r.f * Ramps.back_at(r, s)))
		ok("a crooked back wall: no gap behind it", gap < 0.12, "%.2f" % gap)
	# a stepped lane
	var pts := PackedVector2Array()
	for i in 21:
		pts.append(Vector2(i * 0.5, 0))
	var ys := PackedFloat32Array()
	for i in 21:                                                # 1 in 4.2 from the 6th to the 14th
		ys.append(clampf(i - 6, 0, 8) * 0.5 * 0.238)
	ok("a lane: its whole flight, wherever one points", [6, 9, 13, 4].all(func(i): return Ramps.stretch(pts, ys, i, 0.2) == [6, 14]), str(Ramps.stretch(pts, ys, 9, 0.2)))
	ok("a lane: no steps far from them", Ramps.stretch(pts, ys, 19, 0.2).is_empty())
	ok("a lane: 1 in 4.2 may be a ramp", Ramps.steepest(pts, ys, 6, 14) <= 0.25)
	for i in range(9, 21):
		ys[i] += 0.02
	ok("a lane: with one steeper row it may not", Ramps.steepest(pts, ys, 6, 14) > 0.25)
	# the marks, kept in the save
	Ramps.reset()
	var v := Ramps.version
	Ramps.add({"of": "quay", "at": Vector2(3, 4)})
	Ramps.add({"of": "lane", "at": Vector2(9, 9), "a": Vector2(8, 9), "b": Vector2(10, 9)})
	var kept: Array = str_to_var(var_to_str(Ramps.to_save()))
	Ramps.from_save(kept)
	ok("the marks come back from a save", Ramps.made.size() == 2 and Ramps.made[1].b == Vector2(10, 9) and Ramps.marked("quay", Vector2(3.2, 4)) == Ramps.made[0])
	Ramps.drop(Ramps.marked("quay", Vector2(3, 4)))
	ok("a ramp turned back is forgotten", Ramps.made.size() == 1 and Ramps.marked("quay", Vector2(3, 4)).is_empty() and Ramps.version > v)
	# how a cart takes one: only a way marked as a ramp lets it up steeper than 1 in 5
	Households.ready()
	for mark: bool in [false, true]:
		var H := Households.new()
		var L := {"pts": [Vector2(0, 0), Vector2(0, 4), Vector2(0, 8)], "ys": [1.0, 0.5, 0.0], "closed": false, "cart": false}
		for i in 3:
			L.ys[i] = (2 - i) * 0.96                                # 1 in 4.2
		if mark:
			L["ramp"] = PackedByteArray([1, 1])
			L["only_ends"] = true
		H.set_lanes([{"pts": [Vector2(-9, 0), Vector2(0, 0)], "ys": [1.92, 1.92], "closed": false, "cart": false}, L, {"pts": [Vector2(0, 8), Vector2(9, 8)], "ys": [0.0, 0.0], "closed": false, "cart": false},
			{"pts": [Vector2(3, 4), Vector2(9, 4)], "ys": [0.0, 0.0], "closed": false, "cart": false}], [])
		var dist = H.spread([[1, 0.0]], 0.2)[0]
		ok("a cart %s it" % ("takes" if mark else "stops before"), is_inf(dist[4]) != mark, str(dist))
		if mark:
			ok("nobody steps on to a ramp from its side", Array(H._nb[3][0]).all(func(j): return j in [2, 4]), str(H._nb[3][0]))
	print("Ramps: %d checks, %d failed" % [checks, failed])
	quit(1 if failed else 0)
