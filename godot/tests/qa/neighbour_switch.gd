extends "res://tests/qa/qa.gd"
## NEIGH1: the switch of the graphics page, clicked: the town goes and comes back, its foam with it. PC renderer:
##   --play --qa=res://tests/qa/neighbour_switch.gd --out=DIR
func run(m) -> void:
	var bad := 0
	for i in 20:
		await m.get_tree().process_frame
	var V: Array = NeighbourTown.cfg.view
	var page = m.field.game_ui.graphics_page
	var had := 0
	var off := 0
	for step in [["on", true], ["off", false], ["on_again", true]]:
		if step[0] != "on":
			var t0 := Time.get_ticks_msec()
			page.find_children("neighbour_" + ("now" if step[1] else "off"), "Button", true, false)[0].pressed.emit()
			print("NEIGH switch: the click took %d ms" % (Time.get_ticks_msec() - t0))
		for i in 4:
			await m.get_tree().process_frame
		var there: int = m.find_children("NeighbourTown*", "", false, false).size()
		var foam: Image = m.valley_water.get_shader_parameter("shore_tex").get_image()
		var sum: int = hash(foam.get_data())
		if step[0] == "on":
			had = sum
		elif step[0] == "off":
			off = sum
		var right: bool = there == (1 if step[1] else 0) and is_instance_valid(NeighbourTown.now) == step[1] and (step[0] == "on" or (sum != had if step[0] == "off" else sum != off))
		bad += 0 if right else 1
		print("NEIGH switch %s: %s (%d towns, the map of the foam changed: %s)" % [step[0], "right" if right else "WRONG", there, step[0] != "on" and sum != (had if step[0] == "off" else off)])
		prep(m, 13.0)
		look(m, Vector3(V[0], V[1], V[2]), V[3], V[4], V[5], V[6])
		await snap(m, "%s/neigh_%s.png" % [arg("out", "user://neigh"), step[0]])
	look(m, Vector3(NeighbourTown.cfg.at[0], 6, NeighbourTown.cfg.at[1]), 30, -28, 75, 44)
	await snap(m, "%s/neigh_close.png" % arg("out", "user://neigh"))
	print("NEIGH switch: %d wrong" % bad)
	m.get_tree().quit(1 if bad else 0)
