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


## BW1 (28 Dec 2026): the middle line that the player's clicks make: straight from click to click, or curved, as a quay's edge is (Quay.line).
static func line(clicks: Array, bent: Array) -> Array:
	return Quay.line(clicks, bent).pts


## BW1: the same line with fewer points, no more than `few` metres off it: for whatever only has to know what stands where. (A straight wall is its own.)
static var _few := {}
static func plain(pts: Array) -> PackedVector2Array:
	ready()
	if pts.size() < 5:
		return PackedVector2Array(pts)
	var k := hash(pts)
	if not _few.has(k):
		if _few.size() > 200:
			_few = {}
		_few[k] = Quay.plainer(PackedVector2Array(pts), float(cfg.few), false)
	return _few[k]


## The outline of each straight run, grown by `extra` metres on every side: [[4 Vector2], ...].
## BW1: in a curve one run's outline ends where the next begins, without a gap on the outer side.
static func shapes(pts_: Array, extra := 0.0) -> Array:
	var pts := plain(pts_)
	var half := float(cfg.width) * 0.5 + extra
	var out := []
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		if a.distance_to(b) < 0.01:
			continue
		var d := (b - a).normalized()
		var n := Vector2(-d.y, d.x) * half
		var from := _corner(pts, i, half)
		var to := _corner(pts, i + 1, half)
		var a2 := a - d * extra
		var b2 := b + d * extra
		out.append([a2 + n if from == Vector2.ZERO else a + from, b2 + n if to == Vector2.ZERO else b + to, b2 - n if to == Vector2.ZERO else b - to, a2 - n if from == Vector2.ZERO else a - from])
	return out


## Where the edges of two runs of a curve meet, from the point between them; ZERO at an end and at a corner of 50 degrees or more.
static func _corner(pts: PackedVector2Array, i: int, half: float) -> Vector2:
	if i <= 0 or i >= pts.size() - 1:
		return Vector2.ZERO
	var u := (pts[i] - pts[i - 1]).normalized()
	var v := (pts[i + 1] - pts[i]).normalized()
	if u.dot(v) < 0.643:
		return Vector2.ZERO
	var m := (u + v).normalized()
	return Vector2(-m.y, m.x) * half / m.dot(u)


## The distance from a spot to the wall's middle line.
static func dist(pts: Array, q: Vector2) -> float:
	var best := INF
	for i in pts.size() - 1:
		best = minf(best, Geometry2D.get_closest_point_to_segment(q, pts[i], pts[i + 1]).distance_to(q))
	return best


## Why a wall along these points may not be built ("" = it may). height = the ground's height function (sea
## is below 0), others = outlines it may not cross (piers, docks, ramps, buildings), start_ok = whether its
## first point is on the shore or on a wall already there. BW1: clicks = the player's own points, where the line between them is a curve.
static func why(pts: Array, height: Callable, others: Array, start_ok: bool, clicks := []) -> String:
	ready()
	var W: Dictionary = cfg.words
	if pts.size() < 2:
		return str(W.first)
	if not start_ok:
		return str(W.start)
	var i := 0
	var from := 0
	for c in range(1, (clicks if clicks.size() > 1 else pts).size()):
		var run := PackedVector2Array([pts[from]])
		while from < pts.size() - 1:
			from += 1
			run.append(pts[from])
			if clicks.size() < 2 or pts[from] == clicks[c]:
				break
		if run[0].distance_to(run[-1]) < float(cfg.least_run):
			return str(W.short)
		var long := length(Array(run))
		var n := maxi(2, int(ceil(long / 1.0)))
		var dry := 0
		for k in range(1, n + 1):
			var q := BreakwallWay.at(run, long * k / n)
			var y := float(height.call(q))
			if y > 0.0:
				dry += 1
			if y < -float(cfg.max_depth):
				return str(W.deep)
		if float(dry) > float(n) * float(cfg.dry_share) + (1.0 if i == 0 else 0.0):
			return str(W.land)
		i += 1
	if tight(pts):
		return str(W.tight)
	if meets_itself(pts):
		return str(W.itself)
	for sh in shapes(pts):
		for o in others:
			if Plots._overlap(sh, o):
				return str(W.crosses)
	if length(pts) > float(cfg.most_m):
		return str(W.long)
	return ""


## BW1: does it bend round a curve so tight that its inner side would fold up? (A sharp corner between two straight runs does not count.)
static func tight(pts: Array) -> bool:
	for i in range(1, pts.size() - 1):
		var a := (pts[i - 1] as Vector2).distance_to(pts[i])
		var b := (pts[i] as Vector2).distance_to(pts[i + 1])
		var turn := absf(((pts[i] as Vector2) - (pts[i - 1] as Vector2)).angle_to((pts[i + 1] as Vector2) - (pts[i] as Vector2)))
		if turn > 0.01 and (turn < 0.35 or maxf(a, b) < 0.6) and minf(a, b) < 2.0 and (a + b) * 0.5 / turn < float(cfg.least_bend):
			return true
	return false


## BW1: does it come back to touch itself further along?
static func meets_itself(pts: Array) -> bool:
	var way := PackedVector2Array(pts)
	var long := length(pts)
	var at := PackedVector2Array()
	for k in floori(long / 2.0) + 1:
		at.append(BreakwallWay.at(way, k * 2.0))
	for i in at.size():
		for j in range(i + 7, at.size()):
			if at[i].distance_to(at[j]) < float(cfg.width) + 0.5:
				return true
	return false


## BW1: where a pier leaves a wall that stands: anywhere along it to either side, or from its outer end. pts = its middle line; side = where its harbour is (1 = to the
## right of its direction, -1 = to the left); inner, outer = how far its paving reaches to the harbour and to the open sea; from = the first metres of it, where it slopes to the
## land; open_end = no other wall goes on from its end; click = where the player clicked it, to = where the pier shall go.
## {"at": where the pier's planks begin (a little under the paving, so that nothing gapes), "dir", "how": "in", "out" or "end", "lip": metres along the pier until
## all of it is off the wall, "foot": the spot on the wall people come from, "edge": the wall's edge there}, or {} where it is too short for one.
static func join(pts: PackedVector2Array, side: float, inner: float, outer: float, from: float, open_end: bool, click: Vector2, to: Vector2) -> Dictionary:
	ready()
	var C: Dictionary = cfg.piers
	var long := length(Array(pts))
	var s: float = BreakwallWay.along(pts, click)[0]
	var end := pts[pts.size() - 1]
	var way := (end - pts[pts.size() - 2]).normalized()
	var right := Vector2(way.y, -way.x)
	var edge := Vector2.ZERO
	var normal := way
	var how := "end"
	var foot := end + right * side * (inner - outer) * 0.5
	var ahead := (to - end).dot(way)
	if open_end and s > long - float(C.end) and ahead > 0.0 and ahead >= absf((to - end).dot(right)) * 0.7:
		edge = foot + way * float(C.past)
		foot -= way * 1.2
	else:
		var low := from + float(C.clear)
		var high := long - (float(C.clear) if open_end else 3.0)
		if high < low:
			return {}
		s = clampf(s, low, high)
		var p := BreakwallWay.at(pts, s)
		var t := (BreakwallWay.at(pts, minf(long, s + 0.6)) - BreakwallWay.at(pts, maxf(0.0, s - 0.6))).normalized()
		right = Vector2(t.y, -t.x)
		var hand := 1.0 if (to - p).dot(right) >= 0.0 else -1.0
		how = "in" if hand == side else "out"
		normal = right * hand
		edge = p + normal * (inner if how == "in" else outer)
		foot = p + right * side * (inner - outer) * 0.5
	var turn := normal.angle_to(to - edge) if to.distance_to(edge) > 0.5 else 0.0
	turn = clampf(turn, -deg_to_rad(float(C.turn_most)), deg_to_rad(float(C.turn_most)))
	if absf(turn) < deg_to_rad(float(C.square)):
		turn = 0.0
	Piers.ready()
	var half := float(Piers.cfg.walk_width) * 0.5
	var back := tan(absf(turn)) * half + float(C.under)
	return {"at": edge - normal * back, "dir": normal.rotated(turn), "how": how, "lip": back / cos(turn) + tan(absf(turn)) * half, "foot": foot, "edge": edge}
