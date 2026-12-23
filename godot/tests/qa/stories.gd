extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## Plots, checks and cliffs run: the stories of the drawn plots review (docs/progress/drawn-plots-review/report.md). A story is a short
## list of things a player does, then a check of what is on the map. The plot tool, the Undo and Redo keys, the hammer and the bin are
## used with the real mouse and keys; only the lanes and the well of the starting town are put there by script.
##   bash tools/run/stories.sh            all of them, one line each, then "Stories: N of M passed"
##   bash tools/run/stories.sh 3,4        only these
## Flags after --: --stories=3,4  --storyshots=<dir> (a picture of what each story ends with)  --storysay (what the game said)

var m
var f
var fails := PackedStringArray()       # what went wrong in the story being played
var say := false
var shots := ""
var place := Vector2(94, -22)          # where the picture of a story looks (each story may move it)
var place_yaw := 60.0
var place_dist := 85.0
var shot_days := 6                     # days that go by before the picture, so that houses stand (0 = the plan is wanted, not the houses)

const WELL := Vector2(66, -66)         # the spring in the port's cove, as in the scripted game
const SHORE := [Vector2(72, -58), Vector2(86, -58), Vector2(93, -46), Vector2(95, -28), Vector2(92, -8), Vector2(92, 12)]


func run(main) -> void:
	m = main
	f = m.field
	say = QA.has("storysay")
	shots = QA.arg("storyshots")
	if shots != "":
		DirAccess.make_dir_recursive_absolute(shots)
	Growth.speed = "slow"
	Play.ready()
	Play.cfg.arrivals.first_families = 200                      # families come at the plain pace (five a day), so a story has people in it after a day or two
	m.get_viewport().disable_3d = true                          # the picture is not needed for the clicks, and takes seconds a frame without a graphics card
	var all := {3: _story_3, 4: _story_4, 5: _story_5, 10: _story_10}
	var names := {3: "Ctrl+Z when families live there", 4: "Ctrl+Z over a new lane", 5: "Ctrl+Y over a new building", 10: "Ctrl+Z after a cistern has brought cottages"}
	var want := QA.arg("stories")
	var good := 0
	var n := 0
	for id in all:
		if want != "" and not str(id) in want.split(","):
			continue
		n += 1
		fails = PackedStringArray()
		place = Vector2(94, -22)
		place_yaw = 60.0
		place_dist = 85.0
		shot_days = 6
		var t0 := Time.get_ticks_msec()
		await (all[id] as Callable).call()
		if shots != "":
			await _shot("story-%d" % id)
		good += int(fails.is_empty())
		print("Story %d, %s: %s (%.0f s)" % [id, names[id], "PASS" if fails.is_empty() else "FAIL: " + "; ".join(fails), (Time.get_ticks_msec() - t0) / 1000.0])
	print("Stories: %d of %d passed" % [good, n])
	m.get_tree().quit(0 if good == n else 1)


# ---------------------------------------------------------------- what a player does

func _frames(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


## A new game with a well and these lanes, and coin enough. The clock stands still but for _days.
func _town(lanes: Array) -> void:
	f.set_tool("select")
	f.new_game()
	f._cot_sig = {}
	PlotDraw.reset()
	f.place_service("fountain", WELL)
	Towns.book(0).purse = 5000
	for k in ["stone", "wood", "lime"]:
		Towns.book(0).stock[k] = 500
	for pts in lanes:
		f.plots.add_path(pts, false)
	f.refresh()
	f.finish_steps()
	f.show_town(0)
	await _frames(4)
	if f.game_ui:
		f.game_ui.update()
	await _frames(2)


## So many of the game's days go by (1.5 = a day and a half), as fast as they can be worked out.
func _days(n: float) -> void:
	var tick := float(Coin.cfg.rent.every_seconds) / 60.0
	for d in int(n):
		var was: int = Coin.rent_days
		var guard := 0
		while Coin.rent_days == was and guard < 200:
			guard += 1
			f._play_tick(tick)
		f.finish_steps()
		await _frames(1)
	for k in int(round((n - int(n)) * 60.0)):
		f._play_tick(tick)
	f.finish_steps()
	await _frames(1)


## The clock goes on until so many homes are lived in (three days at most).
func _until_homes(n: int) -> void:
	for k in 180:
		if _homes().size() >= n:
			break
		f._play_tick(float(Coin.cfg.rent.every_seconds) / 60.0)
	f.finish_steps()
	await _frames(1)


func _tool(id: String) -> void:
	if f.tool != id:
		await m._wl_tool(id)
	if f.tool != id:
		fails.append("the button '%s' did not answer (the tool is '%s')" % [id, f.tool])


## A spot beside a lane: `along` metres from its start, `out` metres out from its edge (side 1 or -1).
func _beside(li: int, along: float, side: float, out: float) -> Vector2:
	var ln: Dictionary = f.plots.lines[li]
	var k: int = clampi((ln.cum as PackedFloat32Array).bsearch(along), 0, ln.pts.size() - 1)
	return (ln.pts[k] as Vector2) + (ln.nrm[k] as Vector2) * side * (f.plots.half_w + out)


## Four corners of a shape along one side of a lane, from `a` to `b` metres along it and `deep` metres back.
func _along(li: int, a: float, b: float, side: float, deep := 13.0) -> Array:
	return [_beside(li, a, side, 0.1), _beside(li, b, side, 0.1), _beside(li, b, side, deep), _beside(li, a, side, deep)]


func _middle(spots: Array) -> Vector2:
	var c := Vector2.ZERO
	for q in spots:
		c += q
	return c / float(spots.size())


## The Plots tool: click these spots, then Enter. Returns the new shapes' ids.
func _draw(spots: Array, dist := 70.0) -> Array:
	await _tool("zone")
	if not PlotDraw.drawing.is_empty() or PlotDraw.picked >= 0:
		await m._in_key(KEY_ESCAPE)
	await m._in_look(_middle(spots), dist)
	var before := PlotDraw.zones.keys()
	for q in spots:
		var had: int = PlotDraw.drawing.size()
		await m._in_click(m._in_at(q))
		if PlotDraw.drawing.size() != had + 1:
			fails.append("a click at %s did not add a point" % str(q))
	await m._in_key(KEY_ENTER)
	await _frames(4)
	_heard()
	return PlotDraw.zones.keys().filter(func(z): return not before.has(z))


## The same without a window: for checks where the drawing itself is not what is looked at.
func _draw_quick(spots: Array) -> Array:
	f.set_tool("zone")
	var before := PlotDraw.zones.keys()
	PlotDraw.drawing = []
	for q in spots:
		f._hover = q
		f._hover_ok = true
		PlotDraw.drawing.append(f._zd_snapped())
	f.zd_finish()
	await _frames(1)
	_heard()
	return PlotDraw.zones.keys().filter(func(z): return not before.has(z))


func _heard() -> void:
	if say:
		print("  the game says: " + str(f.note))


## Ctrl + a key.
func _ctrl(code: Key) -> void:
	await m._pd_keyc(code, true)
	await _frames(4)
	_heard()


## One of the tool's round buttons, by a real click.
func _round(name: String) -> void:
	await _frames(2)
	if not await m._in_press(name):
		fails.append("the round button %s is not on the screen" % name)
	await _frames(4)
	_heard()


## The Roads tool: a lane by clicks, then Enter.
func _road(pts: Array, at: Vector2, dist := 90.0) -> int:
	await _tool("draw")
	await m._in_look(at, dist)
	var n0: int = f.plots.paths.size()
	for q in pts:
		await m._in_click(m._in_at(q))
	await m._in_key(KEY_ENTER)
	await _frames(6)
	f.finish_steps()
	await m._in_key(KEY_ESCAPE)
	await _frames(3)
	if f.plots.paths.size() != n0 + 1:
		fails.append("the lane was not drawn (%s)" % str(f.note))
	return f.plots.paths.size() - 1


func _build(kind: String, at: Vector2) -> void:
	await m._in_look(at, 60.0)
	var why: String = await m._in_build(kind)
	if why != "":
		fails.append("the Build menu: " + why)
		return
	var n0: int = f.services.size()
	await m._in_click(m._in_at(at))
	await _frames(4)
	f.finish_steps()
	if f.services.size() != n0 + 1:
		fails.append("the %s was not placed (%s)" % [kind, str(f.note)])
	await m._in_key(KEY_ESCAPE)


## A picture of what the story ends with, from above at a slant over `place`, at eleven: after it was judged the clock goes on until the
## houses being built stand (six days at most), and the story's words stay on the picture.
func _shot(tag: String) -> void:
	var said := str(f.note)
	if shot_days > 0:
		await _days(shot_days)
	QA.prep(m, 11.0)
	PlotDraw.picked = -1
	f.set_tool("select")
	QA.look(m, Vector3(place.x, maxf(f.height(place.x, place.y), 0.0), place.y), place_yaw, -48.0, place_dist, 50.0)
	m.get_viewport().disable_3d = false
	await QA.snap(m, "%s/%s.jpg" % [shots, tag], 12)
	m.get_viewport().disable_3d = true
	if say:
		print("  picture %s.jpg (the game last said '%s')" % [tag, said])


# ---------------------------------------------------------------- what is on the map

func check(cond: bool, what: String) -> void:
	if not cond:
		fails.append(what)


func _all_clear(list: Array, what: String) -> void:
	for t in _in_the_way(list):
		fails.append(what + t)


func _planned() -> Array:
	return PlotDraw.all_houses()


## Homes with a family, as the plots say and as they are drawn: {id: outline}.
func _homes() -> Dictionary:
	var out := {}
	for h in f.plots.houses:
		if h.kind != "annex" and int(Play.homes.get(f.house_id(h), 0)) > 0:
			out[f.house_id(h)] = h.poly
	return out


## How many of these plots stand on a lane, on a building, on a piazza or on another plot (more than `most` m2 of them).
func _in_the_way(list: Array, most := 0.5) -> PackedStringArray:
	var out := PackedStringArray()
	for h in list:
		var c: Vector2 = h.c
		for e in (h.poly as Array).size():
			var a: Vector2 = (h.poly[e] as Vector2).move_toward(c, 0.4)
			var b: Vector2 = (h.poly[(e + 1) % h.poly.size()] as Vector2).move_toward(c, 0.4)
			var on := false
			for k in 9:
				on = on or f.plots.lane_dist(a.lerp(b, k / 8.0)) < f.plots.half_w - 0.1
			if on:
				out.append("%s stands on a lane" % str(h.get("pid", h.c)))
				break
		for s in f.services:
			for sq in f.service_shapes(s):
				if _shared(h.poly, sq) > most:
					out.append("%s stands on the %s" % [str(h.get("pid", h.c)), str(s.kind)])
	for i in list.size():
		for j in range(i + 1, list.size()):
			if (list[i].c as Vector2).distance_to(list[j].c) < float(list[i].r) + float(list[j].r) and _shared(list[i].poly, list[j].poly) > most:
				out.append("%s and %s share %.1f m2" % [str(list[i].get("pid", list[i].c)), str(list[j].get("pid", list[j].c)), _shared(list[i].poly, list[j].poly)])
	return out


func _shared(p, q) -> float:
	var a := 0.0
	for x in Geometry2D.intersect_polygons(PackedVector2Array(p), PackedVector2Array(q)):
		a += absf(PlotDraw._area(x))
	return a


# ---------------------------------------------------------------- the stories

## Two shapes approved, families move in, two days later Ctrl+Z twice: the homes with families are all still there the next day.
func _story_3() -> void:
	await _town([SHORE])
	await _draw(_along(0, 24, 60, 1.0))
	await _round("Zone_hammer_all")
	await _draw(_along(0, 44, 77, -1.0, 9.0))
	await _round("Zone_hammer_all")
	var approved: int = Play.fixed.size()
	check(approved >= 8, "only %d houses were approved" % approved)
	await _until_homes(9)
	var before := _homes()
	var lived: int = before.size()
	check(lived >= 8 and lived < approved, "%d families in %d houses" % [lived, approved])
	await _tool("zone")
	await _ctrl(KEY_Z)
	await _ctrl(KEY_Z)
	var note := str(f.note)
	await _days(1)
	var after := _homes()
	for id in before:
		if not after.has(id):
			fails.append("the home %s and its family are gone" % id)
		elif after[id] != before[id]:
			fails.append("the home %s moved" % id)
	check(lived == approved or Play.fixed.size() < approved, "nothing was taken back, though some houses stood empty")
	_all_clear(Play.fixed.values() + _planned(), "")
	if say:
		print("  %d approved, %d homes with a family before and %d after, %d stored now, %d planned; it said '%s'" % [approved, lived, after.size(), Play.fixed.size(), _planned().size(), note])


## A plan binned, a side lane drawn where it was, then Ctrl+Z: no house comes back on to the lane.
func _story_4() -> void:
	await _town([SHORE])
	await _draw(_along(0, 24, 66, 1.0))
	var n := _planned().size()
	check(n >= 4, "only %d houses were planned" % n)
	await _round("Zone_bin_all")
	check(_planned().is_empty(), "the bin left %d houses" % _planned().size())
	await _road([_beside(0, 45, 1.0, -1.5), _beside(0, 45, 1.0, 12.0), _beside(0, 45, 1.0, 26.0)], _beside(0, 45, 1.0, 12.0))
	await _tool("zone")
	await _ctrl(KEY_Z)
	var back := _planned()
	check(back.size() > 0 and back.size() < n, "%d of %d houses came back" % [back.size(), n])
	_all_clear(back, "planned: ")
	await _round("Zone_hammer_all")
	_all_clear(Play.fixed.values(), "approved: ")
	if say:
		print("  %d planned, %d came back, %d approved" % [n, back.size(), Play.fixed.size()])


## A plan approved, taken back with Ctrl+Z, a store house put there, then Ctrl+Y: no house is built into the store house.
func _story_5() -> void:
	await _town([SHORE])
	await _draw(_along(0, 24, 66, 1.0))
	var n := _planned().size()
	await _round("Zone_hammer_all")
	check(Play.fixed.size() == n and n >= 4, "%d of %d approved" % [Play.fixed.size(), n])
	await _ctrl(KEY_Z)
	check(Play.fixed.is_empty() and _planned().size() == n, "Ctrl+Z left %d approved and %d planned" % [Play.fixed.size(), _planned().size()])
	await _build("store_house", _beside(0, 45, 1.0, 4.5))
	await _tool("zone")
	await _ctrl(KEY_Y)
	_all_clear(Play.fixed.values() + _planned(), "")
	var again: int = Play.fixed.size()
	check(again > 0 and again < n, "%d of %d approved again" % [again, n])
	await _days(2)
	_all_clear(f.plots.houses.filter(func(h): return h.kind != "annex"), "built: ")
	if say:
		print("  %d approved, %d after Ctrl+Y, %d built" % [n, again, f.plots.houses.filter(func(h): return h.kind != "annex").size()])


## Two houses approved, a cistern built, cottages come and families move in: one Ctrl+Z takes no cottage away.
func _story_10() -> void:
	place = Vector2(82, 24)
	await _town([SHORE, [Vector2(92, 12), Vector2(90, 26), Vector2(84, 40), Vector2(72, 46), Vector2(56, 44)]])
	await _draw(_along(0, 24, 38, 1.0))
	await _round("Zone_hammer_all")
	var mine: Array = Play.fixed.keys()
	check(mine.size() >= 1, "no house was approved")
	await _build("cistern", Vector2(78, 30))
	await _days(4)
	var cots: Array = Play.fixed.keys().filter(func(id): return str(id).begins_with("cot:"))
	check(cots.size() >= 2, "only %d cottages came" % cots.size())
	var lived: Array = cots.filter(func(id): return int(Play.homes.get(id, 0)) > 0)
	check(lived.size() >= 1, "no family moved into a cottage")
	await _tool("zone")
	await _ctrl(KEY_Z)
	await _days(1)
	var gone: Array = cots.filter(func(id): return not Play.fixed.has(id))
	check(gone.is_empty(), "%d of %d cottages are gone, %d of them with a family" % [gone.size(), cots.size(), gone.filter(func(id): return id in lived).size()])
	if say:
		print("  %d houses, %d cottages, %d of them with a family; %d gone" % [mine.size(), cots.size(), lived.size(), gone.size()])
