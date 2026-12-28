extends "res://tests/qa/gaps.gd"
## What still grows or stands inside the filled gaps (a look for faults; needs a renderer).
func run(m_) -> void:
	m = m_
	f = m.field
	P = m.play("play_test")
	G = f.gaps()
	await frames(12)
	f.finish_steps()
	for t in Towns.books:
		Towns.book(int(t)).stock["stone"] = 4000
		Towns.book(int(t)).purse = 50000
	f.set_tool("gaps")
	m.get_viewport().disable_3d = true
	for g in find(8):
		if str(g.why) == "":
			var l: Dictionary = G.ground.look(spot(g), 1.0e6)
			if l.has("poly"):
				G.build("court" if l.area > 15.0 else "pots", l)
				f.finish_steps()
				for s in f.services:
					if G.Ground.over(G.Fills.made[-1].floors, Suits.box(s.at, Vector2.DOWN, Vector2.ONE)):
						print("Gaps: a %s in the gap at %s" % [s.kind, str(spot(g))])
	await frames(60)
	print("Gaps: filled ", G.Fills.made.size())
	var by := {}
	for mi in m.find_children("*", "MultiMeshInstance3D", true, false):
		if G.view._root.is_ancestor_of(mi) or mi.multimesh == null or not mi.is_visible_in_tree():
			continue
		var t0: Transform3D = mi.global_transform
		for i in mi.multimesh.instance_count:
			var t: Transform3D = t0 * mi.multimesh.get_instance_transform(i)
			if t.basis.get_scale().x < 0.01:
				continue
			var q := Vector2(t.origin.x, t.origin.z)
			var own: Dictionary = G.Fills.at(q)
			if own.is_empty() or t.origin.y < PlotField.height(q.x, q.y) - 0.5 or t.origin.y > PlotField.height(q.x, q.y) + 2.5:
				continue
			var k := "%s" % str(m.get_path_to(mi)).left(80)
			var mesh: Mesh = mi.multimesh.mesh
			k += " " + (mesh.resource_path.get_file() if mesh != null and mesh.resource_path != "" else str(mesh.get_aabb().size.snappedf(0.1)) if mesh != null else "-")
			if not ("Stones" in k or "StoneShadows" in k):
				by[k] = by.get(k, 0) + 1
	for k in by:
		print("Gaps: inside: %4d %s" % [by[k], k])
	m.get_tree().quit()
