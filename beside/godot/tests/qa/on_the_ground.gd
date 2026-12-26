extends RefCounted
## D4 (plots, checks and cliffs run): does what grows and lies on the hills stand on the ground as it is drawn (scripts/drawn_ground.gd)? Counts, on
## the town that stands (--qasave=<slot>) and on all islands, each kind of plant, stone, blade of grass and tree: how many, how many are more than
## 5 cm off the ground, and the ten worst with their places. Then everything else the game draws near the cliffs that was set down at the
## height of the rules' ground, where the drawn one lies lower.
## Needs a window (without one a MultiMesh does not tell where its things are), but draws nothing in it:
##   xvfb-run -a godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 320x200 -- --play --qasave=late --qa=res://tests/qa/on_the_ground.gd
## --banks=all: first lanes along the cliffs, as in bank_views.gd (the late save has none).
## --isles: a short lane on every island that has none (X3), so that plants grow on all four.
## --off=0.05: another limit, in metres.   --every=N: all grass near cliffs, but only one in N of its other squares (4).
const QA := preload("res://tests/qa/qa.gd")
var G: Variant = load("res://scripts/drawn_ground.gd")     # not by its name, so that this file also runs on v1.371 with that one laid beside it
var off := 0.05
var all := {}                            # kind -> island -> [how many, off the ground, how many of them in the air]
var worst := {}                          # kind -> [how far, its place, island]
var m


func run(main) -> void:
	m = main
	m.get_viewport().disable_3d = true
	for i in 10:
		await m.get_tree().process_frame
	off = float(QA.arg("off", "0.05"))
	var cover: GroundCover = m.hill_grass.cover
	if QA.arg("banks") != "":
		load("res://tests/qa/bank_views.gd").new().lay(m)
		for i in 5:
			await m.get_tree().process_frame
	if QA.has("isles"):                                       # X3: and a short lane on every island without one, so that plants grow on all four
		load("res://tests/qa/hill_plants.gd").lanes(m)
		for i in 5:
			await m.get_tree().process_frame
	G.town(cover)
	for mi: MultiMeshInstance3D in cover._holder.get_children():
		if mi.is_queued_for_deletion():
			continue
		var mm := mi.multimesh
		var kind := ""
		for k in cover._meshes:
			if mm.mesh in cover._meshes[k]:
				kind = str(k).trim_suffix("_new")
		var bb := mm.mesh.get_aabb()
		for i in mm.instance_count:
			var t := mm.get_instance_transform(i)
			var p := t.origin + mi.position
			p.y += 0.02 if kind != "stone" else (bb.position.y + bb.size.y * float(HillGrass.cfg.stones.sunk)) * t.basis.y.length()
			_one(kind, p)
	for b in m.field.trees._batches:
		for i in b.at.size():
			var t: Transform3D = (b.mms[0] as MultiMesh).get_instance_transform(i)
			if t.origin.y < -40.0:
				continue
			_one("tree", t.origin + (b.mid as Vector3) + Vector3(0, minf(float(b.slope[i]), 0.8) * 0.35 * float(b.size[i]), 0))
	await _grass()
	for kind in all:
		for isle in all[kind]:
			var a: Array = all[kind][isle]
			print("GROUND %-11s %-9s %7d, more than %d cm off: %d (%d in the air)" % [kind, isle, a[0], roundi(off * 100.0), a[1], a[2]])
	for kind in worst:
		var w: Array = worst[kind]
		w.sort_custom(func(a, b): return absf(a[0]) > absf(b[0]))
		print("GROUND worst %s: %s" % [kind, ", ".join(w.slice(0, 10).map(func(e): return "%.2f m at %.1f, %.1f, %.1f" % [e[0], e[1].x, e[1].y, e[1].z]))])
	_others(cover)
	print("GROUND done")
	m.get_tree().quit()


func _one(kind: String, p: Vector3) -> void:
	var isle := PlotField.isle_at(Vector2(p.x, p.z))
	var nm := str(Island.isles[isle].name) if isle >= 0 else "sea"
	if not all.has(kind):
		all[kind] = {}
		worst[kind] = []
	if not all[kind].has(nm):
		all[kind][nm] = [0, 0, 0]
	var d: float = p.y - G.at(Vector2(p.x, p.z)).x
	all[kind][nm][0] += 1
	if absf(d) > off:
		all[kind][nm][1] += 1
		all[kind][nm][2] += 1 if d > 0.0 else 0
		worst[kind].append([d, p, nm])


## The grass is laid square by square where he looks: here all of it near the cliffs, and a part of the rest.
func _grass() -> void:
	var hg: HillGrass = m.hill_grass
	hg.set_process(false)
	hg.clear()
	var s := float(HillGrass.cfg.grass.square_m)
	var every := int(QA.arg("every", "4"))
	var n := 0
	for isle in Island.isles.size():
		var at: Vector2 = Island.isles[isle].at
		var half: float = Island.half if isle == 0 else float(Island.isles[isle].half)
		for iz in range(floori((at.y - half) / s), ceili((at.y + half) / s)):
			for ix in range(floori((at.x - half) / s), ceili((at.x + half) / s)):
				n += 1
				if n % every != 0 and not G.near_cliff(Vector2(ix + 0.5, iz + 0.5) * s, s * 0.5):
					continue
				var k := Vector2i(ix, iz)
				hg._lay([0.0, k])
				var node: MultiMeshInstance3D = hg._squares[k].node
				if node != null:
					for i in node.multimesh.instance_count:
						_one("grass", node.position + node.multimesh.get_instance_transform(i).origin)
					for c: MultiMeshInstance3D in node.get_children():
						for i in c.multimesh.instance_count:
							var t := c.multimesh.get_instance_transform(i)
							_one("path stones", node.position + t.origin - Vector3(0, t.basis.y.length() / 0.6 * 0.08, 0))
				hg.clear()
		await m.get_tree().process_frame


## Everything else: what was set down at the rules' ground (within 30 cm of it) where the drawn ground lies lower.
func _others(cover: GroundCover) -> void:
	var seen := {}
	var skip: Array = [cover._holder, m.hill_grass, m.field.trees] + m.cliffs   # (the cliffs' own bushes and blocks stand on the rock)
	var walk := func(self_fn: Callable, x: Node) -> void:
		if x in skip or (x is Node3D and not (x as Node3D).visible):
			return
		var spots := []
		if x is MultiMeshInstance3D and (x as MultiMeshInstance3D).multimesh != null:
			var mm := (x as MultiMeshInstance3D).multimesh
			for i in mm.instance_count:
				spots.append((x as Node3D).global_transform * mm.get_instance_transform(i).origin)
		elif x is MeshInstance3D:
			spots.append((x as Node3D).global_position)
		for p: Vector3 in spots:
			var q := Vector2(p.x, p.z)
			if p.y < -1.0 or not G.near_cliff(q, 0.5):
				continue
			var here: Vector4 = G.at(q)
			var lay: float = absf(p.y - PlotField.height(p.x, p.z))
			var path := str(m.get_path_to(x))
			var nm := ""
			for part in path.split("/"):
				nm += ("/" if nm != "" else "") + ("*" if part.begins_with("@") or part.begins_with("_") else part.rstrip("0123456789"))
			if not seen.has(nm):
				seen[nm] = [0, 0, 0.0, Vector3.ZERO]
			seen[nm][0] += 1
			if lay < 0.3 and p.y - here.x > off + 0.05 and here.w < 0.9:
				seen[nm][1] += 1
				if p.y - here.x > float(seen[nm][2]):
					seen[nm][2] = p.y - here.x
					seen[nm][3] = p
		for c in x.get_children():
			self_fn.call(self_fn, c)
	walk.call(walk, m)
	print("GROUND others: %d kinds of things near the cliffs looked at (%d things)" % [seen.size(), seen.values().reduce(func(a, b): return a + int(b[0]), 0)])
	for nm in seen:
		if seen[nm][1] > 0:
			print("GROUND others: %s: %d of %d near cliffs hang, the worst %.2f m at %s" % [nm, seen[nm][1], seen[nm][0], seen[nm][2], seen[nm][3]])
