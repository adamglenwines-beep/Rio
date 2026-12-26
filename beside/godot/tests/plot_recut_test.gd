extends SceneTree
## Plan G2: Fewer plots and More plots (scripts/plot_edit.gd recut_plan / keep_recut, with plots.gd).
##   godot --headless --path . -s tests/plot_recut_test.gd
const P := preload("res://scripts/play.gd")
const Pl := preload("res://scripts/plots.gd")
const E := preload("res://scripts/plot_edit.gd")
var n := 0
var bad := 0

func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)

func plan(pl) -> void:
	pl.fixed = P.fixed_list() + E.fixed_extra(P.fixed)
	pl.generate()

func by_pid(pl, id: String) -> Dictionary:
	for h in pl.houses:
		if str(h.get("pid", "")) == id:
			return h
	return {}

func area(poly: Array) -> float:
	var a := 0.0
	for i in poly.size():
		a += (poly[i] as Vector2).cross(poly[(i + 1) % poly.size()])
	return absf(a) * 0.5

## Runs of side-by-side four-cornered plots, longest first.
func runs(pl) -> Array:
	var all: Array = pl.houses.filter(func(h): return h.kind != "annex" and not h.has("bare") and (h.poly as Array).size() == 4)
	var out := []
	for h0 in all:
		var is_first := true
		for h1 in all:
			if h1 != h0 and E.side_by_side(h1.poly, h0.poly):
				is_first = false
		if not is_first:
			continue
		var run := [h0]
		var grew := true
		while grew:
			grew = false
			for h1 in all:
				if not (h1 in run) and E.side_by_side(run[-1].poly, h1.poly):
					run.append(h1)
					grew = true
					break
		out.append(run)
	out.sort_custom(func(x, y): return x.size() > y.size())
	return out

## The other plots' outlines, without these.
func others(pl, skip: Array) -> Array:
	var out := []
	for h in pl.houses:
		var mine := false
		for s in skip:
			mine = mine or (h.c as Vector2).distance_to(s.c) < 0.01
		if not mine:
			out.append(h.poly)
	return out

## One press: cut `cur` (plots of plan `pl`) into `to` plots. Returns the new plots, or [] with `last_why` set.
var last_why := ""
func press(pl, cur: Array, to: int, label: String) -> Array:
	var W0 := float(E.cfg.width_min)
	var W1 := float(E.cfg.width_max)
	var rp := E.recut_plan(cur, to, pl.lane_dist, pl.half_w)
	last_why = str(rp.why)
	if last_why != "":
		return []
	var oth := others(pl, cur)
	for poly in rp.polys:
		var cw := E.clash_why(poly, pl.lane_dist, pl.half_w, pl.keep_out, oth, false, float(E.cfg.recut_slack))
		if cw != "":
			if OS.has_environment("DBG"):
				print("clash ", label, " poly ", poly)
				for o in oth:
					if Pl._overlap(poly, o):
						print("   with ", o)
				for h in rp.order:
					print("   old ", h.poly)
			last_why = cw
			return []
	var before_area := 0.0
	for h in rp.order:
		before_area += area(h.poly)
	var corners := [rp.order[0].poly[0], rp.order[-1].poly[1], rp.order[-1].poly[2], rp.order[0].poly[3]]
	E.snapshot()
	var ids := E.keep_recut(rp.order, rp.polys)
	plan(pl)
	var now := []
	var after_area := 0.0
	var lo := INF
	var hi := -INF
	var whole := true
	for id in ids:
		var h := by_pid(pl, str(id))
		if h.is_empty() or not h.has("local"):
			whole = false
			continue
		now.append(h)
		after_area += area(h.poly)
		lo = minf(lo, (h.poly[0] as Vector2).distance_to(h.poly[1]))
		hi = maxf(hi, (h.poly[0] as Vector2).distance_to(h.poly[1]))
		whole = whole and E.limits_why(h.poly) == ""
	ok(whole and now.size() == to, "%s: the planner keeps all %d new plots, each inside the limits, with a house worked out" % [label, to])
	if now.size() != to:
		return now
	ok(hi - lo < 0.05 and lo >= W0 - 0.01 and hi <= W1 + 0.01, "%s: the widths are even (%.2f to %.2f m) and inside %.1f to %.1f m" % [label, lo, hi, W0, W1])
	var same: bool = (now[0].poly[0] as Vector2).distance_to(corners[0]) < 0.01 and (now[-1].poly[1] as Vector2).distance_to(corners[1]) < 0.01 and (now[-1].poly[2] as Vector2).distance_to(corners[2]) < 0.01 and (now[0].poly[3] as Vector2).distance_to(corners[3]) < 0.01
	ok(same and absf(after_area - before_area) < before_area * 0.06, "%s: the outer outline is the same (four outer corners in place, land %.1f -> %.1f m2)" % [label, before_area, after_area])
	var joined := true
	for i in now.size() - 1:
		joined = joined and (now[i].poly[1] as Vector2).distance_to(now[i + 1].poly[0]) < 0.01 and (now[i].poly[2] as Vector2).distance_to(now[i + 1].poly[3]) < 0.01
	ok(joined, "%s: neighbours share their walls" % label)
	return now

## A run on plan `pl` that can lose three plots: its first `m` plots, the shortest such.
func pick_run(pl, down: int) -> Array:
	for run in runs(pl):
		for m in range(down + 1, run.size() + 1):
			var part: Array = run.slice(0, m)
			var t := 0.0
			for h in part:
				t += float(h.w)
			if t / float(m - down) <= float(E.cfg.width_max) and t / float(m + 1) >= float(E.cfg.width_min):
				return part
	return []

func drill(pl, label: String) -> void:
	var cur := pick_run(pl, 3)
	ok(cur.size() >= 4, "%s: a run of side-by-side plots that can lose three is found (%d plots)" % [label, cur.size()])
	if cur.size() < 4:
		return
	var start := cur.size()
	var first := []
	for h in cur:
		first.append(str(h.poly))
	var elsewhere := others(pl, cur).size()
	for i in 3:
		cur = press(pl, cur, cur.size() - 1, "%s, fewer %d (%d -> %d)" % [label, i + 1, start - i, start - i - 1])
		if cur.is_empty():
			ok(false, "%s: fewer refused: %s" % [label, last_why])
			return
	cur = press(pl, cur, cur.size() + 1, "%s, more (%d -> %d)" % [label, start - 3, start - 2])
	if cur.is_empty():
		ok(false, "%s: more refused: %s" % [label, last_why])
		return
	# on down to the limit
	var guard := 0
	while guard < 20:
		guard += 1
		var nx := press(pl, cur, cur.size() - 1, "%s, fewer to the limit (%d)" % [label, cur.size() - 1])
		if nx.is_empty():
			break
		cur = nx
	var t := 0.0
	for h in cur:
		t += float(h.w)
	ok(last_why.contains("wide") and (cur.size() == 1 or t / float(cur.size() - 1) > float(E.cfg.width_max)), "%s: Fewer is refused when one fewer would be too wide (%d plots of %.1f m; '%s')" % [label, cur.size(), t / cur.size(), last_why])
	guard = 0
	while guard < 30:
		guard += 1
		var nx := press(pl, cur, cur.size() + 1, "%s, more to the limit (%d)" % [label, cur.size() + 1])
		if nx.is_empty():
			break
		cur = nx
	ok(last_why.contains("the least is") and t / float(cur.size() + 1) < float(E.cfg.width_min), "%s: More is refused when one more would be too narrow (%d plots of %.1f m; '%s')" % [label, cur.size(), t / cur.size(), last_why])
	ok(others(pl, cur).size() == elsewhere, "%s: the plots outside the run are all still there (%d)" % [label, elsewhere])
	# undo all the way
	var steps := 0
	while E.undo_step():
		steps += 1
	plan(pl)
	var back := 0
	for h in pl.houses:
		if str(h.poly) in first:
			back += 1
	ok(E.hand.is_empty() and back == first.size(), "%s: Undo, %d times, brings back the %d plots first suggested" % [label, steps, first.size()])

func _init() -> void:
	P.ready()
	P.reset()
	E.ready()
	E.reset()
	# plain shapes first
	var four := []
	for i in 4:
		var x := 6.0 * i
		four.append({"poly": [Vector2(x, 0), Vector2(x + 6, 0), Vector2(x + 6, 8), Vector2(x, 8)], "a": Vector2(x, 0), "b": Vector2(x + 6, 0), "dir": Vector2(1, 0), "c": Vector2(x + 3, 4), "w": 6.0})
	var r3 := E.recut_plan(four, 3)
	ok(str(r3.why) == "" and r3.polys.size() == 3 and absf(float(r3.each) - 8.0) < 0.001 and (r3.polys[1][0] as Vector2).is_equal_approx(Vector2(8, 0)) and (r3.polys[1][3] as Vector2).is_equal_approx(Vector2(8, 8)), "four 6 m plots cut into three are 8 m each, walls square to the front")
	var r5 := E.recut_plan(four, 5)
	ok(str(r5.why) == "" and r5.polys.size() == 5 and absf(float(r5.each) - 4.8) < 0.001, "and into five, 4.8 m each")
	ok(str(E.recut_plan(four, 2).why).contains("12.0 m wide, the most is 9.6"), "into two is refused: '%s'" % str(E.recut_plan(four, 2).why))
	ok(str(E.recut_plan(four, 7).why).contains("3.4 m wide, the least is 4.0"), "into seven is refused: '%s'" % str(E.recut_plan(four, 7).why))
	ok(str(E.recut_plan([four[0], four[2]], 3).why) == E.say("merge_apart"), "plots that are not side by side are refused")
	ok(str(E.recut_plan([four[0]], 2).why) == E.say("merge_one"), "one plot alone is refused")
	var one := E.recut_plan([four[0], four[1]], 1)
	ok(str(one.why).contains("wide"), "two plots down to one follows the same width limit as Merge")
	# a slanted far end: the walls near it follow the slant instead of crossing it
	var sl := []
	for i in 3:
		var x := 5.0 * i
		sl.append({"poly": [Vector2(x, 0), Vector2(x + 5, 0), Vector2(x + 5 + (1.5 if i == 2 else 0.0), 8), Vector2(x, 8)], "a": Vector2(x, 0), "b": Vector2(x + 5, 0), "dir": Vector2(1, 0), "c": Vector2(x + 2.5, 4), "w": 5.0})
	var rs := E.recut_plan(sl, 2)
	ok(str(rs.why) == "" and rs.polys.size() == 2, "a run with a slanted end wall is cut too (%s)" % str(rs.why))
	# a straight lane, a bent lane and a lane on a slope
	var pl = Pl.new()
	pl.paths.clear()
	pl.add_path([Vector2(0, 0), Vector2(90, 0)], false)
	plan(pl)
	drill(pl, "straight lane")
	E.reset()
	var pb = Pl.new()
	pb.paths.clear()
	pb.add_path([Vector2(0, 0), Vector2(30, 0), Vector2(58, 6), Vector2(84, 18)], false)
	plan(pb)
	drill(pb, "bent lane")
	E.reset()
	var ps = Pl.new()
	ps.paths.clear()
	ps.ground = func(q: Vector2) -> float: return 3.0 + q.x * 0.03 + q.y * 0.05
	ps.add_path([Vector2(0, 0), Vector2(90, 4)], false)
	plan(ps)
	drill(ps, "lane on a slope")
	print("%d checks, %d failed" % [n, bad])
	quit(1 if bad else 0)
