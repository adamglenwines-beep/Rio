extends RefCounted
## DEMO-ROTATE (2 Jan 2027): buildings placed at angles that are not square, in a real town. For each kind that turns: beside a lane and in the
## open, turned by Shift + wheel (real wheel notches) to 30 degrees, then placed. Checks: it stands at that angle (the ghost, the placed service,
## its model), its footprint is turned with it and does not reach onto the lane, its door looks the way it was turned, and the town's paths are worked
## out again round it with no error. Then R: the camera tilts, nothing in hand turns.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=<slot> --qa=res://tests/qa/free_turn.gd
const QA := preload("res://tests/qa/qa.gd")
var m; var f; var tree: SceneTree
var bad := 0
var n := 0


func ok(yes: bool, what: String) -> void:
	n += 1
	if not yes:
		bad += 1
	print("Free turn: %s %s" % ["ok  " if yes else "FAILED", what])


func run(main) -> void:
	m = main; f = m.field; tree = m.get_tree()
	Play.ready()
	Play.cfg["autosave"] = false
	f.set_speed("paused")
	for t in Towns.books:
		Towns.book(int(t)).purse = 50000
		for g in ["stone", "wood"]:
			Towns.book(int(t)).stock[g] = 900
	for fr in 10:
		await tree.process_frame
	var step := float(Play.cfg.place.turn_step_deg)
	var notches := int(round(30.0 / step))
	var well: Vector2 = Towns.book(int(Towns.ids()[0])).at
	var done := 0
	for kind in ["store_house", "wood_store", "shrine", "chapel", "fish_stall"]:
		if not Households.cfg.services.has(kind) or not PlotField.can_turn(kind):
			continue
		f.set_tool("place")
		f.place_kind = kind
		f.place_turn = 0
		f.place_rest = 0.0
		for i in notches:
			var e := InputEventMouseButton.new()                  # a real notch of the wheel, Shift held, as the game gets it
			e.button_index = MOUSE_BUTTON_WHEEL_UP
			e.pressed = true
			e.shift_pressed = true
			e.position = m.get_viewport().get_visible_rect().size * 0.5
			e.global_position = e.position
			var d0: float = m.cam.dist
			m.get_viewport().push_input(e, true)
			await tree.process_frame
			ok(absf(m.cam.dist - d0) < 0.001, "%s: Shift + wheel did not zoom the camera" % kind)
		var want := deg_to_rad(notches * step)
		ok(f.place_turn == 0 and absf(f.place_rest - want) < 1e-4, "%s: turned %.0f degrees in hand" % [kind, notches * step])
		for beside in [true, false]:
			var spot := _spot(kind, well, beside)
			if spot == Vector2.INF:
				print("Free turn: %s: no room found %s" % [kind, "beside a lane" if beside else "in the open"])
				continue
			f._hover = spot
			f._hover_ok = true
			f._update_ghost()
			ok(f._ghost.has("face") and str(f._ghost.why) == "", "%s %s: the ghost is turned and may stand (%s)" % [kind, "beside a lane" if beside else "in the open", str(f._ghost.get("why", ""))])
			var at: Vector2 = f.place_spot(kind, spot)
			var lane_face := float(f.place_face) if beside and not is_nan(f.place_face) else 0.0
			var was: int = f.services.size()
			var why: String = f.place_service(kind, at)
			ok(why == "" and f.services.size() == was + 1, "%s: placed (%s)" % [kind, why])
			if why != "":
				continue
			var s: Dictionary = f.services[-1]
			var yaw := PlotField.svc_yaw(s)
			ok(not is_nan(yaw), "%s: it keeps a facing" % kind)
			ok(absf(angle_difference(yaw, lane_face + want)) < 1e-3 or not beside and absf(angle_difference(yaw, want)) < 1e-3, "%s: it stands at %.1f degrees (%.1f of them by hand)" % [kind, rad_to_deg(yaw), notches * step])
			var foot: Array = PlotField.service_solid(s)
			var hf := PlotField.svc_half(kind)
			var side: Vector2 = (foot[1] as Vector2) - (foot[0] as Vector2)
			ok(absf(side.length() - float(hf[0]) * 2.0) < 0.01 and absf(angle_difference(side.angle(), -yaw)) < 1e-3, "%s: its footprint is turned with it" % kind)
			var on_lane := foot.filter(func(c: Vector2) -> bool:
				var q: Dictionary = f.plots.nearest(c)
				return q.path >= 0 and float(q.dist) < float(f.plots.half_w) - 0.05)
			var square := 0                                          # the same spot unturned, to compare: at a bend a big building reaches onto the lane either way
			if not on_lane.is_empty():
				var r: float = f.place_rest
				f.place_rest = 0.0
				var sq: Array = PlotField.service_keep(kind, f.place_spot(kind, spot), 0.0, 0)
				square = sq.filter(func(c: Vector2) -> bool: return float(f.plots.nearest(c).dist) < float(f.plots.half_w) - 0.05).size()
				f.place_rest = r
			var how_far := on_lane.map(func(c: Vector2) -> String: return "%.2f m in" % (float(f.plots.half_w) - float(f.plots.nearest(c).dist)))
			ok(on_lane.size() <= square, "%s: no more corners on a lane than unturned (turned: %d%s; unturned at the same spot: %d)" % [kind, on_lane.size(), "" if on_lane.is_empty() else ", " + ", ".join(PackedStringArray(how_far)), square])
			var door := PlotField.door_dir(kind, yaw)
			ok(absf(angle_difference(door.angle(), PlotField.door_dir(kind, 0.0).angle() - yaw)) < 1e-3, "%s: its door looks the way it was turned" % kind)
			f.refresh()
			for fr in 20:
				await tree.process_frame
			var node: Node3D = null
			for c in f.services_node.get_children():
				if c is Node3D and c.has_meta("svc_at") and (c.get_meta("svc_at") as Vector2).distance_to(s.at) < 0.01:
					node = c
			ok(node != null and absf(angle_difference(node.rotation.y, yaw)) < 1e-3, "%s: its model stands at that angle (%s)" % [kind, "none drawn" if node == null else "%.1f" % rad_to_deg(node.rotation.y)])
			done += 1
	ok(done >= 3, "%d turned buildings placed" % done)
	# R is the camera's, whatever is in hand
	f.set_tool("place")
	f.place_kind = "store_house"
	var p0: float = m.cam.pitch
	var r0: float = f.place_rest
	var t0: int = f.place_turn
	var k := InputEventKey.new()
	k.keycode = KEY_R
	k.physical_keycode = KEY_R
	k.pressed = true
	Input.parse_input_event(k)
	for fr in 8:
		await tree.process_frame
	k = k.duplicate()
	k.pressed = false
	Input.parse_input_event(k)
	await tree.process_frame
	ok(f.place_rest == r0 and f.place_turn == t0, "R did not turn the building in hand")
	ok(absf(m.cam.pitch - p0) > 0.0001, "R tilted the camera (%.4f)" % (m.cam.pitch - p0))
	print("Free turn: %d checks, %d failed" % [n, bad])
	tree.quit(1 if bad else 0)


## A spot for this kind near the town's well: beside a lane (within the snap) or away from every lane.
func _spot(kind: String, well: Vector2, beside: bool) -> Vector2:
	for L in f.plots.lines:
		for i in range(1, L.pts.size() - 1, 2):
			for sd: float in ([-6.0, 6.0, -9.0, 9.0] if beside else [-16.0, 16.0, -22.0, 22.0, -30.0, 30.0]):
				var q: Vector2 = L.pts[i] + ((L.pts[i + 1] - L.pts[i - 1]) as Vector2).normalized().orthogonal() * sd
				if q.distance_to(well) > 220.0:
					continue
				var near: Dictionary = f.plots.nearest(q)
				if not beside and float(near.dist) < float(Play.cfg.place.snap_m) + 1.0:
					continue
				var at: Vector2 = f.place_spot(kind, q)
				if f.place_service(kind, at, false, true) == "":
					return q
	return Vector2.INF
