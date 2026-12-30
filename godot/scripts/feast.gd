class_name Feast
extends RefCounted
## FEAST1 (29 Dec 2026, Claude's own project; claude/the-feast.md): the one evening a year on which a town with a church or a chapel sets lights on the water. Rules of it only: which evening, who comes, where they
## stand, which way they go and when, where the lights drift. No node, no drawing (feast_view.gd), and no rule of the game asks anything here: it reads the town and changes nothing. Numbers: data/feast.json.
##
## Everything goes by the game's clock (Coin.clock: seconds since dawn) and by the town as it stands, with seeded chance: so at 5x and 10x it goes by faster, a pause stops it, and after a load it is where it was.
## Nothing of it is saved. The plan of one town (plan()) is made in small jobs, a few in each picture:
##   "front"   {"mid", "out", "spots": [{"at", "out", "edge" (metres to the water), "quay"}], "gathers": [Vector2]}
##   "groups"  [{"hid", "way" (as LiveView keeps ways: path, cum, len, ys ..), "t0", "t1", "folk": [{"spot", "at", "y", "face", "kind", "tall", "look", "step", "behind", "by", "lamp"}]}]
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
	P["taken"] = PackedVector2Array()
	P["boats"] = _boats(f, P.front.mid, float(cfg.front.reach_m) + 5.0)   # (they were out when the places were looked for in the morning)
	var jobs := []
	for q in fams:
		jobs.append(_family.bind(f, P, q))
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


static func _family(f, P: Dictionary, q: Dictionary) -> void:
	var F: Dictionary = P.front
	var T: Dictionary = cfg.times
	var C: Dictionary = cfg.folk
	if (P.taken as PackedVector2Array).size() >= int(C.most):
		return
	var W: Dictionary = P.ways[q.hid][0]
	var g: Vector2 = P.ways[q.hid][1]
	var who := [q.hid, q.fam]
	var kinds := ["adult"]                                      # (a family is two grown-ups and two children)
	if rnd([who, 1]) < float(C.second_adult):
		kinds.append("adult")
	if rnd([who, 2]) < float(C.child):
		kinds.append("child")
		if rnd([who, 3]) < float(C.second_child):
			kinds.append("child")
	var could := []
	for sp in F.spots:
		var d := (sp.at as Vector2).distance_to(g)
		if d <= float(cfg.front.own_m) and _free(P, sp.at) and not _in_a_boat(sp.at, P.boats):
			could.append([d * 0.45 + float(sp.k), sp, d])
	could.sort_custom(func(a, b): return a[0] < b[0])
	var best := {}
	for c in could.slice(0, 12):                                # (the best to which they can walk straight)
		if c[2] < 0.3 or _straight(f, g, c[1].at):
			best = c[1]
			break
	if best.is_empty():
		return
	var speed := Movers.speed_of("people")
	var kids := kinds.has("child")
	var G := {"hid": q.hid, "fam": q.fam, "way": W, "folk": [], "g": g}
	G["t0"] = maxf(bell() + 1.0 + 3.0 * rnd([who, 4]), bell() + pick(T.there, rnd([who, 5])) - float(W.len) / speed)   # (who has far to go sets out first)
	G["t1"] = bell() + pick(T.home, rnd([who, 6]) * (0.55 if kids else 1.0))
	var near: Array = F.spots.filter(func(sp): return (sp.at as Vector2).distance_to(best.at) < 2.0)
	near.sort_custom(func(a, b): return (a.at as Vector2).distance_squared_to(best.at) < (b.at as Vector2).distance_squared_to(best.at))
	for sp in near:
		var i := (G.folk as Array).size()
		if i >= kinds.size():
			break
		if not _free(P, sp.at) or _in_a_boat(sp.at, P.boats):
			continue
		P.taken.append(sp.at)
		(G.folk as Array).append(_person(f, G, who, kinds, i, sp))
	P.groups.append(G)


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
			out.append({"g": gi, "i": by[k], "there": float(G.t0) + float(G.way.len) / speed + 4.0, "e": float(G.folk[by[k]].edge) + rnd([G.hid, G.fam, k]) * 1.5})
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
	for i in range(1, 11):                                      # (where it swings, too, there must be water)
		if not open_water(f, P.front, _drifted(L, far * i / 10.0)):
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
			at += 4.0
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


## Where somebody of group G is at second t: {} = at home, else {"s" (metres along the way), "back", "still", "k" (0 on the way, 1 on their own place), "turn" (0 to 1: turned to the sea)}.
static func where(G: Dictionary, F: Dictionary, t: float, speed: float) -> Dictionary:
	var far := float(G.way.len)
	var out: float = (t - float(G.t0)) * speed - float(F.behind)
	if out <= 0.0:
		return {}
	var home: float = (t - float(G.t1)) * speed - float(F.behind)
	if home >= far:
		return {}
	if home > 0.0:
		return {"s": far - home, "back": true, "still": false, "k": 1.0 - smoothstep(0.0, 3.0, home), "turn": 1.0 - smoothstep(0.0, 0.9, home)}
	if out < far:
		return {"s": out, "back": false, "still": false, "k": smoothstep(3.0, 0.0, far - out), "turn": 0.0}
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
