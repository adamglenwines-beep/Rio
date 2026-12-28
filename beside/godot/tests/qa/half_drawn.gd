extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## E1: what is half drawn or half placed goes away when another tool is picked. Everything here is done as a player does it, with the
## real mouse and keys: the Build menu's cards, the tool bar's buttons, the letters, the clicks on the ground. The script only sets the
## town up, moves the camera and reads what is left.
##   timeout 300 xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility \
##     --resolution 1600x900 -- --play --plotdraw --askplots --qa=res://tests/qa/half_drawn.gd
## Prints one line a check, then "Half drawn: N of M right". Flags: --halfonly=breakwall,pier (only these parts)
## --halfshots=<dir> --halftag=<word> (pictures of the breakwall: half drawn, and after another tool was picked and the breakwall again)

var m
var f
var good := 0
var all := 0

const WELL := Vector2(66, -66)         # the spring in the port's cove, as in the scripted game
const SHORE := [Vector2(72, -58), Vector2(86, -58), Vector2(93, -46), Vector2(95, -28), Vector2(92, -8), Vector2(92, 12)]

const RUN := 18.0                      # the breakwall's first run out to sea

var s0 := Vector2.ZERO                 # a free spot on the shore
var s1 := Vector2.ZERO                 # another, about 15 m along it
var sea := Vector2.ZERO                # the way out to sea from there
var side := Vector2.ZERO


func run(main) -> void:
	m = main
	f = m.field
	Growth.speed = "slow"
	Play.ready()
	m.get_viewport().disable_3d = true                          # the picture is not needed for the clicks, and takes seconds a frame without a graphics card
	await _town()
	if not _find_shore():
		print("Half drawn: no free shore found")
		m.get_tree().quit(1)
		return
	print("shore at (%.1f, %.1f), the way out (%.2f, %.2f), another start at (%.1f, %.1f)" % [s0.x, s0.y, sea.x, sea.y, s1.x, s1.y])
	var parts := {"breakwall": _breakwall, "pier": _pier, "quay": _quay, "piazzetta": _piazzetta, "lane": _lane, "question": _question, "ghost": _ghost, "warning": _warning, "corner": _corner}
	var only := QA.arg("halfonly")
	for p in parts:
		if only == "" or p in only.split(","):
			await (parts[p] as Callable).call()
	if QA.arg("halfshots") != "":
		await _shots(QA.arg("halfshots"), QA.arg("halftag", "now"))
	print("Half drawn: %d of %d right" % [good, all])
	m.get_tree().quit(0 if good == all else 1)


func ok(right: bool, what: String) -> void:
	all += 1
	good += int(right)
	print("  %s  %s" % ["ok   " if right else "WRONG", what])


# ---------------------------------------------------------------- the town and the shore

func _frames(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


func _town() -> void:
	f.set_tool("select")
	f.new_game()
	f._cot_sig = {}
	PlotDraw.reset()
	f.place_service("fountain", WELL)
	Towns.book(0).purse = 50000
	for k in ["stone", "wood", "lime"]:
		Towns.book(0).stock[k] = 5000
	f.plots.add_path(SHORE, false)
	f.refresh()
	f.finish_steps()
	f.show_town(0)
	await _frames(4)
	if f.game_ui:
		f.game_ui.update()
	await _frames(4)


## A free stretch of shore near the well with water before it, deep enough for a pier and not too deep for a breakwall.
func _find_shore() -> bool:
	for r in [20.0, 25.0, 30.0, 35.0, 40.0, 50.0, 60.0, 75.0, 90.0, 105.0, 120.0]:
		for k in 144:
			var q: Vector2 = WELL + Vector2.from_angle(TAU * k / 144.0) * r
			if absf(f.height(q.x, q.y)) > 0.4 or not f.shore_snap(q).ok:
				continue
			var out: Vector2 = f.shore_snap(q).dir
			var far := q + out * RUN
			var sd := out.orthogonal()
			if f.height(far.x, far.y) > -1.5 or str(f.pier_plan(q, q + out * 12.0).why) != "":
				continue
			for g in [1.0, -1.0]:
				var c2: Vector2 = far + sd * g * 14.0
				var q2 := Vector2.INF
				for step in range(-8, 9):                          # the other start: the shore again, 15 m along
					var t: Vector2 = q + sd * g * 15.0 + out * float(step)
					if absf(f.height(t.x, t.y)) < 0.4 and f.shore_snap(t).ok and f.wall_start(t) != null and f.wall_start(t + Vector2(1.0, 0.0)) != null and f.wall_start(t - Vector2(1.0, 0.0)) != null:
						q2 = t
				if q2 == Vector2.INF or f.height(c2.x, c2.y) > -1.0 or f.wall_check([q, far, c2]) != "":
					continue
				s0 = q
				s1 = q2
				sea = out
				side = sd * g
				return true
	return false


func _look(q: Vector2, dist := 90.0) -> void:
	m.cam.set_view({"target": Vector3(q.x, maxf(0.0, f.height(q.x, q.y)), q.y), "yaw": 30.0, "pitch": -70.0, "dist": dist, "fov": 50.0})
	await _frames(6)


## Where a spot is on the screen: over the sea, on the water.
func _at(q: Vector2) -> Vector2:
	return m.get_viewport().get_camera_3d().unproject_position(Vector3(q.x, maxf(0.0, f.height(q.x, q.y)), q.y))


# ---------------------------------------------------------------- what a player does

func _click(q: Vector2) -> void:
	await m.play("play_test")._in_click(_at(q))


## The ways of leaving a tool: [words, what is done].
func _ways(kind: String) -> Array:
	var other := "pier" if kind != "pier" else "breakwall"
	return [
		["another card of the Build menu", func(): await m.play("play_test")._in_build(other)],
		["the same card again", func(): await m.play("play_test")._in_build(kind)],
		["the Roads button", func(): await m.play("play_test")._wl_tool("draw")],
		["the letter H", func(): await m.play("play_test")._in_key(KEY_H)],
		["Esc twice", func(): await _esc_twice()],
		["the Build button", func(): await m.play("play_test")._in_click((f.game_ui.tool_buttons["place"] as Control).get_global_rect().get_center())],
	]


func _esc_twice() -> void:
	await m.play("play_test")._in_key(KEY_ESCAPE)
	await m.play("play_test")._in_key(KEY_ESCAPE)


## How much of the drawing on the ground (outlines, dots, tints) lies within `r` metres of a spot.
func _drawn_near(q: Vector2, r := 4.0) -> int:
	var n := 0
	var me: Mesh = f.preview_mi.mesh
	if me == null:
		return 0
	for s in me.get_surface_count():
		for v in me.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
			if Vector2(v.x, v.z).distance_to(q) < r:
				n += 1
	return n


## Drawn to the end, it is still built. Then it is taken away again.
func _built(kind: String) -> void:
	ok(_count(kind) == 1, "drawn to the end, %d %s is built (the game said '%s')" % [_count(kind), kind, str(f.note).left(60)])
	_clear(kind)
	f.set_tool("select")


func _clear(kind: String) -> void:
	f.services = f.services.filter(func(s): return str(s.kind) != kind)
	f.refresh(true)
	f.finish_steps()


func _count(kind: String) -> int:
	return f.services.filter(func(s): return str(s.kind) == kind).size()


# ---------------------------------------------------------------- the parts

func _breakwall() -> void:
	var c1 := s0 + sea * RUN
	var c2 := c1 + side * 14.0
	var mid := s0 + sea * 11.0
	await _look((c1 + s1) * 0.5)
	for w in _ways("breakwall"):
		f.set("wall_pts", [])
		f.set("wall_tint", [])
		var why: String = await m.play("play_test")._in_build("breakwall")
		if why != "":
			ok(false, "Breakwall card: " + why)
			return
		await _click(s0)
		await _click(c1)
		await _click(c2)
		var drawn: int = f.wall_pts.size()
		var tint: int = f.wall_tint.size()
		await (w[1] as Callable).call()
		var left: int = f.wall_pts.size()
		var tint_left: int = f.wall_tint.size()
		await m.play("play_test")._in_build("breakwall")
		var marks := _drawn_near(mid)
		await _click(s1)
		var next: int = f.wall_pts.size()
		ok(drawn == 3 and left == 0 and tint_left == 0 and marks == 0 and next == 1, "breakwall, left by %s: %d corners and %d tinted squares drawn, %d and %d after it; back at the tool %d marks of the old wall on the water; the next click makes corner %d" % [w[0], drawn, tint, left, tint_left, marks, next])
	# Backspace: the tint is the one of the wall that is left
	await _esc_twice()
	f.set("wall_pts", [])
	f.set("wall_tint", [])
	await m.play("play_test")._in_build("breakwall")
	await _click(s0)
	await _click(c1)
	var two: int = f.wall_tint.size()
	await _click(c2)
	var three: int = f.wall_tint.size()
	await m.play("play_test")._in_key(KEY_BACKSPACE)
	ok(f.wall_pts.size() == 2 and f.wall_tint.size() == two, "breakwall, Backspace: %d tinted squares with one run, %d with two, %d after the second is taken back" % [two, three, f.wall_tint.size()])
	await _esc_twice()
	ok(f.tool == "select" and f.wall_pts.is_empty(), "and Esc twice puts the tool away")
	await m.play("play_test")._in_build("breakwall")
	for q in [s0, c1, c2]:
		await _click(q)
	await m.play("play_test")._in_key(KEY_ENTER)
	_built("breakwall")


func _pier() -> void:
	await _look(s0 + sea * 10.0)
	for w in _ways("pier"):
		f.set("pier_pts", [])
		var why: String = await m.play("play_test")._in_build("pier")
		if why != "":
			ok(false, "Pier card: " + why)
			return
		await _click(s0)
		var drawn: int = f.pier_pts.size()
		await (w[1] as Callable).call()
		var left: int = f.pier_pts.size()
		var n0 := _count("pier")
		var wood0 := int(Towns.book(0).stock.get("wood", 0))
		await m.play("play_test")._in_build("pier")
		await _click(s0 + sea * 12.0)
		var built := _count("pier") - n0
		ok(drawn == 1 and left == 0 and built == 0, "pier, left by %s: %d point drawn, %d after it; back at the tool one click out at sea builds %d pier(s) for %d wood" % [w[0], drawn, left, built, wood0 - int(Towns.book(0).stock.get("wood", 0))])
		if built > 0:                                            # the same again with a clean shore
			_clear("pier")
	await _esc_twice()
	await m.play("play_test")._in_build("pier")
	await _click(s0)
	await _click(s0 + sea * 12.0)
	_built("pier")


func _quay() -> void:
	await _look(s0)
	var ways := _ways("quay")
	var next := s0 + sea * 1.0 + side * 12.0
	for w in [ways[0], ways[2]]:
		var why: String = await m.play("play_test")._in_build("quay")
		if why != "":
			ok(false, "Quay card: " + why)
			return
		await _click(s0)
		await _click(next)
		var drawn: int = f.quays().pts.size()
		var said: String = f.note
		await (w[1] as Callable).call()
		var left: int = f.quays().pts.size()
		await m.play("play_test")._in_build("quay")
		ok(drawn == 2 and left == 0 and f.quays().pts.is_empty(), "quay, left by %s: %d corners drawn, %d after it (%s)" % [w[0], drawn, left, said.left(60)])
	await _esc_twice()


## Three spots beside the lane where a piazzetta may be built.
func _pz_spots() -> Array:
	for li in f.plots.lines.size():
		var ln: Dictionary = f.plots.lines[li]
		for k in range(4, ln.pts.size() - 24, 6):
			for g in [1.0, -1.0]:
				var a: Vector2 = (ln.pts[k] as Vector2) + (ln.nrm[k] as Vector2) * g * (f.plots.half_w + 0.4)
				var b: Vector2 = a + ((ln.pts[k + 16] as Vector2) - (ln.pts[k] as Vector2)).normalized() * 9.0
				var c: Vector2 = a + (ln.nrm[k] as Vector2) * g * 9.0
				if str(f.piazzetta_plan(PlotField.piazzetta_rect(a, b, c)).why) == "":
					return [a, b, c]
	return []


func _piazzetta() -> void:
	var q := _pz_spots()
	if q.is_empty():
		ok(false, "no place for a piazzetta found")
		return
	await _look(q[0], 60.0)
	var ways := _ways("piazzetta")
	for w in [ways[0], ways[2], ways[3]]:
		f.set("pz_pts", [])
		var why: String = await m.play("play_test")._in_build("piazzetta")
		if why != "":
			ok(false, "Piazzetta card: " + why)
			return
		await _click(q[0])
		await _click(q[1])
		var drawn: int = f.pz_pts.size()
		await (w[1] as Callable).call()
		var left: int = f.pz_pts.size()
		var n0 := _count("piazzetta")
		await m.play("play_test")._in_build("piazzetta")
		await _click(q[2])
		var built := _count("piazzetta") - n0
		ok(drawn == 2 and left == 0 and built == 0 and f.pz_pts.size() == 1, "piazzetta, left by %s: %d corners drawn, %d after it; back at the tool one click builds %d, and %d corner is drawn" % [w[0], drawn, left, built, f.pz_pts.size()])
		if built > 0:
			_clear("piazzetta")
	await _esc_twice()
	await m.play("play_test")._in_build("piazzetta")
	for p in q:
		await _click(p)
	_built("piazzetta")


func _lane() -> void:
	var a := WELL + Vector2(-26, 20)
	await _look(a, 80.0)
	var ways := _ways("draw")
	for w in [ways[0], ways[3]]:
		await m.play("play_test")._wl_tool("draw")
		await _click(a)
		await _click(a + Vector2(-10, 4))
		var drawn: int = f.drawing.size()
		await (w[1] as Callable).call()
		var left: int = f.drawing.size()
		await m.play("play_test")._wl_tool("draw")
		ok(drawn == 2 and left == 0 and f.drawing.is_empty(), "lane, left by %s: %d points drawn, %d after it" % [w[0], drawn, left])
	await _esc_twice()


## A well's card clicked on a spring near a town asks "a new town, or a second well?".
func _question() -> void:
	var other: Vector2 = Vector2.INF
	for q in f.springs():
		if (q as Vector2).distance_to(WELL) > 5.0 and Island.which(q.x, q.y) == Island.which(WELL.x, WELL.y):
			other = q
	var keep := float(Towns.cfg.second_well.near)
	Towns.cfg.second_well.near = 300.0                          # Capraia's two springs are too far apart for the question (80 m)
	await _look(other, 60.0)
	for w in [["another card of the Build menu", func(): await m.play("play_test")._in_build("cistern")], ["the Roads button", func(): await m.play("play_test")._wl_tool("draw")], ["the letter H", func(): await m.play("play_test")._in_key(KEY_H)]]:
		var why: String = await m.play("play_test")._in_build("fountain")
		if why != "":
			ok(false, "Fountain card: " + why)
			return
		await _click(other)
		var asked: bool = _asking()
		await (w[1] as Callable).call()
		await _frames(2)
		ok(asked and not _asking(), "the question 'a new town or a second well?', left by %s: asked %s, still on the screen after it: %s" % [w[0], "yes" if asked else "NO", "YES" if _asking() else "no"])
		f._close_second()
		await _frames(2)
	Towns.cfg.second_well.near = keep
	await _esc_twice()


func _asking() -> bool:
	return f.second_box != null and is_instance_valid(f.second_box) and not (f.second_box as Node).is_queued_for_deletion()


## The outline of the building being placed: with another card picked, the old one's is gone until the pointer is over the ground again.
func _ghost() -> void:
	var a := WELL + Vector2(-26, 20)
	await _look(a, 80.0)
	await m.play("play_test")._in_build("wood_store")
	await m.play("play_test")._in_move(_at(a))
	var shown := _drawn_near(a, 9.0)
	var left := []
	for k in ["store_house", "shrine"]:
		await m.play("play_test")._in_build(k)
		left.append(_drawn_near(a, 9.0))
	ok(shown > 0 and left == [0, 0], "the outline of the wood store: %d marks under the pointer; after picking the store house's card %d, then the shrine's %d" % [shown, left[0], left[1]])
	await m.play("play_test")._in_move(_at(a))
	ok(_drawn_near(a, 9.0) > 0 and str(f._ghost.kind) == "shrine", "and over the ground the new one's shows: %d marks" % _drawn_near(a, 9.0))
	await _esc_twice()


## A building on approved plots: the first click warns, a second click on the same spot gives them up. Not after another tool in between.
func _warning() -> void:
	PlotDraw.reset()
	var ln: Dictionary = f.plots.lines[0]
	var at := func(along: float, out: float) -> Vector2:
		var k: int = clampi((ln.cum as PackedFloat32Array).bsearch(along), 0, ln.pts.size() - 1)
		return (ln.pts[k] as Vector2) + (ln.nrm[k] as Vector2) * (f.plots.half_w + out)
	await _look(at.call(42.0, 6.0), 70.0)
	await m.play("play_test")._wl_tool("zone")
	for c in [at.call(24.0, 0.1), at.call(60.0, 0.1), at.call(60.0, 13.0), at.call(24.0, 13.0)]:
		await _click(c)
	await m.play("play_test")._in_key(KEY_ENTER)
	await _frames(4)
	if not await m.play("play_test")._in_press("Zone_hammer_all"):
		ok(false, "the hammer is not on the screen")
		return
	await _frames(4)
	await m.play("play_test")._in_key(KEY_ESCAPE)
	var spot := Vector2.INF
	for h in Play.fixed.values():
		if spot == Vector2.INF and str(f.place_service("wood_store", f.place_spot("wood_store", h.c), false, true)).begins_with("That would take"):
			spot = h.c
	if spot == Vector2.INF:
		ok(false, "no approved plot for the warning (%d approved; the game says '%s')" % [Play.fixed.size(), str(f.place_service("wood_store", Play.fixed.values()[0].c, false, true)) if not Play.fixed.is_empty() else ""])
		return
	await m.play("play_test")._in_build("wood_store")
	var n0 := _count("wood_store")
	await _click(spot)
	var said: String = f.note
	var warned := not (f._take_warn as Dictionary).is_empty()
	await m.play("play_test")._in_build("shrine")
	await m.play("play_test")._in_build("wood_store")
	await _click(spot)
	ok(warned and _count("wood_store") == n0, "approved plots under a wood store: warned %s ('%s'); after another card and back, one click on the spot builds %d" % ["yes" if warned else "NO", said, _count("wood_store") - n0])
	if _count("wood_store") == n0:
		await _click(spot)
		ok(_count("wood_store") == n0 + 1, "and clicking it twice still gives the plots up: %d built" % (_count("wood_store") - n0))
	await _esc_twice()


## With Draw plots off (the old way): the corner of a suggested plot being pulled when a letter picks another tool, the button still held.
func _corner() -> void:
	f.zd_switch(false)
	f.set_tool("suggest")
	var ln: Dictionary = f.plots.lines[0]
	for g in [1.0, -1.0]:                                      # both sides of the lane ask for plots
		var by: Vector2 = (ln.pts[ln.pts.size() / 2] as Vector2) + (ln.nrm[ln.pts.size() / 2] as Vector2) * g * (f.plots.half_w + 3.0)
		await _look(by, 60.0)
		await _click(by)
		f.finish_steps()
		await _frames(3)
	var h = null
	for p in f._empty:
		if h == null and f.edit_can_pick(p) and p.has("poly") and (p.poly as Array).size() == 4:
			h = p
	if h == null:
		ok(false, "no suggested plot for the corner")
		return
	await _look(h.c, 50.0)
	await m.play("play_test")._wl_tool("edit")
	await _click(h.c)
	var c: Vector2 = h.poly[2]
	var to := c.move_toward(h.c, 1.2)
	await m.play("play_test")._in_move(_at(c))
	_button(_at(c), true)
	await _frames(2)
	for k in 4:
		var mv := InputEventMouseMotion.new()
		mv.position = _at(c.lerp(to, (k + 1) / 4.0))
		mv.global_position = mv.position
		mv.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(mv)
		await _frames(2)
	var pulled: bool = f.edit_drag >= 0 and not (f.edit_last_ok as Array).is_empty()
	await m.play("play_test")._in_key(KEY_H)
	_button(_at(to), false)
	await _frames(3)
	await m.play("play_test")._wl_tool("edit")
	ok(pulled and (f.edit_last_ok as Array).is_empty() and f.edit_drag < 0, "a plot's corner being pulled (%s), left by the letter H: back at the tool the white outline of the new shape is %s" % ["yes" if pulled else "NO", "gone" if (f.edit_last_ok as Array).is_empty() else "STILL THERE"])
	await _esc_twice()
	f.zd_switch(true)


func _button(sp: Vector2, down: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.position = sp
	ev.global_position = sp
	ev.pressed = down
	Input.parse_input_event(ev)


# ---------------------------------------------------------------- pictures

func _shots(dir: String, tag: String) -> void:
	var c1 := s0 + sea * RUN
	var c2 := c1 + side * 14.0
	f.set("wall_pts", [])
	f.set("wall_tint", [])
	m.sun_follows = false
	m._set_time(13.0)
	await _look(s0 + sea * 13.0 + side * 6.0, 75.0)
	await m.play("play_test")._in_build("breakwall")
	await _click(s0)
	await _click(c1)
	await _click(c2)
	m.get_viewport().disable_3d = false
	await QA.snap(m, dir + "/%s-1-half-drawn.png" % tag, 6)
	m.get_viewport().disable_3d = true
	await m.play("play_test")._wl_tool("draw")
	await m.play("play_test")._in_build("breakwall")
	await m.play("play_test")._in_move(_at(s1))
	m.get_viewport().disable_3d = false
	await QA.snap(m, dir + "/%s-2-back-at-the-tool.png" % tag, 6)
	m.get_viewport().disable_3d = true
