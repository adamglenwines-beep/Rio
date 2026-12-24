class_name BoatWays
extends RefCounted
## E3: the town's side of sea_traffic.gd: which boats sail today, from where to where and when, and the ways they were given. The five
## places in plot_field.gd that draw boats ask it: way(key, "out" or "back", the usual course) and late(key, leg, the usual turn).
## Worked out again when a berth, a route, a founding trip or the day's visit of a trading ship changes, a little in each frame; the
## boats keep their old ways until then. `--oldways` starts the game without it, for before-and-after pictures.

var f: PlotField
var plan: SeaTraffic
var version := 0
var _by_key := {}
var _doing: SeaTraffic
var _sig := ""
var _done := {}                        # what was worked out for the last few sorts of day: the facts it was for -> SeaTraffic
var _solid := {}                       # 2 m squares a boat keeps out of: docks, dockhouses, boats at their places
var _solid_for := -1


func _init(field: PlotField) -> void:
	f = field
	SeaTraffic.ready()


static func on() -> bool:
	return SeaTraffic.on() and HarbourMaster.on() and PlotField.land == "island" and not PlotField.flag("--oldways")


## The course a boat keeps to on this leg, from its home to the other end (the boat comes home along it the other way round).
func way(key: String, leg: String, usual: PackedVector2Array) -> PackedVector2Array:
	if plan == null or not plan.chosen.has(key) or not plan.chosen[key].has(leg):
		return usual
	var b: Dictionary = _by_key.get(key, {})
	if b.is_empty() or b.way != usual:                          # its berth has moved since
		return usual
	var side := float(plan.chosen[key][leg][0])
	return plan.way_of(b, side if leg == "out" else -side)


func late(key: String, leg: String, usual: float) -> float:
	if plan == null or not plan.chosen.has(key) or not plan.chosen[key].has(leg):
		return usual
	return usual + float(plan.chosen[key][leg][1])


## Once a frame, before the boats are moved. `all` = to the end now (after a load, and for the checks).
func look(all := false) -> void:
	if not on():
		plan = null
		return
	var sig := _signature()
	if sig != _sig:
		_sig = sig
		if _done.has(sig):
			_take(_done[sig])
			_doing = null
		else:
			_doing = SeaTraffic.new(_boats(), _may(), float(Coin.cfg.rent.every_seconds))
			all = all or plan == null
	if _doing != null and _doing.work(100000.0 if all else float(SeaTraffic.cfg.slice_ms)):
		if _done.size() > 3:
			_done.erase(_done.keys()[0])
		_done[sig] = _doing
		_take(_doing)
		_doing = null


func _take(p: SeaTraffic) -> void:
	plan = p
	version += 1
	_by_key = {}
	for b in p.boats:
		_by_key[b.key] = b


## Everything the ways depend on, as one number. The same town on the same sort of day gives the same one.
func _signature() -> String:
	var hm := f.moorings()
	var today := []
	for v in Voyages.list:
		today.append([v.id, int(v.total) - int(v.days)])
	for r in Routes.list:
		today.append([r.id, r.boat])
	for tid in _ships():
		today.append(tid)
	return "%d %d %d %d" % [hm.version, hash(f._boats_sig), hash(f._moored_sig), hash(today)]


## The towns a trading ship calls at today.
func _ships() -> Array:
	TradePost.ready()
	var out := []
	for s in f.services:
		if str(s.kind) == "trade_post" and not s.has("site"):
			var tid := int(s.get("town", 0))
			if int(TradePost.of(Towns.book(tid)).days) == int(TradePost.cfg.ship.every_days) - 1 and not tid in out:
				out.append(tid)
	return out


## Every boat's day as plain facts, for sea_traffic.gd: those that cannot give way first (founding trips, the trading ship), the route
## boats, which can also cast off later, last.
func _boats() -> Array:
	var cfg := SeaTraffic.cfg
	var out := []
	var hm := f.moorings()
	if f.moored_node:
		for c in f.moored_node.get_children():
			if not c.is_queued_for_deletion() and c.has_meta("moored"):
				var z := Mooring.size_of(str(c.get_meta("moored").kind))
				out.append({"key": str(c.get_meta("place", c.name)), "ln": z.x, "bm": z.y, "home": Vector2(c.position.x, c.position.z), "home_yaw": c.rotation.y})
	Voyages.ready()
	for v in Voyages.list:
		var p: PackedVector2Array = v.get("path", PackedVector2Array([v.a, v.b]))
		var z := Mooring.size_of(str(v.boat))
		var done := float(int(v.total) - int(v.days))
		out.append({"key": "voyage:%d" % int(v.id), "ln": z.x, "bm": z.y, "home": p[0], "way": p, "out": [0.0, 1.0], "even": true,
			"span": [done / maxf(1.0, float(v.total)), (done + 1.0) / maxf(1.0, float(v.total))], "sides": cfg.right.far})
	for tid in _ships():
		var W := f.trade_ship_way(tid)
		if W.is_empty():
			continue
		var S: Dictionary = TradePost.cfg.ship.sail
		var z := Mooring.size_of("leudo")
		out.append({"key": "ship:%d" % tid, "ln": z.x, "bm": z.y, "home": W.way[0], "way": W.way, "out": [S.in_from, S.in_to], "back": [S.out_from, S.out_to],
			"lie_yaw": atan2(-(W.out as Vector2).y, (W.out as Vector2).x), "seen": false, "sides": cfg.right.far})
	for s in f.services:
		if s.has("outpost") and int(s.outpost.workers) > 0:
			var ab := f.outpost_ends(s)
			if ab.is_empty():
				continue
			var key := "outpost:" + str(s.at)
			var pa := hm.spot(key)
			var c := f.sea_path(ab[0], ab[1]) if pa.is_empty() else hm.course_to(key, pa, ab[1])
			var z := Mooring.size_of(str(s.outpost.boat))
			var b := {"key": key, "ln": z.x, "bm": z.y, "home": c[0], "way": c, "out": Outposts.cfg.sail.out, "back": Outposts.cfg.sail.home, "sides": cfg.right.far}
			if not pa.is_empty():
				b["home_yaw"] = float(pa.yaw)
				b["lead"] = c[0].distance_to(c[1]) if c.size() > 2 else 0.0
			out.append(b)
	var S0 := f.fish_hours()
	for c in f.boats_node.get_children():
		if c.is_queued_for_deletion() or not c.has_meta("home"):
			continue
		var z := Mooring.size_of("tartana" if str(c.scene_file_path).contains("tartana") else "gozzo")
		var yaw: float = (c.get_meta("t0") as Transform3D).basis.get_euler().y
		var b := {"key": key_of(c), "ln": z.x, "bm": z.y, "home": c.get_meta("home"), "home_yaw": yaw}
		if bool(c.get_meta("sails", false)) and bool(S0.on) and not PlotField.flag("--nosail"):
			var S := f.boat_hours(c, S0, false)
			var w: PackedVector2Array = c.get_meta("way", PackedVector2Array())
			var spot: Vector2 = c.get_meta("spot")
			b["way"] = w if w.size() >= 2 else PackedVector2Array([b.home, spot])
			b["lead"] = float(c.get_meta("first", 0.0))
			b["far_yaw"] = atan2((spot - (b.home as Vector2)).x, (spot - (b.home as Vector2)).y)
			var o := [float(S.out_from), float(S.out_to)]
			var k := [float(S.back_from), float(S.back_to)]
			var most := minf(0.5 * (float(S0.out_to) - float(S0.out_from)), 0.4 * (float(S0.back_to) - float(S0.back_from)))   # (as boat_hours has it)
			b["lates"] = _lates(f.boat_turn(c), cfg.wait, most)
			if c.has_meta("ramp"):                                # the first of the morning it slides down its ramp, the last it is hauled up
				var share := clampf(float(S.get("ramp_share", 0.25)), 0.01, 0.9)
				o[0] += share * (o[1] - o[0])
				k[1] -= share * (k[1] - k[0])
			if c.has_meta("night"):                               # its day at sea is the night (Trades.night_phase)
				var N: Dictionary = Trades.cfg.night_boats
				var a := float(S.out_from) - 0.02
				var z2 := float(S.back_to) + 0.02
				for e in [o, k]:
					for i in 2:
						e[i] = float(N.from) + inverse_lerp(a, z2, float(e[i])) * float(N.span)
			b["out"] = o
			b["back"] = k
			b["sides"] = cfg.right.near
			b["trims"] = true
		out.append(b)
	var SR: Dictionary = Trades.cfg.boats.sail
	for e in f.route_ends():
		var c: PackedVector2Array = e.course
		var z := Mooring.size_of(str(e.r.boat))
		var u := float(e.late)
		var b := {"key": "route:%d" % int(e.r.id), "ln": z.x, "bm": z.y, "home": c[0], "way": c, "out": [float(SR.out_from) + u, float(SR.out_to) + u],
			"back": [float(SR.back_from) + u, float(SR.back_to) + u], "sides": cfg.right.far, "lates": _lates(u, cfg.late)}
		if not e.a.is_empty():
			b["home_yaw"] = float(e.a.yaw)
			b["far_yaw"] = float(e.b.yaw)
			b["lead"] = c[0].distance_to(c[1]) if c.size() > 2 else 0.0
			b["lead_far"] = c[-1].distance_to(c[-2]) if c.size() > 2 else 0.0
		out.append(b)
	return out


## What may be added to a boat's usual turn `u`, the nearest first, so that it stays between 0 and the last of `list`.
static func _lates(u: float, list: Array, most := 1.0) -> Array:
	var out := []
	for l in list:
		for x in [u + float(l), u - float(l)]:
			if x >= 0.0 and x <= minf(most, float(list.max())) and not out.has(snappedf(x - u, 0.001)):
				out.append(snappedf(x - u, 0.001))
	return out


## The name of a fishing family's boat: its place in the harbour, or its ramp's.
static func key_of(boat: Node3D) -> String:
	return str(boat.get_meta("place", "ramp:%s:%s" % [str(boat.get_meta("house", "")), str(boat.get_meta("home", ""))]))


## May a boat keep this far to the side? Deep enough with room to both sides, clear of piers and walls (the sea lanes' own map), and
## clear of docks, dockhouses and boats at their places.
func _may() -> Callable:
	var hm := f.moorings()
	if _solid_for != hm.version:
		_solid_for = hm.version
		_solid = {}
		var shapes := []
		for h in hm.hosts():
			shapes.append_array(Piers.shapes(h.line, 3.0))
		for s in f.services:
			if str(s.kind) == "dockhouse" and s.has("dir") and not s.has("site"):
				shapes.append(PlotField.dockhouse_rect(s, 3.0))
		for k in hm.spots:
			var o: Dictionary = hm.spots[k]
			if not o.poly.is_empty() and o.how != "beach":
				var z := Mooring.size_of(o.kind)
				shapes.append(HarbourMaster.hull(o.at, Vector2(sin(o.yaw), cos(o.yaw)), z.x, z.y, 2.0, 2.0))
		for poly in shapes:
			var pp := PackedVector2Array(poly)
			var lo := pp[0]
			var hi := pp[0]
			for q in pp:
				lo = lo.min(q)
				hi = hi.max(q)
			for x in range(int(floor(lo.x / 2.0)), int(floor(hi.x / 2.0)) + 1):
				for y in range(int(floor(lo.y / 2.0)), int(floor(hi.y / 2.0)) + 1):
					if Geometry2D.is_point_in_polygon(Vector2(x * 2.0 + 1.0, y * 2.0 + 1.0), pp):
						_solid[Vector2i(x, y)] = true
	var solid := _solid
	if not SeaLanes.is_set() or SeaLanes._ok.is_empty():
		return func(_p: Vector2) -> bool: return false
	return func(p: Vector2) -> bool:
		var c := SeaLanes._cell(p)
		return SeaLanes._free(c.x, c.y) and not solid.has(Vector2i(int(floor(p.x / 2.0)), int(floor(p.y / 2.0))))
