class_name BoatWays
extends RefCounted
## E3: the town's side of sea_traffic.gd: which boats sail today, from where to where and when, and the ways they were given. The five
## places in plot_field.gd that draw boats ask it: way(key, "out" or "back", the usual course) and late(key, leg, the usual turn).
## Worked out again when a berth, a route, a founding trip changes, a little in each frame; the
## boats keep their old ways until then. `--oldways` starts the game without it, for before-and-after pictures.

const Pace := preload("res://scripts/pace.gd")

var f: PlotField
var plan: SeaTraffic
var _given := {}                       # key -> {"out" / "back": {"usual": the course it is for, "way", "late"}}: what the boats sail by now
var _wait := {}                        # new ways of boats that are still at sea on their old one
var _trips := {}                       # founding trips and boats away exploring: key -> {"out" / "back": [the side it keeps to, its way, the course it is for]}
var _alone := {}                       # those of them that found a way clear of everybody when they were sent, and on which day: number -> when it began
var _doing: SeaTraffic
var _sig := ""
var _solid := {}                       # 2 m squares a boat keeps out of: docks, dockhouses, boats at their places
var _solid_for := -1
const WAITS := 60000                    # LD1: milliseconds it waits at most for the day's plan
const DAYS := 6                         # how many days' answers are remembered
var _had := {}                          # LD1: what a day is known by (_key_of) -> the ways the boats were given on it (SeaTraffic.answer)
var _before := {}                       # the last of them that a save brought along
var _doing_key := 0
var _ask_key := false                   # BOAT1: _doing has just been begun: is it a day like one before?
var _handed := false                    # BOAT1: its ways are handed out already
var plan_key := 0                       # ... and the day whose ways they have now
var _since := 0                         # when the answer to the last change was put off first


func _init(field: PlotField) -> void:
	f = field
	SeaTraffic.ready()


static func on() -> bool:
	return SeaTraffic.on() and PlotField.land == "island" and not PlotField.flag("--oldways")


## The course a boat keeps to on this leg, from its home to the other end (the boat comes home along it the other way round).
func way(key: String, leg: String, usual: PackedVector2Array) -> PackedVector2Array:
	if not on():
		return usual
	if key.begins_with("voyage:"):                              # it is laid out once, when it is sent (_trip_ways), and kept
		if not _keeps(key, leg, usual):
			_keep(key, leg, usual, float(SeaTraffic.cfg.right.far[0]))
		return _trips[key][leg][1]
	var g: Dictionary = _given.get(key, {}).get(leg, {})
	if g.is_empty() or g.usual == usual:
		return usual if g.is_empty() else g.way
	var same := usual.size() > 1 and (g.usual as PackedVector2Array).size() > 1 and usual[0].distance_to(g.usual[0]) < 1.0 and usual[-1].distance_to(g.usual[-1]) < 1.0
	return g.way if same else usual                             # (N34: the usual way was laid anew between the same two berths: the boat keeps to its own, and does not jump; its berth has moved: the usual way until it is home)


## N34: does this founding trip, or boat away exploring, have its way for this leg already?
func _keeps(key: String, leg: String, usual: PackedVector2Array) -> bool:
	return _trips.has(key) and _trips[key].has(leg) and _trips[key][leg][2] == usual


func _keep(key: String, leg: String, usual: PackedVector2Array, side: float) -> void:
	if not _trips.has(key):
		_trips[key] = {}
	_trips[key][leg] = [side, SeaTraffic.beside(usual, side if leg == "out" else -side, 0.0, 0.0, may()), usual]            # (usual: LH1: its way home may be another one than its way out)


func late(key: String, leg: String, usual: float) -> float:
	var g: Dictionary = _given.get(key, {}).get(leg, {})
	return usual if g.is_empty() or not on() else usual + float(g.late)


## Once a frame, before the boats are moved. `all` = to the end now (for the checks). BOAT1 (30 Dec 2026): in play nothing is worked out in one go, not even after a load: that was a stop of two seconds on
## Adam's PC, for a plan that was thrown away as soon as the plan of the day was there. In the first picture every boat gets the way it had when the town was saved, or else one to the right
## of the middle that no other boat has on the same water, without counting whom it meets; the real ones follow in slices, and nobody at sea jumps (_hand_out).
func look(all := false) -> void:
	if not on():
		return
	var first := _sig == ""
	all = all or first and (not PlotField.spread or Pace.old)
	var _fn := FreezeLog.now()
	for e in _trips_today():                                   # (one that is just sent off has its way at once)
		if plan != null and float(e[2]) >= 0.0 and not _trips.has("voyage:" + e[0]):
			_trip(e)
	var sig := _signature()
	_fn = FreezeLog.fine(" ways: today", _fn)
	if sig == _sig or all or first or not f.day_plan_due():
		_since = 0
	else:                                                      # LD1: the day's plan is not made yet: it changes the boats' hours, and all of this would have to be done again
		_since = Time.get_ticks_msec() if _since == 0 else _since
		if Time.get_ticks_msec() - _since < WAITS:
			sig = _sig
	if sig != _sig:
		_sig = sig
		if not KeptWays.boats.is_empty():                        # LD1: just loaded
			_had = KeptWays.boats.get("days", {})
			_alone = KeptWays.boats.get("alone", {})
			_parts_were = KeptWays.boats.get("of", {})
			_before = _had.values()[-1] if not _had.is_empty() else {}
			KeptWays.boats = {}
		var bs := _boats()
		_fn = FreezeLog.fine(" ways: boats", _fn)
		var ok := may()
		_fn = FreezeLog.fine(" ways: may", _fn)
		_doing = SeaTraffic.new(bs, ok, float(Coin.cfg.rent.every_seconds))
		_handed = false
		_ask_key = true
		if not all and not first:
			return                                                 # (BOAT1: the rest of it in the next picture)
	if _ask_key:
		_ask_key = false
		_doing_key = _key_of(_doing.boats)
		_fn = FreezeLog.fine(" ways: known by", _fn)
		if _had.has(_doing_key):                                 # LD1: a day just like one before
			_doing.take(_had[_doing_key])
			KeptWays.said["boats"] = int(KeptWays.said.get("boats", 0)) + 1
			if not _parts_were.is_empty():
				KeptWays.tell("boats", "the boats' ways of a day taken from the save")
				_parts_were = {}
		elif first and not (all and _before.is_empty()):         # LD1: just loaded, and the day's plan is not there yet: the ways of the last day until it is
			_doing.take(_before, not all)
			_doing_key = 0
			_sig = "for now"
		elif not _parts_were.is_empty():                         # FPS2
			KeptWays.tell("boats", "the boats' ways are looked for afresh: another now than when it was saved: %s" % ", ".join(PackedStringArray(KeptWays.others(_parts_were, _parts))))
			_parts_were = {}
		for k in _trips:                                         # (the very ways they keep to, also when a new pier would shape them otherwise)
			for leg in ["out", "back"]:
				if _trips[k].has(leg):
					_doing.ways[SeaTraffic.way_key(k, float(_trips[k][leg][0]) * (1.0 if leg == "out" else -1.0), leg == "back" and _trips[k].has("out") and _trips[k].out[2] != _trips[k].back[2])] = _trips[k][leg][1]
		_fn = FreezeLog.fine(" ways: begin", _fn)
		if not all:
			if first:                                                # BOAT1: which way each takes is known; only where it is through the day is still to be written down, for those sent off later
				_ways_ready()
				_hand_out(true)
			return
	if _doing != null and _doing.work(100000.0 if all else float(SeaTraffic.cfg.slice_ms)):
		if not _handed:
			_ways_ready()
		plan = _doing
		_doing = null
		if _doing_key != 0:                                      # LD1
			_had.erase(_doing_key)
			_had[_doing_key] = plan.answer()
			while _had.size() > DAYS:
				_had.erase(_had.keys()[0])
		plan_key = _doing_key
		_parts_plan = _parts
	if not _wait.is_empty():
		_hand_out(all)


## The ways of _doing, for _hand_out.
func _ways_ready() -> void:
	_handed = true
	_wait = {}
	for b in _doing.boats:
		for leg in _doing.chosen.get(b.key, {}):
			var c: Array = _doing.chosen[b.key][leg]
			if str(b.key).begins_with("voyage:"):
				if not _keeps(b.key, leg, SeaTraffic.base(b, leg)):
					_keep(b.key, leg, SeaTraffic.base(b, leg), float(c[0]))
				continue
			_wait["%s|%s" % [b.key, leg]] = [b.key, leg, float(b[leg][0]), float(b[leg][1]),
				{"usual": SeaTraffic.base(b, leg), "way": _doing.way_of(b, float(c[0]) if leg == "out" else -float(c[0]), leg), "late": c[1]}]


## LD1: one number for all that the ways of the day are made of: every boat with its course, its hours and its place, and what stands in the water. (Not those that found a way clear of
## everybody when they were sent: they change nothing for the others.)
func _key_of(bs: Array) -> int:
	_parts = _parts_of(bs)
	return hash(_parts.values())


var _parts := {}                            # FPS2: what the last such number was made of, by name (the log says after a load which of them is another one)
var _parts_plan := {}                       # of the plan that holds now
var _parts_were := {}                       # and what it was made of when the game was saved


func _parts_of(bs: Array) -> Dictionary:
	var hm := f.moorings()
	var all := []
	for b in bs:
		if not (str(b.key).begins_with("voyage:") and _alone.has(str(b.key).get_slice(":", 1))):
			all.append(KeptWays.number(b))
	all.sort()                                                 # (whichever of them is asked first)
	var lie := hm.spots.keys().map(func(k): var o: Dictionary = hm.spots[k]; return KeptWays.number([k, o.at, {"yaw": o.yaw}, o.kind, str(o.get("how", ""))]))
	lie.sort()                                                 # (the towns' books list their berths in another order after a load)
	return {"the boats, their courses and hours": hash(all), "the rules' files": KeptWays.rules(KeptWays.BOAT_RULES), "their berths": hash(lie), "the ground": hash(f.feet()._seen), "what stands in the water": SeaLanes._blocked.size(),
		"how long a day is": hash(float(Coin.cfg.rent.every_seconds))}


## LD1: what a save keeps of this (KeptWays), so that the boats need not look for their ways again after the load.
func to_keep() -> Dictionary:
	if not on() or _had.is_empty():
		return {}
	if plan_key != 0:
		_had[plan_key] = plan.answer()                          # (with the boats sent off since)
	return {"days": _had.duplicate(), "alone": _alone.duplicate(), "of": _parts_plan.duplicate()}   # (all the days: the morning after may be like one of them)


## Each boat takes its new way when it is not at sea on the old one, so that none ever jumps.
func _hand_out(all: bool) -> void:
	var now := f.day_phase()
	for k in _wait.keys():
		var e: Array = _wait[k]
		if not _given.has(e[0]):
			_given[e[0]] = {}
		var old: Dictionary = _given[e[0]].get(e[1], {"late": 0.0})
		var from := float(e[2]) + minf(0.0, minf(old.late, e[4].late)) - 0.005
		var to := float(e[3]) + maxf(0.0, maxf(old.late, e[4].late)) + 0.005
		var at_sea := now > from and now < to or now + 1.0 > from and now + 1.0 < to
		if all or not at_sea or (now < 0.01 and from < 0.01):
			_given[e[0]][e[1]] = e[4]
			_wait.erase(k)


## Everything the ways depend on, as one number. The same town on the same sort of day gives the same one.
func _signature() -> String:
	var hm := f.moorings()
	var today := []
	for e in _trips_today():
		if e[1].has("rough") or e[1].has("site") and Voyages.waits(e[1]):            # (UI6: at the quay still: its hour is not known, and the others' day is not worked out anew for each second it waits)
			today.append([e[0], "waits"])
			continue
		if _alone.get(e[0]) != roundi(e[2] * 200.0):             # (one that meets nobody today changes nothing for the others)
			today.append([e[0], roundi(e[2] * 200.0)])
		if e[1].has("lies"):                                    # LH1
			today.append(roundi(float(e[1].lies.go) * 10.0))
		if e[1].has("back"):                                    # EXPLORE1
			today.append(roundi(float(e[1].secs)))
	for r in Routes.list:
		today.append([r.id, r.boat, bool(r.get("sails", true)), hash(r.get("go", {}))])
	f.fishing_day().look()                                     # H1: the fishing boats' hours of today
	return "%d %d %d %d %d %s" % [hm.version, hash(f._boats_sig), hash(f._moored_sig), hash(today), f.fishing_day().version, str(FishingDay.on())]


## N34: the founding trips and the boats away exploring: [[id, the trip, when it began, its legs: ["out" or "back", from, to]]], in parts of today (what
## began yesterday has a beginning below 0).
func _trips_today() -> Array:
	var day := float(Coin.cfg.rent.every_seconds)
	var out := []
	for v in Voyages.list:
		var from := (GameClock.at() - float(v.gone)) / day
		out.append([str(int(v.id)), v, from, [["out", from, from + (float(v.lies.reach) if v.has("lies") else float(v.secs)) / day]]])
	for t in Chart.trips:
		var from := (GameClock.at() - float(t.gone)) / day
		var secs := float(t.secs) / day
		var home := ["back", from + Chart.turns(t) / day, from + Chart.whole(t) / day]
		if t.has("lies"):                                      # LH1: that leg ends where it lies off the harbour (_comes_in has the rest)
			home = ["back", from + Chart.turns(t) / day, from + float(t.lies.reach) / day]
		out.append(["x%d" % int(t.id), t, from, [home] if t.has("home") else [["out", from, from + secs], home]])   # (home: it was called home on its way)
	return out


## The towns a trading ship calls at (every other day; its water is kept free every day, so that all days are alike).
func _ships() -> Array:
	TradePost.ready()
	var out := []
	for s in f.services:
		if str(s.kind) == "trade_post" and not s.has("site") and not int(s.get("town", 0)) in out:
			out.append(int(s.get("town", 0)))
	return out


## N34: one founding trip, or a boat away exploring, as sea_traffic.gd wants it: what of it falls into today (the rest of its way it does tomorrow).
## It is not there before it leaves and after it is home. The side it keeps to on a leg is looked for before that leg begins, among the ways the others
## have by now; under way it cannot give way: then the others do.
func _trip(e: Array) -> Dictionary:
	var v: Dictionary = e[1]
	var p: PackedVector2Array = v.get("path", PackedVector2Array([v.a, v.b]))
	var key: String = "voyage:" + e[0]
	var p_home: PackedVector2Array = v.lies.way if v.has("isle") and v.has("lies") else v.get("back", p)   # LH1, EXPLORE1
	if v.has("back"):                                          # EXPLORE1: it may turn or be sent on anywhere: it keeps to its very course, and the others give way
		for leg in [["out", p], ["back", p_home]]:
			if not _keeps(key, leg[0], leg[1]):
				_keep(key, leg[0], leg[1], 0.0)
	if v.has("home") and not _keeps(key, "back", p_home):
		_keep(key, "back", p_home, 0.0)                              # (its course is the very way it came)
	if plan != null and not _keeps(key, "out", p) and e[3][0][0] == "out" and float(e[3][0][2]) > 0.0 and float(e[3][0][1]) < 1.0:
		var may_be := []
		for w in SeaTraffic.cfg.ready:
			may_be.append([_facts(e, p, float(w)), _facts(e, p, float(w), true)])
		var c := plan.place(may_be)
		for leg in ["out", "back"]:
			if c.has(leg):
				_keep(key, leg, p if leg == "out" else p_home, float(c[leg]))
		_trips[key]["waits"] = float(SeaTraffic.cfg.ready[int(c.which)])
		if _doing == null and ["out", "back"].all(func(leg): return not c.has(leg) or float(plan.chosen[key][leg][2]) <= SeaTraffic.ENOUGH):
			_alone[e[0]] = roundi(float(e[2]) * 200.0)
	return _facts(e, p, waits(key))


## How many seconds after it was sent this boat casts off. (Drawing only: it makes up for it on its way out and is there at its hour.)
func waits(key: String) -> float:
	return float((_trips.get(key, {}) as Dictionary).get("waits", 0.0))


func _facts(e: Array, p: PackedVector2Array, wait: float, tomorrow := false) -> Dictionary:
	var v: Dictionary = e[1]
	var z := Mooring.size_of(str(v.boat))
	var key: String = "voyage:" + e[0]
	var b := {"key": key, "ln": z.x, "bm": z.y, "home": p[0], "way": p, "gather": SeaSpeed.gather(float(v.secs)), "seen": false, "boat": str(v.boat)}
	var L: Dictionary = v.get("lies", {})                        # LH1
	var berth = "lane" if v.has("berth") else 0.0              # SAIL1 (as Voyages.legs and Chart.legs)
	b["sails_out"] = [float(v.start) if v.has("start") else berth, 0.0 if not v.has("isle") or bool(v.get("tied", false)) else SailPace.REST]
	b["sails_back"] = [berth if L.is_empty() else 0.0, b.sails_out[1]]
	if not L.is_empty() and v.has("isle"):
		b["way_back"] = L.way
	elif v.has("back"):
		b["way_back"] = v.back
	if v.has("berth"):                                         # N35: it leaves from its own mooring
		b["home_yaw"] = float(v.berth.yaw)
		b["bend"] = func(way: PackedVector2Array, leg: String) -> Dictionary: return f._bend_to(way, true, v.berth, str(v.boat), [str(v.berth.key)]) if leg == "back" else {}
		b["lead"] = p[0].distance_to(p[1])
	var day := float(Coin.cfg.rent.every_seconds)
	for leg in e[3]:
		var from: float = leg[1] + (wait / day if leg[0] == "out" else 0.0) - (1.0 if tomorrow else 0.0)
		var to: float = leg[2] - (1.0 if tomorrow else 0.0)
		if to > 0.0 and from < 1.0:
			b[leg[0]] = [maxf(from, 0.0), minf(to, 1.0)]
			if from < 0.0 or to > 1.0:
				b["span_" + str(leg[0])] = [(maxf(from, 0.0) - from) / (to - from), (minf(to, 1.0) - from) / (to - from)]
			elif leg[0] == "out" and wait > 0.0:
				b["waits"] = wait / day
			b["sides_" + str(leg[0])] = [_trips[key][leg[0]][0]] if _keeps(key, leg[0], SeaTraffic.base(b, leg[0])) else SeaTraffic.cfg.right.far
			if not L.is_empty() and (leg[0] == "back" or not v.has("isle")):
				b["after"] = {"at": L.at, "yaw": L.yaw, "to": clampf(float(e[2]) + float(L.go) / day - (1.0 if tomorrow else 0.0), 0.0, 1.0)}
	return b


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
	for k in _trips.keys():                                    # (who is home or has landed)
		if not _trips_today().any(func(e): return "voyage:" + e[0] == str(k).trim_suffix(":in")):
			_trips.erase(k)
			_alone.erase(str(k).get_slice(":", 1))
	for e in _trips_today():
		var b := _trip(e)
		if b.has("out") or b.has("back"):
			out.append(b)
		if e[1].has("lies"):                                    # LH1: and from where it lies off the harbour it comes in
			var L: Dictionary = e[1].lies
			var day := float(Coin.cfg.rent.every_seconds)
			var from := float(e[2]) + float(L.go) / day
			var bi := _comes_in(b.key, str(e[1].boat), L, from, from + float(L.takes) / day, e[1].berth if e[1].has("berth") and e[1].has("isle") else {})
			if not bi.is_empty():
				bi["sides_back"] = [_trips[bi.key].back[0]] if _keeps(bi.key, "back", L.way_in) else cfg.right.near
				out.append(bi)
	for tid in _ships():
		var W := f.trade_ship_way(tid)
		if W.is_empty():
			continue
		var S: Dictionary = TradePost.cfg.ship.sail
		var z := Mooring.size_of("leudo")
		out.append({"key": "ship:%d" % tid, "ln": z.x, "bm": z.y, "home": W.way[0], "way": W.way, "out": [S.in_from, S.in_to], "back": [S.out_from, S.out_to],
			"lie_yaw": atan2(-(W.out as Vector2).y, (W.out as Vector2).x), "seen": false, "sides": cfg.right.far, "boat": "leudo", "sails_out": [SailPace.PASSES, 0.0], "sails_back": [SailPace.PASSES, 0.0]})
	for s in f.services:
		if s.has("outpost") and int(s.outpost.workers) > 0:
			var ab := f.outpost_ends(s)
			if ab.is_empty():
				continue
			var key := "outpost:" + str(s.at)
			var pa := hm.spot(key)
			var c := f.sea_path(ab[0], ab[1]) if pa.is_empty() else hm.course_to(key, pa, ab[1])
			var z := Mooring.size_of(str(s.outpost.boat))
			var H := Outposts.hours(str(s.outpost.boat), BoatRoutes.length(c))
			var b := {"key": key, "ln": z.x, "bm": z.y, "home": c[0], "way": c, "out": H.out, "back": H.home, "gather": H.gather, "sides": cfg.right.far, "boat": str(s.outpost.boat)}
			b["sails_out"] = [0.0 if pa.is_empty() else "lane", 0.0]   # SAIL1
			b["sails_back"] = b.sails_out
			if not pa.is_empty():
				b["home_yaw"] = float(pa.yaw)
				b["bend"] = func(way: PackedVector2Array, leg: String) -> Dictionary: return f._bend_to(way, true, pa, str(s.outpost.boat), [key]) if leg == "back" else {}
				b["lead"] = c[0].distance_to(c[1]) if c.size() > 2 else 0.0
			out.append(b)
	var S0 := f.fish_hours()
	for c in f.boats_node.get_children():
		if c.is_queued_for_deletion() or not c.has_meta("home"):
			continue
		var z := Mooring.size_of("tartana" if BigBoats.kind_of(c) == "tartana" else "gozzo")
		var yaw: float = (c.get_meta("t0") as Transform3D).basis.get_euler().y
		var b := {"key": key_of(c), "ln": z.x, "bm": z.y, "home": c.get_meta("home"), "home_yaw": yaw, "boat": "tartana" if BigBoats.kind_of(c) == "tartana" else "gozzo",
			"plain": "both" if c.has_meta("ramp") or str(hm.spot(key_of(c)).get("how", "")) == "beach" else "out"}   # (N35)
		var sp := hm.spot(key_of(c))
		if str(sp.get("how", "")) == "beach":                     # drawn up on the beach, not where it floats free
			b["rest"] = sp.at
		elif c.has_meta("ramp"):
			var R: Dictionary = c.get_meta("ramp")
			b["rest"] = (R.at as Vector2) + (R.dir as Vector2) * float(R.rest)
		var S := f.boat_hours(c, S0, false) if bool(c.get_meta("sails", false)) else {}
		if not S.is_empty():
			var w: PackedVector2Array = S.get("way", c.get_meta("way", PackedVector2Array()))
			var spot: Vector2 = S.get("spot", c.get_meta("spot"))
			b["way"] = w if w.size() >= 2 else PackedVector2Array([b.home, spot])
			b["lead"] = float(c.get_meta("first", 0.0))
			var place := {"at": (b.way as PackedVector2Array)[0], "yaw": yaw, "how": str(sp.get("how", "ramp"))}
			b["bend"] = func(way: PackedVector2Array, leg: String) -> Dictionary: return f._bend_to(way, true, place, str(b.boat), [str(b.key)]) if leg == "back" else {}
			b["far_yaw"] = atan2((spot - (b.home as Vector2)).x, (spot - (b.home as Vector2)).y)
			var o := [float(S.out_from), float(S.out_to)]
			var k := [float(S.back_from), float(S.back_to)]
			var most := minf(0.5 * (float(S0.out_to) - float(S0.out_from)), 0.4 * (float(S0.back_to) - float(S0.back_from)))   # (as boat_hours has it)
			b["lates"] = _lates(f.boat_turn(c), cfg.wait, most)
			if c.has_meta("ramp"):                                # the first of the morning it slides down its ramp, the last it is hauled up
				var share := clampf(float(S.get("ramp_share", 0.25)), 0.01, 0.9)
				var up := clampf(float(S.get("up_share", share)), 0.01, 0.9)   # Y2
				b["slide"] = [share * (o[1] - o[0]) + 0.01, up * (k[1] - k[0]) + 0.01]
				o[0] += share * (o[1] - o[0])
				k[1] -= up * (k[1] - k[0])
			if FishingDay.on():                                   # H1: rowing at an even pace; home at its own second, so the hour it leaves is what can give way
				b["gather"] = float(S.gather)
				b["turn"] = float(S.turn)
				b["wander"] = float(S.drift) + 0.4
				b["far_yaw"] = float(BoatRoutes.along(b.way, 1.0).yaw)
				b["lates_out"] = f.fishing_day().waits(c)
				b["lates_back"] = f.fishing_day().sooner(c)
			elif c.has_meta("night"):                             # its day at sea is the night (Trades.night_phase)
				var N: Dictionary = Trades.cfg.night_boats
				var a := float(S.out_from) - 0.02
				var z2 := float(S.back_to) + 0.02
				for e in [o, k]:
					for i in 2:
						e[i] = float(N.from) + inverse_lerp(a, z2, float(e[i])) * float(N.span)
			b["out"] = o
			b["back"] = k
			if c.has_meta(&"big_boat") and not c.has_meta("haul") and not c.has_meta("ramp"):   # SAIL1: a fishing tartana (as PlotField._sails_fishing)
				b["sails_out"] = [float(c.get_meta("first", 0.0)), SailPace.REST]
				b["sails_back"] = b.sails_out
			b["sides"] = cfg.right.near
			if FishingDay.on() and float(c.get_meta("trip").pace) * 1.15 > float(FishTrips.cfg().most):   # (a way to the side is longer, and he pulls hard as it is)
				b["sides"] = [0.0]
			b["trims"] = not FishingDay.on()
			b["turns"] = 1.0
		out.append(b)
	LieOff.ready()                                              # (after a load nobody may have asked for its numbers yet)
	for e in f.route_ends():
		var SR: Dictionary = e.r.get("go", {})
		if SR.is_empty():
			continue
		var c: PackedVector2Array = e.course
		var z := Mooring.size_of(str(e.r.boat))
		var u := float(e.late)
		var b := {"key": "route:%d" % int(e.r.id), "ln": z.x, "bm": z.y, "home": c[0], "way": c, "out": [float(SR.out_from) + u, float(SR.out_to) + u],
			"back": [float(SR.back_from) + u, float(SR.back_to) + u], "gather": float(SR.gather), "sides": cfg.right.far, "boat": str(e.r.boat),
			"lates_out": _lates(u, cfg.late, 0.0, u + SeaSpeed.WAITS),      # N34: it is there when its load is; it casts off again after that, and is home before the next dawn
			"lates_back": _lates(u, cfg.late, u + float(SR.turns) + 0.01 - float(SR.back_from), maxf(u, 0.995 - float(SR.back_to)))}
		var berths: bool = not e.a.is_empty() and not e.b.is_empty()   # SAIL1
		b["sails_out"] = ["lane", "lane"] if berths else [0.0, 0.0]
		b["sails_back"] = [0.0 if SR.has("lies") or not berths else "lane", "lane" if berths else 0.0]
		if SR.has("lies"):                                      # LH1: home after dark: to a place off the harbour, where it lies until first light, or until the light is lit
			b["way_back"] = SR.lies.way
			b["after"] = {"at": SR.lies.at, "yaw": SR.lies.yaw, "to": float(SR.lies["in"][0]) if SR.lies.has("in") else 1.0}
		if not bool(e.r.get("sails", true)):                      # today it stays at home
			b = {"key": b.key, "ln": z.x, "bm": z.y, "home": c[0]}
		if not e.a.is_empty():
			b["home_yaw"] = float(e.a.yaw)
			var own := ["route:%d" % int(e.r.id), "visit:%d" % int(e.r.id)]
			b["bend"] = func(way: PackedVector2Array, leg: String) -> Dictionary: return f._bend_to(way, leg == "back", e.a if leg == "back" else e.b, str(e.r.boat), own)
			b["far_yaw"] = float(e.b.yaw)
			b["lead"] = c[0].distance_to(c[1]) if c.size() > 2 else 0.0
			b["lead_far"] = c[-1].distance_to(c[-2]) if c.size() > 2 else 0.0
		out.append(b)
		for L in [SR.get("in", {}), SR.get("lies", {})]:         # LH1: ... and comes in
			if L.has("in"):
				var bi := _comes_in(b.key, str(e.r.boat), L, float(L["in"][0]), float(L["in"][1]), e.a)
				if not bi.is_empty():
					bi["lates_back"] = LieOff.cfg.late if is_same(L, SR.get("in")) else [0.0]
					bi["sides"] = cfg.right.near
					out.append(bi)
	return out


## LH1: a boat that comes in from where it lay off its harbour, as a boat of its own that is only on its way home (until then it is where it lies). from, to: in parts of today. {} = not today.
func _comes_in(key: String, boat: String, L: Dictionary, from: float, to: float, berth: Dictionary) -> Dictionary:
	if from >= 1.0 or to <= 0.0:
		return {}
	var z := Mooring.size_of(boat)
	var w: PackedVector2Array = L.way_in
	var b := {"key": key + ":in", "same": key, "ln": z.x, "bm": z.y, "home": w[0], "way": w, "back": [maxf(from, 0.0), minf(to, 1.0)], "gather": SeaSpeed.gather(float(L.takes)), "seen": false,
		"boat": boat, "far_yaw": float(L.yaw), "sails_back": [0.0 if berth.is_empty() else "lane", 0.0]}
	if from < 0.0 or to > 1.0:
		b["span_back"] = [(maxf(from, 0.0) - from) / (to - from), (minf(to, 1.0) - from) / (to - from)]
	if not berth.is_empty():
		b["home_yaw"] = float(berth.yaw)
		b["bend"] = func(way_: PackedVector2Array, _leg: String) -> Dictionary: return f._bend_to(way_, true, berth, boat, [str(berth.get("key", "")), key])
		b["lead"] = w[0].distance_to(w[1]) if w.size() > 3 else 0.0
	return b


## What may be added to a boat's usual turn `u`, the nearest first, so that it stays between 0 and the last of `list` (and between `least` and `most`).
static func _lates(u: float, list: Array, least := 0.0, most := 1.0) -> Array:
	var out := []
	for l in list:
		for x in [u + float(l), u - float(l)]:
			if x >= maxf(0.0, minf(u, least)) and x <= minf(most, float(list.max())) and not out.has(snappedf(x - u, 0.001)):
				out.append(snappedf(x - u, 0.001))
	return out


## The name of a fishing family's boat: its place in the harbour, or its ramp's.
static func key_of(boat: Node3D) -> String:
	if boat.has_meta(&"place"):                                # (FPS2: asked over a hundred times a picture)
		return str(boat.get_meta(&"place"))
	return "ramp:%s:%s" % [str(boat.get_meta("house", "")), str(boat.get_meta("home", ""))]


## May a boat keep this far to the side? Deep enough with room to both sides, clear of piers and walls (the sea lanes' own map), and
## clear of docks, dockhouses and boats at their places.
func may() -> Callable:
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
