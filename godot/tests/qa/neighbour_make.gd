extends RefCounted
## NEIGH1: puts the neighbour town together once, with the game's own house builder, stone walls, floors and props, and welds it into a few big pieces:
## kit/neighbour/town.res (scripts/neighbour_town.gd shows it). The plan: data/neighbour.json; the outlines and the rock come first:
##   python3 tools/neighbour/plan.py && python3 tools/neighbour/rock.py && python3 tools/neighbour/shaders.py
##   xvfb-run -a -s "-screen 0 640x360x24" godot --path godot --rendering-method forward_plus --rendering-driver vulkan --resolution 640x360 -- --play --noneighbour --qa=res://tests/qa/neighbour_make.gd
const Decor := preload("res://scripts/decor_view.gd")
const OUT := "res://kit/neighbour/town.res"
const PIC := 512                                 # dots of a layer in the stack of pictures

var m
var P := {}
var S := {}
var root: Node3D
var parts := {}                                  # "piece|key" -> its points
var mats := {}                                   # key -> material kept with the mesh (null: neighbour_town.gd gives it)
var layers := []                                 # [colour picture, bumps]
var layer_of := {}
var stones := []                                 # [mesh, buffer]
var windows := []                                # for the plain copy: [four corners, how bright at night]
var plain := MeshBuilder.new()                   # the plain copy
var shade := MeshBuilder.new()                   # the shapes that throw the shadow from further off


func run(main_) -> void:
	m = main_
	await m.get_tree().process_frame
	var t0 := Time.get_ticks_msec()
	P = JSON.parse_string(FileAccess.get_file_as_string("res://data/neighbour.json")).plan
	S = JSON.parse_string(FileAccess.get_file_as_string("res://kit/neighbour/shapes.json"))
	root = Node3D.new()
	m.add_child(root)
	_houses()
	_church()
	_floors()
	_stonework()
	_props("big", "core")
	_props("small", "small")
	_lines()
	_rock()
	_save()
	print("NEIGH make: done in ", Time.get_ticks_msec() - t0, " ms")
	m.get_tree().quit()


func v2(a) -> Vector2:
	return Vector2(a[0], a[1])


func at(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


func level(y) -> float:
	if y is String:
		var w := (y as String).split("+")
		return float(P.levels[w[0]]) + (float(w[1]) if w.size() > 1 else 0.0)
	return float(y)


# ------------------------------------------------------------------ welding

func _part(piece: String, key: String) -> Dictionary:
	var k := piece + "|" + key
	if not parts.has(k):
		parts[k] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "uv2": PackedVector2Array(), "c": PackedColorArray(),
			"t": PackedFloat32Array(), "c0": PackedFloat32Array(), "c1": PackedFloat32Array(), "i": PackedInt32Array()}
	return parts[k]


## A picture and its bumps as a layer of the two stacks.
func _layer(c: Texture2D, n: Texture2D) -> int:
	if c == null:
		return 0
	var k := c.resource_path + "|" + (n.resource_path if n != null else "")
	if not layer_of.has(k):
		layers.append([c, n])
		layer_of[k] = layers.size()
	return layer_of[k]


## Everything under a node, welded into `piece`. more: {"plain": put its biggest shapes into the plain copy too}
func weld(node: Node3D, piece: String) -> void:
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false) + ([node] if node is MeshInstance3D else []):
		if mi.mesh == null or not mi.is_visible_in_tree() or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY or mi.layers == SunReach.SHEET:
			continue
		if mi.name.begins_with("ShadeTwin") or mi.name.begins_with("ShadeSheet"):
			continue
		var where := root.global_transform.affine_inverse() * mi.global_transform
		var to := piece
		if mi.name.begins_with("RoofTilesNear"):
			to = "roof_near"
		elif mi.name.begins_with("RoofTilesFar"):
			to = "roof_far"
		elif mi.is_in_group("house_plants") or (mi.get_parent() != null and mi.get_parent().is_in_group("house_plants")):
			to = "small"
		for i in mi.mesh.get_surface_count():
			_surface(mi, i, where, to)


func _surface(mi: MeshInstance3D, i: int, where: Transform3D, piece: String) -> void:
	var mat: Material = mi.get_active_material(i)
	var src := mi.mesh.surface_get_material(i)
	var slot := src.resource_name if src != null else ""
	if slot == "WaterMask" or slot == "Net":
		return
	var arr := mi.mesh.surface_get_arrays(i)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var c: PackedColorArray = arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
	var key := ""
	var kind := "own"                                         # own: keeps its material; things: goes into the stack
	var tint := Color.WHITE
	var layer := 0.0
	var rough := 0.85
	var tri := Vector3.ZERO
	var glass := []
	var pal := {}
	if slot == "Glass" and mat == m.mats.get("kit_glass"):
		key = "glass"
		kind = "glass"
		var e = mi.get_instance_shader_parameter("evening")
		var r = mi.get_instance_shader_parameter("inside")
		glass = [e if e != null else Vector4(99, 100, 99, 100), r if r != null else Vector4(0, 0, 0.5, 0.9)]
		_window(mi, where, glass)
	elif mat != null and mat.resource_name == "Plants":
		key = "plants"
		kind = "plants"
		for s: StringName in PropKit.PLANT_SLOTS.values():
			pal[s] = mi.get_instance_shader_parameter(s)
	elif mat == m.mats.get("lamp") or slot == "LampGlow":
		key = "glow"
		kind = "glow"
	elif mat is BaseMaterial3D or (src is StandardMaterial3D and slot == "Stone") or (src is StandardMaterial3D and mat is ShaderMaterial and str((mat as ShaderMaterial).shader.resource_path).get_file() in ["weathered_plaster.gdshader", "rough_stone.gdshader"]):
		var b := mat as BaseMaterial3D
		if b == null:                                         # (a paint of the game's that knows one building only: its plain picture and colour instead)
			b = PropKit._mat(slot, src as StandardMaterial3D, {})
		kind = "things"
		key = "things"
		if b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and b.albedo_texture != null:
			kind = "own"                                      # leaves and nets cut out of a picture
			key = "cut " + b.albedo_texture.resource_path.get_file()
			if not mats.has(key):
				var q := b.duplicate() as BaseMaterial3D
				q.vertex_color_use_as_albedo = true
				q.roughness = 1.0
				q.metallic_specular = 0.0
				mats[key] = q
		tint = b.albedo_color
		layer = _layer(b.albedo_texture, b.normal_texture if b.normal_enabled else null)
		rough = clampf(b.roughness, 0.3, 1.0)
		if not b.vertex_color_use_as_albedo:
			c = PackedColorArray()
		elif b.vertex_color_is_srgb:
			for k in c.size():
				var a := c[k].a
				c[k] = c[k].srgb_to_linear()
				c[k].a = a
		if b.uv1_triplanar:
			tri = b.uv1_scale
		elif b.uv1_scale != Vector3.ONE and not uv.is_empty():
			for k in uv.size():
				uv[k] = uv[k] * Vector2(b.uv1_scale.x, b.uv1_scale.y)
	elif mat != null:
		var name := str((mat as ShaderMaterial).shader.resource_path.get_file().get_basename()) if mat is ShaderMaterial and (mat as ShaderMaterial).shader != null else "plain"
		if name == "roof_tiles":
			key = "roof"
		else:
			key = "%s %d" % [name, mat.get_instance_id()]
			mats[key] = mat
	else:
		key = "things"
		kind = "things"
	if kind == "plants" and piece == "core":                    # (seen from draw.small on, as the pots on the piazza)
		piece = "small"
	_add(_part(piece, key), kind, v, n, uv, c, idx, where, tint, layer, rough, tri, glass, pal)


func _add(q: Dictionary, kind: String, v: PackedVector3Array, n: PackedVector3Array, uv: PackedVector2Array, c: PackedColorArray, idx: PackedInt32Array, where: Transform3D,
		tint := Color.WHITE, layer := 0.0, rough := 0.85, tri := Vector3.ZERO, glass := [], pal := {}) -> void:
	var lin := tint.srgb_to_linear()
	var nb := where.basis.inverse().transposed()
	var out := where.basis.z.normalized()
	var wide := where.basis.x.length()
	var from: int = (q.v as PackedVector3Array).size()
	var has_c := c.size() == v.size()
	var has_uv := uv.size() == v.size()
	for k in v.size():
		q.v.append(where * v[k])
		var nn := (nb * n[k]).normalized()
		q.n.append(nn)
		var u := uv[k] if has_uv else Vector2.ZERO
		if tri != Vector3.ZERO:
			var w: Vector3 = where * v[k]
			u = (Vector2(w.x, w.z) if absf(nn.y) > 0.7 else Vector2(w.x + w.z, -w.y)) * tri.x
		var cc := c[k] if has_c else Color.WHITE
		match kind:
			"things":
				q.uv2.append(Vector2(layer, rough))
				cc = Color(sqrt(minf(lin.r * cc.r, 1.0)), sqrt(minf(lin.g * cc.g, 1.0)), sqrt(minf(lin.b * cc.b, 1.0)), cc.a)
			"glass":
				u = Vector2(v[k].x * wide, v[k].y)
				for f in [out.x, out.y, out.z, 1.0]:
					q.t.append(f)
				for f in [glass[0].x, glass[0].y, glass[0].z, glass[0].w]:
					q.c0.append(f)
				for f in [glass[1].x, glass[1].y, glass[1].z, glass[1].w]:
					q.c1.append(f)
			"plants":
				var part := int(round(cc.a * 15.0))
				var name: StringName = {1: &"red", 2: &"pink", 4: &"clay", 5: &"aged", 6: &"blue", 7: &"green", 8: &"yellow", 9: &"white"}.get(part, &"")
				var col := Vector3.ONE
				if name != &"":
					col = pal[name] if pal.get(name) != null else {&"red": Vector3(0.638, 0.010, 0.008), &"pink": Vector3(0.749, 0.040, 0.274), &"clay": Vector3(0.539, 0.147, 0.059), &"aged": Vector3(0.539, 0.264, 0.155),
						&"blue": Vector3(0.020, 0.095, 0.342), &"green": Vector3(0.027, 0.179, 0.119), &"yellow": Vector3(0.787, 0.420, 0.027), &"white": Vector3(0.828, 0.787, 0.638)}[name]
				for f in [col.x, col.y, col.z, 1.0]:
					q.c0.append(f)
		q.uv.append(u)
		q.c.append(cc)
	var flip := where.basis.determinant() < 0.0
	for k in range(0, idx.size() - 2, 3):
		q.i.append(from + idx[k])
		q.i.append(from + idx[k + (2 if flip else 1)])
		q.i.append(from + idx[k + (1 if flip else 2)])


## A MeshBuilder's shapes: key -> material (or "" for the stack of plain colours).
func weld_built(mb: MeshBuilder, piece: String, how: Dictionary) -> void:
	for k in mb.surf:
		var s: Dictionary = mb.surf[k]
		var to = how.get(k)
		var idx := PackedInt32Array(range((s.v as PackedVector3Array).size()))
		if to == null:
			var c: PackedColorArray = s.c
			for i in c.size():
				c[i] = c[i].srgb_to_linear()
			_add(_part(piece, "things"), "things", s.v, s.n, s.uv, c, idx, Transform3D.IDENTITY)
		else:
			mats[k] = to
			_add(_part(piece, k), "own", s.v, s.n, s.uv, s.c, idx, Transform3D.IDENTITY)


# ------------------------------------------------------------------ the houses

func _col(a: Array) -> Color:
	return Color(a[0], a[1], a[2])


func _houses() -> void:
	var foot := []
	for h in S.houses:
		foot.append([h, "low"])
	for h in S.upper:
		foot.append([h, "up"])
	var gap := int(P.gap)
	var stone := Origins.of_island("capraia")
	for i in foot.size():
		var F: Array = foot[i][0].foot
		var y := float(foot[i][0].y)
		var H: Dictionary = P.houses[i]
		var mid := Vector2.ZERO
		for q in F:
			mid += v2(q) * 0.25
		var pts := []
		for q in F:
			pts.append(v2(q) - mid)
		var low: bool = foot[i][1] == "low"
		var first: bool = i == 0 or i == gap or i == S.houses.size()
		var last: bool = i == gap - 1 or i == S.houses.size() - 1 or i == foot.size() - 1
		var south := i == 0
		var faces := [str(H.face), "side" if last else "party", "back", ("harbour" if south else "side") if first else "party"]
		var walls := {0: {"ground_pots": true}, 1: {"door": false}, 2: {"door": false, "ground_pots": false}, 3: {"door": false}}
		if low:
			walls[2]["buried"] = 2                            # the lane behind them runs at the second floor
		if H.has("work"):
			walls[0][str(H.work)] = true
		if south:                                             # its side looks out over the harbour: a balcony there
			walls[3]["balcony"] = {1: [1]}
		var spec := {"name": "N%d" % i, "pos": at(mid, y), "rot": 0.0, "footprint": pts, "terrace": true, "eaves": [0, 2], "floors": int(H.floors), "wealth": str(H.wealth), "seed": int(H.seed),
			"tint": _col(H.tint), "trim": Color(0.85, 0.79, 0.72), "shutter": _col(P.shutters[int(H.shutter)]), "faces": faces, "walls": walls, "shop": str(H.get("work", "")) == "shop",
			"pot_slots": {}, "base_y": y, "plinth": false, "stone_tint": Origins.tint(stone, 0.85), "joint_quoins": true, "paint_wear": 0.16, "paint_fade": 0.1}
		var n: Node3D = m._kit_house(spec, load("res://shaders/plaster.gdshader"))
		n.reparent(root, false)
		n.position = at(mid, y)
		WindowRooms.dress(n, {"seed": int(H.seed), "use": "home", "wealth": str(H.wealth), "families": int(H.floors) - 1, "lived": true})
		RoofTiles.pump(-1.0)
		weld(n, "core")
		_plain_house(F, y, int(H.floors), _col(H.tint), first, last)
		print("NEIGH make: house ", i + 1, ", ", int(H.floors), " storeys")


## The same house as a box with a roof: for the plain copy and for the shadow.
func _plain_house(F: Array, y: float, floors: int, tint: Color, open0: bool, open1: bool) -> void:
	var top := y + Kit.dim("ground_h") + Kit.dim("upper_h") * (floors - 1)
	var q := []
	for f in F:
		q.append(v2(f))
	var wall := tint * 0.86
	var mb := MeshBuilder.new()
	for i in 4:
		var a: Vector2 = q[i]
		var b: Vector2 = q[(i + 1) % 4]
		var d := (b - a).normalized()
		var n := Vector3(-d.y, 0, d.x)
		mb.quad("p", at(a, y - 0.4), at(b, y - 0.4), at(b, top), at(a, top), n, wall)
	var up := tan(deg_to_rad(23.0))
	var deep0: float = (q[0] as Vector2).distance_to(q[3])
	var rise := deep0 * 0.5 * up + 0.3
	var out0 := ((q[0] as Vector2) - (q[3] as Vector2)).normalized() * 0.55
	var out1 := ((q[1] as Vector2) - (q[2] as Vector2)).normalized() * 0.55
	var r0 := at(((q[0] as Vector2) + (q[3] as Vector2)) * 0.5, top + rise)
	var r1 := at(((q[1] as Vector2) + (q[2] as Vector2)) * 0.5, top + rise)
	var clay := Color(0.62, 0.42, 0.33)
	mb.quad("p", at(q[0] + out0, top), at(q[1] + out1, top), r1, r0, Vector3(out0.x, 1.0, out0.y).normalized(), clay)
	mb.quad("p", at(q[2] - out1, top), at(q[3] - out0, top), r0, r1, Vector3(-out0.x, 1.0, -out0.y).normalized(), clay * 0.93)
	mb.tri("p", at(q[3], top), at(q[0], top), r0, at(q[0] - q[1], 0.0).normalized(), wall)
	mb.tri("p", at(q[1], top), at(q[2], top), r1, at(q[1] - q[0], 0.0).normalized(), wall)
	plain.merge(mb)
	shade.merge(mb)


## A window, for the plain copy: dark by day, lit at night if it is one that is ever lit.
func _window(mi: MeshInstance3D, where: Transform3D, glass: Array) -> void:
	var b := mi.mesh.get_aabb()
	if b.size.y < 0.8:
		return
	var z := b.end.z + 0.34
	var x0 := b.position.x - 0.1
	var x1 := b.end.x + 0.1
	var lit := 1.0 if glass[0].x < 90.0 else 0.0
	windows.append([where * Vector3(x0, b.position.y, z), where * Vector3(x1, b.position.y, z), where * Vector3(x1, b.end.y, z), where * Vector3(x0, b.end.y, z), where.basis.z.normalized(), lit])
	for sd in [-1.0, 1.0]:                                      # and its shutters
		var a: float = x0 if sd < 0 else x1
		windows.append([where * Vector3(a, b.position.y, z), where * Vector3(a + sd * 0.42, b.position.y, z), where * Vector3(a + sd * 0.42, b.end.y, z), where * Vector3(a, b.end.y, z), where.basis.z.normalized(), -1.0])


# ------------------------------------------------------------------ the church

## The chapel of the building kit, and beside it the bell tower of the big church, made smaller.
func _church() -> void:
	var g: Dictionary = S.gap
	var mid := v2(g.mid)
	var out := v2(g.out)
	var along := v2(g.along)
	var y := level("church")
	var yaw := rad_to_deg(atan2(-out.x, -out.y))
	var c := mid + out * 16.5
	var ch := PropKit.add(root, "chapel", at(c, y), yaw)
	weld(ch, "core")
	var big := PropKit.add(root, "church", Vector3.ZERO, 0.0)
	var t := mid + out * 14.6 - along * 5.7
	var k := 0.74
	var where := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3.ONE * k), at(t, y)) * Transform3D(Basis.IDENTITY, Vector3(-6.62, 0, 0.62))
	var mi := big.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var cut := MeshInstance3D.new()
	var am := ArrayMesh.new()
	for i in mi.mesh.get_surface_count():
		var a := mi.mesh.surface_get_arrays(i)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var keep := PackedInt32Array()
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for j in range(0, ix.size(), 3):
			var ok := true
			for e in 3:
				var p := v[ix[j + e]]
				ok = ok and p.x > 4.34 and p.z > -1.75 and p.z < 3.5
			if ok:
				keep.append(ix[j]); keep.append(ix[j + 1]); keep.append(ix[j + 2])
		if keep.is_empty():
			continue
		a[Mesh.ARRAY_INDEX] = keep
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		am.surface_set_material(am.get_surface_count() - 1, mi.get_active_material(i))
		print("NEIGH tower: ", mi.mesh.surface_get_material(i).resource_name, " ", keep.size() / 3)
	cut.mesh = am
	root.add_child(cut)
	cut.transform = where
	weld(cut, "core")
	big.queue_free()
	# plain shapes
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	var mb := MeshBuilder.new()
	var lime := Color(0.84, 0.77, 0.62)
	var o := at(c, y)
	mb.box("p", o + b * Vector3(0, 2.4, 0.4), Vector3(5.4, 5.4, 8.0), b, lime)
	for s in [-1.0, 1.0]:
		mb.quad("p", o + b * Vector3(s * 3.1, 5.0, 4.5), o + b * Vector3(s * 3.1, 5.0, -3.9), o + b * Vector3(0, 7.0, -3.9), o + b * Vector3(0, 7.0, 4.5), b * Vector3(s * 0.5, 0.85, 0), Color(0.60, 0.42, 0.34))
	for z in [4.4, -3.6]:
		mb.tri("p", o + b * Vector3(-2.7, 5.1, z), o + b * Vector3(2.7, 5.1, z), o + b * Vector3(0, 6.9, z), b * Vector3(0, 0, signf(z)), lime)
	var tw := at(t, y)
	mb.box("p", tw + Vector3(0, 6.0, 0), Vector3(3.2, 12.6, 3.2), b, Color(0.74, 0.66, 0.54))
	for e in 4:
		var r := b * Basis(Vector3.UP, e * PI / 2)
		mb.tri("p", tw + r * Vector3(-1.75, 12.3, 1.75), tw + r * Vector3(1.75, 12.3, 1.75), tw + Vector3(0, 14.2, 0), r * Vector3(0, 0.6, 0.8), Color(0.58, 0.40, 0.33))
	plain.merge(mb)
	shade.merge(mb)


# ------------------------------------------------------------------ floors, walls, stairs

func _poly(a: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in a:
		out.append(v2(q))
	return out


func _flat(mb: MeshBuilder, key: String, poly: PackedVector2Array, y: float, holes := []) -> void:
	var shapes := [poly]
	for h in holes:
		var next := []
		for s in shapes:
			next.append_array(Geometry2D.clip_polygons(s, h))
		shapes = next
	for s: PackedVector2Array in shapes:
		var t := Geometry2D.triangulate_polygon(s)
		for i in range(0, t.size() - 2, 3):
			mb.tri(key, at(s[t[i]], y), at(s[t[i + 1]], y), at(s[t[i + 2]], y), Vector3.UP, Color.WHITE)


func _strip(line: Dictionary) -> PackedVector2Array:
	var a := v2(line.from)
	var b := v2(line.to)
	var n := (b - a).normalized().orthogonal() * float(line.w) * 0.5
	return PackedVector2Array([a - n, a + n, b + n, b - n])


func _floors() -> void:
	var stone := Origins.colour(Origins.of_island("capraia"))
	stone.a = 1.0
	StoneWall.ready()
	var slabs := StoneWall.floor_material(5, "slabs", false, stone, false)
	var cobbles := StoneWall.floor_material(4, "cobbles", false, stone, false)
	var mb := MeshBuilder.new()
	_flat(mb, "slabs", _poly(S.piazza), level("quay"))
	_flat(mb, "slabs", _poly(S.church), level("church"))
	_flat(mb, "cobbles", _poly(S.lane), level("lane"), [_strip(S.steps)])
	weld_built(mb, "core", {"slabs": slabs, "cobbles": cobbles})
	var pl := MeshBuilder.new()
	for f in [["piazza", "quay"], ["church", "church"], ["lane", "lane"]]:
		_flat(pl, "p", _poly(S[f[0]]), level(f[1]))
	for k in pl.surf:
		var c: PackedColorArray = pl.surf[k].c
		c.fill(Color(0.55, 0.48, 0.40))
		pl.surf[k].c = c
	plain.merge(pl)
	# the fountain: the grandest of the town centres, with its own round floor
	var fo: Node3D = (load("res://kit/props/wells/well_5.glb") as PackedScene).instantiate()
	root.add_child(fo)
	fo.position = Vector3(P.fountain[0], level("quay") + 0.012, P.fountain[1])
	for mi: MeshInstance3D in fo.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var s := (mi.mesh.surface_get_material(i) as BaseMaterial3D).duplicate() as BaseMaterial3D
			s.vertex_color_use_as_albedo = true
			mi.set_surface_override_material(i, s)
	weld(fo, "core")
	print("NEIGH fountain: ", fo.find_children("*", "MeshInstance3D", true, false)[0].get_aabb())


func _wall(sw: StoneWall, line: PackedVector2Array, low: float, high: float, tint: Color, cap := true) -> void:
	var fine := PackedVector2Array([line[0]])
	for i in range(1, line.size()):
		var n := maxi(1, int(line[i - 1].distance_to(line[i]) / 1.2))
		for k in n:
			fine.append(line[i - 1].lerp(line[i], float(k + 1) / n))
	var bot := PackedFloat32Array()
	var top := PackedFloat32Array()
	bot.resize(fine.size())
	top.resize(fine.size())
	bot.fill(low)
	top.fill(high)
	sw.wall(fine, bot, top, 1.0, tint, cap)


func _stonework() -> void:
	var stone := Origins.colour(Origins.of_island("capraia"))
	var tint := StoneWall.tint(stone)
	var hold := Node3D.new()
	root.add_child(hold)
	var q := level("quay")
	var l := level("lane")
	var ch := level("church")
	var sw := StoneWall.new(4711)
	sw.few = 3
	sw.wet_y = 0.45
	# the quay: from the south end of the first house round the mole and along the harbour to the foot of the garden
	var pz := _poly(S.piazza)
	var edge := PackedVector2Array()
	for i in range(8, pz.size()):
		edge.append(pz[i])
	_wall(sw, edge, -1.2, q + 0.02, tint)
	# the wall that holds the lane, where no house hides it; a parapet on it
	var B: Array = S.back
	var L1: Array = S.lane_out
	var g := int(P.gap)
	var lane := _poly(S.lane)
	var parapet := 0.85
	var west := PackedVector2Array([v2(L1[0]), v2(B[0])])
	_wall(sw, west, q - 0.3, l + parapet, tint)
	var east := PackedVector2Array([lane[B.size() - 1], lane[B.size()], lane[B.size() + 1]])
	_wall(sw, east, q + 0.4, l + parapet, tint)
	# along the outer side of the lane, west of the church
	var out := PackedVector2Array([lane[lane.size() - 3], lane[lane.size() - 2], lane[lane.size() - 1]])
	_wall(sw, out, 3.4, l + parapet, tint)
	# the church's terrace
	var c := _poly(S.church)
	var st: Dictionary = S.church_steps
	var half := float(st.w) * 0.5
	var mid := v2(S.gap.mid) + v2(S.gap.out) * 10.4
	var al := v2(S.gap.along)
	_wall(sw, PackedVector2Array([c[0], mid - al * half]), l - 0.2, ch + 0.02, tint)
	_wall(sw, PackedVector2Array([mid + al * half, c[1]]), l - 0.2, ch + 0.02, tint)
	_wall(sw, PackedVector2Array([c[1], c[2], c[3], c[0]]), 3.8, ch + 0.7, tint)
	# the garden
	var ga := _poly(S.garden)
	_wall(sw, PackedVector2Array([ga[2], ga[3], ga[4], ga[5], ga[0]]), q - 0.2, 4.75, tint)
	# stairs
	var LL: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/lane_look.json")).stairs
	_stairs(sw, S.steps, tint, LL, 100)
	_stairs(sw, S.church_steps, tint, LL, 300)
	sw.commit(hold)
	for n in hold.get_children():
		if n is MultiMeshInstance3D and not n.name.begins_with("StoneShadows"):
			var mm: MultiMesh = n.multimesh
			stones.append(mm)
		elif n is MeshInstance3D:
			for i in n.mesh.get_surface_count():
				var a: Array = n.mesh.surface_get_arrays(i)
				var key := "bed" if n.mesh.surface_get_material(i) == StoneWall.mortar_material() else "cap"
				_add(_part("core", key), "own", a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], a[Mesh.ARRAY_TEX_UV], a[Mesh.ARRAY_COLOR], PackedInt32Array(range((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())) if a[Mesh.ARRAY_INDEX] == null else a[Mesh.ARRAY_INDEX], Transform3D.IDENTITY)
	# plain: the walls as sheets
	var mb := MeshBuilder.new()
	for w in [[edge, -1.0, q], [west, q - 0.3, l + parapet], [east, q, l + parapet], [out, 3.4, l + parapet], [PackedVector2Array([c[1], c[2], c[3], c[0], c[1]]), 3.8, ch + 0.5]]:
		for i in (w[0] as PackedVector2Array).size() - 1:
			var a: Vector2 = w[0][i]
			var b: Vector2 = w[0][i + 1]
			var d := (b - a).normalized()
			mb.quad("p", at(a, w[1]), at(b, w[1]), at(b, w[2]), at(a, w[2]), Vector3(-d.y, 0, d.x), Color(0.58, 0.50, 0.39))
	plain.merge(mb)
	shade.merge(mb)


func _stairs(sw: StoneWall, s: Dictionary, tint: Color, look: Dictionary, key: int) -> void:
	var a := v2(s.from)
	var b := v2(s.to)
	var n := int(s.n)
	var side := (b - a).normalized().orthogonal()
	var rise := (float(s.y1) - float(s.y0)) / n
	for i in n:
		sw.step(a.lerp(b, float(i) / n), side, a.lerp(b, float(i + 1) / n), side, float(s.w) * 0.5, float(s.y0) + rise * (i + 1), rise, tint, look, key + i)


# ------------------------------------------------------------------ props, lines, lamps

func _props(which: String, piece: String) -> void:
	for p in P[which]:
		var pal := HousePlants.colours(hash([p[2], p[4]]))
		var n := PropKit.add(root, str(p[0]), Vector3(p[2], level(p[3]), p[4]), float(p[5]), str(p[1]), pal, float(p[6]))
		if n == null:
			print("NEIGH make: no ", p[0])
			continue
		weld(n, piece)


func _curve(a: Vector3, b: Vector3, sag: float, t: float) -> Vector3:
	return a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)


func _rope(mb: MeshBuilder, a: Vector3, b: Vector3, sag: float, r: float, col: Color) -> void:
	var n := maxi(4, int(a.distance_to(b) / 0.7))
	for i in n:
		var p := _curve(a, b, sag, float(i) / n)
		var q := _curve(a, b, sag, float(i + 1) / n)
		var d := (q - p).normalized()
		var s := d.cross(Vector3.UP).normalized() * r
		var u := s.cross(d).normalized() * r
		for e in 3:
			var x0 := s * cos(e * TAU / 3) + u * sin(e * TAU / 3)
			var x1 := s * cos((e + 1) * TAU / 3) + u * sin((e + 1) * TAU / 3)
			mb.quad("c", p + x0, p + x1, q + x1, q + x0, (x0 + x1).normalized(), col)


var bulbs := PackedVector3Array()

func _lines() -> void:
	var mb := MeshBuilder.new()
	for s in P.strings:
		var a := Vector3(s[0][0], s[0][1], s[0][2])
		var b := Vector3(s[1][0], s[1][1], s[1][2])
		_rope(mb, a, b, float(s[2]), 0.012, Color(0.12, 0.11, 0.10))
		var n := int(a.distance_to(b) / 0.62)
		for i in range(1, n):
			bulbs.append(_curve(a, b, float(s[2]), float(i) / n))
	var g := _part("core", "glow")
	for p in bulbs:                                             # seen from afar: eight little faces
		var o := p - Vector3(0, 0.11, 0)
		var c := [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, 0, -1)]
		var v := PackedVector3Array()
		var nn := PackedVector3Array()
		for e in 4:
			for y in [1.0, -1.0]:
				var t := [Vector3(0, y, 0), c[e], c[(e + 1) % 4]] if y > 0 else [Vector3(0, y, 0), c[(e + 1) % 4], c[e]]
				for q: Vector3 in t:
					v.append(o + q * 0.05)
					nn.append(q)
		_add(g, "glow", v, nn, PackedVector2Array(), PackedColorArray(), PackedInt32Array(range(v.size())), Transform3D.IDENTITY)
	# washing: sheets, shirts and cloths on a line
	var rng := RandomNumberGenerator.new()
	rng.seed = int(P.seed)
	var dye := [Color(0.93, 0.90, 0.84), Color(0.88, 0.86, 0.80), Color(0.55, 0.66, 0.74), Color(0.80, 0.42, 0.34), Color(0.92, 0.84, 0.64), Color(0.93, 0.91, 0.87)]
	for s in P.washing:
		var a := Vector3(s[0][0], s[0][1], s[0][2])
		var b := Vector3(s[1][0], s[1][1], s[1][2])
		_rope(mb, a, b, float(s[2]), 0.008, Color(0.75, 0.70, 0.60))
		var long := a.distance_to(b)
		var u := 0.35
		var way := (b - a) / long
		var out := way.cross(Vector3.UP).normalized()
		while u < long - 0.6:
			var w := minf(rng.randf_range(0.4, 1.15), long - u - 0.25)
			var h := rng.randf_range(0.55, 1.15)
			var col: Color = dye[rng.randi() % dye.size()]
			var nx := 5
			for i in nx:
				for j in 3:
					var c := []
					for e in [[0, 0], [1, 0], [1, 1], [0, 1]]:
						var fx := (i + float(e[0])) / nx
						var fy := (j + float(e[1])) / 3.0
						c.append(_curve(a, b, float(s[2]), (u + w * fx) / long) - Vector3(0, h * fy * (1.0 - 0.05 * sin(fx * PI)), 0) + out * (sin(fx * 9.0 + u * 7.0) * 0.045 * fy + 0.10 * fy * fy * sin(u * 3.0)))
					for sd in [1.0, -1.0]:
						mb.quad("c", c[3], c[2], c[1], c[0], out * sd, col * (0.97 if sd > 0 else 0.9))
			u += w + rng.randf_range(0.06, 0.2)
	for pole in [P.strings[0][1], P.strings[1][1], P.strings[4][1]]:      # (these end on the lamp posts)
		pass
	weld_built(mb, "small", {})


# ------------------------------------------------------------------ the rock

func _rock() -> void:
	var f := FileAccess.open("res://kit/neighbour/rock.bin", FileAccess.READ)
	var nv := f.get_32()
	var nt := f.get_32()
	var a := f.get_buffer(nv * 32).to_float32_array()
	var ix := f.get_buffer(nt * 12).to_int32_array()
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	for i in nv:
		v.append(Vector3(a[i * 8], a[i * 8 + 1], a[i * 8 + 2]))
		n.append(Vector3(a[i * 8 + 3], a[i * 8 + 4], a[i * 8 + 5]))
		c.append(Color(a[i * 8 + 6], a[i * 8 + 7], 0.0))
	_add(_part("rock", "rock"), "own", v, n, PackedVector2Array(), c, ix, Transform3D.IDENTITY)


# ------------------------------------------------------------------ keeping it

func _mesh(piece: String, lods := true, split := 60.0) -> ArrayMesh:
	var im := ImporterMesh.new()
	var line := ""
	for k: String in parts:
		if k.get_slice("|", 0) != piece:
			continue
		var key := k.trim_prefix(piece + "|")
		var q: Dictionary = parts[k]
		if (q.v as PackedVector3Array).is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = q.v
		arr[Mesh.ARRAY_NORMAL] = q.n
		arr[Mesh.ARRAY_COLOR] = q.c
		arr[Mesh.ARRAY_TEX_UV] = q.uv
		arr[Mesh.ARRAY_INDEX] = q.i
		var flags := 0
		if not (q.uv2 as PackedVector2Array).is_empty():
			arr[Mesh.ARRAY_TEX_UV2] = q.uv2
		if not (q.t as PackedFloat32Array).is_empty():
			arr[Mesh.ARRAY_TANGENT] = q.t
		if not (q.c0 as PackedFloat32Array).is_empty():
			arr[Mesh.ARRAY_CUSTOM0] = q.c0
			flags |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		if not (q.c1 as PackedFloat32Array).is_empty():
			arr[Mesh.ARRAY_CUSTOM1] = q.c1
			flags |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
		var st := SurfaceTool.new()                             # each point once
		st.create_from_arrays(arr)
		if key != "glass" and key != "plants":
			st.deindex()
			st.index()
			st.optimize_indices_for_cache()
			arr = st.commit_to_arrays()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, mats.get(key), key, flags)
		line += "  %s %d" % [key.get_slice(" ", 0), (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3]
	if lods:
		im.generate_lods(25.0, split, [])
	print("NEIGH make: ", piece, ":", line)
	return im.get_mesh()


func _stack(which: int) -> Texture2DArray:
	var pics: Array[Image] = []
	for i in range(-1, layers.size()):
		var t: Texture2D = layers[i][which] if i >= 0 else null
		var im: Image
		if t == null:
			im = Image.create(PIC >> which, PIC >> which, false, Image.FORMAT_RGB8)
			im.fill(Color.WHITE if which == 0 else Color(0.5, 0.5, 1.0))
		else:
			im = t.get_image().duplicate()
			if im.is_compressed():
				im.decompress()
			im.convert(Image.FORMAT_RGB8)
			im.resize(PIC >> which, PIC >> which, Image.INTERPOLATE_LANCZOS)              # (the bumps at half the size: they are seldom seen that close)
		im.generate_mipmaps(which == 1)
		im.compress(Image.COMPRESS_S3TC if which == 0 else Image.COMPRESS_BPTC, Image.COMPRESS_SOURCE_SRGB if which == 0 else Image.COMPRESS_SOURCE_GENERIC)
		pics.append(im)
	var a := Texture2DArray.new()
	a.create_from_images(pics)
	return a


func _save() -> void:
	for w in windows:
		var dark := Color(0.20, 0.20, 0.19)
		if w[5] < 0.0:
			plain.quad("p", w[0], w[1], w[2], w[3], w[4], Color(0.20, 0.36, 0.24))
		else:
			plain.quad("p", w[0], w[1], w[2], w[3], w[4], dark, [Vector2(w[5], 0), Vector2(w[5], 0), Vector2(w[5], 0), Vector2(w[5], 0)])
	var s: Dictionary = plain.surf.p
	var c: PackedColorArray = s.c
	for i in c.size():
		var l := c[i].srgb_to_linear()
		c[i] = Color(sqrt(l.r), sqrt(l.g), sqrt(l.b))
	_add(_part("far", "far"), "own", s.v, s.n, s.uv, c, PackedInt32Array(range((s.v as PackedVector3Array).size())), Transform3D.IDENTITY)
	# ... and the rock's own coarsest copy
	var R: Dictionary = parts["rock|rock"]
	var im := ImporterMesh.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = R.v
	arr[Mesh.ARRAY_NORMAL] = R.n
	arr[Mesh.ARRAY_INDEX] = R.i
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr)
	im.generate_lods(60.0, 60.0, [])
	var low := PackedInt32Array(R.i)
	for k in im.get_surface_lod_count(0):
		var t := im.get_surface_lod_indices(0, k)
		if t.size() > 6000:
			low = t
	var rc := PackedColorArray()
	for i in (R.v as PackedVector3Array).size():
		var g: float = (R.n[i] as Vector3).y
		var open_: float = (R.c[i] as Color).r
		var col := Color(0.40, 0.38, 0.34) if g < 0.72 or (R.v[i] as Vector3).y < 3.0 else Color(0.36, 0.32, 0.19)
		if (R.v[i] as Vector3).y < 0.8:
			col = col * 0.6
		col = (col * lerpf(0.45, 1.0, open_)).srgb_to_linear()
		rc.append(Color(sqrt(col.r), sqrt(col.g), sqrt(col.b)))
	_add(_part("far", "far"), "own", R.v, R.n, PackedVector2Array(), rc, low, Transform3D.IDENTITY)
	var sh: Dictionary = shade.surf.p
	_add(_part("shade", "shade"), "own", sh.v, sh.n, sh.uv, sh.c, PackedInt32Array(range((sh.v as PackedVector3Array).size())), Transform3D.IDENTITY)
	_add(_part("shade", "shade"), "own", R.v, R.n, PackedVector2Array(), PackedColorArray(), low, Transform3D.IDENTITY)
	var keep := Resource.new()
	var out := {}
	for p in ["core", "rock", "roof_near", "roof_far", "small", "far", "shade"]:
		out[p] = _mesh(p, p not in ["shade", "roof_far"])
	out["stones"] = stones
	out["pics"] = _stack(0)
	out["bumps"] = _stack(1)
	out["bulbs"] = bulbs
	keep.set_meta("town", out)
	DirAccess.make_dir_recursive_absolute("res://kit/neighbour")
	var err := ResourceSaver.save(keep, OUT, ResourceSaver.FLAG_COMPRESS)
	var n := 0
	for mm: MultiMesh in stones:
		n += mm.instance_count
	print("NEIGH make: saved ", error_string(err), "; ", layers.size(), " pictures, ", n, " stones in ", stones.size(), " shapes, ", bulbs.size(), " bulbs, ", FileAccess.get_file_as_bytes(OUT).size() / 1024, " KB")
	for l in layers:
		print("   ", l[0].resource_path.get_file())
