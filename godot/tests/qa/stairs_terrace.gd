extends "res://tests/qa/terrace_height.gd"
## ST2 and TH1 together (29 Dec 2026): the player's own stairs, in every shape, at a terrace whose height is changed: half way through the masons' work, finished, taken back with Ctrl+Z,
## saved and loaded; stairs that are being built or changed just then; and that only one of the two plans is ever open.
##   --play --plotdraw --askplots --qa=res://tests/qa/stairs_terrace.gd [--with=pots,lamp,shrine,arch] [--do=shapes,works,plans,ramp,save] or --do=pics --out=DIR [--nopics]      (save goes last: it loads a game)
## Lines begin with "Tool"; the last says how many were not right.
const Shape := preload("res://scripts/stair_shape.gd")
const Works := preload("res://scripts/step_works.gd")
const AT := [-15.0, 0.0, 15.0]                                # metres along the wall
const SETS := [
	[["left", "narrow", "rail"], ["straight", "normal", "wall"], ["l_left", "normal", "rail"]],
	[["right", "grand", "open"], ["l_right", "grand", "wall"], ["straight", "grand", "open"]],
	[["left", "normal", "open"], ["u_left", "normal", "wall"], ["u_right", "narrow", "open"]],
	[["right", "normal", "wall"], ["u_left", "grand", "rail"], ["l_left", "narrow", "open"]],
	[["spiral_left", "normal", "wall"], ["spiral_right", "narrow", "rail"], ["spiral_right", "grand", "open"]],      # (ST3)
]
var K_ := 0
var told := [0, 0]                                         # what the terrace's plan said of his stairs


func S():
	return f.stairs()


func _stairs_tool() -> void:
	if f.tool != "logistics" or not S().on:
		f.set_tool("logistics")
		await _frames(3)
		await P._in_press("Logistics_stairs")


## A click on the terrace's edge there or a little beside it, the shape picked, the hammer. {} where that shape has no room.
func _put(s: float, sh: Array, stand := true) -> Dictionary:
	for by in [0.0, 1.5, -1.5, 3.0, -3.0]:
		var mk := await _put_at(s + by, sh, stand)
		if not mk.is_empty():
			return mk
	return {}


func _put_at(s: float, sh: Array, stand: bool) -> Dictionary:
	await _stairs_tool()
	var foot := _on(K_, s)
	var q := foot + Terraces.grad(0, foot).normalized() * 0.3
	await P._in_look(q, 30.0)
	S().plan.pick["go"] = sh[0]                                    # (STAIRSHOW1: his own choice: the click opens the shapes)
	await P._in_click(P._in_at(q))
	await _frames(3)
	if not S().plan.open():
		print("Tool: no plan at %s: %s" % [s, f.note])
		return {}
	for w in [["go", sh[0]], ["wide", sh[1]], ["sides", sh[2]], ["go", sh[0]]]:
		S().plan.choose(w[0], w[1])
	for k in QA.arg("with", "").split(",", false):                 # (ST4: --with=pots,lamp,shrine,arch: these on them too)
		if not S().plan.picked("with", k):
			S().plan.choose("with", k)
	var now: Dictionary = S().plan.now.sh
	if [now.go, now.wide, now.sides] != sh:
		print("Tool: no room for %s at %s: %s (%s)" % [sh, s, now, f.note])
		await P._in_key(KEY_ESCAPE)
		return {}
	await P._in_press("Stairs_build")
	await _frames(2)
	var w: Dictionary = Works.list[-1]
	if stand:
		await _stairs_ready()
	return w.m


func _stairs_ready() -> void:
	for w in Works.list:
		w.t0 = HarbourSite.now() - Works.secs() - 0.1
	await _frames(4)
	f.finish_steps()
	await _frames(2)


func _terrace_new(high := 1) -> void:
	K_ = await _begin()
	await P._in_key(KEY_ESCAPE) if T().plans.up else null
	await _drawn(K_, -24.0, 24.0)
	await P._in_press("Terrace_high_%d" % high)
	await P._in_press("Terrace_build")
	await _finish_walls()
	f.finish_steps()
	check(Terraces.walls.size() == 1, "a terrace of %.1f m: %s" % [Terraces.high_of(_stands_()), T().said])
	Works.cfg()["secs"] = 60.0


func _to_height(i: int) -> void:
	await _tool("terrace")
	await _cam(spot, 60, -60, 70)
	if not T().reshape:
		await P._in_press("Terrace_Height")
	await P._in_click(P._in_at(_flat_at_(K_, -7.5)))
	await _frames(4)
	check(T().plans.up, "the terrace is a plan: %s" % T().said)
	await P._in_press("Terrace_high_%d" % i)
	print("Tool: ", T().plans.words())
	var t0 := Time.get_ticks_usec()
	S().if_as(T().plans.look(T().plans.high).plan, _stands_())
	print("Tool: his stairs asked for this height: %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	told = T().plans.look(T().plans.high).get("stairs", [0, 0])
	await P._in_press("Terrace_build")
	await _frames(2)


func _name(mk: Dictionary) -> String:
	var sh: Dictionary = S().shape_of(mk)
	return "%s %s %s" % [sh.go, sh.wide, sh.sides]


## Do they stand as they should: level with the ground behind their head, their foot on the ground, nothing of them left in the air, drawn as they are?
func _held(marks: Array, when: String) -> void:
	await _frames(2)
	var all: Array = S().on_ground()
	var drawn: Dictionary = S()._each
	for mk in marks:
		if not S().Own.made.any(func(o): return is_same(o, mk)):
			print("Tool: %s: %s: gone (%s)" % [when, _name(mk), f.note])
			continue
		var mine := all.filter(func(F): return is_same(F.own, mk))
		if mine.is_empty():
			var E: Dictionary = S().edge_of(mk)
			check(false, "%s: %s: still in the list, but nowhere: %s" % [when, _name(mk), S()._on_land(mk).get("why", "no edge") if not E.is_empty() else "no edge"])
			continue
		var F: Dictionary = mine[0]
		var parts := Shape.parts(F)
		var foot := Shape.foot(F)
		var back: Vector2 = (F.top as Vector2) - (F.edge.way if F.has("edge") else mk.get("out", mk["in"])) * 0.6
		if F.has("land"):
			back = (F.land.at as Vector2) - (F.land.out as Vector2) * 0.6
		var up: float = PlotField.height(back.x, back.y)
		var end: Vector2 = (foot[0] as Vector2) + (foot[1] as Vector2) * 0.3
		if F.has("round"):                                           # (ST3: one leaves the last step in the middle of it, not at the outer edge)
			end = (parts[-1].top as Vector2) + (foot[1] as Vector2) * 0.5
		var low: float = PlotField.height(end.x, end.y)
		var gap := 0.0                                             # from one part to the next
		for i in range(1, parts.size() if not F.has("round") else 1):
			gap = maxf(gap, absf(float(parts[i].y) - float(parts[i - 1].low)))
		var seen := false
		for k in drawn:
			seen = seen or k == hash([F.top, F.way, F.y, F.low, F.n, F.get("land"), F.get("shape"), F.get("arch"), StoneWall.style])
		var steps := 0
		for p in parts:
			steps += int(p.n) if int(p.n) > 1 else 0
		check(absf(up - float(F.y)) < 0.16 and absf(low - float(F.low)) < 0.36 and gap < 0.21 and seen, "%s: %s: %d steps from %.2f down to %.2f; ground behind %.2f, before the foot %.2f, between parts %.2f%s" % [when, _name(mk), F.n, F.y, F.low, up, low, gap, "" if seen else ", NOT DRAWN SO"])
		if QA.arg("with", "") != "":                                # ST4: what stands on them goes with them
			var with_ := str((F.get("shape", {}) as Dictionary).get("with", ""))
			var A: Dictionary = F.get("arch", {})
			var fine: bool = A.is_empty() or absf(float(A.up) - float(F.y) - 0.05) < 0.01 and A.ends.all(func(e): return e.kind == "wall" and float(F.y) + 0.05 >= float(A.ys) or float(e.bot) < float(A.y0) - 0.3)
			check(fine, "%s: %s: on them %s%s" % [when, _name(mk), with_, "" if A.is_empty() else ", the arch from %.2f to %.2f, sides %s" % [A.y0, A.yt, A.ends.map(func(e): return e.kind)]])


func _look_of(marks: Array) -> Array:
	return marks.map(func(mk):
		var l: Array = S().on_ground().filter(func(F): return is_same(F.own, mk))
		return [] if l.is_empty() else [l[0].top, snappedf(l[0].y, 0.01), snappedf(l[0].low, 0.01), l[0].n])


# ---- every shape: up, back, down, back, down and all the way up
func _do_shapes() -> void:
	var tried := 0
	for set_ in (SETS if not QA.has("spirals") else [SETS[-1]]):      # (--spirals: only those round a post)
		await _terrace_new()
		var marks := []
		for i in 3:
			var mk := await _put(AT[i], set_[i])
			if not mk.is_empty():
				marks.append(mk)
		tried += marks.size()
		await _held(marks, "2.4")
		var first := _look_of(marks)
		for to: Array in [[2, "3.2"], [0, "1.6"]]:
			var stone := _stock()
			await _to_height(to[0])
			var w := _stands_()
			await _held(marks, "begun to %s" % to[1])
			for share in [0.3, 0.6, 0.9]:
				await _laid_to(w, share)
				await _held(marks, "to %s, %.1f of it" % [to[1], share])
				if share == 0.6:
					f.refresh()                                        # (something else is built in the town meanwhile)
					f.finish_steps()
					await _held(marks, "to %s, the town worked out" % to[1])
			await _ctrl(KEY_Z)
			await _frames(4)
			f.finish_steps()
			await _held(marks, "half way to %s, taken back" % to[1])
			check(_look_of(marks) == first and Terraces.walls.size() == 1 and _stock() == stone, "all is as it was: %s, stone %d and %d" % [_look_of(marks) == first, _stock(), stone])
			if _look_of(marks) != first:
				print("Tool: ", first, " ", _look_of(marks))
			await _to_height(to[0])
			await _finish_walls()
			f.finish_steps()
			await _held(marks, "%s, finished" % to[1])
			var turned := marks.filter(func(mk): return mk.has("now")).size()
			var lost := marks.filter(func(mk): return not S().Own.made.any(func(o): return is_same(o, mk))).size()
			check([turned, lost] == told, "as the plan said: %d turned, %d went; it said %s" % [turned, lost, told])
			await _shot("shapes_%s_%s" % [set_[0][0], to[1]])
			if to[0] == 2:
				await _ctrl(KEY_Z)
				await _frames(4)
				await _finish_walls()
				f.finish_steps()
				await _held(marks, "%s, taken back" % to[1])
				check(_look_of(marks) == first, "all is as it was")
		await _to_height(2)
		await _finish_walls()
		f.finish_steps()
		await _held(marks, "from 1.6 to 3.2")
		await _stairs_tool()
		for mk in marks:                                             # and each can be opened, and taken away
			var l: Array = S().on_ground().filter(func(F): return is_same(F.own, mk))
			if l.is_empty():
				continue
			S().plan.begin_own(l[0])
			await _frames(3)
			check(S().plan.open() and S().plan.now.kind == "own", "%s: opened on the new height" % _name(mk))
			await P._in_press("Stairs_bin")
			check(not S().Own.made.any(func(o): return is_same(o, mk)), "%s: the bin takes them away" % _name(mk))
	print("Tool: %d flights of %d had room" % [tried, 3 if QA.has("spirals") else SETS.size() * 3])
	check(tried >= (2 if QA.has("spirals") else 11), "most shapes had room")


# ---- stairs that are being built, and that are being changed, while the terrace grows and sinks
func _do_works() -> void:
	for to: Array in [[2, "3.2"], [0, "1.6"]]:
		await _terrace_new()
		var stand := await _put(-15.0, ["straight", "normal", "open"])
		var new := await _put(0.0, ["l_left", "normal", "wall"], false)
		var a: Array = S().on_ground().filter(func(F): return is_same(F.own, stand))
		S().plan.begin_own(a[0])
		S().plan.choose("go", "right")
		S().plan.choose("sides", "wall")
		var sh: Dictionary = S().plan.now.sh.duplicate()
		await P._in_press("Stairs_build")
		check(Works.list.size() == 2, "two are being laid: %d (%s)" % [Works.list.size(), sh])
		if Works.list.size() < 2:
			continue
		var other: Dictionary = Works.list[-1].m
		await _to_height(to[0])
		for share in [0.4, 0.8]:
			for w in Works.list:
				w.t0 = HarbourSite.now() - Works.secs() * share * 0.6
			await _laid_to(_stands_(), share)
			f.finish_steps()
			await _held([stand], "being changed, to %s, %.1f" % [to[1], share])
			for w in Works.list:
				var F: Dictionary = S().again(w.m)
				check(not F.is_empty() and not F.has("why") and absf(float(F.y) - float(w.F.y)) < 0.05 and int(F.n) == int(w.F.n), "to %s, %.1f: %s half laid: from %.2f, the edge is at %.2f, %s and %s steps" % [to[1], share, _name(w.m), w.F.y, F.get("y", NAN), w.F.n, F.get("n")])
		await _shot("works_%s" % to[1])
		await _stairs_ready()
		await _finish_walls()
		await _stairs_ready()
		check(Works.list.is_empty() and S().Own.made.size() == 2, "both finished: %d being laid, %d stand" % [Works.list.size(), S().Own.made.size()])
		await _held(S().Own.made.duplicate(), "both finished at %s" % to[1])
		check(S().Own.made.any(func(o): return S().shape_of(o).go == sh.go) and S().Own.made.any(func(o): return S().shape_of(o).go == "l_left"), "in the shapes he chose")
		var had: Array = S().Own.made.duplicate()
		await _stairs_tool()
		for i in had.size():
			S().remove(had[i])
		f.finish_steps()
		T().pull_down(_stands_())


# ---- one plan at a time; the terrace gets ready while his stairs' pictures are open; the terrace pulled down under them
func _do_plans() -> void:
	await _terrace_new()
	var edge := _on(K_, 0.0) + Terraces.grad(0, _on(K_, 0.0)).normalized() * 0.3
	var open_stairs := func() -> void:
		await _stairs_tool()
		await P._in_look(edge, 30.0)
		await P._in_click(P._in_at(edge))
		await _frames(3)
	var panel := func() -> bool: return f.game_ui.get_node_or_null("StairsPanel") != null
	var hammer := func() -> bool: return f.game_ui.find_child("Terrace_build", true, false) != null
	await open_stairs.call()
	check(S().plan.open() and panel.call(), "the stairs are a plan")
	await _tool("terrace")
	await _frames(3)
	check(not S().plan.open() and S().plan.now.is_empty() and not panel.call(), "the terrace tool: the stairs' plan is gone")
	await _cam(spot, 60, -60, 70)
	await _drawn(K_ + 3, -10.0, 10.0)
	check(T().plans.up and hammer.call(), "a terrace is a plan (%s)" % T().said)
	await P._in_key(KEY_ESCAPE)
	check(not T().plans.up and f.tool == "terrace", "one Esc drops it, and the tool stays")
	await _drawn(K_ + 3, -10.0, 10.0)
	await _stairs_tool()
	await _frames(3)
	check(not T().plans.up and not hammer.call() and f.tool == "logistics" and S().on, "the stairs tool: the terrace's plan is gone")
	await open_stairs.call()
	check(S().plan.open() and Terraces.walls.size() == 1 and Works.list.is_empty(), "the stairs are a plan again, nothing was built meanwhile")
	await P._in_press("Logistics_ramp")
	await _frames(3)
	check(S().plan.now.is_empty() and not panel.call(), "Steps into a ramp: the stairs' plan is gone")
	await open_stairs.call()
	await P._in_press("Stairs_build")
	await _stairs_ready()
	check(S().on_ground().size() == 1, "they stand")
	var stone := _stock()
	await _tool("terrace")
	await _to_height(2)
	await _stairs_tool()                                         # while the masons are half way, his stairs are opened
	var w := _stands_()
	await _laid_to(w, 0.5)
	S().plan.begin_own(S().on_ground()[0])
	await _frames(3)
	for i in 30:
		S().plan.step()
	print("Tool: what fits while the terrace grows: ", S().plan.fits)
	S().plan.choose("go", "l_left")
	check(not S().plan.changed(), "no other shape while the masons are at it: %s" % f.note)
	await _finish_walls()
	f.finish_steps()
	await _frames(3)
	check(S().plan.open(), "their pictures stay open")
	var F: Dictionary = S().plan.now.F
	check(absf(float(F.y) - Terraces.top_of(_stands_())) < 0.1 and absf(float(S().plan.now.E.y) - float(F.y)) < 0.1, "and show them on the new height: %.2f, edge %.2f, terrace %.2f" % [F.y, S().plan.now.E.y, Terraces.top_of(_stands_())])
	S().plan.choose("go", "l_left")
	check(S().plan.changed(), "now another shape may be chosen: %s" % f.note)
	await P._in_press("Stairs_build")
	await _stairs_ready()
	await _held(S().Own.made.duplicate(), "changed on the new height")
	S().plan.begin_own(S().on_ground()[0])
	await _frames(2)
	T().pull_down(_stands_())
	f.finish_steps()
	await _frames(3)
	check(S().Own.made.is_empty() and S().plan.now.is_empty() and not panel.call(), "the terrace pulled down: they go with it, half their stone comes back, and their pictures close (%s)" % f.note)
	print("Tool: stone ", stone, " then ", _stock())


# ---- a ramp he made of his stairs there
func _do_ramp() -> void:
	await _terrace_new(0)
	for s in [-15.0, -8.0, 0.0, 8.0, 15.0]:
		var mk := await _put(s, ["straight", "normal", "open"])
		if mk.is_empty():
			continue
		var r: Dictionary = S().ramp_offer(mk)
		if r.has("why"):
			print("Tool: no ramp at %s: %s" % [s, r.why])
			S().remove(mk)
			continue
		S().turn(mk, r)
		f.refresh()
		f.finish_steps()
		check(S().ramps().size() == 1, "a ramp at the terrace")
		await _tool("terrace")
		await _cam(spot, 60, -60, 70)
		await P._in_press("Terrace_Height")
		await P._in_click(P._in_at(_flat_at_(K_, -7.5)))
		await _frames(4)
		check(not T().plans.up and mk.has("ramp"), "its height cannot be changed then, and it says why: %s" % T().said)
		return
	print("Tool: no ramp fits anywhere here")


# ---- pictures: the same stairs at each height, and half way
func _do_pics() -> void:
	await _terrace_new()
	await _put(-9.0, ["straight", "normal", "wall"])
	await _put(0.0, ["l_right", "normal", "rail"])
	await _put(9.0, ["u_left", "normal", "wall"])
	var view := func(tag: String) -> void:
		await P._in_key(KEY_ESCAPE)
		await P._in_key(KEY_ESCAPE)
		f.set_tool("select")
		_bare(true)
		await _cam(_on(K_, 0.0) - Terraces.grad(0, _on(K_, 0.0)).normalized() * 2.0, 60, -34, 36)
		await _shot("stairs_" + tag)
		_bare(false)
	await view.call("1_2.4")
	await _to_height(2)
	await _laid_to(_stands_(), 0.5)
	await view.call("2_half")
	await _finish_walls()
	f.finish_steps()
	await view.call("3_3.2")
	await _to_height(0)
	await _finish_walls()
	f.finish_steps()
	await view.call("4_1.6")


# ---- saved half way, with stairs that stand, one being laid and one being changed
func _do_save() -> void:
	await _terrace_new()
	await _put(-15.0, ["straight", "normal", "open"])              # (at 3.2 m it has to turn)
	await _put(15.0, ["l_right", "normal", "rail"])
	await _put(0.0, ["l_left", "narrow", "wall"], false)
	var a: Array = S().on_ground().filter(func(F): return (F.own.at as Vector2).distance_to(_on(K_, 15.0)) < 4.0)
	if not a.is_empty():
		S().plan.begin_own(a[0])
		S().plan.choose("go", "straight")
		S().plan.choose("wide", "grand")
		await P._in_press("Stairs_build")
	var n := Works.list.size()
	await _to_height(2)
	for w in Works.list:
		w.t0 = HarbourSite.now() - Works.secs() * 0.3
	await _laid_to(_stands_(), 0.5)
	f.finish_steps()
	await _held(S().Own.made.duplicate(), "as he saves")
	var was: Array = S().Own.made.map(func(o): return [_name(o)])
	f.save_game("stairs-terrace")
	_after = {"bad": bad, "K": K_, "was": was, "n": n, "ys": _look_of(S().Own.made), "works": Works.list.map(func(w): return [_name(w.m), w.F.n, snappedf(w.F.y, 0.01)])}
	f.load_game("stairs-terrace")


func _loaded() -> void:
	_quick(true)
	K_ = _after.K
	Works.cfg()["secs"] = 60.0
	f.finish_steps()
	var made: Array = S().Own.made
	check(made.map(func(o): return [_name(o)]) == _after.was and Works.list.size() == int(_after.n), "loaded: %s, %d being laid" % [made.map(_name), Works.list.size()])
	await _held(made.duplicate(), "loaded half way")
	print("Tool: saved ", _after.ys, " loaded ", _look_of(made))
	print("Tool: saved ", _after.works, " loaded ", Works.list.map(func(w): return [_name(w.m), w.F.n, snappedf(w.F.y, 0.01)]))
	await _finish_walls()
	await _stairs_ready()
	f.finish_steps()
	check(Works.list.is_empty() and S().Own.made.size() == 3, "all three stand: %s" % [S().Own.made.map(_name)])
	await _held(S().Own.made.duplicate(), "finished after the load")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path("stairs-terrace")))
	_done()
