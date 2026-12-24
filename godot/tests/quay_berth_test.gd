extends SceneTree
## Q3 (stone and quay run): boats at a quay by the harbour master's rules, on made-up water that is shallow at one end of the quay
## and deep at the other: gozzi nose in, a tartana and a leudo alongside, each only where the water is deep enough.
## D3: the same on curved edges, round a cape and in a bay: gozzi square to the edge, a big boat only where it is straight enough.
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
	for r: float in [34.0, 13.0, -34.0, -14.0]:
		_curved(r)
	print("Quay berth tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


## D3: a quay whose edge is part of a circle: r > 0 round a cape (the land inside it), r < 0 in a bay (the land outside it).
func _curved(r: float) -> void:
	var side := signf(r)
	var R := absf(r)
	var name := "%s of %.0f m" % ["a cape" if side > 0.0 else "a bay", R]
	var clicks := []
	for k in 4:
		clicks.append(Vector2(R, 0).rotated((k - 1.5) * minf(10.0 / R, 0.62)))
	var E := Quay.line(clicks, [true, true, true])
	ok(E.turns.is_empty(), "%s: one curve" % name)
	var outline: Array = E.pts.duplicate()
	for i in range(E.pts.size() - 1, -1, -1):                  # 8 m deep
		outline.append((E.pts[i] as Vector2) * (R - 8.0 * side) / R)
	var ring := PackedVector2Array(outline)
	var depth := func(p: Vector2) -> float:
		return -1.2 if Geometry2D.is_point_in_polygon(p, ring) or (p.length() - R) * side < -0.05 else 4.0
	var solids := Quay.parts(outline).map(func(q): return HarbourMaster.solid(q))
	var runs := Quay.runs(outline, E.pts, 3.0, E.turns)
	ok(runs.size() == 1 and (runs[0].out as Vector2).dot(Vector2(side, 0)) > 0.99, "%s: one run, its sea on the right side" % name)
	var W := {"hosts": [{"id": "quay@t:0", "town": 0, "line": runs[0], "sides": [runs[0].side]}], "ramps": [], "solids": solids, "depth": depth, "beach": func(_t): return [], "buoys": func(_t, _b): return []}
	var many := [boat("t", "tartana")]
	for i in 12:
		many.append(boat("g%d" % i, "gozzo"))
	var out := HarbourMaster.allot(many, W)
	ok(HarbourMaster.clashes(out).is_empty(), "%s: no two boats overlap" % name)
	ok(out.size() >= 4, "%s: boats lie at it (%d)" % [name, out.size()])
	var stray: float = Quay.beside(runs[0], float(runs[0].len) * 0.5, Mooring._boat("t", "tartana", 0, Vector2.ZERO, Vector2.ZERO).ln)[3]
	ok(out.has("t") == (stray <= float(Quay.cfg.berths.straight)), "%s: over a tartana's length it strays %.2f m from straight: %s" % [name, stray, "it lies there" if out.has("t") else "it does not"])
	for k in out:
		var sp: Dictionary = out[k]
		ok(not solids.any(func(o): return Plots._overlap(sp.poly, o.p)), "%s: %s does not touch the quay" % [name, k])
		var foot: Vector2 = sp.foot
		var off := (sp.at as Vector2).distance_to(foot)
		var sea := foot.normalized() * side
		var head := Vector2(sin(sp.yaw), cos(sp.yaw))
		ok(Geometry2D.is_point_in_polygon(sp.land, ring), "%s: %s: its catch comes up on the quay" % [name, k])
		if k.begins_with("g"):
			ok(absf(foot.length() - R) < 0.1 and head.dot(-sea) > cos(deg_to_rad(float(HarbourMaster.cfg.gozzo.turn) + 1.0)) and ((sp.at as Vector2) - foot).normalized().dot(sea) > 0.998, "%s: %s lies nose in, square to the edge" % [name, k])
		else:
			ok(absf(head.dot(sea)) < 0.05 and off < float(Mooring._boat(k, "tartana", 0, Vector2.ZERO, Vector2.ZERO).bm) * 0.5 + 1.5, "%s: %s lies along it, close in (%.1f m)" % [name, k, off])
			for t in sp.tie:
				ok(absf((foot + (t[1] as Vector2)).length() - R) < 0.15, "%s: its ropes are made fast at the edge" % name)
		for w in sp.get("way", []):
			ok(float(depth.call(w)) > 0.0, "%s: %s sets off over water" % [name, k])
