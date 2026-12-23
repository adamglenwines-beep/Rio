extends SceneTree
## Tests for stored plots (R1, v1.173): scripts/play.gd `fix_plots` and scripts/plots.gd `fixed`.
## Run from the repo root:  godot --headless --path godot -s tests/fixed_plots_test.gd

const P := preload("res://scripts/play.gd")
const Pl := preload("res://scripts/plots.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func outlines(pl) -> Dictionary:
	var out := {}
	for h in pl.houses:
		if h.has("pid"):
			out[str(h.pid)] = str(h.poly) + str(h.back)
	return out


func _init() -> void:
	P.ready()
	P.reset()
	var pl = Pl.new()
	pl.paths.clear()
	pl.add_path([Vector2(0, 0), Vector2(60, 0)], false)
	pl.generate()
	var plan: Array = pl.houses
	var plots := plan.filter(func(h): return h.kind != "annex")
	ok(plots.size() >= 8, "a straight lane gets plots on both sides (%d)" % plots.size())
	# approve four plots on one side: they are stored, with ids
	var side := plots.filter(func(h): return float(h.side) > 0.0)
	for i in 4:
		P.approved.append(side[i + 1].c)
		P.approved_town.append(0)
	ok(P.fix_plots(plan) == 4 and P.fixed.size() == 4, "four approved plots are stored")
	ok(P.fix_plots(plan) == 0, "and not stored twice")
	ok(P.plot_id(side[1]) == str(side[1].pid) and P.is_approved(side[1]) and not P.is_approved(side[0]), "a stored plot has its own id and is approved; its neighbour is not")
	var id1 := str(side[1].pid)
	P.homes[id1] = 2
	P.home_town[id1] = 0
	var before := outlines(pl)
	# a lane close behind the row, one beside it, the first lane gone: the stored plots do not change
	var back: Vector2 = side[1].back
	var rear := []
	for i in 6:
		rear.append((side[i].c as Vector2) + back * (float(side[i].d) * 0.5 + 2.5))
	for step in ["behind", "beside", "deleted"]:
		if step == "behind":
			pl.add_path(rear, false)
		elif step == "beside":
			pl.add_path([(side[5].b as Vector2) + Vector2(2, 0), (side[5].b as Vector2) + Vector2(2, 0) + back * 25.0], false)
		else:
			pl.remove_path(0)
		pl.fixed = P.fixed_list()
		pl.generate()
		P.fix_plots(pl.houses)
		ok(outlines(pl) == before, "a lane %s: every stored plot keeps its outline and facing" % step)
		ok(P.fixed.size() == 4 and int(P.homes.get(id1, 0)) == 2, "a lane %s: four stored plots, the families still there" % step)
		var clash := 0
		for h in pl.houses:
			if h.has("pid") or h.kind == "annex":
				continue
			for id in P.fixed:
				var small := []
				for q in h.poly:
					small.append((q as Vector2) + ((h.c as Vector2) - q).normalized() * 0.3)
				var a := 0.0
				for piece in Geometry2D.intersect_polygons(PackedVector2Array(small), PackedVector2Array(P.fixed[id].poly)):
					a += Pl._area(Array(piece))
				clash += 1 if a > 0.5 else 0
		ok(clash == 0, "a lane %s: no newly planned plot overlaps a stored one (%d)" % [step, clash])
	# an approval whose plot is gone is dropped; a built plot's approval is put back if something takes it
	P.approved.append(Vector2(500, 500))
	P.approved_town.append(0)
	P.fix_plots(pl.houses)
	ok(P.approved.size() == 4, "an approval lying in no plot is dropped")
	var built: Dictionary = pl.houses.filter(func(h): return h.has("pid") and str(h.pid) == id1)[0]
	P.approved = P.approved.filter(func(a): return not Pl._inside(built.poly, a))
	P.approved_town.resize(P.approved.size())
	P.fix_plots(pl.houses)
	ok(P.fixed.has(id1) and P.is_approved(built) and P.approved.size() == 4, "a built plot stays stored and approved")
	# taking an empty plot's approval back frees it
	var empty: Dictionary = pl.houses.filter(func(h): return h.has("pid") and str(h.pid) != id1)[0]
	P.unapprove(empty)
	ok(P.fixed.size() == 3 and not empty.has("pid") and not P.is_approved(empty), "an empty plot taken back is no longer stored")
	# A7 (v1.344): the paving between plots at a sharp junction is stored with each plot it lies against, comes back once, and goes when one of them goes
	P.reset()
	pl.paths.clear()
	pl.fixed = []
	pl.add_path([Vector2(0, 0), Vector2(70, 0)], false)
	# (B4, v1.351: 14 degrees, not 27 as before. At 27 degrees the backs of the two rows now run on until they meet, and nothing is left there to pave.)
	pl.add_path([Vector2(35, 0), Vector2(35, 0) + Vector2.from_angle(deg_to_rad(14)) * 24.0], false)
	pl.generate()
	ok(pl.strips.size() >= 3, "a sharp junction has paving between its plots (%d strips)" % pl.strips.size())
	var by := {}                                               # strip -> the plots it lies against
	for w in pl.strips:
		by[str(w)] = Pl.strip_by(w, pl.houses).map(func(i): return pl.houses[i])
	ok(by.values().all(func(l): return not l.is_empty()), "every strip belongs to a plot")
	for h in pl.houses:
		if h.kind != "annex" and not P.is_approved(h):
			P.approved.append(h.c)
			P.approved_town.append(0)
	var laid: Array = pl.strips.map(func(w): return str(w))
	P.fix_plots(pl.houses, pl.strips)
	var kept := {}
	for id in P.fixed:
		for w in P.fixed[id].paving:
			kept[str(w)] = true
	ok(laid.all(func(k): return kept.has(k)), "with all plots approved every strip is stored (%d of %d)" % [kept.size(), laid.size()])
	for round in 2:
		pl.fixed = P.fixed_list()
		pl.generate()
		var again: Array = pl.wedges.map(func(w): return str(w))
		ok(laid.all(func(k): return again.count(k) == 1), "planned again, each strip is there once (%s)" % ["first time", "second time"][round])
	var pair := {}
	for k in by:
		if by[k].size() >= 2:
			pair = {"key": k, "gone": by[k][0], "stays": by[k][1]}
			break
	ok(not pair.is_empty(), "a strip lies between two plots")
	if not pair.is_empty():
		var at: Vector2 = pair.gone.c
		var gone: Dictionary = pl.houses.filter(func(h): return h.has("pid") and (h.c as Vector2).distance_to(at) < 0.1)[0]
		P.unapprove(gone)
		var left := 0
		for id in P.fixed:
			for w in P.fixed[id].paving:
				left += int(str(w) == pair.key)
		ok(left == 0, "one of the two taken back: the paving between them is gone")
	var over: Array = pl.wedges[0]
	var spot: Vector2 = ((over[0] as Vector2) + over[1] + over[2] + over[3]) * 0.25
	pl.add_path([spot + Vector2(-9, -9), spot + Vector2(9, 9)], false)
	pl.fixed = P.fixed_list()
	pl.generate()
	ok(pl.wedges.all(func(w): return str(w) != str(over)), "stored paving that a new lane covers is not laid")
	# off: as before v1.173
	P.reset()
	P.fix_on = false
	P.approved.append(side[1].c)
	ok(P.fix_plots(plan) == 0 and P.fixed.is_empty(), "with storing off nothing is stored")
	P.fix_on = true
	P.reset()
	print("Stored plot tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
