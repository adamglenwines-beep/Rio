class_name Quay
extends RefCounted
## Q1 (stone and quay run, 23 Dec 2026): a stone quay. The player draws its sea edge; the ground between that edge and what
## stands behind it is paved. Rules only: what is paved, what it costs and why it may be refused. quay_stone.gd draws it,
## quay_tool.gd holds the tool. Numbers and words in data/quay.json.
## D3 (plots, checks and cliffs run): the edge may be curved, and may stand a little out over the water. "pts" is the edge as a line
## fine enough to look round, "turns" the numbers of its points that are corners; from one corner to the next is one run.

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


## The paving's outline cut into pieces without a bay in them, for the checks that want those (D3: a curve a little plainer than it is
## drawn, or it would come in dozens of slivers).
static func parts(poly: Array, extra := 0.0) -> Array:
	var p := plainer(PackedVector2Array(poly), 0.08, true)
	if absf(extra) > 0.001:
		var g := Geometry2D.offset_polygon(p, extra, Geometry2D.JOIN_MITER)
		if not g.is_empty():
			p = g[0]
	var out := []
	for q in Geometry2D.decompose_polygon_in_convex(p):
		out.append(Array(q))
	return out if not out.is_empty() else [Array(p)]


## D3: the edge the player's clicks make: {"pts", "turns"}. bent[i] = the stretch from click i to the next one is a curve. A curve runs
## smoothly through the clicks, as the circle through each and its neighbours does, and leaves a straight stretch in its direction.
## A bend of curve.corner degrees or more between two clicks stays a corner, and so does every bend between two straight stretches.
static func line(clicks: Array, bent: Array) -> Dictionary:
	ready()
	var n := clicks.size()
	var way := PackedVector2Array()                            # the edge's direction at each click; ZERO = an end or a corner
	for i in n:
		var w := Vector2.ZERO
		if i > 0 and i < n - 1 and (bent[i - 1] or bent[i]):
			var u: Vector2 = clicks[i] - clicks[i - 1]
			var v: Vector2 = clicks[i + 1] - clicks[i]
			if rad_to_deg(absf(u.angle_to(v))) < float(cfg.curve.corner):
				if not bent[i - 1]:
					w = u
				elif not bent[i]:
					w = v
				else:
					w = u * (v.length() / maxf(u.length(), 0.01)) + v * (u.length() / maxf(v.length(), 0.01))
		way.append(w.normalized())
	var pts := [clicks[0]] if n > 0 else []
	var turns := []
	for i in n - 1:
		var a: Vector2 = clicks[i]
		var b: Vector2 = clicks[i + 1]
		var t0 := way[i]
		var t1 := way[i + 1]
		if bent[i] and (t0 != Vector2.ZERO or t1 != Vector2.ZERO):
			var c := (b - a).normalized()
			if t0 == Vector2.ZERO:                                # a free end: the arc goes on evenly to it
				t0 = t1.reflect(c)
			elif t1 == Vector2.ZERO:
				t1 = t0.reflect(c)
			var long := a.distance_to(b) * 2.0 / 3.0
			pts.append_array(_bend(a, a + t0 * long / (1.0 + maxf(0.0, t0.dot(c))), b - t1 * long / (1.0 + maxf(0.0, t1.dot(c))), b))
		pts.append(b)
		if i < n - 2 and way[i + 1] == Vector2.ZERO:
			turns.append(pts.size() - 1)
	return {"pts": pts, "turns": turns}


## What lies between a and b on a curve that sets off towards p and comes in from q: points evenly spaced, near enough together that
## no piece turns more than curve.piece_turn degrees.
static func _bend(a: Vector2, p: Vector2, q: Vector2, b: Vector2) -> Array:
	var fine := PackedVector2Array([a])
	var far := PackedFloat32Array([0.0])
	var turned := 0.0
	for k in range(1, 33):
		fine.append(a.bezier_interpolate(p, q, b, k / 32.0))
		far.append(far[k - 1] + fine[k].distance_to(fine[k - 1]))
		if k > 1:
			turned += absf((fine[k - 1] - fine[k - 2]).angle_to(fine[k] - fine[k - 1]))
	var n := clampi(ceili(rad_to_deg(turned) / float(cfg.curve.piece_turn)), 1, maxi(1, floori(far[32] / float(cfg.curve.piece_least))))
	var out := []
	var j := 1
	for k in range(1, n):
		var s := far[32] * k / n
		while far[j] < s:
			j += 1
		out.append(a.bezier_interpolate(p, q, b, (j - 1 + (s - far[j - 1]) / maxf(far[j] - far[j - 1], 0.0001)) / 32.0))
	return out


## The runs of an edge: [[first point, last point], ...], one from each corner to the next. turns null = every point is a corner.
static func stretches(n: int, turns) -> Array:
	var out := []
	var from := 0
	for t in (range(1, n - 1) if turns == null else turns) + [n - 1]:
		out.append([from, int(t)])
		from = int(t)
	return out


## What a quay along `raw` would be. deck = its height. W: "ground"(Vector2) -> height as the land and the piazzas are; "land" (if
## given) -> the same without anything built; "stop"(Vector2) -> what stands there: "" = nothing, "lane", "piazza", or a building's name.
## "walls" (if given; KA4) -> what a small gap may be shut in by, see gaps_filled().
## {"why" ("" = it may be built), "pts" (its edge, ends trimmed to what stands beside it), "turns", "poly" (the paving), "area", "len", "side"}
static func plan(raw: Array, deck: float, W: Dictionary, turns = null) -> Dictionary:
	ready()
	var T: Dictionary = cfg.words
	var R := {"why": "", "pts": raw, "turns": turns if turns != null else range(1, maxi(1, raw.size() - 1)), "poly": [], "area": 0.0, "len": length(raw), "side": 1.0}
	if raw.size() < 2:
		R.why = str(T.first)
		return R
	_free_ends(R, W.stop)
	_ends_down(R, W.ground)
	var pts: Array = R.pts
	var too_short := str(T.short) % [int(cfg.least_m), int(cfg.least_run)]
	var S := stretches(pts.size(), R.turns)
	for e in S:
		if length(pts.slice(e[0], e[1] + 1)) < float(cfg.least_run):
			R.why = too_short
			return R
		if e[0] > 0 and rad_to_deg(absf(((pts[e[0]] as Vector2) - pts[e[0] - 1]).angle_to((pts[e[0] + 1] as Vector2) - pts[e[0]]))) > float(cfg.turn_most):
			R.why = str(T.sharp)
			return R
	if float(R.len) < float(cfg.least_m):
		R.why = too_short
		return R
	if float(R.len) > float(cfg.most_m):
		R.why = str(T.long) % int(cfg.most_m)
		return R
	# which side the land is on: the higher one
	var up := 0.0
	var looks := maxi(3, roundi(float(R.len) / 2.5))
	for k in looks:
		var e := _on_line(pts, float(R.len) * (k + 0.5) / looks)
		var o: Vector2 = (e[1] as Vector2).orthogonal()
		for d: float in [3.0, 6.0, float(cfg.out_most) + 1.0]:
			up += clampf(float(W.ground.call(e[0] + o * d)), -4.0, 4.0) - clampf(float(W.ground.call(e[0] - o * d)), -4.0, 4.0)
	var side := 1.0 if up >= 0.0 else -1.0                       # 1 = the land is on the side orthogonal() points to
	R.side = side
	var land: Callable = W.get("land", W.ground)
	var bars := []                                             # D3: lines the paving may not cross, where the edge bends far round
	var straight_in := Vector2.ZERO                            # D3: a quay drawn out from the shore and back to it is paved this one way
	var tip := 0.0                                             # ... and this far from the line between its ends to its outermost place
	var askew := {}                                            # D3: 0 and/or the last point -> the way up the shore from that end
	var chord: Vector2 = (pts[0] as Vector2).direction_to(pts[-1])
	if _turned(pts) >= float(cfg.closed_from):
		for i in pts.size() - 1:
			bars.append([pts[i], pts[i + 1]])
		for i in bars.size():
			for j in range(i + 2, bars.size()):
				if Geometry2D.segment_intersects_segment(bars[i][0], bars[i][1], bars[j][0], bars[j][1]) != null:
					R.why = str(T.loops)
					return R
		var ends := [0, pts.size() - 1]                            # an end where the edge goes out from the shore, not along it
		var up_at := ends.map(func(i): return _uphill(pts[i], land))
		var square := range(2).map(func(e): return (pts[maxi(ends[e], 1) - 1] as Vector2).direction_to(pts[maxi(ends[e], 1)]).orthogonal().dot(up_at[e]) * side)
		for e in 2:
			if square[e] < (0.6 if square[1 - e] >= 0.6 else 0.8):
				askew[ends[e]] = up_at[e]
		if askew.size() == 2:
			straight_in = chord.orthogonal() * side
			for q: Vector2 in pts:
				tip = maxf(tip, ((pts[0] as Vector2) - q).dot(straight_in))
			askew = {}
		else:
			for i in [0, pts.size() - 1]:                           # nothing beyond its ends
				if askew.has(i) and str(W.stop.call((pts[i] as Vector2) + (askew[i] as Vector2) * 0.6)) == "quay":
					askew.erase(i)                                       # (G7: it sets out from the side of a quay that stands: that quay is where it ends)
					continue
				bars.append([pts[i], (pts[i] as Vector2) + (askew.get(i, (pts[maxi(i, 1) - 1] as Vector2).direction_to(pts[maxi(i, 1)]).orthogonal() * side) as Vector2) * 25.0])
	var wedge := [0, 0]                                         # D3: a quay stands right beside this end, but its side runs off at an angle: so many steps of 5 degrees to it
	if straight_in == Vector2.ZERO:
		for e in 2:
			var i := e * (pts.size() - 1)
			var out := (pts[maxi(i, 1) - 1] as Vector2).direction_to(pts[maxi(i, 1)])
			var n := out.orthogonal() * side
			for k in (0 if askew.has(i) else 16):
				if str(W.stop.call((pts[i] as Vector2) + n.rotated(_to_side(n, out, e) * k) * 1.5)) == "quay":
					wedge[e] = k
					break
	# rays from the edge into the land; where the edge turns away from the land, a fan of them
	var from := PackedVector2Array()
	var dirs := PackedVector2Array()
	var run := PackedFloat32Array()
	var of := PackedInt32Array()                               # the piece of the edge each starts from (-1 = one of a fan at a corner, -2 = at an end, -3 = up to a quay beside it)
	var s := 0.0
	var round_ := {}                                           # the pieces of curves
	for e in S:
		if e[1] > e[0] + 1:
			for i in range(e[0], e[1]):
				round_[i] = true
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var n := (b - a).normalized().orthogonal() * side
		var cuts := maxi(2, ceili(a.distance_to(b) / float(cfg.step))) if not round_.has(i) else maxi(1, roundi(a.distance_to(b) / float(cfg.step)))
		if i == 0 and askew.has(0):
			for k in range(ceili(absf(n.angle_to(askew[0])) / deg_to_rad(5.0)), 0, -1):
				from.append(a)
				dirs.append(n.rotated(n.angle_to(askew[0]) * k / ceilf(absf(n.angle_to(askew[0])) / deg_to_rad(5.0))))
				run.append(0.0)
				of.append(-2)
		if i == 0:
			for k in range(wedge[0], 0, -1):
				from.append(a)
				dirs.append(n.rotated(_to_side(n, a.direction_to(b), 0) * k))
				run.append(0.0)
				of.append(-3)
		for k in cuts + 1:
			from.append(a.lerp(b, float(k) / cuts))
			dirs.append(n)
			run.append(s + a.distance_to(b) * k / cuts)
			of.append(i)
		s += a.distance_to(b)
		if i == pts.size() - 2 and askew.has(i + 1):
			for k in range(1, ceili(absf(n.angle_to(askew[i + 1])) / deg_to_rad(5.0)) + 1):
				from.append(b)
				dirs.append(n.rotated(n.angle_to(askew[i + 1]) * k / ceilf(absf(n.angle_to(askew[i + 1])) / deg_to_rad(5.0))))
				run.append(s)
				of.append(-2)
		if i == pts.size() - 2:
			for k in range(1, int(wedge[1]) + 1):
				from.append(b)
				dirs.append(n.rotated(_to_side(n, a.direction_to(b), 1) * k))
				run.append(s)
				of.append(-3)
		if i < pts.size() - 2:
			var n2 := ((pts[i + 2] as Vector2) - b).normalized().orthogonal() * side
			var turn := n.angle_to(n2)
			if n.dot((pts[i + 2] as Vector2) - b) < 0.0:            # it opens on the land side
				var fan := ceili(absf(turn) / deg_to_rad(5.0))
				for k in range(1, fan):
					from.append(b)
					dirs.append(n.rotated(turn * k / fan))
					run.append(s)
					of.append(-1)
	var dist := PackedFloat32Array()
	var shut := PackedByteArray()                              # 1 = this ray ended at one of `bars`, or at another quay's side
	var adrift := PackedInt32Array()                           # the rays that ended over water
	var steep := 0
	var inland := 0
	for i in from.size():
		var g0 := float(W.ground.call(from[i]))
		if g0 < -float(cfg.max_depth):
			R.why = str(T.deep) % int(cfg.max_depth)
			return R
		if g0 > float(cfg.edge_land):
			inland += 1
		var st := str(W.stop.call(from[i] + dirs[i] * 0.05))
		if st != "" and i > int(wedge[0]) + 1 and i < from.size() - 2 - int(wedge[1]):
			R.why = str(T.crosses) % st
			return R
		var most := float(cfg.deep_most) if of[i] != -2 else float(cfg.on_land)
		if straight_in != Vector2.ZERO:
			most = maxf(most, tip + float(cfg.on_land)) - tip + ((pts[0] as Vector2) - from[i]).dot(straight_in)
			if of[i] < 0 or dirs[i].dot(straight_in) < 0.02:         # a side of it: what is inside is reached from its front
				most = 0.0
			dirs[i] = straight_in
		var m := _reach(from[i], dirs[i], g0, deck, W, most, _wall(from[i], dirs[i], of[i], pts, bars), not (bars.is_empty() and round_.is_empty()))
		if float(m[2]) > float(cfg.out_most) and is_inf(_to_land(from[i], land).x):
			R.why = str(T.out) % int(cfg.out_most)
			return R
		dist.append(m[0])
		shut.append(1 if str(m[3]) in ["edge", "quay"] else 0)
		if m[1]:                                                   # stopped by the hill: hardly any room, or a cliff
			var foot := float(W.ground.call(from[i] + dirs[i] * float(m[0])))
			var over := float(W.ground.call(from[i] + dirs[i] * (float(m[0]) + 2.0)))
			if m[0] < float(cfg.thin) * 1.6 or (over - foot > float(cfg.cliff) * 2.0 and m[0] < float(cfg.room)):
				steep += 1
		if not m[1] and not (str(m[3]) in ["edge", "quay"]) and float(W.ground.call(from[i] + dirs[i] * maxf(m[0] - 0.3, 0.0))) < 0.0:   # (G7: against a cliff's foot it is not)
			adrift.append(i)
	if inland > from.size() * 0.2:
		R.why = str(T.inland) % float(cfg.edge_land)
		return R
	if steep > from.size() * float(cfg.steep):
		R.why = str(T.steep)
		return R
	# the back edge comes and goes no faster than `slope`, so there are no thin slots beside a corner
	var even := dist.duplicate()
	for i in from.size():
		for j in range(maxi(0, i - 30), mini(from.size(), i + 31)):
			if shut[j] == 0:
				even[i] = minf(even[i], dist[j] + float(cfg.slope) * absf(run[i] - run[j]))
	var lo := 0                                                # a thin end is left off
	var hi := from.size() - 1
	while lo < hi and even[lo] < float(cfg.thin) and shut[lo] == 0:
		lo += 1
	while hi > lo and even[hi] < float(cfg.thin) and shut[hi] == 0:
		hi -= 1
	if run[hi] - run[lo] < float(cfg.least_m):
		R.why = str(T.steep)
		return R
	var cut := _between(pts, R.turns, run[lo], run[hi])
	pts = cut[0]
	R.pts = pts
	R.turns = cut[1]
	R.len = length(pts)
	var poly := PackedVector2Array()
	for i in range(lo, hi):
		var d0 := maxf(even[i], 0.35 if shut[i] == 0 else 0.02)
		var d1 := maxf(even[i + 1], 0.35 if shut[i + 1] == 0 else 0.02)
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
	if not bars.is_empty() or not round_.is_empty():
		poly = _tongues_off(_slots_filled(poly, pts, deck, W), pts)
	if not bars.is_empty():
		poly = _bare_ends_off(R, poly)
		pts = R.pts
	poly = tidy(poly, pts, float(cfg.simple))
	if not _only_paved(R, poly):
		R.why = str(T.steep)
		return R
	pts = R.pts
	var bare := poly
	poly = gaps_filled(poly, pts, deck, W)                     # KA4
	if poly != bare:
		R["bare"] = Array(bare)                                   # (its outline without them)
	R.poly = Array(poly)
	R.area = size(poly)
	var open := 0                                              # rays that ended over water where no other part of the paving is: nothing behind it
	for i in adrift:
		if PiazzaShape.edge_dist(poly, from[i] + dirs[i] * maxf(0.0, even[i] - 0.1)) > -0.4:
			open += 1
	if open > from.size() * float(cfg.afloat):
		R.why = str(T.afloat)
		R.poly = []
		R.area = 0.0
	elif poly.size() < 4 or float(R.area) < float(cfg.least_m) * float(cfg.thin):
		R.why = str(T.steep)
	return R


## D3: five degrees, turned from the way in at an end of the edge (n) towards what stands beside that end (end 0 = its beginning).
static func _to_side(n: Vector2, along: Vector2, end: int) -> float:
	return signf(n.angle_to(-along if end == 0 else along)) * deg_to_rad(5.0)


## How far the paving goes from a spot on the edge: [metres, was it stopped by rising ground, metres to the land (INF = it met none),
## what stopped it]. g0 = the ground at that spot; most = metres at most (0 = none from here); wall = metres to a line it may not
## cross. Land it meets from out over the water is paved for on_land metres at least (D3). Where the ground rises close behind the edge it
## digs into the bank for `room` metres, as deep as cut_most (G7). exact = it stops just where the ground has
## risen too far (D3: a bent quay's rays lie close together, and the back edge would go in and out like a saw); else at the last look
## before that, as a straight quay always has.
static func _reach(a: Vector2, d: Vector2, g0: float, deck: float, W: Dictionary, most: float, wall := INF, exact := false) -> Array:
	if most <= 0.0:
		return [0.0, false, 0.0 if g0 >= 0.0 else INF, "edge"]
	var rise := -1.0
	var shore := 0.0 if g0 >= 0.0 else INF
	var far := maxf(most, float(cfg.out_most) * 1.5)           # land is looked for this far
	var was := 0.0
	var before := g0
	var m := 0.35
	while true:
		if m >= wall:
			return [wall if rise < 0.0 else rise, rise >= 0.0, shore, "edge"]
		var p := a + d * m
		var st := str(W.stop.call(p))
		if st != "":
			var lo := was                                            # just where it begins
			var hi := m
			for k in 5:
				var mid := (lo + hi) * 0.5
				if str(W.stop.call(a + d * mid)) != "":
					hi = mid
				else:
					lo = mid
			if st in ["lane", "piazza"] or rise < 0.0:
				return [lo, false, shore, st]
			return [maxf(rise, minf(lo, float(cfg.room))), true, shore, st]
		var g := float(W.ground.call(p))
		if g >= 0.0 and is_inf(shore):
			shore = lerpf(was, m, before / (before - g)) if before < g else m
			most = maxf(most, shore + float(cfg.on_land))
		if g > deck + float(cfg.rise_stop) and rise < 0.0:
			rise = lerpf(was, m, clampf((deck + float(cfg.rise_stop) - before) / (g - before), 0.0, 1.0)) if exact and g > before else was
		if g > deck + float(cfg.cut_most):
			break
		was = m
		before = g
		var end := far if is_inf(shore) else most
		if m >= end - 0.15:
			break
		m = minf(m + 0.35, end)
	return [maxf(rise, minf(was, float(cfg.room))), true, shore, ""] if rise >= 0.0 else [most, false, shore, ""]   # G7: it digs itself `room` metres


## D3: narrow slots in the back of a bent quay's paving filled, where nothing stands in them and the ground is not above it.
static func _slots_filled(poly: PackedVector2Array, pts: Array, deck: float, W: Dictionary) -> PackedVector2Array:
	var fat := Geometry2D.offset_polygon(poly, float(cfg.slot) * 0.5, Geometry2D.JOIN_ROUND)
	var all := Geometry2D.offset_polygon(fat[0], float(cfg.slot) * -0.5, Geometry2D.JOIN_ROUND) if not fat.is_empty() else []
	if all.size() != 1:
		return poly
	for c in Geometry2D.clip_polygons(all[0], poly):
		if Geometry2D.is_polygon_clockwise(c) or size(c) < 0.03:
			continue
		var free := true
		for i in c.size():
			for q: Vector2 in [c[i], (c[i] + c[(i + c.size() / 2) % c.size()]) * 0.5]:
				free = free and str(W.stop.call(q)) == "" and float(W.ground.call(q)) < deck + float(cfg.rise_stop) and not on_edge(q, pts, 0.1)
		if not free:
			continue
		for f in Geometry2D.merge_polygons(poly, Geometry2D.offset_polygon(c, 0.02)[0]):
			if not Geometry2D.is_polygon_clockwise(f) and size(f) > size(poly):
				poly = f
	return poly


## KA4 (26 Dec 2026, Adam: "Quay should take the rule as a soft rule and allow higher building elevation if it would fill in small gaps like this"):
## the scraps of ground left over between the paving and the lanes, piazzas, steps, houses and other quays beside it, paved too. All of them are made
## bigger by half a `mouth` and laid together, and what lies between them is taken back again: that shuts every opening narrower than a mouth. A scrap
## bigger than most_m2 is open ground and stays as it is.
## W.walls(box) -> {"rings" (what shuts gaps in, made bigger: see laid_on()), "each" ([[outline, name, its box], ...]: all that stands there)}, all of it that lies in that box at least.
const HAIR := 0.05
const REACH := 10.0                                          # (no gap reaches further from the paving than this)
static func gaps_filled(poly: PackedVector2Array, pts: Array, deck: float, W: Dictionary) -> PackedVector2Array:
	var G: Dictionary = cfg.gaps
	if not W.has("walls") or poly.size() < 3 or not bool(G.on):
		return poly
	var by := float(G.mouth) * 0.5
	var fat := Geometry2D.offset_polygon(poly, by, Geometry2D.JOIN_ROUND)
	if fat.is_empty():
		return poly
	var wide := box_of(poly).grow(REACH)
	var walls: Dictionary = W.walls.call(wide)
	var R := laid_on(walls.rings.filter(func(r): return wide.intersects(r.box)), fat[0])
	var cut := [[poly, "", box_of(poly)]]
	for e in walls.each:
		if wide.intersects(e[2]):
			cut.append(e)
	for h: PackedVector2Array in R.holes:
		if size(h) > float(G.most_m2):
			for b in Geometry2D.offset_polygon(_facing(h), by + 0.02, Geometry2D.JOIN_SQUARE):
				cut.append([b, "", box_of(b)])
	var left := Geometry2D.intersect_polygons(PackedVector2Array([wide.position, Vector2(wide.end.x, wide.position.y), wide.end, Vector2(wide.position.x, wide.end.y)]), R.out)
	var some: Array[PackedVector2Array] = []
	for q in left:
		some.append_array(Geometry2D.offset_polygon(_facing(q), -by, Geometry2D.JOIN_SQUARE))
	for c in cut:
		var next: Array[PackedVector2Array] = []
		for q in some:
			if box_of(q).intersects(c[2]):
				for r in Geometry2D.clip_polygons(q, c[0]):
					if not Geometry2D.is_polygon_clockwise(r) and size(r) >= float(G.least_m2):   # (what stands in the middle of one is found in _is_gap)
						next.append(r)
			else:
				next.append(q)
		some = next
	var was := poly
	var fair: Array[PackedVector2Array] = []                    # each by itself: the hairlines between them, along a lane's edge, are left as they are
	for q in some:
		for r in Geometry2D.offset_polygon(q, -HAIR, Geometry2D.JOIN_MITER):
			for g in Geometry2D.offset_polygon(r, HAIR, Geometry2D.JOIN_MITER):
				fair.append(g)
	for q in fair:
		if size(q) > float(G.most_m2) or not _is_gap(q, was, pts, deck, W, cut):
			continue
		var best := poly
		for g in Geometry2D.offset_polygon(q, 0.03, Geometry2D.JOIN_MITER):
			for r in Geometry2D.merge_polygons(poly, g):
				if not Geometry2D.is_polygon_clockwise(r) and size(r) > size(best):
					best = r
		poly = best
	return poly if poly == was else tidy(poly, pts, 0.06)


## Is a scrap of ground beside the paving a gap to be paved: does it lie along the paving, is it shut in nearly all round, does nothing stand in it,
## is it land, not more than rise_most over the deck (and beside a house, whose wall must not be dug bare, no more than rise_stop)?
static func _is_gap(q: PackedVector2Array, poly: PackedVector2Array, pts: Array, deck: float, W: Dictionary, near: Array) -> bool:
	var G: Dictionary = cfg.gaps
	var beside := 0.0                                           # metres along the paving, along anything, and in all
	var held := 0.0
	var all := 0.0
	var house := false
	for i in q.size():
		var a := q[i]
		var b := q[(i + 1) % q.size()]
		var n := maxi(1, ceili(a.distance_to(b) / 0.3))
		for k in n:
			var p := a.lerp(b, (k + 0.5) / n)
			var m := a.distance_to(b) / n
			all += m
			if absf(PiazzaShape.edge_dist(poly, p)) < 0.08:
				if on_edge(p, pts, 0.08) and p.distance_to(pts[0]) > 0.4 and p.distance_to(pts[-1]) > 0.4:
					return false                                            # in front of it, on the sea's side
				beside += m
				held += m
				continue
			for c in near:
				if str(c[1]) in ["", "slipway", "pier", "dock", "breakwall"] or not (c[2] as Rect2).grow(0.1).has_point(p) or absf(PiazzaShape.edge_dist(c[0], p)) > 0.08:
					continue
				held += m
				house = house or str(c[1]) in ["house", "plot you approved"]
				break
	if beside < float(G.beside) or held < all * (1.0 - float(G.open)):
		return false
	var top := deck + (float(cfg.rise_stop) if house else float(G.rise_most))
	var B := box_of(q)
	var ask := PackedVector2Array()
	for iy in int(B.size.y / 0.4) + 1:
		for ix in int(B.size.x / 0.4) + 1:
			var p := B.position + Vector2(ix + 0.5, iy + 0.5) * 0.4
			if not Geometry2D.is_point_in_polygon(p, q):
				continue
			var g := float(W.ground.call(p))
			if g > top or g < float(G.lowest):
				return false
			if absf(PiazzaShape.edge_dist(q, p)) > 0.1:
				ask.append(p)
	for p in ask:                                               # (last, as it takes the longest)
		if str(W.stop.call(p)) != "":
			return false
	return true


static func box_of(poly: PackedVector2Array) -> Rect2:
	var b := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		b = b.expand(p)
	return b


static func _facing(poly: PackedVector2Array) -> PackedVector2Array:
	if not Geometry2D.is_polygon_clockwise(poly):
		return poly
	var r := poly.duplicate()
	r.reverse()
	return r


## One more outline laid on those that lie there already: what it touches becomes one with it, holes and all. rings = [{"out" (an outline), "holes" (what
## is left free inside it), "box"}, ...]. Changes `rings`; returns the one the new outline is now part of.
static func laid_on(rings: Array, outline_: PackedVector2Array) -> Dictionary:
	var cur := {"out": _facing(outline_), "holes": [], "box": box_of(outline_)}
	var again := true
	while again:                                               # (what it has become may touch what it did not touch before)
		again = false
		for r: Dictionary in rings.duplicate():
			if not (r.box as Rect2).intersects(cur.box) or not _solid_both(r, cur):
				continue
			var holes := []
			var out := PackedVector2Array()
			for m in Geometry2D.merge_polygons(r.out, cur.out):
				if Geometry2D.is_polygon_clockwise(m):
					holes.append(m)
				elif out.is_empty() or size(m) > size(out):
					out = m
			for two in [[r, cur], [cur, r]]:
				for h in two[0].holes:
					for m in Geometry2D.clip_polygons(h, two[1].out):
						if not Geometry2D.is_polygon_clockwise(m):
							holes.append(m)
			for h in r.holes:
				for k in cur.holes:
					holes.append_array(Geometry2D.intersect_polygons(h, k))
			rings.erase(r)
			cur = {"out": out, "holes": holes.filter(func(h): return size(h) > 0.02).map(func(h): return _facing(h)), "box": box_of(out)}
			again = true
	rings.append(cur)
	return cur


## Do two of those overlap with more than their holes?
static func _solid_both(a: Dictionary, b: Dictionary) -> bool:
	var some := Geometry2D.intersect_polygons(a.out, b.out)
	for h in a.holes + b.holes:
		var next: Array[PackedVector2Array] = []
		for q in some:
			next.append_array(Geometry2D.clip_polygons(q, h))
		some = next
	return some.any(func(q): return not Geometry2D.is_polygon_clockwise(q) and size(q) > 0.0001)


## D3: a thin tongue of a bent quay's paving that runs up into the land by itself is left off (one ray from its edge came as far as a
## lane, those beside it were stopped by the ground before).
static func _tongues_off(poly: PackedVector2Array, pts: Array) -> PackedVector2Array:
	var half := float(cfg.slot) * 0.5
	var thin := [poly]                                           # what no circle of the slot's width fits into
	for body in Geometry2D.offset_polygon(poly, -half, Geometry2D.JOIN_MITER):
		for wide in Geometry2D.offset_polygon(body, half + 0.01, Geometry2D.JOIN_MITER):
			var left := []
			for c in thin:
				left.append_array(Geometry2D.clip_polygons(c, wide))
			thin = left
	for c: PackedVector2Array in thin:
		if Geometry2D.is_polygon_clockwise(c) or size(c) < 0.3 or Array(c).any(func(q): return on_edge(q, pts, 0.1)):
			continue                                                 # (a hole; the point of a corner; paving along the water)
		var best := PackedVector2Array()
		for r in Geometry2D.clip_polygons(poly, Geometry2D.offset_polygon(c, 0.02)[0]):
			if not Geometry2D.is_polygon_clockwise(r) and size(r) > size(best):
				best = r
		if size(best) > size(poly) * 0.7:
			poly = best
	return poly


## G7: the edge is only as long as the paving behind it: where the ground left a part of it bare, the longest whole stretch is kept. False
## when hardly half of what was drawn is.
static func _only_paved(R: Dictionary, poly: PackedVector2Array) -> bool:
	var ring := Array(poly)
	if ring.size() < 3:
		return true                                               # (said below)
	ring.append(ring[0])
	var whole := length(R.pts)
	var n := maxi(1, ceili(whole / 0.5))
	var best := [0.0, 0.0]
	var from := -1.0
	for k in n + 1:
		var s := whole * k / n
		var q: Vector2 = _on_line(R.pts, s)[0]
		if Geometry2D.is_point_in_polygon(q, poly) or on_edge(q, ring, 0.12):
			if from < 0.0:
				from = s
			if s - from > best[1] - best[0]:
				best = [from, s]
		else:
			from = -1.0
	if best[0] <= 0.0 and best[1] >= whole - 0.01:
		return true
	if best[1] - best[0] < maxf(float(cfg.least_m), whole * 0.5):
		return false
	var cut := _between(R.pts, R.turns, best[0], best[1])
	R.pts = cut[0]
	R.turns = cut[1]
	R.len = length(R.pts)
	return true


## D3: where an end of a bent quay's edge has no paving beside it (a house stands close there), that bit of the edge is left off.
static func _bare_ends_off(R: Dictionary, poly: PackedVector2Array) -> PackedVector2Array:
	var off := [0.0, 0.0]
	for e in 2:
		while off[e] < float(R.len) * 0.4:
			var at := _on_line(R.pts, off[e] + 0.1 if e == 0 else float(R.len) - off[e] - 0.1)
			if Geometry2D.is_point_in_polygon((at[0] as Vector2) + (at[1] as Vector2).orthogonal() * float(R.side) * 0.35, poly):
				break
			off[e] += 0.2
	if off[0] + off[1] < 0.3:
		return poly
	var cut := _between(R.pts, R.turns, off[0], float(R.len) - off[1])
	R.pts = cut[0]
	R.turns = cut[1]
	R.len = length(R.pts)
	for by: float in [-0.12, 0.12]:                              # and the sliver of paving along it
		var best := PackedVector2Array()
		for c in Geometry2D.offset_polygon(poly, by, Geometry2D.JOIN_MITER):
			if size(c) > size(best) and not Geometry2D.is_polygon_clockwise(c):
				best = c
		if best.is_empty():
			return poly
		poly = best
	return poly


## G7: the nearest place to a spot where a quay's edge may stand: the spot itself where it may; from too far up the land down to the shore, and
## from too far out, or over water that is too deep, in towards the land. The spot itself too when the shore is more than reach_in metres away.
## (Down to ground of slide_to metres over the water, lower than the edge may stand: so there is room for a rise between two such clicks.)
static func to_shore(p: Vector2, ground: Callable) -> Vector2:
	ready()
	var h := float(ground.call(p))
	if h > float(cfg.edge_land):
		var top := float(cfg.slide_to)
		for r in range(1, int(cfg.reach_in) + 1):
			var low := INF
			var d := Vector2.ZERO                                    # (the way to the lowest of the first ring that comes down to it)
			for k in 32:
				var w := Vector2.from_angle(TAU * k / 32.0)
				var g := float(ground.call(p + w * r))
				if g <= top and g < low:
					low = g
					d = w
			if d != Vector2.ZERO:
				var a := r - 1.0
				var b := float(r)
				for i in 6:
					var m := (a + b) * 0.5
					if float(ground.call(p + d * m)) <= top:
						b = m
					else:
						a = m
				return p + d * b
		return p
	if h >= 0.0:
		return p
	var on := _to_land(p, ground, float(cfg.out_most) + float(cfg.reach_in))
	if is_inf(on.x) or (h >= -float(cfg.max_depth) and on.distance_to(p) <= float(cfg.out_most)):
		return p
	var out := minf(on.distance_to(p), float(cfg.out_most) - 0.5)
	while out > 0.0 and float(ground.call(on.move_toward(p, out))) < 0.1 - float(cfg.max_depth):
		out -= 0.25
	return on.move_toward(p, maxf(out, 0.0))


## D3: the nearest land to a spot, at most out_most metres off (or `most`), or INF.
static func _to_land(p: Vector2, land: Callable, most := -1.0) -> Vector2:
	if float(land.call(p)) >= 0.0:
		return p
	var r := 1.0
	while r <= (float(cfg.out_most) if most < 0.0 else most) + 0.01:
		var best := Vector2.INF                                   # (the highest of the first land met: the straightest way to it)
		var high := 0.0
		for k in 16:
			var q := p + Vector2.from_angle(TAU * k / 16.0) * r
			var h := float(land.call(q))
			if h >= high:
				high = h
				best = q
		if not is_inf(best.x):
			return best
		r += 1.0
	return Vector2.INF


## D3: how far round an edge bends in all, degrees (its bends to one side and the other set against each other).
static func _turned(pts: Array) -> float:
	var heading := 0.0
	var lo := 0.0
	var hi := 0.0
	for i in range(1, pts.size() - 1):
		heading += rad_to_deg(((pts[i] as Vector2) - pts[i - 1]).angle_to((pts[i + 1] as Vector2) - pts[i]))
		lo = minf(lo, heading)
		hi = maxf(hi, heading)
	return hi - lo


## D3: the way the ground rises round a spot.
static func _uphill(p: Vector2, land: Callable) -> Vector2:
	var out := Vector2.ZERO
	for k in 16:
		var d := Vector2.from_angle(TAU * k / 16.0)
		for r: float in [3.0, 7.0]:
			out += d * clampf(float(land.call(p + d * r)), -4.0, 4.0)
	return out.normalized()


## D3: metres from a spot on piece `own` of the edge to the first of the lines its paving may not cross, straight back (INF = none).
static func _wall(a: Vector2, d: Vector2, own: int, pts: Array, bars: Array) -> float:
	if bars.is_empty() or own < 0:
		return INF
	var from := a.move_toward(((pts[own] as Vector2) + pts[own + 1]) * 0.5, 0.03)   # (from a corner: a hair to its own side of it)
	var to := from + d * (float(cfg.out_most) * 1.5 + float(cfg.on_land))
	var best := INF
	for i in bars.size():
		if i == own:
			continue
		var hit = Geometry2D.segment_intersects_segment(from, to, bars[i][0], bars[i][1])
		if hit != null:
			best = minf(best, from.distance_to(hit))
	return best


## The place `s` metres along a line, and the line's direction there.
static func _on_line(pts: Array, s: float) -> Array:
	for i in pts.size() - 1:
		var L := (pts[i] as Vector2).distance_to(pts[i + 1])
		if s <= L or i == pts.size() - 2:
			return [(pts[i] as Vector2).lerp(pts[i + 1], clampf(s / maxf(L, 0.001), 0.0, 1.0)), (pts[i] as Vector2).direction_to(pts[i + 1])]
		s -= L
	return [pts[0], Vector2.RIGHT]


## The ends of a planned edge drawn back from what stands there, so it stops cleanly beside it.
static func _free_ends(R: Dictionary, stop: Callable) -> void:
	var S := stretches(R.pts.size(), R.turns)
	var whole := length(R.pts)
	var back := [0.0, 0.0]
	for e in 2:
		var E: Array = S[0] if e == 0 else S[-1]
		var L := length(R.pts.slice(E[0], E[1] + 1))
		while back[e] < minf(L - 0.5, float(cfg.trim)) and str(stop.call(_on_line(R.pts, back[e] if e == 0 else whole - back[e])[0])) != "":
			back[e] += 0.1
	if back[0] > 0.0 or back[1] > 0.0:
		var cut := _between(R.pts, R.turns, back[0], whole - back[1])
		R.pts = cut[0]
		R.turns = cut[1]
		R.len = length(R.pts)


## G7: an end drawn up on the land (from a lane down to the shore, say) is left off as far as the ground is too high for the edge.
static func _ends_down(R: Dictionary, ground: Callable) -> void:
	var whole := length(R.pts)
	var back := [0.0, 0.0]
	for e in 2:
		while back[0] + back[1] < whole and float(ground.call(_on_line(R.pts, back[e] if e == 0 else whole - back[e])[0])) > float(cfg.edge_land):
			back[e] += 0.25
	if back[0] + back[1] <= 0.0 or back[0] + back[1] > whole - 0.5:   # (all of it: it is said to be too far inland below)
		return
	var cut := _between(R.pts, R.turns, back[0], whole - back[1])
	R.pts = cut[0]
	R.turns = cut[1]
	R.len = length(R.pts)


## The part of the edge from s0 to s1 metres along it: [its points, its corners].
static func _between(pts: Array, turns: Array, s0: float, s1: float) -> Array:
	var out := []
	var at := []
	var s := 0.0
	for i in pts.size() - 1:
		var L := (pts[i] as Vector2).distance_to(pts[i + 1])
		if s0 < s + L - 0.01 and s1 > s + 0.01:
			var a: Vector2 = (pts[i] as Vector2).lerp(pts[i + 1], clampf((s0 - s) / L, 0.0, 1.0))
			if out.is_empty():
				out.append(a)
			elif turns.has(i):
				at.append(out.size() - 1)
			out.append((pts[i] as Vector2).lerp(pts[i + 1], clampf((s1 - s) / L, 0.0, 1.0)))
		s += L
	return [out, at]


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
		elif q == pts[0] or q == pts[-1]:                          # D3: an end that the side of the paving runs straight on from
			for i in p.size():
				if Geometry2D.get_closest_point_to_segment(q, p[i - 1], p[i]).distance_to(q) < 0.12:
					p.insert(i, q)
					break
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


## Q3: its runs along the sea as lines (as Piers.line_of): boats lie on `side`; "out" = the way to sea. D3: a curved run also has "bend",
## its points, "along", metres to each of them, "ways", the edge's direction at each, and "few", a plainer copy of its points; "dir"
## and "out" are then only its rough direction and the way to sea from its middle: ask spot() for a place on it.
static func runs(poly: Array, pts: Array, least: float, turns = null) -> Array:
	var out := []
	var ring := PackedVector2Array(poly)
	for e in stretches(pts.size(), turns):
		var a: Vector2 = pts[e[0]]
		var b: Vector2 = pts[e[1]]
		var L := a.distance_to(b)
		if e[1] > e[0] + 1:
			L = length(pts.slice(e[0], e[1] + 1))
		if L < maxf(least, 0.1):
			continue
		var d := a.direction_to(b)
		var run := {"at": a, "dir": d, "walk": L, "len": L, "walk_w": 0.0, "head_w": 0.0, "quay": true, "side": 1.0, "in": float(cfg.berths["in"]), "keep": float(cfg.berths.keep)}
		if e[1] > e[0] + 1:
			var p := PackedVector2Array(pts.slice(e[0], e[1] + 1))
			var along := PackedFloat32Array([0.0])
			var ways := PackedVector2Array([p[0].direction_to(p[1])])
			for i in range(1, p.size()):
				along.append(along[i - 1] + p[i].distance_to(p[i - 1]))
				ways.append((p[i - 1].direction_to(p[i]) + p[mini(i, p.size() - 2)].direction_to(p[mini(i + 1, p.size() - 1)])).normalized())
			run.merge({"bend": p, "along": along, "ways": ways, "few": plainer(p, float(cfg.curve.few), false)})
		var mid := spot(run, L * 0.5)
		if Geometry2D.is_point_in_polygon((mid[0] as Vector2) + (mid[2] as Vector2) * 0.4, ring):
			run.side = -1.0
			mid[2] = -(mid[2] as Vector2)
		run["out"] = mid[2]
		out.append(run)
	return out


## The place `t` metres along a run (or a pier): [place, the way it runs there, the way to sea there].
static func spot(L: Dictionary, t: float) -> Array:
	var p: Vector2 = L.at
	var d: Vector2 = L.dir
	if L.has("bend"):
		var i := clampi((L.along as PackedFloat32Array).bsearch(t), 1, L.along.size() - 1)
		var u: float = (t - L.along[i - 1]) / maxf(L.along[i] - L.along[i - 1], 0.001)
		p = (L.bend[i - 1] as Vector2).lerp(L.bend[i], u)
		d = (L.ways[i - 1] as Vector2).lerp(L.ways[i], clampf(u, 0.0, 1.0)).normalized()
	else:
		p += d * t
	return [p, d, Vector2(-d.y, d.x) * float(L.side)]


## Where something `long` metres long lies along a run with its middle `t` metres along: [the place on the edge beside its middle, the
## way it lies, the way to sea, how far the edge strays from a straight line there]. The place is as far out as the edge gets there.
static func beside(L: Dictionary, t: float, long: float) -> Array:
	var e := spot(L, t)
	if not L.has("bend"):
		return e + [0.0]
	var a: Vector2 = spot(L, t - long * 0.5)[0]
	var b: Vector2 = spot(L, t + long * 0.5)[0]
	var d := a.direction_to(b)
	var out := Vector2(-d.y, d.x) * float(L.side)
	var lo := 0.0
	var hi := 0.0
	for i in L.along.size():
		if L.along[i] > t - long * 0.5 and L.along[i] < t + long * 0.5:
			var m := ((L.bend[i] as Vector2) - a).dot(out)
			lo = minf(lo, m)
			hi = maxf(hi, m)
	return [(a + b) * 0.5 + out * hi, d, out, hi - lo]


## The nearest place on a run to a spot: [how far off, metres along].
static func nearest(L: Dictionary, p: Vector2) -> Array:
	if not L.has("bend"):
		var t := clampf((p - (L.at as Vector2)).dot(L.dir), 0.0, float(L.len))
		return [p.distance_to((L.at as Vector2) + (L.dir as Vector2) * t), t]
	var best := [INF, 0.0]
	for i in range(1, L.bend.size()):
		var q := Geometry2D.get_closest_point_to_segment(p, L.bend[i - 1], L.bend[i])
		var d := q.distance_to(p)
		if d < best[0]:
			best = [d, L.along[i - 1] + q.distance_to(L.bend[i - 1])]
	return best


## Its paving's outline plain enough for ways and foam: a curve of it in a few straight pieces.
static func outline(poly: Array) -> PackedVector2Array:
	ready()
	return plainer(PackedVector2Array(poly), float(cfg.curve.few), true)


## The same line with fewer points: none left out was more than `tol` metres off it. ring = it closes on itself.
static func plainer(p: PackedVector2Array, tol: float, ring: bool) -> PackedVector2Array:
	var n := p.size()
	if n < (5 if ring else 3):
		return p
	var keep := PackedByteArray()
	keep.resize(n + 1)
	var todo := []
	keep[0] = 1
	if ring:                                                   # from its first point to the one furthest from it, and back
		var far := 0
		for i in n:
			if p[i].distance_squared_to(p[0]) > p[far].distance_squared_to(p[0]):
				far = i
		keep[far] = 1
		todo = [[0, far], [far, n]]
	else:
		keep[n - 1] = 1
		todo = [[0, n - 1]]
	while not todo.is_empty():
		var e: Array = todo.pop_back()
		var a := p[e[0]]
		var b := p[int(e[1]) % n]
		var most := tol
		var at := -1
		for i in range(e[0] + 1, e[1]):
			var d := Geometry2D.get_closest_point_to_segment(p[i], a, b).distance_to(p[i])
			if d > most:
				most = d
				at = i
		if at >= 0:
			keep[at] = 1
			todo.append([e[0], at])
			todo.append([at, e[1]])
	var out := PackedVector2Array()
	for i in n:
		if keep[i] == 1:
			out.append(p[i])
	return out if out.size() >= (3 if ring else 2) else p


## True where a piece of the outline lies on the edge that was drawn.
static func on_edge(p: Vector2, pts: Array, within := 0.08) -> bool:
	for i in pts.size() - 1:
		if Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1]).distance_to(p) < within:
			return true
	return false


## How far a spot is from the paving (0 on it).
static func away(poly: Array, p: Vector2) -> float:
	return maxf(0.0, PiazzaShape.edge_dist(PackedVector2Array(poly), p))
