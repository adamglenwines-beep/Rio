extends RefCounted
## P2: "Pull the boats up" off and on again in one sitting: each time the boats lie and sail as they would in a game started that way.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/haul_switch.gd


func run(m) -> void:
	var f: PlotField = m.field
	var seen := []
	for on in [true, false, true]:
		m._stone_switched("beach_haul", on) if m.has_method("_stone_switched") and m.get_method_list().any(func(q): return q.name == "_stone_switched" and q.args.size() == 2) else StoneRun.set_on("beach_haul", on)
		if StoneRun.on("beach_haul") != on:
			StoneRun.set_on("beach_haul", on)
			m._stone_switched("beach_haul")
		for i in 12:
			await m.get_tree().process_frame
		var line := []
		for b: Node3D in f.boats_node.get_children():
			if b.has_meta("ramp") and not b.is_queued_for_deletion():
				line.append("%s haul %s launch %.1f home %s" % [b.get_meta("place"), b.has_meta("haul"), float(b.get_meta("ramp").launch), (b.get_meta("home") as Vector2).distance_to(b.get_meta("ramp").at)])
		seen.append(line)
		print("Haul switch: %s: %s" % ["on" if on else "off", line])
	print("Haul switch: %s" % ("the same again" if seen[0] == seen[2] else "NOT the same again"))
	m.get_tree().quit()
