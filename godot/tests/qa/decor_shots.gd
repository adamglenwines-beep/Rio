extends "res://tests/qa/decor.gd"
## DECO1: pictures of a test town with decorations, by day and at night (PC renderer), and of the menu.
##   --play --plotdraw --askplots --qa=res://tests/qa/decor_shots.gd --qasave=late --out=DIR [--most=70] [--only=day,night,close,menu] [--well=N]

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
	var out := QA.arg("out", ".")
	var only := QA.arg("only", "before,day,night,close,menu").split(",")
	var wells: Array = f.services.filter(func(s): return Towns.has_piazza(str(s.kind)) and not s.has("site"))
	var well: Vector2 = wells[int(QA.arg("well", "0")) % wells.size()].at
	var mid := Vector3(well.x, f.walk_y(well) + 1.5, well.y)
	if "menu" in only:                                          # the menu open, with a piece in the hand
		m.get_viewport().disable_3d = false
		m.sun_follows = false
		m._set_time(11.0)
		var R0: RefCounted = Dress.new(f)
		R0.dress(well, 40)
		var v0 := best_look(D.made, [], 26.0, mid)
		QA.look(m, v0[0], v0[1], v0[2], v0[3])
		f.set_tool("decor")
		T.pick("lamp_arm")
		var ok := false
		for i in 60:
			var p := well + Vector2.from_angle(i * 0.7) * (5.0 + i * 0.12)
			R0.point(Vector3(p.x, f.walk_y(p), p.y), Vector3(0.3, 1.0, 0.4))
			if T.make().why == "":
				ok = true
				break
		f._draw_preview()
		f.game_ui.update()
		await frames(12)
		await RenderingServer.frame_post_draw
		m.get_viewport().get_texture().get_image().save_png(out + "/menu.png")
		print("Decor: menu ", ok)
		f.set_tool("select")
		D.reset()
	var R: RefCounted = Dress.new(f)
	QA.prep(m, 10.5)
	m.get_viewport().disable_3d = false
	if "before" in only:
		QA.look(m, mid, 25.0, -40.0, 58.0)
		await QA.snap(m, out + "/before.png", 6)
	print("Decor: put ", R.dress(well, int(QA.arg("most", "70"))), " ", R.put)
	# looks from where one sees most decorations; and close by, one of each kind (from where all of it shows)
	var shots := []
	for d in [16.0, 26.0]:
		var v := best_look(D.made, [], d, mid)
		shots.append(["town%d" % int(d)] + v)
	for k in QA.arg("kinds", "bunting,bunting_pale,bulbs,lamp_post,lamp_arm,lamp_wall,lamp_wall_long,pot_lemon,tree_lemon,tree_cypress").split(","):
		var v := best_look(D.made.filter(func(q): return q.k == k), [k], 0.0, mid)
		if not v.is_empty():
			shots.append([k] + v)
	print("Decor: looks: ", shots)
	for part in [["day", 10.5], ["night", 21.5]]:
		if not part[0] in only and not "close" in only:
			continue
		m._set_time(part[1])
		if part[0] in only:
			QA.look(m, mid, 25.0, -40.0, 58.0)
			await QA.snap(m, "%s/%s-high.png" % [out, part[0]], 6)
		if "close" in only:
			for q in shots:
				QA.look(m, q[1], q[2], q[3], q[4])
				T.view._t = 0.0
				await QA.snap(m, "%s/%s-%s.png" % [out, part[0], q[0]], 4)
				print("Decor: picture ", part[0], " ", q[0])
				if q[0] in ["town16", "town26", "bulbs"]:            # (the same look without them)
					T.view.visible = false
					await QA.snap(m, "%s/bare-%s-%s.png" % [out, part[0], q[0]], 4)
					T.view.visible = true
	if "lights" in only:                                        # DECO2: the same looks at night with other real lights: how much would one see of it? [reach, energy, attenuation]
		m._set_time(21.5)
		var L: Dictionary = D.cfg.light.duplicate()
		for q in [["town16"], ["lamp_post"], ["lamp_wall_long"], ["high"]]:
			var v: Array = [mid, 25.0, -40.0, 58.0] if q[0] == "high" else (shots.filter(func(a): return a[0] == q[0]) + [["", mid, 25.0, -22.0, 24.0]])[0].slice(1)
			QA.look(m, v[0], v[1], v[2], v[3])
			for w in [[8.0, 1.1, 1.2], [7.0, 1.008, 1.059], [6.0, 0.904, 0.872]]:
				D.cfg.light.merge({"energy": w[1]}, true)
				for l in T.view._reals:
					l.omni_range = w[0]
					l.omni_attenuation = w[2]
				T.view._t = 0.0
				await QA.snap(m, "%s/lights-%s-%d.png" % [out, q[0], int(w[0])], 4)
		D.cfg.light.merge(L, true)
	print("Decor: pictures done")
	m.get_tree().quit()


## Spots of a piece that should be seen.
func spots(q: Dictionary) -> Array:
	if q.has("a"):
		var c: PackedVector3Array = D.curve(q.a.p, q.b.p, 6)
		return [c[1], c[3], c[5]]
	if q.has("p"):
		return [(q.p as Vector3) + Vector3(q.o.x, 0.0, q.o.y) * 0.5]
	var y: float = f.walk_y(q.at)
	return [Vector3(q.at.x, y + (3.4 if D.kind(q.k).has("lamp") else 1.2 if not D.kind(q.k).has("tree") else 3.0), q.at.y)]


## [target, yaw, pitch, distance]: of many looks the one with most of these pieces in the picture and nothing before them. One kind: only looks at that piece alone, close by.
func best_look(of: Array, one: Array, d: float, mid: Vector3) -> Array:
	var best := []
	var most := -INF
	var at_: Array = of.map(func(q): return spots(q))
	var looks := []                                              # [how much would be in the picture, the piece, its middle, turn, pitch, distance]
	for i in of.size():
		var q: Dictionary = of[i]
		var c := Vector3.ZERO
		for p in at_[i]:
			c += p / at_[i].size()
		var far := d
		if not one.is_empty():
			far = maxf(4.5, (q.a.p as Vector3).distance_to(q.b.p) * 1.1 + 2.0) if q.has("a") else 3.6 if q.has("p") else 9.0 if D.kind(q.k).has("tree") else 6.5 if D.kind(q.k).has("lamp") else 4.0
			if not q.has("a") and not q.has("p") and D.kind(q.k).has("lamp"):
				c.y -= 1.4
		for k in 16:
			for up in ([6.0, 18.0] if not one.is_empty() else [10.0, 22.0, 34.0]):
				var sum := -(c - mid).length() * 0.02
				if one.is_empty():
					var B := Basis(Vector3.UP, k * TAU / 16.0) * Basis(Vector3.RIGHT, deg_to_rad(-up))
					for j in of.size():
						sum += float(_shown(at_[j][0], c + B * Vector3(0, 0, far), B))
				looks.append([sum, i, c, k, up, far])
	looks.sort_custom(func(a, b): return a[0] > b[0])
	for L in looks.slice(0, 60 if one.is_empty() else 160):     # (only the promising ones are looked at with rays)
		var c: Vector3 = L[2]
		var B := Basis(Vector3.UP, L[3] * TAU / 16.0) * Basis(Vector3.RIGHT, deg_to_rad(-L[4]))
		var eye := c + B * Vector3(0, 0, L[5])
		if eye.y < f.walk_y(Vector2(eye.x, eye.z)) + 1.2 or T.inside(eye) or not T.hit(eye, (c - eye).normalized(), L[5] * 0.6).is_empty():
			continue
		var sum := -(c - mid).length() * 0.02
		for j in (of.size() if one.is_empty() else 1):
			var J: Array = at_[j] if one.is_empty() else at_[L[1]]
			for p in J:
				if not _shown(p, eye, B):
					continue
				if T.hit(eye, ((p as Vector3) - eye).normalized(), (p as Vector3).distance_to(eye) - 0.25).is_empty():
					sum += 1.0 / J.size() * (1.0 if not of[j].has("a") else 2.0)
				elif not one.is_empty():
					sum -= 1.0
		if sum > most:
			most = sum
			best = [c, rad_to_deg(L[3] * TAU / 16.0), -L[4], L[5]]
	print("Decor: a look found: ", one, " ", most)
	return best


## Would this spot be in the picture, were nothing before it?
static func _shown(p: Vector3, eye: Vector3, B: Basis) -> bool:
	var L := B.inverse() * (p - eye)
	return L.z < -2.0 and L.z > -45.0 and absf(L.x / L.z) < 0.62 and absf(L.y / L.z) < 0.34
