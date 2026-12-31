class_name Feast
extends RefCounted
## FEAST1 (29 Dec 2026, Claude's own project; claude/the-feast.md): the one evening a year on which a town with a church or a chapel sets lights on the water. Rules of it only: which evening, who comes, where they
## stand, which way they go and when, where the lights drift. No node, no drawing (feast_view.gd), and no rule of the game asks anything here: it reads the town and changes nothing. Numbers: data/feast.json.
##
## Everything goes by the game's clock (Coin.clock: seconds since dawn) and by the town as it stands, with seeded chance: so at 5x and 10x it goes by faster, a pause stops it, and after a load it is where it was.
## Nothing of it is saved. The plan of one town (plan()) is made in small jobs, a few in each picture:
##   "front"   {"mid", "out", "spots": [{"at", "out", "edge" (metres to the water), "quay"}], "gathers": [Vector2]}
##   "groups"  [{"hid", "way" (as LiveView keeps ways: path, cum, len, ys ..), "t0", "t1", "folk": [{"at", "y", "face", "kind", "tall", "look", "step", "behind", "by", "lamp",
##             "way" (FEAST2: their own: the family's as far as "leaves", from there straight to their place), "len" (its length), "fade" (metres of it on which the family opens out), "wait" (metres the
##             others have farther back to the lane)}]}]
##   "lights"  [{"t", "who" [group, person], "from", "dir", "far", "slows", "sway", "phase", "out", "seed"}]
##   "lines"   [{"at": Vector3, "t", "out", "seed"}], "ropes": [PackedVector3Array]

static var cfg := {}
static var not_on := -1               # the button (Test tools) was switched on after that week's bell: not on that evening any more
static var plans := {}                 # town -> its plan, on that day only
static var known := {}                 # town -> {"day", "rest": was nobody seen carrying anything that evening, "from": the second from which it was looked at}: for the town's book


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/feast.json"))
		if "--nofeast" in OS.get_cmdline_user_args():
			cfg.on = false
		if "--everyfeast" in OS.get_cmdline_user_args():
			cfg.every_evening = true


## A new game, or another one loaded.
static func forget() -> void:
	plans = {}
	known = {}
	not_on = -1                                                # (the button stays as it is: every_evening)


# ---------------------------------------------------------------- when

## Is week `day` (as the top bar counts: Records.today) the week of the feast?
static func is_week(day: int) -> bool:
	ready()
	RealCarry.ready()
	var Z: Dictionary = RealCarry.cfg.seasons
	var per := maxi(1, int(Z.per_season))
	var d := maxi(0, day - 1)
	return str(Z.names[(d / per) % (Z.names as Array).size()]) == str(cfg.season) and d % per + 1 == int(cfg.week)


static func is_day(day: int) -> bool:
	ready()
	return bool(cfg.on) and RealCarry.on and (bool(cfg.every_evening) and day != not_on or is_week(day))


## The button in Test tools: every evening is that evening, or only the one of the year. After the bell it counts from the next day on.
static func by_button(on_: bool) -> void:
	ready()
	cfg.every_evening = on_
	not_on = Records.today if on_ and Coin.clock >= bell() else -1


## Why there will be nothing to see in town `tid` however much it is switched on: the key of a word in cfg.words; "" = there will be, as far as is known yet.
static func why_not(f, tid: int) -> String:
	ready()
	if not bool(cfg.on) or not RealCarry.on:
		return "old_rules"
	if not f.services.any(func(s): return int(s.get("town", 0)) == tid and str(s.kind) in cfg.churches and not s.has("site")):
		return "no_church"
	if Play.families(tid) < int(cfg.families):
		return "few"
	var P: Dictionary = plans.get(tid, {})
	if middle(f, tid) == Vector2.INF or not P.is_empty() and (P.front.spots as Array).size() < int(cfg.front.least):
		return "no_room"
	return "nobody_near" if P.has("ways") and (P.ways as Dictionary).is_empty() else ""


## What the button says.
static func button_words(f, tid: int) -> String:
	ready()
	var W: Dictionary = cfg.words
	var now := str(W.off)
	if bool(cfg.every_evening):
		var why := why_not(f, tid)
		now = str(W.but).format({"why": str(W[why]).format({"n": int(cfg.families)})}) if why != "" else str(W.tomorrow if not_on == Records.today and not is_day(Records.today) else W.on)
	return "%s: %s" % [W.button, now]


## The second of the day at which the evening bell rings.
static func bell() -> float:
	PlaceSound.ready()
	return Movers.secs(float((PlaceSound.cfg.bell.hours as Array)[-1]))


static func first_light() -> float:
	ready()
	return bell() + float(cfg.times.first_light)


## The hour at which the bell of the church at that spot of town `tid` rings once more tonight; -1 = it does not.
static func bell_hour(tid: int) -> float:
	var P: Dictionary = plans.get(tid, {})
	if P.is_empty() or (P.lights as Array).is_empty():
		return -1.0
	return Coin.hour(first_light() / float(Coin.cfg.rent.every_seconds))


static func pick(R: Array, k: float) -> float:
	return lerpf(float(R[0]), float(R[1]), k)


static func rnd(what) -> float:
	return float(absi(hash(what)) % 100003) / 100003.0


# ---------------------------------------------------------------- where

## Does the church of that town stand, and do enough families live there?
static func may(f, tid: int) -> bool:
	return not why_not(f, tid) in ["old_rules", "no_church", "few"]


## The harbour's pieces that stand: quays, docks and piers.
static func pieces(f, tid: int) -> Array:
	return f.services.filter(func(s): return int(s.get("town", 0)) == tid and str(s.kind) in ["quay", "dock", "pier"] and not s.has("site") and not HarbourSite.still_laid(s))


## The middle of the harbour: the longest quay's edge, else where the dock or a pier meets the shore, else the shore nearest to the town. INF = it lies too far from the water.
static func middle(f, tid: int) -> Vector2:
	var best := Vector2.INF
	var long := 0.0
	var all := pieces(f, tid)
	for s in all:
		if str(s.kind) == "quay" and Quay.length(s.pts) > long:
			long = Quay.length(s.pts)
			best = _along(s.pts, long * 0.5)
	if best == Vector2.INF:
		for s in all:
			if best == Vector2.INF or str(s.kind) == "dock":
				best = s.at
	if best == Vector2.INF:
		var at: Vector2 = Towns.book(tid).at
		var c := Island.coast(at.x, at.y)
		if absf(c) <= float(cfg.front.town_m):
			best = at + Island.seaward(at.x, at.y) * c
	return best


static func _along(pts: Array, s: float) -> Vector2:
	for i in range(1, pts.size()):
		var d := (pts[i] as Vector2).distance_to(pts[i - 1])
		if s <= d:
			return (pts[i - 1] as Vector2).lerp(pts[i], s / maxf(d, 0.001))
		s -= d
	return pts[-1]


## What nobody may stand in: [[box, outline], ...] of everything placed or built near p.
static func _things(f, p: Vector2, r: float) -> Array:
	var box := Rect2(p, Vector2.ZERO).grow(r)
	var out := []
	var add := func(poly: PackedVector2Array) -> void:
		if poly.size() > 2:
			var b := Quay.box_of(poly)
			if b.intersects(box):
				out.append([b.grow(1.0), poly])
	for s in f.services:
		if str(s.kind) in ["quay", "piazzetta", "breakwall"] or Towns.has_piazza(str(s.kind)):
			continue
		if (s.at as Vector2).distance_to(p) < r + 20.0:
			add.call(PackedVector2Array(f.service_shape(s, 0.25)))
	for h in f.plots.houses:
		if (h.m as Vector2).distance_to(p) < r + 20.0:
			add.call(PackedVector2Array(h.poly))
	return out


static func _boats(f, p: Vector2, r: float) -> Array:
	var out := []
	for b: Node3D in f.boats_node.get_children():
		var at := Vector2(b.position.x, b.position.z)
		if at.distance_to(p) < r + 5.0:
			var fw := Vector2(b.global_basis.z.x, b.global_basis.z.z).normalized()
			out.append([at, fw])
	return out


## Can somebody stand on this spot of a beach?
static func _beach(f, p: Vector2, things: Array, boats: Array) -> bool:
	var C: Dictionary = cfg.front
	var h: float = f.height(p.x, p.y)
	if h < float(C.high[0]) or h > float(C.high[1]):
		return false
	for o: Vector2 in [Vector2(0.5, 0.0), Vector2(-0.5, 0.0), Vector2(0.0, 0.5), Vector2(0.0, -0.5)]:
		if absf(float(f.height(p.x + o.x, p.y + o.y)) - h) > float(C.rise):
			return false
	if f.feet().deck_at(p) > -100.0 or FootWays._in_walls(p, things, float(C.keep_m)):
		return false
	return not _in_a_boat(p, boats)


static func _in_a_boat(p: Vector2, boats: Array) -> bool:
	var C: Dictionary = cfg.front
	for b in boats:
		var d: Vector2 = p - b[0]
		if absf(d.dot((b[1] as Vector2).orthogonal())) < float(C.boat_m[0]) and absf(d.dot(b[1])) < float(C.boat_m[1]):
			return true
	return false


## The jobs that find where they stand, one after the other (each a few thousandths of a second at most); the last one leaves it in P.front.
static func front_jobs(f, tid: int, P: Dictionary) -> Array:
	var mid := middle(f, tid)
	var F := {"mid": mid, "out": Vector2(0, 1), "spots": [], "gathers": [], "stops": []}
	P["front"] = F
	if mid == Vector2.INF:
		return []
	var C: Dictionary = cfg.front
	var r := float(C.reach_m)
	var had := {}
	var jobs := []
	jobs.append(func() -> void:
		had["things"] = _things(f, mid, r)
		had["boats"] = _boats(f, mid, r)
		_stops(f, F, r + float(cfg.water.far[1])))
	for s in pieces(f, tid):
		if str(s.kind) == "quay":
			jobs.append(_on_quay.bind(f, s, F, had))
	var cell := float(C.cell)
	var n := int(r / cell)
	for row in range(-n, n + 1):
		jobs.append(_row.bind(f, F, had, row, n, cell))
	jobs.append(func() -> void:
		F.spots.sort_custom(func(a, b): return a.k < b.k)
		_gathers(f, F)
		var sum := Vector2.ZERO
		for sp in F.spots:
			sum += sp.out
		if sum.length() > 0.01:
			F.out = sum.normalized())
	return jobs


static func _on_quay(f, s: Dictionary, F: Dictionary, had: Dictionary) -> void:
	OnQuay.ready()
	var K := OnQuay.keeps(f, s)
	var blocks: Array = (K.blocks as Array).filter(func(b): return str(b[3]) != "water")
	var poly := PackedVector2Array(s.poly)
	for i in range(1, (s.pts as Array).size()):
		var a: Vector2 = s.pts[i - 1]
		var b: Vector2 = s.pts[i]
		var d := a.direction_to(b)
		var out := d.orthogonal()
		if Geometry2D.is_point_in_polygon((a + b) * 0.5 + out * 0.3, poly):
			out = -out
		var u := 0.4
		while u < a.distance_to(b) - 0.3:
			for q in cfg.front.quay:
				var gap := float(q) + 0.35 * (rnd([a, q, u]) - 0.3)
				var p := a + d * (u + 0.3 * (rnd([a, u, q]) - 0.5)) - out * gap
				if not Geometry2D.is_point_in_polygon(p, poly) or FootWays._in_walls(p, had.things, 0.3):
					continue
				if blocks.any(func(B): return (B[1] as Rect2).has_point(p) and Geometry2D.is_point_in_polygon(p, B[0])):
					continue
				F.spots.append({"at": p, "out": out, "edge": float(q), "gap": gap, "quay": true, "k": float(q) * 2.0 + rnd(p)})
			u += float(cfg.front.cell)


static func _row(f, F: Dictionary, had: Dictionary, row: int, n: int, cell: float) -> void:
	var C: Dictionary = cfg.front
	var mid: Vector2 = F.mid
	for col in range(-n, n + 1):
		var p := mid + Vector2(col, row) * cell
		if p.distance_to(mid) > n * cell:
			continue
		p += Vector2(rnd([p, 1]) - 0.5, rnd([p, 2]) - 0.5) * cell * 0.7
		var c := Island.coast(p.x, p.y)
		if c < float(C.beach[0]) - 1.5 or c > float(C.beach[1]) + 1.5 or not f.quays().at(p, 0.6).is_empty():
			continue
		if not _beach(f, p, had.things, had.boats):
			continue
		var out := Island.seaward(p.x, p.y)                     # (the island's map of its coast is coarse: how far the water really is, is looked for)
		var e := 0.0
		while e < float(C.beach[1]) + 0.5 and float(f.height(p.x + out.x * e, p.y + out.y * e)) > 0.0:
			e += 0.3
		if e < float(C.beach[0]) or e > float(C.beach[1]) or float(f.height(p.x + out.x * (e + 2.0), p.y + out.y * (e + 2.0))) > -0.1:
			continue
		F.spots.append({"at": p, "out": out, "edge": e, "gap": e, "quay": false, "k": e + rnd(p) * 1.2})


## The spots to which the ways of the town lead: some of the places, well apart, where there is open water before them and not too far from the middle.
static func _gathers(f, F: Dictionary) -> void:
	var C: Dictionary = cfg.front
	var by := (F.spots as Array).duplicate()
	by.sort_custom(func(a, b): return (a.at as Vector2).distance_squared_to(F.mid) < (b.at as Vector2).distance_squared_to(F.mid))
	var some := []
	for s in by:
		if some.size() < int(C.gathers) * 2 and some.all(func(g): return (g[1].at as Vector2).distance_to(s.at) >= float(C.gather_m)):
			var free := 0.0
			for a: float in [0.0, 0.5, -0.5]:
				free = maxf(free, free_way(f, F, s.at + (s.out as Vector2) * (float(s.edge) + 1.5), (s.out as Vector2).rotated(a), 16.0))
			some.append([(s.at as Vector2).distance_to(F.mid) * 0.4 - free, s])
	some.sort_custom(func(a, b): return a[0] < b[0])
	for g in some.slice(0, int(C.gathers)):
		F.gathers.append(g[1].at)


## Can somebody walk straight from a to b here: dry, not through a wall, over nothing higher than a step?
static func _straight(f, a: Vector2, b: Vector2) -> bool:
	if not f.feet().clear(a, b) or not f.feet().dry(a, b):
		return false
	var n := maxi(1, ceili(a.distance_to(b) / 0.5))
	var y: float = f.walk_y(a)
	for i in range(1, n + 1):
		var q := a.lerp(b, float(i) / n)
		var z: float = f.walk_y(q)
		if absf(z - y) > 0.42:
			return false
		y = z
	return true


# ---------------------------------------------------------------- who

## The houses of which somebody is out at the bell or has work that night, as the rules have it: house -> true, or house/family -> true. Who can only be told by the house keeps the whole house at home.
static func away(f, tid: int) -> Dictionary:
	var out := {}
	var hour := Coin.hour(bell() / float(Coin.cfg.rent.every_seconds))
	var T: Dictionary = LiveFish.towns.get(tid, {})
	for list in [T.get("loads", []), T.get("returns", [])]:
		for ld in list:
			if str(ld.who) in ["mule", "cart"] or float(ld.arrive) < hour:
				continue
			var o := OneDay.owner(f, str(ld.carrier))
			if str(o.hid) != "":
				out[str(o.hid) + ("/%d" % int(o.fam) if int(o.fam) >= 0 else "")] = true
	if f.movers != null:                                       # (water, the stall, the trees)
		for t in f.movers.trips:
			if float(t.end) > bell() and str(t.kind) == "people":
				out[t.path[0]] = true
	for b: Node3D in f.boats_node.get_children():              # (the boats that fish at night go out as always)
		if b.has_meta("night"):
			out[str(b.get_meta("house", "")).get_slice("#", 0)] = true
	return out


## The families that may come: [{"hid", "fam" (which of the house's), "at" (the house)}], in the order of chance.
static func families(f, tid: int) -> Array:
	var gone := away(f, tid)
	var out := []
	for h in f.plots.houses:
		if str(h.get("kind", "")) == "annex" or int(h.get("town", 0)) != tid:
			continue
		var hid: String = f.house_id(h)
		if gone.has(hid) or gone.has(h.m) or f._site_for(hid) != null:
			continue
		for i in int(Play.homes.get(hid, 0)):
			if not gone.has("%s/%d" % [hid, i]) and rnd([hid, i, "comes"]) < float(cfg.folk.share):
				out.append({"hid": hid, "fam": i, "at": h.m})
	return out


## The way from a house's door to a gathering spot, as people walk it: [] = no lane leads there. The way is looked for from the spot (one search for all houses) and turned round. It is kept here and not with the
## game's own ways, which are the rules' too: they would go by whoever asked first.
static func way(f, home: Vector2, spot: Vector2) -> PackedVector2Array:
	var W: Dictionary = f._walk
	var hh: Households = f.households
	hh.set_lanes(W.lanes, W.piazzas, int(W.walk_key))
	var w := Movers.route(hh, spot, home)
	if w.size() < 2:
		return PackedVector2Array()
	w = w.duplicate()
	w.reverse()
	return f.feet().led_round(w)


## The jobs that say who comes and which way: one for each house and spot that has to be looked for. `make`: (key, points) -> the way as LiveView keeps it.
static func way_jobs(f, tid: int, P: Dictionary) -> Array:
	var F: Dictionary = P.front
	P["ways"] = {}
	if (F.spots as Array).size() < int(cfg.front.least):
		return []
	var jobs := []
	var reach := float(cfg.folk.far_s) * Movers.speed_of("people")
	var homes := {}
	for h in f.plots.houses:
		if str(h.get("kind", "")) == "annex" or int(h.get("town", 0)) != tid or int(Play.homes.get(f.house_id(h), 0)) <= 0:
			continue
		if (h.m as Vector2).distance_to(F.mid) < reach + float(cfg.front.reach_m):
			homes[h.m] = f.house_id(h)
	for m in homes:
		var near: Array = (F.gathers as Array).duplicate()
		near.sort_custom(func(a, b): return (a as Vector2).distance_squared_to(m) < (b as Vector2).distance_squared_to(m))
		var no := int(rnd([homes[m], "spot"]) * 2.99)            # (not everybody to the nearest)
		if near.size() > 1:
			near = [near[mini(no, near.size() - 1)]] + near.slice(0, mini(no, near.size() - 1))
		var got := []
		jobs.append(func() -> void: got.append_array(_find_way(f, m, near)))
		jobs.append(func() -> void: _keep_way(f, P, str(homes[m]), got))
	return jobs


static func _find_way(f, m: Vector2, spots: Array) -> Array:
	for g in spots:
		var w := way(f, m, g)
		if w.size() >= 2:
			return [w, g]
	return []


static func _keep_way(f, P: Dictionary, hid: String, got: Array) -> void:
	if got.is_empty():
		return
	var key := "feast>" + hid
	var W: Dictionary = f.live_view._way(key, got[0])
	f.live_view._ways.erase(key)                               # (kept here, for this evening only)
	if float(W.len) <= float(cfg.folk.far_s) * Movers.speed_of("people"):
		P.ways[hid] = [W, got[1]]


## The jobs that say who stands where, one for each family, and then who sets which light: once the ways are known.
static func folk_jobs(f, tid: int, P: Dictionary) -> Array:
	P["groups"] = []
	P["lights"] = []
	if (P.front.spots as Array).size() < int(cfg.front.least):
		return []
	var fams := families(f, tid).filter(func(q): return P.ways.has(q.hid))
	fams.sort_custom(func(a, b): return rnd([a.hid, a.fam]) < rnd([b.hid, b.fam]))
	var speed := Movers.speed_of("people")
	var some := []
	var many := 0
	for q in fams:                                             # FEAST2: places are given in the order in which they come, so that nobody has to go through those who stand there already
		if many >= int(float(cfg.folk.most) * float(cfg.folk.asked)):          # (not everybody finds a place)
			break
		q["kinds"] = _kinds([q.hid, q.fam])
		many += (q.kinds as Array).size()
		q["there"] = maxf(bell() + 1.0 + 3.0 * rnd([[q.hid, q.fam], 4]) + float(P.ways[q.hid][0].len) / speed, bell() + pick(cfg.times.there, rnd([[q.hid, q.fam], 5])))   # (who has far to go sets out first)
		some.append(q)
	some.sort_custom(func(a, b): return a.there < b.there)
	P["taken"] = PackedVector2Array()
	P["tails"] = []                                            # (each one's way from the lane to their place: [from, to, the family's number])
	P["moves"] = {}
	P["straight"] = {}
	P["boats"] = _boats(f, P.front.mid, float(cfg.front.reach_m) + 5.0)   # (they were out when the places were looked for in the morning)
	var jobs := [_keep_ways_free.bind(f, P)]
	for q in some:
		for part in int(cfg.folk.looks):                        # (a few thousandths of a second each)
			jobs.append(_family.bind(f, P, q))
	for k in int(cfg.folk.most) + 3:
		jobs.append(_own_way.bind(f, P, k))
	for k in some.size():
		jobs.append(_goes_home.bind(P, k))
	jobs.append(func() -> void:
		FeastLife._ready_()
		P["set_by"] = _set_by(P)
		P.front["hulls"] = hulls(f.feast.sea, P.front.mid, float(cfg.front.reach_m) + float(cfg.water.far[1]) + 8.0))
	for k in int(cfg.water.most):
		jobs.append(_light.bind(f, P, k))
	jobs.append(func() -> void: _last_one(P))
	jobs.append(func() -> void: FeastLife.plan(f, P))
	return jobs


static func _free(P: Dictionary, p: Vector2) -> bool:
	for q in P.taken:
		if q.distance_squared_to(p) < pow(float(cfg.folk.apart_m), 2.0):
			return false
	return true


## Who comes of a family: two grown-ups and two children at most.
static func _kinds(who: Array) -> Array:
	var C: Dictionary = cfg.folk
	var kinds := ["adult"]
	if rnd([who, 1]) < float(C.second_adult):
		kinds.append("adult")
	if rnd([who, 2]) < float(C.child):
		kinds.append("child")
		if rnd([who, 3]) < float(C.second_child):
			kinds.append("child")
	return kinds


## FEAST2: nobody stands where the others, or whoever still works, walk: the places beside the lanes and beside the families' ways are left out, as long as enough are left.
static func _keep_ways_free(f, P: Dictionary) -> void:
	var F: Dictionary = P.front
	var r := float(cfg.front.reach_m) + 2.0
	var cell := 0.3
	var on := {}
	var lines := []
	for hid in P.ways:
		lines.append(P.ways[hid][0].path)
	for l in f._walk.get("lanes", []):
		lines.append(Movers._fine(PackedVector2Array(l.pts if l is Dictionary else l)))
	for L: PackedVector2Array in lines:
		for i in range(1, L.size()):
			if L[i].distance_to(F.mid) < r:
				for k in 3:
					on[Vector2i((L[i - 1].lerp(L[i], k / 3.0) / cell).round())] = true
	var keep := float(cfg.front.way_m)
	var n := int(keep / cell)
	var near := {}
	for c: Vector2i in on:
		for x in range(-n, n + 1):
			for y in range(-n, n + 1):
				if x * x + y * y <= n * n:
					near[c + Vector2i(x, y)] = true
	var free: Array = (F.spots as Array).filter(func(sp): return not near.has(Vector2i(((sp.at as Vector2) / cell).round())))
	free = free.filter(func(sp): return not _in_a_boat(sp.at, P.boats))
	P["open"] = free if free.size() >= int(cfg.folk.most) * 2 else F.spots.filter(func(sp): return not _in_a_boat(sp.at, P.boats))


## Is the straight way from a to b free of those who stand there already?
static func _passes(P: Dictionary, a: Vector2, b: Vector2) -> bool:
	var r := pow(float(cfg.folk.past_m), 2.0)
	for q in P.taken:
		if Geometry2D.get_closest_point_to_segment(q, a, b).distance_squared_to(q) < r:
			return false
	return true


## Where they leave the family's way for this place, so that they get there straight and past everybody: the number of its point; -1 = nowhere.
static func _leaves(f, P: Dictionary, W: Dictionary, from: Array, at: Vector2) -> int:
	var r := pow(float(cfg.folk.past_m), 2.0)
	var no := (P.groups as Array).size()
	for k in range((P.tails as Array).size() - 1, -1, -1):      # (nor where those of the same family, or who come at about the same time, still have to pass)
		var q: Array = P.tails[k]
		if int(q[2]) < no - 6:
			break
		if Geometry2D.get_closest_point_to_segment(at, q[0], q[1]).distance_squared_to(at) < r:
			return -1
	var tries := 0
	for i: int in from:
		var a: Vector2 = W.path[i]
		if tries < 2 and int(P.asked) > 0 and a.distance_to(at) < float(cfg.front.own_m) and _passes(P, a, at):
			tries += 1
			var line := Vector4i((a.x * 10.0) as int, (a.y * 10.0) as int, (at.x * 50.0) as int, (at.y * 50.0) as int)
			if not P.straight.has(line):                        # (dear to find out, and many families come down the same lane)
				P.asked -= 1
				P.straight[line] = a.distance_to(at) < 0.3 or _straight(f, a, at)
			if P.straight[line]:
				return i
	return -1


## A family finds its places. Called several times for each, one after the other, until it has (q.done) or there is none.
static func _family(f, P: Dictionary, q: Dictionary) -> void:
	var T: Dictionary = cfg.times
	var C: Dictionary = cfg.folk
	if q.has("done") or (P.taken as PackedVector2Array).size() >= int(C.most):
		return
	var W: Dictionary = P.ways[q.hid][0]
	var g: Vector2 = P.ways[q.hid][1]
	var who := [q.hid, q.fam]
	var kinds: Array = q.kinds
	var from := []                                             # (the farthest from the way's end first: then they cut across to their place as people do)
	for back: float in [6.5, 5.0, 3.5, 2.2, 1.0, 0.0]:
		var i := clampi((W.cum as PackedFloat32Array).bsearch(float(W.len) - back), 0, (W.path as PackedVector2Array).size() - 1)
		if (i > 0 or back == 0.0) and not from.has(i):
			from.append(i)
	if not q.has("could"):
		var could := []
		for sp in P.open:
			var d := (sp.at as Vector2).distance_to(g)
			if d <= float(cfg.front.own_m):
				could.append([d * 0.45 + float(sp.k), sp])
		could.sort_custom(func(a, b): return a[0] < b[0])
		q["could"] = could.slice(0, 60)
		q["next"] = 0
		return
	var best := {}
	var at := -1
	P["asked"] = 3
	while int(q.next) < (q.could as Array).size() and int(P.asked) > 0:   # (the best to which they can walk straight)
		var sp: Dictionary = q.could[q.next][1]
		at = _leaves(f, P, W, from, sp.at)
		if at >= 0:
			best = sp
			break
		q.next += int(int(P.asked) > 0)                         # (else this one is looked at again next time)
	if best.is_empty():
		return
	q["done"] = true
	P["asked"] = 12
	var speed := Movers.speed_of("people")
	var G := {"hid": q.hid, "fam": q.fam, "way": W, "folk": [], "g": g, "there": q.there}
	var near: Array = P.open.filter(func(sp): return (sp.at as Vector2).distance_to(best.at) < float(C.family_m))
	near.sort_custom(func(a, b): return (a.at as Vector2).distance_squared_to(best.at) < (b.at as Vector2).distance_squared_to(best.at))
	for sp in near:
		var i := (G.folk as Array).size()
		if i >= kinds.size():
			break
		if not _free(P, sp.at):
			continue
		if i > 0:
			at = _leaves(f, P, W, from, sp.at)
			if at < 0:
				continue
		P.taken.append(sp.at)
		(G.folk as Array).append(_person(f, G, who, kinds, i, sp))
		P.tails.append([W.path[at], sp.at, (P.groups as Array).size()])
		G.folk[-1]["leaves"] = at
	G["t0"] = _slot(P, G, float(q.there) - float(W.len) / speed, bell() + 1.0, 30.0, false)
	G["t1"] = bell() + float(T.home[0])                         # (_goes_home)
	P.groups.append(G)
	for F in G.folk:                                            # (nobody else stands so near to them)
		P.open = P.open.filter(func(sp): return (sp.at as Vector2).distance_squared_to(F.at) >= pow(float(C.apart_m), 2.0))


## FEAST2: number k's own way: the family's to where they leave it, and from there to their place.
static func _own_way(f, P: Dictionary, k: int) -> void:
	for G in P.groups:
		if k >= (G.folk as Array).size():
			k -= (G.folk as Array).size()
			continue
		var F: Dictionary = G.folk[k]
		var W: Dictionary = G.way
		var i: int = F.leaves
		var from: Vector2 = W.path[i]
		if from.distance_to(F.at) < 0.05:
			F["way"] = W
		else:
			f.live_view._ways.erase("feast>own")
			F["way"] = joined(W, i, f.live_view._way("feast>own", PackedVector2Array([from, F.at])))
			f.live_view._ways.erase("feast>own")
		F["len"] = float(F.way.len)
		F["fade"] = maxf(1.0, float(F.len) - float(W.cum[i]))
		return


## A way as LiveView keeps them, as far as its point i, and then another one, which begins there.
static func joined(A: Dictionary, i: int, B: Dictionary) -> Dictionary:
	var s: float = A.cum[i]
	var out := {}
	var path := (A.path as PackedVector2Array).slice(0, i + 1)     # (a list of numbers that lies in a dictionary is copied by "as")
	path.append_array((B.path as PackedVector2Array).slice(1))
	var cum := (A.cum as PackedFloat32Array).slice(0, i + 1)
	for k in range(1, (B.cum as PackedFloat32Array).size()):
		cum.append(s + B.cum[k])
	out["path"] = path
	out["cum"] = cum
	out["len"] = float(cum[-1])
	if A.has("ys") and B.has("ys"):
		var ys := (A.ys as PackedFloat32Array).slice(0, i + 1)
		ys.append_array((B.ys as PackedFloat32Array).slice(1))
		out["ys"] = ys
		if not (A.get("treads", []) as Array).is_empty() or not (B.get("treads", []) as Array).is_empty():
			var ta: Array = A.treads if not (A.get("treads", []) as Array).is_empty() else [A.cum, A.ys]
			var tb: Array = B.treads if not (B.get("treads", []) as Array).is_empty() else [B.cum, B.ys]
			var at := PackedFloat32Array()
			var y := PackedFloat32Array()
			for k in (ta[0] as PackedFloat32Array).size():
				if float(ta[0][k]) < s - 0.01:
					at.append(ta[0][k])
					y.append(ta[1][k])
			for k in (tb[0] as PackedFloat32Array).size():
				at.append(s + tb[0][k])
				y.append(tb[1][k])
			out["treads"] = [at, y]
	if A.has("room") and B.has("room"):
		out["room"] = [0, 1].map(func(side):
			var r := (A.room[side] as PackedFloat32Array).slice(0, i + 1)
			r.append_array((B.room[side] as PackedFloat32Array).slice(1))
			return r)
	return out


## FEAST2: they go home in the other order: who came last goes first, so that the way back, too, is free. Who lives near may stay longest.
static func _goes_home(P: Dictionary, k: int) -> void:
	if k >= (P.groups as Array).size():
		return
	var T: Dictionary = cfg.times
	var speed := Movers.speed_of("people")
	if k == 0:
		P["last"] = bell() + float(T.home[0])
	var G: Dictionary = P.groups[P.groups.size() - 1 - k]
	var far := 0.0
	for F in G.folk:
		far = maxf(far, F.len)
	for F in G.folk:
		F["wait"] = far - float(F.len)
	var most := minf(bell() + float(T.late), float(Coin.cfg.rent.every_seconds) - 10.0 - far / speed)
	G["t1"] = _slot(P, G, minf(most, float(P.last) + 2.0 * float(T.apart) * rnd([G.hid, G.fam, 6])), bell() + float(T.home[0]), most, true)
	P.last = maxf(P.last, minf(G.t1, float(P.last) + 3.0 * float(T.apart)))


const TICK := 0.5
## FEAST2: the second nearest to `want` at which this family sets out (or goes home) without walking in another one on a lane they share. In P.moves lies where all of them are, every half second.
static func _slot(P: Dictionary, G: Dictionary, want: float, from: float, to: float, home: bool) -> float:
	var speed := Movers.speed_of("people")
	var W: Dictionary = G.way
	var back := 0.0
	var leaves := INF
	var far := 0.0
	for F in G.folk:
		back = maxf(back, F.behind)
		leaves = minf(leaves, W.cum[F.leaves])
		far = maxf(far, F.get("len", 0.0))
	if (G.folk as Array).is_empty():
		return want
	if not home:
		to = want + to
	var half := back * 0.5 + 0.3
	var at := PackedVector2Array()
	var path: PackedVector2Array = W.path
	var cum: PackedFloat32Array = W.cum
	var n := int((far if home else leaves) / speed / TICK) + 1
	for i in n:
		var s := far + back * 0.5 - i * TICK * speed if home else i * TICK * speed - back * 0.5
		if s < 0.0 or s > leaves + 0.5:
			at.append(Vector2.INF)
			continue
		var j := clampi(cum.bsearch(s), 1, cum.size() - 1)
		at.append(path[j - 1].lerp(path[j], clampf((s - cum[j - 1]) / maxf(0.001, cum[j] - cum[j - 1]), 0.0, 1.0)))
	var first := roundi(want / TICK)
	var best := first
	var least := INF
	for k in 80:
		var t0 := first + ((k + 1) if k % 2 == 1 else -k)       # (a second later, a second earlier, two seconds later ..)
		if t0 * TICK < from or t0 * TICK > to:
			continue
		var bad := 0
		for i in range(0, n, 2):
			if at[i] == Vector2.INF:
				continue
			for q in P.moves.get(t0 + i, []):
				if (q[0] as Vector2).distance_to(at[i]) < half + float(q[1]) + 0.15:
					bad += 1
			if bad >= least:
				break
		if bad < least:
			least = bad
			best = t0
			if bad == 0:
				break
	for i in n:
		if at[i] != Vector2.INF:
			(P.moves.get_or_add(best + i, []) as Array).append([at[i], half])
	return best * TICK


static func _person(f, G: Dictionary, who: Array, kinds: Array, i: int, sp: Dictionary) -> Dictionary:
	var C: Dictionary = cfg.folk
	var A: Dictionary = f.live_view.cfg.abreast
	var me := [who, i, "me"]
	var child: bool = kinds[i] == "child"
	var rc := rnd(me)
	var pair: bool = kinds.size() == 2 and child                # (one grown-up and a child: beside each other)
	var S := Abreast.spot(i if pair else [0, 2, 1, 3][i], float(f.live_view.cfg.child_behind_m), float(A.side_m))
	var woman: bool = G.folk[0].kind == "man" if i == 1 else rnd([me, 7]) < 0.45
	return {"at": sp.at, "y": f.walk_y(sp.at), "out": sp.out, "edge": sp.edge, "gap": sp.gap, "quay": sp.quay, "face": (sp.out as Vector2).rotated(deg_to_rad(float(C.turn)) * (rnd([me, 6]) * 2.0 - 1.0)),
		"kind": "woman" if woman else "man", "child": child,
		"tall": float(f.live_view.cfg.child_tall) * lerpf(0.9, 1.12, rnd([me, 8])) if child else lerpf(0.95, 1.04, rc),
		"look": Color(rc, fposmod(rc * 7.3, 1.0), fposmod(rc * 13.7, 1.0), 0.0), "step": rc, "behind": S[0], "by": S[1] + lerpf(0.15, 0.45, rnd(who)),
		"lamp": i == 0 and rnd([who, 9]) < float(C.lantern)}


## Who sets a light on the water, in what order: whoever of a family stands nearest to it, one or two of each. A child rather than a grown-up, and not whoever has the lantern (FEAST2).
static func _set_by(P: Dictionary) -> Array:
	var W: Dictionary = cfg.water
	var out := []
	var speed := Movers.speed_of("people")
	for gi in (P.groups as Array).size():
		var G: Dictionary = P.groups[gi]
		var by := range((G.folk as Array).size())
		var wants := func(F: Dictionary) -> float: return float(F.edge) - (float(cfg.life.child_first) if F.child else 0.0) + (3.0 if F.lamp else 0.0) + (2.5 if FeastLife.seat(F) else 0.0)
		by.sort_custom(func(a, b): return wants.call(G.folk[a]) < wants.call(G.folk[b]))
		var n := int(float(W.per_family) + rnd([G.hid, G.fam, "n"]))
		for k in mini(n, by.size()):
			out.append({"g": gi, "i": by[k], "there": there(G, G.folk[by[k]], speed) + 3.0, "e": float(G.folk[by[k]].edge) + rnd([G.hid, G.fam, k]) * 1.5})
	out.sort_custom(func(a, b): return a.e < b.e)
	out = out.slice(0, int(W.most))
	out.sort_custom(func(a, b): return a.there < b.there)
	return out


## Is there open water here: deep enough, no planks over it, no quay, breakwall or rock?
static func open_water(f, F: Dictionary, p: Vector2) -> bool:
	return float(f.height(p.x, p.y)) < -float(cfg.water.depth) and f.feet().deck_at(p) < -100.0 and not Mooring.within(F.stops, p) and not _in_a_hull(F.get("hulls", []), p, 0.45)


## FEAST2: is this inside a boat that lies there, or nearer to it than `keep`? hulls: [[where, which way it looks, half its length, half its width], ..]
static func _in_a_hull(hulls: Array, p: Vector2, keep: float) -> bool:
	for b in hulls:
		var d: Vector2 = p - b[0]
		if absf(d.dot(b[1])) < float(b[2]) + keep and absf(d.dot((b[1] as Vector2).orthogonal())) < float(b[3]) + keep:
			return true
	return false


## The boats that ride the water near p (Sea keeps them), as _in_a_hull reads them.
static func hulls(sea: Sea, p: Vector2, r: float) -> Array:
	var out := []
	if sea != null:
		for q in sea.floats:
			if is_instance_valid(q.node) and (q.node as Node3D).is_visible_in_tree():
				var B := (q.node as Node3D).global_transform
				var at := Vector2(B.origin.x, B.origin.z)
				if at.distance_to(p) < r:
					out.append([at, Vector2(B.basis.z.x, B.basis.z.z).normalized(), float(q.half_len), float(q.half_wid)])
	return out


## Quays, breakwalls and big rocks near the harbour, as [box, outline] (f.sea_blocks() has the room a boat keeps from them, and from piers: far too much for a light).
static func _stops(f, F: Dictionary, r: float) -> void:
	var out := []
	var box := Rect2(F.mid, Vector2.ZERO).grow(r)
	for s in f.services:
		if str(s.kind) == "breakwall" and s.has("pts"):
			out.append_array(Breakwall.shapes(s.pts, 0.6))
		elif str(s.kind) == "quay" and s.has("poly"):
			out.append_array(Quay.parts(s.poly, 0.5))
	out.append_array(SeaRocks.blocks())
	F.stops = out.map(func(R): return Mooring.boxed(PackedVector2Array(R))).filter(func(b): return (b[0] as Rect2).intersects(box))


## How far a light drifts free from here that way, at most `most` metres.
static func free_way(f, F: Dictionary, from: Vector2, d: Vector2, most: float) -> float:
	var s := 0.0
	while s < most and open_water(f, F, from + d * (s + 0.7)):
		s += 0.7
	return s


## The light number k: where it is put down, and the way it drifts.
static func _light(f, P: Dictionary, k: int) -> void:
	var W: Dictionary = cfg.water
	var T: Dictionary = cfg.times
	var n: int = P.set_by.size()
	if k >= n:
		return
	var q: Dictionary = P.set_by[k]
	var G: Dictionary = P.groups[q.g]
	var F: Dictionary = G.folk[q.i]
	var who := [G.hid, G.fam, q.i, "light"]
	var step := FeastLife.ahead(f, P, F)                         # (FEAST2: a few steps to the water, and they bend down)
	var there: float = float(q.there) + FeastLife.before(step)
	var t := maxf(first_light() + float(T.lights) * (float(k) / maxf(1.0, n - 1.0)), there)
	if k == 0:
		t = maxf(first_light(), there)
	if step > 0.0:                                             # (not while somebody who comes later passes between them and the water)
		var to: Vector2 = F.at + (F.out as Vector2) * step
		var late := []
		for i in (P.tails as Array).size():
			var T0: Array = P.tails[i]
			if int(T0[2]) > int(q.g) and Geometry2D.get_closest_points_between_segments(T0[0], T0[1], F.at, to)[0].distance_to(Geometry2D.get_closest_points_between_segments(T0[0], T0[1], F.at, to)[1]) < 0.5:
				var O: Dictionary = P.groups[T0[2]]
				late.append(float(O.t0) + float(O.way.len) / Movers.speed_of("people"))
		late.sort()
		for a: float in late:
			if a > t - 5.0 and a < t + 7.0:
				t = a + 5.0
	var from: Vector2 = F.at + (F.out as Vector2) * (float(F.edge) + 0.4)
	var off := 0.0
	while off < 4.0 and not open_water(f, P.front, from):               # (off the beach, to where it floats)
		off += 0.35
		from += (F.out as Vector2) * 0.35
	if not open_water(f, P.front, from):
		return
	var dir := Vector2.ZERO
	var far := 0.0
	var want := pick(W.far, rnd([who, 2]))
	for a: float in [0.0, 0.3, -0.3, 0.6, -0.6, 0.95, -0.95, 1.3, -1.3]:   # the way that is free far enough, the straightest first
		var d := (F.out as Vector2).slerp(P.front.out, 0.4).normalized().rotated(a + (rnd([who, 1]) - 0.5) * 0.5)
		var s := free_way(f, P.front, from, d, want + 1.5)
		if s > far + 2.0 or dir == Vector2.ZERO:
			far = s
			dir = d
		if far >= want:
			break
	far = clampf(far - 1.0, 0.0, want)
	var L := {"t": t, "who": [q.g, q.i], "from": from, "dir": dir, "far": far, "slows": pick(W.slows, rnd([who, 3])), "sway": float(W.sway) * (rnd([who, 4]) * 2.0 - 1.0) * smoothstep(0.0, 6.0, far),
		"phase": rnd([who, 5]) * TAU, "out": bell() + pick(T.burnt, rnd([who, 6])), "seed": rnd([who, 7])}
	for i in range(1, int(far / 0.6) + 2):                      # (where it swings, too, there must be water)
		if not open_water(f, P.front, _drifted(L, minf(far, i * 0.6))):
			L.sway = 0.0
			break
	if rnd([who, 8]) < float(W.early):                           # FEAST2: a few burn down long before the others
		L.out = minf(L.out, t + float(W.lower_s) + pick(W.early_s, rnd([who, 9])))
	L["wind"] = rnd([Records.today, "breeze"]) * TAU
	for much: float in [1.0, 0.6, 0.3, 0.0]:                    # and what the breeze does with it: as much of it as leaves it on open water all its time
		L["flow"] = much * float(W.flow_m)
		var free := true
		var at := t + float(W.lower_s) + 3.0
		while free and much > 0.0 and at < float(L.out):
			free = open_water(f, P.front, light_at(L, at)[0])
			at += 2.0
		if free:
			break
	F["sets"] = {"t": t, "ahead": step, "y": f.walk_y(F.at + (F.out as Vector2) * step)}
	P.lights.append(L)


## FEAST2: one of those that drift far burns longest, alone on the dark water until just before dawn.
static func _last_one(P: Dictionary) -> void:
	var best := {}
	for q in P.lights:
		if float(q.far) > 9.0 and (best.is_empty() or float(q.seed) > float(best.seed)):
			best = q
	if not best.is_empty():
		best.out = bell() + float(cfg.times.last)


# ---------------------------------------------------------------- the lanterns of the harbour

## Lines along the house fronts that look on the harbour, and lanterns at the edge of piers and quays.
static func lines(f, tid: int, P: Dictionary) -> void:
	var L: Dictionary = cfg.lines
	var T: Dictionary = cfg.times
	P["lines"] = []
	P["ropes"] = []
	var mid: Vector2 = P.front.mid
	if mid == Vector2.INF:
		return
	# the fronts: the side of a house that looks at the water, with nothing before it
	var walls := []
	var houses: Array = f.plots.houses.filter(func(h): return str(h.get("kind", "")) != "annex" and (h.m as Vector2).distance_to(mid) < float(L.near_m) + 25.0)
	for h in houses:
		var hid: String = f.house_id(h)
		if int(h.get("town", 0)) != tid or not f.house_nodes.has(h.key) or int(Play.homes.get(hid, 0)) <= 0 or f._site_for(hid) != null:
			continue
		var poly := PackedVector2Array(h.poly)
		var best := []
		var bs := 0.45
		for i in poly.size():
			var a := poly[i - 1]
			var b := poly[i]
			var m := (a + b) * 0.5
			var out := a.direction_to(b).orthogonal()
			if out.dot(m - (h.m as Vector2)) < 0.0:
				out = -out
			var sea := Island.seaward(m.x, m.y)
			if a.distance_to(b) < 2.5 or out.dot(sea) < bs or m.distance_to(mid) > float(L.near_m):
				continue
			var ray := PackedVector2Array([m + out * 0.5, m + out * float(L.clear_m)])
			if houses.any(func(o): return o != h and not Geometry2D.intersect_polyline_with_polygon(ray, PackedVector2Array(o.poly)).is_empty()):
				continue
			bs = out.dot(sea)
			best = [a, b, out]
		if not best.is_empty():
			var y: float = (f.house_nodes[h.key] as Node3D).global_position.y
			if (best[1] - best[0] as Vector2).dot((best[2] as Vector2).orthogonal()) < 0.0:   # (all of them run the same way round)
				best = [best[1], best[0], best[2]]
			walls.append({"a": best[0] + best[2] * float(L.off_m), "b": best[1] + best[2] * float(L.off_m), "y": maxf(y, f.height(((best[0] + best[1]) * 0.5).x, ((best[0] + best[1]) * 0.5).y)) + float(L.high), "out": best[2], "d": ((best[0] + best[1]) as Vector2 * 0.5).distance_to(mid)})
	walls.sort_custom(func(a, b): return a.d < b.d)
	var n := 0
	var used := walls.slice(0, 9)
	for w in used:
		if n < int(L.houses):
			n += _hang(P, Vector3(w.a.x, w.y, w.a.y), Vector3(w.b.x, w.y, w.b.y), L)
		for o in used:                                        # from this house to the next
			var gap: float = (w.b as Vector2).distance_to(o.a)
			if o != w and gap <= float(L.gap_m) and gap > 0.15 and absf(float(w.y) - float(o.y)) < 3.2 and n < int(L.houses) and (w.out as Vector2).dot(o.out) > 0.2:
				n += _hang(P, Vector3(w.b.x, w.y, w.b.y), Vector3(o.a.x, o.y, o.a.y), L)
	# along the water: outside the planks and the quay's edge, a hand below them
	var edge := []
	for s in pieces(f, tid):
		if str(s.kind) == "quay":
			OnQuay.ready()
			var K := OnQuay.keeps(f, s)
			var u := float(L.edge_m) * 0.5
			while u < Quay.length(s.pts):
				var p := _along(s.pts, u)
				var out: Vector2 = f.quays().seaward(p)
				if not (K.blocks as Array).any(func(b): return str(b[3]) != "water" and Geometry2D.is_point_in_polygon(p - out * 0.4, b[0])):
					edge.append(Vector3(p.x + out.x * 0.14, float(s.get("y_deck", QuayTool.deck())) - float(L.edge_drop), p.y + out.y * 0.14))
				u += float(L.edge_m)
		else:
			var A := Piers.line_of(s, f.dock_length() - Piers.head())
			var d: Vector2 = A.dir
			var side := d.orthogonal()
			var u := 1.6
			while u < float(A.len) - 0.2:
				for k: float in [1.0, -1.0]:
					var o := u + (0.0 if k > 0.0 else float(L.edge_m) * 0.5)
					var half := float(Piers.cfg.walk_width) if o < float(A.walk) else float(Piers.cfg.head_width)
					var p: Vector2 = A.at + d * o + side * k * (half * 0.5 + 0.12)
					if o < float(A.len) and f.feet().deck_at(p) < -100.0 and float(f.height(p.x, p.y)) < 0.1 and f.quays().at(p, 0.2).is_empty():
						edge.append(Vector3(p.x, f.feet().deck_at(p - side * k * 0.3) - float(L.edge_drop), p.y))
				u += float(L.edge_m)
	edge = edge.filter(func(e): return e.y > -10.0)
	edge.sort_custom(func(a, b): return Vector2(a.x, a.z).distance_squared_to(mid) < Vector2(b.x, b.z).distance_squared_to(mid))
	for e in edge.slice(0, int(L.edge)):
		P.lines.append({"at": e, "seed": rnd([e, "edge"]), "low": true})
	var all: Array = P.lines
	for i in all.size():                                       # lit and put out one after the other
		var k := (float(i) + rnd(i)) / all.size()
		all[i]["t"] = bell() + pick(T.lit, k)
		all[i]["out"] = bell() + pick(T.out, k)
		all[i]["up"] = pick(T.up, k)
		all[i]["down"] = pick(T.down, k)


## One stretch of line with its lanterns. Returns how many.
static func _hang(P: Dictionary, a: Vector3, b: Vector3, L: Dictionary) -> int:
	var long := a.distance_to(b)
	var n := maxi(1, int(long / float(L.every_m)))
	var sag := float(L.sag_m) * minf(1.0, long / 5.0)
	var rope := PackedVector3Array()
	for i in 9:
		var u := i / 8.0
		rope.append(a.lerp(b, u) - Vector3(0, sag * 4.0 * u * (1.0 - u), 0))
	P.ropes.append(rope)
	for i in n:
		var u := (i + 0.5 + 0.25 * (rnd([a, i]) - 0.5)) / n
		P.lines.append({"at": a.lerp(b, u) - Vector3(0, sag * 4.0 * u * (1.0 - u) + 0.02, 0), "seed": rnd([a, b, i]), "low": false})
	return n


# ---------------------------------------------------------------- at this moment

## Where a light is at second t: [where (x, z), how much of the way from the hand to the water it has come (0 to 1), how bright (0 to 1): before it is set it is already in their hand, and lit there].
static func light_at(q: Dictionary, t: float) -> Array:
	var W: Dictionary = cfg.water
	var e: float = t - float(q.t)
	var down := clampf(e / float(W.lower_s), 0.0, 1.0)
	var on := maxf(0.0, e - float(W.lower_s))
	var s := float(q.far) * (1.0 - exp(-on / float(q.slows)))
	var p := _drifted(q, s)
	if on > 0.0 and float(q.get("flow", 0.0)) > 0.0:
		p += breeze(p, t, q.wind) * float(q.flow) * smoothstep(0.0, 16.0, on)
	var how := smoothstep(-float(W.hand_s), 0.0, e) if e < 0.0 else 1.0
	var left: float = float(q.out) - t
	if left < 7.0:                                             # (it gutters before it goes out)
		how *= smoothstep(0.0, 5.0, left) * (1.0 - 0.45 * maxf(0.0, sin(t * 5.3 + float(q.seed) * 40.0) * sin(t * 3.1 + float(q.seed) * 90.0)) * smoothstep(7.0, 5.0, left))
	return [p, down, how]


## FEAST2: what the evening's breeze does to a light at p: a slow pattern over the whole bay, about 1 at most in each direction, the same for all: so those near each other go together, and between two such places
## they come closer or part.
static func breeze(p: Vector2, t: float, wind: float) -> Vector2:
	var a := p.x * 0.41 + p.y * 0.23 + t * 0.085 + wind
	var b := p.y * 0.47 - p.x * 0.19 - t * 0.067 + wind * 2.0
	return Vector2(sin(a) + 0.5 * sin(b * 1.7 + 1.0), sin(b) + 0.5 * sin(a * 1.6 + t * 0.05 + 2.0))


## Where it is after `s` metres.
static func _drifted(q: Dictionary, s: float) -> Vector2:
	var side: float = float(q.sway) * (sin(s * 0.45 + float(q.phase)) - sin(float(q.phase)))
	return (q.from as Vector2) + (q.dir as Vector2) * s + (q.dir as Vector2).orthogonal() * side


## How bright a lantern of the harbour is at second t.
static func lit(q: Dictionary, t: float) -> float:
	return smoothstep(float(q.t), float(q.t) + 1.5, t) * (1.0 - smoothstep(float(q.out), float(q.out) + 1.5, t))


## The second at which somebody is at their place, and the one at which they leave it.
static func there(G: Dictionary, F: Dictionary, speed: float) -> float:
	return float(G.t0) + (float(F.get("len", G.way.len)) + float(F.behind)) / speed


static func leaves(G: Dictionary, F: Dictionary, speed: float) -> float:
	return float(G.t1) + (float(F.behind) + float(F.get("wait", 0.0))) / speed


## Where somebody of group G is at second t: {} = at home, else {"s" (metres along their way), "back", "still", "k" (0 on the way with the others, 1 at their own place), "turn" (0 to 1: turned to the sea)}.
static func where(G: Dictionary, F: Dictionary, t: float, speed: float) -> Dictionary:
	var far := float(F.get("len", G.way.len))
	var fade := float(F.get("fade", 3.0))
	var out: float = (t - float(G.t0)) * speed - float(F.behind)
	if out <= 0.0:
		return {}
	var home: float = (t - float(G.t1)) * speed - float(F.behind) - float(F.get("wait", 0.0))
	if home >= far:
		return {}
	if home > 0.0:
		return {"s": far - home, "back": true, "still": false, "k": 1.0 - smoothstep(0.0, fade, home), "turn": 1.0 - smoothstep(0.0, 0.9, home)}
	if out < far:
		return {"s": out, "back": false, "still": false, "k": smoothstep(fade, 0.0, far - out), "turn": 0.0}
	return {"s": far, "back": false, "still": true, "k": 1.0, "turn": smoothstep(0.0, 1.1, out - far)}


# ---------------------------------------------------------------- the town's book

## In every picture of that evening from the first light on: is anybody still carrying something?
static func watch(tid: int, hour: float) -> void:
	var day := Records.today
	var K: Dictionary = known.get(tid, {})
	if K.is_empty() or int(K.day) != day:
		K = {"day": day, "from": Coin.clock, "rest": true}
		known[tid] = K
	if bool(K.rest) and hour < 24.0:
		for ld in LiveFish.towns.get(tid, {}).get("loads", []):
			if float(ld.arrive) > hour:
				K.rest = false


## What the town's book may say of the week that is over (its number: week): {} = there was no such evening; else {"rest": it is certain that nobody was working}.
static func for_book(tid: int, week: int) -> Dictionary:
	ready()
	var K: Dictionary = known.get(tid, {})
	if not bool(cfg.on) or not is_week(week) or K.is_empty() or int(K.day) != week:
		return {}
	return {"rest": bool(K.rest) and float(K.from) < first_light() + 6.0}
