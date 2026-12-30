extends RefCounted
## PLOT1 (31 Dec 2026): one plot, one house. Rules only: which house fits a drawn shape. The tool, its clicks and what is seen: scripts/single_plot_tool.gd. Numbers and words: data/single_plot.json.
## Used by preload, without a class_name.
##
## The same search gives the house that is shown while the plot is drawn and the one that is planned with the last click: what one sees is what is built. The shape is cut to its free ground
## (PlotDraw.cut, as for a shape of several houses). A side along a lane or a piazza is the front; without one, any side of it. From there the largest house of data "house" is looked for.
##
## The search is a job of small steps (begin, step), so that the pointer never waits for it; plan() does all of it at once.

static var cfg := {}
var f: PlotField


func _init(field: PlotField) -> void:
	f = field
	ready()


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/single_plot.json"))


static func words(what: String) -> String:
	ready()
	return str(cfg.words.get(what, what))


# ------------------------------------------------------------------ the search

## shape = the outline drawn. first = its first corner: a house smaller than the plot stands there. turn = which front, counted from the one the game takes. looks = what the house is painted with (looks()).
## mine = the house of this plot as it is planned now: it is not in its own way.
func plan(shape: PackedVector2Array, first: Vector2, turn := 0, looks := {}, mine := "") -> Dictionary:
	var J := begin(shape, first, turn, looks, mine)
	while not step(J):
		pass
	return J.out


## {"todo", "out"}: `out` is there when it is done: {"why": "" or a word of cfg.words, "house": the plot as the planner keeps one, "piece": its free ground, "fronts": how many sides can be the front}.
func begin(shape: PackedVector2Array, first: Vector2, turn := 0, looks := {}, mine := "") -> Dictionary:
	var J := {"todo": [], "best": {}, "score": -INF, "no": {}, "first": first, "looks": looks, "mine": mine, "piece": {}, "fronts": 0, "cut": false}
	var P := shape.duplicate()
	if P.size() < 3:
		return _end(J, "small")
	if _crossed(P):
		return _end(J, "cross")
	if absf(PlotDraw._area(P)) < 4.0 or Geometry2D.triangulate_polygon(P).is_empty():
		return _end(J, "small")
	if PlotDraw._area(P) < 0.0:
		P.reverse()
	var pieces := PlotDraw.cut(P, obstacles(mine))
	var whole := absf(PlotDraw._area(P))
	if pieces.is_empty():
		return _end(J, "small" if whole < float(PlotDraw.cfg.min_area_m2) else "taken")
	J.piece = pieces[0]
	J.cut = float(pieces[0].area) < whole * 0.75
	var road := []
	var other := []
	for i in mini(2, pieces.size()):
		var R := _runs(pieces[i], first)
		road.append_array(R[0])
		other.append_array(R[1])
	var runs: Array = road if not road.is_empty() else other
	J.fronts = runs.size()
	if runs.is_empty():
		return _end(J, "front")
	for k in runs.size():
		J.todo.append_array(_strips(runs[posmod(turn + k, runs.size())], first, k))
	return J


## Do two of its sides cross?
static func _crossed(P: PackedVector2Array) -> bool:
	var n := P.size()
	for i in n:
		for k in range(i + 2, n):
			if (k + 1) % n != i and Geometry2D.segment_intersects_segment(P[i], P[i + 1], P[k], P[(k + 1) % n]) != null:
				return true
	return false


## One strip more. True: it is done, and J.out is there.
func step(J: Dictionary) -> bool:
	if J.has("out"):
		return true
	if J.todo.is_empty() or (not J.best.is_empty() and int(J.todo[0].front) > int(J.best.front)):      # (another side is only taken when this one gives no house)
		_end(J, "" if not J.best.is_empty() else _worst(J))
		return true
	var S: Dictionary = J.todo.pop_front()
	if S.wide < float(cfg.house.wide_least) * 0.7:
		_no(J, "front", 0.0)
		return false
	if not J.best.is_empty() and float(S.most) <= float(J.score):                      # (it cannot be larger than what there is)
		return false
	for deep: float in cfg.find.depths:
		var C := _house_in(S, deep)
		if C.why != "":
			_no(J, C.why, C.get("area", 0.0))
			continue
		var score := float(C.area) - float(cfg.find.near) * _away(C.poly, J.first)
		if score <= float(J.score):
			break
		var why := _ground(C.poly)
		if why == "" and _taken(S.piece, C.poly):
			why = "taken"
		if why != "":
			_no(J, why, C.area)
			if why in ["steep", "sea", "climbs"]:
				break
			continue
		J.best = C
		J.best["front"] = S.front
		J.best["run"] = S.run
		J.piece = S.piece
		J.score = score
		if float(C.area) >= float(S.largest) * float(cfg.find.enough):
			J.todo = J.todo.filter(func(o): return int(o.front) == int(S.front) and float(o.most) > score / float(cfg.find.enough))
		break
	return false


func _no(J: Dictionary, why: String, area: float) -> void:
	J.no[why] = maxf(float(J.no.get(why, 0.0)), area)


## Why there is no house: what the largest one that was looked at lacked.
func _worst(J: Dictionary) -> String:
	var best := "small"
	var most := -1.0
	for w in ["small", "front", "narrow", "shallow", "sharp", "taken", "climbs", "crop", "sea", "steep"]:      # (at the same size the later ones say more)
		if J.no.has(w) and float(J.no[w]) >= most:
			most = float(J.no[w])
			best = w
	return "taken" if J.cut and best in ["small", "front", "narrow", "shallow", "sharp"] else best


func _end(J: Dictionary, why: String) -> Dictionary:
	J.out = {"why": why, "piece": J.piece, "fronts": J.fronts}
	if why == "":
		var h := make(J.best, J.looks)
		J.out["house"] = h
		if dry(h, J.mine):
			J.out.why = "dry"
	return J


## What the shape is cut round: everything a shape of several houses is cut round, but not the plot's own house.
func obstacles(mine := "") -> Array:
	var all: Array = f.zd_obstacles() + _clear_of()
	if mine == "":
		return all
	var own := []
	for h in f._usable:
		if str(h.get("pid", "")) == mine or str(h.get("of_pid", "")) == mine:
			own.append(PackedVector2Array(h.poly))
	return all.filter(func(o): return not own.has(o)) if not own.is_empty() else all


## The buildings and wells with the strip of ground that has to stay free round them: a planned house that stands in one of these is taken off the plan (PlotField._keep_clear, by their hulls).
var _clear_kept := []
var _clear_key := ""
func _clear_of() -> Array:
	var key := f._zd_key()
	if key != _clear_key:
		_clear_key = key
		_clear_kept = []
		var all: Array = f._ramp_ground()
		for s in f.services:
			all.append_array(f.service_shapes(s, float(Households.cfg.services.clear)))
		for q in all:
			for r in Geometry2D.offset_polygon(Geometry2D.convex_hull(PackedVector2Array(q)), 0.03):
				_clear_kept.append(r)
	return _clear_kept


# ------------------------------------------------------------------ the front

## The sides of a piece of free ground that can be the front: [those along a lane or a piazza, the longest first; the others, the one drawn first at the beginning].
## Each: {"pts": its line, "long", "in": the way into the plot, "path": its lane (-1 = none), "front": its piazza (-1), "road"}.
func _runs(piece: Dictionary, first: Vector2) -> Array:
	var P: PackedVector2Array = piece.poly
	var n := P.size()
	var road := []
	var run := {}
	var tags := []                                                 # for each side: which lane or piazza it runs along ("" = none)
	for i in n:
		tags.append(_along(P[i], P[(i + 1) % n]))
	var start := 0                                                 # (the walk round begins where one run ends)
	for i in n:
		if tags[i] != tags[(i - 1 + n) % n] or _bend(P, i) > 0.7:
			start = i
			break
	for k in n + 1:
		var i := (start + k) % n
		if not run.is_empty() and (k == n or tags[i] != run.tag or _bend(P, i) > 0.7):
			if run.tag != "":
				road.append(run)
			run = {}
		if k < n:
			if run.is_empty():
				run = {"tag": tags[i], "pts": PackedVector2Array([P[i]])}
			run.pts.append(P[(i + 1) % n])
	var least := float(cfg.house.front_least)
	var out := []
	for r in road:
		r["long"] = PlotDraw._length(r.pts)
		r["road"] = true
		r["path"] = int(str(r.tag).substr(1)) if str(r.tag).begins_with("l") else -1
		r["front"] = int(str(r.tag).substr(1)) if str(r.tag).begins_with("f") else -1
		if r.long >= least:
			out.append(r)
	out.sort_custom(func(a, b): return a.long > b.long)
	var sides := []
	if out.is_empty():
		var S := straight(P, 0.15)
		for i in S.size():
			var a := S[i]
			var b := S[(i + 1) % S.size()]
			if a.distance_to(b) >= least:
				sides.append({"tag": "", "pts": PackedVector2Array([a, b]), "long": a.distance_to(b), "road": false, "path": -1, "front": -1, "off": minf(a.distance_to(first), b.distance_to(first)) - 0.01 * a.distance_to(b)})
		sides.sort_custom(func(a, b): return a.off < b.off)
	for r in out + sides:
		r["piece"] = piece
		var a: Vector2 = r.pts[0]
		var b: Vector2 = r.pts[-1]
		var v := (b - a).normalized().orthogonal()
		var mid: Vector2 = r.pts[r.pts.size() / 2 - 1].lerp(r.pts[r.pts.size() / 2], 0.5)
		r["in"] = v if Geometry2D.is_point_in_polygon(mid + v * 0.25, P) else -v
	return [out, sides]


static func _bend(P: PackedVector2Array, i: int) -> float:
	var n := P.size()
	return absf((P[i] - P[(i - 1 + n) % n]).angle_to(P[(i + 1) % n] - P[i]))


## Which lane ("l3") or piazza ("f0") this side runs along, near enough to put a door on it; "" = none.
func _along(a: Vector2, b: Vector2) -> String:
	var L := a.distance_to(b)
	if L < 0.01:
		return ""
	var dir := (b - a) / L
	var mid := (a + b) * 0.5
	var far := float(cfg.house.at_lane)
	for fi in f.plots.fronts.size():
		var F: Array = f.plots.fronts[fi].poly
		for k in F.size():
			var p: Vector2 = F[k]
			var q: Vector2 = F[(k + 1) % F.size()]
			if Geometry2D.get_closest_point_to_segment(mid, p, q).distance_to(mid) <= f.plots.front_gap + far and absf((q - p).normalized().dot(dir)) > 0.75:
				return "f%d" % fi
	var ns := f.plots.nearest_sample(mid)
	if int(ns[0]) >= 0 and float(ns[2]) <= f.plots.half_w + far + 0.3 and f.plots.lane_dist(mid) <= f.plots.half_w + far:
		if absf((f.plots.lines[ns[0]].nrm[ns[1]] as Vector2).orthogonal().dot(dir)) > 0.75:
			return "l%d" % int(ns[0])
	return ""


## The strips along a front in which a house is looked for, the most likely ones first.
func _strips(run: Dictionary, first: Vector2, front: int) -> Array:
	var H: Dictionary = cfg.house
	var L := float(run.long)
	var most := minf(L, float(H.wide_most))
	var area := float(run.piece.area)
	var out := []
	for share: float in cfg.find.widths:
		var w := maxf(most * share, minf(most, float(H.front_least)))
		var at := [0.0]
		if L - w > 0.05:
			var n := clampi(ceili((L - w) / float(cfg.find.apart)), 1, 12)
			for k in range(1, n + 1):
				at.append((L - w) * k / n)
		at.sort_custom(func(a, b): return _on(run.pts, a + w * 0.5).distance_to(first) < _on(run.pts, b + w * 0.5).distance_to(first))
		for s in at:
			var wide := float(H.wide_most) if share == 1.0 and L <= float(H.wide_most) else w
			out.append({"run": run, "piece": run.piece, "front": front, "s": s, "wide": w, "span": wide, "most": minf(area, wide * float(H.deep_most)), "largest": minf(area, float(H.wide_most) * float(H.deep_most))})
		if w <= float(H.front_least) + 0.01:
			break
	return out


static func _on(line: PackedVector2Array, s: float) -> Vector2:
	var run := 0.0
	for i in line.size() - 1:
		var l := line[i].distance_to(line[i + 1])
		if s <= run + l:
			return line[i].lerp(line[i + 1], (s - run) / maxf(l, 0.0001))
		run += l
	return line[-1]


# ------------------------------------------------------------------ the house

## The house in one strip: {"why", "poly" (its front first), "area"}.
func _house_in(S: Dictionary, share: float) -> Dictionary:
	var H: Dictionary = cfg.house
	var line: PackedVector2Array = S.run.pts
	var a := _on(line, S.s)
	var b := _on(line, float(S.s) + float(S.wide))
	var u := (b - a).normalized()
	var v := u.orthogonal()
	if v.dot(S.run["in"]) < 0.0:
		v = -v
	var w := a.distance_to(b)
	if w < 0.5:
		return {"why": "front"}
	var y0 := 0.0                                                  # (where the lane bends towards the house, its front stands back behind the bend)
	for p in line:
		var q := Vector2((p - a).dot(u), (p - a).dot(v))
		if q.x > -0.01 and q.x < w + 0.01:
			y0 = maxf(y0, q.y)
	var L := PackedVector2Array()                                  # the free ground as seen from the front: x along it, y into the plot
	var lo := 0.0
	var hi := w
	for p: Vector2 in S.piece.poly:
		var q := Vector2((p - a).dot(u), (p - a).dot(v) - y0)
		L.append(q)
		lo = minf(lo, q.x)
		hi = maxf(hi, q.x)
	if S.span <= S.wide + 0.001:
		lo = 0.0
		hi = w
	elif hi - lo > float(S.span):                                  # (sides that lean outwards: as much of them as a house may be wide)
		var over := (hi - lo - float(S.span)) / maxf(hi - lo - w, 0.001)
		lo *= 1.0 - over
		hi = w + (hi - w) * (1.0 - over)
	var deep := float(H.deep_most) * share
	var box := PackedVector2Array([Vector2(lo, 0.0), Vector2(hi, 0.0), Vector2(hi, deep), Vector2(lo, deep)])
	var best := PackedVector2Array()
	var ba := 0.0
	for r in Geometry2D.intersect_polygons(L, box):
		var ar := absf(PlotDraw._area(r))
		if ar > ba:
			ba = ar
			best = r
	if best.size() < 3:
		return {"why": "small"}
	var T := _tidy(best)
	if T.why != "":
		return {"why": T.why, "area": ba}
	var poly := []
	for q: Vector2 in T.poly:
		poly.append(a + u * q.x + v * (q.y + y0))
	return {"why": "", "poly": poly, "area": absf(PlotDraw._area(PackedVector2Array(poly)))}


## An outline as walls: no dents, few corners, none too sharp, no wall too short; its front (along y = 0) first. {"why", "poly"}
static func _tidy(ring: PackedVector2Array) -> Dictionary:
	ready()
	var H: Dictionary = cfg.house
	var P := ring.duplicate()
	for i in P.size():
		if absf(P[i].y) < 0.05:
			P[i].y = 0.0
	if PlotDraw._area(P) < 0.0:
		P.reverse()
	P = straight(P, 0.12)
	for n in 8:                                                    # a dent: cut off along one of its two sides, or straight; the part with the front and the most ground stays
		var at := -1
		for i in P.size():
			if _cr(P, i) < -0.02:
				at = i
				break
		if at < 0:
			break
		var c := P[at]
		var best := PackedVector2Array()
		var ba := 0.0
		for d in [c - P[at - 1], P[(at + 1) % P.size()] - c, Vector2.RIGHT, Vector2.UP]:
			var t := (d as Vector2).normalized() * 200.0
			var o := t.orthogonal()
			for sd: float in [1.0, -1.0]:
				for r in Geometry2D.intersect_polygons(P, PackedVector2Array([c - t, c + t, c + t + o * sd, c - t + o * sd])):
					var ar := absf(PlotDraw._area(r)) if _front(r) >= 0 else 0.0
					if ar > ba + 0.01:
						ba = ar
						best = r
		if best.is_empty():
			return {"why": "front"}
		P = best
		if PlotDraw._area(P) < 0.0:
			P.reverse()
		P = straight(P, 0.05)
	var least := float(H.side_least)
	for n in 24:                                                   # too many corners, or a wall too short: the corner that costs the least ground goes
		var f0 := _front(P)
		if f0 < 0 or P.size() < 3:
			return {"why": "front"}
		var m := P.size()
		var must := []
		for i in m:
			if P[i].distance_to(P[(i + 1) % m]) < least - 0.005 and i != f0:
				must.append(i)
				must.append((i + 1) % m)
		if must.is_empty() and m > int(H.corners_most):
			must = range(m)
		if must.is_empty():
			break
		var gone := -1
		var ga := INF
		for i in must:
			if i == f0 or i == (f0 + 1) % m:
				continue
			var ar := _cr(P, i) * 0.5
			if ar < ga:
				ga = ar
				gone = i
		if gone < 0 or m <= 3:
			return {"why": "narrow"}
		P.remove_at(gone)
	for n in 3:                                                    # too sharp: a short wall instead of the point
		var at := -1
		for i in P.size():
			if _deg(P, i) < float(H.corner_least):
				at = i
				break
		if at < 0:
			break
		if P.size() >= int(H.corners_most) + 1:
			return {"why": "sharp"}
		var m := P.size()
		var l := (least + 0.02) * 0.5 / sin(deg_to_rad(_deg(P, at)) * 0.5)
		var a := P[(at - 1 + m) % m]
		var b := P[(at + 1) % m]
		if l > P[at].distance_to(a) - least or l > P[at].distance_to(b) - least:
			return {"why": "sharp"}
		var p1 := P[at].move_toward(a, l)
		var p2 := P[at].move_toward(b, l)
		P.remove_at(at)
		P.insert(at, p2)
		P.insert(at, p1)
	var k := _front(P)
	if k < 0 or P[k].distance_to(P[(k + 1) % P.size()]) < float(H.front_least):
		return {"why": "front"}
	var out := []
	var lo := INF
	var hi := -INF
	var deep := 0.0
	for i in P.size():
		var q := P[(k + i) % P.size()]
		out.append(q)
		lo = minf(lo, q.x)
		hi = maxf(hi, q.x)
		deep = maxf(deep, q.y)
	if hi - lo < float(H.wide_least) - 0.005:
		return {"why": "narrow"}
	if deep < float(H.deep_least) - 0.005:
		return {"why": "shallow"}
	return {"why": "", "poly": out}


## The side that lies on the front line (y = 0), the longest; -1 = none.
static func _front(P: PackedVector2Array) -> int:
	var best := -1
	var bl := 0.3
	for i in P.size():
		var q := P[(i + 1) % P.size()]
		if absf(P[i].y) < 0.06 and absf(q.y) < 0.06 and P[i].distance_to(q) > bl:
			bl = P[i].distance_to(q)
			best = i
	return best


static func _cr(P: PackedVector2Array, i: int) -> float:
	var n := P.size()
	return (P[i] - P[(i - 1 + n) % n]).cross(P[(i + 1) % n] - P[i])


static func _deg(P: PackedVector2Array, i: int) -> float:
	var n := P.size()
	return rad_to_deg(absf((P[(i - 1 + n) % n] - P[i]).angle_to(P[(i + 1) % n] - P[i])))


## The outline without the corners that hardly matter: `off` = no corner further than this from the straight line goes.
static func straight(P: PackedVector2Array, off: float) -> PackedVector2Array:
	var out := P.duplicate()
	while out.size() > 3:
		var bi := -1
		var bd := off
		var n := out.size()
		for i in n:
			var a := out[(i - 1 + n) % n]
			var b := out[(i + 1) % n]
			var d := Geometry2D.get_closest_point_to_segment(out[i], a, b).distance_to(out[i])
			if d < bd:
				bd = d
				bi = i
		if bi < 0:
			break
		out.remove_at(bi)
	return out


static func _away(poly: Array, p: Vector2) -> float:
	var d := INF
	for i in poly.size():
		d = minf(d, Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()]).distance_to(p))
	return d


# ------------------------------------------------------------------ the ground it stands on

## May a house stand here? "" or why not: as steep as the planner allows (data/plots.json "slope"), not by the sea, not on a planted terrace, not over a lane.
func _ground(poly: Array) -> String:
	if f.plots.lane_on_it(poly, 0.2):
		return "taken"
	if not PlotField.hill:
		return ""
	var S: Dictionary = f.plots.cfg.slope
	var a: Vector2 = poly[0]
	var b: Vector2 = poly[1]
	var c := Plots._centre(poly)
	var v := (b - a).normalized().orthogonal()
	if v.dot(c - a) < 0.0:
		v = -v
	var h := func(q: Vector2) -> float: return PlotField.height(q.x, q.y)
	for q in poly + [c]:
		if PlotField.land != "hill" and h.call(q) < float(cfg.house.above_sea):      # (that test ground has no sea)
			return "sea"
		if Terraces.some and Terraces.planted_at((q as Vector2).lerp(c, 0.1)):
			return "crop"
	var too := float(S.too_steep)
	if float(h.call((a + b) * 0.5)) > float(S.inland.from_height):
		too = float(S.inland.too_steep)
	for t: float in [0.0, 0.5]:                                    # (the planner looks 4 m behind the lane, at the beginning of the front; here at its middle too)
		var g := a.lerp(b, t) + v * 4.0
		if Vector2(float(h.call(g + Vector2(2, 0))) - float(h.call(g - Vector2(2, 0))), float(h.call(g + Vector2(0, 2))) - float(h.call(g - Vector2(0, 2)))).length() / 4.0 > too:
			return "steep"
	if a.distance_to(b) > float(cfg.house.wide_least) + 0.3 and absf(float(h.call(a)) - float(h.call(b))) > float(S.front_rise):
		return "climbs"
	return ""


## Does something that stands free in the piece (a hole in it) lie under this house?
func _taken(piece: Dictionary, poly: Array) -> bool:
	for hole in piece.holes:
		if not Geometry2D.intersect_polygons(PackedVector2Array(poly), hole).is_empty():
			return true
	return false


## Too far from water, or so near a cistern that only a cottage may stand there (PlotField._keep_watered, for one house)?
func dry(h: Dictionary, mine := "") -> bool:
	if not WaterLine.on() or not Towns.on:
		return false
	var watered := WaterLine.towns_with_water(f.services)
	if watered.is_empty():
		return false
	f.walk_map()
	var spot := {"at": h.m, "y": f.lane_y_at(h.m) if PlotField.hill else 0.0, "town": f.town_on_map(h.m, true)}
	var by: Array = f.water_by
	spot["effort"] = f.water_efforts([spot], f._water_held(f._usable.filter(func(o): return mine == "" or str(o.get("pid", "")) != mine)))[0]
	var from := str(f.water_by[0])
	f.water_by = by
	if Cottages.on() and Cisterns.on() and from == Cisterns.KIND and float(spot.effort) <= Cisterns.reach():
		return true
	return not WaterLine.beyond([spot], watered).is_empty()


# ------------------------------------------------------------------ the plot, as the planner keeps one

## How a house will look: worked out once, from where the first corner was set, so that it stays the same house while the plot is pulled.
func looks(first: Vector2) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([roundi(first.x * 10.0), roundi(first.y * 10.0), PlotDraw.next])
	var P: Dictionary = f.plots.cfg.palette
	return {"seed": rng.randi() % 100000, "wealth": _newcomer(first), "tint": rng.randi() % int(P.tints.size()), "trim": rng.randi() % int(P.trims.size()), "shutter": rng.randi() % int(P.shutters.size())}


## How well off the first family will look: as in the nearest house of level 1, or poor. (The planner's own guess would be shown, and gone on the day somebody moves in: the game goes by the family.)
func _newcomer(at: Vector2) -> String:
	var best := "poor"
	var near := INF
	for h in f.plots.houses:
		if str(h.get("kind", "")) == "annex" or int(f.hh.get("house_level", {}).get(f.house_id(h), 1)) > 1:
			continue
		var d := (h.c as Vector2).distance_to(at)
		if d < near and f.hh.get("house_wealth", {}).has(f.house_id(h)):
			near = d
			best = str(h.wealth)
	return best


func make(C: Dictionary, look: Dictionary) -> Dictionary:
	var run: Dictionary = C.run
	var base := {"kind": "strip" if (C.poly as Array).size() == 4 else "infill", "path": -1, "side": 0.0, "s0": 0.0, "s1": 0.0, "joined": false, "floors": int(cfg.house.storeys), "steep": 0.0, "annexes": []}
	base.merge(look)
	var h := PlotEdit.shape(base, C.poly)
	if not h.has("na"):
		h["na"] = h.back
		h["nb"] = h.back
	h["annexes"] = []
	if int(run.path) >= 0:                                         # (as Plots._put_fixed looks its lane up)
		var n := f.plots.nearest(h.m)
		h["path"] = int(n.path) if float(n.dist) < f.plots.half_w + 2.5 else -1
	elif int(run.front) >= 0:
		h["front"] = true
	else:                                                          # no lane yet, as in a shape of several houses (D4)
		h["front"] = true
		h["free"] = true
		h["road"] = f.zd_reached(h)
	return h


## The house as it will stand on the day it is built: what the planner, the floors and the hill make of it, with what stands round it now. Everything the drawing asks (PlotField.house_spec).
func dress(plot: Dictionary, mine := "") -> Dictionary:
	var h := plot.duplicate(true)
	var near := []
	for o in f._usable:
		if (o.c as Vector2).distance_to(h.c) < float(o.r) + float(h.r) + 3.0 and (mine == "" or (str(o.get("pid", "")) != mine and str(o.get("of_pid", "")) != mine)):
			near.append((o as Dictionary).duplicate())
	var P: Plots = f.plots
	var was := [P.houses, P.wedges, P.zones, P.zone_only]
	P.houses = near + [h]
	P.wedges = []
	P.zones = [{"poly": PackedVector2Array(h.poly), "holes": []}]
	P.zone_only = true
	P._faces()
	P.houses = was[0]
	P.wedges = was[1]
	P.zones = was[2]
	P.zone_only = was[3]
	h["use"] = "home"
	h["level"] = 1
	h["floors"] = int(cfg.house.storeys)
	h["town"] = f.owner_town(h.m, true)
	h["floor_y"] = 0.0
	h["door_at"] = ""
	h["buried"] = {}
	h["doors"] = {}
	if PlotField.hill:
		h.merge(f._floor_today(h), true)
		var K := {"yards": [], "cells": PackedInt32Array(), "said": []}
		f._uphill_house(h, near, K)
		var dug := []                                                # (for a moment, as if its yard were cut into the hill already)
		for c in K.cells:
			if c < f.dug.size() and f.dug[c] == 0:
				f.dug[c] = 255
				dug.append(c)
		var B := f._burial(h)
		for c in dug:
			f.dug[c] = 0
		h["buried"] = B[0]
		h["doors"] = B[1]
	return h
