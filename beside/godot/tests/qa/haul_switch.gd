extends RefCounted
## P2: "Pull the boats up" off and on again in one sitting: each time the boats lie and sail as they would in a game started that way.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/haul_switch.gd [--qaramp]  (with a boat ramp built: its winch and its old capstan too)


func run(m) -> void:
	var f: PlotField = m.field
	if "--qaramp" in OS.get_cmdline_user_args():
		var D = load("res://tests/qa/haul_day.gd").new()
		D.m = m
		D.f = f
		await D._ramp()
	var seen := []
	for on in [true, false, true]:
		if on != StoneRun.on("beach_haul"):
			StoneRun.set_on("beach_haul", on)
			m._stone_switched("beach_haul")
		for i in 12:
			await m.get_tree().process_frame
		var line := []
		for b: Node3D in f.boats_node.get_children():
			if b.has_meta("ramp") and not b.is_queued_for_deletion():
				line.append("%s haul %s launch %.1f home %s" % [b.get_meta("place"), b.has_meta("haul"), float(b.get_meta("ramp").launch), (b.get_meta("home") as Vector2).distance_to(b.get_meta("ramp").at)])
		for s in f.services:
			if str(s.kind) == "slipway":
				var w: Variant = RampWinch.drum(s.at)
				var parts := []
				for c in m.find_children("Winch*", "Node3D", true, false):
					if c.name == "Winch" and c.is_visible_in_tree() and not c.is_queued_for_deletion():
						parts.append(c)
				line.append("ramp %s: %d winches, its drum %s" % [(s.at as Vector2).round(), parts.size(), "there" if w != null and parts.any(func(p): return p.is_ancestor_of(w)) else "none"])
		seen.append(line)
		print("Haul switch: %s: %s" % ["on" if on else "off", line])
	print("Haul switch: %s" % ("the same again" if seen[0] == seen[2] else "NOT the same again"))
	m.get_tree().quit()
