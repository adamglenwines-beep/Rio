extends RefCounted
## N14, N15 (28 Dec 2026): finds the gap under the pointer: free ground that houses, walls, lanes or a piazza shut in; and cuts it into small level terraces with steps between
## them. Rules only, no drawing. The terraces are N26's kind of levelled ground (Levelling.stands). Numbers: data/gaps.json, `find` and `ground`. Used by preload.
##
## How a gap is known: from a spot of free ground one looks in eight directions; where at least `sides` of them meet something within `reach` the spot is shut in. All such spots
## that hang together are the gap; its outline is then cut exactly along the walls and the lanes.
##
## A gap: {"at", "poly": its outline, "area", "why": "" or a word} and, once cut (plan()): "floors": [{"poly", "y"}], "steps": [[the head, the way down, how many, half its width,
## the height at the head], ...], "walls": what things may stand against, "keep": what stays free, "open": [[a, b, which floor]] where one comes in level.

const STAGES := 21
const SEA := 4                               # (on the map: the water itself, or its very edge)
const SHORE := 5                             # (on the map: free ground by the sea; a gap of its own, for what suits a shore. Adam, 30 Dec 2026)

var f: PlotField
var cfg := {}
var _w := {}                                # what was gathered round the last spot
var _w_for := 0
var _gap := {}
var _gap_for := Vector2.INF
var _doors := []
var _doors_for := -1
var _whose = null                           # FS1: the building whose outlines are being gathered (the fourth entry of each in _w.solid), or "plot" (no house there yet), "field" (a wall of his terraces)


func _init(field: PlotField, c: Dictionary) -> void:
	f = field
	cfg = c


func forget() -> void:
	_w = {}
	_w_for = 0
	_gap = {}
	_gap_for = Vector2.INF


## What was gathered is good for as long as this stays the same.
func _mark(mid: Vector2) -> int:
	return hash([mid, f.services.size(), f._standing_no, f._lane_ys_key, Terraces.version, Ramps.version, preload("res://scripts/step_works.gd").version, Levelling.turn, Play.fixed.size(), f.door_steps.list.size()])


## The gap under this spot, or {} (not shut in), or {"wait": true} while what stands there is still being gathered (a little in each picture, `most_ms`).
func look(p: Vector2, most_ms := 3.0) -> Dictionary:
	if _gap_for.distance_to(p) < 0.01 and _w_for == _mark((p / 8.0).round() * 8.0):      # (the pointer stands still: also where it found none)
		return _gap
	var until := Time.get_ticks_usec() + int(most_ms * 1000.0)
	var mid := (p / 8.0).round() * 8.0
	var key := _mark(mid)
	if key != _w_for:
		_w_for = key
		_gap = {}
		_gap_for = Vector2.INF
		_w = {"mid": mid, "stage": 0}
	while int(_w.stage) < STAGES:
		var t0 := Time.get_ticks_usec()
		if int(_w.stage) == 4 and not _sea(until):
			return {"wait": true}
		_gather()
		_w.stage += 1
		if Time.get_ticks_usec() + (Time.get_ticks_usec() - t0) > until and int(_w.stage) < STAGES or most_ms < 100.0 and int(_w.stage) in [3, 4, 5, STAGES]:
			return {"wait": true}                                    # (each part takes about as long as the one before it)
	if not _gap.is_empty() and _gap.has("poly") and Geometry2D.is_point_in_polygon(p, _gap.poly) and not _gap.has("part"):
		_gap_for = p                                             # (still in the same gap)
		return _gap
	if _w.has("half") and (_w.half[0] as Vector2).distance_to(p) < 0.6:
		_gap = _find_rest()
		_gap_for = p
		return _gap
	var got := _find(p)
	if got.has("wait"):
		if most_ms < 100.0:
			return got
		got = _find_rest()
	_gap = got
	_gap_for = p
	return _gap


# ------------------------------------------------------------------ what stands round a spot

func _gather() -> void:
	var F: Dictionary = cfg.find
	var c := float(F.cell)
	var half := float(F.half)
	var n := int(half * 2.0 / c)
	match int(_w.stage):
		0:
			_w["n"] = n
			_w["from"] = (_w.mid as Vector2) - Vector2.ONE * n * c * 0.5
			_w["solid"] = []                                       # [its box, outline, what: 1 = a lane, 2 = a wall or a building, 3 = other ground that is taken]
			_w["doors"] = []
			_houses()
		1:
			_others()
		2:
			_lanes()
		3:
			var map := PackedByteArray()
			map.resize(n * n)
			for s: Array in _w.solid:
				_fill(map, n, c, _w.from, s[1], s[2])
			_w["map"] = map
		4:
			pass                                                  # (_sea, see look())
		_:
			_shut_in(int(_w.stage) - 5)                          # 5 to 20: half a direction each


## Adam, 28 Dec 2026: "Nothing should appear there, it's too close to the ocean." Is this spot too close to the sea for a gap? Nearer to the water than `off`, or, on the shore, so low that
## the waves wet it. `quay` (may be empty): is a spot under a quay? The water begins at its edge then, not at the shore it was built over.
static func by_the_sea(p: Vector2, F: Dictionary, quay := Callable(), more := 0.0) -> bool:
	if PlotField.land != "island":
		return false
	var d := Island.coast(p.x, p.y)
	if d >= float(F.shore):
		return false
	if PlotField.height_raw(p.x, p.y) < float(F.high) + more * 0.35:         # (and a little higher where a wall's thickness is to be kept)
		return true
	var off := float(F.off) + more
	if d >= off + 2.0:                                           # (the islands' map of how far the coast is: good to a metre or so)
		return false
	if d < off - 2.0 and not quay.is_valid():
		return true
	for k in 16:                                                 # the water itself
		var way := Vector2.from_angle(TAU * k / 16.0)
		for r: float in ([off, off * 0.75, off * 0.5, off * 0.25] if not quay.is_valid() else range(1, int(off)) + [off]):
			var q := p + way * r
			if PlotField.height_raw(q.x, q.y) <= 0.0 and not (quay.is_valid() and quay.call(q)):
				return true
	return false


## The squares in the water, and those by the sea, row by row until the picture's time is up. The land never moves: a square asked before is remembered (until a quay comes or goes). True = all of them.
var _wet := {}
var _wet_for := 0
func _sea(until: int) -> bool:
	var n: int = _w.n
	var c := float(cfg.find.cell)
	var S: Dictionary = cfg.sea
	var E: Dictionary = cfg.water
	var mid: Vector2 = _w.mid
	if PlotField.land != "island" or Island.coast(mid.x, mid.y) > n * c * 0.71 + float(S.shore):
		return true
	var quays := hash(f.quays().standing().map(func(s): return s.poly))
	if quays != _wet_for or _wet.size() > 60000:
		_wet_for = quays
		_wet = {}
	var map: PackedByteArray = _w.map
	var quay := _quay_here()
	var iz := int(_w.get("row", 0))
	var from: Vector2 = _w.from
	while iz < n:
		for ix in n:
			if map[iz * n + ix] == 0:
				var p := from + Vector2(ix + 0.5, iz + 0.5) * c
				var is_wet = _wet.get(p)
				if is_wet == null:
					is_wet = 0 if not by_the_sea(p, S, quay, float(S.wall)) else SEA if by_the_sea(p, E, quay, float(E.wall)) else SHORE
					_wet[p] = is_wet
				map[iz * n + ix] = is_wet
		iz += 1
		if Time.get_ticks_usec() > until:
			break
	_w["row"] = iz
	_w["map"] = map
	return iz >= n


func _quay_here() -> Callable:
	var near: Array = f.quays().standing().filter(func(s): return (s.at as Vector2).distance_to(_w.mid) < float(s.get("far", 60.0)) + float(cfg.find.half) + 20.0).map(func(s): return PackedVector2Array(s.poly))
	return (func(q: Vector2) -> bool: return near.any(func(o): return Geometry2D.is_point_in_polygon(q, o))) if not near.is_empty() else Callable()


func _add(poly, what: int) -> void:
	var q := PackedVector2Array(poly)
	if q.size() < 3:
		return
	var b := Quay.box_of(q)
	if b.intersects(Rect2(_w.mid, Vector2.ZERO).grow(float(cfg.find.half))):
		_w.solid.append([b, q, what, _whose])


func _grown(poly, by: float) -> PackedVector2Array:
	var q := Geometry2D.offset_polygon(PackedVector2Array(poly), by, Geometry2D.JOIN_MITER)
	return q[0] if not q.is_empty() else PackedVector2Array(poly)


func _houses() -> void:
	var F: Dictionary = cfg.find
	var far := float(F.half) + 12.0
	var mid: Vector2 = _w.mid
	for h in f.plots.houses:
		if (h.m as Vector2).distance_to(mid) < far:
			_add(_grown(h.poly, float(F.off_house)), 2)
	_whose = "plot"
	for h in Play.fixed.values():
		if h.has("poly") and (h.poly[0] as Vector2).distance_to(mid) < far:
			_add(h.poly, 2)
	_whose = null
	for y in f.yards:                                            # (a yard dug into the hill behind a house has its own floor and wall)
		if (y.poly[0] as Vector2).distance_to(mid) < far:
			_add(_grown(y.poly, float(F.off_yard)), 2)
	know_doors()
	for D: Array in _doors:
		if (D[0] as Vector2).distance_to(mid) < far:
			var a: Vector2 = D[1] * (float(D[3]) + 0.25)
			_add([D[0] - a, D[0] + a, D[0] + a + D[2] * float(F.door), D[0] - a + D[2] * float(F.door)], 3)
	for q in f.door_steps.outlines():
		if q.size() > 2 and (q[0] as Vector2).distance_to(mid) < far:
			_add(_grown(q, 0.3), 3)


## Every door of the town, once (and again when a house has come).
func know_doors() -> void:
	if f.door_steps.f == null:                                   # (a town just loaded: no house is drawn yet)
		return
	if _doors_for != f._standing_no or _doors.is_empty():
		_doors_for = f._standing_no
		_doors = f.door_steps.doors().filter(func(D): return int(D.upf) == 0).map(func(D): return [D.at, D.dir, D.out, float(D.half)])


func _others() -> void:
	var F: Dictionary = cfg.find
	var far := float(F.half)
	var mid: Vector2 = _w.mid
	for s in f.services:
		var kind := str(s.kind)
		var d := (s.at as Vector2).distance_to(mid)
		_whose = s
		if Towns.has_piazza(kind):
			if d < far + 30.0:
				var ring := PackedVector2Array()
				for k in 48:
					ring.append((s.at as Vector2) + Vector2.from_angle(TAU * k / 48.0) * (Towns.rim(s.at, TAU * k / 48.0) + float(Levelling.cfg.margin) + float(F.off_piazza)))
				_add(ring, 2)
				for st in (f.pad_stairs(s) if s.has("pad_y") else []):
					var C: Dictionary = Levelling.cfg
					_add(_strip(st[2], st[3], int(st[4]) * float(C.step_tread) + float(F.foot), float(C.step_width) * 0.5 + 0.3), 3)
			continue
		if d > far + maxf(16.0, float(s.get("far", 0.0))):
			continue
		for q in PlotField.service_shapes(s, float(F.off_house)):
			_add(q, 3 if kind in ["quay", "dock", "pier", "breakwall", "slipway", "salt_pans"] else 2)
		if Stands.has(s):
			var fl := Stands.flight(s)
			if not fl.is_empty():
				_add(_strip(fl[0], fl[1], float(fl[2]) + float(F.foot), float(fl[3]) + 0.2), 3)
			elif not (s.own_stand.way as Dictionary).is_empty():
				_add(_strip(s.own_stand.way.at, s.own_stand.way.out, float(F.foot), 0.9), 3)
		if PlotField.whole_building(kind) and not s.has("dir"):      # before its door (a kiln's mouth: more)
			var yaw := PlotField.svc_yaw(s)
			yaw = int(s.get("turn", 0)) * PI * 0.5 if is_nan(yaw) else yaw
			var hf := PlotField.svc_half(kind)
			var o := Vector2(sin(yaw), cos(yaw))
			var room: Dictionary = F.before
			_add(_strip((s.at as Vector2) + o * float(hf[1]), o, float(room.get(kind, room.other)), minf(float(hf[0]), 1.6)), 3)
		for p in (Households.cfg.services.get(kind, {}) as Dictionary).get("props", []):
			var yaw := PlotField.svc_yaw(s)
			yaw = int(s.get("turn", 0)) * PI * 0.5 if is_nan(yaw) else yaw
			var at: Vector2 = (s.at as Vector2) + Vector2(cos(yaw), -sin(yaw)) * float(p.at[0]) + Vector2(sin(yaw), cos(yaw)) * float(p.at[2])
			_add(PlotField.turned_rect(at, 0.9, 0.9, yaw), 3)
	_whose = null
	for r in f.ramps().on_ground():
		_add(Ramps.shape(r, 0.0, 0.4), 3)
	for q in f.stairs().ground(float(F.foot), 0.2):
		_add(q, 3)
	for q in f.terrace_works():
		_add(q, 3)
	_whose = "field"
	for w in Terraces.walls:
		var L: PackedVector2Array = w.line
		for i in range(0, L.size() - 1):
			if L[i].distance_to(mid) < far:
				var o := (L[i + 1] - L[i]).orthogonal().normalized() * 0.45
				_add([L[i] - o, L[i + 1] - o, L[i + 1] + o, L[i] + o], 2)
	_whose = null
	for g in f.gaps().Fills.made:
		for q in g.floors:
			_add(q.poly, 3)


static func _strip(at: Vector2, way: Vector2, long: float, half: float) -> PackedVector2Array:
	var s := way.orthogonal() * half
	return PackedVector2Array([at - s, at + s, at + way * long + s, at + way * long - s])


func _lanes() -> void:
	var F: Dictionary = cfg.find
	var w := f.plots.half_w + float(F.off_lane)
	var near := Rect2(_w.mid, Vector2.ZERO).grow(float(F.half) + w + 2.0)
	for L in f.plots.lines:
		var pts: PackedVector2Array = L.pts
		var bit := PackedVector2Array()
		for i in pts.size():
			if near.has_point(pts[i]) or i > 0 and near.has_point(pts[i - 1]) or i + 1 < pts.size() and near.has_point(pts[i + 1]):
				bit.append(pts[i])
				if i + 1 < pts.size():
					continue
			if bit.size() > 1:
				for q in Geometry2D.offset_polyline(bit, w, Geometry2D.JOIN_ROUND, Geometry2D.END_BUTT):
					if not Geometry2D.is_polygon_clockwise(q):
						_add(q, 1)
			bit = PackedVector2Array()


## The squares of the map inside an outline, row by row.
static func _fill(map: PackedByteArray, n: int, c: float, from: Vector2, poly: PackedVector2Array, what: int) -> void:
	var b := Quay.box_of(poly)
	for iz in range(maxi(0, int((b.position.y - from.y) / c)), mini(n, int((b.end.y - from.y) / c) + 1)):
		var z := from.y + (iz + 0.5) * c
		var xs := PackedFloat32Array()
		var a := poly[poly.size() - 1]
		for q in poly:
			if (a.y > z) != (q.y > z):
				xs.append(a.x + (z - a.y) / (q.y - a.y) * (q.x - a.x))
			a = q
		xs.sort()
		for k in range(0, xs.size() - 1, 2):
			for ix in range(maxi(0, ceili((xs[k] - from.x) / c - 0.5)), mini(n - 1, floori((xs[k + 1] - from.x) / c - 0.5)) + 1):
				if map[iz * n + ix] != 2:
					map[iz * n + ix] = what


const WAYS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 1)]

## In how many of the eight directions each square meets something within reach (half of one of them at a time).
func _shut_in(part: int) -> void:
	var n: int = _w.n
	var map: PackedByteArray = _w.map
	var hits := PackedByteArray()
	if part == 0:
		hits.resize(n * n)
	else:
		hits = _w.hits
	var c := float(cfg.find.cell)
	for k in [part / 2]:
		var d := WAYS[k]
		var most := int(float(cfg.find.reach) / (c * (1.414 if d.x != 0 and d.y != 0 else 1.0)))
		var step := d.y * n + d.x
		var lines := n * (2 if d.x != 0 and d.y != 0 else 1)
		for s in range((part % 2) * lines / 2, (part % 2 + 1) * lines / 2):            # one line of squares after the other, against the way one looks
			var x := 0
			var z := 0
			if d.y == 0:
				z = s
				x = n - 1 if d.x > 0 else 0
			elif d.x == 0:
				x = s
				z = n - 1 if d.y > 0 else 0
			elif s < n:
				z = s
				x = n - 1 if d.x > 0 else 0
			else:
				x = s - n
				z = n - 1 if d.y > 0 else 0
				if x == (n - 1 if d.x > 0 else 0):
					continue
			var i := z * n + x
			var ago := 999
			var ago_shore := 999                                  # (on the shore the water's edge shuts in too)
			while x >= 0 and x < n and z >= 0 and z < n:
				if map[i] == SEA:                                    # (what stands across the water shuts nothing in)
					ago = 999
					ago_shore = 0
				elif map[i] == SHORE:
					ago = 999
					ago_shore += 1
					if ago_shore <= most:
						hits[i] += 1
				elif map[i] != 0:
					ago = 0
					ago_shore = 0
				else:
					ago += 1
					ago_shore += 1
					if ago <= most:
						hits[i] += 1
				i -= step
				x -= d.x
				z -= d.y
	_w["hits"] = hits


# ------------------------------------------------------------------ the gap itself

func _find(p: Vector2) -> Dictionary:
	var F: Dictionary = cfg.find
	var c := float(F.cell)
	var n: int = _w.n
	var from: Vector2 = _w.from
	var map: PackedByteArray = _w.map
	var hits: PackedByteArray = _w.hits
	var sides := int(F.sides)
	var i0 := Vector2i(((p - from) / c).floor())
	if i0.x < 1 or i0.y < 1 or i0.x >= n - 1 or i0.y >= n - 1:
		return {}
	var start := i0.y * n + i0.x
	if map[start] == SEA:
		return {"sea": true}
	var here := SHORE if map[start] == SHORE else 0
	if here == SHORE:
		sides = int(cfg.water.sides)
	if map[start] != here or hits[start] < sides:                # (right at an edge: a neighbour will do)
		start = -1
		for o in [1, -1, n, -n]:
			if map[i0.y * n + i0.x + o] == here and hits[i0.y * n + i0.x + o] >= sides:
				start = i0.y * n + i0.x + o
				break
		if start < 0:
			return {}
	var most := int(float(F.most) / (c * c))
	var inside := {start: true}
	var queue := PackedInt32Array([start])
	var part := false
	var low := false
	var k := 0
	while k < queue.size():
		var i := queue[k]
		k += 1
		if queue.size() > most:
			part = true
			break
		for o: int in [1, n, -1, -n]:
			var j := i + o
			var x := j % n
			if x == 0 or x == n - 1 or j < n or j >= n * (n - 1) or inside.has(j) or map[j] != here or hits[j] < sides:
				continue
			var q := from + Vector2(x + 0.5, j / n + 0.5) * c
			if PlotField.height(q.x, q.y) < float(F.above_sea) or Terraces.some and Terraces.planted_at(q):     # (his planted terraces are fields, not gaps)
				map[j] = 3
				low = true
				continue
			inside[j] = true
			queue.append(j)
	if low:
		_w["map"] = map
	if PlotField.height(p.x, p.y) < float(F.above_sea) or Terraces.some and Terraces.planted_at(p):
		return {}
	var loop := _outline(inside, n, c, from)
	if loop.size() < 4:
		return {}
	var round_it := Quay.box_of(loop).grow(1.5)
	_w["close"] = _w.solid.filter(func(s): return round_it.intersects(s[0]))
	if here == SHORE:
		_pools(loop)
	_w["half"] = [p, loop, part, here == SHORE]
	return {"wait": true}


## Water that lies inside the outline of a gap on the shore (a cove's end, a pool between rocks): it is cut out like a thing that stands there.
func _pools(loop: PackedVector2Array) -> void:
	var c := float(cfg.find.cell)
	var n: int = _w.n
	var from: Vector2 = _w.from
	var map: PackedByteArray = _w.map
	var B := Quay.box_of(loop)
	var wet := {}
	for iz in range(maxi(1, int((B.position.y - from.y) / c)), mini(n - 1, int((B.end.y - from.y) / c) + 1)):
		for ix in range(maxi(1, int((B.position.x - from.x) / c)), mini(n - 1, int((B.end.x - from.x) / c) + 1)):
			if map[iz * n + ix] == SEA and Geometry2D.is_point_in_polygon(from + Vector2(ix + 0.5, iz + 0.5) * c, loop):
				wet[iz * n + ix] = true
	while not wet.is_empty():
		var one := {}
		var queue := [wet.keys()[0]]
		while not queue.is_empty():
			var i: int = queue.pop_back()
			if not wet.has(i):
				continue
			wet.erase(i)
			one[i] = true
			queue.append_array([i + 1, i - 1, i + n, i - n])
		var q := _outline(one, n, c, from)
		if q.size() > 3:
			_w.close.append([Quay.box_of(q), q, 3, null])


## The second half of it: cut exactly.
func _find_rest() -> Dictionary:
	var F: Dictionary = cfg.find
	var p: Vector2 = _w.half[0]
	var loop: PackedVector2Array = _w.half[1]
	var part: bool = _w.half[2]
	var shore: bool = _w.half[3]
	_w.erase("half")
	var poly := _exact(loop, p)
	if poly.is_empty():
		return {}
	var area := Suits.size_of(poly)
	if area < float(F.least):
		return {}
	if shore:                                                    # (whatever the cutting did: no edge of it in the water)
		var quay := _quay_here()
		for e in _edge_points(poly, 0.5):
			if PlotField.height_raw(e[0].x, e[0].y) <= 0.0 and not (quay.is_valid() and quay.call(e[0])):
				return {"sea": true}
	var held := 0.0                                              # how much of its edge is a wall
	var round_ := 0.0
	var rim := _edge_points(poly, 1.2)
	for q in rim:
		round_ += 1.0
		if _touches(q[0], 2, 0.45):
			held += 1.0
	if not shore and held / maxf(1.0, round_) < float(F.walls):
		return {}
	var out := {"at": p, "poly": poly, "area": area, "why": "", "todo": 4}
	if part:
		out["part"] = true
	if shore:
		out["shore"] = true
	return out


## The outline of squares that hang together (its longest one: holes come out when it is cut exactly).
static func _outline(inside: Dictionary, n: int, c: float, from: Vector2) -> PackedVector2Array:
	var next := {}                                              # corner -> the corners after it
	var link := func(a: int, b: int) -> void:
		if not next.has(a):
			next[a] = []
		next[a].append(b)
	var m := n + 1
	for i: int in inside:
		var x := i % n
		var z := i / n
		var a := z * m + x
		if not inside.has(i - n):
			link.call(a, a + 1)
		if not inside.has(i + 1):
			link.call(a + 1, a + 1 + m)
		if not inside.has(i + n):
			link.call(a + 1 + m, a + m)
		if not inside.has(i - 1):
			link.call(a + m, a)
	var best := PackedVector2Array()
	var size := 0.0
	while not next.is_empty():
		var s: int = next.keys()[0]
		var loop := PackedVector2Array()
		var at := s
		var was := 0
		while next.has(at):
			loop.append(from + Vector2(at % m, at / m) * c)
			var L: Array = next[at]
			var take := 0
			if L.size() > 1 and was != 0:                           # (two squares that touch at a corner: keep to this one's edge)
				for t in L.size():
					if L[t] - at == {1: m, m: -1, -1: -m, -m: 1}[was]:
						take = t
			was = L[take] - at
			var to: int = L[take]
			L.remove_at(take)
			if L.is_empty():
				next.erase(at)
			at = to
			if at == s:
				break
		if Suits.size_of(loop) > size:
			size = Suits.size_of(loop)
			best = loop
	return best


## Cut exactly along what stands there; thin ends taken off; the piece with p in it.
func _exact(loop: PackedVector2Array, p: Vector2) -> PackedVector2Array:
	var F: Dictionary = cfg.find
	var c := float(F.cell)
	var big := Geometry2D.offset_polygon(loop, c * 0.9, Geometry2D.JOIN_MITER)
	if big.is_empty():
		return PackedVector2Array()
	var pieces: Array = [_plain(big[0], c * 0.75)]
	var box := Quay.box_of(big[0])
	for s: Array in _w.close:
		if not box.intersects(s[0]):
			continue
		var next := []
		for q: PackedVector2Array in pieces:
			next.append_array(_less(q, s[1]))
		pieces = next
	var thin := float(F.thin) * 0.5
	var best := PackedVector2Array()
	var near := INF
	for q: PackedVector2Array in pieces:
		for a in Geometry2D.offset_polygon(q, -thin, Geometry2D.JOIN_MITER):
			for b in Geometry2D.offset_polygon(a, thin, Geometry2D.JOIN_MITER):
				var d := maxf(0.0, PiazzaShape.edge_dist(b, p))
				if d < near and Suits.size_of(b) > 0.5:
					near = d
					best = b
	return _plain(best, 0.04) if near < 1.2 else PackedVector2Array()


## q without o, in pieces without holes.
static func _less(q: PackedVector2Array, o: PackedVector2Array) -> Array:
	var got := Geometry2D.clip_polygons(q, o)
	var hole := got.filter(func(g): return Geometry2D.is_polygon_clockwise(g))
	if hole.is_empty():
		return got
	var mid := Quay.box_of(hole[0]).get_center()               # (something stands in the middle of it: two halves)
	var far := 200.0
	var out := []
	for sd: float in [-1.0, 1.0]:
		for h in Geometry2D.intersect_polygons(q, PackedVector2Array([mid + Vector2(-far, 0), mid + Vector2(far, 0), mid + Vector2(far, far * sd), mid + Vector2(-far, far * sd)])):
			out.append_array(Geometry2D.clip_polygons(h, o))
	return out


## Fewer corners: those that lie nearly on a line between two others go.
static func _plain(ring: PackedVector2Array, off: float) -> PackedVector2Array:
	if ring.size() < 5:
		return ring
	var a := 0
	var b := 0
	for i in ring.size():
		if ring[i].distance_squared_to(ring[0]) > ring[b].distance_squared_to(ring[0]):
			b = i
	var keep := {a: true, b: true}
	var todo := [[a, b], [b, ring.size()]]
	while not todo.is_empty():
		var s: Array = todo.pop_back()
		var far := off
		var k := -1
		for i in range(int(s[0]) + 1, int(s[1])):
			var d := Geometry2D.get_closest_point_to_segment(ring[i], ring[s[0]], ring[int(s[1]) % ring.size()]).distance_to(ring[i])
			if d > far:
				far = d
				k = i
		if k >= 0:
			keep[k] = true
			todo.append([s[0], k])
			todo.append([k, s[1]])
	var out := PackedVector2Array()
	for i in ring.size():
		if keep.has(i):
			out.append(ring[i])
	return out if out.size() > 2 else ring


## Points along an outline, every so often, at the middle of each piece: [[the point, the way out, the side's number], ...]
static func _edge_points(poly: PackedVector2Array, every: float) -> Array:
	var out := []
	var cw := -1.0 if Geometry2D.is_polygon_clockwise(poly) else 1.0
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var l := a.distance_to(b)
		if l < 0.05:
			continue
		var n := maxi(1, roundi(l / every))
		var o := Vector2(b.y - a.y, a.x - b.x) / l * cw
		for k in n:
			out.append([a.lerp(b, (k + 0.5) / n), o, i])
	return out


## Does something of this kind stand within `by` metres of p?
func _touches(p: Vector2, what: int, by: float) -> bool:
	for s: Array in _w.get("close", _w.solid):
		if s[2] == what and (s[0] as Rect2).grow(by).has_point(p) and PiazzaShape.edge_dist(s[1], p) < by:
			return true
	return false


# ------------------------------------------------------------------ terraces and steps

## The gap `g` cut into level ground: its floors, steps, walls and what stays free. "why" = "steep" where that cannot be done. all = at once, else the next of four parts.
func plan(g: Dictionary, all := true) -> void:
	while int(g.get("todo", 0)) > 0:
		match int(g.todo):
			4:
				_cut(g)
			3:
				_level_in(g)
			2:
				_flights(g, g.way)
			1:
				_walls(g)
		g.todo = 0 if g.why != "" else int(g.todo) - 1
		if not all:
			return


func _cut(g: Dictionary) -> void:
	var G: Dictionary = cfg.ground
	var poly: PackedVector2Array = g.poly
	var land := func(p: Vector2) -> float: return PlotField.height(p.x, p.y)
	var pts := PackedVector2Array()
	var hs := PackedFloat32Array()
	var B := Quay.box_of(poly)
	var every := clampf(sqrt(float(g.area)) / 9.0, 0.25, 0.9)
	var z := B.position.y + every * 0.5
	while z < B.end.y:
		var x := B.position.x + every * 0.5
		while x < B.end.x:
			if Geometry2D.is_point_in_polygon(Vector2(x, z), poly):
				pts.append(Vector2(x, z))
				hs.append(land.call(Vector2(x, z)))
			x += every
		z += every
	for p in poly:
		pts.append(p)
		hs.append(land.call(p))
	var flat := _on_flat(pts, hs)
	if not flat.is_empty():                                       # LEVELS 3
		pts = flat.pts
		hs = flat.hs
	if g.get("one_level", false):                                 # FLAT1
		_one_level(g, hs, flat)
		return
	# the way the ground falls (a plane laid through it)
	var m := Vector2.ZERO
	var mh := 0.0
	for i in pts.size():
		m += pts[i] / pts.size()
		mh += hs[i] / pts.size()
	var xx := 0.001
	var xz := 0.0
	var zz := 0.001
	var xh := 0.0
	var zh := 0.0
	for i in pts.size():
		var d := pts[i] - m
		xx += d.x * d.x
		xz += d.x * d.y
		zz += d.y * d.y
		xh += d.x * (hs[i] - mh)
		zh += d.y * (hs[i] - mh)
	var det := xx * zz - xz * xz
	var up := Vector2((xh * zz - zh * xz) / det, (zh * xx - xh * xz) / det) if absf(det) > 0.0001 else Vector2.ZERO
	var way := up.normalized() if up.length() > 0.01 else Vector2.RIGHT
	var lo := INF
	var hi := -INF
	for p in poly:
		lo = minf(lo, p.dot(way))
		hi = maxf(hi, p.dot(way))
	var fall := up.length() * (hi - lo)
	var n := 1
	var small: bool = float(g.area) <= float(cfg.small_most)
	if fall > float(G.small_one if small else G.one):
		n = clampi(ceili(fall / float(G.small_one if small else G.rise)), 2, maxi(1, floori((hi - lo) / float(G.deep))))
		n = maxi(n, 1)
		if fall / n > float(G.rise_most):                         # (a steep one: narrower floors, rather than none)
			n = maxi(n, mini(ceili(fall / float(G.rise_most)), floori((hi - lo) / float(G.deep_least))))
	if fall / n > float(G.rise_most):
		g["why"] = "steep"
		g["floors"] = []
		return
	var floors := []
	for k in n:
		var a := lerpf(lo, hi, float(k) / n) - (1.0 if k == 0 else 0.0)
		var b := lerpf(lo, hi, float(k + 1) / n) + (1.0 if k == n - 1 else 0.0)
		var s := way.orthogonal() * 100.0
		var band := PackedVector2Array([way * a - s, way * b - s, way * b + s, way * a + s])
		var shift := way.orthogonal() * m.dot(way.orthogonal())
		for i in 4:
			band[i] += shift
		for q in Geometry2D.intersect_polygons(poly, band) if n > 1 else [poly]:
			q = _plain(q, 0.03)
			if Suits.size_of(q) < float(G.least) and n > 1:
				continue
			var sum := 0.0
			var c := 0
			for i in pts.size():
				if Geometry2D.is_point_in_polygon(pts[i], q):
					sum += hs[i]
					c += 1
			floors.append({"poly": q, "y": snappedf(sum / c if c > 0 else mh, 0.01), "band": k})
	if not flat.is_empty() and floors.size() == 1 and absf(float(floors[0].y) - float(flat.get("top", INF))) < float(Terraces.cfg.levels.flat) * 2.0:           # (as high as the terrace, to the centimetre, and no door or lane pulls it up or down)
		floors[0]["y"] = flat.top
		g["flat"] = true
	g["floors"] = floors
	g["steps"] = []
	g["keep"] = []
	g["open"] = []
	g["way"] = way


## FLAT1: the whole gap as one floor, never cut. As high as most of the lane and door sides lie, so that one walks in level there; else as the ground's middle.
## g.fall = from the highest ground to the lowest (without the odd spot in a corner); more than ground.one_level: too steep.
func _one_level(g: Dictionary, hs: PackedFloat32Array, flat: Dictionary) -> void:
	var G: Dictionary = cfg.ground
	var by := hs.duplicate()
	by.sort()
	var lo := by[int(by.size() * 0.04)]
	var hi := by[by.size() - 1 - int(by.size() * 0.04)]
	g["fall"] = hi - lo
	g["steps"] = []
	g["keep"] = []
	g["open"] = []
	g["way"] = Vector2.RIGHT
	g["floors"] = []
	if hi - lo > float(G.one_level):
		g["why"] = "one_level"
		return
	var mean := 0.0
	for h in hs:
		mean += h / hs.size()
	var low := minf(hi - float(G.one_level_wall), mean)          # (so high at least, or the wall above it is too high; and the same for the wall below)
	var high := maxf(lo + float(G.one_level_wall), mean)
	var y := mean
	if flat.has("top") and absf(mean - float(flat.top)) < float(Terraces.cfg.levels.flat) * 2.0:
		y = flat.top
	else:
		var sides := []
		for q in _edge_points(g.poly, 0.5):
			if _touches(q[0], 1, 0.35) or _touches(q[0], 3, 0.35):
				var h := outside(q[0], q[1], [])
				if h > maxf(lo - float(G.level), low) and h < minf(hi + float(G.level), high):
					sides.append(h)
		var most := 0
		for h: float in sides:
			var n := sides.filter(func(o): return absf(o - h) <= float(G.level)).size()
			if n > most or n == most and absf(h - mean) < absf(y - mean):
				most = n
				y = h
	g["floors"] = [{"poly": _plain(g.poly, 0.03), "y": snappedf(y, 0.01), "band": 0}]
	g["flat"] = true                                              # (its height is settled: _level_in leaves it)


## FLAT1: the same gap to be laid out anew: as one floor, or as the other fillings are.
static func anew(g: Dictionary, one_level: bool) -> Dictionary:
	var out := {"at": g.at, "area": g.area, "poly": g.poly if g.has("poly") else whole(g.floors), "why": "", "todo": 4, "one_level": one_level}
	if g.get("shore", false):
		out["shore"] = true
	return out


## The outline round all floors of a filled gap.
static func whole(floors: Array) -> PackedVector2Array:
	if floors.size() == 1:
		return floors[0].poly
	var all: Array = []
	for F in floors:
		var q := PackedVector2Array(F.poly)
		if Geometry2D.is_polygon_clockwise(q):
			q.reverse()
		for grown in Geometry2D.offset_polygon(q, 0.05, Geometry2D.JOIN_MITER):
			var now: PackedVector2Array = grown
			var apart := []
			for o in all:
				var both := Geometry2D.merge_polygons(o, now).filter(func(r): return not Geometry2D.is_polygon_clockwise(r))
				if both.size() == 1:
					now = both[0]
				else:
					apart.append(o)
			all = apart + [now]
	var best := PackedVector2Array()
	for o in all:
		for q in Geometry2D.offset_polygon(o, -0.05, Geometry2D.JOIN_MITER):
			if best.is_empty() or Suits.size_of(q) > Suits.size_of(best):
				best = q
	return best


## LEVELS 3 (31 Dec 2026): on a terrace's flat a court took the mean of the flat and of the ground that sinks at the terrace's edge and ends, and lay sunk in it. Where most of the ground is
## one terrace's flat: the heights without that lower strip, "top" = how high the flat is. {} = not on a terrace.
func _on_flat(pts: PackedVector2Array, hs: PackedFloat32Array) -> Dictionary:
	if not Terraces.some or pts.is_empty():
		return {}
	var near := float(Terraces.cfg.levels.flat)
	var best := {}
	for w in Terraces.walls:
		if not Terraces._box_of(w).grow(float(Terraces.cfg.limits.most_deep) + 2.0).has_point(pts[0]):
			continue
		var top := Terraces.top_of(w)
		var on := 0
		for i in pts.size():
			on += 1 if absf(hs[i] - top) < near and not is_nan(Terraces.ground(pts[i].x, pts[i].y)) else 0
		if on > int(best.get("on", 0)):
			best = {"on": on, "top": top}
	if int(best.get("on", 0)) * 2 < pts.size():
		return {}
	var p2 := PackedVector2Array()
	var h2 := PackedFloat32Array()
	for i in pts.size():
		if hs[i] < best.top - near and not is_nan(Terraces.ground(pts[i].x, pts[i].y)):
			continue
		p2.append(pts[i])
		h2.append(hs[i])
	return {"pts": p2, "hs": h2, "top": snappedf(best.top, 0.01)}


## The ground just outside an edge: a lane's paving, another floor of the gap, or the land.
func outside(p: Vector2, out: Vector2, floors: Array) -> float:
	var q := p + out * 0.22
	for F in floors:
		if Geometry2D.is_point_in_polygon(q, F.poly):
			return float(F.y)
	if _touches(p, 1, 0.3):
		return f._pave_y(p + out * 0.6)
	return PlotField.height(q.x, q.y)


## A floor that lies beside a lane (or open ground) comes a little up or down where that lets one walk in level.
func _level_in(g: Dictionary) -> void:
	if g.get("flat", false):
		return
	var G: Dictionary = cfg.ground
	var level := float(G.level)
	var best := INF
	var which := -1
	var to := 0.0
	for k in g.floors.size():
		var F: Dictionary = g.floors[k]
		for q in _edge_points(F.poly, 0.8):
			var p: Vector2 = q[0]
			if _touches(p, 2, 0.35) or g.floors.any(func(o): return not is_same(o, F) and PiazzaShape.edge_dist(o.poly, p) < 0.1):
				continue
			var y := outside(p, q[1], [])
			var off := absf(y - float(F.y))
			if not _touches(p, 1, 0.35):
				if not _touches(p, 3, 0.35):
					off += 0.25                                        # (in from a lane sooner than from the open hill)
			if off <= level:
				return                                             # (one can: that is enough)
			if off < best:
				best = off
				which = k
				to = y
	if which < 0:
		return
	if best <= float(G.shift):
		g.floors[which]["y"] = snappedf(to, 0.01)


## A flight of steps from each floor down to the one below it, where they meet.
func _flights(g: Dictionary, way: Vector2) -> void:
	var G: Dictionary = cfg.ground
	var S: Dictionary = G.steps
	var half := float(S.wide) * 0.5
	for U in g.floors:
		var best := {}
		for L in g.floors:
			if int(L.band) != int(U.band) - 1:
				continue
			var dy := float(U.y) - float(L.y)
			var n := ceili(dy / float(S.rise) - 0.25)
			for i in (U.poly as PackedVector2Array).size():       # their common edge
				var a: Vector2 = U.poly[i]
				var b: Vector2 = U.poly[(i + 1) % U.poly.size()]
				if absf((b - a).normalized().dot(way)) > 0.1 or PiazzaShape.edge_dist(L.poly, (a + b) * 0.5) > 0.15 and a.distance_to(b) < 2.0:
					continue
				var t := (b - a).normalized()
				for u: float in [0.5, 0.3, 0.7, 0.15, 0.85]:
					var e := a.lerp(b, u)
					if e.distance_to(a) < half + 0.1 or e.distance_to(b) < half + 0.1:
						continue
					var long := n * float(S.tread)
					var need := _strip(e - way * 0.05, -way, long + 0.35, half + 0.05)
					if n > 0 and not Suits._within(need, L.poly):
						continue
					if best.is_empty() or absf(u - 0.5) < float(best.u):
						best = {"u": absf(u - 0.5), "at": e, "n": maxi(0, n), "t": t, "L": L}
		if best.is_empty():
			continue
		var long: float = int(best.n) * float(S.tread)
		if int(best.n) > 0:
			g.steps.append([best.at, -way, int(best.n), half, float(U.y)])
		g.keep.append(_strip(best.at, -way, long + float(S.free), half + 0.1))
		g.keep.append(_strip(best.at, way, float(S.free), half + 0.1))


## What the edges are: where one comes in level (and what stays free there), and what things may stand against.
func _walls(g: Dictionary) -> void:
	var G: Dictionary = cfg.ground
	g["walls"] = []
	var free := float(G.steps.free)
	for k in g.floors.size():
		var F: Dictionary = g.floors[k]
		var P: PackedVector2Array = F.poly
		var cw := -1.0 if Geometry2D.is_polygon_clockwise(P) else 1.0
		var open := []
		for i in P.size():
			var a := P[i]
			var b := P[(i + 1) % P.size()]
			var l := a.distance_to(b)
			if l < 0.3:
				continue
			var o := Vector2(b.y - a.y, a.x - b.x) / l * cw
			var mid := (a + b) * 0.5
			var wall := _touches(mid, 2, 0.3)
			if not wall:
				var up := outside(mid, o, g.floors)
				if up > float(F.y) + 0.35:
					wall = true                                         # (the low wall that holds the hill, or the next floor up)
				else:
					var n := maxi(1, roundi(l / 0.6))
					for j in n:
						var q := a.lerp(b, (j + 0.5) / n)
						if absf(outside(q, o, g.floors) - float(F.y)) <= float(G.level) and (_touches(q, 1, 0.35) or _touches(q, 3, 0.35) or not _touches(q, 2, 0.35)):
							open.append([_touches(q, 1, 0.35), q, o, k])
			if wall:
				g.walls.append([a, b, -o, k])
		if not open.is_empty():                                    # one way in stays free, from the lane where there is one
			var lane := open.filter(func(x): return x[0])
			var L := lane if not lane.is_empty() else open
			var x: Array = L[L.size() / 2]
			g.open.append(x)
			g.keep.append(_strip(x[1] + x[2] * 0.3, -x[2], free + 0.3, 0.65))


## The same for floors that lie there already (another filling for the same gap): what stays free and what things may stand against.
func know_edges(g: Dictionary) -> void:
	_w = {"mid": g.at, "stage": 0}
	_w_for = 0
	_gap = {}
	while int(_w.stage) < 3:
		_gather()
		_w.stage += 1
	g["keep"] = []
	g["open"] = []
	var S: Dictionary = cfg.ground.steps
	for s in g.steps:
		g.keep.append(_strip(s[0], s[1], int(s[2]) * float(S.tread) + float(S.free), float(s[3]) + 0.1))
		g.keep.append(_strip(s[0], -s[1], float(S.free), float(s[3]) + 0.1))
	_walls(g)


## Is it still free? (what: the outlines of everything that is there today)
static func over(floors: Array, q: PackedVector2Array, more := 0.12) -> bool:
	for F in floors:
		for bit in Geometry2D.intersect_polygons(F.poly, q):
			if Suits.size_of(bit) > more:
				return true
	return false
