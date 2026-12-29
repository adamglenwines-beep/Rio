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
		QA.look(m, mid, 25.0, -48.0, 46.0)
		m._set_time(11.0)
		var R0: RefCounted = Dress.new(f)
		R0.dress(well, 24)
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
	# close looks: one of each kind that hangs or stands near the well, from the side one sees it from
	var shots := []
	for k in ["bunting", "bulbs", "lamp_post", "lamp_arm", "lamp_wall", "lamp_wall_long", "pot_lemon", "tree_lemon", "bunting_pale"]:
		var best := []
		for q in D.made.filter(func(q): return q.k == k):
			var at: Vector3
			var d := 7.0
			var yaw := 30.0
			if q.has("a"):
				at = (q.a.p + q.b.p) * 0.5 - Vector3(0, 1.0, 0)
				d = (q.a.p as Vector3).distance_to(q.b.p) * 0.9 + 4.5
			elif q.has("p"):
				at = q.p
				yaw = rad_to_deg(atan2(q.o.x, q.o.y)) + 35.0
			else:
				at = Vector3(q.at.x, f.walk_y(q.at) + (1.8 if D.kind(k).has("lamp") else 0.9), q.at.y)
				d = 9.0 if D.kind(k).has("lamp") else 5.0 if not D.kind(k).has("tree") else 12.0
			for n in 12:                                              # from where nothing is in between
				var y := yaw + (n / 2 + 1) * 30.0 * (1 if n % 2 == 0 else -1) - 30.0
				for up in [12.0, 28.0]:
					var eye := at + Basis(Vector3.UP, deg_to_rad(y)) * Basis(Vector3.RIGHT, deg_to_rad(-up)) * Vector3(0, 0, d)
					if eye.y < f.walk_y(Vector2(eye.x, eye.z)) + 0.8 or not T.hit(eye, (at - eye).normalized(), d - 0.6).is_empty():
						continue
					best.append([(at - mid).length() + n * 2.0 + up * 0.1, at, y, -up, d])
		best.sort_custom(func(a, b): return a[0] < b[0])
		if not best.is_empty():
			shots.append([k] + best[0].slice(1))
		else:
			print("Decor: no clear look at a ", k)
	for part in [["day", 10.5], ["night", 21.5]]:
		if not part[0] in only and not "close" in only:
			continue
		m._set_time(part[1])
		if part[0] in only:
			QA.look(m, mid, 25.0, -40.0, 58.0)
			await QA.snap(m, "%s/%s-high.png" % [out, part[0]], 6)
			QA.look(m, mid, 25.0, -24.0, 30.0)
			await QA.snap(m, "%s/%s-near.png" % [out, part[0]], 6)
		if "close" in only:
			for q in shots:
				QA.look(m, q[1], q[2], q[3], q[4])
				T.view._t = 0.0
				await QA.snap(m, "%s/%s-%s.png" % [out, part[0], q[0]], 4)
	print("Decor: pictures done")
	m.get_tree().quit()
