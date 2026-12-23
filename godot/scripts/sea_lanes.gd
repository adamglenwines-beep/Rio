class_name SeaLanes
extends RefCounted
## K2: sea lanes. Boats that cross the sea (founding boats, route boats, outpost boats, the
## trading ship) follow a course that keeps to water deep enough to sail, round headlands and
## islands, never over land. Rules only: this file draws nothing. It is given the ground's
## height as a function and works on a grid (data/sea_lanes.json); A* finds the way and a
## line-of-sight pass straightens it, the standard method for boats in a game.

static var cfg := {}
static var _h := Callable()            # (x, z) -> ground height; under 0 is sea
static var _rect := Rect2()
static var _nx := 0
static var _nz := 0
static var _ok := PackedByteArray()    # 1 = can be sailed
static var _paths := {}
static var _rows := PackedInt32Array() # D3: rows of sailable squares side by side: the number of the first of each, in order
static var _sea := PackedInt32Array()  # ... and which water each belongs to: a boat gets from one to the other when it is the same
static var _blocked := {}              # plan H1: squares under a pier (their number in _ok): boats steer round                # "a|b" -> PackedVector2Array


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/sea_lanes.json"))


## Set the sea up: `height` is the ground's height function, `rect` the part of the world
## that holds every island (the margin is added here). The grid is built on first use.
static func setup(height: Callable, rect: Rect2) -> void:
	ready()
	_h = height
	_rect = rect.grow(float(cfg.margin))
	_ok = PackedByteArray()
	_paths = {}
	_rows = PackedInt32Array()


## A3 (v1.342): a new game: the water is looked at again when the first boat asks (a quay of the old town counted as land).
static func reset() -> void:
	_h = Callable()
	_rect = Rect2()
	_nx = 0
	_nz = 0
	_ok = PackedByteArray()
	_paths = {}
	_rows = PackedInt32Array()
	_sea = PackedInt32Array()
	_blocked = {}


## Plan H1: the outlines boats may not cross (piers, each grown by how far a boat keeps off). Every
## remembered course is forgotten, so the next one asked for steers round them.
static func set_blocks(polys: Array) -> void:
	_blocked = {}
	_paths = {}
	_rows = PackedInt32Array()
	if polys.is_empty() or not is_set():
		return
	if _ok.is_empty():
		_build()
	for poly in polys:
		var pp := PackedVector2Array(poly)
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for q in pp:
			lo = lo.min(q)
			hi = hi.max(q)
		var c0 := _cell(lo)
		var c1 := _cell(hi)
		for j in range(c0.y, c1.y + 1):
			for i in range(c0.x, c1.x + 1):
				if Geometry2D.is_point_in_polygon(_mid(i, j), pp):
					_blocked[j * _nx + i] = true


## D3: what set_blocks() left, to put back after trying other walls (the courses found so far come back with it).
static func kept() -> Array:
	return [_blocked, _paths, _rows, _sea]


static func put_back(k: Array) -> void:
	_blocked = k[0]
	_paths = k[1]
	_rows = k[2]
	_sea = k[3]


## Plan H1: is there any way by sea from a to b (round land and piers)?
static func reaches(a: Vector2, b: Vector2) -> bool:
	if not is_set():
		return true
	if _ok.is_empty():
		_build()
	var sa := _snap(a)
	var sb := _snap(b)
	if sa.x < 0 or sb.x < 0:
		return false
	return sa == sb or _water(sa) == _water(sb)


## D3: which water a sailable square belongs to. Worked out for the whole sea once for each set of walls (some thousandths of a
## second), instead of looking for a course each time (a tenth or more; building a quay asked for some twenty and froze the game).
static func _water(c: Vector2i) -> int:
	if _rows.is_empty():
		var free := _ok.duplicate()
		for shut in _blocked:
			free[shut] = 0
		var ends := PackedInt32Array()
		var same := PackedInt32Array()                          # row -> another row of the same water, or itself
		var k := 0                                               # the row above that may still touch
		for j in _nz:
			var at := j * _nx
			var end := at + _nx
			while true:
				at = free.find(1, at)
				if at < 0 or at >= end:
					break
				var to := free.find(0, at)
				if to < 0 or to > end:
					to = end
				var me := same.size()
				_rows.append(at)
				ends.append(to)
				same.append(me)
				while k < me and _rows[k] + _nx < to:                 # (boats go from square to square by their sides)
					if ends[k] + _nx > at:
						var a := _first(same, k)
						var b := _first(same, me)
						same[maxi(a, b)] = mini(a, b)
					if ends[k] + _nx > to:                               # it goes on over the next one too
						break
					k += 1
				at = to
				if at >= end:
					break
		_sea.resize(same.size())
		for i in same.size():
			_sea[i] = _first(same, i)
	return _sea[_rows.bsearch(c.y * _nx + c.x, false) - 1]


static func _first(same: PackedInt32Array, i: int) -> int:
	while same[i] != i:
		i = same[i]
	return i


static func is_set() -> bool:
	ready()
	return _h.is_valid() and bool(cfg.on)


static func _build() -> void:
	var c := float(cfg.cell)
	_nx = int(ceil(_rect.size.x / c))
	_nz = int(ceil(_rect.size.y / c))
	_ok.resize(_nx * _nz)
	var deep := -float(cfg.depth)
	var k := float(cfg.keep)
	for j in _nz:
		for i in _nx:
			var p := _mid(i, j)
			var good: bool = float(_h.call(p.x, p.y)) < deep
			if good and float(_h.call(p.x, p.y)) > deep - 6.0:    # near the shore: look to the sides as well
				good = float(_h.call(p.x + k, p.y)) < deep and float(_h.call(p.x - k, p.y)) < deep and float(_h.call(p.x, p.y + k)) < deep and float(_h.call(p.x, p.y - k)) < deep
			_ok[j * _nx + i] = 1 if good else 0


static func _mid(i: int, j: int) -> Vector2:
	var c := float(cfg.cell)
	return _rect.position + Vector2((i + 0.5) * c, (j + 0.5) * c)


static func _cell(p: Vector2) -> Vector2i:
	var c := float(cfg.cell)
	return Vector2i(clampi(int(floor((p.x - _rect.position.x) / c)), 0, _nx - 1), clampi(int(floor((p.y - _rect.position.y) / c)), 0, _nz - 1))


static func _free(i: int, j: int) -> bool:
	return i >= 0 and j >= 0 and i < _nx and j < _nz and _ok[j * _nx + i] == 1 and not _blocked.has(j * _nx + i)


## The sailable square nearest `p` (within cfg.snap), or (-1, -1).
static func _snap(p: Vector2) -> Vector2i:
	var c0 := _cell(p)
	if _free(c0.x, c0.y):
		return c0
	var best := Vector2i(-1, -1)
	var bd := INF
	var r := int(ceil(float(cfg.snap) / float(cfg.cell)))
	for dj in range(-r, r + 1):
		for di in range(-r, r + 1):
			if _free(c0.x + di, c0.y + dj):
				var d := _mid(c0.x + di, c0.y + dj).distance_squared_to(p)
				if d < bd:
					bd = d
					best = Vector2i(c0.x + di, c0.y + dj)
	return best


## Can a boat sail straight from a to b? Every square the line passes must be sailable.
static func _clear(a: Vector2, b: Vector2) -> bool:
	var n := int(ceil(a.distance_to(b) / (float(cfg.cell) * 0.4)))
	for s in n + 1:
		var q := a.lerp(b, float(s) / maxf(1.0, n))
		var c := _cell(q)
		if not _free(c.x, c.y):
			return false
	return true


## The course from a to b: a row of points starting at a and ending at b. If the sea is not
## set up, or no way exists, the straight line [a, b].
static func path(a: Vector2, b: Vector2) -> PackedVector2Array:
	if not is_set():
		return PackedVector2Array([a, b])
	var key := "%d,%d|%d,%d" % [int(round(a.x)), int(round(a.y)), int(round(b.x)), int(round(b.y))]
	if _paths.has(key):
		return _paths[key]
	if _ok.is_empty():
		_build()
	var out := PackedVector2Array([a, b])
	var sa := _snap(a)
	var sb := _snap(b)
	if sa.x >= 0 and sb.x >= 0:
		var cells := _astar(sa, sb)
		if not cells.is_empty():
			var pts := PackedVector2Array()
			for c in cells:
				pts.append(_mid(c.x, c.y))
			pts.insert(0, a)
			pts.append(b)
			out = _straighten(pts)                              # a and b included: open water is one straight run
	_paths[key] = out
	return out


static func _astar(sa: Vector2i, sb: Vector2i) -> Array:
	var start := sa.y * _nx + sa.x
	var goal := sb.y * _nx + sb.x
	var g := {start: 0.0}
	var from := {}
	var open := [[0.0, start]]
	var done := {}
	var steps := [[1, 0, 1.0], [-1, 0, 1.0], [0, 1, 1.0], [0, -1, 1.0], [1, 1, 1.41421], [1, -1, 1.41421], [-1, 1, 1.41421], [-1, -1, 1.41421]]
	while not open.is_empty():
		var cur: Array = Households._pop(open)
		var id := int(cur[1])
		if id == goal:
			var cells := []
			while true:
				cells.push_front(Vector2i(id % _nx, id / _nx))
				if not from.has(id):
					break
				id = int(from[id])
			return cells
		if done.has(id):
			continue
		done[id] = true
		var ci := id % _nx
		var cj := id / _nx
		for st in steps:
			var ni: int = ci + int(st[0])
			var nj: int = cj + int(st[1])
			if not _free(ni, nj):
				continue
			if int(st[0]) != 0 and int(st[1]) != 0 and not (_free(ci + int(st[0]), cj) and _free(ci, cj + int(st[1]))):
				continue                                        # no cutting a corner of land
			var nid := nj * _nx + ni
			var ng: float = float(g[id]) + float(st[2])
			if ng < float(g.get(nid, INF)):
				g[nid] = ng
				from[nid] = id
				var dx := absf(ni - sb.x)
				var dz := absf(nj - sb.y)
				Households._push(open, [ng + maxf(dx, dz) + 0.41421 * minf(dx, dz), nid])
	return []


## Drop every point a boat can sail straight past.
static func _straighten(pts: PackedVector2Array) -> PackedVector2Array:
	if pts.size() < 3:
		return pts
	var out := PackedVector2Array([pts[0]])
	var i := 0
	while i < pts.size() - 1:
		var j := pts.size() - 1
		while j > i + 1 and not _clear(pts[i], pts[j]):
			j -= 1
		out.append(pts[j])
		i = j
	return out


static func length(p: PackedVector2Array) -> float:
	var sum := 0.0
	for i in p.size() - 1:
		sum += p[i].distance_to(p[i + 1])
	return sum


## Where a boat is `t` (0 to 1) of the way along a course, and which way it heads:
## {"at": Vector2, "heading": Vector2}. The heading turns smoothly near a corner.
static func along(p: PackedVector2Array, t: float) -> Dictionary:
	if p.size() < 2:
		return {"at": p[0] if p.size() == 1 else Vector2.ZERO, "heading": Vector2(1, 0)}
	var total := length(p)
	var left := clampf(t, 0.0, 1.0) * total
	for i in p.size() - 1:
		var seg := p[i].distance_to(p[i + 1])
		if left <= seg or i == p.size() - 2:
			var u := clampf(left / maxf(0.001, seg), 0.0, 1.0)
			var head := (p[i + 1] - p[i]).normalized()
			var turn := minf(8.0, seg * 0.5)                    # metres over which the bow swings to the next leg
			if i + 2 < p.size() and seg - left < turn:
				head = head.lerp((p[i + 2] - p[i + 1]).normalized(), 0.5 * (1.0 - (seg - left) / turn)).normalized()
			elif i > 0 and left < turn:
				head = head.lerp((p[i] - p[i - 1]).normalized(), 0.5 * (1.0 - left / turn)).normalized()
			return {"at": p[i].lerp(p[i + 1], u), "heading": head}
		left -= seg
	return {"at": p[-1], "heading": (p[-1] - p[-2]).normalized()}


## Does this course pass over land? Looks at the ground every metre. Returns the first spot
## where it is higher than cfg.land_above, or null. (For the tests and the scripted games.)
static func crosses_land(p: PackedVector2Array, skip_ends := 0.0):
	ready()
	if not _h.is_valid():
		return null
	var total := length(p)
	var d := skip_ends
	while d <= total - skip_ends:
		var q: Vector2 = along(p, d / maxf(0.001, total)).at
		if float(_h.call(q.x, q.y)) > float(cfg.land_above):
			return q
		d += 1.0
	return null
