class_name Breakwall
extends RefCounted
## Live goods plan L4 (v1.221): a stone breakwall in the sea, drawn by clicks as straight runs (an L, say).
## Rules only: its outline, length, cost, refund and the checks on where it may go. A placeholder look
## (grey boxes) is drawn by plot_field. Numbers and words in data/breakwall.json. Boats steer round it
## (SeaLanes blocks for route boats; fishing and anchovy boats keep their course clear of it).

static var cfg := {}
static var on := true                  # Test tools / --nobreakwall


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/breakwall.json"))


## How long a wall is, along all its runs.
static func length(pts: Array) -> float:
	var m := 0.0
	for i in pts.size() - 1:
		m += (pts[i] as Vector2).distance_to(pts[i + 1])
	return m


## What a wall of this length costs: stone_per stone for every per_m metres, rounded up.
static func cost(metres: float) -> Dictionary:
	ready()
	return {"stone": int(ceil(metres / float(cfg.per_m) - 0.001)) * int(cfg.stone_per), "wood": 0, "coin": 0}


## The part that comes back when it is taken away.
static func back(paid: Dictionary, share: float) -> Dictionary:
	return {"stone": int(floor(float(paid.get("stone", 0)) * share)), "wood": 0, "coin": 0}


## The outline of each straight run, grown by `extra` metres on every side: [[4 Vector2], ...].
static func shapes(pts: Array, extra := 0.0) -> Array:
	ready()
	var half := float(cfg.width) * 0.5 + extra
	var out := []
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		if a.distance_to(b) < 0.01:
			continue
		var d := (b - a).normalized()
		var n := Vector2(-d.y, d.x) * half
		var a2 := a - d * extra
		var b2 := b + d * extra
		out.append([a2 + n, b2 + n, b2 - n, a2 - n])
	return out


## The distance from a spot to the wall's middle line.
static func dist(pts: Array, q: Vector2) -> float:
	var best := INF
	for i in pts.size() - 1:
		best = minf(best, Geometry2D.get_closest_point_to_segment(q, pts[i], pts[i + 1]).distance_to(q))
	return best


## Why a wall along these points may not be built ("" = it may). height = the ground's height function (sea
## is below 0), others = outlines it may not cross (piers, docks, ramps, buildings), start_ok = whether its
## first point is on the shore or on a wall already there.
static func why(pts: Array, height: Callable, others: Array, start_ok: bool) -> String:
	ready()
	var W: Dictionary = cfg.words
	if pts.size() < 2:
		return str(W.first)
	if not start_ok:
		return str(W.start)
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		if a.distance_to(b) < float(cfg.least_run):
			return str(W.short)
		var n := maxi(2, int(ceil(a.distance_to(b) / 1.0)))
		var dry := 0
		for k in range(1, n + 1):
			var q := a.lerp(b, float(k) / n)
			var y := float(height.call(q))
			if y > 0.0:
				dry += 1
			if y < -float(cfg.max_depth):
				return str(W.deep)
		if float(dry) > float(n) * float(cfg.dry_share) + (1.0 if i == 0 else 0.0):
			return str(W.land)
	for sh in shapes(pts):
		for o in others:
			if Plots._overlap(sh, o):
				return str(W.crosses)
	if length(pts) > float(cfg.most_m):
		return str(W.long)
	return ""
