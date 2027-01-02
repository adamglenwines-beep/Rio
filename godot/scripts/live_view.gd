class_name LiveView
extends Node3D
## Live goods plan L5 (v1.226): see the live fish happen. While fish is shown on the map (and live fish is on), every
## load on its way is a plain block (the carrier) with the fish picture and its number on a badge just above it,
## moving along the lane with it; someone walking back empty has none. A shopper walking a fish home shows its badge
## only when the camera is close or the mouse is on it, so dozens of them do not hide the big loads. Badges that
## would sit on one another going the same way are joined into one with the sum. LiveFish has the rules; this only
## draws what it says. Numbers in data/live_view.json.

var field: PlotField
var _nodes := {}                       # load id -> {"root", "label", "box"}
var _late := 0                         # O4: microseconds spent on new ways in this picture
var _paths_were := {}                  # O4: the ways as they were before lanes or buildings changed, for those whose turn has not come yet
var _ways_were := {}
var _paths := {}                       # "from>to" -> PackedVector2Array along the lanes
var cfg := {}
var shown := 0                         # badges on screen last frame (for tests)
var last := []                         # [{at, n, who}] drawn last frame (for tests)
var boats := []                        # v1.280: [{id, at, n}] the catch aboard each fishing boat, drawn last frame
var picks := []                        # v1.281: [{id, at, n}] what each picker has, drawn last frame


func _ready() -> void:
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/live_view.json"))


## A new game: the ways of the old town's carriers.
func forget() -> void:
	_rounds = {}                                               # O6
	_paths = {}
	_ways = {}
	_paths_were = {}
	_ways_were = {}
	_wanted = {}
	_vain = {}
	_finding.drop()
	_rides = {}
	_stands = {}
	_out = []
	_out_quick = []
	_quicks.clear()
	_slow.clear()
	_known = []
	_all_in = false
	_decks = {}
	_group = []
	_pulled = {}


var _stands := {}                      # O11 step 1: place -> where it was found: [its number among the services] or [its number among the houses, that house]
## Where a place key of LiveFish stands on the map.
func spot_of(key: String, T: Dictionary):
	var was: Array = _stands.get(key, [])
	if was.size() == 1 and was[0] < field.services.size():
		return field.services[was[0]].at
	if was.size() == 2 and was[0] < field.plots.houses.size() and is_same(field.plots.houses[was[0]], was[1]):   # (still the same house)
		return was[1].m
	var kind := key.get_slice(":", 0)
	var rest := key.substr(kind.length() + 1)
	match kind:
		"store", "stall", "salt":                                # (salt: v1.478 left them out, so nobody was seen going to a salting house)
			var i := int(rest)
			if i < 0 or i >= field.services.size():
				return null
			_stands[key] = [i]
			return field.services[i].at
		"heap":                                                  # O11 step 4: the loose heap of a town without a store house
			return T.get("plan", {}).get("heap_at")
		"in", "site", "quay", "aside":                           # (aside: put by for a building site; step 6 left it out here, so nobody who supplied a site was seen)
			return StockLive.own_spot(key, T)
		"land":
			if rest.contains(Angling.MARK):                       # N1
				return Angling.stands(T, rest)
			var L: Dictionary = LiveDay.of(T).landing_of.get(rest, {})
			return L.get("at")
		"home":
			var hid := rest.get_slice("/", 0)
			for i in field.plots.houses.size():
				var h: Dictionary = field.plots.houses[i]
				if str(h.get("kind", "")) != "annex" and field.house_id(h) == hid:
					_stands[key] = [i, h]
					return h.m
	return null


## Where a load is now and how far along: {"at": Vector2, "y"} or {} when it cannot be placed.
## can_wait (O4): one whose way nobody has walked yet may be left out of this picture ({}) when a good part of it has gone into new ways already: at dawn
## thirty set off at once, and the game stood still for over half a second.
func where_load(ld: Dictionary, T: Dictionary, hour: float, can_wait := false) -> Dictionary:
	var R := _ride(ld, T, can_wait)
	return {} if R.is_empty() else _rides_at(R, hour)


## O11 step 1: what stays the same for as long as somebody is on this leg: {"left", "arrive", "from", "to" (as in ld), "a", "b" (from where to where), "W" (his way, as Movers.where reads it, or "p"),
## "foot", "deck", "child", "late" (O4: he is still on his old way)}, or {} when he cannot be placed.
func _ride(ld: Dictionary, T: Dictionary, can_wait: bool) -> Dictionary:
	var a = spot_of(str(ld.from), T)
	var b = spot_of(str(ld.to), T)
	if a == null or b == null:
		return {}
	var key := "%s>%s" % [str((a as Vector2).round()), str((b as Vector2).round())]
	var pushes: bool = str(ld.who) == "handcart" and field._cart_way(a, b)   # HC1 (the lanes have just changed and no cart goes there any more: he is seen by hand, as BoatsLive.hand_carts has it from the next step on)
	var foot := not str(ld.who) in ["mule", "cart"] and not pushes
	var cart := str(ld.who) == "cart" or pushes
	if cart:                                                   # N5b: a cart's way is its own: no steps
		key += "c"
	var way := key if foot else key + "#"
	var late := false                                          # (O4)
	if RealCarry.on and not _paths_were.is_empty() and not (_paths.has(key) and _ways.has(way)):
		late = _late > int(float(cfg.ways_ms) * 1000.0) and _paths_were.has(key) and _ways_were.has(way)
	if can_wait and not late and _late > int(_ways_most() * 1000.0) and not (_paths.has(key) and (not RealCarry.on or _ways.has(way))):
		return {}
	if can_wait and not late and not _paths.has(key) and _to_find(key, a, b, cart):
		if not (_paths_were.has(key) and _ways_were.has(way)):
			return {}
		late = true
	var _t := Time.get_ticks_usec()
	if not late and not _paths.has(key):
		_paths[key] = field.seen_way(a, b) if not cart else field.cart_way(a, b)
	var p: PackedVector2Array = _paths_were[key] if late else _paths[key]
	var R := {"left": float(ld.left), "arrive": float(ld.arrive), "from": str(ld.from), "to": str(ld.to), "a": a, "b": b, "p": p, "foot": foot, "late": late, "deck": "", "child": str(ld.who) == "child", "pushes": pushes, "behind": 0.0, "by": 0.0}
	if foot and str(ld.who) in Abreast.FOLK:                  # PAIR1: those who set out together, each in his own place; a child on its own a little behind its adult
		var A := _in_group(T, str(ld.get("carrier", ld.get("id", ""))), R.from, ld.left, R.child)
		R.behind = A[0]
		R.by = A[1]
	if NewTime.on:                                             # T1: an even pace in real time, by day and by night
		R["sets_out"] = NewTime.real_at(R.left)
		R["takes"] = maxf(0.0001, NewTime.real_at(R.arrive) - float(R.sets_out))
	if RealCarry.on and p.size() >= 2:
		R["W"] = _ways_were[way] if late else _way(key, p, foot)
		_late += Time.get_ticks_usec() - _t
		if str(ld.who) in ["person", "child"]:
			R.deck = R.from if str(ld.from).begins_with("land:") else R.to
	return R


## BOAT1 (30 Dec 2026): a way nobody has walked yet is looked for a little in each picture. One long way round a big town's terraces takes 0.1 s here and up to 0.27 s on Adam's PC, and a single one can be more than ways_load_ms:
## ten pictures stood still after the load of a town of 270 families. True: it is not there yet; until then he goes on along his old way, or comes into the picture when it is. (In a run that draws everything at once: never.)
const Pace := preload("res://scripts/pace.gd")
var _wanted := {}                      # the ways the carriers wait for: its name in _paths -> [from, to, a cart's]
var _vain := {}                        # and how often one of them was given up, because a lane or the ground changed meanwhile: after six times it is found in one go
var _finding := Pace.new()
var _find_on := false


func _to_find(key: String, a: Vector2, b: Vector2, cart: bool) -> bool:
	if not PlotField.spread or Pace.old:
		return false
	if _wanted.has(key):
		return true
	if int(_vain.get(key, 0)) >= 6:
		return false
	var w: Array = field.way_wanted(a, b, cart)
	if w.is_empty():
		return false
	_wanted[key] = [w[0], w[1], cart]
	return true


## How many milliseconds of a picture new ways may take: just after a load more of them, so that the town is soon full, but not in a picture that has had enough work already (the plan of the day is being made at the same time).
func _ways_most() -> float:
	return field.purse(float(cfg.ways_new_ms if _all_in or field.crowded() else cfg.get("ways_load_ms", 20.0)))


## A little of that, with what the ways of this picture have left of its time.
func _find_some() -> void:
	if _wanted.is_empty() or not field.soon():
		return
	field.hungry("the carriers")
	var t := Time.get_ticks_usec()
	var most := int(_ways_most() * 1000.0)
	_finding.share(t + maxi(2000, most - _late), Callable() if _find_on else _find)
	_late += Time.get_ticks_usec() - t


func _find() -> void:
	_find_on = true
	var me := _finding.begin("ways")
	var breathe := func() -> bool: return _finding.over() and await _finding.gone("ways", me)
	while not _wanted.is_empty():
		var key: String = _wanted.keys()[0]
		var q: Array = _wanted[key]
		if q[2]:
			await field.cart_ahead(q[0], q[1], breathe)
		else:
			await field.way_ahead(q[0], q[1], breathe)
		if is_same(_wanted.get(key), q):
			_wanted.erase(key)
			if not field.way_wanted(q[0], q[1], q[2]).is_empty():
				_vain[key] = int(_vain.get(key, 0)) + 1
		if await breathe.call():
			break
	_find_on = false


var _group := []                       # [the picture, the town, Abreast.doors, {door: Abreast.places}]: who sets out together, looked up when somebody's ride is made
## PAIR1: his place among those who set out from there in the same moment: [metres behind, metres to the side].
func _in_group(T: Dictionary, carrier: String, from: String, left: float, child: bool) -> Array:
	var now := Engine.get_process_frames()
	var door := Abreast.door_of(from)
	var key := [carrier, left]
	if _group.is_empty() or int(_group[0]) != now or not is_same(_group[1], T) or not (_group[2].get(door, {}) as Dictionary).has(key):   # (not in it: the rules have sent him off since, in this very picture)
		_group = [now, T, Abreast.doors([T.get("loads", []), T.get("returns", [])]), {}]
	var D: Dictionary = _group[2].get(door, {})
	if not D.has(key):
		return Abreast.spot(1 if child else 0, float(cfg.child_behind_m), float(cfg.abreast.side_m))
	if not _group[3].has(door):
		var day := NewTime._day()
		var pace := Movers.speed_of("people")
		_group[3][door] = Abreast.places(D, func(hour: float) -> float: return NewTime.real_at(hour, day) * pace, cfg)
	return Abreast.spot(int(_group[3][door][key]), float(cfg.child_behind_m), float(cfg.abreast.side_m))


## Where he is at that hour: {"at", "w"}. RC3: where on the way, which way he faces and how far he has walked, for the figure.
func _rides_at(R: Dictionary, hour: float) -> Dictionary:
	var u := 0.0
	if NewTime.on:
		if hour != _hour_for:
			_hour_for = hour
			_hour_real = NewTime.real_at(hour)
		u = clampf((_hour_real - R.sets_out) / R.takes, 0.0, 1.0)
	else:
		u = clampf((hour - R.left) / maxf(0.0001, R.arrive - R.left), 0.0, 1.0)
	if R.has("W"):
		var W: Dictionary = R.W
		if R.has("takes"):                                     # DEMO-EFFORT1: the rules' pace on the level, slower where it climbs; he is there at the same moment
			u = paced(W, u, float(R.takes), str((R.get("ld", {}) as Dictionary).get("who", "person")))
		if R.deck != "" and _at_a_deck(R.deck):               # Y8: he sets off slowly from the boat, and comes to a stop beside it
			var far := float(W.len)
			var joins := minf(float(Berthing.cfg.fade.joins), far * 0.5)
			u = StepAshore.sets_off(u * far, joins) / far if str(R.from).begins_with("land:") else 1.0 - StepAshore.sets_off((1.0 - u) * far, joins) / far
		if R.behind > 0.0:                                     # a child walks a little behind its adult, and who sets out with others in his own place among them
			u = maxf(0.0, u - R.behind / maxf(1.0, float(W.len)))
		var w := Movers.where(W, u)
		if W.has("room"):
			w["room"] = W.room
		if R.pushes and W.has("ys"):                             # HC2: how much higher the ground is under the wheels before him than at his feet
			w["ahead"] = _high(W, float(w.walked) + float(CartLoads.cfg.truck.ahead_m)) - float(w.y)
		return {"at": w.at, "w": w, "by": R.by}
	var p: PackedVector2Array = R.p
	return {"at": BoatRoutes.along(p, u).at if p.size() >= 2 else (R.a as Vector2).lerp(R.b, u)}


## DEMO-EFFORT1 (2 Jan 2027): how much of his way is behind him when `u` of his time has gone by. The rules give a trip its time from the effort
## of the whole way (metres plus households.json effort.climb for each metre up; DEMO-EFFORT2: effort.down for each metre down, 0: Track.effort_of,
## NewTime.trip_hours). Until now he was drawn at one even pace all along it, so a trip with a flight of steps in it was slow on the level piazza too.
## Now he walks the level at the rules' own pace (NewTime speed), and the time the climb costs is spent where the way climbs: uphill. Downhill he
## goes at his level pace (DEMO-EFFORT2: the rules give going down nothing); only on a way with no uphill at all does what time is left over (a
## spiral's slower metres, or a trip timed before v1.614) go on the metres down. He is there at the same moment as the rules say.
## A trip shorter than its metres at that pace (a shopper's), or a way with no climb: an even pace as before.
## secs: the real seconds the trip takes; who: whose pace ("person", "mule", ...).
static func paced(W: Dictionary, u: float, secs: float, who: String) -> float:
	if u <= 0.0 or u >= 1.0 or not W.has("ys") or secs <= 0.0:
		return u
	if not W.has("rise"):                                    # the metres climbed, and dropped, up to each point of the way: worked out once
		var ys: PackedFloat32Array = W.ys
		var up := PackedFloat32Array([0.0])
		var down := PackedFloat32Array([0.0])
		for i in range(1, (W.cum as PackedFloat32Array).size()):
			var d := ys[i] - ys[i - 1] if i < ys.size() else 0.0
			up.append(up[i - 1] + maxf(0.0, d))
			down.append(down[i - 1] + maxf(0.0, -d))
		W["rise"] = up
		W["drop"] = down
	var cum: PackedFloat32Array = W.cum
	var sp := float((NewTime.cfg.get("speed", {}) as Dictionary).get("child" if who == "child" else who, (NewTime.cfg.get("speed", {}) as Dictionary).get("person", 0.0)))
	if sp <= 0.0:
		return u
	var n := cum.size()
	var ln := cum[n - 1]
	var extra := secs - ln / sp                              # the seconds the climb costs
	var by: PackedFloat32Array = W.rise if (W.rise as PackedFloat32Array)[n - 1] > 0.05 else W.drop
	var climb := by[n - 1]
	if extra <= 0.0 or climb <= 0.05 or ln <= 0.0001:
		return u
	var per := extra / climb                                  # seconds for each metre climbed
	var t := u * secs
	var lo := 0
	var hi := n - 1
	while hi - lo > 1:                                        # the last point he has passed
		var mid := (lo + hi) / 2
		if cum[mid] / sp + by[mid] * per <= t:
			lo = mid
		else:
			hi = mid
	var t0 := cum[lo] / sp + by[lo] * per
	var t1 := cum[hi] / sp + by[hi] * per
	var k := clampf((t - t0) / maxf(0.00001, t1 - t0), 0.0, 1.0)
	return clampf(lerpf(cum[lo], cum[hi], k) / float(W.len), 0.0, 1.0)


## How high a way (as Movers.where reads it) is after so many metres; past its end as at its end.
static func _high(W: Dictionary, s: float) -> float:
	var cum: PackedFloat32Array = W.cum
	var ys: PackedFloat32Array = W.ys
	var i := clampi(cum.bsearch(s), 1, cum.size() - 1)
	return lerpf(ys[i - 1], ys[i], clampf((s - cum[i - 1]) / maxf(0.0001, cum[i] - cum[i - 1]), 0.0, 1.0))


var _hour_for := -1.0
var _hour_real := 0.0
var _rides := {}                       # O11 step 1: who is on his way: "town:load" or "town:carrier" -> _ride(), with "it" and "g" (what is always the same of his entry in the lists), "seen": the picture
var _turn := 0
var _rules := -1
var _plans := -1                       # LiveFish.plans, as in the last picture
var _sides := []                       # the sides of what the camera sees


## The same, kept while he is on this leg and nothing on his way has changed. {} = he cannot be placed in this picture.
## O6: everybody on the road, each once: a round has a load for each of its stops, but one carrier (Rounds.seen). What was put together for him is kept until his next stop.
var _rounds := {}                      # "town:round" -> [until when, how many loads it had, what is seen]
func _as_seen(T: Dictionary, hour: float) -> Array:
	var loads: Array = T.get("loads", [])
	var out := []
	var all := []
	for i in loads.size() + 1:
		var ld: Dictionary = loads[i] if i < loads.size() else {}
		if not all.is_empty() and (ld.is_empty() or int(ld.get("round", -1)) != int(all[0].round)):   # (the loads of a round lie one after the other)
			var k := "%d:%d" % [int(T.day), int(all[0].id)]
			var had: Array = _rounds.get(k, [])
			if had.is_empty() or hour >= float(had[0]) or int(had[1]) != all.size() + int(T.get("plan_no", 0)) * 100 or not is_same(had[3], all[0].items):
				if _rounds.size() > 200:
					_rounds = {}
				var s := Rounds.seen(all, hour)
				had = [float(s.arrive), all.size() + int(T.get("plan_no", 0)) * 100, s, all[0].items]
				_rounds[k] = had
			_next_h = minf(_next_h, float(had[0]))
			out.append(had[2])
			all = []
		if ld.is_empty():
			break
		if ld.has("round"):
			all.append(ld)
		else:
			out.append(ld)
	return out


func _ride_of(key: Variant, ld: Dictionary, T: Dictionary, can_wait: bool, _rides: Dictionary) -> Dictionary:
	var R: Dictionary = _rides.get(key, NOBODY)
	if not R.is_empty() and R.arrive == ld.arrive and R.left == ld.left and R.to == ld.to and R.from == ld.from:
		R.seen = _turn
		if (R.no + (_turn / 8 if R.has("quick") else _turn)) % 8 != 0 and _plans == LiveFish.plans:   # (do both ends still stand where they stood? Asked every 8th picture, and with every new plan)
			return R
		if spot_of(R.from, T) == R.a and spot_of(R.to, T) == R.b:
			return R
	R = _ride(ld, T, can_wait)
	_some_late = _some_late or R.is_empty() or R.late
	if R.is_empty():
		_rides.erase(key)
		return R
	R["seen"] = _turn
	R["no"] = _rides.size()
	R["ld"] = ld
	var n := 0
	var good := ""
	var most := {}                                             # (O6: of a mixed load the good there is most of is seen)
	for b in ld.get("items", []):                              # v1.339: all it carries, whatever the map shows: seen in the cart (E2: or in its hands)
		n += int(b[0])
		var g := LiveFish.food_of(b)
		most[g] = int(most.get(g, 0)) + int(b[0])
		if good == "" or int(most[g]) > int(most[good]):
			good = g
	R["load_n"] = n
	R["load"] = GoodsLive.sum_name(good)                       # (O11: firewood is drawn as wood)
	if most.size() > 1:                                        # O6: each good of a mixed load, the most first, three at most
		var all := most.keys()
		all.sort_custom(func(p, q): return int(most[p]) > int(most[q]) or int(most[p]) == int(most[q]) and str(p) < str(q))
		R["mix"] = all.slice(0, 3).map(func(g): return GoodsLive.sum_name(g))
	if not R.late:
		_rides[key] = R
	return R


## Where he is in this picture, as Movers.where tells it, or {} when there is no way to walk on (then R.at). O11 step 1: somebody the camera does not see (off_margin_m past the edge of the picture and
## more) is looked at again only every off_every-th picture.
func _now_at(R: Dictionary, hour: float) -> Dictionary:
	if R.has("w") and (R.no + _turn) % _off_every != 0 and not R.has("led"):   # (led: DAY1, the one the camera goes with)
		var p := Vector3(R.w.at.x, R.w.y, R.w.at.y)
		for side: Plane in _sides:
			if side.distance_to(p) > _off_m:
				return R.w
	var now := _rides_at(R, hour)
	R["at"] = now.at
	if now.has("w"):
		R["w"] = now.w
		return now.w
	return {}


## Somebody who walks home with nothing, the long way round.
func _empty_handed(R: Dictionary, r: Dictionary, tid: Variant, hour: float, guests: Array, items: Array) -> void:
	var w := _now_at(R, hour)
	if not w.is_empty():
		if not R.has("g"):
			R["g"] = _figure(str(r.who), str(r.carrier), [R.left, R.arrive, true], "", 0, R.pushes)
			R.g.g.aside += R.by
			R.g["by"] = R.by
			R["tid"] = tid
		guests.append(_guest(R.g, w))
		_out.append(R)
	if w.is_empty():                                           # (empty-handed: no number to be shown)
		items.append({"id": "r%s:%s:%s" % [str(tid), str(r.carrier), str(r.left)], "at": R.at, "n": 0, "who": str(r.who), "to": R.to, "figure": false})


## FPS2: must the whole list of who is under way be gone through again? It hangs on the towns' loads: so when the rules have worked out a moment of the day (LiveFish.moments), a load has come or gone or a
## plan has changed, at the hours when the picture of a round changes (_next_h), and in every look_every-th picture. In between nobody comes and nobody goes.
func _looked_over(hour: float) -> bool:
	var now := [LiveFish.plans, LiveFish.moments]
	for tid in LiveFish.towns:
		var T: Dictionary = LiveFish.towns[tid]
		var L: Array = T.get("loads", [])
		var B: Array = T.get("returns", [])
		now.append(L.size())
		now.append(B.size())
	if now == _known and hour < _next_h and hour >= _last_h and _turn % _look_every != 0 and not _some_late:
		_last_h = hour
		return false
	_all_in = _all_in or not _some_late and not _known.is_empty()      # (the last time through nobody was missing)
	_last_h = hour
	_known = now
	_next_h = INF
	_some_late = false
	return true


var _look_every := 64                  # (each time takes as long as the rest of the picture together, so not oftener than is of use)
var _some_late := false                # somebody is still on his old way, or waits for his new one (O4): asked again in the next picture
var _known := []
var _all_in := false                  # just after a load: has everybody been found his way once? Until then more is done in a picture, so that the town is soon full again
var _next_h := INF
var _last_h := INF
var _quicks: Array[Walker] = []        # who only walks along, in this list
var _slow := []                        # the others: [town, its book, the load or the way back, _rides of that town, is it a way back]


## A picture in which nobody has come or gone.
func _walk_on(hour: float, guests: Array, items: Array) -> void:
	if hour != _hour_for:
		_hour_for = hour
		_hour_real = NewTime.real_at(hour)
	var M := field.movers
	for i in range(_turn % _look_every, _out_quick.size(), _look_every):      # do both ends of his way still stand where they stood, is he still of the same boat? A few in each picture, everybody once in 64
		var R: Dictionary = _out_quick[i]
		var T: Dictionary = LiveFish.towns.get(R.tid, NOBODY)
		if T.is_empty() or spot_of(R.from, T) != R.a or spot_of(R.to, T) != R.b or R.deck != "" and _at_a_deck(R.deck):
			_some_late = true
		elif _whose(R.g, _look_every):                           # (his boat has been changed: he looks otherwise)
			R.erase("quick")
			_some_late = true
	for w in _quicks:
		if hour >= w.end:                                        # (home already)
			continue
		if M.due(w):
			var u := clampf((_hour_real - w.start) / w.walks, 0.0, 1.0)
			w.goes_to((u if w.beat == 0.0 else maxf(0.0, u - w.beat)) * w.length, false, u >= 1.0 and w.beat == 0.0)
			M.placed(w)
		if not w.hidden:
			M.guests_quick.append(w)
	for q in _slow:
		var R := _ride_of(q[2].carrier if q[4] else q[2].id, q[2], q[1], true, q[3])
		if R.is_empty() or q[4] and float(q[2].arrive) <= hour:
			continue
		if q[4]:
			_empty_handed(R, q[2], q[0], hour, guests, items)
			continue
		var w := _now_at(R, hour)
		if not w.is_empty():
			_figure_of(R, q[2], q[0])
			guests.append(_guest(R.g, w))
			_out.append(R)
		else:
			items.append({"id": "%d:%s" % [q[0], str(q[2].id)], "at": R.at, "n": 0, "who": str(q[2].who), "to": R.to, "figure": false})


func _figure_of(R: Dictionary, ld: Dictionary, tid: Variant) -> void:
	if R.has("g"):
		return
	R["g"] = _figure(str(ld.who), str(ld.get("carrier", ld.id)), [R.left, R.arrive, false], R.load, R.load_n, R.pushes)
	R.g.g.aside += R.by
	R.g["by"] = R.by
	if R.has("mix") and WhoCarries.rolls(str(ld.who)):          # O6: a mixed load is seen in the cart
		R.g.g["mix"] = R.mix
	R["tid"] = tid


const NOBODY := {}
## FPS2: nearly everybody on the road only walks along: no boat's crew who step ashore, nobody with a hand cart. For him there is a Walker, which is told how far he is (the same sums as
## _rides_at) and drawn as he stands (MoversView). False = he has to go the long way round, through _now_at and _guest.
func _quick(R: Dictionary, hour: float, ends: float) -> bool:
	if not R.has("quick"):
		if R.has("slow"):
			return false
		if not R.has("W") or not NewTime.on or R.pushes or not R.has("g") or R.deck != "" and _at_a_deck(R.deck) or field.movers == null:
			return false                                          # (the first time he goes the long way: that makes his figure)
		if R.g.own.has("crew"):
			R["slow"] = true
			return false
		_made_quick(R)
	if R.deck != "" and _at_a_deck(R.deck):                    # (Y8: from a quay he sets off slowly)
		R.erase("quick")
		return false
	if _whose(R.g, 8):                                        # (he is asked here in every eighth picture)
		if R.g.own.has("crew"):
			R.erase("quick")
			R["slow"] = true
			return false
		_made_quick(R)
	var w: Walker = R.quick
	w.end = ends if ends > -INF else INF
	_moves_on(w, hour)
	return true


func _moves_on(w: Walker, hour: float) -> void:
	_quicks.append(w)
	if field.movers.due(w):
		if hour != _hour_for:
			_hour_for = hour
			_hour_real = NewTime.real_at(hour)
		var u := clampf((_hour_real - w.start) / w.walks, 0.0, 1.0)
		w.goes_to((u if w.beat == 0.0 else maxf(0.0, u - w.beat)) * w.length, false, u >= 1.0 and w.beat == 0.0)
		field.movers.placed(w)
	if not w.hidden:
		field.movers.guests_quick.append(w)


## FPS2: somebody else has come or gone, and the list is made again. He only walks along and is on the same leg as before: then he is put in the list as he is. True: that is done.
## (Everybody is looked at in full in every eighth of these pictures, and in all of them when there is a new plan.)
func _as_he_was(R: Dictionary, ld: Dictionary, hour: float, ends: float) -> bool:
	if not R.has("quick") or R.deck != "" or (R.no + _turn) % 8 == 0 or R.arrive != ld.arrive or R.left != ld.left or R.to != ld.to or R.from != ld.from:
		return false
	R.seen = _turn
	(R.quick as Walker).end = ends
	_moves_on(R.quick, hour)
	_out_quick.append(R)
	return true


func _made_quick(R: Dictionary) -> void:
	var g: Dictionary = R.g.g
	var w := Walker.new()
	w.folk = str(g.kind) in ["people", "child"]
	w.kind = str(g.who) if w.folk else str(g.kind)
	w.tall = float(g.tall) if w.folk else 1.0
	w.takes(R.W)
	w.aside = float(g.aside)
	w.step = float(g.step)
	w.look = g.look
	w.good = str(g.good)
	w.n = int(g.n)
	w.mix = g.get("mix", [])
	w.no = int(R.no)
	w.start = float(R.sets_out)
	w.walks = float(R.takes)
	w.beat = R.behind / maxf(1.0, w.length)                    # a child walks a little behind its adult
	field.movers.dress(w, true)
	R["quick"] = w


var _off_every := 1
var _off_m := 20.0

var _marks: MultiMeshInstance3D = null
var _marks_t := 0.0
var marks_shown := 0                   # T2: houses marked last time (for tests)


## T2: over each house whose family ate its spare at sunrise, a yellow mark; over a hungry one, a red mark. One
## MultiMesh for the lot, drawn again twice a second.
func _larder_marks(delta: float) -> void:
	if RealCarry.on:                                         # RC5: no marks for food in a larder (the house card still tells it)
		if _marks != null:
			_marks.multimesh.instance_count = 0
		return
	_marks_t -= delta
	if _marks_t > 0.0:
		return
	_marks_t = 0.5
	if _marks == null:
		_marks = MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		var sm := SphereMesh.new()
		sm.radius = 0.4
		sm.height = 0.8
		sm.radial_segments = 12
		sm.rings = 6
		mm.mesh = sm
		_marks.multimesh = mm
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		_marks.material_override = mat
		add_child(_marks)
	var spots := []
	if NewTime.on and LiveFish.on():
		for h in field.plots.houses:
			if str(h.get("kind", "")) == "annex":
				continue
			var T: Dictionary = LiveFish.towns.get(int(h.get("town", 0)), {})
			if T.is_empty():
				continue
			var hid: String = field.house_id(h)
			var col := Color(0, 0, 0, 0)
			for f in int(h.get("families", 1)):
				var fk := "%s/%d" % [hid, f]
				if (T.get("hungry", {}) as Dictionary).has(fk):
					col = Color(0.92, 0.18, 0.12)
				elif (T.get("spare", {}) as Dictionary).has(fk) and col.a == 0.0:
					col = Color(0.98, 0.82, 0.15)
			if col.a > 0.0:
				var m: Vector2 = h.m
				var y := PlotField.height(m.x, m.y) + float(h.get("floor_y", 0.0)) * 0.0 + float(h.get("floors", 1)) * 3.0 + 3.5
				spots.append([Vector3(m.x, y, m.y), col])
	var mmm := _marks.multimesh
	mmm.instance_count = spots.size()
	for i in spots.size():
		mmm.set_instance_transform(i, Transform3D(Basis.IDENTITY, spots[i][0]))
		mmm.set_instance_color(i, spots[i][1])
	marks_shown = spots.size()


func _process(_delta: float) -> void:
	var _fz := Time.get_ticks_usec()                         # O4: a named part of the freeze log
	_follow(_delta)
	FreezeLog.part("the fish and food carriers", _fz)


func _follow(_delta: float) -> void:
	_larder_marks(_delta)
	var live_good := CarryNow.is_live(Track.good)               # T5: every live food (O11: and every other good that is carried)
	var want := Track.on() and (live_good or Gather.has(Track.good))
	var always := RealCarry.on and LiveFish.on()  # RC3: the carriers are always seen; numbers only while fish is shown
	if always:
		live_good = true
	want = want or always
	if field.movers != null:
		field.movers.guests_quick.clear()
		field.movers.look_out()
		if not always and not field.movers.guests.is_empty():
			field.movers.guests = []
	_late = 0
	var rules := (1 if RealCarry.on else 0) + (2 if NewTime.on else 0) + (4 if RealCarry.night_looks_only else 0)
	if _rules != rules:                                        # (a switch was pressed: other hours, another pace)
		_rules = rules
		_rides = {}
		_hour_for = -1.0
	if _sig_ways != str(field._live_sig):                      # lanes or buildings changed: the ways are found again
		_sig_ways = str(field._live_sig)
		if _ways_were.size() > 800:
			_ways_were = {}
			_paths_were = {}
		_ways_were = _ways.merged(_ways_were) if RealCarry.on else {}   # O4: a few in each picture; until its own turn comes a carrier goes on along the way he was on
		_paths_were = _paths.merged(_paths_were) if RealCarry.on else {}
		_ways = {}
		_rides = {}
		if RealCarry.on:
			_paths = {}
		_wanted = {}
		_vain = {}
	var numbers := Track.on() and Track.shown().any(func(g): return CarryNow.is_live(str(g)))
	if not want:
		if not _nodes.is_empty():
			for k in _nodes:
				_nodes[k].root.queue_free()
			_nodes = {}
		if _blocks != null:
			_blocks.multimesh.instance_count = 0
		shown = 0
		last = []
		boats = []
		picks = []
		_out = []
		return
	if _seen_version != Track.version:                         # another good is shown: the badges' pictures are made again
		_seen_version = Track.version
		for k in _nodes:
			_nodes[k].root.queue_free()
		_nodes = {}
	_decks = {}
	_pulled = {}
	_turn += 1
	_off_every = maxi(1, int(cfg.get("off_every", 8)))
	_look_every = maxi(1, int(cfg.get("look_every", 64)))
	_off_m = float(cfg.get("off_margin_m", 20.0))
	var _fn := FreezeLog.now()
	var hour := field.live_hour()
	var cam := get_viewport().get_camera_3d()
	_sides = cam.get_frustum() if cam != null and _off_every > 1 and field.is_inside_tree() else []
	var seen := {}
	var guests := []                                          # RC3: the walking figures
	var items := []                                           # everybody on his way as {"id", "at", "n" (of the good shown), "who", "to"}: only for the numbers, and for whom there is no figure
	var strolling := []                                       # (out shopping: never a number)
	var listed := numbers or not RealCarry.on
	var again := listed or not live_good or _looked_over(hour)   # FPS2: (false: the list of who is under way is the one of the last picture, and only those who walk are moved on)
	var same := not listed and live_good and NewTime.on and _plans == LiveFish.plans    # (somebody has come or gone; the others go on as they were)
	_out = []
	if again:
		_out_quick = []
		_quicks.clear()
		_slow.clear()
	else:
		_walk_on(hour, guests, items)
	for tid in (LiveFish.towns if again else NOBODY):
		var T: Dictionary = LiveFish.towns[tid]
		var rides: Dictionary = _rides.get_or_add(tid, {})      # (FPS2: each town its own, by the load's number or the carrier's name: no name is put together for it in every picture)
		for ld in (_as_seen(T, hour) if live_good else []):
			if NewTime.on and not RealCarry.on and str(ld.get("good", "")) != Track.good and not ld.get("items", []).any(func(b): return LiveFish.food_of(b) == Track.good):
				continue                                          # T5: only the crates of the food shown
			if same and _as_he_was(rides.get(ld.id, NOBODY), ld, hour, INF):
				continue
			var R := _ride_of(ld.id, ld, T, true, rides)
			if R.is_empty():
				continue
			if not listed and _quick(R, hour, -INF):
				_out_quick.append(R)
				continue
			R.erase("quick")
			_slow.append([tid, T, ld, rides, false])
			var key := "%d:%s" % [tid, str(ld.id)]
			var w := _now_at(R, hour)
			if not w.is_empty():
				_figure_of(R, ld, tid)
				guests.append(_guest(R.g, w))
				_out.append(R)
			if listed and RealCarry.on and str(ld.who) == "shopper" and not w.is_empty():
				strolling.append({"at": R.at, "n": 0, "who": "shopper", "badge": false})
			elif listed or w.is_empty():
				var n := 0                                         # RC3: every carrier is seen; the number is of the good shown on the map
				for b in (ld.get("items", []) if str(ld.who) != "shopper" or str(ld.get("leg", "out")) != "out" and not RealCarry.on else []):   # walking to the stall empty-handed (RC5: or home: tracking stops at the point of sale)
					if (numbers and Track.shows(LiveFish.food_of(b))) if RealCarry.on else (not NewTime.on or LiveFish.food_of(b) == Track.good):
						n += int(b[0])
				items.append({"id": key, "at": R.at, "n": n, "who": str(ld.who), "to": R.to, "figure": not w.is_empty()})
	_fn = FreezeLog.fine("carriers: out", _fn)
	if RealCarry.on:                                          # RC3: carriers walking back empty-handed: a block, no number
		for tid in (LiveFish.towns if again else NOBODY):
			var TR: Dictionary = LiveFish.towns[tid]
			var rides: Dictionary = _rides.get_or_add(tid, {})
			for r in TR.get("returns", []):
				if float(r.left) > hour or float(r.arrive) <= hour:   # (H1: back already: the rules take it off their list only when something else happens)
					if float(r.left) > hour:
						_next_h = minf(_next_h, float(r.left))
					continue
				if same and _as_he_was(rides.get(r.carrier, NOBODY), r, hour, float(r.arrive)):
					continue
				var R := _ride_of(r.carrier, r, TR, true, rides)
				if R.is_empty():
					continue
				if not listed and _quick(R, hour, float(r.arrive)):
					_out_quick.append(R)
					continue
				_slow.append([tid, TR, r, rides, true])
				_empty_handed(R, r, tid, hour, guests, items)
		for q in field.angling().walking(hour):                 # N1: who goes to the shore with a rod, and home again
			var R := _ride_of("%s:%s" % [str(q[1].id), str(q[1].carrier)], q[1], q[0], false, _rides.get_or_add("rods", {}))
			var w := _now_at(R, hour) if not R.is_empty() else {}
			if not w.is_empty():
				if not R.has("g"):
					R["g"] = _figure("person", str(q[1].carrier), [R.left, R.arrive, false], "", 0)
				guests.append(_guest(R.g, w))
	_plans = LiveFish.plans
	if _turn % 64 == 0:                                       # (whoever has arrived is forgotten now and then)
		for rides: Dictionary in _rides.values():
			for k in rides.keys():
				if int(rides[k].seen) < _turn - 2 - _look_every:
					rides.erase(k)
	_fn = FreezeLog.fine("carriers: back", _fn)
	_find_some()
	_fn = FreezeLog.fine("carriers: ways ahead", _fn)
	var joined := []                                          # loads close together going the same way: one badge, the sum
	var by_goal := {}                                         # (where to -> those going there)
	for it in (items if listed else []):
		var put := false
		var others: Array = by_goal.get_or_add(it.to, []) if it.who != "shopper" else []
		for j in others:
			if (j.at as Vector2).distance_to(it.at) < float(cfg.join_m):
				j.n = int(j.n) + int(it.n)
				j.ids.append(it.id)
				put = true
				break
		if not put:
			var c := {"ids": [it.id], "at": it.at, "n": it.n, "who": it.who, "to": it.to}
			joined.append(c)
			others.append(c)
	_fn = FreezeLog.fine("carriers: building goods", _fn)
	shown = 0
	last = []
	if RealCarry.on and field.movers != null:                 # RC3: walking figures; a plain block only for what has no figure's way
		field.movers.guests = guests
		_draw_blocks(items.filter(func(x): return not x.figure))
	else:
		_draw_blocks(items)                                     # T section: every carrier's block in one MultiMesh
	_fn = FreezeLog.fine("carriers: figures", _fn)
	if RealCarry.on and numbers:                              # RC3: the fish waiting at a landing has its own number
		for tid in LiveFish.towns:
			var TL: Dictionary = LiveFish.towns[tid]
			for L in TL.get("plan", {}).get("landings", []):
				var nl := 0
				for b in TL.get("places", {}).get("land:" + str(L.house), []):
					nl += int(b[0]) if Track.shows(LiveFish.food_of(b)) else 0
				if nl > 0:
					joined.append({"ids": ["land%s:%s" % [str(tid), str(L.house)]], "at": L.at, "n": nl, "who": "landing", "to": ""})
	var max_b := int(cfg.get("max_badges", 40))
	for it in joined:
		var k := str(it.ids[0])
		var at: Vector2 = it.at
		var show_badge := int(it.n) > 0 and shown < max_b and (numbers or not str(it.ids[0]).contains(":") or str(it.ids[0]).begins_with("w:"))
		var pos := Vector3(at.x, maxf(0.0, PlotField.height(at.x, at.y)), at.y) if show_badge else Vector3.ZERO
		if show_badge and str(it.who) == "shopper" and cam != null:   # a shopper's badge only when close or under the mouse
			var close := cam.global_position.distance_to(pos) < float(cfg.shopper_close_m)
			var under := get_viewport().get_mouse_position().distance_to(cam.unproject_position(pos)) < float(cfg.hover_px)
			show_badge = close or under
		if show_badge:                                       # a badge only where a number shows (a node each, joined loads share one)
			seen[k] = true
			var node: Dictionary = _nodes.get(k, {})
			if node.is_empty():
				node = _make(str(it.who))
				_nodes[k] = node
			node.root.position = pos
			node.label.text = str(int(it.n))
			shown += 1
		last.append({"at": at, "n": int(it.n), "who": str(it.who), "badge": show_badge})
	last.append_array(strolling)
	boats = [] if (not numbers if RealCarry.on else not live_good) else (field.boats_catch(Track.good) if not RealCarry.on else [])
	if RealCarry.on and numbers:                              # K3: every catch that is shown: fish, tuna, anchovies
		for g in Track.shown():
			if NewTime.goods().has(str(g)):
				boats.append_array(field.boats_catch(str(g)))
	# v1.280: the catch aboard each fishing boat, going up as it fishes
	picks = []
	_fn = FreezeLog.fine("carriers: catch", _fn)
	for g in Track.shown():
		picks.append_array(field.gather_now(str(g)))
	_fn = FreezeLog.fine("carriers: runs", _fn)
	for b in boats + picks:
		var bk := str(b.id)
		seen[bk] = true
		var bnode: Dictionary = _nodes.get(bk, {})
		if bnode.is_empty():
			bnode = _make("pick" if bool(b.get("land", false)) else "boat")
			_nodes[bk] = bnode
		var by := maxf(0.0, PlotField.height((b.at as Vector2).x, (b.at as Vector2).y)) if bool(b.get("land", false)) else 0.0
		bnode.root.position = Vector3((b.at as Vector2).x, by, (b.at as Vector2).y)
		var bt := str(int(b.n))
		if bnode.label.text != bt:
			bnode.label.text = bt
	field._carrier_card()
	for k in _nodes.keys():
		if not seen.has(k):
			_nodes[k].root.queue_free()
			_nodes.erase(k)


func _make(who: String) -> Dictionary:
	var root := Node3D.new()
	add_child(root)
	var box: MeshInstance3D = null                            # the carrier's block is drawn in the one MultiMesh (_draw_blocks)
	var badge := Node3D.new()                                 # the same badge as the marks: the picture on a pale tile, the number on a dark box
	badge.position = Vector3(0, float(cfg.badge_above), 0)
	root.add_child(badge)
	var C: Dictionary = Track.cfg
	var B: Dictionary = C.badge
	var unit := float(C.unit)
	var tile := float(B.tile)
	var bh := float(B.box_h)
	var bw := float(B.pad) * 2.0 + float(B.digit) * 2.0
	var wide := tile + float(B.gap) + bw
	var tile_x := -wide * 0.5 + tile * 0.5 + float(cfg.badge_beside)
	var box_x := wide * 0.5 - bw * 0.5 + float(cfg.badge_beside)
	badge.add_child(_sprite(TrackView._rounded(int(tile), int(tile), int(B.radius), _col(C.colours.tile), _col(C.colours.tile_rim)), unit, Vector2(tile_x, 0), 6))
	var pic := GameUI.icon(Track.icon_of(Track.good if (NewTime.on or who == "pick") else "fish"))
	if pic != null:
		badge.add_child(_sprite(pic, unit * (tile - float(B.inset) * 2.0) / float(pic.get_width()), Vector2(tile_x, 0), 7))
	badge.add_child(_sprite(TrackView._rounded(int(bw), int(bh), int(B.radius), _col(C.colours.box), _col(C.colours.box)), unit, Vector2(box_x, 0), 7))
	var lb := Label3D.new()
	lb.font = TrackView._bold()
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.fixed_size = true
	lb.no_depth_test = true
	lb.render_priority = 9
	lb.pixel_size = unit
	lb.font_size = int(B.font)
	lb.outline_size = 0
	lb.modulate = _col(C.colours.number)
	lb.offset = Vector2(box_x, 0)
	badge.add_child(lb)
	return {"root": root, "badge": badge, "label": lb, "box": box}


var _seen_version := -1
var _out_quick := []                   # (FPS2: those who only walk along, and below the others)
var _out := []                         # O11 step 1: who was on his way when last drawn (as in _rides)
## RC5: the carriers out now, for a click: [{"tid", "carrier", "ld", "back", "at": Vector3}]. Put together when somebody asks (a click, an open card), not in every picture.
var carriers: Array:
	get:
		var all := []
		for R in _out_quick + _out:
			if R.has("quick"):                                      # FPS2: (where he is at this moment; in a picture he may not have been asked)
				var w := _rides_at(R, field.live_hour())
				R["at"] = w.at
				R["w"] = w.w
			all.append({"tid": R.tid, "carrier": R.g.carrier, "ld": R.ld, "back": R.g.trip[2], "at": Vector3(R.w.at.x, float(R.w.y), R.w.at.y)})
		return all


## RC5: the carrier under the mouse (its figure, or the number riding over it), or {}.
func carrier_under(pos: Vector2, cam: Camera3D) -> Dictionary:
	var best := {}
	var bd := float(RealCarry.cfg.card.click_px)
	for c in carriers:
		var p: Vector3 = c.at
		if cam == null or cam.is_position_behind(p):
			continue
		var feet := cam.unproject_position(p)
		var head := cam.unproject_position(p + Vector3(0, 1.8, 0))
		var d := Geometry2D.get_closest_point_to_segment(pos, feet, head).distance_to(pos)
		if not str(c.ld.who) in ["mule", "cart"]:              # DAY1: a click on a person goes with them; the card opens by the number over them
			d = INF
		if d < bd and field.house_between(p + Vector3(0, 0.9, 0)):   # hidden behind a house: only its number, which shows over the roof, can be clicked
			d = INF
		if Track.good != "":
			var up := cam.unproject_position(p + Vector3(0, float(cfg.badge_above), 0)) - pos
			up.y -= field.track_view.number_up(str(c.run.id) if c.has("run") else "%s:%s" % [str(c.tid), str(c.ld.get("id", ""))])   # X4: where it has made room for another
			if absf(up.y) < bd and absf(up.x) < bd * 2.2:
				d = minf(d, bd * 0.9)
		if d < bd:
			bd = d
			best = c
	return best


## The carrier of this town with this name, if it is out now (it keeps its name there and back).
func carrier_named(tid: int, who: String) -> Dictionary:
	for c in carriers:
		if int(c.tid) == tid and str(c.carrier) == who:
			return c
	return {}


var _sig_ways := ""
var _ways := {}                        # RC3: the ways as Movers.where reads them: {"path", "cum", "ys", "len", speed so that u = 0 to 1}
func _way(key0: String, p: PackedVector2Array, foot := true) -> Dictionary:
	var key := key0 if foot else key0 + "#"                       # (X2: mules and carts stay off the steps at the doors)
	if not _ways.has(key):
		var f := Movers._fine(p)
		if f.size() == 1:                                          # YARD1: from a spot to the same spot (a load from the loose heap to a store house that has been taken away since: both are the town's well): he stands there
			f.append(f[0] + Vector2(0.02, 0.0))
		var cum := PackedFloat32Array([0.0])
		for i in range(1, f.size()):
			cum.append(cum[i - 1] + f[i].distance_to(f[i - 1]) * preload("res://scripts/stair_round.gd").metre(f[i], f[i - 1]))      # (ST3: slower on a spiral)
		if field.movers != null and not field.door_steps.list.is_empty():   # X2: round the steps at the doors on the way, and up those at his own
			var b: Dictionary = field.door_steps.walked(f, cum, 0.3 if foot else 0.75, foot)
			if not b.is_empty():
				f = b.path
				cum = b.cum
		var w := Stands.walked(f, field._stands_at)                # N26: in by the steps or the level way of a building's terrace
		if not w.is_empty():
			f = w.path
			cum = w.cum
		var ln := maxf(0.5, cum[cum.size() - 1])
		_ways[key] = {"path": f, "cum": cum, "len": ln, "speed": ln, "start": 0.0, "stay": 0.0}
		_ways[key].merge(field.walk_heights(f, cum))             # "ys" and "treads" (G1)
		if StoneRun.on("walk") and field.movers != null and not field.movers.walls_now.is_empty():
			_ways[key]["room"] = field.movers._room(f, 0.32, field.movers.walls_now)
	return _ways[key]


## P2 (27 Dec 2026): the way of one of a boat's two, in the morning, from the door of his house down to where he takes hold of the boat (BeachHaulShow draws him on it): the way
## on which their fish goes, the other way round, and the last metres past the bow, the man on the one side and the child on the other. {} = there is none.
func to_the_boat(hid: String, H: BeachHaulShow, boy: bool) -> Dictionary:
	var key := "boat>%s>%s>%s" % [hid, str(H.at.round()), boy]
	if _ways.has(key):
		return _ways[key]
	var a = spot_of("home:" + hid, {})
	if a == null:
		return {}
	var b := H.land
	for T in LiveFish.towns.values():
		for L in T.get("plan", {}).get("landings", []):
			if str(L.house).get_slice("#", 0) == hid and str(L.get("park", "")) != "shore":
				b = L.at
	var p := field.track_way(b, a).duplicate()
	p.reverse()
	var C: Dictionary = BeachHaul.cfg.morning
	while p.size() > 1:                                       # as far as the boat, but not beside it
		var o := H.own(p[-1])
		if o.length() > float(C.leaves_way) and (o.length() > float(C.from_the_side) or o.y > float(C.behind_bow)):
			break
		p.remove_at(p.size() - 1)
	var side := -1.0 if boy else 1.0
	var by: Array = C.round_bow
	var o := H.own(p[-1]) if p.size() > 0 else Vector2.ZERO
	var first := p.size()
	for q in C.past_bow:
		p.append(H.on_map(Vector2(float(q[0]) * side, float(q[1]))))
	p.append(H.holds(boy))
	if first == 0 or o.x * side >= 0.0 or o.y >= float(by[1]):
		return _way(key, p)
	var more := -p[first - 1].distance_to(p[first])           # PAIR1: round the bow, not over it; he sets out when he would have without it
	p.insert(first, H.on_map(Vector2(-side * float(by[0]), float(by[1]))))
	more += p[first - 1].distance_to(p[first]) + p[first].distance_to(p[first + 1])
	var W := _way(key, p)
	W["far"] = maxf(0.5, float(W.len) - more)
	return W


## RC3: each live carrier as one of the game's walking figures (MoversView draws them). A family's child keeps to its
## adult's side of the lane, a step behind; who a carrier is stays the same from day to day. This is what does not change on his way (trip: [when it began, when it ends, is it the walk back]).
func _figure(who: String, carrier: String, trip: Array, good: String, n: int, pushes := false) -> Dictionary:
	var kind := who if who in ["mule", "cart", "child"] else "people"
	var rf := absf(float(hash(carrier.substr(carrier.find(":") + 1).get_slice("#", 0)) % 1000)) / 1000.0   # the family: which side of the lane
	var rc := absf(float(hash(carrier) % 1000)) / 1000.0
	var g := {"kind": kind, "aside": 0.0 if kind == "cart" else lerpf(0.2, 0.7, rf), "look": Color(rc, fposmod(rc * 7.3, 1.0), fposmod(rc * 13.7, 1.0), 0.0),
		"who": "woman" if rc < 0.4 else "man", "tall": float(cfg.get("child_tall", 0.66)) if kind == "child" else (lerpf(0.95, 1.04, rc) if kind == "people" else 1.0), "step": rc,
		"good": good, "n": n, "id": carrier}
	if pushes:                                                # HC1: with his hand cart, far enough aside for a mule to pass
		g["cart"] = true
		g["aside"] = 0.5
	return {"g": g, "plain": g, "trip": trip, "carrier": carrier, "asked": 0, "own": {}, "kind": kind}


## H1: whether the boat's own crew walks here, or another of the family: it hangs on the hours of their boat, which seldom change. True: another than before.
func _whose(F: Dictionary, pictures := 1) -> bool:
	F.asked -= pictures
	if F.asked >= 0:
		return false
	F.asked = 20
	var own := _of_the_boat(F.kind, F.carrier, F.trip)
	if own == F.own:
		return false
	F.g = (F.plain as Dictionary).merged(own, true)
	F.own = own
	return true


## How he is drawn in this picture. w: where he is.
func _guest(F: Dictionary, w: Dictionary) -> Dictionary:
	_whose(F)
	if not F.own.has("crew"):
		F.g["w"] = w
		return F.g
	var out: Dictionary = F.g.duplicate()
	out["w"] = w
	_comes_ashore(out, F)
	_from_the_boat(out, not bool(F.trip[2]) and float(w.get("walked", INF)) < float(BeachHaul.cfg.get("times", {}).get("joins", 0.0)))
	return out


var _decks := {}                       # (asked once a picture)
## Y8: does the boat of this landing ("land:<house>") lie at a quay or a pier, with a crew that is drawn?
func _at_a_deck(land: String) -> bool:
	if not _decks.has(land):
		_decks[land] = _lies_at_a_deck(land)
	return _decks[land]


func _lies_at_a_deck(land: String) -> bool:
	if not StepAshore.on() or not land.begins_with("land:") or land.contains(Angling.MARK) or not FishingDay.on():
		return false
	var c := field.fishing_day().crew(land.trim_prefix("land:"))
	return not c.is_empty() and Berthing.kind(field.moorings().spot(str(c.key))) in ["quay", "pier"]


var _afoot := {}                       # Y8: carrier -> [the frame it was last drawn in, how much of it was there]
## Y8 (26 Dec 2026): one of a boat's crew on foot from a quay or a pier: he fades in where he steps out, and away again when he is back there (and in once more with the next fish, if there is any left). The child stands beside him at first.
func _comes_ashore(g: Dictionary, it: Dictionary) -> void:
	if not _at_a_deck("land:" + str(g.crew)):
		return
	var F: Dictionary = Berthing.cfg.fade
	var key := str(it.carrier)
	var now := Engine.get_process_frames()
	var fast := maxf(0.01, field._step_fast)
	var was: Array = _afoot.get(key, [-9, 1.0])
	if now - int(was[0]) > 2:                                # not there a moment ago: just stepped out, or a game loaded with him under way
		was[1] = 0.0 if (Coin.clock - FishingDay.seconds(float(it.trip[0]))) / fast < 1.0 else 1.0
	var left := INF
	if bool(it.trip[2]):
		left = (FishingDay.seconds(float(it.trip[1])) - Coin.clock) / fast
	var much := StepAshore.ashore(float(was[1]), field._sea_real, left, fast)
	_afoot[key] = [now, much]
	g["seen"] = much
	if g.kind == "child" and not bool(it.trip[2]):
		g.aside = float(g.aside) - maxf(0.0, float(F.beside) + float(it.get("by", 0.0))) * (1.0 - smoothstep(0.0, float(F.joins), float(g.w.walked)))


var _pulled := {}
## P2 (26 Dec 2026): the two who pulled their boat up set off from where they stood beside it, and come to the middle of their way within a few steps.
## by, goes: they are drawn there still (BeachHaulShow.walk), so far on from how they stood into their walk; the child, who has its own cap and shirt, all the way.
func _from_the_boat(g: Dictionary, starts: bool) -> void:
	if not _pulled.has(g.crew):                               # (their own boat, looked for once a picture)
		_pulled[g.crew] = field.fishing_day().crew(str(g.crew)).get("boat")
	for b in [_pulled[g.crew]]:
		if not is_instance_valid(b) or not b.has_meta("haul") or b.is_queued_for_deletion():
			return
		var H: BeachHaulShow = b.get_meta("haul")
		g["by"] = H
		g["goes"] = 1.0
		if not starts:
			return
		if not H.walks:                                          # (from now on they are drawn here, not at the boat)
			H.walks = true
			H.goes = Engine.get_process_frames()
		var late := float(BeachHaul.cfg.times.apart) if g.kind == "child" else 0.0
		var k := smoothstep(late, float(BeachHaul.cfg.times.joins), float(g.w.walked))
		var from := H.leaves_from(g.kind == "child")
		var at: Vector2 = from.lerp(g.w.at, k)
		if g.kind != "child":                                      # (N13: round the child, who stands a moment longer)
			at = BeachHaul.round_child(at, from, H.leaves_from(true))
		var w: Dictionary = (g.w as Dictionary).duplicate()
		w.y = float(w.y) + H.high(at) - H.high(g.w.at)
		w.at = at
		var turns := smoothstep(0.0, float(BeachHaul.cfg.times.turns), float(g.w.walked))   # and he turns to his way as he takes his first steps, not at once
		var faces := H.leaves_facing(g.kind == "child")
		w.dir = faces.rotated(faces.angle_to(g.w.dir) * turns)
		g["goes"] = turns
		g.w = w
		g.aside = float(g.aside) * k
		return


## H1: a fishing house's own people. The man and the child who carry its fish are the two of its boat, in the same clothes. While that boat
## is out they are at sea: whoever walks for the house then (fish left from yesterday, the shopping) is drawn as another of the family, a
## woman or another child. trip: [the hour this way began, the hour it ends, is it the walk back].
func _of_the_boat(kind: String, carrier: String, trip: Array) -> Dictionary:
	if Angling.is_rod(carrier):                              # N1: the same man on his way as at the water
		return Angling.looks(carrier)
	if trip.is_empty() or not kind in ["people", "child"] or not FishingDay.on():
		return {}
	var fd := field.fishing_day()
	var o := OneDay.owner(field, carrier)
	var house := OneDay.boat_house(o)                        # ("zone:4:2", the second family's boat "zone:4:2/1": a house's name has colons of its own)
	var c := fd.crew(house) if str(o.hid) != "" else {}
	if c.is_empty():
		return {}
	if OneDay.may_be_crew(carrier):                           # (the other adult of each family does the shopping; and who fetches wood or stands at the stall is another as well)
		var a := FishingDay.seconds(float(trip[0]))
		var b := FishingDay.seconds(float(trip[1]))
		var whole := [2.0 * a - b, b] if trip[2] else [a, 2.0 * b - a]   # there and back, so that nobody changes on the way
		if fd.who_walks(house, whole[0], whole[1]) == "crew":
			var p: Vector3 = c.child if kind == "child" else c.man
			return {"look": Color(p.x, p.y, p.z, 0.0), "who": "man", "tall": float(FishTrips.cfg().child_tall) if kind == "child" else 1.0, "crew": house}
	return {"who": "woman"} if kind == "people" and bool(FishTrips.cfg().others) else {}


var _blocks: MultiMeshInstance3D = null

## Every load's carrier as a plain block, all in one MultiMesh (cheap for a slow graphics card).
func _draw_blocks(items: Array) -> void:
	if items.is_empty() and (_blocks == null or _blocks.multimesh.instance_count == 0):
		return
	if _blocks == null:
		_blocks = MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		var bm := BoxMesh.new()
		bm.size = Vector3.ONE
		mm.mesh = bm
		_blocks.multimesh = mm
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		_blocks.material_override = mat
		add_child(_blocks)
	var mm2 := _blocks.multimesh
	mm2.instance_count = items.size()
	for i in items.size():
		var it: Dictionary = items[i]
		var sz: Array = cfg.blocks.get(str(it.who), cfg.blocks.person)
		var c: Array = cfg.colours.get(str(it.who), cfg.colours.person)
		var at: Vector2 = it.at
		var y := maxf(0.0, PlotField.height(at.x, at.y)) + float(sz[1]) * 0.5
		mm2.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(float(sz[0]), float(sz[1]), float(sz[2]))), Vector3(at.x, y, at.y)))
		mm2.set_instance_color(i, Color(c[0], c[1], c[2]))


func _sprite(tex: Texture2D, px: float, off: Vector2, prio: int) -> Sprite3D:
	var sp := Sprite3D.new()
	sp.texture = tex
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.fixed_size = true
	sp.no_depth_test = true
	sp.render_priority = prio
	sp.pixel_size = px
	sp.offset = off * float(Track.cfg.unit) / px
	return sp


func _col(a: Array) -> Color:
	return Color(a[0], a[1], a[2], a[3] if a.size() > 3 else 1.0)
