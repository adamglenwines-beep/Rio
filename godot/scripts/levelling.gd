class_name Levelling
## L1: piazza levelling. Rules only: nothing here draws.
## A well's piazza on a slope is a flat platform at one height. `pads` lists the platforms
## that stand; PlotField.height() reads them, so every rule (houses, lanes, stalls) sees the
## flattened ground. Numbers: data/levelling.json.

static var cfg := {}
static var pads: Array = []            # [{"at": Vector2, "r": float, "y": float}]
static var stands: Array = []          # N26: the terraces placed buildings stand on (Stands.pad), apart from the others: a new one is no reason to lay lanes and piazzas anew


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/levelling.json"))


## How far from the well the ground is flat.
static func radius(at = null) -> float:
	ready()
	Towns.ready()
	return (float(Towns.cfg.piazza_radius) if at == null else Towns.radius_at(at)) + float(cfg.margin)


## The spots whose heights describe the ground under a piazza at `at`: the centre and rings.
static func spots(at: Vector2) -> Array:
	var out := [at]
	for ring in [0.35, 0.7, 1.0]:
		for k in 12:
			var a := TAU * k / 12.0
			var r := (Towns.rim(at, a) + float(cfg.margin)) if at != null else radius(at)   # follow-on B: out to its own edge
			out.append(at + Vector2(cos(a), sin(a)) * r * ring)
	return out


## {"lo", "hi", "mean"} of the ground heights under a piazza.
static func spread(heights: Array) -> Dictionary:
	var lo := INF
	var hi := -INF
	var sum := 0.0
	for h in heights:
		lo = minf(lo, float(h))
		hi = maxf(hi, float(h))
		sum += float(h)
	return {"lo": lo, "hi": hi, "mean": sum / maxf(1.0, float(heights.size()))}


## The height a piazza is built at when the player has not chosen: the average ground.
static func default_y(heights: Array) -> float:
	return float(spread(heights).mean)


## The player's choice kept inside the ground's own range, and above the waves by the shore (G3; a piazza whose ground is as low as that on average may stay there).
static func clamp_y(heights: Array, y: float) -> float:
	ready()
	var s := spread(heights)
	return clampf(y, maxf(float(s.lo), minf(float(cfg.above_sea), float(s.mean))), float(s.hi))


## Stone it takes to level the ground with these heights at height `y`: more on steeper ground.
static func cost(heights: Array, y: float) -> int:
	ready()
	if heights.is_empty():
		return 0
	var work := 0.0
	for h in heights:
		work += absf(float(h) - y)
	work /= float(heights.size())
	if work < float(cfg.free_under):
		return 0
	return mini(int(cfg.stone_most), maxi(1, int(round(work * float(cfg.stone_per_metre)))))


## G3 (v1.356): a platform that stood at `was` now stands at `now`: what stands on it goes up or down with it. `on_it`(thing) -> is it on that platform?
## What stands higher or lower than the platform did (a building on a stone base, partly on the slope beside it) stays where it is.
static func carry(things: Array, was: float, now: float, on_it: Callable) -> void:
	ready()
	for o in things:
		if o.has("y") and absf(float(o.y) - was) <= float(cfg.stands_within) and on_it.call(o):
			o["y"] = float(o.y) + now - was


## The ground height at a spot once the platforms are in: `ground` unless a platform is there.
static var _near := {}                  # v1.274: the 32 m squares a platform reaches into (most ground has none near)
static var _near_for := 0
static var turn := 0                    # goes up each time (N20: cart roads look whether the ground is still as they knew it)
static func pads_new() -> void:
	_near = {}
	turn += 1
	var nth := -1
	for p in pads + stands:
		nth += 1
		var r := float(p.r) + 0.5
		for ix in range(floori((p.at.x - r) / 32.0), floori((p.at.x + r) / 32.0) + 1):
			for iz in range(floori((p.at.y - r) / 32.0), floori((p.at.y + r) / 32.0) + 1):
				_near.get_or_add(Vector2i(ix, iz), [[], []])[0 if nth < pads.size() else 1].append(p)   # O15 trial: which ones
	_near_for = pads.size() + stands.size()


## V10 (26 Dec 2026): may the ground be levelled near this spot?
static func near(p: Vector2) -> bool:
	return pads.size() + stands.size() > 0 and (_near_for != pads.size() + stands.size() or _near.has(Vector2i(floori(p.x / 32.0), floori(p.y / 32.0))))


static func apply(x: float, z: float, ground: float) -> float:
	if _near_for == pads.size() + stands.size() and not _near.has(Vector2i(floori(x / 32.0), floori(z / 32.0))):
		return ground
	var by := [pads, stands]
	if Cheap.on and _near_for == pads.size() + stands.size():
		by = _near[Vector2i(floori(x / 32.0), floori(z / 32.0))]
	for p in by[0]:
		var at: Vector2 = p.at
		var dx := x - at.x
		var dz := z - at.y
		if p.has("poly"):                                        # follow-on B: a piazza shaped by the ground
			if dx * dx + dz * dz <= float(p.r) * float(p.r) and Geometry2D.is_point_in_polygon(Vector2(x, z), p.poly):
				return float(p.y)
			continue
		if dx * dx + dz * dz <= float(p.r) * float(p.r):
			return float(p.y)
	for p in by[1]:                                             # N26
		if (p.at as Vector2).distance_squared_to(Vector2(x, z)) <= float(p.r) * float(p.r) and Geometry2D.is_point_in_polygon(Vector2(x, z), p.poly):
			return float(p.y)
	return ground


## N26: the buildings' terraces beside a lane, for what is remembered of it.
static func stands_by(pts: PackedVector2Array) -> Array:
	return stands.filter(func(q: Dictionary) -> bool:
		var far := float(q.r) + 6.0
		for p in pts:
			if p.distance_squared_to(q.at) < far * far:
				return true
		return false).map(func(q: Dictionary) -> Array: return [q.at, q.y, q.poly])


## N26: is this spot on levelled ground (a piazza, a quay, a building's terrace)?
static func on_pad(p: Vector2) -> bool:
	return absf(apply(p.x, p.y, 100000.0) - 100000.0) > 0.001


## Does a drop of this many metres at the platform's edge get a flight of steps?
static func wants_steps(drop: float) -> bool:
	ready()
	return drop >= float(cfg.steps_from)


## And a retaining wall?
static func wants_wall(drop: float) -> bool:
	ready()
	return absf(drop) >= float(cfg.wall_from)
