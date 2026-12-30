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
	print("Decor click: done")
	m.get_tree().quit()


func _stats(L: Array) -> String:
	if L.is_empty():
		return "-"
	var s := L.duplicate()
	s.sort()
	return "%.1f (longest %.1f, n %d)" % [s[s.size() / 2], s[-1], s.size()]
