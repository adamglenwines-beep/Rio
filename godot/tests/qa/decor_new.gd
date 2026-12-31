extends "res://tests/qa/decor_shots.gd"
## The new decorations (washing, benches, oars, harbour things) in a real town: put by the tool itself, looked over, saved and read again; and pictures.

func run(main) -> void:
	m = main
	f = m.field
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	m.get_viewport().disable_3d = true
	await frames(40)
	f.finish_steps()
	T = f.decor()
	D = T.Decor
	var out := QA.arg("out", "")
	var well: Vector2 = f.services.filter(func(s): return Towns.has_piazza(str(s.kind)) and not s.has("site"))[0].at
	var mid := Vector3(well.x, f.walk_y(well) + 1.5, well.y)
	var R: RefCounted = Dress.new(f)
	f.tool = "decor"
	T.turn = 0
	var houses: Array = f.plots.houses.filter(func(h): return str(h.get("kind", "")) != "annex" and f.house_nodes.has(h.key))
	houses.sort_custom(func(a, b): return (a.m as Vector2).distance_squared_to(well) < (b.m as Vector2).distance_squared_to(well))
	var walls := ["bench_wood", "oars_leaning", "bench_stone", "pot_geranium", "barrel", "crate"]
	var n := 0
	for h in houses.slice(0, 60):
		for i in (h.poly as Array).size():
			if int(R.put.get("washing", 0)) < 8:
				for s in [0.0, 0.3, -0.3]:
					if R.across("washing", h, i, 0.5, s):
						break
			var k: String = walls[n % walls.size()]
			if int(R.put.get(k, 0)) >= 3:
				n += 1
				continue
			T.kind = k
			T.first = {}
			if R.wall_ray(h, i, 0.3 if i % 2 else 0.7, 1.0) and R.tried(k):
				T.put(T.make().m)
				T._nth += 1
				R.put[k] = int(R.put.get(k, 0)) + 1
				n += 1
	var open := ["lobster_pot", "rope_coil", "net_heap", "barrel", "crate", "pot_geranium"]
	for j in 90:
		R.on_ground(open[j % open.size()], well + Vector2.from_angle(j * 0.9) * (4.0 + j * 0.12))
	f.tool = "select"
	T.last = []
	T.view.draw(true)
	T.after()
	print("Decor: put ", R.put)
	print("Decor: refused ", str(R.no).left(900))
	for k in ["washing", "pot_geranium", "bench_wood", "bench_stone", "oars_leaning", "lobster_pot", "rope_coil", "net_heap", "barrel", "crate"]:
		say(int(R.put.get(k, 0)) > 0, "%s: %d" % [k, int(R.put.get(k, 0))])
	look_over("put")
	var words := func() -> String: return JSON.stringify(D.to_save())
	var before: String = words.call()
	D.from_save(JSON.parse_string(before))
	say(words.call() == before, "saved and read again, word for word")
	T.view.draw(true)
	f.refresh()
	f.finish_steps()
	await frames(4)
	f.finish_steps()
	T._due = D.made.duplicate()
	while not T._due.is_empty():
		T.look_again(5.0)
	say(words.call() == before, "all looked at again: they stay (%d)" % D.made.size())
	look_over("after a new look")
	if out != "":
		QA.prep(m, 10.5)
		m.get_viewport().disable_3d = false
		for k in ["washing", "bench_wood", "oars_leaning", "net_heap", "town"]:
			var v := best_look(D.made, [], 16.0, mid) if k == "town" else best_look(D.made.filter(func(q): return q.k == k), [k], 0.0, mid)
			if v.is_empty():
				print("Decor: no look at ", k)
				continue
			QA.look(m, v[0], v[1], v[2], float(v[3]) * (1.5 if k != "town" else 1.0))
			T.view._t = 0.0
			await QA.snap(m, "%s/%s.jpg" % [out, k], 6)
	print("Decor: %s" % ("ALL OK" if bad == 0 else "%d WRONG" % bad))
	m.get_tree().quit()
