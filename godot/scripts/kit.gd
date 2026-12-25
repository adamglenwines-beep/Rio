class_name Kit
extends RefCounted
## The building kit: reads data/kit.json and hands out the pieces' meshes (made in Blender by
## tools/kit/make_kit.py). Every copy of a piece shares one mesh; only its materials differ,
## filled per house by slot name (Plaster, Trim, Shutter, ...).

static var data := {}
static var pieces := {}      # piece id -> its entry in kit.json
static var rules := {}
static var _meshes := {}     # piece id -> {node name: Mesh}
## Check picture only (--bareopenings): leave out everything that is not wall plaster, so the
## windows, shutters, doors and trim do not hide the wall paint.
static var bare := false


static func ready() -> void:
	if not data.is_empty():
		return
	var f := FileAccess.open("res://data/kit.json", FileAccess.READ)
	data = JSON.parse_string(f.get_as_text())
	for p in data.pieces:
		pieces[p.id] = p
	rules = data.get("rules", {})


static func dim(name: String) -> float:
	ready()
	return float(data.dims[name])


static func has(id: String) -> bool:
	ready()
	return pieces.has(id)


## The shared mesh of one node of a piece (null if there is no such node).
static func mesh(id: String, node: String) -> Mesh:
	ready()
	if not _meshes.has(id):
		var d := {}
		if pieces.has(id):
			var sc: PackedScene = load(pieces[id].file)
			var inst := sc.instantiate()
			for c in inst.get_children():
				if c is MeshInstance3D:
					d[String(c.name)] = c.mesh
			inst.free()
		_meshes[id] = d
	return _meshes[id].get(node)


## Put one node of a piece into the scene. km: slot name -> material.
static func add(parent: Node3D, id: String, node: String, xf: Transform3D, km: Dictionary) -> MeshInstance3D:
	var m := mesh(id, node)
	if m == null:
		push_warning("Kit: no node '%s' in piece '%s'" % [node, id])
		return null
	if bare:
		var plaster := false
		for i in m.get_surface_count():
			var sm0 := m.surface_get_material(i)
			plaster = plaster or (sm0 != null and sm0.resource_name == "Plaster")
		if not plaster:
			return null
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.transform = xf
	for i in m.get_surface_count():
		var sm := m.surface_get_material(i)
		if sm and km.has(sm.resource_name + "@" + node):      # H2: a node with a stone of its own ("Trim@Quoins")
			var own = km[sm.resource_name + "@" + node]
			mi.set_surface_override_material(i, own[0 if id.ends_with("ground") else 1] if own is Array else own)
		elif sm and km.has(sm.resource_name):
			mi.set_surface_override_material(i, km[sm.resource_name])
			if sm.resource_name == "Glass":                   # V11: a wall knows its panes, so that nobody has to look for them (window_rooms.gd)
				if parent.has_meta("panes"):
					(parent.get_meta("panes") as Array).append(mi)
				else:
					parent.set_meta("panes", [mi])
		elif sm is StandardMaterial3D and _packed(sm.resource_name):    # v1.272: textured pack materials (the shrines)
			PropKit.ready()
			mi.set_surface_override_material(i, PropKit._mat(sm.resource_name, sm, {}))
	SunReach.sort_part(mi)                                # V4: thin parts throw no shadow once he is high up
	parent.add_child(mi)
	return mi


## A material from one of the Blender packs (buildings, shrines): keep its textures, multiply in the
## baked contact shading and let candle flames glow, as PropKit does for the props.
static func _packed(slot: String) -> bool:
	return slot.begins_with("Shr") or slot.begins_with("Bld") or slot == "LampGlow"


## Place a list of placements (as Facade returns them) under a parent. Each placement:
## {piece, node, u, v, sx} in wall coordinates: u along the wall, v up, the wall facing +Z.
static func place_all(parent: Node3D, placements: Array, km: Dictionary) -> void:
	for pl in placements:
		var xf := Transform3D(Basis.from_scale(Vector3(pl.get("sx", 1.0), 1, 1)), Vector3(pl.u, pl.v, pl.get("out", 0.0)))
		if pl.has("yaw"):
			xf = Transform3D(Basis(Vector3.UP, pl.yaw) * Basis.from_scale(Vector3(pl.get("sx", 1.0), 1, 1)), Vector3(pl.u, pl.v, pl.get("out", 0.0)))
		add(parent, pl.piece, pl.node, xf, km)
