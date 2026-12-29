class_name ComesIn
extends RefCounted
## N35 (28 Dec 2026): a boat comes in to its place like a boat: it loses its way over the last metres, begins a wide bend early, its stern slides outwards in it, it goes
## straight in at the end, touches softly and rocks. Rules only: nothing here draws. Numbers: data/comes_in.json.
## Two things, both for boats whose course is a row of points and whose time is a share of a leg (FishTrips.gone):
##   gone()  how much of its way is behind it at a moment of the leg. It is there at the same second as before.
##   bend()  the last piece of a course laid anew, clear of decks, walls, shallow water and the boats at their places; pose() reads it.

static var cfg := {}
static var _hard := []                     # everything solid in the water, and for which set of places
static var _hard_for := []
static var spent := [0, 0, 0, 0]            # how long looking for one took: the last, how many, the longest, all (microseconds; for the test)
static var _bends := {}                    # what was found: for this course, this place and these neighbours


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/comes_in.json"))


## A new town (NewGame): nothing found for the old one.
static func reset() -> void:
	_bends = {}
	_hard = []
	_hard_for = []
	_asked = []
	_pace = Vector2.ZERO
	spent = [0, 0, 0, 0]


static func on() -> bool:
	ready()
	return not OS.get_cmdline_user_args().has(str(cfg.off))


# ------------------------------------------------------------------ how fast

## How long the slow end of a leg is and how fast the boat goes before it: [metres of the slow end, speed]; [0, 0]: too short a way for one.
## secs, metres: the leg; gather: the share of it in which it gathers way.
static func pace(secs: float, metres: float, gather: float, kind: String) -> Vector2:
	var S: Dictionary = cfg.slows
	var v0 := float(S.touches)
	var usual := metres / maxf(0.001, secs * (1.0 - gather))
	for share in [1.0, 0.8, 0.6, 0.45, 0.3]:
		var d: float = maxf(float(S.way.get(kind, S.way.gozzo)), usual * float(S.seconds)) * share
		var a := metres - d
		var b := secs * (1.0 - gather * 0.5)
		if a < usual * secs * gather * 0.5:
			continue
		var p := b * v0 - 2.0 * d - a                            # (the way: v·(b - 2d/(v + v0)) + d = metres)
		var v := (-p + sqrt(p * p + 4.0 * b * a * v0)) / (2.0 * b)
		if v <= usual * float(S.faster) and v > v0 and secs * gather + 2.0 * d / (v + v0) < secs:
			return Vector2(d, v)
	return Vector2.ZERO


static var _asked := []
static var _pace := Vector2.ZERO

## FishTrips.gone with that slow end.
static func gone(t: float, gather: float, secs: float, metres: float, kind := "gozzo") -> float:
	if gather <= 0.0 or t <= 0.0 or t >= 1.0 or not on():
		return FishTrips.gone(t, gather)
	if _asked != [secs, metres, gather, kind]:                  # (asked many times over for one and the same leg)
		_asked = [secs, metres, gather, kind]
		_pace = pace(secs, metres, gather, kind)
	var p := _pace
	if p.x <= 0.0:
		return FishTrips.gone(t, gather)
	var now := t * secs
	var g := secs * gather
	if now < g:
		return p.y * now * now / (2.0 * g) / metres
	var v0 := float(cfg.slows.touches)
	var slow := 2.0 * p.x / (p.y + v0)
	var left := secs - now
	if left > slow:
		return p.y * (now - g * 0.5) / metres
	var go := v0 * left + (p.y - v0) * left * left / (2.0 * slow)
	var P: Array = cfg.slows.push
	var from := float(P[1]) + float(P[2])
	if p.y < float(cfg.slows.rowed) and slow > from + 1.5 and left > float(P[1]):   # the last pull: it has lost a little more way before it
		go += float(P[0]) * smoothstep(float(P[1]), from, left) * (1.0 - smoothstep(from, slow, left))
	return 1.0 - go / metres


## The same as the moment at which FishTrips.gone has it there (RopeToss.slowed does so for a boat whose rope is tossed). w: how its course ends (bend), or {}. tossed: ph is
## such a moment already, of a boat whose rope is tossed: only its new end is reckoned in.
static func when(w: Dictionary, ph: float, from: float, to: float, day_s: float, gather: float, metres: float, kind := "gozzo", tossed := false) -> float:
	if ph <= from or ph >= to:
		return ph
	var t := (ph - from) / (to - from)
	var u := old_share(w, FishTrips.gone(t, gather), metres) if tossed else behind(w, t, gather, (to - from) * day_s, metres, kind)
	return minf(to - 0.0000001, from + RopeToss.ungone(u, gather) * (to - from))


## The same for a course whose end is laid anew (`w`, or {}): the share of the old course, `metres` long, that is behind it, so that its speed is right on the new piece, too.
static func behind(w: Dictionary, t: float, gather: float, secs: float, metres: float, kind := "gozzo") -> float:
	if w.is_empty():
		return gone(t, gather, secs, metres, kind)
	var all := metres - float(w.long) + float(w.len)
	return old_share(w, gone(t, gather, secs, all, kind), metres)


static func old_share(w: Dictionary, u: float, metres: float) -> float:
	if w.is_empty():
		return u
	var left := (1.0 - u) * (metres - float(w.long) + float(w.len))
	return 1.0 - (left * float(w.long) / float(w.len) if left < float(w.len) else left - float(w.len) + float(w.long)) / metres


## The seconds that slow end costs a boat that keeps its usual speed until then.
static func costs(metres: float, speed: float, kind := "gozzo") -> float:
	if not on():
		return 0.0
	var d := minf(maxf(float(cfg.slows.way.get(kind, 15.0)), speed * float(cfg.slows.seconds)), metres * 0.5)
	return maxf(0.0, 2.0 * d / (speed + float(cfg.slows.touches)) - d / speed)


# ------------------------------------------------------------------ which way

## The end of a course laid anew. course: the way to its place, the place last; yaw: how it lies there; kind: which boat; hard: outlines it must keep off (HarbourMaster.solid);
## deep: Callable(Vector2) -> may its hull be here. {} when there is no better way than the old one. Else {"long": metres before the place at which it leaves its course,
## "len": metres of the new way from there, "at", "yaw": a moment every `step` metres}.
static func bend(course: PackedVector2Array, yaw: float, kind: String, hard: Array, deep: Callable, sides := false) -> Dictionary:
	ready()
	if course.size() < 2:
		return {}
	var B: Dictionary = cfg.bend
	var size := Mooring.size_of(kind)
	var here := course[-1]
	var h := Vector2(sin(yaw), cos(yaw))
	var total := BoatRoutes.length(course)
	for asides: Array in ([[0], B.aside.slice(1)] if sides else [[0]]):   # (straight in, if it can)
		var tries := []
		for from: float in B.from:
			if from > total * 0.8:
				continue
			var u := (total - from) / total
			var a: Vector2 = BoatRoutes.along(course, u).at
			var t: Vector2 = (BoatRoutes.along(course, u + 0.5 / total).at - BoatRoutes.along(course, u - 2.5 / total).at).normalized()
			for m: float in B.straight[kind]:
				for deg: float in asides:
					var e := h.rotated(deg_to_rad(deg))
					var b := here - e * m
					var d := a.distance_to(b)
					if d < 2.0:
						continue
					for pull: float in B.pull:
						var c := [a, a + t * d * minf(pull, 0.9), b - e * d * pull, b, here]
						tries.append([maxf(0.0, _sharp(c) * float(B.radius[kind]) - 1.0) + absf(deg) * 0.006 - m * 0.012 - from * 0.008 + pull * 0.1, c, from])
		tries.sort_custom(func(x, y): return x[0] < y[0])
		for keeps: float in [float(B.keeps), 0.05]:
			var n := 0
			for w in tries:
				n += 1
				if n > 40 or float(w[0]) > 3.0:                      # (tighter than any boat turns: rather as it was)
					break
				if not _may(w[1], size, hard, deep, keeps):
					continue
				var out := _laid(w[1], float(w[2]), yaw, size)
				if _clear(out, size, hard, deep, keeps):
					return out
	return {}


## How sharp its sharpest piece is (one over metres).
static func _sharp(c: Array) -> float:
	var most := 0.0
	var a: Vector2 = c[0]
	var was := Vector2.ZERO
	for i in range(1, 11):
		var p := (c[0] as Vector2).bezier_interpolate(c[1], c[2], c[3], i / 10.0)
		var d := p - a
		if was != Vector2.ZERO:
			most = maxf(most, absf(was.angle_to(d)) / maxf(0.05, (was.length() + d.length()) * 0.5))
		was = d
		a = p
	return most


## A quick look first, at its middle and its bow only: most ways that will not do are out by that.
static func _may(c: Array, size: Vector2, hard: Array, deep: Callable, keeps: float) -> bool:
	var r := size.y * 0.5 + keeps * 0.5
	var was: Vector2 = c[0]
	for i in range(1, 15):
		var p: Vector2 = (c[0] as Vector2).bezier_interpolate(c[1], c[2], c[3], i / 14.0)
		var bow := p + (p - was).normalized() * size.x * 0.34
		was = p
		if not deep.call(p):
			return false
		for o in hard:
			if (o.c as Vector2).distance_to(p) > float(o.r) + size.x * 0.5:
				continue
			var poly: Array = o.p
			for q: Vector2 in [p, bow]:
				var least := INF
				var inside := true
				var side := 0.0
				for j in poly.size():
					var a: Vector2 = poly[j]
					var b: Vector2 = poly[(j + 1) % poly.size()]
					least = minf(least, Geometry2D.get_closest_point_to_segment(q, a, b).distance_squared_to(q))
					var s := signf((b - a).cross(q - a))
					inside = inside and (side == 0.0 or s == side)
					side = s
				if inside or least < r * r * 0.8:
					return false
	return true


static func _laid(c: Array, from: float, yaw: float, size: Vector2) -> Dictionary:
	var pts := PackedVector2Array()
	var fine := 40
	for i in fine + 1:
		pts.append((c[0] as Vector2).bezier_interpolate(c[1], c[2], c[3], float(i) / fine))
	pts.append(c[4])
	var long := BoatRoutes.length(pts)
	var n := maxi(4, int(ceil(long / float(cfg.bend.step))))
	var at := PackedVector2Array()
	var k := 0
	var run := 0.0
	for i in n + 1:
		var goal := long * i / n
		while k < pts.size() - 2 and run + pts[k].distance_to(pts[k + 1]) < goal:
			run += pts[k].distance_to(pts[k + 1])
			k += 1
		at.append(pts[k].lerp(pts[k + 1], clampf((goal - run) / maxf(0.0001, pts[k].distance_to(pts[k + 1])), 0.0, 1.0)))
	var S: Dictionary = cfg.slides
	var ahead := int(round(size.x * float(S.ahead) / long * n))
	var way := PackedFloat32Array()
	for i in n + 1:                                             # the way it goes there
		var d := at[mini(n, i + 1)] - at[maxi(0, i - 1)]
		way.append(atan2(d.x, d.y))
	var yaws := PackedFloat32Array()
	var last := way[n]
	var swings := float(cfg.bend.swings)
	for i in n + 1:                                             # and the way it points: to where it will be going a little later, eased in at the beginning
		var lead := clampf(angle_difference(way[i], way[mini(n, i + ahead)]), -deg_to_rad(float(S.most)), deg_to_rad(float(S.most)))
		var y := way[i] + lead * smoothstep(0.0, 5.0, long * i / n)
		y += angle_difference(last, yaw) * smoothstep(swings, 0.4, long * (n - i) / n)
		yaws.append(y)
	yaws[n] = yaw
	var wide := int(round(size.x * float(S.eases) / long * n))   # and it comes round and stops coming round little by little: a hull is heavy
	for go in 2:
		var was := yaws.duplicate()
		for i in range(1, n):
			var r := mini(wide, mini(i, n - i))
			var all := 0.0
			for j in range(i - r, i + r + 1):
				all += angle_difference(was[i], was[j])
			yaws[i] = was[i] + all / (2 * r + 1)
	return {"long": from, "len": long, "at": at, "yaw": yaws, "size": size}


static func _clear(w: Dictionary, size: Vector2, hard: Array, deep: Callable, keeps: float) -> bool:
	var n: int = w.at.size()
	var r := size.y * 0.5 + keeps
	var step := maxi(1, int(1.0 / float(cfg.bend.step)))
	var i := n - 1
	while i >= 0:
		var p: Vector2 = w.at[i]
		var d := Vector2(sin(w.yaw[i]), cos(w.yaw[i]))
		var near := i >= n - 1 - 2 * step                         # at its very place it lies as the harbour master put it
		if not near and not deep.call(p):
			return false
		if not near:
			for o in hard:
				if (o.c as Vector2).distance_to(p) > float(o.r) + size.x * 0.5 + 1.0:
					continue
				for z in [-0.36, 0.0, 0.36]:
					var q: Vector2 = p + d * size.x * float(z)
					var poly: Array = o.p
					var inside := true
					var side := 0.0
					for j in poly.size():
						var a: Vector2 = poly[j]
						var b: Vector2 = poly[(j + 1) % poly.size()]
						if Geometry2D.get_closest_point_to_segment(q, a, b).distance_to(q) < r * (1.0 if z == 0.0 else 0.8):
							return false
						var s := signf((b - a).cross(q - a))
						if side != 0.0 and s != 0.0 and s != side:
							inside = false
						side = s if s != 0.0 else side
					if inside:
						return false
		i -= step
	return true


## Where it is on such a bend with `left` metres of its old course still to go (left <= long): {"at", "yaw"}. before: how the old course has it point where it leaves it.
static func pose(w: Dictionary, left: float, before: float) -> Dictionary:
	var n: int = w.at.size() - 1
	var x := clampf(1.0 - left / float(w.long), 0.0, 1.0) * n
	var i := mini(int(x), n - 1)
	var yaw: float = lerp_angle(w.yaw[i], w.yaw[i + 1], x - i)
	return {"at": (w.at[i] as Vector2).lerp(w.at[i + 1], x - i), "yaw": lerp_angle(before, yaw, smoothstep(0.0, 0.3, x / n))}


## How sharply it turns there: degrees in each metre, + = to its left (its yaw grows).
static func turns(w: Dictionary, left: float) -> float:
	var n: int = w.at.size() - 1
	var i := clampi(int((1.0 - left / float(w.long)) * n), 1, n - 2)
	var d: float = (w.at[i - 1] as Vector2).distance_to(w.at[i + 1])
	return rad_to_deg(angle_difference(w.yaw[i - 1], w.yaw[i + 1])) / maxf(0.05, d)


# ------------------------------------------------------------------ the touch

## So many real seconds after it touched: x = how far it leans (radians), y = metres it has come off again. fast: how many times the normal speed the day runs.
static func rock(since: float, fast: float) -> Vector2:
	ready()
	var T: Dictionary = cfg.touch
	if since < 0.0 or since > float(T.lasts) or fast > float(T.fastest) or not on():
		return Vector2.ZERO
	var much := exp(-since / float(T.dies)) * smoothstep(0.0, 0.25, since) * smoothstep(float(T.lasts), float(T.lasts) - 1.5, since)
	return Vector2(deg_to_rad(float(T.roll)) * sin(TAU * since / float(T.beats)), float(T.back) * (0.5 - 0.5 * cos(TAU * since / float(T.beats) * 0.6))) * much


# ------------------------------------------------------------------ in the town

## The bend into this place for a boat on this course (found once, then kept). sp: the place (Mooring.spot), or {"at", "yaw", "how"}; own: names of places that are its own.
static func into(f: PlotField, course: PackedVector2Array, sp: Dictionary, kind: String, own: Array) -> Dictionary:
	if not on() or course.size() < 2:
		return {}
	var hm := f.moorings()
	var now := [f.get_instance_id(), hm.version]
	var key := hash([course, sp.at, sp.yaw, kind, now])
	if _bends.has(key):
		return _bends[key]
	if _bends.size() > 200:
		_bends.clear()
	var here: Vector2 = sp.at
	if _hard_for != now:
		_hard_for = now
		_hard = []
		for h in hm.hosts():
			for q in Piers.shapes(h.line, 0.0):
				_hard.append(["", HarbourMaster.solid(Array(q))])
		for s in f.services:
			if str(s.kind) == "dockhouse" and s.has("dir") and not s.has("site"):
				_hard.append(["", HarbourMaster.solid(Array(PlotField.dockhouse_rect(s, 0.0)))])
		for k in hm.spots:
			var o: Dictionary = hm.spots[k]
			if not o.poly.is_empty():
				var z := Mooring.size_of(o.kind)
				_hard.append([k, HarbourMaster.solid(HarbourMaster.hull(o.at, Vector2(sin(o.yaw), cos(o.yaw)), z.x, z.y))])
	var hard := []
	for o in _hard:
		if (o[1].c as Vector2).distance_to(here) < float(o[1].r) + 48.0 and not o[0] in own:
			hard.append(o[1])
	var need := 0.45 if kind == "gozzo" else 0.8
	var blocks := f.sea_blocks()
	var beach := str(sp.get("how", "")) in ["beach", "ramp"]
	var deep := func(p: Vector2) -> bool:
		if beach and p.distance_to(here) < 8.0:
			return true
		return PlotField.height(p.x, p.y) < -need and not Mooring.within(blocks, p)
	var t0 := Time.get_ticks_usec()
	var w := bend(course, float(sp.yaw), kind, hard, deep, kind != "gozzo")
	spent = [Time.get_ticks_usec() - t0, spent[1] + 1, maxi(spent[2], Time.get_ticks_usec() - t0), spent[3] + Time.get_ticks_usec() - t0]
	_bends[key] = w
	return w
