extends RefCounted
## N5 (28 Dec 2026, Adam: "would love to add a staircase here"): the stairs the player placed himself, as a list, and what is saved of them. Rules only.
## Numbers and words: data/stairs.json. What they are in the town, and the tool: scripts/stairs_tool.gd. Used by preload, without a class_name.
##
## One: {"on": what its edge belongs to ("pad" = a piazza, "quay", "lane", "terrace"), "at": the head of the steps, "in": the way down, "out" (only where they go down along
## the wall from a landing: the way out from the edge), "ramp" (made into a ramp: its numbers, as RampGround.keep gives them; not on a piazza, whose ramps are in Ramps.made), "shape" (ST2: where it is not of the plain kind: scripts/stair_shape.gd), "stone": what was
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
	return made.map(mark_out)


## One of them as it is saved, and back again.
static func mark_out(m: Dictionary) -> Dictionary:
	var o := {"on": m.on, "at": [m.at.x, m.at.y], "in": [m["in"].x, m["in"].y], "stone": m.stone, "parts": m.parts, "town": m.town}
	if m.has("out"):
		o["out"] = [m.out.x, m.out.y]
	if m.has("shape"):                                             # ST2
		o["shape"] = m.shape
	if m.has("now"):                                               # (TH1: the way they go while his own shape does not fit)
		o["now"] = m.now
	if m.has("ramp"):
		o["ramp"] = m.ramp.merged({"at": [m.ramp.at.x, m.ramp.at.y]}, true)
	return o


static func from_save(list) -> void:
	reset()
	for e in (list if list is Array else []):
		add(mark_in(e))


static func mark_in(e: Dictionary) -> Dictionary:
	var m := {"on": str(e.on), "stone": int(e.stone), "parts": e.get("parts", {}), "town": int(e.town)}
	for k in ["at", "in", "out"]:
		if e.has(k):
			m[k] = Vector2(float(e[k][0]), float(e[k][1]))
	for k in ["shape", "now"]:                                      # ST2, TH1
		if e.has(k):
			m[k] = {"go": str(e[k].go), "wide": str(e[k].wide), "sides": str(e[k].sides)}
			if e[k].has("n1"):
				m[k]["n1"] = int(e[k].n1)
	if e.has("ramp"):
		m["ramp"] = (e.ramp as Dictionary).merged({"at": Vector2(float(e.ramp.at[0]), float(e.ramp.at[1]))}, true)
	return m


## wide = how wide they are, as a share of the usual width there (ST2: a step half as wide again takes half as much stone again).
static func stone_for(steps: int, wide := 1.0) -> int:
	return maxi(1, ceili(steps * wide * float(cfg.stone_per_step) - 0.01))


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
