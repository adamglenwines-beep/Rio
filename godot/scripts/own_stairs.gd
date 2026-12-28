extends RefCounted
## N5 (28 Dec 2026, Adam: "would love to add a staircase here"): the stairs the player placed himself, as a list, and what is saved of them. Rules only.
## Numbers and words: data/stairs.json. What they are in the town, and the tool: scripts/stairs_tool.gd. Used by preload, without a class_name.
##
## One: {"on": what its edge belongs to ("pad" = a piazza, "quay", "lane", "terrace"), "at": the head of the steps, "in": the way down, "out" (only where they go down along
## the wall from a landing: the way out from the edge), "ramp" (made into a ramp: its numbers, as RampGround.keep gives them; not on a piazza, whose ramps are in Ramps.made), "stone": what was
## paid, "parts": from which island that came, "town"}. Everything that hangs on steps and ramps already asks for Ramps.version, so a change goes up there.

static var cfg := {}
static var made := []


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/stairs.json"))


static func words(k: String) -> String:
	ready()
	return str(cfg.words[k])


static func reset() -> void:
	ends = []
	if not made.is_empty():
		made = []
		Ramps.version += 1


static func add(m: Dictionary) -> void:
	made.append(m)
	Ramps.version += 1


static func drop(m: Dictionary) -> void:
	for i in made.size():
		if is_same(made[i], m):
			made.remove_at(i)
			Ramps.version += 1
			return


static func to_save() -> Array:
	return made.map(func(m):
		var o := {"on": m.on, "at": [m.at.x, m.at.y], "in": [m["in"].x, m["in"].y], "stone": m.stone, "parts": m.parts, "town": m.town}
		if m.has("out"):
			o["out"] = [m.out.x, m.out.y]
		if m.has("ramp"):
			o["ramp"] = m.ramp.merged({"at": [m.ramp.at.x, m.ramp.at.y]}, true)
		return o)


static func from_save(list) -> void:
	reset()
	for e in (list if list is Array else []):
		var m := {"on": str(e.on), "stone": int(e.stone), "parts": e.get("parts", {}), "town": int(e.town)}
		for k in ["at", "in", "out"]:
			if e.has(k):
				m[k] = Vector2(float(e[k][0]), float(e[k][1]))
		if e.has("ramp"):
			m["ramp"] = (e.ramp as Dictionary).merged({"at": Vector2(float(e.ramp.at[0]), float(e.ramp.at[1]))}, true)
		add(m)


static func stone_for(steps: int) -> int:
	return maxi(1, ceili(steps * float(cfg.stone_per_step) - 0.01))


# ------------------------------------------------------------------ N5b: people like to take them

## The head and the foot of each on the walking map as it is now: [[spot, height, spot, height], ...]. PlotField.walk_facts writes it; empty = he has none, and nothing here costs anything.
static var ends := []


## Who may walk over one of them does, where that is hardly further ("prefer" in stairs.json: at most so much more effort than the shortest way, `least`): the points of that way, last one first as
## Movers.route wants them, or [] = the shortest way it is. froms, tos: the ways on to the lanes at both ends (Households.hooks). Never down one and back up beside it: no spot comes twice.
static func way_over(hh: Households, froms: Array, tos: Array, least: float, a: Vector2, b: Vector2) -> PackedInt32Array:
	var most := minf(least * (1.0 + float(cfg.prefer.share)), least + float(cfg.prefer.most))
	var some := []                                             # [effort, the tree from where he comes on to it, that from where he leaves it, there, there]
	for F in _on_map(hh):
		var way := (F[2] as Vector2).distance_to(F[3])
		if minf(a.distance_to(F[2]) + b.distance_to(F[3]), a.distance_to(F[3]) + b.distance_to(F[2])) + way > most:   # (no way is shorter than the straight one)
			continue
		for up in 2:
			var on: Array = F[4 + up]
			var off: Array = F[5 - up]
			var e := Households.over(on[0], froms) + float(on[0][F[1 - up]]) + Households.over(off[0], tos)
			if e <= most:
				some.append([e, on, off, F[up], F[1 - up]])
	some.sort_custom(func(x, y): return x[0] < y[0])
	for s in some:
		if s[0] <= least + 0.01:                                   # (the shortest way goes over one as it is)
			return PackedInt32Array()
		var out := _back(s[2], tos)                                # from where he goes to the end of the steps ...
		out.append_array(_chain(s[1][1], s[4]).slice(1))                    # ... over them ...
		var first := _back(s[1], froms)                            # ... and back to where he comes from
		first.reverse()
		out.append_array(first.slice(1))
		var was := {}
		for i in out:
			was[i] = true
		if was.size() == out.size():
			return out
	return PackedInt32Array()


## The points from the best of `hooks` back to where the tree began.
static func _back(tree: Array, hooks: Array) -> PackedInt32Array:
	var best := -1
	var be := INF
	for hk in hooks:
		if float(tree[0][int(hk[0])]) + float(hk[1]) < be:
			be = float(tree[0][int(hk[0])]) + float(hk[1])
			best = int(hk[0])
	return _chain(tree[1], best)


static func _chain(prev: PackedInt32Array, i: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	while i >= 0:
		out.append(i)
		i = prev[i]
	return out


## Each on this map: [the point at its head, at its foot, where that is, where that is, all ways from its head, all from its foot] (Households.spread: two searches for each, kept with the map).
static func _on_map(hh: Households) -> Array:
	var key := "own %d" % ends.hash()
	if not hh._kept.has(key):
		var out := []
		for e in ends:
			var i := _point(hh, e[0], e[1])
			var j := _point(hh, e[2], e[3])
			if i >= 0 and j >= 0 and i != j and hh._net[i] == hh._net[j]:
				out.append([i, j, hh._p[i], hh._p[j], hh.spread([[i, 0.0]]), hh.spread([[j, 0.0]])])
		hh._kept[key] = out
	return hh._kept[key]


static func _point(hh: Households, at: Vector2, y: float) -> int:
	var best := -1
	var bd := 1.2
	for i in hh._points_near(at, float(Households.cfg.effort.max_off_lane)):
		var d := hh._p[i].distance_to(at) + absf(hh._y[i] - y)
		if d < bd:
			bd = d
			best = i
	return best


## The strip of ground a flight takes, wider and longer by `more`.
static func strip(top: Vector2, way: Vector2, long: float, half: float, more := 0.0) -> PackedVector2Array:
	var side := way.orthogonal() * (half + more)
	return PackedVector2Array([top + side, top + way * (long + more) + side, top + way * (long + more) - side, top - side])


static func meet(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	return not Geometry2D.intersect_polygons(a, b).is_empty()


## The spot of an edge (open, or a ring) nearest to p, and the way out there, evened over `by` metres to each side: [spot, out, how far]. turn = -1: out
## of a ring as QuayStone.outward gives it; 1 = the other side.
static func on_edge(line: PackedVector2Array, ring: bool, p: Vector2, by: float, turn: float) -> Array:
	var n := line.size()
	var best := Vector2.INF
	var bd := INF
	for i in (n if ring else n - 1):
		var q := Geometry2D.get_closest_point_to_segment(p, line[i], line[(i + 1) % n])
		var d := q.distance_squared_to(p)
		if d < bd:
			bd = d
			best = q
	if is_inf(bd):
		return []
	var out := Vector2.ZERO
	for i in (n if ring else n - 1):                             # (each piece counts by how much of it lies within `by`)
		var a := line[i]
		var b := line[(i + 1) % n]
		var t := b - a
		var l := t.length()
		if l < 0.001 or Geometry2D.get_closest_point_to_segment(best, a, b).distance_to(best) > by:
			continue
		t /= l
		var s := (best - a).dot(t)
		var h := sqrt(maxf(0.0, by * by - pow((best - a).cross(t), 2.0)))
		var share := minf(l, s + h) - maxf(0.0, s - h)
		if share > 0.0:
			out += Vector2(-t.y, t.x) * share * turn
	if out.length() < 0.05:
		return []
	return [best, out.normalized(), sqrt(bd)]
