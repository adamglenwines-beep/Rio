class_name CartRoads
extends RefCounted
## Carts plan D1 (v1.194): where a cart road may run. Rules only: nothing here draws.
## The numbers are in data/cart_roads.json; the method is that of tools/island/cart_road_map.py:
## each island's own ground (Island.isles[i].h, one height a metre) is smoothed over a 5 m square;
## the hillside's steepness at a spot is the slope of that smoothed ground; a road's climb is the
## change in smoothed height along it. A spot is class 0 sea, 1 green (a road may run any way),
## 2 amber (only across the slope), 3 red (too steep).

static var cfg := {}
static var _maps := {}                    # island's place in Island.isles -> {"n", "hs", "slope", "cls", "shares"}

static var on: bool:
	get:
		ready()
		return bool(cfg.get("on", false))


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/cart_roads.json"))


## Forget the worked-out maps (a test that changes the numbers, or another set of islands).
static func reset() -> void:
	_maps = {}


## An island's smoothed ground, hillside steepness and class, each one value a cell, row by row
## (north to south), worked out when first asked for and kept.
static func map(i: int) -> Dictionary:
	ready()
	if _maps.has(i):
		return _maps[i]
	if i < 0 or i >= Island.isles.size():
		return {}
	var s: Dictionary = Island.isles[i]
	var m: int = s.n
	var h: PackedFloat32Array = s.h
	var cl := float(s.cell)
	var k := maxi(1, int(cfg.smooth / cl)) | 1                # an odd number of cells
	var r := k / 2
	var tmp := PackedFloat32Array()
	tmp.resize(m * m)
	var hs := PackedFloat32Array()
	hs.resize(m * m)
	for row in m:                                             # the box, along the rows ...
		var base := row * m
		for c in m:
			var sum := 0.0
			for d in range(-r, r + 1):
				sum += h[base + clampi(c + d, 0, m - 1)]
			tmp[base + c] = sum / k
	for row in m:                                             # ... then down the columns (the edge is repeated outwards)
		for c in m:
			var sum := 0.0
			for d in range(-r, r + 1):
				sum += tmp[clampi(row + d, 0, m - 1) * m + c]
			hs[row * m + c] = sum / k
	var slope := PackedFloat32Array()
	slope.resize(m * m)
	var cls := PackedByteArray()
	cls.resize(m * m)
	var grade := float(cfg.grade)
	var cross := float(cfg.cross)
	var land_min := float(cfg.land)
	var count := [0, 0, 0, 0]
	for row in m:
		var r0 := maxi(row - 1, 0)
		var r1 := mini(row + 1, m - 1)
		for c in m:
			var c0 := maxi(c - 1, 0)
			var c1 := mini(c + 1, m - 1)
			var gx := (hs[row * m + c1] - hs[row * m + c0]) / (float(c1 - c0) * cl)
			var gz := (hs[r1 * m + c] - hs[r0 * m + c]) / (float(r1 - r0) * cl)
			var sl := sqrt(gx * gx + gz * gz)
			slope[row * m + c] = sl
			var kind := 0
			if h[row * m + c] > land_min:
				kind = 1 if sl <= grade else (2 if sl <= cross else 3)
			cls[row * m + c] = kind
			count[kind] += 1
	var land := maxi(1, count[1] + count[2] + count[3])
	_maps[i] = {"n": m, "hs": hs, "slope": slope, "cls": cls, "land": land,
		"shares": [100.0 * count[1] / land, 100.0 * count[2] / land, 100.0 * count[3] / land]}
	return _maps[i]


## The shares of an island's land that are green, amber and red, in per cent.
static func shares(i: int) -> Array:
	return map(i).get("shares", [0.0, 0.0, 0.0])


## A spot's place in an island's grid, in cells (not rounded).
static func _cell(i: int, p: Vector2) -> Vector2:
	var s: Dictionary = Island.isles[i]
	var at: Vector2 = s.get("at", Vector2.ZERO)
	return Vector2((p.x - at.x + float(s.half)) / float(s.cell), (p.y - at.y + float(s.half)) / float(s.cell))


## The spot in the world of a cell of an island's grid.
static func spot(i: int, row: int, c: int) -> Vector2:
	var s: Dictionary = Island.isles[i]
	var at: Vector2 = s.get("at", Vector2.ZERO)
	return Vector2(c * float(s.cell) - float(s.half) + at.x, row * float(s.cell) - float(s.half) + at.y)


static func _lerp_of(a: PackedFloat32Array, m: int, f: Vector2) -> float:
	var ix := clampi(int(f.x), 0, m - 2)
	var iz := clampi(int(f.y), 0, m - 2)
	var tx := clampf(f.x - ix, 0.0, 1.0)
	var tz := clampf(f.y - iz, 0.0, 1.0)
	var k := iz * m + ix
	return lerpf(lerpf(a[k], a[k + 1], tx), lerpf(a[k + m], a[k + m + 1], tx), tz)


## The class of the ground at a spot (0 = sea or off every island).
static func klass(p: Vector2) -> int:
	var i := Island.which(p.x, p.y)
	if i < 0:
		return 0
	var M := map(i)
	var f := _cell(i, p)
	var m: int = M.n
	return int(M.cls[clampi(roundi(f.y), 0, m - 1) * m + clampi(roundi(f.x), 0, m - 1)])


## Smoothed ground height and hillside steepness at a spot: Vector2(height, steepness). INF off the islands.
static func ground(p: Vector2) -> Vector2:
	var i := Island.which(p.x, p.y)
	if i < 0:
		return Vector2(INF, INF)
	var M := map(i)
	var f := _cell(i, p)
	return Vector2(_lerp_of(M.hs, M.n, f), _lerp_of(M.slope, M.n, f))


## May a cart road run straight from a to b? Checked every `step` metres. {"ok", "why" ("" / "sea" /
## "hillside" / "climb"), "bad": [[from, to], ...] the stretches that break a check, "climb": the
## steepest climb found, "slope": the steepest hillside found}.
static func check(a: Vector2, b: Vector2) -> Dictionary:
	ready()
	var out := {"ok": true, "why": "", "bad": [], "climb": 0.0, "slope": 0.0}
	var grade := float(cfg.grade) + 0.0005
	var cross := float(cfg.cross) + 0.0005
	var length := a.distance_to(b)
	var n := maxi(1, int(ceil(length / float(cfg.step) - 0.001)))
	var prev := a
	var g0 := ground(a)
	var first := ""
	if klass(a) == 0:
		first = "sea"
	elif g0.y > cross:
		first = "hillside"
	var bad_from = null
	for k in range(1, n + 1):
		var p := a.lerp(b, float(k) / n)
		var g := ground(p)
		var why := ""
		if klass(p) == 0 or is_inf(g.x):
			why = "sea"
		elif g.y > cross:
			why = "hillside"
		elif not is_inf(g0.x) and absf(g.x - g0.x) / maxf(prev.distance_to(p), 0.001) > grade:
			why = "climb"
		if not is_inf(g.x):
			out.slope = maxf(float(out.slope), g.y)
			if not is_inf(g0.x):
				out.climb = maxf(float(out.climb), absf(g.x - g0.x) / maxf(prev.distance_to(p), 0.001))
		if why != "":
			if first == "" or first == "sea" and why != "sea":
				first = why
			if bad_from == null:
				bad_from = prev
		elif bad_from != null:
			out.bad.append([bad_from, prev])
			bad_from = null
		prev = p
		g0 = g
	if bad_from != null:
		out.bad.append([bad_from, b])
	if first != "" and (out.bad as Array).is_empty():           # only the first point is wrong
		out.bad.append([a, a.lerp(b, 1.0 / n)])
	out.why = first
	out.ok = first == ""
	return out


## The same for a whole line of points: the first reason found, and every bad stretch.
static func check_line(pts: Array) -> Dictionary:
	var out := {"ok": true, "why": "", "bad": [], "climb": 0.0, "slope": 0.0}
	for i in range(1, pts.size()):
		var c := check(pts[i - 1], pts[i])
		out.bad.append_array(c.bad)
		out.climb = maxf(float(out.climb), float(c.climb))
		out.slope = maxf(float(out.slope), float(c.slope))
		if not bool(c.ok) and str(out.why) == "":
			out.why = c.why
	out.ok = str(out.why) == ""
	return out


## The words for a refusal.
static func words(c: Dictionary) -> String:
	ready()
	var W: Dictionary = cfg.words
	match str(c.get("why", "")):
		"climb":
			return str(W.climb) % (1.0 / maxf(float(c.get("climb", 1.0)), 0.001))
		"hillside":
			return str(W.hillside)
		"sea":
			return str(W.sea)
	return ""


## The shortest cart road between two spots of one island, cell by cell, or [] when none joins them.
## `as_script` = by the map script's own rule (steps to 16 neighbours, the climb taken over the whole
## step): used to compare lengths with Adam's maps. Otherwise by the rule the tool itself checks
## (steps to 8 neighbours, each one passing check()), so every stretch of the answer can be drawn.
## Returns {"pts": [Vector2 ...], "length": metres, "top": the highest smoothed ground on it}.
static func route(i: int, from: Vector2, to: Vector2, as_script := false) -> Dictionary:
	var M := map(i)
	var m: int = M.n
	var hs: PackedFloat32Array = M.hs
	var slope: PackedFloat32Array = M.slope
	var cls: PackedByteArray = M.cls
	var grade := float(cfg.grade) + (0.0 if as_script else 0.0005)
	var cross := float(cfg.cross) + (0.0 if as_script else 0.0005)
	var src := _snap(i, from)
	var dst := _snap(i, to)
	if src < 0 or dst < 0:
		return {"pts": [], "length": INF, "top": 0.0}
	var moves := []
	for dr in range(-2, 3):
		for dc in range(-2, 3):
			if dr == 0 and dc == 0:
				continue
			var far := maxi(absi(dr), absi(dc)) == 2
			if far and (not as_script or (absi(dr) == 2 and absi(dc) == 2) or (dr % 2 == 0 and dc % 2 == 0)):
				continue
			moves.append([dr, dc, sqrt(float(dr * dr + dc * dc))])
	var dist := PackedFloat64Array()                           # 64-bit: with 32-bit sums a rounded-up distance is "beaten" again and again
	dist.resize(m * m)
	dist.fill(INF)
	var prev := PackedInt32Array()
	prev.resize(m * m)
	prev.fill(-1)
	dist[src] = 0.0
	var heap_k := PackedFloat64Array([0.0])                    # a plain binary heap: the nearest cell first
	var heap_v := PackedInt32Array([src])
	while not heap_v.is_empty():
		var d := heap_k[0]
		var u := heap_v[0]
		var last := heap_v.size() - 1
		heap_k[0] = heap_k[last]
		heap_v[0] = heap_v[last]
		heap_k.resize(last)
		heap_v.resize(last)
		var at := 0
		while true:
			var l := at * 2 + 1
			var rr := l + 1
			var small := at
			if l < last and heap_k[l] < heap_k[small]:
				small = l
			if rr < last and heap_k[rr] < heap_k[small]:
				small = rr
			if small == at:
				break
			var tk := heap_k[at]
			var tv := heap_v[at]
			heap_k[at] = heap_k[small]
			heap_v[at] = heap_v[small]
			heap_k[small] = tk
			heap_v[small] = tv
			at = small
		if d > dist[u]:
			continue
		if u == dst:
			break
		var ur := u / m
		var uc := u % m
		for mv in moves:
			var vr: int = ur + int(mv[0])
			var vc: int = uc + int(mv[1])
			if vr < 0 or vc < 0 or vr >= m or vc >= m:
				continue
			var v := vr * m + vc
			if cls[v] == 0 or slope[v] > cross:
				continue
			var L: float = mv[2]
			if as_script or int(mv[0]) == 0 or int(mv[1]) == 0:
				if absf(hs[v] - hs[u]) / L > grade:
					continue
			else:                                               # a diagonal step: as check() sees it, through the middle of the four cells
				var o1 := ur * m + vc
				var o2 := vr * m + uc
				var mid := (hs[u] + hs[v] + hs[o1] + hs[o2]) * 0.25
				if (slope[u] + slope[v] + slope[o1] + slope[o2]) * 0.25 > cross or cls[o1] == 0 or cls[o2] == 0:
					continue
				if absf(mid - hs[u]) / (L * 0.5) > grade or absf(hs[v] - mid) / (L * 0.5) > grade:
					continue
			var nd := d + L
			if nd < dist[v]:
				dist[v] = nd
				prev[v] = u
				heap_k.append(nd)
				heap_v.append(v)
				var c := heap_v.size() - 1
				while c > 0:
					var par := (c - 1) / 2
					if heap_k[par] <= heap_k[c]:
						break
					var tk2 := heap_k[par]
					var tv2 := heap_v[par]
					heap_k[par] = heap_k[c]
					heap_v[par] = heap_v[c]
					heap_k[c] = tk2
					heap_v[c] = tv2
					c = par
	if is_inf(dist[dst]):
		return {"pts": [], "length": INF, "top": 0.0}
	var pts := []
	var top := -INF
	var w := dst
	while w >= 0:
		pts.push_front(spot(i, w / m, w % m))
		top = maxf(top, hs[w])
		w = prev[w]
	return {"pts": pts, "length": dist[dst], "top": top}


## The nearest cell to a spot that a cart road may stand on (within 25 cells), as the map script snaps a
## town's site. -1 = none.
static func _snap(i: int, p: Vector2) -> int:
	var M := map(i)
	var m: int = M.n
	var f := _cell(i, p)
	var r0 := roundi(f.y)
	var c0 := roundi(f.x)
	var best := -1
	var bd := INF
	for row in range(maxi(0, r0 - 25), mini(m, r0 + 26)):
		for c in range(maxi(0, c0 - 25), mini(m, c0 + 26)):
			var kind := int(M.cls[row * m + c])
			if kind == 1 or kind == 2:
				var d := float((row - r0) * (row - r0) + (c - c0) * (c - c0))
				if d < bd:
					bd = d
					best = row * m + c
	return best


## Fewer points for the same road: a point is dropped while the straight stretch past it still passes
## check(). For drawing a worked-out route with few clicks.
static func thin(pts: Array, longest := 40.0) -> Array:
	if pts.size() < 3:
		return pts.duplicate()
	var out := [pts[0]]
	var i := 0
	while i < pts.size() - 1:
		var j := i + 1
		var k := j + 1
		while k < pts.size() and (pts[i] as Vector2).distance_to(pts[k]) <= longest:
			if bool(check(pts[i], pts[k]).ok):
				j = k
			k += 1
		out.append(pts[j])
		i = j
	return out
