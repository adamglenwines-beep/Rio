class_name GoatHerd
extends RefCounted
## GOAT1 (30 Dec 2026): what the goats of one pen do. Rules only, no drawing: where each one stands, which way it looks, how it moves. They graze, walk about, climb on a rock, lie down at
## noon and spend the night in the shed. Never saved: a herd is worked out from its pen and the hour whenever somebody looks at it (settle). Numbers: data/goats.json `day`, `go`.
##
## The pen: `poly` (its plot), `floor` (the small level floor with the shed on it: {"poly", "y"}), `shed` (the shed's outline), `solid` (what else stands there), `rocks` ([{"at", "r", "top", "steps": [[which way, how far off its middle, how high], ...]}]; steps: where a goat can put its front feet),
## `gate` ([its middle, the way out]). Everywhere else the ground is as the hill has it. Between the hill and the floor a goat hops, at the place where the two are nearest to each other.

var poly: PackedVector2Array
var floor_: Dictionary
var shed: PackedVector2Array
var solid: Array = []
var rocks: Array = []
var gate: Array = []
var land: Callable                          # the ground's height at a spot
var rock := Callable()                      # does a cliff's rock stand there? (none: nowhere)
var goats: Array = []                       # {"at": Vector2, "y", "yaw", "slope": Vector2 (how much it rises a metre, to x and z), "does", "left": seconds, "way": [Vector3], "w": metres gone on it, "hops": ..., "phase", "walk", "head", "lie", "coat", "size", "cell", "speed"}
var hop := []                               # [the spot on the hill, the spot on the floor]
var beds: Array = []                        # the places in the shed, the ones at the back first
var _net := PackedVector2Array()            # open spots all over the hill of the pen (_round)
var _links := {}                            # which two of them see each other
var _homely := {}                             # the ones from which one can walk to the shed (their numbers)
var _free := {}                             # how much room it wants -> the outlines within which it may stand, and those within which it may not (open_at)
var _rng := RandomNumberGenerator.new()
var _t: Vector2                             # along the shed, and out of its door
var _o: Vector2
var _box: Rect2


static func cfg() -> Dictionary:
	Goats.ready()
	return Goats.cfg


func _init(pen: Dictionary, n: int, of_seed: int, height: Callable) -> void:
	poly = pen.poly
	floor_ = pen.floor
	shed = pen.shed
	solid = pen.get("solid", [])
	rocks = pen.get("rocks", [])
	gate = pen.gate
	land = height
	rock = pen.get("rock", Callable())
	_rng.seed = of_seed
	_box = Quay.box_of(poly)
	# (the shed's outline begins at its front left corner, seen from the one who looks at its door from inside: own_plot.gd _rect)
	_t = (shed[1] - shed[0]).normalized()
	_o = (shed[0] - shed[3]).normalized()
	_find_hop()
	_find_beds()
	var L: Array = cfg().look.often
	var order := range(n)                                         # (a small herd is mixed too: the coats are dealt out, not thrown for)
	for i in range(n - 1, 0, -1):
		var j := _rng.randi() % (i + 1)
		var was = order[i]
		order[i] = order[j]
		order[j] = was
	for i in n:
		var coat := 0
		var u := (float(order[i]) + _rng.randf()) / n
		for k in L.size():
			u -= float(L[k])
			if u <= 0.0:
				coat = k
				break
		var S: Array = cfg().look.size
		goats.append({"at": _box.get_center(), "y": 0.0, "yaw": 0.0, "slope": Vector2.ZERO, "does": "stand", "left": 0.0, "way": [], "w": 0.0, "phase": _rng.randf(), "walk": 0.0, "head": 0.0, "lie": 0.0,
			"coat": coat, "size": _rng.randf_range(float(S[0]), float(S[1])), "cell": i, "early": _rng.randf(), "speed": _rng.randf_range(0.85, 1.15)})
	_add_young(n)


## One or two young goats after the grown ones, each with a grown one it stays near ("mother": its number) and in her coat. Only for the look: Goats.goats_of, the milk and the cards know nothing of them.
func _add_young(n: int) -> void:
	var Y: Dictionary = cfg().young
	var many := 0 if n < 2 or not bool(Y.on) else (1 if n < int(Y.two_from) else 2)
	beds = beds.slice(0, n) if many > 0 else beds                  # (their places in the shed: one row before the grown ones)
	for k in many:
		var m := k * (n / 2)
		var M: Dictionary = goats[m]
		goats.append({"at": _box.get_center(), "y": 0.0, "yaw": 0.0, "slope": Vector2.ZERO, "does": "stand", "left": 0.0, "way": [], "w": 0.0, "phase": _rng.randf(), "walk": 0.0, "head": 0.0, "lie": 0.0,
			"coat": M.coat, "size": float(Y.size) * _rng.randf_range(0.94, 1.06), "cell": n + k, "early": M.early, "speed": float(M.speed) * float(Y.quick), "mother": m})
		var B: Dictionary = cfg().beds
		beds.append((shed[0] + shed[2]) * 0.5 + _t * (k * 2 - 1) * float(B.long) - _o * (float(B.back) - (ceilf(n / float(B.across)) + 0.5) * float(B.deep)))


## Where the grown goat of a young one is, or is going to.
func _by_her(g: Dictionary) -> Vector2:
	var M: Dictionary = goats[int(g.mother)]
	return M.get("to", M.at)


func _strayed(g: Dictionary) -> bool:
	return g.has("mother") and (g.at as Vector2).distance_to(_by_her(g)) > float(cfg().young.far)


# ------------------------------------------------------------------ the ground

func on_floor(p: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(p, floor_.poly)


func height(p: Vector2) -> float:
	return float(floor_.y) if on_floor(p) else float(land.call(p))


## May a goat stand here? (with its whole body: `by` metres from the wall and all that stands there)
func open_at(p: Vector2, by := -1.0) -> bool:
	var r := float(cfg().go.room) if by < 0.0 else by
	if not _free.has(r):
		_free[r] = _outlines(r)
	var O: Array = _free[r]
	var within := false
	for q: PackedVector2Array in O[0]:
		within = within or Geometry2D.is_point_in_polygon(p, q)
	if not within:
		return false
	for q: PackedVector2Array in O[1]:
		if Geometry2D.is_point_in_polygon(p, q):
			return false
	for R in rocks:
		if (R.at as Vector2).distance_to(p) < float(R.r) + r * 0.6:
			return false
	for q: PackedVector2Array in O[2]:                                 # (not half on the floor)
		if Geometry2D.is_point_in_polygon(p, q) and not O[3].any(func(w): return Geometry2D.is_point_in_polygon(p, w)):
			return false
	if rock.is_valid():
		if rock.call(p):
			return false
		for k in 4:
			if rock.call(p + Vector2.from_angle(k * PI * 0.5 + 0.4) * (r + 0.35)):
				return false
	return true


## [the pen without a strip along its wall, the shed and what stands there with a strip round them, the floor with one, the floor without one]: worked out once for each width.
func _outlines(r: float) -> Array:
	var no := Geometry2D.offset_polygon(shed, r * 0.9, Geometry2D.JOIN_ROUND)
	for q in solid:
		no.append_array(Geometry2D.offset_polygon(PackedVector2Array(q), r * 0.75, Geometry2D.JOIN_ROUND))
	return [Geometry2D.offset_polygon(poly, -r, Geometry2D.JOIN_ROUND), no, Geometry2D.offset_polygon(floor_.poly, r * 0.8, Geometry2D.JOIN_ROUND), Geometry2D.offset_polygon(floor_.poly, -r * 0.8, Geometry2D.JOIN_ROUND)]


## Is the straight way between two spots clear, on one and the same ground?
func clear(a: Vector2, b: Vector2) -> bool:
	if on_floor(a) != on_floor(b):
		return false
	var n := maxi(1, ceili(a.distance_to(b) / 0.4))
	var was := height(a)
	for i in range(1, n + 1):
		var p := a.lerp(b, float(i) / n)
		if not open_at(p, float(cfg().go.pass)):
			return false
		var y := height(p)
		if absf(y - was) > a.distance_to(b) / n * float(cfg().go.steepest):
			return false
		was = y
	return true


## Where one gets from the hill on to the floor before the shed: the two spots, a hop apart, that are nearest in height.
func _find_hop() -> void:
	hop = []
	var all := []
	var door := (shed[0] + shed[1]) * 0.5 + _o * float(cfg().beds.front)
	var F: PackedVector2Array = floor_.poly
	for i in F.size():
		var a := F[i]
		var b := F[(i + 1) % F.size()]
		var o := (b - a).orthogonal().normalized()
		if Geometry2D.is_point_in_polygon((a + b) * 0.5 + o * 0.05, F):
			o = -o
		var n := maxi(2, ceili(a.distance_to(b) / 0.3))
		for j in range(1, n):
			var p := a.lerp(b, float(j) / n)
			var out := p + o * 0.75
			var inn := p - o * 0.55
			if not open_at(out, 0.42) or not open_at(inn, 0.40) or not on_floor(inn):
				continue
			if clear(inn, door):
				all.append([absf(float(land.call(out)) - float(floor_.y)), out, inn])
	all.sort_custom(func(x, y): return x[0] < y[0])
	if not all.is_empty():
		hop = [all[0][1], all[0][2]]
	# the lowest hop there is a way to from the gate; if there is none, the one that most of the pen can walk to
	_lay_net()
	var tried := []
	for e in all:
		if tried.size() < 14 and not tried.any(func(q): return (q[1] as Vector2).distance_to(e[1]) < 0.8):
			tried.append(e)
	var groups := [_all_from(_seen(gate_in()))]
	for e in tried:
		if _sees(groups[0], e[1]) or clear(gate_in(), e[1]):
			hop = [e[1], e[2]]
			_homely = groups[0] if _sees(groups[0], e[1]) else _all_from(_seen(e[1]))
			return
	var done := (groups[0] as Dictionary).duplicate()
	groups = []
	for i in _net.size():
		if not done.has(i):
			groups.append(_all_from([i]))
			done.merge(groups[-1])
	groups.sort_custom(func(x, y): return x.size() > y.size())
	for g in groups:
		for e in tried:
			if _sees(g, e[1]):
				hop = [e[1], e[2]]
				_homely = g
				return


## Open spots all over the hill of the pen, closer in a small one.
func _lay_net() -> void:
	var by := _net_step()
	var z := _box.position.y + by * 0.4
	var row := 0
	while z < _box.end.y:
		var x := _box.position.x + by * (0.3 if row % 2 == 0 else 0.8)
		while x < _box.end.x:
			if open_at(Vector2(x, z), float(cfg().go.pass)) and not on_floor(Vector2(x, z)):
				_net.append(Vector2(x, z))
			x += by
		z += by
		row += 1


func _net_step() -> float:
	return minf(float(cfg().go.net), maxf(1.1, _box.size.length() / 12.0))


## The spots of the net that can be walked to straight from here.
func _seen(p: Vector2) -> Array:
	var out := []
	for i in _net.size():
		if p.distance_to(_net[i]) < _net_step() * 1.7 and clear(p, _net[i]):
			out.append(i)
	return out


## Is there one of these spots that can be walked to straight from here?
func _sees(of: Dictionary, p: Vector2) -> bool:
	for i: int in of:
		if p.distance_to(_net[i]) < _net_step() * 1.7 and clear(p, _net[i]):
			return true
	return false


## All the spots one gets to from these.
func _all_from(first: Array) -> Dictionary:
	var out := {}
	for i in first:
		out[i] = true
	var next := first.duplicate()
	while not next.is_empty():
		var i: int = next.pop_back()
		for j in _net.size():
			if not out.has(j) and _net[i].distance_to(_net[j]) <= _net_step() * 1.7 and _linked(i, j):
				out[j] = true
				next.append(j)
	return out


func _linked(i: int, j: int) -> bool:
	var key := Vector2i(mini(i, j), maxi(i, j))
	if not _links.has(key):
		_links[key] = clear(_net[i], _net[j])
	return _links[key]


## Can one walk to the shed from here?
func can_go_home(p: Vector2) -> bool:
	return hop.is_empty() or on_floor(p) or _sees(_homely, p) or clear(p, hop[0])


## Three side by side and four deep, looking along the shed: the ones at the back first.
func _find_beds() -> void:
	beds = []
	var B: Dictionary = cfg().beds
	var mid := (shed[0] + shed[2]) * 0.5
	for r in int(B.rows):
		for c in int(B.across):
			beds.append(mid + _t * (c - (int(B.across) - 1) * 0.5) * float(B.long) - _o * (float(B.back) - (r + 0.5) * float(B.deep)))


# ------------------------------------------------------------------ the day

## What the herd does at this hour: "graze", "noon" or "night". early (0 to 1): each goat has its own moment.
static func time_of(hour: float, early: float) -> String:
	var D: Dictionary = cfg().day
	var h := hour + (0.5 - early) * float(D.spread)
	if h < float(D.up) or h >= float(D.shed):
		return "night"
	return "noon" if h >= float(D.lie[0]) and h < float(D.lie[1]) else "graze"


## All of them where they are at this hour, at once: when somebody comes to look, and when the time has jumped.
func settle(hour: float) -> void:
	for i in goats.size():
		var g: Dictionary = goats[i]
		g.way = []
		g.w = 0.0
		g.walk = 0.0
		g.head = 0.0
		g.lie = 0.0
		g.erase("next")
		g.does = "stand"
		if time_of(hour, float(g.early)) == "night" and i < beds.size():
			_bed(g, i)
		else:
			var p = null
			for k in 6:                                              # (from where it can walk home)
				p = _spot(g, _rng.randf() < 0.3)
				if p != null and can_go_home(p):
					break
				p = null
			_put(g, p if p != null else (hop[0] if not hop.is_empty() else gate_in()))
			g.yaw = _along(g.at)
			if time_of(hour, float(g.early)) == "noon" and _rng.randf() < float(cfg().day.lying):
				g.does = "lie"
				g.lie = 1.0
			elif _rng.randf() < 0.6:
				g.does = "graze"
				g.head = 1.0
		g.left = _rng.randf_range(0.5, 6.0)


func _bed(g: Dictionary, i: int) -> void:
	g.at = beds[i]
	g.y = float(floor_.y)
	g.slope = Vector2.ZERO
	g.yaw = atan2(_t.x, _t.y) + (PI if (i * 7 + 3) % 5 < 2 else 0.0)
	g.does = "night"
	g["in"] = true
	g.lie = 1.0 if i % 3 != 1 else 0.0


func gate_in() -> Vector2:
	return (gate[0] as Vector2) - (gate[1] as Vector2) * 1.2


func _put(g: Dictionary, p: Vector2) -> void:
	g.at = p
	g.y = height(p)
	g.slope = _slope(p)
	g.erase("in")
	g.erase("on")


## How the ground rises at a spot (to x and to z), no more than a goat's legs make up for.
func _slope(p: Vector2) -> Vector2:
	if on_floor(p):
		return Vector2.ZERO
	var s := Vector2(float(land.call(p + Vector2(0.3, 0))) - float(land.call(p - Vector2(0.3, 0))), float(land.call(p + Vector2(0, 0.3))) - float(land.call(p - Vector2(0, 0.3)))) / 0.6
	return s.limit_length(float(cfg().go.lean))


## Looking along the hill rather than up or down it: so a goat stands on steep ground.
func _along(p: Vector2) -> float:
	var s := _slope(p)
	if s.length() < 0.12:
		return _rng.randf() * TAU
	var d := s.orthogonal().normalized() * (1.0 if _rng.randf() < 0.5 else -1.0)
	return atan2(d.x, d.y) + _rng.randf_range(-0.45, 0.45)


## A free spot to go to: near by, or anywhere in the pen; null = none was found.
func _spot(g: Dictionary, near: bool):
	for k in 24:
		var p := _box.position + Vector2(_rng.randf(), _rng.randf()) * _box.size
		if near and k < 12:
			p = (g.at as Vector2) + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.8, 3.0)
		if g.has("mother"):                                        # (a young one: beside its grown one)
			p = _by_her(g) + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(float(cfg().young.near[0]), float(cfg().young.near[1]))
		if on_floor(p) and _rng.randf() < 0.8 or not open_at(p):
			continue
		if goats.any(func(o): return not is_same(o, g) and (o.get("to", o.at) as Vector2).distance_to(p) < float(cfg().young.apart if g.has("mother") else cfg().go.apart)):
			continue
		return p
	return null


# ------------------------------------------------------------------ on the way

## Walk to a spot: a list of straight pieces, round what is in the way, with a hop on to the floor or off it. false = there is no way.
func _go(g: Dictionary, to: Vector2, then: String) -> bool:
	var W := _way(g.at, to) if not g.has("on") else _off(g, to)
	if W.is_empty():
		return false
	g.way = W
	g.w = 0.0
	g["to"] = to
	g["next"] = then
	g.does = "go"
	return true


## [[from, to, "" or "hop", the heights along it], ...]
func _way(a: Vector2, b: Vector2) -> Array:
	if on_floor(a) != on_floor(b):
		if hop.is_empty():
			return []
		var h := hop if on_floor(b) else [hop[1], hop[0]]
		var one := _way(a, h[0]) if a.distance_to(h[0]) > 0.05 else [[]]
		var two := _way(h[1], b) if b.distance_to(h[1]) > 0.05 else [[]]
		if one.is_empty() or two.is_empty():
			return []
		return (one + [_piece(h[0], h[1], "hop")] + two).filter(func(e): return not e.is_empty())
	if clear(a, b):
		return [_piece(a, b, "")]
	var best := INF
	var via := Vector2.INF
	var mid := (a + b) * 0.5
	var far := maxf(a.distance_to(b) * 0.8, 3.0)
	for k in 26:                                                  # round one corner
		var p := mid + Vector2.from_angle(k * 2.4) * far * sqrt((k + 1) / 26.0) * 1.3
		var l := a.distance_to(p) + p.distance_to(b)
		if l < best and open_at(p, float(cfg().go.pass)) and clear(a, p) and clear(p, b):
			best = l
			via = p
	return _round(a, b) if via == Vector2.INF else [_piece(a, via, ""), _piece(via, b, "")]


## Round more than one corner: from stone to stone of a net of open spots. What lies between two of them is looked at only when a goat asks, and then kept.
func _round(a: Vector2, b: Vector2) -> Array:
	if on_floor(a):
		return []
	var reach := _net_step() * 1.7
	var from := {}                                                # spot -> the one before it
	var cost := {}
	var open := {}
	for i in _net.size():
		var d := a.distance_to(_net[i])
		if d < reach and clear(a, _net[i]):
			cost[i] = d
			open[i] = d + b.distance_to(_net[i])
			from[i] = -1
	while not open.is_empty():
		var i: int = open.keys()[0]
		for k in open:
			if open[k] < open[i]:
				i = k
		open.erase(i)
		if b.distance_to(_net[i]) < reach and clear(_net[i], b):
			var pts := [b]
			while i >= 0:
				pts.push_front(_net[i])
				i = from[i]
			pts.push_front(a)
			var out := []
			for k in pts.size() - 1:
				out.append(_piece(pts[k], pts[k + 1], ""))
			return out
		for j in _net.size():
			var d: float = _net[i].distance_to(_net[j])
			if j == i or d > reach or cost.get(j, INF) <= cost[i] + d:
				continue
			if _linked(i, j):
				cost[j] = cost[i] + d
				open[j] = cost[j] + b.distance_to(_net[j])
				from[j] = i
	return []


func _piece(a: Vector2, b: Vector2, how: String) -> Array:
	var hs := PackedFloat32Array()
	var n := 1 if how == "hop" else maxi(1, ceili(a.distance_to(b) / 0.5))
	for i in n + 1:
		hs.append(height(a.lerp(b, float(i) / n)))
	return [a, b, how, hs]


## Up on a rock, and down from it again.
func _climb(g: Dictionary) -> bool:
	if rocks.is_empty():
		return false
	var R: Dictionary = rocks[_rng.randi() % rocks.size()]
	if goats.any(func(o): return not is_same(o, g) and (o.get("on", {}).get("at") == R.at or o.get("to", Vector2.INF) == R.at or o.does == "go" and o.get("_rock", {}).get("at") == R.at)):
		return false
	if not (R.get("steps", []) as Array).is_empty() and _rng.randf() < float(cfg().day.feet) and _feet_up(g, R):
		return true
	for k in 10:
		var foot := (R.at as Vector2) + Vector2.from_angle(_rng.randf() * TAU) * (float(R.r) + float(cfg().go.room) * 0.75)
		if not open_at(foot, float(cfg().go.pass)) or absf(height(foot) - float(R.top)) > float(cfg().go.jump):
			continue
		var W := _way(g.at, foot)
		if W.is_empty():
			continue
		var up := _piece(foot, R.at, "hop")
		up[3][1] = float(R.top)
		g.way = W + [up]
		g.w = 0.0
		g["to"] = R.at
		g["next"] = "rock"
		g["_rock"] = R
		g.does = "go"
		return true
	return false


const HIND := 0.32                        # its hind feet are so far behind its middle, its front feet so far before it (metres, tools/kit/goat/goat.py)
const FORE := 0.25

## Only its front feet on a low edge of the rock: it stands before it and looks over it.
func _feet_up(g: Dictionary, R: Dictionary) -> bool:
	var S: Array = R.steps
	var from := _rng.randi() % S.size()
	for k in mini(S.size(), 8):
		var e: Array = S[(from + k * 5) % S.size()]
		var d := Vector2.from_angle(float(e[0]))
		var s := float(g.size)
		var at: Vector2 = (R.at as Vector2) + d * (float(e[1]) + FORE * s)
		var foot: Vector2 = (R.at as Vector2) + d * (float(R.r) + float(cfg().go.room) * 0.75)
		if foot.distance_to(R.at) < at.distance_to(R.at) + 0.1:
			foot = at + d * 0.1
		var hind := height(at + d * HIND * s)
		var rise := float(e[2]) - hind
		if rise < 0.16 or rise > 0.46 or not open_at(foot, float(cfg().go.pass)) or absf(height(at + d * HIND * s) - height(at)) > 0.22:
			continue
		var W := _way(g.at, foot)
		if W.is_empty():
			continue
		var up := _piece(foot, at, "hop")
		up[3][1] = hind + rise * HIND / (HIND + FORE)
		g.way = W + [up]
		g.w = 0.0
		g["to"] = at
		g["next"] = "rock"
		g["_rock"] = {"at": R.at, "back": foot, "y": up[3][1], "lean": -d * rise / ((HIND + FORE) * s)}
		g.does = "go"
		return true
	return false


func _off(g: Dictionary, to: Vector2) -> Array:
	var R: Dictionary = g.on
	if R.has("back"):                                             # (only its front feet are up: back it goes)
		var W := _way(R.back, to) if (R.back as Vector2).distance_to(to) > 0.1 else [[]]
		var b := _piece(g.at, R.back, "hop")
		b[3][0] = float(R.y)
		return [] if W.is_empty() else ([b] + W).filter(func(e): return not e.is_empty())
	for k in 12:
		var foot := (R.at as Vector2) + ((to - (R.at as Vector2)).normalized()).rotated((k + 1) / 2 * 0.5 * (1 if k % 2 == 0 else -1)) * (float(R.r) + float(cfg().go.room) * 0.75)
		if not open_at(foot, float(cfg().go.pass)) or absf(height(foot) - float(R.top)) > float(cfg().go.jump):
			continue
		var W := _way(foot, to) if foot.distance_to(to) > 0.1 else [[]]
		if W.is_empty():
			continue
		var down := _piece(R.at, foot, "hop")
		down[3][0] = float(R.top)
		return ([down] + W).filter(func(e): return not e.is_empty())
	return []


## Into the shed: before its place, then straight in; and out again the same way.
func _home(g: Dictionary, i: int) -> bool:
	var F := _front(i)
	var W := _way(g.at, F) if not g.has("on") else _off(g, F)
	if W.is_empty():
		return false
	g.way = W + [_piece(F, beds[i], "")]
	g.w = 0.0
	g["to"] = beds[i]
	g["next"] = "night"
	g.does = "go"
	g.erase("_no")
	return true


func _front(i: int) -> Vector2:
	var mid := (shed[0] + shed[1]) * 0.5
	return mid + _t * ((beds[i] as Vector2) - mid).dot(_t) + _o * float(cfg().beds.front)


# ------------------------------------------------------------------ each picture

## dt: seconds, none in a pause. fast: the game's speed; the goats keep up with the day as far as legs can.
func step(dt: float, hour: float, fast := 1.0) -> void:
	if dt <= 0.0:
		return
	var G: Dictionary = cfg().go
	var quick := clampf(fast, 1.0, float(G.fastest))
	for i in goats.size():
		var g: Dictionary = goats[i]
		var now := time_of(hour, float(g.early))
		var ease_ := 1.0 - exp(-dt * quick * 3.0)
		if g.does == "go":
			_walk(g, dt * quick * float(G.speed) * float(g.speed) * (1.6 if str(g.next) == "night" else 1.0), dt)
			g.head = lerpf(g.head, 0.0, ease_)
			g.lie = lerpf(g.lie, 0.0, ease_)
			continue
		g.walk = lerpf(g.walk, 0.0, ease_ * 1.5)
		g.head = lerpf(g.head, 1.0 if g.does == "graze" else 0.0, ease_ * 0.6)
		g.lie = lerpf(g.lie, 1.0 if g.does == "lie" or g.does == "night" and i % 3 != 1 else 0.0, ease_ * 0.5)
		if g.has("on") and (g.on as Dictionary).has("lean"):
			g.slope = (g.slope as Vector2).lerp(g.on.lean, minf(1.0, dt * quick * 3.0))
		g.left = float(g.left) - dt * quick
		if now != "night" and float(g.left) > 1.0 and g.does != "night" and _strayed(g):   # (she has gone off: after her)
			g.left = _rng.randf_range(0.2, 1.0)
		if g.does == "night":
			if now != "night":                                       # up, and out
				var F := _front(i)
				g.way = [_piece(beds[i], F, "")]
				g.w = 0.0
				g["to"] = F
				g["next"] = "out"
				g.does = "go"
			continue
		if float(g.left) > 0.0 and (now != "night" or g.has("_no")):
			continue
		_choose(g, i, now)


func _choose(g: Dictionary, i: int, now: String) -> void:
	var D: Dictionary = cfg().day
	if now == "night" and i < beds.size():
		if g.has("_no") and _rng.randf() < 0.7 or not _home(g, i):      # (no way in from here: it lies down where it is, and tries again now and then)
			g["_no"] = true
			g.does = "stand" if g.has("on") else "lie"
			g.left = _rng.randf_range(4.0, 12.0)
			var q = null if _rng.randf() < 0.6 else _spot(g, true)
			if q != null and _go(g, q, "lie"):
				g.erase("_no")
		return
	if _strayed(g):
		var by = _spot(g, true)
		if by != null and _go(g, by, "graze" if _rng.randf() < 0.5 else "stand"):
			return
		g.does = "stand"
		g.left = _rng.randf_range(1.5, 3.0)
		return
	var u := _rng.randf()
	if now == "noon" and g.does != "lie" and not g.has("on") and u < float(D.lying) and not on_floor(g.at):
		g.does = "lie"
		g.left = _rng.randf_range(12.0, 30.0)
		return
	if now == "noon" and g.does == "lie" and u < 0.8:
		g.left = _rng.randf_range(8.0, 20.0)
		return
	if g.does != "graze" and not g.has("on") and not on_floor(g.at) and u < 0.62:
		g.does = "graze"
		g.left = _rng.randf_range(4.0, 14.0)
		return
	if not g.has("on") and not g.has("mother") and u > 1.0 - float(D.climb) and _climb(g):
		return
	var p = _spot(g, u < 0.7)
	if p != null and _go(g, p, "graze" if _rng.randf() < 0.75 else "stand"):
		return
	if g.has("on") and u < 0.5:
		g.left = 2.0
		return
	g.does = "stand"
	g.left = _rng.randf_range(1.0, 5.0)


func _walk(g: Dictionary, far: float, dt: float) -> void:
	var G: Dictionary = cfg().go
	var P: Array = g.way[0]
	var l := maxf(0.01, (P[0] as Vector2).distance_to(P[1]))
	var hops: bool = P[2] == "hop"
	g.w = float(g.w) + (far if not hops else maxf(far, dt * float(G.hop_speed)))
	var u := clampf(float(g.w) / l, 0.0, 1.0)
	var d: Vector2 = ((P[1] as Vector2) - (P[0] as Vector2)) / l
	var want := atan2(d.x, d.y)
	g.yaw = float(g.yaw) + angle_difference(float(g.yaw), want) * (1.0 - exp(-dt * 7.0))
	g.at = (P[0] as Vector2).lerp(P[1], u)
	var H: PackedFloat32Array = P[3]
	var s := u * (H.size() - 1)
	var k := mini(int(s), H.size() - 2)
	g.y = lerpf(H[k], H[k + 1], s - k)
	if hops:
		var rise := H[1] - H[0]
		g.y = lerpf(H[0], H[1], smoothstep(0.0, 0.8 if rise > 0.0 else 1.0, u)) + sin(u * PI) * (0.14 + maxf(0.0, -rise) * 0.12)
		g.slope = (g.slope as Vector2).lerp(Vector2.ZERO, minf(1.0, dt * 8.0))
	else:
		var up := (H[k + 1] - H[k]) / (l / (H.size() - 1))
		var flat := d * up
		var there: Vector2 = Vector2.ZERO if on_floor(g.at) else (g.slope as Vector2) - d * (g.slope as Vector2).dot(d)     # (across its way: as it was, until it stands)
		g.slope = (g.slope as Vector2).lerp((flat + there * 0.97).limit_length(float(G.lean)), 1.0 - exp(-dt * 6.0))
	g.walk = move_toward(float(g.walk), 1.0 if not hops else 0.55, dt * 5.0)
	g.phase = fposmod(float(g.phase) + far / float(G.stride) / float(g.size), 1.0)
	if u < 1.0:
		return
	(g.way as Array).pop_front()
	g.w = 0.0
	g.erase("on")
	g.erase("in")
	if not (g.way as Array).is_empty():
		return
	g.erase("to")
	match str(g.next):
		"night":
			g.does = "night"
			g["in"] = true
		"rock":
			g["on"] = g._rock
			g.slope = Vector2.ZERO
			g.does = "stand"
			g.left = _rng.randf_range(5.0, 16.0)
		"out":
			g.does = "stand"
			g.left = _rng.randf_range(0.0, 1.5)
		_:
			g.does = str(g.next)
			g.slope = _slope(g.at)
			g.left = _rng.randf_range(4.0, 14.0)
	g.erase("next")
	g.erase("_rock")


## For the checks: what is wrong with where they are (in a wall, in the shed's wall, outside the pen).
func faults() -> Array:
	var out := []
	for i in goats.size():
		var g: Dictionary = goats[i]
		var p: Vector2 = g.at
		var hw := 0.16
		if PiazzaShape.edge_dist(poly, p) > -hw or not Geometry2D.is_point_in_polygon(p, poly):
			out.append([i, "outside", p])
		if g.does == "night" or g.has("in") or str(g.get("next", "")) in ["night", "out"]:      # in the shed, or on its way in or out by the door
			if Geometry2D.is_point_in_polygon(p, shed):
				var mid := (shed[0] + shed[2]) * 0.5
				var q := Vector2((p - mid).dot(_t), (p - mid).dot(_o))
				var half := Vector2(shed[0].distance_to(shed[1]), shed[0].distance_to(shed[3])) * 0.5
				if absf(q.x) > half.x - 0.35 - hw or q.y < -half.y + 0.35 + hw:
					out.append([i, "shed", p])
		elif PiazzaShape.edge_dist(shed, p) < hw:
			out.append([i, "shed", p])
		if solid.any(func(s): return PiazzaShape.edge_dist(PackedVector2Array(s), p) < 0.05):
			out.append([i, "thing", p])
	return out
