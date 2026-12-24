extends SceneTree
## P1: on foot from the boat (scripts/foot_ways.gd). A piece of the home island's real shore with a lane behind it, a dock, a pier that leaves it, a
## dockhouse at its end, a pier of its own, a quay, a boat ramp, a breakwall and a store house. Thirty boats are given their places; from every one the
## crew steps out beside its own boat and walks to the store house: over the planks, never deeper than the limit, never over a deck's side or
## through the dockhouse, and what the walk counts is what is walked.
##   godot --headless --path godot -s tests/foot_ways_test.gd
var n := 0
var bad := 0
var f: PlotField
var lines := []
var houses := []


func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)


## Does a step from a to b cross a deck's side or end, or a dockhouse? (Worked out here, not asked of the rule.)
func crosses(a: Vector2, b: Vector2) -> String:
	for L in lines:
		var S := Piers.shapes(L)
		for e in [[S[0][0], S[0][3]], [S[0][1], S[0][2]], [S[1][0], S[0][3]], [S[0][2], S[1][1]], [S[1][0], S[1][3]], [S[1][1], S[1][2]], [S[1][2], S[1][3]]]:
			var x = Geometry2D.segment_intersects_segment(a, b, e[0], e[1])
			if x != null and ((x as Vector2) - (L.at as Vector2)).dot(L.dir) > 0.3 and not lines.any(func(o): return o != L and Piers.dist(o, x) < 0.35):
				return "a rail at %s" % str(x)
	for h in houses:
		if Geometry2D.is_point_in_polygon(b, h):
			return "the dockhouse at %s" % str(b)
	return ""


func deep(p: Vector2) -> float:
	if lines.any(func(L): return Piers.dist(L, p) < 0.15):
		return 0.0
	for s in f.services:
		if str(s.kind) == "quay" and Quay.away(s.poly, p) < 0.2:
			return 0.0
		if str(s.kind) == "slipway":
			var o := (p - (s.at as Vector2))
			if absf(o.dot((s.dir as Vector2).orthogonal())) < 1.8 and o.dot(s.dir) > -4.0 and o.dot(s.dir) < 5.2:
				return 0.0
	return maxf(0.0, -PlotField.height_raw(p.x, p.y))


## Walk it in steps of 20 cm: [how deep at most, what it goes through, its length].
func walk(p: PackedVector2Array) -> Array:
	var most := 0.0
	var through := ""
	var long := 0.0
	for i in range(1, p.size()):
		var d := p[i].distance_to(p[i - 1])
		long += d
		if through == "":
			through = crosses(p[i - 1], p[i])
		for k in range(0, ceili(d / 0.2) + 1):
			most = maxf(most, deep(p[i - 1].lerp(p[i], minf(1.0, k * 0.2 / maxf(d, 0.01)))))
	return [most, through, long]


func shore(from: Vector2, to: Vector2) -> Vector2:              # where a line from the land meets the sea
	for k in 400:
		var p := from.lerp(to, k / 400.0)
		if PlotField.height_raw(p.x, p.y) < 0.0:
			return p
	return to


func _init() -> void:
	Households.ready()
	Towns.ready()
	Levelling.ready()
	LaneStone.ready()
	Trades.ready()
	Routes.ready()
	Boatyard.ready()
	FootWays.ready()
	HarbourMaster.ready()
	Piers.ready()
	PlotField.hill = true
	PlotField.land = "island"
	ok(Island.ready(), "the island is there")
	f = PlotField.new()
	var at := Vector2(85.87926, -73.0135)
	var d := Vector2(0.581635, -0.81345)
	var side := Vector2(0.81345, 0.581635)
	var back := at - d * 12.0
	f.plots.clear()
	f.plots.add_path([back - side * 42.0, back - side * 20.0, back, back + side * 9.0], false)
	f.plots.generate()
	var ramp := shore(back - side * 14.0, back - side * 14.0 + d * 40.0)
	var own := shore(back - side * 27.0, back - side * 27.0 + d * 40.0)
	f.services = [
		{"kind": "dock", "at": at, "dir": d, "town": 0},
		{"kind": "pier", "at": Vector2(91.74113, -79.14851), "dir": side, "n": 6, "from": "pier", "town": 0},
		{"kind": "pier", "at": own, "dir": d, "n": 5, "from": "shore", "town": 0},
		{"kind": "dockhouse", "at": at + d * 16.8, "dir": d, "level": 1, "on": "pier", "town": 0},
		{"kind": "slipway", "at": ramp, "dir": d, "town": 0},
		{"kind": "store_house", "at": back - d * 7.0, "town": 0}]
	Towns.set_radii(f.services)
	for s in f.services:
		if str(s.kind) in ["dock", "pier"]:
			lines.append(Piers.line_of(s, PlotField.dock_length() - Piers.head()))
		if str(s.kind) == "dockhouse":
			houses.append(PackedVector2Array(PlotField.dockhouse_rect(s, -0.1, 0.4)))
	var store: Vector2 = back - d * 7.0
	f.walk_map()
	var ft := f.feet()

	# ---- the decks in the map
	for L in lines:
		var tip: Vector2 = (L.at as Vector2) + (L.dir as Vector2) * (float(L.len) - 1.0)
		var w := walk(f.track_way(tip, store))
		ok(w[0] <= float(FootWays.cfg.deepest), "from the end of the deck at %s nobody wades: %.2f m" % [str((L.at as Vector2).round()), w[0]])
		ok(w[1] == "", "nor goes through %s" % w[1])
		ok(w[2] < 90.0, "and it is no long way round: %.0f m" % w[2])
		var on := Piers.line_of({"kind": "pier", "at": L.at, "dir": L.dir, "n": 1}, 0.0)
		ok(absf(f.walk_y((L.at as Vector2) + (L.dir as Vector2) * 4.0) - float(PlotField.harbour_cfg().deck_above_water) - 0.05) < 0.02 and on.len > 0.0, "they stand on its planks")
		ok(f.walk_y(tip + (L.dir as Vector2) * 3.0) < 1.0, "but not beyond its end")
	ok(not ft.gaps().is_empty(), "the way from a pier's foot opens the lane's low wall")
	ok(ft.gaps().any(func(q): return f.plots.nearest_sample((q[2] + q[3]) * 0.5)[2] < f.plots.half_w), "there where it comes on to the lane")

	# ---- a place for each kind of boat, and out of it
	var M := f.moorings()
	M._solids = M._solid_things()
	var W := M.world()
	var fleet := []
	for i in 34:
		fleet.append(Mooring._boat("g%d" % i, "gozzo", 0, back, store, INF, i == 0))
	var spots := HarbourMaster.allot(fleet, W)
	for i in 3:                                                 # and big ones, alongside, as if the gozzi were out
		fleet.append(Mooring._boat("t%d" % i, "tartana", 0, back, store))
	spots.merge(HarbourMaster.allot(fleet.slice(-3), W))
	var kinds := {}
	for b in fleet:
		if not spots.has(b.key):
			continue
		var sp: Dictionary = spots[b.key]
		var out := ft.step_out(sp, b)
		var e: Array = kinds.get_or_add(str(sp.how), [0, 0.0, 0])
		e[0] += 1
		var hull := PackedVector2Array(HarbourMaster.hull(sp.at, Vector2(sin(sp.yaw), cos(sp.yaw)), b.ln, b.bm)) if sp.how != "ramp" else PackedVector2Array(HarbourMaster.hull((sp.at as Vector2) + d * 3.0, d, b.ln, b.bm))
		var near := INF
		for i in 4:
			near = minf(near, Geometry2D.get_closest_point_to_segment(out, hull[i - 1], hull[i]).distance_to(out))
		if sp.how != "buoy":
			ok(near < 2.0, "%s (%s): they step out beside their own boat, %.1f m from it" % [b.key, sp.how, near])
			ok(sp.how == "ramp" or not Geometry2D.is_point_in_polygon(out, hull), "%s (%s): and not into its hull" % [b.key, sp.how])
		ok(deep(out) <= 0.05, "%s (%s): where it is dry" % [b.key, sp.how])
		var way := f.track_way(out, store)
		var w := walk(way)
		ok(w[0] <= float(FootWays.cfg.deepest) + 0.02, "%s (%s): nobody wades: %.2f m deep" % [b.key, sp.how, w[0]])
		ok(w[1] == "", "%s (%s): through %s" % [b.key, sp.how, w[1]])
		var back_way := walk(f.track_way(store, out))
		ok(back_way[0] <= float(FootWays.cfg.deepest) + 0.02 and back_way[1] == "", "%s (%s): nor on the way back to the boat" % [b.key, sp.how])
		ok(way[0].distance_to(out) < 0.05 and w[2] < 220.0, "%s (%s): from there to the store house, %.0f m" % [b.key, sp.how, w[2]])
		if w[0] > 0.42:
			print("  ", b.key, " ", sp.how, " ", out, " ", way, " ", f.households.hooks(out, f.households.y_of(out)).map(func(h): return [f.households._p[h[0]], h.slice(1)]))
		e[1] = maxf(e[1], w[0])
		e[2] = maxi(e[2], int(w[2]))
	print("Foot ways: places: ", kinds)
	for k in ["ramp", "deck", "beach", "buoy"]:
		ok(kinds.has(k), "there is a boat of this kind to try: " + k)

	# ---- over open ground, and where there is no dry way
	var a := at + side * 9.0 - d * 1.5
	var b2 := at - side * 9.0 - d * 1.5
	ok(not ft.dry(at + side * 4.0 + d * 6.0, at - side * 4.0 + d * 6.0), "nobody goes under a dock and out on the other side")
	var r := walk(ft.across(a, b2))
	ok(r[0] <= 0.42 and r[1] == "", "along the beach they go round a dock's foot: %.2f m, %s" % [r[0], r[1]])
	ft.no_way = {}
	var sea := ft.across(at + d * 60.0 + side * 40.0, store)
	ok(sea.size() == 2 and ft.no_way.size() == 1, "a trip with no dry way is kept, and written down")
	ok(ft.dry(Vector2(60, -30), Vector2(64, -34)), "far from the sea every way is dry")

	_quay()
	print("Foot ways: %d checks, %d failed" % [n, bad])
	f.free()
	quit(1 if bad > 0 else 0)


## The same at a quay with a pier from its edge, a breakwall and a boatyard: boats lie at the quay, never at a breakwall or on a boatyard's slip.
func _quay() -> void:
	Quay.ready()
	Breakwall.ready()
	f.plots.clear()
	f.plots.add_path([Vector2(86, -58), Vector2(93, -46), Vector2(95, -28), Vector2(92, -8), Vector2(92, 12), Vector2(90, 40)], false)
	f.plots.generate()
	f.plots.houses = []
	var store := Vector2(84, 14)
	f.services = [{"kind": "store_house", "at": store, "town": 0}]
	Towns.set_radii(f.services)
	f.walk_map()
	var Q := f.quays()
	var mid := Vector2(105, 20)
	var P := {}
	for out in [2.0, 3.0, 1.0, 4.0, 5.0]:                       # as near the shore as the rule lets it
		for z in [[6.0, 24.0], [10.0, 28.0], [2.0, 20.0], [14.0, 32.0], [-14.0, 4.0]]:
			if P.is_empty() or str(P.why) != "":
				P = Quay.plan([shore(Vector2(92, z[0]), Vector2(130, z[0])) + Vector2(out, 0), shore(Vector2(92, z[1]), Vector2(130, z[1])) + Vector2(out, 0)], Q.deck(), Q.world(mid, 60.0))
	ok(str(P.get("why", "?")) == "", "a quay stands on this shore: " + str(P.get("why")))
	var fr := Q.front(P.poly, P.pts, P.turns)
	f.services.append({"kind": "quay", "at": fr[0], "y": 0.0, "y_deck": Q.deck(), "dir": fr[1], "pts": P.pts, "turns": P.turns, "poly": P.poly, "far": 30.0, "area": P.area, "town": 0, "level": 1})
	var wall := shore(Vector2(90, -40), Vector2(130, -44))
	f.services.append({"kind": "breakwall", "at": wall, "y": 0.0, "pts": [wall, wall + Vector2(14, -2), wall + Vector2(26, 2)], "town": 0, "level": 1})
	var yard := shore(Vector2(90, -20), Vector2(130, -20))
	f.services.append({"kind": "boatyard", "at": yard - Vector2(6, 0), "dir": Vector2(1, 0), "town": 0})
	lines = []
	houses = []
	f.quays_changed()
	f.walk_map()
	var M := f.moorings()
	M._solids = M._solid_things()
	var W := M.world()
	ok(not W.hosts.any(func(h): return Breakwall.shapes(f.services[2].pts, 1.0).any(func(q): return Geometry2D.is_point_in_polygon(h.line.at, PackedVector2Array(q)))), "no boat is given a place at a breakwall")
	var fleet := []
	for i in 7:
		fleet.append(Mooring._boat("q%d" % i, "gozzo" if i < 6 else "tartana", 0, Vector2(95, 8), store))
	var spots := HarbourMaster.allot(fleet, W)
	var at_quay := 0
	for b in fleet:
		if not spots.has(b.key):
			continue
		var sp: Dictionary = spots[b.key]
		ok((sp.at as Vector2).distance_to(wall + Vector2(14, -2)) > 6.0, "%s does not lie at the breakwall" % b.key)
		if sp.how != "deck":
			continue
		at_quay += 1
		var out := f.feet().step_out(sp, b)
		ok(Quay.away(P.poly, out) < 0.1 and out.distance_to(sp.at) < float(b.ln) * 0.5 + 3.0, "%s: they step out on to the quay beside their boat" % b.key)
		var way := f.track_way(out, store)
		var w := walk(way)
		ok(w[0] <= float(FootWays.cfg.deepest), "%s: nobody wades from the quay: %.2f m" % [b.key, w[0]])
		ok(w[2] < 120.0, "%s: and it is no long way: %.0f m" % [b.key, w[2]])
	ok(at_quay >= 5, "most lie at the quay (%d)" % at_quay)
	var end: Vector2 = wall + Vector2(26, 2)
	var e := walk(f.track_way(end, store))
	var wet := 0.0
	var line := f.track_way(end, store)
	for i in range(1, line.size()):
		for k in 20:
			var p := line[i - 1].lerp(line[i], k / 20.0)
			if not Breakwall.shapes(f.services[2].pts, 0.15).any(func(q): return Geometry2D.is_point_in_polygon(p, PackedVector2Array(q))):
				wet = maxf(wet, deep(p))
	ok(wet <= float(FootWays.cfg.deepest) and e[2] > 20.0, "from the end of the breakwall they walk along it, %.2f m deep" % wet)
	print("Foot ways: at the quay: %d boats of %d" % [at_quay, spots.size()])
