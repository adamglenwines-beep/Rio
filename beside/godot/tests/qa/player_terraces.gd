extends RefCounted
## K7: walls built by the player, in the real game: rows of them one after another, how long each part took, what the pictures round it waited, and pictures.
##   --play --plotdraw --askplots --qa=res://tests/qa/player_terraces.gd [--qasave=late] [--spot=x,z] [--rows=3] [--long=36] [--crop=vines] [--out=DIR] [--cams=name,yaw,pitch,dist;...] [--hour=10.5]
## Without --out (or headless) only the numbers. Lines begin with "Terr".
const QA := preload("res://tests/qa/qa.gd")
var m


## A wall of about `long` metres round the height line nearest `at` (K: that line). Asks the town as the tool will. {} = it cannot stand.
static func build(f, at: Vector2, long: float, K := -1, crop := "") -> Dictionary:
	var mid := Terraces.snap(at, K)
	if mid.is_empty():
		return {}
	var back := Terraces.run(mid, false, long * 0.5)
	var on := Terraces.run(mid, true, long * 0.5)
	var plan := Terraces.Draft.new(back[-1], Terraces.town_stop(f, at, long + 30.0), mid.K).to(on[-1])
	if not plan.ok:
		print("Terr: no wall on line %d: %s" % [mid.K, Terraces.word(plan.why)])
		return {}
	return Terraces.add(plan, {"crop": crop})


func frames(n: int) -> Array:
	var by := []
	for i in n:
		var t := Time.get_ticks_usec()
		await m.get_tree().process_frame
		by.append((Time.get_ticks_usec() - t) / 1000.0)
	return by


func run(m_) -> void:
	m = m_
	await frames(6)
	QA.prep(m, float(QA.arg("hour", "10.5")))
	var quiet := DisplayServer.get_name() == "headless" or not QA.has("out") and QA.arg("out", "") == ""
	var spot := QA.arg("spot", "84,20").split(",")
	var at := Vector2(float(spot[0]), float(spot[1]))
	if QA.arg("isle", "") != "":                                        # the best place for a wall on another island
		var isle: Dictionary = Island.isles[int(QA.arg("isle", "1"))]
		var best := 0.0
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		for q in 250:
			var p: Vector2 = isle.at + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * float(isle.half)
			var c := Terraces.snap(p)
			if c.is_empty():
				continue
			var d := Terraces.Draft.new(c.at, Callable(), c.K)
			var plan := d.to(Terraces.run(c, true, 40.0)[-1])
			if plan.ok and plan.len > best:
				best = plan.len
				at = p
		print("Terr on %s at %s" % [isle.name, at])
	var out := QA.arg("out", "")
	var shoot := func(name: String) -> void:
		for v in QA.arg("cams", "a,60,-32,48;b,110,-24,30;c,60,-75,60").split(";"):
			var b: PackedStringArray = v.split(",")
			if b.size() > 5:                                   # (looking at another spot)
				QA.look(m, Vector3(float(b[4]), PlotField.bare_height(float(b[4]), float(b[5])) + 1.0, float(b[5])), float(b[1]), float(b[2]), float(b[3]))
				await QA.snap(m, "%s/%s_%s.jpg" % [out, name, b[0]], 5)
				continue
			QA.look(m, Vector3(at.x, PlotField.height(at.x, at.y), at.y), float(b[1]), float(b[2]), float(b[3]))
			await QA.snap(m, "%s/%s_%s.jpg" % [out, name, b[0]], 5)
	QA.look(m, Vector3(at.x, PlotField.height(at.x, at.y), at.y), 60.0, -32.0, 48.0)
	var V: TerraceView = m.terraces
	PlotField.spread = true                                   # as in play: nothing in one go
	await frames(240 if quiet else 4)
	if not quiet:
		await shoot.call("0_before")
	var ground := func() -> String:
		var ys := PackedFloat32Array()
		for q in 6000:
			ys.append(PlotField.height(at.x - 40 + (q % 100) * 0.8, at.y - 40 + (q / 100) * 1.3))
			ys.append(DrawnGround.at(Vector2(at.x - 40 + (q % 100) * 0.8, at.y - 40 + (q / 100) * 1.3)).x)
		return str(hash(ys))
	print("Terr at the start: %d walls, %d batches of their pieces, the ground there in one word %s" % [Terraces.walls.size(), V.walls[0]._own_nodes.size(), ground.call()])
	var before := []
	for q in 2000:
		before.append(PlotField.height(at.x - 20 + (q % 50) * 0.8, at.y - 20 + (q / 50) * 1.0))
	var still: Array = await frames(120 if quiet else 4)
	still.sort()
	print("Terr nothing going on: a picture takes %.1f ms in the middle, %.1f at most" % [still[still.size() / 2], still[-1]])
	var stands := func() -> String:                            # every house, building and lane that is there, where it is
		var all := []
		for k in m.field.house_nodes:
			var h: Node3D = m.field.house_nodes[k]
			all.append([k, h.get_instance_id(), h.global_transform])
		all.append(m.field.services.map(func(s): return [s.kind, s.at, s.get("y", 0.0), s.get("pad_y", 0.0)]))
		all.append(m.field.lane_ys)
		return var_to_str(all)
	var was: String = stands.call()
	var crops := QA.arg("crop", "").split(",")
	var K: int = Terraces.snap(at).K
	var ids := []
	for r in int(QA.arg("rows", "3")):
		var t := Time.get_ticks_usec()
		var w := build(m.field, at, float(QA.arg("long", "36")) - 3.0 * r, K + r, crops[r % crops.size()])
		if w.is_empty():
			continue
		ids.append(w.id)
		FreezeLog.fine_on = QA.has("parts")
		FreezeLog.fine_parts = {}
		var click := (Time.get_ticks_usec() - t) / 1000.0
		var took := {}
		var by := []
		var t0 := Time.get_ticks_msec()
		if not quiet:
			V.all_now()
			took = V.last.duplicate()
		while V.busy() and by.size() < 2000:
			by.append_array(await frames(1))
			took = V.last.duplicate()
		var all := Time.get_ticks_msec() - t0
		by.append_array(await frames(60 if quiet else 2))
		by.sort()
		if FreezeLog.fine_on:
			var parts := FreezeLog.fine_parts.keys().filter(func(k): return FreezeLog.fine_parts[k] > 300).map(func(k): return "%s %.0f" % [k, FreezeLog.fine_parts[k] / 1000.0])
			print("Terr parts: %s" % str(parts))
		print("Terr   from %s to %s" % [w.line[0], w.line[-1]])
		print("Terr wall %d on line %d: %.0f m, flat %.0f m2; the click %.1f ms; done after %d ms; longest pictures %s ms; %s" % [w.id, w.K, w.len, Terraces.area(w), click, all, str(by.slice(-4).map(func(x): return snappedf(x, 0.1))), str(took)])
	print("Terr %d houses, %d buildings: none was moved, changed or built again: %s" % [m.field.house_nodes.size(), m.field.services.size(), stands.call() == was])
	if not quiet:
		await frames(8)
		await shoot.call("1_walls")
	if QA.arg("keep", "") != "":                              # save it, to be looked at with --qasave=
		print("Terr %s: %d walls, %d batches of their pieces, the ground there in one word %s" % [SaveGame.save(m.field, QA.arg("keep", "")), Terraces.walls.size(), V.walls[0]._own_nodes.size(), ground.call()])
	if QA.has("down"):
		for id in ids:
			Terraces.remove(id)
		var by := []
		while V.busy() and by.size() < 2000:
			by.append_array(await frames(1))
		by.sort()
		var same := true
		for q in 2000:
			same = same and before[q] == PlotField.height(at.x - 20 + (q % 50) * 0.8, at.y - 20 + (q / 50) * 1.0)
		print("Terr all pulled down: longest picture %.1f ms; the same ground as before: %s; pieces of wall left: %d" % [by[-1] if not by.is_empty() else 0.0, same, V.walls[0]._own_nodes.size()])
		if not quiet:
			await frames(8)
			await shoot.call("2_down")
	var t9 := Time.get_ticks_usec()
	m.field.refresh()
	print("Terr the next change of the town: %.0f ms at once, and walls_walk is %d" % [(Time.get_ticks_usec() - t9) / 1000.0, m.field.walls_walk])
	print("Terr done")
	m.get_tree().quit()
