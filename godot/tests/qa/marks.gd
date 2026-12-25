extends "res://tests/qa/freezes.gd"
## V3 (25 Dec 2026): is the town drawn by the marks (only where something changed, a piece in each frame) the same as the town drawn wholly afresh?
## Every kind of change is made on every island where something stands, in frames as in play; the town is then put in words, part by part
## (tests/qa/picture_words.gd), drawn once more from nothing, and put in words again. Then the same with a second change made while the first is still
## being drawn, and with a click in the middle of the end of a day. Needs a window (xvfb-run); goes on the whole game or on tests/qa/light.gd.
##   godot --path godot -s tests/qa/light.gd -- --light=late --plotdraw --askplots --qa=res://tests/qa/marks.gd [--rounds=1]

var checks := 0
var failed := 0
var laid := {}                     # island -> the lane drawn there
var put := {}                      # island -> [what was placed there, where]


func run(main) -> void:
	m = main
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	PlotField.spread = true
	MoversView.on = false
	m.get_viewport().disable_3d = true
	for tid in Towns.ids():
		var b := Towns.book(tid)
		b.purse = 90000
		for g in ["stone", "wood", "lime"]:
			b.stock[g] = 900
	await _frames(12)
	await _done()
	var isles: Array = f.marks.by.keys()
	isles.sort()
	print("Marks: %d islands with something on them: %s" % [isles.size(), isles.map(func(k): return "%d (%d houses, %d lanes, %d things)" % [k, f.marks.by[k].houses.size(), f.marks.by[k].lanes.size(), f.marks.by[k].services.size()])])
	for r in int(QA.arg("rounds", "1")):
		for isle in isles:
			if QA.arg("isle") != "" and int(QA.arg("isle")) != int(isle):
				continue
			var what := _changes(isle)
			for w in what:
				await _look("island %d: %s" % [isle, w[0]], [w[1]])
		# a change in the middle of another: every pair of neighbours in the list, two to seven frames apart, on two islands in turn
		var a := _changes(isles[r % isles.size()])
		var b := _changes(isles[(r + 1) % isles.size()])
		for i in a.size():
			await _look("%s, then on another island %s" % [a[i][0], b[(i + 3) % b.size()][0]], [a[i][1], b[(i + 3) % b.size()][1]], 2 + i % 6)
	for w in ["drawn", "kept"]:
		var D: Dictionary = f.marks.get(w)
		print("Marks: islands %s: %s" % ["drawn again" if w == "drawn" else "left as they were", ", ".join(D.keys().map(func(k): return "%s %d" % [k, D[k]]))])
	print("Marks: %d checks, %d failed" % [checks, failed])
	m.get_tree().quit(0 if failed == 0 and checks > 0 else 1)


## [what, the change] for one island.
func _changes(isle: int) -> Array:
	var tid := -1
	for t in Towns.ids():
		if PlotField.isle_at(Towns.book(t).at) == isle:
			tid = t
	var out := []
	if tid >= 0:
		out.append(["a family arrives", func(): f.arrive({tid: 1})])
		out.append(["a house goes up a level", func():
			households_up(_house_of(tid))
			f.refresh(false)])                                    # (the family that now has room moves in the time after: a rule, not the drawing)
		out.append(["a house goes down a level", func():
			var h = _house_of(tid)
			if not h.is_empty():
				f.drop_house_level(f.house_id(h))])
		out.append(["a house's trade is changed", func(): _give(tid)])
	out.append(["a lane is drawn", func():
		var lane := _lane_on(isle)
		laid[isle] = not lane.is_empty()
		if laid[isle]:
			f.set_tool("draw")
			f.drawing = lane
			f.finish_path()
			f.set_tool("select")])
	out.append(["a shape is ticked", func():
		if laid.get(isle, false):
			await _draw_quick(_along(f.plots.lines.size() - 1, 4, 36, 1.0))
			f.refresh(false)])                                    # (a tick only plans: what else hangs on the plan has always followed with the next change)
	out.append(["its plots are approved", func():
		f.zd_approve(PlotDraw.all_houses())
		f.set_tool("select")
		f.refresh(false)])
	out.append(["a building is placed", func(): _put(isle)])
	out.append(["a building is taken away", func():
		if put.has(isle):
			f.remove_service(put[isle])
			put.erase(isle)])
	for s in f.services:
		if Towns.is_well(str(s.kind)) and not s.has("site") and PlotField.isle_at(s.at) == isle:
			out.append(["a piazza is raised", func(): f.nudge_piazza(s, true)])
			out.append(["a piazza is lowered", func(): f.nudge_piazza(s, false)])
			break
	out.append(["the lane is taken away", func():
		if laid.get(isle, false) and f.plots.paths.size() > 1 and PlotField.isle_at(f.plots.lines[-1].pts[0]) == isle:
			f.plots.remove_path(f.plots.paths.size() - 1)
			f.refresh()
		laid[isle] = false])
	out.append(["a day passes", func():
		Growth.speed = "slow"
		Coin.clock = float(Coin.cfg.rent.every_seconds) - 0.001
		await _frames(2 + isle)
		Growth.speed = "paused"
		f.finish_day()])                                         # (a click in the middle of it: _input does the same)
	return out


func _put(isle: int) -> void:
	var middle := Vector2.INF
	for s in f.services:
		if PlotField.isle_at(s.at) == isle and middle == Vector2.INF:
			middle = s.at
	f.set_tool("place")
	for kind in ["cistern", "shrine", "wood_store"]:
		for k in 160:
			var q: Vector2 = f.place_spot(kind, middle + Vector2.from_angle(k * 0.7) * (12.0 + k * 0.8))
			if PlotField.isle_at(q) == isle and f.place_service(kind, q, false, true) == "":
				if f.place_service(kind, q) == "":
					put[isle] = f.services[-1].at
					f.set_tool("select")
					return
	f.set_tool("select")


## A lane on this island: from one of its own, or over free ground by the first thing that stands there.
func _lane_on(isle: int) -> Array:
	for t in Towns.ids():
		if PlotField.isle_at(Towns.book(t).at) == isle:
			return _free_lane(t)
	for s in f.services:
		if PlotField.isle_at(s.at) != isle:
			continue
		for k in 32:
			var a: Vector2 = (s.at as Vector2) + Vector2.from_angle(TAU * k / 32.0) * 14.0
			var to: Vector2 = a + Vector2.from_angle(TAU * k / 32.0) * 30.0
			var ok := true
			for t in 16:
				var q := a.lerp(to, t / 15.0)
				ok = ok and PlotField.height(q.x, q.y) > 1.0 and absf(PlotField.height(q.x, q.y) - PlotField.height(a.x, a.y)) < 9.0
			if ok:
				return [a, a.lerp(to, 0.5), to]
	return []


func _done() -> void:
	var quiet := 0
	for i in 3000:
		await m.get_tree().process_frame
		quiet = quiet + 1 if f._steps.is_empty() and f._day_parts.is_empty() else 0
		if quiet >= 4:
			return
	print("Marks: still drawing after 3000 frames")


func _look(what: String, acts: Array, apart := 0) -> void:
	for i in acts.size():
		if i > 0:
			await _frames(apart)
		await (acts[i] as Callable).call()
	await _done()
	var a := _words()
	f._f2_checking = true                                      # all of it once more, from nothing, in one go
	f._f2_keys = {}
	f._boats_sig = ""
	f._feet_sig = 0
	f._works_sig = ""
	PlotField.spread = false
	f.refresh(false)
	f.finish_steps()
	PlotField.spread = true
	f._f2_checking = false
	await _frames(1)
	var b := _words()
	var bad := a.keys().filter(func(k): return k != "day" and a[k] != b.get(k))   # ("day" is no picture: the rules' own sums, which go on each time they are asked)
	checks += a.size()
	failed += bad.size()
	print("Marks: %-70s %s" % [what, "the same" if bad.is_empty() else "DIFFERS: " + ", ".join(bad)])


func _words() -> Dictionary:
	return Words.words(f)

