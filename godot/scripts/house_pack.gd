class_name HousePack
extends RefCounted
## FPS2 (29 Dec 2026): a house is built from some 180 pieces of the kit (windows, shutters, corners, trim), and each was a thing of its own for the
## engine: in a town of 270 families two thirds of all it had to go through for a picture. Here all the parts of a house that are alike (one
## surface of one mesh, one material) are drawn together, in one go, each in its own place. The pieces themselves stay where they are, so whoever asks a wall for its
## parts still finds them; they are only taken out of the picture.
## Window glass knows for each window which room lies behind it, so it cannot be drawn that way: all the glass of a house is laid into one mesh, and
## each corner of a pane carries what its window knows (CUSTOM0 to CUSTOM2, read by shaders/window_rooms.gdshader when "one_glass" is on).
## Switch: data/kit.json rules.house.pack (false = as it was), start word --nopack.

static var _single := {}                   # [mesh, surface] -> a mesh of only that surface
static var _glass := {}                    # mesh -> [which of its surfaces is glass (-1 = none), its corners]
static var _on := -1


static func on() -> bool:
	if _on < 0:
		Kit.ready()
		_on = 1 if bool(Kit.rules.house.get("pack", true)) and DisplayServer.get_name() != "headless" and not OS.get_cmdline_user_args().has("--nopack") else 0
	return _on == 1


## Draw the alike parts of a house together. Costs a millisecond or two a house, so whoever calls spreads them over some pictures (field_buildings.gd).
static func pack(house: Node3D) -> void:
	if not on() or house.has_meta("packed") or not house.has_meta("info"):
		return
	var alike := {}                                            # what makes parts alike -> [mesh, surface, material, the first piece, their places in the house]
	var of := []                                               # [piece, the keys of its surfaces, has it glass]
	for w in house.get_meta("info").walls:
		var wall: Node3D = w.node
		for part in wall.get_children() if wall.visible else []:
			var mi := part as MeshInstance3D
			if mi == null or mi.mesh == null or not mi.visible or mi.get_child_count() > 0 or mi.layers == SunReach.SHEET or not _solid(mi):
				continue
			var at := wall.transform * mi.transform
			var g: int = glass_of(mi.mesh)[0]
			var keys := []
			for i in mi.mesh.get_surface_count():
				if i == g:
					continue
				var mat := mi.get_active_material(i)
				var key := [mi.mesh.get_instance_id(), i, 0 if mat == null else mat.get_instance_id(), mi.layers, mi.cast_shadow, at.basis.determinant() < 0.0]
				if not alike.has(key):
					alike[key] = [mi.mesh, i, mat, mi, []]
				(alike[key][4] as Array).append(at)
				keys.append(key)
			of.append([mi, keys, g >= 0])
	var gone: Array[MeshInstance3D] = []
	var panes: Array[MeshInstance3D] = []
	var used := {}
	for p in of:                                               # a piece that has none like it stays as it is
		if p[2] or (p[1] as Array).any(func(k): return (alike[k][4] as Array).size() > 1):
			gone.append(p[0])
			if p[2]:
				panes.append(p[0])
			for k in p[1]:
				used[k] = true
	var drawn: Array[Node3D] = []
	for k in used:
		drawn.append(_together(alike[k]))
		house.add_child(drawn[-1])
	house.set_meta("packed", {"gone": gone, "drawn": drawn, "panes": panes, "glass": null})
	_take_out(gone, true)
	glass(house)


## Out of the picture (or back in), without a word to the pieces themselves: they go on saying that they are there and visible.
static func _take_out(parts: Array[MeshInstance3D], out: bool) -> void:
	for mi in parts:
		if is_instance_valid(mi) and mi.is_inside_tree():
			RenderingServer.instance_set_scenario(mi.get_instance(), RID() if out else mi.get_world_3d().scenario)


## Every piece by itself again for a while (to put an outline round it), and together again.
static func apart(house: Node, yes: bool) -> void:
	if not house.has_meta("packed"):
		return
	var P: Dictionary = house.get_meta("packed")
	_take_out(P.gone, not yes)
	for n: Node3D in P.drawn + ([P.glass] if P.glass != null else []):
		n.visible = not yes


static func _solid(mi: MeshInstance3D) -> bool:
	for i in mi.mesh.get_surface_count():
		var m := mi.get_active_material(i) as BaseMaterial3D
		if m != null and m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and m.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
			return false
	return true


## [which surface of a mesh is glass (-1 = none), its corners]
static func glass_of(m: Mesh) -> Array:
	if not _glass.has(m):
		_glass[m] = [-1, []]
		for i in m.get_surface_count():
			var sm := m.surface_get_material(i)
			if sm != null and sm.resource_name == "Glass":
				_glass[m] = [i, m.surface_get_arrays(i)]
	return _glass[m]


static func _together(a: Array) -> MultiMeshInstance3D:
	var first: MeshInstance3D = a[3]
	var places: Array = a[4]
	var flip := (places[0] as Transform3D).basis.determinant() < 0.0      # (left for right: the engine asks the whole group, not each part, which way round it is)
	var turn := Transform3D(Basis.from_scale(Vector3(-1, 1, 1))) if flip else Transform3D.IDENTITY
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = single(a[0], a[1])
	mm.instance_count = places.size()
	for i in places.size():
		mm.set_instance_transform(i, turn * (places[i] as Transform3D))
	var n := MultiMeshInstance3D.new()
	n.name = "Alike"
	n.multimesh = mm
	n.transform = turn
	n.material_override = a[2]
	n.layers = first.layers
	n.cast_shadow = first.cast_shadow
	return n


## One surface of a mesh as a mesh by itself, with the simpler shapes Godot made of it for far off and its plain twin for shadows.
static func single(m: Mesh, i: int) -> ArrayMesh:
	var key := [m, i]
	if not _single.has(key):
		_single[key] = _copy(m, i)
		var plain := (m as ArrayMesh).shadow_mesh if m is ArrayMesh else null
		if plain != null and i < plain.get_surface_count():
			(_single[key] as ArrayMesh).shadow_mesh = _copy(plain, i)
	return _single[key]


static func _copy(m: Mesh, i: int) -> ArrayMesh:
	var out := ArrayMesh.new()
	RenderingServer.mesh_add_surface(out.get_rid(), RenderingServer.mesh_get_surface(m.get_rid(), i))
	return out


## The glass of a packed house: again when other people live behind it (window_rooms.gd).
static func glass(house: Node3D) -> void:
	if not house.has_meta("packed"):
		return
	var P: Dictionary = house.get_meta("packed")
	var at := PackedVector3Array()
	var out := PackedVector3Array()
	var tint := PackedColorArray()
	var spot := PackedVector2Array()
	var hours := PackedFloat32Array()
	var room := PackedFloat32Array()
	var along := PackedFloat32Array()
	var idx := PackedInt32Array()
	var mat: Material = null
	for mi: MeshInstance3D in P.panes:
		var G := glass_of(mi.mesh)
		var a: Array = G[1]
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var T := (mi.get_parent() as Node3D).transform * mi.transform
		var sx := T.basis.x.length()
		var x := T.basis.x / sx
		var turned := T.basis.determinant() < 0.0
		var ev = mi.get_instance_shader_parameter("evening")
		var ins = mi.get_instance_shader_parameter("inside")
		var e: Vector4 = ev if ev is Vector4 else Vector4(99, 100, 99, 100)
		var r: Vector4 = ins if ins is Vector4 else Vector4(0, 0, 0.5, 0.9)
		var from := at.size()
		var col = a[Mesh.ARRAY_COLOR]
		var nrm: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		mat = mi.get_active_material(G[0])
		for i in v.size():
			at.append(T * v[i])
			out.append((T.basis * nrm[i]).normalized())
			tint.append(col[i] if col != null else Color.WHITE)
			spot.append(Vector2(v[i].x * sx, v[i].y))
			hours.append_array([e.x, e.y, e.z, e.w])
			room.append_array([r.x, r.y, r.z, r.w])
			along.append_array([x.x, x.y, x.z, -1.0 if turned else 1.0])
		var ix = a[Mesh.ARRAY_INDEX]
		var n := v.size() if ix == null else (ix as PackedInt32Array).size()
		for i in range(0, n, 3):
			for c in ([0, 2, 1] if turned else [0, 1, 2]):
				idx.append(from + (i + c if ix == null else ix[i + c]))
	if at.is_empty():
		return
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = at
	A[Mesh.ARRAY_NORMAL] = out
	A[Mesh.ARRAY_COLOR] = tint
	A[Mesh.ARRAY_TEX_UV] = spot
	A[Mesh.ARRAY_CUSTOM0] = hours
	A[Mesh.ARRAY_CUSTOM1] = room
	A[Mesh.ARRAY_CUSTOM2] = along
	A[Mesh.ARRAY_INDEX] = idx
	var wide := Mesh.ARRAY_CUSTOM_RGBA_FLOAT
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, (wide << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (wide << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) | (wide << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT))
	var n: MeshInstance3D = P.glass
	if n == null:
		n = MeshInstance3D.new()
		n.name = "Panes"
		n.layers = (P.panes[0] as MeshInstance3D).layers
		n.cast_shadow = (P.panes[0] as MeshInstance3D).cast_shadow
		house.add_child(n)
		n.set_instance_shader_parameter("one_glass", 1.0)
		P.glass = n
	n.mesh = mesh
	n.material_override = mat
