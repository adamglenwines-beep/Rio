extends SceneTree
## Plan G1: changing suggested plots by hand (scripts/plot_edit.gd, with plots.gd and play.gd).
##   godot --headless --path . -s tests/plot_edit_test.gd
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

func others(pl, skip: Array) -> Array:
	var out := []
	for h in pl.houses:
		var mine := false
		for s in skip:
			mine = mine or (h.c as Vector2).distance_to(s.c) < 0.01
		if not mine:
			out.append(h.poly)
	return out

func why(pl, h: Dictionary, poly: Array, skip: Array = []) -> String:
	var w := E.limits_why(poly)
	if w != "":
		return w
	return E.clash_why(poly, pl.lane_dist, pl.half_w, pl.keep_out, others(pl, [h] + skip))

func by_pid(pl, id: String) -> Dictionary:
	for h in pl.houses:
		if str(h.get("pid", "")) == id:
			return h
	return {}

func free_at(pl, at: Vector2) -> bool:
	for h in pl.houses:
		if not h.has("bare") and Pl._inside(h.poly, at):
			return false
	return true

func _init() -> void:
	P.ready()
	P.reset()
	E.ready()
	E.reset()
	var C: Dictionary = E.cfg
	var PC: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/plots.json"))
	ok(float(C.width_min) == float(PC.house.width_min) and float(C.width_max) == float(PC.house.width_max) and float(C.depth_min) == float(PC.house.depth_min) and float(C.side_min) == float(PC.house.back_min) and float(C.depth_max) == float(PC.blocks.probe_max) and float(C.corner_min) == float(PC.fill.sharp), "the hand-made limits are their own numbers, set equal to the planner's")
	# the limits on an outline
	var sq := [Vector2(0, 0), Vector2(6, 0), Vector2(6, 7), Vector2(0, 7)]
	ok(E.limits_why(sq) == "", "a 6 by 7 m plot is fine")
	ok(E.limits_why([Vector2(0, 0), Vector2(3.5, 0), Vector2(3.5, 7), Vector2(0, 7)]).begins_with("too narrow"), "3.5 m wide is too narrow")
	ok(E.limits_why([Vector2(0, 0), Vector2(10, 0), Vector2(10, 7), Vector2(0, 7)]).begins_with("too wide: 10.0 m, the most is 9.6"), "10 m wide is too wide, and the words say the limit")
	ok(E.limits_why([Vector2(0, 0), Vector2(6, 0), Vector2(6, 3), Vector2(0, 3)]).begins_with("too shallow"), "3 m deep is too shallow")
	ok(E.limits_why([Vector2(0, 0), Vector2(6, 0), Vector2(6, 30), Vector2(0, 30)]).begins_with("too deep"), "30 m deep is too deep")
	ok(E.limits_why([Vector2(0, 0), Vector2(6, 0), Vector2(2, 2), Vector2(0, 7)]) != "", "a dent is refused")
	ok(E.limits_why([Vector2(0, 0), Vector2(6, 0), Vector2(0, 7), Vector2(6, 7)]) != "", "an outline that crosses itself is refused")
	ok(E.limits_why([Vector2(0, 0), Vector2(6, 0), Vector2(6, 7), Vector2(5, 7)]).contains("too short"), "a wall of 1 m is too short")
	ok(E.limits_why([Vector2(0, 0), Vector2(8, 0), Vector2(8, 4.3), Vector2(1.6, 4.3)]) == "", "a leaning side is allowed")
	ok(E.limits_why([Vector2(0, 0), Vector2(8, 0), Vector2(8, 2.5), Vector2(7.2, 5.0)]).contains("too sharp"), "a corner sharper than 35 degrees is refused")
	# a lane with suggested plots
	var pl = Pl.new()
	pl.paths.clear()
	pl.add_path([Vector2(0, 0), Vector2(80, 0)], false)
	plan(pl)
	var side: Array = pl.houses.filter(func(h): return h.kind != "annex" and float(h.side) > 0.0 and (h.poly as Array).size() == 4)
	side.sort_custom(func(x, y): return (x.c as Vector2).x < (y.c as Vector2).x)
	ok(side.size() >= 8, "a straight lane gets plots along one side (%d)" % side.size())
	# 1. reshape: pull a back corner out
	var h: Dictionary = side[2]
	var first: Array = (h.poly as Array).duplicate()
	var poly := E.moved(h, 2, (h.poly[2] as Vector2) + (h.back as Vector2) * 2.0)
	ok(why(pl, h, poly) == "", "a back corner pulled 2 m out is a legal shape (%s)" % why(pl, h, poly))
	ok(why(pl, h, E.moved(h, 1, (h.poly[1] as Vector2) + (h.dir as Vector2) * 3.0)) == "it would cross another plot" or why(pl, h, E.moved(h, 1, (h.poly[1] as Vector2) + (h.dir as Vector2) * 3.0)).begins_with("too wide"), "a front corner pushed into the neighbour is refused")
	ok(why(pl, h, E.moved(h, 0, (h.poly[0] as Vector2) - (h.back as Vector2) * 3.0)) != "", "a front corner pushed over the lane is refused (%s)" % why(pl, h, E.moved(h, 0, (h.poly[0] as Vector2) - (h.back as Vector2) * 3.0)))
	ok(why(pl, h, [first[0] + h.back * 9.0, first[1] + h.back * 9.0, first[2] + h.back * 9.0, first[3] + h.back * 9.0]) == "its front would have no lane to put a door on" or why(pl, h, [first[0] + h.back * 9.0, first[1] + h.back * 9.0, first[2] + h.back * 9.0, first[3] + h.back * 9.0]) == "it would cross another plot", "a shape with no lane at its front is refused")
	E.snapshot()
	var id := E.keep_shape(h, poly)
	plan(pl)
	var hp := by_pid(pl, id)
	ok(not hp.is_empty() and str(hp.poly) == str(poly) and bool(hp.hand), "the planner hands the hand-made shape back as it is")
	ok(hp.has("local") and hp.has("faces") and hp.has("key"), "and works out its house (footprint, faces) like any plot")
	ok(not P.is_approved(hp), "it is not approved by being changed")
	var clear := true
	for o in pl.houses:
		if str(o.get("pid", "")) != id and Pl._overlap(hp.poly.map(func(q): return (q as Vector2) + ((hp.c as Vector2) - q).normalized() * 0.2), o.poly):
			clear = false
	ok(clear, "no suggested plot overlaps it")
	# changed again: the same id
	var poly2 := E.moved(hp, 3, (hp.poly[3] as Vector2) + (hp.back as Vector2) * 1.0)
	E.snapshot()
	ok(E.keep_shape(hp, poly2) == id and E.hand.size() == 1, "changed again, it is still the one plot")
	plan(pl)
	# 2. merge
	var qa := {"poly": [Vector2(0, 0), Vector2(4.5, 0), Vector2(4.5, 7), Vector2(0, 7)], "a": Vector2(0, 0), "b": Vector2(4.5, 0), "dir": Vector2(1, 0), "back": Vector2(0, 1), "kind": "strip"}
	var qb := {"poly": [Vector2(4.5, 0), Vector2(9, 0), Vector2(9, 7), Vector2(4.5, 7)], "a": Vector2(4.5, 0), "b": Vector2(9, 0), "dir": Vector2(1, 0), "back": Vector2(0, 1), "kind": "strip"}
	var qc := {"poly": [Vector2(9, 0), Vector2(13.5, 0), Vector2(13.5, 7), Vector2(9, 7)], "a": Vector2(9, 0), "b": Vector2(13.5, 0), "dir": Vector2(1, 0), "back": Vector2(0, 1), "kind": "strip"}
	var mp := E.merge_plan([qb, qa])
	ok(str(mp.why) == "" and mp.poly == [Vector2(0, 0), Vector2(9, 0), Vector2(9, 7), Vector2(0, 7)], "two neighbours of 4.5 m merge into one of 9 m, whichever was picked first")
	ok(str(E.merge_plan([qa, qb, qc]).why).begins_with("too wide: 13.5"), "three of them are refused: too wide")
	ok(str(E.merge_plan([qa, qc]).why) == C.words.merge_apart, "two that are not side by side are refused")
	ok(str(E.merge_plan([qa]).why) == C.words.merge_one, "one plot alone cannot be merged")
	var five := qb.duplicate(true)
	five.poly = [Vector2(4.5, 0), Vector2(9, 0), Vector2(9, 7), Vector2(7, 8), Vector2(4.5, 7)]
	ok(str(E.merge_plan([qa, five]).why) == C.words.merge_shape, "a five-cornered plot is not merged")
	# in the plan: two real neighbours are too wide together; narrowed by hand they merge
	side = pl.houses.filter(func(x): return x.kind != "annex" and float(x.side) > 0.0 and (x.poly as Array).size() == 4 and not x.has("pid"))
	side.sort_custom(func(x, y): return (x.c as Vector2).x < (y.c as Vector2).x)
	var m1: Dictionary = side[4]
	var m2: Dictionary = side[5]
	ok((m1.poly[1] as Vector2).distance_to(m2.poly[0]) < 0.1, "(two suggested neighbours share a wall)")
	ok(str(E.merge_plan([m1, m2]).why).begins_with("too wide"), "two of the planner's own plots are too wide together (%.1f m)" % (float(m1.w) + float(m2.w)))
	var cut1: float = float(m1.w) - 4.4
	var cut2: float = float(m2.w) - 4.4
	var p1 := [m1.poly[0] + m1.dir * cut1, m1.poly[1], m1.poly[2], m1.poly[3] + m1.dir * cut1]
	var p2 := [m2.poly[0], m2.poly[1] - m2.dir * cut2, m2.poly[2] - m2.dir * cut2, m2.poly[3]]
	ok(why(pl, m1, p1) == "" and why(pl, m2, p2) == "", "each narrowed to 4.4 m is legal (%s / %s)" % [why(pl, m1, p1), why(pl, m2, p2)])
	E.snapshot()
	var i1 := E.keep_shape(m1, p1)
	E.snapshot()
	var i2 := E.keep_shape(m2, p2)
	plan(pl)
	var before_merge := E.undo.size()
	mp = E.merge_plan([by_pid(pl, i2), by_pid(pl, i1)])
	ok(str(mp.why) == "", "the two narrowed neighbours can be merged (%s)" % str(mp.why))
	ok(E.clash_why(mp.poly, pl.lane_dist, pl.half_w, pl.keep_out, others(pl, [by_pid(pl, i1), by_pid(pl, i2)])) == "", "and the joined plot crosses nothing")
	E.snapshot()
	var im := E.keep_merged(mp.order, mp.poly)
	plan(pl)
	ok(by_pid(pl, i1).is_empty() and by_pid(pl, i2).is_empty() and not by_pid(pl, im).is_empty(), "after the merge there is one plot where there were two")
	ok(absf(float(by_pid(pl, im).w) - 8.8) < 0.05, "it is 8.8 m wide (%.2f)" % float(by_pid(pl, im).w))
	# 3. delete: the ground stays bare
	side = pl.houses.filter(func(x): return x.kind != "annex" and float(x.side) > 0.0 and (x.poly as Array).size() == 4 and not x.has("pid"))
	side.sort_custom(func(x, y): return (x.c as Vector2).x < (y.c as Vector2).x)
	var gone: Dictionary = side[-2]
	var spot: Vector2 = gone.c
	E.snapshot()
	ok(E.keep_bare([gone]) == 1 and E.bare.size() == 1, "a deleted plot is kept as bare ground")
	plan(pl)
	ok(free_at(pl, spot), "the planner suggests no plot on that ground")
	ok(E.bare_at(spot) != "" and E.bare_at(spot + Vector2(0, 200)) == "", "a click finds the bare piece")
	# a lane nearby, a rent day's plan, a save and a load: the same shapes
	var shapes := str(by_pid(pl, id).poly) + str(by_pid(pl, im).poly)
	pl.add_path([Vector2(30, 30), Vector2(70, 30)], false)
	plan(pl)
	ok(str(by_pid(pl, id).poly) + str(by_pid(pl, im).poly) == shapes and free_at(pl, spot), "a lane drawn nearby changes none of it")
	plan(pl)
	ok(str(by_pid(pl, id).poly) + str(by_pid(pl, im).poly) == shapes and free_at(pl, spot), "planned again (a rent day): the same")
	var saved: String = var_to_str(E.to_save())
	var hand_n := E.hand.size()
	var steps_kept: Array = E.undo
	E.reset()
	ok(E.hand.is_empty() and E.bare.is_empty(), "(reset empties it)")
	E.from_save(str_to_var(saved))
	E.undo = steps_kept
	plan(pl)
	ok(E.hand.size() == hand_n and str(by_pid(pl, id).poly) + str(by_pid(pl, im).poly) == shapes and free_at(pl, spot), "saved and loaded: the same shapes and the same bare ground")
	# 4. undo, one step at a time
	E.snapshot()
	var bid := E.bare_at(spot)
	ok(E.give_back(bid) and E.bare.is_empty(), "'suggest plots here again' gives the ground back")
	plan(pl)
	ok(not free_at(pl, spot), "and the planner suggests a plot there again")
	ok(E.undo_step(), "undo")
	plan(pl)
	ok(free_at(pl, spot), "undo: the ground is bare again")
	# 5. approve a hand-made plot: it becomes a stored plot under its own id
	var ap := by_pid(pl, im)
	P.approved.append(ap.c)
	P.approved_town.append(0)
	ok(P.fix_plots(pl.houses) == 1 and P.fixed.has(im), "an approved hand-made plot is stored")
	ok(not bool(P.fixed[im].get("hand", false)) and str(P.fixed[im].poly) == str(mp.poly), "in the shape it was given")
	E.fixed_extra(P.fixed)
	ok(not E.hand.has(im) and E.hand.has(id), "and is the game's own from then on; the other stays a suggestion")
	ok(not P.fixed.has(E.bare_at(spot)) and not P.is_approved(by_pid(pl, id)), "bare ground and an unapproved shape are not stored")
	plan(pl)
	var dup := 0
	for o in pl.houses:
		if str(o.get("pid", "")) == im:
			dup += 1
	ok(dup == 1 and P.is_approved(by_pid(pl, im)), "planned again, it is there once and approved")
	ok(P.fix_plots(pl.houses) == 0 and by_pid(pl, id).has("pid"), "the unapproved hand-made plot keeps its id through the stored-plots step")
	# 6. a new lane that cuts a hand-made plot gives it back to the planner
	var cutp := by_pid(pl, id)
	pl.add_path([(cutp.c as Vector2) + Vector2(-0.5, -1), (cutp.c as Vector2) + Vector2(0.5, 30)], false)
	plan(pl)
	ok(E.drop_cut(pl.lane_dist, pl.half_w) == 1 and not E.hand.has(id), "a lane through a hand-made plot gives it back to the planner")
	# 7. undo back to nothing
	var steps := 0
	while E.undo_step():
		steps += 1
	ok(steps >= 5 and E.hand.is_empty() and E.bare.is_empty(), "undo steps back, one change at a time, to what the planner first suggested (%d steps)" % steps)
	ok(not E.undo_step(), "then there is nothing to undo")
	# a wedge (where a lane runs into another at a slant) can be dragged to a legal shape too
	E.reset()
	P.reset()
	var pw = Pl.new()
	pw.paths.clear()
	pw.add_path([Vector2(0, 0), Vector2(80, 0)], false)
	pw.add_path([Vector2(22, 18), Vector2(40, 0)], false)
	plan(pw)
	var wedges: Array = pw.houses.filter(func(x): return str(x.kind) == "wedge")
	ok(wedges.size() >= 1, "a lane that runs into another at a slant gets a wedge plot (%d)" % wedges.size())
	if wedges.size() >= 1:
		var wd: Dictionary = wedges[0]
		var found := -1
		var to := Vector2.ZERO
		for i in (wd.poly as Array).size():
			for mv in [(wd.back as Vector2) * 1.5, (wd.back as Vector2) * 0.8, (wd.dir as Vector2) * 1.0, (wd.dir as Vector2) * -1.0, (wd.back as Vector2) * -0.8]:
				if found < 0 and why(pw, wd, E.moved(wd, i, (wd.poly[i] as Vector2) + mv)) == "":
					found = i
					to = (wd.poly[i] as Vector2) + mv
		ok(found >= 0, "one of its %d corners can be dragged to a legal shape (as suggested it is: %s)" % [(wd.poly as Array).size(), E.limits_why(wd.poly) if E.limits_why(wd.poly) != "" else "within the limits"])
		if found >= 0:
			var wid := E.keep_shape(wd, E.moved(wd, found, to))
			plan(pw)
			var wk := by_pid(pw, wid)
			ok(not wk.is_empty() and (wk.poly as Array).size() == (wd.poly as Array).size() and (wk.poly[found] as Vector2).distance_to(to) < 0.01 and wk.has("local"), "the planner keeps the dragged wedge and works out its house")
	# picking
	E.toggle_pick("a")
	E.toggle_pick("b")
	E.toggle_pick("a")
	ok(E.picked == ["b"], "a click adds to the pick; a click on a picked plot drops it")
	ok(E.clear_pick() and E.picked.is_empty() and not E.clear_pick(), "Esc clears the pick")
	E.off = true
	ok(not E.on(), "--noplotedit switches the tool off")
	E.off = false
	print("%d checks, %d failed" % [n, bad])
	quit(1 if bad else 0)
