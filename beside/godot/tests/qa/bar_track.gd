extends RefCounted
## TR1 (28 Dec 2026): a right-click on a good in the top bar switches its tracking on and off, with real mouse events: with each tool in hand
## and paused; what is not a good does nothing; the left click still opens the production screen. Needs a window:
##   xvfb-run ... godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1600x900 -- --play --plotdraw --askplots
##     --qasave=late --qa=res://tests/qa/bar_track.gd [--out=DIR: a picture of the bar with a tracked good and its tip]
const QA := preload("res://tests/qa/qa.gd")
var m
var f
var G
var faults := 0


func _frames(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


func _move(at: Vector2) -> void:
	var mv := InputEventMouseMotion.new()
	mv.position = m.get_viewport().get_screen_transform() * at
	mv.global_position = mv.position
	Input.parse_input_event(mv)
	await _frames(2)


func _button(at: Vector2, which: int, down: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = which
	ev.position = m.get_viewport().get_screen_transform() * at
	ev.global_position = ev.position
	ev.pressed = down
	Input.parse_input_event(ev)
	await _frames(2)


func _click(at: Vector2, which := MOUSE_BUTTON_RIGHT) -> void:
	await _move(at)
	await _button(at, which, true)
	await _button(at, which, false)


func _of(id: String) -> Vector2:
	return (G.bar_items[id] as Control).get_global_rect().get_center()


func _ok(c: bool, what: String) -> void:
	if not c:
		faults += 1
	print("BARTRACK %s: %s" % ["ok  " if c else "FAIL", what])


## What the map and the tool in hand hold: it must be the same after a click on the bar.
func _hand() -> String:
	return str([f.tool, f.place_kind, f.drawing, f.pz_pts, f.pier_pts, f.wall_pts, PlotDraw.drawing, Growth.speed, f.note, Play.fixed.size(), f.plots.paths.size(), f.services.size(), m.cam.global_transform])


func _marked() -> Array:
	return G.bar_items.keys().filter(func(id): return G.bar_items[id].has_node("Tracked") and G.bar_items[id].get_node("Tracked").visible)


func _tip() -> String:
	for lb in G.hover_box.get_children():
		if lb.has_meta("track"):
			return str(lb.text)
	return ""


## On and off again on this item, nothing in hand touched.
func _on_off(id: String, how: String) -> void:
	var key: String = G.track_key(id)
	var had := _hand()
	await _click(_of(id))
	_ok(Track.good == key and _marked() == [id] and G.track_banner.visible, "%s: right-click on %s tracks %s, marked %s" % [how, id, Track.good, _marked()])
	_ok(_hand() == had and not G.production.visible, "%s: the map and the tool stay as they were" % how)
	if _hand() != had:
		print("   before %s\n   after  %s" % [had, _hand()])
	await _click(_of(id))
	_ok(Track.good == "" and _marked().is_empty() and not G.track_banner.visible and _hand() == had, "%s: again: off" % how)


func run(main) -> void:
	m = main
	f = m.field
	G = f.game_ui
	Play.ready()
	Play.cfg["autosave"] = false
	m.get_viewport().disable_3d = true
	await _frames(30)
	Growth.speed = "slow"
	f.set_tool("select")
	Track.stop()
	await _frames(3)
	print("BARTRACK begin; on the bar: %s" % [G.bar_items.keys()])
	var goods: Array = G.bar_items.keys().filter(func(id): return G.track_key(id) != "" and G.bar_items[id].is_visible_in_tree())
	_ok(goods == ["food", "fuel", "stone", "wood", "lime", "tiles"], "the goods on the bar: %s" % [goods])
	for id in goods:
		await _on_off(id, "no tool")
	# one good takes the other's place
	await _click(_of("stone"))
	await _click(_of("wood"))
	_ok(Track.good == "wood" and _marked() == ["wood"], "another good takes its place")
	# not a good: nothing at all
	for id in G.bar_items:
		if id in goods or not G.bar_items[id].is_visible_in_tree():
			continue
		var had := _hand()
		var town: int = Towns.active
		await _click(_of(id))
		_ok(Track.good == "wood" and _hand() == had and not G.production.visible and Towns.active == town, "right-click on %s does nothing" % id)
	for b in [G.menu_btn, G.map_btn, G.menu_btn.get_parent().get_node("Version")]:
		var had := _hand()
		await _click(b.get_global_rect().get_center())
		_ok(Track.good == "wood" and _hand() == had and not G.menu.visible and not G.map_panel.visible, "right-click on %s does nothing" % b.name)
	await _click(_of("wood"))
	# the tip
	await _move(_of("stone"))
	await _frames(40)
	var t0 := _tip()
	await _click(_of("stone"))
	var t1 := _tip()
	await _frames(3)
	_ok(t0 == str(Track.cfg.words.bar_tip) and t1 == str(Track.cfg.words.bar_tip_off), "the tip: '%s', then '%s'" % [t0, t1])
	await _picture("tracked-stone")
	await _click(_of("stone"))
	_ok(_tip() == t0, "and back: '%s'" % _tip())
	# with a tool in hand, and something half drawn: a right-click on the map would finish it or start it again
	var c: Vector2 = Towns.book(Towns.active).at
	for what in [["draw", ""], ["place", "breakwall"], ["place", "pier"], ["place", "piazzetta"], ["place", "store_house"], ["zone", ""], ["edit", ""], ["paint", ""], ["approve", ""], ["delete", ""]]:
		f.set_tool("select")
		if what[1] != "":
			f.place_kind = what[1]
		f.set_tool(what[0])
		if what[1] != "":
			f.place_kind = what[1]
		await _frames(2)
		match what[1] if what[1] != "" else what[0]:
			"draw":
				f.drawing = [c, c + Vector2(12, 0)]
			"breakwall":
				f.wall_pts = [c, c + Vector2(12, 0)]
			"pier":
				f.pier_pts = [c]
			"piazzetta":
				f.pz_pts = [c]
			"zone":
				PlotDraw.drawing = [{"p": c}, {"p": c + Vector2(12, 0)}]
		await _on_off("stone", "%s %s in hand" % what)
		f.drawing = []
		f.wall_pts = []
		f.pier_pts = []
		f.pz_pts = []
		PlotDraw.drawing = []
	f.set_tool("select")
	# held down on the bar and let go over the map
	f.set_tool("draw")
	f.drawing = [c, c + Vector2(12, 0)]
	var had2 := _hand()
	await _move(_of("lime"))
	await _button(_of("lime"), MOUSE_BUTTON_RIGHT, true)
	await _move(Vector2(800, 450))
	await _button(Vector2(800, 450), MOUSE_BUTTON_RIGHT, false)
	_ok(Track.good == "lime" and _hand() == had2, "held on the bar, let go over the map: only the good is switched")
	f.drawing = []
	f.set_tool("select")
	Track.stop()
	# paused
	f.pause_or_go()
	await _frames(3)
	_ok(Growth.speed == "paused", "the game is paused")
	await _on_off("wood", "paused")
	f.pause_or_go()
	# the left click is as it was
	await _click(_of("stone"), MOUSE_BUTTON_LEFT)
	_ok(G.production.visible and Track.good == "", "left click opens the production screen and tracks nothing")
	print("BARTRACK ", "PASS" if faults == 0 else "FAILED: %d" % faults)
	m.get_tree().quit()


func _picture(name: String) -> void:
	if QA.arg("out") == "":
		return
	m.cam.set_view({"target": Vector3(45, 5, 5), "yaw": 60.0, "pitch": -50.0, "dist": 100.0, "fov": 45.0})
	m.sun_follows = false
	m._set_time(13.0)
	m.get_viewport().disable_3d = false
	await _frames(8)
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(QA.arg("out"))
	m.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [QA.arg("out"), name])
	m.get_viewport().disable_3d = true
