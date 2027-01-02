@abstract
extends "res://scripts/field/field_boats.gd"
## The field: boats to other places (S2, out of field_harbour.gd). Outposts, founding and exploring, the routes between towns, the trading ship, and the ways by sea they all take.
## Part of PlotField: see field_base.gd.

var courses_mi: MeshInstance3D = null
var _courses_sig := ""
var explore_metres := 0.0                                    # X3: the last exploring boat's course, for the scripted game's report


## The resource a camp at `at` would work: {"kind", "name", "at"} or {} if none is near enough.
func outpost_resource(at: Vector2) -> Dictionary:
	Outposts.ready()
	var best := {}
	for r in Island.resources():
		if Outposts.camp_for(str(r.kind)) == "":
			continue
		var d := at.distance_to(r.at)
		if d <= float(r.get("radius", 0.0)) + float(Outposts.cfg.kinds[r.kind].within) and (best.is_empty() or d < at.distance_to(best.at)):
			best = r
	return best


## The two ends of an outpost's crossing: [the home dock's end, the landing by the camp], or [].
func outpost_ends(s: Dictionary) -> Array:
	var key := str(s.at)
	if _outpost_ab.has(key):
		return _outpost_ab[key]
	var dock = _dock_of(int(s.outpost.home))
	if dock == null:
		return []
	var a: Vector2 = sea_end_of(dock, 6.0)
	Outposts.ready()                                          # (an outpost's boat in a game loaded on opening: the rules not read yet)
	var L: Dictionary = Outposts.cfg.landing
	var dir := (a - (s.at as Vector2)).normalized()
	var b: Vector2 = s.at
	var d := 0.0
	while d < float(L.look):
		var q: Vector2 = (s.at as Vector2) + dir * d
		if height(q.x, q.y) < float(L.sea_below):
			b = q + dir * float(L.off_shore)
			break
		d += float(L.step)
	_outpost_ab[key] = [a, b]
	return _outpost_ab[key]


## K2: how far an outpost's boat sails one way, round the land (-1 if the home town has no dock).
func outpost_metres(s: Dictionary) -> float:
	var ab := outpost_ends(s)
	return -1.0 if ab.is_empty() else SeaLanes.length(sea_path(ab[0], ab[1]))


## What the boats and the trade post took today of a town's unsold day goods: {good: units}.
func shipped_today(tid: int) -> Dictionary:
	var b := Towns.book(tid)
	var shipped := {}
	for g in Routes.took.get(tid, {}):
		shipped[g] = int(shipped.get(g, 0)) + int(Routes.took[tid][g])
	for g in (b.get("post", {}) as Dictionary).get("took", {}):
		shipped[g] = int(shipped.get(g, 0)) + int(b.post.took[g])
	return shipped


## N34 (27 Dec 2026): each camp's day is done when its boat is home in the evening (camps_home), and told at the day's end.
func outposts_day() -> String:
	camps_home()
	for s in services:
		if s.has("outpost"):
			s.outpost.erase("home_today")
	var said := _camps_said
	_camps_said = PackedStringArray()
	return "" if said.is_empty() else "The outposts' boats came home: %s." % ", ".join(said)


var _camps_said := PackedStringArray()


## The outposts' boats are home: what they bring is in the town's stock from now on.
func camps_home() -> void:
	Outposts.ready()
	var said := _camps_said
	var used := {}                                            # home town -> families already out at another camp
	var camp_boats := {}
	for s in services:
		if not s.has("outpost") or s.outpost.has("home_today"):
			continue
		var o: Dictionary = s.outpost
		o["home_today"] = true
		var home := int(o.home)
		var free := maxi(0, jobless_homes(home).size() - int(used.get(home, 0)))
		if not o.has("island"):                                # M1: where its stone is from
			o["island"] = isle_name(s.at)
			o["origin"] = stone_spot_origin(s.at)
		var bk := "%d/%s" % [home, str(o.boat)]                  # S3: the camp needs a boat of its home town's
		camp_boats[bk] = int(camp_boats.get(bk, 0)) + 1
		if Boatyard.on:
			var route_boats := 0
			for rt in Routes.from_town(home):
				if not Routes.is_land(rt) and str(rt.boat) == str(o.boat):
					route_boats += 1
			if Boatyard.owned(boat_book(home), str(o.boat)) - route_boats < int(camp_boats[bk]):
				var nwhy := "no boat: %s has no free %s (order one at a boatyard)" % [str(Towns.book(home).name), str(Outposts.cfg.boats[o.boat].name)]
				o["last"] = {"made": 0, "workers": 0, "why": nwhy, "good": str(Outposts.cfg.kinds[o.kind].good)}
				said.append("nothing from the %s (%s)" % [str(Outposts.cfg.kinds[o.kind].name), nwhy])
				continue
		if camp_waits(s):                                      # ROUGH1: its boat did not go: nothing made, nothing paid
			o["last"] = {"made": 0, "workers": 0, "why": str(RoughSea.cfg.words.outpost), "good": str(Outposts.cfg.kinds[o.kind].good)}
			said.append("nothing from the %s (%s)" % [str(Outposts.cfg.kinds[o.kind].name), str(RoughSea.cfg.words.outpost)])
			continue
		var r := Outposts.day(o, Towns.book(home), outpost_metres(s), free,
			func(g: String, n: int, parts: Dictionary): BoatsLive.land(self, home, g, n, "outpost", parts), int(StockLive.outside(LiveFish.towns[home]).get(str(Outposts.cfg.kinds[o.kind].good), 0))) if BoatsLive.on(home) else Outposts.day(o, Towns.book(home), outpost_metres(s), free)
		used[home] = int(used.get(home, 0)) + int(r.workers)
		if int(r.made) > 0:
			said.append("%d %s from the %s" % [int(r.made), str(r.good), str(Outposts.cfg.kinds[o.kind].name)])
		elif str(r.why) != "":
			said.append("nothing from the %s (%s)" % [str(Outposts.cfg.kinds[o.kind].name), str(r.why)])
	_camps_said = said


## ROUGH1: does this outpost's boat stay home today, as the sea is rough and one of its two landings is not calm?
func camp_waits(s: Dictionary) -> bool:
	if not RoughSea.rough(RoughSea.day()):
		return false
	var ab := outpost_ends(s)
	return not ab.is_empty() and (RoughSea.holds(self, ab[0]) or RoughSea.holds(self, ab[1]))


## Move every outpost's boat to where it is at this time of day (Outposts.at has the rule).
func _sail_outposts() -> void:
	var live := {}
	var phase := day_phase()
	for s in services:
		if not s.has("outpost"):
			continue
		var ab := outpost_ends(s)
		if ab.is_empty() or int(s.outpost.workers) <= 0 or camp_waits(s):
			continue
		var key := str(s.at)
		var pa := moorings().spot("outpost:" + str(s.at)) if land == "island" else {}   # M1: its berth at home
		var course := sea_path(ab[0], ab[1]) if pa.is_empty() else moorings().course_to("outpost:" + str(s.at), pa, ab[1])
		course = boat_ways().way("outpost:" + key, "out" if phase < 0.5 else "back", course)   # E3
		var H := Outposts.hours(str(s.outpost.boat), BoatRoutes.length(course))   # N34
		var B := _bend_to(course, true, pa, str(s.outpost.boat), ["outpost:" + str(s.at)]) if phase > 0.5 else {}   # N35
		var w := Outposts.at(course, phase, H, str(s.outpost.boat), B, not pa.is_empty())
		var at: Vector2 = w.at
		var head: Vector2 = w.heading
		if not pa.is_empty():
			if B.is_empty() or str(w.state) != "back":
				head = moorings().heading(course, at, head, "moored" if str(w.state) == "home" else ("back" if str(w.state) == "back" else "out"), pa, {})
			else:
				var p := _on_bend(B, course, float(w.u), true, at, head)
				at = p[0]
				head = p[1]
		var model := str(Outposts.cfg.boats[s.outpost.boat].model)
		live[key] = true
		if _outpost_boats.has(key) and is_instance_valid(_outpost_boats[key]) and str(_outpost_boats[key].get_meta("model", "")) != model:
			_outpost_boats[key].queue_free()
			_outpost_boats.erase(key)
		if not _outpost_boats.has(key) or not is_instance_valid(_outpost_boats[key]):
			var boat := PropKit.add(self, model, Vector3(at.x, 0.0, at.y), 0.0, "Sailing", _sail_colours(model, "outpost:" + key))
			if boat == null:
				continue
			boat.name = "OutpostBoat_%d" % _outpost_boats.size()
			boat.set_meta("model", model)
			_outpost_boats[key] = boat
			if float_boat.is_valid():
				float_boat.call(boat)
		var node: Node3D = _outpost_boats[key]
		var oload := {}                                          # K4: loaded on the way home and at the dock in the evening
		if str(w.state) == "back" or (str(w.state) == "home" and phase > 0.5):
			oload[str(Outposts.cfg.kinds[s.outpost.kind].good)] = int(s.outpost.get("last", {}).get("made", int(s.outpost.workers) * int(Outposts.cfg.kinds[s.outpost.kind].per_worker)))
		node.set_meta(&"crew_key", "outpost:" + key)
		_show_cargo(node, model, oload)
		node.set_meta(&"lies", not str(w.state) in ["out", "back"])   # Y1: it has no rope of its own to tell the sea by
		var t := Transform3D(Basis(Vector3.UP, atan2(head.x, head.y)), Vector3(at.x, 0.0, at.y))
		if move_boat.is_valid():
			move_boat.call(node, t)
		else:
			node.transform = t
		var hours: Array = H.out if str(w.state) == "out" else H.home
		if _sails(node, t, not str(w.state) in ["out", "back"]):
			_under_sail(node, "outpost:" + key, t, str(w.state) if str(w.state) in ["out", "back"] else "", phase, hours[0], hours[1], course, float(H.gather), SailPace.ends(course, 0.0 if pa.is_empty() else "lane", 0.0))   # T2
		if str(w.state) == "out" or str(w.state) == "back":        # T3-hoist: its crew (no hoist: it is loaded and unloaded in the dark)
			_berthed(node, "outpost:" + key, t)
		else:
			var oday := float(Coin.cfg.rent.every_seconds)
			if str(w.state) == "home" and phase < 0.5:
				_berthed(node, "outpost:" + key, t, phase * oday, float(H.out[0]) * oday, false)
			else:
				_berthed(node, "outpost:" + key, t, (phase - float(hours[1] if str(w.state) == "home" else H.out[1])) * oday, 0.0, false, true)
	for key in _outpost_boats.keys():
		if not live.has(key):
			if is_instance_valid(_outpost_boats[key]):
				_outpost_boats[key].queue_free()
			_outpost_boats.erase(key)


## K2: the course a boat sails from a to b, round the land (sea_lanes.gd). The sea is set up
## the first time a course is asked for: every island's square plus a margin.
func sea_path(a: Vector2, b: Vector2) -> PackedVector2Array:
	SeaLanes.ready()
	if land != "island":
		return PackedVector2Array([a, b])
	if not SeaLanes._h.is_valid():
		var r := Rect2()
		for i in Island.isles.size():
			var s: Dictionary = Island.isles[i]
			var sq := Rect2((s.at as Vector2) - Vector2.ONE * float(s.half), Vector2.ONE * float(s.half) * 2.0)
			r = sq if i == 0 else r.merge(sq)
		SeaLanes.setup(NeighbourTown.floor_at if NeighbourTown.can_be() else PlotField.height, r)                    # (A4: kept until the game closes, so by its name)
	_sync_pier_blocks()
	return SeaLanes.path(a, b)


## K2: every course a boat is sailing or will sail today: [[a, ..., b], ...] (routes, founding
## boats at sea, outposts). For the "Show boat courses" switch and for the scripted games.
func boat_courses() -> Array:
	return boat_ends().map(func(e: Array): return e[2] if e.size() > 2 else sea_path(e[0], e[1]))


## V3 (25 Dec 2026): where those courses begin and end, without looking for the courses themselves: [from, to] and, for a boat on a founding trip, the
## course it has. (Whether a harbour is shut in hangs only on this; a click that built a pier looked for every course round the island first.)
func boat_ends() -> Array:
	var out := []
	for v in Voyages.list:
		var p := PackedVector2Array(v.get("path", [v.a, v.b]))
		out.append([p[0], p[-1], p] if p.size() > 0 else [v.a, v.b])
	for r in Routes.list:
		var da = _dock_of(int(r.from))
		var db = _dock_of(int(r.to))
		if da != null and not Routes.is_land(r):
			var off := 5.0 + 3.0 * (int(r.id) % 3)
			var ea := sea_end_of(da, off)
			out.append([ea, sea_end_of(db, off) if db != null else landing_for(Towns.book(int(r.to)).at, ea)])   # (N37: a town with no dock)
	for s in services:
		if s.has("outpost"):
			var ab := outpost_ends(s)
			if not ab.is_empty():
				out.append([ab[0], ab[1]])
	return out


## Test tools, "Show boat courses" (or --showlanes): a pale line on the water along each course.
func _draw_courses() -> void:
	var list := boat_courses() if show_courses else []
	var sig := str(list.size()) + str(list.hash())
	if sig == _courses_sig:
		return
	_courses_sig = sig
	if courses_mi == null:
		courses_mi = MeshInstance3D.new()
		courses_mi.name = "BoatCourses"
		courses_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(courses_mi)
	var mb := MeshBuilder.new()
	for c in list:
		for i in (c as PackedVector2Array).size() - 1:
			var p: Vector2 = c[i]
			var q: Vector2 = c[i + 1]
			var n := (q - p).normalized().orthogonal() * 0.7
			mb.quad("preview", Vector3(p.x - n.x, 0.45, p.y - n.y), Vector3(p.x + n.x, 0.45, p.y + n.y), Vector3(q.x + n.x, 0.45, q.y + n.y), Vector3(q.x - n.x, 0.45, q.y - n.y), Vector3.UP, Color(1.0, 0.95, 0.6, 0.85))
	courses_mi.mesh = mb.commit({"preview": preview_mat})


## Where a boat for the site at `site` lands, coming from `from`: the first water on the way.
func landing_for(site: Vector2, from: Vector2) -> Vector2:
	Voyages.ready()
	var L: Dictionary = Voyages.cfg.landing
	var dir := (from - site).normalized()
	var d := 0.0
	if land == "island" and Island.which(from.x, from.y) == Island.which(site.x, site.y):   # UI6: round the coast of the same island: the shore nearest the site, not the one that lies towards the town over the hill
		while d < float(L.look):
			for i in 24:
				var u := Vector2.from_angle(TAU * i / 24.0)
				var q := site + u * d
				var out := q + u * float(L.off_shore)
				if height(q.x, q.y) < float(L.sea_below) and height(out.x, out.y) < float(L.sea_below):
					return out
			d += float(L.step)
		d = 0.0
	while d < minf(float(L.look), site.distance_to(from)):
		var q := site + dir * d
		if height(q.x, q.y) < float(L.sea_below):
			return q + dir * float(L.off_shore)
		d += float(L.step)
	return site


## The founding boat casts off: at once, or (O11 step 7) when carriers have brought its load; UI6: the boats of a fleet when the last of them has its load.
func founding_sails(v: Dictionary) -> void:
	if Voyages.waits(v):
		return
	if RoughSea.holds(self, v.a, int(v.from)):                 # ROUGH1: not out of a harbour that is not calm: RoughSea.look sends it off
		for o in RoughSea.fleet(v):
			o["rough"] = true
		note = str(RoughSea.cfg.words.sails_later) % ["%d boats" % RoughSea.fleet(v).size() if RoughSea.fleet(v).size() > 1 else "The %s" % str(v.boat), str(Towns.book(int(v.from)).name)]
		if game_ui:
			game_ui.toast(note)
		return
	for o in Voyages.list:                                     # LH1: will it be dark when they are there?
		if is_same(o, v) or v.has("fleet") and int(o.get("fleet", 0)) == int(v.fleet):
			o["asked"] = true
			LieOff.plan_trip(self, o, Coin.clock)
	var n := Voyages.list.filter(func(o): return v.has("fleet") and int(o.get("fleet", 0)) == int(v.fleet)).size()
	note = "%s sailed from %s. There %s." % ["%d boats have" % n if n > 1 else Voyages.words(str(v.boat), v.cargo, int(v.settlers)) + " has", str(Towns.book(int(v.from)).name), SeaSpeed.there(Coin.clock, float(v.secs))]
	if game_ui:
		game_ui.toast(note)


## X3: the island a spot is on, by name ("" = open sea or not the island map).
func isle_name_at(at: Vector2) -> String:
	if land != "island":
		return ""
	var i := Island.which_at(at)
	return str(Island.isles[i].name) if i >= 0 else ""


## X3: is the island under this spot charted (always true off the island map or with the chart off)?
func charted_at(at: Vector2) -> bool:
	var nm := isle_name_at(at)
	return (nm == "" or UnknownSea.open_at(nm, at)) and UnknownSea.sailed(at)      # FOG1: and nobody can tell the open sea in the fog from an island there (EXPLORE1: what of an island has been seen can be used at once)


## X3: the islands not yet charted, by name, in the order of the sea's file.
func uncharted() -> Array:
	var out := []
	if land != "island" or not Chart.on:
		return out
	for S in Island.isles:
		if not Chart.known(str(S.name)):
			out.append(str(S.name))
	return out


## N34: where a boat sent to sea leaves from, and comes home to: open water off the dock's end, or the nearest to it where nobody lies, where the trading
## ship does not come in and no other boat that is out of the town will come back to; not across the bow of one that
## has just left, either. to = where it sails. (All of them left from one spot, the trading ship's berth.)
func cast_off_at(tid: int, to: Vector2) -> Vector2:
	var d = _dock_of(tid)
	var first := sea_end_of(d, 6.0)
	if land != "island":
		return first
	Boatyard.ready()
	var K: Dictionary = Boatyard.cfg.cast_off
	var may := boat_ways().may()
	var dir := first - sea_end_of(d, 0.0)
	dir = dir.normalized() if dir.length() > 0.1 else Vector2.RIGHT
	var half := float(K.room) * 0.5
	TradePost.ready()
	var W := trade_ship_way(tid)
	var ship := []
	if not W.is_empty():
		var z := Mooring.size_of("leudo")
		ship = HarbourMaster.hull(W.way[-1], (W.out as Vector2).orthogonal(), z.x, z.y, half, half)
	var left := []                                             # the first metres of those that have just left
	for t in Chart.trips + Voyages.list:
		if int(t.from) == tid and float(t.gone) < float(K.clear_after) and t.has("path"):
			left.append([t.path[0], (t.path[0] as Vector2).move_toward(t.path[1], float(K.ahead))])
	var near := [Vector2(3, 0), Vector2(-3, 0), Vector2(0, 3), Vector2(0, -3)]
	var best = null
	var bd := INF
	var free = null                                            # (free water, but across somebody's bow: better than no place of its own, it waits then)
	var fd := INF
	for iy in range(0, int(K.out) + 1):
		for ix in range(-int(K.side), int(K.side) + 1):
			var q := first + dir * iy * float(K.step) + dir.orthogonal() * ix * float(K.step)
			var far := q.distance_to(first)
			if far >= bd or height(q.x, q.y) > -float(K.deep) or not may.call(q) or near.any(func(e): return not may.call(q + e)):
				continue
			if not ship.is_empty() and Geometry2D.is_point_in_polygon(q, PackedVector2Array(ship)):
				continue
			if not W.is_empty() and BoatRoutes.length(W.way) > 1.0 and Geometry2D.get_closest_point_to_segment(q, W.way[-1], W.way[-2]).distance_to(q) < half:
				continue
			if Chart.trips.any(func(t): return int(t.from) == tid and (t.a as Vector2).distance_to(q) < float(K.room)) or Voyages.list.any(func(v): return int(v.from) == tid and float(v.gone) < float(K.clear_after) and (v.a as Vector2).distance_to(q) < float(K.room)):
				continue
			if far < fd:
				free = q
				fd = far
			var ahead := q.move_toward(to, float(K.ahead))
			if left.any(func(l):
				var e := Geometry2D.get_closest_points_between_segments(q, ahead, l[0], l[1])
				return e[0].distance_to(e[1]) < float(K.room) * 0.6):
				continue
			best = q
			bd = far
	return best if best != null else (free if free != null else first)


## N35: where this boat lies now, before it is sent off: {} = nowhere that is known.
func _lay_at(_tid: int, key: String) -> Dictionary:
	return moorings().spot(key) if land == "island" and ComesIn.on() else {}


## N35: a boat sent exploring, or off to found a town, leaves from the very place it lies at, and is not suddenly somewhere else. Its hours stay those of the way from
## the open water before the dock; it goes the first metres on top of that.
func _from_mooring(v: Dictionary, sp: Dictionary) -> void:
	if str(sp.get("how", "")) == "beach":                      # (pushed off: from where it floats free)
		var at: Vector2 = (sp.at as Vector2) + (sp.beach.dir as Vector2) * BeachHaul.launch(sp.beach)
		sp = {"at": at, "yaw": sp.yaw, "how": "buoy", "key": sp.key, "way": [at + (sp.beach.dir as Vector2) * BeachHaul.backs(sp)]}
	if sp.is_empty() or not str(sp.get("how", "")) in ["deck", "buoy"] or not v.has("path") or (sp.at as Vector2).distance_to(v.path[0]) > float(ComesIn.cfg.leaves.reach):
		return
	var c := moorings().from_berth(sp, v.b)
	if c.size() < 2 or BoatRoutes.length(c) > SeaLanes.length(v.path) * 1.3 + 30.0:
		return
	v["path"] = c
	v["a"] = c[0]
	v["berth"] = {"at": sp.at, "yaw": sp.yaw, "how": sp.how, "key": str(sp.get("key", "")), "way": Array(sp.get("way", []))}   # (way: EXPLORE1, for its way home from elsewhere)


## K2: a course round the land; N34: and round the boats at their berths.
func _open_way(a: Vector2, b: Vector2) -> PackedVector2Array:
	var c := sea_path(a, b)
	return moorings().round_boats(c, []) if land == "island" and c.size() >= 2 else c


## UI5: the way an exploring boat would take to an island (the dock card says when it would be home before it is sent): {"a", "b", "way", "metres"}. The town must have a dock.
func explore_way(tid: int, isle: String) -> Dictionary:
	var S: Dictionary = Island.isles[Island.index_of(isle)]
	var mid: Vector2 = S.at
	var a := cast_off_at(tid, mid)
	var b: Vector2 = mid + (a - mid).normalized() * float(S.half)   # off the island's near side: the first open water from its middle
	var dd := 0.0
	while dd < float(S.half):
		var q: Vector2 = mid + (a - mid).normalized() * dd
		if height(q.x, q.y) < -1.0:
			b = q + (a - mid).normalized() * 8.0
			break
		dd += 4.0
	if UnknownSea.on():                                        # EXPLORE1: one sees only the side one is on: so it sails on round the island
		var round_ := Lookout.round_from(Island.index_of(isle), a, sea_path)
		if not round_.is_empty():
			var there := _open_way(a, round_[0])
			var home := _open_way(a, round_[-1])
			if there.size() >= 2 and home.size() >= 2:
				return {"a": a, "b": round_[0], "way": there, "round": round_, "back": home, "metres": SeaLanes.length(there) + SeaLanes.length(round_), "metres_back": SeaLanes.length(home)}
	var course := _open_way(a, b)
	return {"a": a, "b": b, "way": course, "metres": SeaLanes.length(course) if course.size() >= 2 else a.distance_to(b)}


## EXPLORE1: the way home of a boat away exploring, from this spot to its own place, from that place on.
func _way_home(t: Dictionary, from: Vector2) -> PackedVector2Array:
	if t.has("berth") and t.berth.has("way"):
		var c := moorings().from_berth(t.berth, from)
		if c.size() >= 2:
			return c
	return _open_way(t.a, from)


## EXPLORE1: it has seen enough and turns for home where it is now.
func turn_home(t: Dictionary, since := 0.0) -> void:
	var s := Chart.at(t, since)
	t["path"] = UnknownSea.part(t.path, 0.0, clampf(float(s.t), 0.0, 1.0) * SeaLanes.length(t.path))
	t.secs = float(t.gone) + since
	t.erase("plan")
	t.erase("says")
	t.erase("wait")
	t["back"] = _way_home(t, s.at)
	t["secs_back"] = SeaSpeed.seconds(str(t.boat), SeaLanes.length(t.back))
	t.erase("lies")
	LieOff.plan_trip(self, t, Coin.clock)


## EXPLORE1, round 2: why this town cannot send such a boat on a course of his own, or "".
func cannot_sail(tid: int, boat: String) -> String:
	return Chart.cannot_sail(boat, -1 if not Boatyard.on else int(boat_book(tid).get("boats", {}).get(boat, 0)), int(Towns.book(tid).purse), _dock_of(tid) != null)


## The course through these points from a spot on, round the land he knows; empty: there is none.
func _own_way(from: Vector2, points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array([from])
	for p in points:
		var l := Helm.leg(self, out[-1], p)
		if l.size() < 2:
			return PackedVector2Array()
		out.append_array(l.slice(1))
	return out


## How far she can really go on it: [metres, is there land in her way?].
func _own_reach(way: PackedVector2Array, free: float) -> Array:
	var d := SeaLanes.first_stop(way, free)
	return [SeaLanes.length(way), false] if d == INF else [maxf(2.0, d - float(Helm.cfg.stop_off)), true]


## What both have in common: the end of the course, the wait there, the way home from there, and what may be told of it.
func _own_trip(t: Dictionary, way: PackedVector2Array, free: float) -> void:
	var R := _own_reach(way, free)
	var long := SeaLanes.length(way)
	t["own"] = true
	t.isle = ""
	t.erase("round")
	t.erase("ahoy")
	t["plan"] = way
	t["path"] = UnknownSea.part(way, 0.0, float(R[0])) if R[1] else way
	t.b = t.path[-1]
	t.secs = SeaSpeed.seconds(str(t.boat), SeaLanes.length(t.path))
	t["wait"] = float(Helm.cfg.wait_land if R[1] else Helm.cfg.wait)
	t["stops"] = bool(R[1])
	t["back"] = _way_home(t, t.b)
	t["secs_back"] = SeaSpeed.seconds(str(t.boat), SeaLanes.length(t.back))
	var home := Helm.leg(self, way[-1], t.back[0])
	t["says"] = SeaSpeed.seconds(str(t.boat), long) + float(Helm.cfg.wait) + float(SeaSpeed.cfg.explore.turn) + SeaSpeed.seconds(str(t.boat), SeaLanes.length(home) if home.size() >= 2 else long)
	t.erase("lies")
	if not t.has("rough"):
		LieOff.plan_trip(self, t, Coin.clock)


## One of the town's boats sails the course he has set. "" or why not.
func sail_out(tid: int, boat: String, points: PackedVector2Array) -> String:
	var why := cannot_sail(tid, boat)
	if why != "" or points.is_empty():
		return why
	var a := cast_off_at(tid, points[0])
	var way := _own_way(a, points)
	if way.size() < 2:
		return Helm.say("no_way")
	var bk := Towns.book(tid)
	bk.purse = int(bk.purse) - int(Chart.cfg.provisions)
	Records.note(tid, "coin", "building", int(Chart.cfg.provisions))
	var idle := moored_boats().filter(func(e): return int(e.town) == tid and str(e.kind) == boat).size() if land == "island" else 0
	var lay := _lay_at(tid, "idle:%d:%s:%d" % [tid, boat, idle - 1])
	var first := minf(12.0, SeaLanes.length(way) * 0.5)           # from her place at the dock to the open water before it, and then on his course
	var off := UnknownSea.part(way, 0.0, first)
	var t := Chart.send(tid, "", boat, 1.0, a, off[-1], off)
	t["own"] = true
	_from_mooring(t, lay)
	var lead := SeaLanes.length(t.path)
	way = (t.path as PackedVector2Array) + UnknownSea.part(way, first, SeaLanes.length(way)).slice(1)
	if RoughSea.holds(self, t.a, tid):
		t["rough"] = true
	_own_trip(t, way, lead)
	note = str(RoughSea.cfg.words.sails_later) % ["The %s" % boat, str(bk.name)] if t.has("rough") else Helm.say("sails") % [boat, str(bk.name), SeaSpeed.there(Coin.clock, Chart.told_whole(t))]
	if game_ui:
		game_ui.toast(note)
	refresh(false)
	return ""


## A boat that is at sea already gets a new course from where she is. "" or why not.
func sail_on(t: Dictionary, points: PackedVector2Array) -> String:
	var why := Helm.cannot_steer(t)
	if why != "" or points.is_empty():
		return why
	var since := _since_step()
	var now := Chart.at(t, since)
	var way := _own_way(now.at, points)
	if way.size() < 2:
		return Helm.say("no_way")
	var fast := (Chart.at(t, since + 0.5).at as Vector2).distance_to(now.at) * 2.0
	var turn := absf((now.heading as Vector2).angle_to(SeaLanes.along(way, 0.0).heading))
	t["head"] = (now.heading as Vector2).angle()
	t["swings"] = float(Helm.cfg.turns)
	t["start"] = SailPace.PASSES if fast > SeaSpeed.pace(str(t.boat)) * 0.6 and turn < deg_to_rad(float(Helm.cfg.sharp)) else SailPace.REST
	t.gone = -since
	_own_trip(t, way, 0.0)
	note = Helm.say("on") % [str(t.boat), SeaSpeed.there(Coin.clock, Chart.told_whole(t) - float(t.gone))]
	if game_ui:
		game_ui.toast(note)
	return ""


## Home from where she is.
func sail_home(t: Dictionary) -> void:
	if Helm.cannot_steer(t) != "" or bool(Chart.at(t).back):
		return
	t["own"] = true
	t.isle = ""
	t.erase("round")
	if float(t.gone) < float(t.secs):
		turn_home(t, _since_step())
	else:
		t["wait"] = clampf(float(t.gone) - float(t.secs), 0.0, float(t.get("wait", 0.0)))
		t.erase("lies")
		LieOff.plan_trip(self, t, Coin.clock)
	note = Helm.say("turns_home") % str(t.boat)
	if game_ui:
		game_ui.toast(note)


## EXPLORE1: what the boats away exploring see from where they are now. One that was sent round an island goes home as soon as that is charted.
func _look_out() -> void:
	for t in Chart.trips:
		UnknownSea.follow(t)
		Finds.look(t)                                          # round 3: has she come upon something?
	for t in Chart.trips:
		if t.get("stops", false) and float(t.gone) >= float(t.secs):   # she has come to land that was not on his course
			t["stops"] = false
			note = Helm.say("stopped") % str(t.boat)
			if game_ui:
				game_ui.toast(note)
	for t in Chart.trips:
		if t.has("round") and not t.has("rough") and float(t.gone) < float(t.secs) and Chart.known(str(t.isle)):
			turn_home(t)
	var n := 0                                                  # a spring comes in sight: it gets its ring
	if not UnknownSea.all_known():
		for i in range(1, Island.isles.size()):
			var nm := str(Island.isles[i].name)
			if not Chart.known(nm) and UnknownSea.glimpsed.has(nm):
				n += Island.springs(i).filter(func(q): return UnknownSea.seen_at(q)).size()
	if n > _springs_seen:
		services_changed()
	_springs_seen = n


var _springs_seen := 0                      # springs in sight on islands that are not charted


## X3: send one of the town's boats to chart an island. "" or why not.
func explore(tid: int, isle: String, boat: String) -> String:
	var d = _dock_of(tid)
	var has := -1 if not Boatyard.on else int(boat_book(tid).get("boats", {}).get(boat, 0))
	var why := Chart.cannot(isle, boat, has, int(Towns.book(tid).purse), d != null)
	if why != "":
		return why
	var S: Dictionary = Island.isles[Island.index_of(isle)]
	var W := explore_way(tid, isle)
	explore_metres = float(W.metres)
	var secs := SeaSpeed.seconds(boat, explore_metres)         # N34
	var bk := Towns.book(tid)
	bk.purse = int(bk.purse) - int(Chart.cfg.provisions)
	Records.note(tid, "coin", "building", int(Chart.cfg.provisions))
	var idle := moored_boats().filter(func(e): return int(e.town) == tid and str(e.kind) == boat).size() if land == "island" else 0
	var lay := _lay_at(tid, "idle:%d:%s:%d" % [tid, boat, idle - 1])
	var trip := Chart.send(tid, isle, boat, secs, W.a, W.b, W.way)
	_from_mooring(trip, lay)
	if W.has("round"):                                         # EXPLORE1
		trip["round"] = true
		trip.path = (trip.path as PackedVector2Array) + (W.round as PackedVector2Array).slice(1)
		trip["back"] = _way_home(trip, W.round[-1])
		trip["secs_back"] = SeaSpeed.seconds(boat, SeaLanes.length(trip.back))
	if RoughSea.holds(self, trip.a, tid):                      # ROUGH1
		trip["rough"] = true
	else:
		LieOff.plan_trip(self, trip, Coin.clock)                # LH1: if it is home after dark it waits for first light
	if trip.has("rough"):
		note = str(RoughSea.cfg.words.sails_later) % ["The %s" % boat, str(bk.name)]
	elif UnknownSea.on():
		note = str(UnknownSea.cfg.quarters.sails) % [boat, str(bk.name), UnknownSea.called(isle), SeaSpeed.there(Coin.clock, Chart.whole(trip))]
	else:
		note = "A %s sails from %s to chart %s. There %s, home %s." % [boat, str(bk.name), str(S.cfg.get("name", isle)), SeaSpeed.there(Coin.clock, secs), SeaSpeed.there(Coin.clock, Chart.whole(trip))]
	if game_ui:
		game_ui.toast(note)
	return ""


## X3: what the exploring boats have reached by now; every island with a town or an outpost
## on it counts as reached. Returns what happened ("" = nothing).
func charts_day() -> String:
	if land != "island":
		return ""
	var res := Chart.news()
	for tid in Towns.ids():
		var tn := isle_name_at(Towns.book(tid).at as Vector2)
		if tn != "" and not (UnknownSea.on() and town_sites().has(tid)):   # (EXPLORE1: a place marked on the seen side of an island tells nobody of the other side; its people do)
			Chart.see(tn)
	for sv in services:
		if sv.has("outpost"):
			var on_ := isle_name_at(sv.at as Vector2)
			if on_ != "":
				Chart.see(on_)
	var said := ""
	for t in res.home:                                         # EXPLORE1: what she found is brought ashore
		var b := Finds.bring(self, t)
		said = b if said == "" else said
	if not res.charted.is_empty():
		services_changed()                                     # its springs get their rings
	for nm in res.charted:
		if preload("res://scripts/land_ahoy.gd").told(str(nm)):   # AHOY1: its round button has said so already
			continue
		var S2: Dictionary = Island.isles[Island.index_of(str(nm))]
		said = "%s is charted: its springs, quarries and fishing grounds are marked now." % str(S2.cfg.get("name", nm))
	return said


## The boats at sea that have arrived land their load. Stone and
## coin count toward the site; a site with everything becomes a town, and the settlers the
## boats brought move there from the founding town. Returns what happened ("" = nothing).
func voyages_landed(parts := false) -> String:                # (parts: what is drawn anew is spread over some pictures)
	var said := ""
	for v in Voyages.landed():
		var s = null
		for o in services:
			if Towns.is_well(str(o.kind)) and (o.at as Vector2).distance_to(v.site) < 0.5:
				s = o
		var fb := Towns.book(int(v.from))
		if s == null:                                            # the site was taken away meanwhile: the boat brings its load home
			for g in ["stone", "wood"]:
				if BoatsLive.on(int(v.from)):
					BoatsLive.land(self, int(v.from), g, int(v.cargo.get(g, 0)), "back", v.get("stone_from", {}) if g == "stone" else {})
					continue
				Stock.put(fb, g, int(v.cargo.get(g, 0)), "boat_back")
				Records.note(int(fb.id), g, "back", int(v.cargo.get(g, 0)))
			fb.purse = int(fb.purse) + Voyages.coin_needed(v.cargo)   # (UI6: and what its food cost)
			Records.note(int(fb.id), "coin", "back", Voyages.coin_needed(v.cargo))
			said = "The boat found no site to land at and brought its load home to %s." % str(fb.name)
			if Boatyard.on:
				Boatyard.add(boat_book(int(v.from)), str(v.boat))
			continue
		var nb := Towns.book(int(s.town))
		if Boatyard.on:                                          # S3: the boat stays with the town it landed at
			Boatyard.add(boat_book(int(s.town)), str(v.boat))
		var free := maxi(0, jobless_homes(int(v.from)).size() - FoundFleet.due(int(v.from)))   # (UI6: those who are still to move are not free twice)
		if Founding.is_site(s):
			var got := Voyages.unload(v, s.site, Founding.wants(s.site), nb)
			if Founding.done(s.site):
				said = _town_founded(s, int(v.from), parts)
			else:
				var w := Founding.wants(s.site)
				var ashore_ := Founding.list_words(got)
				said = "The boat landed %s at the new town's site; it still wants %s. Send another boat." % [ashore_ if ashore_ != "" else "nothing it needs", Founding.list_words(w)]
		else:                                                    # a later boat to a town already founded
			var ashore: Dictionary = v                                        # O11 step 7: its stone and timber lie on the quay there
			if BoatsLive.on(int(s.town)):
				ashore = v.duplicate(true)
				for g in ["stone", "wood"]:
					BoatsLive.land(self, int(s.town), g, int(v.cargo.get(g, 0)), "founding_in", v.get("stone_from", {}) if g == "stone" else {})
					ashore.cargo.erase(g)
				ashore.erase("stone_from")
			Voyages.unload(ashore, {}, {}, nb)
			var more := mini(int(v.settlers), free)
			nb.due = int(nb.due) + more
			nb.food = int(nb.get("food", 0)) + int(v.cargo.get("food", 0))
			said = "A boat from %s landed at %s: %s." % [str(fb.name), str(nb.name), Voyages.words(str(v.boat), v.cargo, more)]
	return said


## A site supplied by boat has everything: the town is founded. Returns the news.
func _town_founded(s: Dictionary, from: int, parts := false) -> String:
	var fb := Towns.book(from)
	var nb := Towns.book(int(s.town))
	var free := maxi(0, jobless_homes(from).size() - FoundFleet.due(from))
	var done_site: Dictionary = s.site
	s.erase("site")
	Founding.found(nb, free, done_site)
	Boatyard.found(boat_book(int(s.town)), "")
	nb.due = mini(int(nb.get("boat_settlers", 0)), free)
	nb.food = int(nb.get("boat_food", 0))
	var said := "%s is founded by boat! %d settler famil%s from %s will move there: %s round its well." % [str(nb.name) if str(nb.name) != "" else "A new town", int(nb.due), "y" if int(nb.due) == 1 else "ies", str(fb.name), PlotDraw.how()]
	_save_services()
	services_changed()
	refresh(false, parts)
	return said


## Seconds of the game's clock since the rules last had their turn: boats are drawn between two steps of the rules, too.
func _since_step() -> float:
	return clampf(Coin.clock - GameClock.at(), 0.0, float(GameClock.cfg().get("at_most", 12.0)))


## Move every boat on a founding voyage, and every boat away exploring, to where it is now (Voyages.at and Chart.at have the rule).
func _sail_voyages() -> void:
	if Voyages.list.is_empty() and Chart.trips.is_empty() and _voyage_boats.is_empty():
		return
	Voyages.ready()
	var phase := day_phase()
	var whole := float(Coin.cfg.rent.every_seconds)
	var since := _since_step()
	var live := {}
	for e in Voyages.list.map(func(v): return [str(int(v.id)), v, false]) + Chart.trips.map(func(t): return ["x%d" % int(t.id), t, true]):
		var id: String = e[0]
		var v: Dictionary = e[1]
		var key := "voyage:" + id
		var more := 0.0 if v.has("rough") or not e[2] and Voyages.waits(v) else since   # (O11 step 7: it lies there until it is loaded; UI6: and until its fleet is)
		var course := PackedVector2Array([v.a, v.b])
		if v.has("path"):                                       # E3 (N34: a side of its own on the way home)
			var home := bool(e[2]) and float(v.gone) + more >= (Chart.turns(v) if v.has("back") else float(v.secs))
			course = boat_ways().way(key, "back" if home else "out", v.lies.way if home and v.has("lies") else Chart.way_home(v) if home else v.path)
		var waits := boat_ways().waits(key)
		var B := _bend_to(course, true, v.berth, str(v.boat), [str(v.berth.key)]) if v.has("berth") and bool(e[2]) and not v.has("lies") else {}   # N35
		var way_in := PackedVector2Array()                      # LH1: from the place where it lies off the harbour
		var B_in := {}
		if v.has("lies"):
			way_in = boat_ways().way(key + ":in", "back", v.lies.way_in)
			B_in = _bend_to(way_in, true, v.berth, str(v.boat), [str(v.berth.key)]) if v.has("berth") and bool(e[2]) else {}
		var w := Chart.at(v, more, course, waits, B, way_in, B_in) if e[2] else Voyages.at(v, more, course, waits, way_in)
		var off_ := str(w.get("off", ""))
		var at: Vector2 = w.at
		var head: Vector2 = w.heading
		if off_ == "in" and not B_in.is_empty():
			var p := _on_bend(B_in, way_in, float(w.t), true, at, head)
			at = p[0]
			head = p[1]
		elif off_ == "in" and v.has("berth") and bool(e[2]):
			head = moorings().heading(way_in, at, head, "back", v.berth, {})
		elif off_ == "" and v.has("lies") and (not bool(e[2]) or bool(w.get("back", false))):
			head = LieOff.turned(head, v.lies, at)
			if not bool(e[2]) and v.has("berth"):
				head = moorings().heading(course, at, head, "out", v.berth, {})
		elif off_ == "" and v.has("berth") and course.size() >= 2:   # N35: out of the place it lay at, and home into it
			var home_: bool = e[2] and bool(w.get("back", false))
			if not home_ and v.has("start"):                       # (EXPLORE1: this leg began at sea)
				pass
			elif not home_ or B.is_empty():
				head = moorings().heading(course, at, head, "back" if home_ else "out", v.berth, {})
			else:
				var p := _on_bend(B, course, float(w.t), true, at, head)
				at = p[0]
				head = p[1]
		var model := str(Voyages.cfg.boats[v.boat].get("model", v.boat))
		live[id] = true
		if not _voyage_boats.has(id) or not is_instance_valid(_voyage_boats[id]):
			var boat := PropKit.add(self, model, Vector3(at.x, 0.0, at.y), 0.0, "Sailing", _sail_colours(model, str(v.get("looks", ["route" if v.has("home") else ("explorer" if e[2] else "voyage")])[0]), int(v.get("looks", [0, v.get("home", v.id)])[1])))
			if boat == null:
				continue
			boat.name = "Voyage_" + id
			_voyage_boats[id] = boat
			if float_boat.is_valid():
				float_boat.call(boat)
		var node: Node3D = _voyage_boats[id]
		node.set_meta(&"crew_key", key)
		_anchored(node, v, off_)
		_show_cargo(node, model, v.get("cargo", {}))            # K4
		var t := Transform3D(Basis(Vector3.UP, atan2(head.x, head.y)), Vector3(at.x, 0.0, at.y))
		if move_boat.is_valid():
			move_boat.call(node, t)
		else:
			node.transform = t
		if not _sails(node, t, off_ == "lies"):
			pass
		elif off_ != "":                                        # LH1
			var now_ := phase - (float(v.gone) + more) / whole
			_under_sail(node, key, t, "back" if off_ == "in" else "", phase, now_ + float(v.lies.go) / whole, now_ + (float(v.lies.go) + float(v.lies.takes)) / whole, way_in, SeaSpeed.gather(float(v.lies.takes)), LieOff.legs(v, way_in))
		elif bool(e[2]) and float(v.gone) + more >= float(v.secs):   # SAIL1: an exploring boat on its way home; it goes round before that with its sail up
			var turns := phase + (Chart.turns(v) - float(v.gone) - more) / whole
			var home_at := phase + ((float(v.lies.reach) if v.has("lies") else Chart.whole(v)) - float(v.gone) - more) / whole
			_under_sail(node, key, t, "back" if phase >= turns else "round", phase, turns, home_at, course, SeaSpeed.gather((home_at - turns) * whole), Chart.legs(v, course, true))
		else:                                                   # T2
			var from := phase - (float(v.gone) + more) / whole
			_under_sail(node, key, t, "out", phase, from + waits / whole, from + (float(v.lies.reach) if v.has("lies") and not bool(e[2]) else float(v.secs)) / whole, course, SeaSpeed.gather(float(v.secs)), Chart.legs(v, course, false) if bool(e[2]) else Voyages.legs(v, course))
		_berthed(node, key, t)                                  # T3-hoist
	for id in _voyage_boats.keys():
		if not live.has(id):
			if is_instance_valid(_voyage_boats[id]):
				_voyage_boats[id].queue_free()
			_voyage_boats.erase(id)


## LH1: while it lies off a harbour an anchor rope goes down from its bow. (Its lamp: lighthouse_view.gd.)
func _anchored(node: Node3D, v: Dictionary, off_: String) -> void:
	if off_ != "":
		node.set_meta(&"lies_off", off_)
		node.set_meta(&"lies_kind", str(v.boat))
	elif node.has_meta(&"lies_off"):
		node.remove_meta(&"lies_off")
	var line := node.get_node_or_null("MooringLine")
	if off_ == "lies" and line == null:
		moorings().tie(node, LieOff.berth(v.lies))
	elif off_ != "lies" and line != null:
		node.remove_child(line)
		line.queue_free()


## T4: the colours of a sailing gozzo, by whose it is and which of them (SailGozzo.colours): the same under sail, at both its berths and after a load.
## Nothing for the other boats: they have their own.
func _sail_colours(model: String, owner: String, number := 0) -> Dictionary:
	return SailGozzo.colours(owner, number) if SailGozzo.has(model) else {}


## The same for a boat that lies idle (nth = which of its town's). UI6: one that founds a town keeps them ("looks").
func _moored_colours(model: String, e: Dictionary, nth: int) -> Dictionary:
	return _sail_colours(model, "idle:%d" % int(e.town), nth)


## K4: put a boat's load on its deck (crates, stone, barrels; Cargo works out which and where).
## Rebuilt only when what is shown changes. An empty `cargo` clears the deck.
func _show_cargo(boat: Node3D, model: String, cargo: Dictionary, fishes := false) -> void:
	if model == "leudo" and Hoist.on() and BigBoats.is_new(boat):   # T3-hoist: on boards on its hatch; _berthed() and _sail_trade_ships say more
		HoistShow.of(boat, str(boat.get_meta(&"crew_key", boat.name))).stow("on", cargo)
		return
	var sig := Cargo.signature(model, cargo)
	if str(boat.get_meta("cargo_sig", "")) == sig:
		return
	boat.set_meta("cargo_sig", sig)
	var old := boat.get_node_or_null("Cargo")
	if old:
		boat.remove_child(old)
		old.queue_free()
	var ps := Cargo.pieces(model, cargo)
	if ps.is_empty():
		return
	var hold := Node3D.new()
	hold.name = "Cargo"
	boat.add_child(hold)
	var instead: Dictionary = TarNet.cfg.fish.crates if fishes and model == "tartana" and not TarNet.cfg.is_empty() and TarNet.on() else {}
	for i in ps.size():
		var p: Dictionary = ps[i]
		var cols := {}
		for slot in p.get("colours", {}):
			cols[slot] = Color(float(p.colours[slot][0]), float(p.colours[slot][1]), float(p.colours[slot][2]))
		if instead.has(str(i)):                                # T3-net: not where the men stand at the rail with their net
			var q: Array = instead[str(i)]
			p.at = Vector3(q[0], q[1], q[2])
			p.yaw = q[3]
		PropKit.add(hold, str(p.prop), p.at, float(p.yaw), str(p.variant), cols, float(p.scale))


## T3-hoist (27 Dec 2026): the men aboard a boat that carries goods, and a leudo's hoist, for one frame (hoist_show.gd). key: whose boat, as for
## _under_sail. t: where it lies or sails. since: seconds of the game's day since it was tied up, stay: how long it lies there (INF: it is under way);
## pier: does it lie at a pier, dock or quay; came: has it come in to this berth now (not: it lay here overnight). more: see HoistShow.sea.
func _berthed(node: Node3D, key: String, t: Transform3D, since := INF, stay := 0.0, pier := false, came := false, more := {}) -> void:
	if not Hoist.on() or not node.has_meta(&"big_boat"):
		return
	var h := HoistShow.of(node, key)
	if since == INF:
		var b: SailingBoat = node.get_meta(&"sailing") if node.has_meta(&"sailing") else null
		_hoist_late().asked.append(h.sea.bind(t, b != null and b.rule.aboard, _sea_planes, _sea_eye, more))
		return
	# all in seconds since the day began: the men come up at its beginning and go below when it is too dark to work; home in the dark they make fast and go below
	var whole := float(Coin.cfg.rent.every_seconds)
	var clock := day_phase() * whole
	var bed := _second_of(float(Hoist.cfg.day[1]))
	var now := {"opens": 0.0 if came else _second_of(float(Hoist.cfg.day[0])), "up": INF if came else clock, "down": clock - bed}
	if came and since >= 0.0:
		if h._done == -2:                                         # seen coming in: its show runs from this moment on, though the rules may give the leg another hour later (E3: a clear way)
			node.set_meta(&"tied_since", clock if h._seen else INF)
		var tied := float(node.get_meta(&"tied_since", INF))
		if clock >= tied and clock - tied < since:
			stay -= since - (clock - tied)
			since = clock - tied
		if clock - since >= bed:
			now.down = since - float(Hoist.cfg.below)
	if since < 0.0:                                            # (a load stands ready before dawn: the men sleep)
		now.up = clock - whole
		now.down = -INF
	_hoist_late().asked.append(h.berth.bind(t, since, stay, _sea_fast, clock < bed, _sea_planes, _sea_eye, feet() if pier else null, came, now))


## T3-hoist (28 Dec 2026): what draws the crews and hoists of this frame when the sea has lifted and tipped the boats (HoistShow.Late).
var _late: HoistShow.Late = null


func _hoist_late() -> HoistShow.Late:
	if not is_instance_valid(_late):
		_late = HoistShow.Late.new()
		add_child(_late)
	return _late


## Settlers move to a new town while it has approved plots with room (T2). `usable`: the plots.
## They come from the town that founded it, and keep their new town from then on (F1).
func _move_settlers(usable: Array) -> void:
	if _replanned:
		return
	for new_id in Towns.ids():
		var nb := Towns.book(new_id)
		if int(nb.due) <= 0:
			continue
		var from := jobless_homes(int(nb.from))
		var slots := []
		for h in usable:
			if h.kind == "annex" or not Play.is_approved(h) or Play.plot_town(h) != new_id:
				continue
			var most := maxi(1, Households.family_floors(int(hh.get("house_level", {}).get(house_id(h), 1))))
			for f in range(int(Play.homes.get(Play.plot_id(h), 0)), mini(most, maxi(1, int(h.floors) - 1))):
				slots.append([(h.m as Vector2).distance_to(nb.at) + f * 6.0, Play.plot_id(h)])
		slots.sort_custom(func(a, b): return a[0] < b[0])
		var k := 0
		while int(nb.due) > 0 and k < slots.size() and k < from.size():
			if Founding.move(nb, Play.homes, from[k], slots[k][1]):
				Play.home_town[slots[k][1]] = new_id
				if not Play.homes.has(from[k]):
					Play.home_town.erase(from[k])
					TownBook.emptied(int(nb.from), str(from[k]), "left")   # BOOK2
				note = "A family moved from %s to %s (%d moved, %d still to come)." % [str(Towns.book(int(nb.from)).name), str(nb.name), int(nb.moved), int(nb.due)]
				_arrive_refresh = true                              # their new house goes up in stages
			k += 1
		if from.is_empty() and int(nb.due) > 0:                   # nobody is free to go after all
			nb.due = 0


## J4: the end of a rent day for the boat routes: yesterday's deliveries are used up, each
## sending town pays its boats, and the boats carry what waits. Returns a message, or "".
## K3 (26 Dec 2026): how much of a live good a town's store houses and stalls hold now (a good on the daily sum: no limit): boats and the trading ship
## take no more than that, so nothing is sent off that was not there.
func live_held(tid: int, good: String) -> int:
	if not RealCarry.on or not LiveFish.on() or not NewTime.goods().has(good) or not LiveFish.towns.has(tid) or StockLive.has(good):   # (O11 step 4: what is sold from the stock goes by the stock)
		return 1 << 30
	var n := 0
	var T: Dictionary = LiveFish.towns[tid]
	for k in T.places:
		if str(k).begins_with("store:") or str(k).begins_with("stall:") or (str(k).begins_with("land:") and GoodsLive.has(good)):
			n += LiveFish.held_food(T, str(k), good)
	return n


func _put_by(tid: int, good: String) -> int:
	return int(((Towns.book(tid).get("post", {}) as Dictionary).get("took", {}) as Dictionary).get(good, 0)) if NewTime.goods().has(good) and not StockLive.has(good) else 0


func routes_day() -> String:
	Routes.ready()
	if not bool(Routes.cfg.on) or Routes.list.is_empty():
		return ""
	_routes_ashore(INF)                                        # (whatever is still at sea is there first)
	for r in Routes.done_once():                               # TRADE2: a boat sent once has made its trip: the trip is over, and a route whose boat it was goes on
		end_route(r)
	var built := town_sites()                                  # N37: towns still being built can be sent goods
	for r in Routes.list.duplicate():
		if not Towns.ids().has(int(r.to)) and not built.has(int(r.to)):   # (its site was taken away)
			end_route(r)
	var books := {}
	for tid in built:
		books[tid] = Towns.book(tid)
	var left := {}
	for tid in Towns.ids():
		var b := Towns.book(tid)
		Routes.used(b)
		books[tid] = b
		Records.note(int(b.id), "coin", "boats", mini(int(b.purse), Routes.upkeep(tid)))
		b.purse = int(b.purse) - mini(int(b.purse), Routes.upkeep(tid))
		left[tid] = {}
		var goods: Dictionary = trade_by.get(tid, trade if tid == Towns.active else {}).get("goods", {})
		for g in goods:
			left[tid][g] = int(goods[g].get("left", 0)) + int(goods[g].get("no_stall", 0)) + int(goods[g].get("in_store", 0))   # K1: as the trade post
			left[tid][g] = mini(int(left[tid][g]), maxi(0, live_held(tid, str(g)) - _put_by(tid, str(g))))   # K3: of a live good never more than really lies there, and what the trade post put by today is spoken for
	var store_left := {}                                       # K3: what each store house has left, for store-to-store routes
	for tid in Towns.ids():
		store_left[tid] = {}
		for st in trade_by.get(tid, trade if tid == Towns.active else {}).get("stores", []):
			store_left[tid][str(st.get("key", ""))] = (st.get("left", {}) as Dictionary).duplicate()
			for g in store_left[tid][str(st.get("key", ""))]:
				store_left[tid][str(st.key)][g] = mini(int(store_left[tid][str(st.key)][g]), maxi(0, live_held(tid, str(g)) - _put_by(tid, str(g))))
	var ways := {}                                             # carts plan D3: today's way for each land route
	if Haul.roads_on:
		for r in Routes.list:
			if Routes.is_land(r) and books.has(int(r.from)) and books.has(int(r.to)):
				ways[int(r.id)] = land_way_between(int(r.from), int(r.to), str(r.get("from_store", "")), str(r.get("to_store", "")))
	var live := {}                                             # O11 step 7
	for tid in Towns.ids():
		if BoatsLive.on(int(tid)):
			live[int(tid)] = true
	var trips := Routes.day(books, left, store_left, {"docks": docks_by_town(), "ways": ways, "by_sea": true, "live": live, "sites": built.keys(), "rough": RoughSea.routes(self)})
	for r in Routes.list:                                      # (what goes by land is there at once)
		if Routes.is_land(r) and built.has(int(r.to)) and int(r.get("aboard", 0)) > 0:
			_route_ashore(r)
	plan_routes()
	if trips.is_empty():
		return ""
	var names := town_names()
	var parts := PackedStringArray()
	var by_land := PackedStringArray()
	for t in trips:
		var how := by_land if Routes.list.any(func(r): return int(r.id) == int(t.id) and Routes.is_land(r)) else parts
		how.append("%d %s from %s to %s" % [int(t.units), str(Routes.cfg.goods[t.good].name), str(names.get(int(t.from), "a town")), str(names.get(int(t.to), "a town"))])
	return " ".join([["On the boats today: ", parts], ["On the road today: ", by_land]].filter(func(e): return not e[1].is_empty()).map(func(e): return str(e[0]) + ", ".join(e[1]) + "."))


## N37: a route is given up: what its boat has aboard is the sending town's again at once, and the route is gone. The boat itself, if it is at sea or at
## the other end, turns round where it is and sails home; until then it is not free for anything else (Chart.call_home).
func end_route(r: Dictionary) -> void:
	var node = _route_boats.get(int(r.id))
	BoatsLive.turn_back(self, r)
	Routes.remove(int(r.id), Towns.books)
	if node == null or not is_instance_valid(node) or not node.has_meta(&"way_now") or land != "island":
		return
	var W: Array = node.get_meta(&"way_now")                    # [its course, how far along it is, what it does]
	var go: Dictionary = r.get("go", {})
	var off := LieOff.doing(go, day_phase()) if node.has_meta(&"lies_off") else ""   # LH1: it lies off the harbour, or is on its way there or in from there
	var way := _first_of(W[0], float(W[1]))
	if off == "off":                                           # (that course begins at the place where it lies off)
		way = (go.lies.way_in as PackedVector2Array).duplicate()
		way.append_array(_first_of(W[0], float(W[1])).slice(1))
	if str(W[2]) == "moored" and off != "off" or way.size() < 2 or SeaLanes.length(way) < 3.0:
		return
	var t := Chart.call_home(int(r.from), str(r.boat), way, str(W[2]) == "out", int(r.id))
	t["tied"] = str(W[2]) == "fishing" and off == ""             # SAIL1: it sets its sail there
	LieOff.called_home(self, t, go if off != "" else {}, W[0], float(W[1]), Coin.clock)
	if str(W[2]) != "fishing" or off != "":                    # (the same boat, under sail; one that lies tied up is made anew)
		_route_boats.erase(int(r.id))
		_voyage_boats["x%d" % int(t.id)] = node


## UI1: where a route's boat is at this moment and what it does: {"st": "out" / "fishing" (it lies at the other town) / "back" / "moored", "at": Vector2,
## "there" and "home": seconds from now until it is there, and until it is home again}. {} = it goes by land, or has no way. Asked only while the dock's card is open.
func route_now(r: Dictionary) -> Dictionary:
	if Routes.is_land(r):
		return {}
	if not r.has("go"):
		plan_routes(r)
	var S: Dictionary = r.get("go", {})
	if S.is_empty():
		return {}
	var late := float(S.get("late", 0.0))
	var day_s := float(Coin.cfg.rent.every_seconds)
	var out := {"there": (float(S.ashore) + late) * day_s - Coin.clock, "home": LieOff.home_at(S, day_phase()) * day_s - Coin.clock}
	var node = _route_boats.get(int(r.id))
	if node != null and is_instance_valid(node) and node.has_meta(&"way_now"):
		out["st"] = "lies" if node.has_meta(&"lies_off") and LieOff.lies(S, day_phase()) else "back" if node.has_meta(&"lies_off") else str(node.get_meta(&"way_now")[2])   # (LH1)
		out["at"] = Vector2(node.position.x, node.position.z)
		return out
	var phase := day_phase() - late                            # (a town without a dock: its boat is not drawn at sea, but its hours are known)
	out["st"] = "lies" if LieOff.lies(S, day_phase()) else BoatRoutes.state(phase, S) if bool(r.get("sails", true)) else "moored"
	if str(out.st) == "lies":
		out["at"] = LieOff.place(S, day_phase()).at
		return out
	var c := _route_course(r)
	if c.size() < 2:
		out["at"] = haul_spot(int(r.from))
		return out
	var u := 0.0
	match str(out.st):
		"out": u = (phase - float(S.out_from)) / maxf(0.001, float(S.out_to) - float(S.out_from))
		"fishing": u = 1.0
		"back": u = 1.0 - (phase - float(S.back_from)) / maxf(0.001, float(S.back_to) - float(S.back_from))
	out["at"] = SeaLanes.along(c, clampf(u, 0.0, 1.0)).at
	return out


## UI1: one more boat of the same kind on a route that is there already. "" or why not.
func route_more(r: Dictionary) -> String:
	var why := boat_free_why(int(r.from), str(r.boat))
	if why != "" or Routes.is_land(r):
		return why
	var opts := {"every": Routes.every(r), "names": town_names(), "more": true}
	for k in ["from_store", "to_store"]:
		if r.has(k):
			opts[k] = r[k]
	var got := Routes.add(int(r.from), int(r.to), str(r.good), str(r.boat), docks_by_town(), opts)
	if str(got.why) == "" and Routes.paused(r):
		Routes.pause(got.route, true)
	return str(got.why)


## TRADE2: send a boat once: P as field.route_pick (to, good, boat), opts as DockFacts.offer gives them. A free boat of that kind goes; with none free, the boat of
## one of the town's regular routes (that one waits at home for it). `prefer` = the key of the route the player started from. {"why", "route"}.
func send_once(tid: int, P: Dictionary, opts: Dictionary, prefer := "") -> Dictionary:
	var o := opts.duplicate()
	o["once"] = true
	o.erase("land")
	if boat_free_why(tid, str(P.boat)) != "":
		var r := Routes.lendable(tid, str(P.boat), prefer)
		if r.is_empty():
			return {"why": boat_free_why(tid, str(P.boat)), "route": {}}
		o["borrow"] = int(r.id)
	var got := Routes.add(tid, int(P.to), str(P.good), str(P.boat), docks_by_town(), o)
	if str(got.why) == "":
		live_replan(tid)
	return got


## UI5: the same for an outpost's boat: {"st": "home" / "out" / "camp" / "back" (Outposts.at), "at", "there", "home": seconds from now, "leaves": the same, "way"}. {} = its town has no dock.
func outpost_now(s: Dictionary) -> Dictionary:
	var ab := outpost_ends(s)
	if ab.is_empty():
		return {}
	var key := "outpost:" + str(s.at)
	var pa := moorings().spot(key) if land == "island" else {}
	var way := sea_path(ab[0], ab[1]) if pa.is_empty() else moorings().course_to(key, pa, ab[1])
	if int(s.outpost.workers) <= 0 or camp_waits(s):           # (nobody to take there: it does not sail)
		return {"st": "home", "at": pa.get("at", ab[0]), "idle": true, "way": way}
	var H := Outposts.hours(str(s.outpost.boat), BoatRoutes.length(way))
	var day_s := float(Coin.cfg.rent.every_seconds)
	var out := {"leaves": float(H.out[0]) * day_s - Coin.clock, "there": float(H.out[1]) * day_s - Coin.clock, "home": float(H.home[1]) * day_s - Coin.clock, "way": way}
	var w := Outposts.at(way, day_phase(), H, str(s.outpost.boat), {}, land == "island" and not moorings().spot("outpost:" + str(s.at)).is_empty())
	var node = _outpost_boats.get(str(s.at))
	out["st"] = str(w.state)
	out["at"] = Vector2(node.position.x, node.position.z) if node != null and is_instance_valid(node) else w.at as Vector2
	return out


## The first part of a course, up to this share of it.
static func _first_of(c: PackedVector2Array, share: float) -> PackedVector2Array:
	var cum := SeaTraffic.lengths(c)
	var s := clampf(share, 0.0, 1.0) * cum[-1]
	var out := PackedVector2Array()
	for i in c.size():
		if cum[i] < s - 0.05:
			out.append(c[i])
	out.append(SeaTraffic.spot(c, cum, s))
	return out


## N34: when each route's boat sails today, by how far it has to go and how fast it is (SeaSpeed.route_day): r.go. Worked out once a day, as the rules
## go by it: the same at every speed of the game. (A course is the way from berth to berth; where nobody has a berth, from dock to landing.)
func plan_routes(only := {}) -> void:                          # (only: this one route)
	var nth := 0
	for r in Routes.list:
		if Routes.is_land(r) or not (only.is_empty() or is_same(only, r)):
			continue
		var c := _route_course(r)
		if c.size() < 2:
			continue
		var late := _route_late(nth)
		var was: Dictionary = r.get("go", {})
		if RoughSea.route_waits(self, r, c):                    # ROUGH1: it stays in today
			r["sails"] = false
			r["rough"] = true
		var from_ := LieOff.ready_from(was)
		r["go"] = SeaSpeed.route_day(str(r.boat), BoatRoutes.length(c), float(Coin.cfg.rent.every_seconds), late, from_ if from_ < 1.0 else 0.0)
		r.go["late"] = late
		if was.has("in"):                                      # LH1: it lay off the harbour tonight and is only coming in now
			r.go["in"] = was["in"]
		LieOff.plan_route(self, r, c)                          # LH1: and will it be dark when it is home?
		if bool(r.get("sails", true)):
			nth += 1


## The usual course of a route's boat, or none.
func _route_course(r: Dictionary) -> PackedVector2Array:
	var da = _dock_of(int(r.from))
	var db = _dock_of(int(r.to))
	var pa := moorings().spot("route:%d" % int(r.id)) if land == "island" else {}
	var pb := moorings().spot("visit:%d" % int(r.id)) if land == "island" else {}
	if not pa.is_empty() and not pb.is_empty():
		return moorings().course(int(r.id), pa, pb)
	var off := 5.0 + 3.0 * (int(r.id) % 3)
	var wa: Vector2 = Towns.book(int(r.from)).at
	var wb: Vector2 = Towns.book(int(r.to)).at
	var a := sea_end_of(da, off) if da != null else landing_for(wa, wb if db == null else db.at)
	var b := sea_end_of(db, off) if db != null else landing_for(wb, a)
	return sea_path(a, b)


## The loads that have reached the other town by now (phase: how far through the day it is).
func _routes_ashore(phase: float, parts := false) -> void:
	for r in Routes.list:
		var at := float(r.get("go", {}).get("ashore", 1.0)) + float(r.get("go", {}).get("late", 0.0))
		if int(r.get("aboard", 0)) > 0 and phase >= at and (phase >= 1.0 or Coin.hour(phase) >= Coin.hour(at) + BoatsLive.unload_h(self, r)):   # (O11 step 7: rough water unloads slower)
			_route_ashore(r, parts)


## The load of this route is in the other town. N37: a town still being built takes what it wants of it; when that was the last, it is founded.
func _route_ashore(r: Dictionary, parts := false) -> void:
	if not BoatsLive.ashore(self, r):                         # O11 step 7: its load lies on the quay there
		_route_landed_at_once(r, parts)


## ... or it is the other town's at once: coin, a town still being built, and without live carriers.
func _route_landed_at_once(r: Dictionary, parts := false) -> void:
	var s = town_sites().get(int(r.to))
	var n := Routes.land(r, Towns.books, s.site if s != null else {})
	if s == null or n <= 0:
		return
	_save_services()
	if bool(s.site.get("boat", false)) and Founding.done(s.site):   # (a site that carriers supply by lane is founded at the end of its day, as before: sites_day)
		note = _town_founded(s, int(s.site.get("from", int(r.from))), parts)
	else:
		note = "%d %s landed for %s. %s" % [n, str(Routes.cfg.goods[r.good].name), site_name(int(r.to)), site_wants_line(int(r.to))]
	if game_ui:
		game_ui.toast(note)


## N37: the towns still being built: {town id: the site}.
func town_sites() -> Dictionary:
	var out := {}
	for s in services:
		if Founding.is_site(s) and Towns.is_well(str(s.kind)):
			out[int(s.get("town", 0))] = s
	return out


func site_name(tid: int) -> String:
	return str(Towns.book(tid).name) if str(Towns.book(tid).name) != "" else "the new town"


## "4 stone, 12 wood and 20 coin", or "" when it has everything. What is on its way there by boat is taken off.
func site_wants(tid: int) -> String:
	return Founding.list_words(site_wants_left(tid))


## UI1: the same as numbers: {"stone": n, "wood": n, "coin": n}, only what is still wanted.
func site_wants_left(tid: int) -> Dictionary:
	var s = town_sites().get(tid)
	var w := Founding.wants(s.site) if s != null else {}
	for v in Voyages.list:
		if s != null and (v.site as Vector2).distance_to(s.at) < 0.5:
			for g in w:
				w[g] = int(w[g]) - int(v.cargo.get(g, 0))
	for r in Routes.list:
		if int(r.to) == tid:
			var g := "coin" if Routes.is_coin(str(r.good)) else str(r.good)
			w[g] = int(w.get(g, 0)) - int(r.get("aboard", 0))
	var out := {}
	for g in Founding.GOODS:
		if int(w.get(g, 0)) > 0:
			out[g] = int(w[g])
	return out


func site_wants_line(tid: int) -> String:
	Routes.ready()
	var w := site_wants(tid)
	var t := str(Routes.cfg.site.words.done) % site_name(tid) if w == "" else str(Routes.cfg.site.words.wants) % [site_name(tid), w]
	return t.left(1).to_upper() + t.substr(1)


## N37: can a gozzo be run up a beach near this town's well, with a way from there up to it on foot? (Not at the foot of a cliff.)
func can_beach(tid: int) -> bool:
	Routes.ready()
	var at: Vector2 = Towns.book(tid).at
	moorings().visited(tid)
	var spots: Array = moorings().beach(tid).duplicate()
	spots.sort_custom(func(a, b): return (a.at as Vector2).distance_squared_to(at) < (b.at as Vector2).distance_squared_to(at))
	var tried := []
	for sp in spots:
		if tried.size() >= int(Routes.cfg.site["try"]):
			break
		if tried.any(func(q): return (q as Vector2).distance_to(sp.at) < float(Routes.cfg.site.apart)):
			continue
		if not no_land_way(sp.at, at):
			return true
		tried.append(sp.at)
	return false


func _sail_route_boats() -> void:
	Routes.ready()
	var phase := day_phase()
	var live := {}
	for r in Routes.list:
		var da = _dock_of(int(r.from))
		var db = _dock_of(int(r.to))
		if da == null or Routes.is_land(r) or Routes.lent(r):    # (TRADE2: its boat is the one away on a trip sent once)
			continue
		var a: Vector2 = (da.at as Vector2) + (da.get("dir", Vector2(1, 0)) as Vector2).normalized() * (dock_reach(da) + 5.0 + 3.0 * (int(r.id) % 3))
		var bdir: Vector2 = (db.get("dir", Vector2(1, 0)) as Vector2).normalized() if db != null else (Towns.book(int(r.to)).at as Vector2).direction_to(a)
		var b: Vector2 = (db.at as Vector2) + bdir * (dock_reach(db) + 5.0 + 3.0 * (int(r.id) % 3)) if db != null else landing_for(Towns.book(int(r.to)).at, a)   # (N37: a town with no dock)
		if not r.has("go"):                                    # (set up today, or from a game saved before N34)
			plan_routes(r)
		var S: Dictionary = r.get("go", {})
		if S.is_empty():
			continue
		var leg := "out" if day_phase() < float(S.turns) + float(S.get("late", 0.0)) else "back"
		var later := 0.0                    # (T3-hoist: how much later than the first boat, as a part of the day)
		if land == "island":               # M1: one after the other, not on top of each other
			later = boat_ways().late("route:%d" % int(r.id), leg, float(S.get("late", 0.0)))
			phase = maxf(float(S.out_to) + 0.0001 if leg == "back" else 0.0, day_phase() - later)   # E3: or later, if the way is clear then (LH1: but once it is there it does not arrive again)
		var late_in := boat_ways().late("route:%d:in" % int(r.id), "back", 0.0) if land == "island" else 0.0
		var off_ := LieOff.doing(S, day_phase(), late_in) if land == "island" else ""   # LH1: "off": it sails to a place off its harbour and lies there until first light; "in": it comes in from there
		var LO := LieOff.place(S, day_phase(), late_in) if off_ != "" else {}
		if off_ == "in":                                        # (as a trip whose other end is that place: until its hour it lies there)
			S = S.duplicate()
			S.merge({"out_from": -1.0, "out_to": -1.0, "back_from": float(LO["in"][0]), "back_to": float(LO["in"][1]), "gather": SeaSpeed.gather(float(LO.takes))}, true)
			phase = maxf(0.0, day_phase() - late_in)
		var st := BoatRoutes.state(phase, S) if bool(r.get("sails", true)) or off_ != "" else "moored"   # N34: on the days between two sailings it stays at home
		var off := float(Routes.cfg.get("sail", {}).get("stand_off", 0.0))   # out to sea, across, and in: not straight over a headland
		var way: Array[Vector2] = [a, a + (da.get("dir", Vector2(1, 0)) as Vector2).normalized() * off, b + bdir * off, b]
		var pa := {}
		var pb := {}
		var course: PackedVector2Array
		if land == "island":               # M1: from its own berth to its berth at the other end
			pa = moorings().spot("route:%d" % int(r.id))
			pb = moorings().spot("visit:%d" % int(r.id))
		if not pa.is_empty() and not pb.is_empty():
			course = moorings().course(int(r.id), pa, pb)
			a = course[0]
			b = course[course.size() - 1]
		else:
			course = sea_path(a, b)                                 # K2: the boat's course round the land
		if off_ == "":
			course = boat_ways().way("route:%d" % int(r.id), leg, course)   # E3: to the right of its middle
		elif off_ == "off":
			course = boat_ways().way("route:%d" % int(r.id), "back", LO.way)
			pa = LieOff.berth(LO)
		else:
			course = boat_ways().way("route:%d:in" % int(r.id), "back", LO.way_in)
			pb = LieOff.berth(LO)
		if off_ != "":
			a = course[0]
			b = course[-1]
		var steered := course.size() > 2 or SeaLanes.is_set()
		if steered:
			off = 1.0
			way = [a, course[1], course[-2], b]
		var at := a
		var head: Vector2 = (way[1] - a).normalized() if off > 0.0 else (b - a).normalized()
		var along := -1.0
		var berths := not pa.is_empty() and not pb.is_empty()
		var B := _bend_to(course, st == "back", pa if st == "back" else pb, str(r.boat), ["route:%d" % int(r.id), "visit:%d" % int(r.id)]) if berths and (st == "out" or st == "back") and off_ != "off" else {}   # N35
		var ends := SailPace.ends(course, "lane" if berths and off_ != "off" else 0.0, "lane" if berths and off_ != "in" else 0.0)   # SAIL1
		if st == "out":
			along = SailPace.behind(B, (phase - float(S.out_from)) / maxf(0.001, float(S.out_to) - float(S.out_from)), float(S.gather), (float(S.out_to) - float(S.out_from)) * float(Coin.cfg.rent.every_seconds), BoatRoutes.length(course), str(r.boat), ends)   # N35
		elif st == "fishing":
			at = b
			head = (b - way[2]).normalized() if off > 0.0 else head
		elif st == "back":
			along = 1.0 - SailPace.behind(B, (phase - float(S.back_from)) / maxf(0.001, float(S.back_to) - float(S.back_from)), float(S.gather), (float(S.back_to) - float(S.back_from)) * float(Coin.cfg.rent.every_seconds), BoatRoutes.length(course), str(r.boat), SailPace.turned(ends))
		var way_now := [course, along if along >= 0.0 else (1.0 if st == "fishing" else 0.0), st]
		if along >= 0.0 and steered:
			var cw := SeaLanes.along(course, along)
			at = cw.at
			head = (cw.heading as Vector2) * (1.0 if st == "out" else -1.0)
		elif along >= 0.0:
			var total := 0.0
			for i in 3:
				total += (way[i] as Vector2).distance_to(way[i + 1])
			var left := along * total
			for i in 3:
				var seg := (way[i] as Vector2).distance_to(way[i + 1])
				if left <= seg or i == 2:
					at = (way[i] as Vector2).lerp(way[i + 1], clampf(left / maxf(0.001, seg), 0.0, 1.0))
					if seg > 0.001:
						head = ((way[i + 1] as Vector2) - (way[i] as Vector2)).normalized() * (1.0 if st == "out" else -1.0)
					break
				left -= seg
		live[int(r.id)] = true
		var lies := ""
		var lies_known := not pa.is_empty() and not pb.is_empty()
		if not pa.is_empty() and not pb.is_empty():               # it backs off its berth and noses into the other one
			head = moorings().heading(course, at, head, st, pa if (B.is_empty() or st == "out") and not (off_ == "off" and st == "back") else {}, pb if (B.is_empty() or st == "back") and not (off_ == "in" and st == "back") else {})
			if off_ != "" and st == "back":
				head = LieOff.turned(head, LO, at)
			if along >= 0.0:                                       # N35: on a wide bend into the one it comes to
				var p := _on_bend(B, course, along, st == "back", at, head)
				at = p[0]
				head = p[1]
			lies = "a" if st == "moored" else ("b" if st == "fishing" else "")
		var sails := "Afloat" if lies != "" else "Sailing"
		var one = _route_boats.get(int(r.id))
		if one != null and is_instance_valid(one) and SailingBoat.can(one):   # T2, SAIL1: one and the same boat at sea and at both its berths: only the ropes change
			var tied = null if lies == "" else (pa if lies == "a" else pb).at
			if one.has_meta("tied_at") and one.get_meta("tied_at") != [tied]:
				var line: Node = one.get_node_or_null("MooringLine")
				if line != null:
					one.remove_child(line)
					line.queue_free()
				if lies != "":
					moorings().tie(one, pa if lies == "a" else pb)
			one.set_meta("tied_at", [tied])
			one.set_meta("sails_set", sails)
		if _route_boats.has(int(r.id)) and is_instance_valid(_route_boats[int(r.id)]) and str(_route_boats[int(r.id)].get_meta("sails_set", sails)) != sails:
			_route_boats[int(r.id)].queue_free()                    # sails furled at a berth, set at sea
			_route_boats.erase(int(r.id))
		if not _route_boats.has(int(r.id)) or not is_instance_valid(_route_boats[int(r.id)]):
			var boat := PropKit.add(self, str(Routes.cfg.boats[r.boat].get("model", r.boat)), Vector3(at.x, 0.0, at.y), 0.0, sails,
				_sail_colours(str(Routes.cfg.boats[r.boat].get("model", r.boat)), "route", int(r.id)))
			if boat == null:
				continue
			boat.name = "RouteBoat_%d" % int(r.id)
			boat.set_meta("sails_set", sails)
			if lies != "":
				moorings().tie(boat, pa if lies == "a" else pb)
			_route_boats[int(r.id)] = boat
			if float_boat.is_valid():
				float_boat.call(boat)
		var node: Node3D = _route_boats[int(r.id)]
		node.set_meta(&"way_now", way_now)                       # N37: (end_route)
		var rload := {}                                          # K4: loaded on the way out, empty coming home
		if st == "out" or (st == "moored" and phase < float(S.out_from)):
			rload[str(r.good)] = maxi(int(r.last), int(r.waiting))
		node.set_meta(&"crew_key", "route:%d" % int(r.id))
		var hoists: bool = lies_known and str(Routes.cfg.boats[r.boat].get("model", r.boat)) == "leudo" and Hoist.on() and BigBoats.is_new(node)   # T3-hoist
		if off_ != "":                                          # (its lamp: lighthouse_view.gd)
			node.set_meta(&"lies_off", off_)
			node.set_meta(&"lies_kind", str(r.boat))
		elif node.has_meta(&"lies_off"):
			node.remove_meta(&"lies_off")
		var dawn: bool = hoists and st == "moored" and off_ != "off" and day_phase() >= float(Hoist.cfg.dawn)
		if dawn:                                                  # tomorrow's load stands ready on the pier while it is still dark
			rload[str(r.good)] = maxi(int(r.last), int(r.waiting))
		if hoists and st == "fishing" and pb.how == "deck":       # it is not empty at once: what it brought comes off a lift at a time
			HoistShow.of(node, "route:%d" % int(r.id)).stow("off", {str(r.good): maxi(int(r.last), int(r.waiting))})
		else:
			if hoists and st == "back":
				HoistShow.of(node, "route:%d" % int(r.id)).stow("off", {})
			_show_cargo(node, str(Routes.cfg.boats[r.boat].get("model", r.boat)), rload)
		var tf := Transform3D(Basis(Vector3.UP, atan2(head.x, head.y)), Vector3(at.x, 0.0, at.y))
		if lies_known and steered and off_ != "off":              # N35: it touches, and rocks
			tf = _touches(node, tf, ((phase - float(S.out_to)) if st == "fishing" else (phase - float(S.back_to))) * float(Coin.cfg.rent.every_seconds) if st == "fishing" or st == "moored" else -1.0)
		if move_boat.is_valid():
			move_boat.call(node, tf)
		else:
			node.transform = tf
		if not _sails(node, tf, st != "back" and st != "out"):    # T2
			pass
		elif st == "back":
			_under_sail(node, "route:%d" % int(r.id), tf, st, phase, S.back_from, S.back_to, course, S.gather, ends)
		else:
			_under_sail(node, "route:%d" % int(r.id), tf, st if st == "out" else "", phase, S.out_from, S.out_to, course, S.gather, ends)
		var rday := float(Coin.cfg.rent.every_seconds)             # T3-hoist: the crew, and the hoist at either pier
		if lies_known:                                           # the bow rope is tossed ashore at a quay
			var out_ := st == "out" or st == "fishing"
			_tosses(node, pb if out_ else pa, ((float(S.out_to) if out_ else float(S.back_to)) - phase) * rday if out_ or st == "back" or phase >= float(S.back_to) else INF, tf)
		if st == "out" and hoists:
			_berthed(node, "route:%d" % int(r.id), tf, INF, 0.0, false, false, _sea_leg((phase - float(S.out_from)) * rday, (float(S.out_to) - phase) * rday, pb))
		elif st == "back" and hoists:
			_berthed(node, "route:%d" % int(r.id), tf, INF, 0.0, false, false, _sea_leg((phase - float(S.back_from)) * rday, INF, pa))
		elif st == "out" or st == "back" or not lies_known:
			_berthed(node, "route:%d" % int(r.id), tf)
		elif st == "fishing":
			_berthed(node, "route:%d" % int(r.id), tf, (phase - float(S.out_to)) * rday, (float(S.back_from) - float(S.out_to)) * rday, pb.how == "deck", true)
		elif dawn or phase < float(S.out_from):
			_berthed(node, "route:%d" % int(r.id), tf, -1.0 if dawn else day_phase() * rday, (float(S.out_from) + (0.0 if dawn else later)) * rday, pa.how == "deck")
		else:
			_berthed(node, "route:%d" % int(r.id), tf, (phase - float(S.back_to)) * rday, (1.0 - float(S.back_to)) * rday, pa.how == "deck", true)
	for id in _route_boats.keys():
		if not live.has(id):
			if is_instance_valid(_route_boats[id]):
				_route_boats[id].queue_free()
			_route_boats.erase(id)


## The dock of a town (its first), or null.
func _dock_of(tid: int):
	for s in services:
		if str(s.kind) == "dock" and int(s.get("town", 0)) == tid and not s.has("site"):
			return s
	for s in services:                                        # H2: no fixed dock: the town's first pier from the shore
		if is_landing(s) and str(s.kind) != "quay" and int(s.get("town", 0)) == tid:
			return s
	for s in services:                                        # Q3: else its first quay
		if is_landing(s) and int(s.get("town", 0)) == tid:
			return s
	return null


## True if this town has a trade post standing (J6).
func has_trade_post(tid: int) -> bool:
	for s in services:
		if str(s.kind) == "trade_post" and int(s.get("town", 0)) == tid and not s.has("site"):
			return true
	return false


## J6: the end of a rent day at a town's trade post. What the town exports of the day's
## unsold goods is put by; when the ship is due it buys and sells. Returns the message, or "".
func trade_post_day(tid: int) -> String:
	TradePost.ready()
	if not has_trade_post(tid):
		return ""
	var b := Towns.book(tid)
	size_ship(tid)
	if BoatsLive.on(tid):                                     # O11 step 7: carriers have brought it to the quay, and the ship has bought there at its hour (BoatsLive.after)
		var P := TradePost.of(b)
		P["took"] = {}
		P.days = 0 if P.has("called") else mini(int(P.days) + 1, int(TradePost.cfg.ship.every_days) - 1)
		P.erase("called")
		return ""
	var left := {}
	var goods: Dictionary = trade_by.get(tid, trade if tid == Towns.active else {}).get("goods", {})
	for g in goods:
		if bool(Trades.cfg.goods.get(g, {}).get("kept", false)):   # S4: a good that keeps is in the stock, not left over
			continue
		left[g] = int(goods[g].get("left", 0)) + int(goods[g].get("no_stall", 0)) + int(goods[g].get("in_store", 0))   # K1: also what found no stall, or sits in a store house
		left[g] = mini(int(left[g]), live_held(tid, str(g)))   # K3
	if not TradePost.day(TradePost.of(b), left):
		return ""
	var said := TradePost.words(TradePost.visit(b))
	return ("%s: " % str(b.name) if Towns.ids().size() > 1 and str(b.name) != "" else "") + said


## SHIP1: which ship calls here, by the families and the water at the berths; looked at once a day, so that it never changes in the middle of a visit.
func size_ship(tid: int) -> void:
	var post := TradePost.of(Towns.book(tid))
	var deep := 99.0
	if berths_on and land == "island":
		var d := berth_depths(tid)
		deep = float(d[-1]) if not d.is_empty() else 0.0
	post["ship"] = TradePost.ship_for((fams_by.get(tid, []) as Array).size(), deep, int(post.get("ship", -1)))


## ROUGH1: does the trading ship stay away from this town today, as the sea is rough and its dock does not lie in calm water? It comes on the next calm day: its days are not counted on (trade_post_day).
func ship_waits(tid: int) -> bool:
	return RoughSea.holds(self, Vector2.INF, tid)


## FPS2: that ship's way, asked again when something has been built or the harbour has changed, and every thirtieth picture; in between it is the same way.
func _ship_way(tid: int) -> Dictionary:
	var now := [services.size(), moorings().version, _boats_sig]
	var had: Array = _ship_ways.get(tid, [])
	if had.is_empty() or had[0] != now or Engine.get_process_frames() - int(had[1]) >= 30:
		had = [now, Engine.get_process_frames() - tid % 5, trade_ship_way(tid)]
		_ship_ways[tid] = had
	return had[2]


var _ship_ways := {}


## J6: the trading ship of each town with a trade post, on the day it calls: it sails in from
## the open sea to the end of the dock, lies there, and sails away (TradePost.ship_at has the rule).
func _sail_trade_ships() -> void:
	TradePost.ready()
	var S: Dictionary = TradePost.cfg.ship.sail
	var phase := day_phase()
	var live := {}
	for s in services:
		if str(s.kind) != "trade_post" or s.has("site"):
			continue
		var tid := int(s.get("town", 0))
		var post := TradePost.of(Towns.book(tid))
		var kind := str(TradePost.ship_of(post).boat)            # SHIP1
		var w := TradePost.ship_at(phase)
		if int(post.days) != int(TradePost.cfg.ship.every_days) - 1 or str(w.state) == "away" or ship_waits(tid):
			continue
		var W := _ship_way(tid)
		if W.is_empty():
			continue
		var out: Vector2 = W.out
		var way: PackedVector2Array = W.way                      # K2: in and out round the land; E3: each on its own side
		var at := way[way.size() - 1]
		var head := -out
		var sday := float(Coin.cfg.rent.every_seconds)
		var ends := Vector2(SailPace.PASSES, 0.0)                # SAIL1: from the open sea at full speed; its sail comes in before the dock
		if str(w.state) == "in":
			var cw := boat_ways().way("ship:%d" % tid, "out", way)
			var ci := SeaLanes.along(cw, SailPace.gone(float(w.t), 0.0, (float(S.in_to) - float(S.in_from)) * sday, BoatRoutes.length(cw), kind, ends))
			at = ci.at
			head = ci.heading
		elif str(w.state) == "out":
			var cw := boat_ways().way("ship:%d" % tid, "back", way)
			var co := SeaLanes.along(cw, 1.0 - SailPace.gone(float(w.t), 0.0, (float(S.out_to) - float(S.out_from)) * sday, BoatRoutes.length(cw), kind, SailPace.turned(ends)))
			at = co.at
			head = -(co.heading as Vector2)
		elif str(w.state) == "docked":
			head = Vector2(-out.y, out.x)                          # broadside to the dock's end
		if str(w.state) == "in" and ComesIn.on():                  # N35: it comes round to lie so while it is still under way
			var cw := boat_ways().way("ship:%d" % tid, "out", way)
			var lies := {"at": cw[-1], "yaw": atan2(-out.y, out.x), "how": "deck"}
			var B := _bend_to(cw, false, lies, kind, ["ship:%d" % tid])
			var u := SailPace.behind(B, float(w.t), 0.0, (float(S.in_to) - float(S.in_from)) * sday, BoatRoutes.length(cw), kind, ends)
			var ci := SeaLanes.along(cw, u)
			var p := _on_bend(B, cw, u, false, ci.at, ci.heading)
			if B.is_empty():                                       # (no room for a bend: it swings round over its last metres, not in the moment it is there)
				var straight := atan2((ci.heading as Vector2).x, (ci.heading as Vector2).y)
				var from: Vector2 = SeaLanes.along(cw, maxf(0.0, 1.0 - 16.0 / maxf(16.0, BoatRoutes.length(cw)))).heading
				var began := atan2(from.x, from.y)                  # (always round by the same side, reckoned from where it begins: else it flips where the shorter way changes)
				var swung := began + lerpf(angle_difference(began, straight), angle_difference(began, float(lies.yaw)), smoothstep(16.0, 0.5, (1.0 - u) * BoatRoutes.length(cw)))
				p[1] = Vector2(sin(swung), cos(swung))
			at = p[0]
			head = p[1]
		live[tid] = true
		var model := str(Routes.cfg.boats[kind].get("model", kind))
		if is_instance_valid(_trade_ships.get(tid)) and str(_trade_ships[tid].get_meta(&"ship_kind", kind)) != kind:   # SHIP1: a bigger one comes now
			_trade_ships[tid].queue_free()
			_trade_ships.erase(tid)
		if not _trade_ships.has(tid) or not is_instance_valid(_trade_ships[tid]):
			var ship := PropKit.add(self, model, Vector3(at.x, 0.0, at.y), 0.0, "Sailing", _sail_colours(model, "ship:%d" % tid))
			if ship == null:
				continue
			ship.name = "TradingShip_%d" % tid
			ship.set_meta(&"ship_kind", kind)
			_trade_ships[tid] = ship
			if float_boat.is_valid():
				float_boat.call(ship)
		var node: Node3D = _trade_ships[tid]
		var sload := {}                                          # K4: it comes with what the town imports and leaves with what it exports
		for g in (post.get("import", {}) if str(w.state) == "in" else post.get("export", {})):
			if str(w.state) != "in" or TradePost.brings(post, str(g)):
				sload[g] = 10
		node.set_meta(&"crew_key", "ship:%d" % tid)
		var ship_hoists := kind == "leudo" and Hoist.on() and BigBoats.is_new(node)   # T3-hoist: what it brings comes off first, then it takes on the rest
		if ship_hoists:
			var h := HoistShow.of(node, "ship:%d" % tid)
			var both: bool = not (post.get("import", {}) as Dictionary).is_empty() and not (post.get("export", {}) as Dictionary).is_empty()
			var most := int(Hoist.cfg.ship[0 if both else 1])
			var brings := {}
			var takes := {}
			for g in post.get("import", {}):
				if TradePost.brings(post, str(g)):
					brings[g] = 40
			for g in post.get("export", {}):
				takes[g] = 40
			h.stow("off", {} if str(w.state) == "out" else brings, most, false)
			h.stow("on", {} if str(w.state) == "in" else takes, most, false)
		else:
			_show_cargo(node, model, sload)
		node.set_meta(&"lies", str(w.state) == "docked")          # Y1
		var t := Transform3D(Basis(Vector3.UP, atan2(head.x, head.y)), Vector3(at.x, 0.0, at.y))
		if move_boat.is_valid():
			move_boat.call(node, t)
		else:
			node.transform = t
		if not _sails(node, t, str(w.state) != "in" and str(w.state) != "out"):   # T2
			pass
		elif str(w.state) == "in":                                # from the open sea, its sail set
			_under_sail(node, "ship:%d" % tid, t, "out", phase, S.in_from, S.in_to, way, 0.0, ends)
		else:
			_under_sail(node, "ship:%d" % tid, t, "back" if str(w.state) == "out" else "", phase, S.out_from, S.out_to, way, 0.0, ends)
		if str(w.state) == "docked":                              # T3-hoist
			_berthed(node, "ship:%d" % tid, t, (phase - float(S.in_to)) * sday, (float(S.out_from) - float(S.in_to)) * sday, true, true)
		elif ship_hoists:
			var lies_at := way[way.size() - 1]
			_berthed(node, "ship:%d" % tid, t, INF, 0.0, false, false, _sea_leg((phase - float(S.out_from)) * sday if str(w.state) == "out" else INF, (float(S.in_to) - phase) * sday if str(w.state) == "in" else INF,
				{"at": lies_at, "yaw": atan2(-out.y, out.x), "how": "deck"}))
	for tid in _trade_ships.keys():
		if not live.has(tid):
			if is_instance_valid(_trade_ships[tid]):
				_trade_ships[tid].queue_free()
			_trade_ships.erase(tid)
