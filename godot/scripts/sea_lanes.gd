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
	blocks_version += 1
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


static var blocks_version := 0              # goes up when piers or walls change what can be sailed


## EXPLORE1: the same sea as somebody knows it who has not seen all of it: within these boxes the squares that `hidden` says yes to count as open water. What comes back is for path_on and nearest_on.
static func blind(boxes: Array, hidden: Callable) -> Array:
	if not is_set():
		return []
	if _ok.is_empty():
		_build()
	var ok := _ok.duplicate()
	for b: Rect2 in boxes:
		var c0 := _cell(b.position)
		var c1 := _cell(b.end)
		for j in range(c0.y, c1.y + 1):
			for i in range(c0.x, c1.x + 1):
				if ok[j * _nx + i] == 0 and hidden.call(_mid(i, j)):
					ok[j * _nx + i] = 1
	return [ok, {}, PackedInt32Array(), PackedInt32Array()]


## Do this with that sea in place of the real one.
static func _on(sea: Array, what: Callable) -> Variant:
	var was := [_ok, _paths, _rows, _sea]
	_ok = sea[0]
	_paths = sea[1]
	_rows = sea[2]
	_sea = sea[3]
	var out = what.call()
	sea[2] = _rows
	sea[3] = _sea
	_ok = was[0]
	_paths = was[1]
	_rows = was[2]
	_sea = was[3]
	return out


## The course from a to b on that sea; empty: there is none.
static func path_on(sea: Array, a: Vector2, b: Vector2) -> PackedVector2Array:
	if sea.is_empty():
		return PackedVector2Array([a, b])
	return _on(sea, func() -> PackedVector2Array:
		if _clear(a, b):
			return PackedVector2Array([a, b])
		return path(a, b) if reaches(a, b) else PackedVector2Array())


## The water nearest this spot on that sea, no further off than `most`; the spot itself where it is water. INF: none.
static func nearest_on(sea: Array, p: Vector2, most: float) -> Vector2:
	if sea.is_empty():
		return p
	return _on(sea, func() -> Vector2:
		var c := _cell(p)
		if _free(c.x, c.y):
			return p
		c = _snap(p)
		return _mid(c.x, c.y) if c.x >= 0 and _mid(c.x, c.y).distance_to(p) <= most else Vector2.INF)


## How far along this course the first spot lies that cannot be sailed, looked for from so many metres on. INF: none.
static func first_stop(p: PackedVector2Array, from := 0.0) -> float:
	if not is_set() or p.size() < 2:
		return INF
	if _ok.is_empty():
		_build()
	var long := length(p)
	var d := from
	while d <= long:
		var c := _cell(along(p, d / maxf(0.001, long)).at)
		if not _free(c.x, c.y):
			return d
		d += 2.0
	return INF


## D3: what set_blocks() left, to put back after trying other walls (the courses found so far come back with it).
static func kept() -> Array:
	return [_blocked, _paths, _rows, _sea]


static func put_back(k: Array) -> void:
	blocks_version += 1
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


## BW1: is one of these outlines between a spot and the sailable square a boat would come to it from? (A small pocket behind a wall has no square of its own: the nearest lies on the other side.)
static func cut_off(p: Vector2, shapes: Array) -> bool:
	if not is_set():
		return false
	if _ok.is_empty():
		_build()
	var c := _snap(p)
	if c.x < 0:
		return true
	var way := PackedVector2Array([p, _mid(c.x, c.y)])
	return shapes.any(func(s): return not Geometry2D.is_point_in_polygon(p, PackedVector2Array(s)) and not Geometry2D.intersect_polyline_with_polygon(way, PackedVector2Array(s)).is_empty())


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
	return _h.is_valid()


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
	var had = _paths.get(_name(a, b))
	return had if had != null else _look_for.call(a, b, Callable())     # (nothing to wait for: found at once)


## V3 (25 Dec 2026): find a course out ahead, a little at a time: whoever asks path() for it afterwards has it at once. `breathe` is asked now and then:
## it waits for the next picture when this one's time is up, and says true when the work is not wanted any more. False: given up (or the sea has changed).
static func ahead(a: Vector2, b: Vector2, breathe: Callable) -> bool:
	if not is_set() or _paths.has(_name(a, b)):
		return true
	return not (await _look_for(a, b, breathe)).is_empty()


static func _name(a: Vector2, b: Vector2) -> String:
	return "%d,%d|%d,%d" % [int(round(a.x)), int(round(a.y)), int(round(b.x)), int(round(b.y))]


static func _look_for(a: Vector2, b: Vector2, breathe: Callable) -> PackedVector2Array:
	if _ok.is_empty():
		_build()
	var out := PackedVector2Array([a, b])
	var sa := _snap(a)
	var sb := _snap(b)
	if sa.x >= 0 and sb.x >= 0 and (sa == sb or _water(sa) == _water(sb)):      # (V3: two waters: no use looking through all of one of them)
		var found := []
		if not await _search(sa, sb, breathe, found):
			return PackedVector2Array()
		if not found.is_empty():
			var pts := PackedVector2Array()
			for c in found:
				pts.append(_mid(c.x, c.y))
			pts.insert(0, a)
			pts.append(b)
			out = _straighten(pts)                              # a and b included: open water is one straight run
	_paths[_name(a, b)] = out
	return out


static func _astar(sa: Vector2i, sb: Vector2i) -> Array:
	var cells := []
	_search.call(sa, sb, Callable(), cells)
	return cells


## The squares of the shortest way go into `cells` (none: no way). False: given up while waiting.
## V3: the same search in the same order as before, square for square, but with rows of plain numbers instead of a dictionary and a list of lists: four
## times as quick (a way round the island took 0.2 to 0.4 s in the cloud).
static func _search(sa: Vector2i, sb: Vector2i, breathe: Callable, cells: Array) -> bool:
	var was := _blocked
	var nx := _nx
	var nz := _nz
	var open_sea := _ok.duplicate()                            # 1 = free: deep enough and no pier, wall or rock
	for shut in _blocked:
		open_sea[shut] = 0
	var start := sa.y * nx + sa.x
	var goal := sb.y * nx + sb.x
	var g := PackedFloat64Array()
	g.resize(nx * nz)
	g.fill(INF)
	g[start] = 0.0
	var from := PackedInt32Array()
	from.resize(nx * nz)
	from.fill(-1)
	var done := PackedByteArray()
	done.resize(nx * nz)
	var hk := PackedFloat64Array([0.0])                        # what is to be looked at next, as a heap: how far in all, and the square
	var hi := PackedInt32Array([start])
	var n := 1
	var looked := 0
	var DI := PackedInt32Array([1, -1, 0, 0, 1, 1, -1, -1])
	var DJ := PackedInt32Array([0, 0, 1, -1, 1, -1, 1, -1])
	while n > 0:
		looked += 1
		if looked & 63 == 0 and breathe.is_valid():
			if await breathe.call() or not is_same(was, _blocked):
				return false
		var id := hi[0]                                          # take the first (Households._pop)
		n -= 1
		if n > 0:
			var k := hk[n]
			var v := hi[n]
			var i := 0
			while true:
				var l := i * 2 + 1
				var m := i
				var mk := k
				if l < n and hk[l] < mk:
					m = l
					mk = hk[l]
				if l + 1 < n and hk[l + 1] < mk:
					m = l + 1
					mk = hk[m]
				if m == i:
					break
				hk[i] = mk
				hi[i] = hi[m]
				i = m
			hk[i] = k
			hi[i] = v
		if id == goal:
			while id >= 0:
				cells.append(Vector2i(id % nx, id / nx))
				id = from[id]
			cells.reverse()
			return true
		if done[id] == 1:
			continue
		done[id] = 1
		var ci := id % nx
		var cj := id / nx
		var so_far := g[id]
		for st in 8:
			var di := DI[st]
			var dj := DJ[st]
			var ni := ci + di
			var nj := cj + dj
			if ni < 0 or nj < 0 or ni >= nx or nj >= nz:
				continue
			var nid := nj * nx + ni
			if open_sea[nid] == 0:
				continue
			if st > 3 and (open_sea[cj * nx + ni] == 0 or open_sea[nj * nx + ci] == 0):
				continue                                        # no cutting a corner of land
			var ng := so_far + (1.0 if st < 4 else 1.41421)
			if ng < g[nid]:
				g[nid] = ng
				from[nid] = id
				var dx := absf(ni - sb.x)
				var dz := absf(nj - sb.y)
				var k := ng + maxf(dx, dz) + 0.41421 * minf(dx, dz)
				if n == hk.size():                                 # put it in its place (Households._push)
					hk.append(k)
					hi.append(nid)
				var i := n
				n += 1
				while i > 0:
					var p := (i - 1) >> 1
					if hk[p] <= k:
						break
					hk[i] = hk[p]
					hi[i] = hi[p]
					i = p
				hk[i] = k
				hi[i] = nid
	return true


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
