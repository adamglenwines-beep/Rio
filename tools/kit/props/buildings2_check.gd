extends SceneTree
## Headless check of the buildings pack 2 against godot/data/kit_buildings2.json.
## Run from the repo root (after `godot --headless --path godot --import`):
##   godot --headless --path godot --script ../tools/kit/props/buildings2_check.gd
## For every file: loads it, prints its box (AABB), child nodes, surfaces and material names,
## and says whether they match the list, whether every surface carries vertex colour and
## whether the imported material multiplies it into the albedo.

func _meshes(n: Node, out: Array) -> void:
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		_meshes(c, out)


func _init() -> void:
	var man: Dictionary = JSON.parse_string(FileAccess.open("res://data/kit_buildings2.json", FileAccess.READ).get_as_text())
	var bad := 0
	for id in man.groups.buildings2:
		var e: Dictionary = man.groups.buildings2[id]
		var ps: PackedScene = load("res://" + e.file)
		if ps == null:
			print("FAIL ", id, ": cannot load ", e.file)
			bad += 1
			continue
		var inst: Node3D = ps.instantiate()
		var ms := []
		_meshes(inst, ms)
		var box := AABB()
		var first := true
		var mats := {}
		var tris := 0
		var no_col := []
		var no_albedo := []
		for mi in ms:
			var xf := Transform3D.IDENTITY
			var up: Node = mi
			while up != null and up is Node3D:
				xf = (up as Node3D).transform * xf
				up = up.get_parent()
			var b: AABB = xf * (mi as MeshInstance3D).get_aabb()
			box = b if first else box.merge(b)
			first = false
			var mesh: Mesh = mi.mesh
			for s in mesh.get_surface_count():
				var arr := mesh.surface_get_arrays(s)
				tris += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
				var m := mesh.surface_get_material(s)
				var nm := m.resource_name if m else "?"
				mats[nm] = true
				if arr[Mesh.ARRAY_COLOR] == null or (arr[Mesh.ARRAY_COLOR] as PackedColorArray).size() == 0:
					no_col.append(nm)
				if m is StandardMaterial3D and not (m as StandardMaterial3D).vertex_color_use_as_albedo:
					no_albedo.append("%s (surface %d of %s)" % [nm, s, mi.name])
		var kids := []
		for c in inst.get_children():
			kids.append(String(c.name))
		var want: Dictionary = e.size_m.aabb_godot
		var lo := Vector3(want.min[0], want.min[1], want.min[2])
		var hi := Vector3(want.max[0], want.max[1], want.max[2])
		var ok_box := box.position.distance_to(lo) < 0.03 and box.end.distance_to(hi) < 0.03
		var want_m := {}
		for m in e.materials:
			want_m[m] = true
		var ok_m := want_m.keys().size() == mats.keys().size() and want_m.has_all(mats.keys())
		var ok_v := true
		for v in e.get("variants", {}):
			if not (v in kids):
				ok_v = false
		var ok_t := tris == int(e.tris)
		if not (ok_box and ok_m and ok_v and ok_t and no_col.is_empty()):
			bad += 1
		print("%s %s  box %s .. %s  tris %d  children %s" % ["ok  " if (ok_box and ok_m and ok_v and ok_t and no_col.is_empty()) else "FAIL", id,
			box.position.snappedf(0.01), box.end.snappedf(0.01), tris, kids])
		print("      materials ", mats.keys())
		if not ok_box:
			print("      BOX differs from the list: ", lo, " .. ", hi)
		if not ok_m:
			print("      MATERIALS differ from the list: ", e.materials)
		if not ok_t:
			print("      TRIANGLES differ from the list: ", e.tris)
		if not no_col.is_empty():
			print("      NO VERTEX COLOUR on: ", no_col)
		if not no_albedo.is_empty():
			print("      vertex colour not switched on as albedo for: ", no_albedo)
		inst.free()
	print("buildings2 check: ", "all match" if bad == 0 else "%d files differ" % bad)
	quit(0 if bad == 0 else 1)
