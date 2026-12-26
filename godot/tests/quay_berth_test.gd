extends SceneTree
## Q3 (stone and quay run): boats at a quay by the harbour master's rules, on made-up water that is shallow at one end of the quay
## and deep at the other: gozzi nose in, a tartana and a leudo alongside, each only where the water is deep enough.
##   godot --headless --path . -s tests/quay_berth_test.gd

var fails := 0
var checks := 0
var pts := [Vector2(0, 0), Vector2(40, 0), Vector2(64, 14)]
var poly := [Vector2(0, 0), Vector2(40, 0), Vector2(64, 14), Vector2(58, 24), Vector2(37, 11), Vector2(0, 11)]


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func boat(key: String, kind: String, more := {}) -> Dictionary:
	var b := Mooring._boat(key, kind, 0, Vector2(20, 5), Vector2(20, 5))
	b.merge(more, true)
	return b


func _init() -> void:
	Quay.ready()
	Piers.ready()
	HarbourMaster.ready()
	Routes.ready()
	Boatyard.ready()
	var ring := PackedVector2Array(poly)
	# depth: 0.5 m at the west end, deeper to the east; on the quay it is land
	var slope := [0.5, 0.0]                                   # depth at x = 0, and more per metre east
	var depth := func(p: Vector2) -> float:
		if Geometry2D.is_point_in_polygon(p, ring) or p.y > 11.0 + maxf(0.0, p.x - 37.0) * 0.6:
			return -1.2
		return float(slope[0]) + float(slope[1]) * maxf(0.0, p.x)
	var solids := Quay.parts(poly).map(func(q): return HarbourMaster.solid(q))
	var runs := Quay.runs(poly, pts, 3.0)
	ok(runs.size() == 2, "two straight runs")
	for L in runs:
		var m: Vector2 = (L.at as Vector2) + (L.dir as Vector2) * float(L.len) * 0.5
		ok(not Geometry2D.is_point_in_polygon(m + (L.out as Vector2) * 0.5, ring) and ((Vector2(-L.dir.y, L.dir.x) * float(L.side)) as Vector2).is_equal_approx(L.out), "boats lie on the sea side of each run")
	var hosts := []
	for i in runs.size():
		hosts.append({"id": "quay@t:%d" % i, "town": 0, "line": runs[i], "sides": [runs[i].side]})
	var W := {"hosts": hosts, "ramps": [], "solids": solids, "depth": depth, "beach": func(_t): return [], "buoys": func(_t, _b): return []}
	var need := {"gozzo": float(HarbourMaster.cfg.gozzo.least_depth), "tartana": Routes.depth_need("tartana"), "leudo": Routes.depth_need("leudo")}
	# all shallow: gozzi only
	var out := HarbourMaster.allot([boat("t", "tartana"), boat("l", "leudo"), boat("g", "gozzo")], W)
	ok(out.has("g") and not out.has("t") and not out.has("l"), "in %.1f m a gozzo finds a berth, a tartana and a leudo do not" % slope[0])
	slope.assign([need.tartana + 0.2, 0.0])
	out = HarbourMaster.allot([boat("t", "tartana"), boat("l", "leudo"), boat("g", "gozzo")], W)
	ok(out.has("g") and out.has("t") and not out.has("l"), "in %.1f m a tartana does too, a leudo does not" % slope[0])
	slope.assign([0.2, 0.0])
	ok(HarbourMaster.allot([boat("g", "gozzo")], W).is_empty(), "in 0.2 m not even a gozzo")
	# shallow in the west, deep in the east: everybody, each where it floats
	slope.assign([0.5, (need.leudo + 0.5) / 40.0])
	var many := [boat("l", "leudo"), boat("t", "tartana")]
	for i in 7:
		many.append(boat("g%d" % i, "gozzo"))
	out = HarbourMaster.allot(many, W)
	ok(out.size() == many.size(), "a leudo, a tartana and seven gozzi all find a berth (%d of %d)" % [out.size(), many.size()])
	ok(HarbourMaster.clashes(out).is_empty(), "no two boats overlap")
	for k in out:
		var sp: Dictionary = out[k]
		var b: Dictionary = many.filter(func(x): return x.key == k)[0]
		ok(float(depth.call(sp.at)) >= float(b.need), "%s floats where it lies" % k)
		ok(not solids.any(func(o): return Plots._overlap(sp.poly, o.p)), "%s does not touch the quay" % k)
		ok(not solids.any(func(o): return Plots._overlap(HarbourMaster.strip(sp.at, sp.way[0], float(b.bm), 0.0), o.p)), "%s leaves clear of the quay" % k)
		ok(Geometry2D.is_point_in_polygon(sp.land, ring) and float(sp.along) == 0.0, "%s: its catch comes up on the quay" % k)
		var L: Dictionary = runs[int(str(sp.id.host).right(1))]
		var head := Vector2(sin(sp.yaw), cos(sp.yaw))
		if k.begins_with("g"):
			ok(head.dot(-(L.out as Vector2)) > 0.99, "%s lies nose in" % k)
		else:
			ok(absf(head.dot(L.dir)) > 0.99, "%s lies alongside" % k)
	# a boat keeps its place; when a big boat comes and gozzi have its water, they choose again
	var kept := {}
	for k in out:
		kept[k] = out[k].id
	var again := HarbourMaster.allot(many, W, kept)
	ok(again.keys().all(func(k): return (again[k].at as Vector2).is_equal_approx(out[k].at)), "every boat keeps its place")
	var first := []
	for i in 20:
		first.append(boat("g%d" % i, "gozzo"))
	out = HarbourMaster.allot(first, W)
	kept = {}
	for k in out:
		kept[k] = out[k].id
	out = HarbourMaster.allot([boat("l", "leudo")] + first, W, kept)
	ok(out.has("l"), "a leudo gets its deep berth though gozzi lay there")
	# the harbour's front
	var fr: Array = QuayTool.front(poly, pts)
	ok(Geometry2D.is_point_in_polygon(fr[0], ring) and (fr[1] as Vector2).is_equal_approx(Vector2(0, -1)), "goods come and go behind its longest run")
	print("Quay berth tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
