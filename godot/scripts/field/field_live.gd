@abstract
extends "res://scripts/field/field_screens.gd"
## The field: the live goods (S2, out of field_daily.gd). The ways that carriers go, the plan of each town's day for its goods, and that plan going on hour by hour.
## Part of PlotField: see field_base.gd.

var _tick_whole := false
var _haul_spot_memo := {}
var _land_effort := {}


func _carry_place(key: String, _tid: int) -> String:
	if key.begins_with("site:"):                              # O11 step 6
		return str(RealCarry.cfg.card.site)
	if key.begins_with("aside:"):                             # (set aside for a site in this store house, else on the heap)
		var at = live_spot(key, LiveFish.towns.get(_tid, {}))
		for s in services:
			if at != null and (s.at as Vector2).distance_squared_to(at) < 1.0 and Trades.cfg.stores.has(str(s.kind)):
				return "the " + str(Households.cfg.services[str(s.kind)].name).to_lower()
		return str(RealCarry.cfg.card.heap)
	if key.begins_with("quay:") or key.begins_with("land:boat:"):
		return str(RealCarry.cfg.card.quay)
	if key.begins_with("land:works:"):                        # (O11: what a kiln or a mill has made)
		return _carry_place(StockLive.OWN[0] + ":" + key.get_slice(":", 2).get_slice("#", 0), _tid)
	if key.begins_with("land:"):                              # O11 step 8: only what came by boat starts at a boat; all else at its maker's house
		for L in LiveFish.towns.get(_tid, {}).get("plan", {}).get("landings", []):
			if "land:" + str(L.house) == key and L.has("picked"):         # DEMO-LOGI: from the trees where it was picked
				return _trees_of(str(L.get("good", "")))
			if "land:" + str(L.house) == key and str(L.get("park", "anchor")) == "house":
				return _house_of(key.substr(5).get_slice("#", 0))
		return str(RealCarry.cfg.card.landing)
	if key.begins_with("home:"):
		return str(RealCarry.cfg.card.home)
	if key == StockLive.HEAP:
		return str(RealCarry.cfg.card.heap)
	var i := int(key.get_slice(":", 1))
	if key.get_slice(":", 0) in StockLive.OWN:                 # O11 step 5: the door of a works or a workshop, by its spot
		var at = live_spot(key, LiveFish.towns.get(_tid, {}))
		i = -1
		for k in services.size():
			if at != null and (services[k].at as Vector2).distance_squared_to(at) < 0.25:
				i = k
		if i < 0:
			for h in plots.houses:
				if at != null and str(h.get("kind", "")) != "annex" and (h.m as Vector2).distance_squared_to(at) < 0.25:
					return _house_of(house_id(h))
			return str(RealCarry.cfg.card.workshop)
	return "the " + str(Households.cfg.services[str(services[i].kind)].name).to_lower() if i >= 0 and i < services.size() else "a building"


## DEMO-LOGI: the card's words for the ground a good is picked on ("the lemon terraces"): the near_name of the trade that makes it (trades.json).
func _trees_of(good: String) -> String:
	for k in Trades.cfg.trades:
		var t = Trades.cfg.trades[k]
		if t is Dictionary and str(t.get("good", "")) == good and t.has("near_name"):
			return str(t.near_name)
	return str(RealCarry.cfg.card.picked)


func _cart_way(a: Vector2, b: Vector2) -> bool:
	walk_facts()                                              # (F1: forgets the ways found on another map)
	var k := "%s>%s" % [a.snapped(Vector2.ONE), b.snapped(Vector2.ONE)]
	if not _cart_ways.has(k):
		if _ways_open:                                         # (as in track_way: it only says that it will want to know)
			_ways_wanted.append([a, b, "can"])
			return true
		_cart_ways[k] = Movers.route(walk_map(), a, b, float(Carrying.cfg.get("cart_grade", 0.2))).size() >= 2
	return _cart_ways[k]


## O11 step 4: where a town without a store house has its loose heap: at its well, else where it was founded.
func heap_spot(tid: int) -> Vector2:
	for s in services:
		if Towns.is_well(str(s.kind)) and not s.has("site") and int(s.get("town", 0)) == tid:
			return s.at
	return Towns.book(tid).at


## Plan T3: the way a load goes between two spots, along the lanes and paving where they join them, else
## straight. Uses the lanes land routes already keep (land_way_at); looked up once a pair of ends.
func track_way(a: Vector2, b: Vector2) -> PackedVector2Array:
	walk_facts()                                              # (F1: forgets the ways found on another map)
	var key := _way_key(a, b)
	if not _way_known(key, a, b):
		if _ways_open:                                         # (it only says which ways it will want)
			_ways_wanted.append([a, b])
			return PackedVector2Array([a, b])
		var _fn := FreezeLog.now()
		var w := Movers.route(walk_map(), a, b)
		_fn = FreezeLog.fine("way: by the lanes", _fn)
		w = feet().shorter(a, b, w) if w.size() >= 2 else feet().across(a, b)
		_fn = FreezeLog.fine("way: shorter", _fn)
		_way_found(key, w, a, b)
		FreezeLog.fine("way: round terraces", _fn)
	return _land_ways[key]


## Is the way for this pair of ends there? LD1: ends less than a metre apart share one way, the one that was found for whoever asked first. A way that came with the save is taken only when he
## who asks first now stands at the very ends it was found for; else it is found afresh, as it would be without the save's.
func _way_known(key: String, a: Vector2, b: Vector2) -> bool:
	if not _land_ways.has(key):
		return false
	if _way_unsure.has(key):
		var same: bool = _way_unsure[key] == Vector4(a.x, a.y, b.x, b.y)
		_way_unsure.erase(key)
		if not same:
			_land_ways.erase(key)
			_led_near.erase(key)
		return same
	return true


## The way `w` that the lanes give (track_way), led round what stands in it, is the one for this pair of ends.
func _way_found(key: String, w: PackedVector2Array, a: Vector2, b: Vector2) -> void:
	_land_ways[key] = feet().led_round(w)
	_way_ends[key] = Vector4(a.x, a.y, b.x, b.y)
	if feet().led.has_area():
		_led_near[key] = feet().led


## Which ways will `who` ask track_way for that nobody has found yet: [[from, to], ...]? (With a third word where a cart is to go: "can" = _cart_way, "cart" = cart_way.) It is called with a straight line in the place of each of them, and what it
## makes of that is thrown away; with none missing its answer stands. So the ways a whole town asks for at once (1 to 2 s after a load, 0.1 s after a lane) can be
## found a few in each picture before they are wanted, whoever wants them.


func ways_missing(who: Callable) -> Array:
	walk_facts()                                              # (forgets the ways found on another map)
	_ways_open = true
	_ways_wanted = []
	var efforts := _way_cache                                 # (no effort of a straight line is kept)
	var berths := live_parking
	_way_cache = efforts.duplicate()
	live_parking = berths.duplicate()
	who.call()
	_ways_open = false
	if not _ways_wanted.is_empty():
		_way_cache = efforts
		live_parking = berths
	return _ways_wanted


## Tool stops (29 Dec 2026): a card that has to know how far somebody walks, and nobody has walked there yet: the first look for such a way took up to 0.55 s on Adam's PC, more than all the rest of the card.
## `who` makes the card with what is known; where it meets a way nobody has found yet (late) it leaves the number out, and that way is looked for in the next pictures. When all of them are there, `then` makes
## the card again. `id`: what is asked for; a newer question under the same id takes the older one's place. In a test that works everything out in one go nothing is ever late.
var _late_on := false
var _late_ways := []                            # [from, to] of what the card just asked for in vain
var _asked := {}                           # id -> {"ways", "then"}: cards that wait for ways
var _click_ways := []                      # those ways, for _ways_go: they come before the plans'
var _asked_again := {}                     # id -> [the same ways, how often it had to ask for them]


func when_known(id: String, who: Callable, then: Callable) -> void:
	var was := [_late_on, _late_ways]
	var again: Array = _asked_again.get(id, [0, 0])
	_late_on = soon() and int(again[1]) < 6                    # (six times the same in vain, whatever the reason: then in one go)
	_late_ways = []
	who.call()
	var ways := _late_ways
	_late_on = was[0]
	_late_ways = was[1]
	if ways.is_empty():
		_asked.erase(id)
		_asked_again.erase(id)
		return
	_asked_again[id] = [hash(ways), int(again[1]) + 1 if again[0] == hash(ways) else 1]
	_asked.erase(id)                                           # (who asked last comes first)
	_asked[id] = {"ways": ways, "then": then}


## The Map's lines (TrackView) wait for these ways ([[from, to] or [from, to, "cart"], ...]): the same, but there can be a hundred of them, so they are found only while nobody else wants any: no card and not the plan of the day.
## Those nearest to the middle of the picture come first. An empty list: nothing is wanted any more.
func ask_ways(id: String, ways: Array, then: Callable) -> void:
	if ways.is_empty():
		_asked.erase(id)
		return
	var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	var mid: Vector3 = cam.get("target") if cam != null and cam.get("target") is Vector3 else Vector3.ZERO
	var had := {}
	var list := []
	for q in ways:
		if not had.has(q):
			had[q] = true
			list.append([((q[0] as Vector2) + (q[1] as Vector2)).distance_squared_to(Vector2(mid.x, mid.z) * 2.0), q])
	list.sort_custom(func(a, b): return a[0] > b[0])
	var was: Array = _asked[id].ways if _asked.has(id) else []
	var now := list.map(func(e): return e[1])
	if not was.is_empty() and now.has(was[-1]):               # (the one that is being looked for now goes on)
		now.erase(was[-1])
		now.append(was[-1])
		was.assign(now)
	else:
		was = now
	var all := {id: {"ways": was, "then": then, "patient": true}}
	all.merge(_asked)
	_asked = all


## Is the way between these two still to be found, and is it a card that asks, which can wait for it?
func late(a: Vector2, b: Vector2) -> bool:
	if not _late_on:
		return false
	walk_facts()
	if _way_known(_way_key(a, b), a, b):
		return false
	_late_ways.append([a, b])
	return true


func looking_for_ways() -> bool:
	return not _asked.is_empty() or not _plans_left.is_empty()


## The ways that cards wait for, a little in each picture (Ahead): first those of whoever asked last. True: something was done in this picture.
## held: the mouse button is down: then no card is made again under it, or the click he has begun would hit nothing.
func click_ways(held := false) -> bool:
	while not _asked.is_empty():
		var id: String = _asked.keys()[-1]
		var one: Dictionary = _asked[id]
		var who: Object = (one.then as Callable).get_object() if (one.then as Callable).is_valid() else null
		if who == null or (who is Node and (not who.is_inside_tree() or who.is_queued_for_deletion())):      # (its card was closed)
			_asked.erase(id)
			_asked_again.erase(id)
			continue
		var patient := one.has("patient")
		_click_ways = [] if patient else one.ways
		if patient and (not _plans_left.is_empty() or _looking or _ways_at + 2 >= Engine.get_process_frames()):      # (a plan is being made, or looks for ways of its own)
			return false
		if _ways_go(one.ways, patient):
			return true
		if held and not patient:
			return true
		_asked.erase(id)
		_click_ways = []
		one.then.call()
		return true
	_click_ways = []
	return false


## One such way found ahead, a little at a time (`breathe`: FootWays.led_ahead). If the lanes or the ground change meanwhile nothing is kept.
func way_ahead(a: Vector2, b: Vector2, breathe: Callable) -> void:
	walk_facts()
	if _way_known(_way_key(a, b), a, b):
		return
	var _fn := FreezeLog.now()
	var w := Movers.route(walk_map(), a, b)
	_fn = FreezeLog.fine("way ahead: by the lanes", _fn)
	w = feet().shorter(a, b, w) if w.size() >= 2 else feet().across(a, b)
	FreezeLog.fine("way ahead: shorter", _fn)
	var seen := _walk_seen
	var go := _as_long_as(seen, breathe)
	if await go.call():
		return
	await feet().led_ahead(w, false, go)
	if not feet().is_led(w, false):                            # (given up, because somebody else wants a way first: or the whole search would be done here in one go, 0.15 s and more)
		return
	if _walk_marks() == seen and seen == _walk_seen:
		_way_found(_way_key(a, b), w, a, b)


## The same for a cart (cart_way).
func cart_ahead(a: Vector2, b: Vector2, breathe: Callable) -> void:
	walk_facts()
	if _way_known("c" + _way_key(a, b), a, b):
		return
	var _fc := FreezeLog.now()
	var w := Movers.route(walk_map(), a, b, float(Carrying.cfg.get("cart_grade", 0.2)))
	FreezeLog.fine("cart ahead: by the lanes", _fc)
	var seen := _walk_seen
	if w.size() < 2:                                           # (it goes as those on foot do)
		await way_ahead(a, b, breathe)
		if not _way_known(_way_key(a, b), a, b):                 # (given up: or all of it would be done here in one go)
			return
	else:
		var go := _as_long_as(seen, breathe)
		if await go.call():
			return
		await feet().led_ahead(w, true, go)
		if not feet().is_led(w, true):
			return
	if _walk_marks() == seen:
		var _fn := FreezeLog.now()
		cart_way(a, b)
		FreezeLog.fine("cart ahead: kept", _fn)


## `breathe`, which also says true (not wanted any more) when the lanes or the ground have changed since `seen` (looked at once in each picture).
func _as_long_as(seen: int, breathe: Callable) -> Callable:
	var at := [Engine.get_process_frames()]
	return func() -> bool:
		if await breathe.call():
			return true
		if at[0] == Engine.get_process_frames():
			return false
		at[0] = Engine.get_process_frames()
		return _walk_marks() != seen


## The ways of `list` ([[from, to], ...]) are found, for as long as spread.ways_ms says in this picture; what is found is taken off it. Asked again in every picture until it
## says false: all of them are there.
var _ways_pace := Pace.new()
var _ways_on := []                         # the list that is being worked on now (the very one, not its content)
var _ways_busy := false


var _ways_at := -9                         # the picture in which somebody who cannot wait has asked for the last time


func _ways_go(list: Array, patient := false) -> bool:
	if list.is_empty():
		return false
	if not patient:
		_ways_at = Engine.get_process_frames()
	if not _click_ways.is_empty() and not is_same(list, _click_ways):      # (somebody has clicked: that comes first)
		return true
	hungry("the plan")
	var until := Time.get_ticks_usec() + int(purse(float(Play.cfg.get("spread", {}).get("ways_ms", 40.0))) * 1000.0)
	if _ways_busy and is_same(_ways_on, list):
		_ways_pace.share(until)
	else:
		_ways_pace.drop()
		_ways_on = list
		_ways_pace.share(until, _find_ways.bind(list))
	return true


func _find_ways(list: Array) -> void:
	_ways_busy = true
	var me := _ways_pace.begin("ways")
	var since := _ways_pace.drops()
	var breathe := func() -> bool: return _ways_pace.over() and await _ways_pace.gone("ways", me)
	while not list.is_empty():
		var q: Array = list[-1]
		if q.size() > 2 and q[2] == "can":
			var _fn := FreezeLog.now()
			_cart_way(q[0], q[1])
			FreezeLog.fine("way ahead: can a cart", _fn)
		elif q.size() > 2:
			await cart_ahead(q[0], q[1], breathe)
			if not _ways_pace.lost("ways", me, since) and _land_ways.has("c" + _way_key(q[0], q[1])):
				cart_effort(q[0], q[1])
		else:
			await way_ahead(q[0], q[1], breathe)
			if not _ways_pace.lost("ways", me, since) and _land_ways.has(_way_key(q[0], q[1])):
				way_effort(q[0], q[1])                             # N5c: and how much effort it is, which the plan asks next: all of them together took 0.12 s of the plan
		if _ways_pace.lost("ways", me, since):      # (somebody else's list has begun)
			return
		list.pop_back()
		if await breathe.call():
			return
	_ways_busy = false


## The effort of track_way, over a deck at the height of its planks (P1). Reckoned once for each way while the ground and the decks are the same.
var _efforts := {}                         # its name -> [the way, its effort]
var _efforts_for := 0


func way_effort(a: Vector2, b: Vector2) -> float:
	return _effort_of(_way_key(a, b), track_way(a, b))


func cart_effort(a: Vector2, b: Vector2) -> float:
	return _effort_of("c" + _way_key(a, b), cart_way(a, b))


func _effort_of(key: String, p: PackedVector2Array) -> float:
	var had: Array = _efforts.get(key, [])
	if had.is_empty() or had[0] != p:
		had = [p, Track.effort_of(p, feet().heights(p))]
		_efforts[key] = had
	return had[1]


## DEMO-EFFORT2 (2 Jan 2027, Adam: "Going downhill costs nothing"): the effort of coming back from b to a by the way already found from a to b, walked the
## other way round (so no way is looked for: the rules ask it in the middle of a day). NAN where that way is not known yet. cart = the way a cart takes.
func back_effort(a: Vector2, b: Vector2, cart := false) -> float:
	var key := ("c" if cart else "") + _way_key(a, b)
	if not _land_ways.has(key) or (_land_ways[key] as PackedVector2Array).size() < 2:
		return NAN
	var p: PackedVector2Array = _land_ways[key]
	var r := p.duplicate()
	r.reverse()
	return _effort_of("r" + key, r)                            # (kept like the others; a key with "r" in front never goes into the save: KeptWays.pack)


## DEMO-EFFORT2: a shopper's walk home from the stall at `stall` to the door at `door`, the way there (effort `there`) walked the other way round.
## DEMO-EFFORT3: the whole of it. (It was held to the need's reach, as the way there was: who was fed from further off than that by the day's sum ran up the last of the steps.)
func _home_eff(door: Vector2, stall: Vector2, there: float) -> float:
	var back := back_effort(door, stall)
	return there if is_nan(back) or is_inf(back) else back


## DEMO-EFFORT2: LiveFish.back_way, set by _point_uses_here. A carrier who took `eff` from place `from` to place `to` walks back: the effort of that, the way
## he came walked the other way round. The rules gave `eff` to the way out, so it is scaled by back / out of the way itself (a cart's way for one who rolls a cart).
## Where the way or a place is not known: `eff`, as before v1.614 (the way back the same as the way out).
func way_back(T: Dictionary, from: String, to: String, eff: float, who: String) -> float:
	if is_inf(eff) or eff <= 0.0:
		return eff
	var a = live_spot(from, T)
	var b = live_spot(to, T)
	if a == null or b == null:
		return eff
	var cart := WhoCarries.rolls(who)
	var key := ("c" if cart else "") + _way_key(a, b)
	if not _land_ways.has(key):
		return eff
	var out := _effort_of(key, _land_ways[key])
	var back := back_effort(a, b, cart)
	if is_nan(back) or is_inf(back) or is_inf(out) or out <= 0.0001:
		return eff
	return eff * back / out


## DEMO-EFFORT3: LiveFish.both_legs, set by _point_uses_here. `eff` = the effort between two places as the reach of a need counts it (Households.effort: each metre of height, up or down, the
## same both ways): the walk there and the walk back, each without what goes down on it. Told from the heights of the two ends, so that no way has to be looked for in the middle of a day.
func walk_legs(T: Dictionary, from: String, to: String, eff: float) -> Array:
	var a = live_spot(from, T)
	var b = live_spot(to, T)
	if a == null or b == null or is_inf(eff):
		return [eff, eff]
	var ys: PackedFloat32Array = feet().heights(PackedVector2Array([a, b]))
	var E: Dictionary = Households.cfg.effort
	var less := (float(E.climb) - float(E.get("down", E.climb))) * (ys[1] - ys[0])
	var least := minf(eff, (a as Vector2).distance_to(b))
	return [maxf(least, eff - maxf(0.0, -less)), maxf(least, eff - maxf(0.0, less))]


## N5b: the way a cart goes: the shortest without steps (it was seen on the way of those on foot, up and down any steps on it); track_way where there is none.
func cart_way(a: Vector2, b: Vector2) -> PackedVector2Array:
	walk_facts()                                              # (F1: forgets the ways found on another map)
	var key := "c" + _way_key(a, b)
	if not _way_known(key, a, b):
		if _ways_open:                                         # (as in track_way)
			_ways_wanted.append([a, b, "cart"])
			return PackedVector2Array([a, b])
		var w := Movers.route(walk_map(), a, b, float(Carrying.cfg.get("cart_grade", 0.2)))
		if w.size() >= 2:
			var round_ := feet().led_round(w, true)
			var led := feet().led
			w = feet().round_pans(w)                   # (O11: round a house only where a cart can go: no steps, nor steeper than what it goes up anyway)
			if round_ != w and feet().steepest(round_) <= maxf(float(Carrying.cfg.get("cart_grade", 0.2)), feet().steepest(w)) and not range(round_.size() - 1).any(func(i): return stairs().over(round_[i], round_[i + 1])):
				w = round_
			if led.has_area():
				_led_near[key] = led
			_land_ways[key] = w
		else:
			_land_ways[key] = track_way(a, b)
		_way_ends[key] = Vector4(a.x, a.y, b.x, b.y)
	return _land_ways[key]


func _way_key(a: Vector2, b: Vector2) -> String:
	return "t%s>%s" % [str(a.snapped(Vector2.ONE)), str(b.snapped(Vector2.ONE))]


## P2 (27 Dec 2026): the way they are seen to walk: track_way (which the rules reckon with), but on a boat ramp from the side of the winch, and round the bow of the boat, not through it.
func seen_way(a: Vector2, b: Vector2) -> PackedVector2Array:
	var a0 := feet().seen_to_land(a)
	var b0 := feet().seen_to_land(b)
	var pa := feet().past_bow(a0)
	var pb := feet().past_bow(b0)
	if pa.is_empty() and pb.is_empty():
		return track_way(a, b)
	var w := track_way(pa[-1] if not pa.is_empty() else a, pb[-1] if not pb.is_empty() else b)
	var all := PackedVector2Array([a0]) if not pa.is_empty() else PackedVector2Array()
	for i in pa.size() - 1:
		all.append(pa[i])
	all.append_array(w)
	for i in range(pb.size() - 2, -1, -1):
		all.append(pb[i])
	if not pb.is_empty():
		all.append(b0)
	return all


## BOAT1: which way does seen_way (or for a cart cart_way) ask for between these two that nobody has found yet? [from, to], or [] when it is there.
func way_wanted(a: Vector2, b: Vector2, cart: bool) -> Array:
	walk_facts()
	if cart:
		return [] if _way_known("c" + _way_key(a, b), a, b) else [a, b]
	var pa := feet().past_bow(feet().seen_to_land(a))
	var pb := feet().past_bow(feet().seen_to_land(b))
	var a1: Vector2 = pa[-1] if not pa.is_empty() else a
	var b1: Vector2 = pb[-1] if not pb.is_empty() else b
	return [] if _way_known(_way_key(a1, b1), a1, b1) else [a1, b1]


## C3: where a town's goods leave from and land: its dock, or its well with no dock.
func haul_spot(tid: int) -> Vector2:
	var d = _dock_of(tid)
	var dh = _dockhouse_of(tid)
	if dh != null and str(dh.get("on", "")) == "quay":         # Q3: on its quay, behind it
		var qy := quays().at(dh.at, 0.6)
		return (qy.at as Vector2) if not qy.is_empty() else (dh.at as Vector2)
	if dh != null and str(dh.get("on", "")) == "pier":         # H3: where the dockhouse's own dock or pier meets the shore
		var key := "%d:%d:%s" % [tid, services.size(), str(dh.at)]
		if _haul_spot_memo.has(key):
			return _haul_spot_memo[key]
		var best = null
		for grp in harbours():
			var mine := false
			for o in grp:
				mine = mine or Piers.dist(Piers.line_of(o, dock_length() - Piers.head()), dh.at) <= float(Piers.cfg.joined_within)
			if mine:
				for o in grp:
					if (str(o.kind) == "dock" or str(o.get("from", "")) in ["shore", "wall"]) and (best == null or (o.at as Vector2).distance_to(dh.at) < (best.at as Vector2).distance_to(dh.at)):
						best = o
		if best != null:
			d = best
		if _haul_spot_memo.size() > 64:
			_haul_spot_memo.clear()
		_haul_spot_memo[key] = (d.at as Vector2) if d != null else (Towns.book(tid).at as Vector2)
	return (d.at as Vector2) if d != null else (Towns.book(tid).at as Vector2)


## C3: the effort of going overland between two towns (INF = the sea lies between).
func land_effort_between(a: int, b: int) -> float:
	var key := "%s>%s" % [str(haul_spot(a).snapped(Vector2.ONE)), str(haul_spot(b).snapped(Vector2.ONE))]
	if not _land_effort.has(key):                              # worked out once: it searches the island
		_land_effort[key] = Haul.land_effort(haul_spot(a), haul_spot(b), func(x: float, z: float) -> float: return PlotField.height(x, z))
	return float(_land_effort[key])


## N2 (v1.210): true when the two spots are on one island and no way by land joins them (a cliff
## stands between, as between Gorgona's two plains). Worked out once for each pair of spots.
func no_land_way(a: Vector2, b: Vector2) -> bool:
	if not hill or Island.which(a.x, a.y) != Island.which(b.x, b.y):
		return false
	var key := "%s>%s" % [str(a.snapped(Vector2.ONE)), str(b.snapped(Vector2.ONE))]
	if not _land_effort.has(key):
		_land_effort[key] = Haul.land_effort(a, b, func(x: float, z: float) -> float: return PlotField.height(x, z))
	return is_inf(float(_land_effort[key]))


## Carts plan D3: where a land route starts or ends in a town: the named store house, else as haul_spot.
func route_end(tid: int, store_key := "") -> Vector2:
	if store_key != "":
		for sv in services:
			if str(sv.at) == store_key and int(sv.get("town", 0)) == tid:
				return sv.at
	return haul_spot(tid)


## Carts plan D3: the way by land between two spots along the drawn lanes and cart roads, over open ground
## where there is none (Haul.land_way). Worked out once, and again when a lane or a building changes.
func land_way_at(a: Vector2, b: Vector2) -> Dictionary:
	walk_facts()                                              # (F1: forgets the ways found on another map)
	var key := "%s>%s" % [str(a.snapped(Vector2.ONE)), str(b.snapped(Vector2.ONE))]
	if not _land_ways.has(key):
		_land_ways[key] = Haul.land_way(a, b, func(x: float, z: float) -> float: return PlotField.height(x, z), walk_map())
	return _land_ways[key]


## Carts plan D3: the way a land route between two towns takes today: straight, or with a changeover at a
## store house of either town when the sending town has a cart and no cart can go all the way.
func land_way_between(from_t: int, to_t: int, from_store := "", to_store := "") -> Dictionary:
	var a := route_end(from_t, from_store)
	var b := route_end(to_t, to_store)
	var straight := land_way_at(a, b)
	if not town_has_carts(from_t) or not is_inf(float(straight.cart)) or is_inf(float(straight.effort)):
		return straight
	var via := []
	for tid in [from_t, to_t]:
		for st in town_stores(tid):
			var at := route_end(tid, str(st.key))
			if at.distance_to(a) < 1.0 or at.distance_to(b) < 1.0:
				continue
			via.append({"name": str(st.name).to_lower(), "first": land_way_at(a, at), "then": land_way_at(at, b)})
	return Haul.with_change(straight, via)


## Carts plan D3: has this town a cart?
func town_has_carts(tid: int) -> bool:
	return services.any(func(s): return str(s.kind) == "cart_shed" and int(s.get("town", 0)) == tid and not s.has("site"))


## Carts plan D3: who carries a land route between these ends, in a few words, for the panel and the list.
func land_who(from_t: int, to_t: int, good: String, from_store := "", to_store := "") -> String:
	if not Haul.roads_on:
		return "porters and mules"
	var w := land_way_between(from_t, to_t, from_store, to_store)
	var L := Haul.by_land(1, good, float(w.effort), town_has_mules(from_t), w, town_has_carts(from_t))
	if not bool(L.get("can", false)):
		return "no way"
	var who := str(L.who)
	if who == "cart":
		return "by cart along the road, then mules and porters"
	if who.contains(", then"):
		return "by %s" % who
	if town_has_carts(from_t):
		return "mules and porters (no cart: steps or open ground break the way)" if town_has_mules(from_t) else "porters (no cart: steps or open ground break the way)"
	return "mules and porters" if town_has_mules(from_t) else "porters"


## C3: has this town mules?
func town_has_mules(tid: int) -> bool:
	return services.any(func(s): return Carrying.is_stable(str(s.kind)) and int(s.get("town", 0)) == tid and not s.has("site"))


var _in_turn := false                       # V3: the rules have their turn (not a test or a button)


## V3 (25 Dec 2026): the end of a day is a lot of work at once, so in play it is done a part at a time, each in a picture of its own: the clock stands
## at sunrise until all of it is done, and no other rule has its turn. Whatever the player does with a click or a key comes after it (_input): then the
## rest is done at once. A test that runs the clock on by itself gets it all in one go.
var _day_parts: Array = []                  # what is left of the day's end, in order


## L2 (v1.223): the daily sum's fish meals are replaced by the live ones: a family has fish when it ate fish from
## its larder at the last meal. Every other food the day's sum gave it stays. Tuna stays on the daily sum.
func _live_join(tid: int, w: Dictionary) -> void:
	var T: Dictionary = LiveFish.towns.get(tid, {})
	var fed: Dictionary = LiveFish.fed(T) if not T.is_empty() else {}
	w["fish_sum"] = (w.had.get("fish", {}) as Dictionary).duplicate()   # L6: whom the daily sum would have given fish: they shop first
	if NewTime.on:
		w["sum_had"] = w.had.duplicate(true)                    # T5: whom the daily sum gave each food (they may walk further for it)
	var doors: Dictionary = w.get("door_had", {})               # K3: who bought at the maker's own door (the smallest towns) has it: those crates never reach a carrier
	w.had["fish"] = (doors.get("fish", {}) as Dictionary).duplicate()
	var live_goods := {"fish": true}                           # only foods that really have live sources here today
	if NewTime.on:                                            # T5: every food is live: what each family ate at sunrise
		var ate: Dictionary = T.get("ate_food", {}) if not T.is_empty() else {}
		for L in (T.get("plan", {}).get("landings", []) if not T.is_empty() else []):
			live_goods[str(L.get("good", "fish"))] = true
		live_goods.merge(LiveFish.there(T) if not T.is_empty() else {})   # O8: and what lies there from earlier days while its makers rest
		for g in NewTime.foods():
			if live_goods.has(str(g)):
				w.had[str(g)] = (doors.get(str(g), {}) as Dictionary).duplicate()
		for fk in fed:
			var g := str(ate.get(fk, "fish"))
			if not w.had.has(g):
				w.had[g] = {}
			w.had[g][str(fk)] = str(LiveFish.cfg.words.get("source", "fish from the larder")).replace("fish", Trades.cfg.goods.get(g, {}).get("name", g) if Trades.cfg.goods.get(g, {}) is Dictionary else g)
	else:
		for fk in fed:
			w.had.fish[str(fk)] = str(LiveFish.cfg.words.get("source", "fish from the larder"))
	var food := {}
	for g0 in w.had:
		if str(Trades.cfg.goods.get(g0, {}).get("need", "") if Trades.cfg.goods.get(g0, {}) is Dictionary else "") != "food":
			continue                                              # DEMO-NUMBERS1: (firewood is no meal: a house card said its food came from "a woodcutter's door")
		for fk in w.had[g0]:
			if fed.has(fk) and (g0 == "fish" or NewTime.on):
				food[str(fk)] = w.had[g0][fk]
	for g in w.had:
		if str(Trades.cfg.goods.get(g, {}).get("need", "")) != "food":
			continue
		for fk in w.had[g]:
			if live_goods.has(str(g)) and not (doors.get(g, {}) as Dictionary).has(fk):
				continue                                          # K3: a crate it ate from its larder: counted above
			if not food.has(fk):
				food[fk] = w.had[g][fk]
				if RealCarry.on and not T.is_empty():             # fish only: this family ate another food, from the daily sum: it is not hungry
					(T.get_or_add("ate_food", {}) as Dictionary)[str(fk)] = str(g)
					(T.get_or_add("hungry", {}) as Dictionary).erase(str(fk))
			if RealCarry.on and not T.is_empty():
				(T.get_or_add("spare", {}) as Dictionary).erase(str(fk))   # nor is it on its last crate of food
	w.supplied["food"] = food
	w.fed = food
	if not GoodsLive.keys().is_empty():                        # O11: firewood, wine, oil, pottery, clothing: who really bought them
		GoodsLive.join(T, w)


func _efforts_ground() -> int:
	return hash([Levelling.pads, Levelling.stands, Terraces.turn, feet()._seen, hill])


## LD1: the efforts that came with the save, of ways known to be the right ones for the ground as it is now (KeptWays).
func efforts_known(of: Dictionary, ways: Dictionary) -> void:
	var ground := _efforts_ground()
	if ground != _efforts_for:
		_efforts_for = ground
		_efforts = {}
	for k in of:
		_efforts[k] = [ways[k], of[k]]


## LD1: is the plan of the day still to be made after a load, or for something built just now? (It decides when the fish is landed, and so when the boats sail.)
func day_plan_due() -> bool:
	return LiveFish.on() and spread and not Pace.old and _live_sig != _live_key()


## L2: the day's plan for the live fish of a town, from what the daily sum decided (trade_by) and the town as it
## stands: where each boat lands and where its catch goes, which stalls each store house serves, which stall each
## family shops at, and the carriers. Ways are found along the lanes (track_way) and remembered until they change.
func live_plan(tid: int) -> Dictionary:
	_plan_ready(tid)
	var out := {}
	_walk_held += 1                                            # (it asks for hundreds of ways: a third of its time went into looking each time whether a lane had changed)
	_live_plan_of(tid, out, func() -> bool: return false)
	_walk_held -= 1
	return out.plan


func _plan_ready(tid: int) -> void:
	if land == "island" and not (trade_by.get(tid, {}) as Dictionary).is_empty():
		moorings().refresh()
	feet().look()
	walk_facts()
	var ground := _efforts_ground()
	if ground != _efforts_for:
		_efforts_for = ground
		_efforts = {}


## DAYEND1: the plan of `tid`, put into `out` as "plan" when it is ready. `breathe` is asked between two houses, ways or goods: it says true when the plan is not wanted any more, and may wait for the next
## picture before it answers (_dawn_plan). Everything is asked in the same order either way: ends less than a metre apart share the way that was found first.
func _live_plan_of(tid: int, out: Dictionary, breathe: Callable) -> void:
	var w: Dictionary = trade_by.get(tid, {})
	var plan := {"landings": [], "links": [], "shoppers": [], "carriers": {"mule": 0, "cart": 0, "porter": 0}, "places": [], "fallback": {}}
	if w.is_empty():
		out["plan"] = plan
		return
	if Choices.any(Towns.book(tid)):                           # O12: what he has decided about carrying here; only while the plan is made (it goes again below)
		plan["book"] = Towns.book(tid)
	var idx := []
	var svs := []
	for i in services.size():
		if int(services[i].get("town", 0)) == tid:
			idx.append(i)
			svs.append(services[i])
	var key_of := func(kind: String, si: int) -> String: return "%s:%d" % [kind, int(idx[si]) if si >= 0 and si < idx.size() else -1]
	var at_key := {}
	var at_of := {}
	for h in plots.houses:
		if str(h.get("kind", "")) != "annex":
			at_of[house_id(h)] = h.m
	var eff := way_effort
	var stalls: Array = w.get("stalls", [])
	var fish_stalls := []
	for st in stalls:
		if str(st.good) == "fish" and int(st.service) < idx.size():
			var k: String = key_of.call("stall", int(st.service))
			plan.places.append(k)
			at_key[k] = services[idx[int(st.service)]].at
			fish_stalls.append(k)
	for so in w.get("stores", []):
		if int(so.service) < idx.size():
			var k: String = key_of.call("store", int(so.service))
			plan.places.append(k)
			at_key[k] = services[idx[int(so.service)]].at
			for gk in so.get("gave", {}):
				var kk := int(str(gk).get_slice("/", 1))
				if str(gk).get_slice("/", 0) == "fish" and kk < stalls.size():
					var sk: String = key_of.call("stall", int(stalls[kk].service))
					if at_key.has(sk):
						plan.links.append({"from": k, "to": sk, "eff": eff.call(at_key[k], at_key[sk]), "cart": true, "goods": ["fish"]})
	for k in fish_stalls:                                     # a stall that goes: the nearest other one takes what was on its way
		var best := ""
		var bd := INF
		for o in fish_stalls:
			if o != k and (at_key[o] as Vector2).distance_to(at_key[k]) < bd:
				bd = (at_key[o] as Vector2).distance_to(at_key[k])
				best = o
		if best != "":
			plan.fallback[k] = best
	LiveFish.ready()
	var H := harbour_cfg()
	if land == "island":
		moorings().refresh()
	var taken := {"used": berths_of(tid).used}                  # L3: route and outpost boats have first claim on the berths
	for tr in w.get("trips", []):
		if str(tr.good) != "fish" or not at_of.has(str(tr.id)):
			continue
		if await breathe.call():
			return
		var hid := str(tr.id)
		var rod: Dictionary = w.get("rods", {}).get(hid, {})     # N1: what its men with rods bring is a landing of its own, below
		if not rod.is_empty() and not w.boats.has(hid):
			continue
		var to: String = key_of.call("store" if tr.has("store") else "stall", int(tr.get("store", tr.get("stall", -1))))
		var dv := deliver_key(hid, "fish", tid)                               # RC4: the player's choice of drop-off, if it is still there
		if dv != "" and plan.places.has(dv):
			to = dv
		var park := _live_park(hid, at_of[hid], at_key.get(to, null), tid, eff, taken)   # L3: anchored, a ramp or a berth: the quickest to the drop-off
		var land: Vector2 = park.get("at", at_of[hid])
		var own := []
		for m in w.get("makers", []):
			if str(m.get("id", "")) == hid and str(m.get("good", "")) == "fish":
				for f in int(m.get("n", 1)) - int(rod.get("n", 0)):
					own.append("%s/%d" % [hid, f])
		plan.landings.append({"house": hid, "at": land, "n": int(tr.n) - Angling.part(rod, int(tr.n)), "own": own, "to": to, "park": str(park.get("kind", "anchor")),
			"row": float(park.get("row", 0.0)), "eff": float(park.get("eff", INF)), "hour": LiveFish.landing_hour(hid)})   # T2: boats land 9:00 to 10:30
		plan.landings[-1]["ashore"] = Berthing.ashore(float(plan.landings[-1].hour) + float(plan.landings[-1].row), berth_wait(hid, str(park.get("kind", ""))))   # Y2: that is when the boat arrives; its fish waits until it has berthed
	angling().plan(w, plan.landings, key_of, at_key, at_of, eff, tid)   # N1
	if await breathe.call():
		return
	if not fish_stalls.is_empty():                            # person 2 of each family not fishing shops at its nearest fish stall in reach
		var reach := float(Households.cfg.needs.food.reach)
		for h in plots.houses:
			if str(h.get("kind", "")) == "annex" or int(h.get("town", 0)) != tid or str(h.get("use", "home")) == "fishing":
				continue
			if await breathe.call():
				return
			var hid := house_id(h)
			var best := ""
			var be := INF
			for k in fish_stalls:
				if (at_key[k] as Vector2).distance_to(h.m) > reach * 1.5:
					continue
				var e: float = eff.call(h.m, at_key[k])
				if e < be:
					be = e
					best = k
			var fs: Dictionary = w.get("fish_sum", {})
			var at_door: Dictionary = w.get("door_had", {}).get("fish", {})
			for f in int(h.get("families", 1)):                   # L6: a family the daily sum reaches with fish shops too, by the nearest stall,
				var fk := "%s/%d" % [hid, f]                          # even where the lanes alone are longer than the reach (the piazza is open ground)
				if at_door.has(fk):
					continue                                          # DEMO-NUMBERS1: it had its fish at the fisher's door today (_live_join): the stall's crates are for those the sum sent there
				if best != "" and (be <= reach or fs.has(fk)):
					plan.shoppers.append({"fam": fk, "stall": best, "eff": minf(be, reach), "eff_walk": be, "eff_home": _home_eff(h.m, at_key[best], be), "first": fs.has(fk)})   # (DEMO-EFFORT3: "eff" says how near it counts as, as before; "eff_walk" and "eff_home" are what the walk there and home take)
		var firsts: Array = plan.shoppers.filter(func(x): return bool(x.first))   # L6: those the daily sum would feed fish set out first
		var rest: Array = plan.shoppers.filter(func(x): return not bool(x.first))
		plan.shoppers = firsts + rest
	if NewTime.on:                                            # T5: every food carried live, as crates, by the same rules
		await _live_plan_foods(tid, w, plan, idx, key_of, at_key, at_of, eff, breathe, taken)
		if await breathe.call():
			return
		_live_plan_town(tid, w, plan, idx, key_of, at_key)
	var C: Dictionary = carry_for(tid, svs).get("carry", {})
	plan.carriers = {"mule": int(C.get("mules", 0)), "cart": int(C.get("carts", 0)), "porter": 0 if int(C.get("mules", 0)) + int(C.get("carts", 0)) > 0 else int(LiveFish.cfg.porters)}
	if RealCarry.on and NewTime.on:                          # O11
		await GoodsLive.plan(tid, w, plan, at_of, at_key, key_of, func(a, b): return _way_eff(a, b, eff), func(hid, g): return deliver_key(hid, g, tid), breathe)
	if await breathe.call():
		return
	if RealCarry.on:                                          # RC4: a mule goes only where it is given: a leg is carried by the mules locked to it
		var locks := Carrying.locks(Towns.book(tid))
		for L in plan.landings:                               # the boat leg: a mule locked to the fishing house carries instead of the family
			if str(L.get("park", "")) == "shore":                 # (N1: one fish needs no mule)
				continue
			L["mules"] = int(locks.get(Carrying.key_house(str(L.house).get_slice("#", 0)), 0))
			if int(C.get("carts", 0)) > 0 and str(L.to) != "" and at_key.has(str(L.to)):   # O11: a town cart may fetch a full load where there are no steps
				L["cart"] = _cart_way(L.at, at_key[str(L.to)])
			if await breathe.call():
				return
		var old_links: Array = plan.links                     # RC4: a store house supplies every fish stall in its reach that its card leaves on,
		plan.links = []                                        # not only those the daily sum sent fish to (it may be the player's choice of drop-off)
		for so in w.get("stores", []):
			if int(so.service) >= idx.size():
				continue
			var fk: String = key_of.call("store", int(so.service))
			var so_name := Choices.name_at("store", services[idx[int(so.service)]].at)
			for l in so.get("links", []):
				var ks := int(l.stall)
				if ks >= stalls.size() or not NewTime.goods().has(GoodsLive.key_of(str(stalls[ks].good))) or int(stalls[ks].service) >= idx.size() or \
						not Choices.allows(Towns.book(tid), GoodsLive.key_of(str(stalls[ks].good)), so_name, Choices.name_at("stall", services[idx[int(stalls[ks].service)]].at)):   # K3: from his own table, not from the day's sum: a switch counts at once
					continue
				if await breathe.call():
					return
				var tk: String = key_of.call("stall", int(stalls[ks].service))
				if not at_key.has(fk) or not at_key.has(tk):
					continue
				var e0 := INF
				for ol in old_links:
					if str(ol.from) == fk and str(ol.to) == tk:
						e0 = float(ol.eff)
				if is_inf(e0):
					e0 = _way_eff(at_key[fk], at_key[tk], eff)
				plan.links.append({"from": fk, "to": tk, "eff": e0, "cart": _cart_way(at_key[fk], at_key[tk]), "goods": [GoodsLive.key_of(str(stalls[ks].good))]})
		if NewTime.on and not StockLive.goods().is_empty():   # O11 step 4: stone, timber, clay and all else of the stock
			var stores := []
			plan["yards"] = {}                                     # DEMO-STORE: the stores with no roof (they take only what may lie outside)
			for so in w.get("stores", []):
				if int(so.service) < idx.size():
					stores.append([key_of.call("store", int(so.service)), services[idx[int(so.service)]].at, so.get("way_from", {})])
					if StoreRules.no_roof(str(services[idx[int(so.service)]].kind)):
						plan.yards[stores[-1][0]] = true
			var stall_keys := []
			for st in stalls:
				if bool(st.get("staffed", false)) and int(st.service) < idx.size():
					stall_keys.append([key_of.call("stall", int(st.service)), str(st.good)])
			await StockLive.plan(LiveFish.towns.get(tid, {}), w, plan, Towns.book(tid).stock, at_of, at_key, stores, stall_keys, haul_spot(tid), heap_spot(tid), func(a, b): return _way_eff(a, b, eff),
				func(hid, g): return deliver_key(hid, g, tid), func(n): return Carrying.queue_most(n), breathe)
			if await breathe.call():
				return
			var way_eff := func(a: Vector2, b: Vector2) -> float: return _way_eff(a, b, eff)
			await WorksLive.plan(self, tid, w, plan, stores, way_eff, breathe)   # O11 step 5: potters, bakers, kilns, mills ... have what they need brought to them
			BuildLive.plan(self, tid, w, plan, stores, way_eff)   # step 6: building sites
			if await breathe.call():
				return
			await BoatsLive.plan(self, tid, w, plan, stores, way_eff, breathe)   # step 7: boats and roads
			if await breathe.call():
				return
			for L in plan.landings:
				if await breathe.call():
					return
				if L.has("stock"):
					L["mules"] = int(locks.get(Carrying.key_house(str(L.house).get_slice("#", 0)), 0))
					if int(C.get("carts", 0)) > 0 and at_key.has(str(L.to)):
						L["cart"] = _cart_way(L.at, at_key[str(L.to)])
		if StoreRules.on() and not StockLive.goods().is_empty():
			await _lay_stores(tid, w, plan, idx, key_of, at_key, eff, int(C.get("carts", 0)) > 0, breathe)   # SH1
			if await breathe.call():
				return
		GoodsLive.keepers(w, plan, stalls.filter(func(st): return bool(st.get("staffed", false)) and int(st.service) < idx.size()).map(func(st): return [key_of.call("stall", int(st.service)), st]))   # step 9: who keeps a stall fetches for it too
		if plan.has("book"):
			_lay_choices(tid, plan, at_key)                      # O12
		var given := {}                                        # SH1: store house -> the porters, mules and carts that work only for it: they fetch for it too
		for kd in ["porter", "mule", "cart"]:
			var Lk := Carrying.locks(Towns.book(tid), kd)
			var left_g := live_porters(w) if kd == "porter" else 1 << 30
			for k in (plan.get("stores", {}) if not Lk.is_empty() else {}):
				var ng := mini(left_g, int(Lk.get(Carrying.key_service(at_key[k]), 0)))
				if ng > 0:
					left_g -= ng
					(given.get_or_add(k, {}) as Dictionary)[kd] = ng
		for L in (plan.landings if not given.is_empty() else []):
			if given.has(str(L.get("to", ""))) and not str(L.get("crew", "")) in ["rod", "porters"] and str(L.get("park", "")) != "shore":
				L["given"] = given[str(L.to)]
		for li in plan.links:                                 # the store house leg: mules locked to the store house; otherwise the town's porters
			if await breathe.call():
				return
			var of_ := str(li.of) if li.has("of") else str(li.from)   # (step 6: goods set aside in a store house are carried by its mules too)
			var sv_i := int(of_.get_slice(":", 1)) if of_.begins_with("store:") else -1   # (step 4: the loose heap has no mules of its own)
			li["mules"] = int(locks.get(Carrying.key_service(services[sv_i].at), 0)) if sv_i >= 0 and sv_i < services.size() else 0
			if given.has(of_):
				li["given"] = given[of_]                          # SH1: and its own porters and carts
			if int(C.get("carts", 0)) > 0 and bool(li.get("cart", false)) and at_key.has(str(li.from)) and at_key.has(str(li.to)):
				li["eff_cart"] = _cart_eff(at_key[str(li.from)], at_key[str(li.to)])   # N5b: its own way, without steps, may be longer
		if int(C.get("carts", 0)) > 0:
			for L in plan.landings:
				if await breathe.call():
					return
				if bool(L.get("cart", false)) and at_key.has(str(L.get("to", ""))):
					L["eff_cart"] = _cart_eff(L.at, at_key[str(L.to)])
		var g_p := mini(live_porters(w), Carrying.locked_count(Towns.book(tid), "porter"))   # SH1: who is given to a store house does not roam
		var g_c := Carrying.locked_count(Towns.book(tid), "cart")
		plan.carriers.porter = maxi(0, live_porters(w) - g_p)
		plan.carriers.cart = maxi(0, int(C.get("carts", 0)) - g_c)
		plan["given"] = {"porter": g_p, "cart": g_c}
		plan["kept"] = _live_kept(tid, given, idx)       # IDLE1
		plan.carriers.mule = maxi(0, int(C.get("mules", 0)) - Carrying.locked_count(Towns.book(tid)))   # K3: (it was 0: only fish was carried)
		plan["caps"] = _live_caps(tid, w, idx, key_of)
		await _live_near(tid, plan, stalls.filter(func(st): return bool(st.get("staffed", false)) and int(st.service) < idx.size()).map(func(st): return [key_of.call("stall", int(st.service)), GoodsLive.key_of(str(st.good))]), at_key, eff, int(C.get("carts", 0)) > 0, breathe)
		if await breathe.call():
			return
		var by_eff: Array = range(plan.links.size()).map(func(i): return [float(plan.links[i].eff), i])   # where two are in equal need the shortest way goes first
		by_eff.sort()
		plan.links = by_eff.map(func(e): return plan.links[e[1]])
		await Salting.plan(self, tid, w, plan, at_key, idx, eff, breathe)      # O7
		if plan.has("book"):
			_lay_salting(tid, plan, at_key)
		if await breathe.call():
			return
		var carts := int(C.get("carts", 0)) > 0
		var spots: Dictionary = plan.get("spots", {})             # O6: how far it is from one stop of a round to the next
		var by_hand := {}                                        # HC1: the ends of the ways from the quay on which a hand cart goes: from one of them to the next it goes too
		for li in plan.links:
			if li.has("hand_cart"):
				by_hand[at_key.get(str(li.to), spots.get(str(li.to)))] = true
		await Rounds.plan(plan, _hops_of.get_or_add(tid, {}) as Dictionary, func(k: String) -> Variant: return at_key.get(k, spots.get(k)), func(a: Vector2, b: Vector2) -> float: return _way_eff(a, b, eff),
			func(a: Vector2, b: Vector2) -> float: return _cart_eff(a, b) if (carts or by_hand.has(a) and by_hand.has(b)) and _cart_way(a, b) else INF, breathe, back_effort)   # (DEMO-EFFORT2: and each hop the other way round)
		if await breathe.call():
			return
	plan.erase("book")
	RoughSea.calls_off(plan)                                   # ROUGH1: nobody fishes today
	out["plan"] = plan


# ---------------------------------------------------------------- SH1: what the store houses take in

## The stores of the plan with their space and ranges, and for each maker's (or boat's) goods the store they go to: the nearest that takes them now (StoreRules.choose); the others stay in reserve, and so do the stalls
## that sell the good, for when no store has room (LiveFish._elsewhere).
func _lay_stores(tid: int, w: Dictionary, plan: Dictionary, idx: Array, key_of: Callable, at_key: Dictionary, eff: Callable, carts: bool, breathe: Callable) -> void:
	var b := Towns.book(tid)
	plan["stores"] = {}
	var known := {}                                            # store or stall -> {house: effort}, as the day's sum knows it
	var name_ := {}
	for so in w.get("stores", []):
		if int(so.service) < idx.size():
			var k: String = key_of.call("store", int(so.service))
			var sv: Dictionary = services[idx[int(so.service)]]
			name_[k] = Choices.name_at("store", sv.at)
			plan.stores[k] = StoreRules.in_plan(b, name_[k], str(sv.kind), int(sv.get("level", 1)), sv)
			known[k] = so.get("way_from", {})
	if plan.stores.is_empty():
		return
	var sells := {}                                            # good -> the stalls that sell it: those somebody keeps, and those nobody keeps that the store houses serve (else it would lie at the maker's for good)
	var served := {}
	for li in plan.links:
		if str(li.to).begins_with("stall:"):
			served[str(li.to) + "|" + str(li.goods[0])] = true
	for st in w.get("stalls", []):
		if int(st.service) < idx.size():
			var k: String = key_of.call("stall", int(st.service))
			if at_key.has(k) and (bool(st.get("staffed", false)) or served.has(k + "|" + GoodsLive.key_of(str(st.good)))):
				(sells.get_or_add(GoodsLive.key_of(str(st.good)), []) as Array).append(k)
				name_[k] = Choices.name_at("stall", at_key[k])
				known[k] = st.get("way_from", {})
	var first := {}                                            # the goods whose first crates always find room in a store: what the works use, and what no stall sells
	for li in plan.links:
		if str(li.to).begins_with("in:"):
			for g in li.goods:
				first[str(g)] = true
	for L in plan.landings:
		if plan.stores.has(str(L.get("to", ""))) and not sells.has(str(L.get("good", "fish"))):
			first[str(L.get("good", "fish"))] = true
	for k in plan.stores:
		plan.stores[k]["first"] = first
	var T: Dictionary = LiveFish.towns.get(tid, {})
	var there := StoreRules.tally(T, plan.stores)
	var steered: bool = plan.has("book") and Choices.any(b)
	var ways := func(L: Dictionary, keys: Array) -> Dictionary:   # {place: effort} (a door's way is known to the day's sum; only a boat's is looked for: to the two nearest in a straight line, unless the player has a say in it. All of them cost 60 ms more in a town with four stores)
		var out := {}
		var ask := []
		for k: String in keys:
			var e := float(known[k].get(str(L.house).get_slice("#", 0), INF)) if str(L.get("park", "")) == "house" and not L.has("picked") else INF   # (DEMO-LOGI: not from the trees)
			out[k] = float(L.eff) if k == str(L.to) else e if not is_inf(e) else float(_way_cache.get(_eff_key(L.at, at_key[k]), INF))
			if is_inf(out[k]):
				ask.append([(at_key[k] as Vector2).distance_squared_to(L.at), k])
		ask.sort()
		for i in (ask.size() if steered else mini(ask.size(), 2)):
			out[ask[i][1]] = _way_eff(L.at, at_key[ask[i][1]], eff)
		return out
	for L in plan.landings:
		var to := str(L.get("to", ""))
		if not plan.stores.has(to) or bool(L.get("there", false)) or str(L.get("crew", "")) == "porters":
			continue
		if await breathe.call():
			return
		var good := str(L.get("good", "fish"))
		var me := "land:" + str(L.house)
		var all := []
		var e_to: Dictionary = ways.call(L, plan.stores.keys())
		for k in plan.stores:
			all.append([name_[k], e_to[k], k])
		all.sort_custom(func(x, y): return [x[1], x[2]] < [y[1], y[2]])
		if plan.has("book"):
			all = Choices.targets(b, good, me, all)
		if all.is_empty():
			continue                                             # (_lay_choices says it: barred)
		var order := all.map(func(o): return [o[2], o[1]])
		var stops: bool = L.has("door_most") and LiveFish.held(T, me) + int(L.n) > int(L.door_most)
		var pick: Array = StoreRules.choose(T, plan, there, order, good, stops)
		if pick[0] != to:
			L.to = pick[0]
			L.eff = float(pick[1]) if not is_inf(float(pick[1])) else _way_eff(L.at, at_key[pick[0]], eff)
			if carts and str(L.get("park", "")) != "shore":
				L["cart"] = _cart_way(L.at, at_key[pick[0]])
		StoreRules.comes(plan, str(pick[0]), good)
		L["others"] = order.filter(func(o): return o[0] != pick[0] and not is_inf(o[1]))
		L["far"] = []
		if not L.has("stock"):
			var e_st: Dictionary = ways.call(L, sells.get(good, []).filter(func(k): return not plan.has("book") or Choices.allows(b, good, me, name_[k])))
			for k in e_st:
				if not is_inf(e_st[k]):
					L.far.append([e_st[k], k, INF])
			L.far.sort_custom(func(x, y): return [x[0], x[1]] < [y[0], y[1]])
	for li in plan.links:                                      # from a quay, or from the loose heap: the nearest that has room
		if not plan.stores.has(str(li.to)) or li.has("named") or not (str(li.from).begins_with("quay:") or str(li.from) == StockLive.HEAP):
			continue
		if await breathe.call():
			return
		var from: Vector2 = plan.get("spots", {}).get(str(li.from), plan.get("heap_at", Vector2.ZERO))
		var order := StockLive.by_way(plan.stores.keys().map(func(k): return [k, at_key[k]]), from, func(x, y): return _way_eff(x, y, eff), "", 3)
		if plan.has("book"):
			order = order.filter(func(o): return Choices.allows(b, str(li.goods[0]), CarryNow.by_spot(str(li.from), from), name_[o[0]]))
		if li.has("serve"):                                      # TRADE1: what the trading ship sold: a store house that sends it on to a stall
			order = order.filter(func(o): return (li.serve as Array).has(str(o[0])))
		if order.is_empty():
			continue
		var pick: Array = StoreRules.choose(T, plan, there, order, str(li.goods[0]), true)
		for o in plan.links:
			if o.has("spill") and str(o.from) == str(li.from) and str(o.goods[0]) == str(li.goods[0]):
				o.spill = str(pick[0])
		StoreRules.comes(plan, str(pick[0]), str(li.goods[0]))
		if pick[0] != str(li.to):
			li.to = pick[0]
			li.eff = _way_eff(from, pick[1], eff)
			if str(li.from).begins_with("quay:"):                   # (HC1: how far it is for a cart is another thing too now)
				BoatsLive.cart_ways(self, plan, li, from, pick[1], not li.has("beasts"))
			elif carts and bool(li.get("cart", false)):
				li["cart"] = _cart_way(from, pick[1])


# ---------------------------------------------------------------- O12: the player's choices in the plan

## Every way of the plan hears what he has decided about it: one he has closed goes, and each says who may carry (WhoCarries).
func _lay_choices(tid: int, plan: Dictionary, at_key: Dictionary) -> void:
	var b := Towns.book(tid)
	var spots: Dictionary = plan.get("spots", {})
	var kept := []
	for li in plan.links:
		var f = at_key.get(str(li.from), spots.get(str(li.from)))
		var t = at_key.get(str(li.to), spots.get(str(li.to)))
		if f == null or t == null:
			kept.append(li)
		elif Choices.allows(b, str(li.goods[0]), CarryNow.by_spot(str(li.from), f), CarryNow.by_spot(str(li.to), t)):
			lay_who(tid, plan, li, f, t)
			kept.append(li)
	plan.links = kept
	for L in plan.landings:
		var t = at_key.get(str(L.get("to", "")))
		if t == null:
			continue
		if not Choices.allows(b, str(L.get("good", "fish")), "land:" + str(L.house), CarryNow.by_spot(str(L.to), t)):
			L["barred"] = true
			L.eff = INF
		lay_who(tid, plan, L, L.at, t)


## Who may carry on this one way (a link or a landing of the plan, from a to b). Once he has set anything here, carts come too unless he forbids them, wherever there are no steps.
func lay_who(tid: int, _plan: Dictionary, W: Dictionary, a: Vector2, b: Vector2) -> void:
	var book := Towns.book(tid)
	if not Choices.of(book).has("who") or str(W.get("crew", "")) == "rod":
		return
	var good := str(W.goods[0]) if W.has("goods") else str(W.get("good", "fish"))
	var may := Choices.may(book, good, "%s>%s" % [CarryNow.by_spot(str(W.from), a) if W.has("from") else "land:" + str(W.house), CarryNow.by_spot(str(W.to), b)])
	if may.is_empty():
		return
	W["may"] = may.duplicate()
	W["cart"] = int(may.get("cart", 0)) >= 0 and town_has_carts(tid) and _cart_way(a, b)


## The same for the salting houses' own carrying (O7): late in the day from the stalls and boats, in the morning to the store house.
func _lay_salting(tid: int, plan: Dictionary, at_key: Dictionary) -> void:
	var book := Towns.book(tid)
	if not Choices.of(book).has("who") or not plan.has("salting"):
		return
	var may := {}
	var land := {}
	for L in plan.landings:
		land["land:" + str(L.house)] = L.at
	for H in plan.salting.houses:
		var sat: Vector2 = services[int(str(H.key).get_slice(":", 1))].at
		var me := CarryNow.by_spot(str(H.key), sat)
		for k in H.ways:
			var from := CarryNow.by_spot(str(k), at_key.get(k, land.get(k)))
			var m := Choices.may(book, "fish", "%s>%s" % [from, me])
			if not m.is_empty() and not may.has(str(k)):
				may[str(k)] = m.duplicate()
		if str(H.store) != "":
			var m := Choices.may(book, "salted_fish", "%s>%s" % [me, CarryNow.by_spot(str(H.store), at_key.get(str(H.store)))])
			if not m.is_empty():
				may[str(H.key)] = m.duplicate()
	if not may.is_empty():
		plan.salting["may"] = may


## Does this building or house still stand? (names of Choices)
func _stands(place: String) -> bool:
	var kind := place.get_slice(":", 0)
	var rest := place.substr(kind.length() + 1).get_slice("#", 0)
	if kind in ["store", "stall", "salt"]:
		return services.any(func(s): return Choices.name_at(kind, s.at) == place)
	if kind == "land" and not rest.begins_with("works:") and not rest.begins_with("boat:"):
		return plots.houses.any(func(h): return str(h.get("kind", "")) != "annex" and house_id(h) == rest)
	if kind in ["site", "aside"]:
		return BuildLive.orders.has("site:" + place.get_slice("#", 1) if kind == "aside" else place)
	return true


var _hops_of := {}                                            # O6: town -> which of its places are near each other (Rounds.plan)


## O11 (29 Dec 2026): a maker's goods, or a catch, go to a store house. The stalls that sell them and are nearer than it (`near` of a landing, the nearest first) get what they need on the way: nobody
## walks past a stall in need, and nobody has to bring it back there (LiveFish._to_the_near). Not where the player has said where to (Deliver to). stall_keys: [[key, good], ...] of the stalls with somebody at them.
func _live_near(tid: int, plan: Dictionary, stall_keys: Array, at_key: Dictionary, eff: Callable, carts: bool, breathe: Callable) -> void:
	plan["sellers"] = {}
	for s in stall_keys:
		(plan.sellers.get_or_add(s[1], []) as Array).append(s[0])
	if not bool(GoodsLive.cfg().get("near_first", true)):
		return
	for L in plan.landings:
		var good := str(L.get("good", "fish"))
		if not str(L.get("to", "")).begins_with("store:") or L.has("stock") or bool(L.get("there", false)) or not plan.sellers.has(good) or is_inf(float(L.eff)) or deliver_key(str(L.house).get_slice("#", 0), good, tid) != "":
			continue
		var out := []
		for k in plan.sellers[good]:
			if await breathe.call():
				return
			var name_ := CarryNow.by_spot(str(k), at_key.get(k))
			if at_key.has(k) and (at_key[k] as Vector2).distance_to(L.at) < float(L.eff) and (not plan.has("book") or Choices.allows(plan.book, good, "land:" + str(L.house), name_)):   # (O12: not where he has said no)
				var e := _way_eff(L.at, at_key[k], eff)
				if e < float(L.eff):
					out.append([e, k, (_cart_eff(L.at, at_key[k]) if _cart_way(L.at, at_key[k]) else INF) if carts else INF,
						Choices.may(plan.book, good, "land:%s>%s" % [str(L.house), name_]) if plan.has("book") else {}])
		if not out.is_empty():
			out.sort_custom(func(x, y): return [x[0], x[1]] < [y[0], y[1]])
			L["near"] = out


var _angling: Angling


## N1: the families without a boat, who fish from the shore.
func angling() -> Angling:
	if _angling == null:
		_angling = Angling.new(self)
	return _angling


## TUNA1: so many more tuna the tartanas of a house land today than the day's sum `w` says. The plan of a day is made at dawn, when the day before has not been written down yet (_day_told_all): then it is for the
## week that begins.
func tuna_more(w: Dictionary, hid: String) -> int:
	return TunaRun.more(w, hid, Records.today + (1 if _day_parts.any(func(p: Callable) -> bool: return p.get_method() == &"_day_told_all") else 0))


## The effort of the way between two spots, found once and kept while the lanes stay the same.
func _way_eff(a: Vector2, b: Vector2, eff: Callable) -> float:
	var k := _eff_key(a, b)
	if not _way_cache.has(k):
		_way_cache[k] = eff.call(a, b)
	return float(_way_cache[k])


static func _eff_key(a: Vector2, b: Vector2) -> String:
	return "%d,%d>%d,%d" % [int(a.x), int(a.y), int(b.x), int(b.y)]


## N5b: how hard a cart's own way is.
func _cart_eff(a: Vector2, b: Vector2) -> float:
	var k := "c%d,%d>%d,%d" % [int(a.x), int(a.y), int(b.x), int(b.y)]
	if not _way_cache.has(k):
		_way_cache[k] = cart_effort(a, b)
	return float(_way_cache[k])


## T5: the foods other than fish join the live plan: where each is made (its maker's house) and the hour it is ready,
## its stalls and the store houses that send to them; and each family's choices: the nearest stall of every food in
## reach. The way between two spots is worked out once per town and kept while the lanes stay the same.
func _live_plan_foods(tid: int, w: Dictionary, plan: Dictionary, idx: Array, key_of: Callable, at_key: Dictionary, at_of: Dictionary, eff: Callable, breathe: Callable, taken := {}) -> void:
	walk_facts()                                              # (F1: forgets the ways found on another map)
	var way := func(a: Vector2, b: Vector2) -> float: return _way_eff(a, b, eff)
	var foods: Array = NewTime.foods()
	var stalls: Array = w.get("stalls", [])
	var by_good := {}
	var far_of := {}                                          # stall -> {house: how far}: the day's sum knows it (O11: so the nearest two are the nearest on foot, not in a straight line)
	for st in stalls:
		var g := str(st.good)
		if g == "fish" or not (foods.has(g) or GoodsLive.has(GoodsLive.key_of(g))) or int(st.service) >= idx.size():
			continue
		var k: String = key_of.call("stall", int(st.service))
		if not plan.places.has(k):
			plan.places.append(k)
		at_key[k] = services[idx[int(st.service)]].at
		if not foods.has(g):                                     # O11: (GoodsLive.plan: who buys there)
			continue
		if not by_good.has(g):
			by_good[g] = []
		if not (by_good[g] as Array).has(k):
			by_good[g].append(k)
			far_of[k] = st.get("way_from", {})
	for so in w.get("stores", []):
		if int(so.service) >= idx.size():
			continue
		var k: String = key_of.call("store", int(so.service))
		if not plan.places.has(k):
			plan.places.append(k)
		at_key[k] = services[idx[int(so.service)]].at
		for gk in so.get("gave", {}):
			var g := str(gk).get_slice("/", 0)
			var kk := int(str(gk).get_slice("/", 1))
			if g == "fish" or not foods.has(g) or kk >= stalls.size():
				continue
			var sk: String = key_of.call("stall", int(stalls[kk].service))
			var have = null
			for li in plan.links:
				if str(li.from) == k and str(li.to) == sk:
					have = li
			if not at_key.has(sk):
				continue
			if have == null:
				plan.links.append({"from": k, "to": sk, "eff": way.call(at_key[k], at_key[sk]), "cart": true, "goods": [g]})
			elif not (have.get("goods", ["fish"]) as Array).has(g):
				have["goods"] = (have.get("goods", ["fish"]) as Array) + [g]
	var use_of := {}
	var at_fams := {}
	var picked := {}                                          # DEMO-LOGI: "<house>#<good>" -> its picker of today (gatherers), for the goods that go straight from the trees
	for gt in gatherers(tid):
		if gt.has("ready"):
			picked[str(gt.id) + "#" + str(gt.good)] = gt
	for h in plots.houses:
		if str(h.get("kind", "")) != "annex":
			use_of[house_id(h)] = str(h.get("use", "home"))
			at_fams[house_id(h)] = int(h.get("families", 1))
	for tr in w.get("trips", []):
		var g := str(tr.good)
		if g == "fish" or not foods.has(g) or not at_of.has(str(tr.id)):
			continue
		var hid := str(tr.id)
		if tr.has("home"):                                       # VEG1: a garden with no stall or store house in reach: its family eats of it
			plan.landings.append({"house": hid + "#" + g, "at": at_of[hid], "n": 0, "own": [hid + "/0"], "to": "", "good": g, "park": "house", "row": 0.0, "eff": INF, "hour": LiveFish.ready_hour(hid, g),
				"ashore": Berthing.ashore(LiveFish.ready_hour(hid, g), berth_wait(hid, "house")), "garden": true})
			continue
		var to: String = key_of.call("store" if tr.has("store") else "stall", int(tr.get("store", tr.get("stall", -1))))
		if not at_key.has(to):
			continue
		var dv := deliver_key(hid, g, tid)                            # K3: the player's choice of drop-off, as for fish
		if dv != "" and plan.places.has(dv):
			to = dv
		if await breathe.call():
			return
		var own := []                                            # K3: the makers' own families eat of it first, at home, as the fishers do
		for mk in w.get("makers", []):
			if str(mk.get("id", "")) == hid and str(mk.get("good", "")) == g:
				for f in int(mk.get("n", 1)):
					own.append("%s/%d" % [hid, f + (int(at_fams.get(hid, 0)) - int(mk.n) if g == "tuna" else 0)])   # (tuna: the upper families, the tartana's crew)
		var L := {"house": hid + "#" + g, "at": at_of[hid], "n": int(tr.n), "own": own, "to": to, "good": g,
			"park": "house", "row": 0.0, "eff": INF, "hour": LiveFish.ready_hour(hid, g)}
		if g == Gardens.good():
			L["garden"] = true
		if picked.has(hid + "#" + g):                             # DEMO-LOGI (Adam: "carry from point of harvest to point of delivery"): it lies at the trees when the picking is done, and goes on from there
			L.at = picked[hid + "#" + g].spot
			L.hour = float(picked[hid + "#" + g].ready)
			L["picked"] = true
		var boat := {}                                           # K3: what a boat brings starts at the boat. Tuna comes with the fish of its house, in the same hour
		for F in plan.landings:
			if str(F.house) == hid and g == "tuna":
				boat = F
		if not boat.is_empty():
			L.n = maxi(0, int(L.n) + tuna_more(w, hid))                # TUNA1
			for k in ["at", "park", "row", "hour", "ashore"]:
				L[k] = boat[k]
			L.eff = way.call(L.at, at_key[to])
		elif str(use_of.get(hid, "")) == "anchovy":
			var park := _live_park(hid, at_of[hid], at_key[to], tid, eff, taken)
			L.at = park.get("at", at_of[hid])
			L.park = str(park.get("kind", "anchor"))
			L.row = float(park.get("row", 0.0))
			L.eff = float(park.get("eff", INF))
		else:
			L.eff = way.call(L.at, at_key[to])
		if not L.has("ashore"):
			L["ashore"] = Berthing.ashore(float(L.hour) + float(L.row), berth_wait(hid, str(L.park)))   # Y2: anchovies come by boat too; what has no boat waits for nothing
		plan.landings.append(L)
	# each family's choices: its fish stall (already there) and the nearest stall of every other food in reach
	var reach := float(Households.cfg.needs.food.reach)
	var asks := {}                                            # FOOD1: how many kinds of food each family asks for
	for fam in fams_by.get(tid, []):
		asks["%s/%d" % [fam.house, fam.floor]] = 3 if fam.needs.has("food3") else 2 if fam.needs.has("food2") else 1
	var by_fam := {}
	for S in plan.shoppers:
		by_fam[str(S.fam)] = S
		S["options"] = [{"stall": str(S.stall), "eff": float(S.eff), "eff_walk": float(S.get("eff_walk", S.eff)), "eff_home": float(S.get("eff_home", S.eff)), "good": "fish"}]
	for h in plots.houses:
		if str(h.get("kind", "")) == "annex" or int(h.get("town", 0)) != tid:
			continue
		if await breathe.call():
			return
		var hid := house_id(h)
		var opts := []
		for g in by_good:
			var best := ""
			var be := INF
			var near: Array = (by_good[g] as Array).filter(func(k): return (at_key[k] as Vector2).distance_to(h.m) <= reach * 3.0)
			near.sort_custom(func(a, b): return [float(far_of[a].get(hid, INF)), (at_key[a] as Vector2).distance_squared_to(h.m)] < [float(far_of[b].get(hid, INF)), (at_key[b] as Vector2).distance_squared_to(h.m)])
			for k in near.slice(0, int(NewTime.cfg.get("ways_tried", 2))):   # T5: the ways to the nearest two stalls only
				var e: float = way.call(h.m, at_key[k])
				if e < be:
					be = e
					best = k
			var summed := false                                  # T5: as for fish, a family the daily sum fed this food may walk further
			for f0 in int(h.get("families", 1)):
				summed = summed or (w.get("sum_had", {}).get(g, {}) as Dictionary).has("%s/%d" % [hid, f0])
			if best != "" and (be <= reach or summed):
				opts.append({"stall": best, "eff": minf(be, reach), "eff_walk": be, "eff_home": _home_eff(h.m, at_key[best], be), "good": g})
		if opts.is_empty():
			continue
		for f in int(h.get("families", 1)):
			var fk := "%s/%d" % [hid, f]
			if by_fam.has(fk):
				(by_fam[fk].options as Array).append_array(opts)
			elif str(h.get("use", "home")) != "fishing" or OwnFood.on and int(asks.get(fk, 1)) > 1:   # (FOOD1: and a fisher family that wants more than fish)
				var o0: Dictionary = opts[0]
				plan.shoppers.append({"fam": fk, "stall": str(o0.stall), "eff": float(o0.eff), "eff_walk": float(o0.eff_walk), "eff_home": float(o0.eff_home), "first": true, "options": opts.duplicate()})
	if NewTime.all_live():                                    # K3: only who has a food the sum still gives (one nobody carries here: no stall for it) waits until noon for the others
		var live := {}
		for L in plan.landings:
			live[str(L.get("good", "fish"))] = true
		live.merge(LiveFish.there(LiveFish.towns.get(tid, {"places": {}, "loads": []})))   # O8: what lies there from earlier days
		for S in plan.shoppers:
			S["first"] = not w.get("sum_had", {}).keys().any(func(g): return not live.has(str(g)) and str(Trades.cfg.goods[g].get("need", "")) == "food" and (w.sum_had[g] as Dictionary).has(S.fam))
	OwnFood.plan(plan, asks)


## K3 (26 Dec 2026): how many people of a town carry from its store houses: everybody without a trade of their own (the same porters the day's sum
## counts), never fewer than live_fish.json porters.
func live_porters(w: Dictionary) -> int:
	return maxi(int(LiveFish.cfg.porters), int((w.get("carry", {}) as Dictionary).get("porters", 0)))


## K3: the foods that no house of the town brings today: what a boat route landed (it waits at the dock and the town's porters take it to the store house or
## stall the route names, else as the maker's own), and salted fish out of the town's stock (which lies in its first store house already).
func _live_plan_town(tid: int, w: Dictionary, plan: Dictionary, idx: Array, key_of: Callable, at_key: Dictionary) -> void:
	if not RealCarry.on:
		return
	var foods: Array = NewTime.goods()                        # (O11: and the goods sold besides)
	var stalls: Array = w.get("stalls", [])
	var store := ""                                            # the town's first store house: where its stock lies
	for so in w.get("stores", []):
		if store == "" and int(so.service) < idx.size():
			store = key_of.call("store", int(so.service))
	var b := Towns.book(tid)
	var came := []                                             # [good, n, to]
	for g in b.get("brought", {}) if not bool(BoatsLive.cfg().get("on", false)) or StockLive.goods().is_empty() else {}:   # (O11 step 7: it lies on the quay already)
		if not foods.has(str(g)) or int(b.brought[g]) <= 0:
			continue
		var to := ""
		for st in stalls:
			if GoodsLive.key_of(str(st.good)) == str(g) and int(st.service) < idx.size() and (to == "" or bool(st.get("staffed", false))):
				to = key_of.call("stall", int(st.service))
		if to != "":
			came.append([str(g), int(b.brought[g]), to])
	for sk in b.get("brought_store", {}):
		for so in w.get("stores", []):
			if str(so.get("key", "")) == str(sk) and int(so.service) < idx.size():
				for g in b.brought_store[sk]:
					if foods.has(str(g)) and int(b.brought_store[sk][g]) > 0:
						came.append([str(g), int(b.brought_store[sk][g]), key_of.call("store", int(so.service))])
	var quay := haul_spot(tid)
	var there := {}                                            # N34: good -> the hour its boat has been there
	for r in Routes.list:
		if int(r.to) == tid and not Routes.is_land(r) and bool(r.get("sails", true)) and r.has("go"):
			there[str(r.good)] = maxf(float(there.get(str(r.good), 0.0)), Coin.hour(minf(float(r.go.ashore) + float(r.go.late), float(Coin.cfg.day.night_from))))
	for c in came:
		if not at_key.has(c[2]):
			continue
		var p := track_way(quay, at_key[c[2]])
		plan.landings.append({"house": "boat:%s>%s#%s" % [str(tid), str(c[2]), str(c[0])], "at": quay, "n": int(c[1]), "own": [], "to": str(c[2]), "good": str(c[0]), "park": "quay",
			"row": 0.0, "eff": Track.effort_of(p, feet().heights(p)), "hour": maxf(float(there.get(c[0], 0.0)), float(Coin.cfg.day.dawn_hour) + 0.5), "crew": "porters"})
	for st in stalls if not StockLive.has("salted_fish") else []:   # (O11 step 4: its crates lie in the store house already)
		var g := str(st.good)
		var n := int(st.get("from_stock", 0)) - mini(int(st.get("from_stock", 0)), int(st.stock) - int(st.get("sold", 0)))   # O9: only what goes beyond the crates that lie there already (as Trades counts it off the stock)
		if g == "salted_fish" and foods.has(g) and n > 0 and int(st.service) < idx.size() and store != "":
			plan.landings.append({"house": "stock:%d#%s" % [tid, g], "at": at_key[store], "n": n, "own": [], "to": store, "good": g, "park": "store",
				"row": 0.0, "eff": 0.0, "hour": LiveFish.ready_hour(store, g), "there": true})


## K3: A1's caps for the live goods: what each market may sell of a good in a day: {"stall key|good": {"market", "good", "most"}} (only the stalls that have one).
func _live_caps(tid: int, w: Dictionary, idx: Array, key_of: Callable) -> Dictionary:
	var out := {}
	if not Towns.on:
		return out
	var b := Towns.book(tid)
	var main: Dictionary = Market.of(b)
	var at_all: Dictionary = Market.at_all(b)
	for st in w.get("stalls", []):
		var m := str(st.get("market", ""))
		var c: Dictionary = main if m == "" else (at_all.get(m, {}) as Dictionary)
		var g := GoodsLive.key_of(str(st.good))
		if c.has(st.good) and NewTime.goods().has(g) and int(st.service) < idx.size():
			out["%s|%s" % [key_of.call("stall", int(st.service)), g]] = {"market": m, "good": g, "most": int(c[st.good])}
	return out


## L5 (v1.226): with live fish, the fish marks are the fish there at this moment: where each boat landed, each store
## house and each stall; the day's sum's words stay on the cards.
## K3 (26 Dec 2026): the same for every live food, and its arrows come from the carriers' own rules (LiveFish.flows), not from the day's sum: before, a
## changed "Deliver to" sent the fish to the new place and left the arrows where they were.
func _live_marks(F: Dictionary, tid: int, key := "fish") -> void:
	var T: Dictionary = LiveFish.towns[tid]
	var land_of := {}
	for L in T.plan.get("landings", []):
		if str(L.get("good", "fish")) == key:
			land_of["land:" + str(L.house)] = L
	F.stalls = []
	F.stores = []
	var stalls := {}                                          # spot -> crates: O11 step 8: one number a spot, whatever the piles there are for (a store house's own and what is put by in it; on the quay)
	var heaps := {}
	for i in services.size():                                 # (the town's store houses and the stalls that sell it have their mark when they are empty too)
		for kind in ["store", "stall"]:
			if (T.plan.get("places", []) as Array).has("%s:%d" % [kind, i]) and (kind == "store" or _stall_takes(str(services[i].kind), key)):
				(heaps if kind == "store" else stalls)[services[i].at] = 0
	for k in T.places:
		var n := LiveFish.held_food(T, str(k), key)
		if n <= 0:
			continue
		var at = land_of[k].at if land_of.has(k) else live_spot(str(k), T)
		if at == null and str(k).begins_with("land:"):          # (a maker who brings nothing today: what is left lies at his house all the same)
			at = live_spot("home:%s/0" % str(k).substr(5).get_slice("#", 0), T)
		if at != null:
			var of: Dictionary = stalls if str(k).begins_with("stall:") else heaps
			of[at] = int(of.get(at, 0)) + n
	for at in stalls:
		F.stalls.append({"at": at, "stock": stalls[at], "sold": 0})
	for at in heaps:
		F.stores.append({"at": at, "n": heaps[at]})
	for w in CarryNow.waits_of(tid):                         # what has lain there for long because nobody is free to fetch it: red
		if str(w.good) != key or not str(w.why) in CarryNow.NOBODY + ["no_way"] or (not str(w.why) in ["no_way", "barred"] and float(w.since) < float(RealCarry.cfg.waits.red_after_h)):
			continue
		var at = land_of[w.at].at if land_of.has(w.at) else live_spot(str(w.at), T)
		if at != null:
			F.idle.append({"at": at, "reason": "no_way" if str(w.why) == "no_way" else "no_carrier", "n": 0, "soft": false, "say": str(RealCarry.cfg.waits.words[w.why]) % int(w.n)})
	var keep: Array = F.hauls.filter(func(h): return str(h.get("kind", "")) == "gather")   # (from the trees and rocks to the house: who picks is acted out)
	for f in LiveFish.flows(tid):
		if str(f.good) != key:
			continue
		var a = live_spot(str(f.from), T)
		var b = live_spot(str(f.to), T)
		if a == null or b == null:
			continue
		var h := {"path": track_way(a, b), "n": int(f.n), "now": int(f.now), "kind": str(f.to).get_slice(":", 0), "key": "%s>%s" % [CarryNow.by_spot(str(f.from), a), CarryNow.by_spot(str(f.to), b)]}
		var by_cart := int(f.get("cart", 0)) + int(f.get("cart_now", 0)) > 0   # O11 step 8: what goes by cart goes the cart's own way (N5b), without steps
		var way: PackedVector2Array = cart_way(a, b) if by_cart else h.path
		var L = land_of.get(str(f.from), null)
		if L != null:                                          # X4: what a boat brings sets out from the boat, not from the fisherman's house
			var hid := str(L.house).get_slice("#", 0)
			var hm = live_spot("home:" + hid + "/0", T)
			h["id"] = hid
			if hm == null:                                       # (a boat route's load: from the quay)
				h["home"] = a
			elif Track.from_boat(track_way(hm, b), a):
				h["home"] = hm
		if by_cart and way != h.path:                          # a line of its own, unless nobody else goes there
			var c := h.duplicate()
			c.merge({"path": way, "n": int(f.get("cart", 0)), "now": int(f.get("cart_now", 0)), "key": str(h.key) + "#cart"}, true)
			c.n = maxi(int(c.n), int(c.now))
			keep.append(c)
			h.n = int(h.n) - int(f.get("cart", 0))
			h.now = int(h.now) - int(f.get("cart_now", 0))
			h.n = maxi(int(h.n), int(h.now))
			if int(h.n) <= 0:
				continue
		elif by_cart:
			h["cart"] = true                                      # (one way for all of them)
		keep.append(h)
	for h in lands_soon(tid, key):                            # O11 step 8: and from the quay, what the boats on their way will land
		if not keep.any(func(o): return str(o.get("key", "")).trim_suffix("#cart") == h.key):
			keep.append(h)
	var set_: Dictionary = Choices.of(Towns.book(tid)).get("who", {}).get(key, {})
	if not set_.is_empty():                                   # O12: a way where he has forbidden somebody keeps its arrow, also when nothing goes there today: or he could not put it back
		var ways: Dictionary = CarryChoices.ways(self, tid).get(key, {})
		for k in set_:
			if ways.has(k) and (set_[k] as Dictionary).values().has(-1) and not keep.any(func(o): return Choices.way_key(str(o.get("key", ""))) == k):
				keep.append({"path": track_way(ways[k].a, ways[k].b), "n": 1, "now": 0, "still": true, "kind": str(k).get_slice(">", 1).get_slice(":", 0), "key": k})
	var one: String = deliver_view.only_now() if deliver_view != null else ""
	if one != "":                                             # O12: the way he has just chosen shows at once, also when nothing has gone it yet
		var me := "land:" + one + ("" if key == "fish" else "#" + key)
		if not keep.any(func(o): return str(o.get("key", "")).get_slice(">", 0) == me):
			for L in LiveFish.towns.get(tid, {}).get("plan", {}).get("landings", []):
				var to = live_spot(str(L.get("to", "")), T) if str(L.house) == me.trim_prefix("land:") else null
				if to != null:
					keep.append({"path": track_way(L.at, to), "n": 1, "now": 0, "still": true, "kind": str(L.to).get_slice(":", 0), "key": "%s>%s" % [me, CarryNow.by_spot(str(L.to), to)]})
	F.hauls = keep
	F.idle = F.idle.filter(func(q): return str(q.reason) != "nothing_to_sell" or not q.has("at") or not F.hauls.any(func(h): return (h.path[-1] as Vector2).distance_to(q.at) < 1.0))   # (the day's sum gave this stall nothing, but the carriers do bring it some: no red mark)


## TRADE1: what the trading ship would sell this town if it came now: {good: units} (TradePost.basket).
func ship_brings(tid: int) -> Dictionary:
	if not TradePost.of(Towns.book(tid)).has("ship"):          # SHIP1: a post that has just been built
		size_ship(tid)
	return TradePost.basket(TradePost.of(Towns.book(tid)), int(Towns.book(tid).purse), BoatsLive.not_needed(tid, trade_by.get(tid, {})))


## O11 step 8: what boats will land here by tomorrow's end and nobody carries yet: a line from the quay to each place the plan has for it, n = what the boat has aboard, else what it
## brought the last time (the trading ship: ship_brings).
func lands_soon(tid: int, key: String) -> Array:
	var T: Dictionary = LiveFish.towns.get(tid, {})
	var P: Dictionary = T.get("plan", {})
	var n := 0
	for r in Routes.list:
		if int(r.to) != tid or Routes.is_land(r) or (str(r.good) if Routes.stored(str(r.good)) else GoodsLive.key_of(str(r.good))) != key:
			continue
		var gone := int(r.get("days", 0))
		if int(r.get("aboard", 0)) > 0:
			n += int(r.aboard)
		elif bool(r.get("sails", true)) and Routes.every(r) - gone <= 1:
			n += int(r.get("last", 0))
	if P.has("ship") and int(P.ship.day) <= int(T.day) + 1:
		n += int(ship_brings(tid).get(GoodsLive.sum_name(key) if not Routes.stored(key) else key, 0))
	if n <= 0:
		return []
	var ways: Array = P.get("links", []).filter(func(li): return BoatsLive.is_landed(str(li.from)) and (li.get("goods", []) as Array).has(key) and not is_inf(float(li.eff)))
	var out := []
	for li in ways:
		var a = live_spot(str(li.from), T)
		var b = live_spot(str(li.to), T)
		if a != null and b != null:
			out.append({"path": track_way(a, b), "n": maxi(1, roundi(float(n) / ways.size())), "now": 0, "soon": true, "kind": str(li.to).get_slice(":", 0), "home": a,
				"key": "%s>%s" % [CarryNow.by_spot(str(li.from), a), CarryNow.by_spot(str(li.to), b)]})
	return out


## K3: where a place of the live rules stands ("store:12", "stall:7", "land:<house>", "home:<family>"), or null.
func live_spot(key: String, T: Dictionary):
	if key == StockLive.HEAP:
		return T.get("plan", {}).get("heap_at")
	if key.get_slice(":", 0) in StockLive.OWN:
		return StockLive.own_spot(key, T)
	var kind := key.get_slice(":", 0)
	var rest := key.substr(kind.length() + 1)
	match kind:
		"store", "stall", "salt":
			var i := int(rest)
			return services[i].at if i >= 0 and i < services.size() else null
		"land":
			for L in T.get("plan", {}).get("landings", []):
				if str(L.house) == rest:
					return L.at
		"home":
			var hid := rest.get_slice("/", 0)
			for h in plots.houses:
				if str(h.get("kind", "")) != "annex" and house_id(h) == hid:
					return h.m
	return null


## K3: the player has just changed where a town's goods go (Deliver to, a store house's stalls, a mule's lock): the carriers' plan is made again now, not at
## the rules' next step (in a pause there is none), so that the arrows on the map tell the truth at once.
func live_replan(tid: int) -> void:
	_live_sig = ""                                             # (and once more when the day's sum has been made again, if the change was one for the sum too)
	if not LiveFish.on() or not LiveFish.towns.has(tid):
		return
	LiveFish.set_plan(LiveFish.towns[tid], live_plan(tid))
	if track_view != null:
		track_view.look_now()


## v1.281: the families of a town that pick their good where it grows today: [{"home", "spot", "good", "n", "id"}],
## from what the day's sum made (Gather has the rules).
func gatherers(tid: int) -> Array:
	var out := []
	if land != "island":
		return out
	var work: Dictionary = trade_by.get(tid, {})
	var res := Terraces.grounds()
	for m in work.get("makers", []):
		var g := str(m.get("good", ""))
		if not Gather.has(g) or not m.has("at") or RoughSea.home_today() and g in RoughSea.cfg.stay_home:   # (ROUGH1)
			continue
		var sp = Gather.spot(m.at, g, res)
		if sp == null:
			continue
		var total := int(m.get("made", 0))
		for tr in work.get("trips", []):
			if str(tr.id) == str(m.id) and str(tr.good) == g:
				total = maxi(total, int(tr.n))
		if total > 0:
			out.append({"home": m.at, "spot": sp, "good": g, "n": total, "id": str(m.id)})
			if Terraces.some:                                      # K7: round the walls of the player's terraces
				out[-1]["way"] = track_way(m.at, sp)
			if Gather.straight(g) and LiveFish.on():                # DEMO-LOGI: done picking at this hour; the goods lie at the trees from then on (_live_plan_foods). By the straight
				out[-1]["ready"] = Gather.done_hour(g, (m.at as Vector2).distance_to(sp), PlotField.height(sp.x, sp.y) - PlotField.height(m.at.x, m.at.y))   # (DEMO-EFFORT3: and how much higher it is) distance, so that the plan and the picker always agree (Movers.day fits his walk to it)
	return out


## K3: while the game is paused and the map shows foods: something was built, taken away or switched, and the day's sum has been made again since: the
## carriers' plan follows at once (with the game going on, live_tick sees to it).
func live_look() -> void:
	if LiveFish.on() and GameClock.paused() and not _rules_wait() and _live_sig != _live_key():
		if soon():
			_looking = true
		else:
			_live_tick(false)


## Tool stops (29 Dec 2026): that plan too a little in each picture, as while the game goes on (up to 13 s in one picture on Adam's PC, when "all food" was pressed in a pause in a town of 270 families).
var _looking := false


func look_on() -> void:
	if not _looking or _rules_wait():
		return
	if GameClock.paused() and _live_sig != _live_key() and _live_plans_ahead(true):
		return
	_looking = false
	if GameClock.paused():                                    # (what is left: the hours of the day by the new plan)
		_live_tick(false)


## K3: number `i` of the placed things is about to be taken away: what the carriers know of it goes to the nearest other of its kind.
func _place_gone(i: int) -> void:
	if not LiveFish.on() or LiveFish.towns.is_empty():
		return
	var kind := str(services[i].kind)
	var store: bool = Trades.cfg.get("stores", {}).has(kind)
	var best := -1
	var bd := INF
	if store or Trades.sells(kind) or kind == "salting_house":
		for k in services.size():
			var o: Dictionary = services[k]
			if k == i or int(o.get("town", 0)) != int(services[i].get("town", 0)) or o.has("site"):
				continue
			if (Trades.cfg.get("stores", {}).has(str(o.kind)) if store else str(o.kind) == kind) and (o.at as Vector2).distance_to(services[i].at) < bd:
				bd = (o.at as Vector2).distance_to(services[i].at)
				best = k
	var other := {}                                           # O11: it was the last of its kind: what lies there goes to the nearest store house or the dockhouse, where there is room for any amount; with none to the nearest stall that sells it
	var near := {}
	for k in services.size() if best < 0 and (store or Trades.sells(kind) or kind == "salting_house") else 0:
		var o: Dictionary = services[k]
		if k == i or int(o.get("town", 0)) != int(services[i].get("town", 0)) or o.has("site"):
			continue
		var d := (o.at as Vector2).distance_to(services[i].at)
		if Trades.cfg.get("stores", {}).has(str(o.kind)):
			if d < float(near.get("*", INF)):
				near["*"] = d
				other["*"] = "store:%d" % k
		elif Trades.sells(str(o.kind)):
			for g in [str(Trades.cfg.stalls[str(o.kind)].good)] + Trades.cfg.stalls[str(o.kind)].get("also", []):
				g = GoodsLive.key_of(str(g))
				if d < float(near.get(g, INF)):
					near[g] = d
					other[g] = "stall:%d" % k
	if other.has("*"):
		other = {"*": other["*"]}
	var went := LiveFish.place_gone(i, best, other)
	for kk in ["store", "stall", "salt"]:                       # O12: and nothing he has decided names it any more
		Choices.gone(Towns.book(int(services[i].get("town", 0))), Choices.name_at(kk, services[i].at))
	StoreRules.gone(Towns.book(int(services[i].get("town", 0))), Choices.name_at("store", services[i].at))   # SH1
	_say_gone(str(Households.cfg.services[kind].name) if Households.cfg.services.has(kind) else kind, went[0], went[1], str(other.get("*", "")) != "")


## What became of the goods that lay in the last store house or stall of its kind: a short message.
func _say_gone(nm: String, moved: Dictionary, lost: Dictionary, stored: bool) -> void:
	var W: Dictionary = RealCarry.cfg.gone
	var said := []
	for e in [[moved, W.moved if stored else W.to_stalls], [lost, W.lost]]:
		var goods: Array = (e[0] as Dictionary).keys()
		if goods.is_empty():
			continue
		goods.sort_custom(func(a, b): return int(e[0][a]) > int(e[0][b]) if e[0][a] != e[0][b] else str(a) < str(b))
		said.append(str(e[1]) % ", ".join(goods.map(func(g): return "%d %s" % [int(e[0][g]), Records.name_of(str(g)).to_lower()])))
	if said.is_empty():
		return
	note = str(W.words) % [nm.left(1).to_upper() + nm.substr(1), " ".join(said)]
	if game_ui != null:
		game_ui.toast(note)


## K3 (26 Dec 2026): is something on this way at this moment? For the arrows (`ln`: a line of Track.marks). A load of the live rules; a picker on the way home (he is acted out); a
## route's boat at sea. `on_the_way` = moving_ends(), asked for once.
func moving_on(ln: Dictionary, on_the_way: Dictionary) -> bool:
	if ln.has("route"):
		return bool(on_the_way.sailing)
	if str(ln.get("kind", "")) == "gather":
		var a: Vector2 = ln.path[0]
		var b: Vector2 = ln.path[-1]
		return (on_the_way.ends as Array).any(func(e): return str(e[2]) == str(ln.get("good", "")) and (e[0] as Vector2).distance_squared_to(a) < 16.0 and (e[1] as Vector2).distance_squared_to(b) < 16.0)
	var live: Dictionary = on_the_way.live
	return live.has("%d|%s|%s" % [int(ln.get("town", 0)), str(ln.get("key", "")), str(ln.get("good", ""))]) or bool(ln.get("cart", false)) and live.has("%d|%s#cart|%s" % [int(ln.get("town", 0)), str(ln.get("key", "")), str(ln.get("good", ""))])


func moving_ends() -> Dictionary:
	var live := {}
	for tid in (LiveFish.towns if LiveFish.on() else {}):
		var T: Dictionary = LiveFish.towns[tid]
		var named := {}
		var nm := func(k: String) -> String:
			if not named.has(k):
				named[k] = CarryNow.by_spot(k, live_spot(k, T)) if k.get_slice(":", 0) in ["store", "stall", "salt"] else k
			return named[k]
		for ld in T.get("loads", []):
			if str(ld.who) != "shopper":
				for b in ld.items:
					live["%d|%s>%s%s|%s" % [int(tid), nm.call(str(ld.from)), nm.call(str(ld.to)), "#cart" if WhoCarries.rolls(str(ld.who)) else "", LiveFish.food_of(b)]] = true
	var ends := []
	var now := Coin.clock
	if movers != null and MoversView.on:
		for t in movers.trips:
			if str(t.get("why", "")) == "gather" and now >= float(t.start) and now <= float(t.end) and int(t.get("n", 0)) > 0 and t.has("good") and bool(Movers.where(t, now).back):
				var p: PackedVector2Array = t.path
				ends.append([p[-1], p[0], str(t.good)])
	return {"live": live, "ends": ends, "sailing": BoatRoutes.state(day_phase(), Trades.cfg.boats.sail) != "moored"}


## v1.281: the goods each picker has now, where the picker is: [{"id", "at", "n"}] (drawn by live_view like the boats' catch).
func gather_now(good: String) -> Array:
	var out := []
	if movers == null or not MoversView.on or not Gather.has(good):
		return out
	var now := Coin.clock
	for t in movers.trips:
		if str(t.get("why", "")) != "gather" or str(t.good) != good or now < float(t.start) or now > float(t.end):
			continue
		var n := Gather.count(t, now, int(t.n), float(t.get("beat", 0.0)))
		if n <= 0:
			continue
		var w := Movers.where(t, now)
		if bool(w.seen):
			out.append({"id": "pick:%s:%s" % [str(t.id), good], "at": w.at, "n": n, "land": true})
	return out


## L2: the live fish's hour of the day: from dawn (the rent day starts at dawn) on, past midnight as 24 and over.
func live_hour() -> float:
	var h := day_hour()
	return h + 24.0 if h < float(Coin.cfg.day.dawn_hour) - 0.001 else h


## L2: every rent day each town starts its live fish day; between, the hours move on; when the lanes or buildings
## change, the plan's ways are found again (loads on the road keep theirs).
func live_tick(new_day: bool, only := -1) -> void:          # (`only`: V3, this town alone)
	if not LiveFish.on():
		return
	var _lf := Time.get_ticks_usec()                          # L6: a named part of the freeze log
	var _fn := FreezeLog.now()
	_live_tick(new_day, only)
	FreezeLog.fine("live fish", _fn)
	FreezeLog.part("live fish", _lf)


## Are plans made before the rules' next step, a little in each picture? (Not in a test, at a button, in the old pace, or while a day ends.)
func plans_ahead() -> bool:
	return spread and _frames_up > 5 and not _tick_whole and not Pace.old and _day_parts.is_empty()


## V3 (25 Dec 2026): a lane or a building has changed, so every town's live fish needs a new plan: one town in each picture, before the rules' next step
## (which would make them all at once). True: one was made just now, so the step waits for the next picture.
var _plans_for := ""
var _plans_left := []
var _plan_waits := 0                     # pictures it has waited in
var live_planned := -1                   # the picture in which the last one was made (MoversView then waits for the next with who walks where)

var _plan_ways := []                     # the ways the next one will ask for that are not found yet
var _plan_looks := 0                     # how often it has been looked which (with the real ways another stall can be the nearest one, and it asks for others)


func _live_plans_ahead(in_a_pause := false) -> bool:
	if not plans_ahead() or not LiveFish.on():
		return false
	var _fk := FreezeLog.now()
	var sig := _live_key()
	FreezeLog.fine("rules: has anything changed", _fk)
	if sig == _live_sig and _plans_for != sig + "/boats":      # O11: nothing built: is there a town whose boats ask for another plan (a new route, goods nobody expected, a founding boat)?
		var due := Towns.ids().filter(func(tid): return LiveFish.towns.has(tid) and BoatsLive.stale(int(tid), LiveFish.towns[tid]))
		if due.is_empty():
			return false
		_plans_for = sig + "/boats"
		_plan_ways = []
		_plan_looks = 0
		_plans_left = due
	elif sig != _live_sig and _plans_for != sig:
		_plans_for = sig
		_plan_ways = []
		_plan_looks = 0
		_plans_left = Towns.ids().filter(func(tid): return LiveFish.towns.has(tid))
	var at := GameClock.due() if not in_a_pause else Coin.clock
	if _plans_left.is_empty() or at < 0.0:
		return false
	if crowded(_plan_waits):
		_plan_waits += 1
		return true
	_plan_waits = 0
	_fk = FreezeLog.now()
	var wait := _harbour_first()
	FreezeLog.fine("rules: is the harbour ready", _fk)
	if wait:
		return true
	Coin.clock = at                                            # (every rule sees the hour of its own step; done() puts the clock back)
	var _fn := FreezeLog.now()
	if LiveFish.towns.has(_plans_left[0]) and _ways_go(_plan_ways):      # the ways the plan will ask for, a few in each picture
		FreezeLog.fine("live fish: ways ahead", _fn)
		return true
	var tid = _plans_left[0]
	if LiveFish.towns.has(tid):                                # DAYEND1: the look at the whole plan a little in each picture too (0.4 s in one picture when a stair opened a way in a town of 270 families)
		if not _plan_in_parts(int(tid), Time.get_ticks_usec() + int(float(Play.cfg.get("spread", {}).get("dawn_ms", 25.0)) * 1000.0), _plan_looks < 4):
			FreezeLog.fine("live fish: which ways", _fn)
			return true
		var made := _dawn_out
		_dawn_out = {}
		_plan_ways = (made.get("look", {}) as Dictionary).get("wanted", [])
		_plan_looks += 1
		if not _plan_ways.is_empty():                             # (once more when they are found)
			FreezeLog.fine("live fish: which ways", _fn)
			return true
		LiveFish.set_plan(LiveFish.towns[tid], made.plan)
		FreezeLog.fine("live fish", _fn)
	_plans_left.pop_front()
	_plan_looks = 0
	if _plans_left.is_empty():
		_live_sig = sig
		_plans_for = ""
	live_planned = Engine.get_process_frames()
	return true


## V3: the live fish's plan asks the harbour master where each boat lies. If a boat, a deck or the ground has changed since he last looked, he does that
## first, a little in each picture (the boats' step of a redraw), and the plan waits for him. (A boat route set up just before a plan was due: 2 s in one go.)
func _harbour_first() -> bool:
	if land != "island" or Pace.old:
		return false
	if not _only_ground():                                    # (nothing left to draw counts as only the ground)
		return true
	if not moorings().changed():
		return false
	_steps.insert(0 if _step_on.is_empty() else 1, [_boats_step, "buildings", "boats"])   # (before the plants; a step in the middle ends first)
	return true


func _live_key() -> String:
	return "%d/%d/%d/%d/%d" % [plots.paths.size(), services.size(), str(plots.paths.map(func(p): return p.pts.size())).hash(), _fish_berths(), Ramps.version]   # (N5b: with the stairs and ramps he placed: carriers and shoppers went on by the old ways until a lane was drawn or the next day's sum came)


## Y2 (26 Dec 2026): where the fishing boats lie, as one number: a boat that gets another berth in the middle of a day lands its fish by that one. Worked out again only when a
## place has changed.
var _fish_berths_for := -1
var _fish_berths_are := 0


func _fish_berths() -> int:
	if land != "island":
		return 0
	var M: Mooring = moorings()
	if _fish_berths_for != M.version:
		_fish_berths_for = M.version
		var all := []
		for k: String in M.spots:
			if k.begins_with("fish:"):
				all.append([k, Berthing.kind(M.spots[k])])
		all.sort()
		_fish_berths_are = hash(all)
	return _fish_berths_are


var _dawn_plans := {}                    # town -> the plan of the day that begins, until it does (in the next picture)
var _dawn_out := {}                      # DAYEND1: the plan that is being made: {"tid", "on": what it was begun on, "plan": once it is ready}; {} = none
var _dawn_pace := Pace.new()


## The end of the old day in a town: what is left of its hours, and what its boats took.
func _dawn_evening(tid: int) -> void:
	if not LiveFish.on():
		return
	var _lr := Time.get_ticks_usec()
	var _fr := FreezeLog.now()
	if not LiveFish.towns.has(tid):
		LiveFish.towns[tid] = LiveFish.blank(Records.today)
	var T: Dictionary = LiveFish.towns[tid]
	_live_hours(tid, T, float(Coin.cfg.day.dawn_hour) + 24.0)
	if NewTime.on:                                            # T5: food taken by boat routes and the trade post leaves the live stores
		var shp := shipped_today(tid)
		for g in shp:
			if NewTime.goods().has(str(g)) and int(shp[g]) > 0 and not StockLive.has(str(g)):   # (O11 step 4: those boats took it from the stock)
				LiveFish.ship_food(T, str(g), int(shp[g]))
	BoatsLive.dawn(T)
	TownBookFacts.evening(tid, T)                             # BOOK1: did a boat bring fish today?
	FreezeLog.fine("dawn: the rest of the day", _fr)
	FreezeLog.part("live fish: the rest of the day", _lr)


## DAYEND1 (28 Dec 2026): the plan of the day that begins, for as long as spread.dawn_ms says in this picture; what is left comes first in the next one. All of it in one go was the longest stop of the day (0.3 to
## 0.4 s in a town of 270 families: most of it ways to places where goods had not gone before). The clock stands meanwhile, and whatever the player does ends it at once (finish_day), so nothing it asks about changes;
## should something have changed all the same it is begun again.
func _dawn_plan(tid: int) -> void:
	if not LiveFish.on() or _dawn_plans.has(tid):
		return
	var _lp := Time.get_ticks_usec()
	var _fn := FreezeLog.now()
	var until := 0
	if spread and _frames_up > 5 and _by_parts():
		until = _lp + int(float(Play.cfg.get("spread", {}).get("dawn_ms", 25.0)) * 1000.0)
	if _plan_in_parts(tid, until):
		_dawn_plans[tid] = _dawn_out.plan
		_dawn_out = {}
	else:
		_day_parts.push_front(_dawn_plan.bind(tid))
	FreezeLog.fine("  live plan", _fn)
	FreezeLog.part("live fish: the day's plan", _lp)


## A town's plan is worked on until `until` (0: to its end). True: it is ready, _dawn_out.plan.
## `look`: it is only looked at which ways it asks for that nobody has found yet (_dawn_out.look.wanted); if there are none, it is the plan itself.
func _plan_in_parts(tid: int, until: int, look := false) -> bool:
	if not _dawn_out.is_empty() and int(_dawn_out.tid) == tid and _dawn_out.has("look") == look and _dawn_out.on == _dawn_on():
		_dawn_pace.share(until)
	else:
		var again := int(_dawn_out.get("again", 0)) + 1 if int(_dawn_out.get("tid", -1)) == tid else 0
		if again > 3:                                             # (something goes on changing: all of it now)
			until = 0
		_dawn_pace.drop()
		_dawn_out = {"tid": tid, "again": again}
		if look:
			_dawn_out["look"] = {"wanted": [], "efforts": _way_cache.duplicate(), "berths": live_parking.duplicate()}
		_dawn_pace.share(until, _dawn_begin.bind(tid, _dawn_out))
	return _dawn_out.has("plan")


## DAYEND1: the new day of a town begins. Its first moment, when everybody sets out at once, goes on in the next picture when it takes long, as such a moment does at any other hour (live_fish.slice_until). No
## other part of the day's end comes in between.
var _dawn_day_on := false


func _dawn_day(tid: int) -> void:
	_dawn_day_on = true
	live_tick(not _dawn_half.has(tid), tid)
	_dawn_day_on = false
	_dawn_half = {}
	if LiveFish.on() and (LiveFish.towns.get(tid, {}) as Dictionary).has("half"):
		_dawn_half[tid] = true
		_day_parts.push_front(_dawn_day.bind(tid))


var _dawn_half := {}                     # the town whose first moment is not over yet


## What a half made plan was begun on: the lanes and the ground (a drawing step may still be at them), the boats' berths, the day's sum, and that nobody has put another plan in its place meanwhile. (What
## the player does in the middle of it: _input.)
func _dawn_on() -> Array:
	return [_live_key(), _walk_marks(), _f2_no, LiveFish.plans]


func _dawn_begin(tid: int, out: Dictionary) -> void:
	var look: Dictionary = out.get("look", {})
	_look_on(look)
	_plan_ready(tid)
	out["on"] = _dawn_on()
	var me := _dawn_pace.begin("plan")
	var gone := [false]
	_walk_held += 1
	await _live_plan_of(tid, out, func() -> bool:
		if not gone[0] and _dawn_pace.over():
			_walk_held -= 1                                      # (others may ask for ways while it waits, and see only what is really known)
			_look_off(look)
			gone[0] = await _dawn_pace.gone("plan", me)
			_look_on(look)
			_walk_held += 1
		return gone[0])
	_walk_held -= 1
	_look_off(look)
	if not gone[0] and not look.is_empty() and look.wanted.is_empty():   # (nothing was missing: what it found out is true)
		_way_cache.merge(look.efforts, true)
		live_parking.merge(look.berths, true)


## DAYEND1: while such a look works, track_way only writes down which ways it is asked for (as in ways_missing), and what is worked out with the missing ones is kept on the side.
func _look_on(look: Dictionary) -> void:
	if look.is_empty():
		return
	look["true"] = [_way_cache, live_parking]
	_way_cache = look.efforts
	live_parking = look.berths
	_ways_wanted = look.wanted
	_ways_open = true


func _look_off(look: Dictionary) -> void:
	if look.is_empty():
		return
	look.efforts = _way_cache
	look.berths = live_parking
	_way_cache = look["true"][0]
	live_parking = look["true"][1]
	_ways_wanted = []
	_ways_open = false


func _live_tick(new_day: bool, only := -1) -> void:
	var sig := _live_key()
	var wait_sig := false
	for tid in Towns.ids():
		if only >= 0 and int(tid) != only:
			continue
		if not LiveFish.towns.has(tid):
			LiveFish.towns[tid] = LiveFish.blank(Records.today)
			new_day = true
		var T: Dictionary = LiveFish.towns[tid]
		if new_day:
			if not _dawn_plans.has(tid):
				_dawn_evening(int(tid))
				_dawn_plans[tid] = live_plan(tid)
			var lp: Dictionary = _dawn_plans[tid]
			_dawn_plans.erase(tid)
			var _ln := Time.get_ticks_usec()
			LiveFish.new_day(T, Records.today, lp)
			FreezeLog.part("live fish: the new day", _ln)
		elif sig != _live_sig:
			if _rules_wait() or (_in_turn and plans_ahead()):  # DAYEND1: (it changed in this very step, such as with the last stone of a stair: _live_plans_ahead makes the plan before the next one) v1.278: after the town has been drawn. (U1: and their hours wait with it, so that all after the change goes by the new plan)
				wait_sig = true
				continue
			LiveFish.set_plan(T, live_plan(tid))
		var _la := Time.get_ticks_usec()
		_live_hours(int(tid), T, live_hour())
		FreezeLog.part("live fish: the hours", _la)
	if not wait_sig:
		_live_sig = sig


var _carts_for := {}                       # town id -> _walk_seen when it was last looked whether the hand carts that are out can go on (BoatsLive.hand_carts)


## O7: the live hours of a town move on. Its salting houses take salt from the stock and what they made comes into it: told before, taken after.
## IDLE1: who is kept for one building: [[kind, place, how many]]: porters and carts as the plan has given them out, mules by their locks. No rule reads it: it is for Logistics (CarriersNow.roster).
func _live_kept(tid: int, given: Dictionary, idx: Array) -> Array:
	var out := []
	for k in given:
		for kd in given[k]:
			out.append([kd, k, int(given[k][kd])])
	var locks := Carrying.locks(Towns.book(tid))
	for l in locks:
		if int(locks[l]) <= 0:
			continue
		for i in idx:
			if Carrying.key_service(services[i].at) == str(l) and not given.has("store:%d" % i):      # (what a store house or a dockhouse keeps is in `given` already)
				out.append(["mule", ("store:%d" if Trades.cfg.get("stores", {}).has(str(services[i].kind)) else "stall:%d") % i, int(locks[l])])
		for h in plots.houses:
			if h.has("pid") and Carrying.key_house(house_id(h)) == str(l):
				out.append(["mule", "land:" + house_id(h), int(locks[l])])
	return out


func _live_hours(tid: int, T: Dictionary, hour: float) -> void:
	var b := Towns.book(tid)
	if _carts_for.get(tid, 0) != _walk_seen:                   # HC1: the lanes, steps and ramps are not what they were
		_carts_for[tid] = _walk_seen
		BoatsLive.hand_carts(self, T)
	BuildLive.before(self, tid, T, b)
	BoatsLive.before(self, tid, T, b)
	StockLive.settle(T, b)                                     # O11 step 4: whoever took from the stock or put into it since the last time did so by its number: the crates follow
	if LiveFish.due(T, hour):                                  # (only what a moment asks for; in more than half of all steps there is none)
		WorksLive.before(self, tid, T, b)
		Salting.tell(T, b)
		GoodsLive.take_over(T, b, T.get("plan", {}))
	if spread and _frames_up > 5 and not _tick_whole and not Pace.old and (_day_parts.is_empty() or _dawn_day_on) and hour < float(Coin.cfg.day.dawn_hour) + 24.0:
		LiveFish.slice_until = Time.get_ticks_usec() + int(float(GoodsLive.cfg().slice_ms if not _dawn_day_on else Play.cfg.get("spread", {}).get("dawn_ms", 25.0)) * 1000.0)   # O11: a long moment goes on in the next picture
	LiveFish.advance(T, hour)
	LiveFish.slice_until = 0
	CarryNow.evening(T)                                        # step 8: once a day, what still waited at dusk
	var said := StockLive.follow(T, b, func(house: String, n: int) -> Dictionary:   # ... and now the number follows the crates
		if house.begins_with("site:"):
			return BuildLive.parts_of(T, house, n, b)
		for h in plots.houses:
			if str(h.get("kind", "")) != "annex" and house_id(h) == house:
				return _quarried(b, h.m, n)
		return {})
	for g in said:
		for r in said[g]:
			if int(said[g][r]) > 0:
				Records.note(int(b.id), str(g), str(r), int(said[g][r]))
	Salting.take(T, tid, b)
	WorksLive.after(self, tid, T, b)
	BuildLive.after(self, tid, T, b)
	BoatsLive.after(self, tid, T, b)
