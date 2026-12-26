extends SceneTree
## Y9 (26 Dec 2026): what a picture costs with many of him at once, from finished points and from bones, in turns.  godot --path godot -s res://tests/qa/bones_speed.gd -- [--men=40] [--rounds=8]
func _arg(k: String, or_: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % k):
			return a.get_slice("=", 1)
	return or_


func _init() -> void:
	TossShow.ready()
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-50, 40, 0)
	root.add_child(sun)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.look_at_from_position(Vector3(0, 9, 16), Vector3(0, 0, 0))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var all := {}
	for bent: bool in [false, true]:
		all[bent] = []
		for i in int(_arg("men", "40")):
			var m := MeshInstance3D.new()
			m.mesh = TossShow.way(bent).mesh
			m.position = Vector3(i % 10 - 4.5, 0, i / 10 * 1.5)
			m.visible = false
			m.set_instance_shader_parameter("pick", Vector3(0.1, 0.5, 0.9))
			root.add_child(m)
			all[bent].append(m)
	var took := {false: [], true: [], "none": []}
	var P := TossShow.way(false)
	for r in int(_arg("rounds", "8")) + 1:
		for how in [false, true, "none"]:
			for b in all:
				for m in all[b]:
					m.visible = str(b) == str(how)
			for i in 14:
				var c := 9.4 * i / 14.0
				var M := BeachHaulShow.moment({"count": P.count, "seconds": P.seconds, "row": 0}, c)
				for b in all:
					for m: MeshInstance3D in all[b]:
						if b:
							m.set_instance_shader_parameter("row", TossShow.row_at(TossShow.way(true).times, c))
						else:
							m.set_instance_shader_parameter("rows", M[0])
							m.set_instance_shader_parameter("part", M[1])
				var t := Time.get_ticks_usec()
				await process_frame
				await RenderingServer.frame_post_draw
				if r > 0 and i > 3:
					took[how].append((Time.get_ticks_usec() - t) / 1000.0)
	for how in took:
		took[how].sort()
		print("Bones speed: %s: middle %.1f ms, a quarter under %.1f, three quarters under %.1f" % [{"false": "finished points", "true": "bones", "none": "nobody"}[str(how)], took[how][took[how].size() / 2], took[how][took[how].size() / 4], took[how][took[how].size() * 3 / 4]])
	quit()
