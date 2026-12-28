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


## One quay with one ramp on it, for what people walk at.
class OneRamp extends QuayTool:
	var ramp := {}

	func standing() -> Array:
		return [{"at": ramp.top, "far": 50.0, "poly": []}]

	func ways(_s: Dictionary) -> Array:
		return [ramp]

	func doors(_s: Dictionary) -> Array:
		return [[ramp.top, 1.2, ramp.stone_way]] if ramp.has("stone_way") else []

	func at(_p: Vector2, _near := 0.0) -> Dictionary:
		return {}


## Nobody sinks at the head of a ramp: the height walked at (PlotField.walk_y), every centimetre from 1 m before it to 1 m past it, for ramps
## down from many places round a piazza, straight on and to either side.
func _heads() -> void:
	Towns.ready()
	Levelling.ready()
	var hill := PlotField.hill
	var land := PlotField.land
	PlotField.hill = true
	PlotField.land = "hill"
	var f := PlotField.new()
	var at := Vector2(0, -20)
	var rim := PackedVector2Array()
	for k in 24:
		rim.append(at + Vector2.from_angle(TAU * k / 24.0) * 8.0)
	var s := {"kind": "fountain", "at": at, "piazza_r": 8.0, "piazza_poly": rim, "pad_y": PlotField.height_raw(0, -22), "town": 0}
	f.services = [s]
	Towns.set_radii(f.services)
	Levelling.pads = [f.pad_of(at, s.pad_y)]
	Levelling.pads_new()
	var Q := OneRamp.new(f)
	var tried := 0
	var sunk := 0
	var least := INF
	var sills := 0
	var open_ := 0
	var sunk2 := 0
	var wedge := INF
	for i in 25:
		var o := Vector2.from_angle(PI * 0.5 + (i - 12) * 0.053)
		s["lane_entries"] = [[at.x + o.x * 8.0, at.y + o.y * 8.0, o.x, o.y]]
		f._quays = null
		var St := f.pad_flights_all(s)
		if St.is_empty():
			continue
		var head: Vector2 = St[0][2] + o * float(i % 3) * 0.05       # (the quay's edge may lie a little off the piazza's)
		var y := float(s.pad_y) + 0.05
		var e := o.orthogonal()
		var W := {"poly": PackedVector2Array([head - e * 30.0, head + e * 30.0, head + e * 30.0 + o * 20.0, head - e * 30.0 + o * 20.0]), "solid": [], "sea": PackedVector2Array()}
		for turn: int in [0, 1, -1]:
			var r := Ramps._fit([head, o, y], turn, 1.9, 6.0, y - 1.2, W)
			if not r.has("o"):
				continue
			tried += 1
			r["kind"] = "slope"
			r["was"] = {"kind": "stairs"}
			Q.ramp = r
			f._quays = Q
			f.services = []                                          # (its own steps are away)
			f._walk_frame = -1
			for k in 201:
				var d := (k - 100) * 0.01
				var got := f.walk_y(head + o * d)
				least = minf(least, got - (Ramps.height(r, d) if turn == 0 else y))
				sunk += 1 if got < (Ramps.height(r, d) if turn == 0 else y) - 0.02 else 0
			f.services = [s]
			# the quay's edge further off and askew: a wedge of bare ground between the two, which the ramp's sill goes over
			for skew: float in [-0.35, 0.0, 0.35]:
				var into := o.rotated(skew)
				var e2 := into.orthogonal()
				var h2 := head + o * 0.5
				var W2 := {"poly": PackedVector2Array([h2 - e2 * 30.0, h2 + e2 * 30.0, h2 + e2 * 30.0 + into * 20.0, h2 - e2 * 30.0 + into * 20.0]), "solid": [], "sea": PackedVector2Array()}
				var r2 := Ramps._fit([h2, into, y], turn, 1.9, 6.0, y - 1.2, W2)
				if not r2.has("o"):
					continue
				Ramps.join(r2, f.paved_y)
				var far := 0.0
				for q: Vector2 in r2.get("sill", PackedVector2Array()):
					far = maxf(far, q.x)
				open_ += 1 if far > 0.12 else 0
				sills += 1
				r2["kind"] = "slope"
				r2["was"] = {"kind": "stairs"}
				Q.ramp = r2
				f._quays = Q
				f.services = []
				f._walk_frame = -1
				for i2 in 17:
					var side2 := e2 * (i2 - 8) * 0.12
					for k in 151:
						var got := f.walk_y(h2 + side2 - into * k * 0.01)
						wedge = minf(wedge, got - y)
						sunk2 += 1 if got < y - 0.02 else 0
				f.services = [s]
	ok("wedges between a ramp and a piazza tried", sills >= 100 and open_ >= 60, "%d, %d of them wider than a hand" % [sills, open_])
	ok("nobody sinks between a ramp and a piazza that lies askew to it", sunk2 == 0, "%d places, by %.2f m at most" % [sunk2, -wedge])
	ok("many heads round a piazza tried", tried >= 40, str(tried))
	ok("nobody sinks at the head of a ramp", sunk == 0, "%d places of %d, by %.2f m at most" % [sunk, tried * 201, -least])
	# a ramp down from the level stone way to a lane: past its head one walks on the ramp, and not on the round end of the way that reaches over it
	for turn: int in [0, 1, -1]:
		var W3 := paving(40, 12)
		var r3 := Ramps._fit([Vector2(20, 0), Vector2(0, 1), 30.0], turn, 1.9, 6.0, 28.8, W3)
		var line := RampJoin.even(PackedVector2Array([Vector2(20, 0.05), Vector2(20, -4)]), 0.3)
		var ys := PackedFloat32Array()
		ys.resize(line.size())
		ys.fill(29.95)
		r3.merge({"kind": "slope", "was": {"kind": "way"}, "stone_way": {"line": line, "ys": ys, "steps": 0, "long": 4.05, "half": 1.21}})
		Q.ramp = r3
		f._quays = Q
		f.services = []
		f._walk_frame = -1
		var off := 0.0
		for i in 9:
			for k in 31:
				var p := Ramps._line(r3, k * 0.05) - (r3.f as Vector2) * (0.3 + i * 0.2)
				off = maxf(off, absf(f.walk_y(p) - Ramps.height(r3, k * 0.05)))
		ok("a ramp from a stone way, turn %d: feet on its stones, from its head on" % turn, off < 0.02, "%.2f m off" % off)
		var low := INF
		for k in 100:
			low = minf(low, f.walk_y(Vector2(20, -k * 0.01)))
		ok("a ramp from a stone way, turn %d: level up to its head" % turn, low > 29.98, "%.2f" % low)
	f._quays = null
	f.free()
	Levelling.pads = []
	Levelling.pads_new()
	PlotField.hill = hill
	PlotField.land = land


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
	# what lies no higher than the quay is nothing to come down from (a piazzetta on the paving)
	W = paving(30, 12)
	r = Ramps.find([top(15, -0.2), top(14, 0.1)], 0.0, W)
	ok("no head that stands over the paving: refused, in words", not r.has("o") and str(r.why).begins_with("No room for a ramp here"), str(r))
	r = Ramps.find([top(15, -0.2), top(14)], 0.0, W)
	sound("one low head and one high", r, W)
	ok("one low head and one high: from the high one", r.has("o") and is_equal_approx(r.y, 1.0))
	# a bollard: 1.2 m free between it and the ramp, or the ramp goes another way
	for x: float in [13.0, 17.0, 15.0]:
		W = paving(30, 12)
		W["posts"] = [[box(x, 3.0, 0.3), "bollard"]]
		r = Ramps.find([top(15), top(16), top(14), top(17), top(13), top(18), top(12), top(19), top(11)], 0.0, W)
		sound("a bollard at %d" % int(x), r, W)
		if r.has("o"):
			var S := Ramps.shape(r)
			var free := INF
			for q in W.posts[0][0]:
				free = minf(free, Quay.away(S, q))
			ok("a bollard at %d: 1.2 m free between them" % int(x), free > 1.19, "%.2f" % free)
	W = paving(30, 5.0)
	W["posts"] = [[box(12, 3.0, 0.3), "bollard"], [box(4, 3.0, 0.3), "bollard"]]
	r = Ramps.find([top(8)], 0.0, W)
	ok("bollards on both sides: refused, and it says so", str(r.get("why", "")).contains("a mooring bollard is in the way"), str(r.get("why")))
	_heads()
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
			ok("nobody steps on to a ramp from its side", Array(H.links()[3][0]).all(func(j): return j in [2, 4]), str(H.links()[3][0]))
	# nobody goes from the quay straight up on to a ramp's head, three metres over it, or drops off it: they go by its foot
	var H := Households.new()
	H.set_lanes([{"pts": [Vector2(-9, -9), Vector2(-9, 5)], "ys": [4.2, 4.2], "closed": false, "cart": false},
		{"pts": [Vector2(-9, 5), Vector2(0, 5)], "ys": [4.2, 4.2], "closed": false, "cart": false, "only_ends": true, "ramp": PackedByteArray([0])},
		{"pts": [Vector2(0, 5), Vector2(0, 10), Vector2(0, 15), Vector2(0, 20)], "ys": [4.2, 3.2, 2.2, 1.2], "closed": false, "cart": false, "ramp": PackedByteArray([1, 1, 1]), "only_ends": true},
		{"pts": [Vector2(0, 20), Vector2(9, 20)], "ys": [1.2, 1.2], "closed": false, "cart": false}], [])
	var from_quay := H.hooks(Vector2(1, 5.5), 1.2).map(func(h): return H._p[int(h[0])])
	ok("from the quay below nobody steps up on to a ramp's head or its side", not from_quay.is_empty() and from_quay.all(func(q): return q.y > 19.9), str(from_quay))
	ok("from beside its head, at its height, they do", H.hooks(Vector2(0.5, 4.5), 4.2).any(func(h): return H._p[int(h[0])] == Vector2(0, 5)))
	print("Ramps: %d checks, %d failed" % [checks, failed])
	quit(1 if failed else 0)
