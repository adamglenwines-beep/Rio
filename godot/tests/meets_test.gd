extends SceneTree
## KA3 (27 Dec 2026): the record of where lanes, piazzas and quays meet (scripts/meets.gd), and the lanes' heights that fit there
## (scripts/lane_heights.gd). On made-up flat ground: a lane against a piazza and a quay at 90, 50 and 20 degrees, level with it and 0.1, 0.4 and 1.2 m
## off; three things in one place; both sides say the same; a brush of 4 m and a side touch of 8 m; the same again after a second look; a house keeps its floor.
##   godot --headless --path . -s tests/meets_test.gd

const Meets := preload("res://scripts/meets.gd")
var checks := 0
var fails := 0
var f: PlotField


## A town whose piazzas keep the outline they are given (the game makes a corner where a lane comes in).
class Still extends PlotField:
	func _shape_piazzas() -> void:
		plots.joins = {}


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func box(mid: Vector2, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([mid + Vector2(-w, -h) * 0.5, mid + Vector2(w, -h) * 0.5, mid + Vector2(w, h) * 0.5, mid + Vector2(-w, h) * 0.5])


func town(lanes: Array, things: Array) -> void:
	f.plots.clear()
	f.services = things
	Towns.shapes = {}
	Towns.set_radii(f.services)
	for s in things:
		if s.has("piazza_poly"):
			Towns.set_shape(s.at, s.piazza_poly)
	for L in lanes:
		f.plots.add_path(L, false, false)
	f.plots.generate()
	Levelling.pads = []
	for s in things:
		if s.has("pad_y"):
			Levelling.pads.append(f.pad_of(s.at, s.pad_y))
	Levelling.pads_new()
	f.quays_changed()
	f._walk_n = -1
	f._lane_heights()


func piazza(y: float) -> Dictionary:
	var rim := box(Vector2(0, 60), 26, 14)
	return {"kind": "fountain", "at": Vector2(0, 60), "piazza_r": 9.0, "piazza_poly": rim, "pad_y": y, "town": 0}


func quay(y: float) -> Dictionary:
	var p := box(Vector2(0, 60), 26, 14)
	return {"kind": "quay", "at": Vector2(0, 60), "poly": Array(p), "pts": [p[2], p[3]], "y_deck": y, "far": 16.0, "area": Quay.size(p), "dir": Vector2(0, 1), "town": 0}


## The steepest piece of a lane before it reaches a piazza or a quay.
func slope(li: int) -> float:
	var on := f.meets().inside(li)
	var pts: PackedVector2Array = f.plots.lines[li].pts
	var worst := 0.0
	for i in pts.size() - 1:
		if on[i] >= 0 or on[i + 1] >= 0:
			continue
		worst = maxf(worst, absf(f.lane_ys[li][i + 1] - f.lane_ys[li][i]) / pts[i].distance_to(pts[i + 1]))
	return worst


func _init() -> void:
	Households.ready()
	Growth.ready()
	Towns.ready()
	Levelling.ready()
	LaneStone.ready()
	Quay.ready()
	Meets.ready()
	PlotField.hill = true
	PlotField.land = "made"
	f = Still.new()
	for kind in ["piazza", "quay"]:
		for angle: float in [90.0, 50.0, 20.0]:
			for dh: float in [0.0, 0.1, 0.4, 1.2, -0.4, -1.2]:
				var name := "%s, %d degrees, %.1f m %s" % [kind, angle, absf(dh), "over the lane" if dh >= 0.0 else "under it"]
				var s: Dictionary = piazza(dh) if kind == "piazza" else quay(dh)
				var edge := 53.0 - (float(Levelling.cfg.margin) if kind == "piazza" else 0.0)
				var way := Vector2.from_angle(deg_to_rad(angle))
				var at := Vector2(0, edge)
				if kind == "piazza" and dh > 0.9:
					s["lane_entries"] = [[0.0, 53.0, 0.0, -1.0, 0, 1]]
				town([[at - way * 24.0, at - way * 12.0, at + way * (1.6 / sin(deg_to_rad(angle)))]], [s])
				var M: Meets = f.meets()
				var n := M.number(s.at)
				var li := M.number(0)
				var G := M.gates_of(n).filter(func(g): return g.b == li)
				ok(G.size() == 1, "%s: the lane comes in at one place (%d)" % [name, G.size()])
				if G.is_empty():
					continue
				var g: Dictionary = G[0]
				var wide := (g.posts[0] as Vector2).distance_to(g.posts[1])
				ok(wide > 2.7 and wide < 4.95, "%s: it opens %.2f m" % [name, wide])
				ok((g.at as Vector2).distance_to(at) < 0.3, "%s: where the lane's middle crosses the edge (%s)" % [name, str(g.at)])
				ok(absf(g.slant - angle) < 4.0, "%s: seen at %.0f degrees" % [name, g.slant])
				if absf(dh) <= 0.6:
					ok(g.how == "level" and absf(M.lane_y(g.a) - g.yb[0]) < 0.02, "%s: level (%s, %.2f and %.2f)" % [name, g.how, g.ya[0], g.yb[0]])
					ok(slope(0) < 0.2, "%s: no steps come of it (%.2f)" % [name, slope(0)])
				else:
					ok(slope(0) <= 0.51 or kind == "quay", "%s: the lane is never steeper than 1 in 2 (%.2f)" % [name, slope(0)])
				if absf(dh) <= 0.6:                                    # both sides say the same all along the opening
					for k in range(1, 10):
						var p: Vector2 = (g.posts[0] as Vector2).lerp(g.posts[1], k / 10.0)
						var a := M.code_at(n, p, g.way)
						var b := M.code_at(li, p, -(g.way as Vector2))
						ok(a[0] == Meets.OPEN and a[1] == li and b[0] == Meets.OPEN and b[1] == n, "%s: open from both sides at %.1f (%s, %s)" % [name, k / 10.0, str(a), str(b)])
				elif kind == "piazza" and dh > 0.0:
					var F := M.flights_of().filter(func(x): return x.kind == "piazza steps")
					ok(F.size() == 1, "%s: one flight" % name)
					ok(M.code_at(n, g.at, g.way)[0] == Meets.HEAD, "%s: it begins at the edge" % name)
				var ring: PackedVector2Array = M.surf[n].ring
				var C := M.cut(n, ring, true)
				ok(C[0].size() == C[1].size() and C[0].size() == C[2].size(), "%s: a code for each piece" % name)
				var open := 0.0
				for i in C[1].size():
					if C[1][i] == Meets.OPEN or C[1][i] == Meets.HEAD:
						open += (C[0][i] as Vector2).distance_to(C[0][(i + 1) % C[0].size()])
				if absf(dh) <= 0.6:
					ok(absf(open - wide) < float(Meets.cfg.scrap) or angle < 30.0, "%s: its edge is open for %.2f m of %.2f" % [name, open, wide])
				var key := M.edge_key(n)
				var ys: Array = f.lane_ys.duplicate(true)
				f._lane_ys_key = 0
				f._lane_heights()
				ok(f.lane_ys == ys and f.meets().edge_key(n) == key, "%s: a second look changes nothing" % name)
				f.plots.remove_path(0)
				f.plots.generate()
				f._lane_heights()
				ok(f.meets().edge_key(f.meets().number(s.at)) != key, "%s: without the lane its edge is another" % name)
	_three()
	_beside()
	_side_lane()
	_short()
	_over_steps()
	_floor()
	print("%d checks, %d failed" % [checks, fails])
	f.free()
	quit(1 if fails > 0 else 0)


## Two lanes that come in side by side, and one more: one opening.
func _three() -> void:
	town([[Vector2(-6, 30), Vector2(-1.5, 46), Vector2(-1.5, 54.5)], [Vector2(9, 30), Vector2(1.6, 46), Vector2(1.6, 54.5)], [Vector2(10, 34), Vector2(10, 54.5)]], [piazza(0.0)])
	var M: Meets = f.meets()
	var n := M.number(Vector2(0, 60))
	var G := M.gates_of(n)
	ok(G.size() == 3, "three lanes come in (%d)" % G.size())
	var groups := {}
	for g in G:
		groups[g.group] = true
	ok(groups.size() == 2, "two of them through one opening (%d openings)" % groups.size())
	ok(M.blocks(n).size() == 4, "two corners for each opening (%d)" % M.blocks(n).size())
	var C := M.cut(n, M.surf[n].ring, true)
	var runs := 0
	for i in C[1].size():
		runs += int(C[1][i] == Meets.OPEN and C[1][i - 1] != Meets.OPEN)
	ok(runs == 2, "and no stones stand between those two (%d open stretches)" % runs)


## A lane that runs along a piazza 1.2 m higher than the ground.
func _beside() -> void:
	var edge := 52.0
	for long: float in [4.0, 8.0]:
		var in_ := edge + 0.0 - f.plots.half_w + 0.5                # its edge reaches 0.5 m on to the piazza there
		var off := in_ - 5.0
		var a := -long * 0.5
		town([[Vector2(-30, off), Vector2(a - 6.0, off), Vector2(a - 0.2, in_), Vector2(-a + 0.2, in_), Vector2(-a + 6.0, off), Vector2(30, off)]], [piazza(1.2)])
		var top := 0.0
		for i in f.lane_ys[0].size():
			if absf(f.plots.lines[0].pts[i].x) < 8.0:
				top = maxf(top, f.lane_ys[0][i])
		if long < 6.0:
			ok(top < 0.35, "a brush of about %d m leaves the lane at its own height (%.2f)" % [long, top])
		else:
			ok(top > 1.15, "a touch of about %d m along its side lifts it (%.2f)" % [long, top])
		var M: Meets = f.meets()
		var n := M.number(Vector2(0, 60))
		var codes := {}
		for c in M.cut(n, M.surf[n].ring, true)[1]:
			codes[c] = true
		var mine: Array = M.edges(M.number(0)).map(func(E): return Array(E[1]))
		if long < 6.0:
			ok(codes.has(Meets.MINE) and mine.any(func(c): return c.has(Meets.THEIRS)), "the piazza's wall stands there, not the lane's (%s, %s)" % [str(codes.keys()), str(mine)])
		else:
			ok(codes.has(Meets.OPEN), "nothing stands between them (%s)" % str(codes.keys()))


## A lane that ends on another one that climbs: flush at both corners.
func _side_lane() -> void:
	town([[Vector2(-55, 60), Vector2(-10, 60)], [Vector2(-38, 90), Vector2(-38, 60)]], [])
	var M: Meets = f.meets()
	var g: Array = M.gates_of(M.number(0)).filter(func(x): return x.b == M.number(1))
	ok(g.size() == 1, "a side lane comes in once")
	ok(slope(0) > 0.05, "the main lane climbs (%.2f)" % slope(0))
	if not g.is_empty():
		for t in 2:
			ok(absf(g[0].ya[t] - g[0].yb[t]) < 0.03, "flush at corner %d (%.3f)" % [t, g[0].ya[t] - g[0].yb[t]])


## A lane of a few metres between a lane and a quay that lies a little lower: flush with both.
func _short() -> void:
	town([[Vector2(-20, 48.5), Vector2(20, 48.5)], [Vector2(3, 48.5), Vector2(3, 54.0)]], [quay(-0.35)])
	var M: Meets = f.meets()
	var on_lane: Array = M.gates_of(M.number(0)).filter(func(x): return x.b == M.number(1))
	var on_quay: Array = M.gates_of(M.number(Vector2(0, 60))).filter(func(x): return x.b == M.number(1))
	ok(on_lane.size() == 1 and on_quay.size() == 1, "a short lane joins both (%d, %d)" % [on_lane.size(), on_quay.size()])
	for g in on_lane + on_quay:
		ok(absf(absf(g.ya[0] - g.yb[0]) - (float(Meets.cfg.quay_floor) if g in on_quay else 0.0)) < 0.06 and absf(absf(g.ya[1] - g.yb[1]) - (float(Meets.cfg.quay_floor) if g in on_quay else 0.0)) < 0.06, "it is flush there (%.2f, %.2f)" % [g.ya[0], g.yb[0]])
	ok(absf(f.lane_ys[1][-1] + 0.35 + float(Meets.cfg.quay_floor)) < 0.01, "and lies on the quay's floor at its end (%.2f)" % f.lane_ys[1][-1])


## A house approved now keeps the floor it was given; one approved before is worked out as ever.
func _floor() -> void:
	town([[Vector2(-30, 60), Vector2(30, 60)]], [])
	Play.reset()
	var h := {"kind": "strip", "a": Vector2(-4, 61.5), "b": Vector2(4, 61.5), "m": Vector2(0, 61.5), "c": Vector2(0, 66), "r": 7.0, "back": Vector2(0, 1), "yaw": 0.0, "path": 0,
		"poly": [Vector2(-4, 61.5), Vector2(4, 61.5), Vector2(4, 70), Vector2(-4, 70)]}
	Play.approved = [h.c]
	Play.approved_town = [0]
	var plan := [h]
	Play.fix_plots(plan)
	ok(Play.fixed.size() == 1 and (Play.fixed.values()[0] as Dictionary).has("by_lane"), "an approved plot is stored as one whose floor comes from the lane as it lies now")
	f.plots.houses = plan
	f._floors()
	var y: float = h.floor_y
	ok(is_equal_approx(float(Play.fixed.values()[0].floor.gives.floor_y), y), "its floor is kept (N9)")
	for by: float in [-0.5, 1.0]:                              # (first lower than it was, then higher: with a family in it, else N9 lifts it so that its door is not buried)
		if by > 0.0:
			Play.homes[PlotField.house_id(h)] = 1
		for i in f.lane_ys[0].size():
			f.lane_ys[0][i] += by
		f._floors()
		ok(h.floor_y == y, "the lane changes by %.1f, its floor does not" % by)
	h.erase("by_lane")
	Play.fixed.values()[0].erase("by_lane")
	Play.fixed.values()[0].erase("floor")
	f._floors()
	ok(absf(h.floor_y - y) < 0.0001, "one from before stands by the old sum")
	Play.reset()


## O1: two lanes end on each other where a third one comes by and goes down in steps: their floor leaves its steps open, wherever it would lie over them.
func _over_steps() -> void:
	town([[Vector2(-20, 0), Vector2(-8, 0), Vector2(0, 0)], [Vector2(20, 0), Vector2(8, 0), Vector2(0, 0)], [Vector2(-1.2, -10), Vector2(-0.2, -5), Vector2(0, 0), Vector2(0.4, 5), Vector2(1, 12)]], [])
	ok((f.meets().steps_under(0) + f.meets().steps_under(1)).is_empty(), "all level: nothing is left open")
	var z: PackedVector2Array = f.plots.lines[2].pts
	for i in z.size():                                         # (the ground here is flat: the third one's steps are made by hand)
		f.lane_ys[2][i] = 0.0 if z[i].y < 0.3 else -0.5 * (z[i].y - 0.3)
	var M: Meets = f.meets()
	var under := M.steps_under(0) + M.steps_under(1)
	ok(under.size() > 0, "both that end there know the steps under them (%d)" % under.size())
	ok(under.all(func(c): return int(c[3].steps) == 2 and float(c[3].y) < 0.05), "and they are the third one's, going down")
	ok(M.steps_under(2).is_empty(), "the one that passes has none under it")
	town([[Vector2(-20, 0), Vector2(-8, 0), Vector2(0, 0)], [Vector2(20, 1), Vector2(8, 0.4), Vector2(0, 0)]], [])      # nearly in line: the crack between their two ends is closed, by one of them
	M = f.meets()
	ok(M.tail(0, true).is_empty() and M.crack(0, true).size() == 3 and M.crack(1, true).is_empty(), "two lanes nearly in line: one of them closes the crack")
