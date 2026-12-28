class_name Stands
## N26 (28 Dec 2026): how a placed building sits on a slope. Its floor is halfway between the lowest and the highest ground under it; the hill behind is cut away, and in
## front it stands on a walled terrace, with steps from the door's side down to the ground or a level way in from the side. Rules only, no drawing (scripts/stand_view.gd).
## The terrace is levelled ground like a piazza or a quay (Levelling): every rule that asks for the ground's height knows it, and the hill is cut away the same way.
## A building keeps it in s.own_stand ({} = it stands on level ground, or another way):
##   {"y": its level, "poly": its outline (front left, front right, back right, back left), "m": metres beyond the walls [front, back, left, right], "way": how one gets on to it (or {})}
## way = {"kind": "steps" (down from its edge) | "into" (from the higher ground down on to it) | "level", "at": the middle of the opening, "out": the way out, "n": steps, "y": the
## height at the head of the steps, "edge": which side of poly, "pts": from the ground before it to the door}. Numbers: data/stands.json.

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/stands.json"))


static func has(s: Dictionary) -> bool:
	if (s.get("own_stand", {}) as Dictionary).is_empty():
		return false
	ready()                                                     # (a saved town that is opened first thing: its terraces are asked about before anybody has read the numbers)
	return true


## May this kind get one at all?
static func knows(s: Dictionary) -> bool:
	ready()
	return (cfg.kinds as Dictionary).has(str(s.kind)) and not s.has("over_water") and not s.has("dir") and not s.has("site") and not s.has("house")


## [its half width and half depth, the way its model's right side looks, the way its door looks].
static func frame(s: Dictionary) -> Array:
	var yaw := PlotField.svc_yaw(s)
	if is_nan(yaw):
		yaw = int(s.get("turn", 0)) * PI * 0.5
	var hf := PlotField.svc_half(str(s.kind))
	return [Vector2(float(hf[0]), float(hf[1])), Vector2(cos(yaw), -sin(yaw)), Vector2(sin(yaw), cos(yaw))]


## The ground it takes, `extra` metres round the building itself, but never less than its terrace.
static func shape(s: Dictionary, extra := 0.0) -> Array:
	var F := frame(s)
	return Array(_ring(s.at, F, (s.own_stand.m as Array).map(func(v): return maxf(float(v), extra))))


static func _ring(at: Vector2, F: Array, m: Array) -> PackedVector2Array:
	var h: Vector2 = F[0]
	return PackedVector2Array([at - F[1] * (h.x + m[2]) + F[2] * (h.y + m[0]), at + F[1] * (h.x + m[3]) + F[2] * (h.y + m[0]),
		at + F[1] * (h.x + m[3]) - F[2] * (h.y + m[1]), at - F[1] * (h.x + m[2]) - F[2] * (h.y + m[1])])


## What Levelling wants to know of it.
static func pad(s: Dictionary) -> Dictionary:
	var r := 0.0
	for p in s.own_stand.poly:
		r = maxf(r, (s.at as Vector2).distance_to(p))
	return {"at": s.at, "r": r + 0.01, "y": float(s.own_stand.y), "poly": s.own_stand.poly, "cut": float(cfg.cut), "back": float(cfg.behind), "stand": true}


## How a building would stand here: s.own_stand, or {} on nearly level ground. land(Vector2) = the ground's height, stop(Vector2) -> what is in the way there ("" = free).
static func plan(s: Dictionary, land: Callable, stop: Callable) -> Dictionary:
	if not knows(s):
		return {}
	var F := frame(s)
	var at: Vector2 = s.at
	var h: Vector2 = F[0]
	var lo := INF
	var hi := -INF
	for x: int in [-1, 0, 1]:
		for z: int in [-1, 0, 1]:
			var g: float = land.call(at + F[1] * h.x * x + F[2] * h.y * z)
			lo = minf(lo, g)
			hi = maxf(hi, g)
	if hi - lo <= float(cfg.from):
		return {}
	var known := {}                                             # (each spot is asked about once, whatever height is tried)
	var look := func(p: Vector2) -> Array:
		var k := Vector2i((p * 20.0).round())
		if not known.has(k):
			known[k] = [float(land.call(p)), str(stop.call(p)) == ""]
		return known[k]
	var mid := (lo + hi) * 0.5
	var first := {}
	# Where nobody could get in at that height (a lane right before the door, a house beside it) the terrace becomes narrower to leave room for steps; if that does not help either,
	# the floor lies lower and lower (or higher), down to the ground before the door.
	var door: float = clampf(land.call(at + F[2] * (h.y + float(cfg.least) + 0.2)), lo, hi)
	for k: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
		for narrow: bool in [false, true]:
			var T := _at_level(s, F, snappedf(lerpf(mid, door, k), 0.01), land, look, narrow)
			if first.is_empty():
				first = T
			if not (T.way as Dictionary).is_empty():
				return T
	return first


static func _at_level(s: Dictionary, F: Array, y: float, land: Callable, look: Callable, narrow: bool) -> Dictionary:
	var K: Dictionary = cfg.kinds[str(s.kind)]
	var at: Vector2 = s.at
	var least := float(cfg.least)
	var m := [least, least, least, least]
	var want := [least if narrow else _front(s, F, at, y, land), float(cfg.back), float(cfg.side), float(cfg.side)]
	var free := func(p: Vector2) -> bool:
		var q: Array = look.call(p)
		return absf(q[0] - y) < float(cfg.wall_most) and q[0] > float(cfg.above_sea) and q[1]
	_grow(at, F, m, want, free)
	var way := {}
	var level_first := bool(K.get("level_first", false))
	for turn in 2:
		if (turn == 0) == level_first:
			way = _level(at, F, m, y, land, free)
		else:
			way = _steps(at, F, m, y, land, free)
		if not way.is_empty():
			break
	return {"y": y, "poly": _ring(at, F, m), "m": m, "way": way}


## How much paving before the door: where the ground there is higher than the floor, enough for the steps that come down.
static func _front(s: Dictionary, F: Array, at: Vector2, y: float, land: Callable) -> float:
	var front := float(cfg.kinds[str(s.kind)].front)
	var up: float = float(land.call(at + F[2] * (F[0].y + front + 0.15))) - y
	if up <= float(cfg.level):
		return front
	return clampf(ceili(up / float(cfg.steps.rise) - 0.3) * float(cfg.steps.tread) + float(cfg.steps.head) + 0.05, front, maxf(front, float(cfg.front_most)))


## Each side a little further out in turn, for as long as the strip it takes is free.
static func _grow(at: Vector2, F: Array, m: Array, want: Array, free: Callable) -> void:
	var clear := float(cfg.clear)
	var h: Vector2 = F[0]
	var open := [true, true, true, true]
	while open.has(true):
		for k in 4:
			if not open[k]:
				continue
			var to := minf(float(want[k]), float(m[k]) + 0.1)
			if to <= float(m[k]) + 0.001:
				open[k] = false
				continue
			var a: Vector2
			var b: Vector2
			if k < 2:
				var z := (h.y + to + clear) * (1.0 if k == 0 else -1.0)
				a = Vector2(-h.x - m[2] - clear, z)
				b = Vector2(h.x + m[3] + clear, z)
			else:
				var x := (h.x + to + clear) * (-1.0 if k == 2 else 1.0)
				a = Vector2(x, -h.y - m[1] - clear)
				b = Vector2(x, h.y + m[0] + clear)
			var n := maxi(2, ceili(a.distance_to(b) / 0.4))
			for i in n + 1:
				var q := a.lerp(b, float(i) / n)
				if not free.call(at + F[1] * q.x + F[2] * q.y):
					open[k] = false
					break
			if open[k]:
				m[k] = to


## A flight of steps out of the opening at e (on the edge), `out` = the way out: how many steps down to the ground there, or -1.
static func _down(e: Vector2, out: Vector2, y: float, land: Callable, free: Callable) -> int:
	var S: Dictionary = cfg.steps
	var side := out.orthogonal() * float(S.wide) * 0.5
	for n in int(S.most) + 1:
		var foot := e + out * (n * float(S.tread) + 0.12)
		if n > 0 and not [-1.0, 0.0, 1.0].all(func(k: float) -> bool: return free.call(foot + side * k)):
			return -1
		var g := -INF
		for k in [-0.7, 0.0, 0.7]:
			g = maxf(g, land.call(foot + side * k))
		if y - n * float(S.rise) <= g + float(S.rise) * 0.55:
			return n
	return -1


## Steps: before the door, or a little to one side of it; else at the end of the paving before it.
static func _steps(at: Vector2, F: Array, m: Array, y: float, land: Callable, free: Callable) -> Dictionary:
	var S: Dictionary = cfg.steps
	var h: Vector2 = F[0]
	var door: Vector2 = at + F[2] * (h.y + 0.1)
	var w := float(S.wide) * 0.5
	var front: float = h.y + m[0]
	for k: float in [0.0, 0.5, -0.5, 1.0, -1.0]:                  # out of the front
		var x := k * maxf(0.0, h.x - w)
		var e: Vector2 = at + F[1] * x + F[2] * front
		var g: float = land.call(e + F[2] * 0.15)
		var way := {}
		if g > y + float(cfg.level):                             # the hill is higher there: down on to the terrace
			var n := ceili((g - y) / float(S.rise) - 0.3)
			if n <= int(S.most) and n * float(S.tread) + float(S.head) <= float(m[0]) + 0.001 and free.call(e + F[2] * 0.3):
				way = {"kind": "into", "n": n, "y": y + n * float(S.rise), "pts": PackedVector2Array([e + F[2] * 0.5, e, e - F[2] * n * float(S.tread)])}
		else:
			var n := _down(e, F[2], y, land, free)
			if n >= 0:
				way = {"kind": "steps" if n > 0 else "level", "n": n, "y": y, "pts": PackedVector2Array([e + F[2] * (n * float(S.tread) + 0.4), e])}
		if not way.is_empty():
			way.merge({"at": e, "out": F[2], "edge": 0})
			way.pts.append_array(PackedVector2Array([door]))
			return way
	if float(m[0]) < 0.45:
		return {}
	var best := {}
	for sd: int in [-1, 1]:                                       # out of its two ends
		var out: Vector2 = F[1] * sd
		var along: Vector2 = at + F[2] * (front - minf(w, float(m[0]) * 0.5 + 0.1) if float(m[0]) < w * 2.0 else front - w)
		var e: Vector2 = along + out * (h.x + float(m[2 if sd < 0 else 3]))
		if land.call(e + out * 0.15) > y + float(cfg.level):
			continue
		var n := _down(e, out, y, land, free)
		if n >= 0 and (best.is_empty() or n < int(best.n)):
			best = {"kind": "steps" if n > 0 else "level", "n": n, "y": y, "at": e, "out": out, "edge": 3 if sd < 0 else 1,
				"pts": PackedVector2Array([e + out * (n * float(S.tread) + 0.4), e, along + out * minf(h.x, 0.6), door])}
	return best


## A level way in: where the hill beside the building is as high as its floor. (m: that side's paving becomes wide enough to walk on, where there is room.)
static func _level(at: Vector2, F: Array, m: Array, y: float, land: Callable, free: Callable) -> Dictionary:
	var h: Vector2 = F[0]
	var gate := float(cfg.gate)
	var best := {}
	for sd: int in [-1, 1]:
		var k := 2 if sd < 0 else 3
		var mine := m.duplicate()
		var want := m.duplicate()
		want[k] = maxf(float(cfg.aisle), float(m[k]))
		_grow(at, F, mine, want, free)
		if float(mine[k]) < 0.42 or float(mine[0]) < 0.4:
			continue
		var out: Vector2 = F[1] * sd
		var x: float = h.x + mine[k]
		var z: float = h.y + mine[0] - gate * 0.5 - 0.15
		while z >= -h.y - float(mine[1]) + gate * 0.5 + 0.1:
			var e: Vector2 = at + out * x + F[2] * z
			var off := absf(float(land.call(e + out * 0.2)) - y)
			for q: float in [-0.35, 0.35]:                       # (on a steep hill one end of the opening lies a little higher and the other lower)
				off = maxf(off, absf(float(land.call(e + out * 0.2 + F[2] * q * gate)) - y) - float(cfg.tilt))
			var on: bool = off <= float(cfg.level) and free.call(e + out * 0.5) and free.call(e + out * 1.1)
			if on:
				var far: float = h.y - z
				if best.is_empty() or far < float(best.far) - 0.3:
					var mid: float = h.x + mine[k] * 0.5
					var before: float = h.y + minf(mine[0] * 0.5, 0.8)
					var pts := PackedVector2Array([e + out * 0.7, e])
					if z < h.y + 0.2:                                      # (along the building's side, then round its corner)
						pts.append_array(PackedVector2Array([at + out * mid + F[2] * z, at + out * mid + F[2] * before]))
					pts.append_array(PackedVector2Array([at + out * minf(h.x, 0.6) + F[2] * before, at + F[2] * (h.y + 0.1)]))
					best = {"far": far, "m": mine, "way": {"kind": "level", "n": 0, "y": y, "at": e, "out": out, "edge": 3 if sd < 0 else 1, "pts": pts}}
				break
			z -= 0.1
	if best.is_empty():
		return {}
	for k in 4:
		m[k] = best.m[k]
	return best.way


## What is in the way of a terrace, for plan(): all that stands or is planned in the town (QuayTool.world), field terraces being built, ramps and the banks beside steps.
## taken = the approved plots the player gives up for it.
static func town(f: PlotField, s: Dictionary, taken := []) -> Callable:
	var F := frame(s)
	var far: float = (F[0] as Vector2).length() + 7.0
	var at: Vector2 = s.at
	var world: Callable = f.quays().world(at, far, s).stop
	var more := []
	for q in f.terrace_works():
		more.append(PackedVector2Array(q))
	for r in f.ramps().on_ground():
		more.append(PackedVector2Array(Ramps.shape(r, 0.0, 0.3)))
	more.append_array(f.stairs().ground(0.0, 0.3))              # N5
	more = more.filter(func(q: PackedVector2Array) -> bool: return q.size() > 2 and Rect2(at, Vector2.ZERO).grow(far).intersects(_box(q)))
	var tread := float(Terraces.cfg.crops.beside) if Terraces.some else 0.0
	var beside := [Vector2.ZERO, Vector2(tread, 0), Vector2(-tread, 0), Vector2(0, tread), Vector2(0, -tread)] if Terraces.some else []
	var given := taken.map(func(q: Dictionary) -> PackedVector2Array: return Geometry2D.offset_polygon(PackedVector2Array(q.poly), 0.5)[0])
	return func(p: Vector2) -> String:
		var t: String = world.call(p)
		if t != "" and not (t in ["house", "plot you approved"] and given.any(func(q: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, q))):
			return t
		if Levelling.on_pad(p):
			return "pad"
		for q: PackedVector2Array in more:
			if Geometry2D.is_point_in_polygon(p, q):
				return "works"
		for o: Vector2 in beside:                                # (his planted ground stays his: the paving leaves it, and the strip beside paving that people tread down)
			if Terraces.planted_at(p + o):
				return "crop"
		return ""


static func _box(q: PackedVector2Array) -> Rect2:
	var r := Rect2(q[0], Vector2.ZERO)
	for p in q:
		r = r.expand(p)
	return r


## A building gets its stand (when it is placed, or once for one from an older save).
static func give(f: PlotField, s: Dictionary, taken := []) -> void:
	s["own_stand"] = plan(s, func(p: Vector2) -> float: return PlotField.height(p.x, p.y), town(f, s, taken)) if PlotField.hill else {}
	if has(s):
		s["y"] = float(s.own_stand.y)
		s.erase("base_low")


## The buildings of an older save that do not know yet how they stand. True: the ground has changed.
static func give_all(f: PlotField) -> bool:
	var any := false
	for s in f.services:
		if not s.has("own_stand") and knows(s):
			give(f, s)
			any = any or has(s)
			if has(s):
				Levelling.stands.append(pad(s))
				Levelling.pads_new()
	return any


# ---------------------------------------------------------------- who walks there

## The steps, for PlotField.stand_height: [the head, the way down, how long, half how wide, the height at the head, tread, rise], or [].
static func flight(s: Dictionary) -> Array:
	var W: Dictionary = s.own_stand.way
	if W.is_empty() or int(W.n) == 0:
		return []
	var S: Dictionary = cfg.steps
	var into := str(W.kind) == "into"
	return [W.at, -(W.out as Vector2) if into else W.out, int(W.n) * float(S.tread), float(S.wide) * 0.5, float(W.y), float(S.tread), float(S.rise)]


## Somebody's way that ends (or begins) at a building on a terrace: round its walls and in by its steps or its level way. {} = nothing changes.
## stands = the middle of each such building -> it.
static func walked(path: PackedVector2Array, stands: Dictionary) -> Dictionary:
	if stands.is_empty() or path.size() < 2:
		return {}
	var a := path[0]
	var e := path[path.size() - 1]
	var out := path
	if stands.has(e):
		out = _in(out, stands[e])
	if stands.has(a):
		out = out.duplicate()
		out.reverse()
		out = _in(out, stands[a])
		out.reverse()
	if out == path:
		return {}
	out = Movers._fine(out)
	var cum := PackedFloat32Array([0.0])
	for i in range(1, out.size()):
		cum.append(cum[i - 1] + out[i].distance_to(out[i - 1]))
	return {"path": out, "cum": cum}


static func _in(path: PackedVector2Array, s: Dictionary) -> PackedVector2Array:
	var W: Dictionary = s.own_stand.way
	if W.is_empty():
		return path
	var all: PackedVector2Array = (s.own_stand.poly as PackedVector2Array).duplicate()
	if str(W.kind) == "steps":                                  # (round its steps too, to their foot)
		var foot: Vector2 = W.at + (W.out as Vector2) * (int(W.n) * float(cfg.steps.tread) - 0.3)
		var side := (W.out as Vector2).orthogonal() * float(cfg.steps.wide) * 0.5
		all.append_array(PackedVector2Array([foot - side, foot + side]))
		all = Geometry2D.convex_hull(all)
		all.remove_at(all.size() - 1)
	var near := Geometry2D.offset_polygon(all, 0.35)
	if near.is_empty():
		return path
	var i := path.size() - 2
	while i > 0 and Geometry2D.is_point_in_polygon(path[i], near[0]):
		i -= 1
	if Geometry2D.is_point_in_polygon(path[i], near[0]):          # (all of it is on the terrace)
		return path
	var out := path.slice(0, i + 1)
	var to: Vector2 = W.pts[0]
	out.append_array(_round(path[i], to, near[0]))
	out.append_array(W.pts)
	out.append(path[path.size() - 1])
	return out


## The corners somebody goes round on the way from p to q, both outside the outline: the shorter way about.
static func _round(p: Vector2, q: Vector2, poly: PackedVector2Array) -> PackedVector2Array:
	if not _crosses(p, q, poly):
		return PackedVector2Array()
	var big := Geometry2D.offset_polygon(poly, 0.2)
	if big.is_empty():
		return PackedVector2Array()
	var ring: PackedVector2Array = big[0]
	var n := ring.size()
	var best := PackedVector2Array()
	var least := INF
	for from in n:
		if _crosses(p, ring[from], poly):
			continue
		for by: int in [1, -1]:
			var got := PackedVector2Array()
			var d := p.distance_to(ring[from])
			for k in n:
				var c := ring[posmod(from + by * k, n)]
				if k > 0:
					d += got[k - 1].distance_to(c)
				got.append(c)
				if not _crosses(c, q, poly):
					if d + c.distance_to(q) < least:
						least = d + c.distance_to(q)
						best = got
					break
	return best


static func _crosses(p: Vector2, q: Vector2, poly: PackedVector2Array) -> bool:
	for i in poly.size():
		if Geometry2D.segment_intersects_segment(p, q, poly[i], poly[(i + 1) % poly.size()]) != null:
			return true
	return false


## Beside a lane on a slope: how far back from its edge the building goes, so that the terrace has room before the door (at least `gap`, as on level ground). out = away from the lane.
static func set_back(f: PlotField, s: Dictionary, out: Vector2, gap: float) -> Vector2:
	var near: Vector2 = s.at
	var F := frame(s)
	if (F[2] as Vector2).dot(-out) < 0.7:                       # (turned by hand: its door looks another way)
		return near
	var lo := INF
	var hi := -INF
	for x: int in [-1, 0, 1]:
		for z: int in [-1, 0, 1]:
			var p: Vector2 = near + F[1] * F[0].x * x + F[2] * F[0].y * z
			lo = minf(lo, PlotField.height(p.x, p.y))
			hi = maxf(hi, PlotField.height(p.x, p.y))
	if hi - lo <= float(cfg.from):
		return near
	var clear := float(Households.cfg.services.clear)
	var land := func(p: Vector2) -> float: return PlotField.height(p.x, p.y)
	var want := _front(s, F, near, (lo + hi) * 0.5, land) + float(cfg.clear) + 0.1
	var keep := f.plots.half_w + float(Quay.cfg.lane_keep)
	var best := near
	var most := 0.0
	for i in 14:                                                # (a lane that bends comes nearer at one end of the front than in its middle: a little further back then)
		var at := near + out * i * 0.4
		var own := PlotField.turned_rect(at, F[0].x + clear, F[0].y + clear, atan2(F[2].x, F[2].y))
		if f.plots.houses.any(func(h: Dictionary) -> bool: return (h.poly[0] as Vector2).distance_squared_to(at) < 1600.0 and Plots._overlap(h.poly, own)) \
				or f.services.any(func(o: Dictionary) -> bool: return (o.at as Vector2).distance_squared_to(at) < 3600.0 and PlotField.service_shapes(o).any(func(q): return Plots._overlap(q, own))):
			break
		var room := want
		for x: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			room = minf(room, float(f.plots.nearest(at + F[1] * F[0].x * x + F[2] * F[0].y).dist) - keep)
			if float(f.plots.nearest(at + F[1] * F[0].x * x - F[2] * F[0].y).dist) < f.plots.half_w + gap:   # (another lane behind it)
				room = -INF
		if room > most + 0.05:
			most = room
			best = at
		if room >= want or is_inf(room):
			break
	return best
