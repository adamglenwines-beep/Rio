class_name Ramps
extends RefCounted
## R1 (plots, checks and cliffs run, 24 Dec 2026): a flight of public steps made into a ramp that carts can use. Rules only, no drawing and no
## pointer: where a ramp fits, how long, how wide and how steep it is, or why it does not fit; and which flights the player has made into ramps.
## The tool and what stands is scripts/ramp_tool.gd, the stonework scripts/ramp_stone.gd. Numbers and words: data/ramps.json.
##
## The rule: 1 in 5 where there is room, else as long as fits, never steeper than 1 in 4. On a quay straight out from the land where that fits;
## else a level landing as deep as the ramp is wide, and down along the back wall to one side: the gentler of the two, then the one that leaves
## more paving. A stepped lane keeps its line and its slope, and may be a ramp where it is nowhere steeper than 1 in 4.

static var cfg := {}
## What the player made into ramps: [{"of": "quay" / "pad" / "lane" / "way", "at": Vector2 (the head of the steps; a lane: the middle of them),
## "a", "b" (a lane: the first and the last of its steps)}, ...]
## R2: one that ends on open ground ("pad") also keeps the way out from its head ("in"), its foot, and which way it goes ("turn", "slant", "clear"),
## so that it stays the same ramp whatever is built beside it. "steps": the player had the ramp away again, and its steps stay in their place.
static var made := []
static var version := 0                    # goes up whenever `made` changes


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/ramps.json"))


static func reset() -> void:
	made = []
	version += 1


static func to_save() -> Array:
	return made.map(mark_out)


## One of them as it is saved, and back again.
static func mark_out(m: Dictionary) -> Dictionary:
	var out := {}
	for k in m:
		out[k] = [m[k].x, m[k].y] if m[k] is Vector2 else (m[k].map(func(p): return [p.x, p.y]) if m[k] is Array else m[k])
	return out


static func from_save(list) -> void:
	reset()
	for e in (list if list is Array else []):
		made.append(mark_in(e))


static func mark_in(e: Dictionary) -> Dictionary:
	var m := {}
	for k in e:
		if e[k] is Array and str(k) in ["ends", "came_in"]:       # (R2: lists of spots)
			m[k] = e[k].map(func(p): return Vector2(float(p[0]), float(p[1])))
		else:
			m[k] = Vector2(float(e[k][0]), float(e[k][1])) if e[k] is Array else e[k]
	return m


static func add(m: Dictionary) -> void:
	made.append(m)
	version += 1


static func drop(m: Dictionary) -> void:
	made.erase(m)
	version += 1


## The mark of this kind nearest to a spot, or {}.
static func marked(of: String, at: Vector2, far := 1.0) -> Dictionary:
	var best := {}
	for m in made:
		if str(m.of) == of and (m.at as Vector2).distance_to(at) < far:
			far = (m.at as Vector2).distance_to(at)
			best = m
	return best


## KA5: the thing whose steps the player made into a ramp was moved: so is the mark.
static func moved(of: String, from: Vector2, to: Vector2) -> void:
	for m in made:
		if str(m.of) == of and (m.at as Vector2).distance_to(from) < 0.3:
			m.at = to
			version += 1


## A slope as people say it: "5", "4.4".
static func one_in(grade: float) -> String:
	var n := snappedf(1.0 / maxf(grade, 0.001), 0.1)
	return "%d" % roundi(n) if absf(n - roundf(n)) < 0.05 else "%.1f" % n


## ---- on a quay's paving, or on the ground beside a piazza

## The ramp for a flight of steps, or {"why": what the player is told}.
## tops = where its head may be, the best first: [[place on the edge, the way in (on to the paving), height there], ...]; low = the paving's height.
## W = {"poly": the paving, "solid": [[a shape in the way, the word for it], ...], "walls": the same for houses, "posts": the
## same for bollards, "sea": the water's edge as a line, "shut": Callable(shape) -> what
## it would shut in ("" = nothing)}
## The ramp: "o" = a place on its open side's line level with the head, "e" = the way down, "f" = the way out to the open side; along e it is level
## from s0 to s1 and slopes to s2; back[i] = how far its paving goes back from that line at s0 + i * step; "both" = both its sides are open.
static func find(tops: Array, low: float, W: Dictionary) -> Dictionary:
	ready()
	tops = tops.filter(func(T): return float(T[2]) - low >= float(cfg.least))
	var wides: Array = cfg.clear
	for T in tops:                                              # with room for the easy slope: straight out first, then to a side
		var long := (float(T[2]) - low) / float(cfg.easy)
		for c: float in wides:
			var r := _fit(T, 0, c, long, low, W)
			if r.has("o"):
				return r
		for c: float in wides:
			var two := [_fit(T, 1, c, long, low, W), _fit(T, -1, c, long, low, W)].filter(func(r): return r.has("o"))
			if two.size() == 2 and float(two[1].area) < float(two[0].area) - 0.05:
				return two[1]
			if not two.is_empty():
				return two[0]
	for T in tops:                                              # and straight out where only one side of it has room to walk by
		var r := _fit(T, 2, float(wides[-1]), (float(T[2]) - low) / float(cfg.easy), low, W)
		if r.has("o"):
			return r
	var best := {}                                             # else as long as fits, whichever way is the gentlest
	for T in tops:
		var rise := float(T[2]) - low
		for turn: int in [0, 1, -1, 2]:
			for c: float in wides:
				var long := rise / float(cfg.easy) - float(cfg.shorter)
				while long > rise / float(cfg.steep) - 0.001:
					if not best.is_empty() and rise / long > float(best.grade) - 0.0005:
						if rise / long > float(best.grade) + 0.0005:
							break
						var same := _fit(T, turn, c, long, low, W)
						if same.has("o") and float(same.area) < float(best.area) - 0.05:
							best = same
						break
					var r := _fit(T, turn, c, long, low, W)
					if r.has("o"):
						best = r
						break
					long -= float(cfg.shorter)
	return best if not best.is_empty() else {"why": _why(tops, low, W)}


## KA4: the same ramp as before, if it still fits.
static func again(T: Array, turn: int, clear: float, long: float, low: float, W: Dictionary) -> Dictionary:
	ready()
	var r := _fit(T, turn, clear, long, low, W)
	return r if r.has("o") or turn != 0 else _fit(T, 2, clear, long, low, W)


## Why there is no ramp: what is in the way of the shortest there could be, else how much of it there is room for.
static func _why(tops: Array, low: float, W: Dictionary) -> String:
	var w: Dictionary = cfg.words
	if tops.is_empty():
		return str(w.no)
	var c := float(cfg.clear[-1])
	var need := INF
	var fits := 0.0
	var thing := ""
	for T in tops:
		var long := (float(T[2]) - low) / float(cfg.steep)
		need = minf(need, long)
		for turn: int in [0, 1, -1, 2]:
			var r := _fit(T, turn, c, long, low, W)
			if str(r.get("bad", "")) == "piazza":                    # (the player has just laid it there: said before anything else)
				return str(w.no_thing) % str(w.piazza)
			if str(r.get("bad", "")) != "room" and thing == "":
				thing = str(w.no_shut) % str(r.shuts) if r.has("shuts") else str(w.no_thing) % str(w.get(str(r.bad), w.building))
	if thing != "":
		return thing
	for turn: int in [0, 1, -1]:
		var long := (float(tops[0][2]) - low) / float(cfg.steep)
		while long > fits + 0.25:
			long -= 0.5
			if str(_fit(tops[0], turn, c, long, low, W).get("bad", "")) != "room":
				fits = maxf(fits, long)
	return str(w.no_long) % [need, fits] if fits > 1.0 else str(w.no_wide) % need


## One try: the head at T, straight out (turn 0; 2 = with room to walk by on one side of it only) or to one side (1, -1), so wide between its kerbs, so long: the ramp, or {"bad": why not}.
static func _fit(T: Array, turn: int, clear: float, long: float, low: float, W: Dictionary) -> Dictionary:
	var top: Vector2 = T[0]
	var into: Vector2 = T[1]
	var poly: PackedVector2Array = W.poly
	var kerb := float(cfg.kerb)
	var step := 0.5
	var r := {"turn": 0 if turn == 2 else turn, "top": top, "in": into, "y": float(T[2]), "low": low, "clear": clear, "long": long, "grade": (float(T[2]) - low) / long, "step": step, "head": T[3] if T.size() > 3 else []}
	if turn == 0 or turn == 2:
		var w := clear + 2.0 * kerb
		r.merge({"wide": w, "e": into, "f": into.orthogonal(), "o": top + into.orthogonal() * w * 0.5, "s0": 0.0, "s1": 0.0, "s2": long, "both": true})
		var back := PackedFloat32Array()
		for i in ceili(long / step) + 1:
			back.append(w)
		r["back"] = back
	else:
		var w := clear + kerb
		var run := into.orthogonal() * float(turn)
		var B := _back(top, into, run, w * 0.5 + long, w * 0.5, poly)   # how far the paving's edge lies behind the head, all along
		if B.is_empty():
			return {"bad": "room"}
		var least := INF
		var at_t := 0.0
		var at_c := 0.0
		for k in range(-6, 7):                                   # as near to that edge as it goes, at the slant that leaves the least between
			var t := float(cfg.turn) * k / 6.0
			var c := -INF
			for q: Vector2 in B:
				c = maxf(c, q.y - t * q.x)
			var gap := 0.0
			for q: Vector2 in B:                                      # (the landing may be deeper than the ramp is wide)
				gap = maxf(gap, c + t * q.x - q.y - (float(cfg.fill_head) if q.x < w * 0.5 + 0.1 else 0.0))
			if gap + absf(t) * 0.3 < least:
				least = gap + absf(t) * 0.3
				at_t = t
				at_c = c
		if least > float(cfg.fill) + absf(at_t) * 0.3:
			return {"bad": "room"}
		var e := (run + into * at_t).normalized()
		var f := (into - run * at_t).normalized()
		r.merge({"wide": w, "e": e, "f": f, "o": top + f * ((into * at_c).dot(f) + w), "s0": -w * 0.5, "s1": w * 0.5, "s2": w * 0.5 + long, "both": false})
		var back := PackedFloat32Array()
		for i in ceili((w + long) / step) + 1:
			var a := _line(r, minf(r.s0 + i * step, r.s2)) - f * (w - 0.05)
			var d := _hit(a, -f, float(cfg.fill) + float(cfg.fill_head) + 1.0, poly)
			if d == INF:
				return {"bad": "room"}
			back.append(w - 0.05 + d)
		r["back"] = back
	var bad := {}
	for one: float in ([0.0] if turn != 2 else [1.0, -1.0]):
		bad = _shut_out(r, W, one)
		if bad.is_empty():
			break
	if not bad.is_empty():
		return bad
	var a := 0.0
	for d in r.back:
		a += d
	r["area"] = a / (r.back as PackedFloat32Array).size() * (float(r.s2) - float(r.s0))
	return r


## The paving's edge behind a run that starts at `top`: [so far along it, so far in on to the paving], every half metre from -before to `long`; []
## where the paving ends sooner.
static func _back(top: Vector2, into: Vector2, run: Vector2, long: float, before: float, poly: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := ceili((long + before) / 0.5)
	for i in n + 1:
		var u := -before + (long + before) * i / n
		var p := top + run * u + into * 1.0
		if not Geometry2D.is_point_in_polygon(p, poly):
			return PackedVector2Array()
		var d := _hit(p, -into, 1.0 + float(cfg.fill) + float(cfg.fill_head) + 1.0, poly)
		if d == INF:
			return PackedVector2Array()
		out.append(Vector2(u, 1.0 - d))
	return out


## How far it is from p that way to the edge of a shape (INF = further than `far`).
static func _hit(p: Vector2, way: Vector2, far: float, poly: PackedVector2Array) -> float:
	var best := INF
	for i in poly.size():
		var x = Geometry2D.segment_intersects_segment(p, p + way * far, poly[i - 1], poly[i])
		if x != null:
			best = minf(best, (x as Vector2).distance_to(p))
	return best


## Does it stay on the paving, clear of everything that stands there? {} = it does. one = with both sides open: 1 or -1 = there is room to
## walk by on that side only, and the other keeps off whatever ends the paving by a hand's breadth.
static func _shut_out(r: Dictionary, W: Dictionary, one := 0.0) -> Dictionary:
	var poly: PackedVector2Array = W.poly
	var beside := float(cfg.beside) if one >= 0.0 else 0.1
	var behind := float(cfg.beside) if one <= 0.0 else 0.1
	var end := float(r.s2) + float(cfg.foot)
	var f: Vector2 = r.f
	var ends := []                                              # the places that must be paving: all along its open side, and before its foot
	var s := float(r.s0) + (0.4 if r.both else 0.0)
	while s < end + 0.49:
		var p := _line(r, minf(s, end))
		ends.append(p + f * beside)
		if r.both:
			ends.append(p - f * (float(r.wide) + behind))
		s += 0.5
	for d: float in [0.0, 0.5, 1.0]:
		ends.append(_line(r, end) - f * d * (float(r.wide) - 0.15))
		if not r.both:
			ends.append(_line(r, r.s0) - f * d * (float(r.wide) - 0.4))
	for p: Vector2 in ends:
		if not Geometry2D.is_point_in_polygon(p, poly):
			return {"bad": "room"}
	var body := shape(r, float(cfg.off) + 0.05, float(cfg.foot))
	var wide := Geometry2D.offset_polygon(body, float(cfg.off))
	var mid := _line(r, (float(r.s0) + float(r.s2)) * 0.5)
	var far := (float(r.s2) - float(r.s0)) * 0.5 + 6.0
	var free := body
	if not (W.get("walls", []) as Array).is_empty():           # houses and buildings leave the way beside it free too
		free = shape(r, 0.3, 0.0, beside)
		if r.both:
			free = PackedVector2Array([_line(r, r.s0) + f * beside, _line(r, r.s2) + f * beside, _line(r, r.s2) - f * (float(r.wide) + behind), _line(r, r.s0) - f * (float(r.wide) + behind)])
	for k in ["solid", "walls"]:
		for b: Array in W.get(k, []):
			var q: PackedVector2Array = b[0]
			var near := INF
			for v in q:
				near = minf(near, v.distance_to(mid))
			if near > far + (6.0 if q.size() < 5 else 0.0):
				continue
			for part in (wide if k == "solid" else [free]):
				if not Geometry2D.intersect_polygons(part, q).is_empty():
					return {"bad": b[1]}
	if not (W.get("posts", []) as Array).is_empty():           # and round a bollard one can walk between the two, at the end of the landing too
		var all := shape(r)
		for b: Array in W.posts:
			var q: PackedVector2Array = b[0]
			if not Geometry2D.intersect_polygons(body, q).is_empty() or Array(q).any(func(v): return Quay.away(all, v) < float(cfg.beside)) or Array(all).any(func(v): return Quay.away(q, v) < float(cfg.beside)):
				return {"bad": b[1]}
	var sea: PackedVector2Array = W.get("sea", PackedVector2Array())
	for p in shape(r, 0.3):
		for i in range(1, sea.size()):
			if Geometry2D.get_closest_point_to_segment(p, sea[i - 1], sea[i]).distance_to(p) < float(cfg.sea):
				return {"bad": "sea"}
	if W.has("shut"):
		var word := str((W.shut as Callable).call(r))
		if word != "":
			return {"bad": "shut", "shuts": word}
	return {}


## The spot on its open side's line so many metres along it.
static func _line(r: Dictionary, s: float) -> Vector2:
	return (r.o as Vector2) + (r.e as Vector2) * s


## How far its paving goes back from that line there.
static func back_at(r: Dictionary, s: float) -> float:
	var back: PackedFloat32Array = r.back
	var k := clampf((s - float(r.s0)) / float(r.step), 0.0, back.size() - 1.0)
	return lerpf(back[floori(k)], back[mini(ceili(k), back.size() - 1)], k - floorf(k))


## Its outline from above. less = its back side drawn in by so much, foot = with so much of the paving before its foot, out = and beside it.
static func shape(r: Dictionary, less := 0.0, foot := 0.0, out := 0.0) -> PackedVector2Array:
	var f: Vector2 = r.f
	var s1 := float(r.s2) + foot
	var p := PackedVector2Array([_line(r, r.s0) + f * out, _line(r, s1) + f * out])
	if r.both:
		p.append(_line(r, s1) - f * (float(r.wide) + out))
		p.append(_line(r, r.s0) - f * (float(r.wide) + out))
		return p
	p.append(_line(r, s1) - f * (minf(back_at(r, r.s2), float(r.wide)) - less))
	var s := float(r.s2)
	if r.has("ground"):                                        # (R2: at an angle to the wall behind: every place its back was measured at)
		for i in range(r.back.size() - 1, 0, -1):
			s = minf(float(r.s0) + i * float(r.step), minf(float(r.s2), s1))
			p.append(_line(r, s) - f * (float(r.back[i]) - less))
		s = 0.0
	while s > float(r.s0) + 0.05 and not r.has("ground"):
		p.append(_line(r, s) - f * (back_at(r, s) - less))
		s -= 1.0
	p.append(_line(r, r.s0) - f * (back_at(r, r.s0) - less))
	return p


## R2 (try 2): the part of it nobody walks through the side of: all but its last stones, no more than a hand high, where a lane may begin under it.
static func walled(r: Dictionary) -> PackedVector2Array:
	return shape(r, 0.0, -float(cfg.open.lane_in) - 0.1)


## R2 (25 Dec): its outline without hollow corners, for what asks "is this spot inside?" with Plots._inside (the plots' ground, the trodden
## ground), which only knows such shapes: a ramp turned along a piazza's wall has a bent back.
static func outer(r: Dictionary, foot := 0.0, out := 0.0) -> PackedVector2Array:
	var p := Geometry2D.convex_hull(shape(r, 0.0, foot, out))
	p.resize(p.size() - 1)                                     # (the first corner comes again as the last)
	return p


## The height of its paving so many metres along it.
static func height(r: Dictionary, s: float) -> float:
	return lerpf(float(r.y), float(r.low), clampf((s - float(r.s1)) / float(r.long), 0.0, 1.0))


## R2: ... and so far back from its open side's line: on sloping ground it comes to lie as the ground at its foot does, over its last metres.
static func surface(r: Dictionary, s: float, b: float) -> float:
	var y := height(r, s)
	if not r.has("tilt"):
		return y
	return y + float(r.tilt) * (float(r.wide) * 0.5 - b) * smoothstep(float(r.s2) - float(r.twist), float(r.s2), s)


## ... and at a spot, -INF beside it. Behind its head it reaches on to where people come from, over its sill (see join): between a ramp and the
## piazza's paving they sank to the bare ground.
static func y_at(r: Dictionary, p: Vector2) -> float:
	var d := p - (r.o as Vector2)
	var s := d.dot(r.e)
	var b := -d.dot(r.f)
	var turned := int(r.turn) != 0
	if s > float(r.s2) + 0.01 or b < 0.0 or s < float(r.s0) and turned:
		return -INF
	var past := b - back_at(r, s) if turned else float(r.s0) - s      # so far behind its head
	if past <= 0.0 or turned and s > float(r.s1) + 0.01:
		return surface(r, s, b) if past <= 0.02 and b <= back_at(r, s) + 0.02 else -INF
	if not turned and b > float(r.wide) + 0.02:
		return -INF
	var j := sill_at(r, (s - float(r.s0)) / maxf(0.01, float(r.s1) - float(r.s0)) if turned else b / float(r.wide))
	if past > maxf(float(r.get("reach", cfg.reach.pad)), j.x + 0.08):
		return -INF
	return lerpf(float(r.y), j.y, clampf(past / j.x, 0.0, 1.0)) if j.x > 0.01 else float(r.y)


## R2 (try 3): a box from above round every spot y_at knows a height for: the ramp, and what lies behind its head.
static func box(r: Dictionary) -> Rect2:
	var past := float(r.get("reach", cfg.reach.pad))
	for j: Vector2 in r.get("sill", PackedVector2Array()):
		past = maxf(past, j.x)
	var p := shape(r)
	var out := Rect2(p[0], Vector2.ZERO)
	for q in p:
		out = out.expand(q)
	return out.grow(past + 0.15)


## Is a spot on the ramp itself, and not behind its head?
static func on(r: Dictionary, p: Vector2) -> bool:
	var d := p - (r.o as Vector2)
	return d.dot(r.e) >= float(r.s0) and -d.dot(r.f) <= back_at(r, d.dot(r.e)) + 0.02 and y_at(r, p) > -INF


## Its sill: a quay's back edge seldom runs along a round piazza or a lane, and a wedge of bare ground lay open between them, up to 0.9 m wide and
## 1 m deep. r.sill = [how far behind its head the paving one comes from begins, the height there], for places from one end of its head
## to the other. paved(Vector2) -> the height walked at there without the quay.
static func join(r: Dictionary, paved: Callable) -> void:
	var S: Dictionary = cfg.sill
	var out := PackedVector2Array()
	var n := 8
	var turned := int(r.turn) != 0
	var last := -1
	for i in n + 1:
		var u := float(i) / n
		var s := lerpf(r.s0, r.s1, u)
		var p := _line(r, s) - (r.f as Vector2) * (back_at(r, s) if turned else float(r.wide) * u)
		var way: Vector2 = -(r.f as Vector2) if turned else -(r.e as Vector2)
		var ys := PackedFloat32Array()
		var most := -INF
		for k in roundi(float(S.most) / 0.05) + 1:
			ys.append(minf(float(paved.call(p + way * k * 0.05)), r.y))
			most = maxf(most, ys[-1])
		var found := most >= float(r.y) - float(S.drop)
		var k0 := 0                                               # (where it is first as high as it gets there, or nearly)
		while found and ys[k0] < most - float(S.level):
			k0 += 1
		var t := k0 * 0.05
		var y := ys[k0]
		if not found and last >= 0:                                # (nothing behind this end of it: as beside it)
			out.append(out[last])
		else:
			out.append(Vector2(t, y))
		if found:
			for k in range(last + 1, i):
				out[k] = out[i]
			last = i
	if last >= 0:
		r["sill"] = out


## The same at one place along its head (0 = its one end, 1 = the other): [so far behind it, the height there].
static func sill_at(r: Dictionary, u: float) -> Vector2:
	if not r.has("sill"):
		return Vector2(0.0, r.y)
	var J: PackedVector2Array = r.sill
	var k := clampf(u, 0.0, 1.0) * (J.size() - 1)
	return J[floori(k)].lerp(J[ceili(k)], k - floorf(k))


## The way over it from the head to a little before its foot, as a short lane: [spots, heights].
static func way(r: Dictionary) -> Array:
	var m := float(cfg.kerb) + float(r.clear) * 0.5
	var mid := func(s: float) -> Vector2: return _line(r, s) - (r.f as Vector2) * m
	var pts := [r.top]
	var ys := [float(r.y)]
	if int(r.turn) != 0:
		pts.append(mid.call(((r.top as Vector2) - (r.o as Vector2)).dot(r.e)))
		ys.append(float(r.y))
	var n := maxi(1, ceili(float(r.long) / 1.5))
	for k in range(0 if int(r.turn) != 0 else 1, n + 1):
		pts.append(mid.call(float(r.s1) + float(r.long) * k / n))
		ys.append(lerpf(float(r.y), float(r.low), float(k) / n))
	pts.append(mid.call(float(r.s2) + 0.65))
	ys.append(float(r.get("land", r.low)))
	return [pts, ys]


## ---- a stepped lane

## The flight of steps at piece i of a lane: [its first piece, the one after its last], or [] where the lane has none there. Rows of steps with
## little level lane between them are one flight. least = the slope a lane is built as steps from.
static func stretch(pts: PackedVector2Array, ys: PackedFloat32Array, i: int, least: float) -> Array:
	ready()
	var steep := func(k: int) -> bool: return _slope(pts, ys, k) > least
	var from := -1
	var n := pts.size() - 1
	for by in 3:                                                # (the pointer may be on the flat just before or after it)
		for k: int in [i + by, i - by]:
			if from < 0 and k >= 0 and k < n and steep.call(k):
				from = k
	if from < 0:
		return []
	var to := from + 1
	var flat := 0.0
	var k := to
	while k < n and flat <= float(cfg.join):
		flat = 0.0 if steep.call(k) else flat + pts[k].distance_to(pts[k + 1])
		k += 1
		if flat == 0.0:
			to = k
	flat = 0.0
	k = from - 1
	while k >= 0 and flat <= float(cfg.join):
		flat = 0.0 if steep.call(k) else flat + pts[k].distance_to(pts[k + 1])
		if flat == 0.0:
			from = k
		k -= 1
	return [from, to]


static func _slope(pts: PackedVector2Array, ys: PackedFloat32Array, k: int) -> float:
	return absf(ys[k + 1] - ys[k]) / maxf(0.01, pts[k].distance_to(pts[k + 1]))


## Its steepest piece: metres up for each metre along.
static func steepest(pts: PackedVector2Array, ys: PackedFloat32Array, from: int, to: int) -> float:
	var g := 0.0
	for k in range(from, to):
		g = maxf(g, _slope(pts, ys, k))
	return g


## ---- the stone way with steps behind a quay or a boat ramp (RampJoin)

## The same way without its steps, climbing evenly from where it leaves the level: {} where that is too steep or the land stands over it.
## ground(Vector2) -> the land's height.
static func soften(r: Dictionary, ground: Callable) -> Dictionary:
	ready()
	var C := RampJoin.cfg()
	var line: PackedVector2Array = r.line
	var from := float(C.start) + 0.4
	var y0 := float(r.ys[0])
	var y1 := float(r.ys[-1])
	var run := float(r.long) - from
	if run < 0.5 or absf(y1 - y0) / run > float(cfg.steep) + 0.0005:
		return {}
	var out := r.duplicate()
	var ys := PackedFloat32Array()
	var s := 0.0
	var half := RampJoin.half_of(r)
	for i in line.size():
		if i > 0:
			s += line[i].distance_to(line[i - 1])
		var y := lerpf(y0, y1, clampf((s - from) / run, 0.0, 1.0))
		ys.append(y)
		var side := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized().orthogonal()
		if s < float(r.long) - 0.7:
			for q: float in [-1.0, 0.0, 1.0]:
				if float(ground.call(line[i] + side * half * q)) > y + float(C.bury) + 0.03:
					return {}
	out.merge({"ys": ys, "steps": 0, "y0": y0, "y2": y1, "steps_from": 0.0, "steps_to": 0.0, "grade": absf(y1 - y0) / run}, true)
	return out
