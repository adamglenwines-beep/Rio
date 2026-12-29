extends SceneTree
## v1.217: where country cottages may stand round a cistern (scripts/cottages.gd).
##   godot --headless --path . -s tests/cottages_test.gd
const C := preload("res://scripts/cottages.gd")
var n := 0
var bad := 0

func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)

func lane() -> PackedVector2Array:
	var p := PackedVector2Array()
	for k in 81:
		p.append(Vector2(-80 + k * 2, 0))
	return p

func _init() -> void:
	C.ready()
	var flat := func(_x: float, _z: float) -> float: return 10.0
	var wet := func(at: Array) -> Array: return at.map(func(_q): return true)
	var tank := [Vector2(-3, 8), Vector2(3, 8), Vector2(3, 14), Vector2(-3, 14)]
	var got := C.plan(Vector2(0, 11), 8, lane(), 1.2, flat, [tank], wet)
	ok(got.size() == 8, "flat ground by a lane: all 8 come up (%d)" % got.size())
	var kinds := {}
	for c in got:
		kinds[c.model] = true
	ok(kinds.size() == 3, "all three models are used (%s)" % str(got.map(func(c): return c.model)))
	var polys := got.map(func(c): return C.rect(c.at, c.yaw, C.yard_of(c)))
	for i in polys.size():
		ok(not Plots._overlap(polys[i], tank), "a yard keeps off the cistern")
		for j in range(i + 1, polys.size()):
			ok(not Plots._overlap(polys[i], polys[j]), "yards keep off each other")
		for q in lane():
			if Plots._inside(polys[i], q):
				ok(false, "a yard keeps off the lane")
				break
	ok(C.plan(Vector2(0, 11), 3, lane(), 1.2, flat, [tank], wet).size() == 3, "never more than there is room for")
	ok(C.plan(Vector2(0, 11), 0, lane(), 1.2, flat, [tank], wet).is_empty(), "a full cistern gets none")
	ok(C.plan(Vector2(0, 11), 8, PackedVector2Array(), 1.2, flat, [], wet).is_empty(), "no lane, no cottage")
	ok(C.plan(Vector2(0, 11), 8, lane(), 1.2, flat, [], func(at): return at.map(func(_q): return false)).is_empty(), "no cistern water, no cottage")
	var from_x := func(at): return at.map(func(q): return q.x > 4.0)   # (a well reaches everything left of here)
	var edge := C.plan(Vector2(0, 11), 8, lane(), 1.2, flat, [], from_x)
	ok(edge.size() > 0 and edge.all(func(c): return C.door_of(c).x > 4.0), "COT2: at the edge of a well's reach every cottage has its front, and not only its middle, outside (%d)" % edge.size())
	ok(edge.all(func(c): return C.door_of(c).distance_to(C.plot(c, 5, 4, 4).m) < 0.01), "and that front is where the walks to its plot begin")
	C.reset()
	var room := C.room_at(Vector2(0, 11), lane(), C._squares(lane()), 1.2, flat, [])
	ok(not room.is_empty() and C.room_at(Vector2(0, 60), lane(), C._squares(lane()), 1.2, flat, []).is_empty(), "room for one near a lane, none far from it")
	var cliff := func(x: float, _z: float) -> float: return 200.0 + x * 1.1
	ok(C.plan(Vector2(0, 11), 8, lane(), 1.2, cliff, [], wet).is_empty(), "ground that is too steep gets none")
	var slope := func(_x: float, z: float) -> float: return 20.0 + z * 0.18
	var on_slope := C.plan(Vector2(0, 11), 8, lane(), 1.2, slope, [], wet)
	ok(on_slope.size() > 0, "a gentle hillside takes some (%d)" % on_slope.size())
	for c in on_slope:
		var g := C.ground(c.at, c.yaw, C.yard_of(c), slope)
		ok(float(c.y) >= float(g[1]) - float(C.cfg.cut_most) - 0.01 and float(c.y) > float(g[0]) and float(g[1]) - float(g[0]) <= float(C.cfg.drop_most), "its yard is dug in no deeper than allowed, the fall within the limit")
	C.removed = [C.plan(Vector2(0, 11), 1, lane(), 1.2, flat, [tank], wet)[0].at]
	var again := C.plan(Vector2(0, 11), 8, lane(), 1.2, flat, [tank], wet)
	ok(again.size() > 0 and C.to_save().removed.size() == 1, "others still come after one was taken away")
	C.reset()
	var h := C.plot(got[0], 5, 4, 4)
	ok(str(h.pid) == "cot:1" and h.has("cottage") and (h.poly as Array).size() == 4 and str(h.kind) == "strip", "the plot it is kept as")
	ok(absf(atan2(-(h.back as Vector2).x, -(h.back as Vector2).y) - wrapf(float(got[0].yaw), -PI, PI)) < 0.01, "the plot faces the way the model does")
	print("cottages: %d checks, %d failed" % [n, bad])
	quit(1 if bad else 0)
