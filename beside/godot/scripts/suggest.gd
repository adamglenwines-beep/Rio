class_name Suggest
extends RefCounted
## Live goods plan P1 (v1.220): plots suggested only when asked. Rules only, no drawing. Drawing a road
## suggests nothing; the player drags along one side of a lane or a piazza's edge (or clicks it, for the
## whole side between the two nearest junctions or lane ends) and only that stretch gets suggestions.
## Approved, built and hand-changed plots are never touched. Numbers and words in data/suggest.json.
## The setting "along every road" gives the game as before v1.220.

static var cfg := {}
static var mode := ""                  # "asked" or "every" ("" = not set yet: data's default)
static var stretches := []             # [{"pts": PackedVector2Array (along the lane), "side": 1.0 or -1.0, "town": id}]
static var legacy := {}                # {town id: true}: an old save; its suggestions stay until cleared
static var version := 0


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/suggest.json"))
	if mode == "":
		mode = str(cfg.start)


static func asked() -> bool:
	ready()
	return mode == "asked"


static func reset() -> void:
	stretches = []
	legacy = {}
	version += 1


## The side of a line a point is on: +1 to the left of the way the points run, -1 to the right.
static func side_of(pts: PackedVector2Array, at: Vector2) -> float:
	var near := _near(pts, at)
	var d: Vector2 = near.dir
	var off := at - (near.point as Vector2)
	return 1.0 if d.x * off.y - d.y * off.x < 0.0 else -1.0


## The closest point on a polyline: {point, dist, i (segment), t (metres along), dir}.
static func _near(pts: PackedVector2Array, q: Vector2) -> Dictionary:
	var best := {"point": q, "dist": 1e9, "i": 0, "t": 0.0, "dir": Vector2.RIGHT}
	var run := 0.0
	for k in pts.size() - 1:
		var c := Geometry2D.get_closest_point_to_segment(q, pts[k], pts[k + 1])
		var d := c.distance_to(q)
		if d < float(best.dist):
			best = {"point": c, "dist": d, "i": k, "t": run + pts[k].distance_to(c), "dir": (pts[k + 1] - pts[k]).normalized()}
		run += pts[k].distance_to(pts[k + 1])
	return best


## The piece of a polyline between two spots on it (metres along), as its own points.
static func piece(pts: PackedVector2Array, t0: float, t1: float) -> PackedVector2Array:
	var a := minf(t0, t1)
	var b := maxf(t0, t1)
	var out := PackedVector2Array()
	var run := 0.0
	for k in pts.size() - 1:
		var seg := pts[k].distance_to(pts[k + 1])
		var s0 := run
		var s1 := run + seg
		if s1 >= a and s0 <= b and seg > 0.001:
			var p := pts[k].lerp(pts[k + 1], clampf((a - s0) / seg, 0.0, 1.0))
			var q := pts[k].lerp(pts[k + 1], clampf((b - s0) / seg, 0.0, 1.0))
			if out.is_empty() or out[out.size() - 1].distance_to(p) > 0.01:
				out.append(p)
			out.append(q)
		run = s1
	return out


## A dragged stretch: from where the mouse was pressed to where it was let go, along line `pts`, on the side
## the mouse was on at the end. Returns {"pts", "side"} or {} when too short.
static func dragged(pts: PackedVector2Array, from: Vector2, to: Vector2) -> Dictionary:
	ready()
	var a := _near(pts, from)
	var b := _near(pts, to)
	var p := piece(pts, float(a.t), float(b.t))
	if p.size() < 2 or absf(float(b.t) - float(a.t)) < float(cfg.min_drag_m):
		return {}
	return {"pts": p, "side": side_of(pts, to)}


## A plain click: the whole side of the line between the two nearest junctions (or the line's ends).
## `joins` = metres along the line where other lanes meet it.
static func clicked(pts: PackedVector2Array, at: Vector2, joins: Array) -> Dictionary:
	var n := _near(pts, at)
	var length := 0.0
	for k in pts.size() - 1:
		length += pts[k].distance_to(pts[k + 1])
	var lo := 0.0
	var hi := length
	for j in joins:
		var t := float(j)
		if t < float(n.t) - 0.5 and t > lo:
			lo = t
		if t > float(n.t) + 0.5 and t < hi:
			hi = t
	return {"pts": piece(pts, lo, hi), "side": side_of(pts, at)}


## Remember an asked-for stretch for a town.
static func add(st: Dictionary, town: int) -> void:
	if st.is_empty():
		return
	var s := st.duplicate()
	s["town"] = town
	stretches.append(s)
	version += 1


## Forget every asked-for stretch of a town, and its old save's free suggestions.
static func clear(town: int) -> int:
	var before := stretches.size()
	stretches = stretches.filter(func(s): return int(s.town) != town)
	legacy.erase(town)
	legacy.erase(str(town))
	version += 1
	return before - stretches.size()


## Is the front of a suggested plot (its middle `at`, the side of the lane it is on) inside an asked stretch?
## own = the plot's own lane, when known: it must be the stretch's lane (so a plot fronting the next lane at a
## junction is not taken for one of this stretch).
static func covers(at: Vector2, town: int, own := PackedVector2Array()) -> bool:
	ready()
	if not asked() or legacy.has(town) or legacy.has(str(town)):
		return true
	var reach := float(cfg.reach_m)
	for s in stretches:
		if int(s.town) != town:
			continue
		var pts: PackedVector2Array = s.pts
		var n := _near(pts, at)
		if float(n.dist) > reach:
			continue
		if own.size() >= 2 and float(_near(own, pts[pts.size() / 2]).dist) > float(cfg.same_lane_m):
			continue                                          # the plot fronts another lane
		var length := 0.0
		for k in pts.size() - 1:
			length += pts[k].distance_to(pts[k + 1])
		if float(n.t) < -0.01 or float(n.t) > length + 0.01:
			continue
		var past := (at - (n.point as Vector2)).dot(n.dir as Vector2)
		if absf(past) > float(cfg.end_slack_m) and (float(n.t) <= 0.01 or float(n.t) >= length - 0.01):
			continue                                          # beyond the stretch's end
		if side_of(pts, at) == float(s.side):
			return true
	return false


## Does any asked stretch come near this line at all? (So the planner can skip lanes nobody asked about.)
static func near_line(pts: PackedVector2Array) -> bool:
	ready()
	if not asked() or not legacy.is_empty():
		return true
	var reach := float(cfg.reach_m) + float(cfg.line_slack_m)
	for s in stretches:
		for q in s.pts:
			if float(_near(pts, q).dist) <= reach:
				return true
	return false


## For the save.
static func to_save() -> Dictionary:
	var st := []
	for s in stretches:
		var p := []
		for q in s.pts:
			p.append([q.x, q.y])
		st.append({"pts": p, "side": float(s.side), "town": int(s.town)})
	return {"mode": mode, "stretches": st, "legacy": legacy.keys().map(func(k): return int(k))}


## From a save; an old save (no entry) keeps every town's suggestions until they are cleared.
static func from_save(d, towns: Array) -> void:
	ready()
	reset()
	if d == null:
		for t in towns:
			legacy[int(t)] = true
		return
	mode = str(d.get("mode", cfg.start))
	for s in d.get("stretches", []):
		var p := PackedVector2Array()
		for q in s.pts:
			p.append(Vector2(float(q[0]), float(q[1])))
		stretches.append({"pts": p, "side": float(s.side), "town": int(s.town)})
	for t in d.get("legacy", []):
		legacy[int(t)] = true


## Why a stretch got no plots, in plain words: water, steepness, or no room.
static func why_none(watered_out: int, steep: int) -> String:
	ready()
	if watered_out > 0:
		return str(cfg.words.no_water)
	if steep > 0:
		return str(cfg.words.steep)
	return str(cfg.words.no_room)
