extends "res://tests/qa/wakes_bench.gd"
## T2: the short trip of sailing_bench.gd (off a berth, sail up, through the wind, before the wind, sail in, berth) on the game's own sea, with the
## waves, the leaning and the wake: the last look but one before the game itself. No town: a tenth of the memory.
##   godot --path godot --rendering-method forward_plus ... --fixed-fps 12 -s res://tests/qa/sailing_sea.gd -- --out=DIR --view=NAME,boat,from,to,every,yaw,pitch,dist[,height]
## NAME only names the pictures. from, to: seconds of the trip (it takes about 72: up from 14, through the wind at 20, in by 57). every: a picture
## each so many frames. yaw: 0 = the camera is ahead of the boat, 90 to port, 180 astern; "a" before it = a fixed bearing. As many --view as wanted.

const Bench := preload("res://tests/qa/sailing_bench.gd")
const AT := Vector2(-40, -230)


func _view(w: Node3D, s: PackedStringArray) -> void:
	Coin.ready()
	Trades.ready()
	SailingBoat.all = true
	var id := s[1]
	var fps := float(_arg("fps", "12"))
	var b := PropKit.add(w, id, Vector3.ZERO, 0.0, "Afloat")
	var half: Vector2 = b.get_meta("hull_half", Vector2(4, 1.4))
	var boat := SailingBoat.of(b, "sea " + id)
	var p: PackedVector2Array = Bench.course()
	var metres := BoatRoutes.length(p)
	var whole := metres / Bench.V
	var marks := Sailing.leg(0.0, whole, metres, 0.3, 12.0, 12.0)
	var t := maxf(0.0, float(s[2]) - 8.0)                     # (a run-up, so that sail and wake are as they would be)
	var c: Dictionary = Bench.place(p, t, whole)
	b.position = Vector3(AT.x + c.at.x, 0, AT.y + c.at.y)
	sea.add_float(b, half.x, half.y)
	var t0 := Time.get_ticks_msec()
	var k := 0
	var i := 0
	while t <= float(s[3]):
		var dt := 1.0 / fps
		c = Bench.place(p, t, whole)
		var tf := Transform3D(Basis(Vector3.UP, c.yaw), Vector3(AT.x + c.at.x, 0.0, AT.y + c.at.y))
		SailingBoat.clock += dt
		BigBoats.tick(dt)
		var lean := boat.go(tf, {"tied": t >= whole, "since": marks.x + t, "until": marks.y - t}, dt, dt, 1.0, Vector3.ZERO, [])
		sea.set_float_base(b, tf)
		sea.set_float_lean(b, lean)
		var at := Vector3(tf.origin.x, float(s[8]) if s.size() > 8 else 4.0, tf.origin.z)
		var turn := deg_to_rad(float(s[5].trim_prefix("a"))) + (0.0 if s[5].begins_with("a") else float(c.yaw))
		var pitch := deg_to_rad(float(s[6]))
		cam.position = at + Vector3(sin(turn) * cos(pitch), sin(pitch), cos(turn) * cos(pitch)) * float(s[7])
		cam.look_at(at)
		var keep := t >= float(s[2]) and i % int(s[4]) == 0
		root.disable_3d = not keep
		await process_frame
		if keep and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			DirAccess.make_dir_recursive_absolute(_arg("out", "/tmp"))
			root.get_texture().get_image().save_jpg("%s/%s-%s-%03d.jpg" % [_arg("out", "/tmp"), id, s[0], k], 0.92)
			k += 1
		t += dt
		if t >= float(s[2]):
			i += 1
	print("QA sailing sea: %s %s, %.0f s, %d pictures" % [id, s[0], (Time.get_ticks_msec() - t0) / 1000.0, k])
	sea.floats.clear()
	b.queue_free()
	await process_frame
