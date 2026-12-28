@abstract
extends "res://scripts/field/field_base.gd"
## The field: boats and harbour (F3). Piers, dockhouses, boat ramps, breakwalls and quays, where boats lie, sail and land, voyages and outposts.
## Part of PlotField: see field_base.gd.

var _boats_sig := ""
var dry_boat := Callable()                   # R9: supplied by main.gd: (node, 0..1) how far out of the water a boat on a ramp is
var lean_boat := Callable()                  # T2: supplied by main.gd: (node, radians) how far a boat leans under sail, on top of riding the waves
var move_boat := Callable()                  # supplied by main.gd: (node, transform) moves a boat that rides the sea (C1)
## ---- J5: outposts (rules in outposts.gd, numbers in data/outposts.json) ----
var _outpost_boats := {}                # the camp's place as text -> the boat's node
var courses_mi: MeshInstance3D = null
var _courses_sig := ""
## ---- J3: founding by boat (rules in voyages.gd, numbers in data/boats.json) ----
var _voyage_boats := {}                 # voyage id -> the boat's node
var explore_metres := 0.0                                    # X3: the last exploring boat's course, for the scripted game's report
## Metres from a house to the sea (INF if there is none within trades.json -> boats.search),
## found by looking outward in rings for ground under the water. Kept per plan.
var _shore_at := {}
var _shore_pads := 0
## A harbour piece (B1): the kit pieces of a dock, a slipway or a dockhouse, facing the sea, all
## at the same deck height above the water.
## L4 (v1.221): a breakwall as grey boxes, one a straight run, from below the sea bed to above_water over the sea.
var walls_store: Node3D = null              # S4: holds them, never shown itself
static var _setts_mat: StandardMaterial3D
## M1 (stone and quay run): the harbour master and what he drew from (scripts/mooring.gd).
var _moorings: Mooring
## Q1: the Quay tool and the quays that stand (scripts/quay_tool.gd).
var _quays: QuayTool = null
var _terraces: TerraceTool = null             # K7: the Terraces tool (scripts/terrace_tool.gd)
var fertility_view: FertilityView = null      # O13: the wash over the land that shows what grows where, its column of icons and the disc beside the pointer (set by itself)
var terrace_view: TerraceView = null          # K7: what draws the player's terraces, and the height lines on the hill (set by itself)
var _ramps: RampTool = null                 # R1
var night_boats_on: bool:                   # F4: flag --nonightboats: anchovy boats go out by day like the fishing boats, with no lamp
	get:
		return not Engine.has_meta("nonightboats")
## Overnight 3: the boats a town owns but is not using, moored alongside its dock (or off its
## boatyard's shore if it has no dock).
## Numbers: data/boatyard.json moored. Drawn again only when what is moored changes.
var moored_node: Node3D
var _moored_sig := ""
var _moored_t := 0.0
## True if p is within `keep` metres of a placed dock (boats sail round it, C1).
## L4 (v1.221): is this spot of sea on a breakwall or a drawn pier, or too close to one for a boat?
var _blocks_for := ""
var _blocks := []
## J4: the route boats, for show: each sails from its town's dock to the other town's dock
## in the morning and back in the afternoon (the fishing boats' day, BoatRoutes).
var _route_boats := {}
var _trade_ships := {}                  # town id -> the trading ship's node (J6)
var _sailed_at := -1.0                      # H1: the game's clock when the boats last moved
var depth_shade: MeshInstance3D = null        # H2: the water shaded by depth band while the Pier tool is picked
var _depth_shade_for := ""
var _layers_v := -1
var wall_ms := 0
var wall_tint_ms := 0


## ---- S3: boats are built at a boatyard and belong to their town (rules in boatyard.gd) ----
func boat_book(tid: int) -> Dictionary:
	var b := Towns.book(tid)
	var ids := Towns.ids()
	Boatyard.fleet(b, not ids.is_empty() and int(ids[0]) == tid)
	return b


## The town's boats held by its sea routes and outpost camps: {kind: n}. skip = a camp not to count.
func boats_held(tid: int, skip = null) -> Dictionary:
	var used := {}
	for r in Routes.from_town(tid):
		if not Routes.is_land(r):
			used[str(r.boat)] = int(used.get(str(r.boat), 0)) + 1
	for sv in services:
		if sv.has("outpost") and int(sv.outpost.home) == tid and not (skip != null and is_same(sv, skip)):
			used[str(sv.outpost.boat)] = int(used.get(str(sv.outpost.boat), 0)) + 1
	var away := Chart.boats_away(tid)                          # X3: boats away exploring
	for k in away:
		used[k] = int(used.get(k, 0)) + int(away[k])
	return used


## All the town's boats in use, the fishing families' gozzi too.
func boats_used(tid: int) -> Dictionary:
	var used := boats_held(tid)
	var fishing := int(trade_by.get(tid, {}).get("hulls_used", 0))
	if fishing > 0:
		used["gozzo"] = int(used.get("gozzo", 0)) + fishing
	return used


## What is left for the fishing families: {kind: n}.
func hulls_for_fishing(tid: int) -> Dictionary:
	var b := boat_book(tid)
	var held := boats_held(tid)
	var out := {}
	for k in Boatyard.fleet(b):
		out[k] = maxi(0, int(b.boats[k]) - int(held.get(k, 0)))
	return out


## "" if the town can put one more boat of this kind to work, else why not.
func boat_free_why(tid: int, kind: String) -> String:
	return Boatyard.cannot_take(boat_book(tid), kind, boats_used(tid))


func town_boatyards(tid: int) -> Array:
	return services.filter(func(sv): return str(sv.kind) == "boatyard" and int(sv.get("town", 0)) == tid and not sv.has("site"))


## The plain homes that give the town's boatyards their boatwrights: {plot id: true}; one
## family for each yard, the nearest free one.
func boatwrights(tid: int) -> Dictionary:
	var out := {}
	var free := jobless_homes(tid)
	for y in town_boatyards(tid):
		var best := ""
		var bd := INF
		for h in plots.houses:
			var pid := Play.plot_id(h)
			if h.kind == "annex" or not free.has(pid) or out.has(pid):
				continue
			var d := (h.m as Vector2).distance_to(y.at)
			if d < bd:
				bd = d
				best = pid
		if best != "":
			out[best] = true
	return out


## One rent day at the town's boatyards.
## (v1.279: with Boats free on too: the orders are paid for, so they are built.)
func boatyard_day(tid: int) -> void:
	var b := boat_book(tid)
	var staffed := boatwrights(tid).size()
	b["yards_staffed"] = staffed
	var out := Boatyard.day(b, staffed, func(o): return WorksLive.yard_has(LiveFish.towns[tid], o) if LiveFish.towns.has(tid) else true)
	for k in out:
		note = "%s: a new %s is launched from the boatyard." % [str(b.name), str(Boatyard.cfg.build[k].name)]
		if game_ui:
			game_ui.toast(note)


func order_boat(tid: int, kind: String) -> String:
	var b := boat_book(tid)
	var B: Dictionary = Boatyard.cfg.build.get(kind, {})
	var why := Boatyard.order(b, kind, town_boatyards(tid).size())
	if why == "":
		if not (Boatyard.orders(b)[-1] as Dictionary).has("wood"):   # (O11 step 5: else it is told when it leaves the store house)
			Records.note(tid, "wood", "boat_built", int(B.wood))
		else:
			live_replan(tid)                                       # the first of it sets out now
		Records.note(tid, "coin", "boat_built", int(B.coin))
	return why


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
		var r := Outposts.day(o, Towns.book(home), outpost_metres(s), free,
			func(g: String, n: int, parts: Dictionary): BoatsLive.land(self, home, g, n, "outpost", parts), int(StockLive.outside(LiveFish.towns[home]).get(str(Outposts.cfg.kinds[o.kind].good), 0))) if BoatsLive.on(home) else Outposts.day(o, Towns.book(home), outpost_metres(s), free)
		used[home] = int(used.get(home, 0)) + int(r.workers)
		if int(r.made) > 0:
			said.append("%d %s from the %s" % [int(r.made), str(r.good), str(Outposts.cfg.kinds[o.kind].name)])
		elif str(r.why) != "":
			said.append("nothing from the %s (%s)" % [str(Outposts.cfg.kinds[o.kind].name), str(r.why)])
	_camps_said = said


## Move every outpost's boat to where it is at this time of day (Outposts.at has the rule).
func _sail_outposts() -> void:
	var live := {}
	var phase := day_phase()
	for s in services:
		if not s.has("outpost"):
			continue
		var ab := outpost_ends(s)
		if ab.is_empty() or int(s.outpost.workers) <= 0:
			continue
		var key := str(s.at)
		var pa := moorings().spot("outpost:" + str(s.at)) if land == "island" else {}   # M1: its berth at home
		var course := sea_path(ab[0], ab[1]) if pa.is_empty() else moorings().course_to("outpost:" + str(s.at), pa, ab[1])
		course = boat_ways().way("outpost:" + key, "out" if phase < 0.5 else "back", course)   # E3
		var H := Outposts.hours(str(s.outpost.boat), BoatRoutes.length(course))   # N34
		var B := _bend_to(course, true, pa, str(s.outpost.boat), ["outpost:" + str(s.at)]) if phase > 0.5 else {}   # N35
		var w := Outposts.at(course, phase, H, str(s.outpost.boat), B)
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
			_under_sail(node, "outpost:" + key, t, str(w.state) if str(w.state) in ["out", "back"] else "", phase, hours[0], hours[1], course, float(H.gather), 0.0 if pa.is_empty() else _lane(course), 0.0)   # T2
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
		SeaLanes.setup(PlotField.height, r)                    # (A4: kept until the game closes, so by its name)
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
	return nm == "" or Chart.known(nm)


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
	v["berth"] = {"at": sp.at, "yaw": sp.yaw, "how": sp.how, "key": str(sp.get("key", ""))}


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
	var course := _open_way(a, b)
	return {"a": a, "b": b, "way": course, "metres": SeaLanes.length(course) if course.size() >= 2 else a.distance_to(b)}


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
		if tn != "":
			Chart.see(tn)
	for sv in services:
		if sv.has("outpost"):
			var on_ := isle_name_at(sv.at as Vector2)
			if on_ != "":
				Chart.see(on_)
	var said := ""
	if not res.charted.is_empty():
		services_changed()                                     # its springs get their rings
	for nm in res.charted:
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
				said = "The boat landed %d stone and %d coin at the new town's site; it still wants %d stone and %d coin. Send another boat." % [int(got.stone), int(got.coin), int(w.stone), int(w.coin)]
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
	s.erase("site")
	Founding.found(nb, free)
	Boatyard.found(boat_book(int(s.town)), "")
	nb.due = mini(int(nb.get("boat_settlers", 0)), free)
	nb.food = int(nb.get("boat_food", 0))
	var said := "%s is founded by boat! %d settler famil%s from %s will move there: approve plots round its well." % [str(nb.name) if str(nb.name) != "" else "A new town", int(nb.due), "y" if int(nb.due) == 1 else "ies", str(fb.name)]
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
		var more := 0.0 if not e[2] and Voyages.waits(v) else since   # (O11 step 7: it lies there until it is loaded; UI6: and until its fleet is)
		var course := PackedVector2Array([v.a, v.b])
		if v.has("path"):                                       # E3 (N34: a side of its own on the way home)
			course = boat_ways().way(key, "back" if e[2] and float(v.gone) + more >= float(v.secs) else "out", v.path)
		var waits := boat_ways().waits(key)
		var B := _bend_to(course, true, v.berth, str(v.boat), [str(v.berth.key)]) if v.has("berth") and bool(e[2]) else {}   # N35
		var w := Chart.at(v, more, course, waits, B) if e[2] else Voyages.at(v, more, course, waits)
		var at: Vector2 = w.at
		var head: Vector2 = w.heading
		if v.has("berth") and course.size() >= 2:                # N35: out of the place it lay at, and home into it
			var home_: bool = e[2] and bool(w.get("back", false))
			if not home_ or B.is_empty():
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
		_show_cargo(node, model, v.get("cargo", {}))            # K4
		var t := Transform3D(Basis(Vector3.UP, atan2(head.x, head.y)), Vector3(at.x, 0.0, at.y))
		if move_boat.is_valid():
			move_boat.call(node, t)
		else:
			node.transform = t
		if _sails(node, t, false):                              # T2 (an exploring boat keeps its sail up while it goes round: the leg is out and home in one)
			var from := phase - (float(v.gone) + more) / whole
			_under_sail(node, key, t, "out", phase, from + waits / whole, from + (Chart.whole(v) if e[2] else float(v.secs)) / whole, course, SeaSpeed.gather(float(v.secs)), 0.0, 0.0)
		_berthed(node, key, t)                                  # T3-hoist
	for id in _voyage_boats.keys():
		if not live.has(id):
			if is_instance_valid(_voyage_boats[id]):
				_voyage_boats[id].queue_free()
			_voyage_boats.erase(id)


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


## How many seconds after the day's beginning it is this hour of the day (the turning round of Coin.hour, for the light part of the day).
func _second_of(hour: float) -> float:
	var D: Dictionary = Coin.cfg.day
	return clampf(inverse_lerp(float(D.dawn_hour), float(D.dusk_hour), hour), 0.0, 1.0) * float(D.night_from) * float(Coin.cfg.rent.every_seconds)


## What HoistShow.sea wants to know of a leg: seconds since the boat left, seconds until it is there, and the berth it comes to.
func _sea_leg(gone: float, left: float, sp: Dictionary) -> Dictionary:
	return {"gone": gone, "left": left if sp.get("how", "") == "deck" else INF, "fast": _sea_fast, "feet": feet(),
		"next": Transform3D(Basis(Vector3.UP, float(sp.yaw)), Vector3(sp.at.x, 0.0, sp.at.y))}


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
				note = "A family moved from %s to %s (%d moved, %d still to come)." % [str(Towns.book(int(nb.from)).name), str(nb.name), int(nb.moved), int(nb.due)]
				_arrive_refresh = true                              # their new house goes up in stages
			k += 1
		if from.is_empty() and int(nb.due) > 0:                   # nobody is free to go after all
			nb.due = 0


func shore_dist(h: Dictionary) -> float:
	var id := house_id(h)
	if _shore.has(id):
		return _shore[id]
	var d := INF
	if land == "valley" or land == "island":
		var pk := hash([Levelling.pads, hill])       # v1.278: the same spot is as far from the sea as before, until ground is levelled
		if pk != _shore_pads:
			_shore_pads = pk
			_shore_at = {}
		if _shore_at.has(h.m):
			d = _shore_at[h.m]
		else:
			var sp = shore_point(h.m)
			if sp != null:
				d = (sp as Vector2).distance_to(h.m)
			_shore_at[h.m] = d
	_shore[id] = d
	return d


## What near_dists looks through: the same for every spot, so who asks for many in one go asks for it once.
static func near_all() -> Dictionary:
	return {} if land != "island" else {"grounds": Terraces.grounds(), "idle": Terraces.idle_walls() if Terraces.some else []}


## Metres from a spot to the edge of the nearest area of each island resource the trades ask
## for (A1): {"woods": m, "stone": m}; 0 inside the area. {} on grounds with no such areas.
static func near_dists(at: Vector2, all := near_all()) -> Dictionary:
	var out := {}
	if land != "island":
		return out
	var soil := {}                                             # O13: crop -> how much of a full harvest grows where he works (Fertility.harvest)
	var ranks := {}
	for r in all.grounds:                                      # (K7: his planted terraces too)
		var d := maxf(0.0, (r.at as Vector2).distance_to(at) - float(r.radius))
		if r.has("soil"):                                      # O13: green ground in reach before yellow
			var o := Fertility.rank(str(r.kind), d, r.soil)
			if o < float(ranks.get(r.kind, INF)):
				ranks[r.kind] = o
				out[r.kind] = d
				soil[r.kind] = float(r.soil)
			continue
		if not out.has(r.kind) or d < float(out[r.kind]):
			out[r.kind] = d
	if not soil.is_empty():
		out["soil"] = soil
	if Terraces.some:                                          # (and those that are planted but feed nobody: why not)
		var lacks := Terraces.lacks(at, all.idle)
		if not lacks.is_empty():
			out["lacks"] = lacks
	return out


## A house's distances, with whether a dock or slipway is near enough to land its catch (B1).
## On grounds other than the island the question is not asked.
func _near_with_landing(h: Dictionary) -> Dictionary:
	var out: Dictionary = (h.get("near", {}) as Dictionary).duplicate()
	if land != "island":
		return out
	var ok := false
	for s in services:
		if str(s.kind) in ["dock", "slipway", "pier"] and not s.has("site") and (s.at as Vector2).distance_to(h.m) <= float(harbour_cfg().landing_within):
			ok = true
	out["landing"] = ok
	return out


## The water's edge nearest a click, for harbour pieces (B1): {"ok", "at": Vector2 on the shore,
## "dir": the way out to sea} or {"ok": false}. Looks along the slope both ways from the click.
func shore_snap(at: Vector2) -> Dictionary:
	var H := harbour_cfg()
	var best := {"ok": false}
	var bd := float(H.snap)
	for k in 24:
		var d := Vector2(cos(TAU * k / 24.0), sin(TAU * k / 24.0))
		var prev := height(at.x, at.y)
		var r := 0.5
		while r <= float(H.snap):
			var q := at + d * r
			var y := height(q.x, q.y)
			if (prev > 0.0) != (y > 0.0):
				if r < bd:
					bd = r
					var t := prev / (prev - y) if absf(prev - y) > 1e-6 else 0.5
					best = {"ok": true, "at": at + d * (r - 0.5 + 0.5 * t)}
				break
			prev = y
			r += 0.5
	if not best.ok:
		return best
	var p: Vector2 = best.at
	var qn := quays().seaward(p)
	if qn != Vector2.ZERO:                                    # Q1: square to a quay's edge
		best["dir"] = qn
		return best
	var g := Vector2(height(p.x - 2.0, p.y) - height(p.x + 2.0, p.y), height(p.x, p.y - 2.0) - height(p.x, p.y + 2.0))
	best["dir"] = g.normalized() if g.length() > 1e-5 else Vector2(1, 0)       # downhill = out to sea
	return best


## KA5 (26 Dec 2026): how far a ramp's top stands out from the water's edge behind it, metres (0 = it stands at it, or on a quay).
func ramp_out(at: Vector2, dir: Vector2) -> float:
	var most := float(harbour_cfg().slipway.out.most) + 1.0
	var d := 0.0
	if not quays().at(at - dir * 0.9, 0.3).is_empty():
		return 0.0
	while d < most:
		var p := at - dir * d
		if height_raw(p.x, p.y) > 0.0:
			return d if d > 0.3 else 0.0
		d += 0.25
	return 0.0


## KA5: where the top of a ramp stands that is put at `p` on the water's edge, dir = the way out: on a quay at its edge; else so far out that the flat part
## behind it ends about at the water's edge, or as much further as the way down to a lane or piazza right behind it needs. s = the ramp itself, if it stands.
func ramp_spot(p: Vector2, dir: Vector2, s := {}) -> Vector2:
	var O: Dictionary = harbour_cfg().slipway.out
	if not hill or land != "island" or not quays().at(p - dir * 0.9, 0.3).is_empty():
		return p
	var best := p
	var cost := INF
	var out := float(O.least)
	while out <= minf(float(O.most) + 0.01, cost):                # (nothing further out can be cheaper than what costs less than going there)
		var at := p + dir * out
		if not _ramp_room(at, dir, out, s):
			break
		if best == p:
			best = at                                                # (it joins nothing: this is far enough)
		if StoneRun.on("stone") or StoneRun.on("walk"):
			var way := ramp_join_at(at, dir, s, true)
			if float(way.get("flat", 0.0)) >= float(O.flat):
				var aside := absf((-dir).angle_to((way.end.at as Vector2) - at)) + absf((-dir).angle_to(way.end["in"]))
				if out + aside * float(O.straight) < cost:                 # (rather a little further out and straight than close in and bent)
					cost = out + aside * float(O.straight)
					best = at
		out += float(O.step)
	if best == p:                                              # hardly any room: as far as there is
		out = float(O.least) - float(O.step)
		while out > 0.2:
			if _ramp_room(p + dir * out, dir, out, s):
				return p + dir * out
			out -= float(O.step)
	return best


## KA5: is there water to float off into in front of a ramp whose top stands at `at`, `out` metres from the shore, and does nothing stand where it and its flat part go?
func _ramp_room(at: Vector2, dir: Vector2, out: float, s: Dictionary) -> bool:
	var S: Dictionary = harbour_cfg().slipway
	var d := 7.0
	while d <= float(S.out.sea):
		var q := at + dir * d
		if height(q.x, q.y) > -0.5:
			return false
		d += 1.0
	var side := dir.orthogonal() * float(S.join.half)
	var own := PackedVector2Array([at - dir * out - side, at - dir * out + side, at + dir * 7.0 + side, at + dir * 7.0 - side])
	for o in services:
		if o == s or (o.at as Vector2).distance_to(at) > float(o.get("far", 60.0)) + 20.0 or Towns.has_piazza(str(o.kind)):
			continue
		var shapes := []
		match str(o.kind):
			"dock", "pier":
				shapes = Piers.shapes(Piers.line_of(o, dock_length() - Piers.head()), 0.2)
			"breakwall":
				shapes = Breakwall.shapes(o.pts, 0.2)
			"quay":
				shapes = Quay.parts(o.poly) if o.has("poly") else []
			_:
				shapes = service_shapes(o)
		if shapes.any(func(q): return not Geometry2D.intersect_polygons(own, PackedVector2Array(q)).is_empty()):
			return false
	return true


## KA5: the ramps of an older save, whose top stands right at the water's edge, are moved out once, with everything that goes by where they stand
## (their boat and its berth, winch, rope, the ways on to them). Where there is no room, or on a quay, they stay.
func ramps_out() -> void:
	if not services.any(func(s): return str(s.kind) == "slipway" and not s.has("out")):
		return
	var moved := false
	var kept := Towns.ids().filter(func(t): return str(Towns.book(t).get("berths_for", "")) == moorings()._harbour_sig(t))
	for s in services:
		if str(s.kind) != "slipway" or s.has("out"):
			continue
		var dir: Vector2 = (s.get("dir", Vector2(1, 0)) as Vector2).normalized()
		var at: Vector2 = ramp_spot(s.at, dir, s) if ramp_out(s.at, dir) == 0.0 else s.at
		s["out"] = at.distance_to(s.at) if at != s.at else ramp_out(at, dir)
		if at != s.at:
			Ramps.moved("way", s.at, at)
			for tid in Towns.ids():                                    # (the boat that lives on it knows it by its place)
				var berths: Dictionary = Towns.book(tid).get("berths", {})
				for k in berths:
					if str(berths[k].get("how", "")) == "ramp" and str(berths[k].get("ramp", "")) == str(s.at):
						berths[k]["ramp"] = str(at)
			s.at = at
			moved = true
	if moved:
		for tid in kept:                                          # (every boat keeps its berth)
			Towns.book(tid)["berths_for"] = moorings()._harbour_sig(tid)
		_pier_sig = "-"
		_sync_pier_blocks()


## How long a dock is, shore to the end of its head (B1).
static func dock_length() -> float:
	PropKit.ready()                                           # D3: a loaded save with a pier on a quay asks before anything is drawn
	var D: Dictionary = harbour_cfg().dock
	var z := 0.0
	for c in D.chain:
		z += float(PropKit.pieces[c[0]].length_m)
	return z + float(PropKit.pieces[D.head[0]].get("length_m", 4.8))


func _draw_breakwall(root: Node3D, s: Dictionary) -> void:
	Breakwall.ready()
	root.position = Vector3.ZERO
	if StoneRun.on("stone") and (s.pts as Array).size() > 1:   # S4: in stone and boulders
		var line := PackedVector2Array(s.pts)
		var joined := [false, false]
		for o in services:
			if str(o.kind) == "breakwall" and o.has("pts") and o != s and not o.has("site"):   # (W1: s may be the part that stands of one still being built)
				for e in 2:
					var at: Vector2 = line[0] if e == 0 else line[line.size() - 1]
					if Breakwall.dist(o.pts, at) < float(Breakwall.cfg.width) * 0.6:
						joined[e] = true
		var others := services.filter(func(o): return str(o.kind) == "breakwall" and o.has("pts") and not o.has("site")).map(func(o): return o.pts)
		if s.has("whole"):
			others.append(s.pts)
			joined[1] = false
		var way := {}                                             # G5: its slope down to the land
		for e in breakwalls().all():
			if e[0] == s:
				way = e[1]
		var from_it := breakwalls().piers_on(s).map(func(o): return Piers.line_of(o, 0.0))   # BW1
		var key := hash([line, joined, others, StoneWall.style, way.get("line"), way.get("ys"), way.get("side"), s.get("side"), from_it.map(func(L): return [L.at, L.dir, L.len])])  # laid once, then copied (the copy shares the stones), until it or a wall near it changes
		if not walls_laid.has(key):
			for k in walls_laid.keys():                        # one that has gone or changed
				if not others.has(walls_laid[k][1]) or walls_laid[k][1] == s.pts:
					walls_laid[k][0].free()
					walls_laid.erase(k)
			var laid := Node3D.new()
			_hold_laid().add_child(laid)
			walls_laid[key] = [laid, s.pts]
			var side := float(s.side) if s.has("side") else float(way.side) if not way.is_empty() else wall_side(PackedVector2Array(s.get("whole", s.pts)))   # (W1: one still being built has its harbour on the side the whole one has)
			BreakwallStone.ready()
			BreakwallStone.draw(laid, line, float(Breakwall.cfg.width) * 0.5, float(Breakwall.cfg.above_water), func(p: Vector2) -> float: return height(p.x, p.y),
				side, joined, StoneWall.tint(Origins.colour(Origins.of_island(isle_name(line[0])))), _floor_mat(int(BreakwallStone.cfg.paving_level), true, str(BreakwallStone.cfg.paving), false, {"at": line[0]}), way, func(p: Vector2) -> bool: return not quays().at(p, 0.5).is_empty() or plots.lane_at(p) != 0, from_it)
		root.add_child((walls_laid[key][0] as Node3D).duplicate())
		return
	var mat := StandardMaterial3D.new()
	var c: Array = Breakwall.cfg.colour
	mat.albedo_color = Color(c[0], c[1], c[2])
	mat.roughness = 1.0
	var pts: Array = s.pts
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var len := a.distance_to(b)
		if len < 0.01:
			continue
		var low := 0.0
		for k in 5:
			var q := a.lerp(b, k / 4.0)
			low = minf(low, height(q.x, q.y))
		var top := float(Breakwall.cfg.above_water)
		var bot := low - 0.5
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(float(Breakwall.cfg.width), top - bot, len + float(Breakwall.cfg.width) * (1.0 if i < pts.size() - 2 else 0.0))
		mi.mesh = bm
		mi.material_override = mat
		mi.name = "PLACEHOLDER_Breakwall_%d" % i
		var m := (a + b) * 0.5
		mi.position = Vector3(m.x, (top + bot) * 0.5, m.y)
		mi.rotation.y = atan2((b - a).x, (b - a).y)
		root.add_child(mi)


static var _planks: Material
static func _plank_mat() -> Material:                         # (the pier's own planks)
	if _planks == null:
		var piece := Node3D.new()
		PropKit.add(piece, "dock_walk_2400", Vector3.ZERO, 0.0, "A")
		for mi: MeshInstance3D in piece.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				var had := mi.mesh.surface_get_material(i)
				if had is StandardMaterial3D and (_planks == null or "plank" in had.resource_name.to_lower()):
					_planks = had
		piece.free()
	return _planks


## A board with the grain of the pier's planks along its length (its x), each cut from another part of the picture. (0.5 of the picture a metre along, 2 across: as the planks of the kit.)
static func _board(mb: MeshBuilder, at: Vector3, size: Vector3, b: Basis, no: float) -> void:
	var h := size * 0.5
	var o := Vector2(fposmod(sin(no * 12.9) * 43.7, 1.0), fposmod(sin(no * 7.3) * 91.1, 1.0))
	for e: Array in [[b.y, b.z, h.y, h.z], [-b.y, b.z, h.y, h.z], [b.z, b.y, h.z, h.y], [-b.z, b.y, h.z, h.y], [b.x, b.y, h.x, h.y], [-b.x, b.y, h.x, h.y]]:
		var along: Vector3 = b.x * h.x if (e[0] as Vector3).abs() != b.x.abs() else b.z * h.z
		var c: Vector3 = at + (e[0] as Vector3) * float(e[2])
		var w: Vector3 = (e[1] as Vector3) * float(e[3])
		var u := along.length()
		var v := w.length() * 4.0
		mb.quad("wood", c - along - w, c + along - w, c + along + w, c - along + w, e[0], Color.WHITE, [o, o + Vector2(u, 0), o + Vector2(u, v), o + Vector2(0, v)])


## BW1: the boards between a breakwall's top and the planks of a pier that starts from it: flat until all of the pier is off the wall, then sloping down.
func _gangway(root: Node3D, lip: float, deck: float) -> void:
	Breakwall.ready()
	var C: Dictionary = Breakwall.cfg.piers
	var top := float(Breakwall.cfg.above_water)
	var half := float(Piers.cfg.walk_width) * 0.5 - 0.12
	var long := float(C.gangway)
	var mb := MeshBuilder.new()
	var n := ceili((lip + long) / 0.2)
	for i in n:                                                 # one board after the other, across
		var z := (lip + long) * (i + 0.5) / n
		var y := lerpf(top, deck, clampf((z - lip) / long, 0.0, 1.0)) + 0.035
		var tilt := atan((top - deck) / long) if z > lip else 0.0
		_board(mb, Vector3(0, y - 0.03, z), Vector3(half * 2.0 - 0.06 * (i % 3), 0.06, (lip + long) / n - 0.015), Basis(Vector3.RIGHT, tilt), i + root.position.x)
	for x: float in [-half + 0.25, half - 0.25]:                # what they are nailed to
		var a := Vector3(x, top - 0.09, lip)
		var b := Vector3(x, deck - 0.02, lip + long)
		_board(mb, (a + b) * 0.5, Vector3(a.distance_to(b), 0.16, 0.12), Basis(Vector3.RIGHT, atan((top - deck) / long)) * Basis(Vector3.UP, PI * 0.5), x)
	var mi := MeshInstance3D.new()
	mi.name = "Gangway"
	mi.mesh = mb.commit({"wood": _plank_mat()})
	root.add_child(mi)


func _draw_harbour(root: Node3D, s: Dictionary) -> void:
	PropKit.ready()
	var H := harbour_cfg()
	var dir: Vector2 = s.get("dir", Vector2(1, 0))
	var deck := float(H.deck_above_water)
	root.position = Vector3(s.at.x, 0.0, s.at.y)
	root.rotation.y = atan2(dir.x, dir.y)                     # the pieces run out along their own +Z
	var what := str(Households.cfg.services[s.kind].harbour)
	var shafts := func(origin: Vector3, piles: Array) -> void:
		for p in piles:
			var top := origin + Vector3(p[0], p[1], p[2])
			var w: Vector3 = root.transform * top
			var bed := maxf(height(w.x, w.z), float(H.bed_floor))
			var sh := PropKit.add(root, "dock_pile_shaft", top, 0.0)
			if sh:
				sh.scale = Vector3(1.0, maxf(0.1, top.y - bed), 1.0)
				if bed < -0.05:
					sh.add_to_group("sea_pile")                 # the foam round pier legs (scripts/sea_wash.gd)
	if what == "boatyard":                                    # Z2/Z3: the placeholder models, the ramp and rails by code
		var SB: Dictionary = Households.cfg.services[s.kind]
		var lv := 2 if flag("--boatyard2") else int(s.get("level", 1))
		for pr in SB.props:
			var lp := Vector3(float(pr.at[0]), 0.0, float(pr.at[2]))
			var w: Vector3 = root.transform * lp
			lp.y = maxf(height(w.x, w.z), 0.2)
			var v := str(pr.get("variant", ""))
			if pr.has("variant_by_level"):
				v = str(pr.variant_by_level[clampi(lv - 1, 0, (pr.variant_by_level as Array).size() - 1)])
			PropKit.add(root, str(pr.prop), lp, float(pr.get("yaw", 0)), v)
		_draw_slip(root, s, SB.slip)
		return
	var joined := func(zc: float) -> bool:                    # plan H1: does a pier leave this 2.4 m of walkway? Then no rail there
		var w: Vector3 = root.transform * Vector3(0, 0, zc)
		for o in services:
			if str(o.kind) == "pier" and o != s and (o.at as Vector2).distance_to(Vector2(w.x, w.z)) < 1.6:
				return true
		return false
	var lone := true                                          # KA3: is there no paving behind its first plank that can be carried on to it?
	if what in ["pier", "dock"] and hill and not s.has("site") and StoneRun.on("stone"):
		var met: RefCounted = meets()
		var me: int = met.number(s.at)
		if me >= 0 and float(met.surf[me].land) > 0.0:
			lone = false
			var node := Node3D.new()
			node.name = "PierLanding"
			node.transform = root.transform.affine_inverse()
			root.add_child(node)
			preload("res://scripts/meet_stone.gd").landing(node, met, me, func(p: Vector2) -> float: return height(p.x, p.y), StoneWall.tint(Origins.colour(Origins.of_island(isle_name(s.at)))),
				_floor_mat(int(Quay.cfg.look.paving_level), true, str(LaneStone.cfg.paving), false, {"at": s.at}))
	if what == "pier":                                        # plan H1: a drawn pier: walkway pieces along its line, then the head
		Piers.ready()
		if s.has("laid"):                                       # W1: the part that stands of one still being built: pile by pile, plank by plank
			if str(s.get("from", "shore")) == "shore" and quays().at(s.at, 0.8).is_empty():
				PropKit.add(root, "dock_abutment", Vector3(0, deck, 0), 0.0)
			for e in HarbourSiteView.laying(s).slice(0, int(s.laid)):
				var at_z := Vector3(0, deck, Piers.unit() * int(e[0]))
				var last := int(e[0]) == int(s.get("n", 1))
				var vb: String = ["A", "B", "C"][(int(e[0]) + int(absf(s.at.x) * 3.0)) % 3]
				if str(e[1]) == "piles":
					shafts.call(at_z, PropKit.pieces[H.dock.head[0]].get("piles", []) if last else PropKit.pieces.dock_walk_2400.variants[vb].get("piles", []))
				elif last:
					PropKit.add(root, H.dock.head[0], at_z, 0.0, H.dock.head[1])
				else:
					PropKit.add(root, "dock_walk_2400", at_z, 0.0, vb)
			return
		if s.has("lip"):                                        # BW1: from a breakwall's top down to its planks
			_gangway(root, float(s.lip), deck)
		var zp := 0.0
		if lone and str(s.get("from", "shore")) == "shore" and quays().at(s.at, 0.8).is_empty():   # (a quay's own edge carries it)
			PropKit.add(root, "dock_abutment", Vector3(0, deck, 0), 0.0)
		var kp := 0
		var first := true
		for c in Piers.chain(int(s.get("n", 1))):
			var id := "dock_walk_4800" if int(c) == 2 else "dock_walk_2400"
			var v: String = ["A", "B", "C"][(kp + int(absf(s.at.x) * 3.0) + int(absf(s.at.y) * 5.0)) % 3]
			PropKit.add(root, id, Vector3(0, deck, zp), 0.0, v)
			shafts.call(Vector3(0, deck, zp), PropKit.pieces[id].variants[v].get("piles", []))
			if bool(Piers.cfg.rails):
				for j in int(c):
					if zp + 2.4 * j < float(s.get("lip", -9.0)) + float(Breakwall.cfg.get("piers", {}).get("gangway", 0.0)) - 0.2:   # (BW1: no rail beside those)
						continue
					if not joined.call(zp + 2.4 * j + 1.2):
						PropKit.add(root, "dock_rail_2400", Vector3(0, deck, zp + 2.4 * j), 0.0, "Start" if first else "Run").add_to_group(&"dock_rail")   # (T3-hoist)
						first = false
					else:
						first = true
			zp += 2.4 * int(c)
			kp += 1
		PropKit.add(root, H.dock.head[0], Vector3(0, deck, zp), 0.0, H.dock.head[1])
		shafts.call(Vector3(0, deck, zp), PropKit.pieces[H.dock.head[0]].get("piles", []))
		return
	if what == "dock":
		var z := 0.0
		if lone:
			PropKit.add(root, "dock_abutment", Vector3(0, deck, 0), 0.0)
		var k := 0
		for c in H.dock.chain:
			var info: Dictionary = PropKit.pieces[c[0]]
			PropKit.add(root, c[0], Vector3(0, deck, z), 0.0, c[1])
			shafts.call(Vector3(0, deck, z), info.variants[c[1]].get("piles", []))
			if bool(H.dock.rails):
				var steps := int(round(float(info.length_m) / 2.4))
				for j in steps:
					if joined.call(z + 2.4 * j + 1.2):
						continue
					PropKit.add(root, "dock_rail_2400", Vector3(0, deck, z + 2.4 * j), 0.0, "Start" if k == 0 and j == 0 else "Run").add_to_group(&"dock_rail")
			if (H.dock.lamp_at as Array).has(float(k)) or (H.dock.lamp_at as Array).has(k):
				PropKit.add(root, "dock_lamp", Vector3(0, deck, z + 1.2), 0.0)
			z += float(info.length_m)
			k += 1
		PropKit.add(root, H.dock.head[0], Vector3(0, deck, z), 0.0, H.dock.head[1])
		shafts.call(Vector3(0, deck, z), PropKit.pieces[H.dock.head[0]].get("piles", []))
	elif what == "slipway":
		var fresh := BoatRamp.on() and StoneRun.on("stone") and hill      # Y6: its own stones, laid with the paving behind it (_lay_ramp)
		var slip: Node3D = PropKit.add(root, "slipway", Vector3(0, deck, 0), 0.0) if not fresh else null
		if StoneRun.on("stone") and slip:            # (R1: its stones as warm as the paving it joins, so wet stone shows dark)
			_warm_setts(slip)
		if BeachHaul.on():                                        # P2: a hand winch in the place of the capstan
			RampWinch.add(root, slip, deck, s.at)
		if StoneRun.on("stone") and hill:   # W2
			_ramp_new(root, s, deck)
		else:
			_ramp_stone(root, deck)
		if land == "island" and hill:                             # R1: the sea washes up it
			var SI: Dictionary = PropKit.pieces.get("slipway", {})
			RampWash.add(root, deck - (0.03 if fresh else 0.0), tan(deg_to_rad(float(SI.get("slope_deg", 16.7)))), float(SI.get("length_m", 7.0)), calm_at((s.at as Vector2) + dir.normalized() * 7.0))
		if fresh:                                                 # Y6: a bollard at each side of the landing and a coil of rope
			BoatRamp.landing(root, deck, s.at)
	elif what == "dockhouse":
		PropKit.add(root, "dockhouse", Vector3(0, 0, 0), 180.0, "Level%d" % clampi(int(s.get("level", 1)), 1, 5))


func _warm_setts(slip: Node3D) -> void:
	for mi in slip.find_children("*", "MeshInstance3D", true, false) + ([slip] if slip is MeshInstance3D else []):
		for i in (mi as MeshInstance3D).mesh.get_surface_count():
			var m := (mi as MeshInstance3D).mesh.surface_get_material(i) as StandardMaterial3D
			if m == null or not m.resource_name.begins_with("Setts"):
				continue
			if _setts_mat == null:
				_setts_mat = m.duplicate()
				var c: Array = harbour_cfg().slipway.setts
				_setts_mat.albedo_color = Color(c[0], c[1], c[2])
			(mi as MeshInstance3D).set_surface_override_material(i, _setts_mat)


## W2: the paved run behind a ramp's top: to what it joins, or a plain landing back to where the ground meets it (steps down
## if it does not): {"line", "ys", "steps", "steps_from", "long", "end" or none}.
func _ramp_run(s: Dictionary) -> Dictionary:
	if not _runs.has(s.at):
		_runs[s.at] = _ramp_run_new(s)
	return _runs[s.at]


func _ramp_run_new(s: Dictionary) -> Dictionary:
	var j: Dictionary = ramp_joins().get(s.at, {})
	if not j.is_empty():
		return j
	var C := RampJoin.cfg()
	var SL: Dictionary = harbour_cfg().slipway
	var deck := float(harbour_cfg().deck_above_water) - 0.05
	var d: Vector2 = s.dir
	var side := d.orthogonal() * float(C.half)
	var back := 0.0
	var met := false
	var on_quay := quays().at((s.at as Vector2) - d * 0.9, 0.3)
	if not on_quay.is_empty():                                # Q1: the quay is its landing: just up to the paving
		var run := quays().run_at(s.at)                          # (D3: where the edge bulges, as far in as its sides need)
		back = maxf(0.25, Quay.away(on_quay.poly, s.at) + 0.2) + (float(Quay.beside(run[0], run[1], float(C.half) * 2.0)[3]) if not run.is_empty() else 0.0)
		met = true
		if BoatRamp.on():                                         # Y6: where the edge runs aslant behind the ramp the paving goes back until it meets the quay on both sides, or a hole is left there
			var far := back
			while far < back + 2.6:
				if [1.0, -1.0].all(func(q: float) -> bool: return Geometry2D.is_point_in_polygon((s.at as Vector2) - d * far + side * 0.96 * q, on_quay.poly)):
					back = far
					break
				far += 0.2
	var stands_out := ramp_out(s.at, d)                        # KA5
	var most := stands_out + float(SL.out.land) if land == "island" else float(SL.landing_max)
	while not met and back < most:
		var low := INF
		for q: float in [-1.0, 0.0, 1.0]:
			var p: Vector2 = (s.at as Vector2) - d * (back + 0.5) + side * q
			low = minf(low, height_raw(p.x, p.y))
		if low >= deck - 0.1:
			met = true
			break
		if back + 0.5 > stands_out and [-0.9, 0.0, 0.9].any(func(q: float) -> bool: return plots.lane_at((s.at as Vector2) - d * (back + 0.5) + side * q) != 0):   # KA5: never over a road
			break
		back += 0.5
	back = maxf(back, 0.25 if not on_quay.is_empty() else 1.0)
	var steps := 0
	var y1 := deck
	if not met:
		var p: Vector2 = (s.at as Vector2) - d * back
		while steps < 12:                                          # KA5: down until the ground is met, which may rise towards it
			var q := p - d * float(C.step_tread) * (steps + 0.5)
			if deck - (steps + 0.5) * float(C.step_rise) <= height_raw(q.x, q.y):
				break
			steps += 1
		y1 = deck - steps * float(C.step_rise)
	var a: Vector2 = (s.at as Vector2) + d * float(C.start)
	var flat := back + float(C.start)
	var long := flat + steps * float(C.step_tread)
	var line := RampJoin.even(PackedVector2Array([a, a - d * long]), 0.3)
	var ys := PackedFloat32Array()
	for i in line.size():
		ys.append(deck if line[i].distance_to(a) <= flat else lerpf(deck, y1, (line[i].distance_to(a) - flat) / maxf(0.01, long - flat)))
	var out := {"kind": "ground", "line": line, "ys": ys, "steps": steps, "steps_from": flat, "steps_to": long, "long": long, "y0": deck, "y2": y1}
	if steps < 2 and on_quay.is_empty() and _lip_open(out, height_raw):      # K5: at open ground the paving comes down to it (or up) over its last metre and a half, in place of a single step
		var L := RampLip.cfg()
		var g := 0.0
		for q: float in [-0.6, 0.0, 0.6]:
			var p := line[-1] + side * q - d * 0.1
			g += height_raw(p.x, p.y) / 3.0
		var to := clampf(g - 0.04, deck - float(L.fall[0]), deck + float(L.fall[1]))
		var dip := minf(float(L.dip), back * 0.8)
		var gone := 0.0
		for i in line.size():
			gone = line[i].distance_to(line[-1])
			ys[i] = lerpf(deck, to, smoothstep(dip, 0.0, gone))
		out.merge({"ys": ys, "steps": 0, "steps_from": long, "y2": deck, "lip": true}, true)
	return out


func _ramp_new(root: Node3D, s: Dictionary, deck: float) -> void:
	ramp_joins()                                               # (empties the runs if something about them changed)
	var r := _ramp_run(s)
	var near := []
	for i in range(0, (r.line as PackedVector2Array).size(), 3):
		near.append(snappedf(height_raw(r.line[i].x, r.line[i].y), 0.02))
	var lip := bool(r.get("lip", false)) and _lip_open(r, func(x: float, z: float) -> float: return _ground_drawn(Vector2(x, z)))      # K5 (at a cliff the rock that is drawn can lie far off the ground of the rules)
	var key := hash([r, s.dir, near, StoneWall.style, BoatRamp.on(), lip])
	if ramps_laid.has(s.at) and ramps_laid[s.at][0] != key:
		ramps_laid[s.at][1].free()
		ramps_laid.erase(s.at)
	if not ramps_laid.has(s.at):
		var node := Node3D.new()
		_hold_laid().add_child(node)
		ramps_laid[s.at] = [key, node]
		_lay_ramp(node, s, r, deck, lip)
	var copy: Node3D = (ramps_laid[s.at][1] as Node3D).duplicate()
	copy.name = "RampStone"
	root.add_child(copy)
	copy.transform = root.transform.affine_inverse()            # (it is laid in the map's own metres)
	root.set_meta("landing_back", float(r.long))
	root.set_meta("landing_met", str(r.kind) != "ground" or int(r.steps) == 0)


## K5 (26 Dec 2026): does this ramp's own way (r, as _ramp_run gives it) end at open ground, at about its own height? Then its end is worn and the ground creeps over it
## (scripts/ramp_lip.gd). ground = the height of the ground.
func _lip_open(r: Dictionary, ground: Callable) -> bool:
	if str(r.kind) != "ground" or land != "island" or not BoatRamp.on() or not StoneRun.on("softfoot"):
		return false
	var line: PackedVector2Array = r.line
	var t := (line[-1] - line[-2]).normalized()
	var o := t.orthogonal() * RampJoin.half_of(r)
	var earth := 0
	for u: float in [-0.9, -0.45, 0.0, 0.45, 0.9]:
		var p := line[-1] + t * 0.4 + o * u
		if not _lip_free(p):
			return false
		earth += 1 if absf(float(ground.call(p.x, p.y)) - float(r.ys[-1])) < 0.5 else 0
	return earth >= 4


## K5: is there nothing but ground at this spot: no lane, piazza, quay or building works?
func _lip_free(p: Vector2) -> bool:
	return plots.lane_at(p) == 0 and not _on_pad(p) and not cut_at(p) and quays().at(p, 0.1).is_empty()


## N11 (28 Dec 2026): a boat ramp that is still being built, under `whole` (which stands at the map's own middle): all it will be, each stone with its turn, and
## the fill between its walls. Its winch, bollards and the sea washing up it come last; nothing uses them yet (the ramp has a "site").
func draw_ramp_works(whole: Node3D, s: Dictionary) -> RampLaying:
	var deck := float(harbour_cfg().deck_above_water)
	var r: Dictionary = ramps().boat_way(s.at, ramp_join_at(s.at, s.dir))      # (as it will be: ramp_joins() leaves out what is not finished)
	if r.is_empty():
		r = _ramp_run(s)
	var lip := bool(r.get("lip", false)) and _lip_open(r, func(x: float, z: float) -> float: return _ground_drawn(Vector2(x, z)))
	var lay := RampLaying.new(s, r, deck, height_raw_at)
	_lay_ramp(whole, s, r, deck, lip, lay)
	lay.fill(whole, height_raw_at)
	var d := (s.dir as Vector2).normalized()
	var top := Node3D.new()
	whole.add_child(top)
	top.transform = Transform3D(Basis(Vector3.UP, atan2(d.x, d.y)), Vector3(s.at.x, 0.0, s.at.y))
	if land == "island":
		RampWash.add(top, deck - 0.03, lay.slope, lay.length, calm_at((s.at as Vector2) + d * 7.0))
		for c in top.get_children():
			QuayLaying.at_turn(c, lay.part("wash", 0.5))
	var n := top.get_child_count()
	BoatRamp.landing(top, deck, s.at)
	for i in range(n, top.get_child_count()):
		QuayLaying.at_turn(top.get_child(i), lay.part("things", float(i - n) / 3.0))
	if BeachHaul.on():
		n = top.get_child_count()
		RampWinch.add(top, null, deck, s.at)
		QuayLaying.at_turn(top.get_child(n), lay.part("winch", 0.5))
	return lay


static func height_raw_at(p: Vector2) -> float:
	return height_raw(p.x, p.y)


## works (N11): it is still being built: every stone is given its turn.
func _lay_ramp(node: Node3D, s: Dictionary, r: Dictionary, deck: float, open_end := false, works: RampLaying = null) -> void:
	LaneStone.ready()
	BreakwallStone.ready()
	var C := RampJoin.cfg()
	var hw := RampJoin.half_of(r)
	var line: PackedVector2Array = r.line
	var ys: PackedFloat32Array = r.ys
	var n := line.size()
	var isle := isle_name(s.at)
	var tint := StoneWall.tint(Origins.colour(Origins.of_island(isle)))
	var ground := func(p: Vector2) -> float: return height_raw(p.x, p.y)
	var poly: PackedVector2Array = s.get("poly", PackedVector2Array())   # D3: a quay's way: steps may stand on its paving, and what lies level on that is not laid again
	var paved := func(p: Vector2) -> bool: return not poly.is_empty() and Geometry2D.is_point_in_polygon(p, poly)
	var sw := StoneWall.new(hash([(s.at as Vector2).snapped(Vector2(0.01, 0.01)), "ramp"]))
	sw.datum = _rows_from(s.at)
	sw.few = int(LaneStone.cfg.few)
	sw.wet_y = float(BreakwallStone.cfg.wet)
	sw.wet_dark = float(BreakwallStone.cfg.wet_dark)
	sw.lay = works
	var foot := LaneStone.Foot.new(ground)
	var mb := MeshBuilder.new()
	var pave := func(a: Vector2, na: Vector2, ya: float, b: Vector2, nb: Vector2, yb: float, up: Vector3) -> void:      # a stretch of paving from a to b, as wide as na and nb to each side
		var parts := 1 if works == null else maxi(1, roundi(na.length() / 0.35))      # (N11: in pieces that are laid one by one)
		for k in parts:
			var u0 := float(k) / parts * 2.0 - 1.0
			var u1 := float(k + 1) / parts * 2.0 - 1.0
			if works != null:
				mb.num = works.key(_v3((a + b) * 0.5 + (na + nb) * 0.25 * (u0 + u1), ya), QuayLaying.PAVING)
			mb.quad("cobble", _v3(a + na * u0, ya + 0.05), _v3(a + na * u1, ya + 0.05), _v3(b + nb * u1, yb + 0.05), _v3(b + nb * u0, yb + 0.05), up)
	var nrm := PackedVector2Array()
	var cum := PackedFloat32Array([0.0])
	for i in n:
		nrm.append((line[mini(i + 1, n - 1)] - line[maxi(i - 1, 0)]).normalized().orthogonal())
		if i > 0:
			cum.append(cum[i - 1] + line[i].distance_to(line[i - 1]))
	var at_s := func(d: float) -> Array:                       # [place, sideways] at so many metres along
		var i := clampi(cum.bsearch(d), 1, n - 1)
		var u := clampf((d - cum[i - 1]) / maxf(0.001, cum[i] - cum[i - 1]), 0.0, 1.0)
		return [line[i - 1].lerp(line[i], u), nrm[i - 1].lerp(nrm[i], u).normalized()]
	var steps := int(r.steps)
	var from := float(r.steps_from)
	var y0 := float(r.y0)
	var to := float(r.steps_to)
	var y2 := float(r.y2)
	var fresh: bool = BoatRamp.on() and land == "island" and (s.dir as Vector2) != Vector2.ZERO     # Y6 (no direction: this is a quay's own way to the lane, not a boat ramp)
	var start := float(C.start)
	var strips := []
	if fresh:
		BoatRamp.ready()
		sw.weed = BoatRamp._col(BoatRamp.cfg.wet.weed_col)
	var end := line[n - 1]                                     # K5: the end at open ground: from the point `worn` on its paving is laid by RampLip
	var on_way := (end - line[n - 2]).normalized()
	var worn := n
	var stops := [0.0, 0.0]                                    # (how far before the end the edging stones stop, on the side its normals point away from, and to)
	var on_it := RampLip.stands(s.at, s.dir) if open_end else []
	if open_end:
		worn = n - 2
		while worn > 0 and cum[worn - 1] > start - 0.01 and cum[n - 1] - cum[worn] < float(RampLip.cfg().back):
			worn -= 1
		for k in 2:
			var free := INF                                            # (they stay beside the winch and the coil)
			for q: Array in on_it:
				if ((q[0] as Vector2) - end).dot(on_way.orthogonal() * (k * 2.0 - 1.0)) > hw * 0.6:
					free = minf(free, (end - (q[0] as Vector2)).dot(on_way) - float(q[1]))
			stops[k] = minf(RampLip.kerb_stops(s.at, k, end + on_way.orthogonal() * hw * (k * 2.0 - 1.0), on_way, ys[n - 1] + 0.05, _ground_drawn), minf(free, cum[n - 1] - cum[worn] - 0.1))
			if float(stops[k]) < 0.25:
				stops[k] = 0.0
		if cum[worn] < start - 0.01:
			worn = n
			stops = [0.0, 0.0]
		else:
			RampLip.paving(mb, "lip", s.at, end, on_way, hw, cum[n - 1] - cum[worn], func(d2: float) -> float:
				var at2 := clampf(cum[n - 1] + d2, cum[worn], cum[n - 1])
				var i := clampi(cum.bsearch(at2), 1, n - 1)
				return lerpf(ys[i - 1], ys[i], clampf((at2 - cum[i - 1]) / maxf(0.001, cum[i] - cum[i - 1]), 0.0, 1.0)) + 0.05, stops, _ground_drawn, deck, on_it, works)
	for i in n - 1:                                            # the cobbled top, before and after the steps
		if steps > 0 and cum[i] > from - 0.01 and cum[i + 1] < to + 0.01:
			continue
		if i >= worn:
			continue
		var a := line[i]
		var b := line[i + 1]
		var na := nrm[i] * hw
		var nb := nrm[i + 1] * hw
		var ya := ys[i]
		var yb := ys[i + 1]
		if steps > 0 and cum[i] < from - 0.01 and cum[i + 1] > from:
			var e: Array = at_s.call(from)
			b = e[0]
			nb = e[1] * hw
			yb = y0
		elif steps > 0 and cum[i] >= from - 0.01:
			var e: Array = at_s.call(to)
			a = e[0]
			na = e[1] * hw
			ya = y2
		if fresh and cum[i] < start - 0.01:                       # Y6: the slope begins at the ramp's own top: beside it the landing stands out over the water as before
			if cum[i + 1] > start + 0.01:
				var e: Array = at_s.call(start)
				b = e[0]
				nb = e[1] * hw
				yb = y0
				for sd: float in [-1.0, 1.0]:
					strips.append([a, b, na * sd, nb * sd, ya, yb])
				a = b
				na = nb
				ya = yb
				b = line[i + 1]
				nb = nrm[i + 1] * hw
				yb = ys[i + 1]
			else:
				for sd: float in [-1.0, 1.0]:
					strips.append([a, b, na * sd, nb * sd, ya, yb])
				continue
		if maxf(ya, yb) < deck + 0.012 and paved.call(a - na) and paved.call(a + na) and paved.call(b - nb) and paved.call(b + nb):
			continue
		var along := Vector3(b.x - a.x, yb - ya, b.y - a.y)
		var up := Vector3(na.x, 0, na.y).cross(along).normalized()
		pave.call(a, na, ya, b, nb, yb, up if up.y > 0.0 else -up)
	for q: Array in strips:                                      # (Y6)
		var u := (float(BoatRamp.cfg.kerb.out) - 0.05) / hw
		if works != null:
			mb.num = works.key(_v3((q[0] + q[1]) * 0.5 + q[2], q[4]), QuayLaying.PAVING)
		mb.quad("cobble", _v3(q[0] + q[2] * u, q[4] + 0.05), _v3(q[0] + q[2], q[4] + 0.05), _v3(q[1] + q[3], q[5] + 0.05), _v3(q[1] + q[3] * u, q[5] + 0.05), Vector3.UP)
	var St: Dictionary = LaneStone.cfg.stairs
	sw.what = QuayLaying.PAVING                                # (N11)
	if steps > 0:
		var tread := (to - from) / steps
		var rise := (y2 - y0) / steps
		for k in steps:
			var e0: Array = at_s.call(from + k * tread)
			var e1: Array = at_s.call(from + (k + 1) * tread)
			sw.step(e0[0], e0[1], e1[0], e1[1], hw, y0 + (k + 0.5) * rise + 0.05, rise, tint, St, k)
		var lip: Array = at_s.call(from if rise < 0.0 else to)   # the edge of the paving above the top step
		var t := (line[n - 1] - line[n - 2]).normalized() * (1.0 if rise < 0.0 else -1.0)
		sw.row(lip[0] - lip[1] * hw, lip[0] + lip[1] * hw, maxf(y0, y2) + 0.055, t, tint, float(St.lip_depth), absf(rise) * 0.5 + 0.12, St.length, [St.uneven_edge, St.uneven_top], 77)
	if r.has("was"):                                           # R1: the player had its steps away: cross-ribs for hooves and wheels
		var cs := RampStone.ribs(0.0 if r.has("slope") else float(C.start) + 0.4, cum[n - 1], func(d2: float) -> Array:
			var c: Array = at_s.call(d2)
			var i := clampi(cum.bsearch(d2), 1, n - 1)
			return c + [lerpf(ys[i - 1], ys[i], clampf((d2 - cum[i - 1]) / maxf(0.001, cum[i] - cum[i - 1]), 0.0, 1.0)) + 0.05])
		for k in cs.size() - 1:
			RampStone.rib(sw, cs[k], hw - 0.3, tint, 300 + k)
	sw.what = QuayLaying.WALL
	for sd: float in [1.0, -1.0]:                              # both sides, from over the ramp's top to the end
		var E := {"pts": PackedVector2Array(), "top": PackedFloat32Array(), "bot": PackedFloat32Array(), "kind": PackedInt32Array(), "face": 1.0}
		var on := PackedByteArray()                                # (which of its points stand on the quay's paving)
		for i in n:
			var p := line[i] + nrm[i] * hw * sd
			on.append(1 if paved.call(p) else 0)
			var g := minf(height_raw(p.x, p.y), minf(height_raw(p.x + nrm[i].x * sd * 0.4, p.y + nrm[i].y * sd * 0.4), ys[i]))
			if on[i] == 1:
				g = deck
			E.pts.append(p)
			E.top.append((ys[i] if on_it.is_empty() else lerpf(ys[i], deck - 0.05, RampLip.level(p, on_it))) + 0.05 + (absf(y2 - y0) / maxi(1, steps) * 0.5 if steps > 0 and cum[i] > from - 0.05 and cum[i] < to + 0.05 else 0.0))
			E.bot.append(g - 0.4)
			if i < n - 1:
				E.kind.append(2 if ys[i] + 0.05 - g > float(LaneStone.cfg.wall_from) or ys[i + 1] - g > 0.3 else 1)
		var k0 := 1 if sd > 0.0 else 0                             # K5: at a worn end they stop a little before it
		if worn < n and float(stops[k0]) > 0.0:
			var last := cum[n - 1] - float(stops[k0])
			while E.pts.size() > 2 and cum[E.pts.size() - 2] > last - 0.12:
				for list in ["pts", "top", "bot", "kind"]:
					E[list].resize(E[list].size() - 1)
			var w: int = E.pts.size() - 1
			var u := clampf((last - cum[w - 1]) / maxf(0.001, cum[w] - cum[w - 1]), 0.0, 1.0)
			E.pts[w] = (E.pts[w - 1] as Vector2).lerp(E.pts[w], u)
			E.top[w] -= 0.03
		var t3 := line[1] - line[0]
		E.face = 1.0 if Vector2(t3.y, -t3.x).dot(nrm[0] * sd) > 0.0 else -1.0
		_lane_runs(E, 0)
		var i := 0
		var m: int = E.pts.size()                                  # (K5: = n but at a worn end)
		while i < m - 2 and on[i + 1] == 1 and ys[i + 1] < deck + 0.012:
			i += 1
		while i < m - 1:
			var j := i
			while j < m - 1 and E.kind[j] == E.kind[i] and on[j] == on[i]:
				j += 1
			lane_stone._run(sw, foot if on[i] == 0 else LaneStone.Foot.new(ground), E, i, j, E.kind[i], tint)
			i = j
	# the ramp's own body: upright stone sides and foot under the slab, a plain sheet below the stones
	var d: Vector2 = s.dir
	var SL: Dictionary = harbour_cfg().slipway
	var info: Dictionary = PropKit.pieces.get("slipway", {})
	var length := float(info.get("length_m", 7.0))
	var slope := tan(deg_to_rad(float(info.get("slope_deg", 16.7))))
	var bw := float(SL.solid_half)
	var out: Vector2 = d.orthogonal()
	var under := tint * 0.4
	under.a = 1.0
	var core := StandardMaterial3D.new()
	core.vertex_color_use_as_albedo = true
	core.vertex_color_is_srgb = true
	core.cull_mode = BaseMaterial3D.CULL_DISABLED
	core.roughness = 1.0
	var low := -float(BreakwallStone.cfg.stone_down)
	var top_at := func(z: float) -> float: return deck - z * slope - 0.03
	for sd: float in [1.0, -1.0]:
		var L := PackedVector2Array()
		var tp := PackedFloat32Array()
		var bt := PackedFloat32Array()
		for k in 15:
			var z := lerpf(0.2, length, k / 14.0)
			var p: Vector2 = (s.at as Vector2) + d * z + out * bw * sd
			L.append(p)
			tp.append(top_at.call(z))
			bt.append(minf(tp[k] - 0.1, maxf(height_raw(p.x, p.y) - 0.35, low)))
			if k > 0:
				var q := L[k - 1]
				var g0 := minf(height_raw(q.x, q.y), height_raw(p.x, p.y)) - 0.5
				var o := -out * sd * 0.12
				if works != null:
					mb.num = works.part("kerbs", 1.0 - z / length, 0.01)      # (N11: with the stone that covers its edge)
				mb.quad("core", _v3(q + o, g0), _v3(p + o, g0), _v3(p + o, tp[k] - 0.05), _v3(q + o, tp[k - 1] - 0.05), Vector3(out.x * sd, 0, out.y * sd), under)
		sw.wall(L, bt, tp, (1.0 if Vector2(d.y, -d.x).dot(out * sd) > 0.0 else -1.0), tint, false, 0.0, Callable(), 0.4)
		# the landing's front beside the slab
		var f0: Vector2 = line[0] + out * hw * sd
		var f1: Vector2 = line[0] + out * (bw - 0.1 if not fresh else float(BoatRamp.cfg.kerb.out) - 0.06) * sd
		var fb := maxf(minf(height_raw(f0.x, f0.y), height_raw(f1.x, f1.y)) - 0.4, low)
		var ft := f1 - f0
		sw.wall(PackedVector2Array([f0, f1]), PackedFloat32Array([fb, fb]), PackedFloat32Array([ys[0] + 0.05, ys[0] + 0.05]), 1.0 if Vector2(ft.y, -ft.x).dot(d) > 0.0 else -1.0, tint, true, float(LaneStone.cfg.cap_depth), Callable(), 0.2)
	var e0: Vector2 = (s.at as Vector2) + d * length - out * bw
	var e1: Vector2 = (s.at as Vector2) + d * length + out * bw
	var eg := minf(height_raw(e0.x, e0.y), height_raw(e1.x, e1.y)) - 0.5
	if works != null:
		mb.num = works.key(_v3((e0 + e1) * 0.5, top_at.call(length)), QuayLaying.WALL)
	mb.quad("core", _v3(e0, eg), _v3(e1, eg), _v3(e1, top_at.call(length) - 0.02), _v3(e0, top_at.call(length) - 0.02), Vector3(d.x, 0, d.y), under)
	var mi := MeshInstance3D.new()
	mi.name = "Paving"
	var of := {"cobble": _floor_mat(int(LaneStone.cfg.paving_levels[3]), true, str(LaneStone.cfg.paving), false, {"at": s.at}), "core": core, "lip": _lane_floor(int(LaneStone.cfg.paving_levels[3]), {"at": s.at})}
	if works != null:
		for k in of:
			of[k] = works.material(of[k])
	mi.mesh = mb.commit(of)
	node.add_child(mi)
	if open_end:                                                # K5: single stones, weeds and grass before the end
		var single := RampLip.stones(foot, s.at, end, on_way, hw, ys[n - 1] + 0.05, stops, _ground_drawn, tint, _lip_free)
		if single != null:
			node.add_child(single)
			if works != null:
				QuayLaying.at_turn(single, works.part("late", 0.3))
	sw.what = QuayLaying.LATE
	var before := node.get_child_count()
	foot.commit(node, sw, tint)
	for i in (range(before, node.get_child_count()) if works != null else []):      # (N11: the dirt and the weeds at its foot)
		QuayLaying.at_turn(node.get_child(i), works.part("late", 0.8))
	sw.commit(node, Vector3.ZERO, 32.0)
	if fresh:                                                   # Y6: the slope itself: setts, kerb stones, timbers, rings
		BoatRamp.lay(node, s.at, d, deck, slope, length, tint, calm_at((s.at as Vector2) + d.normalized() * 7.0), works)


## Where stonework that is laid once and then copied is kept (never shown itself).
func _hold_laid() -> Node3D:
	if walls_store == null:
		walls_store = Node3D.new()
		walls_store.name = "BreakwallsLaid"
		walls_store.visible = false
		add_child(walls_store)
	return walls_store


## R9 (v1.181): the stone a boat ramp stands on, drawn in the ramp's own frame (z runs out to sea from its top).
## Under the slab: rubble down to the beach and the sea bed on both sides and at the foot, leaning out a little,
## with a pale stone band, as under the houses. Behind the top: a paved landing, level with it, back to where
## the ground comes up to meet it; built up in rubble where the ground is lower; ending in steps if the ground
## is not met within landing_max. Numbers: harbour.json slipway.
func _ramp_stone(root: Node3D, deck: float) -> void:
	var SL: Dictionary = harbour_cfg().slipway
	var info: Dictionary = PropKit.pieces.get("slipway", {})
	var length := float(info.get("length_m", 7.0))
	var slope := tan(deg_to_rad(float(info.get("slope_deg", 16.7))))
	var bed_floor := float(harbour_cfg().bed_floor)
	var ground := func(lx: float, lz: float) -> float:
		var w: Vector3 = root.transform * Vector3(lx, 0, lz)
		return maxf(height(w.x, w.z), bed_floor)
	var mb := MeshBuilder.new()
	var band := Color(0.78, 0.75, 0.69)
	var bh := float(SL.get("band_h", 0.18))
	# one upright piece of wall from (x0, z0) to (x1, z1), its top at t0 / t1, facing `out`; down into the ground
	var wall := func(x0: float, z0: float, x1: float, z1: float, t0: float, t1: float, out: Vector3) -> void:
		var g0: float = minf(ground.call(x0 + out.x * 0.4, z0 + out.z * 0.4), ground.call(x0, z0)) - 0.4
		var g1: float = minf(ground.call(x1 + out.x * 0.4, z1 + out.z * 0.4), ground.call(x1, z1)) - 0.4
		if g0 >= t0 - 0.02 and g1 >= t1 - 0.02:
			return
		g0 = minf(g0, t0 - 0.02)
		g1 = minf(g1, t1 - 0.02)
		var l0: float = minf(float(SL.get("batter_max", 0.3)), float(SL.get("batter", 0.12)) * (t0 - g0))
		var l1: float = minf(float(SL.get("batter_max", 0.3)), float(SL.get("batter", 0.12)) * (t1 - g1))
		mb.quad("rubble", Vector3(x0, g0, z0) + out * l0, Vector3(x1, g1, z1) + out * l1, Vector3(x1, t1 - bh, z1) + out * 0.03, Vector3(x0, t0 - bh, z0) + out * 0.03, out)
		mb.quad("stone", Vector3(x0, t0 - bh, z0) + out * 0.05, Vector3(x1, t1 - bh, z1) + out * 0.05, Vector3(x1, t1, z1) + out * 0.05, Vector3(x0, t0, z0) + out * 0.05, out, band)
		mb.quad("stone", Vector3(x0, t0, z0), Vector3(x1, t1, z1), Vector3(x1, t1, z1) + out * 0.05, Vector3(x0, t0, z0) + out * 0.05, Vector3.UP, band)
	var hw := float(SL.get("solid_half", 1.75))
	var top := func(z: float) -> float: return deck - z * slope - 0.04
	var z := 0.0
	while z < length - 0.001:
		var z2 := minf(z + 0.5, length)
		for sd: float in [1.0, -1.0]:
			wall.call(sd * hw, z, sd * hw, z2, top.call(z), top.call(z2), Vector3(sd, 0, 0))
		z = z2
	wall.call(-hw, length, hw, length, top.call(length), top.call(length), Vector3(0, 0, 1))
	var lh := float(SL.get("landing_half", 2.5))
	var most := float(SL.get("landing_max", 8.0))
	var back := 0.0
	var met := false
	while back < most:                                      # back from the ramp's top until the ground comes up to it
		var low := minf(ground.call(0.0, -back - 0.5), minf(ground.call(-lh, -back - 0.5), ground.call(lh, -back - 0.5)))
		if low >= deck - 0.12:
			met = true
			break
		back += 0.5
	back = maxf(back, 0.5)
	var y := deck - 0.03
	mb.quad("cobble", Vector3(-lh, y, -back), Vector3(lh, y, -back), Vector3(lh, y, 0.6), Vector3(-lh, y, 0.6), Vector3.UP)
	var zb := -back
	while zb < 0.6 - 0.001:
		var zb2 := minf(zb + 0.5, 0.6)
		for sd: float in [1.0, -1.0]:
			wall.call(sd * lh, zb, sd * lh, zb2, y, y, Vector3(sd, 0, 0))
		zb = zb2
	for sd: float in [1.0, -1.0]:                           # the landing's seaward face either side of the ramp
		wall.call(sd * float(SL.get("solid_half", 1.75)), 0.6, sd * lh, 0.6, y, y, Vector3(0, 0, 1))
	if met:
		wall.call(-lh, -back, lh, -back, y, y, Vector3(0, 0, -1))
	else:                                                   # the ground was not met: steps down off the back
		var rise := float(SL.get("step_rise", 0.2))
		var tread := float(SL.get("step_tread", 0.35))
		var sy := y
		var sz := -back
		for i in 40:
			var g: float = ground.call(0.0, sz - tread)
			if sy - rise <= g:
				break
			sy -= rise
			mb.quad("stone", Vector3(-lh, sy, sz - tread), Vector3(lh, sy, sz - tread), Vector3(lh, sy, sz), Vector3(-lh, sy, sz), Vector3.UP, band)
			mb.quad("stone", Vector3(-lh, sy, sz), Vector3(lh, sy, sz), Vector3(lh, sy + rise, sz), Vector3(-lh, sy + rise, sz), Vector3(0, 0, -1), band.darkened(0.12))
			for sd: float in [1.0, -1.0]:
				wall.call(sd * lh, sz - tread, sd * lh, sz, sy, sy, Vector3(sd, 0, 0))
			sz -= tread
		wall.call(-lh, sz, lh, sz, sy, sy, Vector3(0, 0, -1))
	root.set_meta("landing_back", back)
	root.set_meta("landing_met", met)
	var mi := MeshInstance3D.new()
	mi.name = "RampStone"
	var rm := mats.duplicate()
	rm["cobble"] = town_cobble({"at": Vector2(root.position.x, root.position.z)})
	mi.mesh = mb.commit(rm)
	root.add_child(mi)


## R9: put a boat that lives on a ramp where it is at slide `u` (0 = at rest on the stone, 1 = afloat off the foot).
func _pose_ramp_boat(boat: Node3D, u: float) -> void:
	var R: Dictionary = boat.get_meta("ramp")
	var pose := BoatRoutes.ramp_pose(u, R)
	var at: Vector2 = (R.at as Vector2) + (R.dir as Vector2) * float(pose.d)
	var t := Transform3D(Basis(Vector3.UP, float(R.yaw)) * Basis(Vector3.RIGHT, float(pose.pitch)), Vector3(at.x, float(pose.y), at.y))
	if dry_boat.is_valid():
		dry_boat.call(boat, float(pose.dry))
	if move_boat.is_valid():
		move_boat.call(boat, t)
	else:
		boat.transform = t
	boat.set_meta("ramp_u", u)


## Does fuel come from woodcutters on this ground (A1)? Only where there are woods.
static func wood_rules() -> bool:
	return land == "island" and not Island.resources("woods").is_empty()


## The nearest spot of sea to a place, or null: the first ring (2 m apart) on which the ground
## is under water.
func shore_point(from: Vector2):
	Trades.ready()
	var r := 2.0
	while r <= float(Trades.cfg.boats.search):
		var n := int(maxf(12.0, r * 1.2))
		var best = null
		var low := 0.0
		for k in n:
			var a := TAU * k / n
			var q := from + Vector2(cos(a), sin(a)) * r
			var y := height(q.x, q.y)
			if y < low:
				low = y
				best = q
		if best != null:
			return best
		r += 2.0
	return null


## The fishing families' boats (v1.59): one per fishing family, afloat off the nearest shore to
## their house. Redrawn only when the boats change.
func _draw_boats() -> void:
	var _fn := FreezeLog.now()
	_draw_trade_props()
	FreezeLog.fine("  trade props", _fn)
	if land == "island":                # M1: the harbour master says where each lies
		_draw_boats_moored()
		return
	var boats: Dictionary = trade.get("boats", {})
	var boat_kinds_shown: Dictionary = trade.get("boat_kinds", {})   # F2
	var sig := str(boats) + str(boat_kinds_shown) + str(show_houses or view == "boxes") + str(services.size())
	if sig == _boats_sig:
		return
	_boats_sig = sig
	for c in boats_node.get_children():
		c.queue_free()
	if boats.is_empty():
		return
	var B: Dictionary = Trades.cfg.boats
	var taken := []
	var ramp_used := {}                                        # R9: one ramp holds one boat
	var HS: Dictionary = harbour_cfg().slipway
	for s in services:                                          # boats moored off the shore keep clear of every ramp's foot and the water off it
		if str(s.kind) == "slipway" and not s.has("site"):
			var rd: Vector2 = (s.get("dir", Vector2(1, 0)) as Vector2).normalized()
			var along := 2.0
			while along <= float((HS.launch as Array)[-1]) + 4.0:
				taken.append((s.at as Vector2) + rd * along)
				along += 3.0
	for h in plots.houses:
		if h.kind == "annex" or not boats.has(house_id(h)):
			continue
		var on_ramp := false
		var night := night_house(h)   # F4: an anchovy family's lampara gozzo
		if not night:   # R9: the nearest free ramp within landing reach is this boat's home
			var best := -1
			var bd := float(harbour_cfg().landing_within)
			for si in services.size():
				var s: Dictionary = services[si]
				if str(s.kind) == "slipway" and not s.has("site") and not ramp_used.has(si) and (s.at as Vector2).distance_to(h.m) <= bd:
					bd = (s.at as Vector2).distance_to(h.m)
					best = si
			if best >= 0:
				ramp_used[best] = true
				on_ramp = _ramp_boat(h, services[best], B, HS)
		var sp = shore_point(h.m)
		if sp == null:
			continue
		var out: Vector2 = ((sp as Vector2) - (h.m as Vector2)).normalized()
		var side := Vector2(-out.y, out.x)
		var rng := RandomNumberGenerator.new()
		rng.seed = int(h.seed) * 131 + 3
		var kinds: Dictionary = boat_kinds_shown.get(house_id(h), {})   # F2: the house's gozzos first, then its leudos
		for k in int(boats[house_id(h)]):
			var is_leudo: bool = not kinds.is_empty() and k >= int(kinds.get("gozzo", 0))
			if k == 0 and on_ramp and not is_leudo:
				continue                                            # this one lives on the ramp
			var L: Dictionary = B.get("tartana", {}) if is_leudo else {}
			var b_k := BoatSizes.scale(str(L.get("model", "tartana"))) if is_leudo else 1.0   # B1: a smaller tartana lies closer in, in less room and less water
			var b_out := maxf(float(L.get("out", B.out)) * b_k, float(B.out))
			var b_apart := maxf(float(L.get("apart", B.apart)) * b_k, float(B.apart))
			var b_depth := maxf(float(L.get("depth", B.depth)) * b_k, float(B.depth))
			var at: Vector2 = (sp as Vector2) + out * b_out
			var tries := 0
			var shift := 0.0
			while tries < 24:                                   # deep enough, and clear of the boats already there
				var q: Vector2 = (sp as Vector2) + out * (b_out + 2.0 * (tries / 8)) + side * shift
				var ok := height(q.x, q.y) < -b_depth and not in_sea_block(q)   # L3: never moored under a pier or breakwall
				for t in taken:
					ok = ok and (t as Vector2).distance_to(q) >= b_apart
				if ok:
					at = q
					break
				tries += 1
				shift = b_apart * ((tries + 1) / 2) * (1.0 if tries % 2 == 1 else -1.0)
			taken.append(at)
			var hull: Array = B.hulls[rng.randi() % (B.hulls as Array).size()]
			var boat := PropKit.add(boats_node, str(L.get("model", "tartana")) if is_leudo else "gozzo", Vector3(at.x, 0.0, at.y), rad_to_deg(atan2(side.x, side.y)) + rng.randf_range(-25.0, 25.0), "Afloat",
				{"HullPaint": Color(hull[0], hull[1], hull[2]), "HullTrim": Color(B.trim[0], B.trim[1], B.trim[2])})
			if boat:                                            # its day (C1): mooring, fishing spot, and the way between
				var S: Dictionary = B.sail
				var deep := func(p: Vector2) -> bool: return height(p.x, p.y) < -float(S.clear_depth) and not _by_dock(p, float(S.dock_clear)) and not in_sea_block(p)
				var plan := BoatRoutes.plan(at, out, deep, S, boats_node.get_child_count() - 1, sea_route)
				boat.set_meta("t0", boat.transform)
				boat.set_meta("house", house_id(h))                 # v1.280: whose boat it is (its catch is shown aboard)
				boat.set_meta("home", at)
				boat.set_meta("spot", plan.spot)
				boat.set_meta("way", plan.get("way", PackedVector2Array()))   # L4: round a breakwall or pier
				boat.set_meta("sails", plan.ok)
				GozzoNew.board(boat, hash("fish:%s:%d" % [house_id(h), k]))   # H1: who sails in it
				if night:
					_rig_lampara(boat)
			if boat and float_boat.is_valid():
				float_boat.call(boat)


func quays() -> QuayTool:
	if _quays == null:
		_quays = QuayTool.new(self)
	return _quays


var _salts: SaltTool = null
func salts() -> SaltTool:                                        # O14
	if _salts == null:
		_salts = SaltTool.new(self)
	return _salts


func terraces() -> TerraceTool:                                  # K7
	if _terraces == null:
		_terraces = TerraceTool.new(self)
	return _terraces


const GapTool := preload("res://scripts/gap_tool.gd")
var _gaps: GapTool = null
func gaps() -> GapTool:                                         # N14, N15: the gaps between houses the player filled
	if _gaps == null:
		_gaps = GapTool.new(self)
	return _gaps


const StairsTool := preload("res://scripts/stairs_tool.gd")
var _stairs: StairsTool = null
func stairs() -> StairsTool:                                    # N5: the stairs the player placed
	if _stairs == null:
		_stairs = StairsTool.new(self)
	return _stairs


func stairs_gone() -> void:
	if _stairs != null:
		_stairs.clear()
	_stairs = null


func ramps() -> RampTool:                                       # R1
	if _ramps == null:
		_ramps = RampTool.new(self)
	return _ramps


## Q1: a quay was built or taken away: the ground is flat there, or as it was.
func quays_changed() -> void:
	sync_pads()
	_pier_sig = "-"
	_sync_pier_blocks()


func moorings() -> Mooring:
	if _moorings == null:
		_moorings = Mooring.new(self)
	return _moorings


## F4: does this house fish by night, with a lampara?
func night_house(h: Dictionary) -> bool:
	return bool((Trades.cfg.trades.get(str(h.get("use", "home")), {}) as Dictionary).get("night", false)) and night_boats_on


## M1: the fishing families' boats, each at the place the harbour master gave it, and its day at sea from there.
## V3 (25 Dec 2026): what the boats' step needs, a little at a time and out of sight: first what the harbour master asks about beaches and buoys, then
## each boat's day (its way to the fishing grounds, tried in up to ten directions). _draw_boats then only puts the boats where they belong.
## The game's rules may ask the harbour master in the meantime: he then does the rest at once.
func _harbour_ahead() -> void:
	var me := pace.begin("harbour")
	var hm := moorings()
	hm.days = {}
	hm.days_v = -1
	var breathe := func() -> bool: return pace.over() and await pace.gone("harbour", me)
	if not await hm.ahead(breathe) or not await hm.places_ahead(breathe) or not hm.known():
		return
	var _fn := FreezeLog.now()
	hm.refresh()
	FreezeLog.fine("  the harbour master", _fn)
	if _boats_now() == _boats_sig:
		return
	var boats: Dictionary = trade.get("boats", {})
	var pick := 0
	var for_v := hm.version
	hm._grounds = {}
	hm._grounds_v = for_v
	var made := {}
	for h in plots.houses:                                   # (in the very order in which they are drawn: a boat keeps off the grounds of those before it)
		if h.kind == "annex" or not boats.has(house_id(h)):
			continue
		for k in int(boats[house_id(h)]):
			var key := "fish:%s:%d" % [house_id(h), k]
			var sp := hm.spot(key)
			if sp.is_empty():
				continue
			pick += 1
			if sp.how == "ramp":
				continue
			if await breathe.call():
				return
			var day: Dictionary = await hm.day_slowly(key, pick, breathe)
			if day.is_empty() or hm.version != for_v:            # the harbour changed while it was waiting: _draw_boats finds the days itself
				return
			made[[key, pick]] = day
	hm.days = made
	hm.days_v = for_v


## The step of a redraw that puts the boats in their places. (V3: alone too, when only a route or a boat has come: _draw_moored)
func _boats_step() -> void:
	if land == "island":
		var since := pace.drops()
		for k in 6:                                               # (a boat or a route that came while he was at it: he looks once more. Not for ever: then the rest is done at once)
			await _harbour_ahead()
			if since != pace.drops():
				return
			if not moorings().changed() and (moorings().days_v == moorings().version or _boats_now() == _boats_sig):
				break
	_draw_boats()
	for c in _aside:                                          # (one that stays where it was after all)
		if is_instance_valid(c):
			c.visible = true
	_aside = []


## V3 (25 Dec 2026): a quay, a pier or a breakwater has come where a boat lay. Until the harbour master has found it another place, which takes him a
## moment, it is out of the picture: no hull sticks through the paving.
var _aside := []

func _boats_aside() -> void:
	if land != "island" or not _step_runs or Pace.old:
		return
	var decks := []
	for s in services:
		if s.has("site"):
			continue
		match str(s.kind):
			"quay":
				if s.has("poly"):
					decks.append(Mooring.boxed(PackedVector2Array(s.poly)))
			"dock", "pier":
				for q in Piers.shapes(Piers.line_of(s, PlotField.dock_length() - Piers.head()), 0.0):
					decks.append(Mooring.boxed(PackedVector2Array(q)))
			"breakwall":
				if s.has("pts"):
					for q in Breakwall.shapes(s.pts, 0.0):
						decks.append(Mooring.boxed(PackedVector2Array(q)))
	for from in [boats_node, moored_node]:
		for c in from.get_children() if from != null else []:
			if c is Node3D and c.visible and Mooring.within(decks, Vector2(c.position.x, c.position.z)):
				c.visible = false
				_aside.append(c)


func _boats_now() -> String:
	return "%s%s%s%d" % [str(trade.get("boats", {})), str(trade.get("boat_kinds", {})), str(show_houses or view == "boxes"), moorings().version]


func _draw_boats_moored() -> void:
	var boats: Dictionary = trade.get("boats", {})
	var kinds_shown: Dictionary = trade.get("boat_kinds", {})
	var hm := moorings()
	var _fn := FreezeLog.now()
	hm.refresh()
	FreezeLog.fine("  the harbour master", _fn)
	var sig := _boats_now()
	if sig == _boats_sig:
		return
	_boats_sig = sig
	for c in boats_node.get_children():
		c.queue_free()
	hm.draw_buoys(boats_node.get_parent())
	if boats.is_empty():
		return
	var B: Dictionary = Trades.cfg.boats
	var HS: Dictionary = harbour_cfg().slipway
	if hm.days_v != hm.version:                                # V3: no day found out ahead: from the first boat on, as after a load
		hm._grounds = {}
	var pick := 0
	for h in plots.houses:
		var hid := house_id(h)
		if h.kind == "annex" or not boats.has(hid):
			continue
		var night := night_house(h)
		var rng := RandomNumberGenerator.new()
		rng.seed = int(h.seed) * 131 + 3
		var kinds: Dictionary = kinds_shown.get(hid, {})
		for k in int(boats[hid]):
			var big: bool = not kinds.is_empty() and k >= int(kinds.get("gozzo", 0))
			var key := "fish:%s:%d" % [hid, k]
			var sp := hm.spot(key)
			var hull: Array = B.hulls[rng.randi() % (B.hulls as Array).size()]
			if sp.is_empty():
				continue
			pick += 1
			if sp.how == "ramp":
				for s in services:
					if str(s.kind) == "slipway" and str(s.at) == str(sp.id.ramp):
						_ramp_boat(h, s, B, HS)
						break
				continue
			_fishing_boat(key, sp, hid, big, night, hull, pick)
	fishing_day().carry_on()                                   # H1: those at sea stay where they are


## M1: a gozzo drawn up on the beach lies and slides as one on a boat ramp does, on the beach's own slope.
func _beach_boat(boat: Node3D, sp: Dictionary) -> void:
	var b: Dictionary = sp.beach
	if BeachHaul.on() and boat.has_meta("gozzo_new"):          # P2: they pull it up, its bow to the land
		_haul_boat(boat, sp.at, (b.dir as Vector2).normalized(), func(p: Vector2) -> float: return height(p.x, p.y), sp.get("land", sp.at), 0.0)
		return
	boat.set_meta("ramp", {"at": sp.at, "dir": b.dir, "yaw": float(sp.yaw), "rest": 0.0, "launch": float(b.launch) + 1.0, "deck": float(b.y), "slope_deg": rad_to_deg(atan(float(b.slope))),
		"keel": float(HarbourMaster.cfg.beach.keel), "level_over": 0.6})
	_pose_ramp_boat(boat, 0.0)


## P2 (26 Dec 2026): this gozzo lives on land, and its crew pulls it up in heaves (scripts/beach_haul.gd, beach_haul_show.gd). at: where its middle rests; dir: out to
## sea; high: the ground there; land: where they walk off; rest: metres down its ramp (0 = a beach).
func _haul_boat(boat: Node3D, at: Vector2, dir: Vector2, high: Callable, land: Vector2, rest: float) -> void:
	var H := BeachHaulShow.make(boat, at, dir, high, land, rest == 0.0, rest)
	H.land = land
	if live_view != null:                                      # in the morning they walk down to it from their house
		H.way_to = func(boy: bool) -> Dictionary: return live_view.to_the_boat(str(boat.get_meta("house", "")).get_slice("#", 0), H, boy)
	var way: PackedVector2Array = boat.get_meta("way", PackedVector2Array())
	var out := H.afloat()
	boat.set_meta("haul", H)
	boat.set_meta("ramp", {"at": at - dir * rest, "dir": dir, "yaw": H.yaw, "rest": rest, "launch": rest + BeachHaul.afloat(H.P)})
	if boat.has_meta("home"):
		out = boat.get_meta("home")
		if way.size() == 2 or way.is_empty() and boat.has_meta("spot"):   # (a bend in it, so that BoatRoutes.at lets it back off before it turns)
			var far: Vector2 = way[1] if way.size() == 2 else boat.get_meta("spot")
			boat.set_meta("way", PackedVector2Array([out, out.lerp(far, 0.5), far]))
		way = boat.get_meta("way", way)
		var straight := way.size() > 2 and absf((way[1] - way[0]).normalized().dot(dir) - 1.0) < 0.001   # (its course says how far it backs off before it turns)
		boat.set_meta("first", way[0].distance_to(way[1]) if straight else float(BeachHaul.cfg.glide.astern))
	boat.set_meta("t0", Transform3D(Basis(Vector3.UP, H.yaw), Vector3(out.x, 0.0, out.y)))
	H._put(0.0, _haul_move)


## What a boat ramp and its landing are like to stand on: (Vector2) -> metres over the sea (_ramp_stone draws the same).
func _ramp_high(s: Dictionary) -> Callable:
	var dir: Vector2 = (s.get("dir", Vector2(1, 0)) as Vector2).normalized()
	var info: Dictionary = PropKit.pieces.get("slipway", {})
	var slope := tan(deg_to_rad(float(info.get("slope_deg", 16.7))))
	var length := float(info.get("length_m", 7.0))
	var deck := float(harbour_cfg().deck_above_water) - 0.03
	var top: Vector2 = s.at
	return func(p: Vector2) -> float:
		var z := (p - top).dot(dir)
		return maxf(height(p.x, p.y), deck - maxf(z, 0.0) * slope) if z < length else height(p.x, p.y)


## Puts such a boat where it is drawn, and tells the sea how much of its swell it still feels.
func _haul_move(boat: Node3D, t: Transform3D, dry: float) -> void:
	boat.set_meta("ramp_u", clampf(Vector2(t.origin.x, t.origin.z).distance_to((boat.get_meta("haul") as BeachHaulShow).at) / 6.0, 0.0, 0.99))
	if dry_boat.is_valid():
		dry_boat.call(boat, dry)
	if move_boat.is_valid():
		move_boat.call(boat, t)
	else:
		boat.transform = t


## F4 (v1.214): an anchovy gozzo's lamp: the lampara on its bow, a warm glow in its glass and a real light
## over the water, lit from dusk to dawn (trades.json night_boats).
func _rig_lampara(boat: Node3D) -> void:
	var N: Dictionary = Trades.cfg.night_boats
	boat.set_meta("night", true)
	var foot: Array = Rowing.cfg.look.lamp_at if boat.has_meta("gozzo_new") else N.lamp_at   # H1: on the new boat it stands on the foredeck
	var at := Vector3(foot[0], foot[1], foot[2])
	PropKit.add(boat, "lampara", at, float(N.lamp_yaw))
	var glass := at + Vector3(N.glass_at[0], N.glass_at[1], N.glass_at[2])
	var glow := MeshInstance3D.new()
	glow.name = "LamparaGlow"
	var sm := SphereMesh.new()
	sm.radius = float(N.glow_radius)
	sm.height = float(N.glow_radius) * 2.0
	sm.radial_segments = 10
	sm.rings = 5
	glow.mesh = sm
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.albedo_color = Color(N.colour[0], N.colour[1], N.colour[2])
	gm.emission_enabled = true
	gm.emission = Color(N.colour[0], N.colour[1], N.colour[2])
	gm.emission_energy_multiplier = float(N.glow_energy)
	glow.material_override = gm
	glow.position = glass
	glow.visible = false
	boat.add_child(glow)
	var halo := Sprite3D.new()                                 # a soft warm halo round the glass, always facing the camera
	halo.name = "LamparaHalo"
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 64
	gt.height = 64
	var gr := Gradient.new()
	gr.set_color(0, Color(N.colour[0], N.colour[1], N.colour[2], float(N.halo_alpha)))
	gr.set_color(1, Color(N.colour[0], N.colour[1] * 0.8, N.colour[2] * 0.6, 0.0))
	gr.add_point(0.18, Color(N.colour[0], N.colour[1], N.colour[2], float(N.halo_alpha) * 0.45))   # a bright core, then a long soft fall
	gr.add_point(0.5, Color(N.colour[0], N.colour[1] * 0.9, N.colour[2] * 0.7, float(N.halo_alpha) * 0.12))
	gt.gradient = gr
	halo.texture = gt
	halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	halo.shaded = false
	halo.transparent = true
	halo.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	halo.pixel_size = float(N.halo_m) / 64.0
	halo.modulate = Color(1.3, 1.2, 1.05)
	halo.position = glass
	halo.visible = false
	boat.add_child(halo)
	var l := OmniLight3D.new()
	l.name = "LamparaLight"
	l.light_color = Color(N.colour[0], N.colour[1], N.colour[2])
	l.omni_range = float(N.light_range)
	l.omni_attenuation = 1.3
	l.light_energy = float(N.light_energy)
	l.light_specular = 0.6
	l.position = glass
	l.visible = false
	boat.add_child(l)


## R9: a fishing family's boat that lives on a boat ramp. False if the boat could not be made.
func _ramp_boat(h: Dictionary, s: Dictionary, B: Dictionary, HS: Dictionary) -> bool:
	var dir: Vector2 = (s.get("dir", Vector2(1, 0)) as Vector2).normalized()
	var yaw := atan2(dir.x, dir.y)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(h.seed) * 131 + 3
	var hull: Array = B.hulls[rng.randi() % (B.hulls as Array).size()]
	var S: Dictionary = B.sail
	var deep := func(p: Vector2) -> bool: return height(p.x, p.y) < -float(S.clear_depth) and not _by_dock(p, float(S.dock_clear)) and not in_sea_block(p)
	var launch := float((HS.launch as Array)[0])
	var plan := {"ok": false, "spot": Vector2.ZERO}
	for l in HS.launch:                                        # afloat at the first distance off the ramp where a course can be sailed
		var p: Vector2 = (s.at as Vector2) + dir * float(l)
		if height(p.x, p.y) < -float(B.depth):
			var pl := BoatRoutes.plan(p, dir, deep, S, boats_node.get_child_count(), sea_route)
			if pl.ok:
				launch = float(l)
				plan = pl
				break
	if BeachHaul.on() and plan.ok:                             # P2: the same course, but they push it as far out as it floats free, and it backs off straight before it turns
		var p0: Vector2 = (s.at as Vector2) + dir * launch
		launch = float(HS.rest) + BeachHaul.afloat(BeachHaul.plan(BeachHaul.ground((s.at as Vector2) + dir * float(HS.rest), dir, _ramp_high(s)), float(HS.rest)))
		var first: Vector2 = (s.at as Vector2) + dir * launch
		var turn := first + dir * float(BeachHaul.cfg.glide.astern)
		for more in [BeachHaul.cfg.glide.astern] + (BeachHaul.cfg.glide.less as Array):
			if BoatRoutes.clear(first, first + dir * float(more), deep, 1.0) and not Mooring.rock_in_turn(first + dir * float(more), first + dir * float(more)):
				turn = first + dir * float(more)
				break
		plan["way"] = Mooring.backs_off_first(plan.get("way", PackedVector2Array([p0, plan.spot])), first, turn, deep)
	var home: Vector2 = (s.at as Vector2) + dir * launch
	var boat := PropKit.add(boats_node, "gozzo", Vector3(home.x, 0.0, home.y), rad_to_deg(yaw), "Afloat",
		{"HullPaint": Color(hull[0], hull[1], hull[2]), "HullTrim": Color(B.trim[0], B.trim[1], B.trim[2])})
	if boat == null:
		return false
	boat.set_meta("t0", boat.transform)
	boat.set_meta("house", house_id(h))
	boat.set_meta("home", home)
	boat.set_meta("spot", plan.spot)
	boat.set_meta("way", plan.get("way", PackedVector2Array()))
	boat.set_meta("sails", plan.ok)
	GozzoNew.board(boat, hash("fish:%s:0" % house_id(h)))      # H1: who sails in it
	if BeachHaul.on() and boat.has_meta("gozzo_new"):          # P2: they pull it up by the rope at its bow
		if float_boat.is_valid():
			float_boat.call(boat)
		_haul_boat(boat, (s.at as Vector2) + dir * float(HS.rest), dir, _ramp_high(s), s.at, float(HS.rest))
		return true
	boat.set_meta("ramp", {"at": s.at, "dir": dir, "yaw": yaw, "rest": float(HS.rest), "launch": launch, "deck": float(harbour_cfg().deck_above_water),
		"slope_deg": float(PropKit.pieces.get("slipway", {}).get("slope_deg", 16.7)), "keel": float(HS.keel), "level_over": float(HS.get("level_over", 1.0))})
	if float_boat.is_valid():
		float_boat.call(boat)
	_pose_ramp_boat(boat, 0.0)
	return true


func moored_boats() -> Array:
	var out := []                                             # [{"town", "kind"}]
	if not Boatyard.on:
		return out
	for tid in Towns.ids():
		var b := boat_book(tid)
		var used := boats_used(tid)
		for k in Boatyard.fleet(b):
			for n in maxi(0, int(b.boats[k]) - int(used.get(k, 0))):
				out.append({"town": tid, "kind": str(k)})
	return out


func _draw_moored(delta: float) -> void:
	_moored_t += delta
	if _moored_t < 0.5:
		return
	_moored_t = 0.0
	var list := moored_boats()
	var docks := []
	for s in services:
		if str(s.kind) in ["dock", "boatyard"] and not s.has("site"):
			docks.append([s.kind, s.at, s.get("dir", Vector2.ZERO), int(s.get("town", 0))])
	var sig := str(list) + str(docks)
	var by_master := land == "island"
	if by_master:                                              # M1
		sig += str(Routes.list.size()) + str(moorings().version)
	if sig == _moored_sig:
		return
	if by_master and spread and _frames_up > 5 and not Pace.old and moorings().changed():   # V3: the places are given out a little in each picture
		if _steps.is_empty():
			_steps = [[_boats_step, "buildings", "boats"]]
		return
	_moored_sig = sig
	if by_master:
		if moorings().refresh():
			_draw_boats()
			_moored_sig = str(list) + str(docks) + str(Routes.list.size()) + str(moorings().version)
		if trees != null:                                          # U2: no tree grows where a boat is drawn up
			trees.boats_moved()
	if moored_node == null:
		moored_node = Node3D.new()
		moored_node.name = "MooredBoats"
		add_child(moored_node)
	for c in moored_node.get_children():
		c.queue_free()
	var M: Dictionary = Boatyard.cfg.get("moored", {})
	Voyages.ready()                                           # (the boats' models; not loaded yet before any voyage)
	if by_master:
		var nth := {}
		for i in list.size():
			var e: Dictionary = list[i]
			var kk := "%d:%s" % [int(e.town), str(e.kind)]
			var key := "idle:%s:%d" % [kk, int(nth.get(kk, 0))]
			nth[kk] = int(nth.get(kk, 0)) + 1
			var sp := moorings().spot(key)
			if sp.is_empty():
				continue
			var model := str(Voyages.cfg.boats.get(e.kind, {}).get("model", e.kind))
			var boat := PropKit.add(moored_node, model, Vector3(sp.at.x, 0.0, sp.at.y), rad_to_deg(float(sp.yaw)), str(M.get("variant", "Afloat")),
				_moored_colours(model, e, int(nth.get(kk, 1)) - 1))
			if boat == null:
				continue
			boat.name = "Moored_%s_%d" % [e.kind, i]
			boat.set_meta("moored", e)
			boat.set_meta("place", key)
			if float_boat.is_valid():
				float_boat.call(boat)
			if sp.how == "beach":
				_beach_boat(boat, sp)
			else:
				moorings().tie(boat, sp)
		return
	var by_town := {}
	for e in list:
		if not by_town.has(e.town):
			by_town[e.town] = []
		by_town[e.town].append(e)
	for tid in by_town:
		var boats: Array = by_town[tid]
		boats.sort_custom(func(a, b): return float(M.get("length", {}).get(a.kind, 7.0)) * BoatSizes.scale(str(a.kind)) > float(M.get("length", {}).get(b.kind, 7.0)) * BoatSizes.scale(str(b.kind)))
		var dock = _dock_of(tid)
		var a: Vector2
		var dir: Vector2
		var room := 0.0
		if dock != null:
			a = dock.at
			dir = (dock.get("dir", Vector2(1, 0)) as Vector2).normalized()
			room = dock_reach(dock)
		else:
			var yards := town_boatyards(tid)
			if yards.is_empty():
				continue
			var sp = shore_point(yards[0].at)
			if sp == null:
				continue
			a = sp
			dir = ((sp as Vector2) - (yards[0].at as Vector2)).normalized()
		var side := Vector2(-dir.y, dir.x)
		var used_along := [0.0, 0.0]
		var beyond := 0.0
		for i in boats.size():
			var e: Dictionary = boats[i]
			var ln := float(M.get("length", {}).get(e.kind, 7.0)) * BoatSizes.scale(str(e.kind))   # B1: the model's length and beam, at the size it is drawn
			var bm := float(M.get("beam", {}).get(e.kind, 2.2)) * BoatSizes.scale(str(e.kind))
			var sd := i % 2
			var at: Vector2
			var yaw := rad_to_deg(atan2(dir.x, dir.y))
			if used_along[sd] + ln + float(M.get("gap", 2.0)) <= room - float(M.get("shore_keep", 4.0)):
				var along: float = room - float(M.get("end_keep", 1.5)) - used_along[sd] - ln * 0.5   # from the dock's end towards the shore
				at = a + dir * along + side * (1.0 if sd == 0 else -1.0) * (bm * 0.5 + float(M.get("off", 1.6)))
				used_along[sd] = float(used_along[sd]) + ln + float(M.get("gap", 2.0))
			else:                                                 # no room alongside: at anchor beyond the dock's end
				at = a + dir * (room + 6.0 + beyond + ln * 0.5) + side * (bm * 1.5 * (1.0 if i % 2 == 0 else -1.0))
				beyond += ln + float(M.get("gap", 2.0))
			var model := str(Voyages.cfg.boats.get(e.kind, {}).get("model", e.kind))
			var boat := PropKit.add(moored_node, model, Vector3(at.x, 0.0, at.y), yaw, str(M.get("variant", "Afloat")), _moored_colours(model, e, i))
			if boat == null:
				continue
			boat.name = "Moored_%s_%d" % [e.kind, i]
			boat.set_meta("moored", e)
			if float_boat.is_valid():
				float_boat.call(boat)


## Overnight 5: the Map layers that this node draws: springs, reach view, boat courses.
func _apply_layers() -> void:
	if MapLayers.version == _layers_v:
		return
	MapLayers.ready()
	_layers_v = MapLayers.version
	springs_mi.visible = MapLayers.shown("springs")
	var rv := "all" if MapLayers.shown("reach") else "off"
	if rv != reach_view and (rv == "off" or reach_view == "off"):
		reach_view = rv
		if reach_btn:
			reach_btn.text = " Reach: %s " % reach_view
		_draw_reach()
	if show_courses != MapLayers.shown("courses"):
		show_courses = MapLayers.shown("courses")
		if courses_btn:
			courses_btn.text = " Show boat courses: %s " % ("on" if show_courses else "off")


## Overnight 4: the moored boat under a screen spot (within moored.click_px of its middle), or null:
## {"town", "kind"}.
func moored_under(pos: Vector2):
	if moored_node == null or cam == null:
		return null
	var best = null
	var bd := float(Boatyard.cfg.get("moored", {}).get("click_px", 60.0))
	for c in moored_node.get_children():
		if c.is_queued_for_deletion() or not c.has_meta("moored"):
			continue
		var p3: Vector3 = (c as Node3D).global_position + Vector3(0, 1.5, 0)
		if (cam as Camera3D).is_position_behind(p3):
			continue
		var d := (cam as Camera3D).unproject_position(p3).distance_to(pos)
		if d < bd:
			bd = d
			best = c.get_meta("moored")
	return best


func in_sea_block(p: Vector2) -> bool:
	return Mooring.within(sea_blocks(), p)


## V3 (25 Dec 2026): those outlines with the box round each, for whoever asks about many spots at once: [[box, outline], ...].
func sea_blocks() -> Array:
	var sig := ""
	for s in services:
		if str(s.kind) in ["breakwall", "pier", "quay"]:
			sig += "%s%d%s;" % [str(s.at), hash(s.get("pts", 0)), str(s.get("n", ""))]
	if sig != _blocks_for:
		_blocks_for = sig
		_blocks = _pier_block_polys().map(func(poly): return Mooring.boxed(PackedVector2Array(poly)))
	return _blocks


## L4: a way by sea from a to b round land, piers and breakwalls (SeaLanes), or empty.
func sea_route(a: Vector2, b: Vector2) -> PackedVector2Array:
	_sync_pier_blocks()
	if not SeaLanes.is_set() or not SeaLanes.reaches(a, b):
		return PackedVector2Array()
	return sea_path(a, b)


func _by_dock(p: Vector2, keep: float) -> bool:
	for s in services:
		if str(s.kind) == "dock":
			var a: Vector2 = s.at
			var b: Vector2 = a + (s.get("dir", Vector2(1, 0)) as Vector2) * (dock_length() + 6.0)
			if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < keep:
				return true
	return false


## J4: the towns that have a dock, {town id: true}.
## X1: {town id: the level of its highest dockhouse (0 = a bare dock)} for every town with a dock.
func docks_by_town() -> Dictionary:
	var out := {}
	for s in services:
		if is_landing(s):
			out[int(s.get("town", 0))] = dockhouse_level(int(s.get("town", 0)))
	_berths_tell(out)
	return out


## H2: is this a place boats call: a dock, or a pier built out from the shore (BW1: or from a breakwall)? (A pier that only branches
## from another is part of that one's harbour.)
static func is_landing(s: Dictionary) -> bool:
	return not s.has("site") and (str(s.kind) == "dock" or (str(s.kind) == "pier" and str(s.get("from", "shore")) != "pier") or (str(s.kind) == "quay" and s.has("poly") and StoneRun.on("quay")))


## H3: a town's dockhouse (the one of the highest level), or null.
func _dockhouse_of(tid: int):
	var best = null
	for s in services:
		if str(s.kind) == "dockhouse" and not s.has("site") and int(s.get("town", 0)) == tid and (best == null or int(s.get("level", 1)) > int(best.get("level", 1))):
			best = s
	return best


## H3: where a town's boats stand off, `extra` metres clear: beyond its dockhouse (the harbour's fixed point)
## when it has one, else beyond the far end of this dock or pier.
func sea_end_of(dock: Dictionary, extra: float) -> Vector2:
	var dh = _dockhouse_of(int(dock.get("town", 0)))
	if dh != null and dh.has("dir"):
		return (dh.at as Vector2) + (dh.dir as Vector2).normalized() * (float(dockhouse_size(int(dh.get("level", 1)))[1]) + extra)
	return (dock.at as Vector2) + (dock.get("dir", Vector2(1, 0)) as Vector2).normalized() * (dock_reach(dock) + extra)


## H3: where a dockhouse clicked at `click` would stand: the nearest joint of a dock or pier within reach:
## {"ok", "why", "at", "dir", "town"}. Not ok with the reason when no deck is near or the nearest joint has
## no room.
func dockhouse_spot(click: Vector2, level := 1) -> Dictionary:      # (PL1: level: the size it is to have)
	Piers.ready()
	var Z: Dictionary = harbour_cfg().dockhouse
	var best := {"ok": false, "why": str(Z.words.where)}
	var bd := INF
	var dock_walk := dock_length() - Piers.head()
	for s in services:
		if not (str(s.kind) in ["dock", "pier"]) or s.has("site"):
			continue
		var L := Piers.line_of(s, dock_walk)
		if Piers.dist(L, click) > float(Z.snap):
			continue
		var cands := Piers.joints(L)
		if str(s.kind) == "dock" and click.distance_to(L.at) < 3.0:   # as before: a click where the dock meets the shore puts it on the dock's end
			cands = [cands[0]]
		for c in cands:
			var dd: float = (c[0] as Vector2).distance_to(click)
			if dd < bd:
				bd = dd
				var why := _dockhouse_why({"kind": "dockhouse", "at": c[0], "dir": c[1], "level": level})
				best = {"ok": why == "", "why": why, "at": c[0], "dir": c[1], "town": int(s.get("town", 0))}
	for s in quays().standing():                              # Q3: against a quay's edge, out over the water, as against a pier's side
		if not StoneRun.on("quay") or Quay.away(s.poly, click) > float(Z.snap) + 4.0 or bd < 4.0:
			continue
		var tries := []
		for h in quays().hosts(s):
			var n := maxi(1, int(float(h.line.len) / float(Quay.cfg.berths.house_every)))
			for k in n:
				var by := Quay.beside(h.line, float(h.line.len) * (k + 0.5) / n, float(dockhouse_size(level)[0]))   # (D3: along a curve, where its front touches)
				tries.append([(by[0] as Vector2).distance_to(click), by[0], by[2]])
		tries.sort_custom(func(a, b): return a[0] < b[0])
		for k in mini(3, tries.size()):                        # the nearest place, or the next if there is no room
			var why := _dockhouse_why({"kind": "dockhouse", "at": tries[k][1], "dir": tries[k][2], "level": level})
			if k == 0 or why == "":
				bd = tries[0][0]
				best = {"ok": why == "", "why": why, "at": tries[k][1], "dir": tries[k][2], "town": int(s.get("town", 0)), "on": "quay"}
			if why == "":
				break
	return best


func _dockhouse_why(h: Dictionary) -> String:
	var Z: Dictionary = harbour_cfg().dockhouse
	match _dockhouse_hits(h):
		"": return ""
		"land": return str(Z.words.land)
		var kind: return str(Z.words.into) % str(Households.cfg.services.get(kind, {}).get("name", kind))


## What a dockhouse of this size would run into there: "", "land" or the kind of that thing. but: this one does not count (the dockhouse itself, when it is to be raised).
func _dockhouse_hits(h: Dictionary, but := {}) -> String:
	var rect := dockhouse_rect(h, 0.0, 0.3)
	var mid: Vector2 = (rect[0] + rect[1] + rect[2] + rect[3]) * 0.25
	for q in [rect[0], rect[1], rect[2], rect[3], mid]:
		if height(q.x, q.y) > 0.0:
			return "land"
	var dock_walk := dock_length() - Piers.head()
	for o in services:
		if Founding.is_site(o) or Towns.is_well(str(o.kind)) or Towns.is_piazzetta(str(o.kind)) or is_same(o, but):
			continue
		var theirs := service_shapes(o, 0.2) if str(o.kind) != "quay" else service_shapes(o)
		if str(o.kind) in ["dock", "pier"]:
			theirs = Piers.shapes(Piers.line_of(o, dock_walk))
		elif HarbourSite.is_one(o) and str(o.kind) == "breakwall":
			theirs = Breakwall.shapes(o.pts)
		for b in theirs:
			if Plots._overlap(rect, b):
				return str(o.kind)
	return ""


## FIX1: room for a dockhouse that is to be one level higher, by the same rules as for placing it at that level: {"hits": "" or what is in the way, "at", "dir"}. It stays where it is, except at a curved quay: a wider
## front touches a curve a little further out or in.
func dockhouse_bigger(s: Dictionary) -> Dictionary:
	var up := {"kind": "dockhouse", "at": s.at, "dir": s.get("dir", Vector2.ZERO), "level": int(s.get("level", 1)) + 1}
	if land != "island" or not s.has("dir") or int(up.level) > (harbour_cfg().dockhouse.levels as Array).size():
		return {"hits": "", "at": s.at, "dir": up.dir}
	if str(s.get("on", "")) == "quay":
		var near := INF
		for q in quays().standing():
			for h in quays().hosts(q):
				if not (h.line as Dictionary).has("bend"):
					continue
				var by := Quay.nearest(h.line, s.at)
				if float(by[0]) < minf(near, 3.0):
					near = by[0]
					var to := Quay.beside(h.line, float(by[1]), float(dockhouse_size(int(up.level))[0]))
					up.at = to[0]
					up.dir = to[2]
	return {"hits": _dockhouse_hits(up, s), "at": up.at, "dir": up.dir}


## H2: shore to the far end of a dock or pier, in metres.
static func dock_reach(s: Dictionary) -> float:
	if str(s.kind) == "quay":
		return float(Piers.line_of(s, 0.0).len)
	return Piers.length(int(s.get("n", 1))) if str(s.kind) == "pier" else dock_length()


## H2: the depth of each berth of a town's docks and piers, shallowest first.
func berth_depths(tid: int) -> Array:
	var mine := []
	var lines := []
	for s in services:
		if str(s.kind) in ["dock", "pier"] and not s.has("site"):
			var L := Piers.line_of(s, dock_length() - Piers.head())
			lines.append(L)
			if int(s.get("town", 0)) == tid:
				mine.append(L)
	var B: Dictionary = harbour_cfg().berths
	var more := []                                            # Q3: along a quay's edge
	for s in quays().standing():
		if int(s.get("town", 0)) == tid and StoneRun.on("quay"):
			for h in quays().hosts(s):
				for k in int(floor(float(h.line.len) / float(B.every) + 0.001)):
					var by := Quay.spot(h.line, (k + 0.5) * float(B.every))
					more.append((by[0] as Vector2) + (by[2] as Vector2) * float(B.off))
	for s in services:                                        # H3: a dockhouse takes the berths under it
		if str(s.kind) == "dockhouse" and s.has("dir") and not s.has("site"):
			var sz := dockhouse_size(int(s.get("level", 1)))
			lines.append({"at": s.at as Vector2, "dir": (s.dir as Vector2).normalized(), "walk": float(sz[1]), "len": float(sz[1]), "walk_w": float(sz[0]), "head_w": float(sz[0])})
	var out := Piers.berth_depths(mine, lines, B, func(q: Vector2) -> float: return -height(q.x, q.y))
	for q: Vector2 in more:
		if -height(q.x, q.y) >= float(B.least_depth) and not lines.any(func(L): return Piers.dist(L, q) < float(B.off)):
			out.append(-height(q.x, q.y))
	if not more.is_empty():
		out.sort()
	return out


## H2: tell the route rules each harbour's berths, and how many an outpost's boat holds.
func _berths_tell(docks: Dictionary) -> void:
	Routes.ready()
	var all := {}
	var taken := {}
	if berths_on and land == "island":
		for tid in docks:
			all[tid] = berth_depths(int(tid))
		for s in services:
			if s.has("outpost") and not s.has("site"):
				taken[int(s.outpost.home)] = int(taken.get(int(s.outpost.home), 0)) + 1
	if has_meta("berth_hold"):                                # a test holds berths of the first town, as more outposts' boats would
		for tid in docks:
			taken[tid] = int(taken.get(tid, 0)) + int(get_meta("berth_hold"))
			break
	Routes.berths = all
	Routes.berths_taken = taken


## H2: how a town's berths stand: {"total", "used": boats that call here (routes by sea, outposts),
## "by": {boat kind: berths deep enough for it}, "deepest"}.
func berths_of(tid: int) -> Dictionary:
	var depths := berth_depths(tid)
	var used := 0
	for r in Routes.list:
		if not Routes.is_land(r) and (int(r.from) == tid or int(r.to) == tid):
			used += 1
	for s in services:
		if s.has("outpost") and not s.has("site") and int(s.outpost.home) == tid:
			used += 1
	var by := {}
	for k in Routes.cfg.boats:
		by[k] = 0
		for d in depths:
			by[k] += 1 if float(d) >= Routes.depth_need(str(k)) else 0
	return {"total": depths.size(), "used": used, "by": by, "deepest": float(depths[-1]) if not depths.is_empty() else 0.0}


func berth_words(tid: int) -> String:
	var B := berths_of(tid)
	var parts := []
	for k in Routes.cfg.boats:
		parts.append("%s %d" % [str(Routes.cfg.boats[k].name), int(B.by[k])])
	return "Berths: %d of %d in use. Deep enough for: %s. The deepest berth has %s m of water." % [mini(int(B.used), int(B.total)), int(B.total), ", ".join(parts), Routes._m(float(B.deepest))]


## B1, X1: raise a dockhouse one level, paid from the active town's purse and stone. "" or why not.
func raise_dockhouse(s: Dictionary) -> String:
	var lv := int(s.get("level", 1))
	var LV: Array = harbour_cfg().dockhouse.levels
	if lv >= LV.size():
		return "the dockhouse is at its top level"
	var c := int(LV[lv].coin)
	var st := int(LV[lv].stone)
	if (Coin.purse < c or int(Trades.stock.get("stone", 0)) < st):
		return "raising the dockhouse to level %d wants %d coin and %d stone" % [lv + 1, c, st]
	var room := dockhouse_bigger(s)                            # FIX1: it was made bigger into whatever stood beside it
	if room.hits != "":
		return no_room_words(str(room.hits))
	if s.has("dir"):
		s["at"] = room.at
		s["dir"] = room.dir
	Coin.purse -= c
	Stock.take(-1, "stone", st, "dockhouse")
	if Origins.on:
		Origins.spend(Towns.book(), st)
	Records.note(int(Towns.book().id), "coin", "building", c)
	Records.note(int(Towns.book().id), "stone", "building", st)
	s["level"] = lv + 1
	_save_services()
	services_changed()
	return ""


## FIX1: "No room: pier" for the card, the box that opens on its button, and the game's message.
static func no_room_words(hits: String) -> String:
	CardKit.ready()
	return CardKit.say("store.no_room") % str(CardKit.say("store.land") if hits == "land" else Households.cfg.services.get(hits, {}).get("name", hits))


## SH1: what a store house's next level costs and what the town has of it: [[good ("coin"), need, have], ...]; [] = it has no higher level.
func store_cost(s: Dictionary) -> Array:
	var out := []
	var b := Towns.book(int(s.get("town", 0)))
	var c := StoreRules.next_cost(str(s.kind), int(s.get("level", 1)))
	if str(s.kind) == "dockhouse" and int(s.get("level", 1)) < (harbour_cfg().dockhouse.levels as Array).size():
		var L: Dictionary = harbour_cfg().dockhouse.levels[int(s.get("level", 1))]
		c = {"stone": int(L.stone), "coin": int(L.coin)}
	for g in c:
		out.append([str(g), int(c[g]), int(b.purse) if g == "coin" else int(b.stock.get(g, 0))])
	return out


## SH1: raise a store house one level, paid from its town's purse and stock. "" or why not.
func raise_store(s: Dictionary) -> String:
	var tid := int(s.get("town", 0))
	if str(s.kind) == "dockhouse":
		if Towns.active != tid:
			call("show_town", tid)
		var said := raise_dockhouse(s)
		live_replan(tid)
		return said
	var C := store_cost(s)
	if C.is_empty() or s.has("site"):
		return "it is at its top level"
	for q in C:
		if int(q[2]) < int(q[1]):
			return "it takes %d %s and the town has %d" % [int(q[1]), str(q[0]), int(q[2])]
	var b := Towns.book(tid)
	for q in C:
		if q[0] == "coin":
			b.purse = int(b.purse) - int(q[1])
		else:
			Stock.take(b, str(q[0]), int(q[1]), "building", true)
		Records.note(tid, str(q[0]), "building", int(q[1]))
	s["level"] = int(s.get("level", 1)) + 1
	_save_services()
	services_changed()
	live_replan(tid)
	return ""


## The boatyard's free upgrade (Adam, 18 Dec 2026): the level 2 look (Z3). No cost, no way back, looks only.
func raise_boatyard(s: Dictionary) -> String:
	if int(s.get("level", 1)) >= 2:
		return "the boatyard already has its level 2 look"
	s["level"] = 2
	_save_services()
	services_changed()
	return ""


## The lighthouse's free upgrade (Adam, 17 Dec 2026): built 12 m tall, raised once to 19.4 m. No cost, no way back.
func raise_lighthouse(s: Dictionary) -> String:
	if int(s.get("level", 1)) >= 2:
		return "the lighthouse is already at its full height"
	s["level"] = 2
	_save_services()
	services_changed()
	return ""


## X1: a town's highest dockhouse level (0 = none).
func dockhouse_level(tid: int) -> int:
	var lv := 0
	for s in services:
		if str(s.kind) == "dockhouse" and not s.has("site") and int(s.get("town", 0)) == tid:
			lv = maxi(lv, int(s.get("level", 1)))
	return lv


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
	var trips := Routes.day(books, left, store_left, {"docks": docks_by_town(), "ways": ways, "by_sea": true, "live": live, "sites": built.keys()})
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
	var way := _first_of(W[0], float(W[1]))
	if str(W[2]) == "moored" or way.size() < 2 or SeaLanes.length(way) < 3.0:
		return
	var t := Chart.call_home(int(r.from), str(r.boat), way, str(W[2]) == "out", int(r.id))
	if str(W[2]) != "fishing":                                 # (the same boat, under sail; one that lies tied up is made anew)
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
	var out := {"there": (float(S.ashore) + late) * day_s - Coin.clock, "home": (float(S.back_to) + late) * day_s - Coin.clock}
	var node = _route_boats.get(int(r.id))
	if node != null and is_instance_valid(node) and node.has_meta(&"way_now"):
		out["st"] = str(node.get_meta(&"way_now")[2])
		out["at"] = Vector2(node.position.x, node.position.z)
		return out
	var phase := day_phase() - late                            # (a town without a dock: its boat is not drawn at sea, but its hours are known)
	out["st"] = BoatRoutes.state(phase, S) if bool(r.get("sails", true)) else "moored"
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


## UI5: the same for an outpost's boat: {"st": "home" / "out" / "camp" / "back" (Outposts.at), "at", "there", "home": seconds from now, "leaves": the same, "way"}. {} = its town has no dock.
func outpost_now(s: Dictionary) -> Dictionary:
	var ab := outpost_ends(s)
	if ab.is_empty():
		return {}
	var key := "outpost:" + str(s.at)
	var pa := moorings().spot(key) if land == "island" else {}
	var way := sea_path(ab[0], ab[1]) if pa.is_empty() else moorings().course_to(key, pa, ab[1])
	if int(s.outpost.workers) <= 0:                            # (nobody to take there: it does not sail)
		return {"st": "home", "at": pa.get("at", ab[0]), "idle": true, "way": way}
	var H := Outposts.hours(str(s.outpost.boat), BoatRoutes.length(way))
	var day_s := float(Coin.cfg.rent.every_seconds)
	var out := {"leaves": float(H.out[0]) * day_s - Coin.clock, "there": float(H.out[1]) * day_s - Coin.clock, "home": float(H.home[1]) * day_s - Coin.clock, "way": way}
	var w := Outposts.at(way, day_phase(), H, str(s.outpost.boat))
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
		r["go"] = SeaSpeed.route_day(str(r.boat), BoatRoutes.length(c), float(Coin.cfg.rent.every_seconds), late)
		r.go["late"] = late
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


## "4 stone and 20 coin", or "" when it has everything. What is on its way there by boat is taken off.
func site_wants(tid: int) -> String:
	var w := site_wants_left(tid)
	var bits := PackedStringArray()
	for g in w:
		bits.append("%d %s" % [int(w[g]), g])
	return " and ".join(bits)


## UI1: the same as numbers: {"stone": n, "coin": n}, only what is still wanted.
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
	for g in ["stone", "coin"]:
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
		if da == null or Routes.is_land(r):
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
			phase = maxf(0.0, day_phase() - later)   # E3: or later, if the way is clear then
		var st := BoatRoutes.state(phase, S) if bool(r.get("sails", true)) else "moored"   # N34: on the days between two sailings it stays at home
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
		course = boat_ways().way("route:%d" % int(r.id), leg, course)   # E3: to the right of its middle
		var steered := course.size() > 2 or SeaLanes.is_set()
		if steered:
			off = 1.0
			way = [a, course[1], course[-2], b]
		var at := a
		var head: Vector2 = (way[1] - a).normalized() if off > 0.0 else (b - a).normalized()
		var along := -1.0
		var berths := not pa.is_empty() and not pb.is_empty()
		var B := _bend_to(course, st == "back", pa if st == "back" else pb, str(r.boat), ["route:%d" % int(r.id), "visit:%d" % int(r.id)]) if berths and (st == "out" or st == "back") else {}   # N35
		if st == "out":
			along = ComesIn.behind(B, (phase - float(S.out_from)) / maxf(0.001, float(S.out_to) - float(S.out_from)), float(S.gather), (float(S.out_to) - float(S.out_from)) * float(Coin.cfg.rent.every_seconds), BoatRoutes.length(course), str(r.boat))   # N35
		elif st == "fishing":
			at = b
			head = (b - way[2]).normalized() if off > 0.0 else head
		elif st == "back":
			along = 1.0 - ComesIn.behind(B, (phase - float(S.back_from)) / maxf(0.001, float(S.back_to) - float(S.back_from)), float(S.gather), (float(S.back_to) - float(S.back_from)) * float(Coin.cfg.rent.every_seconds), BoatRoutes.length(course), str(r.boat))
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
			head = moorings().heading(course, at, head, st, pa if B.is_empty() or st == "out" else {}, pb if B.is_empty() or st == "back" else {})
			if along >= 0.0:                                       # N35: on a wide bend into the one it comes to
				var p := _on_bend(B, course, along, st == "back", at, head)
				at = p[0]
				head = p[1]
			lies = "a" if st == "moored" else ("b" if st == "fishing" else "")
		var sails := "Afloat" if lies != "" else "Sailing"
		var one = _route_boats.get(int(r.id))
		if one != null and is_instance_valid(one) and BigBoats.is_new(one):   # T2: one and the same boat at sea and at both its berths: only the ropes change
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
		var dawn: bool = hoists and st == "moored" and day_phase() >= float(Hoist.cfg.dawn)
		if dawn:                                                  # tomorrow's load stands ready on the pier while it is still dark
			rload[str(r.good)] = maxi(int(r.last), int(r.waiting))
		if hoists and st == "fishing" and pb.how == "deck":       # it is not empty at once: what it brought comes off a lift at a time
			HoistShow.of(node, "route:%d" % int(r.id)).stow("off", {str(r.good): maxi(int(r.last), int(r.waiting))})
		else:
			if hoists and st == "back":
				HoistShow.of(node, "route:%d" % int(r.id)).stow("off", {})
			_show_cargo(node, str(Routes.cfg.boats[r.boat].get("model", r.boat)), rload)
		var tf := Transform3D(Basis(Vector3.UP, atan2(head.x, head.y)), Vector3(at.x, 0.0, at.y))
		if lies_known and steered:                                # N35: it touches, and rocks
			tf = _touches(node, tf, ((phase - float(S.out_to)) if st == "fishing" else (phase - float(S.back_to))) * float(Coin.cfg.rent.every_seconds) if st == "fishing" or st == "moored" else -1.0)
		if move_boat.is_valid():
			move_boat.call(node, tf)
		else:
			node.transform = tf
		if not _sails(node, tf, st != "back" and st != "out"):    # T2
			pass
		elif st == "back":
			_under_sail(node, "route:%d" % int(r.id), tf, st, phase, S.back_from, S.back_to, course, S.gather, _lane(course) if lies_known else 0.0, _lane(course, true) if lies_known else 0.0)
		else:
			_under_sail(node, "route:%d" % int(r.id), tf, st if st == "out" else "", phase, S.out_from, S.out_to, course, S.gather, _lane(course) if lies_known else 0.0, _lane(course, true) if lies_known else 0.0)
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
		var w := TradePost.ship_at(phase)
		if int(post.days) != int(TradePost.cfg.ship.every_days) - 1 or str(w.state) == "away":
			continue
		var W := trade_ship_way(tid)
		if W.is_empty():
			continue
		var out: Vector2 = W.out
		var way: PackedVector2Array = W.way                      # K2: in and out round the land; E3: each on its own side
		var at := way[way.size() - 1]
		var head := -out
		if str(w.state) == "in":
			var ci := SeaLanes.along(boat_ways().way("ship:%d" % tid, "out", way), smoothstep(0.0, 1.0, float(w.t)))
			at = ci.at
			head = ci.heading
		elif str(w.state) == "out":
			var co := SeaLanes.along(boat_ways().way("ship:%d" % tid, "back", way), 1.0 - smoothstep(0.0, 1.0, float(w.t)))
			at = co.at
			head = -(co.heading as Vector2)
		elif str(w.state) == "docked":
			head = Vector2(-out.y, out.x)                          # broadside to the dock's end
		if str(w.state) == "in" and ComesIn.on():                  # N35: it comes round to lie so while it is still under way
			var cw := boat_ways().way("ship:%d" % tid, "out", way)
			var lies := {"at": cw[-1], "yaw": atan2(-out.y, out.x), "how": "deck"}
			var B := _bend_to(cw, false, lies, "leudo", ["ship:%d" % tid])
			var u := ComesIn.old_share(B, smoothstep(0.0, 1.0, float(w.t)), BoatRoutes.length(cw))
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
		if not _trade_ships.has(tid) or not is_instance_valid(_trade_ships[tid]):
			var ship := PropKit.add(self, "leudo", Vector3(at.x, 0.0, at.y), 0.0, "Sailing")
			if ship == null:
				continue
			ship.name = "TradingShip_%d" % tid
			_trade_ships[tid] = ship
			if float_boat.is_valid():
				float_boat.call(ship)
		var node: Node3D = _trade_ships[tid]
		var sload := {}                                          # K4: it comes with what the town imports and leaves with what it exports
		for g in (post.get("import", {}) if str(w.state) == "in" else post.get("export", {})):
			sload[g] = 10
		node.set_meta(&"crew_key", "ship:%d" % tid)
		var ship_hoists := Hoist.on() and BigBoats.is_new(node)   # T3-hoist: what it brings comes off first, then it takes on the rest
		if ship_hoists:
			var h := HoistShow.of(node, "ship:%d" % tid)
			var both: bool = not (post.get("import", {}) as Dictionary).is_empty() and not (post.get("export", {}) as Dictionary).is_empty()
			var most := int(Hoist.cfg.ship[0 if both else 1])
			var brings := {}
			var takes := {}
			for g in post.get("import", {}):
				brings[g] = 40
			for g in post.get("export", {}):
				takes[g] = 40
			h.stow("off", {} if str(w.state) == "out" else brings, most, false)
			h.stow("on", {} if str(w.state) == "in" else takes, most, false)
		else:
			_show_cargo(node, "leudo", sload)
		node.set_meta(&"lies", str(w.state) == "docked")          # Y1
		var t := Transform3D(Basis(Vector3.UP, atan2(head.x, head.y)), Vector3(at.x, 0.0, at.y))
		if move_boat.is_valid():
			move_boat.call(node, t)
		else:
			node.transform = t
		if not _sails(node, t, str(w.state) != "in" and str(w.state) != "out"):   # T2
			pass
		elif str(w.state) == "in":                                # from the open sea, its sail set
			_under_sail(node, "ship:%d" % tid, t, "out", phase, S.in_from, S.in_to, way, 0.0, -1.0, 0.0)
		else:
			_under_sail(node, "ship:%d" % tid, t, "back" if str(w.state) == "out" else "", phase, S.out_from, S.out_to, way, 0.0, -1.0, 0.0)
		if str(w.state) == "docked":                              # T3-hoist
			var sday := float(Coin.cfg.rent.every_seconds)
			_berthed(node, "ship:%d" % tid, t, (phase - float(S.in_to)) * sday, (float(S.out_from) - float(S.in_to)) * sday, true, true)
		elif ship_hoists:
			var sday := float(Coin.cfg.rent.every_seconds)
			var lies_at := way[way.size() - 1]
			_berthed(node, "ship:%d" % tid, t, INF, 0.0, false, false, _sea_leg((phase - float(S.out_from)) * sday if str(w.state) == "out" else INF, (float(S.in_to) - phase) * sday if str(w.state) == "in" else INF,
				{"at": lies_at, "yaw": atan2(-out.y, out.x), "how": "deck"}))
	for tid in _trade_ships.keys():
		if not live.has(tid):
			if is_instance_valid(_trade_ships[tid]):
				_trade_ships[tid].queue_free()
			_trade_ships.erase(tid)


## H2: is there open, deep water here for a round net of this radius: no rock, no breakwall or pier? Asked when a boat comes to its place.
func net_room(p: Vector2, wide: float) -> bool:
	for r in SeaRocks.all:
		if absf(float(r.p.x) - p.x) < 9.0 and (r.p as Vector2).distance_to(p) < wide + float(r.s) * 0.6 and not SeaRocks.cleared.has(int(r.id)) and not SeaRocks.aside.has(int(r.id)):
			return false
	for i in 9:
		var q := p + (Vector2.from_angle(TAU * i / 8.0) * wide if i < 8 else Vector2.ZERO)
		if height(q.x, q.y) > -float(NetThrow.cfg.boat.deep) or in_sea_block(q):
			return false
	return true


## T1 (Test tools "New big boats"): every tartana and leudo is drawn again, wherever it is.
func redraw_big_boats() -> void:
	for d: Dictionary in [_route_boats, _outpost_boats, _voyage_boats, _trade_ships]:
		for k in d.keys():
			if is_instance_valid(d[k]):
				(d[k] as Node).queue_free()
		d.clear()
	_moored_sig = ""
	_boats_sig = ""
	_draw_boats()


## Move every fishing boat to where it is at this time of day (C1; BoatRoutes has the rule).
func _sail_boats() -> void:
	var S := fish_hours()
	var phase := day_phase()
	var secs := Coin.clock
	var real := 0.0 if secs == _sailed_at else get_process_delta_time()   # H1: the crew rows in real seconds, and stops while the game is paused
	var was := _sailed_at
	var day_len := FishingDay.day_s()
	_sailed_at = secs
	var S0 := S
	if not NetShow.open.is_valid():                           # H2: where a round net can be thrown
		NetThrow.ready()
		NetShow.open = net_room
	var own := FishingDay.on()                                 # H1: each boat its own hours, home when its fish lands
	fishing_day().look()
	for boat in boats_node.get_children():
		if not boat.has_meta("sails") or not bool(boat.get_meta("sails")):
			continue
		S = boat_hours(boat, S0)
		if S.is_empty():                                        # (no time for a trip today)
			S = S0.duplicate()
			S.merge({"out_from": 2.0, "out_to": 2.0, "back_from": 2.0, "back_to": 2.0}, true)
		var t0: Transform3D = boat.get_meta("t0")
		var yaw0 := t0.basis.get_euler().y
		var ph := phase
		if boat.has_meta("night"):                              # F4: out from dusk to dawn, the lamp lit
			ph = Trades.night_phase(phase, S) if not own else phase
			var lit := Trades.lampara_lit(phase)
			for nm in ["LamparaGlow", "LamparaLight", "LamparaHalo"]:
				var n := boat.get_node_or_null(nm)
				if n != null:
					n.visible = lit
		if own and phase + 1.0 < float(S.back_to) + 0.01:       # H1: a trip that began last evening
			ph = phase + 1.0
		var on_land: BeachHaulShow = boat.get_meta("haul") if boat.has_meta("haul") else null
		if on_land != null:                                     # P2: they pull it up the beach in heaves, and push it down in the morning
			var it: GozzoNew = boat.get_meta("crew") if boat.has_meta("crew") else null
			var kept := it != null and it.behind() and ph > float(S.back_from)
			if kept:
				boat.set_meta("late", true)
			if not kept and on_land.go(S, ph, day_len, it, real, (secs - was) / real if real > 0.0 and secs > was else 1.0, boat.has_meta("late"), _haul_move):
				if boat.has_meta("late") and on_land.there:
					boat.remove_meta("late")
				continue
			if float(boat.get_meta("ramp_u", 0.0)) < 1.0:
				boat.set_meta("ramp_u", 1.0)
				if dry_boat.is_valid():
					dry_boat.call(boat, 0.0)
			ph = float(BoatRoutes.ramp(ph, S).phase)
		elif boat.has_meta("ramp"):                             # R9: down the ramp in the morning, hauled back up in the afternoon
			var rp := BoatRoutes.ramp(ph if own else phase, S)
			var late: bool = boat.has_meta("crew") and (boat.get_meta("crew") as GozzoNew).behind()
			if late and ph > float(S.back_from):
				boat.set_meta("late", true)
			if float(rp.u) < 1.0 and not late:
				if boat.has_meta("late"):                          # H2: it had to wait for its net: hauled up now, in a second or so, not put there
					rp.u = maxf(float(rp.u), float(boat.get_meta("ramp_u", 0.0)) - real * float(NetThrow.cfg.boat.hauled))
					if float(rp.u) <= 0.0:
						boat.remove_meta("late")
				_pose_ramp_boat(boat, float(rp.u))
				if boat.has_meta("crew"):
					(boat.get_meta("crew") as GozzoNew).sail("moored" if float(rp.u) <= 0.0 or own else "slide", boat.get_meta("home"), yaw0, boat.get_meta("home"), real)
				continue
			if float(boat.get_meta("ramp_u", 0.0)) < 1.0:
				boat.set_meta("ramp_u", 1.0)
				if dry_boat.is_valid():
					dry_boat.call(boat, 0.0)
			ph = float(rp.phase)
		var spot: Vector2 = S.get("spot", boat.get_meta("spot"))
		var course: PackedVector2Array = S.get("way", boat.get_meta("way", PackedVector2Array()))
		if course.size() < 2:
			course = PackedVector2Array([boat.get_meta("home"), spot])
		course = boat_ways().way(BoatWays.key_of(boat), "out" if ph < float(S.back_from) else "back", course)   # E3
		var toss: TossShow = boat.get_meta(&"toss") if boat.has_meta(&"toss") else null
		# Y8: the rules look twice a second whether a boat is home, and send the fish off then: until that moment its crew is still aboard, so that nobody is gone meanwhile (nothing in the rules waits for this)
		var held := StepAshore.waits((float(S.back_to) + float(S.get("rests", 0.0))) * day_len) / day_len if on_land == null and not boat.has_meta("ramp") and float(S.back_to) < 2.0 else 0.0
		var at_ph := ph                                         # T5: a boat whose rope is tossed on to a bollard glides in slower than its course has it, and is home at the same second
		if toss != null:
			at_ph = toss.when(S, ph, day_len, course, (secs - was) / real if real > 0.0 and secs > was else 1.0, held)
		var sort := "tartana" if boat.has_meta(&"big_boat") else "gozzo"
		var ends := _comes_home(ph, S, course, boat, yaw0, sort)      # N35: how its way home ends; and every other boat loses its way before its place, too
		if on_land == null and not boat.has_meta("ramp"):
			at_ph = ComesIn.when(ends, at_ph, float(S.back_from), float(S.back_to), day_len, float(S.get("gather", 0.0)), BoatRoutes.length(course), sort, at_ph != ph)
		var w := BoatRoutes.at(at_ph, boat.get_meta("home"), yaw0, spot, S, secs, course, float(boat.get_meta("first", 0.0)) if ends.is_empty() else -20.0)
		var bends := _comes_in(w, ends, course, yaw0, float(S.get("rounds", 0.0)))
		if str(w.state) == "moored" and boat.has_meta("crew") and (boat.get_meta("crew") as GozzoNew).behind():
			w["state"] = "back"                                  # H2: it had to wait for its net and is not home yet
		var tar: TarNet = _tar_net(boat)                        # T3-net
		if str(w.state) == "moored" and tar != null and tar.behind():
			w["state"] = "back"
		var tidies := float(S.get("rests", 0.0))                # Y2: at a quay without a toss it lies at its place, and its crew is still aboard for a while
		var fast_at := float(S.back_to) + tidies * float(Berthing.cfg.tidies.rope) if tidies > 0.0 else 0.0
		tidies += held
		tidies = float(S.back_to) + tidies if tidies > 0.0 and str(w.state) == "moored" and ph >= float(S.back_to) and ph < float(S.back_to) + tidies else 0.0
		if tidies > 0.0:
			w["state"] = "back"
		if on_land == null and not boat.has_meta("ramp"):       # Y8: they fade out in the last half second before they step ashore, and in as they leave
			if _sea_fast > 0.01:
				_step_fast = _sea_fast                              # (kept in a pause: they stay as they are then)
			var kept_ := tar != null and tar.behind() or boat.has_meta("crew") and (boat.get_meta("crew") as GozzoNew).behind()
			var much := 1.0 if kept_ else StepAshore.aboard((ph - float(S.out_from)) * day_len / _step_fast, (float(S.back_to) + float(S.get("rests", 0.0)) + held - ph) * day_len / _step_fast, _step_fast)
			if boat.has_meta("crew"):
				(boat.get_meta("crew") as GozzoNew).fade(much)
			elif boat.has_meta(&"sailing"):
				(boat.get_meta(&"sailing") as SailingBoat).fade(much)
		var rope := boat.get_node_or_null("MooringLine")       # M1: cast off while it is out
		if rope != null:
			rope.visible = str(w.state) == "moored" or tidies > 0.0 and ph >= fast_at and not (toss != null and toss.busy())
		var t := Transform3D(Basis(Vector3.UP, float(w.yaw) - yaw0) * t0.basis, Vector3((w.at as Vector2).x, t0.origin.y, (w.at as Vector2).y))
		if boat.has_meta("crew"):                               # H1: the man rows it; it runs on a little after each pull
			var crew: GozzoNew = boat.get_meta("crew")
			if toss != null:
				toss.tell(str(w.state) == "moored")
			crew.turns = bends
			crew.rowing.backs = on_land != null and str(w.state) == "out"   # P2: off a beach or a ramp he takes the oars at once and backs away with them
			var st := "turn" if bool(w.get("turning", false)) else str(w.state)
			var until_ := float(S.back_from)                       # H2: how long until it has to leave its ground (or is there)
			if S.has("gather"):
				until_ -= float(S.turn) * (1.0 - float(NetThrow.cfg.boat.over_turn))
			if S.has("gather") and st == "turn" and ph < until_ and crew.behind_or_busy():
				st = "fishing"                                  # he still lays his net away: the boat comes round a little later
			var runs := crew.sail(st, w.at, float(w.yaw), boat.get_meta("home"), real, crew.time_left(ph, float(S.out_to) if st == "out" else until_, real, phase, st == "out", until_ - float(S.out_to)))
			if tidies == 0.0:                                     # (Y2: it lies still at the quay while they tidy up)
				t.origin += t.basis.z * runs
			if crew.net != null and str(w.state) != "moored":     # H2: it lies still while he throws his net, and waits until the net is in
				t = crew.net.place(t, st, real)
			if toss != null:
				toss.show(t, _sea_eye)
		if tar != null:
			_tar_boat = boat
			t = _tar_works(tar, t, w, S, ph, real)
			_tar_boat = null
		if on_land != null:                                     # P2: it does not stop where its course ends: it comes on in
			t.origin += Vector3(on_land.dir.x, 0.0, on_land.dir.y) * on_land.ahead
		elif not boat.has_meta("ramp"):
			t = _touches(boat, t, (ph - float(S.back_to)) * day_len)
		if move_boat.is_valid():
			move_boat.call(boat, t)
		else:
			boat.transform = t
		if boat.has_meta(&"big_boat"):                          # the bow rope of a fishing tartana is tossed ashore at a quay
			_tosses(boat, moorings().spot(BoatWays.key_of(boat)), (float(S.back_to) - ph) * day_len if ph > float(S.back_from) and not (tar != null and tar.behind()) else INF, t)
		if boat.has_meta(&"sailing"):
			var sb: SailingBoat = boat.get_meta(&"sailing")
			sb.stays = tidies > 0.0
			if sb.net != null:
				sb.fish(not sb.rests(t.origin, str(w.state) == "moored", _sea_planes))
		if _sails(boat, t, str(w.state) == "moored"):           # T2: a tartana sails out and home
			var back := str(w.state) == "back"
			_under_sail(boat, BoatWays.key_of(boat), t, "" if str(w.state) == "moored" or tidies > 0.0 else str(w.state), ph, S.back_from if back else S.out_from, S.back_to if back else S.out_to,
				course, float(S.get("gather", 0.0)), float(boat.get_meta("first", 0.0)), -1.0)


## N35 (28 Dec 2026): how the way home of a fishing boat ends: its wide bend (scripts/comes_in.gd), or {}.
func _comes_home(ph: float, S: Dictionary, course: PackedVector2Array, boat: Node3D, yaw0: float, sort: String) -> Dictionary:
	if ph <= float(S.back_from) or ph >= float(S.back_to) or course.size() < 3:
		return {}
	var key := BoatWays.key_of(boat)
	return _bend_to(course, true, {"at": course[0], "yaw": yaw0, "how": str(moorings().spot(key).get("how", "ramp"))}, sort, [key])


## The bend into this berth at the end of a course, or at its beginning (home) for a boat that comes home on it.
func _bend_to(course: PackedVector2Array, home: bool, sp: Dictionary, sort: String, own: Array) -> Dictionary:
	if sp.is_empty() or course.size() < 2 or not ComesIn.on():
		return {}
	var way := course
	if home:
		way = course.duplicate()
		way.reverse()
	return ComesIn.into(self, way, sp, sort, own)


## A fishing boat on that bend: puts it there in `w` (BoatRoutes.at). Gives back how sharply it turns, in degrees each metre (+ = to its port).
func _comes_in(w: Dictionary, B: Dictionary, course: PackedVector2Array, yaw0: float, rounds: float) -> float:
	if B.is_empty() or str(w.state) != "back" or not w.has("u"):
		return 0.0
	var long := BoatRoutes.length(course)
	var left := float(w.u) * long
	if left > float(B.long):
		return 0.0
	w.merge(ComesIn.pose(B, left, BoatRoutes.points(course, float(B.long) / long, true, yaw0, -20.0, rounds)), true)
	return ComesIn.turns(B, left)


## The same for the boats that sail (routes, outposts, the trading ship, boats sent out): [where it is, how it points]. along: the share of the course that is behind it, seen from
## where it began; home: it comes back to there.
func _on_bend(B: Dictionary, course: PackedVector2Array, along: float, home: bool, at: Vector2, head: Vector2) -> Array:
	var long := BoatRoutes.length(course)
	var left := (along if home else 1.0 - along) * long
	if B.is_empty() or left > float(B.long):
		return [at, head]
	var off := (SeaLanes.along(course, float(B.long) / long if home else 1.0 - float(B.long) / long).heading as Vector2) * (-1.0 if home else 1.0)
	var p := ComesIn.pose(B, left, atan2(off.x, off.y))
	return [p.at, Vector2(sin(p.yaw), cos(p.yaw))]


## N35: it has come to its place `since` seconds of the day ago (below 0: not yet): it rocks a little, and comes off again by a hand's breadth.
func _touches(boat: Node3D, t: Transform3D, since: float) -> Transform3D:
	var r := ComesIn.rock(since / _sea_fast, _sea_fast) if since >= 0.0 else Vector2.ZERO
	if r == Vector2.ZERO and not boat.has_meta(&"rocks"):
		return t
	var sb: SailingBoat = boat.get_meta(&"sailing") if boat.has_meta(&"sailing") else null
	if lean_boat.is_valid():
		lean_boat.call(boat, (sb.leaned if sb != null else 0.0) + r.x)
	if r == Vector2.ZERO:
		boat.remove_meta(&"rocks")
	else:
		boat.set_meta(&"rocks", true)
	t.origin -= t.basis.z.normalized() * r.y
	return t


## 26 Dec 2026: the toss of a tartana or a leudo (scripts/big_toss.gd) for one frame. sp: the berth she comes to or lies at; left: seconds of the game's day until she is there (below 0: since; INF: she lies
## there from before, or leaves). Asked before the crews are drawn, for one of them does it.
func _tosses(boat: Node3D, sp: Dictionary, left: float, t: Transform3D) -> void:
	var B := BigToss.numbers()
	if left < INF and left > float(B.ahead):
		left = INF
	var toss: BigToss = moorings().big_toss(boat, sp) if left < INF else (boat.get_meta(&"big_toss") if boat.has_meta(&"big_toss") else null)
	if toss != null:
		toss.go(left, _sea_fast, t, _sea_eye)
	if boat.has_meta(&"sailing"):
		(boat.get_meta(&"sailing") as SailingBoat).away(toss.away if toss != null else 1.0)


## T3-net: the net of a fishing tartana (scripts/tar_net.gd), or null. One that was put away (the switch) lets go of its boat at once.
func _tar_net(boat: Node3D) -> TarNet:
	if not boat.has_meta(&"sailing") or str(boat.get_meta(&"big_boat")) != "tartana":
		return null
	var sb: SailingBoat = boat.get_meta(&"sailing")
	if not TarNet.on() or not FishingDay.on():
		if sb.net != null:
			sb.net.stop()
			sb.fish(true)
			sb.net = null
		return null
	if sb.net == null:
		TarNet.ready()
		TarShow.ready()                                        # (0.07 s once: now, as the boats are made, and not when the eye first comes near one)
		TarNet.room = tar_room
		sb.net = TarNet.new()
		sb.net.own = sb._own
	return sb.net


## T3-net: one frame of its work: where the boat is drawn. Seconds as they really go by: the day's, over the speed of the game.
func _tar_works(net: TarNet, t: Transform3D, w: Dictionary, S: Dictionary, ph: float, real: float) -> Transform3D:
	var day := FishingDay.day_s() / _sea_fast
	var until := float(S.back_from) - minf(float(S.get("turn", 0.0)), 0.4 * (float(S.back_from) - float(S.out_to)))
	var there := str(w.state) == "fishing" and not bool(w.get("turning", false))
	if str(w.state) == "moored":
		net.sorted = -1.0                                      # home: every fish is in its crate
	NetShow.tick(real)
	net.soon = str(w.state) == "out" and (float(S.out_to) - ph) * day < float(TarNet.cfg.when.up)
	var spot: Vector2 = S.get("spot", Vector2.INF) if str(w.state) == "out" else Vector2.INF
	return net.place(t, there, (until - ph) * day, (ph - float(S.out_to)) * day, real, _sea_fast, spot)


var _tar_boat: Node3D                    # whose net is looked at just now (it is not in its own way)
## T3-net: may a tartana lie here with this yaw, its net out to port, and drift so many metres to starboard: deep water without rocks, piers and breakwalls,
## no other boat there and none that fishes there? Asked when it comes to its ground.
func tar_room(p: Vector2, yaw: float, drift: float) -> bool:
	var B: Dictionary = TarNet.cfg.boat
	var port := Vector2(cos(yaw), -sin(yaw))
	var bow := Vector2(sin(yaw), cos(yaw))
	var out := float(B.clear)
	var beam := float(B.beam) + drift
	for r in SeaRocks.all:
		var d: Vector2 = (r.p as Vector2) - p
		if absf(d.x) < 24.0 and absf(d.y) < 24.0 and not SeaRocks.cleared.has(int(r.id)):
			var q := Vector2(d.dot(port), d.dot(bow))
			if q.distance_to(q.clamp(Vector2(-beam, -out), Vector2(out, out))) < float(r.s) * 0.6:
				return false
	for x in [out, out * 0.5, 0.0, -beam]:
		for z in [-out, -out * 0.5, 0.0, out * 0.5, out]:
			var q: Vector2 = p + port * x + bow * z
			if height(q.x, q.y) > -float(B.deep) or in_sea_block(q):
				return false
	for o in boats_node.get_children():
		if o.is_queued_for_deletion() or not bool(o.get_meta("sails", false)):
			continue
		var at := Vector2(o.position.x, o.position.z)
		var ground: Vector2 = boat_hours(o, fish_hours()).get("spot", at)
		if o == _tar_boat:                                       # (itself)
			continue
		if minf(at.distance_to(p), ground.distance_to(p)) < float(B.apart):
			return false
	return true


## T2: the new tartane and leudi under sail (scripts/sailing.gd says how, sailing_boat.gd draws it). Once a frame, before the boats are moved:
## how long this frame is for a sail and for the men (nothing while the game is paused), and what the camera sees.
var _sea_real := 0.0
var _sea_game := 0.0
var _sea_fast := 1.0
var _step_fast := 1.0                    # Y8: the same, kept while the game is paused
var _sea_secs := -1.0
var _sea_eye := Vector3.ZERO
var _sea_planes := []
func _sea_clock(delta: float) -> void:
	_sea_real = 0.0 if Coin.clock == _sea_secs else delta
	_sea_secs = Coin.clock
	_sea_fast = maxf(0.01, float(Play.cfg.arrivals.speeds.get(Growth.speed, 1.0)))
	_sea_game = _sea_real * _sea_fast
	SailingBoat.clock += _sea_real
	BigBoats.tick(_sea_real)
	var cam := get_viewport().get_camera_3d()
	_sea_planes = cam.get_frustum() if cam else []
	if cam:
		_sea_eye = cam.global_position


## Is there anything to work out for this boat in this frame? Asked first, before its way is looked at: most boats of a town at any moment lie
## tied up, are out of the picture or so far off that one frame in three is enough (T2, 25 Dec).
func _sails(node: Node3D, t: Transform3D, tied: bool) -> bool:
	if not node.has_meta(&"sailing"):
		return node.has_meta(&"big_boat")
	var b: SailingBoat = node.get_meta(&"sailing")
	return not (b.rests(t.origin, tied, _sea_planes) or b.waits(t.origin, _sea_game, _sea_real, _sea_eye))


## A new tartana or leudo and what it is doing (after _sails()). t: where it is; doing: "" tied up, "out" or "back" along its course (on its way back from the
## course's end to its beginning), "fishing" lying at its ground; phase: now, from .. to: when that leg begins and ends, in parts of the day;
## gather: as FishTrips.gone; first, last: metres of the lane out of the berth at the course's beginning and at its end, below 0 = there is no berth.
func _under_sail(node: Node3D, key: String, t: Transform3D, doing: String, phase: float, from: float, to: float, course: PackedVector2Array, gather: float, first: float, last: float) -> void:
	var b := SailingBoat.of(node, key)
	if b == null:
		return
	var W := {"tied": doing == "", "lying": doing == "fishing", "stays": b.stays}
	if doing == "out" or doing == "back":
		var day := float(Coin.cfg.rent.every_seconds)
		var asks := [from, to, course, gather, first, last, doing]
		if b.leg != asks:                                        # (the two marks of a leg are looked for once)
			b.leg = asks
			b.marks = Sailing.leg(0.0, (to - from) * day, BoatRoutes.length(course), gather, first if doing == "out" else last, last if doing == "out" else first,
				"" if doing == "out" and key.begins_with("fish") else str(node.get_meta(&"big_boat", "gozzo")))
		var gone := (phase - from) * day
		W["since"] = b.marks.x + gone
		W["until"] = b.marks.y - gone
	var lean := b.work(t, W, _sea_fast, _sea_eye)
	if lean != b.leaned and (absf(lean - b.leaned) > 0.0004 or lean == 0.0) and lean_boat.is_valid():
		b.leaned = lean
		lean_boat.call(node, lean)


## How long the lane out of a berth is: the first piece of a course (or the last), as Mooring.heading has it.
static func _lane(course: PackedVector2Array, at_end := false) -> float:
	if course.size() < 3:
		return 0.0
	return course[-1].distance_to(course[-2]) if at_end else course[0].distance_to(course[1])


## T1: the catch aboard each fishing tartana as crates of fish on its deck, as it goes up while the boat fishes; none once it has landed. The
## same numbers as boats_catch() shows. Looked at twice a second; drawn again only when another crate is full (Cargo.signature).
var _catch_t := 0.0
func _show_catch(delta: float) -> void:
	_catch_t -= delta
	if _catch_t > 0.0 or not BigBoats.on():
		return
	_catch_t = 0.5
	if Hoist.on():                                             # T3-hoist: what was put down on a pier is fetched when nobody looks
		Hoist.ready()
		HoistShow.tidy(get_tree(), _sea_planes, day_phase() >= float(Hoist.cfg.dawn) - 0.03)
	var by := {}
	var big := {}                                              # boat -> what is aboard
	for boat in boats_node.get_children():
		if boat.has_meta("house") and not boat.is_queued_for_deletion():
			(by.get_or_add(str(boat.get_meta("house")), []) as Array).append(boat)
			if BigBoats.is_new(boat):
				big[boat] = {}
	if big.is_empty():
		return
	var hour := live_hour()
	var brought := {}                                          # T3-net: SailingBoat -> [fish, tuna] of this trip
	for tid in LiveFish.towns:
		for L in (LiveFish.towns[tid] as Dictionary).get("plan", {}).get("landings", []):
			var bs: Array = by.get(str(L.house), [])
			if not bs.any(func(b): return big.has(b)):
				continue
			var own := FishingDay.on()
			var all := LiveFish.shown(L) if own else LiveFish.aboard(L, hour)
			for i in bs.size():
				var part := all / bs.size() + (1 if i < all % bs.size() else 0)
				var n := LiveFish.aboard(L, hour, fishing_day().catch_hours(bs[i]), part) if own else part
				var sb: SailingBoat = bs[i].get_meta(&"sailing") if bs[i].has_meta(&"sailing") else null
				if sb != null and sb.net != null:                  # T3-net: the fish come up with the net; then they go from the deck into the crates
					if not bool(L.get("landed", false)):
						brought.get_or_add(sb, [0, 0])[1 if str(L.get("good", "fish")) == "tuna" else 0] += part
					n = mini(n, int(floorf(part * sb.net.in_crates())))
				if n > 0 and big.has(bs[i]):
					var g := str(L.get("good", "fish"))
					big[bs[i]][g] = int(big[bs[i]].get(g, 0)) + n
	for boat in big:
		if boat.has_meta(&"sailing"):
			(boat.get_meta(&"sailing") as SailingBoat).catch = brought.get(boat.get_meta(&"sailing"), [0, 0])
		_show_cargo(boat, BigBoats.kind_of(boat), big[boat], true)


## The pier a first click at `first` and a second at `to` would make, and whether it may be built:
## {"why": "" or the reason, "at", "dir", "n", "len", "from": "shore" or "pier", "town", "cost"}.
func pier_plan(first: Vector2, to: Vector2) -> Dictionary:
	Piers.ready()
	var Z: Dictionary = Piers.cfg
	var out := {"why": "", "from": "shore", "town": Towns.active}
	var dock_walk := dock_length() - Piers.head()
	var parent = null
	var wall = null                                          # BW1: the breakwall it starts from
	var lip := 0.0
	var bd := float(Z.start_snap)
	for s in services:
		if str(s.kind) in ["dock", "pier"] and not s.has("site"):
			var dd := Piers.dist(Piers.line_of(s, dock_walk), first)
			if dd <= bd:
				bd = dd
				parent = s
	if parent != null and bd > 0.0 or parent != null and parent.has("lip"):   # BW1: a click on a breakwall means the wall, though a pier starts close by
		var on_wall := breakwalls().at_spot(first, 2.0)
		if not on_wall.is_empty() and (first - (parent.at as Vector2)).dot(parent.get("dir", Vector2.ZERO)) < float(parent.get("lip", 0.0)) + 0.2:
			parent = null
	var at := first
	var dir := Vector2(1, 0)
	var sea := Vector2.ZERO
	if parent != null:
		var j := Piers.join(Piers.line_of(parent, dock_walk), first, to)
		at = j.at
		dir = j.dir
		out.from = "pier"
		out["how"] = str(j.how)
		out.town = int(parent.get("town", 0))
	else:
		var busy := site_busy(first)                         # W1
		if busy != "":
			out.why = busy
			return out
		Breakwall.ready()
		var e := breakwalls().at_spot(first, float(Breakwall.cfg.piers.reach))
		if not e.is_empty() and Breakwall.dist(e[0].pts, first) > float(Breakwall.cfg.width) * 0.5 + 0.3 and (shore_snap(first).ok or not quays().at(first, 0.5).is_empty()):
			e = []                                              # (beside its land end the shore or the quay is meant)
		if not e.is_empty():
			var J := breakwalls().join(e, first, to)
			if J.has("why"):
				out.why = J.why
				return out
			wall = e[0]
			at = J.at
			dir = J.dir
			lip = J.lip
			out.from = "wall"
			out["how"] = str(J.how)
			out["lip"] = lip
			out.town = int(wall.get("town", 0))
			if not bool(e[1].get("to", true)):                    # (it may be built: a lane to the wall can come later)
				out["say"] = breakwalls().words(e[1])
	if parent == null and wall == null:
		var snap := shore_snap(first)
		if not snap.ok:
			out.why = str(Z.words.start)
			return out
		at = snap.at
		sea = snap.dir
		dir = (to - at).normalized() if to.distance_to(at) > 0.5 else sea
	var n := Piers.units((to - at).dot(dir))
	if wall != null:
		n = maxi(n, int(Breakwall.cfg.piers.least_units))
	out["at"] = at
	out["dir"] = dir
	out["n"] = n
	out["len"] = Piers.length(n)
	out["cost"] = Piers.cost(n, parent == null and wall == null)
	var L := {"at": at, "dir": dir, "walk": n * Piers.unit(), "len": Piers.length(n)}
	if land == "island" and not charted_at(at):
		out.why = "That island is not charted yet: send a boat to explore it (click a dock, Boats)."
		return out
	if parent == null and wall == null and dir.dot(sea) < 0.2:                  # along the shore or inland
		out.why = str(Z.words.land)
		return out
	var side := Vector2(-dir.y, dir.x)
	var d0 := float(Z.shore_allow) if parent == null and wall == null else maxf(0.3, lip)
	while d0 <= float(L.len) + 0.01:                            # no part over land
		var hw := (float(Z.walk_width) if d0 <= float(L.walk) else float(Z.head_width)) * 0.5
		for off in [-hw, 0.0, hw]:
			var q: Vector2 = at + dir * d0 + side * float(off)
			if height(q.x, q.y) > float(Z.land_above):
				out.why = str(Z.words.land)
				return out
		d0 += 1.2
	var mine := Piers.shapes(L, 0.0, 0.5)
	for o in services:
		if str(o.kind) == "breakwall" and o.has("pts") and not o.has("site"):   # BW1: over a breakwall no pier goes, nor back into its own
			var off := Piers.shapes(L, 0.0, lip + 1.8) if o == wall else mine
			if Breakwall.shapes(o.pts, 0.2 if o == wall else float(Z.gap)).any(func(b): return off.any(func(a): return Plots._overlap(a, b))):
				out.why = str(Breakwall.cfg.piers.words.own if o == wall else Breakwall.cfg.piers.words.wall)
				return out
			continue
		if Founding.is_site(o):                                  # (W1: over a quay, pier or breakwall still being built nothing may be laid either)
			continue
		var theirs := []
		var words := str(Z.words.building) % str(Households.cfg.services.get(str(o.kind), {}).get("name", o.kind))
		if str(o.kind) in ["dock", "pier"]:
			theirs = Piers.shapes(Piers.line_of(o, dock_walk), float(Z.gap) if o != parent else 0.0)
			words = str(Z.words.pier) % str(o.kind)
		elif HarbourSite.is_one(o) and str(o.kind) != "slipway":
			theirs = Quay.parts(o.poly) if str(o.kind) == "quay" else Breakwall.shapes(o.pts, float(Z.gap))
		elif Towns.is_well(str(o.kind)) or Towns.is_piazzetta(str(o.kind)):
			continue
		else:
			theirs = [service_shape(o, float(Z.gap))]
		for a in mine:
			for b in theirs:
				if Plots._overlap(a, b):
					out.why = words
					return out
	if land == "island" and SeaLanes.is_set():   # boats must still get out
		var ways := []                                           # every course sailed today, and every dock's own way to the open sea
		for e in boat_ends():
			ways.append([e[0], e[1]])
		for s in services:
			if str(s.kind) == "dock" and not s.has("site"):
				var dl := Piers.line_of(s, dock_walk)
				var berth: Vector2 = (dl.at as Vector2) + (dl.dir as Vector2) * (float(dl.len) + 6.0)
				ways.append([berth, berth + (dl.dir as Vector2) * float(Z.get("open_sea", 150.0))])
		SeaRocks.ignore = true                                   # K1: a rock is never why a pier is refused
		_pier_sig = "-"
		_sync_pier_blocks()
		var open := []                                           # the ways that are open now: only those can be shut by this pier
		for w in ways:
			open.append(SeaLanes.reaches(w[0], w[1]))
		var bays := services.filter(func(s): return s.has("lip") and not s.has("site") and boats_get_in(pier_berth(s), s.dir))   # BW1: nor may it shut the way in to a pier inside a wall
		var polys := _pier_block_polys()
		polys.append_array(Piers.shapes(L, float(Z.course_keep)))
		SeaLanes.set_blocks(polys)
		var shut := bays.any(func(s): return not boats_get_in(pier_berth(s), s.dir))
		if wall != null and not out.has("say"):                  # BW1: a bay with no way in, or one that this pier fills: he is told, and may still have his pier
			var mine_at: Vector2 = at + dir * (float(L.len) + 2.0)
			if not boats_get_in(mine_at, dir):
				out["say"] = str(Breakwall.cfg.piers.words.no_boats)
		for i in ways.size():
			if bool(open[i]) and not SeaLanes.reaches(ways[i][0], ways[i][1]):
				shut = true
		SeaRocks.ignore = false
		_pier_sig = "-"
		_sync_pier_blocks()
		if shut:
			out.why = str(Z.words.course)
			return out
	var b := Towns.book(int(out.town))
	var whose := "the town" if str(b.name) == "" else str(b.name)
	out["short"] = HarbourSite.short_words(out.cost, b.stock, whose)   # W1: only stone or wood is short: it may be begun
	if int(out.cost.wood) > int(b.stock.get("wood", 0)) and not HarbourSite.on():
		out.why = "It needs %d wood and %s has %d." % [int(out.cost.wood), whose, int(b.stock.get("wood", 0))]
	elif int(out.cost.stone) > int(b.stock.get("stone", 0)) and not HarbourSite.on():
		out.why = "It needs %d stone and %s has %d." % [int(out.cost.stone), whose, int(b.stock.get("stone", 0))]
	elif int(out.cost.coin) > int(b.purse):
		out.why = "It costs %d coin and %s has %d." % [int(out.cost.coin), whose, int(b.purse)]
	return out


## Build the pier of this plan: paid for by its town in wood and stone. "" or why not.
func place_pier(plan: Dictionary) -> String:
	if str(plan.why) != "":
		return str(plan.why)
	var tid := int(plan.town)
	var placed := {"kind": "pier", "at": plan.at, "y": 0.0, "dir": plan.dir, "n": int(plan.n), "from": str(plan.from), "town": tid, "level": 1}
	if plan.has("lip"):                                       # BW1
		placed["lip"] = float(plan.lip)
	if str(plan.get("short", "")) != "":           # W1: marked out now, and finished as the materials come
		placed["site"] = HarbourSite.begin(plan.cost)
		var said := begin_site(placed)
		note = said
		if game_ui:
			game_ui.toast(said)
		return ""
	var b := Towns.book(tid)
	var c: Dictionary = plan.cost
	Stock.take(b, "wood", int(c.wood), "building")
	Records.note(int(b.id), "wood", "building", int(c.wood))
	if int(c.stone) > 0:
		if Origins.on:
			Origins.spend(b, int(c.stone))
		Stock.take(b, "stone", int(c.stone), "building")
		Records.note(int(b.id), "stone", "building", int(c.stone))
	if int(c.coin) > 0:
		b.purse = int(b.purse) - int(c.coin)
		Records.note(int(b.id), "coin", "building", int(c.coin))
	placed["paid"] = c.duplicate()
	services.append(placed)
	LastActs.did("built: " + str(placed.kind), placed.at)
	_save_services()
	_sync_pier_blocks()
	_built_out(placed)                                         # fishing houses near it land their catch
	return ""


## The docks and piers of each harbour: [[placed thing, ...], ...]. Joined docks and piers are one harbour.
func harbours() -> Array:
	var things := []
	var lines := []
	for s in services:
		if str(s.kind) in ["dock", "pier"] and not s.has("site"):
			things.append(s)
			lines.append(Piers.line_of(s, dock_length() - Piers.head()))
	var g := Piers.groups(lines)
	var by := {}
	for i in things.size():
		if not by.has(g[i]):
			by[g[i]] = []
		by[g[i]].append(things[i])
	return by.values()


## The harbour this dock or pier is part of: {"things", "metres": deck length in all, "piers": how many}.
func harbour_of(s: Dictionary) -> Dictionary:
	for grp in harbours():
		if grp.has(s):
			var m := 0.0
			var np := 0
			for o in grp:
				m += float(Piers.line_of(o, dock_length() - Piers.head()).len)
				np += 1 if str(o.kind) == "pier" else 0
			return {"things": grp, "metres": m, "piers": np}
	return {"things": [s], "metres": 0.0, "piers": 0}


func _pier_block_polys() -> Array:
	var polys := []
	Breakwall.ready()                                         # v1.277: a save with a breakwall asks this before anything else has read its numbers
	for s in services:
		if str(s.kind) == "pier":                                 # (W1: boats keep off one that is still being built too)
			polys.append_array(Piers.shapes(Piers.line_of(s, 0.0), float(Piers.cfg.course_keep)))
		if str(s.kind) == "breakwall" and s.has("pts"):        # L4: boats sail round a breakwall
			polys.append_array(Breakwall.shapes(s.pts, float(Breakwall.cfg.keep)))
		if str(s.kind) == "quay" and s.has("poly"):            # Q1
			Quay.ready()
			polys.append_array(Quay.parts(s.poly, float(Quay.cfg.boats_keep)))
	polys.append_array(SeaRocks.blocks())                     # K1: and round the big rocks at Cala (not in shut-in checks)
	return polys


## K1: every way a boat must keep: the day's courses, and each dock's, pier's and boat ramp's way to the open sea.
func _sea_ways() -> Array:
	var Z: Dictionary = Piers.cfg
	var ways := []
	for e in boat_ends():
		ways.append([e[0], e[1]])
	for s in services:
		if Founding.is_site(s):                                   # (W1: the way to one still being built is kept open too)
			continue
		if str(s.kind) in ["dock", "pier"]:
			var dl := Piers.line_of(s, dock_length() - Piers.head())
			var berth: Vector2 = (dl.at as Vector2) + (dl.dir as Vector2) * (float(dl.len) + 6.0) if not s.has("lip") else pier_berth(s)
			ways.append([berth, _open_sea(s, berth, dl.dir)])
		elif str(s.kind) == "quay" and s.has("poly"):          # Q3
			var ql := Piers.line_of(s, 0.0)
			var off: Vector2 = (ql.at as Vector2) + (ql.dir as Vector2) * (float(ql.len) + 6.0)
			ways.append([off, off + (ql.dir as Vector2) * float(Z.get("open_sea", 150.0))])
		elif str(s.kind) == "slipway":
			var sd: Vector2 = (s.get("dir", Vector2(1, 0)) as Vector2).normalized()
			var foot: Vector2 = (s.at as Vector2) + sd * 10.0
			ways.append([foot, foot + sd * float(Z.get("open_sea", 150.0))])
	return ways


## Tell the sea lanes where the piers are, when they have changed.
func _sync_pier_blocks() -> void:
	Piers.ready()
	var _fn := FreezeLog.now()
	var sig := ""
	for s in services:
		if str(s.kind) == "pier":
			sig += "%s,%s,%d;" % [str(s.at), str(s.get("dir", Vector2.ZERO)), int(s.get("n", 1))]
	for s in services:                                        # L4: breakwalls block the way too
		if str(s.kind) == "breakwall" and s.has("pts"):
			sig += "w%s;" % str(s.pts)
		if str(s.kind) == "quay" and s.has("poly"):
			sig += "q%d;" % hash(s.poly)
	if SeaRocks.on and land == "island" and not SeaRocks.ignore:   # K1: rocks in the way of what is built go
		SeaRocks.place()
		SeaRocks.update(services, dock_length() - Piers.head())
		sig += SeaRocks.sig()
	var base_sig := sig.trim_suffix(SeaRocks.sig()) if SeaRocks.sig() != "" else sig
	if sig == _pier_sig or not SeaLanes.is_set():
		return
	_pier_sig = sig
	_fn = FreezeLog.fine(" sea: rocks in the way", _fn)
	SeaLanes.set_blocks(_pier_block_polys() if sig != "" else [])
	_fn = FreezeLog.fine(" sea: blocks", _fn)
	if SeaRocks.on and not SeaRocks.ignore and SeaRocks.sig() != "":
		SeaRocks.open_ways(_sea_ways(), func() -> void: SeaLanes.set_blocks(_pier_block_polys()))
		_pier_sig = base_sig + SeaRocks.sig()                  # rocks taken away for the way out: their new count
		FreezeLog.fine(" sea: ways open", _fn)


## H2: while the Pier tool is picked the water round the town in hand is shaded by depth band, so the player
## sees how far out a pier must go: where only a gozzo can lie, where a tartana can, where any boat can.
## Deeper water (beyond shade.out_to) is left clear. Made when first wanted and when the town changes.
func _depth_shade_show() -> void:
	var want: bool = tool == "place" and place_kind == "pier" and land == "island" and Piers.on and berths_on
	if not want:
		if depth_shade:
			depth_shade.visible = false
		return
	Routes.ready()
	var Z: Dictionary = harbour_cfg().berths.shade
	var mid: Vector2 = Towns.book(Towns.active).at if Towns.books.has(Towns.active) and bool(Towns.book(Towns.active).placed) else _hover
	var key := "%s|%s" % [str(mid.snapped(Vector2(8, 8))), str(Z)]
	if depth_shade == null or _depth_shade_for != key:
		if depth_shade:
			depth_shade.queue_free()
		_depth_shade_for = key
		var t_need := Routes.depth_need("tartana")
		var l_need := Routes.depth_need("leudo")
		var cols := [Color(Z.gozzo[0], Z.gozzo[1], Z.gozzo[2], Z.gozzo[3]), Color(Z.tartana[0], Z.tartana[1], Z.tartana[2], Z.tartana[3]), Color(Z.any[0], Z.any[1], Z.any[2], Z.any[3])]
		var cell := float(Z.cell)
		var half := float(Z.get("around", 280.0))
		var lift := float(Z.lift)
		var verts := PackedVector3Array()
		var colours := PackedColorArray()
		var drawn := [0, 0, 0]
		var nn := int(half * 2.0 / cell)
		for j in nn:
			for i in nn:
				var q := mid + Vector2((i + 0.5) * cell - half, (j + 0.5) * cell - half)
				var deep := -height(q.x, q.y)
				if deep < float(harbour_cfg().berths.least_depth) or deep > float(Z.out_to):
					continue
				var band := 0 if deep < t_need else (1 if deep < l_need else 2)
				drawn[band] += 1
				var hc := cell * 0.5
				var v := [Vector3(q.x - hc, lift, q.y - hc), Vector3(q.x + hc, lift, q.y - hc), Vector3(q.x + hc, lift, q.y + hc), Vector3(q.x - hc, lift, q.y + hc)]
				for t in [0, 1, 2, 0, 2, 3]:
					verts.append(v[t])
					colours.append(cols[band])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_COLOR] = colours
		var mesh := ArrayMesh.new()
		if not verts.is_empty():
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		depth_shade = MeshInstance3D.new()
		depth_shade.name = "DepthShade"
		depth_shade.mesh = mesh
		depth_shade.material_override = mat
		depth_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		depth_shade.set_meta("drawn", drawn)
		add_child(depth_shade)
	depth_shade.visible = true


## Give up the first click and start the pier again. False when none was begun.
## W1: what is still being built at a spot, in words ("" = nothing): nothing can start from it yet.
func site_busy(p: Vector2) -> String:
	HarbourSite.ready()
	var s := harbour_site_at(p, float(HarbourSite.cfg.near))
	return "" if s.is_empty() else str(HarbourSite.cfg.words.busy) % str(Households.cfg.services[s.kind].name)


## W1: why a new building may not stand here because of a quay, pier or breakwall still being built ("" = it may): its own ground (`own`), or
## what a dock, ramp or boatyard stretches out towards the sea (`dir`), would lie over it. The spot may be free; it is not once that is finished.
func site_under(kind: String, at: Vector2, dir: Vector2, own: Array) -> String:
	HarbourSite.ready()
	var mine := [own]
	if kind == "dock":
		mine = Piers.shapes(Piers.line_of({"kind": "dock", "at": at, "dir": dir}, dock_length() - Piers.head()), 0.3)
	elif (HarbourSite.cfg.reach as Dictionary).has(kind) and dir != Vector2.ZERO:
		var R: Array = HarbourSite.cfg.reach[kind]
		var d := dir.normalized()
		var side := d.orthogonal() * float(R[2])
		mine = [[at - d * float(R[0]) - side, at - d * float(R[0]) + side, at + d * float(R[1]) + side, at + d * float(R[1]) - side]]
	for s in services:
		if not HarbourSite.is_one(s):
			continue
		var ring := HarbourSiteView.outline(s)
		for q in mine:
			if not Geometry2D.intersect_polygons(PackedVector2Array(q), ring).is_empty():
				return str(HarbourSite.cfg.words.under) % str(Households.cfg.services[s.kind].name)
	for ground in terrace_works():                             # N17
		for q in mine:
			if not Geometry2D.intersect_polygons(PackedVector2Array(q), ground).is_empty():
				return str(HarbourSite.cfg.words.under) % TerraceTool.say("name")
	for ground in stairs().ground():                           # N5
		for q in mine:
			if not Geometry2D.intersect_polygons(PackedVector2Array(q), ground).is_empty():
				return stairs().Own.words("under")
	return ""


## N17: the ground of every terrace that is still being built, as outlines: no lane, plot or building may be planned there before it is finished.
func terrace_works() -> Array:
	var out := []
	for w in (Terraces.walls if Terraces.at_work else []):
		if Terraces.under_way(w):
			out.append_array(Terraces.works_ground(w))
	return out


## W1: the quay, pier or breakwall still being built that a spot is on (or within `near` metres of), or {}.
func harbour_site_at(p: Vector2, near := 0.0) -> Dictionary:
	for s in services:
		if not HarbourSite.is_one(s):
			continue
		match str(s.kind):
			"quay":
				if Quay.away(s.poly, p) <= near:
					return s
			"slipway":                                         # N11
				var ring := RampLaying.outline(s)
				if Geometry2D.is_point_in_polygon(p, ring) or near > 0.0 and PiazzaShape.edge_dist(ring, p) <= near:
					return s
			"breakwall":
				if Breakwall.dist(s.pts, p) <= float(Breakwall.cfg.width) * 0.5 + near:
					return s
			"pier":
				if Piers.dist(Piers.line_of(s, 0.0), p) <= near:
					return s
	return {}


## L4 (v1.221): may a breakwall start here (on the shore, or at the end of a wall already there)? Returns the
## spot it starts at (snapped to the wall's end), or null.
func wall_start(at: Vector2):
	Breakwall.ready()
	if site_busy(at) != "":                              # W1: nothing starts from what is still being built
		return null
	for s in services:
		if str(s.kind) == "breakwall" and s.has("pts") and not s.has("site"):
			for e in [s.pts[0], s.pts[-1]]:
				if (e as Vector2).distance_to(at) <= float(Breakwall.cfg.join_m):
					return e
	for q in quays().standing():                              # G5: on the edge of a quay, towards the water
		if (q.at as Vector2).distance_to(at) > float(q.far) + 4.0:
			continue
		var from := float(Breakwall.cfg.join_m) if Quay.away(q.poly, at) > 0.0 else INF   # (a click anywhere on its paving means the edge in front)
		var spot = null
		for L in Quay.runs(q.poly, q.pts, 0.0, q.get("turns")):
			var e := Quay.nearest(L, at)
			if e[0] <= from:
				from = e[0]
				spot = Quay.spot(L, e[1])[0]
		if spot != null:
			return spot
	return at if wall_ashore(at, height) else null


## BW1: is the Breakwall tool in hand?
func wall_drawing() -> bool:
	return tool == "place" and place_kind == "breakwall"


## BW1: the middle line the clicks make so far, with `to` as the next place if there is one.
func wall_line(to := Vector2.INF) -> Array:
	while wall_bent.size() < wall_pts.size() - 1:             # (corners put there by a check: straight)
		wall_bent.append(false)
	return Breakwall.line(wall_pts, wall_bent) if is_inf(to.x) else Breakwall.line(wall_pts + [to], wall_bent + [quays().curved])


## BW1: the pointer's place; close to the end of a wall that stands it is that end, so that the two meet without a gap.
func wall_here() -> Vector2:
	for s in services:
		if str(s.kind) == "breakwall" and s.has("pts") and not s.has("site"):
			for e: Vector2 in [s.pts[0], s.pts[-1]]:
				if e.distance_to(_hover) <= float(Breakwall.cfg.join_m) * 0.7 and not wall_pts.has(e):
					return e
	return _hover


## L4: why a wall along these corners may not be built ("" = it may), with stone, crossings and harbours checked.
func wall_check(pts: Array, clicks := []) -> String:
	Breakwall.ready()
	var others := []
	for o in services:
		if HarbourSite.is_one(o) and str(o.kind) != "pier":       # W1: nor over what is still being built
			others.append_array(Quay.parts(o.poly) if str(o.kind) == "quay" else Breakwall.shapes(o.pts, 0.5))
			continue
		if Founding.is_site(o) or str(o.kind) in ["breakwall", "quay"] or Towns.is_well(str(o.kind)) or Towns.is_piazzetta(str(o.kind)):
			continue
		if str(o.kind) in ["dock", "pier"]:
			others.append_array(Piers.shapes(Piers.line_of(o, dock_length() - Piers.head()), 0.5))
		else:
			others.append(service_shape(o, 0.5))
	var gone := 0.0
	for i in pts.size() - 1:                                  # G5: not over a quay either; it may start from its edge
		var far := (pts[i] as Vector2).distance_to(pts[i + 1])
		var side := (pts[i] as Vector2).direction_to(pts[i + 1]).orthogonal() * float(Breakwall.cfg.width) * 0.5
		var m := 0.0
		while m < far:
			var q := (pts[i] as Vector2).move_toward(pts[i + 1], m)
			if gone + m > 1.2 and not quays().at(q).is_empty() or gone + m > 4.0 and not (quays().at(q + side).is_empty() and quays().at(q - side).is_empty()):   # (nor close along its edge)
				return str(Breakwall.cfg.words.crosses)
			m += 0.5
		gone += far
	var why := Breakwall.why(pts, func(q: Vector2) -> float: return height(q.x, q.y), others, pts.size() > 0 and wall_start(pts[0]) != null, clicks)
	if why != "":
		return why
	var tid := owner_town(pts[0], true)
	var b := Towns.book(tid)
	var need := int(Breakwall.cost(Breakwall.length(pts)).stone)
	if need > int(b.stock.get("stone", 0)) and not HarbourSite.on():
		return str(Breakwall.cfg.words.stone) % [str(b.name) if str(b.name) != "" else "The town", need, int(b.stock.get("stone", 0))]
	if wall_shuts(pts):
		return str(Breakwall.cfg.words.shut)
	return ""


## W1: what is short of stone for a wall along these corners, in words, when that is all that is missing ("" = nothing is).
func wall_short(pts: Array) -> String:
	if pts.size() < 2:
		return ""
	var b := Towns.book(owner_town(pts[0], true))
	return HarbourSite.short_words(Breakwall.cost(Breakwall.length(pts)), b.stock, str(b.name) if str(b.name) != "" else "the town")


## L4: would this wall shut a harbour in? Every dock's, pier's and boat ramp's way to the open sea, and every
## course sailed today, that is open now must stay open.
func wall_shuts(pts: Array) -> bool:
	return sea_shut_by(Breakwall.shapes(pts, float(Breakwall.cfg.keep)), true)


## BW1: where the open sea lies for a landing: straight on from it. A pier inside a breakwall looks at the shore: then to whichever side the water is deepest.
func _open_sea(s: Dictionary, berth: Vector2, dir: Vector2) -> Vector2:
	var far := float(Piers.cfg.get("open_sea", 150.0))
	if not s.has("lip"):
		return berth + dir * far
	var best := berth + dir * far
	for turn: float in [0.0, PI, PI * 0.5, -PI * 0.5]:
		var q := berth + dir.rotated(turn) * far
		if height(q.x, q.y) < height(best.x, best.y) - 1.0:
			best = q
	return best


## BW1: the water just off the end of a pier that starts from a breakwall. (Inside a small bay there is none farther off.)
static func pier_berth(s: Dictionary) -> Vector2:
	return (s.at as Vector2) + (s.dir as Vector2) * (Piers.length(int(s.n)) + 2.0)


## BW1: does a boat get from the open sea to a berth off the end of a pier that starts from a breakwall?
func boats_get_in(berth: Vector2, dir: Vector2) -> bool:
	if land != "island":
		return true
	if not SeaLanes.is_set():
		sea_path(berth, berth)
	_sync_pier_blocks()
	if not SeaLanes.reaches(berth, _open_sea({"lip": 1.0}, berth, dir)):
		return false
	return not services.any(func(o): return str(o.kind) == "breakwall" and o.has("pts") and not o.has("site") and Breakwall.dist(o.pts, berth) < 40.0 and SeaLanes.cut_off(berth, Breakwall.shapes(o.pts)))


## The same for any shapes put in the water (Q1: a quay).
func sea_shut_by(shapes: Array, wall := false) -> bool:
	if not SeaLanes.is_set():
		return false
	var Z: Dictionary = Piers.cfg
	var ways := []
	for e in boat_ends():
		ways.append([e[0], e[1]])
	for s in services:
		if Founding.is_site(s):                                   # (W1: the way to one still being built is kept open too)
			continue
		if str(s.kind) in ["dock", "pier"]:
			var dl := Piers.line_of(s, dock_length() - Piers.head())
			var berth: Vector2 = (dl.at as Vector2) + (dl.dir as Vector2) * (float(dl.len) + 6.0) if not s.has("lip") else pier_berth(s)
			ways.append([berth, _open_sea(s, berth, dl.dir)])
		elif str(s.kind) == "quay" and s.has("poly"):          # Q3
			var ql := Piers.line_of(s, 0.0)
			var off: Vector2 = (ql.at as Vector2) + (ql.dir as Vector2) * (float(ql.len) + 6.0)
			ways.append([off, off + (ql.dir as Vector2) * float(Z.get("open_sea", 150.0))])
		elif str(s.kind) == "slipway":
			var sd: Vector2 = (s.get("dir", Vector2(1, 0)) as Vector2).normalized()
			var foot: Vector2 = (s.at as Vector2) + sd * 10.0
			ways.append([foot, foot + sd * float(Z.get("open_sea", 150.0))])
	_sync_pier_blocks()
	var _fn := FreezeLog.now()
	var before := SeaLanes.kept()                                # D3: put back below; finding every course again took half a second
	SeaRocks.ignore = true                                       # K1: a rock is never why a wall is refused
	SeaLanes.set_blocks(_pier_block_polys())
	var open := []
	for w in ways:
		open.append(SeaLanes.reaches(w[0], w[1]))
	var polys := _pier_block_polys()
	polys.append_array(shapes)
	SeaLanes.set_blocks(polys)
	var shut := false
	for i in ways.size():
		if bool(open[i]) and (not SeaLanes.reaches(ways[i][0], ways[i][1]) or wall and SeaLanes.cut_off(ways[i][0], shapes)):   # (BW1: a pocket too small to have water of its own)
			shut = true
	SeaRocks.ignore = false
	SeaLanes.put_back(before)
	FreezeLog.fine(" sea: shut in?", _fn)
	return shut


## L4: a click with the Breakwall tool: the start, then each corner.
func _wall_click() -> void:
	Breakwall.ready()
	if not Breakwall.on:
		note = "The Breakwall tool is switched off (Test tools)."
		_status()
		return
	if wall_pts.is_empty():
		var st = wall_start(_hover)
		if st == null:
			note = site_busy(_hover) if site_busy(_hover) != "" else str(Breakwall.cfg.words.start)
			if game_ui:
				game_ui.toast(note)
		else:
			wall_pts = [st]
			wall_bent = []
			note = str(Breakwall.cfg.words.next)
	else:
		var t0 := Time.get_ticks_msec()
		var to := wall_here()
		var W: Dictionary = Breakwall.cfg.words
		var why := Breakwall.why(wall_line(to), func(q: Vector2) -> float: return height(q.x, q.y), [], true, wall_pts + [to])
		if why in [str(W.short), str(W.land), str(W.deep), str(W.tight), str(W.itself)]:
			note = why
			if game_ui:
				game_ui.toast(why)
		else:
			wall_pts.append(to)
			wall_bent.append(quays().curved)
			var line := wall_line()
			wall_why = wall_check(line, wall_pts)
			_wall_seen = _wall_key(line)
			_wall_tint_make()
			note = str(W.preview) % [Breakwall.length(line), int(Breakwall.cost(Breakwall.length(line)).stone), wall_why if wall_why != "" else (wall_short(line) if wall_short(line) != "" else str(W.next))]
		wall_ms = Time.get_ticks_msec() - t0
	_draw_preview()
	_status()


## BW1: what the last look at a wall was for (wall_check): the same corners in the same town need no second one when he finishes it.
var _wall_seen := 0
func _wall_key(line: Array) -> int:
	return hash([line, services.size(), SeaRocks.sig(), plots.lines.size(), PlotField.hill])


## L4: Enter or a right-click: build the wall as drawn, if it may be built.
func wall_finish() -> bool:
	if tool != "place" or place_kind != "breakwall" or wall_pts.is_empty():
		return false
	if wall_pts.size() < 2:
		wall_pts = []
		wall_bent = []
		_draw_preview()
		return true
	var _fn := FreezeLog.now()
	var line := wall_line()
	var why := wall_why if _wall_seen == _wall_key(line) else wall_check(line, wall_pts)   # (looked at when the last corner was clicked)
	_fn = FreezeLog.fine("wall: may it stand", _fn)
	if why != "":
		note = why
		if game_ui:
			game_ui.toast(why)
		_status()
		return true
	var tid := owner_town(line[0], true)
	var len := Breakwall.length(line)
	var c := Breakwall.cost(len)
	var placed := {"kind": "breakwall", "at": line[0], "y": 0.0, "pts": line, "side": wall_side(PackedVector2Array(line)), "town": tid, "level": 1}
	if wall_short(line) != "":                 # W1: marked out now, and finished as the stone comes
		placed["site"] = HarbourSite.begin(c)
		placed["land"] = breakwalls().outline(breakwalls().of(PackedVector2Array(line), breakwalls().all(), float(placed.side)))   # (the slope up to it is kept free from the start)
		wall_pts = []
		wall_bent = []
		wall_tint = []
		note = begin_site(placed)
		if game_ui:
			game_ui.toast(note)
		return true
	var b := Towns.book(tid)
	if Origins.on:
		Origins.spend(b, int(c.stone))
	Stock.take(b, "stone", int(c.stone), "building")
	Records.note(int(b.id), "stone", "building", int(c.stone))
	placed["paid"] = c.duplicate()
	services.append(placed)
	LastActs.did("built: " + str(placed.kind), placed.at)
	_save_services()
	_fn = FreezeLog.fine("wall: put there", _fn)
	_pier_sig = "-"
	_sync_pier_blocks()
	_fn = FreezeLog.fine("wall: the boats' map", _fn)
	wall_pts = []
	wall_bent = []
	wall_tint = []
	note = str(Breakwall.cfg.words.built) % [len, int(c.stone)]
	for e in breakwalls().all():                              # G5: who can get on to it
		if e[0] == placed:
			note += " " + breakwalls().words(e[1])
	FreezeLog.fine("wall: who gets on to it", _fn)
	if game_ui:
		game_ui.toast(note)
	_built_out(placed)                                         # boats plan their courses round it
	return true


## BW1: a breakwall or a pier stands there with the click; the ways on it, the boats' courses and the houses follow over the next pictures, as for a road (refresh_soon).
func _built_out(s: Dictionary) -> void:
	if soon():
		refresh_soon()
		show_now(s)
	else:
		refresh(false)


## W1: which squares of water near the wall being drawn would be calmer with it than without.
func _wall_tint_make() -> void:
	wall_tint = []
	if wall_pts.size() < 2:
		return
	var t0 := Time.get_ticks_msec()
	Calm.ready()
	var C: Dictionary = Calm.cfg
	var line := wall_line()
	var mine := Calm.pieces(Breakwall.plain(line), func(p: Vector2) -> Vector2: return Island.to_map(p, 1))
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for q in line:
		lo = lo.min(q)
		hi = hi.max(q)
	lo -= Vector2.ONE * float(C.tint_m)
	hi += Vector2.ONE * float(C.tint_m)
	var cell := float(C.tint_cell)
	var rank := {"open": 0, "half": 1, "calm": 2}
	var x := lo.x
	while x <= hi.x:
		var y := lo.y
		while y <= hi.y:
			var q := Vector2(x, y)
			if height(q.x, q.y) < -0.3 and Breakwall.dist(line, q) <= float(C.tint_m) and Breakwall.dist(line, q) > 3.0:
				var now := calm_at(q)
				var then := Calm.band(calm_share(q, mine))
				if int(rank[then]) > int(rank[now]):
					wall_tint.append([q, then])
			y += cell
		x += cell
	wall_tint_ms = Time.get_ticks_msec() - t0


## L4: Backspace takes the last corner back; Esc gives the wall up.
func wall_undo() -> bool:
	if tool != "place" or place_kind != "breakwall" or wall_pts.is_empty():
		return false
	wall_pts.pop_back()
	wall_bent.resize(maxi(0, wall_pts.size() - 1))
	wall_why = wall_check(wall_line(), wall_pts) if wall_pts.size() >= 2 else ""
	_wall_tint_make()                                         # E1: the calmer water is that of the wall as it is now
	_draw_preview()
	_status()
	return true


func wall_again() -> bool:
	if tool != "place" or place_kind != "breakwall" or wall_pts.is_empty():
		return false
	wall_pts = []
	wall_bent = []
	wall_tint = []
	note = "Gave the breakwall up. " + str(Breakwall.cfg.words.first)
	_draw_preview()
	_status()
	return true


## L4: the wall being drawn, white where it may go and red where it may not, and the run to the pointer.
func _wall_preview(mb: MeshBuilder) -> void:
	Breakwall.ready()
	if _hover_ok and wall_pts.is_empty():
		_dot(mb, _hover, 0.9, Color(1, 1, 1, 0.9) if wall_start(_hover) != null else Color(0.95, 0.2, 0.12, 0.9))
		note = str(Breakwall.cfg.words.first) if wall_start(_hover) != null else str(Breakwall.cfg.words.start)
	var to := wall_here()
	var on := _hover_ok and not wall_pts.is_empty() and (wall_pts.size() == 1 or to.distance_to(wall_pts[-1]) > 0.6)
	var pts := wall_line(to if on else Vector2.INF)
	var lift := float(Breakwall.cfg.above_water) + 0.15
	var good := wall_why == ""
	var few := good and wall_short(wall_line()) != ""          # W1: it may be begun, not finished at once
	var way_ := PackedVector2Array(pts)
	var set_m := float(BreakwallWay.along(way_, wall_pts[-1])[0]) if wall_pts.size() > 1 else 0.0   # (as far as it has been clicked)
	var few_pts := Breakwall.plain(pts)
	var box := Breakwall.shapes(pts)
	for k in box.size():
		var clicked := set_m > 0.0 and float(BreakwallWay.along(way_, (few_pts[k] + few_pts[mini(k + 1, few_pts.size() - 1)]) * 0.5)[0]) < set_m
		var col := Color(1, 1, 1, 0.9 if clicked or not on else 0.55)
		if clicked:
			col = Color(0.95, 0.2, 0.12, 0.9) if not good else (HarbourSite.colour() if few else col)
		for e in 4:
			if e == 1 and k < box.size() - 1 and (box[k][1] as Vector2).distance_to(box[k + 1][0]) < 0.01 or e == 3 and k > 0 and (box[k][0] as Vector2).distance_to(box[k - 1][1]) < 0.01:
				continue                                             # (in a curve only its two sides)
			var a: Vector2 = box[k][e]
			var b: Vector2 = box[k][(e + 1) % 4]
			var nn := (b - a).orthogonal().normalized() * 0.15
			mb.quad("preview", Vector3(a.x - nn.x, lift, a.y - nn.y), Vector3(a.x + nn.x, lift, a.y + nn.y), Vector3(b.x + nn.x, lift, b.y + nn.y), Vector3(b.x - nn.x, lift, b.y - nn.y), Vector3.UP, col)
	if pts.size() > 1:                                        # G5: the slope to its land end, or why there is none
		var way := breakwalls().look(PackedVector2Array(pts))
		var line: PackedVector2Array = way.get("line", PackedVector2Array())
		if not line.is_empty() and float(way.from) > 0.3:
			for sh in Breakwall.shapes([line[0], line[1]], -0.6):
				for e in [0, 2, 3]:
					var a: Vector2 = sh[e]
					var b: Vector2 = sh[(e + 1) % 4]
					var nn := (b - a).orthogonal().normalized() * 0.12
					var ya := BreakwallWay.height_at(way, BreakwallWay.along(line, a)[0]) + 0.15
					var yb := BreakwallWay.height_at(way, BreakwallWay.along(line, b)[0]) + 0.15
					mb.quad("preview", Vector3(a.x - nn.x, ya, a.y - nn.y), Vector3(a.x + nn.x, ya, a.y + nn.y), Vector3(b.x + nn.x, yb, b.y + nn.y), Vector3(b.x - nn.x, yb, b.y - nn.y), Vector3.UP, Color(1, 1, 1, 0.7))
		if way.is_empty() and good and (pts[-1] as Vector2).distance_to(pts[-2]) >= float(Breakwall.cfg.least_run) and not breakwalls().waits():
			note = "Breakwall: %.0f m. %s" % [Breakwall.length(pts), breakwalls().words(way)]
	if not wall_tint.is_empty():                              # W1: the water the wall would make calmer, tinted
		var tc: Array = Calm.cfg.tint
		var half := float(Calm.cfg.tint_cell) * 0.5
		for c in wall_tint:
			var q: Vector2 = c[0]
			var col := Color(tc[0], tc[1], tc[2], float(tc[3]) * (1.0 if str(c[1]) == "calm" else 0.55))
			mb.quad("preview", Vector3(q.x - half, 0.12, q.y - half), Vector3(q.x + half, 0.12, q.y - half), Vector3(q.x + half, 0.12, q.y + half), Vector3(q.x - half, 0.12, q.y + half), Vector3.UP, col)
	if game_ui and game_ui.strip_hint:
		game_ui.strip_hint.text = tool_hint()


func pier_again() -> bool:
	if tool != "place" or place_kind != "pier" or pier_pts.is_empty():
		return false
	pier_pts = []
	pier_keep = true
	note = "Started again. " + str(Piers.cfg.words.first)
	_draw_preview()
	_status()
	return true


## BW1: where the player points with a pier in hand: on the top of a breakwall, if that is what lies under the pointer; else on the water.
func pier_here() -> Vector2:
	if _ray.size() == 2 and (_ray[1] as Vector3).y < -0.01:
		var up := (float(Breakwall.cfg.get("above_water", 1.5)) - (_ray[0] as Vector3).y) / (_ray[1] as Vector3).y
		var q: Vector3 = (_ray[0] as Vector3) + (_ray[1] as Vector3) * up
		var e := breakwalls().at_spot(Vector2(q.x, q.z), float(Breakwall.cfg.get("width", 4.0)) * 0.5)
		if not e.is_empty():
			return Vector2(q.x, q.z)
	return _hover


func _pier_click() -> void:
	if not Piers.on:
		note = "The Pier tool is switched off (Test tools)."
		_status()
		return
	if pier_pts.is_empty():
		var start := pier_plan(pier_here(), pier_here())
		if not start.has("at"):
			note = str(start.why)
			pier_keep = true
			if game_ui:
				game_ui.toast(note)
		else:
			pier_pts = [pier_here()]
			pier_keep = false
			note = "Now click how far out it goes."
	else:
		var plan := pier_plan(pier_pts[0], _hover)
		var why := place_pier(plan)
		pier_pts = []
		pier_keep = true
		note = why if why != "" else (("Built a pier." + (" " + str(plan.say) if plan.has("say") else "")) if not services[-1].has("site") else note)   # (W1: marked out: place_pier has said so)
		if why != "" and game_ui:
			game_ui.toast(why)
	_draw_preview()
	_status()


## The pier being drawn: its deck outline over the water, white if it may be built and red if not, and
## its length and price in words.
func _pier_preview(mb: MeshBuilder) -> void:
	Piers.ready()
	if _hover_ok and pier_pts.is_empty():
		_dot(mb, pier_here(), 0.9, Color(1, 1, 1, 0.9))
		if not pier_keep:
			note = str(Piers.cfg.words.first)
	elif _hover_ok:
		var plan := pier_plan(pier_pts[0], _hover)
		if plan.has("at"):
			var good := str(plan.why) == ""
			var few := str(plan.get("short", "")) if good else ""      # W1: it may be begun, not finished at once
			var col := Color(1, 1, 1, 0.9) if good else Color(0.95, 0.2, 0.12, 0.9)
			if few != "":
				col = HarbourSite.colour()
			var lift := float(harbour_cfg().deck_above_water) + 0.15
			for sh in Piers.shapes({"at": plan.at, "dir": plan.dir, "walk": int(plan.n) * Piers.unit(), "len": float(plan.len)}):
				for k in 4:
					var a: Vector2 = sh[k]
					var b: Vector2 = sh[(k + 1) % 4]
					var nn := (b - a).orthogonal().normalized() * 0.15
					mb.quad("preview", Vector3(a.x - nn.x, lift, a.y - nn.y), Vector3(a.x + nn.x, lift, a.y + nn.y), Vector3(b.x + nn.x, lift, b.y + nn.y), Vector3(b.x - nn.x, lift, b.y - nn.y), Vector3.UP, col)
			var end_q: Vector2 = (plan.at as Vector2) + (plan.dir as Vector2) * (float(plan.len) + float(harbour_cfg().berths.off))
			var end_deep := -height(end_q.x, end_q.y)
			var who := "a gozzo only"
			Routes.ready()
			if end_deep >= Routes.depth_need("leudo"):
				who = "any boat"
			elif end_deep >= Routes.depth_need("tartana"):
				who = "a tartana"
			var deep_words := (" The water at its end is %s m deep: %s can lie there." % [Routes._m(maxf(0.0, end_deep)), who]) if berths_on and land == "island" else ""
			if good and land == "island":  # M1: how many boats could tie up to it
				deep_words += " " + moorings().room_words({"id": "new", "town": Towns.active, "line": {"at": plan.at, "dir": plan.dir, "walk": int(plan.n) * Piers.unit(), "len": float(plan.len)}, "sides": [1.0, -1.0]})
			note = ("Pier: %.1f m (%s). %s%s" % [float(plan.len), Piers.price(plan.cost), few, deep_words]) if few != "" else ("Pier: %.1f m. Click to build: %s.%s" % [float(plan.len), Piers.price(plan.cost), deep_words]) if good else ("Pier: %.1f m (%s). %s" % [float(plan.len), Piers.price(plan.cost), str(plan.why)])
		else:
			note = str(plan.why)
	if game_ui and game_ui.strip_hint:
		game_ui.strip_hint.text = tool_hint()
	_status()


## W2: the height of a ramp's landing and way at a spot, or -INF beside it.
func _ramp_way_y(s: Dictionary, p: Vector2) -> float:
	var r := _ramp_run(s)
	var b := RampJoin.beside(r, p)
	if b[1] > float(RampJoin.cfg().half) + 0.05:
		return -INF
	walk_steps = walk_steps or int(r.get("steps", 0)) > 0
	var y := RampJoin.tread_y(r, b) + 0.05
	var d := float(r.long) - float(b[0])
	if bool(r.get("lip", false)) and d < float(RampLip.cfg().reach) + 0.5:   # KA5: the worn end has settled into the ground (RampLip.paving): people walked up to 14 cm over it
		y = lerpf(RampLip.lies(y, height(p.x, p.y), d), float(harbour_cfg().deck_above_water), RampLip.level(p, RampLip.stands(s.at, s.dir)))
	return y


## F3 (v1.213): what a house of this function needs, for its boats, to move up to `level` in town `tid`:
## [{"key", "words", "met"}], [] if nothing (trades.json fleet.upgrade).
func fleet_needs(tid: int, function: String, level: int) -> Array:
	var U: Dictionary = Trades.fleet_upgrade(function, level)
	if U.is_empty():
		return []
	var W: Dictionary = Trades.cfg.trades[function].fleet.words
	var out := []
	if U.has("free"):
		var kind := str(U.free)
		var spare: int = Boatyard.spare(boat_book(tid), kind, boats_used(tid)) if Boatyard.on else 1
		out.append({"key": "free", "met": spare > 0, "words": (str(W.free_ok) if spare > 0 else str(W.free)) % maxi(0, spare)})
	if bool(U.get("boatyard", false)):
		var has := services.any(func(sv): return str(sv.kind) == "boatyard" and int(sv.get("town", 0)) == tid and not sv.has("site"))
		out.append({"key": "boatyard", "met": has, "words": str(W.boatyard_ok) if has else str(W.boatyard)})
	if U.has("berth") and berths_on and land == "island":
		var B := berths_of(tid)
		var need := Routes.depth_need(str(U.berth))
		var deep := int(B.by.get(str(U.berth), 0)) > 0
		out.append({"key": "berth", "met": deep, "words": (str(W.berth_ok) % Routes._m(float(B.deepest))) if deep else (str(W.berth) % [Routes._m(need), Routes._m(float(B.deepest))])})
	return out


## F3: what the boatyard charges for the boat this upgrade builds: {"wood": n, "coin": n}, or {}.
func fleet_cost(function: String, level: int) -> Dictionary:
	var U: Dictionary = Trades.fleet_upgrade(function, level)
	if not U.has("build") or not Boatyard.on:
		return {}
	var C: Dictionary = Boatyard.cfg.build.get(str(U.build), {})
	return {"wood": int(C.get("wood", 0)), "coin": int(C.get("coin", 0))}


## F3: after a house of this function moved up to `level`: the town's old boats that go with it, for good.
func fleet_upgraded(tid: int, function: String, level: int) -> void:
	var U: Dictionary = Trades.fleet_upgrade(function, level)
	for k in U.get("vanish", {}):
		if Boatyard.on:
			Boatyard.add(boat_book(tid), str(k), -int(U.vanish[k]))


## F3: a house of this function drops from level `from` to `to`: the boats follow (a leudo it no longer
## has becomes a gozzo of the town's, for free). Returns {kind: boats given to the town}.
func fleet_dropped(tid: int, function: String, from: int, to: int) -> Dictionary:
	var a: Dictionary = Trades.fleet_of(function, from).get("boats", {})
	var b: Dictionary = Trades.fleet_of(function, to).get("boats", {})
	var given := {}
	if a.is_empty():
		return given
	var into: Dictionary = Trades.cfg.trades[function].fleet.get("drop", {}).get("turns_into", {})
	for k in a:
		var gone := int(a[k]) - int(b.get(k, 0))
		if gone > 0 and into.has(k):
			given[str(into[k])] = int(given.get(str(into[k]), 0)) + gone
	for k in given:
		if Boatyard.on:
			Boatyard.add(boat_book(tid), str(k), int(given[k]))
	return given


## Y2 (26 Dec 2026): seconds from the arrival of this house's boat until its fish is ashore (Berthing.wait), by where the harbour master put its boats. park: the kind of
## place on a map without a harbour master.
func berth_wait(hid: String, park := "") -> float:
	if land != "island":
		return Berthing.seconds(Berthing.old_kind(park))
	var kinds := []
	while true:
		var sp := moorings().spot("fish:%s:%d" % [hid, kinds.size()])
		if sp.is_empty():
			break
		kinds.append(Berthing.kind(sp))
	return Berthing.wait(kinds, float(FishTrips.cfg().apart))


## L3 (v1.224): the spots a fishing house's boat may park at, and the quickest of them to the drop-off: anchored off
## the house (the catch is rowed ashore), a boat ramp in landing reach (one boat a ramp), or a berth on a dock or pier
## of the town that no route or outpost boat holds and is deep enough for a gozzo (the catch is carried along the deck).
func _live_park(hid: String, home: Vector2, drop, tid: int, eff: Callable, taken: Dictionary) -> Dictionary:
	var H := harbour_cfg()
	if land == "island":                # M1: where the harbour master put it; the catch comes ashore there
		var sp := moorings().spot("fish:%s:0" % hid)
		if not sp.is_empty():
			var o := {"kind": {"deck": "berth", "buoy": "buoy"}.get(sp.how, sp.how), "at": sp.land, "row": 0.0, "eff": INF}
			if drop != null:
				o.eff = eff.call(sp.land, drop)                       # P1: the way they are seen to walk: from beside their boat, along the deck
				if sp.how == "buoy":                                  # rowed to the beach first
					o.row = float(LiveFish.cfg.parking.row_h)
			o["calm"] = calm_at(sp.at)
			o["row"] = float(o.row) + Calm.unload_h(str(o.calm))
			var one := LiveFish.pick_parking([o])
			live_parking[hid] = one if not one.is_empty() else o
			return live_parking[hid]
	var opts := []
	if drop == null:
		return {"kind": "anchor", "at": home, "eff": INF, "row": float(LiveFish.cfg.parking.row_h)}
	opts.append({"kind": "anchor", "at": home, "eff": eff.call(home, drop), "row": float(LiveFish.cfg.parking.row_h)})
	for s in services:
		if s.has("site") or int(s.get("town", 0)) != tid or (s.at as Vector2).distance_to(home) > float(H.landing_within):
			continue
		if str(s.kind) == "slipway" and not taken.has("ramp:" + str(s.at)):
			opts.append({"kind": "ramp", "at": s.at, "eff": eff.call(s.at, drop), "row": 0.0, "claim": "ramp:" + str(s.at)})
		elif str(s.kind) in ["dock", "pier"]:
			var L := Piers.line_of(s, dock_length() - Piers.head())
			var k := 0
			for sp in Piers.berth_spots(L, H.berths):
				var claim := "berth:" + str((sp as Vector2).round())
				k += 1
				if taken.has(claim) or -height((sp as Vector2).x, (sp as Vector2).y) < Routes.depth_need("gozzo"):
					continue
				if int(taken.get("route_left", taken.get("used", 0))) > 0:
					taken["route_left"] = int(taken.get("route_left", taken.get("used", 0))) - 1   # this one is a route boat's
					taken[claim] = true
					continue
				var along := maxf(0.0, ((sp as Vector2) - (L.at as Vector2)).dot(L.dir as Vector2))
				opts.append({"kind": "berth", "at": sp, "eff": along + eff.call(L.at, drop), "row": 0.0, "claim": claim})
	for o in opts:                                            # W1: boats unload faster in calm water
		var cb := calm_at(o.at if str(o.kind) != "anchor" else home)
		o["calm"] = cb
		o["row"] = float(o.get("row", 0.0)) + Calm.unload_h(cb)
	var best := LiveFish.pick_parking(opts)
	if best.has("claim"):
		taken[str(best.claim)] = true
	live_parking[hid] = best
	return best


## v1.280: the catch aboard each fishing boat now, where the boat is: [{"id", "at", "n"}]. A house with several boats
## has its catch shared between them. LiveFish.aboard has the rule; live_view draws the badges.
func boats_catch(good: String) -> Array:
	var by := {}
	for boat in boats_node.get_children():
		if boat.has_meta("house") and not boat.is_queued_for_deletion():
			(by.get_or_add(str(boat.get_meta("house")), []) as Array).append(boat)
	var hour := live_hour()
	var out := []
	for tid in LiveFish.towns:
		for L in (LiveFish.towns[tid] as Dictionary).get("plan", {}).get("landings", []):
			if str(L.get("good", "fish")) != good or bool(L.get("landed", false)) or str(L.get("park", "")) in ["house", "shore"]:   # (O11: nothing aboard, as LiveFish.aboard says)
				continue
			var bs: Array = by.get(str(L.house), [])
			if bs.is_empty() or not FishingDay.on():
				var n := LiveFish.aboard(L, hour)
				if n <= 0:
					continue
				if bs.is_empty():                                # no boat drawn: the number stands where it will land
					out.append({"id": "boat:%s" % str(L.house), "at": L.at, "n": n})
					continue
				for i in bs.size():
					var share := n / bs.size() + (1 if i < n % bs.size() else 0)
					var gp: Vector3 = (bs[i] as Node3D).global_position
					if share > 0:
						out.append({"id": "boat:%s:%d" % [str(L.house), i], "at": Vector2(gp.x, gp.z), "n": share})
				continue
			var all := LiveFish.shown(L)
			for i in bs.size():                                  # H1: each boat's own part of the catch goes up while that boat fishes
				var n := LiveFish.aboard(L, hour, fishing_day().catch_hours_lately(bs[i]), all / bs.size() + (1 if i < all % bs.size() else 0))
				if n > 0:
					var gp: Vector3 = (bs[i] as Node3D).global_position
					out.append({"id": "boat:%s:%d" % [str(L.house), i], "at": Vector2(gp.x, gp.z), "n": n})
	return out
