extends RefCounted
## CHART1 (29 Dec 2026): the old sea chart far out, on a saved town, with the real wheel, mouse and keys. Start it with --seachart (a scripted game has no chart
## otherwise):  -- --play --plotdraw --askplots --seachart --qasave=<slot> --qa=res://tests/qa/sea_chart.gd --parts=...
##   play    it comes and goes with the wheel, quick turns, tools, turning, clicks on towns and boats, keys, the small map, F2, the switch; nothing on the ground is
##           touched; every node is afterwards as it was. (works without a window)
##   load    New game in the chart, then this town, saved with a number of its own for the monsters, loaded in the chart
##   count   draw calls and time with the chart and without, at 1500 m (a window; in the cloud a processor stands in for the card)
##   beasts  CHART3: the monsters and pictures: from all sides, for many games, with islands charted: nothing lies under a name, a coast, a course or a ship; their
##           number is kept in the save; how long it takes (works without a window)
##   pics    the pictures for the job. --out=<dir>

const QA := preload("res://tests/qa/qa.gd")
const Rules := preload("res://scripts/sea_chart_rules.gd")
const SAVES := preload("res://scripts/save_game.gd")
var m
var f
var ui
var c                                     # the chart
var cam
var bad := 0
var n := 0
var out := ""
var _said := 0


func ok(yes: bool, what: String) -> void:
	n += 1
	if not yes:
		bad += 1
		print("SC FAILED: " + what)


func frames(k: int) -> void:
	for i in k:
		await m.get_tree().process_frame


## Real seconds (the change goes by the clock on the wall).
func secs(s: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < s * 1000.0:
		if Time.get_ticks_msec() - _said > 60000:
			_said = Time.get_ticks_msec()
			print("SC: still at it, ", _said / 1000, " s")
		await m.get_tree().process_frame


func run(main) -> void:
	m = main
	f = m.field
	ui = f.game_ui
	cam = m.cam
	c = m.get_node_or_null("SeaChart")
	out = QA.arg("out")
	m.sun_follows = false
	m._set_time(11.0)
	ok(c != null, "the chart is there (--seachart)")
	if c == null:
		m.get_tree().quit(1)
		return
	if DisplayServer.get_name() != "headless":
		_whole(false)
	await frames(10)
	if Engine.has_meta("sc_loaded"):
		await _loaded()
	else:
		for p in QA.arg("parts", "play").split(","):
			await call("_" + p)
			if Engine.has_meta("sc_loaded"):
				return                                         # (the scene is built again: this script starts anew)
	print("SC: %d checks, %d failed (%s)" % [n, bad, QA.arg("parts", "play")])
	m.get_tree().quit(0 if bad == 0 else 1)


# ---------------------------------------------------------------- hands

func mouse(at: Vector2, what := "move", button := MOUSE_BUTTON_LEFT, down := true, rel := Vector2.ZERO, mask := 0) -> void:
	var e: InputEventMouse = InputEventMouseMotion.new() if what == "move" else InputEventMouseButton.new()
	if what == "move":
		e.relative = rel
	else:
		e.button_index = button
		e.pressed = down
	e.button_mask = mask
	e.position = m.get_viewport().get_final_transform() * at
	e.global_position = e.position
	Input.parse_input_event(e)


func click(at: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	mouse(at)
	await frames(2)
	mouse(at, "button", button, true)
	await frames(1)
	mouse(at, "button", button, false)
	await frames(2)


func wheel(up: bool, times := 1, at := Vector2.INF) -> void:
	var p := at if at != Vector2.INF else middle()
	for i in times:
		for down in [true, false]:
			mouse(p, "button", MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN, down)
		await frames(1)


func key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await frames(1)


func middle() -> Vector2:
	return m.get_viewport().get_visible_rect().size * Vector2(0.5, 0.45)


## The game stands still (its own pause), the camera and the chart go on.
func still(yes: bool) -> void:
	if GameClock.paused() != yes:
		f.pause_or_go()


func look(dist: float, yaw := 72.0, pitch := -36.0) -> void:
	var t: Vector2 = Towns.book(int(Towns.ids()[0])).at if not Towns.ids().is_empty() else Vector2(60, 0)
	QA.look(m, Vector3(t.x, 2.0, t.y), yaw, pitch, dist)
	await frames(3)


func screen(p: Vector2) -> Vector2:
	return cam.unproject_position(Vector3(p.x, 0.0, p.y))


## Every 3D node of the game: is it shown, on which layers, with which material: what must be as before when the chart has gone.
func state() -> Dictionary:
	var d := {}
	var todo: Array = [m]
	while not todo.is_empty():
		var x: Node = todo.pop_back()
		if x == c:
			continue
		todo.append_array(x.get_children())
		if x.name.begins_with("Movers_"):
			continue                                           # (one for each step of the people's walk, shown while somebody is in that step: it changes by itself)
		if x is Node3D:
			var g := x as GeometryInstance3D
			d[x.get_instance_id()] = [x.visible, g.layers if g else 0, g.cast_shadow if g else 0, g.material_override.get_instance_id() if g and g.material_override else 0, g.transparency if g else 0.0, x.process_mode]
	return d


# ---------------------------------------------------------------- playing

func _play() -> void:
	var root: Window = m.get_tree().root
	still(true)
	await look(400.0)
	await secs(2.0)
	await frames(50)
	ok(c._vp != null and c._vp.render_target_update_mode == SubViewport.UPDATE_DISABLED, "the sheet is ready before he zooms out, and not drawn")
	ok(not c._trying and not c.visible and c.ships.is_empty() and c._pic.size.is_equal_approx(m.get_viewport().get_visible_rect().size) and c.towns.size() == Towns.ids().size(), "it was drawn once, unseen, and lies as if it had not been")
	ok(c.share == 0.0 and not c.visible and not root.disable_3d, "400 m: the town, no chart")
	var before := state()
	# --- the wheel, a turn at a time
	var came := 0.0
	for i in 14:
		await wheel(false)
		await secs(0.35)
		if c.is_on and came == 0.0:
			came = cam.dist
	ok(is_equal_approx(cam.dist, cam.dist_max), "the wheel goes out to %d m" % int(cam.dist_max))
	ok(came >= float(Rules.cfg.comes) and came < float(Rules.cfg.comes) / 0.88 + 1.0, "the chart came at %d m" % int(came))
	await secs(0.7)
	ok(c.share == 1.0 and c.visible and root.disable_3d, "all the way out: the chart is full and the 3D picture is not drawn")
	var went := 0.0
	for i in 14:
		await wheel(true)
		await secs(0.35)
		if not c.is_on and went == 0.0:
			went = cam.dist
	ok(went < float(Rules.cfg.goes) and went > float(Rules.cfg.goes) * 0.85, "on the way in it went at %d m" % int(went))
	await secs(2.0)
	ok(c.share == 0.0 and not c.visible and not root.disable_3d and c._vp.render_target_update_mode == SubViewport.UPDATE_DISABLED, "the town is back, the chart costs nothing")
	var after := state()
	var other := 0
	for k in before:
		if after.has(k) and after[k] != before[k] and (before[k][0] or after[k][0]):    # (the far names change with the height while they are hidden)
			other += 1
			if other < 12:
				print("SC other: %s: %s -> %s" % [m.get_path_to(instance_from_id(k)), before[k], after[k]])
	ok(other == 0, "%d of %d things of the game are not as before" % [other, before.size()])
	print("SC: came at %d m, went at %d m; %d things compared, the boats looked at in %.1f ms, the sheet made in %.0f ms" % [came, went, before.size(), c.ms, c.build_ms])
	# --- quick turns to and fro
	await look(800.0)
	var least := 0.0
	var flips := 0
	var was: bool = c.is_on
	var last: float = c.share
	var t0 := Time.get_ticks_usec()
	for i in 40:
		await wheel(i % 4 > 1, 1)
		var t1 := Time.get_ticks_usec()
		least = maxf(least, absf(c.share - last) - (t1 - t0) / 1e6 / float(Rules.cfg.fade))
		last = c.share
		t0 = t1
		flips += int(c.is_on != was)
		was = c.is_on
	ok(least < 0.06, "quick turns: it never jumps (%.2f)" % least)
	ok(flips <= 2, "one turn of the wheel to and fro over the border does not make it flicker (%d changes)" % flips)
	await secs(0.8)
	ok(c.share == (1.0 if c.is_on else 0.0) and root.disable_3d == c.is_on, "at rest it is one or the other")
	# --- turning, tilting and moving in the chart
	await look(1000.0)
	await secs(0.8)
	var y0: float = cam.yaw
	var p0: float = cam.pitch
	mouse(middle(), "button", MOUSE_BUTTON_MIDDLE, true)
	for i in 10:
		mouse(middle(), "move", MOUSE_BUTTON_NONE, true, Vector2(24, -9), MOUSE_BUTTON_MASK_MIDDLE)
		await frames(1)
	mouse(middle(), "button", MOUSE_BUTTON_MIDDLE, false)
	await secs(0.5)
	ok(absf(cam.yaw - y0) > 0.5 and absf(cam.pitch - p0) > 0.2 and c.share == 1.0, "the middle button turns and tilts the chart")
	for t in c.towns:
		ok(absf(angle_difference(t.label.rotation.y, cam.cur_yaw)) < 0.02 or absf(absf(t.label.rotation.x) - PI / 2.0) < 0.05, "%s stands towards him" % t.name)
	var t00: Vector3 = cam.target
	for i in 10:
		mouse(middle(), "move", MOUSE_BUTTON_NONE, true, Vector2(20, 12), MOUSE_BUTTON_MASK_RIGHT)
		await frames(1)
	ok(cam.target.distance_to(t00) > 50.0, "the right button moves it")
	# --- nothing on the ground is touched
	await look(900.0)
	await secs(0.8)
	var things := [f.services.size(), f.plots.lines.size(), f.plots.houses.size()]
	for p in [Vector2(0.4, 0.4), Vector2(0.5, 0.6), Vector2(0.3, 0.7)]:
		var at: Vector2 = m.get_viewport().get_visible_rect().size * p
		if c.at_mouse(at) == "":
			await click(at)
			await click(at, MOUSE_BUTTON_RIGHT)
	ok(f.picked == null and not (f.picker != null and f.picker.visible) and things == [f.services.size(), f.plots.lines.size(), f.plots.houses.size()] and f.tool == "select", "clicks on the open chart do nothing to the ground")
	# --- tools in hand
	for t in ["draw", "place", "zone", "delete", "terrace", "logistics", "gaps"]:
		await look(1000.0)
		await secs(0.7)
		ok(c.share == 1.0, "nothing in hand: the chart (before %s)" % t)
		f.set_tool(t)
		await secs(0.8)
		ok(c.share == 0.0 and not root.disable_3d, "%s in hand: the ground is there" % t)
		f.set_tool("select")
	await look(500.0)
	f.set_tool("draw")
	await wheel(false, 12)
	await secs(0.8)
	ok(c.share == 0.0 and cam.dist > 1400.0, "zooming out with a tool in hand: no chart")
	f.set_tool("select")
	await secs(0.8)
	ok(c.share == 1.0, "the tool put away: the chart")
	var b: Control = ui.tool_buttons.get("draw")
	if b != null and b.is_visible_in_tree():
		await click(b.get_global_rect().get_center())
		await secs(0.8)
		ok(f.tool == "draw" and c.share == 0.0, "a click on the lane tool in the chart: the ground comes back")
		await key(KEY_ESCAPE)
		await key(KEY_ESCAPE)
		f.set_tool("select")
	# --- the light sliders
	await look(1000.0)
	await secs(0.8)
	m.get_node("LightSliders").open()
	await secs(0.8)
	ok(c.share == 0.0 and c.why == "light", "the light panel open: the town is there to be seen (%s)" % c.why)
	m.get_node("LightSliders").close()
	await secs(0.8)
	ok(c.share == 1.0, "closed again: the chart")
	# --- the panels, the bar and the small map lie over it
	ok(c.layer < 0 and ui.layer >= 0, "the chart lies under every panel")
	if ui.menu_btn != null:
		await click(ui.menu_btn.get_global_rect().get_center())
		ok(ui.menu.visible and c.share == 1.0, "the Menu opens over the chart")
		await click(ui.menu_btn.get_global_rect().get_center())
	# --- keys
	await look(300.0)
	await key(KEY_M)
	await secs(0.9)
	ok(c.share == 1.0, "M: the whole sea is the chart")
	await key(KEY_TAB)
	await secs(0.9)
	ok(c.share == 0.0, "Tab: an island, as before")
	var map: Control = m.sea_map_panel
	if map != null and map.is_visible_in_tree():
		await click((map.get_child(map.get_child_count() - 1) as Control).get_global_rect().get_center())
		await secs(0.9)
		ok(c.share == 1.0, "the small map's Sea: the chart")
		await click((m.map_buttons.values()[0] as Control).get_global_rect().get_center())
		await secs(0.9)
		ok(c.share == 0.0, "the small map's island: there")
	# --- a click on each town flies there
	for i in Towns.ids().size():
		QA.look(m, Vector3(225, 0, -190), 0.0, -75.0, 1150.0)
		await secs(1.0)
		ok(c.towns.size() >= Towns.ids().size(), "%d towns on the chart" % c.towns.size())
		var t: Dictionary = c.towns[i]
		var at := screen(t.at + Rules.seen_from(cam.cur_yaw, t.place.x, t.place.y)) if i % 2 == 1 else screen(t.at) + Vector2(0, -8)
		mouse(at)
		await frames(3)
		ok(c.over == "town %d" % t.id and c._hand, "%s lights up under the mouse (%s)" % [t.name, c.over])
		await click(at)
		await secs(float(Rules.cfg.fly.seconds) + 1.0)
		ok(c.share == 0.0 and absf(cam.dist - float(Rules.cfg.fly.dist)) < 1.0 and Vector2(cam.target.x, cam.target.z).distance_to(t.at) < 2.0 and not c._hand, "the click flies to %s (%d m off, %d m high)" % [t.name, int(Vector2(cam.target.x, cam.target.z).distance_to(t.at)), int(cam.dist)])
		ok(f.picked == null, "and opens nothing there")
	print("SC towns: ", c.towns.map(func(t): return "%s %d houses, drawing %d" % [t.name, t.houses, t.stage]))
	# the wheel takes the camera back in the middle of a flight
	QA.look(m, Vector3(225, 0, -190), 0.0, -75.0, 1150.0)
	await secs(1.0)
	c.fly_to(c.towns[0].at)
	await secs(0.4)
	await wheel(false, 2)
	await secs(0.2)
	ok(c.fly.is_empty(), "the wheel ends a flight")
	# --- the boats: the game goes on under the chart, and a click opens the slip
	QA.look(m, Vector3(225, 0, -190), 0.0, -75.0, 1150.0)
	await secs(0.8)
	still(false)
	var clock: float = Coin.clock
	var at_sea := []
	for i in 60:
		await secs(1.0)
		at_sea = c.ships.keys().filter(func(id): return c.ships[id].sea and c.ships[id].there)
		if at_sea.any(func(id): return str(c.ships[id].b.row.job) == "route"):
			break
	ok(Coin.clock != clock, "the game goes on under the chart")
	ok(root.disable_3d, "... with nothing of the town drawn")
	print("SC: at sea: ", at_sea.map(func(id): return "%s %s" % [c.ships[id].b.kind, c.ships[id].b.row.job]))
	still(true)
	await secs(0.6)
	for id in at_sea.slice(0, 6):
		if not c.ships.has(id) or not c.ships[id].there:
			continue
		var s: Dictionary = c.ships[id]
		var size: float = Rules.cfg.boats.kinds[s.b.kind][1]
		await click(screen(s.p + Rules.seen_from(cam.cur_yaw, 0.0, -size * float(Rules.cfg.boats.lift))))
		await secs(0.4)
		ok(c.picked == id and c._slip.visible, "a click on the %s opens its slip (%s)" % [s.b.kind, c.picked])
		print("SC slip: ", Rules.card(s.b, f.town_names()), " ", c._slip.size)
	await key(KEY_ESCAPE)
	await frames(3)
	ok(c.picked == "" and not c._slip.visible and c.share == 1.0, "Esc puts the slip away")
	# --- where a ship is on the chart, there the boat is in the sea
	for t in Towns.ids():
		for r in DockFacts.boats(f, int(t)):
			for x in r.boats:
				var id := "%d %s" % [t, x.id]
				if c.ships.has(id) and c.ships[id].sea:
					ok((c.ships[id].p as Vector2).distance_to(x.at) < 1.0, "%s is where it really is" % id)
	# --- the switch
	Quality.set_one("chart", "off", false)
	await secs(0.8)
	ok(c.share == 0.0 and not root.disable_3d, "switched off: the sea as before, at once")
	await wheel(false, 6)
	await secs(0.6)
	ok(c.share == 0.0, "and it stays off")
	Quality.set_one("chart", "now", false)
	await secs(0.8)
	ok(c.share == 1.0, "switched on again")


## Which drawings lie on something, worked out anew from what is on the sheet: corners of names, ships, courses and coasts inside a drawing's own box.
func lies_on() -> Array:
	var said := []
	var yaw: float = cam.cur_yaw
	var k: float = c._tall()
	var r := Vector2(cos(yaw), -sin(yaw))
	var d := Vector2(sin(yaw), cos(yaw))
	for id in c.beasts:
		var o: Dictionary = c.beasts[id]
		if not (o.up and o.there):
			continue
		var box := Rules.beast_box(o.b.cell, o.b.mirrored, k)
		var inside := func(p: Vector2) -> bool:
			var q: Vector2 = p - o.b.at
			return box.has_point(Vector2(q.dot(r), q.dot(d)))
		for x in c._vp.get_children():
			if x is Label3D and x.visible:
				var w: float = c._wide(x)
				for i in 21:
					for j in [-0.5, 0.0, 0.5]:
						if inside.call(Vector2(x.position.x, x.position.z) + r * w * (i / 20.0 - 0.5) + d * 96.0 * x.pixel_size * k * j):
							said.append("%s: the name %s" % [id, x.text])
		for s in c.ships:
			if inside.call(c.ships[s].p) and c.ships[s].there:
				said.append("%s: the ship %s" % [id, s])
		for w in c._courses + c._ways:
			for i in w.size() - 1:
				for j in 9:
					if inside.call(w[i].lerp(w[i + 1], j / 8.0)):
						said.append("%s: a course" % id)
		for i in 21:
			for j in 21:
				var q: Vector2 = box.position + box.size * Vector2(i, j) / 20.0
				var p: Vector2 = o.b.at + r * q.x + d * q.y
				if Island.which(p.x, p.y) >= 0 and Island.coast(p.x, p.y) > 0.0:
					said.append("%s: land" % id)
	return said


func _beasts() -> void:
	still(true)
	await look(1000.0)
	await secs(1.2)
	var was: Dictionary = Chart.seen.duplicate()
	var number: int = Chart.beasts
	ok(number != 0, "the game has its number")
	ok(int(SAVES.collect(f).chart.beasts) == number, "and saves it")
	var wrong := {}
	var looks := 0
	var up := 0
	var there := 0
	var worst := 0.0
	var plan := 0.0
	var all_ms := 0.0
	for g in 24:
		Chart.beasts = g + 1
		Chart.version += 1
		Chart.seen = [{"capraia": true}, was, {"capraia": true, "gorgona": true}, {"capraia": true, "palmaria": true}][g % 4].duplicate()
		var t0 := Time.get_ticks_usec()
		c._plan_beasts()
		plan = maxf(plan, (Time.get_ticks_usec() - t0) / 1000.0)
		for y in 8:
			QA.look(m, Vector3(225, 0, -190), y * 45.0 + g * 7.0, [-36.0, -75.0, -50.0][y % 3], [860.0, 1150.0, 1500.0][(y + g) % 3])
			await frames(3)
			looks += 1
			for x in lies_on():
				wrong[x] = true
			there += c.beasts.values().filter(func(o): return o.there).size()
			up += c.beasts.values().filter(func(o): return o.there and o.up).size()
			var t1 := Time.get_ticks_usec()
			c._beast_seen = ""
			c._see_beasts(0.0)
			worst = maxf(worst, (Time.get_ticks_usec() - t1) / 1000.0)
			all_ms += (Time.get_ticks_usec() - t1) / 1000.0
	ok(wrong.is_empty(), "nothing under a name, a coast, a course or a ship, %d looks (%s)" % [looks, wrong.keys().slice(0, 8)])
	ok(up > there * 0.75, "and nearly all are to be seen (%d of %d)" % [up, there])
	print("SC beasts: %d looks, %d of %d to be seen; planned in at most %.1f ms, looked at in %.2f ms (at most %.2f); the sheet made in %.0f ms" % [looks, up, there, plan, all_ms / looks, worst, c.build_ms])
	# one is charted while he looks
	Chart.beasts = number
	Chart.version += 1
	Chart.seen = {"capraia": true}
	QA.look(m, Vector3(225, 0, -190), 0.0, -75.0, 1150.0)
	await secs(1.5)
	var n0: int = c.beasts.size()
	Chart.see("gorgona")
	await secs(0.2)
	ok(c.beasts.keys().any(func(id): return id.begins_with("monster gorgona")), "it does not vanish at once")
	await secs(1.5)
	ok(c.beasts.size() == n0 - 1 and not c.beasts.keys().any(func(id): return id.begins_with("monster gorgona")), "charted: its monster has gone, the others are there (%d, %d)" % [n0, c.beasts.size()])
	# a ship sails over one
	var id: String = c.beasts.keys()[0]
	var at: Vector2 = c.beasts[id].b.at
	c.set_process(false)
	c._ship("test", {"id": "test", "kind": "gozzo", "town": 0, "row": {}}, at, true)
	c._beast_seen = ""
	c._see_beasts(0.1)
	ok(not c.beasts[id].up, "a ship comes: it dives")
	c.ships.erase("test")
	c._beast_seen = ""
	c._see_beasts(1.0)
	ok(c.beasts[id].up, "the ship has passed: it is back")
	c.set_process(true)
	Chart.seen = was


func _load() -> void:
	await look(1100.0)
	await secs(1.0)
	c._warm = 1000
	ok(c.share == 1.0, "in the chart")
	Chart.beasts = 4321                                        # (a number no other game here has: it has to come back with the save)
	ok(SAVES.save(f, "sc_number"), "saved")
	f.new_game()
	await secs(2.5)
	ok(c.share == 1.0 and c.towns.is_empty() and c.ships.is_empty(), "New game in the chart: no town, no boat is left on it (%d, %d)" % [c.towns.size(), c.ships.size()])
	ok(c._isles.values().filter(func(o): return o.known > 0.5).size() == 1, "and only the home island is charted")
	if out != "":
		await _snap("no_town")
	ok(Chart.beasts != 4321 and Chart.beasts != 0, "a new game has monsters of its own (%d)" % Chart.beasts)
	Engine.set_meta("sc_loaded", bad)
	print("SC: %d checks, %d failed before the load" % [n, bad])
	f.load_game("sc_number")


## After the load: the scene is new, the camera where it was.
func _loaded() -> void:
	bad += int(Engine.get_meta("sc_loaded"))
	ok(cam.dist > 1000.0, "loaded: the camera is where it was")
	ok(c.share == 1.0 and c.visible, "loaded far out: the chart from the first picture on")
	await secs(1.5)
	await frames(60)
	ok(m.get_tree().root.disable_3d, "and the town is not drawn once it is ready")
	ok(c.towns.size() == Towns.ids().size(), "its towns are on it")
	ok(Chart.beasts == 4321 and not c.beasts.is_empty(), "and the monsters of this game, no others (%d)" % Chart.beasts)
	await wheel(true, 12)
	await secs(1.0)
	ok(c.share == 0.0 and not m.get_tree().root.disable_3d, "the wheel brings the town back")


# ---------------------------------------------------------------- pictures and counts (a window)

func _snap(name: String) -> void:
	while c.process_mode != Node.PROCESS_MODE_DISABLED and c.share != (1.0 if c.is_on else 0.0):    # (a slow computer: the change takes its time)
		await frames(1)
	_whole(true)
	await frames(2)
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
	_whole(false)
	print("SC picture: ", name)


## In the cloud a whole picture of the sea takes many seconds: while it waits the 3D picture is a small one.
func _whole(yes: bool) -> void:
	m.get_viewport().scaling_3d_scale = 1.0 if yes else 0.1


func _count() -> void:
	still(true)
	_whole(false)
	var vp: RID = m.get_viewport().get_viewport_rid()
	for q in [["as now, 1500 m", 1500.0, false], ["chart, 1500 m", 1500.0, true], ["as now, 860 m", 860.0, false], ["chart, 860 m", 860.0, true], ["400 m, chart on", 400.0, true], ["400 m, chart off", 400.0, false]]:
		Quality.set_one("chart", "now" if q[2] else "off", false)
		await look(q[1])
		c._warm = 1000
		await secs(1.5)
		await frames(6)
		_whole(true)
		await frames(3)
		var ts := []
		for i in 5:
			var t := Time.get_ticks_usec()
			await RenderingServer.frame_post_draw
			await m.get_tree().process_frame
			ts.append((Time.get_ticks_usec() - t) / 1000.0)
		ts.sort()
		var R := RenderingServer
		print("SC count: %s: draw calls %d, things %d, triangles %d, a picture %.0f ms (cloud: a processor stands in for the card)" % [q[0], R.get_rendering_info(R.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			R.get_rendering_info(R.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME), R.get_rendering_info(R.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), ts[2]])
		_whole(false)
	Quality.set_one("chart", "now", false)


func _pics() -> void:
	still(true)
	_whole(false)
	DirAccess.make_dir_recursive_absolute(out)
	c._warm = 1000
	# the change in five steps, where it comes when he zooms out from the town
	Quality.set_one("chart", "off", false)
	await look(900.0)
	await frames(8)
	await _snap("now_900")
	QA.look(m, Vector3(225, 0, -190), 0.0, -75.0, 1150.0)
	await frames(6)
	await _snap("now_sea")
	Quality.set_one("chart", "now", false)
	await secs(1.0)
	await _snap("chart_sea")
	await look(900.0)
	await secs(1.0)
	await _snap("chart_900")
	c.process_mode = Node.PROCESS_MODE_DISABLED
	m.get_tree().root.disable_3d = false
	for k in 5:
		c._pic.modulate.a = Rules.soft(k / 4.0)
		await _snap("fade_%d" % k)
	c._pic.modulate.a = 1.0
	c.full = false
	c.process_mode = Node.PROCESS_MODE_INHERIT
	QA.look(m, Vector3(225, 0, -190), 0.0, -75.0, 1500.0)
	await secs(1.0)
	await _snap("chart_far")
	QA.look(m, Vector3(60, 0, 0), 0.0, -80.0, 760.0)
	c.is_on = true
	await secs(1.0)
	await _snap("chart_near")
	# a boat's slip, and the hours
	still(false)
	for i in 40:
		await secs(1.0)
		var ids: Array = c.ships.keys().filter(func(id): return c.ships[id].sea and c.ships[id].there and str(c.ships[id].b.row.job) in ["route", "camp", "trade"])
		if not ids.is_empty():
			c.click("boat " + ids[0])
			break
	still(true)
	await secs(0.6)
	await _snap("chart_slip")
	c.click("")
	m._set_time(23.0)
	QA.look(m, Vector3(225, 0, -190), 0.0, -75.0, 1150.0)
	await secs(0.6)
	await _snap("chart_night")
	m._set_time(11.0)
	var was: Dictionary = Chart.seen.duplicate()
	Chart.seen = {"capraia": true}
	Chart.version += 1
	await secs(0.4)
	await _snap("chart_unknown")
	Chart.seen = was
