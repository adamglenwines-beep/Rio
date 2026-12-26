class_name LaneRoute
extends RefCounted
## R2 (v1.174, Adam: a new lane "wraps round it and hugs its outline", as Manor Lords does). Rules only:
## this file draws nothing and knows nothing about the scene. Where a lane being drawn would run through an
## approved or built plot or a placed building, it goes round it instead, close to its outline, by the
## shorter way that is open. Where neither way is open (the gap is narrower than a lane, or the far side
## is sea or a cliff) that stretch is "bad": the game shows it red and does not keep the path.
## Numbers: data/plots.json -> lane.round.


## The ground a lane may not cross. `shapes`: outlines (plots, buildings), any winding. Each is grown by
## `grow` metres (half a lane plus the gap kept from a wall), outlines that then touch are joined into one
## (so a gap too narrow for a lane closes, and a row of houses is one thing to go round), and the ground of
## the lanes already drawn (`lanes`: their centre lines; `lane_free`: metres either side) is taken out
## again, so a new lane can always join or follow an old one. Returns outlines, counter-clockwise.
static func obstacles(shapes: Array, grow: float, lanes := [], lane_free := 0.0) -> Array:
	var out := []
	for s in shapes:
		var p := PackedVector2Array(s)
		if p.size() < 3:
			continue
		if Geometry2D.is_polygon_clockwise(p):
			p.reverse()
		for g in Geometry2D.offset_polygon(p, grow, Geometry2D.JOIN_MITER):
			if Geometry2D.is_polygon_clockwise(g):
				continue
			var cur: PackedVector2Array = g
			var again := true
			while again:
				again = false
				for i in out.size():
					if Geometry2D.intersect_polygons(cur, out[i]).is_empty():
						continue
					var best := PackedVector2Array()
					for m in Geometry2D.merge_polygons(cur, out[i]):
						if not Geometry2D.is_polygon_clockwise(m) and _area(m) > _area(best):
							best = m
					if best.is_empty():
						continue
					cur = best
					out.remove_at(i)
					again = true
					break
			out.append(cur)
	if lane_free > 0.0:
		for ln in lanes:
			var line := PackedVector2Array(ln)
			if line.size() < 2:
				continue
			for corridor in Geometry2D.offset_polyline(line, lane_free, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND):
				if Geometry2D.is_polygon_clockwise(corridor):
					continue
				var next := []
				for o in out:
					if Geometry2D.intersect_polygons(o, corridor).is_empty():
						next.append(o)
						continue
					for piece in Geometry2D.clip_polygons(o, corridor):
						if not Geometry2D.is_polygon_clockwise(piece) and _area(piece) > 0.5:
							next.append(piece)
				out = next
	return out


## The lane as it will really run. `pts`: the clicked points. `obs`: from obstacles(). `ok_at` (optional):
## (Vector2) -> may a lane lie there (dry land, not a cliff)? Returns {"pts": the points of the lane,
## "bad": [[from, to], ...] the stretches with no way round (kept straight), "round": how many things it
## went round}. A clicked point that lies inside something is moved to the nearest point of its outline.
## `lanes`, `snap` (optional): a point of the way round that falls within `snap` metres of a lane already
## there is put on that lane's centre line, so the new lane runs along the old one, not beside it in
## front of its houses.
static func route(pts: Array, obs: Array, ok_at := Callable(), lanes := [], snap := 0.0) -> Dictionary:
	var out := {"pts": [], "bad": [], "round": 0}
	var p := []
	for q in pts:
		p.append(_push_out(q, obs))
	if p.size() < 2:
		out.pts = p
		return out
	var line := [p[0]]
	for i in p.size() - 1:
		var a: Vector2 = p[i]
		var b: Vector2 = p[i + 1]
		var hits := []                                             # [entry t, exit t, obstacle, entry edge, exit edge]
		for k in obs.size():
			var o: PackedVector2Array = obs[k]
			var n := o.size()
			var t_in := INF
			var t_out := -INF
			var e_in := -1
			var e_out := -1
			var count := 0
			for e in n:
				var x = Geometry2D.segment_intersects_segment(a, b, o[e], o[(e + 1) % n])
				if x == null:
					continue
				count += 1
				var t := (x as Vector2).distance_to(a)
				if t < t_in:
					t_in = t
					e_in = e
				if t > t_out:
					t_out = t
					e_out = e
			if count >= 2 and t_out - t_in > 0.05 and e_in != e_out:
				hits.append([t_in, t_out, k, e_in, e_out])
		hits.sort_custom(func(u, v): return u[0] < v[0])
		var dir := (b - a).normalized()
		var past := -1.0
		for h in hits:
			if float(h[0]) < past:
				continue
			past = float(h[1])
			var o: PackedVector2Array = obs[int(h[2])]
			var n := o.size()
			var p_in := a + dir * float(h[0])
			var p_out := a + dir * float(h[1])
			var ways := [[], []]
			var e := (int(h[3]) + 1) % n                             # one way: on round the outline as it is listed
			var guard := 0
			while guard <= n:
				guard += 1
				ways[0].append(o[e])
				if e == int(h[4]):
					break
				e = (e + 1) % n
			e = int(h[3])                                            # the other way
			guard = 0
			while guard <= n:
				guard += 1
				ways[1].append(o[e])
				if e == (int(h[4]) + 1) % n:
					break
				e = (e - 1 + n) % n
			var best := []
			var best_len := INF
			var found := false
			for w in ways:
				var chain: Array = [p_in] + w + [p_out]
				var ln := 0.0
				var open := true
				for j in chain.size() - 1:
					var c0: Vector2 = chain[j]
					var c1: Vector2 = chain[j + 1]
					ln += c0.distance_to(c1)
					if ok_at.is_valid():
						var steps := maxi(1, int(ceil(c0.distance_to(c1))))
						for s in steps + 1:
							if not bool(ok_at.call(c0.lerp(c1, float(s) / steps))):
								open = false
								break
					if not open:
						break
				if open and ln < best_len:
					best_len = ln
					best = w
					found = true
			line.append(_on_lane(p_in, lanes, snap) if found else p_in)
			if found:
				for q in best:
					line.append(_on_lane(q, lanes, snap))
				out.round = int(out.round) + 1
			else:
				out.bad.append([p_in, p_out])
			line.append(_on_lane(p_out, lanes, snap) if found else p_out)
		line.append(b)
	# pull the line taut: a point that is not one of the clicks goes if the lane can run straight past it
	var i0 := 0
	while i0 < line.size() - 2:
		var far := i0 + 1
		for j in range(line.size() - 1, i0 + 1, -1):
			var clicks_between := false
			for k in range(i0 + 1, j):
				if p.has(line[k]):
					clicks_between = true
					break
			if not clicks_between and _free(line[i0], line[j], obs) and _open(line[i0], line[j], ok_at):
				far = j
				break
		for k in range(far - 1, i0, -1):
			line.remove_at(k)
		i0 += 1
	# a way round that comes on to a lane already there, when the path ends (or starts) on that lane too,
	# stops where it meets it: a junction, not a second lane laid along the first
	if snap > 0.0 and line.size() > 2:
		var on := []
		for q in line:
			on.append(_lane_dist(q, lanes) < 0.05)
		if on[-1]:
			var first := line.size() - 1
			while first > 1 and on[first - 1]:
				first -= 1
			line = line.slice(0, first + 1)
			on = on.slice(0, first + 1)
		if on[0]:
			var last := 0
			while last < line.size() - 2 and on[last + 1]:
				last += 1
			line = line.slice(last)
	var tidy := []                                                 # no two points on top of each other
	for q in line:
		if tidy.is_empty() or (tidy[-1] as Vector2).distance_to(q) > 0.4:
			tidy.append(q)
		elif q == line[-1]:
			tidy[-1] = q
	out.pts = tidy
	return out


## The last step: the finished lane is a smooth curve through the points, and a curve cuts its corners, so
## it can still clip a wall. Wherever the smoothed centre line comes nearer than `need` metres to one of
## `shapes` (the plain outlines, not grown), a point is added there, pushed out to `push` metres from the
## wall, and the curve is tried again (a few times, pushing a little further each time). Stretches that lie
## on a lane already there are left alone. Returns the points.
static func relax(pts: Array, shapes: Array, lanes: Array, need: float, push: float) -> Array:
	var p := pts.duplicate()
	for it in 6:
		if p.size() < 2:
			break
		var line := Plots.smooth(p, false, 0.5)
		var adds := []                                             # [where on the line, the new point]
		var run_best := INF
		var run_at := -1
		var run_c := Vector2.ZERO
		var run_in := false
		for i in range(1, line.size()):
			var q := line[i]
			var d := INF
			var c := q
			var inside := false
			if i < line.size() - 1 and _lane_dist(q, lanes) > 0.25:
				for sh in shapes:
					var poly := PackedVector2Array(sh)
					if Geometry2D.is_point_in_polygon(q, poly):
						inside = true
					for e in poly.size():
						var x := Geometry2D.get_closest_point_to_segment(q, poly[e], poly[(e + 1) % poly.size()])
						if x.distance_to(q) < d:
							d = x.distance_to(q)
							c = x
			var bad := inside or d < need
			if bad and (inside and not run_in or (inside == run_in and (d > run_best if inside else d < run_best)) or run_at < 0):
				run_best = d
				run_at = i
				run_c = c
				run_in = inside
			if not bad and run_at >= 0:
				var at := line[run_at]
				var away := (run_c - at).normalized() if run_in else (at - run_c).normalized()
				if away == Vector2.ZERO:
					away = Vector2(1, 0)
				adds.append([at, run_c + away * (push + 0.4 * it)])
				run_at = -1
				run_best = INF
				run_in = false
		if adds.is_empty():
			break
		for a in adds:
			var best := 0
			var bd := INF
			for j in p.size() - 1:
				var x := Geometry2D.get_closest_point_to_segment(a[0], p[j], p[j + 1])
				if x.distance_to(a[0]) < bd:
					bd = x.distance_to(a[0])
					best = j
			var near := -1
			for j in range(1, p.size() - 1):
				if (p[j] as Vector2).distance_to(a[0]) < 1.2:
					near = j
			if near >= 0:
				p[near] = a[1]
			else:
				p.insert(best + 1, a[1])
	return p


## `q`, or the nearest point of a lane's centre line if one runs within `snap` metres.
static func _on_lane(q: Vector2, lanes: Array, snap: float) -> Vector2:
	var best := q
	var bd := snap
	for ln in lanes:
		for i in (ln as PackedVector2Array).size() - 1:
			var c := Geometry2D.get_closest_point_to_segment(q, ln[i], ln[i + 1])
			if c.distance_to(q) < bd:
				bd = c.distance_to(q)
				best = c
	return best


## Does the straight line from a to b keep out of every obstacle (touching an outline at its ends is fine)?
static func _free(a: Vector2, b: Vector2, obs: Array) -> bool:
	var dir := (b - a).normalized()
	var a2 := a + dir * 0.02
	var b2 := b - dir * 0.02
	for o in obs:
		var n: int = o.size()
		for e in n:
			if Geometry2D.segment_intersects_segment(a2, b2, o[e], o[(e + 1) % n]) != null:
				return false
		for f in [0.25, 0.5, 0.75]:
			if Geometry2D.is_point_in_polygon(a.lerp(b, f), o) and _edge_dist(a.lerp(b, f), o) > 0.03:
				return false
	return true


static func _edge_dist(q: Vector2, o: PackedVector2Array) -> float:
	var d := INF
	for e in o.size():
		d = minf(d, Geometry2D.get_closest_point_to_segment(q, o[e], o[(e + 1) % o.size()]).distance_to(q))
	return d


static func _open(a: Vector2, b: Vector2, ok_at: Callable) -> bool:
	if not ok_at.is_valid():
		return true
	var steps := maxi(1, int(ceil(a.distance_to(b))))
	for s in steps + 1:
		if not bool(ok_at.call(a.lerp(b, float(s) / steps))):
			return false
	return true


static func _lane_dist(q: Vector2, lanes: Array) -> float:
	var d := INF
	for ln in lanes:
		for i in (ln as PackedVector2Array).size() - 1:
			d = minf(d, Geometry2D.get_closest_point_to_segment(q, ln[i], ln[i + 1]).distance_to(q))
	return d


## A point inside an obstacle goes to the nearest point of its outline (a touch outside it).
static func _push_out(q: Vector2, obs: Array) -> Vector2:
	for o in obs:
		if not Geometry2D.is_point_in_polygon(q, o):
			continue
		var best := q
		var bd := INF
		var n: int = o.size()
		for e in n:
			var c := Geometry2D.get_closest_point_to_segment(q, o[e], o[(e + 1) % n])
			if c.distance_to(q) < bd:
				bd = c.distance_to(q)
				best = c
		return best + (best - q).normalized() * 0.1 if bd > 0.001 else best
	return q


static func _area(poly: PackedVector2Array) -> float:
	var a := 0.0
	var n := poly.size()
	for i in n:
		a += poly[i].cross(poly[(i + 1) % n])
	return absf(a) * 0.5
