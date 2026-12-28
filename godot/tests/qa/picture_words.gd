extends RefCounted
## V3 (25 Dec 2026): everything the town is drawn from, as one word for each part (lanes, yards, houses' stones, boats, plants ...). The word is a
## sum over single triangles and single placed pieces, so it does not matter in how many meshes or in which order they hang: the same picture gives
## the same word, whether a town was drawn in one go or in pieces. Needs a window (xvfb-run): without one Godot keeps no placed pieces.

static var _mesh_words := {}             # a mesh from a file -> its word (they never change)


static func words(f: PlotField) -> Dictionary:
	var out := {}
	var known := {}
	for p in ["yards_mi", "lanes_mi", "life_mi", "life_props", "empty_mi", "services_node", "dress_mi", "stonework_mi", "springs_mi", "reach_mi", "boats_node", "plots_mi", "preview_mi", "base_kit", "step_kit",
			"works_node", "house_feet", "moored_node", "trade_props", "sites_node"]:
		if f.get(p) != null:
			known[f.get(p)] = p
	for h in f.house_nodes.values():
		known[h] = "house_nodes"
	for c in f.get_children():
		if c is Node3D and not c.is_queued_for_deletion() and known.has(c):      # (the rest moves by itself: people, boats under way, marks)
			var w := of(c, f)
			var nm: String = known[c]
			out[nm] = (int(out.get(nm, 0)) + w) & 0xffffffffffff
	var gc := f.get_parent().get_node_or_null("GroundCover")
	if gc != null:
		out["GroundCover"] = of(gc, f)
		out["wear"] = hash(gc.get("_wear"))
	var tr := f.get_parent().get_node_or_null("IslandTrees")
	if tr != null:
		out["IslandTrees"] = of(tr, f)
	out["cut"] = hash([f.cut, f.dug])
	out["yards"] = _sum(f.yards)
	out["houses"] = _sum(f.plots.houses.map(func(h): return [h.get("buried", {}), h.get("doors", {}), h.poly, h.get("floor_y", 0.0), h.get("use", ""), h.get("floors", 0)]))
	out["looks"] = _sum(f._lane_looks.keys().map(func(k): return [k, f._lane_looks[k]]))
	out["day"] = hash(var_to_str([f.hh, f.trade_by, f.lane_ys, f.use_counts]))
	return out


static func _sum(list: Array) -> int:
	var n := list.size()
	for x in list:
		n = (n + hash(x)) & 0xffffffffffff
	return n


static func of(n: Node, top: Node) -> int:
	var sum := 0
	if n is Node3D and n != top and not (n as Node3D).visible:
		return 0
	var at := Transform3D.IDENTITY
	if n is Node3D:
		var x: Node = n
		while x is Node3D and x != top:
			at = ((x.get_meta("t0") as Transform3D) if x.has_meta("t0") else (x as Node3D).transform) * at   # (a boat on the water: where it lies, not where it is just now)
			x = x.get_parent()
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var mi := n as MeshInstance3D
		var m := mi.mesh
		if m.resource_path != "":
			sum += hash([m.resource_path, at, _mats(mi, m)])
		else:
			for s in m.get_surface_count():
				sum += _surface(m, s, at, _mat(mi.get_active_material(s)))
	elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
		var mmi := n as MultiMeshInstance3D
		var mm := mmi.multimesh
		var base := hash([_mesh_word(mm.mesh), _mat(mmi.material_override)])
		var shown := mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count
		for i in shown:
			var t := at * mm.get_instance_transform(i)
			sum += hash([base, _r(t.origin), _r(t.basis.x), _r(t.basis.y), _r(t.basis.z), mm.get_instance_color(i) if mm.use_colors else 0, mm.get_instance_custom_data(i) if mm.use_custom_data else 0])
	elif n is Label3D:
		sum += hash([(n as Label3D).text, at])
	for c in n.get_children():
		if not c.is_queued_for_deletion():
			sum += of(c, top)
	return sum & 0xffffffffffff


## (thousandths of a metre: a piece hung on another node has the same place but for the last figure)
static func _r(v: Vector3) -> Vector3i:
	return Vector3i((v * 500.0).round())


static func _surface(m: Mesh, s: int, at: Transform3D, mat: int) -> int:
	var a := m.surface_get_arrays(s)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var c = a[Mesh.ARRAY_COLOR]
	var uv = a[Mesh.ARRAY_TEX_UV]
	var ix = a[Mesh.ARRAY_INDEX]
	var sum := 0
	var n: int = ix.size() if ix != null and ix.size() > 0 else v.size()
	for k in range(0, n - 2, 3):
		var one := [mat]
		for j in 3:
			var i: int = ix[k + j] if ix != null and ix.size() > 0 else k + j
			one.append(_r(at * v[i]))
			if c != null and i < c.size():
				one.append(c[i])
			if uv != null and i < uv.size():
				one.append(Vector2i((uv[i] * 200.0).round()))
		sum += hash(one)
	return sum & 0xffffffffffff


static func _mesh_word(m: Mesh) -> int:
	if m == null:
		return 0
	if m.resource_path != "":
		return hash(m.resource_path)
	if not _mesh_words.has(m):
		var sum := 0
		for s in m.get_surface_count():
			sum += _surface(m, s, Transform3D.IDENTITY, _mat(m.surface_get_material(s)))
		_mesh_words[m] = sum
	return _mesh_words[m]


static func _mats(mi: MeshInstance3D, m: Mesh) -> Array:
	var out := []
	for s in m.get_surface_count():
		out.append(_mat(mi.get_active_material(s)))
	return out


static func _mat(m: Material) -> int:
	if m == null:
		return 0
	if m is BaseMaterial3D:
		var b := m as BaseMaterial3D
		return hash([b.albedo_color, b.albedo_texture.resource_path if b.albedo_texture else "", b.roughness])
	if m is ShaderMaterial:
		var sm := m as ShaderMaterial
		var parts := [sm.shader.resource_path if sm.shader else ""]
		if sm.shader:
			for u in sm.shader.get_shader_uniform_list():
				var v = sm.get_shader_parameter(u.name)
				if v is float or v is Color or v is Vector2 or v is Vector3 or v is Vector4 or v is int or v is bool:
					if not str(u.name) in ["time", "wear_rect", "cut_rect"]:
						parts.append([u.name, v])
				elif v is Texture2D:
					parts.append([u.name, (v as Texture2D).resource_path if (v as Texture2D).resource_path.begins_with("res://") else ""])
		return hash(parts)
	return hash(m.get_class())
