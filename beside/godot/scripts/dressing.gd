class_name Dressing
## V2: where pots stand on a piazza, on its steps and round its well, by rule. Numbers and
## pieces: data/dressing.json. No drawing here: plot_field.gd puts the pieces in.

static var cfg := {}
static var on := true


static func ready() -> void:
	if not cfg.is_empty():
		return
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/dressing.json"))
	on = bool(cfg.on)


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l := ab.length_squared()
	if l < 0.000001:
		return p.distance_to(a)
	return p.distance_to(a + ab * clampf((p - a).dot(ab) / l, 0.0, 1.0))


## How far `p` is from the middle of the nearest lane. `lanes`: each a list of points.
static func lane_dist(p: Vector2, lanes: Array) -> float:
	var best := INF
	for ln in lanes:
		for i in range(1, ln.size()):
			best = minf(best, _seg_dist(p, ln[i - 1], ln[i]))
	return best


## How far `p` is from the nearest house wall; 0 inside a house. `walls`: each house's outline.
static func wall_dist(p: Vector2, walls: Array) -> float:
	var best := INF
	for poly in walls:
		if Geometry2D.is_point_in_polygon(p, PackedVector2Array(poly)):
			return 0.0
		for i in poly.size():
			best = minf(best, _seg_dist(p, poly[i], poly[(i + 1) % poly.size()]))
	return best


## Why a spot may not have a pot ("" = it may).
static func blocked(p: Vector2, lanes: Array, walls: Array, things: Array, rise: float) -> String:
	ready()
	var P: Dictionary = cfg.piazza
	if lane_dist(p, lanes) < float(P.lane_clear):
		return "lane"
	if wall_dist(p, walls) < float(P.wall_clear):
		return "wall"
	for t in things:
		if p.distance_to(t) < float(P.thing_clear):
			return "thing"
	if absf(rise) > float(P.slope_most):
		return "slope"
	return ""


static func share(level: int) -> float:
	ready()
	var s: Array = cfg.piazza.share
	return float(s[clampi(level, 1, s.size()) - 1])


static func _allowed(list: Array, level: int) -> Array:
	return list.filter(func(e): return int(e[2]) <= level)


## The pots round a piazza's rim: [{at, prop, variant, yaw (degrees), gate}].
## `level`: the town's level (1 to 6). `rise_at`: (Vector2) -> metres the ground there is above
## the piazza's middle (0 everywhere on flat or levelled ground).
static func piazza(at: Vector2, r: float, level: int, seed: int, lanes: Array, walls: Array, things: Array, rise_at := Callable(), rim := Callable()) -> Array:
	ready()
	var out := []
	if not on:
		return out
	var P: Dictionary = cfg.piazza
	var ring := r - float(P.inset)
	var n := maxi(6, int(floor(TAU * ring / float(P.spacing))))
	var why := []
	for k in n:
		var a := TAU * k / n
		var p := at + Vector2(cos(a), sin(a)) * ((float(rim.call(a)) - float(P.inset)) if rim.is_valid() else ring)   # follow-on B: along its own edge
		why.append(blocked(p, lanes, walls, things, float(rise_at.call(p)) if rise_at.is_valid() else 0.0))
	var free := []
	var gates := []
	for k in n:
		if why[k] != "":
			continue
		if why[(k + 1) % n] == "lane" or why[(k + n - 1) % n] == "lane":
			gates.append(k)
		else:
			free.append(k)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "piazza pots"])
	var want := int(round((free.size() + gates.size()) * share(level)))
	var tall := _allowed(P.gate, level)
	var small := _allowed(P.pieces, level)
	if small.is_empty():
		return out
	var order := []                                          # lane mouths first, then the rest in a shuffled order
	order.append_array(gates)
	var rest := free.duplicate()
	for i in range(rest.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var tmp = rest[i]
		rest[i] = rest[j]
		rest[j] = tmp
	order.append_array(rest)
	for k in order:
		if out.size() >= want:
			break
		var a: float = TAU * float(k) / n
		var gate: bool = k in gates and not tall.is_empty()
		var pick: Array = tall[rng.randi() % tall.size()] if gate else small[rng.randi() % small.size()]
		out.append({"at": at + Vector2(cos(a), sin(a)) * ring, "prop": pick[0], "variant": pick[1], "gate": gate,
			"yaw": rad_to_deg(atan2(-cos(a), -sin(a)))})          # facing the piazza's middle
	return out


## Small pots on a flight of `count` steps going out from `top` along `out` (unit), each tread
## `tread` deep and `rise` lower than the last, the flight `width` wide: [{at, drop, prop, variant}].
## `drop` = metres below the top landing. The middle of the flight stays free.
static func flight(top: Vector2, dir: Vector2, count: int, tread: float, rise: float, width: float, level: int, seed: int, inset := -1.0) -> Array:
	ready()
	var out := []
	var S: Dictionary = cfg.steps
	if not on or level < int(S.from_level):
		return out
	var side := Vector2(-dir.y, dir.x) * (width * 0.5 - (inset if inset >= 0.0 else float(S.inset)))   # PL2: further in when the flight has stone sides
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "step pots"])
	var k := 0
	for i in range(1, count + 1, int(S.every)):
		var pick: Array = S.pieces[rng.randi() % (S.pieces as Array).size()]
		out.append({"at": top + dir * ((i - 0.5) * tread) + side * (1.0 if k % 2 == 0 else -1.0), "drop": i * rise, "prop": pick[0], "variant": pick[1]})
		k += 1
	return out


## Bowls round the well's foot, on the diagonals between the lanes that come in.
static func well(at: Vector2, level: int, seed: int, lanes: Array) -> Array:
	ready()
	var out := []
	var W: Dictionary = cfg.well
	if not on or level < int(W.from_level):
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "well pots"])
	var n := int(W.count)
	var turn := rng.randf() * TAU
	for k in n:
		var a := turn + TAU * k / n
		var p := at + Vector2(cos(a), sin(a)) * float(W.r)
		if lane_dist(p, lanes) < 1.2:
			continue
		var pick: Array = W.pieces[rng.randi() % (W.pieces as Array).size()]
		out.append({"at": p, "prop": pick[0], "variant": pick[1], "yaw": rng.randf() * 360.0})
	return out


## The clay colour put on a pot's terracotta, or {} when the rule is off.
static func clay_slots(clay: Color) -> Dictionary:
	ready()
	if not on or not bool(cfg.clay.on):
		return {}
	return {"Terracotta": clay, "TerracottaAged": clay.darkened(float(cfg.clay.aged))}
