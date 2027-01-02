@abstract
extends "res://scripts/field/field_harbour.gd"
## The field: the boats of the towns (S2, out of field_harbour.gd). Where they lie, the fishing boats going out and coming home, their sails, nets and catch, and the boatyard's book.
## Part of PlotField: see field_base.gd.

var _boats_sig := ""
var dry_boat := Callable()                   # R9: supplied by main.gd: (node, 0..1) how far out of the water a boat on a ramp is
var lean_boat := Callable()                  # T2: supplied by main.gd: (node, radians) how far a boat leans under sail, on top of riding the waves
var move_boat := Callable()                  # supplied by main.gd: (node, transform) moves a boat that rides the sea (C1)
## ---- J5: outposts (rules in outposts.gd, numbers in data/outposts.json) ----
var _outpost_boats := {}                # the camp's place as text -> the boat's node
## ---- J3: founding by boat (rules in voyages.gd, numbers in data/boats.json) ----
var _voyage_boats := {}                 # voyage id -> the boat's node
var night_boats_on: bool:                   # F4: flag --nonightboats: anchovy boats go out by day like the fishing boats, with no lamp
	get:
		return not Engine.has_meta("nonightboats")
## Overnight 3: the boats a town owns but is not using, moored alongside its dock (or off its
## boatyard's shore if it has no dock).
## Numbers: data/boatyard.json moored. Drawn again only when what is moored changes.
var moored_node: Node3D
var _moored_sig := ""
var _moored_t := 0.0
## J4: the route boats, for show: each sails from its town's dock to the other town's dock
## in the morning and back in the afternoon (the fishing boats' day, BoatRoutes).
var _route_boats := {}
var _trade_ships := {}                  # town id -> the trading ship's node (J6)
var _sailed_at := -1.0                      # H1: the game's clock when the boats last moved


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
		if not Routes.is_land(r) and not Routes.lent(r):        # (TRADE2: a route whose boat is away on a trip sent once: that trip holds it)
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


## How many seconds after the day's beginning it is this hour of the day (the turning round of Coin.hour, for the light part of the day).
func _second_of(hour: float) -> float:
	var D: Dictionary = Coin.cfg.day
	return clampf(inverse_lerp(float(D.dawn_hour), float(D.dusk_hour), hour), 0.0, 1.0) * float(D.night_from) * float(Coin.cfg.rent.every_seconds)


## What HoistShow.sea wants to know of a leg: seconds since the boat left, seconds until it is there, and the berth it comes to.
func _sea_leg(gone: float, left: float, sp: Dictionary) -> Dictionary:
	return {"gone": gone, "left": left if sp.get("how", "") == "deck" else INF, "fast": _sea_fast, "feet": feet(),
		"next": Transform3D(Basis(Vector3.UP, float(sp.yaw)), Vector3(sp.at.x, 0.0, sp.at.y))}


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
		var sails := _sails_fishing(boat)                        # SAIL1: a tartana creeps until its sail is up, and again once it is in
		if sails != Vector2.ZERO and str(BoatRoutes.state(ph, S)) in ["out", "back"]:
			var home_ := ph >= float(S.back_from)
			at_ph = SailPace.when(ends if home_ else {}, ph, float(S.back_from if home_ else S.out_from), float(S.back_to if home_ else S.out_to), day_len, float(S.get("gather", 0.0)), BoatRoutes.length(course), sort, SailPace.turned(sails) if home_ else sails)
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
				course, float(S.get("gather", 0.0)), Vector2(float(boat.get_meta("first", 0.0)), SailPace.REST))


## SAIL1: the two ends of the way of a fishing boat that sails, a tartana at its own place on the water (SailPace.ends); ZERO: it is rowed, or goes as before.
func _sails_fishing(boat: Node3D) -> Vector2:
	if not boat.has_meta(&"big_boat") or boat.has_meta(&"haul") or boat.has_meta(&"ramp") or not SailPace.on():
		return Vector2.ZERO
	return Vector2(float(boat.get_meta(&"first", 0.0)), SailPace.REST)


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
		return SailingBoat.can(node)
	var b: SailingBoat = node.get_meta(&"sailing")
	return not (b.rests(t.origin, tied, _sea_planes) or b.waits(t.origin, _sea_game, _sea_real, _sea_eye))


## A new tartana or leudo and what it is doing (after _sails()). t: where it is; doing: "" tied up, "out" or "back" along its course (on its way back from the
## course's end to its beginning), "fishing" lying at its ground; phase: now, from .. to: when that leg begins and ends, in parts of the day;
## or "round": it goes round with its sail up (an exploring boat); gather: as FishTrips.gone; ends: what is at the course's beginning and at its end (SailPace.ends).
func _under_sail(node: Node3D, key: String, t: Transform3D, doing: String, phase: float, from: float, to: float, course: PackedVector2Array, gather: float, ends: Vector2) -> void:
	var b := SailingBoat.of(node, key)
	if b == null:
		return
	var W := {"tied": doing == "", "lying": doing == "fishing", "stays": b.stays}
	if doing == "out" or doing == "back":
		var day := float(Coin.cfg.rent.every_seconds)
		var asks := [from, to, course, gather, ends, doing]
		if b.leg != asks:                                        # (the two marks of a leg are looked for once)
			b.leg = asks
			b.marks = SailPace.marks((to - from) * day, BoatRoutes.length(course), gather, str(node.get_meta(&"big_boat", "gozzo")), ends if doing == "out" else SailPace.turned(ends), doing == "out" and key.begins_with("fish"))
		var gone := (phase - from) * day
		W["since"] = b.marks.x + gone
		W["until"] = b.marks.y - gone
	var lean := b.work(t, W, _sea_fast, _sea_eye)
	if lean != b.leaned and (absf(lean - b.leaned) > 0.0004 or lean == 0.0) and lean_boat.is_valid():
		b.leaned = lean
		lean_boat.call(node, lean)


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
