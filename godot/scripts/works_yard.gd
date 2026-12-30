class_name WorksYard
extends RefCounted
## HARB1 (30 Dec 2026, Adam: "temporary placed building which is just roped pegs"): the yard beside a quay, pier or breakwall that is being built. It appears by itself on dry, level ground near
## where the work begins: pegs with a rope round them, open towards the work and towards the store house. Boats and carriers unload there, the masons fetch from it, and it goes when the work is done.
## Where it is stays with the work: site.yard = [x, z, the way its long side runs (x, z), half its length, half its depth]; [] = there was no room for one: then the goods lie round a spot, as before.
## The crates in it are BuildLive's (scripts/site_piles.gd draws them). Here: where it goes, its pegs, and the masons who walk between it and the work. Numbers: data/harbour_site.json yard.


static func cfg() -> Dictionary:
	HarbourSite.ready()
	return HarbourSite.cfg.yard


## A yard for this work, or [].
static func find(f: PlotField, s: Dictionary) -> Array:
	var C := cfg()
	var b := HarbourSiteView.start(s)
	var from: Vector2 = b[0]
	var on: Vector2 = (b[1] as Vector2).normalized()
	var shut := HarbourSiteView.outline(s)
	var far_most := float((C.off as Array)[-1]) + 6.0
	var homes := f.plots.houses.filter(func(h): return (h.c as Vector2).distance_to(from) < far_most + 30.0).map(func(h): return PackedVector2Array(h.poly))
	var others := f.services.filter(func(o): return o != s and not str(o.kind) in ["quay", "pier", "breakwall"] and (o.at as Vector2).distance_to(from) < far_most + 40.0)
	var yards := f.services.filter(func(o): return o != s and not (o.get("site", {}) as Dictionary).get("yard", []).is_empty()).map(func(o): return ring(o.site.yard))
	var known := {}
	var free := func(q: Vector2) -> bool:
		if not known.has(q):
			known[q] = PlotField.height(q.x, q.y) >= 0.25 and not Geometry2D.is_point_in_polygon(q, shut) and PiazzaShape.edge_dist(shut, q) > float(C.clear) \
				and f.plots.lane_dist(q) > f.plots.half_w + float(C.clear) and not homes.any(func(h): return Geometry2D.is_point_in_polygon(q, h)) \
				and not yards.any(func(y): return Geometry2D.is_point_in_polygon(q, y)) \
				and not others.any(func(o): return (o.at as Vector2).distance_to(q) < (Towns.radius_at(o.at) + 0.6 if Towns.has_piazza(str(o.kind)) else float(C.off_building)))
		return known[q]
	for plots_too: bool in [false, true]:                      # (a house may be built on a plot any day: there only where nothing else is free)
		var y := _look(C, from, on, func(q: Vector2) -> bool: return (plots_too or PlotDraw.zone_at(q) < 0) and free.call(q))
		if not y.is_empty():
			return y
	return []


static func _look(C: Dictionary, from: Vector2, on: Vector2, free: Callable) -> Array:
	for group: Array in C.steep:                               # (near and a little steep before far and flat)
		for far: float in C.off:
			for one: Array in group.map(func(x): return C.sizes.map(func(z): return [x, z])).reduce(func(a, x): return a + x, []):
				var steep: float = one[0]
				var size: Array = one[1]
				for turn: float in [180.0, 150.0, 210.0, 120.0, 240.0, 90.0, 270.0]:
					var c := from + on.rotated(deg_to_rad(turn)) * (far + float(size[1]))
					if not free.call(c) or HarbourSiteView.fall(c).length() > steep:
						continue
					for long: Vector2 in [on.orthogonal(), on]:
						var y := [c.x, c.y, long.x, long.y, float(size[0]), float(size[1])]
						y = y.map(func(v): return snappedf(v, 0.001))      # (as a save keeps it)
						if points(y).all(free) and _level(y, steep):
							return y
	return []


static func ring(y: Array) -> PackedVector2Array:
	var c := Vector2(y[0], y[1])
	var a := Vector2(y[2], y[3]) * float(y[4])
	var b := Vector2(y[2], y[3]).orthogonal() * float(y[5])
	return PackedVector2Array([c - a - b, c + a - b, c + a + b, c - a + b])


## Its corners, and half way between them.
static func points(y: Array) -> Array:
	var r := ring(y)
	var out := []
	for i in 4:
		out.append(r[i])
		out.append((r[i] + r[(i + 1) % 4]) * 0.5)
	return out


static func _level(y: Array, steep: float) -> bool:
	var lo := INF
	var hi := -INF
	for q: Vector2 in points(y):
		lo = minf(lo, PlotField.height(q.x, q.y))
		hi = maxf(hi, PlotField.height(q.x, q.y))
	return hi - lo < maxf(0.35, steep * float(y[4]) * 2.0)


static func middle(y: Array) -> Vector2:
	return Vector2(y[0], y[1])


## Where the stacks stand in it: [spot, turned by]: along both long sides, the way through the middle stays free.
static func stacks(y: Array) -> Array:
	var C := cfg()
	var out := []
	var a := Vector2(y[2], y[3])
	var b := a.orthogonal()
	var n := maxi(2, int(floorf((float(y[4]) * 2.0 - 0.5) / float(C.stack_m))))
	for i in n:
		for side: float in [-1.0, 1.0]:
			var u := (float(i) - (n - 1) * 0.5) * float(C.stack_m)
			out.append([middle(y) + a * u + b * side * (float(y[5]) - float(C.stack_in)), rad_to_deg(atan2(-a.y, a.x)) + (0.0 if side > 0.0 else 180.0)])
	return out


## Its pegs and its rope, under `root` (which stands at the map's middle). store = where the carriers come from.
static func draw(view: HarbourSiteView, root: Node3D, s: Dictionary, store: Vector2) -> void:
	var y: Array = s.site.get("yard", [])
	if y.is_empty():
		return
	var C := cfg()
	var yard := Node3D.new()
	yard.name = "Yard"
	root.add_child(yard)
	var r := ring(y)
	var open := []                                              # the sides that stay open
	for to: Vector2 in [HarbourSiteView.start(s)[0], store]:
		var best := 0
		var most := -INF
		for i in 4:
			var out := ((r[i] + r[(i + 1) % 4]) * 0.5 - middle(y)).normalized()
			var v := out.dot(middle(y).direction_to(to))
			if v > most:
				most = v
				best = i
		open.append(best)
	var ropes := MeshBuilder.new()
	var big := float(C.peg)
	var ground := func(q: Vector2) -> float: return PlotField.height(q.x, q.y)
	for i in 4:
		var a := r[i]
		var b := r[(i + 1) % 4]
		var n := maxi(1, roundi(a.distance_to(b) / float(C.peg_every)))
		var yaw := rad_to_deg(atan2(-(b - a).y, (b - a).x))
		for k in n:
			var p := a.lerp(b, float(k) / n)
			var q := a.lerp(b, float(k + 1) / n)
			if k == 0 or not open.has(i):
				PropKit.add(yard, "townsite_stake", Vector3(p.x, ground.call(p), p.y), yaw, "Stake", {}, big)
			if not open.has(i):
				view._rope(ropes, Vector3(p.x, ground.call(p) + 0.76 * big, p.y), Vector3(q.x, ground.call(q) + 0.76 * big, q.y), float(C.rope))
	if not ropes.surf.is_empty():
		view._marked(yard, ropes)


# ---------------------------------------------------------------- the masons

static var crews := []                    # those who are out in this picture, for MoversView, which draws them and empties this
static var _ways := {}                    # a work's spot -> [what for, its way (path, cum, ys, len)]


static func reset() -> void:
	crews = []
	_ways = {}


## In every picture: the masons of this work, who go from the yard to where the stones are being laid, with a stone or a beam, and back. They rest at night, and when there is nothing to lay.
static func walk(f: PlotField, s: Dictionary) -> void:
	var L := HarbourSite.laid(s)
	var phase := fposmod(HarbourSite.now(), float(Coin.cfg.rent.every_seconds)) / float(Coin.cfg.rent.every_seconds)
	if float(L[1]) <= 0.0 or HarbourSite.idle(s) or phase > float(Coin.cfg.day.night_from) - 0.01:
		return
	var W := _way(f, s)
	if W.is_empty():
		return
	var C := cfg()
	var v := float(C.walk)
	var long := float(W.len)
	var stay := float(C.stay)
	var pick := float(C.pick)
	var round_ := 2.0 * long / v + stay + pick
	var men := int(C.men)
	for i in men:
		var t := fposmod(HarbourSite.now() + round_ * i / men, round_)
		var back := t > pick + long / v + stay
		var still := t < pick or not back and t > pick + long / v
		var d := clampf((t - pick) * v, 0.0, long) if not back else long - clampf((t - pick - long / v - stay) * v, 0.0, long)
		var k := clampi((W.cum as PackedFloat32Array).bsearch(d), 1, (W.path as PackedVector2Array).size() - 1)
		var a: Vector2 = W.path[k - 1]
		var b: Vector2 = W.path[k]
		var u := clampf((d - float(W.cum[k - 1])) / maxf(0.001, float(W.cum[k]) - float(W.cum[k - 1])), 0.0, 1.0)
		var dir := (b - a).normalized()
		var coat := Color.from_hsv(0.07 + 0.02 * i, 0.35, 0.55 + 0.12 * i)
		crews.append({"kind": "people", "who": "man", "aside": 0.45, "tall": 0.98 + 0.02 * i, "step": 0.31 * i, "look": coat, "good": "wood" if str(s.kind) == "pier" and i != 1 else "stone",
			"n": 1 if not back and t >= pick * 0.6 and t < pick + long / v + stay * 0.3 else 0,
			"w": {"at": a.lerp(b, u), "dir": -dir if back else dir, "y": lerpf(W.ys[k - 1], W.ys[k], u), "back": back, "still": still, "walked": 2.0 * long - d if back else d, "slope": 0.0}})


## The way from the yard (or where the goods lie) to where the masons are at work now: over the ground to where it begins, then along what is finished.
static func _way(f: PlotField, s: Dictionary) -> Dictionary:
	var on := on_it(f, s)
	var at: Vector2 = middle(s.site.yard) if not (s.site.get("yard", []) as Array).is_empty() else (BuildLive.orders[s.site.key].at if BuildLive.orders.has(str(s.site.get("key", ""))) else HarbourSiteView.start(s)[0])
	var far := HarbourSite.ready_share(s) if str(s.kind) != "pier" else float(HarbourSite.laid(s)[0])
	var sig := [at, floori(far * float(on.len) / 2.0)]
	if _ways.has(s.at) and _ways[s.at][0] == sig:
		return _ways[s.at][1]
	var path := PackedVector2Array([at])
	var ys := PackedFloat32Array([PlotField.height(at.x, at.y)])
	var go := maxf(0.0, far * float(on.len) - 1.0)
	var line: PackedVector2Array = on.line
	var n := maxi(1, ceili(at.distance_to(line[0]) / 1.0))
	for i in range(1, n):
		var q := at.lerp(line[0], float(i) / n)
		path.append(q)
		ys.append(maxf(PlotField.height(q.x, q.y), 0.2))
	var gone := 0.0
	for i in line.size():
		if i > 0:
			var d := line[i].distance_to(line[i - 1])
			if gone + d >= go:
				path.append(line[i - 1].move_toward(line[i], go - gone))
				ys.append(lerpf(on.ys[i - 1], on.ys[i], (go - gone) / maxf(0.001, d)))
				break
			gone += d
		path.append(line[i])
		ys.append(on.ys[i])
	var cum := PackedFloat32Array([0.0])
	for i in range(1, path.size()):
		cum.append(cum[i - 1] + path[i].distance_to(path[i - 1]))
	var W := {"path": path, "cum": cum, "ys": ys, "len": maxf(0.5, cum[-1])} if path.size() > 1 else {}
	_ways[s.at] = [sig, W]
	return W


## The line people walk on over the work itself, from where it begins: {"line", "ys", "len"}.
static func on_it(f: PlotField, s: Dictionary) -> Dictionary:
	var line := PackedVector2Array()
	var ys := PackedFloat32Array()
	match str(s.kind):
		"breakwall":
			line = Breakwall.plain(s.pts)
			for p in line:
				ys.append(float(Breakwall.cfg.above_water))
			var way := f.wall_works_way(s)
			if not way.is_empty():
				line = way.line
				ys = PackedFloat32Array()
				var d := 0.0
				for i in line.size():
					d += line[i].distance_to(line[i - 1]) if i > 0 else 0.0
					ys.append(BreakwallWay.height_at(way, d))
		"pier":
			var end := Piers.length(int(s.n)) - 1.0
			line = PackedVector2Array([s.at, (s.at as Vector2) + (s.dir as Vector2).normalized() * end])
			var deck := float(PlotField.harbour_cfg().deck_above_water)
			ys = PackedFloat32Array([deck, deck])
		"quay":                                                   # a step in from its edge
			var pts := PackedVector2Array(s.pts)
			if bool(s.site.get("far_end", false)):
				pts.reverse()
			var poly := PackedVector2Array(s.poly)
			for i in pts.size():
				var t := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized().orthogonal()
				var p := pts[i] + t * 1.6
				if not Geometry2D.is_point_in_polygon(p, poly):
					p = pts[i] - t * 1.6
				line.append(p)
				ys.append(float(s.y_deck))
	var long := 0.0
	for i in range(1, line.size()):
		long += line[i].distance_to(line[i - 1])
	return {"line": line, "ys": ys, "len": maxf(0.1, long)}
