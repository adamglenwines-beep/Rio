class_name CartShade
extends MeshInstance3D
## D1 (v1.194): the ground shaded by the hillside rule while the Cart road tool is picked: green where a cart road may run any way, amber where only across
## the slope, red where not at all. One flat-coloured square every `shade.cell` metres, laid a little over the ground (data/cart_roads.json).
## N20 (27 Dec 2026): over the ground as it is shown now. It is laid in pieces of `shade.piece` cells, and only the pieces are laid again in which something
## was built or taken away since (CartRoads.map notes where). By a terrace or a levelled piazza the squares are half as big, so that its edge is seen.
## This node itself has no mesh: its children, one for each piece, have.

var _pieces := {}                       # [island, column, row] -> MeshInstance3D
var _drawn := {}                        # the same -> squares drawn green, amber, red
var _mat: StandardMaterial3D
var last_ms := 0.0                      # for the timing notes: how long the last look took


## What is not laid yet, or not as it is now.
func lay() -> void:
	var t0 := Time.get_ticks_usec()
	var size := int(CartRoads.cfg.shade.piece)
	for i in Island.isles.size():
		var M := CartRoads.map(i)
		var n: int = M.n
		var again := {}
		if not _pieces.has([i, 0, 0]):
			for z in ceili(float(n) / size):
				for x in ceili(float(n) / size):
					again[Vector2i(x, z)] = true
		for r: Rect2i in M.new:
			for z in range(maxi(0, r.position.y - 1) / size, mini(n - 1, r.end.y + 1) / size + 1):
				for x in range(maxi(0, r.position.x - 1) / size, mini(n - 1, r.end.x + 1) / size + 1):
					again[Vector2i(x, z)] = true
		M.new = []
		for q: Vector2i in again:
			_piece(i, M, q, size)
	var squares := 0
	var drawn := {}
	for isle in Island.isles:
		drawn[str(isle.name)] = [0, 0, 0]
	for k in _drawn:
		for c in 3:
			drawn[str(Island.isles[k[0]].name)][c] += _drawn[k][c]
			squares += _drawn[k][c]
	set_meta("squares", squares)                             # (for the tests)
	set_meta("drawn", drawn)
	last_ms = (Time.get_ticks_usec() - t0) / 1000.0


func _piece(i: int, M: Dictionary, q: Vector2i, size: int) -> void:
	var Z: Dictionary = CartRoads.cfg.shade
	var cols := [Color(), Color(Z.green[0], Z.green[1], Z.green[2], Z.green[3]), Color(Z.amber[0], Z.amber[1], Z.amber[2], Z.amber[3]), Color(Z.red[0], Z.red[1], Z.red[2], Z.red[3])]
	var stride := maxi(1, int(Z.cell))
	var lift := float(Z.lift)
	var n: int = M.n
	var cls: PackedByteArray = M.cls
	var cl := float(Island.isles[i].cell)
	var near := []                                             # what is built in this piece
	for r: Rect2i in M.built.values():
		if r.grow(1).intersects(Rect2i(q * size, Vector2i(size, size))):
			near.append(r.grow(1))
	var verts := PackedVector3Array()
	var colours := PackedColorArray()
	var count := [0, 0, 0]
	for row in range(q.y * size, mini(n, (q.y + 1) * size), stride):
		for c in range(q.x * size, mini(n, (q.x + 1) * size), stride):
			var fine: bool = stride > 1 and near.any(func(r: Rect2i) -> bool: return r.has_point(Vector2i(c, row)))
			for sub in (stride * stride if fine else 1):
				var r_ := mini(row + sub / stride, n - 1) if fine else row
				var c_ := mini(c + sub % stride, n - 1) if fine else c
				var kind := int(cls[r_ * n + c_])
				if kind == 0:
					continue
				var half := (1.0 if fine else float(stride)) * cl * 0.5
				var p := CartRoads.spot(i, r_, c_) - (Vector2(0.5, 0.5) * (stride - 1) * cl if fine else Vector2.ZERO)      # (together they cover what the big one would)
				var v := []
				for e in [Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)]:
					v.append(Vector3(p.x + e.x, maxf(PlotField.height(p.x + e.x, p.y + e.y), 0.0) + lift, p.y + e.y))
				for t in [0, 1, 2, 0, 2, 3]:
					verts.append(v[t])
					colours.append(cols[kind])
				if sub == 0:
					count[kind - 1] += 1
	_drawn[[i, q.x, q.y]] = count
	var mi: MeshInstance3D = _pieces.get([i, q.x, q.y])
	if mi == null:
		if _mat == null:
			_mat = StandardMaterial3D.new()
			_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_mat.vertex_color_use_as_albedo = true
			_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi = MeshInstance3D.new()
		mi.material_override = _mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_pieces[[i, q.x, q.y]] = mi
		add_child(mi)
	if verts.is_empty():
		mi.mesh = null
		return
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_COLOR] = colours
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mi.mesh = mesh
