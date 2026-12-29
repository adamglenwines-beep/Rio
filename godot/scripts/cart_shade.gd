class_name CartShade
extends MeshInstance3D
## D1 (v1.194): the ground shaded by the hillside rule while the Cart road tool is picked: green where a cart road may run any way, amber where only across
## the slope, red where not at all. One flat-coloured square every `shade.cell` metres, laid a little over the ground (data/cart_roads.json).
## N20 (27 Dec 2026): over the ground as it is shown now. It is laid in pieces of `shade.piece` cells, and only the pieces are laid again in which something
## was built or taken away since (CartRoads.map notes where). By a terrace or a levelled piazza the squares are half as big, so that its edge is seen.
## Tool stops (29 Dec 2026): picking the tool made one picture last 2.1 s on Adam's PC. The squares of the bare hill are now worked out beside the game (ahead), and what is to be laid is laid over the
## next pictures, `shade.picture_ms` in each, what is nearest to the middle of the picture first. While it grows the rule is asked as ever: it does not need the squares.
## This node itself has no mesh: its children, one for each piece, have.

var _pieces := {}                       # [island, column, row] -> MeshInstance3D
var _drawn := {}                        # the same -> squares drawn green, amber, red
var _mat: StandardMaterial3D
var last_ms := 0.0                      # for the timing notes: how long the last look took
var _left := {}                         # the pieces still to be laid: [island, column, row] -> true
var _doing := {}                        # the one that is being worked out now: its key and rows() so far
var _begun := false

static var _bare := {}                  # [island, column, row] -> the squares of the bare hill, with nothing built on it: rows()
static var _jobs := {}                  # island -> {"id": its task, "out": what it makes}
static var _stop := false               # settle(): break it off
static var _known := {}                 # islands whose bare hill is there


func _init() -> void:
	set_process(false)


static func reset() -> void:
	for i in _jobs:
		WorkerThreadPool.wait_for_task_completion(_jobs[i].id)
	_jobs = {}
	_bare = {}
	_known = {}


## The town goes: see CartRoads.settle.
static func settle() -> void:
	_stop = true
	for i in _jobs:
		WorkerThreadPool.wait_for_task_completion(_jobs[i].id)
	_jobs = {}
	_stop = false


## The squares of the bare hill of every island are worked out beside the game, once its map is there (CartRoads.ahead). False: nothing more to come.
static func ahead() -> bool:
	var more := false
	for i in Island.isles.size():
		if _known.has(i):
			continue
		more = true
		if _jobs.has(i):
			if WorkerThreadPool.is_task_completed(_jobs[i].id):
				WorkerThreadPool.wait_for_task_completion(_jobs[i].id)
				_bare.merge(_jobs[i].out, true)
				_known[i] = true
				_jobs.erase(i)
		elif CartRoads.there(i):
			var n: int = Island.isles[i].n
			var cls: PackedByteArray = CartRoads.hill(i)
			var size := int(CartRoads.cfg.shade.piece)
			var out := {}
			PlotField.bare_height(0, 0)                          # (what it reads from a file is there before the others ask)
			_jobs[i] = {"out": out, "id": WorkerThreadPool.add_task(func() -> void:
				for z in ceili(float(n) / size):
					for x in ceili(float(n) / size):
						if _stop:
							return
						var J := {}
						rows(i, n, cls, Vector2i(x, z), size, [], true, J, 0)
						out[[i, x, z]] = J, false, "cart shade")}
	return more


## What is not laid yet, or not as it is now, is put down to be laid; `whole`: and laid at once.
func lay(whole := false) -> void:
	var t0 := Time.get_ticks_usec()
	var size := int(CartRoads.cfg.shade.piece)
	for i in Island.isles.size():
		var n: int = Island.isles[i].n
		if not _begun:
			for z in ceili(float(n) / size):
				for x in ceili(float(n) / size):
					_left[[i, x, z]] = true
	_begun = true
	if not whole:
		CartRoads.ahead()                                         # (if the tool is picked before it has begun by itself)
	_go_on(0 if whole else t0 + int(float(CartRoads.cfg.shade.picture_ms) * 1000.0))
	last_ms = (Time.get_ticks_usec() - t0) / 1000.0


## The pieces in which something was built or taken away since they were laid.
func _note(_i: int, M: Dictionary, n: int, size: int) -> void:
	for r: Rect2i in M.new:
		for z in range(maxi(0, r.position.y - 1) / size, mini(n - 1, r.end.y + 1) / size + 1):
			for x in range(maxi(0, r.position.x - 1) / size, mini(n - 1, r.end.x + 1) / size + 1):
				_left[[_i, x, z]] = true
				if _doing.get("key") == [_i, x, z]:
					_doing = {}
	M.new = []


func _process(_delta: float) -> void:
	if not visible:                                            # (the tool was put away: the rest waits until it is wanted again)
		set_process(false)
		return
	_go_on(Time.get_ticks_usec() + int(float(CartRoads.cfg.shade.picture_ms) * 1000.0))


## Pieces are laid until `until` (0: all of them), those nearest to the middle of the picture first.
func _go_on(until: int) -> void:
	var size := int(CartRoads.cfg.shade.piece)
	for i in Island.isles.size():
		if until > 0:
			if not CartRoads.there(i):                             # (its map comes in a moment)
				continue
			if CartRoads.catch_up(i, until):
				set_process(true)
				return
		_note(i, CartRoads.map(i), Island.isles[i].n, size)
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var mid := Vector2.ZERO
	if cam != null:
		var d := -cam.global_basis.z
		var p := cam.global_position + d * (cam.global_position.y / maxf(-d.y, 0.05))
		mid = Vector2(p.x, p.z)
	while not _left.is_empty():
		if _doing.is_empty():
			var best = null
			var near := INF
			for k: Array in _left:
				if until > 0 and not CartRoads.there(k[0]):
					continue
				var d := CartRoads.spot(k[0], k[2] * size + size / 2, k[1] * size + size / 2).distance_squared_to(mid)
				if d < near:
					near = d
					best = k
			if best == null:                                       # (their maps are still being worked out)
				break
			_doing = {"key": best, "J": {}}
		if not _piece(_doing.key, size, _doing.J, until):
			break
		_left.erase(_doing.key)
		_doing = {}
		if until > 0 and Time.get_ticks_usec() >= until:
			break
	set_process(not _left.is_empty())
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


## One piece worked out and laid. False: its time is up, it goes on with the same J in the next picture.
func _piece(key: Array, size: int, J: Dictionary, until: int) -> bool:
	var i: int = key[0]
	var q := Vector2i(key[1], key[2])
	var M := CartRoads.map(i)
	var near := []                                             # what is built in this piece
	var here := Rect2i(q * size, Vector2i(size, size))
	var bare := _bare.has(key)
	for r: Rect2i in M.built.values():
		if r.grow(1).intersects(here):
			near.append(r.grow(1))
		bare = bare and not r.grow(8).intersects(here)          # (what is built is felt as far as the ground is smoothed)
	if bare:
		J.merge(_bare[key], true)
	elif not rows(i, M.n, M.cls, q, size, near, false, J, until):
		return false
	_drawn[key] = J.count
	var mi: MeshInstance3D = _pieces.get(key)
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
		_pieces[key] = mi
		add_child(mi)
	if (J.verts as PackedVector3Array).is_empty():
		mi.mesh = null
		return true
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = J.verts
	arr[Mesh.ARRAY_COLOR] = J.colours
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mi.mesh = mesh
	return true


## The squares of one piece, row by row, into J: {"verts", "colours", "count": how many green, amber, red, "row"}. False: `until` came first (0: never), ask again with the same J.
## `bare`: of the hill with nothing built on it; that asks for nothing which anybody writes down, so another processor may do it.
static func rows(i: int, n: int, cls: PackedByteArray, q: Vector2i, size: int, near: Array, bare: bool, J: Dictionary, until: int) -> bool:
	var Z: Dictionary = CartRoads.cfg.shade
	var cols := [Color(), Color(Z.green[0], Z.green[1], Z.green[2], Z.green[3]), Color(Z.amber[0], Z.amber[1], Z.amber[2], Z.amber[3]), Color(Z.red[0], Z.red[1], Z.red[2], Z.red[3])]
	var stride := maxi(1, int(Z.cell))
	var lift := float(Z.lift)
	var cl := float(Island.isles[i].cell)
	if J.is_empty():
		J.merge({"verts": PackedVector3Array(), "colours": PackedColorArray(), "count": [0, 0, 0], "row": q.y * size})
	var verts: PackedVector3Array = J.verts
	var colours: PackedColorArray = J.colours
	J.verts = PackedVector3Array()                             # (so that they are not copied when they grow)
	J.colours = PackedColorArray()
	var count: Array = J.count
	var row: int = J.row
	var last := mini(n, (q.y + 1) * size)
	while row < last:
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
					var y := PlotField.bare_height(p.x + e.x, p.y + e.y) if bare else PlotField.height(p.x + e.x, p.y + e.y)
					v.append(Vector3(p.x + e.x, maxf(y, 0.0) + lift, p.y + e.y))
				for t in [0, 1, 2, 0, 2, 3]:
					verts.append(v[t])
					colours.append(cols[kind])
				if sub == 0:
					count[kind - 1] += 1
		row += stride
		if until > 0 and row < last and Time.get_ticks_usec() >= until:
			break
	J.verts = verts
	J.colours = colours
	J.row = row
	return row >= last
