extends RefCounted
## KA3 (27 Dec 2026): the hill is not drawn where lanes, pavings, steps and the banks beside them lie lower than it (PlotField.cut). Where a floor stops short of the edge of such a cut one
## looked in under the ground: a dark blue hole. So every cut is closed: a face of earth goes down from the ground's edge all round it, and along that edge earth lies a little under the
## floors. Drawing only. Used by preload, without a class_name.
##
## Asked by PlotField each time the cut is worked out: first each thing that cuts says which squares and how high its floor lies there (say()), then draw() makes what is new.

const DEEP := 0.2                          # so far under a floor the earth lies
const OUT := 0.22                          # the face stands this far under the ground's edge: behind the stones of a wall that stands there, and no gap shows
const LAP := 0.14                          # and each piece goes on so far to both sides, for the corners
const TILE := 160                          # squares of the cut map (40 m): one mesh for each such piece of land
const ROUND := 2                           # and so many squares round it that it goes by

var root := Node3D.new()
var made := 0                              # meshes made the last time (for checks)
var _kept := {}                            # what cuts, as one number -> [its outermost squares, how high its floor lies at each]
var _now := {}
var _said := {}                            # O4: the same, of a cut that is not in place yet
var _key := 0
var _tiles := {}                           # O4: piece of land -> [what it is made from, as one number, its mesh or null, the node that shows it]
var _next := {}                            # O4: what they will be when the cut is put in place
var _next_key := 0


func _init() -> void:
	root.name = "CutFaces"


func begin() -> void:
	_now = {}


func has(key: int) -> bool:
	if _kept.has(key) or _said.has(key):
		_now[key] = _kept.get(key, _said.get(key))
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
	_said[key] = _now[key]


## All is made afresh next time.
func forget() -> void:
	_key = 0
	_next = {}
	for t in _tiles:
		_tiles[t][0] = 0


## Close all cuts. map = PlotField.cut, land(Vector2) = how high the ground is drawn; ground = goes up when the player's walls have changed the ground nearby.
## O4 (28 Dec 2026): only the pieces of land are made where something is another than before, a little in each picture (scripts/pace.gd), and put() puts them
## in place. (It made the whole map anew for one house: 0.6 s in a grown town.) False: given up half-way.
func make(map: PackedByteArray, wide: int, land: Callable, ground: int, pace, me: int) -> bool:
	var keys := _now.keys()
	keys.sort()
	_next_key = hash([keys, PlotField.maps_rect(), wide, ground]) if not keys.is_empty() else 1      # (nothing is cut: a new game is as clean as the first)
	if _next_key == _key:
		_next = _tiles
		return true
	var before := _next                                         # (made for a cut that was given up)
	_next = {}
	made = 0
	var low := {}                                               # each outermost square -> the lowest floor over it
	var by := {}                                                # piece of land -> its squares
	for k in _now:
		if pace.over() and await pace.gone("cut", me):
			return false
		var R: PackedInt32Array = _now[k][0]
		var Y: PackedFloat32Array = _now[k][1]
		for i in R.size():
			var c := R[i]
			if low.has(c):
				low[c] = minf(low[c], Y[i])
			else:
				low[c] = Y[i]
				by.get_or_add(Vector2i((c % wide) / TILE, c / wide / TILE), PackedInt32Array()).append(c)
	var high := map.size() / wide
	for t: Vector2i in by:
		if pace.over() and await pace.gone("cut", me):
			return false
		var cells: PackedInt32Array = by[t]
		cells.sort()                                            # (so that a piece is the same whatever was laid first)
		var rows := PackedByteArray()
		var x0 := maxi(0, t.x * TILE - ROUND)
		var x1 := mini(wide, (t.x + 1) * TILE + ROUND)
		for y in range(maxi(0, t.y * TILE - ROUND), mini(high, (t.y + 1) * TILE + ROUND)):
			rows.append_array(map.slice(y * wide + x0, y * wide + x1))
		var lows := PackedFloat32Array()                         # (and of the squares right beside it that lie in the next piece)
		for c in cells:
			lows.append(low[c])
			var ix := c % wide % TILE
			var iy := c / wide % TILE
			if ix == 0 or iy == 0 or ix == TILE - 1 or iy == TILE - 1:
				for d: int in [-wide - 1, -wide, -wide + 1, -1, 1, wide - 1, wide, wide + 1]:
					lows.append(low.get(c + d, -1000.0))
		var key := hash([rows, cells, lows, PlotField.maps_rect(), wide, ground])
		if _tiles.has(t) and _tiles[t][0] == key:
			_next[t] = _tiles[t]
			continue
		if before.has(t) and before[t][0] == key:
			_next[t] = before[t]
			continue
		var mesh = await _piece(t, cells, low, map, wide, land, pace, me)
		if mesh is bool:                                        # (given up)
			return false
		made += 1
		_next[t] = [key, mesh, null]
	return true


## O4: the cut is in place: its faces with it. mat = the ground's own material.
func put(mat: Material) -> void:
	for t in _tiles:
		if _tiles[t][2] != null and not (_next.has(t) and is_same(_next[t], _tiles[t])):
			(_tiles[t][2] as Node).queue_free()
	_tiles = _next
	_next = {}
	_key = _next_key
	_kept = _now
	_said = {}
	for t in _tiles:
		if _tiles[t][1] != null and _tiles[t][2] == null:
			var mi := MeshInstance3D.new()
			mi.name = "CutFace"
			mi.mesh = _tiles[t][1]
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mi)
			_tiles[t][2] = mi


## One piece of land: its faces and beds as a mesh, null where there are none; true: given up half-way.
func _piece(t: Vector2i, cells: PackedInt32Array, low: Dictionary, map: PackedByteArray, wide: int, land: Callable, pace, me: int):
	var mr := PlotField.maps_rect()
	var size := PlotField.CUT_CELL
	var T := [PackedVector3Array(), PackedVector3Array()]
	var done := {}
	var corner := {}                                           # (the drawn ground at a spot, asked once)
	for c in cells:
		if map[c] == 0:
			continue
		if pace.over() and await pace.gone("cut", me):
			return true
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
			var first := -1                                       # (between two pieces of land: it belongs to that of the first of the four that is cut)
			for k: int in [q, q + 1, q + wide, q + wide + 1]:
				if map[k] > 0:
					y = minf(y, low.get(k, INF))
					if first < 0 and low.has(k):
						first = k
			if is_inf(y) or Vector2i((first % wide) / TILE, first / wide / TILE) != t:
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
				_face(T, corner, s[0], s[1], to.normalized(), y - DEEP, mr, size, land)
		for dx: int in [-1, 0, 1]:
			for dz: int in [-wide, 0, wide]:
				edge = edge or map[c + dx + dz] == 0
		if edge:
			var at := Vector2(c % wide, c / wide)
			_bed(T, at, low[c] - DEEP, mr, size)
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:      # (up to the face)
				if map[c + d.x + d.y * wide] == 0 and float(land.call(_spot(mr.position + (at + Vector2(d) + Vector2(0.5, 0.5)) * size))) > low[c]:
					_bed(T, at + Vector2(d), low[c] - DEEP, mr, size)
	var n: int = (T[0] as PackedVector3Array).size()
	if n == 0:
		return null
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = T[0]
	arr[Mesh.ARRAY_NORMAL] = T[1]
	var uv := PackedVector2Array()
	uv.resize(n)
	uv.fill(Vector2(0, 2))                                       # (no gravel, not cut away itself, and no streaks: shaders/field.gdshader, on_bank)
	var col := PackedColorArray()
	col.resize(n)
	col.fill(Color(0, 0, 1, 1))
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = col
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


## Where a spot of the map is in the world.
static func _spot(q: Vector2) -> Vector2:
	return Island.from_map(q) if PlotField.land == "island" and Island.isles.size() > 1 else q


func _land(corner: Dictionary, s: Vector2, mr: Rect2, size: float, land: Callable) -> Array:
	if not corner.has(s):
		var p := _spot(mr.position + s * size)
		corner[s] = [p, float(land.call(p))]
	return corner[s]


## A face of earth from the ground's edge down to y. out = the way to the ground.
func _face(T: Array, corner: Dictionary, a: Vector2, b: Vector2, out: Vector2, y: float, mr: Rect2, size: float, land: Callable) -> void:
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
	_quad(T, pa, pb, Vector3(pb.x, minf(y, pb.y - 0.05), pb.z), Vector3(pa.x, minf(y, pa.y - 0.05), pa.z), Vector3(-out.x, 0.35, -out.y).normalized())


## Earth under the floor on one square.
func _bed(T: Array, s: Vector2, y: float, mr: Rect2, size: float) -> void:
	var P := []
	for e: Vector2 in [Vector2(-0.1, -0.1), Vector2(1.1, -0.1), Vector2(1.1, 1.1), Vector2(-0.1, 1.1)]:
		var p := _spot(mr.position + (s + e) * size)
		P.append(Vector3(p.x, y, p.y))
	_quad(T, P[0], P[1], P[2], P[3], Vector3.UP)


static func _quad(T: Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	var v: PackedVector3Array = T[0]
	v.append_array(PackedVector3Array([a, b, c, a, c, d] if (b - a).cross(c - a).dot(n) < 0.0 else [a, c, b, a, d, c]))      # front towards n
	T[0] = v
	var nr: PackedVector3Array = T[1]
	for i in 6:
		nr.append(n)
	T[1] = nr
