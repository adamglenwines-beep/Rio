class_name SaltPans
extends RefCounted
## O14 (28 Dec 2026): salt pans. Rules only: where one may lie and what shape it takes there, who works it and how much salt the season gives. The pointer, the
## click and the words are scripts/salt_tool.gd, what is seen scripts/salt_look.gd, numbers and words data/salt_pans.json.
## A work is one of the placed things (PlotField.services), kind "salt_pans", with `pools` (each its ring of corners, the height of its floor and the lowest
## ground under it), `yard` (the paved corner with the hut), `shapes` (its ground in a few convex pieces: what keeps houses, lanes and people away) and `frame`,
## `cells` (the lines it lies along and which of their fields it took), so that the next one beside it goes on in the same lines.

const KIND := "salt_pans"

static var cfg := {}
static var list: Array = []               # the works that stand: the same dictionaries as in PlotField.services (know)
static var _bounds := {}                  # the lines of the rows and of the pools in them, as asked for
static var _land := {}                    # island -> {square metre -> what of the land is in the way there ("" = nothing, "no" = not marked for salt)}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/salt_pans.json"))
		Terraces.ready()


## The works that stand among the placed things. Asked before the houses are told what is near them.
## True: they are not the ones it knew.
static func know(services: Array) -> bool:
	var now := services.filter(func(s) -> bool: return str(s.kind) == KIND and s.has("pools"))
	var other := now.map(func(s) -> Vector2: return s.at) != list.map(func(s) -> Vector2: return s.at)
	list = now
	return other


# ---------------------------------------------------------------- the year, and who works there

## The season of a day counted from 1: 0 spring, 1 summer, 2 autumn, 3 winter.
static func season(day: int) -> int:
	RealCarry.ready()
	var Z: Dictionary = RealCarry.cfg.seasons
	return (maxi(0, day - 1) / maxi(1, int(Z.per_season))) % (Z.names as Array).size()


## Salt one family makes on that day.
static func yield_of(day: int) -> int:
	ready()
	return roundi(float(Trades.cfg.trades.salt_worker.yield) * float(cfg.seasons[season(day)]))


## What the trades of a town need to know of its salt pans: {} when it has none, so that nothing changes for the other towns.
static func for_town(tid: int, day: int) -> Dictionary:
	var own := []
	for s in list:
		if int(s.get("town", 0)) == tid:
			own.append([s.at, float(s.far) * 0.7])
	return {} if own.is_empty() else {"pans": own, "pan_yield": yield_of(day)}


## Who has work at the pans: [house id -> how many of its families, how many more each work has room for]. Two families for each; the house nearest to one comes first.
static func share(houses: Array, pans: Array) -> Array:
	ready()
	var most := float(Trades.cfg.trades.salt_worker.near_within)
	var pairs := []
	for h in houses:
		if str(h.get("function", "home")) == "salt_worker" and int(h.get("home_floors", 1)) > 0:
			for k in pans.size():
				var d := maxf(0.0, (pans[k][0] as Vector2).distance_to(h.at) - float(pans[k][1]))
				if d <= most:
					pairs.append([d, str(h.id), k, int(h.get("home_floors", 1))])
	pairs.sort_custom(func(a, b) -> bool: return a[0] < b[0] if a[0] != b[0] else a[1] < b[1] if a[1] != b[1] else a[2] < b[2])
	var room := PackedInt32Array()
	room.resize(pans.size())
	room.fill(int(cfg.families))
	var out := {}
	for q in pairs:
		var n := mini(room[q[2]], int(q[3]) - int(out.get(q[1], 0)))
		if n > 0:
			room[q[2]] -= n
			out[q[1]] = int(out.get(q[1], 0)) + n
	return [out, room]


## The same as a place of work like the clay bank (Terraces.grounds): how near a house is, and where its worker stands.
static func grounds() -> Array:
	return list.map(func(s) -> Dictionary: return {"kind": "salt", "name": str(Households.cfg.services[KIND].name), "at": s.at, "radius": float(s.far) * 0.7, "isle": int(s.isle), "spots": s.stand})


## Is a spot on the ground of a work, or within so many metres of it?
static func covers(s: Dictionary, p: Vector2, by := 0.0) -> bool:
	if (s.at as Vector2).distance_to(p) > float(s.far) + by:
		return false
	for q in s.shapes:
		var poly := PackedVector2Array(q)
		if Geometry2D.is_point_in_polygon(p, poly):
			return true
		if by > 0.0:
			for i in poly.size():
				if Geometry2D.get_closest_point_to_segment(p, poly[i - 1], poly[i]).distance_squared_to(p) < by * by:
					return true
	return false


## Does the straight way between two spots go over the work?
static func crosses(s: Dictionary, a: Vector2, b: Vector2) -> bool:
	return Geometry2D.get_closest_point_to_segment(s.at, a, b).distance_to(s.at) < float(s.far) \
		and (s.shapes as Array).any(func(q) -> bool: return not Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a, b]), PackedVector2Array(q)).is_empty())


static func any_covers(p: Vector2, by := 0.0) -> bool:
	for s in list:
		if covers(s, p, by):
			return true
	return false


# ---------------------------------------------------------------- the lines the pools lie along

## Metres inland at which row r begins (r + 1: where it ends).
static func row_at(r: int) -> float:
	return _line_at("r", cfg.grid.deep, 0, r)


## Metres along the shore at which pool c of row r begins.
static func col_at(r: int, c: int) -> float:
	return _line_at("c%d" % posmod(r, 5), cfg.grid.wide, posmod(r, 5) * 2, c) + posmod(r, 5) * 2.3 - 4.0


static func _line_at(key: String, by: Array, first: int, k: int) -> float:
	var had: Dictionary = _bounds.get_or_add(key, {})
	if not had.has(k):
		var x := 0.0
		for i in absi(k):
			x += float(by[posmod(first + (i if k > 0 else -1 - i), by.size())])
		had[k] = x if k > 0 else -x
	return had[k]


static func row_of(d: float) -> int:
	var r := 0
	while d < row_at(r):
		r -= 1
	while d >= row_at(r + 1):
		r += 1
	return r


static func col_of(r: int, s: float) -> int:
	var c := 0
	while s < col_at(r, c):
		c -= 1
	while s >= col_at(r, c + 1):
		c += 1
	return c


static func _in(a: float) -> Vector2:
	return Vector2(cos(a), sin(a))


## A spot of the lines: s metres along the shore, d metres inland. In the sea's metres.
static func spot(F: Dictionary, s: float, d: float) -> Vector2:
	var k: float = F.k
	if absf(k) < 1e-5:
		return (F.o as Vector2) + _in(F.a) * d + _in(F.a + PI * 0.5) * s
	return (F.o as Vector2) + (_in(F.a + k * s) - _in(F.a)) / k + _in(F.a + k * s) * d


## The other way: (s, d) of a spot.
static func on_lines(F: Dictionary, p: Vector2) -> Vector2:
	var k: float = F.k
	if absf(k) < 1e-5:
		var v := p - (F.o as Vector2)
		return Vector2(v.dot(_in(F.a + PI * 0.5)), v.dot(_in(F.a)))
	var v := (p - (F.o as Vector2) + _in(F.a) / k) * signf(k)
	return Vector2(wrapf(v.angle() - float(F.a), -PI, PI) / k, v.length() * signf(k) - 1.0 / k)


## The walls wander a little from their lines, the same for both pools beside them.
static func _sway(F: Dictionary, s: float, d: float) -> Vector2:
	var w := float(cfg.grid.sway)
	return spot(F, s + w * sin(d * 0.61 + s * 0.23 + 1.3), d + w * 1.3 * sin(s * 0.37 + d * 0.19))


## The corners round one field of the lines, two more on each side: from the sea's side, along, inland and back. `cut` = metres left out at each of those
## four sides (sea, far end, inland, near end).
static func ring(F: Dictionary, r: int, c: int, cut := [0.0, 0.0, 0.0, 0.0]) -> PackedVector2Array:
	var s0 := col_at(r, c) + float(cut[3])
	var s1 := col_at(r, c + 1) - float(cut[1])
	var d0 := row_at(r) + float(cut[0])
	var d1 := row_at(r + 1) - float(cut[2])
	var out := PackedVector2Array()
	for q in [[s0, d0, s1, d0], [s1, d0, s1, d1], [s1, d1, s0, d1], [s0, d1, s0, d0]]:
		for i in 3:
			out.append(_sway(F, lerpf(q[0], q[2], i / 3.0), lerpf(q[1], q[3], i / 3.0)))
	return out


## Which way is inland at a spot of an island (its own metres), and how far the sea is; zero = nothing to go by.
static func _inland(S: Dictionary, p: Vector2) -> Vector2:
	var n: int = S.n
	var sd: PackedFloat32Array = S.sd
	var out := Vector2.ZERO
	var q := (p + Vector2(S.half, S.half)).round()
	for i in 8:
		for far: float in [5.0, 10.0]:
			var v := Vector2.from_angle(i * PI / 4.0)
			var w := (q + v * far).round()
			if w.x > 0 and w.y > 0 and w.x < n and w.y < n:
				out += v * clampf(sd[int(w.y) * n + int(w.x)], -4.0, 60.0)
	return out.normalized()


## The lines for the pointer: those of the pans near by, or along the shore there. {} = none.
static func frame_at(i: int, p: Vector2) -> Dictionary:
	var G: Dictionary = cfg.grid
	var near := {}
	var bd := float(cfg.size.join)
	for s in list:
		var d := (s.at as Vector2).distance_to(p) - float(s.far)
		if int(s.isle) == i and d < bd:
			bd = d
			near = s.frame
	if not near.is_empty():
		return near
	var S: Dictionary = Island.isles[i]
	var step := float(G.step)
	var o := ((p - (S.at as Vector2)) / step).round() * step
	var v := _inland(S, o)
	if v == Vector2.ZERO:
		return {}
	var t := v.orthogonal() * -1.0                              # (along the shore: _in(a + 90 degrees))
	var far := float(G.look)
	var a := _inland(S, o - t * far)
	var b := _inland(S, o + t * far)
	var bend := 0.0
	if a != Vector2.ZERO and b != Vector2.ZERO:
		bend = clampf((a.angle_to(v) + v.angle_to(b)) / (2.0 * far), -1.0 / float(G.bend), 1.0 / float(G.bend))
	return {"o": o + (S.at as Vector2), "a": v.angle(), "k": bend}


# ---------------------------------------------------------------- finding the shape

## What the land itself says about a square metre: "" = pans may lie there, "no" = it is not marked for salt, else what is in the way.
static func land_stop(i: int, p: Vector2) -> String:
	var S: Dictionary = Island.isles[i]
	var q := (p - (S.at as Vector2) + Vector2(S.half, S.half)).round()
	var n: int = S.n
	if q.x < 1 or q.y < 1 or q.x >= n - 1 or q.y >= n - 1:
		return "off"
	var k := int(q.y) * n + int(q.x)
	var had: Dictionary = _land.get_or_add(i, {})
	if not had.has(k):
		var why := Terraces.land_stop(i, p)
		had[k] = why if why != "" else "" if Fertility.salt_map(i)[k] == 1 else "no"
	return had[k]


## The search for one place under the pointer, in pieces: go() until it says true, then `out` is what it found:
## {ok, why (what is in the way, or ""), isle, frame, cells: [[r, c], ...], area}.
class Search:
	var isle := -1
	var at := Vector2.ZERO
	var frame := {}
	var out := {}
	var steps := 0
	var _town: Callable                       # (spot) -> what of the town is there, "" = nothing
	var _seen: Dictionary                     # what is known of the fields of these lines (kept from one search to the next)
	var _taken := {}                          # fields of other works in the same lines
	var _front := {}                          # the fields beside what it has -> how much it would rather not have them
	var _got := {}
	var _no := {}                             # fields given up again: they would have been a narrow arm
	var _area := 0.0
	var _lo := INF
	var _hi := -INF
	var _round := 0
	var _why := ""
	var _begun := false
	var _half := {}                           # the field being looked at, and how far it is
	var _first := Vector2i.ZERO               # the field it begins with
	var _climbs := false                      # a field was left out because the work would rise too much
	var _tries := 0
	var _most := {}                           # the best of the tries before this one
	var _from := -INF                         # this try: no ground lower than this, and none higher than `rise` above it

	func _init(i: int, p: Vector2, F: Dictionary, town: Callable, seen: Dictionary) -> void:
		isle = i
		at = p
		frame = F
		_town = town
		_seen = seen
		for s in SaltPans.list:
			if int(s.isle) == i and is_same_lines(s.frame, F):
				for q in s.cells:
					_taken[Vector2i(q[1], q[0])] = true

	static func is_same_lines(a: Dictionary, b: Dictionary) -> bool:
		return (a.o as Vector2).is_equal_approx(b.o) and is_equal_approx(a.a, b.a)

	## Work on until the clock (microseconds) says stop. True: done.
	func go(until := 0) -> bool:
		if not out.is_empty():
			return true
		if frame.is_empty():
			return _end("no")
		if not _begun:
			if not _begin(until):
				return not out.is_empty()
			_begun = true
		while true:
			if until > 0 and Time.get_ticks_usec() > until:
				return false
			steps += 1
			if _area >= float(SaltPans.cfg.size.area) or _front.is_empty():
				if _trim() or _round > 4:                          # (every part of it is two pools wide and deep)
					if _end(_why):
						return true
					continue
				_round += 1
				continue
			var id := Vector2i.ZERO
			var least := INF
			for q: Vector2i in _front:
				if _front[q] < least:
					least = _front[q]
					id = q
			var C := field(id, until)
			if C.is_empty():
				return false
			_front.erase(id)
			if not C.ok:
				_no[id] = true
				if _why == "" or _why == "no":
					_why = C.why
				continue
			if maxf(_hi, C.hi) - minf(_lo, C.lo) > float(SaltPans.cfg.size.rise) or C.lo < _from:
				_climbs = true
				_no[id] = true
				continue
			_take(id, C)
		return true

	## The field it begins with: the one under the pointer, else the nearest that will do.
	func _begin(until: int) -> bool:
		var q := SaltPans.on_lines(frame, at)
		var r0 := SaltPans.row_of(q.y)
		var near := []
		for r in range(r0 - 2, r0 + 3):
			var c0 := SaltPans.col_of(r, q.x)
			for c in range(c0 - 2, c0 + 3):
				var v := Vector2(clampf(q.x, SaltPans.col_at(r, c), SaltPans.col_at(r, c + 1)), clampf(q.y, SaltPans.row_at(r), SaltPans.row_at(r + 1)))
				if v.distance_to(q) <= float(SaltPans.cfg.size.seek):
					near.append([v.distance_to(q), Vector2i(c, r)])
		near.sort_custom(func(a, b) -> bool: return a[0] < b[0])
		for e in near:
			var C := field(e[1], until)
			if C.is_empty():
				return false                                      # (what was looked at is kept: the next go is quick up to here)
			if C.ok:
				_first = e[1]
				_take(e[1], C)
				return true
			if _why == "":
				_why = C.why
		_end(_why if _why != "" else "no")
		return false

	func _take(id: Vector2i, C: Dictionary) -> void:
		_got[id] = C
		_area += C.area
		_lo = minf(_lo, C.lo)
		_hi = maxf(_hi, C.hi)
		for id2 in SaltPans.beside(id):
			if not _got.has(id2) and not _no.has(id2) and not _taken.has(id2):
				var s := (SaltPans.col_at(id2.y, id2.x) + SaltPans.col_at(id2.y, id2.x + 1)) * 0.5
				var d := (SaltPans.row_at(id2.y) + SaltPans.row_at(id2.y + 1)) * 0.5
				var p := SaltPans.on_lines(frame, at)
				var n := 0
				for id3 in SaltPans.beside(id2):
					n += 1 if _got.has(id3) else 2 if _taken.has(id3) else 0      # (close to its own, and close up to the pans that stand there)
				_front[id2] = Vector2((s - p.x) * 0.8, d - p.y).length() - 2.2 * n

	## Is it wide enough everywhere, and in one piece? Fields that stand alone in their row, or with none before or behind them, go; then the search goes on without them.
	func _trim() -> bool:
		var gone := false
		var again := true
		while again:
			again = false
			for id: Vector2i in _got.keys():
				var side: bool = _got.has(id + Vector2i(1, 0)) or _got.has(id - Vector2i(1, 0))
				var row := false
				for id2 in SaltPans.beside(id):
					row = row or id2.y != id.y and _got.has(id2)
				if not side or not row:
					_area -= _got[id].area
					_got.erase(id)
					_no[id] = true
					gone = true
					again = true
		# in one piece: the largest one is kept
		var left := _got.duplicate()
		var best := {}
		while not left.is_empty():
			var part := {left.keys()[0]: true}
			var ends: Array = part.keys()
			while not ends.is_empty():
				for id2 in SaltPans.beside(ends.pop_back()):
					if left.has(id2) and not part.has(id2):
						part[id2] = true
						ends.append(id2)
			for id in part:
				left.erase(id)
			if part.size() > best.size():
				best = part
		for id: Vector2i in _got.keys():
			if not best.has(id):
				_got.erase(id)
				_no[id] = true
				gone = true
		if not gone:
			return true
		_front = {}
		_lo = INF
		_hi = -INF
		var had := _got
		_got = {}
		_area = 0.0
		for id in had:
			_take(id, had[id])
		return _got.is_empty()

	## Not full, and only because the ground climbs: begin again at the same field, keeping to ground a little lower or a little higher. The largest one counts.
	func _again() -> bool:
		if not _climbs or _area >= float(SaltPans.cfg.size.area) or _tries >= 4:
			return false
		if _area > float(_most.get("area", 0.0)):
			_most = {"area": _area, "got": _got, "why": _why}
		var C := field(_first)
		_from = lerpf(C.hi - float(SaltPans.cfg.size.rise), C.lo, _tries / 3.0)
		_tries += 1
		_front = {}
		_got = {}
		_no = {}
		_area = 0.0
		_lo = INF
		_hi = -INF
		_round = 0
		_take(_first, C)
		return true

	func _end(why: String) -> bool:
		if _begun and _again():
			return false
		if float(_most.get("area", 0.0)) > _area:
			_area = _most.area
			_got = _most.got
			why = _most.why
		var enough := _area >= float(SaltPans.cfg.size.least)
		var cells := []
		for id: Vector2i in _got:
			cells.append([id.y, id.x])
		out = {"ok": enough, "why": "" if enough else why if why != "" else "room", "isle": isle, "frame": frame, "cells": cells, "area": _area, "fields": _got}
		return true

	## One field of the lines: {ok, why, lo, hi (the ground in it), area}. 25 spots of it are looked at. {} = the clock said stop: ask again.
	func field(id: Vector2i, until := 0) -> Dictionary:
		if _taken.has(id):
			return {"ok": false, "why": "pans"}
		if _seen.has(id):
			return _seen[id]
		var Z: Dictionary = SaltPans.cfg.size
		var s0 := SaltPans.col_at(id.y, id.x)
		var s1 := SaltPans.col_at(id.y, id.x + 1)
		var d0 := SaltPans.row_at(id.y)
		var d1 := SaltPans.row_at(id.y + 1)
		if _half.get("id") != id:
			_half = {"id": id, "k": 0, "off": 0, "of": {"ok": false, "why": "", "lo": INF, "hi": -INF, "area": (s1 - s0) * (d1 - d0) * (1.0 + float(frame.k) * (d0 + d1) * 0.5)}}
		var out_: Dictionary = _half.of
		var S: Dictionary = Island.isles[isle]
		while _half.k < 25:
			if until > 0 and Time.get_ticks_usec() > until:
				return {}
			var k: int = _half.k * 7 % 25                             # (spread over it: what is in the way is found sooner)
			_half.k += 1
			var p := SaltPans._sway(frame, lerpf(s0, s1, (k / 5) / 4.0), lerpf(d0, d1, (k % 5) / 4.0))
			var why := SaltPans.land_stop(isle, p)
			if why == "no":
				_half.off += 1
				why = "no" if _half.off > int(25.0 * float(Z.off)) else ""
			if why == "":
				var h := Island._at_of(S, S.h, p.x, p.y)
				out_.lo = minf(out_.lo, h)
				out_.hi = maxf(out_.hi, h)
				why = "low" if h < float(Z.low) else _town.call(p)
			if why != "":
				out_.why = why
				_seen[id] = out_
				return out_
		if out_.hi - out_.lo > float(Z.level):
			out_.why = "no"
		else:
			out_.ok = true
		_seen[id] = out_
		return out_


## The fields that touch one: before and behind it in its row, and those of the next rows with at least a metre of the same wall.
static func beside(id: Vector2i) -> Array:
	var had: Dictionary = _bounds.get_or_add("beside", {})
	if had.has(id):
		return had[id]
	var out := [id + Vector2i(1, 0), id - Vector2i(1, 0)]
	var s0 := col_at(id.y, id.x)
	var s1 := col_at(id.y, id.x + 1)
	for r in [id.y - 1, id.y + 1]:
		for c in range(col_of(r, s0 + 1.0), col_of(r, s1 - 1.0) + 1):
			out.append(Vector2i(c, r))
	had[id] = out
	return out


# ---------------------------------------------------------------- the work as it is built

## What is placed, from what a search found: everything a placed thing needs but its town.
static func build(R: Dictionary) -> Dictionary:
	var F: Dictionary = R.frame
	var L: Dictionary = cfg.look
	var other := {}                                            # fields of other works in the same lines: a path is left between
	for s in list:
		if int(s.isle) == int(R.isle) and Search.is_same_lines(s.frame, F):
			for q in s.cells:
				other[Vector2i(q[1], q[0])] = true
	var got: Dictionary = R.fields
	var gap := float(cfg.size.gap)
	var ids: Array = got.keys()
	ids.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y if a.y != b.y else a.x < b.x)
	var top := -INF
	var home: Vector2i = ids[0]                                # the yard with the hut: the highest field at the back, at an end of its row
	for id: Vector2i in ids:
		var open := 0
		for id2 in beside(id):
			open += 0 if got.has(id2) or other.has(id2) else 1
		var v := float(id.y) * 2.0 + open * 1.2
		if v > top and beside(id).any(func(q: Vector2i) -> bool: return q.y > id.y and not got.has(q) and not other.has(q)):
			top = v
			home = id
	var pools := []
	var yard := {}
	var mid := Vector2.ZERO
	var rows := {}
	var step := 0.08
	for id: Vector2i in ids:
		var cut := [0.0, 0.0, 0.0, 0.0]
		for id2 in beside(id):
			if other.has(id2):
				cut[(1 if id2.x > id.x else 3) if id2.y == id.y else (2 if id2.y > id.y else 0)] = gap
		var q := ring(F, id.y, id.x, cut)
		var one := {"ring": Array(q), "y": ceilf((float(got[id].hi) + float(L.floor)) / step) * step, "lo": got[id].lo, "at": [id.y, id.x]}
		for p in q:
			mid += p / float(q.size() * ids.size())
		if id == home:
			yard = one
		else:
			pools.append(one)
		(rows.get_or_add(id.y, []) as Array).append([id.x, q])
	var shapes := []                                           # two pools of a row are one piece: more would not follow its bend
	for r in rows:
		var run := PackedVector2Array()
		var last := 0
		for e in rows[r]:
			if not run.is_empty() and (int(e[0]) != last + 1 or run.size() >= 24):
				shapes.append(_hull(run))
				run = PackedVector2Array()
			run.append_array(e[1])
			last = e[0]
		shapes.append(_hull(run))
	var far := 0.0
	for q in shapes:
		for p in q:
			far = maxf(far, mid.distance_to(p))
	# where the workers stand: outside, by the yard
	var stand := []
	var m := Vector2.ZERO
	for p in yard.ring:
		m += (p as Vector2) / float(yard.ring.size())
	for p in yard.ring:
		var o: Vector2 = p + ((p as Vector2) - m).normalized() * 1.0
		if not shapes.any(func(q) -> bool: return Geometry2D.is_point_in_polygon(o, PackedVector2Array(q))):
			stand.append(o)
	return {"kind": KIND, "at": mid, "y": float(yard.y), "isle": R.isle, "frame": F, "cells": R.cells, "area": R.area, "pools": pools, "yard": yard, "shapes": shapes, "far": far, "stand": stand if not stand.is_empty() else [m]}


static func _hull(p: PackedVector2Array) -> Array:
	var h := Array(Geometry2D.convex_hull(p))
	h.pop_back()                                               # (the last is the first again)
	return h


## The ground a work keeps: its pieces, each so many metres wider.
static func shapes_of(s: Dictionary, extra := 0.0) -> Array:
	if extra == 0.0:
		return s.shapes
	return (s.shapes as Array).map(func(q) -> Array:
		var g := Geometry2D.offset_polygon(PackedVector2Array(q), extra, Geometry2D.JOIN_MITER)
		return Array(g[0]) if not g.is_empty() else q)


## All of it in one convex piece, for who asks for one only.
static func hull_of(s: Dictionary, extra := 0.0) -> Array:
	var all := PackedVector2Array()
	for q in shapes_of(s, extra):
		all.append_array(PackedVector2Array(q))
	return _hull(all)
