class_name Movers
extends RefCounted
## Follow-on D (v1.154): placeholder movers. Rules only (no drawing): which trips happen in a day,
## the way each one takes along the lanes, and where every mover is at an hour. Numbers in
## data/movers.json. A trip: {"kind": "people"/"mule"/"cart", "path": PackedVector2Array, "len",
## "cum": PackedFloat32Array, "start": hour it leaves, "stay": hours at the far end, "speed", "back": true
## if it comes back the same way}.

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/movers.json"))


## The way from a to b along the lanes of `hh` (a Households whose lanes are set), door to door:
## the least-effort path over the lane points (Dijkstra). Empty if no lane joins them.
static func route(hh: Households, a: Vector2, b: Vector2, max_grade := -1.0) -> PackedVector2Array:
	var As: Array = hh.hooks(a, 0.0)                         # R3: on to every lane network in reach, at both ends
	var Bs: Array = hh.hooks(b, 0.0)
	if As.is_empty() or Bs.is_empty():
		return PackedVector2Array()
	var n: int = hh._p.size()
	var dist := PackedFloat64Array()
	dist.resize(n)
	dist.fill(INF)
	var prev := PackedInt32Array()
	prev.resize(n)
	prev.fill(-1)
	var heap := []
	for hk in As:
		dist[int(hk[0])] = float(hk[1])
		Households._push(heap, [float(hk[1]), int(hk[0])])
	var B := [-1, INF]
	while not heap.is_empty():
		var top: Array = Households._pop(heap)
		var i: int = top[1]
		if top[0] > dist[i]:
			continue
		var nb: PackedInt32Array = hh._nb[i][0]
		var ne: PackedFloat32Array = hh._nb[i][1]
		for k in nb.size():
			if max_grade >= 0.0 and float(hh._nb[i][2][k]) > max_grade + 0.0001:
				continue
			var d: float = top[0] + ne[k]
			if d < dist[nb[k]]:
				dist[nb[k]] = d
				prev[nb[k]] = i
				Households._push(heap, [d, nb[k]])
	var be := INF
	for hk in Bs:
		if dist[int(hk[0])] + float(hk[1]) < be:
			be = dist[int(hk[0])] + float(hk[1])
			B = hk
	if int(B[0]) < 0:
		return PackedVector2Array()
	var rev := PackedVector2Array([b])
	var j := int(B[0])
	while j >= 0:
		rev.append(hh._p[j])
		j = prev[j]
	rev.append(a)
	rev.reverse()
	return rev


static func _trip(kind: String, path: PackedVector2Array, start: float, stay: float) -> Dictionary:
	var cum := PackedFloat32Array([0.0])
	for i in range(1, path.size()):
		cum.append(cum[i - 1] + path[i].distance_to(path[i - 1]))
	var speed := float(cfg.speed.get(kind, 200.0))
	return {"kind": kind, "path": path, "cum": cum, "len": cum[cum.size() - 1], "start": start, "stay": stay,
		"speed": speed, "end": start + stay + 2.0 * cum[cum.size() - 1] / maxf(1.0, speed)}


## The day's trips for one town. `houses`: [{"at", "water_at" (its well, or null)}]; `sellers`:
## [{"home", "stall"}]; `deliveries`: [{"from", "to", "units", "cart_ok" (no steps on the way)}];
## `carriers`: {"mules": n, "carts": n}. `seed` keeps the times the same from day to day.
static func day(hh: Households, houses: Array, sellers: Array, deliveries: Array, carriers: Dictionary, seed: int) -> Array:
	ready()
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var cache := {}
	var way := func(a: Vector2, b: Vector2, grade: float) -> PackedVector2Array:
		var key := "%s|%s|%s" % [a, b, grade]
		if not cache.has(key):
			cache[key] = route(hh, a, b, grade)
		return cache[key]
	for h in houses:                                        # water: there and back, twice a day
		if h.get("water_at") == null:
			continue
		var p: PackedVector2Array = way.call(h.at, h.water_at, -1.0)
		if p.size() < 2:
			continue
		for w in cfg.water_hours:
			out.append(_trip("people", p, rng.randf_range(float(w[0]), float(w[1])), float(cfg.dwell)))
	for sl in sellers:                                      # sellers: out in the morning, stand at the stall, home at dusk
		var p2: PackedVector2Array = way.call(sl.home, sl.stall, -1.0)
		if p2.size() < 2:
			continue
		var t0 := float(cfg.seller_out) + rng.randf_range(0.0, 0.5)
		out.append(_trip("people", p2, t0, float(cfg.seller_back) - t0 - 0.2))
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
			var tr := _trip(kind, p3, lerpf(float(cfg.carry_hours[0]), float(cfg.carry_hours[1]), (k + rng.randf()) / trips), float(cfg.dwell))
			tr["why"] = str(dv.get("why", "store"))             # v1.165: what the trip is for (store, site, boat, founding)
			out.append(tr)
		if out.size() > int(cfg.most_movers):
			break
	return out


## Where a trip's mover is at `hour`: {"at": Vector2, "dir": Vector2, "seen": bool}. Out, wait, back.
static func where(t: Dictionary, hour: float) -> Dictionary:
	var go := float(t.len) / maxf(1.0, float(t.speed))      # hours to walk it
	var e := hour - float(t.start)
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
	var dir := (path[i] - path[i - 1]).normalized()
	var y := 0.0
	if t.has("ys"):                                          # heights along the way, worked out once (MoversView)
		var ys: PackedFloat32Array = t.ys
		y = lerpf(ys[i - 1], ys[i], u)
	return {"seen": true, "at": path[i - 1].lerp(path[i], u), "dir": -dir if back else dir, "y": y}
