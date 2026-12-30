extends "res://tests/qa/decor.gd"
## DECO2: what each part of 200 decorations costs at night close by: the same picture with one of them switched off, in turns with the whole.
##   --play --plotdraw --askplots --qa=res://tests/qa/decor_parts.gd --qasave=town270 [--secs=8] [--only=all,nothing,real lights] [--rounds=3] [--day]   (a real card, or a machine without one: then only the shares mean anything)
var got := {}

func run(main) -> void:
	m = main
	f = m.field
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	m.get_viewport().disable_3d = true
	await frames(40)
	f.finish_steps()
	T = f.decor()
	D = T.Decor
	var rid: RID = m.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var wells: Array = f.services.filter(func(s): return Towns.has_piazza(str(s.kind)) and not s.has("site"))
	var well: Vector2 = wells[0].at
	var R: RefCounted = Dress.new(f)
	T._near = {}
	print("Decor parts: put ", R.dress(well, 200))
	m.get_viewport().disable_3d = false
	m.sun_follows = false
	m._set_time(11.0 if QA.arg("day", "") != "" else 22.0)
	m.cam.set_view({"target": Vector3(well.x, f.walk_y(well) + 1.5, well.y), "yaw": 25.0, "pitch": -22.0, "dist": 24.0, "fov": 45.0})
	for i in 10:
		await frames(1)
		print("Decor parts: picture ", i, " at ", Time.get_ticks_msec())
	var V: Node3D = T.view
	var kinds := {"flags": ["flag", "Tie"], "bulbs": ["bulb", "Wire"], "posts": ["lamp_post", "lamp_arm"], "wall lamps": ["lamp_wall"], "pots": ["pot_"], "trees": ["tree_"], "shine": ["glow"]}
	var ways: Array = ["all", "nothing", "real lights", "pools", "ropes"] + kinds.keys() + ["reach 6", "half the lights", "no gleam"]
	if QA.arg("only", "") != "":
		ways = Array(QA.arg("only", "").replace("_", " ").split(","))
	var L: Dictionary = D.cfg.light.duplicate()
	print("Decor parts: %d flames, %d groups" % [V.lamps.size(), V._groups.size()])
	for r in int(QA.arg("rounds", "3")):
		for w: String in ways:
			V.visible = w != "nothing"
			V.set_process(w != "real lights")
			for l in V._reals:
				l.visible = l.visible and w != "real lights"
			_show(V, "pool", w != "pools")
			_show(V, "rope", w != "ropes")
			var off := []
			if kinds.has(w):
				for key: String in V._groups:
					if kinds[w].any(func(b): return key.begins_with(b)):
						for n in V._groups[key][0]:
							n.visible = false
							off.append(n)
			if w == "half the lights":
				V._real_lights(1.0)
				var on: Array = V._reals.filter(func(l): return l.visible)
				for i in on.size():
					on[i].visible = i % 2 == 0
				V.set_process(false)
			for l in V._reals:
				l.omni_range = 6.0 if w == "reach 6" else float(L.reach)
				l.light_specular = 0.0 if w == "no gleam" else 0.2
			await frames(2)
			var t := Time.get_ticks_usec()
			var n := 0
			while Time.get_ticks_usec() - t < float(QA.arg("secs", "8")) * 1000000.0 or n < 2:
				await m.get_tree().process_frame
				n += 1
			if not got.has(w):
				got[w] = []
			print("Decor parts: ", r, " ", w, " ", n)
			got[w].append((Time.get_ticks_usec() - t) / 1000.0 / n)
			for q in off:
				q.visible = true
			_show(V, "pool", true)
			_show(V, "rope", true)
			V.set_process(true)
			V._t = 0.0
	for w in ways:
		var s: Array = got[w].duplicate()
		s.sort()
		print("Decor parts: without %-16s %.1f ms a picture %s" % [w if w != "all" else "(all there)", s[s.size() / 2], str(got[w].map(func(q): return snappedf(q, 0.1)))])
	m.get_tree().quit()


func _show(V: Node3D, what: String, yes: bool) -> void:
	for key: String in V._groups:
		if key.begins_with(what):
			for n in V._groups[key][0]:
				n.visible = yes
