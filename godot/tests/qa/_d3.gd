extends "res://tests/qa/decor.gd"
func run(main) -> void:
	m = main
	f = m.field
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	await frames(40)
	f.finish_steps()
	T = f.decor()
	D = T.Decor
	var well: Vector2 = f.services.filter(func(s): return Towns.has_piazza(str(s.kind)) and not s.has("site"))[0].at
	var R: RefCounted = Dress.new(f)
	var t0 := Time.get_ticks_usec()
	print("D3 put ", R.dress(well, 200), " in ", (Time.get_ticks_usec() - t0) / 1000, " ms ", R.put)
	for r in 6:
		for k in ["lamp_post", "pot_lemon", "tree_lemon"]:
			f.tool = "decor"
			for i in 40:
				var p := well + Vector2.from_angle(i * 2.4) * (8.0 + i * 0.9)
				t0 = Time.get_ticks_usec()
				if R.on_ground(k, p):
					var a := (Time.get_ticks_usec() - t0) / 1000.0
					t0 = Time.get_ticks_usec()
					T.view.draw()
					print("D3 %s tried %d: click %.1f ms, drawn %.1f" % [k, i, a, (Time.get_ticks_usec() - t0) / 1000.0])
					T.kind = k
					var x := [0, 0, 0, 0, 0]
					t0 = Time.get_ticks_usec()
					T.around(p)
					x[0] = Time.get_ticks_usec() - t0
					t0 = Time.get_ticks_usec()
					T._sure_not(p, D.kind(k), {}, false)
					x[1] = Time.get_ticks_usec() - t0
					t0 = Time.get_ticks_usec()
					for j in 100: T._sure_not(p + Vector2(j * 0.01, 0), D.kind(k), {}, false)
					x[2] = Time.get_ticks_usec() - t0
					t0 = Time.get_ticks_usec()
					T.free_near(p, D.kind(k), 1.8)
					x[3] = Time.get_ticks_usec() - t0
					t0 = Time.get_ticks_usec()
					T.make()
					x[4] = Time.get_ticks_usec() - t0
					print("   around, first, 100 sure, free_near, make: ", x, " ways ", T.around(p).ways.size(), " polys ", T.around(p).polys.size(), " ", T.why if "why" in T else "")
					await m.get_tree().process_frame
					break
	m.get_tree().quit()
