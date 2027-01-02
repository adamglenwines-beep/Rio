class_name Movers
extends RefCounted
## Follow-on D (v1.154): placeholder movers. Rules only (no drawing): which trips happen in a day,
## the way each one takes along the lanes, and where every mover is at an hour. Numbers in
## data/movers.json. A trip: {"kind": "people"/"mule"/"cart", "path": PackedVector2Array, "len",
## "cum": PackedFloat32Array, "start": when it leaves, "stay": how long at the far end, "end", "speed": metres a second on the level,
## "go" and "home": how many seconds the way out and the way back take (DEMO-EFFORT3: each its own, a climb is slow; go_of, home_of)}.
## v1.277: times are seconds since dawn at the slow speed (Coin.clock), not hours: the night's hours pass quickly, and
## nobody should run because of it. The hours in movers.json are turned into seconds by secs().

static var cfg := {}
static var pace := 1.0                 # v1.277: Menu, Movers: slower or faster than movers.json's speed


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/movers.json"))


## v1.277: the next slower (-1) or faster (1) pace of movers.json "paces".
static func step_pace(by: int) -> void:
	ready()
	var P: Array = cfg.paces
	var at := 0
	for i in P.size():
		if absf(float(P[i]) - pace) < absf(float(P[at]) - pace):
			at = i
	pace = float(P[clampi(at + by, 0, P.size() - 1)])


## v1.277: how fast this kind walks, in metres a second at the slow game speed.
static func speed_of(kind: String) -> float:
	ready()
	return maxf(0.1, float(cfg.speed.get(kind, 4.0)) * pace)


## v1.277: the second of the day (as Coin.clock) at which the clock shows `hour` (from dawn on).
static func secs(hour: float) -> float:
	Coin.ready()
	var D: Dictionary = Coin.cfg.day
	var day_s := float(Coin.cfg.rent.every_seconds)
	var nf := clampf(float(D.night_from), 0.05, 1.0)
	var dawn := float(D.dawn_hour)
	var dusk := float(D.dusk_hour)
	if hour <= dusk:
		return maxf(0.0, (hour - dawn) / (dusk - dawn) * nf * day_s)
	return (nf + (hour - dusk) / (dawn + 24.0 - dusk) * (1.0 - nf)) * day_s


## The way from a to b along the lanes of `hh` (a Households whose lanes are set), door to door:
## the least-effort path over the lane points (Dijkstra). Empty if no lane joins them.
static func route(hh: Households, a: Vector2, b: Vector2, max_grade := -1.0) -> PackedVector2Array:
	var Da := hh.door_at(a)                                   # KA9: to the door of a building on a quay, and out of it
	var Db := hh.door_at(b)
	if Da.size() + Db.size() > 0:
		var w := route(hh, a if Da.is_empty() else Da[1], b if Db.is_empty() else Db[1], max_grade)
		if w.size() > 1 and not Da.is_empty():
			w.insert(0, Da[2])
		if w.size() > 1 and not Db.is_empty():
			w.append(Db[2])
		return w
	var ya := hh.y_of(a)                                     # W1: at the height they stand (0 before)
	var As: Array = hh.hooks(a, ya)                          # R3: on to every lane network in reach, at both ends
	var Bs: Array = hh.hooks(b, hh.y_of(b))
	if As.is_empty() or Bs.is_empty():
		return PackedVector2Array()
	var tree := hh.tree_from(a, ya, max_grade)              # v1.274: one search from each door, kept with the lanes
	var dist: PackedFloat64Array = tree[0]
	var prev: PackedInt32Array = tree[1]
	var B := [-1, INF]
	var be := INF
	for hk in hh.own_hooks(Bs, b):
		if dist[int(hk[0])] + float(hk[1]) < be and Households.takes(hk, max_grade):
			be = dist[int(hk[0])] + float(hk[1])
			B = hk
	if int(B[0]) < 0:
		return PackedVector2Array()
	var rev := PackedVector2Array([b])
	var j := int(B[0])
	rev.append_array(hh.between(b, j, Bs))                      # P1: round the water, where the straight way to the lane is not dry
	var first := j
	while j >= 0:
		rev.append(hh._p[j])
		first = j
		j = prev[j]
	var way_on := hh.between(a, first, As).duplicate()         # (a copy: it is the kept one, and turned round in there every second way out led back and forth, through the houses: O11)
	way_on.reverse()
	rev.append_array(way_on)
	rev.append(a)
	rev.reverse()
	if not hh._grounds.is_empty():                            # W1: straight across where nothing stands between, no sharp corners, and not into the stall
		for G: OpenGround in hh._grounds:
			if G.outline.size() > 2 and G.away(a) <= float(OpenGround.cfg.reach) and G.away(b) <= float(OpenGround.cfg.reach) and hh.steps_on(a, G) and hh.steps_on(b, G) and (hh._ramped.is_empty() or not hh.through_ramp(a, b)) and G.sees(G.from(a), G.from(b), G.inside(G.from(a)), G.inside(G.from(b))):
				rev = PackedVector2Array([a, G.from(a), G.from(b), b])
				break
		return OpenGround.smooth(rev, hh._grounds)
	return rev


## v1.278: a way with a point at least every `step` metres, so that heights and walls along it are felt.
static func _fine(p: PackedVector2Array, step := 0.6) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in p.size():
		if i > 0:
			var n := int(ceil(p[i].distance_to(p[i - 1]) / step))
			for k in range(1, n):
				out.append(p[i - 1].lerp(p[i], float(k) / n))
		if out.is_empty() or out[out.size() - 1].distance_to(p[i]) > 0.01:
			out.append(p[i])
	return out


## W1: each house has its own place at the well, up to a third of the way round it from where it arrives, and turns to face it.
static func _round_the_well(hh: Households, home: Vector2, well: Vector2, p: PackedVector2Array) -> PackedVector2Array:
	for G: OpenGround in hh._grounds:
		if G.outline.size() < 3 or not G.has(well):
			continue
		var k := -1
		for i in G.raws.size():
			if Geometry2D.is_point_in_polygon(well, G.raws[i]):
				k = i
		if k < 0:
			return p
		var turn := (absf(float(hash(home) % 1000)) / 1000.0 - 0.5) * float(OpenGround.cfg.well_spread)
		var out := (p[p.size() - 1] - well).normalized().rotated(turn)
		for i in G.grown[k].size():
			var q = Geometry2D.segment_intersects_segment(well, well + out * 9.0, G.grown[k][i - 1], G.grown[k][i])
			if q == null:
				continue
			var spot: Vector2 = q + out * 0.05
			if not G.has(spot) or not G.inside(spot).is_empty():
				return p
			var w := _fine(route(hh, home, spot))
			if w.size() < 2:
				return p
			w.append(spot - out * 0.12)
			return w
	return p


## P1: the way for somebody who goes there though no lane joins the two: over open ground, round the water. Set by the game.
static var across := Callable()
static var EVEN := PackedFloat32Array()      # DEMO-EFFORT3: the effort of a way that is walked at one even pace (along)


static func _trip(kind: String, path: PackedVector2Array, start: float, stay: float, short := 0.0) -> Dictionary:
	var cum := PackedFloat32Array([0.0])
	for i in range(1, path.size()):
		cum.append(cum[i - 1] + path[i].distance_to(path[i - 1]) * preload("res://scripts/stair_round.gd").metre(path[i], path[i - 1]))      # (ST3: slower on a spiral)
	var far := maxf(0.5, cum[cum.size() - 1] - short)         # v1.278: they stop a step or two before the well or the stall, not in it
	var t := {"kind": kind, "path": path, "cum": cum, "len": far, "wish": [secs(start), secs(start + stay) - secs(start)]}
	_fit(t, far / speed_of(kind), far / speed_of(kind))       # (as if all were level: climbs() times it again once the heights along it are known)
	return t


## When a trip leaves, how long it stays and when it is home, if the way out takes `go` seconds and the way back `home` at the usual pace.
static func _fit(t: Dictionary, go: float, home: float) -> void:
	var speed := speed_of(t.kind)
	var t0 := float(t.wish[0])
	var rest := float(t.wish[1])
	var walk := go + home
	var day_s := float(Coin.cfg.rent.every_seconds)
	var least := float(cfg.get("least_stay", 6.0))            # v1.290: a way too long for the day at this pace is walked just fast enough to be home by dawn
	var last := day_s
	if RealCarry.on:                                          # RC3: home by home_by where the daylight allows; a longer way is walked into the night, never faster
		last = day_s if RealCarry.night_looks_only else secs(float(RealCarry.cfg.others.home_by))
		if rest + walk > last:
			last = minf(day_s, rest + walk)
	if walk > day_s - least:
		var quick := walk / maxf(1.0, day_s - least)
		speed *= quick
		go /= quick
		home /= quick
		walk = go + home
	if t0 + rest + walk > last:                               # home before the next dawn: it leaves earlier, and if need be stays less
		t0 = maxf(0.0, last - rest - walk)
		rest = clampf(last - t0 - walk, 0.0, rest)
	if t.has("ready"):                                        # DEMO-LOGI: a straight good: the picking is done when the plan has it lie at the trees (day): he leaves so much earlier
		var done := float(t.ready)
		t0 = maxf(0.0, done - go - rest)
		rest = maxf(0.0, done - go - t0)
		home = 0.0                                              # (he does not walk home with it)
	t.merge({"start": t0, "stay": rest, "speed": speed, "go": go, "home": home, "end": t0 + go + rest + home}, true)


## DEMO-EFFORT3 (3 Jan 2027, Adam: "climbing is slower than going down. Going down costs nothing extra"): how much effort lies behind each point of a way, by the carriers' own rule
## (Track.effort_of: metres, and households.json effort.climb for each metre up, effort.down for each metre down): {"out_e": on the way out, from its beginning, "home_e": on the way
## back, from that point to its beginning (what goes down on the way out is the climb home)}. ys = the height at each point.
static func efforts(cum: PackedFloat32Array, ys: PackedFloat32Array) -> Dictionary:
	Households.ready()
	var climb := float(Households.cfg.effort.climb)
	var down := float(Households.cfg.effort.get("down", climb))
	var out_e := PackedFloat32Array([0.0])
	var home_e := PackedFloat32Array([0.0])
	out_e.resize(cum.size())
	home_e.resize(cum.size())
	var a := 0.0
	var b := 0.0
	for i in range(1, cum.size()):
		var m := cum[i] - cum[i - 1]
		var d := ys[i] - ys[i - 1] if i < ys.size() else 0.0
		a += m + (d * climb if d > 0.0 else -d * down)
		b += m + (d * down if d > 0.0 else -d * climb)
		out_e[i] = a
		home_e[i] = b
	return {"out_e": out_e, "home_e": home_e}


## DEMO-EFFORT3: the heights along this trip's way are known now ("ys"; MoversView._build): the way out and the way back each get the time a carrier would take, and the trip is fitted into the
## day again. On the level and going down he keeps the usual pace.
static func climbs(t: Dictionary) -> void:
	if not t.has("ys") or not t.has("wish"):
		return
	if not t.has("out_e"):
		t.merge(efforts(t.cum, t.ys))
	_fit(t, _read(t.cum, t.out_e, float(t.len)) / speed_of(t.kind), _read(t.cum, t.home_e, float(t.len)) / speed_of(t.kind))


## What stands in `b` where `a` (which only grows) is at x.
static func _read(a: PackedFloat32Array, b: PackedFloat32Array, x: float) -> float:
	var i := clampi(a.bsearch(x), 1, a.size() - 1)
	return lerpf(b[i - 1], b[i], clampf((x - a[i - 1]) / maxf(0.0001, a[i] - a[i - 1]), 0.0, 1.0))


## The seconds of a trip's way out, and of its way back. (A way without them, as LiveView and the feast keep theirs: one even pace, the same both ways.)
static func go_of(t: Dictionary) -> float:
	return maxf(0.01, float(t.go) if t.has("go") else float(t.len) / maxf(0.1, float(t.speed)))


static func home_of(t: Dictionary) -> float:
	return maxf(0.01, float(t.home) if t.has("home") else float(t.len) / maxf(0.1, float(t.speed)))


## How many metres from the beginning of his way somebody is who has walked `e` of `all` seconds: on the way out (back = false), or home from `far` metres out. effort: the way's "out_e" or
## "home_e" (empty = an even pace).
static func along(cum: PackedFloat32Array, effort: PackedFloat32Array, far: float, e: float, all: float, back: bool) -> float:
	var u := clampf(e / all, 0.0, 1.0)
	if effort.is_empty():
		return (1.0 - u if back else u) * far
	if u <= 0.0 or u >= 1.0:
		return far if back == (u <= 0.0) else 0.0
	return minf(far, _read(effort, cum, _read(cum, effort, far) * (1.0 - u if back else u)))


static func day_way(hh: Households, a: Vector2, b: Vector2, grade: float) -> PackedVector2Array:
	var _fn := FreezeLog.now()
	hh.hooks(a, hh.y_of(a))
	hh.hooks(b, hh.y_of(b))
	_fn = FreezeLog.fine("trips: on to the lanes", _fn)
	hh.tree_from(a, hh.y_of(a), grade)
	_fn = FreezeLog.fine("trips: tree", _fn)
	var out := _fine(route(hh, a, b, grade))
	FreezeLog.fine("trips: way", _fn)
	return out


## The day's trips for one town. `houses`: [{"at", "water_at" (its well, or null)}]; `sellers`:
## [{"home", "stall"}]. `seed` keeps the times the same from day to day. (O11: who carries goods is no trip of these: he is one of the live carriers.)
## v1.281: `gatherers`: [{"home", "spot", "good", "n", "id"}]: a picker walks to the resource's ground, picks, walks home. DEMO-LOGI: with "ready" (an hour), the
## picking is done at that hour and the trip ends there ("one_way"): the good is left at the trees for the family to carry on.
static func day(hh: Households, houses: Array, sellers: Array, seed: int, gatherers := [], cache := {}, asked = null) -> Array:   # (N5c: `cache` = ways found ahead, `asked` = a list: which others it needs is only written down there, and what it gives back is worth nothing)
	ready()
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var way := func(a: Vector2, b: Vector2, grade: float) -> PackedVector2Array:
		var key := "%s|%s|%s" % [a, b, grade]
		if not cache.has(key):
			if asked != null:
				if not asked.any(func(q): return q[3] == key):
					asked.append([a, b, grade, key])
				return PackedVector2Array([a, b])
			cache[key] = day_way(hh, a, b, grade)
		return cache[key]
	for h in houses:                                        # water: there and back, twice a day
		if h.get("water_at") == null:
			continue
		var p: PackedVector2Array = way.call(h.at, h.water_at, -1.0)
		if p.size() < 2:
			continue
		p = _round_the_well(hh, h.at, h.water_at, p)
		for w in cfg.water_hours:
			out.append(_trip("people", p, rng.randf_range(float(w[0]), float(w[1])), float(cfg.dwell), maxf(0.0, rng.randf_range(float(cfg.stop_short[0]), float(cfg.stop_short[1])) - p[-1].distance_to(h.water_at))))
			out[-1]["why"] = "water"
	for sl in sellers:                                      # sellers: out in the morning, stand at the stall, home at dusk
		var p2: PackedVector2Array = way.call(sl.home, sl.stall, -1.0)
		if p2.size() < 2:
			continue
		var t0 := float(cfg.seller_out) + rng.randf_range(0.0, 0.5)
		out.append(_trip("people", p2, t0, float(cfg.seller_back) - t0 - 0.2, maxf(0.0, 1.3 - p2[-1].distance_to(sl.stall))))
	var rng_g := RandomNumberGenerator.new()                 # their own stream, so everyone else leaves when they did before
	rng_g.seed = seed * 31 + 5
	for gt in gatherers:                                    # v1.281: to the trees (or the rock, the shore), pick, and home with the day's goods
		var G: Dictionary = Gather.cfg.goods[str(gt.good)]
		var p4: PackedVector2Array = way.call(gt.home, gt.spot, -1.0) if not gt.has("way") else _fine(gt.way)
		if p4.size() < 2:                                    # no lane that way: straight over the ground
			p4 = _fine(across.call(gt.home, gt.spot) if across.is_valid() else PackedVector2Array([gt.home, gt.spot]))
		var tg := _trip("people", p4, rng_g.randf_range(float(G.out_h[0]), float(G.out_h[1])), float(G.pick_h))
		if gt.has("ready"):                                   # DEMO-LOGI: a straight good: the picking is done when the plan has it lie at the trees, and the family carries it on from there (the live carriers):
			tg["ready"] = secs(float(gt.ready))                  # he does not walk home with it (where() shows nobody after the picking)
			tg["one_way"] = true
			_fit(tg, float(tg.go), float(tg.home))
		tg["why"] = "gather"
		tg["good"] = str(gt.good)
		tg["n"] = int(gt.n)
		tg["id"] = str(gt.id)
		tg["beat"] = rng_g.randf()
		out.append(tg)
	return out


## Where a trip's mover is at `now` (seconds since dawn): {"at": Vector2, "dir": Vector2, "seen": bool}. Out, wait, back.
static func where(t: Dictionary, now: float) -> Dictionary:
	var go := go_of(t)                                         # seconds to walk it (DEMO-EFFORT3: and home again: a climb is slow)
	var home := home_of(t)
	var e := now - float(t.start)
	if e < 0.0 or e > go + (0.0 if t.get("one_way", false) else home) + float(t.stay):   # (DEMO-LOGI: a picker of a straight good has no walk home)
		return {"seen": false}
	var s: float
	var back := false
	if e <= go:
		s = along(t.cum, t.get("out_e", EVEN), float(t.len), e, go, false)
	elif e <= go + float(t.stay):
		s = float(t.len)
	else:
		s = along(t.cum, t.get("home_e", EVEN), float(t.len), e - go - float(t.stay), home, true)
		back = true
	var cum: PackedFloat32Array = t.cum
	var path: PackedVector2Array = t.path
	var i := cum.bsearch(s)
	i = clampi(i, 1, cum.size() - 1)
	var seg := maxf(0.0001, cum[i] - cum[i - 1])
	var u := clampf((s - cum[i - 1]) / seg, 0.0, 1.0)
	var dir := (path[mini(path.size() - 1, i + 1)] - path[i - 1]).lerp(path[i] - path[maxi(0, i - 2)], 1.0 - u).normalized()   # v1.278: they turn a corner, not snap round it
	var y := 0.0
	var slope := 0.0
	if t.has("ys"):                                          # heights along the way, worked out once (MoversView)
		var ys: PackedFloat32Array = t.ys
		y = lerpf(ys[i - 1], ys[i], u)
		var i0 := maxi(0, i - 3)                               # the slope over a few metres, so nothing jerks at each step
		var i1 := mini(ys.size() - 1, i + 2)
		slope = (ys[i1] - ys[i0]) / maxf(0.5, cum[i1] - cum[i0])
		if not (t.get("treads", []) as Array).is_empty():        # G1: a way with steps in it: up and down tread by tread
			var far: PackedFloat32Array = t.treads[0]
			var hs: PackedFloat32Array = t.treads[1]
			var k := clampi(far.bsearch(s), 1, far.size() - 1)
			y = lerpf(hs[k - 1], hs[k], clampf((s - far[k - 1]) / maxf(0.0001, far[k] - far[k - 1]), 0.0, 1.0))
	return {"seen": true, "at": path[i - 1].lerp(path[i], u), "dir": -dir if back else dir, "y": y,
		"walked": s if not back else 2.0 * float(t.len) - s, "i": i, "u": u, "back": back, "still": not back and s >= float(t.len), "slope": -slope if back else slope}


## E2: what somebody on foot has with them now, by the trips above: [good, how many], or [] for empty hands. `w` is what
## where() gives. A load goes out and is put down half way through the stop (as a cart's); a picker has what is picked so
## far, then all of it on the way home; and who fetches water has an empty bucket until it is filled ("water_empty").
static func carries(t: Dictionary, w: Dictionary, now: float) -> Array:
	var why = t.get("why")
	if why == "gather":
		var n := Gather.count(t, now, int(t.n), float(t.get("beat", 0.0)))
		return [t.good, n] if n > 0 else []
	var out_yet: bool = not w.back
	if out_yet and w.still:                                   # standing there: until half way through the stop
		out_yet = now < float(t.end) - home_of(t) - float(t.stay) * 0.5
	if why == "water":
		return ["water_empty", 1] if out_yet else ["water", 1]
	if not out_yet:
		return []
	var good = t.get("good", t.get("looks"))
	return [good, int(t.get("n", 0))] if good != null and int(t.get("n", 0)) > 0 else []
