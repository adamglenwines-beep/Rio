extends "res://tests/qa/freezes.gd"
## V3 (25 Dec 2026): is the town drawn by the marks (only where something changed, a piece in each frame) the same as the town drawn wholly afresh?
## Every kind of change is made on every island where something stands, in frames as in play; the town is then put in words, part by part
## (tests/qa/picture_words.gd), drawn once more from nothing, and put in words again. Then the same with a second change made while the first is still
## being drawn, and with a click in the middle of the end of a day. Needs a window (xvfb-run); goes on the whole game or on tests/qa/light.gd.
##   godot --path godot -s tests/qa/light.gd -- --light=late --plotdraw --askplots --qa=res://tests/qa/marks.gd [--rounds=1]

var checks := 0
var failed := 0
var laid := {}                     # island -> the lane drawn there
var built := {}                    # the quays, piers and breakwaters put up here: "quay" and the island's number -> where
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
	if tid >= 0 and QA.arg("coast") != "no":                  # the harbour (second try)
		out.append(["a quay is built", func():
			var P := _free_quay(isle)
			if not P.is_empty() and f.quays().build(P) == "":
				built["quay%d" % isle] = f.services[-1].at])
		out.append(["a pier is built", func():
			var P := _free_pier(isle)
			if not P.is_empty() and f.place_pier(P) == "":
				built["pier%d" % isle] = f.services[-1].at])
		out.append(["a breakwater is built", func():
			var L := _free_wall(isle)
			if not L.is_empty():
				f.set_tool("place")
				f.place_kind = "breakwall"
				f.wall_pts = L
				if f.wall_finish() and f.wall_pts.is_empty():
					built["breakwater%d" % isle] = f.services[-1].at
				f.set_tool("select")])
		out.append(["a building by the full harbour", func(): _put(isle)])
		for kind in ["quay", "pier", "breakwater"]:
			out.append(["the %s is taken away" % kind, func():
				var at = built.get("%s%d" % [kind, isle])
				if at != null:
					f.remove_service(at)
					built.erase("%s%d" % [kind, isle])
				else:
					print("Marks: (no %s stood there)" % kind)])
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


## Where a boat lies hangs on where it lay before (the town's book: HarbourMaster.allot keeps a boat where it is). So the places can only be given out afresh
## from the same book: the one as it was just before the harbour master last gave them out.
var book_was := {}                 # the towns' berths a frame ago
var book_from := {}                # and before the last giving out
var book_v := -1

func _note_book() -> void:
	var hm = f.moorings()
	if hm.version != book_v:
		book_v = hm.version
		book_from = book_was
	book_was = {}
	for tid in Towns.ids():
		var bk := Towns.book(tid)
		book_was[tid] = [(bk.get("berths", {}) as Dictionary).duplicate(true), str(bk.get("berths_for", ""))]


func _done() -> void:
	var quiet := 0
	for i in 3000:
		_note_book()
		await m.get_tree().process_frame
		_note_book()
		quiet = quiet + 1 if f._steps.is_empty() and f._day_parts.is_empty() else 0
		if quiet >= 4:
			return
	print("Marks: still drawing after 3000 frames")


func _look(what: String, acts: Array, apart := 0) -> void:
	for i in acts.size():
		if i > 0:
			for k in apart:
				await _frames(1)
				_note_book()
		_note_book()
		await (acts[i] as Callable).call()
		_note_book()
	await _done()
	var a := _words()
	f._f2_checking = true                                      # all of it once more, from nothing, in one go
	f._f2_keys = {}
	f._boats_sig = ""
	f._feet_sig = 0
	f._works_sig = ""
	var hm = f.moorings()                                      # the harbour: courses, beaches, buoys, boats' days and ways on to breakwaters found again
	SeaLanes._paths = {}
	hm._known = {}
	hm._ground_sig = ""
	hm._sig = ""
	hm._next = []
	hm._grounds = {}
	hm._grounds_v = -1
	for tid in book_from:
		if Towns.ids().has(tid):
			Towns.book(tid)["berths"] = (book_from[tid][0] as Dictionary).duplicate(true)
			Towns.book(tid)["berths_for"] = book_from[tid][1]
	f.breakwalls()._kept = {}
	f.breakwalls()._for = 0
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
	var out := Words.words(f)
	var hm = f.moorings()
	out["boats' places"] = hash(var_to_str(hm.spots))
	out["boats' days"] = _sum(f.boats_node.get_children().filter(func(b): return not b.is_queued_for_deletion()).map(func(b): return var_to_str([b.get_meta("house", ""), b.get_meta("spot", null), b.get_meta("way", null), b.get_meta("sails", null)]))) if f.boats_node != null else 0
	var hidden := 0                                            # (a boat is out of the picture only while its new place is looked for)
	for from in [f.boats_node, f.moored_node]:
		hidden += from.get_children().filter(func(b): return not b.is_queued_for_deletion() and not b.visible).size() if from != null else 0
	if hidden > 0:
		print("Marks: %d boats out of sight" % hidden)
	out["boats out of sight"] = hidden
	out["ways on to breakwaters"] = hash(var_to_str(f.breakwalls().all().map(func(e): return e[1])))
	return out


static func _sum(list: Array) -> int:
	var n := list.size()
	for x in list:
		n = (n + hash(x)) & 0xffffffffffff
	return n

