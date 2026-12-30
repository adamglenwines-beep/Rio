extends RefCounted
## PLOT1 (31 Dec 2026): one plot, one house, drawn with real mouse and keys. Lines begin with "OnePlot"; the last one counts what was wrong.
##   FIT    a new town with five lanes along the hill: odd shapes, flat and sloping, drawn corner by corner. The house that is shown must be the one that is planned, and, once approved and lived in, the one that is
##          built: its walls, floor height, storeys, roof, doors, colours. Then what must not work, with its reason; another front; undo; a lane that comes later; saving and loading of the plan.
##   PULL   in a real town (--qasave=<slot>): corners of finished plots pulled about; how long the longest picture is while pulling and when the corner is let go.
##   VIEW   pictures of it (--out=<dir>, with a window)
##   godot --headless --path godot -- --play --plotdraw --askplots [--qasave=<slot>] --qa=res://tests/qa/one_plot.gd --part=FIT
const QA := preload("res://tests/qa/qa.gd")
const WELL := Vector2(66, -66)
const SAME := ["pos", "rot", "footprint", "eaves", "floors", "wealth", "seed", "tint", "trim", "shutter", "faces", "walls", "base_y", "bare_tint", "plinth"]
var m
var f
var S                                         # the tool
var P                                         # real clicks and keys (tests/play/play_test.gd)
var bad := 0
var shown := {}                               # a planned house's id -> what was shown while it was drawn


func ok(yes: bool, what: String) -> void:
	bad += 0 if yes else 1
	print("OnePlot %s %s" % ["ok:   " if yes else "WRONG:", what])


func frames(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


func run(main) -> void:
	m = main
	f = m.field
	S = f.singles()
	P = m.play("play_test")
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	await frames(6)
	f.finish_steps()
	await frames(10)
	var part := QA.arg("part", "FIT")
	if part == "FIT":
		await fit()
	elif part == "PULL":
		await pull()
	elif part == "VIEW":
		await view()
	print("OnePlot: DONE %s, wrong: %d" % [part, bad])
	m.get_tree().quit(1 if bad > 0 else 0)


# ---------------------------------------------------------------- a town to draw in

func country(lanes := 5) -> void:
	f.set_tool("select")
	f.new_game()
	f.place_service("fountain", WELL)
	rich()
	f.refresh()
	f.finish_steps()
	for k in lanes:
		var at := WELL + Vector2(-30, -18 - k * 26)
		var line := [at]
		for i in 16:
			var g := Vector2(PlotField.height(at.x + 3, at.y) - PlotField.height(at.x - 3, at.y), PlotField.height(at.x, at.y + 3) - PlotField.height(at.x, at.y - 3))
			var e := g.orthogonal().normalized()
			at += (e if e.x > 0.0 else -e) * 6.0
			line.append(at)
		f.set_tool("draw")
		f.drawing = line
		f.finish_path()
		f.finish_steps()
	f.set_tool("select")


func rich() -> void:
	var b := Towns.book(0)
	for g in ["stone", "wood", "lime"]:
		b.stock[g] = 900
	b.purse = 9000


## A spot by lane li: `s` metres along it, `t` further along its direction there, `n` out from its edge on this side.
func by(li: int, s: float, side: float, t: float, n: float) -> Vector2:
	var L: Dictionary = f.plots.lines[mini(li, f.plots.lines.size() - 1)]
	var k: int = clampi((L.cum as PackedFloat32Array).bsearch(s), 0, L.pts.size() - 1)
	var o := (L.nrm[k] as Vector2) * side
	return (L.pts[k] as Vector2) + o * (f.plots.half_w + n) + (L.nrm[k] as Vector2).orthogonal() * t


# ---------------------------------------------------------------- what a player does

func tool() -> void:
	if f.tool != "zone":
		await P._wl_tool("zone")
	if not PlotDraw.one:
		ok(await P._in_press("Plot_one"), "the button \"One house\" is there and can be clicked")
	ok(PlotDraw.one and f.tool == "zone", "the tool draws one plot at a time")


func look(at: Vector2, dist := 60.0) -> void:
	await P._in_look(at, dist)


func ready_now() -> void:
	for i in 200:
		await frames(1)
		if S._job.is_empty() and (S.now.is_empty() or S.now.why != "" or S._models.has("hand")):
			return
	ok(false, "the house was not ready after 200 pictures")


## Three corners clicked and the pointer at the fourth: the house that is shown. It is remembered under `shown` when the last click has planned it. "" or why not.
func draw(C: Array, last := true) -> String:
	if not PlotDraw.drawing.is_empty():
		await P._in_key(KEY_ESCAPE)
	var mid := Vector2.ZERO
	for q in C:
		mid += q / C.size()
	await look(mid)
	for q in C.slice(0, 3):
		var n := PlotDraw.drawing.size()
		await P._in_click(P._in_at(q))
		if PlotDraw.drawing.size() != n + 1:
			ok(false, "a click set no corner at %s" % str(q))
	await P._in_move(P._in_at(C[3]) if C.size() > 3 else P._in_at(C[0]))
	await ready_now()
	var why := str(S.now.get("why", "nothing"))
	var spec: Dictionary = S.spec(S.now.h) if why == "" else {}
	var poly: Array = S.now.house.poly if why == "" else []
	var before := PlotDraw.zones.size()
	if last:
		await P._in_click(P._in_at(C[3]) if C.size() > 3 else P._in_at(C[0]))
		await frames(2)
		if why == "":
			if PlotDraw.zones.size() != before + 1:
				ok(false, "the last click planned nothing")
				return "nothing planned"
			var z: Dictionary = PlotDraw.zones[PlotDraw.picked]
			var pid: String = z.houses.keys()[0]
			if z.houses.size() != 1 or z.houses[pid].poly != poly:
				ok(false, "another house was planned than was shown")
			shown[pid] = spec
		elif PlotDraw.zones.size() != before:
			ok(false, "a plot was made though the house was red")
	return why


func same(a: Dictionary, b: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for k in SAME:
		var x = a.get(k)
		var y = b.get(k)
		var eq := str(x) == str(y)
		if k == "pos" and x != null and y != null:
			eq = (x as Vector3).distance_to(y) < 0.01
		if not eq:
			out.append("%s: shown %s, built %s" % [k, str(x), str(y)])
	return out


# ---------------------------------------------------------------- FIT

func fit() -> void:
	country()
	await frames(4)
	await tool()
	# [name, lane, metres along it, side, corners as [along, out]]
	var odd := [
		["a square one", 0, 20, 1, [[0, 0], [7, 0], [7, 9], [0, 9]]],
		["narrow at the back", 0, 34, 1, [[0, 0], [9, 0], [7, 10], [2, 8]]],
		["wide at the back", 0, 48, 1, [[0, 0], [5, 0], [8, 9], [-1.5, 8]]],
		["leaning", 0, 62, 1, [[0, 0], [7, 0], [10, 8], [3, 8]]],
		["much larger than a house", 1, 20, 1, [[0, 0], [17, 0], [17, 15], [0, 15]]],
		["very deep", 1, 44, 1, [[0, 0], [6, 0], [6, 19], [0, 19]]],
		["with a dent", 1, 58, 1, [[0, 0], [9, 0], [4, 5], [0, 11]]],
		["a front standing off the lane", 1, 74, 1, [[0, 1], [7, 1.4], [7, 9], [0, 8]]],
		["over the lane", 2, 30, 1, [[0, -9], [7, -9], [7, 9], [0, 9]]],
		["into its neighbour", 0, 25, 1, [[-1, 0], [9, 0], [9, 9], [-1, 9]]],
		["on the lower side", 2, 50, -1, [[0, 0], [8, 0], [6, 8], [1, 10]]],
		["a long side along a bend", 3, 30, 1, [[0, 0], [12, 0], [11, 7], [1, 7]]],
		["on the lower side of a bend", 3, 46, -1, [[0, 0], [9, 0], [9, 7], [0, 9]]],
		["a sharp tip", 3, 62, 1, [[0, 0], [9, 0], [2, 13], [0.5, 12.5]]],
		["far from a lane", 3, 80, 1, [[0, 9], [8, 10], [9, 18], [-1, 17]]],
	]
	var got := 0
	var flat := 0
	for o in odd:
		var side := float(o[3])
		var C: Array = o[4].map(func(c): return by(o[1], o[2], side, float(c[0]), float(c[1])))
		var lo := INF
		var hi := -INF
		for q in C:
			lo = minf(lo, PlotField.height(q.x, q.y))
			hi = maxf(hi, PlotField.height(q.x, q.y))
		var why: String = await draw(C)
		if why == "" and not PlotDraw.zones.is_empty():
			got += 1
			flat += int(hi - lo < 0.6)
			var h: Dictionary = PlotDraw.zones[PlotDraw.picked].houses.values()[0]
			ok(true, "%s: %.1f x %.1f m, %d corners, the ground falls %.1f m%s; found in %.1f ms, at most %.1f in a picture, model %.1f, planned %.0f" % [o[0], h.w, h.d, h.poly.size(), hi - lo,
				"" if h.get("road", true) else ", no lane", S.ms.all, S.ms.look, S.ms.model, S.ms.finish])
		else:
			print("OnePlot   no house, %s (falls %.1f m): %s" % [o[0], hi - lo, why])
		S.ms.look = 0.0
	ok(got >= 10, "%d odd shapes got a house, %d of them on nearly flat ground" % [got, flat])
	# what must not work
	var lane := 2
	for o in [["small", [[0, 0], [3, 0], [3, 3], [0, 3]], ["small", "narrow", "front"]], ["narrow", [[0, 0], [3.4, 0], [3.4, 12], [0, 12]], ["narrow"]], ["shallow", [[0, 0], [9, 0], [9, 3.4], [0, 3.4]], ["shallow"]], ["crossed", [[0, 0], [8, 0], [0, 8], [8, 9]], ["cross"]]]:
		await P._in_key(KEY_X)                                     # (without catching: the size is what matters)
		var why: String = await draw(o[1].map(func(c): return by(lane, 70, 1.0, float(c[0]), float(c[1]))))
		await P._in_key(KEY_X)
		ok(why in o[2] and PlotDraw.drawing.size() == 3, "a %s plot is red: %s (\"%s\")" % [o[0], why, S.tag_text()])
	await P._in_key(KEY_ESCAPE)
	await steep()
	# another front, undo and redo, enter
	await front_and_undo()
	await saved()
	await built()
	await later_lane()


func steep() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 4000:
		var a := WELL + Vector2(rng.randf_range(-160, 60), rng.randf_range(-190, 20))
		var C := [a, a + Vector2(7, 0), a + Vector2(7, 8), a + Vector2(0, 8)]
		var R: Dictionary = S.rules.plan(PackedVector2Array(C), a, 0, S.rules.looks(a))
		if R.why == "steep":
			var why: String = await draw(C)
			ok(why == "steep", "a plot on a cliff is red: %s" % why)
			await P._in_key(KEY_ESCAPE)
			return
	print("OnePlot   no cliff found to try")


func front_and_undo() -> void:
	# between two lanes' worth of ground there is one front; a plot over the end of a piece without a lane has all its sides
	var C := [[0, 9], [8, 10], [9, 18], [-1, 17]].map(func(c): return by(3, 80, 1.0, float(c[0]), float(c[1])))
	var why: String = await draw(C, false)
	if why != "":
		print("OnePlot   no house to turn there: " + why)
		return
	var was: Array = S.now.house.poly
	await P._in_key(KEY_T)
	await ready_now()
	ok(S.now.why == "" and S.now.house.poly[0] != was[0], "T: another side is the front")
	var turned: Array = S.now.house.poly
	await P._in_key(KEY_ENTER)
	await frames(2)
	var zid := PlotDraw.picked
	ok(S.one(zid) and PlotDraw.zones[zid].houses.values()[0].poly == turned, "Enter plans the house that is shown")
	await P._in_key(KEY_R)
	await frames(2)
	ok(PlotDraw.zones[zid].houses.values()[0].poly[0] != turned[0], "R: a finished plot turns too")
	f.zd_undo()
	await frames(2)
	ok(PlotDraw.zones[zid].houses.values()[0].poly == turned, "undo turns it back")
	f.zd_undo()
	await frames(2)
	ok(not PlotDraw.zones.has(zid) and PlotDraw.drawing.size() == 3, "undo again: its corners are there again, not the plot")
	f.zd_redo()
	await frames(2)
	ok(PlotDraw.zones.has(zid) and PlotDraw.zones[zid].houses.size() == 1, "redo: the plot is back")
	ok(str(f._zd_recut(zid, 1).why) != "", "one plot stays one house: %s" % f._zd_recut(zid, 1).why)
	f.zd_bin([PlotDraw.zones[zid].houses.keys()[0]])
	ok(not PlotDraw.zones.has(zid), "the bin takes it away")


func saved() -> void:
	var before := {}
	for z in PlotDraw.zones:
		before[z] = str(PlotDraw.zones[z])
	var d = bytes_to_var(var_to_bytes(PlotDraw.to_save()))
	var picked := PlotDraw.picked
	PlotDraw.from_save(d)
	PlotDraw.one = true
	PlotDraw.picked = picked
	var eq := before.size() == PlotDraw.zones.size()
	for z in before:
		eq = eq and str(PlotDraw.zones[z]) == before[z]
	ok(eq and before.size() > 0, "%d planned plots are the same after saving and loading" % before.size())
	f.replan_plots()


## All approved, a family into each: is the house that stands there the one that was shown?
func built() -> void:
	f.zd_approve_all()
	f.set_tool("select")
	await frames(3)
	ok(S._models.is_empty(), "no shown house is left when the tool is put away")
	Play.waiting_by[0] = int(Play.waiting_by.get(0, 0)) + shown.size() + 5
	rich()
	f.refresh(false)
	f.finish_steps()
	await frames(5)
	f.finish_steps()
	var n := 0
	var no_lane := 0
	for pid in shown:
		var h = null
		for o in f.plots.houses:
			if str(o.get("pid", "")) == pid:
				h = o
		if h == null:
			if not Play.fixed.has(pid):
				no_lane += 1                                         # (the hammer skips a house that nobody can walk to)
			else:
				ok(false, "%s was approved, but no house stands there" % pid)
			continue
		n += 1
		var diff := same(shown[pid], f.house_spec(h, h.key))
		if not diff.is_empty():
			ok(false, "%s is not the house that was shown: %s" % [pid, "; ".join(diff)])
	ok(n >= 9, "%d houses stand as they were shown; %d have no lane yet" % [n, no_lane])


## A lane drawn past a plot that had none: the house turns its front to it.
func later_lane() -> void:
	for zid in PlotDraw.zones.keys():
		if not S.one(zid):
			continue
		var h: Dictionary = PlotDraw.zones[zid].houses.values()[0]
		var q: Array = h.poly
		var far: Vector2 = ((q[2] as Vector2) + q[3]) * 0.5 + (h.back as Vector2) * 2.0
		var t: Vector2 = h.dir
		f.set_tool("draw")
		f.drawing = [far - t * 16.0, far, far + t * 16.0]
		f.finish_path()
		f.finish_steps()
		await frames(4)
		if not PlotDraw.zones.has(zid):
			ok(false, "the plot went when its lane came")
			return
		var now: Dictionary = PlotDraw.zones[zid].houses.values()[0]
		ok(bool(now.get("road", true)) and f.zd_reached(now), "a lane comes to a plot that had none: its house turns to it")
		return
	print("OnePlot   no plot without a lane was left to try")


# ---------------------------------------------------------------- PULL

## Free places for a plot in the town as it is: [corners].
func places(want: int) -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 3000:
		if out.size() >= want:
			break
		var li: int = rng.randi() % int(f.plots.lines.size())
		var L: Dictionary = f.plots.lines[li]
		if L.pts.size() < 30:
			continue
		var s := rng.randf_range(4.0, float(L.cum[-1]) - 14.0)
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var C := [[0, 0], [8, 0], [8, 9], [0, 9]].map(func(c): return by(li, s, side, float(c[0]), float(c[1])))
		if out.any(func(o): return (o[0] as Vector2).distance_to(C[0]) < 25.0):
			continue
		var pc := PlotDraw.cut(PackedVector2Array(C), f.zd_obstacles())
		if pc.is_empty() or float(pc[0].area) < 60.0:
			continue
		if S.rules.plan(PackedVector2Array(C), C[0], 0, S.rules.looks(C[0])).why == "":
			out.append(C)
	return out


func pull() -> void:
	print("OnePlot   the town: %d families, %d plots, %d lanes" % [Play.families(0), f._usable.size(), f.plots.lines.size()])
	await tool()
	var spots := places(int(QA.arg("n", "4")))
	ok(spots.size() > 0, "%d free places found" % spots.size())
	for C in spots:
		var why: String = await draw(C)
		ok(why == "", "a plot drawn: %s; found in %.1f ms, at most %.1f in a picture; the last click %.0f ms" % [why, S.ms.get("all", 0.0), S.ms.get("look", 0.0), S.ms.get("finish", 0.0)])
		if why != "":
			continue
		var zid := PlotDraw.picked
		await frames(10)
		var rest := []                                              # how long a picture takes with nothing going on
		for i in 30:
			rest.append(await one_frame())
		rest.sort()
		var at := P._in_at(PlotDraw.zones[zid].pts[2].p) as Vector2
		await P._in_move(at)
		press(at, true)
		await frames(2)
		S.ms.look = 0.0
		var most := 0.0
		var all := []
		var models := 0
		for k in 60:
			var a := TAU * k / 60.0
			var to := at + Vector2(sin(a) * 90.0, (cos(a) - 1.0) * 60.0)
			move(to)
			var t: float = await one_frame()
			all.append(t)
			most = maxf(most, t)
			models += int(S._models.has("hand"))
		await ready_now()
		all.sort()
		var last: Vector2 = P._in_at(PlotDraw.zones[zid].pts[2].p)
		var shown_poly: Array = S.now.house.poly if S.now.why == "" else []
		press(last, false)
		var drop: float = await one_frame()
		var after := 0.0
		for i in 8:
			after = maxf(after, await one_frame())
		if not shown_poly.is_empty():
			ok(PlotDraw.zones[zid].houses.values()[0].poly == shown_poly, "the house stands as it was shown when the corner was let go")
		print("OnePlot   ms a picture: at rest %.1f (longest %.1f); pulling, half under %.1f, longest %.1f, the search at most %.1f; letting go %.1f (of it planning %.1f), after it %.1f" % [rest[15], rest[-1], all[30], most, S.ms.look, drop, S.ms.get("reshape", 0.0), after])


## The game's own work of one picture, in ms.
func one_frame() -> float:
	var t0 := Time.get_ticks_usec()
	await m.get_tree().process_frame
	return (Time.get_ticks_usec() - t0) / 1000.0


func press(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = m.get_viewport().get_final_transform() * at
	e.global_position = e.position
	Input.parse_input_event(e)


func move(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = m.get_viewport().get_final_transform() * at
	e.global_position = e.position
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(e)


# ---------------------------------------------------------------- VIEW

func view() -> void:
	pass
