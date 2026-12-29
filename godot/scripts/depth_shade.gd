extends RefCounted
## H2: the water round a town shaded by how deep it is, while the Pier tool is in hand (harbour.json berths.shade): where only a gozzo can lie, where a tartana can, where any boat can.
## Tool stops (29 Dec 2026): some 78,000 spots are asked how deep they are, which took 0.3 s and more in the click. Now another processor does it: in a quiet moment before the tool is taken (Ahead), or else the shading comes a
## moment after the tool. The sea's ground never changes; only what the player has levelled at the shore is looked at anew (_fixed).

var _base := {}                          # what is worked out: "key", "mid", "bands" (a byte for each spot: 0 gozzo, 1 tartana, 2 any boat, 255 nothing), "verts", "colours", "drawn"
var _job := {}                           # the same, being worked out on another processor, with its number in the pool
var _fix_for := 0                        # what the player had levelled when _fix was made
var _fix := {}                           # spot -> its band as it is now
var _shown := ""                         # what the mesh is made from


static func Z() -> Dictionary:
	return PlotField.harbour_cfg().berths.shade


static func _nn() -> int:
	return int(float(Z().get("around", 280.0)) * 2.0 / float(Z().cell))


static func _key(mid: Vector2) -> String:
	return "%s|%s|%s" % [str(mid.snapped(Vector2(8, 8))), str(Z()), str(PlotField.hill)]


## Is the water round this spot worked out? If not, it is begun. `wait`: it has to be there at once.
func there(mid: Vector2, wait := false) -> bool:
	Routes.ready()
	var key := _key(mid)
	while _base.get("key", "") != key:
		if _job.is_empty():
			var B := {"key": key, "mid": mid, "cell": float(Z().cell), "half": float(Z().get("around", 280.0)), "lift": float(Z().lift), "nn": _nn(), "hill": PlotField.hill,
				"least": float(PlotField.harbour_cfg().berths.least_depth), "out": float(Z().out_to), "needs": [Routes.depth_need("tartana"), Routes.depth_need("leudo")], "cols": _colours()}
			PlotField.bare_height(mid.x, mid.y)                 # (what it reads from files is read before)
			_job = {"B": B, "id": WorkerThreadPool.add_task(_work_out.bind(B), false, "depth of the water")}
		if not wait and not WorkerThreadPool.is_task_completed(_job.id):
			return false
		WorkerThreadPool.wait_for_task_completion(_job.id)
		_base = _job.B
		_job = {}
		_fix_for = 0
		_fix = {}
	return true


## The town goes (Ahead): what is still being worked out is broken off.
func settle() -> void:
	if not _job.is_empty():
		_job.B["stop"] = true
		WorkerThreadPool.wait_for_task_completion(_job.id)
		_job = {}


static func _colours() -> Array:
	return ["gozzo", "tartana", "any"].map(func(k: String) -> Color: return Color(Z()[k][0], Z()[k][1], Z()[k][2], Z()[k][3]))


static func _band(B: Dictionary, deep: float) -> int:
	return 255 if deep < B.least or deep > B.out else 0 if deep < B.needs[0] else 1 if deep < B.needs[1] else 2


static func _spot(B: Dictionary, i: int, j: int) -> Vector2:
	return (B.mid as Vector2) + Vector2((i + 0.5) * float(B.cell) - float(B.half), (j + 0.5) * float(B.cell) - float(B.half))


## On another processor: only sums over the island's own ground, nothing is written down anywhere else.
static func _work_out(B: Dictionary) -> void:
	var nn: int = B.nn
	var bands := PackedByteArray()
	bands.resize(nn * nn)
	bands.fill(255)
	if B.hill:
		for j in nn:
			if B.has("stop"):
				return
			for i in nn:
				var q := _spot(B, i, j)
				bands[j * nn + i] = _band(B, -PlotField.bare_height(q.x, q.y))
	B.bands = bands
	_lay(B, bands)


## The squares of the shading, from the bands.
static func _lay(B: Dictionary, bands: PackedByteArray) -> void:
	var nn: int = B.nn
	var hc: float = B.cell * 0.5
	var lift: float = B.lift
	var verts := PackedVector3Array()
	var colours := PackedColorArray()
	var drawn := [0, 0, 0]
	for j in nn:
		for i in nn:
			var band := bands[j * nn + i]
			if band == 255:
				continue
			drawn[band] += 1
			var q := _spot(B, i, j)
			var v := [Vector3(q.x - hc, lift, q.y - hc), Vector3(q.x + hc, lift, q.y - hc), Vector3(q.x + hc, lift, q.y + hc), Vector3(q.x - hc, lift, q.y + hc)]
			for t in [0, 1, 2, 0, 2, 3]:
				verts.append(v[t])
				colours.append(B.cols[band])
	B.verts = verts
	B.colours = colours
	B.drawn = drawn


## Where the player has levelled the ground at the shore (a piazza, a house's own ground), a spot that was water may be none now. Looked at again only when something was levelled.
func _look_fixed() -> void:
	var made: int = hash([Levelling.turn, Levelling.pads.size(), Levelling.stands.size()])
	if made == _fix_for:
		return
	_fix_for = made
	_fix = {}
	var nn: int = _base.nn
	var from: Vector2 = (_base.mid as Vector2) - Vector2(_base.half, _base.half)
	for p in Levelling.pads + Levelling.stands:
		var r := float(p.r)
		var a := (((p.at as Vector2) - Vector2(r, r) - from) / float(_base.cell)).floor()
		var b := (((p.at as Vector2) + Vector2(r, r) - from) / float(_base.cell)).ceil()
		for j in range(maxi(0, int(a.y)), mini(nn, int(b.y))):
			for i in range(maxi(0, int(a.x)), mini(nn, int(b.x))):
				var was: int = _base.bands[j * nn + i]
				if was == 255:
					continue
				var q := _spot(_base, i, j)
				var now := _band(_base, -PlotField.height(q.x, q.y))
				if now != was:
					_fix[j * nn + i] = now


## The mesh, when there is a newer one than the last that was given; else null.
func mesh() -> ArrayMesh:
	_look_fixed()
	var key := "%s|%d" % [_base.key, hash(_fix)]
	if key == _shown:
		return null
	_shown = key
	var B := _base
	if not _fix.is_empty():
		B = _base.duplicate()
		var bands: PackedByteArray = (_base.bands as PackedByteArray).duplicate()
		for k in _fix:
			bands[k] = _fix[k]
		_lay(B, bands)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = B.verts
	arr[Mesh.ARRAY_COLOR] = B.colours
	var out := ArrayMesh.new()
	if not (B.verts as PackedVector3Array).is_empty():
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	out.set_meta("drawn", B.drawn)
	return out


func forget() -> void:
	_shown = ""
