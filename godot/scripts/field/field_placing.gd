@abstract
extends "res://scripts/field/field_walks.gd"
## The field: placing and taking away (S2, out of plot_field.gd). Buildings and their ghost, piazzas and their levels, piazzettas, the olive press, and the boats' ways that come with them.
## Part of PlotField: see field_base.gd.

var _take_warn := {}                         # F3: the last "that would take approved plots" warning: {"kind", "at"}
static var saved_services := []              # placed things, kept while the scene is reloaded: {"land", "kind", "at"}


## H1: when each fishing boat is out, and who is in it (scripts/fishing_day.gd).
var _fishing: FishingDay


func fishing_day() -> FishingDay:
	if _fishing == null:
		_fishing = FishingDay.new(self)
	return _fishing


## E3: how the boats keep out of each other's way (scripts/boat_ways.gd).
var _ways: BoatWays


func boat_ways() -> BoatWays:
	if _ways == null:
		_ways = BoatWays.new(self)
	return _ways


## One fishing boat at the place the harbour master gave it. hid: whose it is; big: a tartana; night: it fishes by lamplight; hull: its
## paint; pick: its number, for the way it goes out.
func _fishing_boat(key: String, sp: Dictionary, hid: String, big: bool, night: bool, hull: Array, pick: int) -> Node3D:
	var B: Dictionary = Trades.cfg.boats
	var hm := moorings()
	var model := str(B.get("tartana", {}).get("model", "tartana")) if big else "gozzo"
	var boat := PropKit.add(boats_node, model, Vector3(sp.at.x, 0.0, sp.at.y), rad_to_deg(float(sp.yaw)), "Afloat",
		{"HullPaint": Color(hull[0], hull[1], hull[2]), "HullTrim": Color(B.trim[0], B.trim[1], B.trim[2])})
	if boat == null:
		return null
	var plan := hm.day_of(key, pick)
	boat.position = Vector3(plan.home.x, 0.0, plan.home.y)
	boat.set_meta("t0", boat.transform)
	boat.set_meta("house", hid)
	boat.set_meta("home", plan.home)
	boat.set_meta("spot", plan.spot)
	boat.set_meta("way", plan.way)
	boat.set_meta("first", plan.first)
	boat.set_meta("sails", plan.ok)
	boat.set_meta("place", key)
	boat.set_meta("turn", pick)
	GozzoNew.board(boat, hash(key))                            # H1: who sails in it
	if night:
		_rig_lampara(boat)
	if float_boat.is_valid():
		float_boat.call(boat)
	if sp.how == "beach":
		_beach_boat(boat, sp)
	else:
		hm.tie(boat, sp)
	return boat


## E3: every route boat with its course and its berths, for boat_ways.gd: {"r", "course", "a", "b": its berths (or {}), "late"}.
func route_ends() -> Array:
	Routes.ready()
	var out := []
	for r in Routes.list:
		var da = _dock_of(int(r.from))
		var db = _dock_of(int(r.to))
		if da == null or Routes.is_land(r):
			continue
		if not r.has("go"):                                    # N34: (set up today, or from an older save)
			plan_routes(r)
		var pa := moorings().spot("route:%d" % int(r.id))
		var pb := moorings().spot("visit:%d" % int(r.id))
		var both := not pa.is_empty() and not pb.is_empty()
		out.append({"r": r, "course": moorings().course(int(r.id), pa, pb) if both else _route_course(r),
			"a": pa if both else {}, "b": pb if both else {}, "late": float(r.get("go", {}).get("late", 0.0))})
	return out


## L1: the ground heights under a piazza at `at`, as the land made them.
func level_heights(at: Vector2) -> Array:
	return Levelling.spots(at).map(func(p): return height_raw(p.x, p.y))


## L1: stone it takes to level a piazza at `at` (at the average height, or at `y`).
func level_cost(at: Vector2, y := NAN) -> int:
	if not hill:
		return 0
	var hs := level_heights(at)
	return Levelling.cost(hs, Levelling.default_y(hs) if is_nan(y) else y)


## L1: the platforms that stand, from the wells (called before anything reads the ground).
func sync_pads() -> void:
	Towns.set_radii(services)                                # L2: each well's piazza size
	_shape_piazzas()
	Levelling.ready()
	_walk_frame = -1
	Levelling.pads = []
	Levelling.stands = []
	_stands_at = {}
	fronts_changed()                                          # (KA7)
	for s in services:                                        # G3 (v1.356): a well stands on its piazza's level. (It kept the height of the ground it was placed on: raised three times, its piazza had buried it.)
		if s.has("pad_y") and Towns.has_piazza(str(s.kind)) and hill:
			s["y"] = float(s.pad_y)
	if not hill:
		return
	for s in services:
		if s.has("pad_y") and Towns.has_piazza(str(s.kind)):
			Levelling.pads.append(pad_of(s.at, float(s.pad_y)))
	for s in services:                                        # Q1: a quay's deck is flat ground too
		if str(s.kind) == "quay" and s.has("poly") and HarbourSite.is_one(s):   # W1: only where its paving is laid
			var laid := HarbourSiteView.bed(s)
			if not laid.is_empty():
				Levelling.pads.append({"at": s.at, "r": float(s.far) + 0.01, "y": float(s.y_deck), "poly": PackedVector2Array(laid.poly), "cut": 0.12, "back": float(Quay.cfg.look.cut_back), "begun": true})
		elif str(s.kind) == "quay" and s.has("poly"):
			Levelling.pads.append({"at": s.at, "r": float(s.far) + 0.01, "y": float(s.y_deck), "poly": PackedVector2Array(s.poly), "cut": 0.12, "back": float(Quay.cfg.look.cut_back)})
	for s in services:                                        # N26: and what a building on a slope stands on
		if Stands.has(s):
			Levelling.stands.append(Stands.pad(s))
			_stands_at[s.at] = s
	for m in gaps().Fills.made:                               # N14, N15: the floors of filled gaps
		Levelling.stands.append_array(gaps().Fills.pads(m))
	Levelling.pads_new()


## Follow-on B: the levelled platform of a piazza, for Levelling: a circle, or its own outline.
## (sh = its outline, if it is not to be as it is: the preview of a road)
func pad_of(at: Vector2, y: float, sh := PackedVector2Array()) -> Dictionary:
	if sh.is_empty():
		sh = Towns.shape_of(at)
	if sh.is_empty():
		return {"at": at, "r": Levelling.radius(at), "y": y}
	var g := PackedVector2Array()                             # the same 48 directions the walls are drawn in
	for k in 48:
		var a := TAU * k / 48.0
		g.append(at + Vector2.from_angle(a) * (PiazzaShape.rim(sh, at, a) + float(Levelling.cfg.margin)))
	var far := 0.0
	for q in g:
		far = maxf(far, at.distance_to(q))
	return {"at": at, "r": far + 0.01, "y": y, "poly": g}


## Plan P2: the fixed ways in to a model piazza: [{name, at, out, width, level, foot (where a road ends), drop}], or [].
func piazza_entrances(s: Dictionary) -> Array:
	var PM := piazza_model(s)
	if PM.is_empty() or not bool(PM.get("entrances_on", false)) or flag("--noentrances"):
		return []
	var out := []
	var y := float(PM.y)
	for E in PM.get("entrances", []):
		var at := Vector2(float(E.at[0]), float(E.at[1]))
		var o := Vector2(float(E.out[0]), float(E.out[1])).normalized()
		var foot := at
		var n := 0
		if not bool(E.level):                                   # steps down (or up) to the ground: the road ends at their foot
			var run := 0.0
			while n < 40:
				n += 1
				run = n * float(PM.steps.tread)
				var g := height_raw(at.x + o.x * (run + 0.4), at.y + o.y * (run + 0.4))
				if y - n * float(PM.steps.rise) <= g + 0.05:
					break
			foot = at + o * (run + 0.3)
		out.append({"name": str(E.name), "at": at, "out": o, "width": float(E.width), "level": bool(E.level), "foot": foot, "steps": n})
	return out


## Plan P2: a road point clicked at `p`: {} when it is not at a model piazza; {"point", "name"} when it is led to an
## entrance; {"refuse": words} when that side is closed (or, for a cart road, has only steps near).
func entrance_lead(p: Vector2, cart: bool) -> Dictionary:
	var foot := ramps().lead(p)                                # R2: near a ramp's foot: right to it
	if not foot.is_empty():
		return foot
	for s in services:
		var ents := piazza_entrances(s)
		if ents.is_empty() or not s.has("piazza_poly"):
			continue
		var PM := piazza_model(s)
		var poly: PackedVector2Array = s.piazza_poly
		var d := INF
		for i in poly.size():
			d = minf(d, Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()]).distance_to(p))
		var at_foot := false
		for E in ents:
			at_foot = at_foot or (E.foot as Vector2).distance_to(p) <= float(PM.snap)
		if not Geometry2D.is_point_in_polygon(p, poly) and d > float(PM.snap) and not at_foot:
			continue
		var best := {}
		var bd := float(PM.lead)
		for E in ents:
			if cart and not bool(E.level):
				continue
			var de := (E.at as Vector2).distance_to(p)
			if de < bd:
				bd = de
				best = E
		if best.is_empty():
			return {"refuse": str(PM.words.cart) if cart else str(PM.words.closed)}
		return {"point": best.foot, "name": str(best.name), "words": str(PM.words.led) % str(best.name)}
	return {}


## Where the lanes come in to a piazza (PiazzaShape.entries), without those that were only led to the foot of a ramp there (R2).
func piazza_ents(s: Dictionary, came := []) -> Array:      # (came: the lanes, if there is one more than there are: the road tool)
	var C: Dictionary = Towns.cfg.natural_piazza
	if came.is_empty():
		came = piazza_lanes()
	var ents := PiazzaShape.entries(s.piazza_base, came, float(C.get("entry_merge", 2.5)), float(C.get("entry_reach", 6.0)))   # v1.165
	return ents if Ramps.made.is_empty() else ents.filter(func(e): return not ramps().for_a_ramp(e, came))


func _shape_piazzas() -> void:
	if not hill:
		plots.joins = {}
		return
	var C: Dictionary = Towns.cfg.natural_piazza
	var joins := {}
	for s in services:
		if not Towns.has_piazza(str(s.kind)):
			continue
		var area := PI * pow(Towns.radius_at(s.at), 2.0)
		if Towns.is_piazzetta(str(s.kind)):                      # B1: drawn by the player; its outline is never made from the ground
			area = float(s.get("piazza_area", area))
		if not (s.has("piazza_poly") and absf(float(s.get("piazza_area", 0.0)) - area) < 0.5):
			s["piazza_base"] = PiazzaShape.make(s.at, area, func(x, z): return height_raw(x, z), C)
			s["piazza_area"] = area
			s.erase("lanes_sig")
		if not s.has("piazza_base"):                             # a save from before v1.165: its outline is the ground-made one
			s["piazza_base"] = PackedVector2Array(s.piazza_poly)
		var PM := piazza_model(s)
		if not PM.is_empty():                                    # P1: the model's own outline and height
			var opoly := PackedVector2Array()
			for q in JSON.parse_string(FileAccess.get_file_as_string(str(PM.outline))):
				opoly.append(Vector2(float(q[0]), float(q[1])))
			s["piazza_base"] = opoly
			s["piazza_poly"] = opoly
			s["lanes_sig"] = "[]"
			s["pad_y"] = float(PM.y)
			s["y"] = float(PM.y)
			Towns.set_shape(s.at, opoly)
			continue
		var base: PackedVector2Array = s.piazza_base
		var ents := piazza_ents(s)
		if not Ramps.made.is_empty():
			ents = ramps().with_came_in(s, ents)                   # R2 (try 3)
		var sig := str(ents.map(func(e): return [snappedf((e.p as Vector2).x, 0.1), snappedf((e.p as Vector2).y, 0.1), int(e.get("lane", -1)), int(e.get("end", 0))]))   # (R2, try 3: and which lane it is: when one was deleted, the next to get its number was drawn on to that corner)
		if not (s.has("piazza_poly") and str(s.get("lanes_sig", "")) == sig):
			var met := piazza_met(base, s.at, ents)
			s["piazza_poly"] = met[0]
			s["lane_entries"] = met[1]
			s["lanes_sig"] = sig
			Towns.set_shape(s.at, s.piazza_poly)
		for e in s.get("lane_entries", []):                      # a lane that stopped short is drawn on to its corner
			if e.size() > 5 and int(e[4]) >= 0:
				var jn: Dictionary = joins.get(int(e[4]), {})
				jn[-1 if int(e[5]) > 0 else 0] = Vector2(float(e[0]), float(e[1]))
				joins[int(e[4])] = jn
	plots.joins = joins


## Its outline with the lanes that come in to it, `ents`, and where each arrives: at the corner it got (or where it meets the edge).
func piazza_met(base: PackedVector2Array, at: Vector2, ents: Array) -> Array:
	var C: Dictionary = Towns.cfg.natural_piazza
	var poly := PiazzaShape.meet(base, at, ents, C) if not ents.is_empty() else base.duplicate()
	var kept := []
	for e in ents:
		var ep: Vector2 = e.p
		for v in poly:
			if ep.distance_to(v) < float(C.get("entry_bump", 1.0)) + 0.6:
				ep = v
		kept.append([ep.x, ep.y, (e.out as Vector2).x, (e.out as Vector2).y, int(e.get("lane", -1)), int(e.get("end", 0))])
	return [poly, kept]


## v1.169 (Adam, issue 5): every well's piazza, for the planner: its outline (natural or round) as a frontage
## that plots face onto, with the edges that open to the sea or fall away left without plots, and the
## piazza (grown by services.clear) as ground no plot may cover. Numbers: plots.json piazza_front.
func _set_piazza_fronts() -> void:
	plots.fronts = []
	plots.keep_out = []
	var PF: Dictionary = plots.cfg.get("piazza_front", {})
	Households.ready()
	plots.front_gap = maxf(float(PF.get("gap", 0.75)), float(Households.cfg.services.clear) + 0.15)   # clear of the keep-clear line houses are held to
	for s in services:
		if not Towns.has_piazza(str(s.kind)) or s.has("site"):
			continue
		var at: Vector2 = s.at
		var poly := Towns.shape_of(at)
		if poly.is_empty():
			var rr := Towns.radius_at(at) / cos(PI / float(int(PF.get("round_sides", 16))))
			for k in int(PF.get("round_sides", 16)):
				poly.append(at + Vector2.from_angle(TAU * k / float(int(PF.get("round_sides", 16)))) * rr)
		poly = PiazzaShape._ccw(poly.duplicate())
		var y := float(s.get("pad_y", height(at.x, at.y)))
		var open := []
		for i in poly.size():
			var a: Vector2 = poly[i]
			var b: Vector2 = poly[(i + 1) % poly.size()]
			var o := Vector2((b - a).y, -(b - a).x).normalized()
			var falls := false
			for f in [0.25, 0.5, 0.75]:
				var q: Vector2 = a.lerp(b, f) + o * float(PF.get("open_reach", 6.0))
				var g := height_raw(q.x, q.y)
				falls = falls or g < float(PF.get("sea_below", 0.3)) or y - g > float(PF.get("open_drop", 1.2))
				if flag("--piazzaplots"):
					print("Piazza plots: edge %d, 6 m out at %s the ground is %.1f m (piazza %.1f m)" % [i, str(q.snapped(Vector2(0.1, 0.1))), g, y])
			open.append(falls)
		plots.fronts.append({"poly": poly, "open": open, "at": at})
		plots.keep_out.append(Towns.piazza(at, float(Households.cfg.services.clear)))
		for E in piazza_entrances(s):                           # plan P2: no plot or house in front of an entrance
			var eo: Vector2 = E.out
			var es := Vector2(-eo.y, eo.x) * (float(E.width) * 0.5 + 0.6)
			var e0: Vector2 = (E.at as Vector2) - eo * 0.5
			var e1: Vector2 = (E.at as Vector2) + eo * float(piazza_model(s).clear)
			plots.keep_out.append(PackedVector2Array([e0 - es, e0 + es, e1 + es, e1 - es]))
	plots.keep_out.append_array(_ramp_ground())               # R2
	for s in services:                                        # plots are fitted round every placed building, not laid and then set aside
		if not Towns.has_piazza(str(s.kind)) and not Founding.is_site(s):   # (W1: nor on what is still being built)
			plots.keep_out.append_array(service_shapes(s, float(Households.cfg.services.clear)))
	plots.keep_out.append_array(terrace_works())              # N17


## R2: the ground that ramps from a piazza take, with room to come to their foot: no plot is laid there.
func _ramp_ground() -> Array:
	return ramps().on_ground().map(func(r): return Ramps.outer(r, 1.5, float(Ramps.cfg.open.beside))) + stairs().ground(float(stairs().Own.cfg.foot), 0.2)   # (N5)


## v1.165: every lane as it will be drawn (smoothed as Plots does), for the piazzas' corners.
func piazza_lanes() -> Array:
	var out := []
	var step := float(plots.cfg.lane.sample_step) if not plots.cfg.is_empty() else 1.0
	for p in plots.paths:
		out.append(Plots.smooth(p.pts, bool(p.closed) and p.pts.size() > 2, step))
	return out


## L2: make a town's piazza one size bigger. Houses that stand in the way stop it; approved
## plots with no house yet are given up (the second press agrees). Costs stone and coin, and
## any extra levelling. "" or why not.
var _grow_warn := Vector2.INF


func enlarge_piazza(s: Dictionary) -> String:
	var nx := Towns.next_size(Towns.radius_at(s.at))
	if nx.is_empty():
		return "The piazza is as large as a piazza gets."
	var clear := float(Households.cfg.services.clear)
	var ring := []
	for k in 16:
		ring.append((s.at as Vector2) + Vector2(cos(TAU * k / 16.0), sin(TAU * k / 16.0)) * (float(nx.r) + clear) / cos(PI / 16.0))
	var in_way := 0
	for h in plots.houses:
		if Plots._overlap(h.poly, ring):
			in_way += 1
	if in_way > 0:
		return "%d house%s in the way: a piazza can only grow over open ground and plots with no house yet." % [in_way, " stands" if in_way == 1 else "s stand"]
	for o in services:
		var d := (o.at as Vector2).distance_to(s.at)
		if o != s and not Towns.is_stall(str(o.kind)) and d < float(nx.r) + clear + 2.0 and not (Towns.fronts(str(o.kind)) and d >= float(Towns.cfg.fronting.from) + float(nx.r) - float(Towns.cfg.piazza_radius)):
			return "The %s is in the way." % str(Households.cfg.services[o.kind].name)
	var b := Towns.book(int(s.get("town", 0)))
	var stone := int(nx.stone)
	if hill and s.has("pad_y"):               # L1: the bigger platform's levelling, less what was paid
		var was := level_cost(s.at, float(s.pad_y))
		Towns.well_r[Towns._rkey(s.at)] = float(nx.r)
		stone += maxi(0, level_cost(s.at, float(s.pad_y)) - was)
		Towns.set_radii(services)
	if (stone > int(b.stock.get("stone", 0)) or int(nx.coin) > int(b.purse)):
		return "A piazza of %d m² takes %d stone and %d coin; %s has %d stone and %d coin." % [Towns.area_of(float(nx.r)), stone, int(nx.coin), str(b.name), int(b.stock.get("stone", 0)), int(b.purse)]
	var taken := approved_under(ring)
	if not taken.is_empty() and _grow_warn != s.at:
		_grow_warn = s.at
		return "That would take %d approved plot%s with no house yet. Press again to give %s up." % [taken.size(), "" if taken.size() == 1 else "s", "it" if taken.size() == 1 else "them"]
	_grow_warn = Vector2.INF
	for h in taken:
		Play.unapprove(h)
	Stock.take(b, "stone", stone, "piazza", true)
	b.purse = int(b.purse) - int(nx.coin)
	Records.note(int(b.id), "stone", "building", stone)
	Records.note(int(b.id), "coin", "building", int(nx.coin))
	s["piazza_r"] = float(nx.r)
	_save_services()
	refresh(true)
	return ""


## L1: raise or lower a founded town's piazza by one press; the extra levelling is paid in
## stone from the town's stock. "" or why not.
func nudge_piazza(s: Dictionary, up: bool) -> String:
	finish_rules()
	var hs := level_heights(s.at)
	var y := Levelling.clamp_y(hs, float(s.pad_y) + (1.0 if up else -1.0) * float(Levelling.cfg.nudge))
	if is_equal_approx(y, float(s.pad_y)):
		if not up and y > float(Levelling.spread(hs).lo) + 0.01:
			return "The piazza is already as low as it goes: lower, and the waves would wash over it."   # G3
		return "The piazza is already at the %s ground under it." % ("highest" if up else "lowest")
	var more := maxi(0, Levelling.cost(hs, y) - Levelling.cost(hs, float(s.pad_y)))
	var b := Towns.book(int(s.get("town", 0)))
	if more > int(b.stock.get("stone", 0)):
		return "That takes %d more stone and %s has %d." % [more, str(b.name), int(b.stock.get("stone", 0))]
	if more > 0:
		Stock.take(b, "stone", more, "piazza", true)
		Records.note(int(s.get("town", 0)), "stone", "building", more)
	Levelling.carry(services, float(s.pad_y), y, func(o): return o != s and Towns.on_piazza(s.at, o.at))   # G3: a shrine, a stall, an osteria's tables
	_floors_were = _floors_before(s, y - float(s.pad_y))          # N9: and the houses round it
	s["pad_y"] = y
	_save_services()
	refresh(true)
	_floors_were = {}
	return ""


## The trading ship's way in to a town, from out at sea to where it lies: {"way", "out": the way out to sea from there}, or {}.
func trade_ship_way(tid: int) -> Dictionary:
	var S: Dictionary = TradePost.cfg.ship.sail
	var post = null
	for s in services:
		if str(s.kind) == "trade_post" and not s.has("site") and int(s.get("town", 0)) == tid:
			post = s
	if post == null:
		return {}
	var dock = null
	for o in services:
		if str(o.kind) == "dock" and int(o.get("town", 0)) == tid and (dock == null or (o.at as Vector2).distance_to(post.at) < (dock.at as Vector2).distance_to(post.at)):
			dock = o
	if dock == null:
		dock = _dock_of(tid)                                    # H2: a town with only a pier
	if dock == null:
		return {}
	var out: Vector2 = (dock.get("dir", Vector2(1, 0)) as Vector2).normalized()
	var berth: Vector2 = sea_end_of(dock, float(S.lie_off))
	if _dockhouse_of(tid) != null and _dockhouse_of(tid).has("dir"):   # H3: the ship comes in to the dockhouse
		out = (_dockhouse_of(tid).dir as Vector2).normalized()
	elif Hoist.on():                                            # T3-hoist: near enough to the dock's end for its hoist, where the water is deep enough
		Hoist.ready()
		var near := sea_end_of(dock, float(Hoist.cfg.ship_off))
		var deep := true
		for i in 7:
			var q := near + out.orthogonal() * (i - 3) * 2.4
			deep = deep and height(q.x, q.y) < -float(Hoist.cfg.ship_deep)
		if deep:
			berth = near
	var way := sea_path(berth, berth + out * float(S.from_distance)).duplicate()
	way.reverse()
	return {"way": way, "out": out}


## The hours of a fishing boat's day (trades.json boats.sail, moved to the hours the catch aboard is counted by).
func fish_hours() -> Dictionary:
	var S: Dictionary = Trades.cfg.boats.sail
	if LiveFish.on():                             # L2: out at dawn, home between noon and half past two
		S = S.duplicate()
		var span := float(Coin.cfg.day.dusk_hour) - float(Coin.cfg.day.dawn_hour)
		var nf := float(Coin.cfg.day.night_from)
		var ph := func(hr: float) -> float: return clampf((hr - float(Coin.cfg.day.dawn_hour)) / span * nf, 0.0, 1.0)
		S.out_from = 0.0
		var FH := LiveFish.fishing_hours()                      # v1.280: the same hours the catch aboard is counted by
		S.out_to = ph.call(float(FH.from))
		S.back_from = ph.call(float(FH.to))
		S.back_to = ph.call(float(FH.home))
	return S


## M1: the same for one boat: neighbours do not leave or come home in the same minute.
## `ways` = false: before boat_ways.gd has had its say.
## H1: with the new gozzo each boat has hours of its own (fishing_day.gd), with "way" and "spot" beside them; {} = it does not sail today.
func boat_hours(boat: Node3D, S0: Dictionary, ways := true) -> Dictionary:
	if FishingDay.on():
		return fishing_day().hours(boat, S0, boat_ways().late(BoatWays.key_of(boat), "out", 0.0) if ways else 0.0, boat_ways().late(BoatWays.key_of(boat), "back", 0.0) if ways else 0.0)
	var e := boat_turn(boat)
	var key := BoatWays.key_of(boat)
	var S := S0.duplicate()
	S.out_from = minf(float(S0.out_from) + (boat_ways().late(key, "out", e) if ways else e), lerpf(float(S0.out_from), float(S0.out_to), 0.5))   # E3: or it waits until the way is clear
	S.back_to = maxf(float(S0.back_to) - (boat_ways().late(key, "back", e) if ways else e), lerpf(float(S0.back_from), float(S0.back_to), 0.6))   # never later than the rules say
	return S


func boat_turn(boat: Node3D) -> float:
	var L: Dictionary = HarbourMaster.cfg.sailing
	return float(L.gozzo_late) * (int(boat.get_meta("turn", 0)) % int(L.gozzo_turns))


## The building sites move on; a finished one gives way to its house (C1).


## The springs of this ground (data/households.json -> springs).
func springs() -> Array:
	Households.ready()
	var out := []
	for q in Households.cfg.springs.get(land, []):
		out.append(Vector2(q[0], q[1]))
	if land == "island":                                    # the sea's other islands list their own (J2)
		out.append_array(Island.springs())
	return out


## START1, wells anywhere: is the ground round `at` fit for a well and its piazza? A spring always is. "" or why not.
func _well_ground(at: Vector2) -> String:
	if springs().any(func(q): return at.distance_to(q) < 0.5):
		return ""
	var A: Dictionary = GameStart.cfg.wells_any
	var hs := level_heights(at)
	if hs.is_empty() or float(hs.min()) < float(A.above_sea):
		return str(A.wet)
	if float(hs.max()) - float(hs.min()) > float(A.drop):
		return str(A.steep)
	var own := PackedVector2Array(Towns.piazza(at))
	for s in services:
		for q in service_shapes(s):
			if q.size() > 2 and not Geometry2D.intersect_polygons(own, PackedVector2Array(q)).is_empty():
				return str(A.full)
	return ""


## The place tool (v1.53): put the chosen service where the ground was clicked, if it may go
## there. Returns "" or the reason it may not.
## F3: `take_plots` = the player has been warned and still wants it there: approved plots in
## the way lose their approval. Without it nothing is placed where it would take one.
func place_service(kind: String, at: Vector2, take_plots := false, dry := false) -> String:
	var near: Array = gaps().Fills.made.filter(func(m): return (m.at as Vector2).distance_to(at) < 16.0 and not m.has("of"))
	if near.is_empty():
		return _place_service(kind, at, take_plots, dry)
	gaps().lift(near)                                         # N14, N15: a filled gap gives way to a building: the ground is asked about as if it were not filled
	gaps().held = near
	var why := _place_service(kind, at, take_plots, dry)
	gaps().held = []
	if dry or why != "":
		gaps().put_back(near)
	return why


func _place_service(kind: String, at: Vector2, take_plots := false, dry := false) -> String:
	if not dry:
		FreezeLog.cause("a building placed")
	if PressYard.as_use(kind) != "":                          # O2: this one is a house's function
		PressYard.ready()
		return str(PressYard.cfg.words.no_house)
	var level := PlaceRules.picked(kind)                      # PL1: the level he has picked for it (1 for a kind without levels)
	dry_payer = -1
	dry_footing = 0
	dry_quay = OnQuay.fit(self, kind, at, place_turn, place_rest)   # KA9: on a quay it goes to the nearest spot with room, its door towards the paving (DEMO-ROTATE: turned by hand as far as he turned it)
	var on_quay := not dry_quay.is_empty()
	if on_quay:
		_quay_asked = at
		at = dry_quay.at
		dry_at = at
		if str(dry_quay.why) != "":
			return str(dry_quay.why)
	var clicked := at
	var turn := place_turn if can_turn(kind) or on_quay else 0            # issue 14, DEMO-ROTATE: Shift + wheel turns a whole building, in quarter turns ...
	var rest := place_rest if can_turn(kind) or on_quay else 0.0          # ... and what is left over (radians): any angle
	# R8: the facing place_spot worked out for this very spot (door to the lane), or none
	var face := place_face if (faces_lane(kind) and not is_nan(place_face) and at.distance_to(_face_spot) < 0.01) else NAN
	if on_quay:
		face = float(dry_quay.face)                            # (OnQuay.fit has put the turn by hand in it)
	elif rest != 0.0:                                          # DEMO-ROTATE: not square: it keeps a facing, as one beside a lane does
		face = (0.0 if is_nan(face) else face) + rest
	var as_placed := func(spot: Vector2, more: float) -> Array:
		if is_nan(face):
			return service_keep(kind, spot, more, turn)
		return service_shape({"kind": kind, "at": spot, "face": face, "turn": turn}, more)
	if (Towns.is_well(kind) or bool(Households.cfg.services[kind].get("outpost", false))) and not charted_at(at):   # X3
		return UnknownSea.no()
	var on_deck := {}
	if kind == "dockhouse" and land == "island":   # H3: it stands on a dock or pier, not on the shore
		on_deck = dockhouse_spot(clicked, level)
		dry_dir = on_deck.get("dir", Vector2.ZERO)
		dry_at = on_deck.get("at", at)
		if not bool(on_deck.ok):
			return str(on_deck.why)
	else:
		dry_dir = Vector2.ZERO
	var chk := Households.place_check(kind, at, springs(), services) if on_deck.is_empty() else {"ok": true, "at": on_deck.at, "why": ""}
	if not chk.ok:
		return chk.why
	at = chk.at
	var second_of := {}                                      # B4: a second well belongs to the town whose well is near
	if Towns.is_second(kind):
		second_of = second_town(at)
		if second_of.is_empty():
			return "A second well stands %swithin %d m of its town's well." % ["" if GameStart.anywhere() else "on a spring ", int(Towns.cfg.second_well.near)]
	if (Towns.is_well(kind) or Towns.is_second(kind)) and hill:       # follow-on B: its outline from the ground, before anything is measured against it
		Towns.set_shape(at, PiazzaShape.at_spring(at))
		if GameStart.anywhere():                               # START1: ground that no spring vouches for
			var bad := _well_ground(at)
			if bad != "":
				return bad
	var extra := {}
	if not on_deck.is_empty():                                # H3: on its dock or pier
		extra = {"dir": on_deck.dir, "level": level, "on": str(on_deck.get("on", "pier"))}
	elif bool(Households.cfg.services[kind].get("shore", false)):      # a harbour piece goes to the water's edge (B1)
		var snap := shore_snap(at)
		if not snap.ok:
			return "A %s stands at the water's edge: click on the shore." % str(Households.cfg.services[kind].name)
		at = snap.at
		extra = {"dir": snap.dir, "level": level}
		dry_way = snap.dir
		if kind == "slipway":                                   # KA5: its top stands out over the water
			at = ramp_spot(snap.at, snap.dir)
			extra["out"] = at.distance_to(snap.at)
		if kind == "dockhouse":                                # at the end of a dock, if one is clicked
			for s in services:
				if str(s.kind) == "dock":
					var end: Vector2 = (s.at as Vector2) + (s.dir as Vector2) * dock_length()
					if end.distance_to(chk.at) <= float(harbour_cfg().dockhouse.head_snap) or (s.at as Vector2).distance_to(at) < 3.0:
						at = end
						extra.dir = s.dir
			if extra.dir == snap.dir:
				at += (snap.dir as Vector2) * float(harbour_cfg().dockhouse.shore_out)
		for s in services:
			if Towns.is_piazzetta(str(s.kind)) and Trades.sells(kind):   # B2: a stall stands on a piazzetta
				continue
			if str(s.kind) != "quay" and (s.at as Vector2).distance_to(at) < float(Households.cfg.services.gap):
				return "Too close to the %s already there." % Households.cfg.services[s.kind].name
	var town_why := Towns.stall_check(kind, at, services, float(Households.cfg.services.pad)) if not on_quay or Towns.wells(services).is_empty() else ""   # (KA9: a quay is as good as a piazza)
	if town_why == "" and not on_quay:
		town_why = Towns.front_check(kind, at, services)       # the osteria fronts a piazza (G3)
	if town_why != "":
		return town_why
	if Towns.fronts(kind) and not on_quay:                    # and faces its well
		var fw: Dictionary = services[Towns.front_town(at, services)]
		extra = {"dir": ((fw.at as Vector2) - at).normalized()}
	if bool(Households.cfg.services[kind].get("outpost", false)):   # J5: a camp at a resource across the sea
		var res := outpost_resource(at)
		if res.is_empty():
			return "An outpost camp stands at a quarry rock or a wood: click on one, on an island other than the town's own."
		if Island.which(at.x, at.y) == Island.which((Towns.book(Towns.active).at as Vector2).x, (Towns.book(Towns.active).at as Vector2).y):
			return "An outpost is for a resource across the sea. On %s's own island give a house that trade." % str(Towns.book(Towns.active).name)
		if _dock_of(Towns.active) == null:
			return "%s needs a dock first: the outpost's boat sails from it." % str(Towns.book(Towns.active).name)
		var SS: Dictionary = Households.cfg.services[kind]
		if SS.has("sit") and hill:                              # K5: the camp goes to the flattest ground near the click
			var isl := Island.which(at.x, at.y)
			at = Sit.best(at, SS.sit, height, func(q: Vector2) -> bool:
				return Island.which(q.x, q.y) == isl and not outpost_resource(q).is_empty() and str(outpost_resource(q).kind) == str(res.kind) and height(q.x, q.y) > float(SS.get("min_y", 0.3)) + 0.5)
		extra = {"outpost": Outposts.blank(Towns.active, str(res.kind)), "town": Towns.active}
	var NK: Dictionary = Households.cfg.services[kind].get("near_kind", {})
	if not NK.is_empty():                                     # J6: the trade post stands by a dock of its own town, facing it
		var best := -1
		for i in services.size():
			var o: Dictionary = services[i]
			if str(o.kind) == str(NK.kind) and (o.at as Vector2).distance_to(at) <= float(NK.within) and (int(o.get("town", 0)) == Towns.nearest_id(at, services)):
				if best < 0 or (o.at as Vector2).distance_to(at) < (services[best].at as Vector2).distance_to(at):
					best = i
		if best < 0:
			return str(NK.why)
		extra = {"dir": ((services[best].at as Vector2) - at).normalized()}
	if on_quay and extra.has("dir"):                          # KA9: (a trade post) its door as on any quay
		extra.dir = door_dir(kind, face + turn * PI * 0.5)
	if at.distance_to(clicked) > 0.01:
		face = NAN if rest == 0.0 or on_quay else rest           # it was moved by a rule of its own: not where the facing was worked out (DEMO-ROTATE: the turn by hand stays)
	var own: Array = as_placed.call(at, 0.0) if on_deck.is_empty() else dockhouse_rect({"at": at, "dir": on_deck.dir, "level": level})
	if kind == "slipway" and extra.has("out"):                # KA5: with its flat part
		own = service_shape({"kind": kind, "at": at, "dir": extra.dir, "out": extra.out})
	dry_at = at
	var begun := site_under(kind, at, extra.get("dir", Vector2.ZERO), own) if on_deck.is_empty() else ""   # W1: what is still being built lays its paving there later
	if begun == "" and on_deck.is_empty() and bool(Households.cfg.services[kind].get("shore", false)):
		begun = site_busy(clicked) if site_busy(clicked) != "" else site_busy(at)
	if begun != "":
		return begun
	if on_deck.is_empty() and not on_quay and OnQuay.half_on(self, kind, own) != "":   # KA9
		return OnQuay.half_on(self, kind, own)
	for s in services:                                        # whole buildings (B1) keep their footprint free of other placed things
		if Towns.is_piazzetta(str(s.kind)) and Trades.sells(kind) or on_quay and str(s.kind) == "quay":   # B2: a stall stands on a piazzetta
			continue
		if on_deck.is_empty() and (whole_building(kind) or whole_building(str(s.kind))):
			if service_shapes(s).any(func(q): return Plots._overlap(own, q)):
				return "Too close to the %s already there." % Households.cfg.services[s.kind].name
	var over_water := {}                                       # X4: it stands out over the water on a footing
	var base := {}                                             # follow-on A: on a slope, its floor at the uphill side and a stone base below
	if whole_building(kind) and hill and on_deck.is_empty():  # and they want fairly level, dry ground
		var lo := 1e9
		var hi := -1e9
		var p_lo := at
		var p_hi := at
		var probe: Array = own + [at]
		for k in own.size():                                    # the middles of its sides too
			probe.append(((own[k] as Vector2) + (own[(k + 1) % own.size()] as Vector2)) * 0.5)
		for c in probe:
			var gc := height(c.x, c.y)
			if gc < lo:
				lo = gc
				p_lo = c
			if gc > hi:
				hi = gc
				p_hi = c
		var wb := WaterBuild.check(kind, lo, hi, float(Households.cfg.services[kind].get("min_y", Households.cfg.services.building_min_y)))   # X4
		if bool(wb.over):
			if str(wb.why) != "":
				return str(wb.why)
			over_water = wb
		else:
			if lo < float(Households.cfg.services[kind].get("min_y", Households.cfg.services.building_min_y)):
				return "Too close to the water for a %s." % Households.cfg.services[kind].name
			var SR: Dictionary = Households.cfg.services.get("slope_rule", {})
			var S0: Dictionary = Households.cfg.services[kind]
			if not S0.has("sit") and not bool(S0.get("terrace", false)) and not bool(S0.get("own_base", false)):
				var slope := (hi - lo) / maxf(0.5, p_hi.distance_to(p_lo))
				var steep_most := float(S0.get("too_steep", SR.get("too_steep", 0.42)))   # M1: a building made for steep ground has its own limit
				if slope > steep_most or hi - lo > float(SR.get("base_most", 4.5)):
					return "The ground is too steep there for a %s (%.2f m up per metre; at most %.2f): it needs a gentler spot." % [S0.name, slope, steep_most]
				if hi - lo > float(SR.get("base_from", 0.3)):
					base = {"y": hi, "low": lo}
			elif hi - lo > float(S0.get("drop", Households.cfg.services.building_drop)):
				return "The ground is too steep there for a %s: it needs a flatter spot." % S0.name
	if on_deck.is_empty() and ramps().in_way(own) != "":      # R2 (try 2): a ramp that stands gave way without a word
		return ramps().in_way(own)
	var sq: Array = (as_placed.call(at, float(Households.cfg.services.clear)) if on_deck.is_empty() else own)
	for h in plots.houses:
		if Plots._inside(h.poly, at) or Plots._overlap(h.poly, sq):
			if Towns.is_well(kind) or Towns.is_second(kind):
				return "Houses stand too close to this spring: the piazza needs %.0f m clear all round the well." % float(Towns.cfg.piazza_radius)
			return "There is a house there." if Plots._inside(h.poly, at) else "Too close to a house: it needs %.1f m clear all round." % float(Households.cfg.services.clear)
	var taken := approved_under(sq)        # F3: approved plots are never taken silently
	if not taken.is_empty() and not take_plots:
		if not dry:
			_take_warn = {"kind": kind, "at": _quay_asked if on_quay else clicked}
		return "That would take %d approved plot%s. Build on free ground, or click the same spot again to give %s up." % [taken.size(), "" if taken.size() == 1 else "s", "it" if taken.size() == 1 else "them"]
	var placed := {"kind": kind, "at": at, "y": height(at.x, at.y) if hill else 0.0}
	if not on_deck.is_empty():
		placed.y = 0.0
	dry_stand = {}
	if on_quay:                                                # KA9: its floor is the quay's paving, with nothing cut or built up under it
		placed.merge({"y": float(dry_quay.quay.y_deck), "on_quay": true, "own_stand": {}}, true)
	elif hill and on_deck.is_empty() and over_water.is_empty() and Stands.knows(placed):      # N26: halfway up the slope, on a terrace of its own
		placed["turn"] = turn
		if not is_nan(face):
			placed["face"] = face
		Stands.give(self, placed, taken)
		if turn == 0:
			placed.erase("turn")
		dry_stand = placed.own_stand
	if not base.is_empty() and not Stands.has(placed):        # follow-on A: level at the uphill side, on a stone base
		placed.y = float(base.y)
		placed["base_low"] = float(base.low)
	if not over_water.is_empty():                              # X4: on its footing, floor above the sea
		placed.y = float(over_water.floor)
		placed["over_water"] = {"depth": snappedf(float(over_water.depth), 0.1), "stone": int(over_water.stone), "bed": -float(over_water.depth)}
	if hill and bool(Households.cfg.services[kind].get("terrace", false)):   # G7: a church stands on a built terrace, its door at ground level
		var fz := float(Households.cfg.services[kind].half[1])
		var door_at := at + Vector2(0, fz)
		if not is_nan(face):                                    # R8: the door is where the building was turned to
			door_at = at + door_dir(kind, face + turn * PI * 0.5) * fz
		elif turn != 0:
			door_at = at + door_dir(kind, turn * PI * 0.5) * float(Households.cfg.services[kind].half[(turn + 1) % 2])
		placed.y = height(door_at.x, door_at.y)
		placed["low"] = placed.y
		for c in own:
			placed.low = minf(float(placed.low), height(c.x, c.y))
	if StoneRun.on("walk") and not Towns.has_piazza(kind):    # W1: nothing may shut in a door, the well, a stall or a lane
		var shuts := shut_in_by(placed, own if not Towns.is_stall(kind) else turned_rect(at, float(OpenGround.cfg.stall[0]), float(OpenGround.cfg.stall[1]), turn * PI * 0.5))
		if shuts != "":
			return str(OpenGround.cfg.words.shuts) % shuts
	# F1: every placed thing belongs to one town, which pays for it
	var later_well := Towns.is_well(kind) and bool(Towns.book(0).placed)
	well_spot = true                                          # N37c: the ground is right; what may still stop it is only how to get there
	var free_well := later_well                              # issue 21: a new town's well costs nothing; no town pays for another's
	var payer := Towns.active if (later_well or extra.has("outpost")) else owner_town(at)   # a new town is founded and paid for by the town shown in the top bar
	if (Towns.is_stall(kind) or Towns.fronts(kind)) and not on_quay:
		var tw := Towns.town_at(at, services) if Towns.is_stall(kind) else Towns.front_town(at, services)
		if tw >= 0:
			payer = int(services[tw].get("town", 0))
	if not second_of.is_empty():                            # B4: its own town pays, in coin and in stone for the levelling
		payer = int(second_of.town)
		if level_cost(at) + Coin.cost_stone(kind) > int(Towns.book(payer).stock.get("stone", 0)):
			return "Levelling this piazza takes %d stone and %s has %d." % [level_cost(at), str(Towns.book(payer).name), int(Towns.book(payer).stock.get("stone", 0))]
	if not bool(Towns.book(payer).founded):
		payer = 0
	dry_payer = payer
	dry_footing = int(over_water.get("stone", 0))
	var by_boat := later_well and bool(Founding.cfg().on) and sea_from >= 0   # J3, UI6: boats bring what it needs (found_fleet.gd)
	if by_boat:
		payer = sea_from
	elif later_well and bool(Founding.cfg().on) and Island.isles.size() > 1 and Island.which(at.x, at.y) != Island.which((Towns.book(payer).at as Vector2).x, (Towns.book(payer).at as Vector2).y):
		return str(Founding.cfg().how.sea)
	elif later_well and bool(Founding.cfg().on) and second_of.is_empty() and no_land_way(Towns.book(payer).at, at):   # N2: a spring beyond a cliff is reached like one across the sea
		return str(plots.cfg.lane.cliff.spring_words)
	if Towns.is_well(kind) and later_well and not bool(Founding.cfg().on) and level_cost(at) > int(Towns.book(payer).stock.get("stone", 0)):   # L1
		return "Levelling this piazza takes %d stone and %s has %d." % [level_cost(at), str(Towns.book(payer).name), int(Towns.book(payer).stock.get("stone", 0))]
	var poor := "" if free_well else PlaceRules.short(kind, level, payer)   # PL1: all the steps up to the level he has picked
	if poor == "" and not free_well:
		poor = Coin.cannot_afford(kind, payer)                  # it costs coin (v1.60)
	if poor != "":
		return poor
	if not over_water.is_empty() and int(Towns.book(payer).stock.get("stone", 0)) < int(PlaceRules.price(kind, level).get("stone", 0)) + int(over_water.stone):   # X4
		return "Its footing in the water takes %d stone more (%.1f m deep); %s has %d stone in all." % [int(over_water.stone), float(over_water.depth), str(Towns.book(payer).name), int(Towns.book(payer).stock.get("stone", 0))]
	if dry:                                                 # issue 14: the ghost asks "could it go here?" and changes nothing
		return ""
	if not free_well:
		Coin.pay(kind, payer)
		PlaceRules.pay_steps(kind, level, payer)
	else:
		Coin.last_stone = ""
	if not over_water.is_empty():
		var pb := Towns.book(payer)
		Stock.take(pb, "stone", int(over_water.stone), "footing")
		if Origins.on:
			Origins.spend(pb, int(over_water.stone))
		Records.note(payer, "stone", "building", int(over_water.stone))
	if Coin.last_stone != "":
		placed["stone"] = Coin.last_stone                    # M1: what it is built of
		placed["roof"] = Origins.roof_for(Towns.book(payer))   # M2: slate if the paying town holds slate
	placed["town"] = payer
	if Towns.is_second(kind):                               # B4: levelled and paid for at once; no site, no book
		var lv2 := level_cost(at)
		if hill:
			placed["pad_y"] = Levelling.default_y(level_heights(at))
		if lv2 > 0:
			Stock.take(payer, "stone", lv2, "levelling")
			Records.note(payer, "stone", "building", lv2)
	if Towns.is_well(kind):
		var as_site := later_well and bool(Founding.cfg().on)
		var lv_cost := level_cost(at) if later_well else 0     # L1: the first well of a game is levelled for nothing
		if hill:
			placed["pad_y"] = Levelling.default_y(level_heights(at))
		if lv_cost > 0 and not as_site:                       # founding switched off: the paying town pays at once
			Stock.take(payer, "stone", lv_cost, "levelling")
			Records.note(payer, "stone", "building", lv_cost)
		placed["town"] = Towns.open_book(at, Towns.name_for(at, _named_places(), Towns.books.size() + (0 if not later_well else 1)), not as_site, payer if later_well else -1)
		if as_site:
			placed["site"] = Founding.new_site()                # a later town starts as a construction site (T2)
			if lv_cost > 0:
				placed.site["level_stone"] = lv_cost              # L1: the site wants this much more stone
			placed.site["from"] = payer
			if by_boat:                                         # J3: its goods come by sea, not along a lane
				placed.site["boat"] = true
		elif not later_well:
			show_town(0)
	if dry:
		return ""
	if turn != 0:
		placed["turn"] = turn
	if not is_nan(face):
		placed["face"] = face
	placed.merge(extra)
	if not own_plots().giving.is_empty():                     # YARD1: with its plot of four corners
		placed["own_plot"] = own_plots().giving
	if level > 1:                                             # PL1 (SHR1: a look is not a level)
		placed["level" if PlaceRules.looks(kind).is_empty() else "look"] = level
	if kind == "slipway" and ramp_secs() > 0.0:                # N11: the masons lay it stone by stone
		placed["site"] = HarbourSite.begin_timed({"coin": Coin.cost(kind), "stone": Coin.cost_stone(kind)}, ramp_secs())
	if placed.has("pad_y"):
		Levelling.pads.append(pad_of(at, float(placed.pad_y)))
		Levelling.pads_new()
	if Stands.has(placed):                                    # N26
		Levelling.stands.append(Stands.pad(placed))
		Levelling.pads_new()
	for h in taken:                                           # the player agreed: these plots lose their approval
		Play.unapprove(h)
	_take_warn = {}
	services.append(placed)
	gaps().stands_there(placed)                               # N14, N15
	LastActs.did("built: " + kind, placed.at)
	_save_services()
	if soon() and stands_plain(placed):
		refresh_soon()                                            # the houses' looks follow; a plot under it stays empty
		show_now(placed)
	else:
		refresh(false)
	if BuildLive.on() and Founding.is_site(placed) and not bool(placed.site.get("boat", false)) and site_connected(placed):
		found_ask(placed)                                        # O11 step 6: its first load leaves today, and is there in the evening
	return ""


## B4: the founded town whose well is near enough for a second well at `at` (on the same island): {} or
## {"index", "town", "dist"}.
func second_town(at: Vector2) -> Dictionary:
	return Towns.second_for(at, services, func(a: Vector2, b: Vector2) -> bool: return Island.which(a.x, a.y) == Island.which(b.x, b.y))


## Is this placed thing a whole building with its own footprint (B1's piazza-scene buildings,
## F4's Blender-made ones)? They keep clear of other placed things and want fairly level ground.
## Issue 14: the place tool's ghost follows the mouse: where a click would put the building, and
## whether it can go there (a dry run of place_service; nothing changes). Worked out again only
## when the mouse has moved a little or the building was turned.
func _update_ghost() -> void:
	if PressYard.as_use(place_kind) != "":                  # O2: a house is chosen, nothing is put on the ground
		_ghost = {}
		press_hover(house_under(_mouse_at))
		return
	if Towns.is_piazzetta(place_kind) or place_kind in ["pier", "breakwall", "quay"]:   # B1, H1, L4, Q1: drawn, not placed: it has no ghost
		_ghost = {}
		return
	if own_plots().on():                                      # YARD1
		own_plots().hover()
		return
	var spot := place_spot(place_kind, _hover)
	if not _ghost.is_empty() and str(_ghost.kind) == place_kind and int(_ghost.turn) == place_turn and float(_ghost.get("rest", 0.0)) == place_rest and (_ghost.hover as Vector2).distance_to(_hover) < float(Play.cfg.get("place", {}).get("ghost_step", 0.4)):
		return
	dry_at = spot
	well_spot = false
	dry_stand = {}
	dry_way = Vector2.ZERO
	var why := place_service(place_kind, spot, false, true)
	_ghost = {"kind": place_kind, "at": dry_at, "turn": place_turn, "rest": place_rest, "why": why, "hover": _hover}
	var rest := place_rest if can_turn(place_kind) else 0.0   # DEMO-ROTATE
	if not dry_stand.is_empty():
		_ghost["own_stand"] = dry_stand
	if place_kind == "dockhouse" and dry_dir != Vector2.ZERO:   # H3: its footprint on the pier
		_ghost["dir"] = dry_dir
		_ghost["level"] = PlaceRules.picked(place_kind)
	if not dry_quay.is_empty():                              # KA9
		_ghost["face"] = dry_quay.face
		_ghost["deck_y"] = float(dry_quay.quay.y_deck)
	elif faces_lane(place_kind) and not is_nan(place_face) and dry_at.distance_to(_face_spot) < 0.01:
		_ghost["face"] = place_face + rest
	elif rest != 0.0:                                          # DEMO-ROTATE: turned by hand to an angle that is not square
		_ghost["face"] = rest
	_ghost["town"] = dry_payer                               # PL1
	_ghost["footing"] = dry_footing
	if PlaceRules.most(place_kind) > 1 and dry_way != Vector2.ZERO:
		_ghost["way"] = dry_way
	note = why if why != "" else "Click to build here: %s." % PlaceRules.price_words(place_kind, PlaceRules.picked(place_kind), dry_footing)   # overnight 4: the cost, where it can go
	if why == "" and not dry_quay.is_empty() and OnQuay.warning(self, place_kind, dry_quay.quay) != "":
		note = OnQuay.warning(self, place_kind, dry_quay.quay) + " " + note
	if why == "" and well_view != null and well_shown() == "cistern":   # COT2: it may stand there, but would it do any good?
		var worth: String = well_view.ground.worth(dry_at)
		if worth != "":
			note = Cisterns.say("worth_" + worth) + " " + note
	if well_spot and second_town(dry_at).is_empty() and Founding.by_well(place_kind):   # N37c: what a new town wants at this very spot
		var wants := Founding.price_words(level_cost(dry_at))
		note = str(Founding.cfg().words.here) % wants if why == "" else why + " " + str(Founding.cfg().words.there) % wants
	if place_kind == "slipway" and why == "" and ramp_joins_on() and hill:   # W2: will it join?
		var snap := shore_snap(spot)
		if snap.ok:
			snap.at = dry_at                                       # (KA5: its place, as just worked out)
			var way := ramp_join_at(snap.at, snap.dir)
			var jk := str(way.get("kind", "ground"))
			_ghost["joins"] = way
			_ghost["ramp"] = [snap.at, snap.dir]
			note = str(RampJoin.cfg().words[jk]) + " " + note
	if game_ui:
		game_ui.update.call_deferred()


## FS1: the same, and snug: it slides a little along the lane (or, away from lanes, over open ground) to stand against a house, a building or a quay beside it.
func place_spot(kind: String, at: Vector2) -> Vector2:
	var spot := _place_spot(kind, at)
	var S: Dictionary = Households.cfg.services.get(kind, {})
	if not gaps().round.cfg.kinds.has(kind) or not S.has("half") or dry_quay_under(kind, at):
		return spot
	var face := place_face
	var turn := place_turn if can_turn(kind) else 0
	var rest := place_rest if can_turn(kind) else 0.0          # DEMO-ROTATE
	if rest != 0.0:
		face = (0.0 if is_nan(face) else face) + rest
	var own := func(q: Vector2) -> Array:
		return service_keep(kind, q, 0.0, turn) if is_nan(face) else service_shape({"kind": kind, "at": q, "face": face, "turn": turn})
	var way := Vector2.ZERO
	if plots.lines.size() > 0:
		var n := plots.nearest(at)
		if n.path >= 0 and float(n.dist) <= float(Play.cfg.get("place", {}).get("snap_m", 6.0)) and at.distance_to(n.point) > 0.01:
			way = (at - (n.point as Vector2)).normalized().orthogonal()
	var go: Vector2 = gaps().round.slide(spot, way, own)
	if go == Vector2.ZERO:
		return spot
	if way == Vector2.ZERO:
		return spot + go
	var there := _place_spot(kind, at + go)                       # (the lane may bend: it is put against it again there)
	face = place_face
	if gaps().round.free_at(there, own):
		return there
	return _place_spot(kind, at)


func dry_quay_under(kind: String, at: Vector2) -> bool:
	return not OnQuay.under(self, kind, at).is_empty()


## Issue 14: where a click with the Build tool puts a whole building: next to the nearest lane if
## one is within snap metres (its side against the lane's edge), else where the mouse is.
func _place_spot(kind: String, at: Vector2) -> Vector2:
	var S: Dictionary = Households.cfg.services.get(kind, {})
	var P: Dictionary = Play.cfg.get("place", {})
	place_face = NAN
	var facing := faces_lane(kind)
	if not OnQuay.under(self, kind, at).is_empty():           # KA9: place_service finds its spot on a quay
		return at
	if not (S.has("half") or facing) or Towns.is_well(kind) or bool(S.get("shore", false)) or plots.lines.is_empty():
		return at
	var n := plots.nearest(at)
	if n.path < 0 or float(n.dist) > float(P.get("snap_m", 6.0)):
		return at
	var q: Vector2 = n.point
	var dir := at - q
	if dir.length() < 0.01:
		return at
	dir = dir.normalized()
	var t := place_turn if can_turn(kind) else 0
	var rest := place_rest if can_turn(kind) else 0.0          # DEMO-ROTATE: the turn by hand past the quarters
	if facing:
		# R8: turned to the lane's own angle there, door towards it; Shift + wheel adds the turn by hand to that
		var d: Array = S.get("door", [0, 1])
		var yaw0 := atan2(-dir.x, -dir.y) - atan2(float(d[0]), float(d[1]))
		var yaw := yaw0 + t * PI * 0.5 + rest
		var hf := svc_half(kind)
		var deep := absf(dir.dot(Vector2(cos(yaw), -sin(yaw)))) * float(hf[0]) + absf(dir.dot(Vector2(sin(yaw), cos(yaw)))) * float(hf[1])
		place_face = yaw0
		_face_spot = q + dir * (plots.half_w + float(P.get("snap_gap", 0.6)) + deep)
		var s := {"kind": kind, "at": _face_spot, "face": yaw0 + rest, "turn": t}
		if hill and Stands.knows(s):                              # N26: on a slope room for the terrace before its door, as far as there is some
			_face_spot = Stands.set_back(self, s, dir, float(P.get("snap_gap", 0.6)))
		return _face_spot
	var hx := float(S.half[t % 2])
	var hz := float(S.half[(t + 1) % 2])
	var reach := absf(dir.x) * hx + absf(dir.y) * hz            # how far the footprint reaches towards the lane
	if rest != 0.0:                                             # DEMO-ROTATE: turned to any angle: as far as its nearest corner reaches
		var y := t * PI * 0.5 + rest
		reach = absf(dir.dot(Vector2(cos(y), -sin(y)))) * float(S.half[0]) + absf(dir.dot(Vector2(sin(y), cos(y)))) * float(S.half[1])
	return q + dir * (plots.half_w + float(P.get("snap_gap", 0.6)) + reach)


static func whole_building(kind: String) -> bool:
	var S: Dictionary = Households.cfg.services.get(kind, {})
	return S.has("building") or bool(S.get("own_base", false)) or bool(S.get("whole", false))   # M1: `whole` = a model that follows the slope rule with the game's own base under it


## The approved plots with no house yet that a placed thing's kept-clear square would take (F3).
func approved_under(sq: Array) -> Array:
	var out := []
	for h in _usable:
		if h.kind != "annex" and Plots._overlap(h.poly, sq) and Play.is_approved(h):
			out.append(h)
	return out


## The named places of this ground, for naming towns (F1): [{"at", "label"}].
func _named_places() -> Array:
	var out := []
	if land == "island" and Island.ready():
		for st in Island.sites():                             # every island's coves (J2)
			out.append({"at": st.at, "label": str(st.town_name)})
	return out


## Placed things are kept while the scene is reloaded (a change of lighting, crookedness or
## colours rebuilds it), for the ground they were placed on.
func _save_services() -> void:
	if SaltPans.know(services) and terrace_view != null and is_instance_valid(terrace_view.main):   # O14: their icon on the map from far off
		terrace_view.main.terrace_icons()
	Goats.know(services)                                       # GOAT1
	saved_services = []
	for s in services:
		var keep := {"land": land, "kind": s.kind, "at": s.at, "off": s.get("off", [])}
		for k in s:                                           # v1.141: every detail that can be written (was: dir, level, town, site)
			if not keep.has(k):
				var c: Variant = SaveGame._clean(s[k])
				if c != null:
					keep[k] = c
		saved_services.append(keep)


## Materials for kit pieces used by services (the shrine): its stone; other slots keep the
## model's own colours.
func _service_km() -> Dictionary:
	if not mats.has("service_stone"):
		var sm := StandardMaterial3D.new()
		sm.vertex_color_use_as_albedo = true
		sm.albedo_color = Color(0.72, 0.69, 0.63)
		sm.roughness = 0.9
		mats["service_stone"] = sm
	return {"Stone": mats["service_stone"]}


## The number in `services` of the placed thing nearest a spot, if one is within reach of the click (-1 = none). that (if given) = this very one
## (D3: a quay's panel took away the pier that starts from it, if that began near its middle).
func placed_at(at: Vector2, that := {}) -> int:
	var best := -1
	var bd := 3.0
	for i in services.size():
		if not that.is_empty():
			if is_same(services[i], that):
				best = i
			continue
		var d: float = (services[i].at as Vector2).distance_to(at)
		if str(services[i].kind) == "dockhouse" and services[i].has("dir") and Plots._inside(dockhouse_rect(services[i]), at):   # H3: anywhere on it
			d = 0.0
		if str(services[i].kind) == "pier":                      # H1: anywhere on its deck
			d = minf(d, Piers.dist(Piers.line_of(services[i], dock_length() - Piers.head()), at) + 1.0)
		if str(services[i].kind) == "breakwall" and services[i].has("pts"):   # L4: anywhere on it
			d = minf(d, Breakwall.dist(services[i].pts, at))
		if services[i].has("on_quay") and Plots._inside(service_shape(services[i]), at):   # KA9: before the quay it stands on
			d = minf(d, 1.0)
		if str(services[i].kind) == "quay" and services[i].has("poly"):   # Q1: anywhere on it, but what stands on it first
			d = 2.9 if Quay.away(services[i].poly, at) <= 0.0 else 9.0
		if services[i].has("pools"):                             # O14: anywhere on them
			d = 2.8 if SaltPans.covers(services[i], at) else 9.0
		if services[i].has("own_plot") and Geometry2D.is_point_in_polygon(at, services[i].own_plot.poly):   # YARD1: anywhere on its plot
			d = minf(d, 2.7)
		if d < bd:
			bd = d
			best = i
	return best


## Why the placed thing number `i` cannot be deleted now, in words ("" = it can).
func cannot_remove(i: int) -> String:
	var gone: Dictionary = services[i]
	var why := Towns.remove_check(i, services)
	if why == "" and str(gone.kind) in ["dock", "pier"]:       # H1: not while a pier leaves from it
		var mine := Piers.line_of(gone, dock_length() - Piers.head())
		for o in services:
			if o != gone and str(o.kind) == "pier" and str(o.get("from", "shore")) == "pier" and Piers.dist(mine, o.at) <= float(Piers.cfg.joined_within):
				why = "Delete the pier that starts from it first."
			if str(o.kind) == "dockhouse" and str(o.get("on", "")) == "pier" and Piers.dist(mine, o.at) <= float(Piers.cfg.joined_within):   # H3
				why = "Delete the dockhouse that stands on it first."
	if why != "":
		return why
	var gt := int(gone.get("town", 0))
	if Towns.is_well(str(gone.kind)) and not gone.has("site"):   # F1: a town with people or buildings keeps its well
		if Play.families(gt) > 0 or services.any(func(s): return s != gone and int(s.get("town", 0)) == gt):
			return "A town's well cannot be deleted while families live there or its buildings stand."
	if Towns.is_piazzetta(str(gone.kind)):                     # B1: not while stalls stand on it
		for o in services:
			if o != gone and Towns.is_stall(str(o.kind)) and Towns.on_piazza(gone.at, o.at):
				return "Delete its stalls first: a piazzetta cannot go while stalls stand on it."
	if str(gone.kind) == "breakwall" and gone.has("pts") and not gone.has("site") and breakwalls().holds(gone) != "":   # BW1: not while a pier starts from it
		return breakwalls().holds(gone)
	if str(gone.kind) == "quay" and quays().holds(gone) != "":   # Q1
		return str(Quay.cfg.words.stands) % quays().holds(gone)
	if gone.has("own_plot") and cottages_of(gone).any(func(h): return int(Play.homes.get(str(h.pid), 0)) > 0):   # YARD1: the cottage stands on its plot
		return own_plots().OwnPlot.words("family")
	return ""


## N32: delete the placed thing at a spot, as the player asks for it: with one question first for what is dear or a town cannot do without
## (ui.json ask.kinds). True if there was something to delete there. `after` is called once it is gone.
func ask_remove(at: Vector2, that := {}, after := Callable()) -> bool:
	var i := placed_at(at, that)
	if i < 0:
		return false
	var s: Dictionary = services[i]
	var go := func():
		if remove_service(s.at, s) and after.is_valid():
			after.call()
	if cannot_remove(i) != "" or game_ui == null or not (GameUI.cfg.ask.kinds as Array).has(str(s.kind)):
		go.call()                                                # (one that cannot go says why, without a question)
		return true
	var A: Dictionary = GameUI.cfg.ask
	var nm := str(Households.cfg.services[s.kind].name)
	AskBox.open(game_ui, str(A.delete_title) % nm, str(A.delete_words) % _back_words(s), [{"words": A.delete_yes}, {"words": A.delete_no}], func(n: int):
		if n == 0:
			go.call())
	return true


## Delete the service nearest a spot, if one is within reach of the click. True if one went. that (if given) = this very one.
func remove_service(at: Vector2, that := {}) -> bool:
	var best := placed_at(at, that)
	if best < 0:
		return false
	var why := cannot_remove(best)
	if why != "":
		note = why
		if game_ui:
			game_ui.toast(why)
		return false
	var gone: Dictionary = services[best]
	var gt := int(gone.get("town", 0))
	if str(gone.kind) == Cisterns.KIND:
		_drop_cottages(gone)
	var sq := service_shape(gone, float(Households.cfg.services.clear))
	if gone.has("site"):                                     # O11 step 6: what is set aside for it is free again, what is on its way or lies there comes back by carrier
		BuildLive.call_off(self, str((gone.site as Dictionary).get("key", "")))
	if HarbourSite.is_one(gone):                            # W1: the usual share of what was put in so far
		var sb := Towns.book(gt)
		var sback := HarbourSite.back(gone.site, float(Coin.cfg.refund_share))
		var parts := Origins.take(Origins.heap(gone.site), int(sback.stone))
		for g in HarbourSite.GOODS:
			Stock.put(sb, g, int(sback[g]), "back", parts)
			if int(sback[g]) > 0:
				Records.note(int(sb.id), g, "back", int(sback[g]))
		sb.purse = int(sb.purse) + int(sback.coin)
		if int(sback.coin) > 0:
			Records.note(int(sb.id), "coin", "back", int(sback.coin))
		note = "Gave the %s up: %s came back." % [str(Households.cfg.services[gone.kind].name), Piers.price(sback) if Piers.price(sback) != "free" else "nothing"]
	elif gone.has("site"):                                  # what was carried there goes back to the town that sent it
		if Towns.is_well(str(gone.kind)):                      # N37: and so do the loads on their way there: its routes are over
			for r in Routes.list.duplicate():
				if int(r.to) == gt:
					end_route(r)
		var fb := Towns.book(int(gone.site.get("from", 0)))
		fb.purse = int(fb.purse) + int(gone.site.coin)
		Stock.put(fb, "stone", int(gone.site.stone), "back", Origins.heap(gone.site))   # M1: it comes back as what it was
		Stock.put(fb, "wood", int(gone.site.get("wood", 0)), "back")   # START1
		Records.note(int(fb.id), "wood", "back", int(gone.site.get("wood", 0)))
		Records.note(int(fb.id), "coin", "back", int(gone.site.coin))
		Records.note(int(fb.id), "stone", "back", int(gone.site.stone))
		# (START1: no share of the well's price: a later town's well costs nothing, so 15 coin came out of nowhere here)
	elif str(gone.kind) == "quay":                          # Q1: part of its stone and coin comes back
		var qb := Towns.book(gt)
		var qback := Quay.back(gone.get("paid", {}), float(Coin.cfg.refund_share))
		Stock.put(qb, "stone", int(qback.stone), "back")
		qb.purse = int(qb.purse) + int(qback.coin)
		if int(qback.stone) > 0:
			Origins.gain(qb, str(qb.get("stone_origin", "plain")), int(qback.stone))
		Records.note(int(qb.id), "stone", "back", int(qback.stone))
		Records.note(int(qb.id), "coin", "back", int(qback.coin))
		note = str(Quay.cfg.words.back) % [int(qback.stone), int(qback.coin)]
	elif str(gone.kind) == "breakwall":                     # L4: part of its stone comes back
		var wb := Towns.book(gt)
		var wback := Breakwall.back(gone.get("paid", {}), float(Coin.cfg.refund_share))
		Stock.put(wb, "stone", int(wback.stone), "back")
		if int(wback.stone) > 0:
			Origins.gain(wb, str(wb.get("stone_origin", "plain")), int(wback.stone))
		Records.note(int(wb.id), "stone", "back", int(wback.stone))
		note = str(Breakwall.cfg.words.back) % int(wback.stone)
	elif str(gone.kind) == "pier":                          # H1: part of its wood and stone comes back
		var pb2 := Towns.book(gt)
		var back := Piers.back(gone.get("paid", {}), float(Coin.cfg.refund_share))
		Stock.put(pb2, "wood", int(back.wood), "back")
		Stock.put(pb2, "stone", int(back.stone), "back")
		pb2.purse = int(pb2.purse) + int(back.coin)
		if int(back.stone) > 0:
			Origins.gain(pb2, str(pb2.get("stone_origin", "plain")), int(back.stone))
		Records.note(int(pb2.id), "wood", "back", int(back.wood))
		Records.note(int(pb2.id), "stone", "back", int(back.stone))
		note = "Deleted the pier: %s came back." % Piers.price(back)
	else:
		Coin.refund(str(gone.kind), gt)                       # part of its price comes back to its town (v1.60)
	LastActs.did("deleted: " + str(gone.kind), gone.at)
	_place_gone(best)                                         # K3: the goods and loads of the later places move up with them
	services.remove_at(best)
	if gone.has("own_plot"):                                  # YARD1: its ground goes with it
		own_plots().gone(gone)
	if str(gone.kind) == "quay":
		quays().forget()
		quays_changed()
	if str(gone.kind) in ["breakwall", "pier"]:                # L4: boats may sail where it stood
		_pier_sig = "-"
		_sync_pier_blocks()
	if Towns.is_well(str(gone.kind)):
		Towns.close_book(gt)
		Records.drop(gt)
		for i in Play.approved.size():                          # plots approved for it go to whichever town is nearest now
			if i < Play.approved_town.size() and int(Play.approved_town[i]) == gt:
				Play.approved_town[i] = owner_town(Play.approved[i], true)
	_save_services()
	refresh(false)                                             # a plot it stood on can be built again
	return true


# ---- B1 (v1.186): piazzettas, small squares the player draws ----


## Whether a piazzetta may be built on this outline, whose town it would be, and what it costs:
## {"why": "" or the reason, "poly", "at", "area", "town", "coin", "stone", "level_stone", "pad_y"}.
func piazzetta_plan(poly: PackedVector2Array) -> Dictionary:
	Towns.ready()
	Households.ready()
	var Z: Dictionary = Towns.cfg.piazzetta
	var out := {"why": "", "poly": poly, "coin": int(Z.coin), "stone": 0, "level_stone": 0, "town": Towns.active}
	if not bool(Z.get("on", true)):
		out.why = "Piazzettas are switched off (Test tools)."
		return out
	if poly.size() != 4:
		out.why = "Click two corners of one side, then how deep it goes."
		return out
	var w := poly[0].distance_to(poly[1])
	var d := poly[1].distance_to(poly[2])
	var at := (poly[0] + poly[1] + poly[2] + poly[3]) * 0.25
	out["at"] = at
	out["area"] = w * d
	if minf(w, d) < float(Z.side_min) - 0.01:
		out.why = "A piazzetta is at least %d m on each side." % int(Z.side_min)
		return out
	if Towns.wells(services).is_empty():
		out.why = "Found a town first: a piazzetta belongs to a town."
		return out
	var clear := float(Households.cfg.services.clear)
	var grown := PiazzaShape.grown(poly, clear)
	var lo := INF
	var hi := -INF
	for i in 4:                                                # the ground under it: corners, the middles of its sides, its middle
		for q in [poly[i], (poly[i] + poly[(i + 1) % 4]) * 0.5, at]:
			var gy := height_raw(q.x, q.y) if hill else 0.0
			lo = minf(lo, gy)
			hi = maxf(hi, gy)
	if hill and lo < float(Z.sea_above):
		out.why = "Part of it would be in the sea."
		return out
	if hill and hi - lo > float(Z.drop_max):
		out.why = "The ground falls %.0f m across it: too steep to level (at most %d m)." % [hi - lo, int(Z.drop_max)]
		return out
	for h in plots.houses:                                     # never over a house or an approved plot (issue 12, R1)
		if (h.has("pid") or h.has("of_pid")) and Plots._overlap(h.poly, Array(grown)):
			out.why = "A house or an approved plot stands there: a piazzetta goes beside houses, never over them."
			return out
	out.why = site_under("piazzetta", at, Vector2.ZERO, Array(grown))   # W1: nor on the ground of a quay still being built
	if out.why != "":
		return out
	for o in services:
		if Plots._overlap(service_shape(o, clear), Array(poly)):
			out.why = "Too close to the %s." % ("piazza" if Towns.is_well(str(o.kind)) else str(Households.cfg.services.get(str(o.kind), {}).get("name", o.kind)))
			return out
	var LP: Dictionary = plots.cfg.get("lane", {}).get("paving", {}) if not plots.cfg.is_empty() else {}
	var inner := PiazzaShape.grown(poly, -float(LP.get("edge", 1.0)) - plots.half_w)
	if inner.size() >= 3:
		for ln in plots.lines:
			for piece in Geometry2D.intersect_polyline_with_polygon(ln.pts, inner):
				var run := 0.0
				for i in piece.size() - 1:
					run += piece[i].distance_to(piece[i + 1])
				if run >= float(LP.get("least", 1.0)):
					out.why = "A lane runs across it. Draw it beside the lane, or up to the lane's edge."
					return out
	var tid := owner_town(at)
	if not bool(Towns.book(tid).founded):
		tid = 0
	out.town = tid
	out.stone = int(ceil(float(out.area) / 100.0 * float(Z.stone_per_100m2)))
	if hill:                                                   # the levelling, as the main piazza: the stone the slope asks for
		var key := Towns._rkey(at)
		var had = Towns.shapes.get(key)
		var had_r = Towns.well_r.get(key)
		Towns.shapes[key] = poly
		Towns.well_r[key] = sqrt(float(out.area) / PI)
		var hs := level_heights(at)
		out["pad_y"] = Levelling.default_y(hs)
		out.level_stone = Levelling.cost(hs, float(out.pad_y))
		if had == null:
			Towns.shapes.erase(key)
		else:
			Towns.shapes[key] = had
		if had_r == null:
			Towns.well_r.erase(key)
		else:
			Towns.well_r[key] = had_r
	var b := Towns.book(tid)
	var nm := str(b.name) if str(b.name) != "" else "the town"
	if int(out.coin) > int(b.purse):
		out.why = "It costs %d coin and %s has %d." % [int(out.coin), nm, int(b.purse)]
	elif int(out.stone) + int(out.level_stone) > int(b.stock.get("stone", 0)):
		out.why = "It takes %d stone (%d to pave it, %d to level the slope) and %s has %d." % [int(out.stone) + int(out.level_stone), int(out.stone), int(out.level_stone), nm, int(b.stock.get("stone", 0))]
	return out


## The price in words: "20 coin + 5 stone (2 of it to level the slope)".
static func piazzetta_price(plan: Dictionary) -> String:
	var st := int(plan.get("stone", 0)) + int(plan.get("level_stone", 0))
	var t := "%d coin" % int(plan.get("coin", 0))
	if st > 0:
		t += " + %d stone" % st
		if int(plan.get("level_stone", 0)) > 0:
			t += " (%d of it to level the slope)" % int(plan.level_stone)
	return t


## Build a piazzetta on this outline: paid for by its town, levelled, walled and paved by the next
## refresh, and the plots replanned round it (built houses stay as they are). "" or why not.
func place_piazzetta(poly: PackedVector2Array) -> String:
	var plan := piazzetta_plan(poly)
	if str(plan.why) != "":
		return str(plan.why)
	var at: Vector2 = plan.at
	var tid := int(plan.town)
	var placed := {"kind": str(Towns.cfg.piazzetta.kind), "at": at, "y": height(at.x, at.y) if hill else 0.0, "town": tid,
		"piazza_poly": poly, "piazza_base": poly.duplicate(), "piazza_area": float(plan.area), "piazza_r": sqrt(float(plan.area) / PI)}
	if plan.has("pad_y"):
		placed["pad_y"] = float(plan.pad_y)
		placed.y = float(plan.pad_y)
	var b := Towns.book(tid)
	var st := int(plan.stone) + int(plan.level_stone)
	b.purse = int(b.purse) - int(plan.coin)
	Records.note(int(b.id), "coin", "building", int(plan.coin))
	if st > 0:
		Stock.take(b, "stone", st, "building", true)
		Records.note(int(b.id), "stone", "building", st)
	placed["paid"] = {"coin": int(plan.coin), "stone": st}
	services.append(placed)
	LastActs.did("built: piazzetta", at)
	_save_services()
	refresh(true)
	return ""


# ---- Plan H1 (v1.198): piers drawn like paths. Rules in scripts/piers.gd ----


## B5: give up the corners clicked so far and start the piazzetta again. False when none was begun.
func piazzetta_again() -> bool:
	if tool != "place" or not Towns.is_piazzetta(place_kind) or pz_pts.is_empty():
		return false
	pz_pts = []
	pz_keep = true
	note = "Started again. Piazzetta: click one corner."
	_draw_preview()
	_status()
	return true


func _piazzetta_click() -> void:
	if pz_pts.size() < 2:
		if pz_pts.size() == 1 and (pz_pts[0] as Vector2).distance_to(_hover) < 0.5:
			return
		pz_pts.append(_hover)
		pz_keep = false
		note = "Now click the other end of that side." if pz_pts.size() == 1 else "Now click how deep it goes."
	else:
		var why := place_piazzetta(piazzetta_rect(pz_pts[0], pz_pts[1], _hover))
		pz_pts = []
		pz_keep = true
		note = why if why != "" else "Built a piazzetta. Stalls can stand on it."
		if why != "" and game_ui:
			game_ui.toast(why)
	_draw_preview()
	_status()


var place_face := NAN                       # R8: the facing place_spot last worked out (radians), or NAN
var _face_spot := Vector2.INF
var place_turn := 0                         # issue 14: quarter turns for the next building placed (DEMO-ROTATE: Shift + wheel)
var place_rest := 0.0                       # DEMO-ROTATE: and the turn past those quarters, radians, 0 up to a quarter (0 = square)
var dry_dir := Vector2.ZERO                 # H3: the way a dockhouse on a pier would run, from the last dry run
var well_spot := false                       # N37c: that run found the ground right for a well
var dry_quay := {}                          # KA9: and how it would stand on a quay there (OnQuay.fit)
var _quay_asked := Vector2.INF              # ... for a click at this spot
var dry_stand := {}                         # N26: and what it would stand on there (Stands.plan)
var dry_at := Vector2.ZERO                  # issue 14: where the last dry run of place_service put the thing



var _mouse_at := Vector2.ZERO              # where on the screen the pointer was last looked under


## O2: the olive press: a house is chosen for it with the place tool (scripts/press_yard.gd).
var _presses: PressYard = null


func presses() -> PressYard:
	if _presses == null:
		_presses = PressYard.new(self)
	return _presses


func press_hover(h) -> void:
	if h == null:
		press_house = null
		note = ""
	else:
		var why := presses().why_not(h)
		press_house = [h, why]
		note = why if why != "" else str(PressYard.cfg.words.price) % Coin.price(place_kind)
	if game_ui:
		game_ui.update.call_deferred()


func press_click(h) -> void:
	var why := presses().make(h)
	press_house = null
	note = why if why != "" else str(PressYard.cfg.words.done) % int(Trades.cfg.trades.olive_grower.press.each)
	if game_ui:
		game_ui.toast(note)
	_draw_preview()
	_status()
