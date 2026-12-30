extends "res://tests/qa/decor.gd"
## DECO2: where the time goes when one more decoration is put (headless is enough: the drawing's own time is not in it).
##   --play --plotdraw --askplots --qa=res://tests/qa/decor_click.gd --qasave=town270
func run(main) -> void:
	m = main
	f = m.field
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	await frames(40)
	f.finish_steps()
	T = f.decor()
	D = T.Decor
	var wells: Array = f.services.filter(func(s): return Towns.has_piazza(str(s.kind)) and not s.has("site"))
	var well: Vector2 = wells[0].at
	f.tool = "decor"
	var cold := []
	for i in 30:
		var p := well + Vector2.from_angle(i * 2.4) * (8.0 + i * 0.9)
		T._near = {}
		var t := Time.get_ticks_usec()
		T.around(p)
		cold.append((Time.get_ticks_usec() - t) / 1000.0)
	print("Decor click: what lies round a new spot (cold), ms: ", _stats(cold))
	var R: RefCounted = Dress.new(f)
	print("Decor click: put ", R.dress(well, 200))
	for k in ["lamp_post", "pot_lemon", "tree_lemon", "bunting", "bulbs"]:
		var make := []
		var warm := []
		var put := []
		T.kind = k
		for i in 40:
			var p := well + Vector2.from_angle(i * 2.4) * (8.0 + i * 0.9)
			R.point(Vector3(p.x, f.walk_y(p), p.y), Vector3(0.2, 2.0, 0.3))
			T.first = {}
			T._near = {}
			var t := Time.get_ticks_usec()
			var M: Dictionary = T.make()
			make.append((Time.get_ticks_usec() - t) / 1000.0)
			if make[-1] > 25.0: 
				print("slow ", k, " ", M.why, " ", make[-1])
				if make[-1] > 60.0:
					var ps := range(50).map(func(j): return p + Vector2.from_angle(j) * j * 0.036)
					_t("  walk_y", func(): for j in ps: f.walk_y(j))
					_t("  stand", func(): for j in ps: f.stand_height(j))
					_t("  paved", func(): for j in ps: f.paved_y(j))
					_t("  ground_y", func(): for j in ps: f._ground_y(j))
					_t("  apron", func(): for j in ps: f.apron_y(j))
					_t("  breakwall", func(): for j in ps: f.breakwalls().y_at(j))
			t = Time.get_ticks_usec()
			M = T.make()
			warm.append((Time.get_ticks_usec() - t) / 1000.0)
			if str(D.kind(k).how) == "line":
				var a := Vector3(p.x, f.walk_y(p) + 4.0, p.y)
				M = {"m": {"k": k, "look": 0, "a": {"on": "pole", "p": a}, "b": {"on": "pole", "p": a + Vector3(8, 0, 0)}}, "why": ""}
			if str(M.why) != "" or M.m.is_empty():
				continue
			t = Time.get_ticks_usec()
			T.put(M.m)
			put.append((Time.get_ticks_usec() - t) / 1000.0)
			T.remove(M.m) if put.size() % 2 else null
		print("Decor click: %-9s a spot looked for: new ground %s, known ground %s; put and drawn %s" % [k, _stats(make), _stats(warm), _stats(put)])
	_split(well)
	print("Decor click: done")
	m.get_tree().quit()


func _stats(L: Array) -> String:
	if L.is_empty():
		return "-"
	var s := L.duplicate()
	s.sort()
	return "%.1f (longest %.1f, n %d)" % [s[s.size() / 2], s[-1], s.size()]

func _t(name_: String, what: Callable) -> void:
	var L := []
	for i in 9:
		var t := Time.get_ticks_usec()
		what.call()
		L.append((Time.get_ticks_usec() - t) / 1000.0)
	print("Decor click: split %-22s %s" % [name_, _stats(L)])

func _split(well: Vector2) -> void:
	var V = T.view
	_t("ground_blocks", func(): f.ground_blocks(well, 15.0))
	_t("stairs ground", func(): f.stairs().ground(0.0, 0.2))
	_t("ramps", func(): f.ramps().on_ground())
	_t("terrace works", func(): f.terrace_works())
	_t("gaps solid", func(): f.gaps().solid())
	_t("trips", func():
		var known := {}
		var n := 0
		for t in f.movers.trips:
			var path: PackedVector2Array = t.path
			var h := hash(path)
			if known.has(h):
				continue
			known[h] = true
			for i in path.size() - 1:
				n += 1)
	_t("houses", func():
		for h in f.plots.houses:
			if (h.poly[0] as Vector2).distance_squared_to(well) < 1600.0 and Play.is_approved(h): pass)
	print("Decor click: trips ", f.movers.trips.size(), " houses ", f.plots.houses.size(), " made ", D.made.size(), " lamps ", V.lamps.size())
	for i in 3:
		_t("walk_y 100", func():
			for k in 100: f.walk_y(well + Vector2(k * 0.1, i)))
	_t("nearest_sample 100", func():
		for k in 100: f.plots.nearest_sample(well + Vector2(k * 0.1, randf())))
	_t("hash of all", func():
		for q in D.made: hash(q))
	_t("draw, nothing new", func(): V.draw(true))
	_t("pools", func(): V._pool_mesh(V.lamps))
	var ropes := []
	for q in D.made: for k in V._of[q.id][1]: if k.begins_with('rope'): ropes.append_array(V._of[q.id][1][k])
	_t("ropes %d" % ropes.size(), func(): V.rope_mesh(ropes))
	_t("LastActs", func(): LastActs.did("x", well))
	_t("one", func(): V._one(D.made[3]))
	_t("again (preview)", func(): T._again())
