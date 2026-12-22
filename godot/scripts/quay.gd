class_name Quay
extends RefCounted
## Q1 (stone and quay run, 23 Dec 2026): a stone quay. The player draws its sea edge; the ground between that edge and what
## stands behind it is paved. Rules only: what is paved, what it costs and why it may be refused. quay_stone.gd draws it,
## quay_tool.gd holds the tool. Numbers and words in data/quay.json.

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/quay.json"))


static func on() -> bool:
	ready()
	return bool(cfg.on) and StoneRun.on("quay")


static func length(pts: Array) -> float:
	var m := 0.0
	for i in pts.size() - 1:
		m += (pts[i] as Vector2).distance_to(pts[i + 1])
	return m


static func cost(area: float) -> Dictionary:
	ready()
	return {"stone": ceili(area * float(cfg.stone_per_m2)), "coin": ceili(area * float(cfg.coin_per_m2)), "wood": 0}


static func back(paid: Dictionary, share: float) -> Dictionary:
	return {"stone": floori(float(paid.get("stone", 0)) * share), "coin": floori(float(paid.get("coin", 0)) * share)}


## The paving's outline cut into pieces without a bay in them, for the checks that want those.
static func parts(poly: Array, extra := 0.0) -> Array:
	var p := PackedVector2Array(poly)
	if absf(extra) > 0.001:
		var g := Geometry2D.offset_polygon(p, extra, Geometry2D.JOIN_MITER)
		if not g.is_empty():
			p = g[0]
	var out := []
	for q in Geometry2D.decompose_polygon_in_convex(p):
		out.append(Array(q))
	return out if not out.is_empty() else [Array(p)]


## What a quay along `pts` would be. deck = its height. W: "ground"(Vector2) -> height as the land and the piazzas are;
## "stop"(Vector2) -> what stands there: "" = nothing, "lane", "piazza", or a building's name.
## {"why" ("" = it may be built), "pts" (its edge, ends trimmed to what stands beside it), "poly" (the paving), "area", "len", "side"}
static func plan(raw: Array, deck: float, W: Dictionary) -> Dictionary:
	ready()
	var T: Dictionary = cfg.words
	var R := {"why": "", "pts": raw, "poly": [], "area": 0.0, "len": length(raw), "side": 1.0}
	if raw.size() < 2:
		R.why = str(T.first)
		return R
	var pts := _trim(raw, W.stop)
	R.pts = pts
	R.len = length(pts)
	for i in pts.size() - 1:
		if (pts[i] as Vector2).distance_to(pts[i + 1]) < float(cfg.least_run):
			R.why = str(T.short) % [int(cfg.least_m), int(cfg.least_run)]
			return R
		if i > 0 and rad_to_deg(absf(((pts[i] as Vector2) - pts[i - 1]).angle_to((pts[i + 1] as Vector2) - pts[i]))) > float(cfg.turn_most):
			R.why = str(T.sharp)
			return R
	if float(R.len) < float(cfg.least_m):
		R.why = str(T.short) % [int(cfg.least_m), int(cfg.least_run)]
		return R
	if float(R.len) > float(cfg.most_m):
		R.why = str(T.long) % int(cfg.most_m)
		return R
	# which side the land is on: the higher one
	var up := 0.0
	for i in pts.size() - 1:
		var t: Vector2 = ((pts[i + 1] as Vector2) - pts[i]).normalized()
		for f: float in [0.2, 0.5, 0.8]:
			var p: Vector2 = (pts[i] as Vector2).lerp(pts[i + 1], f)
			for d: float in [3.0, 6.0]:
				up += clampf(float(W.ground.call(p + t.orthogonal() * d)), -4.0, 4.0) - clampf(float(W.ground.call(p - t.orthogonal() * d)), -4.0, 4.0)
	var side := 1.0 if up >= 0.0 else -1.0                       # 1 = the land is on the side orthogonal() points to
	R.side = side
	# rays from the edge into the land; where the edge turns away from the land, a fan of them
	var from := PackedVector2Array()
	var dirs := PackedVector2Array()
	var run := PackedFloat32Array()
	var s := 0.0
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var n := (b - a).normalized().orthogonal() * side
		var cuts := maxi(2, ceili(a.distance_to(b) / float(cfg.step)))
		for k in cuts + 1:
			from.append(a.lerp(b, float(k) / cuts))
			dirs.append(n)
			run.append(s + a.distance_to(b) * k / cuts)
		s += a.distance_to(b)
		if i < pts.size() - 2:
			var n2 := ((pts[i + 2] as Vector2) - b).normalized().orthogonal() * side
			var turn := n.angle_to(n2)
			if n.dot((pts[i + 2] as Vector2) - b) < 0.0:            # it opens on the land side
				var fan := ceili(absf(turn) / deg_to_rad(5.0))
				for k in range(1, fan):
					from.append(b)
					dirs.append(n.rotated(turn * k / fan))
					run.append(s)
	var dist := PackedFloat32Array()
	var steep := 0
	var afloat := 0
	var inland := 0
	for i in from.size():
		var g0 := float(W.ground.call(from[i]))
		if g0 < -float(cfg.max_depth):
			R.why = str(T.deep)
			return R
		if g0 > float(cfg.edge_land):
			inland += 1
		var st := str(W.stop.call(from[i] + dirs[i] * 0.05))
		if st != "" and i > 1 and i < from.size() - 2:
			R.why = str(T.crosses) % st
			return R
		var m := _reach(from[i], dirs[i], deck, W)
		dist.append(m[0])
		if m[1]:                                                   # stopped by the hill: hardly any room, or a cliff
			var foot := float(W.ground.call(from[i] + dirs[i] * float(m[0])))
			var over := float(W.ground.call(from[i] + dirs[i] * (float(m[0]) + 2.0)))
			if m[0] < float(cfg.thin) * 1.6 or over - foot > float(cfg.cliff) * 2.0:
				steep += 1
		if float(W.ground.call(from[i] + dirs[i] * maxf(m[0] - 0.3, 0.0))) < 0.0:
			afloat += 1
	if inland > from.size() * 0.2:
		R.why = str(T.inland)
		return R
	if steep > from.size() * float(cfg.steep):
		R.why = str(T.steep)
		return R
	if afloat > from.size() * float(cfg.afloat):
		R.why = str(T.afloat)
		return R
	# the back edge comes and goes no faster than `slope`, so there are no thin slots beside a corner
	var even := dist.duplicate()
	for i in from.size():
		for j in range(maxi(0, i - 30), mini(from.size(), i + 31)):
			even[i] = minf(even[i], dist[j] + float(cfg.slope) * absf(run[i] - run[j]))
	var lo := 0                                                # a thin end is left off
	var hi := from.size() - 1
	while lo < hi and even[lo] < float(cfg.thin):
		lo += 1
	while hi > lo and even[hi] < float(cfg.thin):
		hi -= 1
	if run[hi] - run[lo] < float(cfg.least_m):
		R.why = str(T.steep)
		return R
	pts = _between(pts, run[lo], run[hi])
	R.pts = pts
	R.len = length(pts)
	var poly := PackedVector2Array()
	for i in range(lo, hi):
		var d0 := maxf(even[i], 0.35)
		var d1 := maxf(even[i + 1], 0.35)
		var q := PackedVector2Array([from[i], from[i + 1], from[i + 1] + dirs[i + 1] * d1, from[i] + dirs[i] * d0])
		if from[i].distance_to(from[i + 1]) < 0.01:
			q.remove_at(1)
		var fat := Geometry2D.offset_polygon(q, 0.01)              # (so that neighbours share more than a line)
		if fat.is_empty():
			continue
		if poly.is_empty():
			poly = fat[0]
			continue
		var both := Geometry2D.merge_polygons(poly, fat[0])
		var best := poly
		for c in both:
			if not Geometry2D.is_polygon_clockwise(c) and size(c) > size(best):
				best = c
		poly = best
	poly = tidy(poly, pts, float(cfg.simple))
	R.poly = Array(poly)
	R.area = size(poly)
	if poly.size() < 4 or float(R.area) < float(cfg.least_m) * float(cfg.thin):
		R.why = str(T.steep)
	return R


## How far the paving goes from a spot on the edge: [metres, was it stopped by rising ground].
static func _reach(a: Vector2, d: Vector2, deck: float, W: Dictionary) -> Array:
	var rise := -1.0
	var step := 0.35
	var m := step
	while m <= float(cfg.deep_most):
		var p := a + d * m
		var st := str(W.stop.call(p))
		if st != "":
			var lo := m - step                                       # just where it begins
			var hi := m
			for k in 5:
				var mid := (lo + hi) * 0.5
				if str(W.stop.call(a + d * mid)) != "":
					hi = mid
				else:
					lo = mid
			if st in ["lane", "piazza"] or rise < 0.0:
				return [lo, false]
			return [rise, true]
		var g := float(W.ground.call(p))
		if g > deck + float(cfg.rise_stop) and rise < 0.0:
			rise = m - step
		if g > deck + float(cfg.cut_most):
			break
		m += step
	return [rise, true] if rise >= 0.0 else [float(cfg.deep_most), false]


## The edge with its ends drawn back from what stands there, so it stops cleanly beside it.
static func _trim(raw: Array, stop: Callable) -> Array:
	var pts := raw.duplicate()
	for e in 2:
		if e == 1:
			pts.reverse()
		var a: Vector2 = pts[0]
		var b: Vector2 = pts[1]
		var L := a.distance_to(b)
		var m := 0.0
		while m < minf(L - 0.5, 7.0) and str(stop.call(a.move_toward(b, m))) != "":
			m += 0.1
		pts[0] = a.move_toward(b, m)
		if e == 1:
			pts.reverse()
	return pts


## The part of the edge from s0 to s1 metres along it.
static func _between(pts: Array, s0: float, s1: float) -> Array:
	var out := []
	var s := 0.0
	for i in pts.size() - 1:
		var L := (pts[i] as Vector2).distance_to(pts[i + 1])
		if s0 < s + L - 0.01 and s1 > s + 0.01:
			var a: Vector2 = (pts[i] as Vector2).lerp(pts[i + 1], clampf((s0 - s) / L, 0.0, 1.0))
			if out.is_empty():
				out.append(a)
			out.append((pts[i] as Vector2).lerp(pts[i + 1], clampf((s1 - s) / L, 0.0, 1.0)))
		s += L
	return out


static func size(poly: PackedVector2Array) -> float:
	var a := 0.0
	for i in poly.size():
		a += poly[i - 1].cross(poly[i])
	return absf(a) * 0.5


## The outline without the points that hardly bend it; the corners of the drawn edge always stay, exactly where they were clicked.
static func tidy(poly: PackedVector2Array, pts: Array, tol: float) -> PackedVector2Array:
	var p := poly.duplicate()
	for q in pts:                                              # (the pieces were laid a hair apart)
		var best := -1
		for i in p.size():
			if p[i].distance_to(q) < 0.12 and (best < 0 or p[i].distance_to(q) < p[best].distance_to(q)):
				best = i
		if best >= 0:
			p[best] = q
	var changed := true
	while changed and p.size() > 4:
		changed = false
		var i := 0
		while i < p.size() and p.size() > 4:
			var a := p[(i + p.size() - 1) % p.size()]
			var b := p[(i + 1) % p.size()]
			var fixed := pts.has(p[i])
			if not fixed and (Geometry2D.get_closest_point_to_segment(p[i], a, b).distance_to(p[i]) < tol * 0.5 or p[i].distance_to(a) < 0.08):
				p.remove_at(i)
				changed = true
				i += 1
			i += 1
	return p


## True where a piece of the outline lies on the edge that was drawn.
## Q3: its straight runs along the sea as lines (as Piers.line_of): boats lie on `side`; "out" = the way to sea.
static func runs(poly: Array, pts: Array, least: float) -> Array:
	var out := []
	var ring := PackedVector2Array(poly)
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var L := a.distance_to(b)
		if L < maxf(least, 0.1):
			continue
		var d := (b - a) / L
		var side := 1.0
		if Geometry2D.is_point_in_polygon((a + b) * 0.5 + Vector2(-d.y, d.x) * 0.4, ring):
			side = -1.0
		out.append({"at": a, "dir": d, "walk": L, "len": L, "walk_w": 0.0, "head_w": 0.0, "quay": true, "side": side, "out": Vector2(-d.y, d.x) * side, "in": float(cfg.berths["in"]), "keep": float(cfg.berths.keep)})
	return out


static func on_edge(p: Vector2, pts: Array, within := 0.08) -> bool:
	for i in pts.size() - 1:
		if Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1]).distance_to(p) < within:
			return true
	return false


## How far a spot is from the paving (0 on it).
static func away(poly: Array, p: Vector2) -> float:
	return maxf(0.0, PiazzaShape.edge_dist(PackedVector2Array(poly), p))
