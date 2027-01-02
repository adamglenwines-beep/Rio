extends RefCounted
## F2: the tests and picture-taking that run inside the game, started by a flag (tests/play/flags.gd). They were part of scripts/main.gd and
## were moved here as they stood. This file holds what several of them need: the mouse and the keys, days that pass, notes kept while the scene
## is built again. `game` is scripts/main.gd.

const Main := preload("res://scripts/main.gd")
var game: Main


## Another file of tests/play/, for what is kept there.
func of(file: String) -> Object:
	return game.play(file)

var _testing := false


## Checks through the clicks: aim the camera at a spot in the world and click it with the left
## button, as the mouse does (press and release on the game's own input handler).
func _click_world(p: Vector3) -> void:
	game.cam.set_view({"target": p, "yaw": 30.0, "pitch": -85.0, "dist": 25.0, "fov": 50.0})
	for fr in 5:
		await game.get_tree().process_frame
	var sp := game.get_viewport().get_camera_3d().unproject_position(p)
	var mv := InputEventMouseMotion.new()
	mv.position = sp
	game.field._unhandled_input(mv)
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = sp
		ev.pressed = pressed
		game.field._unhandled_input(ev)
	await game.get_tree().process_frame


## Every label's text under a node (to read what a pop-up says).
func _all_label_text(root: Node) -> String:
	var out := ""
	var todo: Array = [root]
	while not todo.is_empty():
		var nd: Node = todo.pop_back()
		todo.append_array(nd.get_children())
		if nd is Label and (nd as Label).is_visible_in_tree():
			out += (nd as Label).text + "\n"
		elif nd is RichTextLabel and (nd as RichTextLabel).is_visible_in_tree():
			out += (nd as RichTextLabel).get_parsed_text() + "\n"
	return out


## Overnight 9: a left click on a control. Measured in v1.164 (xvfb, scripted run): the pointer's move
## must go in through the viewport (Input.parse_input_event alone left the mouse where it was), and the
## bottom bar's buttons answer the press only through Input.parse_input_event; this pair works everywhere.
func _click_control(c: Control) -> void:
	var at := c.get_global_rect().get_center()
	var mv := InputEventMouseMotion.new()
	mv.position = at
	mv.global_position = at
	game.get_viewport().push_input(mv, true)
	await game.get_tree().process_frame
	await game.get_tree().process_frame
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = game.get_viewport().get_final_transform() * at    # v1.285: in window pixels, so the click lands at any window size
		ev.global_position = ev.position
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await game.get_tree().process_frame
		await game.get_tree().process_frame


## v1.141: play `days` days of the game's own clock (no player moves), for the save test.
func _save_test_days(days: int) -> void:
	var day_s := float(Coin.cfg.rent.every_seconds)
	for d in days:
		var d0 := Coin.rent_days
		var guard := 0
		while Coin.rent_days == d0 and guard < 180:
			guard += 1
			game.field._play_tick(day_s / 60.0)


## B5: everything here is done with input events only (pointer moves, button presses and keys sent the
## way the mouse and keyboard send them): the Build menu, the group, the card, the clicks on the ground.
## The script only moves the camera, gives the town coin and stone, and reads the result.
func _in_move(sp: Vector2) -> void:
	var mv := InputEventMouseMotion.new()
	mv.position = sp
	mv.global_position = sp
	game.get_viewport().push_input(mv, true)
	await game.get_tree().process_frame
	await game.get_tree().process_frame


func _in_click(sp: Vector2, button := MOUSE_BUTTON_LEFT, shift := false) -> void:
	await _in_move(sp)
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = button
		ev.position = game.get_viewport().get_final_transform() * sp   # C1 (v1.354): the screen is laid out at 1600 x 900 and scaled to the window: a button press comes in window points, so clicks land in a window of any size
		ev.global_position = ev.position
		ev.pressed = pressed
		ev.shift_pressed = shift
		Input.parse_input_event(ev)
		await game.get_tree().process_frame
		await game.get_tree().process_frame
	await game.get_tree().process_frame


## DEMO-ROTATE (2 Jan 2027): one notch of the mouse wheel with Shift held (up = what R once did, down = what T did), where the pointer last was.
func _in_wheel(up := true, shift := true) -> void:
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN
		ev.position = game.get_viewport().get_mouse_position()
		ev.global_position = ev.position
		ev.pressed = pressed
		ev.shift_pressed = shift
		game.get_viewport().push_input(ev, true)
		await game.get_tree().process_frame
		await game.get_tree().process_frame


func _in_key(code: Key) -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await game.get_tree().process_frame
		await game.get_tree().process_frame


## Where a spot on the ground is on the screen.
func _in_at(q: Vector2) -> Vector2:
	return game.get_viewport().get_camera_3d().unproject_position(Vector3(q.x, game.field.height(q.x, q.y), q.y))


func _in_look(q: Vector2, dist := 55.0, lift := 0.0) -> void:
	game.cam.set_view({"target": Vector3(q.x, game.field.height(q.x, q.y) + lift, q.y), "yaw": 30.0, "pitch": -85.0, "dist": dist, "fov": 50.0})
	for fr in 6:
		await game.get_tree().process_frame


## A named button of the game's panels, pressed by a real click. False when it is not on screen.
func _in_press(nm: String, root: Node = null) -> bool:
	for fr in 3:
		await game.get_tree().process_frame
	var from: Node = root if root != null else (game.field.game_ui as Node)
	var c := from.find_child(nm, true, false) as Control
	if c == null or not c.is_visible_in_tree():
		return false
	await _in_click(c.get_global_rect().get_center())
	for fr in 3:
		await game.get_tree().process_frame
	return true


## UI1: on the open dock card: Routes, New route, then the town, the good and the boat ("land" = by land), all by clicks. What the box's button says:
## "Start the route", or "Cannot: " and the whole reason; "" when a click found nothing. Pointing at the boats leaves what each would do in `_in_said`.
var _in_said := {}


func _in_route(to: int, good: String, boat: String) -> String:
	var card: Node = game.field.picker
	if str(game.field.dock_tab) != "routes" and not await _in_press("DockTab_routes", card):
		return ""
	if str(game.field.dock_box) != "new" and not await _in_press("RouteNew", card) or card.find_child("NewRoute", true, false) == null:
		return ""
	if int(game.field.route_pick.to) != to:
		await _in_press("RouteTo_%d" % to, card)
	if good != "" and str(game.field.route_pick.good) != good:
		await _in_press("RouteGood_" + good, card)
	_in_said = {}
	for nm in ["RouteBoat_gozzo", "RouteBoat_tartana", "RouteBoat_leudo", "RouteByLand"]:
		var b := card.find_child(nm, true, false) as Control
		if b != null:
			await _in_move(b.get_global_rect().get_center())
			for fr in 2:
				await game.get_tree().process_frame
			var h := card.find_child("HoverBox", true, false)
			if h == null:                                          # the picked one: it stands in the box itself
				h = card.find_child("RouteFacts", true, false)
			_in_said[nm] = " ".join(h.find_children("*", "Label", true, false).map(func(l): return l.text)) if h != null else ""
	var by := card.find_child("RouteByLand" if boat == "land" else "RouteBoat_" + boat, true, false) as Button
	if by == null or by.disabled:                               # it is grey: its reason
		return "" if by == null else "Cannot: " + str(by.get_meta(&"why", ""))
	await _in_press(str(by.name), card)
	var add := card.find_child("RouteAdd", true, false) as Button
	if add == null or int(game.field.route_pick.to) != to:
		return ""
	return "Start the route" if str(add.get_meta(&"why", "")) == "" else "Cannot: " + str(add.get_meta(&"why"))


## Build -> the group that holds `kind` -> its card, all by clicks. "" when the tool then holds that kind.
func _in_build(kind: String) -> String:
	var gid := ""
	for g in game.field.game_ui.build_groups():
		if (g.kinds as Array).has(kind):
			gid = str(g.id)
	if gid == "":
		return "'%s' is in no Build group" % kind
	if game.field.tool != "place":                               # a second click on Build would put the tool away
		await _in_click((game.field.game_ui.tool_buttons["place"] as Control).get_global_rect().get_center())
		for fr in 3:
			await game.get_tree().process_frame
	if game.field.tool != "place":
		var bb := game.field.game_ui.tool_buttons["place"] as Control
		var hov := game.get_viewport().gui_get_hovered_control()
		return "the Build button did not answer (button '%s' at %s, visible %s, disabled %s; under the mouse: %s; the tool is '%s')" % [str(bb.get("text")), str(bb.get_global_rect()), str(bb.is_visible_in_tree()), str(bb.get("disabled")), str(hov.get_path()) if hov else "nothing", str(game.field.tool)]
	if game.field.game_ui.find_child("Card_" + kind, true, false) == null:
		if not await _in_press("Group_" + gid):
			return "the group button '%s' is not there" % gid
	if not await _in_press("Card_" + kind):
		return "the card for '%s' is not in the group '%s'" % [kind, gid]
	return "" if game.field.tool == "place" and game.field.place_kind == kind else "the card did not take the tool"


func _b5_hint() -> String:
	var t: String = game.field.game_ui.strip_hint.text
	return t.get_slice("\n", 1) if t.contains("\n") else t


## Carts plan D3: a second town on Capraia, at Cala del Ceppo, founded at once by the script (the site is
## filled; no lane is needed). Returns its town id, or -1.
func _found_ceppo() -> int:
	var S: Dictionary = Island.isles[0].cfg.sites
	var keys: Array = S.keys()
	var at := Vector2(S[keys[1]].at[0], S[keys[1]].at[1])
	Coin.purse += Coin.cost("fountain")
	var n0: int = game.field.services.size()
	var why: String = game.field.place_service("fountain", at)
	if game.field.services.size() == n0:
		print("Second town: the well at %s was refused: %s" % [str(at), why])
		return -1
	var site: Dictionary = game.field.services[-1]
	if site.has("site"):
		for i in 40:
			if not Founding.done(site.site):
				Founding.deliver(site.site, 999, 999, 9999, true)
		var done_site: Dictionary = site.site
		site.erase("site")
		var nb := Towns.book(int(site.town))
		Founding.found(nb, 0, done_site)
		Boatyard.found(game.field.boat_book(int(site.town)), "")
		game.field._save_services()
		game.field.services_changed()
		game.field.refresh(false)
	return int(site.get("town", -1))


## v1.280: where the L5 test writes (the cloud machines use /tmp/arr; on a PC set BORGO_OUT to a folder).
func _l5_dir() -> String:
	var d := OS.get_environment("BORGO_OUT")
	return d if d != "" else "/tmp/arr"


## L4: does a course (a polyline) pass through any of these outlines?
func _l4_cross(way: PackedVector2Array, polys: Array) -> bool:
	for k in way.size() - 1:
		var n := maxi(2, int(ceil(way[k].distance_to(way[k + 1]) / 0.5)))
		for i in n + 1:
			var q := way[k].lerp(way[k + 1], float(i) / n)
			for poly in polys:
				if Geometry2D.is_point_in_polygon(q, PackedVector2Array(poly)):
					return true
	return false


## L4: every boat's course today (route boats, voyages, outposts, fishing, anchovy and ramp boats): how many
## there are, how many cross the walls, how many go round with bends.
func _l4_boats(polys: Array) -> Dictionary:
	var out := {"courses": 0, "crossing": 0, "fishing": 0, "fishing_crossing": 0, "round": 0, "examples": []}
	for c in game.field.boat_courses():
		var cp := PackedVector2Array(c)
		out.courses += 1
		if _l4_cross(cp, polys):
			out.crossing += 1
			if (out.examples as Array).size() < 3:
				out.examples.append("a route course from %s to %s" % [str(cp[0].round()), str(cp[cp.size() - 1].round())])
	for b in game.field.boats_node.get_children():
		if b.is_queued_for_deletion() or not b.has_meta("home") or not bool(b.get_meta("sails", false)):
			continue
		var way: PackedVector2Array = b.get_meta("way", PackedVector2Array())
		if way.size() < 2:
			way = PackedVector2Array([b.get_meta("home"), b.get_meta("spot")])
		else:
			out.round += 1
		out.fishing += 1
		if _l4_cross(way, polys):
			out.fishing_crossing += 1
			if (out.examples as Array).size() < 6:
				out.examples.append("a fishing boat from %s to %s (%d points)" % [str(way[0].round()), str(way[way.size() - 1].round()), way.size()])
	return out


## P1: a drag with the left button, by real input events, from one screen spot to another.
func _in_drag(a: Vector2, b: Vector2, steps := 8) -> void:
	await _in_move(a)
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.position = a
	ev.global_position = a
	ev.pressed = true
	Input.parse_input_event(ev)
	await game.get_tree().process_frame
	for k in steps:
		var mv := InputEventMouseMotion.new()
		mv.position = a.lerp(b, float(k + 1) / float(steps))
		mv.global_position = mv.position
		mv.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(mv)
		await game.get_tree().process_frame
		await game.get_tree().process_frame
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.position = b
	up.global_position = b
	up.pressed = false
	Input.parse_input_event(up)
	for fr in 3:
		await game.get_tree().process_frame


## Pick a tool by a click on the tool bar (once more if the bar had just been drawn again).
func _wl_tool(id: String) -> void:
	for attempt in 2:
		if game.field.tool == id:
			return
		for fr in 8:
			await game.get_tree().process_frame
		var b := game.field.game_ui.tool_buttons[id] as Control
		if id == "approve" and not b.visible:                  # with Draw plots on the brush has only its key
			await _in_key(KEY_O)
		else:
			await _in_click(b.get_global_rect().get_center())
		for fr in 6:
			await game.get_tree().process_frame


## The card that a click on this spot opens, as one line.
func _ct_card(at: Vector2, lift: float, dist: float) -> String:
	await _wl_tool("select")
	game.field.close_picker()
	await _in_look(at, dist, 1.0)
	await _in_click(game.get_viewport().get_camera_3d().unproject_position(Vector3(at.x, game.field.height(at.x, at.y) + lift, at.y)))
	for fr in 5:
		await game.get_tree().process_frame
	var t := ""
	if game.field.picker.visible:
		for lb in game.field.picker.find_children("*", "Label", true, false):
			t += (lb as Label).text + " | "
	return t.replace("\n", " / ")


func _ss_view(q: Vector2, dist: float, yaw: float, pitch: float) -> void:
	game.cam.set_view({"target": Vector3(q.x, game.field.height(q.x, q.y) + 2.0, q.y), "yaw": yaw, "pitch": pitch, "dist": dist, "fov": 50.0})
	for fr in 6:
		await game.get_tree().process_frame
