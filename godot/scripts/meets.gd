extends RefCounted
## KA3 (27 Dec 2026, Adam's photos 09 to 22): one record of everything people walk on and of every place where two such things meet. Lane, piazza,
## quay and ramp ask it where their edge is open and whose wall stands where; none of them guesses about its neighbour.
## Rules only: nothing is drawn here. Numbers: data/meets.json. Used by preload, without a class_name.
##
## A record never changes once it is made: PlotField.meets() makes a new one when the town has changed. So a drawing step that goes on over several
## frames keeps the one it began with. To be asked from the game's main thread only.
##
## Two halves. The first (made at once) needs no lane heights and may be asked by PlotField._lane_heights(): what lies where, and where lanes come
## in. The second (made when it is first asked for) needs the finished heights: flights, openings, the codes along each edge.

## What an edge does along a stretch of it.
const EARTH := 0                           # open earth lies there: wall, edging or nothing, by how the ground falls
const OPEN := 1                            # one floor goes on into the other: nothing stands there
const HEAD := 2                            # a flight of steps or a ramp begins (or ends) there
const MINE := 3                            # the other floor lies lower: this one's wall holds the drop
const THEIRS := 4                          # the other floor lies higher: its wall stands there
const HOUSE := 5                           # KA7: a house holds the hill back
const SQUARE := 4.0

## Who goes first where several come in at one place.
const RANK := {"ramp": 0, "piazza steps": 1, "quay steps": 2, "own steps": 2, "way": 3, "pier": 4, "piazza": 5, "quay": 6, "lane": 7, "lane steps": 8}

static var cfg := {}

var f: PlotField
var lines := []                            # the lanes (PlotField.plots.lines; in a trial with the road that is being drawn after them)
var surf := []                             # [{"k": what, "id": its spot (a lane: its number), "poly", "ring" (outside on the right), "box", "y", ...}]
var _grid := {}                            # square -> [[surface, piece of a lane or -1], ...]
var _of := {}                              # id -> surface
var _found := false
var _flights := []
var _openings := []
var _by := {}                              # surface -> its openings, the first in rank first
var _edges := {}
var _keys := {}
var _comings := []
var _come_known := false


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/meets.json"))


func _init(field: PlotField, look := true) -> void:
	ready()
	f = field
	lines = f.plots.lines
	if look:
		_gather()


var _heights = null                        # (a trial has its own)
var _tilts = null
func _ys() -> Array:
	return f.lane_ys if _heights == null else _heights


func _tilt(li: int) -> PackedFloat32Array:
	return (f.lane_tilt if _tilts == null else _tilts).get(li, PackedFloat32Array())


## ---- what lies where

## What the first half depends on, as one number.
static func key_of(field: PlotField) -> int:
	var out := [hash(field.plots.lines), field.plots.half_w, PlotField.hill]
	for s in field.services:
		var kind := str(s.kind)
		if s.has("site") or not (Towns.has_piazza(kind) or kind in ["quay", "pier", "dock", "slipway"]):
			continue
		out.append([s.at, kind, s.get("pad_y", 0.0), s.get("dir", 0), s.get("n", 0), s.get("poly", []), Towns.shape_of(s.at) if Towns.has_piazza(kind) else 0, Towns.radius_at(s.at) if Towns.has_piazza(kind) else 0.0,
			s.get("lane_entries", [])])
	return hash(out)


func _note(box: Rect2, e: Array) -> void:
	for ix in range(floori(box.position.x / SQUARE), floori(box.end.x / SQUARE) + 1):
		for iz in range(floori(box.position.y / SQUARE), floori(box.end.y / SQUARE) + 1):
			var k := Vector2i(ix, iz)
			if not _grid.has(k):
				_grid[k] = []
			_grid[k].append(e)


## more: "y1", "top", "way", "long" for one that goes down from its top.
func _add(k: String, id, poly: PackedVector2Array, y: float, more := {}) -> int:
	var box := Quay.box_of(poly)
	_note(box, [surf.size(), -1])
	var s := {"k": k, "id": id, "poly": poly, "ring": QuayStone.outward(poly), "box": box, "y": y}
	s.merge(more, true)
	surf.append(s)
	if k in ["piazza", "quay", "pier"]:
		_of[id] = surf.size() - 1
	return surf.size() - 1


static func _strip(a: Vector2, way: Vector2, long: float, half: float) -> PackedVector2Array:
	var side := way.orthogonal() * half
	return PackedVector2Array([a + side, a - side, a + way * long - side, a + way * long + side])


func _gather() -> void:
	for li in lines.size():
		var pts: PackedVector2Array = lines[li].pts
		for i in pts.size() - 1:
			_note(Rect2(pts[i], Vector2.ZERO).expand(pts[i + 1]).grow(f.plots.half_w), [surf.size(), i])
		_of[li] = surf.size()
		surf.append({"k": "lane", "id": li, "li": li})
	var deck: float = float(PlotField.harbour_cfg().deck_above_water)
	var piers := []
	for s in f.services:                                       # (what is still being built is no floor yet)
		if s.has("site"):
			continue
		var kind := str(s.kind)
		if Towns.has_piazza(kind):
			var P: Dictionary = f.pad_of(s.at, float(s.get("pad_y", 0.0)))
			var poly: PackedVector2Array = P.get("poly", PackedVector2Array())
			if poly.is_empty():
				for k in 48:
					poly.append((s.at as Vector2) + Vector2.from_angle(TAU * k / 48.0) * float(P.r))
			_add("piazza", s.at, poly, float(s.pad_y) if s.has("pad_y") else PlotField.height_raw(s.at.x, s.at.y), {"s": s, "firm": true})
		elif kind == "quay" and s.has("poly"):
			_add("quay", s.at, PackedVector2Array(s.poly), float(s.y_deck), {"s": s, "firm": true})
		elif kind in ["pier", "dock"]:
			var L := Piers.line_of(s, PlotField.dock_length() - Piers.head())
			piers.append([s, L])
		elif kind == "slipway":
			var d := (s.get("dir", Vector2(1, 0)) as Vector2).normalized()
			_add("landing", s.at, _strip((s.at as Vector2) + d * float(RampJoin.cfg().start), -d, float(RampJoin.cfg().start) * 2.0, float(RampJoin.cfg().half)), deck, {"s": s})
	for e in piers:                                            # (last: how far each reaches back on land goes by what lies there)
		var half := float(Piers.cfg.walk_width) * 0.5
		var land := _landing(e[1].at, e[1].dir, half, deck)
		_add("pier", e[0].at, _strip((e[1].at as Vector2) - (e[1].dir as Vector2) * land, e[1].dir, float(e[1].len) + land, half), deck, {"s": e[0], "first": e[1].at, "dir": e[1].dir, "half": half, "land": land})


## How far a pier's landing goes back from its first plank to the paving behind it, where that lies within pier_near metres (else 0: a lone pier has a landing of its own).
func _landing(at_: Vector2, out: Vector2, half: float, deck: float) -> float:
	var side := out.orthogonal() * half
	var far := 0.0
	var met := false
	for o: float in [0.0, 1.0, -1.0]:
		var u := 0.0
		var found := false
		while u <= float(cfg.pier_near) + 0.6:
			var h := at(at_ + side * o * 0.92 - out * u)
			if not h.is_empty() and surf[h[0]].k != "pier" and absf((lane_y(h[0]) if surf[h[0]].k != "lane" else _lane_raw(h, at_)) - deck) < float(cfg.level):
				found = true
				break
			u += 0.1
		if o == 0.0:
			met = found and u <= float(cfg.pier_near)
			if not met:
				return 0.0
		far = maxf(far, u if found else 0.0)
	return far + 0.1 if met else 0.0


## (The lanes' heights may not be known yet when this is asked: then as the ground lies.)
func _lane_raw(h: Array, p: Vector2) -> float:
	return y_of(h[0], p, h[1]) if int(surf[h[0]].li) < _ys().size() and _ys()[surf[h[0]].li].size() == lines[surf[h[0]].li].pts.size() else PlotField.height_raw(p.x, p.y)


## The height a lane lies at on a paving: a quay's cobbles are laid a little lower under its deck than a lane's over its own height.
func lane_y(n: int) -> float:
	return float(surf[n].y) - (float(cfg.quay_floor) if surf[n].k == "quay" else 0.0)


func number(id) -> int:
	return int(_of.get(id, -1))


## The height of a surface at a spot (seg = the piece of a lane it is on, -1: look for it).
func y_of(n: int, p: Vector2, seg := -1) -> float:
	var s: Dictionary = surf[n]
	if s.k == "lane":
		var L: Dictionary = lines[s.li]
		var pts: PackedVector2Array = L.pts
		if int(s.li) >= _ys().size() or pts.size() < 2:
			return f.height(p.x, p.y)
		var i := seg if seg >= 0 else _piece(pts, p)
		var ab := pts[i + 1] - pts[i]
		var u := clampf((p - pts[i]).dot(ab) / maxf(0.0001, ab.length_squared()), 0.0, 1.0)
		var y := lerpf(_ys()[s.li][i], _ys()[s.li][i + 1], u)
		var T := _tilt(s.li)
		if not T.is_empty():
			y += clampf((p - pts[i]).dot(L.nrm[i]), -f.plots.half_w, f.plots.half_w) * lerpf(T[i], T[i + 1], u)
		return y
	if s.has("r"):
		var up := Ramps.y_at(s.r, p)
		if up > -INF:
			return up
	if s.has("top"):
		return lerpf(s.y, s.y1, clampf((p - (s.top as Vector2)).dot(s.way) / float(s.long), 0.0, 1.0))
	return s.y


static func _piece(pts: PackedVector2Array, p: Vector2) -> int:
	var best := 0
	var bd := INF
	for i in pts.size() - 1:
		var d := Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1]).distance_squared_to(p)
		if d < bd:
			bd = d
			best = i
	return best


## What lies at p, besides surface `but`: [surface, piece] of what counts there (steps and ramps first, then paving, the nearest lane last), or [].
func at(p: Vector2, but := -1) -> Array:
	var best := []
	var rank := 99
	var bd := INF
	for e: Array in _grid.get(Vector2i(floori(p.x / SQUARE), floori(p.y / SQUARE)), []):
		if e[0] == but:
			continue
		var s: Dictionary = surf[e[0]]
		if s.k == "lane":
			if rank < 7:
				continue
			var L: PackedVector2Array = lines[s.li].pts
			var d := Geometry2D.get_closest_point_to_segment(p, L[e[1]], L[e[1] + 1]).distance_squared_to(p)
			if d < f.plots.half_w * f.plots.half_w and d < bd and not _past_end(s.li, L, p):
				bd = d
				rank = 7
				best = e
		elif s.k != "landing":
			var r: int = RANK[s.k]
			if r < rank and (s.box as Rect2).has_point(p) and Geometry2D.is_point_in_polygon(p, s.poly):
				rank = r
				best = e
	return best


## Does p lie past an end of a lane? Its floor ends square there.
func _past_end(li: int, L: PackedVector2Array, p: Vector2) -> bool:
	if lines[li].closed:
		return false
	var near := f.plots.half_w * f.plots.half_w * 1.1
	return p.distance_squared_to(L[0]) < near and (p - L[0]).dot((L[1] - L[0]).normalized()) < -0.02 or p.distance_squared_to(L[-1]) < near and (p - L[-1]).dot((L[-1] - L[-2]).normalized()) > 0.02


## The piazza or quay a spot lies on, or -1.
func paving_at(p: Vector2) -> int:
	for e: Array in _grid.get(Vector2i(floori(p.x / SQUARE), floori(p.y / SQUARE)), []):
		var s: Dictionary = surf[e[0]]
		if s.has("firm") and (s.box as Rect2).has_point(p) and Geometry2D.is_point_in_polygon(p, s.poly):
			return e[0]
	return -1


## ---- where lanes come in

## Every place where a lane comes on to a piazza or a quay: {"li", "i" (its last point outside), "go" (+1 or -1: which way along it leads away from
## there), "on" (the surface)}, and "over": its points beyond i that lie on it.
func comings() -> Array:
	if not _come_known:
		_come_known = true
		for li in lines.size():
			_comings.append_array(comings_of(li))
	return _comings


func comings_of(li: int) -> Array:
	var out := []
	var L: Dictionary = lines[li]
	var pts: PackedVector2Array = L.pts
	var n := pts.size()
	if n < 2:
		return out
	var on := inside(li)
	for i in n - 1:
		if on[i] != on[i + 1]:
			if on[i] >= 0:
				out.append({"li": li, "i": i + 1, "go": 1, "on": on[i]})
			if on[i + 1] >= 0:
				out.append({"li": li, "i": i, "go": -1, "on": on[i + 1]})
	if L.closed:
		return out
	for e in 2:
		var i: int = 0 if e == 0 else n - 1
		if on[i] >= 0:
			continue
		var way := (pts[i] - pts[1 if e == 0 else n - 2]).normalized()
		var best := -1
		var bd := float(cfg.arrive)
		for m in surf.size():                                  # one that ends just before an edge it heads for
			if not surf[m].has("firm") or not (surf[m].box as Rect2).grow(bd).has_point(pts[i]):
				continue
			var d := _off(surf[m].ring, pts[i])
			if d < bd and paving_at(pts[i] + way * (d + 0.9)) == m:
				bd = d
				best = m
		if best >= 0:
			out.append({"li": li, "i": i, "go": 1 if e == 0 else -1, "on": best})
	return out


var _inside := {}
## For each point of a lane the piazza or quay its middle lies on, or -1.
func inside(li: int) -> PackedInt32Array:
	if not _inside.has(li):
		var out := PackedInt32Array()
		for p in lines[li].pts:
			out.append(paving_at(p))
		_inside[li] = out
	return _inside[li]


## The lane another one's end lies on: [its number, its point there], or [] (at_end = the last point, else the first).
func lane_under(li: int, at_end: bool) -> Array:
	var pts: PackedVector2Array = lines[li].pts
	if lines[li].closed or pts.size() < 3:
		return []
	var e := pts[pts.size() - 1] if at_end else pts[0]
	var best := []
	var bd := 1.6
	for lj in lines.size():
		if lj == li:
			continue
		var q: PackedVector2Array = lines[lj].pts
		for k in q.size():
			if q[k].distance_to(e) < bd:
				bd = q[k].distance_to(e)
				best = [lj, k]
	return best


static func _off(ring: PackedVector2Array, p: Vector2) -> float:
	return _near(ring, p).distance_to(p)


## The spot of a ring nearest to p.
static func _near(ring: PackedVector2Array, p: Vector2) -> Vector2:
	var best := p
	var bd := INF
	for k in ring.size():
		var q := Geometry2D.get_closest_point_to_segment(p, ring[k], ring[(k + 1) % ring.size()])
		var d := q.distance_squared_to(p)
		if d < bd:
			bd = d
			best = q
	return best


## ---- the second half: flights and openings

func _find() -> void:
	if _found:
		return
	_found = true
	_find_flights()
	_find_openings()


## Every flight of steps and ramp there is: {"kind" (see RANK), "top", "way" (down), "half", "long", "y", "y1", "n" (its surface), "of" (whose it is), "on" (a quay's: the lane or piazza
## it comes from, where that is known)}. A lane's own steps have "li", "from", "to" (its points) in place of an outline.
func flights_of(isle := -1) -> Array:
	_find()
	return _flights if isle < 0 else _flights.filter(func(F): return PlotField.isle_at(F.top) == isle)


func _flight(kind: String, of, top: Vector2, way: Vector2, half: float, long: float, y: float, y1: float, poly := PackedVector2Array()) -> void:
	var F := {"kind": kind, "of": of, "top": top, "way": way, "half": half, "long": long, "y": y, "y1": y1}
	F["n"] = _add(kind, [of, top], _strip(top, way, long, half) if poly.is_empty() else poly, y, {"y1": y1, "top": top, "way": way, "long": maxf(long, 0.01)})
	_flights.append(F)


func _find_flights() -> void:
	for n in surf.size():
		var s: Dictionary = surf[n]
		if s.k == "piazza" and s.s.has("pad_y"):
			for st in f.pad_stairs(s.s):
				_flight("piazza steps", s.id, st[2], st[3], float(Levelling.cfg.step_width) * 0.5, int(st[4]) * float(Levelling.cfg.step_tread), s.y, st[1])
		elif s.k == "quay":
			for w in f.quays().ways(s.s):
				if str(w.kind) == "steps":
					_flight("quay steps", s.id, w.top, w["in"], float(w.get("half", Quay.cfg.walk.half)), float(w.long), w.y, w.low)
				elif str(w.kind) == "slope":
					_ramp(s.id, w)
	for r in f.ramps().on_ground():
		_ramp(r.get("pad", r.top), r)
	for F in f.stairs().on_ground():                            # N5: the player's own, from a road or a terrace
		if F.has("parts"):                                            # ST2: each strip by itself; only its first opens an edge at its head, only its last at its foot
			for i in (F.parts as Array).size():
				var p: Dictionary = F.parts[i]
				_flight("own steps", p.top, p.top, p.way, p.half, p.long, p.y, p.low)
				_flights[-1]["ends"] = [i == 0, i == F.parts.size() - 1]
				_flights[-1]["shaped"] = [i == 0, i == F.parts.size() - 1 or int(p.n) == 0]      # (does nothing of theirs lie before its beginning, and past its end?)
				if F.has("round") and i > 0 and i < F.parts.size() - 1:      # ST3: how high it lies where: Round.under
					_flights[-1]["round"] = F.round
			continue
		_flight("own steps", F.top, F.top, F.way, F.half, F.long, F.y, F.low)
		if F.has("land"):
			_add("landing", [F.top, "head"], _strip(F.land.at, F.land.out, float(F.half) * 2.0, F.half), F.y)
	var J := f.ramp_joins()
	for k in J:
		if not J[k].is_empty():
			var a: Vector2 = J[k].line[0]
			var b: Vector2 = J[k].line[-1]
			_flight("way", k, a, (b - a).normalized(), RampJoin.half_of(J[k]), a.distance_to(b), J[k].ys[0], J[k].ys[-1], RampJoin.shape(J[k], RampJoin.half_of(J[k])))
	if not PlotField.hill:
		return
	for li in lines.size():                            # the lanes' own steps
		if li >= _ys().size() or bool(lines[li].get("cart", false)):
			continue
		var pts: PackedVector2Array = lines[li].pts
		var ys: PackedFloat32Array = _ys()[li]
		var i := 0
		while i < pts.size() - 1:
			var to := i
			while to < pts.size() - 1 and absf(ys[to + 1] - ys[to]) > PlotField.STEP_GRADE * pts[to].distance_to(pts[to + 1]) and not f.ramps().is_ramp(li, to):
				to += 1
			if to > i:
				var down := ys[i] >= ys[to]
				var a := pts[i] if down else pts[to]
				var b := pts[to] if down else pts[i]
				_flights.append({"kind": "lane steps", "of": li, "li": li, "from": i, "to": to, "top": a, "way": (b - a).normalized(), "half": f.plots.half_w, "long": a.distance_to(b), "y": maxf(ys[i], ys[to]), "y1": minf(ys[i], ys[to]), "n": number(li)})
			i = maxi(to, i + 1)


func _ramp(of, r: Dictionary) -> void:
	var a: Vector2 = r.pts[0]
	var b: Vector2 = r.pts[-1]
	_flight("ramp", of, a, (b - a).normalized(), float(r.get("wide", 2.0)) * 0.5, a.distance_to(b), r.ys[0], r.ys[-1], Ramps.shape(r))
	surf[-1]["r"] = r


## All openings: {"a" (the surface whose edge is open), "b" (what comes in there), "at", "way" (out from a's edge), "posts" (the two corners on a's edge), "ya", "yb"
## (the two heights at each of them), "how" ("level", "steps", "wall": the lane ends over or under it with nothing between), "rank", "slant", "group"}.
## Those that overlap on one edge have the same group: one opening, with the two outermost corners (see blocks()).
func openings() -> Array:
	_find()
	return _openings


func gates_of(n: int) -> Array:
	_find()
	return _by.get(n, [])


func _find_openings() -> void:
	for F in _flights:                                         # the flights' heads and the ramps' ends, whatever leads there
		if F.has("li"):
			continue
		var side: Vector2 = (F.way as Vector2).orthogonal() * float(F.half)
		for e in 2:
			if F.has("ends") and not F.ends[e]:                          # (ST2)
				continue
			var p: Vector2 = F.top if e == 0 else (F.top as Vector2) + (F.way as Vector2) * float(F.long)
			var out: Vector2 = F.way if e == 0 else -(F.way as Vector2)
			for m in [paving_at(p - out * 0.3), paving_at(p + out * 0.3)]:
				if m < 0 or _off(surf[m].ring, p) > 0.75:
					continue
				var y: float = F.y if e == 0 else F.y1
				_open(m, F.n, p, out, on_ring(surf[m].ring, p + side, out), on_ring(surf[m].ring, p - side, out), y, y, "steps", RANK[F.kind])
				break
	for n in surf.size():                                      # piers at a quay's or piazza's edge
		var s: Dictionary = surf[n]
		if s.k == "pier":
			var d: Vector2 = (s.poly[2] - s.poly[1]).normalized()
			var a: Vector2 = (s.poly[0] + s.poly[1]) * 0.5
			for m in surf.size():
				if surf[m].has("firm") and (surf[m].box as Rect2).grow(1.0).has_point(a) and _off(surf[m].ring, a) < 0.8:
					_open(m, n, _near(surf[m].ring, a), d, s.poly[0], s.poly[1], surf[m].y, s.y, "level", RANK.pier)
	for c in comings():
		_lane_in(c)
	for li in lines.size():
		_ends(li)
	for n in _by:
		var G: Array = _by[n]
		G.sort_custom(func(x, y): return x.rank < y.rank)
		for i in G.size():                                     # those that lie over each other, or nearly, are one
			for j in i:
				if _mouth(G[j], G[i].posts[0], 0.6) or _mouth(G[j], G[i].posts[1], 0.6) or _mouth(G[i], G[j].posts[0], 0.6) or _mouth(G[i], G[j].posts[1], 0.6):
					var was: int = G[i].group
					for g in G:
						if g.group == was:
							g.group = G[j].group


func _ends(li: int) -> void:
	for at_end in [false, true]:
		var J := lane_under(li, at_end)
		if not J.is_empty() and not (li < int(J[0]) and _end_to_end(li, J)):
			_side_lane(li, at_end, J[0], J[1])
		elif J.is_empty() and not _joined_end(li, at_end):
			_beside_end(li, at_end)


func _open(a: int, b: int, at_: Vector2, way: Vector2, p: Vector2, q: Vector2, ya: float, yb: float, how: String, rank: int, slant := 90.0) -> Dictionary:
	var g := {"a": a, "b": b, "at": at_, "way": way, "posts": [p, q], "ya": [ya, ya], "yb": [yb, yb], "how": how, "rank": rank, "slant": slant, "group": _openings.size()}
	_openings.append(g)
	_by.get_or_add(a, []).append(g)
	_by.get_or_add(b, []).append(g)
	return g


## Where the side of a flight that goes through p, along `out`, crosses an edge: a flight set aslant to it, or at a bend of it, begins further back on one side than on the other.
static func on_ring(ring: PackedVector2Array, p: Vector2, out: Vector2) -> Vector2:
	var best := Vector2.INF
	for k in ring.size():
		var x = Geometry2D.segment_intersects_segment(p + out * 1.2, p - out * 1.2, ring[k], ring[(k + 1) % ring.size()])
		if x != null and (x as Vector2).distance_to(p) < best.distance_to(p):
			best = x
	return best if best != Vector2.INF else _near(ring, p)


## Where line `side` (from outside inwards) crosses a border, or the border's spot nearest to `else_`.
static func _hit(side: PackedVector2Array, border: PackedVector2Array, closed: bool, else_: Vector2) -> Vector2:
	for i in side.size() - 1:
		var best := Vector2.INF
		for k in border.size() if closed else border.size() - 1:
			var x = Geometry2D.segment_intersects_segment(side[i], side[i + 1], border[k], border[(k + 1) % border.size()])
			if x != null and (x as Vector2).distance_squared_to(side[i]) < best.distance_squared_to(side[i]):
				best = x
		if best != Vector2.INF:
			return best
	var near := else_
	var bd := INF
	for k in border.size() if closed else border.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(else_, border[k], border[(k + 1) % border.size()])
		if q.distance_to(else_) < bd:
			bd = q.distance_to(else_)
			near = q
	return near


## A lane's middle and its two sides, from 3 m before its point i to 3 m past it, seen towards where it comes in; one that ends is drawn on.
func _tracks(li: int, i: int, go: int) -> Array:
	var L: Dictionary = lines[li]
	var pts: PackedVector2Array = L.pts
	var out := [PackedVector2Array(), PackedVector2Array(), PackedVector2Array()]
	for k in range(6, -7, -1):
		var j := i + go * k
		if L.closed:
			j = posmod(j, pts.size() - 1)
		if j < 0 or j >= pts.size():
			continue
		for t in 3:
			out[t].append(pts[j] + (L.nrm[j] as Vector2) * f.plots.half_w * [0.0, 1.0, -1.0][t])
	for t in 3:
		var P: PackedVector2Array = out[t]
		if P.size() > 1:
			P.append(P[-1] + P[-2].direction_to(P[-1]) * 2.5)
		out[t] = P
	return out


func _lane_in(c: Dictionary) -> void:
	var S: Dictionary = surf[c.on]
	var pts: PackedVector2Array = lines[c.li].pts
	var T := _tracks(c.li, c.i, c.go)
	if (T[0] as PackedVector2Array).size() < 3:
		return
	var mid := _hit(T[0], S.ring, true, pts[c.i])
	var n := number(c.li)
	var in_ := (T[0][-1] - T[0][maxi(0, T[0].size() - 4)] as Vector2).normalized()
	for k in T[0].size() - 1:
		if Geometry2D.get_closest_point_to_segment(mid, T[0][k], T[0][k + 1]).distance_to(mid) < 0.05:
			in_ = (T[0][k + 1] - T[0][k] as Vector2).normalized()
			break
	var way := _out_at(S.ring, mid)
	var slant := rad_to_deg(asin(clampf(absf(in_.dot(way)), 0.0, 1.0)))
	var wide := f.plots.half_w * 2.0 / maxf(sin(deg_to_rad(slant)), 0.05)
	var most := float(cfg.opening_most)
	var along := way.orthogonal()
	var posts := []
	for t in [1, 2]:
		var sd := 1.0 if (T[t][0] - T[0][0] as Vector2).dot(along) > 0.0 else -1.0
		var q := _hit(T[t], S.ring, true, mid + along * sd * minf(wide, most) * 0.5)
		if q.distance_to(mid) > most * 0.5 + 0.02:
			q = _near(S.ring, mid + (q - mid).normalized() * most * 0.5)
		posts.append(q)
	var y := y_of(n, pts[c.i], mini(c.i, pts.size() - 2))
	var how := "level" if absf(y - float(S.y)) <= float(cfg.level) + 0.02 else "wall"
	var g := _open(c.on, n, mid, way, posts[0], posts[1], S.y, y, how, RANK[S.k], slant)
	g["li"] = c.li
	g["i"] = c.i
	g["go"] = c.go
	for F in _flights:                                         # with steps or a ramp in it, it opens only as wide as those are
		if not F.has("li") and (F.of is Vector2) and F.of == S.id and _mouth(g, F.top, 0.9):
			g.how = "wall"
			g["flight"] = F.n


func _side_lane(li: int, at_end: bool, lj: int, k: int) -> void:
	var pts: PackedVector2Array = lines[li].pts
	var M: Dictionary = lines[lj]
	var i := pts.size() - 1 if at_end else 0
	var go := -1 if at_end else 1
	var from := pts[clampi(i + go * 6, 0, pts.size() - 1)]
	var sd := 1.0 if (from - (M.pts[k] as Vector2)).dot(M.nrm[k]) > 0.0 else -1.0
	var border := PackedVector2Array()
	var n: int = M.pts.size()
	for q in range(k - 12, k + 13):
		var j := posmod(q, n - 1) if M.closed else q
		if j >= 0 and j < n:
			border.append((M.pts[j] as Vector2) + (M.nrm[j] as Vector2) * sd * f.plots.half_w)
	if border.size() < 2:
		return
	var T := _tracks(li, i, go)
	var mid := _hit(T[0], border, false, pts[i])
	var way: Vector2 = (M.nrm[k] as Vector2) * sd
	var a := _hit(T[1], border, false, mid + (T[1][0] - T[0][0]))
	var b := _hit(T[2], border, false, mid + (T[2][0] - T[0][0]))
	var most := float(cfg.opening_most)
	for q in [a, b]:
		if (q as Vector2).distance_to(mid) > most * 0.5:
			var r := _hit(PackedVector2Array(), border, false, mid + (q - mid).normalized() * most * 0.5)
			if q == a:
				a = r
			else:
				b = r
	var slant := rad_to_deg(asin(clampf(absf((T[0][-1] - T[0][-2] as Vector2).normalized().dot(way)), 0.0, 1.0)))
	var g := _open(number(lj), number(li), mid, way, a, b, 0.0, 0.0, "level", RANK.lane + (0 if lj < li else 1), slant)
	for t in 2:
		g.ya[t] = y_of(number(lj), g.posts[t])
		g.yb[t] = y_of(number(li), g.posts[t])
	if absf(float(g.ya[0]) - float(g.yb[0])) > float(cfg.level) or absf(float(g.ya[1]) - float(g.yb[1])) > float(cfg.level):
		g.how = "wall"
	g["li"] = li
	g["i"] = i
	g["go"] = go


## The way out of a ring at a spot of it.
static func _out_at(ring: PackedVector2Array, p: Vector2) -> Vector2:
	var best := Vector2.RIGHT
	var bd := INF
	for k in ring.size():
		var a := ring[k]
		var b := ring[(k + 1) % ring.size()]
		var d := Geometry2D.get_closest_point_to_segment(p, a, b).distance_squared_to(p)
		if d < bd and a.distance_squared_to(b) > 0.0001:
			bd = d
			var t := (b - a).normalized()
			best = Vector2(t.y, -t.x)
	return best


## Does p lie in this opening's mouth: between its corners, and within `off` of the line between them (more where the edge bends)?
static func _mouth(g: Dictionary, p: Vector2, off := 0.5) -> bool:
	var a: Vector2 = g.posts[0]
	var ab: Vector2 = (g.posts[1] as Vector2) - a
	var long := ab.length()
	if long < 0.05:
		return false
	var t := ab / long
	var u := (p - a).dot(t)
	return u > -0.01 and u < long + 0.01 and absf((p - a).dot(t.orthogonal())) < off + absf(((g.at as Vector2) - a).dot(t.orthogonal()))


## The corner blocks of an edge's openings: [[spot, height, the way along the edge away from the opening, the way out], ...]: the two outermost corners of each, and two that nearly touch are one.
func blocks(n: int) -> Array:
	_find()
	var groups := {}
	for g in _by.get(n, []):
		if g.a == n and surf[n].k != "lane" and g.how != "wall" and surf[g.b].k != "pier":
			groups.get_or_add(g.group, []).append(g)
	var out := []
	for k in groups:
		var ps := []
		for g in groups[k]:
			for t in 2:
				ps.append([g.posts[t], maxf(g.ya[t], g.yb[t])])
		var far := [ps[0], ps[1]]
		for x in ps:
			for y in ps:
				if (x[0] as Vector2).distance_to(y[0]) > (far[0][0] as Vector2).distance_to(far[1][0]):
					far = [x, y]
		for x in far:
			var was: Array = out.filter(func(o): return (o[0] as Vector2).distance_to(x[0]) < float(cfg.post_near))
			if was.is_empty():
				var y: Array = far[1] if x == far[0] else far[0]
				out.append([x[0], x[1], ((x[0] as Vector2) - (y[0] as Vector2)).normalized(), _out_at(surf[n].ring, x[0])])
			else:
				was[0][1] = maxf(was[0][1], x[1])
	return out.filter(func(o: Array) -> bool:                # (one past which the edge is open too would stand by itself in the middle of the paving)
		for far: float in [-0.7, -0.35, 0.35, 0.7]:
			var q := _along(surf[n].ring, o[0], far)
			if code_at(n, q, _out_at(surf[n].ring, q))[0] != OPEN:
				return true
		return false)


## Does surface o build the wall towards surface n beside spot p? (Where one lies higher, it holds the drop; but at the end of a lane, or on a bit too short, it has none: then the lower one must.)
func held(o: int, n: int, p: Vector2) -> bool:
	for E: Array in edges(o):
		var line: PackedVector2Array = E[0]
		var codes: PackedInt32Array = E[1]
		for i in codes.size():
			if codes[i] != MINE or E[2][i] != n:
				continue
			var a := line[i]
			var b := line[(i + 1) % line.size()]
			var q := Geometry2D.get_closest_point_to_segment(p, a, b)
			if q.distance_to(p) < (0.4 if minf(q.distance_to(a), q.distance_to(b)) > 0.001 else 0.12):
				var c := (a + b) * 0.5
				if surf[o].k != "lane" or not hidden(int(surf[o].li), c, y_of(o, c)):      # (nor where its floor is left out)
					return true
	return false


## The spot so many metres further along a ring from its spot p (less than 0: the other way).
static func _along(ring: PackedVector2Array, p: Vector2, far: float) -> Vector2:
	var n := ring.size()
	var k := 0
	for i in n:
		if Geometry2D.get_closest_point_to_segment(p, ring[i], ring[(i + 1) % n]).distance_squared_to(p) < Geometry2D.get_closest_point_to_segment(p, ring[k], ring[(k + 1) % n]).distance_squared_to(p):
			k = i
	var go := 1 if far > 0.0 else -1
	var left := absf(far)
	var j := (k + 1) % n if go > 0 else k
	for turn in n:
		var d := p.distance_to(ring[j])
		if d >= left:
			return p.move_toward(ring[j], left)
		left -= d
		p = ring[j]
		j = posmod(j + go, n)
	return p


## ---- what takes the place of a lane's floor

## A lane's floor is not laid where one of these lies: a piazza or quay at its height or over it, a flight of steps or a ramp that comes down over it, and the lane it ends on:
## [[outline, its box, the surface (-1: a lane), its flight or {}, a paving: unless the lane lies this much over it], ...]
var _covers := {}
func covers(li: int) -> Array:
	if _covers.has(li):
		return _covers[li]
	_find()
	var out := []
	var pts: PackedVector2Array = lines[li].pts
	var box := Quay.box_of(pts).grow(f.plots.half_w + 1.0)
	for n in surf.size():
		if surf[n].has("firm") and box.intersects(surf[n].box):
			out.append([surf[n].poly, surf[n].box, n, {}, 0.012 if f.lane_slid.has(li) else float(cfg.over)])
	for F in _flights:
		if not F.has("li") and F.kind != "way" and box.intersects(surf[F.n].box):
			out.append([surf[F.n].poly, surf[F.n].box, F.n, F])
	for at_end: bool in [false, true]:
		var J := lane_under(li, at_end)
		if J.is_empty() or li < int(J[0]) and _end_to_end(li, J):    # (two that end on each other: the older one keeps its floor)
			continue
		var M: Dictionary = lines[J[0]]
		var n: int = M.pts.size()
		var one := PackedVector2Array()
		var two := PackedVector2Array()
		for q in range(int(J[1]) - 8, int(J[1]) + 9):
			var j := posmod(q, n - 1) if M.closed else q
			if j >= 0 and j < n:
				one.append((M.pts[j] as Vector2) + (M.nrm[j] as Vector2) * f.plots.half_w)
				two.append((M.pts[j] as Vector2) - (M.nrm[j] as Vector2) * f.plots.half_w)
		two.reverse()
		one.append_array(two)
		if one.size() > 3:
			out.append([one, Quay.box_of(one), -1, {}, 0.0, int(J[0]), li])
	out.append_array(steps_under(li))
	_covers[li] = out
	return out


## O1 (28 Dec 2026, KA3 try 2): where three lanes meet, the one that ends there knew only the nearest of the others. Another one's steps going down from the same spot lay
## under its floor: a thin sheet of paving over the top of the flight. Here: the steps of every other lane that lie under this one's end, piece by piece, as covers() has them:
## [outline, its box, that lane's surface, {"steps": its number, "seg": the piece, "y": how high the step lies}].
var _under := {}
func steps_under(li: int) -> Array:
	if _under.has(li):
		return _under[li]
	var out := []
	_under[li] = out
	var pts: PackedVector2Array = lines[li].pts
	if lines[li].closed or pts.size() < 3 or li >= _ys().size():
		return out
	_find()
	var hw := f.plots.half_w
	var seen := {}
	for F in _flights:
		if not F.has("li") or int(F.li) == li:
			continue
		var M: PackedVector2Array = lines[F.li].pts
		var nn: PackedVector2Array = lines[F.li].nrm
		for e: Vector2 in [pts[0], pts[-1]]:
			if Geometry2D.get_closest_point_to_segment(e, F.top, (F.top as Vector2) + (F.way as Vector2) * float(F.long)).distance_to(e) > hw * 2.0 + 0.5 or not _passes(F.li, e):
				continue
			for i in range(int(F.from), int(F.to)):
				if seen.has([F.li, i]) or ((M[i] + M[i + 1]) * 0.5).distance_to(e) > hw * 2.0 + 0.5:
					continue
				seen[[F.li, i]] = true
				var w := [0.0, 0.0]                                 # (their stones end ragged, a little short of the lane's edge: this one's floor comes up to them; where it ends there itself no strip of it is left)
				for q in 2:
					var by: Vector2 = (M[i] + M[i + 1]) * 0.5 + (nn[i] + nn[i + 1]) * 0.5 * (hw + 0.3) * (1.0 if q == 0 else -1.0)
					w[q] = hw - 0.15 if _own(number(li), by) and not _past_end(li, pts, by) else hw + 0.35
				var one := PackedVector2Array([M[i] + nn[i] * w[0], M[i + 1] + nn[i + 1] * w[0], M[i + 1] - nn[i + 1] * w[1], M[i] - nn[i] * w[1]])
				out.append([one, Quay.box_of(one), number(F.li), {"steps": int(F.li), "seg": i, "y": (float(_ys()[F.li][i]) + float(_ys()[F.li][i + 1])) * 0.5}])
	return out


## Does lane li come by at p, the end of another one?
func _passes(li: int, p: Vector2) -> bool:
	var q: PackedVector2Array = lines[li].pts
	for x in q:
		if x.distance_squared_to(p) < 2.56:
			return true
	return false


## Is lane li steps at p?
func _stepped_at(li: int, p: Vector2) -> bool:
	var pts: PackedVector2Array = lines[li].pts
	var i := _piece(pts, p)
	return not bool(lines[li].get("cart", false)) and absf(_ys()[li][i + 1] - _ys()[li][i]) > PlotField.STEP_GRADE * pts[i].distance_to(pts[i + 1]) and not f.ramps().is_ramp(li, i)


## O1: the sides on which a lane's floor ends beside such steps: [[the line along the steps' side, how high this floor lies there, how high the steps, which way (+1, -1) the steps lie: as
## StoneWall.wall wants its face], ...]. That is where this lane needs a wall of its own.
func over_steps(li: int) -> Array:
	var out := []
	var by := {}
	for c: Array in steps_under(li):
		by.get_or_add(int(c[3].steps), []).append(int(c[3].seg))
	var hw := f.plots.half_w
	for lj: int in by:
		var M: Dictionary = lines[lj]
		var segs: Array = by[lj]
		segs.sort()
		for sd: float in [1.0, -1.0]:
			var run := [PackedVector2Array(), PackedFloat32Array(), PackedFloat32Array()]
			var was := -2
			for i: int in segs + [-9]:
				for k in (4 if i >= 0 else 1):
					var ok := i >= 0 and (i == was or i == was + 1)
					var p := Vector2.ZERO
					var y := 0.0
					var low := 0.0
					if i >= 0:
						var u := (k + 0.5) / 4.0
						var n: Vector2 = ((M.nrm[i] as Vector2).lerp(M.nrm[i + 1], u)).normalized() * sd
						p = (M.pts[i] as Vector2).lerp(M.pts[i + 1], u) + n * hw
						y = y_of(number(li), p)
						low = (float(_ys()[lj][i]) + float(_ys()[lj][i + 1])) * 0.5
						ok = ok or run[0].is_empty()
						ok = ok and _own(number(li), p + n * 0.12) and not _past_end(li, lines[li].pts, p + n * 0.12) and y - low > float(cfg.over_least) and y - low < 3.0 and not hidden(li, p + n * 0.12, y)
					if ok:
						run[0].append(p)
						run[1].append(y)
						run[2].append(low)
						was = i
					elif not run[0].is_empty():
						if (run[0] as PackedVector2Array).size() > 2:
							var a: Vector2 = run[0][0]
							var b: Vector2 = run[0][-1]
							var out_: Vector2 = -(M.nrm[mini(was, M.nrm.size() - 1)] as Vector2) * sd
							out.append(run + [1.0 if Vector2(b.y - a.y, a.x - b.x).dot(out_) > 0.0 else -1.0])
						run = [PackedVector2Array(), PackedFloat32Array(), PackedFloat32Array()]
						was = -2
	return out


## Two lanes that end on each other: a bend, not a junction. J = what lies under one's end (lane_under).
func _end_to_end(li: int, J: Array) -> bool:
	return [false, true].any(func(e: bool) -> bool:
		var K := lane_under(J[0], e)
		return not K.is_empty() and int(K[0]) == li)


## Is a lane's floor at height y left out at p because of this cover?
func hides(c: Array, p: Vector2, y: float) -> bool:
	if not (c[1] as Rect2).has_point(p) or not Geometry2D.is_point_in_polygon(p, c[0]):
		return false
	return _over(c, p, y)


func _over(c: Array, p: Vector2, y: float) -> bool:
	if c[2] < 0:                                               # (O1: but not a lane's steps where the other one's floor makes room for them)
		return c.size() < 7 or not steps_under(c[5]).any(func(e: Array) -> bool:
			return int(e[3].steps) == int(c[6]) and (e[1] as Rect2).has_point(p) and Geometry2D.is_point_in_polygon(p, e[0]) and not _stepped_at(c[5], p) and _over(e, p, y_of(number(c[5]), p)))
	if (c[3] as Dictionary).has("steps"):
		return y > float(c[3].y) + 0.02 and y < float(c[3].y) + 3.0
	if (c[3] as Dictionary).is_empty():
		return y < lane_y(c[2]) + float(c[4])
	return y < y_of(c[2], p) + 0.03


func hidden(li: int, p: Vector2, y: float) -> bool:
	return covers(li).any(func(c): return hides(c, p, y))


## The three-cornered piece between a lane's last point and the edge it is joined to, where it ends just before that: {"on", "a", "b" (its own corners, a = where its normals
## point to), "pa", "pb" (the opening's), "y" (its height there), "y1"}, or {}.
func tail(li: int, at_end: bool) -> Dictionary:
	_find()
	var pts: PackedVector2Array = lines[li].pts
	var i := pts.size() - 1 if at_end else 0
	var J := lane_under(li, at_end)
	if not J.is_empty():
		return _bend(li, i, J) if _end_to_end(li, J) else {}
	if inside(li)[i] >= 0:
		return {}
	for g in _by.get(number(li), []):
		if g.b == number(li) and g.has("i") and int(g.i) == i and int(g.go) == (-1 if at_end else 1) and surf[g.a].has("firm") and g.how == "level":
			var nn: Vector2 = lines[li].nrm[i] * f.plots.half_w
			var pa: Vector2 = g.posts[0]
			var pb: Vector2 = g.posts[1]
			if (pa - pb).dot(nn) < 0.0:
				pa = g.posts[1]
				pb = g.posts[0]
			var y: float = _ys()[li][i]
			return {"on": g.a, "a": pts[i] + nn, "b": pts[i] - nn, "pa": pa, "pb": pb, "y": y, "y1": lane_y(g.a), "way": g.way}
	return {}


## Where two lanes meet end to end: the corner outside the bend: both go on to where their outer sides cross.
func _bend(li: int, i: int, J: Array) -> Dictionary:
	var L: Dictionary = lines[li]
	var M: Dictionary = lines[J[0]]
	var hw := f.plots.half_w
	var c: Vector2 = L.pts[i]
	var out: Vector2 = (c - (L.pts[1 if i == 0 else i - 1] as Vector2)).normalized()      # on past its end
	var j: int = 0 if (M.pts[0] as Vector2).distance_to(c) < (M.pts[-1] as Vector2).distance_to(c) else M.pts.size() - 1
	var out2: Vector2 = ((M.pts[j] as Vector2) - (M.pts[1 if j == 0 else j - 1] as Vector2)).normalized()
	if absf(out.cross(out2)) < 0.12:
		return {}
	var side: Vector2 = (L.nrm[i] as Vector2) * hw * (1.0 if (L.nrm[i] as Vector2).dot(out2) > 0.0 else -1.0)      # (the other one goes away against out2: the outside is on out2's side)
	var side2: Vector2 = (M.nrm[j] as Vector2) * hw * (1.0 if (M.nrm[j] as Vector2).dot(out) > 0.0 else -1.0)
	var x = Geometry2D.line_intersects_line(c + side, out, (M.pts[j] as Vector2) + side2, out2)
	if x == null or (x as Vector2).distance_to(c) > hw * 1.8:
		x = c + (side + side2).normalized() * hw
	var a := side.dot(L.nrm[i]) > 0.0
	var y: float = _ys()[li][i]
	return {"bend": true, "a": c + side if a else c, "b": c if a else c + side, "pa": x if a else c, "pb": c if a else x, "y": y, "y1": y, "way": -out}


## O1: two lanes that meet end to end nearly in line have no corner piece (above), but their ends stand a few degrees apart: a crack in the paving, a hand wide at the edge.
## The four corners that close it (the first of the two lanes draws it), or nothing.
func crack(li: int, at_end: bool) -> PackedVector2Array:
	var J := lane_under(li, at_end)
	if J.is_empty() or int(J[0]) < li or not _end_to_end(li, J):
		return PackedVector2Array()
	var L: Dictionary = lines[li]
	var M: Dictionary = lines[J[0]]
	var i: int = L.pts.size() - 1 if at_end else 0
	var c: Vector2 = L.pts[i]
	var j: int = 0 if (M.pts[0] as Vector2).distance_to(c) < (M.pts[-1] as Vector2).distance_to(c) else M.pts.size() - 1
	var out: Vector2 = (c - (L.pts[1 if i == 0 else i - 1] as Vector2)).normalized()
	var out2: Vector2 = ((M.pts[j] as Vector2) - (M.pts[1 if j == 0 else j - 1] as Vector2)).normalized()
	if out.dot(out2) > -0.9 or absf(_ys()[li][i] - _ys()[J[0]][j]) > 0.03:
		return PackedVector2Array()
	var hw := f.plots.half_w
	for sg: float in [1.0, -1.0]:
		var a: Vector2 = c + (L.nrm[i] as Vector2) * hw * sg
		var b: Vector2 = (M.pts[j] as Vector2) + (M.nrm[j] as Vector2) * hw * (sg if (M.nrm[j] as Vector2).dot(L.nrm[i]) > 0.0 else -sg)
		if (b - a).dot(out) > 0.01:
			return PackedVector2Array([c - (a - c) * 0.6 - out * 0.05, a - out * 0.05, b - out2 * 0.05, (M.pts[j] as Vector2) * 1.6 - b * 0.6 - out2 * 0.05])      # (from past the middle on: their last points are not quite one)
	return PackedVector2Array()


func _joined_end(li: int, at_end: bool) -> bool:
	var pts: PackedVector2Array = lines[li].pts
	var i := pts.size() - 1 if at_end else 0
	return lines[li].closed or inside(li)[i] >= 0 or _comings.any(func(c): return int(c.li) == li and int(c.i) == i and int(c.go) == (-1 if at_end else 1))


## A lane that ends beside a piazza or quay without heading for it (photo 15): from its open corner slantwise to the edge there is ground nobody uses. It is joined
## to the edge there if both lie at one height and no house or plot is in the way.
func _beside_end(li: int, at_end: bool) -> void:
	var L: Dictionary = lines[li]
	var pts: PackedVector2Array = L.pts
	if pts.size() < 3:
		return
	var i := pts.size() - 1 if at_end else 0
	var hw := f.plots.half_w
	var out := (pts[i] - pts[i - 1 if at_end else 1]).normalized()
	var y: float = _ys()[li][i] if li < _ys().size() else INF
	for m in surf.size():
		var S: Dictionary = surf[m]
		if not S.has("firm") or not (S.box as Rect2).grow(hw + 0.3).has_point(pts[i]) or absf(y - lane_y(m)) > float(cfg.beside_level) or _off(S.ring, pts[i]) > hw + 0.3:
			continue
		var near := _near(S.ring, pts[i])
		var sd := 1.0 if (near - pts[i]).dot(L.nrm[i]) > 0.0 else -1.0
		var shut: Vector2 = pts[i] + (L.nrm[i] as Vector2) * hw * sd       # the corner on the edge's side, and the open one
		var open: Vector2 = pts[i] - (L.nrm[i] as Vector2) * hw * sd
		var p := _near(S.ring, shut)
		if not Geometry2D.is_point_in_polygon(shut, S.poly) and p.distance_to(shut) > 0.6:
			continue
		var q := Vector2.INF
		for by: float in [15.0, 30.0, 45.0, 60.0, 75.0]:             # as far on as the edge can be reached
			var to := out.rotated(deg_to_rad(by) * (1.0 if out.rotated(0.1).dot(L.nrm[i]) * sd > out.dot(L.nrm[i]) * sd else -1.0))
			for k in (S.ring as PackedVector2Array).size():
				var x = Geometry2D.segment_intersects_segment(open, open + to * float(cfg.beside), S.ring[k], S.ring[(k + 1) % (S.ring as PackedVector2Array).size()])
				if x != null and (q == Vector2.INF or (x as Vector2).distance_to(open) < q.distance_to(open)):
					q = x
			if q != Vector2.INF:
				break
		if q == Vector2.INF:
			continue
		var piece := PackedVector2Array([open, shut, p, q])
		if f.plots.houses.any(func(h): return (h.m as Vector2).distance_squared_to(open) < 900.0 and not Geometry2D.intersect_polygons(PackedVector2Array([open, pts[i], q]), PackedVector2Array(h.poly)).is_empty()):
			continue
		var g := _open(m, number(li), (p + q) * 0.5, _out_at(S.ring, (p + q) * 0.5), q, p, S.y, y, "level", RANK[S.k])
		g["li"] = li
		g["i"] = i
		g["go"] = -1 if at_end else 1
		return


## ---- the edges

## Which way is straight off the edge of a surface near p. o = [the surface, its piece] as at() gives it.
func _way_off(o: Array, p: Vector2) -> Vector2:
	if surf[o[0]].k == "lane":
		return lines[surf[o[0]].li].nrm[o[1]]
	return _out_at(surf[o[0]].ring, _near(surf[o[0]].ring, p))


## What the edge of surface n does at p, a spot of it (out = the way out there; y = its height there, NAN: ask): [code, the other surface or -1].
func code_at(n: int, p: Vector2, out: Vector2, y := NAN) -> Array:
	_find()
	for g in _by.get(n, []):
		if g.how != "wall" and _mouth(g, p, 0.12 if g.b == n and surf[n].k == "lane" and absf((g.way as Vector2).dot(out)) < 0.6 else 0.5):
			return [HEAD if g.how == "steps" else OPEN, g.b if g.a == n else g.a]
	var h := at(p + out * float(cfg.look), n)
	if h.is_empty():
		var s: Dictionary = surf[n]
		if s.k == "piazza" and s.s.has("pad_y"):
			var fs: Array = f.pad_fronts(s.s)
			if not fs.is_empty() and PadFronts.which(fs, (p - (s.id as Vector2)).angle()) >= 0:
				return [HOUSE, -1]
		if s.k == "lane" or s.has("firm"):                      # a sliver of earth or water between a lane and the edge of a piazza or quay, or between two of those, at one height: no wall on either side of it, the paving reaches across
			for far: float in [0.35, 0.6, float(cfg.sliver)]:
				var o := at(p + out * far, n)
				if o.is_empty():
					continue
				if (surf[o[0]].k == "lane" or surf[o[0]].has("firm")) and (surf[o[0]].k != "lane" or s.k != "lane") and absf(y_of(o[0], p + out * far, o[1]) - (y_of(n, p) if is_nan(y) else y)) <= float(cfg.flush) and absf(_way_off(o, p + out * far).dot(out)) > 0.94:
					return [OPEN, o[0]]
				break
		return [EARTH, -1]
	if surf[h[0]].has("firm") != surf[n].has("firm") and at(p + out * 0.07, n).is_empty() and absf(_way_off(h, p + out * float(cfg.look)).dot(out)) < 0.9:
		return [EARTH, -1]                                      # (the last bit before the two edges meet slantwise: its wall goes on right to the corner)
	var dh := y_of(h[0], p + out * float(cfg.look), h[1]) - (y_of(n, p) if is_nan(y) else y)
	if absf(dh) <= float(cfg.flush):
		return [OPEN, h[0]]
	return [MINE if dh < 0.0 else THEIRS, h[0]]


## The caller's own line along the edge of surface n, with a point put in wherever something else begins, and one code for each piece:
## [the line, the codes, the other surfaces]. closed = a ring. ys = its height at each point, if it knows them.
func cut(n: int, line: PackedVector2Array, closed := false, ys := PackedFloat32Array()) -> Array:
	_find()
	var pts := PackedVector2Array()
	var codes := PackedInt32Array()
	var others := PackedInt32Array()
	var count := line.size() if closed else line.size() - 1
	if count < 1:
		return [line, codes, others]
	var turn := 1.0                                            # which side is out
	var votes := 0
	for k in mini(count, 7):
		var i := k * count / mini(count, 7)
		var a := line[i]
		var b := line[(i + 1) % line.size()]
		if a.distance_squared_to(b) < 0.0001:
			continue
		var t := (b - a).normalized()
		var o := Vector2(t.y, -t.x)
		votes += int(_own(n, (a + b) * 0.5 - o * 0.2)) - int(_own(n, (a + b) * 0.5 + o * 0.2))
	if votes < 0:
		turn = -1.0
	for i in count:
		var a := line[i]
		var b := line[(i + 1) % line.size()]
		var long := a.distance_to(b)
		var t := (b - a) / maxf(long, 0.0001)
		var o := Vector2(t.y, -t.x) * turn
		var look := func(u: float) -> Array:
			var y := lerpf(ys[i], ys[(i + 1) % line.size()], u) if ys.size() == line.size() else NAN
			return code_at(n, a + t * long * u, o, y)
		var m := maxi(1, ceili(long / float(cfg.sample)))
		var was: Array = look.call(0.5 / m)
		_piece_on(pts, codes, others, a, was)
		for k in range(1, m):
			var now: Array = look.call((k + 0.5) / m)
			if now != was:
				var lo := (k - 0.5) / m
				var hi := (k + 0.5) / m
				while (hi - lo) * long > 0.02:
					var u := (lo + hi) * 0.5
					if look.call(u) == was:
						lo = u
					else:
						hi = u
				was = now
				_piece_on(pts, codes, others, a + t * long * hi, was)
	if not closed:
		pts.append(line[-1])
	var at_corner := [pts, codes, others]
	_corners(n, at_corner, closed, turn)
	_scraps(at_corner, closed)
	return at_corner


static func _piece_on(pts: PackedVector2Array, codes: PackedInt32Array, others: PackedInt32Array, p: Vector2, c: Array) -> void:
	pts.append(p)
	codes.append(c[0])
	others.append(c[1])


## Where one piece ends and another code begins at a point of the caller's line, the change itself lies up to half a look before or after it.
func _corners(n: int, R: Array, closed: bool, turn: float) -> void:
	var pts: PackedVector2Array = R[0]
	var codes: PackedInt32Array = R[1]
	var others: PackedInt32Array = R[2]
	var i := 0 if closed else 1
	while i < codes.size():
		var h := posmod(i - 1, codes.size())
		if codes[h] == codes[i] and others[h] == others[i]:
			i += 1
			continue
		var p := pts[i]
		var moved := false
		for e: Array in [[h, pts[h], codes[i], others[i]], [i, pts[(i + 1) % pts.size()], codes[h], others[h]]]:
			var q: Vector2 = e[1]
			var long := p.distance_to(q)
			if long < 0.04:
				continue
			var t := (p - q).normalized() if e[0] == h else (q - p).normalized()
			var o := Vector2(t.y, -t.x) * turn
			var near := code_at(n, p.move_toward(q, 0.015), o)
			if near[0] != e[2] or near[1] != e[3]:
				continue
			var lo := 0.015
			var hi := minf(long * 0.5, float(cfg.sample) * 0.5)
			while hi - lo > 0.02:
				var u := (lo + hi) * 0.5
				var c := code_at(n, p.move_toward(q, u), o)
				if c[0] == e[2] and c[1] == e[3]:
					lo = u
				else:
					hi = u
			var x := p.move_toward(q, hi)
			if hi < 0.04:
				break
			if e[0] == h:                                          # it begins before this point
				pts.insert(h + 1, x)
				codes.insert(h + 1, e[2])
				others.insert(h + 1, e[3])
			else:                                                   # it goes on past it
				pts.insert(i + 1, x)
				codes.insert(i + 1, codes[i])
				others.insert(i + 1, others[i])
				codes[i] = e[2]
				others[i] = e[3]
			moved = true
			break
		i += 2 if moved else 1
	R[0] = pts
	R[1] = codes
	R[2] = others


## A bit shorter than `scrap` between two that are alike counts as they do; and one shorter than `flat_scrap` beside an opening to the same floor, where that lies a little higher or lower, is
## part of the opening (the paving runs out in a slope there: MeetStone.seam).
func _scraps(R: Array, closed: bool) -> void:
	var pts: PackedVector2Array = R[0]
	var codes: PackedInt32Array = R[1]
	var n := codes.size()
	var i := 0
	while i < n:
		var to := i
		var long := 0.0
		while to < n and codes[to] == codes[i]:
			long += pts[to].distance_to(pts[(to + 1) % pts.size()])
			to += 1
		var a := i - 1 if i > 0 else (n - 1 if closed else -1)
		var b := to if to < n else (0 if closed else -1)
		if long < float(cfg.scrap if codes[i] != EARTH else cfg.shut) and a >= 0 and b >= 0 and codes[a] == codes[b] and codes[a] != codes[i]:
			for k in range(i, to):
				codes[k] = codes[a]
				R[2][k] = R[2][a]
		elif (codes[i] == MINE or codes[i] == THEIRS) and long < float(cfg.flat_scrap):
			for x: int in [a, b]:
				if x >= 0 and codes[x] == OPEN and R[2][x] == R[2][i]:
					for k in range(i, to):
						codes[k] = OPEN
					break
		i = to
	R[1] = codes


func _own(n: int, p: Vector2) -> bool:
	var s: Dictionary = surf[n]
	if s.k != "lane":
		return Geometry2D.is_point_in_polygon(p, s.poly)
	var pts: PackedVector2Array = lines[s.li].pts
	for e: Array in _grid.get(Vector2i(floori(p.x / SQUARE), floori(p.y / SQUARE)), []):
		if e[0] == n and Geometry2D.get_closest_point_to_segment(p, pts[e[1]], pts[e[1] + 1]).distance_to(p) < f.plots.half_w:
			return true
	return false


## The edges of surface n, each as cut() gives them: a lane has [side the normals point to, other side, first end, last end], all others one ring.
func edges(n: int) -> Array:
	if not _edges.has(n):
		_find()
		var by := _beside(n)                                      # (worked out once for as long as nothing on it or beside it changes, from one record to the next)
		var key: int = by[0]
		var kept = f.edge_memo[0].get(key, f.edge_memo[1].get(key))
		if kept != null:
			f.edge_memo[0][key] = kept
			_edges[n] = _numbered(kept, by[1], false)
			return _edges[n]
		var out := []
		var s: Dictionary = surf[n]
		if s.k == "lane":
			var L: Dictionary = lines[s.li]
			var hw := f.plots.half_w
			var count: int = L.pts.size()
			for sd: float in [1.0, -1.0]:
				var one := PackedVector2Array()
				for i in count:
					one.append((L.pts[i] as Vector2) + (L.nrm[i] as Vector2) * hw * sd)
				out.append(cut(n, one))
			if not L.closed and count > 1:
				for i in [0, count - 1]:
					out.append(cut(n, PackedVector2Array([(L.pts[i] as Vector2) + (L.nrm[i] as Vector2) * hw, (L.pts[i] as Vector2) - (L.nrm[i] as Vector2) * hw])))
		else:
			out.append(cut(n, s.ring, true))
		_edges[n] = out
		f.edge_memo[0][key] = _numbered(out, by[1], true)
	return _edges[n]


## What the edges of surface n are worked out from, as one number, and the surfaces that lie near it or come in on it: [the number, theirs].
func _beside(n: int) -> Array:
	var box: Rect2 = _box(n).grow(1.5)
	var near := []
	for m in surf.size():
		if _box(m).intersects(box):
			near.append(m)
	var gates := []
	for g in _by.get(n, []):
		for m: int in [g.a, g.b]:
			if not near.has(m):
				near.append(m)
		gates.append([near.find(g.a), near.find(g.b), g.at, g.way, g.posts, g.how])
	return [hash([near.find(n), gates, near.map(_content), f.plots.half_w, cfg]), near]


var _boxes := {}
func _box(n: int) -> Rect2:
	if not _boxes.has(n):
		_boxes[n] = Quay.box_of(lines[surf[n].li].pts).grow(f.plots.half_w) if surf[n].k == "lane" else surf[n].box
	return _boxes[n]


var _contents := {}
func _content(n: int) -> int:
	if not _contents.has(n):
		var s: Dictionary = surf[n]
		if s.k == "lane":
			var L: Dictionary = lines[s.li]
			_contents[n] = hash([L.pts, L.nrm, L.closed, _ys()[s.li] if int(s.li) < _ys().size() else null, _tilt(s.li)])
		else:
			_contents[n] = hash([s.k, s.id, s.poly, s.y, s.get("y1"), s.get("top"), s.get("way"), s.get("long"), s.get("r"), f.pad_fronts(s.s) if s.k == "piazza" and s.s.has("pad_y") else null])
	return _contents[n]


## Edges with the others' numbers put as places in the list `near` (away), or back again.
static func _numbered(E: Array, near: Array, away: bool) -> Array:
	return E.map(func(e: Array) -> Array:
		var to := PackedInt32Array()
		for m: int in e[2]:
			to.append(-1 if m < 0 else (near.find(m) if away else near[m]))
		return [e[0], e[1], to])


## One number for everything beside surface n that its edge depends on: what is drawn along the edge is drawn again when it changes.
func edge_key(n: int) -> int:
	if n < 0:
		return 0
	if not _keys.has(n):
		var out := []
		for E in edges(n):
			out.append([E[0], E[1]])
			for i in E[1].size():                                  # (and how high the others lie, where their height counts)
				if E[2][i] >= 0 and (E[1][i] != OPEN or surf[n].k == "piazza"):
					out.append(snappedf(y_of(E[2][i], E[0][i]), 0.01))
		for g in _by.get(n, []):
			out.append([g.posts, g.ya, g.yb, g.how, g.group])
		_keys[n] = hash(out)
	return _keys[n]


## ---- the road tool

## A record with one more lane in it, the road that is being drawn (L as Plots._line() makes it): for its preview. It knows only what that lane does: comings_of(), lane_under(), and after
## opened() its openings. base = the record of the town as it stands. rims = piazzas whose edge the road will change: their spot -> [the drawn rim, their service as it will be, its flights' places].
static func trial(base, L: Dictionary, rims: Dictionary):
	var T = new(base.f, false)
	T.lines = base.lines + [L]
	T.surf = base.surf.duplicate()
	T._grid = base._grid
	T._of = base._of.duplicate()
	T._found = true
	T._flights = base.flights_of()
	for at_ in rims:
		var n: int = T._of.get(at_, -1)
		if n < 0:
			continue
		var S: Dictionary = T.surf[n].duplicate()
		S.poly = rims[at_][0]
		S.ring = QuayStone.outward(S.poly)
		S.box = Quay.box_of(S.poly)
		S.s = rims[at_][1]
		S["tops"] = rims[at_][2]
		T.surf[n] = S
		if not (base.surf[n].box as Rect2).encloses(S.box):      # (it reaches out into squares where it was not)
			T._grid = T._grid.duplicate()
			var b: Rect2 = S.box
			for ix in range(floori(b.position.x / SQUARE), floori(b.end.x / SQUARE) + 1):
				for iz in range(floori(b.position.y / SQUARE), floori(b.end.y / SQUARE) + 1):
					T._grid[Vector2i(ix, iz)] = [[n, -1]] + T._grid.get(Vector2i(ix, iz), [])
	var li: int = T.lines.size() - 1
	T._of[li] = T.surf.size()
	T.surf.append({"k": "lane", "id": li, "li": li})
	T._come_known = true
	T._comings = T.comings_of(li)
	return T


## (A trial.) The new lane's heights are known now: its openings.
func opened(ys: PackedFloat32Array, tilt: PackedFloat32Array) -> Array:
	var li := lines.size() - 1
	_heights = f.lane_ys + [ys]
	_tilts = f.lane_tilt.duplicate()
	if not tilt.is_empty():
		_tilts[li] = tilt
	for c in _comings:
		_lane_in(c)
	_ends(li)
	return _openings


## Where a road that is being drawn joins an edge when the pointer is at p: {"point", "of" (the surface's spot), "k" (piazza, quay), "way" (out), "y", "flight" (its number, if it is led to one), "site": still being laid}, or {}.
## from = the point before, or Vector2.INF. On a paving, however far in: where the line from there crosses its edge. Never on a quay's sea side. sites = quays that are still being laid: [[spot, outline, height], ...].
func catch(p: Vector2, from := Vector2.INF, sites := []) -> Dictionary:
	_find()
	var edges_ := []                                           # what has an edge near p, or has p on it
	for n in surf.size():
		if surf[n].has("firm") and (surf[n].box as Rect2).grow(float(cfg.catch)).has_point(p):
			edges_.append([surf[n].ring, surf[n].id, surf[n].k, surf[n].y, n])
	for t in sites:
		if Quay.box_of(t[1]).grow(float(cfg.catch)).has_point(p):
			edges_.append([QuayStone.outward(t[1]), t[0], "quay", t[2], -1])
	var on := []
	var q := p
	var bd := float(cfg.catch)
	for e in edges_:
		if Geometry2D.is_point_in_polygon(p, e[0]):
			on = e
			q = Vector2.INF
			if from != Vector2.INF and not Geometry2D.is_point_in_polygon(from, e[0]) and _off(e[0], from) > 0.05:
				q = _hit(PackedVector2Array([from, p]), e[0], true, p)
			if q == Vector2.INF:
				q = _near(e[0], p)
			break
		var x := _near(e[0], p)
		if x.distance_to(p) < bd:
			bd = x.distance_to(p)
			on = e
			q = x
	if on.is_empty():
		return {}
	var way := _out_at(on[0], q)
	var out := {"point": q, "of": on[1], "k": on[2], "way": way, "y": on[3], "ring": on[0], "site": on[4] < 0}
	for F in _flights:                                         # near steps: to the steps
		if F.has("li") or not (F.of is Vector2) or F.of != on[1] or F.kind == "way":
			continue
		var foot: Vector2 = (F.top as Vector2) + (F.way as Vector2) * float(F.long)
		if Geometry2D.get_closest_point_to_segment(q, F.top, foot).distance_to(q) < float(cfg.catch_flight):
			var down := not Geometry2D.is_point_in_polygon(foot + (F.way as Vector2) * 0.5, on[0])      # (a piazza's go down from it, a quay's down on to it)
			out.point = foot if down else (F.top as Vector2)
			out.way = F.way if down else -(F.way as Vector2)
			out.y = F.y1 if down else F.y
			out["flight"] = F.n
			return out
	for far: float in [0.6, 1.2]:                              # the sea before it: no road comes from there
		var land := q + way * far
		if PlotField.height_raw(land.x, land.y) < float(cfg.catch_land) and paving_at(land) < 0:
			return {}
	return out
