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

static var loading := {}               # set by a story that wants a saved game loaded: {"slot", and what it wants to know afterwards}; it is then called again
var after := {}                        # the same, once the game is loaded ({} = the story is at its beginning)

const WELL := Vector2(66, -66)         # the spring in the port's cove, as in the scripted game
const SHORE := [Vector2(72, -58), Vector2(86, -58), Vector2(93, -46), Vector2(95, -28), Vector2(92, -8), Vector2(92, 12)]


func run(main) -> void:
	m = main
	f = m.field
	say = QA.has("storysay")
	shots = QA.arg("storyshots", QA.arg("drawtest"))            # (--drawtest=<dir>, the old draw test's flag, starts the stories since C1)
	if shots != "":
		DirAccess.make_dir_recursive_absolute(shots)
	Growth.speed = "slow"
	Play.ready()
	Play.cfg.arrivals.first_families = 200                      # families come at the plain pace (five a day), so a story has people in it after a day or two
	m.get_viewport().disable_3d = true                          # the picture is not needed for the clicks, and takes seconds a frame without a graphics card
	var all := {1: _story_1, 2: _story_2, 3: _story_3, 4: _story_4, 5: _story_5, 6: _story_6, 7: _story_7, 8: _story_8, 9: _story_9, 10: _story_10, 11: _story_11, 12: _story_12, 13: _story_13, 14: _story_14}
	var names := {1: "a lane drawn from either end", 2: "a loop before or after its road", 3: "Ctrl+Z when families live there", 4: "Ctrl+Z over a new lane", 5: "Ctrl+Y over a new building", 6: "no two houses on one spot", 7: "a shape where no house fits", 8: "plus, then minus, on a bend", 9: "pieces and paving after a new lane and a load", 10: "Ctrl+Z after a cistern has brought cottages", 11: "points, buttons and pieces in the Plots tool", 12: "a pause before the next family", 13: "terrace walls drawn, taken back, joined, pulled down and loaded", 14: "stairs the player places himself"}
	var want := QA.arg("stories")
	after = loading                                            # a story loaded a game, and this script was started again: on from there
	loading = {}
	var good := int(after.get("good", 0))
	var n := int(after.get("n", 1)) - 1
	for id in all:
		if want != "" and not str(id) in want.split(",") or id < int(after.get("id", 0)):
			continue
		n += 1
		fails = PackedStringArray(after.get("fails", []))
		place = Vector2(94, -22)
		place_yaw = 60.0
		place_dist = 85.0
		shot_days = 6
		PlotRows.off = "--oldrows" in OS.get_cmdline_user_args() or id in [9, 11]   # (B1: these two are about added pieces, and the tidier rows leave none on their ground)
		var t0 := Time.get_ticks_msec()
		await (all[id] as Callable).call()
		if not loading.is_empty():
			loading.merge({"id": id, "good": good, "n": n, "fails": fails})
			f.load_game(str(loading.slot))
			return
		after = {}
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
func _town(lanes: Array, well := true) -> void:
	f.set_tool("select")
	f.new_game()
	f._cot_sig = {}
	PlotDraw.reset()
	if well:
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
		await m.play("play_test")._wl_tool(id)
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


## The Plots tool: click these spots (Shift held from the fourth on), then Enter. Returns the new shapes' ids.
func _draw(spots: Array, dist := 70.0) -> Array:
	await _tool("zone")
	if not PlotDraw.drawing.is_empty() or PlotDraw.picked >= 0:
		await m.play("play_test")._in_key(KEY_ESCAPE)
	await m.play("play_test")._in_look(_middle(spots), dist)
	var before := PlotDraw.zones.keys()
	for q in spots:
		var had: int = PlotDraw.drawing.size()
		await m.play("play_test")._in_click(m.play("play_test")._in_at(q), MOUSE_BUTTON_LEFT, had >= 3)
		if PlotDraw.drawing.size() != had + 1:
			fails.append("a click at %s did not add a point" % str(q))
	await m.play("play_test")._in_key(KEY_ENTER)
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
	await m.play("drawn_plots")._pd_keyc(code, true)
	await _frames(4)
	_heard()


## One of the tool's round buttons, by a real click.
func _round(name: String) -> void:
	await _frames(2)
	if not await m.play("play_test")._in_press(name):
		fails.append("the round button %s is not on the screen" % name)
	await _frames(4)
	_heard()


## The Roads tool: a lane by clicks, then Enter.
func _road(pts: Array, at: Vector2, dist := 90.0) -> int:
	await _tool("draw")
	await m.play("play_test")._in_look(at, dist)
	var n0: int = f.plots.paths.size()
	for q in pts:
		await m.play("play_test")._in_click(m.play("play_test")._in_at(q))
	await m.play("play_test")._in_key(KEY_ENTER)
	await _frames(6)
	f.finish_steps()
	await m.play("play_test")._in_key(KEY_ESCAPE)
	await _frames(3)
	if f.plots.paths.size() != n0 + 1:
		fails.append("the lane was not drawn (%s)" % str(f.note))
	return f.plots.paths.size() - 1


func _build(kind: String, at: Vector2) -> void:
	await m.play("play_test")._in_look(at, 60.0)
	var why: String = await m.play("play_test")._in_build(kind)
	if why != "":
		fails.append("the Build menu: " + why)
		return
	var n0: int = f.services.size()
	await m.play("play_test")._in_click(m.play("play_test")._in_at(at))
	await _frames(4)
	f.finish_steps()
	if f.services.size() != n0 + 1:
		fails.append("the %s was not placed (%s)" % [kind, str(f.note)])
	await m.play("play_test")._in_key(KEY_ESCAPE)


## A picture of what the story ends with, from above at a slant over `place`, at eleven: after it was judged the clock goes on until the
## houses being built stand (six days at most), and the story's words stay on the picture.
func _shot(tag: String) -> void:
	var said := str(f.note)
	if shot_days > 0:
		await _days(shot_days)
	PlotDraw.picked = -1
	f.set_tool("select")
	var screen := _screen()
	QA.prep(m, 11.0)
	QA.look(m, Vector3(place.x, maxf(f.height(place.x, place.y), 0.0), place.y), place_yaw, -48.0, place_dist, 50.0)
	await _snap(tag, screen)
	if say:
		print("  picture %s.jpg (the game last said '%s')" % [tag, said])


## A picture of the plan as it is now, straight down over `place`; then the screen is put back as it was.
func _plan_shot(tag: String) -> void:
	var screen := _screen()
	QA.prep(m, 11.0)
	f.empty_mi.visible = true
	QA.look(m, Vector3(place.x, maxf(f.height(place.x, place.y), 0.0), place.y), 0.0, -89.0, place_dist, 45.0)
	await _snap(tag, screen)


## What QA.prep hides for a picture, as it is now: [[node, seen or not], ...], and whether the sun goes round.
func _screen() -> Array:
	var seen := [m.sun_follows]
	for n in [m.get_node_or_null("UI"), m.sea_map, f.get_node_or_null("PlotUI"), f.empty_mi, f.preview_mi] + (f.game_ui.get_children() if f.game_ui else []):
		if n is CanvasItem or n is CanvasLayer or n is Node3D:
			seen.append([n, n.visible])
	return seen


func _snap(tag: String, screen: Array) -> void:
	m.get_viewport().disable_3d = false
	await QA.snap(m, "%s/%s.jpg" % [shots, tag], 12)
	m.get_viewport().disable_3d = true
	if f.game_ui:
		f.game_ui.hidden = false
	for x in screen.slice(1):
		x[0].visible = x[1]
	m.sun_follows = screen[0]
	if f.game_ui:
		f.game_ui.update()
	await _frames(2)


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


## Whether a spot is on a lane. A lane ends flat: just behind its end is free ground.
func _on_lane(q: Vector2) -> bool:
	for l in f.plots.lines:
		var pts: Array = l.pts
		for i in range(1, pts.size()):
			var a: Vector2 = pts[i - 1]
			var b: Vector2 = pts[i]
			var u := (q - a).dot(b - a) / maxf((b - a).length_squared(), 0.0001)
			if (u < 0.0 and i == 1 and not l.closed) or (u > 1.0 and i == pts.size() - 1 and not l.closed):
				continue
			if a.lerp(b, clampf(u, 0.0, 1.0)).distance_to(q) < f.plots.half_w - 0.1:
				return true
	return false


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
				on = on or _on_lane(a.lerp(b, k / 8.0))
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

## The same bent lane drawn from the main road inwards, then from its far end outwards, each with the same shape over it: about as many
## houses both ways (a row is laid out from the start of its lane, so one or two may differ).
func _story_1() -> void:
	place = Vector2(72, -21)
	place_dist = 70.0
	var side := [Vector2(95, -28), Vector2(84, -30), Vector2(74, -27), Vector2(67, -19), Vector2(66, -8)]
	var shape := [Vector2(88, -43), Vector2(70, -43), Vector2(54, -29), Vector2(52, -8), Vector2(62, 2), Vector2(78, -2), Vector2(88, -14)]
	var got := []
	for way in 2:
		await _town([SHORE])
		await _road(side if way == 0 else _turned(side), Vector2(80, -20), 80.0)
		await _draw(shape, 80.0)
		got.append(_planned().size())
		_all_clear(_planned(), "drawn %s: " % ["inwards", "outwards"][way])
		if shots != "":
			await _plan_shot("story-1-%s" % ["inwards", "outwards"][way])
		await _there_and_back("drawn %s: " % ["inwards", "outwards"][way])
	check(got.min() >= 8, "only %d houses" % got.min())
	check(got.max() - got.min() <= 2, "%d houses when the lane is drawn inwards, %d outwards" % got)
	if say:
		print("  %d houses with the lane drawn inwards, %d outwards" % got)


## A loop and its road, in either order, each with the same shape over them: about as many houses both ways.
func _story_2() -> void:
	place = Vector2(73, -37)
	place_dist = 70.0
	var loop := []                                              # (no well in this town: with one, its reach ends half way round the loop)
	for k in 11:
		loop.append(Vector2(74, -38) + Vector2.from_angle(deg_to_rad(-25.0 + 29.0 * k)) * 11.0)
	var road := [Vector2(84, -58), Vector2(82, -53), Vector2(80.7, -49.7), Vector2(73, -49)]
	var shape := [Vector2(89, -46), Vector2(88, -31), Vector2(80, -17), Vector2(62, -18), Vector2(51, -34), Vector2(56, -50), Vector2(70, -55), Vector2(86, -55)]
	var got := []
	for way in 2:
		await _town([SHORE], false)
		for l in ([loop, road] if way == 0 else [road, loop]):
			await _road(l, Vector2(77, -38), 80.0)
		await _draw(shape, 85.0)
		got.append(_planned().size())
		_all_clear(_planned(), "drawn %s: " % ["loop first", "road first"][way])
		if shots != "":
			await _plan_shot("story-2-%s" % ["loop-first", "road-first"][way])
		await _there_and_back("drawn %s: " % ["loop first", "road first"][way])
	check(got.min() >= 18, "only %d houses" % got.min())
	check(got.max() - got.min() <= 3, "%d houses with the loop drawn first, %d with its road first" % got)
	if say:
		print("  %d houses with the loop drawn first, %d with its road first" % got)


## The whole plan approved, Ctrl+Z, Ctrl+Y, Ctrl+Z, with nothing changed in between: every house is there each time, just as it was planned.
func _there_and_back(what: String) -> void:
	var was := {}
	for h in _planned():
		was[str(h.pid)] = str(h.poly)
	await _round("Zone_hammer_all")
	for step in [["approved", 0], ["Ctrl+Z", KEY_Z], ["Ctrl+Y", KEY_Y], ["Ctrl+Z again", KEY_Z]]:
		if int(step[1]) != 0:
			await _ctrl(step[1])
		var now := {}
		for h in (_planned() if str(step[0]).begins_with("Ctrl+Z") else Play.fixed.values()):
			now[str(h.pid)] = str(h.poly)
		var gone := was.keys().filter(func(id): return now.get(id, "") != was[id]).size()
		if gone > 0 or now.size() != was.size():
			fails.append("%s%s: %d of %d houses are not as they were" % [what, step[0], maxi(gone, absi(now.size() - was.size())), was.size()])


func _turned(list: Array) -> Array:
	var out := list.duplicate()
	out.reverse()
	return out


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


## Three lanes that cross on open ground, and a shape over them: no two houses, and no house and added piece, on one spot. (Found among 1,500
## made-up layouts: a leftover of 113 m2 in which two houses stood already became a house as well.)
func _story_6() -> void:
	place = Vector2(23, -120)
	place_dist = 85.0
	shot_days = 0
	await _town([[Vector2(-13.6, -129.4), Vector2(58.4, -130.6)], [Vector2(-13.3, -109.5), Vector2(58.7, -112.4)], [Vector2(19.8, -156), Vector2(21, -84)]], false)
	await _draw([Vector2(47.2, -125.5), Vector2(36.8, -103.3), Vector2(7.6, -100.6), Vector2(-2.4, -118.6), Vector2(13.6, -144), Vector2(32.7, -143.7)], 85.0)
	var all := []
	for h in _planned():
		all.append(h)
		all.append_array(h.annexes)
	check(_planned().size() >= 8, "only %d houses" % _planned().size())
	_all_clear(all, "")
	if shots != "":
		await _plan_shot("story-6-plan")
	if say:
		print("  %d houses and %d added pieces" % [_planned().size(), all.size() - _planned().size()])


## A shape on ground too far from water: no house fits. It stays, so that it can be pulled to better ground; it lays no paving; the bin takes it
## away, also after a save and a load; and then the ground is free to draw on again.
func _story_7() -> void:
	place = Vector2(76, 28)
	shot_days = 0
	var shape := [Vector2(90, 23), Vector2(76, 20), Vector2(62, 18), Vector2(56, 30), Vector2(64, 42), Vector2(80, 46), Vector2(89, 43)]
	if after.is_empty():
		await _town([SHORE, [Vector2(92, 12), Vector2(92, 30), Vector2(90, 46), Vector2(80, 58)], [Vector2(92, 28), Vector2(80, 26), Vector2(68, 24), Vector2(59, 22)]])
		await _draw(shape, 80.0)
		var n: int = PlotDraw.zones.size()
		check(n > 0 and _planned().is_empty() and "No houses fit here" in str(f.note), "%d shapes, %d houses, and the game says '%s'" % [n, _planned().size(), f.note])
		check(_strips().is_empty(), "%d strips of paving, and no house" % _strips().size())
		if shots != "":
			await _plan_shot("story-7-plan")
		await _round("Zone_bin_all")
		check(PlotDraw.zones.is_empty(), "the bin left the shape")
		if PlotDraw.zones.is_empty():
			await _ctrl(KEY_Z)
			check(PlotDraw.zones.size() == n and _strips().is_empty(), "Ctrl+Z gives %d shapes and %d strips of paving" % [PlotDraw.zones.size(), _strips().size()])
		f.save_game("story-7")
		loading = {"slot": "story-7"}
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path("story-7")))
	await _tool("zone")
	await m.play("play_test")._in_look(place, 80.0)
	await m.play("play_test")._in_click(m.play("play_test")._in_at(Vector2(72, 33)))
	check(PlotDraw.picked >= 0, "a click does not pick the shape after a load")
	await _round("Zone_bin_all")
	check(PlotDraw.zones.is_empty(), "the bin left the shape after a load")
	check(not (await _draw(shape, 80.0)).is_empty(), "its ground cannot be drawn on again (%s)" % f.note)


## A row round the outside of a strong bend: plus gives one house more, minus one fewer, as often as they are pressed, and nothing overlaps.
func _story_8() -> void:
	place = Vector2(72, -36)
	place_dist = 70.0
	var c := Vector2(80, -34)                                   # the middle of the bend; the row stands on the far side of the lane
	await _town([SHORE, [Vector2(94, -44), Vector2(80, -44), Vector2(75, -43), Vector2(71, -39), Vector2(70, -34), Vector2(71, -29), Vector2(75, -25), Vector2(80, -24)]])
	var side := 1.0 if _beside(1, 30, 1.0, 5.0).distance_to(c) > _beside(1, 30, -1.0, 5.0).distance_to(c) else -1.0
	var shape := []
	for a in [12, 20, 28, 37, 45]:                              # (points along the lane, so that the shape follows its bend)
		shape.append(_beside(1, a, side, 0.1))
	for a in [45, 40, 34, 28, 23, 18, 12]:
		shape.append(_beside(1, a, side, 11.0))
	await _draw(shape, 95.0)
	var n := _planned().size()
	var turned := 0.0
	for g in _planned():
		for h in _planned():
			turned = maxf(turned, absf(angle_difference(g.back.angle(), h.back.angle())))
	check(n >= 5 and turned > deg_to_rad(95.0), "%d houses, turned %d degrees: not the bend this is about" % [n, rad_to_deg(turned)])
	for step in [["Zone_plus", 1], ["Zone_minus", 0], ["Zone_minus", -1], ["Zone_plus", 0], ["Zone_plus", 1]]:
		await _round(step[0])
		if _planned().size() != n + int(step[1]):
			fails.append("%s: %d houses, not %d (%s)" % [step[0], _planned().size(), n + int(step[1]), f.zd_more_why(1 if step[0] == "Zone_plus" else -1)])
			break
		_all_clear(_planned(), "%s, %d houses: " % [step[0], _planned().size()])
	if shots != "":
		await _plan_shot("story-8-plan")
	if say:
		print("  %d houses, turned %d degrees" % [n, rad_to_deg(turned)])


## Houses with added pieces and paving are approved; a lane is drawn elsewhere, days go by, the town is saved and loaded: every piece and every
## strip of paving is still there. A shape that is binned takes its paving with it, and Ctrl+Z puts nothing there twice.
func _story_9() -> void:
	place = Vector2(74, -40)
	place_dist = 70.0
	if after.is_empty():
		await _town([SHORE, [Vector2(93, -42), Vector2(83, -36), Vector2(73, -29), Vector2(62, -23)]])
		await _draw([Vector2(93.4, -33), Vector2(79, -22), Vector2(61, -26), Vector2(53, -42), Vector2(61, -58), Vector2(79.8, -62.3), Vector2(92.8, -50.9)], 85.0)
		var mine := _planned().map(func(h): return str(h.pid))
		var planned := _pieces(mine)
		var paved := _strips()
		check(_size(planned) >= 2 and paved.size() >= 2, "the plan has only %d pieces and %d strips of paving: nothing to look at" % [_size(planned), paved.size()])
		await _round("Zone_hammer_all")
		check(Play.fixed.size() == mine.size() and mine.size() >= 6, "%d of %d approved" % [Play.fixed.size(), mine.size()])
		_same(planned, paved, mine, "once approved")
		await _ctrl(KEY_Z)
		_same(planned, paved, mine, "after Ctrl+Z")
		await _ctrl(KEY_Y)
		_same(planned, paved, mine, "after Ctrl+Y")
		await _road([_beside(0, 78, 1.0, -1.5), _beside(0, 78, 1.0, 12.0), _beside(0, 78, 1.0, 20.0)], _beside(0, 78, 1.0, 8.0))
		_same(planned, paved, mine, "after a new lane")
		var before := _strips()                                 # a shape that is binned takes its paving with it
		await _draw(_along(0, 6, 34, 1.0), 60.0)
		await _tool("zone")
		await _round("Zone_bin_all")
		check(_planned().is_empty(), "the bin left %d houses" % _planned().size())
		check(_strips().keys().all(func(k): return before.has(k)), "a binned shape left its paving")
		await _days(4)
		_same(planned, paved, mine, "after four days")
		check(f.plots.houses.any(func(h): return h.kind == "annex" and h.has("of_pid")), "no added piece was built")
		f.save_game("story-9")
		loading = {"slot": "story-9", "planned": planned, "paved": paved, "mine": mine}
		return
	_same(after.planned, after.paved, after.mine, "after a save and a load")
	await _days(1)
	_same(after.planned, after.paved, after.mine, "a day after the load")
	await _tool("zone")
	await _road([_beside(0, 84, -1.0, -1.5), _beside(0, 84, -1.0, 7.0)], _beside(0, 84, 1.0, 4.0))
	_same(after.planned, after.paved, after.mine, "after another lane")
	if say:
		print("  %d houses, %d pieces and %d strips of paving kept" % [after.mine.size(), _size(after.planned), after.paved.size()])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path("story-9")))


## The pieces added to these houses, as the plan has them: {id: [outline, ...]}.
func _pieces(mine: Array) -> Dictionary:
	var out := {}
	for h in f._planned:
		if h.kind == "annex" and str(h.get("of_pid", "")) in mine:
			if not out.has(str(h.of_pid)):
				out[str(h.of_pid)] = []
			out[str(h.of_pid)].append(str(h.poly))
	return out


func _size(d: Dictionary) -> int:
	return d.values().reduce(func(n, x): return n + x.size(), 0)


## The paving laid out with the houses: strip -> how many times it lies there.
func _strips() -> Dictionary:
	var out := {}
	for w in f.plots.strips:
		out[str(w)] = int(out.get(str(w), 0)) + 1
	return out


func _same(pieces: Dictionary, paved: Dictionary, mine: Array, when: String) -> void:
	var now := _pieces(mine)
	if str(now) != str(pieces):
		fails.append("%s: %d added pieces, not %d" % [when, _size(now), _size(pieces)])
	var there := _strips()
	var gone := paved.keys().filter(func(k): return not there.has(k)).size()
	if gone > 0:
		fails.append("%s: %d of %d strips of paving are gone" % [when, gone, paved.size()])
	var twice := there.values().filter(func(k): return k > 1).size()
	if twice > 0:
		fails.append("%s: %d strips of paving lie there twice" % [when, twice])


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


## Small things in the Plots tool (A9): zoomed in, a lane catches a point from 2.5 m and X turns that off; no round button takes a click meant
## for the next point, and the tick still works; plus and minus keep the added pieces; and the words count the whole shape.
func _story_11() -> void:
	place = Vector2(74, -40)
	place_dist = 70.0
	await _town([SHORE, [Vector2(93, -42), Vector2(84, -34), Vector2(75, -26), Vector2(66, -18)]])
	await _tool("zone")
	var near := _beside(1, 16, 1.0, 2.2)                        # 2.2 m from the edge of the lane, seen from close by
	await m.play("play_test")._in_look(near, 22.0)
	for on in [true, false]:
		if not on:
			await m.play("play_test")._in_key(KEY_X)
		await m.play("play_test")._in_click(m.play("play_test")._in_at(near))
		var ring := str(PlotDraw.drawing[-1].ring) if not PlotDraw.drawing.is_empty() else "no point"
		check(ring.begins_with("l1") if on else ring == "", "catching %s: a point 2.2 m from the lane is on '%s'" % ["on" if on else "off", ring])
		await m.play("play_test")._in_key(KEY_ESCAPE)
	await m.play("play_test")._in_key(KEY_X)
	await _tool("zone")
	await m.play("play_test")._in_look(Vector2(72, -46), 70.0)                      # each next point just where the buttons stood, or have just come
	var c: Vector2 = m.get_viewport().get_visible_rect().size * 0.5
	var spots := [c, c + Vector2(-109, -100), c + Vector2(-230, 40)]
	for k in 5:
		var at: Vector2 = spots[k] if k < 3 else f._zd_spot_shown
		await m.play("play_test")._in_click(at, MOUSE_BUTTON_LEFT, k >= 3)
		if PlotDraw.drawing.size() != k + 1:
			fails.append("click %d of the shape, where the round buttons are, did not add a point (%d points)" % [k + 1, PlotDraw.drawing.size()])
			break
	await m.get_tree().create_timer(0.5).timeout
	var n0: int = PlotDraw.zones.size()
	await _round("Zone_tick")
	check(PlotDraw.drawing.is_empty() and PlotDraw.zones.size() > n0, "the tick did not finish the shape")
	await _ctrl(KEY_Z)
	await m.play("play_test")._in_key(KEY_ESCAPE)
	PlotDraw.reset()
	f.replan_plots()
	await _draw([Vector2(93.4, -33), Vector2(79, -22), Vector2(61, -26), Vector2(53, -42), Vector2(61, -58), Vector2(79.8, -62.3), Vector2(92.8, -50.9)], 85.0)
	var tried := 0
	for zid in PlotDraw.zones.keys():
		PlotDraw.picked = zid
		f._zd_changed()
		var was := _size(_pieces((PlotDraw.zones[zid].houses as Dictionary).keys()))
		if was == 0 or f.zd_more_why(1) != "":
			continue
		tried += 1
		var got := []
		for b in ["Zone_plus", "Zone_minus"]:
			await _round(b)
			got.append(_size(_pieces((PlotDraw.zones[zid].houses as Dictionary).keys())))
			check(str(_planned().size()) + " in the whole shape" in str(f.note), "after %s the game says '%s' (%d houses planned)" % [b, f.note, _planned().size()])
		check(got[1] >= was, "%d added pieces, %d after plus, %d after minus" % [was, got[0], got[1]])
		if say:
			print("  %d added pieces, %d after plus, %d after minus" % [was, got[0], got[1]])
	check(tried > 0, "no part of the shape has an added piece and room for a house more")


## C1 (v1.354): he pauses, to look round or to draw, and goes on: the wait for the next family goes on from where it was. (It began again from
## nothing at every pause, and the next family can take minutes: who paused often got none.)
func _story_12() -> void:
	place = Vector2(82, -50)
	await _town([SHORE])
	await _draw(_along(0, 4, 24, -1.0))
	await _round("Zone_hammer_all")
	var b: Dictionary = Towns.book(0)
	check(int(Play.room_by.get(0, 0)) > 0, "no free place for a family")
	b.grow_t = 0.0
	f._play_tick(10.0)
	var was := float(b.grow_t)
	Growth.speed = "paused"                                     # (Menu: Families arrive)
	f._play_tick(10.0)
	await _frames(3)
	var then := float(b.grow_t)
	Growth.speed = "slow"
	f._play_tick(5.0)
	check(was >= 9.9 and absf(then - was) < 0.1, "%.0f s of the wait for the next family had gone by before a pause, %.0f s after it" % [was, then])
	check(float(b.grow_t) >= was + 4.9, "after the pause the wait does not go on (%.0f s)" % float(b.grow_t))
	if say:
		print("  waited %.1f s, after a pause %.1f s, 5 s later %.1f s" % [was, then, float(b.grow_t)])


## K7: the Terraces tool with the mouse and the keys: Backspace, Esc, another tool in the middle; building with the hammer, a right-click and Enter; Ctrl+Z; a wall
## made longer; too little stone; the card and its button; the tool that takes things away; and walls in a saved game.
func _story_13() -> void:
	place = Vector2(84, 20)
	place_dist = 60.0
	if not after.is_empty():
		var words := []
		for w in Terraces.walls:
			words.append([w.K, w.line.size(), snappedf(w.len, 0.01), w.paid, w.crop])
		check(str(words) == after.walls and Terraces.walls.size() > 0, "saved %s, loaded %s" % [after.walls, words])
		check(absf(PlotField.height(place.x, place.y) - float(after.y)) < 0.001, "the ground is %.2f m high, it was %.2f" % [PlotField.height(place.x, place.y), after.y])
		check(Terraces.at_work and Terraces.under_way(Terraces.walls[-1]), "N17: the wall that was being built when he saved is not being built any more")
		f.terraces().done_now()
		f.terrace_view.all_now()
		check(not Terraces.at_work and not f.trees._own_batches.is_empty(), "the lemon trees are not there when it is finished")
		f.new_game()
		await _frames(3)
		f.terrace_view.all_now()
		check(f.trees._own_batches.is_empty(), "a new game still has the old terraces' trees")
		check(Terraces.walls.is_empty() and absf(PlotField.height(place.x, place.y) - PlotField.bare_height(place.x, place.y)) < 0.001, "a new game still has the old walls")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path("story-13")))
		return
	await _town([SHORE])
	var book: Dictionary = Towns.book(0)
	var at := Terraces.snap(place)
	var line := Terraces.run(at, false, 14.0)
	line.reverse()
	line.append_array(Terraces.run(at, true, 34.0))
	var acc := Terraces.lengths(line)
	var on := func(s: float) -> Vector2: return Terraces.at_length(line, acc, s)
	var P = m.play("play_test")
	var press := func(q: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
		await P._in_click(P._in_at(q), button)
		if say:
			print("  told: " + f.terraces().said)
			print("  a click at %s, on the screen %s; the pointer is over %s" % [q, P._in_at(q), f._hover])
		await _frames(2)
		_heard()
	await P._in_look(place, 60.0)
	await P._in_key(KEY_I)
	check(f.tool == "terrace", "the key I does not pick the tool")
	await P._in_key(KEY_I)
	check(f.tool == "select", "the key I does not put it away")
	await _tool("terrace")
	var y0 := PlotField.height(place.x, place.y)
	# ---- begun and given up
	await press.call(on.call(3.0))
	check(f.terraces().drawing(), "the first click did not begin a wall (%s)" % f.terraces().said)
	await press.call(on.call(5.0))
	check(Terraces.walls.is_empty() and f.terraces().drawing(), "a wall of 2 m was built, or given up")
	await P._in_key(KEY_BACKSPACE)
	check(not f.terraces().drawing() and f.tool == "terrace", "Backspace did not take the start back")
	await press.call(on.call(3.0))
	await P._in_key(KEY_ESCAPE)
	check(not f.terraces().drawing() and f.tool == "terrace", "Esc did not give the wall up")
	await press.call(on.call(3.0))
	await _tool("draw")
	check(f.terraces().draft == null and Terraces.walls.is_empty(), "another tool left a half-drawn wall")
	await _tool("terrace")
	check(not f.terraces().drawing(), "the half-drawn wall came back")
	# ---- what to plant: chosen in the tool's row, and kept
	await P._in_press("Terrace_Lemons")
	check(f.terraces().crop == "lemons" and f.tool == "terrace", "the button Lemons did not answer (%s)" % f.terraces().crop)
	# ---- built, taken back, built again
	var stone := int(book.stock.stone)
	await press.call(on.call(3.0))
	await P._in_move(P._in_at(on.call(20.0)))
	check("m deep" in f.note and "lemon trees" in f.note, "the words of the preview: %s" % f.note)
	await _snap13("a-preview")
	await press.call(on.call(20.0))
	check(Terraces.walls.is_empty() and f.terraces().plans.up and int(book.stock.stone) == stone, "TH1: the second click made no plan (%s)" % f.terraces().said)
	await P._in_press("Terrace_build")
	check(Terraces.walls.size() == 1 and not f.terraces().plans.up, "the hammer built no wall (%s)" % f.terraces().said)
	check(int(book.stock.stone) < stone and int(book.stock.stone) >= stone - 6, "it cost %d stone" % (stone - int(book.stock.stone)))
	await _ctrl(KEY_Z)
	check(Terraces.walls.is_empty() and int(book.stock.stone) == stone and PlotField.height(place.x, place.y) == y0, "Ctrl+Z: %d walls, %d of %d stone, the ground %.2f m, was %.2f" % [Terraces.walls.size(), int(book.stock.stone), stone, PlotField.height(place.x, place.y), y0])
	await press.call(on.call(3.0))
	await P._in_move(P._in_at(on.call(20.0)))
	await P._in_key(KEY_ENTER)
	await P._in_key(KEY_ENTER)
	check(Terraces.walls.size() == 1, "Enter built no wall (%s)" % f.terraces().said)
	check(Terraces.under_way(Terraces.walls[0]) and str(Terraces.walls[0].crop) == "", "N17: it stood at once ('%s')" % f.terraces().said)
	f.terraces().done_now()
	var trees := func() -> int: return f.trees._own_batches.values().reduce(func(n, b): return n + b.at.size(), 0)
	f.terrace_view.all_now()
	check(Terraces.walls[0].crop == "lemons" and trees.call() > 2, "planted with '%s': %d trees" % [Terraces.walls[0].crop, trees.call()])
	# ---- made longer, with a right-click; and back
	var long: float = Terraces.walls[0].len if not Terraces.walls.is_empty() else 0.0
	var paid := int(book.stock.stone)
	await press.call(on.call(20.0))
	await P._in_move(P._in_at(on.call(33.0)))
	await press.call(on.call(33.0), MOUSE_BUTTON_RIGHT)
	await press.call(on.call(33.0), MOUSE_BUTTON_RIGHT)
	check(Terraces.walls.size() == 2 and Terraces.walls[0].crop == "lemons" and Terraces.under_way(Terraces.walls[1]), "N17: the new piece is not built beside the old one (%d walls)" % Terraces.walls.size())
	f.terraces().done_now()
	check(Terraces.walls.size() == 1 and Terraces.walls[0].len > long + 8.0, "going on from its end: %d walls, the first %.1f m (it was %.1f)" % [Terraces.walls.size(), Terraces.walls[0].len, long])
	check(paid - int(book.stock.stone) <= 5, "the longer part cost %d stone" % (paid - int(book.stock.stone)))
	await _ctrl(KEY_Z)
	check(Terraces.walls.size() == 1 and absf(Terraces.walls[0].len - long) < 0.01 and int(book.stock.stone) == paid, "Ctrl+Z after going on: %d walls of %.1f m, was %.1f" % [Terraces.walls.size(), Terraces.walls[0].len, long])
	# ---- too little stone
	book.stock["stone"] = 1
	await press.call(on.call(30.0))
	await press.call(on.call(41.0))
	await P._in_press("Terrace_build")
	check(Terraces.walls.size() == 2 and "Marked out the terrace wall" in f.terraces().said and HarbourSite.is_one(Terraces.walls[-1]), "N17: with 1 stone it is not begun: %d walls, '%s'" % [Terraces.walls.size(), f.terraces().said])
	f._play_tick(1.5)                                          # (O11 step 6: a carrier may be on the road with it: he turns round and brings it back)
	await _ctrl(KEY_Z)
	var on_road := 0
	for T in LiveFish.towns.values():
		for ld in T.loads:
			on_road += int(ld.n) if str(ld.from).begins_with("site:") and LiveFish.food_of(ld.items[0]) == "stone" else 0
		for k in T.places:
			on_road += LiveFish.held_food(T, k, "stone") if str(k).begins_with("site:") else 0
	print("Story 13: 1 stone: %d in store, %d still on its way back" % [int(book.stock.stone), on_road])
	check(Terraces.walls.size() == 1 and int(book.stock.stone) + on_road == 1, "Ctrl+Z of a wall begun with too little: %d walls, %d stone, %d on its way back" % [Terraces.walls.size(), int(book.stock.stone), on_road])
	book.stock["stone"] = 100
	# ---- one above it
	var above := Terraces.snap(place, at.K + 1)
	var up := Terraces.run(above, false, 8.0)
	var on2 := Terraces.run(above, true, 8.0)
	await press.call(up[-1])
	await press.call(on2[-1])
	await P._in_press("Terrace_build")
	f.terraces().done_now()
	check(Terraces.walls.size() == 2, "no second wall above the first (%s)" % f.terraces().said)
	while f.terrace_view.busy():
		await _frames(1)
	await _snap13("b-two")
	# ---- its card, and pulled down
	await P._in_key(KEY_ESCAPE)
	check(f.tool == "select", "Esc did not put the tool away")
	var flat: Vector2 = on.call(12.0)
	flat += Terraces.grad(at.isle, flat).normalized() * 2.0
	stone = int(book.stock.stone)
	await press.call(flat)
	check(f.picker.visible and f.terraces().picked > 0, "a click on its flat opened no card (%s)" % f.terraces().said)
	await _snap13("c-card")
	var own: int = f.terraces().picked
	var button := f.picker.find_child("TerraceCrop_Olives", true, false) as Button
	check(button != null and button.disabled, "O13: olives can be chosen on Capraia, where none grow")
	Fertility.everywhere = true                                 # (... and from here every crop grows everywhere, to try all the buttons)
	Terraces.wall(own).erase("soil")
	f.open_terrace(Terraces.wall(own))
	await _frames(2)
	for kind in ["Vines", "Bare", "Olives"]:                    # (planted again from the card: the ground stays)
		await P._in_press("TerraceCrop_" + kind, f.picker)
		check(Terraces.crop_of(Terraces.wall(own).crop).name == kind and f.picker.visible, "the card's button %s: '%s'" % [kind, Terraces.wall(own).crop])
	Fertility.everywhere = false
	f.terrace_view.all_now()
	check(int(book.stock.stone) == stone, "planting cost %d stone" % (stone - int(book.stock.stone)))
	await P._in_press("TerraceDown", f.picker)
	check(Terraces.walls.size() == 1 and not f.picker.visible and int(book.stock.stone) == stone + 2, "Pull down: %d walls left, %d stone back" % [Terraces.walls.size(), int(book.stock.stone) - stone])
	await _tool("draw")
	await P._in_press("DeletePath")
	check(f.tool == "delete", "the button that takes things away did not answer")
	await press.call(above.at + Terraces.grad(at.isle, above.at).normalized() * 1.5)
	check(Terraces.walls.is_empty(), "the tool that takes things away left the wall (%s)" % f.terraces().said)
	check(PlotField.height(place.x, place.y) == y0, "the hill is not as it was")
	# ---- walls that run up to the shore lane keep all their stones, the boulders at their ends too (those on trodden earth are left out)
	var beside := []
	for q: Vector2 in f.plots.lines[0].pts:
		for side in [-6.0, -4.0, 4.0, 6.0]:
			var d := Terraces.Draft.new(q + Vector2(side, 0), Terraces.town_stop(f, q, 90.0))
			for way in 2:
				var plan := d.along(way, 24.0)
				if plan.ok and Terraces.new_metres(plan) > 5.0:
					beside.append(Terraces.add(plan).id)
					break
	f.terrace_view.all_now()
	var lost := 0
	for i in f.terrace_view.walls:
		for bt in f.terrace_view.walls[i]._batches:
			for k in bt.xf.size():
				lost += int((bt.mm as MultiMesh).get_instance_transform(k).origin.y < -40.0)
	check(Terraces.walls.size() > 1 and lost == 0, "%d walls beside the shore lane: %d of their stones are left out" % [Terraces.walls.size(), lost])
	for id in beside:
		Terraces.remove(id)
	f.terrace_view.all_now()
	check(trees.call() == 0, "%d trees of terraces that are gone" % trees.call())
	# ---- saved and loaded
	await _tool("terrace")
	await press.call(on.call(3.0))
	await press.call(on.call(25.0))
	await P._in_press("Terrace_build")
	await P._in_key(KEY_ESCAPE)
	f.save_game("story-13")
	loading = {"slot": "story-13", "walls": str(Terraces.walls.map(func(w): return [w.K, w.line.size(), snappedf(w.len, 0.01), w.paid, w.crop])), "y": PlotField.height(place.x, place.y)}


## Pictures in the middle of story 13 (--shots13=DIR).
func _snap13(tag: String) -> void:
	if QA.arg("shots13") == "":
		return
	var d: bool = m.get_viewport().disable_3d
	m.get_viewport().disable_3d = false
	await QA.snap(m, "%s/%s.jpg" % [QA.arg("shots13"), tag], 2)
	m.get_viewport().disable_3d = d


## N5: stairs of his own at a road, with the mouse and the keys: green under the pointer, built with a click, paid in stone; Ctrl+Z; a second click beside them builds none into them; the Delete
## tool; and when their road goes they go too.
func _story_14() -> void:
	await _town([SHORE])
	var P = m.play("play_test")
	var O = f.stairs().Own
	f.stairs().patience_ms = 1000.0
	f.set_tool("logistics")
	await _frames(3)
	check(await P._in_press("Logistics_stairs"), "no button Stairs in Logistics")
	await _frames(2)
	check(f.stairs().on, "the button does not pick the tool")
	var spot := Vector2.INF
	for li in f.plots.lines.size():
		var L: Dictionary = f.plots.lines[li]
		for i in range(4, L.pts.size() - 4, 2):
			for sd in [-1.0, 1.0]:
				if not is_inf(spot.x):
					continue
				var q: Vector2 = L.pts[i] + L.nrm[i] * sd * (f.plots.half_w + 0.2)
				await P._in_look(q, 30.0)
				f._hover = q
				f._hover_ok = true
				f._ray = [m.cam.global_position, (Vector3(q.x, PlotField.height(q.x, q.y), q.y) - m.cam.global_position).normalized()]
				var F: Dictionary = f.stairs().look()
				if F.has("n") and not F.has("why"):
					spot = q
	check(not is_inf(spot.x), "no place for stairs along the first road")
	if is_inf(spot.x):
		return
	place = spot
	var had := int(Towns.book(0).stock.stone)
	await _stairs_click(P, spot, false)
	check(O.made.is_empty() and _stairs_begun().size() == 1, "a click begins no stairs (%s)" % str(f.note))
	check(int(Towns.book(0).stock.stone) < had, "they cost no stone")
	await m.play("drawn_plots")._pd_keyc(KEY_Z, true)
	await _frames(3)
	check(O.made.is_empty() and _stairs_begun().is_empty() and int(Towns.book(0).stock.stone) == had, "Ctrl+Z does not take them back with all their stone")
	await _stairs_click(P, spot)
	check(O.made.size() == 1, "the same click again builds none")
	if O.made.is_empty():
		return
	f.set_tool("delete")
	await _frames(2)
	var F0: Dictionary = f.stairs().standing()[0]
	var mid: Vector2 = (F0.top as Vector2) + (F0.way as Vector2) * float(F0.long) * 0.5
	await P._in_look(mid, 30.0)
	await P._in_click(m.get_viewport().get_camera_3d().unproject_position(Vector3(mid.x, (float(F0.y) + float(F0.low)) * 0.5, mid.y)))
	await _frames(3)
	check(O.made.is_empty(), "the Delete tool leaves them")
	check(f.plots.paths.size() == 1, "the Delete tool took the road instead")
	f.stairs().patience_ms = 1000.0
	f.set_tool("logistics")
	await _frames(3)
	await P._in_press("Logistics_stairs")
	await _frames(2)
	await _stairs_click(P, spot)
	check(O.made.size() == 1, "after the Delete tool a click builds none")
	f.plots.paths.clear()
	f.refresh()
	f.finish_steps()
	check(O.made.is_empty() and f.stairs().standing().is_empty(), "their road is gone and they still stand")


func _stairs_begun() -> Array:                                 # ST1: they go up stone by stone, in a minute
	return preload("res://scripts/step_works.gd").list


func _stairs_click(P, q: Vector2, wait := true) -> void:
	await P._in_look(q, 30.0)
	await P._in_click(P._in_at(q))
	await _frames(3)
	if f.stairs().plan.open():                                 # ST2: the green plan; the hammer builds it
		await P._in_press("Stairs_build")
		await _frames(2)
	f.finish_steps()
	await _frames(2)
	for w in (_stairs_begun() if wait else []):                # (the minute goes by)
		w.t0 = float(w.t0) - 61.0
	if wait:
		await _frames(4)
		f.finish_steps()
