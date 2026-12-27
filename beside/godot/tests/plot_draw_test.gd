extends SceneTree
## Plot drawing (scripts/plot_draw.gd): what undo and redo may take away and bring back (A1, v1.340).
## The same faults played with the real mouse and keys: tests/qa/stories.gd.
## Run from the repo root:  godot --headless --path godot -s tests/plot_draw_test.gd

const P := preload("res://scripts/play.gd")
const Pl := preload("res://scripts/plots.gd")
const D := preload("res://scripts/plot_draw.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


## A zone along one side of a straight lane, filled as the game fills one. Returns its id.
func zone(pl, x0: float, x1: float) -> int:
	var poly := PackedVector2Array([Vector2(x0, 1.0), Vector2(x1, 1.0), Vector2(x1, 14.0), Vector2(x0, 14.0)])
	var zid := D.add_zone([], {"poly": poly, "holes": [], "at": Vector2((x0 + x1) * 0.5, 8.0)}, 0)
	pl.zone_only = true
	pl.zone_slack = 0.3
	pl.zones = [{"poly": poly, "holes": [], "face": {}}]
	pl.fixed = P.fixed_list() + D.fixed_extra(P.fixed)
	D.zones[zid]["planning"] = true
	pl.generate()
	D.zones[zid].erase("planning")
	for h in pl.houses:
		if h.has("pid") or h.kind == "annex":
			continue
		var c: Dictionary = h.duplicate(true)
		var pid := D.new_pid(zid)
		c["pid"] = pid
		c["zone"] = zid
		c["hand"] = true
		c["annexes"] = []
		D.zones[zid].houses[pid] = c
	D.zones[zid]["had"] = true
	return zid


## The hammer: these planned houses become the game's stored, approved plots.
func approve(pids: Array) -> void:
	D.snapshot(pids)
	var list := D.all_houses()
	for h in list:
		if str(h.pid) in pids:
			P.approved.append(h.c)
			P.approved_town.append(0)
	P.fix_plots(list.map(func(h): return h.duplicate(true)))
	D.fixed_extra(P.fixed)


func planned() -> Array:
	D.fixed_extra(P.fixed)
	var out := D.all_houses().map(func(h): return str(h.pid))
	out.sort()
	return out


func _init() -> void:
	P.ready()
	P.reset()
	D.ready()
	D.reset()
	var pl = Pl.new()
	pl.paths.clear()
	pl.add_path([Vector2(0, 0), Vector2(80, 0)], false)
	pl.generate()
	D.snapshot()                                              # the tick: before it there was no zone
	var z1 := zone(pl, 5.0, 45.0)
	var ids: Array = (D.zones[z1].houses as Dictionary).keys()
	ok(ids.size() >= 5, "a zone 40 m along a lane gets a row of houses (%d)" % ids.size())
	var shapes := {}
	for id in ids:
		shapes[id] = D.zones[z1].houses[id].poly
	approve(ids)
	ok(P.fixed.size() == ids.size() and planned().is_empty(), "the hammer stores them all")

	# families in two of them, a cottage that came by itself, and one plot approved with another tool
	for id in [ids[1], ids[2]]:
		P.homes[id] = 1
		P.home_town[id] = 0
	var cot: Dictionary = (P.fixed[ids[0]] as Dictionary).duplicate(true)
	cot["pid"] = "cot:1"
	cot["poly"] = [Vector2(60, 20), Vector2(68, 20), Vector2(68, 28), Vector2(60, 28)]
	cot["c"] = Vector2(64, 24)
	P.fixed["cot:1"] = cot
	P.approved.append(cot.c)
	P.approved_town.append(0)
	ok(D.undo_step(), "undo of the hammer")
	ok(P.fixed.has(ids[1]) and P.fixed.has(ids[2]), "homes with families stay")
	ok(P.fixed.has("cot:1"), "so does a cottage nobody drew, though no family lives in it yet")
	ok(P.fixed.size() == 3 and P.approved.size() == 3, "the empty ones are taken back (%d stored, %d approvals)" % [P.fixed.size(), P.approved.size()])
	ok(planned().size() == ids.size() - 2, "and are planned again")
	ok(int(D.last.stay) == 2 and int(D.last.took) == ids.size() - 2, "and it is counted")
	ok(D.told() == "Undone. 2 homes have families, so they stay.", "it says so: '%s'" % D.told())
	ok(D.redo_step(), "redo of the hammer")
	ok(P.fixed.size() == ids.size() + 1 and planned().is_empty() and P.approved.size() == ids.size() + 1, "redo approves the same ones again")
	for id in ids:
		ok(P.fixed.has(id) and P.fixed[id].poly == shapes[id], "%s stands where it was planned" % id)
	ok(D.told(true) == "Done again.", "it says '%s'" % D.told(true))

	# everybody has moved in: nothing is taken back, and it says that
	for id in ids:
		P.homes[id] = 1
		P.home_town[id] = 0
	D.undo_step()
	ok(P.fixed.size() == ids.size() + 1 and planned().is_empty(), "with a family in every house nothing goes")
	ok(D.told() == "Nothing taken back. %d homes have families, so they stay." % ids.size(), "it says '%s'" % D.told())
	D.undo_step()                                             # the tick itself
	ok(P.fixed.size() == ids.size() + 1 and D.zones.is_empty(), "undo of the tick leaves the homes too")
	var z2 := zone(pl, 46.0, 78.0)
	ok(z2 != z1, "a new zone never takes the number of one whose homes stayed")
	ok(planned().size() >= 3, "so its houses are not mistaken for them (%d planned)" % planned().size())

	# a house comes back only where its ground is free
	var two: Array = (D.zones[z2].houses as Dictionary).keys()
	D.snapshot()
	for id in two.duplicate():
		D.drop_house(D.zones[z2], id)
	planned()
	ok(D.zones.is_empty(), "every house binned: the zone goes")
	D.undo_step(func(h, _knew): return str(h.pid) != str(two[0]))
	ok(planned().size() == two.size() - 1 and not str(two[0]) in planned(), "undo leaves out the one whose ground is taken")
	ok(D.told() == "Undone. 1 house does not come back: something else has its ground now.", "it says '%s'" % D.told())
	var left := planned()
	approve(left)
	D.undo_step()
	D.redo_step(func(h, _knew): return str(h.pid) != str(left[0]))
	ok(not P.fixed.has(left[0]) and P.fixed.has(left[1]), "redo does not build into something that stands there now")
	ok(D.told(true).begins_with("Done again. 1 house does not come back"), "it says '%s'" % D.told(true))

	# an added piece and a strip of paving go on their own when something else has their ground; the house stays
	P.reset()
	D.reset()
	D.snapshot()
	var z3 := zone(pl, 5.0, 45.0)
	var h0: Dictionary = D.zones[z3].houses.values()[0]
	var piece := [h0.poly[2], h0.poly[3], (h0.poly[3] as Vector2) + Vector2(0, 3), (h0.poly[2] as Vector2) + Vector2(0, 3)]
	h0["annexes"] = [{"kind": "annex", "of_pid": h0.pid, "poly": piece, "c": Pl._centre(piece), "r": 4.0}]
	D.zones[z3]["wedges"] = [[Vector2(20, 1), Vector2(21, 1), Vector2(21, 8), Vector2(20, 8)], [Vector2(30, 1), Vector2(31, 1), Vector2(31, 8), Vector2(30, 8)]]
	var had := planned().size()
	D.snapshot()
	D.drop_house(D.zones[z3], str(h0.pid))
	D.undo_step(func(x, _knew): return str(x.get("kind", "")) != "annex" and not (x.poly as Array).has(Vector2(20, 1)))
	ok(planned().size() == had, "every house is back")
	ok((D.zones[z3].houses[h0.pid].annexes as Array).is_empty(), "the piece whose ground is taken is not")
	ok((D.zones[z3].wedges as Array).size() == 1, "nor is the paving that a lane runs over now (%d strips)" % (D.zones[z3].wedges as Array).size())

	# what counts as known: a house planned beside another then may share its wall now
	ids = (D.zones[z3].houses as Dictionary).keys()
	var seen := {}
	D.snapshot()
	D.drop_house(D.zones.values()[0], D.zones.values()[0].houses.keys()[0]) if not D.zones.is_empty() else null
	D.undo_step(func(_h, knew):
		seen.merge(knew)
		return true)
	ok(D.zones.is_empty() or seen.has(ids[0]), "the houses that stood then are known")

	# v1.354 (C1): a shape that carries on a row from the front corner of its last house follows the lane round the bend, as one drawn from the lane does
	var bend := PackedVector2Array()                          # the edge of a lane round a quarter of a circle, 20 m from its middle
	for k in 19:
		bend.append(Vector2.from_angle(deg_to_rad(5.0 * k)) * 20.0)
	var first := PackedVector2Array([bend[2], bend[0], Vector2(28, 0), bend[2] * 1.4])   # a house at each end of it, with its front on that edge
	var last := PackedVector2Array([bend[16], bend[18], Vector2(0, 28), bend[16] * 1.4])
	var edges := [{"r": first, "closed": true, "id": "h0", "kind": "house", "bb": D._bb(first)}, {"r": last, "closed": true, "id": "h1", "kind": "house", "bb": D._bb(last)},
		{"r": bend, "closed": false, "id": "l0+", "kind": "lane", "bb": D._bb(bend)}]
	var from_house := {"p": first[0], "ring": "h0", "s": 0.0}
	var from_lane := {"p": bend[2], "ring": "l0+", "s": 2.0}
	var to_lane := {"p": bend[10], "ring": "l0+", "s": 10.0}
	var to_house := {"p": last[0], "ring": "h1", "s": 0.0}
	ok(D.link(from_lane, to_lane, edges).size() == 9, "from the lane to the lane: along its edge")
	ok(D.link(from_house, to_lane, edges) == D.link(from_lane, to_lane, edges), "from a house's front corner to the lane: the same way (%d points)" % D.link(from_house, to_lane, edges).size())
	var home := D.link(to_lane, from_house, edges)
	home.reverse()
	ok(home == D.link(from_lane, to_lane, edges), "and the other way round")
	ok(D.link(from_house, to_house, edges).size() == 15, "from one house's front corner to another's: along the edge between them (%d points)" % D.link(from_house, to_house, edges).size())
	ok(D.link({"p": first[3], "ring": "h0", "s": 3.0}, to_lane, edges).size() == 2, "from its back corner: straight")
	ok(D.link({"p": first[0], "ring": "", "s": 0.0}, to_lane, edges).size() == 2, "a point with catching off (X): straight")

	P.reset()
	D.reset()
	print("Plot drawing tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
