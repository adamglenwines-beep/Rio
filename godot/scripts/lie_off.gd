class_name LieOff
extends RefCounted
## LH1 (30 Dec 2026): a boat that would tie up after dark lies off the harbour, its lamp lit, until first light, unless the harbour's lighthouse is lit. Rules only: nothing here draws.
## Numbers: data/lie_off.json. Who keeps the light: lighthouse.gd. The lamps and the light itself: lighthouse_view.gd.
##
## The waiting is part of a boat's plan, worked out before it sails home: it sails to a place beside its own course that is clear of rocks, courses and the others that lie there, and comes in from there.
##   a route's boat   r.go.lies = {"at", "yaw", "way": the course from that place to the other town, "way_in": from its berth to that place, "takes": seconds in from there; "in": [from, to] parts of the
##                    day, once it is let in the same night}; at dawn it becomes r.go["in"] = [from, to] with the same way_in, and today's sailing waits for it (plan_routes)
##   a founding boat  v.lies = {.. "reach": v.gone when it is at that place, "go": v.gone when it comes in}; v.path ends at that place, v.secs is the whole of it
##   an exploring one t.lies = the same, for its way home; Chart.whole() counts it
## A boat makes up its mind when it turns for home; when the light is lit while one lies there, it comes in at once.
##
## WHY it waits is a list (reasons): each is a function (moment, field, town) -> the first moment from then on at which this reason does not hold. Moments are in days from today's dawn (1.25 = tomorrow at
## 0.25 of the day). It waits until none of them holds: a second one (rough water) needs its function here, its line in opens() and its name in the file, nothing else.

static var cfg := {}
static var asked := 0                       # how often a place to lie was looked for, and
static var spent := 0                       # microseconds of all of them (for the test)
static var no_room := 0                     # how often none was found: that boat comes in as before


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/lie_off.json"))


## The dark comes at another hour from now on: the boats that are not on their way home yet plan their evening anew.
static func again() -> void:
	_was = {"again": true}


static func reset() -> void:
	asked = 0
	spent = 0
	no_room = 0
	_was = {}


static func on(f) -> bool:
	ready()
	return bool(cfg.on) and f.land == "island"


# ------------------------------------------------------------------ why it waits

## Dark: from dusk (WINTER1: earlier in winter, later in summer) to dawn, unless the harbour's light is lit. tid < 0: a place with no town.
static func dark(when: float, _f, tid: int) -> float:
	if when - floorf(when) <= DayLength.dark_from(Records.today + int(floorf(when))) or Lighthouse.lit(tid):
		return when
	return floorf(when) + 1.0


## The first moment from `when` on at which a boat may tie up there. berth: where it would tie up (INF: at the town's first dock).
static func opens(f, tid: int, when: float, berth := Vector2.INF) -> float:
	if not on(f):
		return when
	var why := []
	for r in cfg.reasons:
		match str(r):
			"dark":
				why.append(dark.bind(f, tid))
			"rough":                                             # ROUGH1
				why.append(RoughSea.opens.bind(f, tid, berth))
	return clear(when, why)


## The first moment from `when` on at which none of these reasons holds; each is a function (moment) -> the first moment from then on at which it does not hold itself.
static func clear(when: float, why: Array) -> float:
	var t := when
	for again in 8:                                            # (one may be over only when another has begun)
		var was := t
		for r: Callable in why:
			t = maxf(t, r.call(t))
		if t == was:
			break
	return t


# ------------------------------------------------------------------ where it waits

## A place beside this course for this kind of boat: {"at", "yaw", "way", "way_in", "takes"}, or {} = there is no room. course: its berth first. ways: the other boats' courses; taken: [[place, length], ..].
static func spot(f, course: PackedVector2Array, boat: String, ways: Array, taken: Array) -> Dictionary:
	ready()
	var t0 := Time.get_ticks_usec()
	asked += 1
	var out := {}
	if course.size() >= 2:
		var may: Callable = f.boat_ways().may()
		var C: Dictionary = cfg.spot
		for keep: float in [float(C.ways), float(C.less)]:
			out = _look(course, boat, ways, taken, may, func(p: Vector2) -> float: return -PlotField.height(p.x, p.y), keep)
			if not out.is_empty():
				break
	spent += Time.get_ticks_usec() - t0
	if out.is_empty():
		no_room += 1
	return out


## The same with nothing asked of the game (the rule test gives its own water). depth: metres of water; may: is a boat clear of land, decks and boats at their places here?
static func _look(course: PackedVector2Array, boat: String, ways: Array, taken: Array, may: Callable, depth: Callable, keep: float) -> Dictionary:
	var C: Dictionary = cfg.spot
	var cum := SeaTraffic.lengths(course)
	var total: float = cum[-1]
	var z := Mooring.size_of(boat)
	var need := float(C.water.get(boat, C.water.leudo))
	var tries := []
	var s := minf(float(C.from), total * 0.3)
	while s <= minf(float(C.to), total * 0.6):
		for a: float in C.aside:
			for side: float in [1.0, -1.0]:
				tries.append([absf(s - float(C.best)) + a * 0.8 + (0.0 if side > 0.0 else 0.5), s, a * side])
		s += float(C.step)
	tries.sort_custom(func(p, q): return p[0] < q[0])
	var round_ := z.x * 0.5 + float(C.swing)
	for e in tries:
		var on_: Vector2 = SeaTraffic.spot(course, cum, e[1])
		var d := SeaTraffic.spot(course, cum, minf(e[1] + 4.0, total)) - SeaTraffic.spot(course, cum, maxf(e[1] - 4.0, 0.0))
		var p: Vector2 = on_ + Vector2(-d.y, d.x).normalized() * float(e[2])
		if float(depth.call(p)) < need or not may.call(p):
			continue
		var free := true
		for k in 8:
			var q := p + Vector2.from_angle(k * TAU / 8.0) * round_
			if float(depth.call(q)) < need * 0.7 or not may.call(q):
				free = false
				break
		if not free or taken.any(func(o): return (o[0] as Vector2).distance_to(p) < (float(o[1]) + z.x) * 0.5 + float(C.apart)):
			continue
		if _near(course, p, z.x * 0.5) or ways.any(func(w): return _near(w, p, z.x * 0.5 + keep)):
			continue
		var turn: float = absf(e[2]) * 1.3                        # how far before and after it leaves the course, and is back on it
		var join := maxf(minf(e[1], 8.0), e[1] - turn)
		var leave := minf(total - 1.0, e[1] + turn)
		if not _open(p, SeaTraffic.spot(course, cum, join), may) or not _open(p, SeaTraffic.spot(course, cum, leave), may):
			continue
		var way_in := PackedVector2Array()
		var way := PackedVector2Array([p, SeaTraffic.spot(course, cum, leave)])
		for i in course.size():
			if cum[i] < join - 0.5:
				way_in.append(course[i])
			elif cum[i] > leave + 0.5:
				way.append(course[i])
		way_in.append(SeaTraffic.spot(course, cum, join))
		way_in.append(p)
		var h := HarbourMaster.swing()                          # as the boats at the buoys: all point the same way, to where the water comes from
		return {"at": p, "yaw": atan2(h.x, h.y), "way": way, "way_in": way_in, "takes": SeaSpeed.seconds(boat, SeaLanes.length(way_in)), "kind": boat}
	return {}


static func _near(way: PackedVector2Array, p: Vector2, far: float) -> bool:
	for i in way.size() - 1:
		if Geometry2D.get_closest_point_to_segment(p, way[i], way[i + 1]).distance_squared_to(p) < far * far:
			return true
	return false


static func _open(a: Vector2, b: Vector2, may: Callable) -> bool:
	var n := maxi(1, int(ceil(a.distance_to(b) / 2.0)))
	for i in range(1, n):                                      # (its ends are looked at already: the place, and its own course)
		if not may.call(a.lerp(b, float(i) / n)):
			return false
	return true


## The courses of all other boats, as they are known now. own: the name of the boat that asks ("route:3", "v7", "x2").
static func ways_of(f, own: String) -> Array:
	var out := []
	for r in Routes.list:
		if not Routes.is_land(r) and own != "route:%d" % int(r.id):
			out.append(f._route_course(r))
	for v in Voyages.list:
		if own != "v%d" % int(v.id) and v.has("path"):
			out.append(v.path)
	for t in Chart.trips:
		if own != "x%d" % int(t.id) and t.has("path"):
			out.append(t.path)
			if t.has("back"):
				out.append(t.back)
	for tid in f.boat_ways()._ships():
		var W: Dictionary = f.trade_ship_way(tid)
		if not W.is_empty():
			out.append(W.way)
	for s in f.services:
		if s.has("outpost"):
			var ab: PackedVector2Array = PackedVector2Array(f.outpost_ends(s))
			if ab.size() == 2:
				out.append(f.sea_path(ab[0], ab[1]))
	if f.boats_node != null:                                    # the fishing boats: they leave before first light is long gone
		for c in f.boats_node.get_children():
			if c.has_meta("way") and not c.is_queued_for_deletion():
				out.append(c.get_meta("way"))
	return out.filter(func(w): return (w as PackedVector2Array).size() >= 2)


## Where the others lie, or will lie tonight: [[place, length], ..].
static func taken(own: String) -> Array:
	var out := []
	for r in Routes.list:
		if own != "route:%d" % int(r.id) and (r.get("go", {}) as Dictionary).has("lies"):
			out.append([r.go.lies.at, Mooring.size_of(str(r.boat)).x])
	for v in Voyages.list:
		if own != "v%d" % int(v.id) and v.has("lies"):
			out.append([v.lies.at, Mooring.size_of(str(v.boat)).x])
	for t in Chart.trips:
		if own != "x%d" % int(t.id) and t.has("lies"):
			out.append([t.lies.at, Mooring.size_of(str(t.boat)).x])
	return out


# ------------------------------------------------------------------ the boats of the routes

## The day of this route's boat (r.go, just worked out) with the waiting in it. course: from its berth to the other town.
static func plan_route(f, r: Dictionary, course: PackedVector2Array) -> void:
	var go: Dictionary = r.go
	go.erase("lies")
	if go.has("usual"):
		go.back_to = go.usual
		go.erase("usual")
	if not on(f) or not bool(r.get("sails", true)):
		return
	var back := float(go.back_to) + float(go.get("late", 0.0))
	if opens(f, int(r.from), back, course[0]) <= back:
		return
	var L := spot(f, course, str(r.boat), ways_of(f, "route:%d" % int(r.id)), taken("route:%d" % int(r.id)))
	if L.is_empty():
		return
	go["usual"] = float(go.back_to)
	go.back_to = minf(float(go.back_from) + (float(go.back_to) - float(go.back_from)) * SeaLanes.length(L.way) / maxf(1.0, SeaLanes.length(course)), float(cfg.last) - float(go.get("late", 0.0)))
	go["lies"] = L


## Sunrise, before anything else of the new day: who lay outside has not come in yet.
static func dawn(f) -> void:
	for r in Routes.list:
		var go: Dictionary = r.get("go", {})
		if go.has("lies"):
			var L: Dictionary = go.lies
			go.erase("lies")
			go.erase("usual")
			go.erase("in")
			var i: Array = L.get("in", [])
			if i.is_empty():
				var from := maxf(0.0, opens(f, int(r.from), 1.0, L.way_in[0]) - 1.0)      # (ROUGH1: above 1 when it lies there all day)
				i = [from, from + float(L.takes) / _day()]
			else:
				i = [float(i[0]) - 1.0, float(i[1]) - 1.0]
			if float(i[1]) > 0.0:
				L["in"] = i
				go["in"] = L
		elif go.has("in"):
			var L: Dictionary = go["in"]
			if float(L["in"][1]) > 1.0:                         # ROUGH1: it has lain there all day, and is still there or only just coming in
				var from := float(L["in"][0]) - 1.0
				if from >= 0.0:
					from = maxf(from, opens(f, int(r.from), 1.0, L.way_in[0]) - 1.0)
				L["in"] = [from, from + float(L.takes) / _day()]
			else:
				go.erase("in")


## The part of the day before which this route's boat cannot sail: it is only just coming in (0 = it lay at its berth).
static func ready_from(go: Dictionary) -> float:
	return float(go["in"]["in"][1]) + float(cfg.turn_round) / _day() if go.has("in") else 0.0


## What this boat does about it at this part of the day: "" nothing (it follows its day), "off" it is on its way to that place or lies there, "in" it comes in from there (or waits to be let in).
static func doing(go: Dictionary, phase: float, late_in := 0.0) -> String:
	if go.has("in") and phase < float(go["in"]["in"][1]) + late_in:
		return "in"
	if not go.has("lies") or phase < float(go.turns) + float(go.get("late", 0.0)):
		return ""
	return "in" if go.lies.has("in") and phase >= float(go.lies["in"][0]) else "off"


## The place that goes with it.
static func place(go: Dictionary, phase: float, late_in := 0.0) -> Dictionary:
	return go["in"] if go.has("in") and phase < float(go["in"]["in"][1]) + late_in else go.get("lies", {})


## Lies this boat outside at this moment, at its place?
static func lies(go: Dictionary, phase: float) -> bool:
	match doing(go, phase):
		"in":
			return phase < float((go["in"] if go.has("in") else go.lies)["in"][0])
		"off":
			return phase >= float(go.back_to) + float(go.get("late", 0.0))
	return false


## When a route's boat is tied up at home again, in parts of today (above 1: tomorrow).
static func home_at(go: Dictionary, phase: float) -> float:
	if go.has("in") and phase < float(go["in"]["in"][1]):
		return float(go["in"]["in"][1])
	if not go.has("lies"):
		return float(go.back_to) + float(go.get("late", 0.0))
	return float(go.lies["in"][1]) if go.lies.has("in") else 1.0 + float(go.lies.takes) / _day()


# ------------------------------------------------------------------ the boats that are sent off

## A founding boat casts off, or an exploring one is sent, or the light has been lit or has gone out since: how long will it lie off? now: seconds of the day; the boat has not begun this leg yet.
## (An exploring one that lands nowhere on its way out is asked about its way home only.)
static func plan_trip(f, v: Dictionary, now: float) -> void:
	var trip: bool = v.has("isle")
	var own := ("x%d" if trip else "v%d") % int(v.id)
	if v.has("lies"):                                          # as it was
		if not trip:
			v.secs = float(v.lies.usual)
			v.path = v.lies.path
		v.erase("lies")
	if not on(f) or not v.has("path"):
		return
	var tid := int(v.from) if trip else _town_at(f, v.site)
	var whole := Chart.whole(v) if trip else float(v.secs)
	var there := (now + whole - float(v.gone)) / _day()
	var home: PackedVector2Array = Chart.way_home(v) if trip else v.path   # the harbour it comes to first
	if not trip:
		home = home.duplicate()
		home.reverse()
	if opens(f, tid, there, home[0]) <= there:
		return
	var L := spot(f, home, str(v.boat), ways_of(f, own), taken(own))
	if L.is_empty():
		return
	var leg := float(v.get("secs_back", v.secs)) * SeaLanes.length(L.way) / maxf(1.0, SeaLanes.length(home))
	L["reach"] = (Chart.turns(v) if trip else 0.0) + leg
	L["go"] = maxf(float(L.reach), float(v.gone) + opens(f, tid, there, home[0]) * _day() - now)
	if not trip:
		L["usual"] = float(v.secs)
		L["path"] = v.path
		v.path = (L.way as PackedVector2Array).duplicate()
		v.path.reverse()
		v.secs = float(L.go) + float(L.takes)
	v["lies"] = L


## Whose harbour a founding boat comes to: a town that is there already has its lighthouse; a place still being built has none.
static func _town_at(f, site: Vector2) -> int:
	for s in f.services:
		if Towns.is_well(str(s.kind)) and (s.at as Vector2).distance_to(site) < 0.5:
			return -1 if Founding.is_site(s) else int(s.get("town", 0))
	return -1


## SAIL1: how the way in from there begins and ends (SailPace.ends, seen from home): it lies at anchor at the one end and comes to its berth, if it has one, at the other.
static func legs(v: Dictionary, p: PackedVector2Array) -> Vector2:
	return SailPace.ends(p, "lane" if v.has("berth") and v.has("isle") else 0.0, 0.0)


## Where a boat that was sent off is, `s` seconds after it left, once it is at that place: {"at", "heading", "t", "off": "lies" or "in"}. way_in: that piece of its course (or beside it). {} = it is not there yet.
static func at(v: Dictionary, s: float, way_in: PackedVector2Array, ends := {}) -> Dictionary:
	var L: Dictionary = v.get("lies", {})
	if L.is_empty() or s < float(L.reach):
		return {}
	var h := Vector2(sin(float(L.yaw)), cos(float(L.yaw)))
	if s < float(L.go):
		return {"at": L.at, "heading": h, "t": 1.0, "off": "lies", "back": true}
	var takes := maxf(0.001, float(L.takes))
	var p: PackedVector2Array = way_in if way_in.size() >= 2 else L.way_in
	var u := 1.0 - SailPace.behind(ends, (s - float(L.go)) / takes, SeaSpeed.gather(takes), takes, SeaLanes.length(p), str(v.boat), SailPace.turned(legs(v, p)))
	var w := SeaLanes.along(p, u)
	return {"at": w.at, "heading": turned(-(w.heading as Vector2), L, w.at), "t": u, "off": "in", "back": true}


## How it points near that place: it swings round to lie there over its last metres, and out of it over its first.
static func turned(head: Vector2, L: Dictionary, p: Vector2) -> Vector2:
	var yaw := lerp_angle(float(L.yaw), atan2(head.x, head.y), smoothstep(0.0, 11.0, p.distance_to(L.at)))
	return Vector2(sin(yaw), cos(yaw))


## That place as a berth, for everything that draws a boat at its berth (Mooring.tie: a rope from the bow down into the water).
static func berth(L: Dictionary) -> Dictionary:
	ready()
	var h := Vector2(sin(float(L.yaw)), cos(float(L.yaw)))
	return {"how": "buoy", "at": L.at, "yaw": L.yaw, "kind": L.kind, "key": "off", "lane": [], "way": [], "under": float(cfg.anchor.deep),
		"float": (L.at as Vector2) + h * (Mooring.size_of(str(L.kind)).x * 0.5 + float(cfg.anchor.ahead))}


# ------------------------------------------------------------------ the clock

static func _day() -> float:
	Coin.ready()
	return float(Coin.cfg.rent.every_seconds)


static var _was := {}                        # town -> was its light lit when the boats' plans were last made?

## At every step of the rules, before the boats move on. now: seconds since dawn.
static func look(f, now: float) -> void:
	if not on(f) or (Routes.list.is_empty() and Voyages.list.is_empty() and Chart.trips.is_empty()):
		return
	var phase := now / _day()
	var lit := {}
	for tid in Towns.ids():
		lit[int(tid)] = Lighthouse.lit(int(tid))
	lit["sea"] = RoughSea.version                              # ROUGH1
	var other := lit != _was
	_was = lit
	for r in Routes.list:
		var go: Dictionary = r.get("go", {})
		if go.is_empty() or Routes.is_land(r):
			continue
		if other and phase < float(go.back_from) + float(go.get("late", 0.0)) - 0.01:   # not on its way home yet: its evening is planned anew
			var c: PackedVector2Array = f._route_course(r)
			if c.size() >= 2:
				plan_route(f, r, c)
		elif lies(go, phase):
			var L: Dictionary = go["in"] if go.has("in") else go.lies
			if opens(f, int(r.from), phase, L.way_in[0]) <= phase and (not L.has("in") or float(L["in"][0]) > phase + 0.0001):   # the light is lit: in it comes
				L["in"] = [phase, phase + float(L.takes) / _day()]
	for v in Voyages.list + Chart.trips:
		var trip: bool = v.has("isle")
		if v.has("rough"):                                     # (ROUGH1: it has not left yet: RoughSea.look)
			continue
		if not trip and (Voyages.waits(v) or float(v.gone) > 0.0 and not v.has("lies")):   # (still loading; or on its way straight in)
			continue
		var L: Dictionary = v.get("lies", {})
		if other and (float(v.gone) < (float(v.secs) if trip else 0.001)) or not trip and not bool(v.get("asked", false)):
			v["asked"] = true
			plan_trip(f, v, now)
		elif not L.is_empty() and float(v.gone) >= float(L.reach) and float(v.gone) < float(L.go):
			if opens(f, int(v.from) if trip else _town_at(f, v.site), phase, L.way_in[0]) <= phase:
				L.go = float(v.gone)
				if not trip:
					v.secs = float(L.go) + float(L.takes)


## A route is given up while its boat is at sea on this way, or lies off its harbour (field.end_route): it is `along` of `course` now, and `t` is the trip it becomes (Chart.call_home).
static func called_home(f, t: Dictionary, go: Dictionary, course: PackedVector2Array, along: float, now: float) -> void:
	var phase := now / _day()
	var how := doing(go, phase)
	var L: Dictionary = go.get("in", go.get("lies", {}))
	if how == "" or L.is_empty():
		plan_trip(f, t, now)
		return
	L = L.duplicate()
	var gone := float(t.gone)
	if how == "off" and along > 0.001:                         # still on its way to that place
		var left := along * SeaLanes.length(course)
		L["reach"] = gone + left / SeaSpeed.pace(str(t.boat))
	else:
		L["reach"] = gone - (0.0 if how == "off" or lies(go, phase) else (phase - float(L["in"][0])) * _day())   # it lies there, or is coming in
	L["go"] = maxf(float(L.reach), gone + (opens(f, int(t.from), phase, L.way_in[0]) - phase) * _day()) if how == "off" or lies(go, phase) else float(L.reach)
	L.erase("in")
	t["lies"] = L


## The seconds a boat sent off now would lie off a harbour, on top of its way (before it is sent: the cards).
static func adds(f, tid: int, now: float, whole: float) -> float:
	var there := (now + whole) / _day()
	return maxf(0.0, opens(f, tid, there) - there) * _day()
