extends RefCounted
## TOP20: a few small pictures of each asset where it stands in the town, to choose one from for docs/reports/top-20.md. PC renderer. --out=<folder> --tries=5 [--only=<part of a name>]
const QA := preload("res://tests/qa/qa.gd")
const N := preload("res://tests/qa/top20_names.gd")

func run(m) -> void:
	var tree: SceneTree = m.get_tree()
	var vp: Viewport = m.get_viewport()
	var out := QA.arg("out")
	DirAccess.make_dir_recursive_absolute(out)
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	vp.disable_3d = true
	for i in 60: await tree.process_frame
	while not m.field._steps.is_empty(): await tree.process_frame
	var Q: Object = load("res://scripts/quality.gd")
	Q.call("ready")
	Q.call("set_level", "high", false)
	QA.prep(m, 10.0)
	for u in m.find_children("*", "CanvasLayer", true, false): u.visible = false
	var big: int = Towns.ids()[0]
	for t in Towns.ids():
		if Play.families(int(t)) > Play.families(big): big = int(t)
	var well: Vector2 = Towns.book(big).at
	var by := {}
	for g in tree.root.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree() or g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: continue
		var a: String = N.name_of(g)[0]
		if QA.arg("only") != "" and not a.contains(QA.arg("only")): continue
		(by.get_or_add(a, []) as Array).append(g)
	var rng := RandomNumberGenerator.new()
	var half := int(QA.arg("half", "-1"))                   # (two runs beside each other)
	var at := 0
	var said := FileAccess.open(out + "/list%d.txt" % half, FileAccess.WRITE)
	for a in by:
		at += 1
		if half >= 0 and at % 2 != half or a in ["The ground", "The sea", "Boulders", "Other small things made in code", "Terrace walls of the tool", "Rubble on earth banks", "Rubble at the foot of houses", "Plants at the foot of walls", "Lime kiln", "Oil press", "Dockhouse", "House stairs", "Plain walls of houses", "Plain roofs and chimneys", "Lemon trees", "Palms", "Fig trees", "Lamps and washing at houses", "Wells and cisterns", "Boatyard", "Mules and carts", "Cut earth faces", "Window boxes (the box itself)", "Big boats"]: continue
		rng.seed = hash(a)
		var spots := []                                        # [distance to the well, middle, size, which way it looks (yaw), node's name]
		for g in by[a]:
			if not is_instance_valid(g): continue
			var me := N.mesh_of(g)
			if me == null: continue
			var n: int = g.multimesh.instance_count if g is MultiMeshInstance3D else 1
			for k in ([rng.randi() % n, rng.randi() % n, rng.randi() % n] if n > 1 else [0] if n == 1 else []):
				var x: Transform3D = g.global_transform * (g.multimesh.get_instance_transform(k) if g is MultiMeshInstance3D else Transform3D.IDENTITY)
				var b := x * me.get_aabb()
				var c := b.get_center()
				spots.append([Vector2(c.x, c.z).distance_to(well), c, b.size, _faces(g, c), str(m.get_path_to(g))])
		spots.sort_custom(func(p, q): return p[0] < q[0])
		var tries := int(QA.arg("tries", "5"))
		var near := spots.slice(0, maxi(tries, mini(spots.size(), 60)))
		for i in mini(tries, near.size()):
			var s: Array = near[i * near.size() / tries if near.size() > tries else i]
			var d := clampf(maxf(s[2].x, maxf(s[2].y, s[2].z)) * 2.4, 4.5, 90.0)
			QA.look(m, s[1], s[3], -14.0 if a != "The sea" and String(s[4]).contains("/Wall") else -32.0, d)
			vp.disable_3d = true
			for f in 14: await tree.process_frame
			RoofTiles.pump(-1.0)
			vp.disable_3d = false
			for f in 2: await tree.process_frame
			await RenderingServer.frame_post_draw
			var file := "%s-%d.jpg" % [a.left(28).replace(" ", "_").replace("(", "").replace(",", ""), i]
			vp.get_texture().get_image().save_jpg(out + "/" + file, 0.9)
			said.store_line("%s | %s | %s | dist %.1f yaw %.0f | %s" % [file, a, str(s[1]), d, s[3], s[4]])
		said.flush()
		print("PICS %s %d" % [a, near.size()])
	said.close()
	tree.quit()


## Which way a part of a house looks: away from the middle of its house, straight out of the wall.
func _faces(g: Node3D, c: Vector3) -> float:
	var p: Node = g
	while p != null and not String(p.name).begins_with("Wall"): p = p.get_parent()
	if p == null or not p.get_parent() is Node3D: return 75.0
	var mid := Vector3.ZERO
	var n := 0
	for w in p.get_parent().get_children():
		if String(w.name).begins_with("Wall"):
			for q in w.find_children("*", "GeometryInstance3D", true, false):
				mid += q.global_position; n += 1
	if n == 0: return 75.0
	var o := c - mid / n
	var best := Vector3.FORWARD
	for v in [g.global_basis.x, -g.global_basis.x, g.global_basis.z, -g.global_basis.z]:
		var f := Vector3(v.x, 0, v.z).normalized()
		if f.dot(o) > best.dot(o) or best == Vector3.FORWARD: best = f
	return rad_to_deg(atan2(best.x, best.z)) + 20.0
