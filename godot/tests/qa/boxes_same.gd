extends "res://tests/qa/stops.gd"
## Tool stops (29 Dec 2026): what is to be seen while the boxes are shown, and after that with the houses again: one number for each part of the town, to compare two versions of the game, and the houses before with the houses after.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/boxes_same.gd
## Lines "Boxes: shown/PART hash things"; ends "Boxes: PASS" when the houses are the same before and after.


## Everything under `n` that can be seen: its meshes and where they stand.
func _seen(n: Node3D) -> Array:
	var out := []
	var walk := func(again: Callable, x: Node) -> void:
		if x.is_queued_for_deletion() or x is Node3D and not (x as Node3D).visible:
			return
		if x is MeshInstance3D and (x as MeshInstance3D).mesh != null and (x as MeshInstance3D).mesh.get_surface_count() > 0:
			var mesh: Mesh = (x as MeshInstance3D).mesh
			var t := (x as Node3D).global_transform
			out.append("%s %s %s" % [mesh.resource_path if mesh.resource_path != "" else f._f2_mesh(mesh), str(t.origin.snapped(Vector3.ONE * 0.01)), str(t.basis.x.snapped(Vector3.ONE * 0.01))])
		elif x is MultiMeshInstance3D and (x as MultiMeshInstance3D).multimesh != null:
			out.append("many %d %d" % [(x as MultiMeshInstance3D).multimesh.instance_count, (x as MultiMeshInstance3D).multimesh.visible_instance_count])
		elif x is Light3D:
			out.append("light %s" % str((x as Node3D).global_position.snapped(Vector3.ONE * 0.01)))
		for c in x.get_children():
			again.call(again, c)
	walk.call(walk, n)
	out.sort()
	return out


## Named parts of the town; houses and the rest that hangs in the field without a name of its own together.
func _all() -> Dictionary:
	var out := {}
	for c in f.get_children():
		if c is Node3D and not c is Camera3D:
			var nm := str(c.name)
			if nm.contains("@") or nm.begins_with("P") and f.house_nodes.values().has(c):
				nm = "houses and others"
			for w in ["Mover", "People", "Walk", "Boat", "Fish", "Cat", "Gull", "Smoke", "Live", "Sea", "Marks", "Preview"]:
				if nm.containsn(w): nm = ""
			if nm != "":
				out[nm] = out.get(nm, []) + _seen(c)
	for k in out:
		out[k].sort()
	return out


func _rest() -> void:
	for i in 10: await m.get_tree().process_frame
	while not f._steps.is_empty(): await m.get_tree().process_frame
	for i in 10: await m.get_tree().process_frame


func _say(what: String, A: Dictionary) -> void:
	for k in A:
		var L: Array = A[k]
		if not L.is_empty():
			print("Boxes: %s/%s %d %d" % [what, k, hash("\n".join(L)), L.size()])


func run(main) -> void:
	m = main; f = m.field
	m.get_viewport().disable_3d = true
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	PlotField.spread = true
	for i in 200: await m.get_tree().process_frame
	f.refresh()
	await _rest()
	var was := _all()
	_say("before", was)
	f.set_view("boxes")
	await _rest()
	_say("boxes", _all())
	f.set_view("houses")
	await _rest()
	var now := _all()
	_say("after", now)
	var other := was.keys().filter(func(k): return hash(was[k]) != hash(now.get(k, 0)))
	for k in other.slice(0, 6):
		var a: Array = was[k]
		var b: Array = now.get(k, [])
		print("Boxes: other: %s: gone %s, new %s" % [k, str(a.filter(func(x): return not b.has(x)).slice(0, 2)), str(b.filter(func(x): return not a.has(x)).slice(0, 2))])
	print("Boxes: ", "PASS" if other.is_empty() else "FAIL")
	m.get_tree().quit()
