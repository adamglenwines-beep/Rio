class_name PlotRows
## Part B of the plots run (v1.347 on): how houses fit together. The planner (plots.gd) lays houses along the lanes one after another. What is
## here comes after that, and works on the houses it has just planned:
##   ends (B1)      the last house of a row takes in the scrap beside it; where that makes it too wide, the last two share the ground.
##   corners (B2)   corner houses where lanes cross too, and they grow to meet the rows on both sides.
##   converge (B3)  where two lanes come together slowly: one last house about as wide as its neighbours, then paving to the point.
##   backs (B4)     the backs of a row stand on one line; rows of two lanes run back until their lines meet, and share walls there.
##   loops (B5)     inside a small loop the houses take in the scraps in the middle.
## Only planned houses ever change. One that is stored (approved or built: it has "pid", a piece of one "of_pid") stands in the way, no more.
## Outlines never have an inward corner, and each neighbour takes one straight slice off a house that grows: so houses that meet share a straight
## wall, and no two of them overlap.
## Numbers: data/plots.json -> rows, with one on/off line for each chunk. All of it off: Test tools "Tidier rows", or the flag --oldrows.

static var off := false
static var say := "--rowsay" in OS.get_cmdline_user_args()   # a line for everything it tries (for whoever works on this)

const ROW_KINDS := ["strip", "edge", "pair", "through", "cut"]


static func note(t: String) -> void:
	if say:
		print("   rows: " + t)


static func on(P: Plots, part: String) -> bool:
	return not off and bool((P.cfg.get("rows", {}) as Dictionary).get(part, {}).get("on", false))


static func num(P: Plots, key: String) -> float:
	return float(P.cfg.rows.shape[key])


# ---------------------------------------------------------------- outlines

## The part of an outline on one side of a line through `o`: the side `n` points to.
static func side_of(poly: Array, o: Vector2, n: Vector2) -> Array:
	var out := []
	var k := poly.size()
	for i in k:
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % k]
		var da := n.dot(a - o)
		var db := n.dot(b - o)
		if da >= -1e-4:
			out.append(a)
		if (da > 1e-4 and db < -1e-4) or (da < -1e-4 and db > 1e-4):
			out.append(a.lerp(b, da / (da - db)))
	return out


static func hull(points: Array) -> Array:
	var h := Array(Geometry2D.convex_hull(PackedVector2Array(points)))
	h.pop_back()
	return h


## What is left of the outline `want` beside another one: one straight slice comes off, along a wall of the other or a wall of `keep`, so that
## `keep` (the house as it stands) stays whole and as much ground as can be is left. [] if no such slice exists.
static func past(want: Array, other: Array, keep: Array, slack := 0.15) -> Array:
	if not Plots._overlap(want, other):
		return want
	var best := []
	var most := -1.0
	for turn in 2:
		var walls: Array = other if turn == 0 else keep
		var inner: Array = keep if turn == 0 else other
		var mid := Plots._centre(walls)
		var n := walls.size()
		for e in n:
			var p: Vector2 = walls[e]
			var out := ((walls[(e + 1) % n] as Vector2) - p).orthogonal().normalized()
			if out.dot(mid - p) > 0.0:
				out = -out
			var clear := true
			for q in inner:
				if out.dot((q as Vector2) - p) < -slack:
					clear = false
					break
			if not clear:
				continue
			var got := side_of(want, p, out if turn == 0 else -out)
			var a := Plots._area(got) if got.size() >= 3 else 0.0
			if a > most:
				most = a
				best = got
	return best


## An outline cut back to free ground: clear of every house but those in `skip`, of piazzas, of paving kept with stored plots, of lanes.
static func carve(P: Plots, want: Array, keep: Array, skip: Dictionary) -> Array:
	var c := Plots._centre(want)
	var r := 0.0
	for q in want:
		r = maxf(r, c.distance_to(q))
	for j in P.houses.size():
		var o: Dictionary = P.houses[j]
		if skip.has(j) or c.distance_to(o.c) > r + float(o.r):
			continue
		want = past(want, o.poly, keep)
		if want.size() < 3:
			return []
	for ko in P.keep_out:
		want = past(want, Array(ko), keep)
		if want.size() < 3:
			return []
	for w in P._strips_put:
		if c.distance_to(w[0]) < r + 8.0:
			want = past(want, hull(w), keep)
			if want.size() < 3:
				return []
	if P.lane_on_it(want, 0.55):                               # a lane under it: slice along the lane's edge, a short bit of lane at a time
		for lp in P.lane_bits(c, r):
			want = past(want, lp, keep, 0.3)
			if want.size() < 3:
				return []
	return want


## A leftover's outline, straightened, can lap over a wall beside it: cut back along that wall.
static func clear(P: Plots, poly: Array) -> Array:
	var core := []
	for bit in Geometry2D.offset_polygon(PackedVector2Array(poly), -0.45, Geometry2D.JOIN_MITER):
		if core.is_empty() or Plots._area(Array(bit)) > Plots._area(core):
			core = Array(bit)
	if core.size() < 3:
		return poly                                           # (a strip under a metre wide: paving, or nothing)
	var got := carve(P, poly, core, {})
	return got if got.size() >= 3 else poly


## Fewer corners: the ones that matter least go, one by one, until there are `most` or fewer and no wall is shorter than `wall`. The front (the
## first two corners) stays, and so does all of `keep` but `slack` metres. [] if that cannot be done.
static func plainer(poly: Array, keep: Array, most: int, wall: float, slack := 0.25) -> Array:
	var p := []
	for q in poly:
		if p.is_empty() or (p[-1] as Vector2).distance_to(q) > 0.05:
			p.append(q)
	if p.size() > 1 and (p[0] as Vector2).distance_to(p[-1]) < 0.05:
		p.pop_back()
	while true:
		var n := p.size()
		if n < 3:
			return []
		var worst := 1e9
		var at := -1
		var short := false
		for i in range(1, n):
			short = short or (p[i] as Vector2).distance_to(p[(i + 1) % n]) < wall
		for i in range(2, n):
			var a: Vector2 = p[i - 1]
			var b: Vector2 = p[i]
			var d: Vector2 = p[(i + 1) % n]
			var loss := absf((b - a).cross(d - a)) * 0.5
			if short and a.distance_to(b) >= wall and b.distance_to(d) >= wall and loss > 0.03:
				continue
			if loss >= worst:
				continue
			var out := (d - a).orthogonal().normalized()
			if out.dot(b - a) < 0.0:
				out = -out
			var whole := true
			for q in keep:
				if out.dot((q as Vector2) - a) > slack:
					whole = false
					break
			if whole:
				worst = loss
				at = i
		if n > most or short or worst < 0.03:
			if at < 0:
				return []
			p.remove_at(at)
		else:
			return p
	return []


static func shortest(poly: Array) -> float:
	var out := 1e9
	for i in poly.size():
		out = minf(out, (poly[i] as Vector2).distance_to(poly[(i + 1) % poly.size()]))
	return out


## The outline of a leftover that becomes a house of its own (its front first), without walls too short to build or to change by hand: the
## corners that matter least go, as long as `least` square metres stay.
static func built_well(P: Plots, poly: Array, least: float) -> Array:
	var most := int(P.cfg.rows.loops.corners)
	for part in [1.0, 0.6, 0.3]:
		if poly.size() <= most and shortest(poly) >= num(P, "wall_min") * part:
			break
		var p := plainer(poly, [], most, num(P, "wall_min") * part)
		if p.size() >= 4 and Plots._area(p) >= least and Plots._min_corner(p) >= num(P, "corner_min"):
			return p
	return poly


## An outline without its parts thinner than twice `by`.
static func no_spikes(poly: Array, by: float) -> Array:
	var best := []
	for core in Geometry2D.offset_polygon(PackedVector2Array(poly), -by, Geometry2D.JOIN_MITER):
		for full in Geometry2D.offset_polygon(core, by, Geometry2D.JOIN_MITER):
			for bit in Geometry2D.intersect_polygons(full, PackedVector2Array(poly)):
				if best.is_empty() or Plots._area(Array(bit)) > Plots._area(best):
					best = Array(bit)
	return Plots._simplify(best, 0.1, 6, 1.0) if best.size() > 3 else best


## The same outline, begun at its front: the corners nearest these two come first, and it goes round the way a house's outline does. [] if they
## are not neighbours.
static func from_front(poly: Array, a: Vector2, b: Vector2) -> Array:
	var ia := 0
	var ib := 0
	for i in poly.size():
		if (poly[i] as Vector2).distance_to(a) < (poly[ia] as Vector2).distance_to(a):
			ia = i
		if (poly[i] as Vector2).distance_to(b) < (poly[ib] as Vector2).distance_to(b):
			ib = i
	var n := poly.size()
	var out := []
	if (ia + 1) % n == ib:
		for k in n:
			out.append(poly[(ia + k) % n])
	elif (ib + 1) % n == ia:
		for k in n:
			out.append(poly[(ia - k + n) % n])
	return out


## A piece of ground cut up in parts without inward corners, the largest first: each cut runs on from a wall beside an inward corner, so parts
## share straight walls with what stands there.
static func parts_of(poly: Array) -> Array:
	var out := []
	var rest := [poly]
	while not rest.is_empty() and out.size() < 6:
		var p: Array = rest.pop_back()
		if Plots._area(p) < 1.0:
			continue
		var part := _largest(p, 3)
		if part.size() < 3 or Plots._area(part) < 1.0:
			continue
		out.append(part)
		for core in Geometry2D.clip_polygons(PackedVector2Array(p), PackedVector2Array(part)):
			if Geometry2D.is_polygon_clockwise(core):
				continue
			for thin in Geometry2D.offset_polygon(core, -0.1, Geometry2D.JOIN_MITER):   # (no slits)
				for full in Geometry2D.offset_polygon(thin, 0.1, Geometry2D.JOIN_MITER):
					rest.append(Plots._simplify(Array(full), 0.06, 99, 0.0))
	out.sort_custom(func(x, y): return Plots._area(x) > Plots._area(y))
	return out


static func _largest(poly: Array, cuts: int) -> Array:
	var h := hull(poly)
	var area := Plots._area(poly)
	if Plots._area(h) - area < maxf(0.35, area * 0.05):
		return h
	if cuts <= 0:
		return []
	var way := 0.0                                             # which way round it goes
	var n := poly.size()
	for i in n:
		way += (poly[i] as Vector2).cross(poly[(i + 1) % n])
	var worst := []                                            # its inward corners, the deepest first
	for i in n:
		var a: Vector2 = poly[(i - 1 + n) % n]
		var b: Vector2 = poly[i]
		var c: Vector2 = poly[(i + 1) % n]
		var t := (b - a).cross(c - b) * signf(way)
		if t < -0.02:
			worst.append([t / maxf((b - a).length() * (c - b).length(), 0.01), a, b, c])
	worst.sort_custom(func(x, y): return float(x[0]) < float(y[0]))
	var best := []
	for w in worst.slice(0, 2):
		for dir in [(w[2] as Vector2) - w[1], (w[3] as Vector2) - w[2]]:
			var u: Vector2 = (dir as Vector2).normalized() * 60.0
			var o: Vector2 = (w[2] as Vector2)
			for side in [u.orthogonal(), -u.orthogonal()]:
				for bit in Geometry2D.intersect_polygons(PackedVector2Array(poly), PackedVector2Array([o - u, o + u, o + u + side, o - u + side])):
					if Geometry2D.is_polygon_clockwise(bit) or Plots._area(Array(bit)) < maxf(1.0, Plots._area(best) if best.size() > 2 else 0.0):
						continue
					var got := _largest(Plots._simplify(Array(bit), 0.06, 99, 0.0), cuts - 1)
					if got.size() > 2 and (best.is_empty() or Plots._area(got) > Plots._area(best)):
						best = got
	return best


# ---------------------------------------------------------------- houses

static func stored(h: Dictionary) -> bool:
	return h.has("pid") or h.has("of_pid") or h.has("cottage") or h.has("fixed_plot")


## May this row house change its outline? Not when it is stored, is an added piece, or faces a piazza.
static func may(h: Dictionary) -> bool:
	return not stored(h) and str(h.kind) in ROW_KINDS and (not bool(h.get("front", false)) or bool(h.get("free", false)))


## How much the ground climbs from one end of a front to the other.
static func climb(P: Plots, a: Vector2, b: Vector2) -> float:
	return absf(float(P.ground.call(a)) - float(P.ground.call(b))) if P.ground.is_valid() else 0.0


## Is this a good outline for a row house: no sharp corner, not too wide, too large or too steep along the front, inside the shape being
## planned? `was`: how much its front climbed before (a front that climbs no more than that is all right).
static func good(P: Plots, poly: Array, was: float, most: int) -> bool:
	if poly.size() < 4 or poly.size() > most or Plots._min_corner(poly) < num(P, "corner_min"):
		if say: note("corners: %d, sharpest %.0f" % [poly.size(), Plots._min_corner(poly) if poly.size() > 2 else 0.0])
		return false
	var w := (poly[0] as Vector2).distance_to(poly[1])
	if w > float(P.cfg.house.width_max) + 0.01 or w < float(P.cfg.house.width_min) - 0.01 or Plots._area(poly) > num(P, "area_max"):
		if say: note("size: %.1f wide, %.0f m2" % [w, Plots._area(poly)])
		return false
	if climb(P, poly[0], poly[1]) > maxf(float(P.cfg.slope.front_rise), was) + 0.02:
		if say: note("climbs %.2f" % climb(P, poly[0], poly[1]))
		return false
	if P.zone_only and not P.in_zones(poly):
		if say: note("outside the shape: %s" % str(poly))
		return false
	return true


static func apply(P: Plots, j: int, poly: Array) -> void:
	var h: Dictionary = P.houses[j]
	if say: note("%d: %.0f m2 becomes %.0f" % [j, Plots._area(h.poly), Plots._area(poly)])
	if str(h.kind) != "wedge":
		h.s0 = float(h.s0) - ((h.a as Vector2) - poly[0]).dot(h.dir)
		h.s1 = float(h.s1) + ((poly[1] as Vector2) - h.b).dot(h.dir)
		h.a = poly[0]
		h.b = poly[1]
		h.w = (h.a as Vector2).distance_to(h.b)
		h.dir = ((h.b as Vector2) - h.a).normalized()
		var back := (h.dir as Vector2).orthogonal()
		h.back = back if back.dot(h.back) > 0.0 else -back
		h.na = ((poly[-1] as Vector2) - h.a).normalized()
		h.nb = ((poly[2] as Vector2) - h.b).normalized()
	P._set_shape(h, poly)


## The planned row house that begins where house j's side wall stands, on the same side of the same lane (at_b: beyond its second front corner,
## else before its first). -1 if none.
static func beside(P: Plots, j: int, at_b: bool) -> int:
	var h: Dictionary = P.houses[j]
	var f: Vector2 = h.b if at_b else h.a
	for i in P.houses.size():
		var o: Dictionary = P.houses[i]
		if i != j and may(o) and int(o.path) == int(h.path) and float(o.side) == float(h.side) and f.distance_to(o.a if at_b else o.b) < 0.25:
			return i
	return -1


## The rows of planned houses: for each side of each lane, its houses in order.
static func rows_of(P: Plots) -> Array:
	var by := {}
	for i in P.houses.size():
		var h: Dictionary = P.houses[i]
		if may(h):
			by.get_or_add("%d|%d" % [int(h.path), int(h.side)], []).append(i)
	var out := []
	for k in by:
		var list: Array = by[k]
		list.sort_custom(func(x, y): return float(P.houses[x].s0) < float(P.houses[y].s0))
		out.append(list)
	return out


## How far a row turns towards its own backs from one house to the next, in degrees (less than 0: it turns away, and the walls fan out).
static func turn(h1: Dictionary, h2: Dictionary) -> float:
	return rad_to_deg((h1.dir as Vector2).angle_to(h2.dir)) * signf((h1.dir as Vector2).cross(h1.back))


## Which side of a lane is the inside of a loop: 1 or -1, or 0 for a lane that is no loop. And how wide the ground inside is.
static func loop_of(P: Plots, pi: int) -> Array:
	if pi < 0 or pi >= P.lines.size():
		return [0, 0.0]
	var pts: PackedVector2Array = P.lines[pi].pts
	var n := pts.size()
	if n < 12 or (not bool(P.lines[pi].closed) and pts[0].distance_to(pts[n - 1]) > 9.0):
		return [0, 0.0]
	var all := 0.0
	for i in range(1, n - 1):
		all += (pts[i] - pts[i - 1]).angle_to(pts[i + 1] - pts[i])
	if absf(all) < deg_to_rad(230.0):
		return [0, 0.0]
	var c := Vector2.ZERO
	for q in pts:
		c += q / float(n)
	var r := 0.0
	for q in pts:
		r += c.distance_to(q) / float(n)
	return [1 if all > 0.0 else -1, (r - P.half_w) * 2.0]


# ---------------------------------------------------------------- the ground left over, taken in by the houses beside it (B1, B2, B4, B5)

## Does any of it that takes in leftover ground apply?
static func fills(P: Plots) -> bool:
	return on(P, "ends") or on(P, "corners") or on(P, "backs") or on(P, "loops")


## The leftovers of one pocket, taken in by the houses beside them, one after another; after each the ground left is worked out afresh. A piece
## with room for a house of its own is let be, unless `all`.
static func settle(P: Plots, outline: PackedVector2Array, all := false) -> void:
	var done := {}                                             # pieces nobody could take in, not to be tried again until something beside them changes
	for go in 12:
		var changed := false
		for poly in P._left_over(outline):
			var parts := P._convex(poly)
			var own := false
			for part in parts:
				own = own or not all and own_house(P, part)
			if own:
				continue
			for piece in ([poly] + parts if parts.size() > 1 else [poly]):
				var key := "%d,%d,%d" % [roundi(Plots._centre(piece).x * 5.0), roundi(Plots._centre(piece).y * 5.0), roundi(Plots._area(piece) * 5.0)]
				if done.has(key):
					continue
				if take_in(P, piece):
					changed = true
					break
				done[key] = true
			if changed:
				break
		if not changed:
			return


## What lies round a piece of leftover ground: {"lane": metres of lane along it, "front": the longest of its sides along a lane, "open": metres
## along open ground, "round": all the way round, "walls": {house: {its wall: metres}}}.
static func around(P: Plots, poly: Array) -> Dictionary:
	var c := Plots._centre(poly)
	var r := 0.0
	for q in poly:
		r = maxf(r, c.distance_to(q))
	var near := []
	for j in P.houses.size():
		if c.distance_to(P.houses[j].c) < r + float(P.houses[j].r) + 0.5:
			near.append(j)
	var out := {"lane": 0.0, "front": 0.0, "open": 0.0, "round": 0.0, "walls": {}}
	var n := poly.size()
	for e in n:
		var p: Vector2 = poly[e]
		var q: Vector2 = poly[(e + 1) % n]
		var ln := p.distance_to(q)
		out.round += ln
		if ln < 0.05:
			continue
		var away := (q - p).orthogonal() / ln
		if away.dot((p + q) * 0.5 - c) < 0.0:
			away = -away
		var m := maxi(2, int(ceil(ln / 0.5)))
		var by_lane := 0.0
		for k in m:
			var at := p.lerp(q, (k + 0.5) / m)
			if P.lane_dist(at + away * 0.4) < P.half_w + 0.15:
				by_lane += ln / m
				continue
			var hit := -1
			for j in near:
				if Plots._inside(P.houses[j].poly, at + away * 0.3):
					hit = j
					break
			if hit < 0:
				out.open += ln / m
				continue
			var hp: Array = P.houses[hit].poly
			var wall := 0
			var least := 1e9
			for w in hp.size():
				var d := Geometry2D.get_closest_point_to_segment(at, hp[w], hp[(w + 1) % hp.size()]).distance_to(at)
				if d < least:
					least = d
					wall = w
			var mine: Dictionary = out.walls.get_or_add(hit, {})
			mine[wall] = float(mine.get(wall, 0.0)) + ln / m
		out.lane += by_lane
		out.front = maxf(out.front, by_lane)
	return out


## Is this leftover large enough for a house of its own (plots.json -> fill, as before)?
static func own_house(P: Plots, poly: Array) -> bool:
	var F: Dictionary = P.cfg.fill
	var area := Plots._area(poly)
	if area < float(F.plot_area) and not (area >= float(P.cfg.rows.loops.own_area) and in_ring(P, Plots._centre(poly))):
		return false
	var A := around(P, poly)
	if say: note("own house? %.1f m2 at %.1f, %.1f: front %.1f, fat %.2f, open %.1f of %.1f, %d corners" % [area, Plots._centre(poly).x, Plots._centre(poly).y, A.front, 2.0 * area / float(A.round), A.open, A.round, poly.size()])
	return float(A.front) >= float(F.plot_front) and 2.0 * area / float(A.round) >= float(F.plot_fat) and float(A.open) < float(A.round) * 0.4


## The ground of one or two neighbouring houses with a leftover taken in, as far as that is free: [front left, front right, on round]. [] if
## there is none. The front runs on along the lane as far as the leftover does.
static func with_ground(P: Plots, list: Array, poly: Array, level := false) -> Array:
	var first: Dictionary = P.houses[list[0]]
	var last: Dictionary = P.houses[list[-1]]
	if level:                                                  # only the part of it that lies no further back than the house beside it
		var o: Dictionary = first
		if Plots._centre(poly).distance_squared_to(last.c) < Plots._centre(poly).distance_squared_to(first.c):
			o = last
		var p2: Vector2 = o.poly[2]
		var p3: Vector2 = (o.poly as Array)[-1]
		var in_ := (p3 - p2).normalized().orthogonal()
		if in_.dot((o.a as Vector2) - p2) < 0.0:
			in_ = -in_
		var far := (p3 - p2).normalized() * 40.0
		var best := []
		for bit in Geometry2D.intersect_polygons(PackedVector2Array(poly), PackedVector2Array([p2 - far, p2 + far, p2 + far + in_ * 40.0, p2 - far + in_ * 40.0])):
			if best.is_empty() or Plots._area(Array(bit)) > Plots._area(best):
				best = Array(bit)
		if best.is_empty() or Plots._area(best) > Plots._area(poly) - 0.3:
			return []                                         # (all of it is, or none)
		poly = best
	var a: Vector2 = first.a
	var b: Vector2 = last.b
	var dir := (b - a).normalized()
	var back := dir.orthogonal()
	if back.dot(first.back) < 0.0:
		back = -back
	var keep := []
	var skip := {}
	for j in list:
		keep.append_array(P.houses[j].poly)
		skip[j] = true
	var a2 := a
	var b2 := b
	for q in poly:
		if P.lane_dist(q) > P.half_w + 0.15 or absf((q - a).dot(back)) > 0.8:
			continue
		if (q - b2).dot(dir) > 0.05:
			b2 = q
		elif (q - a2).dot(dir) < -0.05:
			a2 = q
	var dir2 := (b2 - a2).normalized()
	if dir2.dot(dir) < 0.966:
		return []
	var back2 := dir2.orthogonal()
	if back2.dot(back) < 0.0:
		back2 = -back2
	var body := [a2, b2]
	for q in keep + poly:
		if back2.dot((q as Vector2) - a2) > 0.05:
			body.append(q)
	keep = side_of(keep if list.size() == 1 else hull(keep), a2, back2)
	var want := carve(P, side_of(hull(body), a2, back2), keep, skip)
	if want.size() < 3:
		return []
	return from_front(want, a2, b2)


## The best plain outline in `room` that still holds `keep`: four corners, or five where four would leave a good deal of the ground out.
static func fitted(P: Plots, room: Array, keep: Array, was: float) -> Array:
	var four := plainer(room, keep, 4, num(P, "wall_min"))
	if not four.is_empty() and not good(P, four, was, 4):
		four = []
	var five := plainer(room, keep, 5, num(P, "wall_min"))
	if five.size() < 5 or not good(P, five, was, 5):
		return four
	return five if four.is_empty() or Plots._area(five) - Plots._area(four) > num(P, "fifth_corner") else four


## A leftover piece of ground, taken in by the houses beside it. True if a house has changed.
static func take_in(P: Plots, poly: Array) -> bool:
	var area := Plots._area(poly)
	var A := around(P, poly)
	if say: note("leftover %.1f m2 at %.1f, %.1f: lane %.1f, open %.1f of %.1f, beside %s" % [area, Plots._centre(poly).x, Plots._centre(poly).y, A.lane, A.open, A.round, str(A.walls)])
	if float(A.open) > float(A.round) * 0.4:
		return false                                          # mostly open land after all
	if float(A.lane) < 0.3 and area >= float(P.cfg.fill.yard_area):
		return false                                          # a yard
	var best := {}
	for j in A.walls:
		var h: Dictionary = P.houses[j]
		var met: Dictionary = A.walls[j]
		var n: int = (h.poly as Array).size()
		if str(h.kind) == "wedge":
			if on(P, "corners") and not stored(h) and float(met.get(0, 0.0)) < 0.5:   # (the tip before its nose stays paved)
				var got := corner_with(P, j, poly)
				if not got.is_empty():
					best = better(P, best, {j: got}, poly, area)
			continue
		if not may(h) and not (str(h.kind) == "infill" and not stored(h)) or float(met.get(0, 0.0)) > 0.5:
			continue                                          # (not the ground before its door)
		var at_b: bool = float(met.get(1, 0.0)) >= float(met.get(n - 1, 0.0))
		var side: float = met.get(1 if at_b else n - 1, 0.0)
		var ring: bool = int(loop_of(P, int(h.path))[0]) == int(h.side)
		var part := "loops" if ring else ("ends" if side >= 0.8 else "backs")
		if not on(P, part):
			continue
		if ring:
			var got := ring_with(P, j, poly)
			if not got.is_empty():
				best = better(P, best, {j: got}, poly, area)
			continue
		var was := climb(P, h.a, h.b)
		var i := beside(P, j, not at_b) if side >= 0.8 else -1
		for level in [false, true]:
			var room := with_ground(P, [j], poly, level)
			if room.size() >= 3:
				var one := fitted(P, room, h.poly, was)
				if not one.is_empty():
					var much := i >= 0 and Plots._area(one) > maxf(num(P, "share_from"), Plots._area(P.houses[i].poly) * num(P, "share_times"))
					best = better(P, best, {j: one}, poly, area, 4.0 if much else 0.0)
			if i >= 0:
				best = better(P, best, shared(P, i, j, at_b, poly, level), poly, area)
	if best.is_empty():
		return false
	for j in best.set:
		apply(P, j, best.set[j])
	return true


## The better of two ways to take a leftover in: the one that covers more of it. A front that runs on along the lane is worth more than a side wall
## along one, and one house changed more than two.
static func better(P: Plots, best: Dictionary, set_: Dictionary, poly: Array, area: float, less := 0.0) -> Dictionary:
	if set_.is_empty():
		return best
	var covered := 0.0
	var front := 0.0
	var more := 0.0
	var corners := 0
	for j in set_:
		more += Plots._area(set_[j]) - Plots._area(P.houses[j].poly)
		for bit in Geometry2D.intersect_polygons(PackedVector2Array(poly), PackedVector2Array(set_[j])):
			covered += Plots._area(Array(bit))
		if str(P.houses[j].kind) != "wedge":
			front += (set_[j][0] as Vector2).distance_to(set_[j][1]) - float(P.houses[j].w)
			corners += maxi(0, set_[j].size() - maxi(4, (P.houses[j].poly as Array).size()))
	if say: note("%s: covers %.1f, %.1f more in all, fronts %.1f longer, %d corners too many" % [str(set_.keys()), covered, more, front, corners])
	if covered < area * num(P, "cover") or more < minf(area * 0.4, 2.5):
		return best
	var worth := covered + clampf(front, 0.0, 3.0) - 1.0 * (set_.size() - 1) - 1.0 * corners - less
	return {"worth": worth, "set": set_} if best.is_empty() or worth > float(best.worth) else best


## The leftover shared by the last two houses: their ground and the leftover, cut in two halves of one size by a wall square to the front.
static func shared(P: Plots, inner: int, outer: int, at_b: bool, poly: Array, level := false) -> Dictionary:
	var list := [inner, outer] if at_b else [outer, inner]
	var h1: Dictionary = P.houses[list[0]]
	var h2: Dictionary = P.houses[list[1]]
	var a: Vector2 = h1.a
	var b: Vector2 = h2.b
	var across := (b - a).normalized().orthogonal()
	if absf(across.dot((h1.b as Vector2) - a)) > 0.35:
		return {}                                             # the lane bends here: one straight front would not follow it
	return halved(P, list, with_ground(P, list, poly, level))


static func halved(P: Plots, list: Array, room: Array) -> Dictionary:
	if room.size() < 3:
		return {}
	var f0: Vector2 = room[0]
	var dir := ((room[1] as Vector2) - f0).normalized()
	var w := f0.distance_to(room[1])
	var least := float(P.cfg.house.width_min)
	var most := float(P.cfg.house.width_max)
	if w > most * 2.0 or w < least * 2.0:
		return {}
	var half := Plots._area(room) * 0.5
	var lo := maxf(least, w - most)
	var hi := minf(most, w - least)
	for k in 14:
		var t := (lo + hi) * 0.5
		if Plots._area(side_of(room, f0 + dir * t, -dir)) < half:
			lo = t
		else:
			hi = t
	var f := f0 + dir * (lo + hi) * 0.5
	var was := maxf(climb(P, P.houses[list[0]].a, P.houses[list[0]].b), climb(P, P.houses[list[1]].a, P.houses[list[1]].b))
	var one := from_front(side_of(room, f, -dir), f0, f)
	var two := from_front(side_of(room, f, dir), f, room[1])
	if one.size() < 4 or two.size() < 4:
		return {}
	one = fitted(P, one, [], was)
	two = fitted(P, two, [], was)
	if one.is_empty() or two.is_empty():
		return {}
	return {list[0]: one, list[1]: two}


## B5: a house inside a small loop with the leftover beside it taken in: its front stays, and it may have a wall or two more that follow the lane.
static func ring_with(P: Plots, j: int, poly: Array) -> Array:
	var h: Dictionary = P.houses[j]
	var keep: Array = h.poly
	var room := carve(P, hull(keep + poly), keep, {j: true})
	if room.size() < 4:
		if say: note("%d: no ground free" % j)
		return []
	room = from_front(room, keep[0], keep[1])
	if room.is_empty() or (room[0] as Vector2).distance_to(keep[0]) > 0.3 or (room[1] as Vector2).distance_to(keep[1]) > 0.3:
		if say: note("%d: its front would move" % j)
		return []
	room = plainer(room, keep, int(P.cfg.rows.loops.corners), num(P, "wall_min"), 0.4)
	if say: note("%d in the ring: %d corners, %.0f m2, sharpest %.0f" % [j, room.size(), Plots._area(room) if room.size() > 2 else 0.0, Plots._min_corner(room) if room.size() > 2 else 0.0])
	if room.size() < 4 or Plots._area(room) > num(P, "area_max") or Plots._min_corner(room) < num(P, "corner_min") or P.zone_only and not P.in_zones(room):
		return []
	return room


## Is this spot inside a small loop of lane whose houses keep their ring (B5)?
static func in_ring(P: Plots, c: Vector2) -> bool:
	if not on(P, "loops"):
		return false
	for i in P.lines.size():
		var L := loop_of(P, i)
		if int(L[0]) != 0 and float(L[1]) <= float(P.cfg.rows.loops.across) and Geometry2D.is_point_in_polygon(c, P.lines[i].pts):
			return true
	return false


## Is this spot in the middle of houses, where leftover ground that touches no lane stays open? (B4 everywhere, B5 inside a small loop)
static func stays_open(P: Plots, c: Vector2) -> bool:
	return on(P, "backs") or in_ring(P, c)


## B2: a corner house with the leftover beside it taken in: its nose stays, its long fronts run on along the lanes.
static func corner_with(P: Plots, j: int, poly: Array) -> Array:
	var h: Dictionary = P.houses[j]
	var keep: Array = h.poly
	var room := carve(P, hull(keep + poly), keep, {j: true})
	if room.size() < 4:
		return []
	room = from_front(room, keep[0], keep[1])
	if room.is_empty():
		return []
	room = plainer(room, keep, 5, num(P, "wall_min"), 0.5)
	if room.size() < 4 or Plots._area(room) > num(P, "corner_max") or Plots._min_corner(room) < num(P, "corner_min") or P.zone_only and not P.in_zones(room):
		return []
	return room


# ---------------------------------------------------------------- after the lanes have their houses

## All that is done to whole rows, in order: small gaps closed (B1), the end of ground that narrows to a point (B3), one line for the backs (B4).
static func lay(P: Plots) -> void:
	if off or not P.cfg.has("rows"):
		return
	if on(P, "corners"):
		grow_corners(P)
	if on(P, "ends"):
		close_gaps(P)
	if on(P, "converge"):
		narrow_ends(P)
	if on(P, "backs"):
		lines(P)


## B1: a small gap in the middle of a straight row: the narrower of the two houses beside it runs on to the other.
static func close_gaps(P: Plots) -> void:
	for list in rows_of(P):
		for k in range(1, list.size()):
			var h1: Dictionary = P.houses[list[k - 1]]
			var h2: Dictionary = P.houses[list[k]]
			var gap := (h1.b as Vector2).distance_to(h2.a)
			if gap < 0.02 or gap > float(P.cfg.house.gap_filled_up_to) or float(h2.s0) - float(h1.s1) > gap * 1.3 + 0.2 or absf(turn(h1, h2)) > 12.0:
				continue
			var tries := [[list[k - 1], P._shape(h1.a, h2.a, h1.na, h2.na, h1.d)], [list[k], P._shape(h1.b, h2.b, h1.nb, h2.nb, h2.d)]]
			if float(h2.w) < float(h1.w):
				tries.reverse()
			for t in tries:
				var s: Dictionary = t[1]
				if s.is_empty() or not good(P, s.poly, climb(P, P.houses[t[0]].a, P.houses[t[0]].b), 4) or not P._fits(s, t[0]):
					continue
				apply(P, t[0], s.poly)
				h2["joined"] = true
				break


## B2: a corner house grows along both its lanes until it meets the first house of the row there, and takes over that house's wall. corner_max
## square metres at most: what is too much for it is for the row (B1, B4).
static func grow_corners(P: Plots) -> void:
	var far := float(P.cfg.rows.corners.join)
	for j in P.houses.size():
		var h: Dictionary = P.houses[j]
		if str(h.kind) != "wedge" or stored(h) or (h.poly as Array).size() != 5:
			continue
		var K: Array = h.poly                                  # nose, nose, second lane's end, the back corner, first lane's end
		var ends := []                                         # for each lane: [where the wall stands now, which way it runs back, where it could stand, which way then]
		for s in [[4, 0], [2, 1]]:
			var e: Vector2 = K[s[0]]
			var t := (e - (K[s[1]] as Vector2)).normalized()
			var u := ((K[3] as Vector2) - e).normalized()
			var best := far
			var to := e
			var tu := u
			for o in P.houses:
				if is_same(o, h) or str(o.kind) in ["wedge", "annex"] or e.distance_to(o.c) > far + float(o.r):
					continue
				for w in [[o.poly[0], (o.poly as Array)[-1]], [o.poly[1], o.poly[2]]]:
					var g := ((w[0] as Vector2) - e).dot(t)
					if g > 0.05 and g < best and absf(((w[0] as Vector2) - e).cross(t)) < 0.35 + 0.12 * g and P.lane_dist(w[0]) < P.half_w + 0.6:
						best = g
						to = w[0]
						tu = ((w[1] as Vector2) - w[0]).normalized()
			ends.append([e, u, to, tu])
		var got := []
		for part in [[1.0, 1.0], [0.6, 1.0], [1.0, 0.6], [0.6, 0.6], [1.0, 0.0], [0.0, 1.0], [0.3, 0.3], [0.5, 0.0], [0.0, 0.5]]:
			var f := []
			for k in 2:
				var x: Array = ends[k]
				var m: float = part[k]
				f.append([(x[0] as Vector2).lerp(x[2], m), ((x[1] as Vector2).lerp(x[3], m)).normalized()])
			if (f[0][0] as Vector2).distance_to(ends[0][0]) + (f[1][0] as Vector2).distance_to(ends[1][0]) < 0.05:
				continue
			var k2 = Geometry2D.line_intersects_line(f[0][0], f[0][1], f[1][0], f[1][1])
			if k2 == null:
				continue
			var poly := [K[0], K[1], f[1][0], k2, f[0][0]]
			var area := Plots._area(poly)
			if area > num(P, "corner_max") or area < Plots._area(K) or not got.is_empty() and area < Plots._area(got) + 0.5:
				continue
			if hull(poly).size() != 5 or Plots._min_corner(poly) < num(P, "corner_min") or P.zone_only and not P.in_zones(poly):
				continue
			if shortest(poly) < minf(num(P, "wall_min"), shortest(K)):
				continue
			var free := carve(P, poly, K, {j: true})
			if free.size() < 4 or Plots._area(free) < area - 0.6:
				continue
			got = poly
		if not got.is_empty():
			apply(P, j, got)


# ---------------------------------------------------------------- B3: ground that narrows to a point

## The edge of a lane on one side, as the planner lays houses along it: its points, how far along each is, and the way inland at each.
static func edge_of(P: Plots, pi: int, side: float) -> Dictionary:
	var ln: Dictionary = P.lines[pi]
	var off := PackedVector2Array()
	var cum := PackedFloat32Array()
	var run := 0.0
	for i in (ln.pts as PackedVector2Array).size():
		off.append(ln.pts[i] + ln.nrm[i] * (side * P.half_w))
		if i > 0:
			run += off[i].distance_to(off[i - 1])
		cum.append(run)
	return {"off": off, "cum": cum, "nrm": ln.nrm, "side": side, "all": run, "path": pi}


static func inland(E: Dictionary, s: float) -> Vector2:
	return (E.nrm as PackedVector2Array)[clampi((E.cum as PackedFloat32Array).bsearch(s), 0, (E.nrm as PackedVector2Array).size() - 1)] * float(E.side)


## How deep the ground is from the edge of lane `pi` to the lane behind it (`far` if there is none that near).
static func deep(P: Plots, pi: int, f: Vector2, u: Vector2, far: float) -> float:
	var own := P.path_bit(pi)
	var t := 0.15
	while t < far:
		if _lane_behind(P, f + u * t, own, t):
			while t > 0.2 and _lane_behind(P, f + u * (t - 0.15), own, t - 0.15):
				t -= 0.15
			return maxf(t - 0.1, 0.0)
		t += 0.6                                               # (a lane is 3 m wide: none is stepped over)
	return far


static func _lane_behind(P: Plots, at: Vector2, own: int, t: float) -> bool:
	var on_it := P.lane_at(at)
	return (on_it & ~own) != 0 or on_it != 0 and t > 1.0        # (its own edge is marked too, a little way in)


## B3: where the ground between two lanes narrows to a point too fine for a corner house, the row ends with one last house about as wide as its
## neighbours (or as many as that takes), backs along the other lane; the rest is paved to the point.
static func narrow_ends(P: Plots) -> void:
	var R: Dictionary = P.cfg.rows.converge
	var least := float(R.thin_end)
	for list in rows_of(P):
		if int(P.houses[list[0]].path) < 0:                        # (houses along a piazza stand on no lane: there is no edge to follow)
			continue
		if int(loop_of(P, int(P.houses[list[0]].path))[0]) != 0:
			continue
		for way in [1, -1]:
			var row: Array = list.filter(func(i): return i < P.houses.size() and not P.houses[i].has("gone"))
			if row.is_empty():
				continue
			if way < 0:
				row.reverse()
			var last: Dictionary = P.houses[row[-1]]
			var E := edge_of(P, int(last.path), float(last.side))
			# where the ground gets too shallow for a house, and does it then run to a point?
			var s: float = last.s0 if way > 0 else last.s1
			var thin := -1.0
			var point := -1.0
			var before := 99.0
			while s >= 0.0 and s <= float(E.all) and absf(s - float(last.s1 if way > 0 else last.s0)) < 60.0:
				var d := deep(P, int(E.path), Plots._at(E.off, E.cum, s), inland(E, s), 12.0)
				if thin < 0.0 and d < least:
					thin = s
					before = d
				elif thin >= 0.0:
					if d > before + 0.9:
						break
					before = minf(before, d)
					if d < 0.5:
						point = s
						break
				s += way * (clampf((d - least) * 0.5, 0.25, 1.5) if thin < 0.0 else 0.25)
			if point < 0.0 and thin >= 0.0 and before < 1.3 and (s < 0.0 or s > float(E.all)):
				point = clampf(s, 0.0, float(E.all))          # (the lane stops just before the other)
			if say: note("row end at %.1f, %.1f: thin at %.1f, point at %.1f of %.1f" % [last.c.x, last.c.y, thin, point, E.all])
			if thin < 0.0 or point < 0.0 or absf(point - thin) < float(R.slow) * least:
				continue                                      # (a sharper corner than that has a corner house, or is no point at all)
			_last_houses(P, row, E, way, thin, point, R)


static func _last_houses(P: Plots, row: Array, E: Dictionary, way: int, thin: float, point: float, R: Dictionary) -> void:
	var ways := []
	for k in range(row.size() - 1, -1, -1):                    # the wall the last houses start from: that of one of the last few
		if row.size() - k > 4:
			break
		var h: Dictionary = P.houses[row[k]]
		var from: float = h.s0 if way > 0 else h.s1
		var room := (thin - from) * way
		if room < float(P.cfg.house.width_min) * 0.9:
			continue
		var f := Plots._at(E.off, E.cum, from)
		if deep(P, int(E.path), f, inland(E, from), 12.0) > float(P.cfg.blocks.through_max) + 0.6:
			break
		var like := 0.0                                        # as wide as the houses before it
		var n := 0
		for m in range(maxi(0, k - 2), k):
			like += float(P.houses[row[m]].w)
			n += 1
		like = clampf(like / n if n > 0 else 6.0, 5.0, float(P.cfg.house.width_max))
		for count in [maxi(1, int(room / like)), maxi(1, int(room / like)) + 1]:
			var w: float = room / count
			if w < float(P.cfg.house.width_min) * 0.98 or w > float(P.cfg.house.width_max):
				continue
			var cost: float = absf(w / like - 1.0) + 0.12 * absf(count - (row.size() - k)) + 0.06 * (row.size() - k)
			ways.append({"cost": cost, "k": k, "from": from, "count": count, "w": w})
	ways.sort_custom(func(x, y): return float(x.cost) < float(y.cost))
	for best in ways:
		if _lay_last(P, row, E, way, point, best):
			return


static func _lay_last(P: Plots, row: Array, E: Dictionary, way: int, point: float, best: Dictionary) -> bool:
	# their outlines, wall by wall
	var walls := []
	for i in int(best.count) + 1:
		var s: float = float(best.from) + float(best.w) * i * way
		var f := Plots._at(E.off, E.cum, s)
		var u := inland(E, s)
		if i == 0 and int(best.k) > 0:
			var o: Dictionary = P.houses[row[int(best.k) - 1]]
			if (o.b if way > 0 else o.a).distance_to(f) < 0.3:
				f = o.b if way > 0 else o.a
				u = o.nb if way > 0 else o.na
		walls.append([f, u, f + u * deep(P, int(E.path), f, u, 12.0), s])
	var new_ones := []
	var all := []
	for i in int(best.count):
		var x: Array = walls[i] if way > 0 else walls[i + 1]
		var y: Array = walls[i + 1] if way > 0 else walls[i]
		var poly := [x[0], y[0], y[2], x[2]]
		if Plots._min_corner(poly) < num(P, "corner_min") or Plots._area(poly) < 14.0 or P.zone_only and not P.in_zones(poly) or climb(P, x[0], y[0]) > float(P.cfg.slope.front_rise) + 0.02:
			if say: note("no good last house: sharpest %.0f, %.0f m2, climbs %.2f, %s" % [Plots._min_corner(poly), Plots._area(poly), climb(P, x[0], y[0]), str(poly)])
			return false
		new_ones.append([poly, x, y])
		all.append_array(poly)
	# all that stands between the lanes from the first of those walls to the point makes room, if it may
	var tip := Plots._at(E.off, E.cum, point)
	var ground := hull(all + [tip])
	var out := []
	var reuse := []
	for i in P.houses.size():
		var h: Dictionary = P.houses[i]
		var mine := false
		for m in range(int(best.k), row.size()):
			mine = mine or row[m] == i
		if not mine:
			if not Plots._overlap(ground, _smaller(h.poly, 0.15)):
				continue
			if not may(h):
				if say: note("something stands in the point that stays")
				return false
		out.append(i)
		if mine:
			reuse.append(h)
	if say: note("point at %.1f, %.1f: %d houses become %d of %.1f m" % [tip.x, tip.y, out.size(), new_ones.size(), float(best.w)])
	for i in new_ones.size():
		var x: Array = new_ones[i][1]
		var y: Array = new_ones[i][2]
		var h: Dictionary = (reuse[mini(i, reuse.size() - 1)] as Dictionary).duplicate(true)   # its looks are those of a house that stood here
		h.a = x[0]
		h.b = y[0]
		h.na = x[1]
		h.nb = y[1]
		h.s0 = x[3]
		h.s1 = y[3]
		h.w = (h.a as Vector2).distance_to(h.b)
		h.dir = ((h.b as Vector2) - h.a).normalized()
		var back := (h.dir as Vector2).orthogonal()
		h.back = back if back.dot((h.na as Vector2) + h.nb) > 0.0 else -back
		h.d = minf((h.a as Vector2).distance_to(new_ones[i][0][3]), (h.b as Vector2).distance_to(new_ones[i][0][2]))
		h.kind = "through"
		h.joined = true
		if i >= reuse.size():
			h.seed = hash([roundi(h.a.x * 2.0), roundi(h.a.y * 2.0)]) % 100000
		P._set_shape(h, new_ones[i][0])
		P.houses.append(h)
	for i in out:
		P.houses[i]["gone"] = true
	P.houses = P.houses.filter(func(h): return not h.has("gone"))
	# and paving from the last wall to the point
	var s := float(walls[-1][3])
	while (point - s) * way > 0.1:
		var s2 := s + minf(2.0, absf(point - s)) * way
		var a := Plots._at(E.off, E.cum, s)
		var b := Plots._at(E.off, E.cum, s2)
		P.wedges.append([a, b, b + inland(E, s2) * deep(P, int(E.path), b, inland(E, s2), 12.0), a + inland(E, s) * deep(P, int(E.path), a, inland(E, s), 12.0)])
		P._paved.append(P._ccw(PackedVector2Array(hull(P.wedges[-1]))))
		s = s2
	return true


static func _smaller(poly: Array, by: float) -> Array:
	var c := Plots._centre(poly)
	return poly.map(func(q): return (q as Vector2) + (c - q).normalized() * by)


# ---------------------------------------------------------------- B4: one line for the backs

## Where a wall that runs back from `f` in direction `u` meets the middle between its own lane and the one behind (INF: no lane behind, or one
## that lies across): there the backs of two rows meet. Second: how square the two lanes are to each other (1 = side by side).
static func halfway(P: Plots, f: Vector2, u: Vector2, far: float) -> Array:
	var t := 1.0
	while t < far:
		if P.lane_at(f + u * t) != 0:
			t -= 0.5
			while P.lane_at(f + u * t) == 0:
				t += 0.1
			var n: Array = P.nearest_sample(f + u * t)
			if int(n[0]) < 0:
				return [INF, 0.0]
			var c := absf(u.dot(P.lines[n[0]].nrm[n[1]]))
			return [(t - 0.1) * c / (1.0 + c), c] if c > 0.5 else [INF, c]
		t += 0.5
	return [INF, 0.0]


## How far a wall can run back from `f` before it meets something that stays where it is: a stored house, a corner house, a house that keeps its
## shape, the side of a house of another row, a piazza, or the edge of the shape being planned. `free`: the houses whose backs move.
static func depth_free(P: Plots, f: Vector2, u: Vector2, far: float, near: Array, free: Dictionary) -> float:
	var a := f + u * 0.3
	var b := f + u * far
	var best := far
	for i in near:
		var h: Dictionary = P.houses[i]
		var poly: Array = h.poly
		var n := poly.size()
		for e in n:
			if free.has(i) and e >= 2 and e <= n - 2:
				continue                                      # the back of another row: it moves too
			var x = Geometry2D.segment_intersects_segment(a, b, poly[e], poly[(e + 1) % n])
			if x != null:
				best = minf(best, f.distance_to(x))
	for ko in P.keep_out:
		for e in ko.size():
			var x = Geometry2D.segment_intersects_segment(a, b, ko[e], ko[(e + 1) % ko.size()])
			if x != null:
				best = minf(best, f.distance_to(x))
	if P.zone_only:
		for z in P.zones:
			var zp: PackedVector2Array = z.poly
			if not Geometry2D.is_point_in_polygon(f + u * 0.5, zp):
				continue
			for ring in [zp] + (z.get("holes", []) as Array):
				for e in ring.size():
					var x = Geometry2D.segment_intersects_segment(a, b, ring[e], ring[(e + 1) % ring.size()])
					if x != null:
						best = minf(best, f.distance_to(x) + 0.1)
	return best


static func lines(P: Plots) -> void:
	var R: Dictionary = P.cfg.rows.backs
	var runs := []                                             # stretches of houses whose backs may move: {"list": houses, "walls": one more than houses}
	var free := {}
	for list in rows_of(P):
		if int(loop_of(P, int(P.houses[list[0]].path))[0]) != 0:
			continue                                          # a loop stays as it is, inside and out
		var run := []
		for k in list.size() + 1:
			var ok := false
			var joins := false
			if k < list.size():
				var h: Dictionary = P.houses[list[k]]
				ok = str(h.kind) != "through" and (h.poly as Array).size() == 4
				if k > 0:
					var bend := turn(P.houses[list[k - 1]], h)
					joins = (P.houses[list[k - 1]].b as Vector2).distance_to(h.a) < 0.3 and bend < float(R.bend_in) and bend > -float(R.bend_out)
					if bend >= float(R.bend_in) and (P.houses[list[k - 1]].b as Vector2).distance_to(h.a) < 3.0:
						ok = false                             # the inside of a bend stays as it is
						if not run.is_empty() and run[-1] == list[k - 1]:
							run.pop_back()
			if (not ok or not joins) and not run.is_empty():
				runs.append({"list": run})
				run = []
			if ok:
				run.append(list[k])
	for r in runs:
		for i in r.list:
			free[i] = true
	for r in runs:
		_walls(P, r, free)
	runs = _with_room(P, runs, free)
	for r in runs:
		_depths(P, r, R)
	_corners(P, runs, R)
	_set_backs(P, runs, free, R)


## The runs without the houses that have little room behind them: those stay as they are, and so does a house by itself.
static func _with_room(P: Plots, runs: Array, free: Dictionary) -> Array:
	var out := []
	for r in runs:
		var at := 0
		var n: int = (r.list as Array).size()
		for k in n + 1:
			var h: Dictionary = P.houses[r.list[mini(k, n - 1)]]
			if k < n and float(r.room[k]) >= maxf(float(h.get("own", h.d)) * 0.8, float(h.d) - 0.3):
				continue
			if k - at >= 2:
				out.append({"list": r.list.slice(at, k), "walls": r.walls.slice(at, k + 1), "room": r.room.slice(at, k), "near": r.near})
			else:
				for i in range(at, k):
					free.erase(r.list[i])
			if k < n:
				free.erase(r.list[k])
			at = k + 1
	return out


## The walls of a run: where each starts on the lane, which way it runs back, how far it can, and where it would meet the row behind.
static func _walls(P: Plots, r: Dictionary, free: Dictionary) -> void:
	var list: Array = r.list
	var c := Vector2.ZERO
	for i in list:
		c += (P.houses[i].c as Vector2) / float(list.size())
	var reach := 0.0
	for i in list:
		reach = maxf(reach, c.distance_to(P.houses[i].c) + float(P.houses[i].r))
	var near := []
	for i in P.houses.size():
		if not (i in list) and c.distance_to(P.houses[i].c) < reach + float(P.houses[i].r) + 6.0:
			near.append(i)
	r["walls"] = []
	for k in list.size() + 1:
		var h: Dictionary = P.houses[list[mini(k, list.size() - 1)]]
		var f: Vector2 = h.a if k < list.size() else h.b
		var u: Vector2 = h.na if k < list.size() else h.nb
		if k > 0 and k < list.size():
			var o: Dictionary = P.houses[list[k - 1]]
			f = ((o.b as Vector2) + h.a) * 0.5
			u = ((o.nb as Vector2) + h.na).normalized()
		var m := halfway(P, f, u, 24.0)
		r.walls.append({"f": f, "u": u, "mid": m[0], "square": m[1], "to": null})
	r["near"] = near
	r["room"] = []
	for k in list.size():
		var w0: Dictionary = r.walls[k]
		var w1: Dictionary = r.walls[k + 1]
		var least := P._depth_limit(w0.f, w1.f, w0.u, w1.u)
		for t in [0.06, 0.35, 0.65, 0.94]:
			least = minf(least, depth_free(P, (w0.f as Vector2).lerp(w1.f, t), (w0.u as Vector2).lerp(w1.u, t).normalized(), 13.0, near, free))
		r.room.append(maxf(least, 0.0))


## How deep each house of a run goes: stretches of a few houses with one depth, near what each would have by itself, no deeper than there is room.
static func _depths(P: Plots, r: Dictionary, R: Dictionary) -> void:
	var list: Array = r.list
	var n := list.size()
	var want := []
	var room: Array = r.room
	for k in n:
		want.append(float(P.houses[list[k]].get("own", P.houses[list[k]].d)))
	var cost := [0.0]
	var from := [0]
	for e in range(1, n + 1):                                  # the cheapest way to cut the run in stretches
		var least := INF
		var at := e - 1
		for s in range(maxi(0, e - int(R.most_houses)), e):
			var d := _one_depth(want.slice(s, e), room.slice(s, e))
			var sum := float(R.new_line)
			for k in range(s, e):
				sum += absf(d - minf(want[k], room[k]))
			if cost[s] + sum < least:
				least = cost[s] + sum
				at = s
		cost.append(least)
		from.append(at)
	var parts := []
	var e := n
	while e > 0:
		parts.push_front([from[e], e])
		e = from[e]
	r["depth"] = []
	var before := -1.0
	for p in parts:
		var d := _one_depth(want.slice(p[0], p[1]), room.slice(p[0], p[1]))
		var most: float = minf((room.slice(p[0], p[1]) as Array).min(), float(P.cfg.house.depth_to))
		if before > 0.0 and absf(d - before) < float(R.step):   # a step of a few centimetres looks like a mistake: a clear one, or none
			var up := before + float(R.step)
			var down := before - float(R.step)
			if d >= before and up <= most:
				d = up
			elif down >= float(P.cfg.house.depth_min) + 1.0 and d < before:
				d = down
			else:
				d = minf(before, most)
		for k in range(p[0], p[1]):
			r.depth.append(d)
		before = d


static func _one_depth(want: Array, room: Array) -> float:
	var w := want.duplicate()
	w.sort()
	var d: float = w[w.size() / 2] if w.size() % 2 == 1 else (float(w[w.size() / 2 - 1]) + float(w[w.size() / 2])) * 0.5
	var most: float = room.min()
	return most if most < d + 0.8 else d                        # (something close behind: right up to it, so no slit is left)


## The ends of runs: against a corner house the last wall is that house's wall; at the wide side of a junction the last houses of two rows
## share a wall from the corner of the lanes to the spot where their back lines meet.
static func _corners(P: Plots, runs: Array, R: Dictionary) -> void:
	var ends := []
	for r in runs:
		var n: int = (r.list as Array).size()
		for k in [0, n]:
			var h: Dictionary = P.houses[r.list[0 if k == 0 else n - 1]]
			ends.append({"r": r, "k": k, "f": r.walls[k].f, "t": -(h.dir as Vector2) if k == 0 else (h.dir as Vector2), "back": h.back, "d": r.depth[0 if k == 0 else n - 1]})
	for x in ends:
		for i in x.r.near:
			var h: Dictionary = P.houses[i]
			if str(h.kind) != "wedge" or stored(h) or (h.poly as Array).size() != 5:
				continue
			for s in [[4, 3], [2, 3]]:                             # its poly: nose, nose, e2, k, e1
				var e: Vector2 = h.poly[s[0]]
				var far: Vector2 = h.poly[s[1]]
				var gap := (e - (x.f as Vector2)).dot(x.t)
				if gap > -0.8 and gap < float(R.join) and absf((e - (x.f as Vector2)).dot(x.back)) < 0.5 + gap * 0.15 and (far - e).normalized().dot(x.back) > 0.8:
					if _runs_on(P, x.r, x.k, e, (far - e).normalized(), far):
						x["met"] = true
	for i in ends.size():
		for j in range(i + 1, ends.size()):
			var x: Dictionary = ends[i]
			var y: Dictionary = ends[j]
			if x.has("met") or y.has("met") or (x.f as Vector2).distance_to(y.f) > float(R.join) * 1.5 or is_same(x.r, y.r):
				continue
			var inside := rad_to_deg(absf((-(x.t as Vector2)).angle_to(-(y.t as Vector2))))
			if inside < float(R.wide_from) or inside > 168.0 or (x.back as Vector2).dot(y.t) > -0.1 or (y.back as Vector2).dot(x.t) > -0.1:
				continue
			var at = Geometry2D.line_intersects_line(x.f, x.t, y.f, y.t)
			if at == null:
				continue
			var gx := ((at as Vector2) - (x.f as Vector2)).dot(x.t)
			var gy := ((at as Vector2) - (y.f as Vector2)).dot(y.t)
			var off_lane := P.lane_dist(at) - P.half_w
			if gx < -0.4 or gy < -0.4 or gx > float(R.join) or gy > float(R.join) or off_lane < -0.5 or off_lane > 0.7:
				continue
			# where the two back lines meet: so far back from one lane, so far from the other
			var bx: Vector2 = x.back
			var by: Vector2 = y.back
			var det := bx.cross(by)
			var meet := Vector2(float(x.d) * by.y - float(y.d) * bx.y, float(y.d) * bx.x - float(x.d) * by.x) / det
			if say: note("junction at %.1f, %.1f: %.0f degrees, lines meet %.1f m back" % [at.x, at.y, inside, meet.length()])
			var u := meet.normalized()
			if rad_to_deg(absf(u.angle_to(-(x.t as Vector2)))) < 42.0 or rad_to_deg(absf(u.angle_to(-(y.t as Vector2)))) < 42.0:
				continue
			var rx: Dictionary = x.r.duplicate()
			var ry: Dictionary = y.r.duplicate()
			rx["walls"] = (x.r.walls as Array).duplicate(true)
			ry["walls"] = (y.r.walls as Array).duplicate(true)
			if _runs_on(P, rx, x.k, at, u, (at as Vector2) + meet) and _runs_on(P, ry, y.k, at, u, (at as Vector2) + meet):
				x.r.walls = rx.walls
				y.r.walls = ry.walls
				x["met"] = true
				y["met"] = true


## The front of a run's last house goes on along the lane to `to_f`, where its last wall then stands. Where that makes it too wide, the last two
## houses share the front. False if it is too much for both.
static func _runs_on(P: Plots, r: Dictionary, k: int, to_f: Vector2, u: Vector2, to: Vector2) -> bool:
	var n: int = (r.list as Array).size()
	var most := float(P.cfg.house.width_max)
	var steep := float(P.cfg.slope.front_rise)
	var one := 1 if k == 0 else n - 1                          # the wall at the other side of the last house
	var two := 2 if k == 0 else n - 2
	var last: Dictionary = P.houses[r.list[0 if k == 0 else n - 1]]
	var f1: Vector2 = r.walls[one].f
	var was := climb(P, last.a, last.b)
	if f1.distance_to(to_f) > most or climb(P, f1, to_f) > maxf(steep, was) + 0.02:
		if n < 2:
			return false
		var f2: Vector2 = r.walls[two].f
		var f := (f2 + to_f) * 0.5
		var line := (to_f - f2).normalized()
		if f.distance_to(to_f) > most or absf(line.cross(f1 - f2)) > 0.4 or climb(P, f, to_f) > maxf(steep, was) + 0.02 or climb(P, f, f2) > maxf(steep, was) + 0.02:
			return false
		var h := halfway(P, f, r.walls[one].u, 24.0)
		r.walls[one].f = f
		r.walls[one].mid = h[0]
		r.walls[one].square = h[1]
	r.walls[k].f = to_f
	r.walls[k].u = u
	r.walls[k].to = to
	return true


static func _set_backs(P: Plots, runs: Array, free: Dictionary, R: Dictionary) -> void:
	var cells := []
	for r in runs:
		for k in (r.list as Array).size():
			var w0: Dictionary = r.walls[k]
			var w1: Dictionary = r.walls[k + 1]
			var d: float = r.depth[k]
			var ends := []
			for w in [w0, w1]:
				if w.to != null:
					ends.append(w.to)
				else:
					var l := d
					if float(w.mid) <= d or float(w.mid) <= d + float(R.meet) and float(w.square) > 0.98 and _faced(P, w):
						l = w.mid
					ends.append((w.f as Vector2) + (w.u as Vector2) * l)
			cells.append({"i": r.list[k], "poly": [w0.f, w1.f, ends[1], ends[0]], "full": [w0.f, w1.f, (w1.f as Vector2) + (w1.u as Vector2) * d, (w0.f as Vector2) + (w0.u as Vector2) * d]})
	for c in cells:                                            # those that get smaller first: they make room for the others
		c["more"] = Plots._area(c.poly) - Plots._area(P.houses[c.i].poly)
	cells.sort_custom(func(x, y): return float(x.more) < float(y.more))
	for go in 2:
		for c in cells:
			if go == 0 or not c.has("done"):
				c.erase("done")
				if _to_cell(P, c.i, c.poly):
					c["done"] = true
	cells.sort_custom(func(x, y): return Plots._area(P.houses[x.i].poly) < Plots._area(P.houses[y.i].poly))
	for c in cells:                                            # then each up to its own line, where the row behind leaves ground
		if Plots._area(c.full) > Plots._area(P.houses[c.i].poly) + float(P.cfg.rows.shape.fifth_corner) * 0.5:
			_to_cell(P, c.i, c.full, true)
	for i in free:
		P.houses[i]["lined"] = true


## Is there a house of another row at the far end of this wall?
static func _faced(P: Plots, w: Dictionary) -> bool:
	var at: Vector2 = (w.f as Vector2) + (w.u as Vector2) * (float(w.mid) * 2.0 - 1.0)
	for h in P.houses:
		if at.distance_to(h.c) < float(h.r) and Plots._inside(h.poly, at):
			return true
	return false


static func _to_cell(P: Plots, i: int, cell: Array, more := false) -> bool:
	var h: Dictionary = P.houses[i]
	var S: Array = h.poly
	var keep := []
	for bit in Geometry2D.intersect_polygons(PackedVector2Array(S), PackedVector2Array(cell)):
		if Plots._area(Array(bit)) > (Plots._area(keep) if keep.size() > 2 else 0.0):
			keep = hull(Array(bit))
	if keep.size() < 3:
		return false
	var room := carve(P, cell, keep, {i: true})
	if room.size() < 4:
		return false
	room = from_front(room, cell[0], cell[1])
	if room.is_empty():
		return false
	var one := fitted(P, room, keep, climb(P, h.a, h.b))
	if one.is_empty() or more and Plots._area(one) < Plots._area(S) + 0.6:
		return false
	apply(P, i, one)
	return true
