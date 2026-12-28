class_name Movers
extends RefCounted
## Follow-on D (v1.154): placeholder movers. Rules only (no drawing): which trips happen in a day,
## the way each one takes along the lanes, and where every mover is at an hour. Numbers in
## data/movers.json. A trip: {"kind": "people"/"mule"/"cart", "path": PackedVector2Array, "len",
## "cum": PackedFloat32Array, "start": when it leaves, "stay": how long at the far end, "end", "speed": metres a second}.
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
	var way_on := hh.between(a, first, As)
	way_on.reverse()
	rev.append_array(way_on)
	rev.append(a)
	rev.reverse()
	if not hh._grounds.is_empty():                            # W1: straight across where nothing stands between, no sharp corners, and not into the stall
		for G: OpenGround in hh._grounds:
			if G.outline.size() > 2 and G.away(a) <= float(OpenGround.cfg.reach) and G.away(b) <= float(OpenGround.cfg.reach) and hh.steps_on(a, G) and hh.steps_on(b, G) and G.sees(G.from(a), G.from(b), G.inside(G.from(a)), G.inside(G.from(b))):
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


static func _trip(kind: String, path: PackedVector2Array, start: float, stay: float, short := 0.0) -> Dictionary:
	var cum := PackedFloat32Array([0.0])
	for i in range(1, path.size()):
		cum.append(cum[i - 1] + path[i].distance_to(path[i - 1]))
	var speed := speed_of(kind)
	var far := maxf(0.5, cum[cum.size() - 1] - short)         # v1.278: they stop a step or two before the well or the stall, not in it
	var t0 := secs(start)
	var rest := secs(start + stay) - t0
	var day_s := float(Coin.cfg.rent.every_seconds)
	var least := float(cfg.get("least_stay", 6.0))            # v1.290: a way too long for the day at this pace is walked just fast enough to be home by dawn
	var last := day_s
	if RealCarry.on:                                          # RC3: home by home_by where the daylight allows; a longer way is walked into the night, never faster
		last = day_s if RealCarry.night_looks_only else secs(float(RealCarry.cfg.others.home_by))
		if rest + 2.0 * far / speed > last:
			last = minf(day_s, rest + 2.0 * far / speed)
	if 2.0 * far / speed > day_s - least:
		speed = 2.0 * far / maxf(1.0, day_s - least)
	var walk := 2.0 * far / speed
	if t0 + rest + walk > last:                               # home before the next dawn: it leaves earlier, and if need be stays less
		t0 = maxf(0.0, last - rest - walk)
		rest = clampf(last - t0 - walk, 0.0, rest)
	return {"kind": kind, "path": path, "cum": cum, "len": far, "start": t0, "stay": rest,
		"speed": speed, "end": t0 + rest + walk}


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
## [{"home", "stall"}]; `deliveries`: [{"from", "to", "units", "cart_ok" (no steps on the way), "after" (not before this hour)}];
## `carriers`: {"mules": n, "carts": n}. `seed` keeps the times the same from day to day.
## v1.281: `gatherers`: [{"home", "spot", "good", "n", "id"}]: a picker walks to the resource's ground, picks, walks home.
static func day(hh: Households, houses: Array, sellers: Array, deliveries: Array, carriers: Dictionary, seed: int, gatherers := [], cache := {}, asked = null) -> Array:   # (N5c: `cache` = ways found ahead, `asked` = a list: which others it needs is only written down there, and what it gives back is worth nothing)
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
	var grade := float(Carrying.cfg.get("cart_grade", 0.2))
	for dv in deliveries:                                   # store to stall: by cart if it can, else mule, else porter
		var kind := "people"
		var p3: PackedVector2Array
		if int(carriers.get("carts", 0)) > 0:
			p3 = way.call(dv.from, dv.to, grade)
			if p3.size() >= 2:
				kind = "cart"
		if kind != "cart":
			p3 = way.call(dv.from, dv.to, -1.0)
			if p3.size() < 2:
				continue
			kind = "mule" if int(carriers.get("mules", 0)) > 0 else "people"
		var trips := clampi(int(ceil(float(dv.units) / float(cfg.per_trip.get(kind, 2)))), 1, int(cfg.most_trips))
		for k in trips:
			var first := maxf(float(cfg.carry_hours[0]), float(dv.get("after", 0.0)))   # (N34: what a boat brings is not carried before the boat is there)
			var tr := _trip(kind, p3, lerpf(first, maxf(float(cfg.carry_hours[1]), first), (k + rng.randf()) / trips), float(cfg.dwell), maxf(0.0, (1.5 if kind != "cart" else 3.0) - p3[-1].distance_to(dv.to)))
			if dv.has("good"):                                    # RC5: what it carries on the way out, so the map can show the number
				tr["good"] = str(dv.good)
				tr["n"] = int(dv.units) / trips + (1 if k < int(dv.units) % trips else 0)
			elif dv.has("looks"):                                # v1.339: only for the load seen in the cart
				tr["looks"] = str(dv.looks)
				tr["n"] = int(dv.units)
			tr["why"] = str(dv.get("why", "store"))             # v1.165: what the trip is for (store, site, boat, founding)
			out.append(tr)
		if out.size() > int(cfg.most_movers):
			break
	var rng_g := RandomNumberGenerator.new()                 # their own stream, so everyone else leaves when they did before
	rng_g.seed = seed * 31 + 5
	for gt in gatherers:                                    # v1.281: to the trees (or the rock, the shore), pick, and home with the day's goods
		var G: Dictionary = Gather.cfg.goods[str(gt.good)]
		var p4: PackedVector2Array = way.call(gt.home, gt.spot, -1.0) if not gt.has("way") else _fine(gt.way)
		if p4.size() < 2:                                    # no lane that way: straight over the ground
			p4 = _fine(across.call(gt.home, gt.spot) if across.is_valid() else PackedVector2Array([gt.home, gt.spot]))
		var tg := _trip("people", p4, rng_g.randf_range(float(G.out_h[0]), float(G.out_h[1])), float(G.pick_h))
		tg["why"] = "gather"
		tg["good"] = str(gt.good)
		tg["n"] = int(gt.n)
		tg["id"] = str(gt.id)
		tg["beat"] = rng_g.randf()
		out.append(tg)
	return out


## Where a trip's mover is at `now` (seconds since dawn): {"at": Vector2, "dir": Vector2, "seen": bool}. Out, wait, back.
static func where(t: Dictionary, now: float) -> Dictionary:
	var go := maxf(0.01, float(t.len) / maxf(0.1, float(t.speed)))   # seconds to walk it
	var e := now - float(t.start)
	if e < 0.0 or e > go * 2.0 + float(t.stay):
		return {"seen": false}
	var s: float
	var back := false
	if e <= go:
		s = e / go * float(t.len)
	elif e <= go + float(t.stay):
		s = float(t.len)
	else:
		s = (1.0 - (e - go - float(t.stay)) / go) * float(t.len)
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
		out_yet = now < float(t.end) - float(t.len) / maxf(0.1, float(t.speed)) - float(t.stay) * 0.5
	if why == "water":
		return ["water_empty", 1] if out_yet else ["water", 1]
	if not out_yet:
		return []
	var good = t.get("good", t.get("looks"))
	return [good, int(t.get("n", 0))] if good != null and int(t.get("n", 0)) > 0 else []
