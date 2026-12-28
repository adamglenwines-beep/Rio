extends RefCounted
## KA3 (27 Dec 2026): the hill is not drawn where lanes, pavings, steps and the banks beside them lie lower than it (PlotField.cut). Where a floor stops short of the edge of such a cut one
## looked in under the ground: a dark blue hole. So every cut is closed: a face of earth goes down from the ground's edge all round it, and along that edge earth lies a little under the
## floors. Drawing only. Used by preload, without a class_name.
##
## Asked by PlotField each time the cut is worked out: first each thing that cuts says which squares and how high its floor lies there (say()), then draw() makes what is new.

const DEEP := 0.2                          # so far under a floor the earth lies
const OUT := 0.22                          # the face stands this far under the ground's edge: behind the stones of a wall that stands there, and no gap shows
const LAP := 0.14                          # and each piece goes on so far to both sides, for the corners
const TILE := 40.0                         # metres: one mesh for each such square of land

var root := Node3D.new()
var made := 0                              # meshes made the last time (for checks)
var _kept := {}                            # what cuts, as one number -> [its outermost squares, how high its floor lies at each]
var _now := {}
var _key := 0


func _init() -> void:
	root.name = "CutFaces"


func begin() -> void:
	_now = {}


func has(key: int) -> bool:
	if _kept.has(key):
		_now[key] = _kept[key]
	return _now.has(key)


## One thing that cuts: its squares of the cut map, and how high its floor lies at each (one number: everywhere). wide = squares side by side in the map.
func say(key: int, cells: PackedInt32Array, ys, wide: int) -> void:
	var own := {}
	for c in cells:
		own[c] = true
	var rim := PackedInt32Array()
	var at := PackedFloat32Array()
	for i in cells.size():
		var c := cells[i]
		if own.has(c - 1) and own.has(c + 1) and own.has(c - wide) and own.has(c + wide) and own.has(c - wide - 1) and own.has(c - wide + 1) and own.has(c + wide - 1) and own.has(c + wide + 1):
			continue
		rim.append(c)
		at.append(ys if ys is float else ys[i])
	_now[key] = [rim, at]


## Close all cuts. map = PlotField.cut, land(Vector2) = how high the ground is drawn; mat = the ground's own material.
func draw(map: PackedByteArray, wide: int, land: Callable, mat: Material) -> void:
	_kept = _now
	var keys := _kept.keys()
	keys.sort()
	var key := hash([keys, PlotField.maps_rect(), wide])
	if key == _key:
		return
	_key = key
	made = 0
	for c in root.get_children():
		c.queue_free()
	var low := {}                                               # each outermost square -> the lowest floor over it
	for k in _kept:
		var R: PackedInt32Array = _kept[k][0]
		var Y: PackedFloat32Array = _kept[k][1]
		for i in R.size():
			low[R[i]] = minf(low.get(R[i], INF), Y[i])
	var mr := PlotField.maps_rect()
	var size := PlotField.CUT_CELL
	var tiles := {}
	var done := {}
	var corner := {}                                           # (the drawn ground at a spot, asked once)
	for c: int in low:
		if map[c] == 0:
			continue
		var edge := false
		for q: int in [c - wide - 1, c - wide, c - 1, c]:          # the four squares of middles it is a corner of
			if q < 0 or done.has(q):
				continue
			done[q] = true
			var a := map[q] > 0
			var b := map[q + 1] > 0
			var d := map[q + wide] > 0
			var e := map[q + wide + 1] > 0
			var n := int(a) + int(b) + int(d) + int(e)
			if n == 4 or n == 0:
				continue
			var y := INF
			for k: int in [q, q + 1, q + wide, q + wide + 1]:
				if map[k] > 0:
					y = minf(y, low.get(k, INF))
			if is_inf(y):
				continue
			var o := Vector2(q % wide + 0.5, q / wide + 0.5)        # (in squares; the ground is cut along the line half way between two middles)
			var up := o + Vector2(0.5, 0)
			var down := o + Vector2(0.5, 1)
			var left := o + Vector2(0, 0.5)
			var right := o + Vector2(1, 0.5)
			var P := []                                             # [from, to, towards the ground]
			match int(a) + 2 * int(b) + 4 * int(d) + 8 * int(e):
				1, 14:
					P = [[up, left, Vector2(1, 1)]]
				2, 13:
					P = [[up, right, Vector2(-1, 1)]]
				4, 11:
					P = [[left, down, Vector2(1, -1)]]
				8, 7:
					P = [[down, right, Vector2(-1, -1)]]
				3, 12:
					P = [[left, right, Vector2(0, 1)]]
				5, 10:
					P = [[up, down, Vector2(1, 0)]]
				6, 9:
					P = [[up, left, Vector2(1, 1)], [down, right, Vector2(-1, -1)]]
			for s: Array in P:
				var to: Vector2 = s[2]
				var mid: Vector2 = ((s[0] as Vector2) + s[1]) * 0.5 + to * 0.3 - o
				var k := q + (1 if mid.x > 0.5 else 0) + (wide if mid.y > 0.5 else 0)
				if map[k] > 0:                                       # (the ground lies on the other side)
					to = -to
				_face(tiles, corner, s[0], s[1], to.normalized(), y - DEEP, mr, size, land)
		for dx: int in [-1, 0, 1]:
			for dz: int in [-wide, 0, wide]:
				edge = edge or map[c + dx + dz] == 0
		if edge:
			var at := Vector2(c % wide, c / wide)
			_bed(tiles, at, low[c] - DEEP, mr, size)
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:      # (up to the face)
				if map[c + d.x + d.y * wide] == 0 and float(land.call(_spot(mr.position + (at + Vector2(d) + Vector2(0.5, 0.5)) * size))) > low[c]:
					_bed(tiles, at + Vector2(d), low[c] - DEEP, mr, size)
	for t in tiles:
		var A: Array = tiles[t]
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = A[0]
		arr[Mesh.ARRAY_NORMAL] = A[1]
		var n: int = (A[0] as PackedVector3Array).size()
		var uv := PackedVector2Array()
		uv.resize(n)
		uv.fill(Vector2(0, 2))                                   # (no gravel, not cut away itself, and no streaks: shaders/field.gdshader, on_bank)
		var col := PackedColorArray()
		col.resize(n)
		col.fill(Color(0, 0, 1, 1))
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_COLOR] = col
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mi := MeshInstance3D.new()
		mi.name = "CutFace"
		mi.mesh = mesh
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		made += 1


## Where a spot of the map is in the world.
static func _spot(q: Vector2) -> Vector2:
	return Island.from_map(q) if PlotField.land == "island" and Island.isles.size() > 1 else q


func _tile(tiles: Dictionary, p: Vector2) -> Array:
	return tiles.get_or_add(Vector2i(floori(p.x / TILE), floori(p.y / TILE)), [PackedVector3Array(), PackedVector3Array()])


func _land(corner: Dictionary, s: Vector2, mr: Rect2, size: float, land: Callable) -> Array:
	if not corner.has(s):
		var p := _spot(mr.position + s * size)
		corner[s] = [p, float(land.call(p))]
	return corner[s]


## A face of earth from the ground's edge down to y. out = the way to the ground.
func _face(tiles: Dictionary, corner: Dictionary, a: Vector2, b: Vector2, out: Vector2, y: float, mr: Rect2, size: float, land: Callable) -> void:
	var A := _land(corner, a, mr, size, land)
	var B := _land(corner, b, mr, size, land)
	if maxf(A[1], B[1]) < y + 0.02:
		return
	var o := out * OUT
	var t := (B[0] - A[0] as Vector2).normalized() * LAP
	var qa: Vector2 = A[0] + o - t
	var qb: Vector2 = B[0] + o + t
	var pa := Vector3(qa.x, float(land.call(qa)) - 0.02, qa.y)
	var pb := Vector3(qb.x, float(land.call(qb)) - 0.02, qb.y)
	if maxf(pa.y, pb.y) < y + 0.02:
		return
	var T := _tile(tiles, A[0])
	_quad(T, pa, pb, Vector3(pb.x, minf(y, pb.y - 0.05), pb.z), Vector3(pa.x, minf(y, pa.y - 0.05), pa.z), Vector3(-out.x, 0.35, -out.y).normalized())


## Earth under the floor on one square.
func _bed(tiles: Dictionary, s: Vector2, y: float, mr: Rect2, size: float) -> void:
	var P := []
	for e: Vector2 in [Vector2(-0.1, -0.1), Vector2(1.1, -0.1), Vector2(1.1, 1.1), Vector2(-0.1, 1.1)]:
		var p := _spot(mr.position + (s + e) * size)
		P.append(Vector3(p.x, y, p.y))
	_quad(_tile(tiles, Vector2(P[0].x, P[0].z)), P[0], P[1], P[2], P[3], Vector3.UP)


static func _quad(T: Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	var v: PackedVector3Array = T[0]
	v.append_array(PackedVector3Array([a, b, c, a, c, d] if (b - a).cross(c - a).dot(n) < 0.0 else [a, c, b, a, d, c]))      # front towards n
	T[0] = v
	var nr: PackedVector3Array = T[1]
	for i in 6:
		nr.append(n)
	T[1] = nr
