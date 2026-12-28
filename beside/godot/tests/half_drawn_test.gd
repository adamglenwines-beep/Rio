extends SceneTree
## E1: what is half drawn or half placed goes when a tool is picked, whichever it is and the same one again too.
##   godot --headless --path godot -s tests/half_drawn_test.gd
## The same with the real mouse and keys, in the running game: tests/qa/half_drawn.gd (it needs a window).
var n := 0
var bad := 0


func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)


func _init() -> void:
	Households.ready()
	Towns.ready()
	Uses.ready()
	Play.ready()
	var f := PlotField.new()                                   # the field by itself: no town, no picture
	for b in ["draw_btn", "delete_btn", "use_btn", "approve_btn", "place_btn"]:
		f.set(b, Button.new())
	f.status = Label.new()
	# the points of every tool that is drawn in steps: the variables whose names end in _pts, and the lane's
	var steps := ["drawing"]
	for v in f.get_property_list():
		if int(v.type) == TYPE_ARRAY and str(v.name).ends_with("_pts"):
			steps.append(str(v.name))
	ok(steps.has("wall_pts") and steps.has("pier_pts") and steps.has("pz_pts"), "the breakwall, the pier and the piazzetta are among them: %s" % str(steps))
	for t: String in ["select", "draw", "delete", "approve", "paint", "edit", "suggest", "use", "zone", "place", "place"]:
		var was := f.tool
		for s in steps:
			f.set(s, [Vector2(1, 2), Vector2(9, 2)])
		f.quays().pts = [Vector2(1, 2), Vector2(9, 2)]
		f.wall_tint = [[Vector2(3, 3), "calm"]]
		f.wall_why = "too long"
		f.pier_keep = true
		f.pz_keep = true
		f._ghost = {"kind": "wood_store", "at": Vector2(5, 5), "turn": 0, "why": "", "hover": Vector2(5, 5)}
		f._take_warn = {"kind": "wood_store", "at": Vector2(5, 5)}
		f.edit_drag = 2
		f.edit_ghost = [Vector2(1, 1), Vector2(4, 1), Vector2(4, 4)]
		f.edit_last_ok = [Vector2(1, 1), Vector2(4, 1), Vector2(4, 4)]
		f.edit_ghost_why = "too narrow"
		f.ask_from = Vector2(1, 1)
		f.ask_preview = {"pts": PackedVector2Array([Vector2(1, 1), Vector2(4, 1)]), "side": 1.0}
		var box := PanelContainer.new()
		f.second_box = box
		f.set_tool(t)
		var left := []
		for s in steps:
			if not (f.get(s) as Array).is_empty():
				left.append(s)
		if not f.quays().pts.is_empty():
			left.append("the quay")
		for v in ["wall_tint", "wall_why", "_ghost", "_take_warn", "ask_preview", "edit_ghost", "edit_last_ok", "edit_ghost_why"]:
			if not f.get(v).is_empty():
				left.append(v)
		if f.pier_keep or f.pz_keep:
			left.append("the last answer kept instead of the first hint")
		if f.edit_drag >= 0:
			left.append("a corner still held")
		if f.ask_from != null:
			left.append("ask_from")
		if f.second_box != null or not box.is_queued_for_deletion():
			left.append("the question about a second well")
		ok(f.tool == t and left.is_empty(), "from '%s' to '%s': left over: %s" % [was, t, str(left)])
	for v in f.get_property_list():                              # its own nodes were never put in the scene: free them one by one
		var x = f.get(str(v.name)) if int(v.type) == TYPE_OBJECT else null
		if is_instance_valid(x) and x is Node and x != f and (x as Node).get_parent() == null:
			(x as Node).free()
	f.free()
	print("half_drawn_test: %d checks, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)
