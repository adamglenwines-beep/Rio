extends CartLoads
## HC1 (28 Dec 2026): the hand carts of the dockhouse's men, as they are seen: the kit's own hand cart (kit/props/street/handcart.glb), pushed ahead with both hands on its shafts, its wheels turning, and in it
## what the mule carts and boats show of the same goods, smaller. Drawing only; numbers in data/cart_loads.json "hand". MoversView says where each one is (clear, push, done, every frame).

var _body: MultiMeshInstance3D = null
var _wheels: MultiMeshInstance3D = null
var _at := []                          # this frame: the place of each cart, and of its wheels
var _turned := []


## Both hands of whoever pushes it are at `grip`; `where` = where he stands and which way he goes; metres = how far he has walked.
func push(where: Transform3D, grip: Vector3, metres: float, goods: Array, n: int, room: int) -> void:
	if _body == null:
		_make_carts()
	var C: Dictionary = cfg.hand
	var tip := asin(clampf((grip.y - float(C.shaft_y)) / float(C.shaft_z), -0.4, 0.4))   # the shafts are lifted to his hands, the bed leans forward as much
	var axle := Vector3(0, float(C.axle_y), grip.z + float(C.shaft_z) * cos(tip))
	var at := where * Transform3D(Basis(Vector3.RIGHT, tip), axle) * Transform3D(Basis(Vector3.UP, PI), Vector3(0, -float(C.axle_y), 0))   # (the model's shafts point the way it is pulled)
	_at.append(at)
	_turned.append(where * Transform3D(Basis(Vector3.RIGHT, fposmod(metres / float(C.axle_y), TAU)), axle))
	if n > 0 and not goods.is_empty():
		var B: Dictionary = cfg.bed
		var k := float(C.half) / float(B.half)
		var in_it := at * Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * k), Vector3(0, float(C.floor) - float(B.floor) * k, float(C.mid) + (float(B.front) + float(B.back)) * 0.5 * k))
		var lev := level(n, int(room * float(C.level_room)), str(goods[0]))
		if goods.size() > 1:
			add_mix(in_it, goods, lev)
		else:
			add(in_it, str(goods[0]), lev)


func clear() -> void:
	super.clear()
	_at.clear()
	_turned.clear()


func done() -> void:
	super.done()
	if _body == null or _at.is_empty() and not _body.visible:
		return
	for q in [[_body, _at], [_wheels, _turned]]:
		var mm: MultiMesh = q[0].multimesh
		if mm.instance_count < q[1].size():
			mm.instance_count = q[1].size() + 4
		for i in q[1].size():
			mm.set_instance_transform(i, q[1][i])
		mm.visible_instance_count = q[1].size()
		q[0].visible = not q[1].is_empty()


## The kit's cart in two pieces: its body, and its wheels about their axle.
func _make_carts() -> void:
	var hold := Node3D.new()
	add_child(hold)
	PropKit.add(hold, "handcart", Vector3.ZERO, 0.0, "Empty")
	var body := ArrayMesh.new()
	var wheels := ArrayMesh.new()
	var axle := Vector3(0, float(cfg.hand.axle_y), 0)
	for mi: MeshInstance3D in hold.find_children("*", "MeshInstance3D", true, false):
		if mi.layers == SunReach.SHEET:
			continue
		var sit := hold.global_transform.affine_inverse() * mi.global_transform
		for s in mi.mesh.get_surface_count():
			var a: Array = mi.mesh.surface_get_arrays(s)
			var P: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var N: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			for i in P.size():
				P[i] = sit * P[i]
				N[i] = sit.basis * N[i]
			a[Mesh.ARRAY_VERTEX] = P
			a[Mesh.ARRAY_NORMAL] = N
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(P.size()))
			var parts := [[], []]
			for t in range(0, idx.size(), 3):
				var turns := 1
				for c in 3:                                          # (a wheel: what lies outside the bed and within its rim)
					var p := P[idx[t + c]] - axle
					if absf(p.x) < float(cfg.hand.wheel_x) or Vector2(p.y, p.z).length() > float(cfg.hand.axle_y) + 0.01:
						turns = 0
				for c in 3:
					parts[turns].append(idx[t + c])
			for turns in 2:
				if parts[turns].is_empty():
					continue
				var mine: Array = a.duplicate()
				if turns == 1:
					for i in P.size():
						P[i] -= axle
					mine[Mesh.ARRAY_VERTEX] = P
				mine[Mesh.ARRAY_INDEX] = PackedInt32Array(parts[turns])
				var into: ArrayMesh = wheels if turns == 1 else body
				into.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mine)
				into.surface_set_material(into.get_surface_count() - 1, mi.get_active_material(s))
	remove_child(hold)
	hold.free()
	_body = _drawn(body, Transform3D.IDENTITY).mi
	_wheels = _drawn(wheels, Transform3D.IDENTITY).mi
	_body.visible = false
	_wheels.visible = false
