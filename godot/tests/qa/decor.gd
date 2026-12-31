extends RefCounted
## DECO1: the decorations in a real town, without a window: every kind is put, nothing is in the way, nothing hangs in the air; Ctrl+Z, taking away, saved and loaded; what a house, a lane or a new game does
## to them; and what the pointer and a click cost. Lines begin with "Decor".
##   --play --plotdraw --askplots --qa=res://tests/qa/decor.gd --qasave=late [--most=200]
const QA := preload("res://tests/qa/qa.gd")
const Dress := preload("res://tests/qa/decor_dress.gd")
var m
var f
var T
var D
var bad := 0


func say(ok: bool, words: String) -> void:
	bad += 0 if ok else 1
	print("Decor %s: %s" % ["ok   " if ok else "WRONG", words])


func frames(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


## Everything that may be wrong with what stands there now.
func look_over(when: String) -> void:
	var wrong := {}
	var note := func(w: String, p) -> void:
		wrong[w] = wrong.get(w, []) + [p]
	for q in D.made:
		if q.has("at"):
			var why: String = T.stand_why(q.at, T._looking(D.kind(q.k), float(q.get("yaw", 0.0))), q)
			if why != "":
				note.call("stands badly: " + why, [q.k, q.at])
		for e in [q] if q.has("p") else [q.a, q.b] if q.has("a") else []:
			if e.has("o"):
				if not T.flat(e.p, e.o, D.kind(q.k).half if q.has("p") else D.cfg.line.half):
					note.call("not on a wall", [q.k, e.p])
				if T.inside((e.p as Vector3) + Vector3(e.o.x, 0, e.o.y) * 0.35):
					note.call("inside a house", [q.k, e.p])
				if e.p.y - f.walk_y(Vector2(e.p.x, e.p.z) + e.o * 0.5) < 2.2:
					note.call("too low on the wall", [q.k, e.p])
			elif e.has("on") and e.on == "post" and D.by_id(e.id).is_empty():
				note.call("tied to nothing", q.k)
		if q.has("a"):
			var w: String = T._hangs(q)
			if w != "":
				note.call("line: " + w, [q.k, q.a.p, q.b.p])
	say(wrong.is_empty(), "%s: %d pieces, nothing wrong with any%s" % [when, D.made.size(), "" if wrong.is_empty() else ": " + str(wrong).left(900)])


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
	MoversView.on = true
	f.movers.dirty = true
	Growth.speed = "slow"
	for i in 200:
		await frames(1)
		if f.movers.trips.size() > 20:
			break
	Growth.speed = "paused"
	print("Decor: ", f.plots.houses.size(), " houses, ", f.house_nodes.size(), " drawn, trips ", f.movers.trips.size() if f.movers else -1)
	var well: Vector2 = f.services.filter(func(s): return Towns.has_piazza(str(s.kind)))[0].at
	if QA.arg("step", "") == "save":                              # a town dressed and saved; --step=load --qasave=<that slot> in a second run looks at it
		(Dress.new(f) as RefCounted).dress(well, 100)
		print("Decor: saved ", SaveGame.save(f, "decorset"), ", ", D.made.size(), " pieces, ", JSON.stringify(D.to_save()).md5_text())
		m.get_tree().quit()
		return
	if QA.arg("step", "") == "load":
		print("Decor: loaded, ", D.made.size(), " pieces, ", JSON.stringify(D.to_save()).md5_text(), ", still due: ", T._due.size())
		look_over("loaded")
		m.get_tree().quit()
		return
	# 1. what the pointer costs
	f.set_tool("decor")
	var R: RefCounted = Dress.new(f)
	var ms := {}
	for k in D.cfg.order:
		T.pick(k)
		var h: Dictionary = f.plots.houses[7]
		for i in 6:
			if str(D.kind(k).how) == "ground":
				R.point(Vector3(well.x + i, f.walk_y(well), well.y + 4.0), Vector3(0.3, 1.0, 0.4))
			else:
				R.wall_ray(h, i % 4, 0.3 + i * 0.05, 3.0)
			var t := Time.get_ticks_usec()
			f._draw_preview()
			ms[k] = maxf(float(ms.get(k, 0.0)), (Time.get_ticks_usec() - t) / 1000.0) if i > 0 else 0.0
	print("Decor: the pointer costs at most, ms: ", ms)
	T.pick("bunting")
	# 2. a town dressed
	var t0 := Time.get_ticks_msec()
	var most := int(QA.arg("most", "160"))
	var n: int = R.dress(well, most)
	print("Decor: %d put in %d ms: %s" % [n, Time.get_ticks_msec() - t0, str(R.put)])
	print("Decor: refused: ", R.no)
	for k in D.cfg.order:
		say(int(R.put.get(k, 0)) > 0 or str(k).begins_with("tree"), "%s: %d" % [k, int(R.put.get(k, 0))])
	look_over("put")
	var t1 := Time.get_ticks_usec()
	T.view.draw(true)
	print("Decor: all drawn afresh in %.1f ms, %d groups, %d flames" % [(Time.get_ticks_usec() - t1) / 1000.0, T.view._groups.size(), T.view.lamps.size()])
	var one := D.add({"k": "pot_bay", "at": well + Vector2(3, 3), "yaw": 0.0, "look": 0}) as Dictionary
	t1 = Time.get_ticks_usec()
	T.view.draw()
	print("Decor: drawn with one more in %.1f ms" % ((Time.get_ticks_usec() - t1) / 1000.0))
	D.drop(one)
	T.view._real_lights(1.0)
	say(T.view._reals.filter(func(l): return l.visible).size() <= int(D.cfg.light.real), "real lights: %d" % T.view._reals.filter(func(l): return l.visible).size())
	# 3. a click, Ctrl+Z, taking away
	f.set_tool("decor")
	var ids := func() -> Array: return D.made.map(func(q): return int(q.id))
	var was: Array = ids.call()
	T.pick("pot_bay")
	var ok := false
	for i in 40:
		R.point(Vector3(well.x + i * 0.7 - 14.0, f.walk_y(well), well.y + 6.0), Vector3(0.3, 1.0, 0.4))
		T.click()
		if D.made.size() > was.size():
			ok = true
			break
	say(ok and T.kind == "pot_bay", "a click puts one, and it stays in the hand")
	say(T.take_back() and ids.call() == was, "Ctrl+Z takes it back")
	var post: Dictionary = D.made.filter(func(q): return q.k == "lamp_post")[0]
	T.pick("bulbs")
	T.first = T._to_post(post)
	var line := {"k": "bulbs", "a": T._to_post(post), "b": {"on": "pole", "p": Vector3(post.at.x + 5, f.walk_y(post.at) + 4.0, post.at.y)}, "look": 0}
	T.put(line)
	T.bin_now()
	R.point(Vector3(post.at.x, f.walk_y(post.at) + 2.0, post.at.y), Vector3(0.3, 0.6, 0.4))
	var u: Dictionary = T.under()
	say(is_same(u, post), "the pointer finds the lamp post: %s" % str(u.get("k", "")))
	T.click()
	say(not D.made.has(post) and not D.made.has(line), "a lamp post taken away takes the string tied to it along")
	say(T.take_back() and D.made.has(post) and D.made.has(line), "and Ctrl+Z brings both back")
	D.drop(line)
	# 4. saved and loaded
	var words := func() -> String: return JSON.stringify(D.to_save())
	var before: String = words.call()
	f.set_tool("select")
	D.from_save(JSON.parse_string(before))
	say(words.call() == before, "saved and read again, word for word (%d KB)" % (before.length() / 1024))
	T.view.draw()
	f.refresh()
	f.finish_steps()
	await frames(4)
	f.finish_steps()
	say(words.call() == before, "a new look at the town moves nothing (%d pieces)" % D.made.size())
	look_over("after a new look")
	T._due = D.made.duplicate()
	t1 = Time.get_ticks_usec()
	var longest := 0.0
	while not T._due.is_empty():
		var t2 := Time.get_ticks_usec()
		T.look_again(2.5)
		longest = maxf(longest, (Time.get_ticks_usec() - t2) / 1000.0)
	say(words.call() == before, "all looked at again: they stay. %.0f ms together, the longest bit %.1f" % [(Time.get_ticks_usec() - t1) / 1000.0, longest])
	# 5. a house gone: what hung on it goes, the rest stays
	var on := {}
	for h in f.plots.houses:
		for q in D.made:
			for e in [q] if q.has("p") else [q.a, q.b] if q.has("a") else []:
				if e.has("o") and PiazzaShape.edge_dist(PackedVector2Array(h.poly), Vector2(e.p.x, e.p.z)) < 0.3 and str(h.get("kind", "")) != "annex":
					on[h.key] = int(on.get(h.key, 0)) + 1
	var key: String = on.keys()[0]
	var h: Dictionary = f.plots.houses.filter(func(o): return str(o.key) == key)[0]
	var node: Node = f.house_nodes[key]
	f.house_nodes.erase(key)
	f.plots.houses.erase(h)
	node.get_parent().remove_child(node)
	var sum: int = D.made.size()
	t1 = Time.get_ticks_usec()
	T.after()
	print("Decor: %d are due, found in %.1f ms" % [T._due.size(), (Time.get_ticks_usec() - t1) / 1000.0])
	T.look_again()
	say(D.made.size() < sum and D.made.size() >= sum - int(on[key]) - 2, "a house gone: %d pieces hung on it, %d went" % [int(on[key]), sum - D.made.size()])
	look_over("without the house")
	node.queue_free()
	# 6. a lane drawn over a tree
	var tree: Dictionary = D.made.filter(func(q): return str(q.k).begins_with("tree"))[0]
	var at: Vector2 = tree.at
	f.refresh()
	f.finish_steps()
	sum = D.made.size()
	f.plots.add_path([at + Vector2(-7, 0.3), at + Vector2(7, 0.3)], true, false)
	f.refresh()
	f.finish_steps()
	await frames(3)
	f.finish_steps()
	T.look_again()
	say(not D.made.has(tree) or (tree.at as Vector2).distance_to(at) > 0.8, "a lane through a tree: it %s" % ("moved %.1f m" % (tree.at as Vector2).distance_to(at) if D.made.has(tree) else "went"))
	# 7. the boxes, and a new game
	f.set_view("boxes")
	f.finish_steps()
	await frames(3)
	sum = D.made.size()
	say(not T.view.visible and sum > 0, "with the boxes shown they are out of sight, and none is lost")
	f.set_view("houses")
	f.finish_steps()
	await frames(3)
	f.finish_steps()
	say(T.view.visible and D.made.size() == sum, "and back: %d" % D.made.size())
	NewGame.forget()
	T.forget()
	say(D.made.is_empty() and T.view._groups.is_empty(), "a new game has none")
	print("Decor: %s" % ("ALL OK" if bad == 0 else "%d WRONG" % bad))
	m.get_tree().quit()
