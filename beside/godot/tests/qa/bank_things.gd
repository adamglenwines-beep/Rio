extends RefCounted
## O1 C (28 Dec 2026): do the tufts, flat stones and loose stones beside steps (scripts/steps_bank.gd) stand on the earth as it is drawn, and none on a tread, on
## paving, in a house or on a way? Lines begin with "Things". Needs a window (without one a MultiMesh does not tell where its things are), but draws nothing in it:
##   xvfb-run -a godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 320x200 -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/bank_things.gd
const QA := preload("res://tests/qa/qa.gd")
const OFF := 0.04                                              # metres above the earth


func run(m) -> void:
	m.get_viewport().disable_3d = true
	var f = m.field
	for i in 12:
		await m.get_tree().process_frame
	f.finish_steps()
	for i in 6:
		await m.get_tree().process_frame
	var b = f.banks
	var M = f.meets()
	var solid := {}
	var n := {}
	var bad := 0
	for key in b.recs:
		var node: Node3D = b.recs[key].node
		var earth: TriangleMesh = null
		for c in node.get_children():
			if c is MeshInstance3D:
				earth = c.mesh.generate_triangle_mesh()
		for c in node.get_children():
			if not c is MultiMeshInstance3D:
				continue
			var what: String = str(c.get_meta("what", c.name))
			var N: Array = n.get_or_add(what, [0, 0, 0, 0.0, 0])
			N[4] += 1
			for i in c.multimesh.instance_count:
				var at: Vector3 = c.position + c.multimesh.get_instance_transform(i).origin
				var p := Vector2(at.x, at.z)
				var isle: int = PlotField.isle_at(p)
				if not solid.has(isle):
					solid[isle] = b._solid(isle, f.marks.by[isle])
				N[0] += 1
				var hit: Dictionary = earth.intersect_ray(at + Vector3.UP * 2.0, Vector3.DOWN) if earth != null else {}
				var y: float = b._h(p) if not f.cut_at(p) else -INF
				if not hit.is_empty():
					y = maxf(y, hit.position.y)
				N[3] = maxf(N[3], at.y - y)
				var worst := []
				if at.y - y > OFF:
					N[1] += 1
					worst = ["in the air", snappedf(at.y - y, 0.01)]
				var on_lane: bool = f.plots.lane_dist(p) < f.plots.half_w - 0.06
				if on_lane or f._paved_beside(solid[isle], p):
					N[2] += 1
					worst = ["on a lane" if on_lane else "on paving, in a house or on a way"]
				if not worst.is_empty():
					bad += 1
					if bad <= 12:
						print("Things: ", what, " ", p.snappedf(0.01), " ", worst)
	for what in n:
		print("Things: %s: %d in %d drawings, %d in the air, %d where they should not be, highest %.3f m" % [what, n[what][0], n[what][4], n[what][1], n[what][2], n[what][3]])
	print("Things: %s" % ("PASS" if bad == 0 else "FAIL, %d wrong" % bad))
	m.get_tree().quit()
