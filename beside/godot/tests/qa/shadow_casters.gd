extends RefCounted
## V4: what throws a shadow: every kind of thing that is drawn into the shadow maps, with its triangles. --qasave=late --qa=res://tests/qa/shadow_casters.gd (no window needed)
const QA := preload("res://tests/qa/qa.gd")

func run(m) -> void:
	for i in 60:
		await m.get_tree().process_frame
	var sums := {}
	_walk(m, sums)
	var keys := sums.keys()
	keys.sort_custom(func(a, b): return sums[a].tris > sums[b].tris)
	var all := 0
	for k in keys:
		all += int(sums[k].tris)
	print("CASTERS %d thousand triangles in all" % (all / 1000))
	for k in keys.slice(0, 45):
		var s: Dictionary = sums[k]
		print("CASTERS %6d k  %5d things %5d surfaces  from %.0f to %.0f m  %s" % [s.tris / 1000, s.n, s.surf, s.near, s.far, k])
	for k in sizes.keys():
		print("CASTERS size %s: %d things, %d surfaces, %d k triangles" % [k, sizes[k][0], sizes[k][1], sizes[k][2] / 1000])
	var ks := kinds.keys()
	ks.sort_custom(func(a, b): return kinds[a][1] > kinds[b][1])
	for k in ks.slice(0, 40):
		print("CASTERS kind %4d things %5d surfaces %5d k  %.2f m  %s" % [kinds[k][0], kinds[k][1], kinds[k][2] / 1000, kinds[k][3], k])
	m.get_tree().quit()


var sizes := {"0.4": [0, 0, 0], "0.8": [0, 0, 0], "1.3": [0, 0, 0], "2.0": [0, 0, 0], "3.0": [0, 0, 0], "more": [0, 0, 0]}      # single things (not the ones drawn in crowds) by how long they are
var kinds := {}

func _walk(n: Node, sums: Dictionary) -> void:
	if n is Node3D and not (n as Node3D).visible:
		return
	if n is GeometryInstance3D and (n as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
		var mesh: Mesh = null
		var times := 1
		if n is MeshInstance3D:
			mesh = n.mesh
		elif n is MultiMeshInstance3D and n.multimesh != null:
			mesh = n.multimesh.mesh
			times = n.multimesh.visible_instance_count if n.multimesh.visible_instance_count >= 0 else n.multimesh.instance_count
		if mesh != null and times > 0:
			var tris := 0
			for i in mesh.get_surface_count():
				if mesh is ArrayMesh:
					var len: int = mesh.surface_get_array_index_len(i)
					tris += (len if len > 0 else mesh.surface_get_array_len(i)) / 3
				else:
					tris += 100
			var key := _name(n)
			if times == 1 and n is MeshInstance3D and n.is_visible_in_tree():
				var b: AABB = n.global_transform * mesh.get_aabb()
				var long := maxf(b.size.x, maxf(b.size.y, b.size.z))
				for z in sizes:
					if z == "more" or long < float(z):
						sizes[z][0] += 1
						sizes[z][1] += mesh.get_surface_count()
						sizes[z][2] += tris
						break
				var kind := "%s %s" % [mesh.resource_path.get_file() if mesh.resource_path != "" else "made", str(n.name).rstrip("0123456789")]
				var kd: Array = kinds.get_or_add(kind, [0, 0, 0, 0.0])
				kd[0] += 1
				kd[1] += mesh.get_surface_count()
				kd[2] += tris
				kd[3] = maxf(kd[3], long)
			var s: Dictionary = sums.get_or_add(key, {"tris": 0, "n": 0, "surf": 0, "near": 0.0, "far": 0.0})
			s.tris += tris * times
			s.n += 1
			s.surf += mesh.get_surface_count()
			s.near = maxf(s.near, n.visibility_range_begin)
			s.far = maxf(s.far, n.visibility_range_end)
	for c in n.get_children():
		_walk(c, sums)


func _name(n: Node) -> String:
	var out := ""
	var at := n
	for i in 3:
		if at == null:
			break
		var w := str(at.name)
		if w.begins_with("@"):
			w = at.get_class()
			if at.get_script() != null:
				w = str(at.get_script().resource_path.get_file())
		var clean := ""
		for ch in w:
			if not ch in "0123456789":
				clean += ch
		out = clean + ("/" if out != "" else "") + out
		at = at.get_parent()
	return out
