class_name LiveFish
extends RefCounted
## Live goods plan L2 (v1.223): live fish. Rules only, no drawing. A fish is in one place at a time: landed
## where the boat parks, on a load (a person, a mule or a cart), in a store house, on a stall, or in a family's
## larder. The day's way for each fish is the one the daily sum (Trades.work) chose: which store house or stall
## a fishing house sends to, which stalls a store house serves, which stall a family shops at. This file acts it
## out hour by hour: boats land, person 1 of the fishing house carries 3 at a time to the drop-off, mules (8) and
## carts (20) wait for a full load before taking it on to a stall, person 2 of each family walks to the stall and
## back with one fish, and each family eats at its meal from its larder. Fish not eaten by the end of the day after
## it was landed spoils. Behind the switch `on` (data/live_fish.json; off = the game as before).
##
## Time is the island's day in game hours (0 to 24). advance() moves in fixed steps, so a frame's length (slow or
## fast) never changes what happens. Everything is plain data, so it saves as it is.
## A town's state T: {"day", "hour", "places": {key: [[n, day landed]]}, "larder": {family: [[n, day]]},
## "loads": [...], "busy": {carrier: until}, "plan": {...}, "count": {...}, "shopped": {family: true},
## "fed": {family: true} (ate fish at the last meal), "stuck": {place: reason}}.

static var cfg := {}
static var off := false                # --nolivefish
static var towns := {}                 # town id -> T
static var plans := 0                  # H1: goes up when any town's plan changes (the boats read their landings again)


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/live_fish.json"))


static func on() -> bool:
	ready()
	return bool(cfg.on) and not off


static func reset() -> void:
	deliver = {}
	towns = {}
	_ahead = {}
	_said = null
	looked_ahead = 0
	plans += 1


## How many of a good fit in one load of this carrier (goods take space: stone 2, every other good 1).
static func load_of(carrier: String, good := "fish") -> int:
	ready()
	var room := int(cfg.loads.get(carrier, 3))
	var sp := maxi(1, int(cfg.space.get(good, cfg.space.get("default", 1))))
	if RealCarry.on and room < sp:                           # RC2: a child (1) can never carry stone (2)
		return 0
	return maxi(1, room / sp)


static func blank(day: int) -> Dictionary:
	return {"day": day, "hour": 0.0, "places": {}, "larder": {}, "loads": [], "busy": {}, "plan": {}, "shopped": {}, "fed": {}, "ate": {},
		"stuck": {}, "count": {"caught": 0, "start": 0, "eaten": 0, "spoiled": 0, "salted": 0, "shipped": 0}, "next_id": 1, "waiting": {}, "had": {}}


## The plan for a day, from what the daily sum decided (plot_field builds it):
##  landings: [{"house", "at" (where the boat parks), "n" (fish to carry), "own": [families fed from the boat],
##              "to" (place key), "eff" (effort from the landing to it, INF = no way), "hour"}]
##  links:    [{"from" (store key), "to" (stall key), "eff", "cart": bool}]
##  shoppers: [{"fam", "home", "stall" (key), "eff"}]
##  carriers: {"mule": n, "cart": n, "porter": n}
##  places:   [keys of the stores and stalls that stand]; fallback: {gone key: nearest other key}
##  salting:  the salting houses (Salting; O7)
## Starting a new day: yesterday's leftovers that are past their day spoil; new families start with a full larder.
static func new_day(T: Dictionary, day: int, plan: Dictionary) -> void:
	ready()
	T.day = day
	T.hour = float(Coin.cfg.day.dawn_hour) if RealCarry.on else 0.0   # RC3: the live day starts at dawn, not at midnight: nothing may set out before it
	T.shopped = {}
	T.ate = {}
	T.erase("spoil_checked")
	T.erase("capped")
	T["changed"] = true
	if NewTime.on:                                            # T1: a trip can run into the next day: whoever is still out stays out
		for ld in T.loads:
			if str(ld.get("who", "")) == "shopper":
				T.shopped[str(ld.fam)] = true
	T.plan = {}                                               # a new day: every boat goes out again
	for ld in T.loads:                                        # L6: the day's hours start again: what is under way keeps its time
		ld.left = float(ld.left) - 24.0
		ld.arrive = float(ld.arrive) - 24.0
	for k in T.busy.keys():
		T.busy[k] = float(T.busy[k]) - 24.0
	for r in T.get("returns", []):                            # RC3: walks back keep their time too
		r.left = float(r.left) - 24.0
		r.arrive = float(r.arrive) - 24.0
	for k in T.waiting.keys():
		if str(k).begins_with("since:"):
			T.waiting[k] = float(T.waiting[k]) - 24.0
	for key in T.places.keys():                               # fresh until the end of the day after it is landed
		var keep := []
		for b in T.places[key]:
			var kd := int(cfg.fresh_days)
			if NewTime.on:                                    # T5: each food keeps as long as it keeps (salted fish never spoils)
				kd = Keeping.keeps(food_of(b))
			if kd >= 0 and int(b[1]) < day - kd:
				T.count.spoiled = int(T.count.spoiled) + int(b[0])
				_tell(T, "spoiled", [b])
				var sk := str(key).get_slice(":", 0)                 # where it spoiled (for the report)
				var sa: Dictionary = T.get_or_add("spoiled_at", {})
				sa[sk] = int(sa.get(sk, 0)) + int(b[0])
			else:
				keep.append(b)
		T.places[key] = _heaped([], keep)                       # (O8)
	set_plan(T, plan)
	var lsize := larder_size()
	for s in plan.get("shoppers", []) + _own_fams(plan):
		var f := str(s.fam) if s is Dictionary else str(s)
		if not T.larder.has(f):
			T.larder[f] = [[lsize, day]]
			T.count.start = int(T.count.start) + lsize
	if NewTime.on:                                            # T2: no meal hour: every family eats at sunrise
		var still := []
		for ld in T.loads:                                    # a shopper still on the way home counts as home
			if str(ld.get("who", "")) == "shopper" and str(ld.get("leg", "")) == "home":
				_larder_add(T, str(ld.fam), ld.items)
			else:
				still.append(ld)
		T.loads = still
		sunrise_meal(T)


static func _own_fams(plan: Dictionary) -> Array:
	var out := []
	for L in plan.get("landings", []):
		out.append_array(L.get("own", []))
	return out


## Lanes or buildings changed during the day: the new ways count for everything that has not left yet. A load on
## its way goes on along the way it set out on.
static func set_plan(T: Dictionary, plan: Dictionary) -> void:
	var old: Dictionary = T.get("plan", {})
	var landed := {}
	for L in old.get("landings", []):
		if bool(L.get("landed", false)):
			landed[str(L.house)] = true
	T.plan = plan.duplicate(true)
	T["plan_no"] = int(T.get("plan_no", 0)) + 1
	plans += 1
	T["changed"] = true
	for L in T.plan.get("landings", []):
		if landed.has(str(L.house)):
			L["landed"] = true
	_boat_or_rod(T, old.get("landings", []))


## N1 (28 Dec 2026): in the middle of the day a family got a boat, or its boat went elsewhere and it takes its rod. What it caught this morning is not caught again: whoever had
## his own fish already has it, and what still waits where it was landed goes with the house's landing that there is now.
static func _boat_or_rod(T: Dictionary, was: Array) -> void:
	var had := {}                                              # house -> its families that have had their fish today
	for L in was:
		if bool(L.get("landed", false)) and str(L.get("good", "fish")) == "fish":
			(had.get_or_add(str(L.house).trim_suffix(Angling.MARK), []) as Array).append_array(L.get("own", []))
	var now := {}
	for L in T.plan.get("landings", []):
		now[str(L.house)] = true
	for L in T.plan.get("landings", []):
		var hid := str(L.house).trim_suffix(Angling.MARK)
		if str(L.get("good", "fish")) != "fish" or not had.has(hid):
			continue
		var other := hid if Angling.is_rod(str(L.house)) else hid + Angling.MARK
		if not now.has(other) and T.places.has("land:" + other):
			_put(T, "land:" + str(L.house), T.places["land:" + other])
			T.places.erase("land:" + other)
		if bool(L.get("landed", false)):
			continue
		var all := (L.get("own", []) as Array).size()
		L["own"] = (L.get("own", []) as Array).filter(func(f): return not had[hid].has(f))
		if all > 0 and (L.own as Array).is_empty():             # all of them fished this morning, the other way
			L["landed"] = true


## K3 (26 Dec 2026): a store house or stall is taken away: number `i` of the placed things, by whose number each place is known here. All later ones move up
## by one; before this their goods and loads were left under the old numbers, so that they came to lie in the wrong building. `instead` = the nearest
## other of its kind (its number before the change), or -1: what lies in the old one goes there, and what is on its way to it turns round for it. With no
## other a load goes back to where it came from, and what lay there is lost (counted as spoiled).
static func place_gone(i: int, instead := -1) -> void:
	var no := func(key: String) -> String:                     # the new name of a place, "" = the one that is gone
		var kind := key.get_slice(":", 0)
		if not kind in ["store", "stall", "salt"]:
			return key
		var rest := key.substr(kind.length() + 1)
		var n := int(rest.get_slice("|", 0))
		if n < i:
			return key
		return "" if n == i else kind + ":" + str(n - 1) + rest.substr(str(n).length())
	for tid in towns:
		var T: Dictionary = towns[tid]
		var to_now := func(key: String) -> String:                # and for goods and loads: the one that stands in for it
			var k: String = no.call(key)
			if k == "" and instead >= 0:
				return no.call("%s:%d" % [key.get_slice(":", 0), instead])
			return k if k != "" else key.get_slice(":", 0) + ":gone"
		var places := {}
		for k in T.places:
			var kn: String = to_now.call(str(k))
			if kn.ends_with(":gone"):
				T.count.spoiled = int(T.count.spoiled) + _sum(T.places[k])
				_tell(T, "spoiled", T.places[k])
				continue
			if not places.has(kn):
				places[kn] = []
			(places[kn] as Array).append_array(T.places[k])
		T.places = places
		for ld in T.loads + T.get("returns", []):
			var back: bool = str(ld.get("who", "")) == "shopper" and str(ld.get("leg", "")) == "out" and no.call(str(ld.to)) == ""
			ld.to = "stall:gone" if back else to_now.call(str(ld.to))   # (who was going to shop there finds nothing)
			ld.from = to_now.call(str(ld.from))
		for what in ["waiting", "stuck"]:
			var had: Dictionary = T.get(what, {})
			var now := {}
			for k in had:
				if no.call(str(k)) != "":
					now[no.call(str(k))] = had[k]
			T[what] = now
		var busy := {}
		for k in T.busy:
			var p := str(k).split(":")                              # ("mule:store:12:0": the mules of a store house)
			if p.size() == 4 and p[0] == "mule" and p[1] == "store":
				var kn: String = no.call("store:" + p[2])
				if kn != "":
					busy["mule:%s:%s" % [kn, p[3]]] = T.busy[k]
			else:
				busy[k] = T.busy[k]
		T.busy = busy
		var P: Dictionary = T.get("plan", {})                     # (the plan itself is made anew as soon as the day's sum has been; until then)
		if P.is_empty():
			continue
		P["places"] = (P.get("places", []) as Array).map(func(k): return no.call(str(k))).filter(func(k): return k != "")
		P["fallback"] = {}
		Salting.renumber(P, no)
		for li in P.get("links", []):
			li["from"] = no.call(str(li.from))
			li["to"] = no.call(str(li.to))
		P["links"] = (P.get("links", []) as Array).filter(func(li): return li.from != "" and li.to != "")
		for L in P.get("landings", []):
			L["to"] = to_now.call(str(L.get("to", ""))) if str(L.get("to", "")) != "" else ""
			if str(L.to).ends_with(":gone"):
				L["to"] = ""
		for S in P.get("shoppers", []):
			S["stall"] = no.call(str(S.stall))
			if S.has("options"):
				for o in S.options:
					o["stall"] = no.call(str(o.stall))
				S["options"] = (S.options as Array).filter(func(o): return o.stall != "")
		P["shoppers"] = (P.get("shoppers", []) as Array).filter(func(S): return S.stall != "" or not (S.get("options", []) as Array).is_empty())
		T["plan_no"] = int(T.get("plan_no", 0)) + 1
		T["changed"] = true
	_ahead = {}
	plans += 1


## v1.280: the hours of a fishing boat's day. It is at its fishing spot from "from" to "to" and back at its mooring by
## "home". The boats on the sea (plot_field._sail_boats) and the catch counted aboard both read these, so they agree.
static func fishing_hours() -> Dictionary:
	ready()
	Coin.ready()
	NewTime.ready()
	var dawn := float(Coin.cfg.day.dawn_hour)
	var F: Dictionary = cfg.get("fishing", {})
	var hf := float(NewTime.cfg.landing.from) if NewTime.on else float(cfg.home_from)
	var ht := float(NewTime.cfg.landing.to) if NewTime.on else float(cfg.home_to)
	var from := dawn + float(F.get("out_h", 1.5))
	var to := hf - float(F.get("back_before_h", 1.0))
	if to < from + 0.25:                                     # boats land early (the new time): half the morning out, half fishing
		to = maxf(to, dawn + 0.5)
		from = dawn + (to - dawn) * 0.5
	return {"from": from, "to": to, "home": maxf(to, (hf + ht) * 0.5)}


## The hour at which this fishing house's catch lands (before rowing it ashore from a buoy, or unloading in rough water): spread over the
## houses between the first and the last hour, each always at its own.
static func landing_hour(hid: String) -> float:
	ready()
	NewTime.ready()
	var from := float(NewTime.cfg.landing.from) if NewTime.on else float(cfg.home_from)
	var to := float(NewTime.cfg.landing.to) if NewTime.on else float(cfg.home_to)
	return from + (to - from) * own_share(hid)


## T5: the same for a food that is not fish (anchovies, landed a little after dawn): ready_at of time.json and up to half an hour more.
static func ready_hour(hid: String, good: String) -> float:
	NewTime.ready()
	return float(NewTime.cfg.get("ready_at", {}).get(good, 9.0)) + 0.5 * own_share(hid)


## The hour at which a landing's fish is ashore. Y2 (26 Dec 2026): not as its boat arrives (hour + row) but when it has berthed (scripts/berthing.gd).
static func lands(L: Dictionary) -> float:
	return float(L.ashore) if L.has("ashore") else float(L.hour) + float(L.get("row", 0.0))


static func own_share(hid: String) -> float:
	return float(abs(hash(hid)) % 101) / 100.0


## v1.280: the catch aboard a fishing boat at hour t. It goes up fish by fish while the boat is at its fishing spot,
## stays whole on the sail home, and is 0 once it has landed (from then on the fish is at its landing place). Only
## read for showing: the fish is counted as caught when it lands, as before.
## N4 (Adam, 27 Dec 2026): only what is carried off for the town (`n`), so that the number over the boat is the number that is carried: what the family keeps for its own
## meal (`own`) never goes ashore in anybody's hands. It is caught and counted as before.
## H1: H = the hours this very boat fishes (FishingDay.catch_hours), else the hours all boats had; total = its share of the house's catch.
static func aboard(L: Dictionary, t: float, H := {}, total := -1) -> int:
	if bool(L.get("landed", false)) or str(L.get("park", "")) in ["house", "shore"]:   # (N1: from the shore a fish is there when it is landed)
		return 0
	if total < 0:
		total = shown(L)
	if H.is_empty():
		H = fishing_hours()
	var u := clampf((t - float(H.from)) / maxf(0.001, float(H.to) - float(H.from)), 0.0, 1.0)
	if u <= 0.0 or u >= 1.0:
		return 0 if u <= 0.0 else total
	var own_beat := float(abs(hash(str(L.get("house", "")))) % 100) / 100.0   # each boat lands its fish at its own moments, not all together
	return clampi(int(floor(float(total) * u + own_beat)), 0, total)


## N4: how many fish a boat shows of this landing when it is full.
static func shown(L: Dictionary) -> int:
	return int(L.get("n", 0))


static func _put(T: Dictionary, key: String, items: Array) -> void:
	if key.begins_with("stall:"):
		T["shop"] = true
	T.places[key] = _heaped(T.places.get(key, []), items)


## O8 (28 Dec 2026): crates laid down where others lie. Crates of one food and one day are one heap, and so are all crates of a food that never spoils, however old: so
## the lists do not grow longer with every day of kept goods. Oldest first, as before; what never spoils lies last, so that what spoils goes first.
static func _heaped(list: Array, items: Array) -> Array:
	for b in items:
		if int(b[0]) <= 0:
			continue
		var g := food_of(b)
		var never := Keeping.keeps(g) < 0
		var at := list.size()
		for i in list.size():
			var o: Array = list[i]
			if food_of(o) == g and (never or int(o[1]) == int(b[1])):
				o[0] = int(o[0]) + int(b[0])
				o[1] = mini(int(o[1]), int(b[1]))
				at = -1
				break
			if at == list.size() and not never and (int(o[1]) > int(b[1]) or Keeping.keeps(food_of(o)) < 0):
				at = i                                              # (the place it is laid in, unless its own heap comes later)
		if at >= 0:
			list.insert(at, [int(b[0]), int(b[1])] if b.size() < 3 else [int(b[0]), int(b[1]), str(b[2])])   # T5: [n, day, food]
	return list


static func held(T: Dictionary, key: String) -> int:
	var n := 0
	for b in T.places.get(key, []):
		n += int(b[0])
	return n


## Take up to `n`, oldest first. Returns the items taken.
static func _take(list: Array, n: int, good := "") -> Array:
	var out := []
	var i := 0
	while n > 0 and i < list.size():
		var b: Array = list[i]
		if good != "" and food_of(b) != good:                # T5: only crates of this food
			i += 1
			continue
		var t := mini(n, int(b[0]))
		out.append([t, int(b[1])] if b.size() < 3 else [t, int(b[1]), str(b[2])])
		b[0] = int(b[0]) - t
		n -= t
		if int(b[0]) <= 0:
			list.remove_at(i)
	return out


## T5: the food of a crate (the old lists hold fish only).
static func food_of(b: Array) -> String:
	return str(b[2]) if b.size() >= 3 else "fish"


## T5: crates of one food at a place.
static func held_food(T: Dictionary, key: String, good: String) -> int:
	var n := 0
	for b in T.places.get(key, []):
		if good == "" or food_of(b) == good:
			n += int(b[0])
	return n


static func _sum(items: Array) -> int:
	var n := 0
	for b in items:
		n += int(b[0])
	return n


static func _hours(eff: float, who: String, t := -1.0) -> float:
	ready()
	if NewTime.on:                                             # T1: per real second, the same by day and night
		return NewTime.trip_hours(eff, who, t if t >= 0.0 else 10.0)
	return eff / maxf(1.0, float(cfg.speed.get(who, 2400.0)))


## Move the town's day on to `hour` (0 to 24), in fixed steps.
static func advance(T: Dictionary, hour: float) -> void:
	ready()
	if RealCarry.on:
		_advance_events(T, hour)
		return
	var per_h := int(round(1.0 / float(cfg.step_h)))             # steps an hour, counted whole so nothing drifts
	var want := int(floor(hour * per_h + 0.0001))
	var done := int(round(float(T.hour) * per_h))
	while done < want:
		done += 1
		T.hour = float(done) / float(per_h)
		_step(T, float(T.hour))


## RC3: the rules run only when something happens (goods arrive, a boat lands, a carrier is free again, an hour the rules
## know of strikes, or the plan changed), at the very moment it does: not every few minutes. Between events nothing runs.
static func _advance_events(T: Dictionary, hour: float) -> void:
	if bool(T.get("changed", true)) and float(T.hour) <= hour:   # a new day or a new plan: look at once
		T["changed"] = false
		T["shop"] = true
		_step(T, float(T.hour))
		T["next"] = _next_event(T, float(T.hour))
	var guard := 0
	while float(T.get("next", INF)) <= hour and guard < 20000:
		guard += 1
		T.hour = float(T.next)
		for gate in [float(Coin.cfg.day.dawn_hour), float(RealCarry.cfg.fish.others_from_hour)]:
			if absf(float(T.hour) - gate) < 0.0001:
				T["shop"] = true
		_step(T, float(T.hour))
		T["next"] = _next_event(T, float(T.hour))
	T.hour = maxf(float(T.hour), hour)


## RC3: the next moment after `t` at which anything can change.
static func _next_event(T: Dictionary, t: float) -> float:
	var e := INF
	var after := t + 0.00001
	for ld in T.loads:
		if float(ld.arrive) > after:
			e = minf(e, float(ld.arrive))
		else:
			e = minf(e, t + 0.001)                             # (never left behind)
	for k in T.busy:
		if float(T.busy[k]) > after:
			e = minf(e, float(T.busy[k]))
	var soon := float(RealCarry.cfg.carriers.coming_soon_h)
	for L in T.get("plan", {}).get("landings", []):
		if bool(L.get("landed", false)):
			continue
		var h := lands(L)
		for x in [h, h - soon]:
			if x > after:
				e = minf(e, x)
	var D: Dictionary = Coin.cfg.day
	var dusk := float(D.dusk_hour)
	for x in [float(D.dawn_hour), float(RealCarry.cfg.fish.others_from_hour), Salting.from_hour(), dusk - float(RealCarry.cfg.carriers.last_call_h), dusk, float(RealCarry.cfg.fish.spoil_hour)]:
		if x > after:
			e = minf(e, x)
	return e


static func _step(T: Dictionary, t: float) -> void:
	var P: Dictionary = T.plan
	var day := int(T.day)
	# 1. boats land where they park; the family keeps its own share first
	for L in P.get("landings", []):
		if bool(L.get("landed", false)) or t < lands(L):
			continue
		L["landed"] = true
		var own: Array = L.get("own", [])
		var lg := str(L.get("good", "fish"))
		for f in own:
			_larder_add(T, str(f), [[1, day] if lg == "fish" else [1, day, lg]])
		T.count.caught = int(T.count.caught) + int(L.n) + own.size()
		_tell_landed(T, L)
		_put(T, str(L.to) if bool(L.get("there", false)) else "land:" + str(L.house), [[int(L.n), day] if lg == "fish" else [int(L.n), day, lg]])   # (K3: there = it lies in the store house already)
	# 1b. RC1: fish (O9: all seafood) spoils at a fixed hour, the day after it was landed (one check a day for each place, no timers)
	if RealCarry.on and not T.has("spoil_checked") and t >= float(RealCarry.cfg.fish.spoil_hour):
		T["spoil_checked"] = true
		Salting.night(T)                                       # O7: what the salting houses have by now is saved
		var sdays := int(RealCarry.cfg.fish.spoil_days)
		for key in T.places.keys():
			var keep2 := []
			for b in T.places[key]:
				if (RealCarry.cfg.fish.foods as Array).has(food_of(b)) and int(b[1]) <= day - sdays:   # (O9: all seafood)
					T.count.spoiled = int(T.count.spoiled) + int(b[0])
					_tell(T, "spoiled", [b])
					var sa2: Dictionary = T.get_or_add("spoiled_at", {})
					sa2[str(key).get_slice(":", 0)] = int(sa2.get(str(key).get_slice(":", 0), 0)) + int(b[0])
				else:
					keep2.append(b)
			T.places[key] = keep2
	# 2. loads arrive
	var still := []
	for ld in T.loads:
		if float(ld.arrive) > t:
			still.append(ld)
			continue
		_arrive(T, ld, still)
		if RealCarry.on and str(ld.who) != "shopper" and not still.has(ld):   # RC3: the carrier walks back empty-handed, and is seen doing it
			var back := float(T.busy.get(str(ld.carrier), float(ld.arrive)))
			if back > float(ld.arrive):
				(T.get_or_add("returns", []) as Array).append({"who": str(ld.who), "carrier": str(ld.carrier), "from": str(ld.to), "to": str(ld.from), "left": float(ld.arrive), "arrive": back, "n": 0})
	T.loads = still
	if T.has("returns"):                                      # RC3: walks back that are over are dropped
		T.returns = (T.returns as Array).filter(func(r): return float(r.arrive) > t)
	# 3. person 1 of each fishing house carries the catch from the landing to the drop-off, 3 at a time
	for L in (P.get("landings", []) if not (NewTime.on and not day_time(t)) else []):   # T2: no new trip after dusk
		var key := "land:" + str(L.house)
		if held(T, key) <= 0:
			continue
		if is_inf(float(L.eff)) or str(L.get("to", "")) == "":
			T.stuck[key] = str(cfg.words.no_way)
			continue
		T.stuck.erase(key)
		if RealCarry.on:                                      # RC2: the fisher and a child; the fullest goes first
			_boat_leg(T, L, key, t)
			continue
		var who := "p1:" + str(L.house)
		if float(T.busy.get(who, 0.0)) > t:
			continue
		var items := _take(T.places[key], load_of("person"))
		_send(T, items, key, str(L.to), float(L.eff), "person", who, t, {"at": L.at})
	# 3b. O7: late in the day the leftovers go to the salting houses, before anything else is carried; families choose first
	if RealCarry.on and Salting.open(T, t):
		if bool(T.get("shop", true)):
			T["shop"] = false
			_shop_new(T, P, t)
		Salting.collect(T, t)
	# 4. store houses send on to their stalls: mules and carts wait for a full load, porters take 3
	if not (NewTime.on and not day_time(t)):
		if RealCarry.on:
			Salting.bring(T, t)                                  # O7: last night's salted fish, to a store house
			_store_legs(T, t)
		else:
			_store_runs(T, t)
	# 5. person 2 of each family walks to its stall and back with one crate, once a day, when the larder has room
	if RealCarry.on:                                          # RC3: looked at again only when fish has reached a stall, at dawn, at noon, or with a new plan
		if bool(T.get("shop", true)) and day_time(t):
			T["shop"] = false
			_shop_new(T, P, t)
	elif NewTime.on:
		_shop_new(T, P, t)
	else:
		_shop_old(T, P, t)
	# 6. the meal (T2: with the new time, at sunrise instead: sunrise_meal)
	if not NewTime.on and t >= float(cfg.meal_hour) and not T.ate.has("_done"):
		T.ate["_done"] = true
		T.fed = {}
		for f in T.larder:
			if _larder_n(T, f) > 0:
				_take(T.larder[f], 1)
				T.count.eaten = int(T.count.eaten) + 1
				T.fed[f] = true


## RC2: the one rule for who goes (data/real_carry.json carriers). `cands`: [{"id", "kind", "room"}], everyone who may carry
## this leg; `n` goods waiting; `coming`: more is on its way here. Returns the one to send now, or {} to wait.
static func _who(T: Dictionary, cands: Array, n: int, coming: bool, t: float) -> Dictionary:
	var best := {}
	var fill := 0.0
	var last_call := fposmod(t, 24.0) >= float(Coin.cfg.day.dusk_hour) - float(RealCarry.cfg.carriers.last_call_h)
	var least := 1 << 30                                       # the least that anybody here takes in one go
	for c in cands:
		if int(c.room) > 0:
			least = mini(least, int(c.room))
	for c in cands:
		var room := int(c.room)
		if room <= 0 or float(T.busy.get(str(c.id), 0.0)) > t:
			continue
		var take := mini(room, n)
		if take < room and not last_call:                    # part full: only when nothing more is coming, and nobody lighter could take it full
			if coming or (least < room and least <= n):
				continue
		var f := float(take) / float(room)
		if best.is_empty() or f > fill + 0.0001 or (absf(f - fill) <= 0.0001 and room > int(best.room)):
			best = c
			fill = f
	return best


## RC2, RC4: the boat leg with Real carrying: the fisher and a child, or the mules given to this house.
static func _boat_leg(T: Dictionary, L: Dictionary, key: String, t: float) -> void:
	var cands := _crew(T, L)
	while held(T, key) > 0:
		var c := _who(T, cands, held(T, key), not bool(L.get("landed", false)), t)
		if c.is_empty():
			return
		_send(T, _take(T.places[key], int(c.room)), key, str(L.to), float(L.eff), str(c.kind), str(c.id), t, {"at": L.at})


## Who carries away what a boat (or a house) has landed.
static func _crew(T: Dictionary, L: Dictionary) -> Array:
	var cands := []
	for i in int(L.get("mules", 0)):
		cands.append({"id": "m%d:%s" % [i + 1, str(L.house)], "kind": "mule", "room": load_of("mule")})
	if str(L.get("crew", "")) == "porters":                    # K3: a boat route's load: nobody's own, so the town's porters take it
		for i in int((T.plan.get("carriers", {}) as Dictionary).get("porter", 0)):
			cands.append({"id": "porter:%d" % i, "kind": "person", "room": load_of("person")})
	if str(L.get("crew", "")) == "rod":                        # N1: he brings it himself
		cands = [{"id": "p1:" + str(L.house), "kind": "person", "room": load_of("person")}]
	if cands.is_empty():
		for kind in RealCarry.cfg.carriers.boat_leg:
			cands.append({"id": "%s%d:%s" % ["c" if str(kind) == "child" else "p", cands.size() + 1, str(L.house)], "kind": str(kind), "room": load_of(str(kind))})
	return cands


## RC2, RC4: store houses send on to the stalls they supply by the same rule: the mules given to the store house, else
## the town's porters; a town's carts too where the lane has no steps. The stall in most need first.
static func _store_legs(T: Dictionary, t: float) -> void:
	while _store_pass(T, t):                                  # everyone who may go goes now, not one an event; each trip leaves less behind, so it ends
		pass


static func _any_free(T: Dictionary, name: String, n: int, t: float) -> bool:
	for i in n:
		if float(T.busy.get(name % i, 0.0)) <= t:
			return true
	return false


## One look along the links: whoever goes is sent. Returns whether anybody was.
static func _store_pass(T: Dictionary, t: float) -> bool:
	var sent := false
	var P: Dictionary = T.plan
	var C: Dictionary = P.get("carriers", {})
	var links: Array = (P.get("links", []) as Array).filter(func(l): return held(T, str(l.from)) > 0)   # nothing in a store house: nothing to send
	if links.is_empty():
		return false
	var town_free := _any_free(T, "porter:%d", int(C.get("porter", 0)), t) or _any_free(T, "mule:town:%d", int(C.get("mule", 0)), t)   # K3: nobody of the town at hand: only looked for once
	var cart_free := _any_free(T, "cart:%d", int(C.get("cart", 0)), t)
	links = links.filter(func(l): return (bool(l.get("cart", false)) and cart_free) or (town_free if int(l.get("mules", 0)) <= 0 else _any_free(T, "mule:%s:%%d" % str(l.from), int(l.mules), t)))
	if links.is_empty():
		return false
	if links.size() > 1:
		var need := {}                                         # how short each stall is, worked out once
		var wait := {}                                         # (K3: the families once, not once for each stall)
		for S in P.get("shoppers", []):
			if not T.shopped.has(str(S.fam)) and _larder_n(T, str(S.fam)) < int(cfg.larder):
				wait[str(S.stall)] = int(wait.get(str(S.stall), 0)) + 1
		for l in links:
			if not need.has(str(l.to)):
				need[str(l.to)] = held(T, str(l.to)) - int(wait.get(str(l.to), 0))
		links.sort_custom(func(a, b): return int(need[str(a.to)]) < int(need[str(b.to)]))
	var soon := t + float(RealCarry.cfg.carriers.coming_soon_h)
	var more := {}                                             # the places to which more is on its way, or soon will be
	for ld in T.loads:
		more[str(ld.to)] = true
	for L in P.get("landings", []):
		if not more.has(str(L.to)) and ((not bool(L.get("landed", false)) and lands(L) <= soon) or held(T, "land:" + str(L.house)) > 0):
			more[str(L.to)] = true
	var town := []                                             # who of the town may carry from any store house that has no mules of its own
	for i in int(C.get("porter", 0)):
		town.append({"id": "porter:%d" % i, "kind": "person", "room": load_of("person")})
	for i in int(C.get("mule", 0)):                            # K3: the town's mules that are locked to nothing roam to this job as to any other
		town.append({"id": "mule:town:%d" % i, "kind": "mule", "room": load_of("mule")})
	for li in links:
		var from := str(li.from)
		var goods: Array = li.get("goods", ["fish"])
		var n := 0
		for g in goods:
			n += held_food(T, from, str(g))
		var cap := _cap_left(T, str(li.to), str(goods[0]), "sent")             # K3: no more than its market may sell in a day
		n = mini(n, cap)
		if n <= 0 or is_inf(float(li.eff)):
			continue
		var coming := more.has(from)
		var cands := []
		for i in int(li.get("mules", 0)):
			cands.append({"id": "mule:%s:%d" % [from, i], "kind": "mule", "room": load_of("mule")})
		if cands.is_empty():
			cands = town
		if bool(li.get("cart", false)) and int(C.get("cart", 0)) > 0:
			cands = cands.duplicate()
			for i in int(C.get("cart", 0)):
				cands.append({"id": "cart:%d" % i, "kind": "cart", "room": load_of("cart")})
		var c := _who(T, cands, n, coming, t)
		if c.is_empty():
			continue
		var items := []
		var most := mini(int(c.room), cap)
		for g in goods:
			if _sum(items) < most:
				items.append_array(_take(T.places[from], most - _sum(items), str(g)))
		if items.is_empty():
			continue
		_cap_note(T, str(li.to), str(goods[0]), "sent", _sum(items))
		_send(T, items, from, str(li.to), float(li.eff), str(c.kind), str(c.id), t)
		sent = true
	return sent


## K3 (26 Dec 2026): A1's cap: how many more crates this stall's market may get ("sent") or sell ("sold") today; no cap = as many as you like.
static func _cap_left(T: Dictionary, stall: String, good: String, what: String) -> int:
	var c: Dictionary = (T.plan.get("caps", {}) as Dictionary).get(stall + "|" + good, {})
	if c.is_empty():
		return 1 << 30
	return maxi(0, int(c.most) - int(T.get("capped", {}).get("%s|%s|%s" % [what, str(c.market), str(c.good)], 0)))


static func _cap_note(T: Dictionary, stall: String, good: String, what: String, n: int) -> void:
	var c: Dictionary = (T.plan.get("caps", {}) as Dictionary).get(stall + "|" + good, {})
	if c.is_empty():
		return
	var k := "%s|%s|%s" % [what, str(c.market), str(c.good)]
	var all: Dictionary = T.get_or_add("capped", {})
	all[k] = int(all.get(k, 0)) + n


## The shopping as it was before the new time (one stall, fish).
static func _shop_old(T: Dictionary, P: Dictionary, t: float) -> void:
	for S in P.get("shoppers", []):
		var f := str(S.fam)
		if T.shopped.has(f) or _larder_n(T, f) >= larder_size() or is_inf(float(S.eff)):
			continue
		if not bool(S.get("first", true)) and t < float(cfg.get("others_from_h", 0.0)):
			continue                                          # L6: a family with other food waits for what is left over
		var sk := str(S.stall)
		if held(T, sk) - int(T.waiting.get(sk, 0)) <= 0:
			continue                                          # nothing there not spoken for: they wait at home
		T.waiting[sk] = int(T.waiting.get(sk, 0)) + 1           # set aside when they set out
		T.shopped[f] = true
		T.loads.append({"id": _id(T), "who": "shopper", "carrier": "p2:" + f, "n": 0, "items": [], "from": "home:" + f, "to": sk,
			"left": t, "arrive": t + _hours(float(S.eff), "person", t), "eff": float(S.eff), "fam": f, "leg": "out"})


## T2/T3/T5/T6: the shopping with the new time. Who goes first: an empty larder, then those on their spare, then the
## rest; among equals the family that ate the fewest kinds lately. A family that still has a crate leaves a stall's
## crates to the empty larders of that stall. Each picks the food its variety needs most, else the nearest. Free crates
## are counted once a step.
static func _shop_new(T: Dictionary, P: Dictionary, t: float) -> void:
	if not day_time(t):
		return                                                # T2: no new trip after dusk
	var free := {}
	var freeg := {}
	var any := false
	for key in T.places:
		var k := str(key)
		if not k.begins_with("stall:"):
			continue
		var n_all := 0
		for b in T.places[key]:
			var rk := k + "|" + food_of(b)
			freeg[rk] = int(freeg.get(rk, 0)) + int(b[0])
			n_all += int(b[0])
		free[k] = n_all - int(T.waiting.get(k, 0))
		any = any or int(free[k]) > 0
	if not any:
		return
	for rk in freeg.keys():
		freeg[rk] = int(freeg[rk]) - int(T.waiting.get(rk, 0))
	var size := larder_size()
	var cand := []
	var lard := {}
	for S in P.get("shoppers", []):
		var f := str(S.fam)
		if T.shopped.has(f) or is_inf(float(S.eff)):
			continue
		if RealCarry.on and not bool(S.get("first", true)) and t < float(RealCarry.cfg.fish.others_from_hour):
			continue                                          # a family with other food leaves the fish to those without until noon
		var n := _larder_n(T, f)
		if n >= size:
			continue
		lard[f] = n
		cand.append([_order_key(T, f), S])
	if cand.is_empty():
		return
	cand.sort_custom(func(a, b): return int(a[0]) < int(b[0]))
	var empties := {}
	for c in cand:
		if int(lard[str(c[1].fam)]) == 0:
			for o in _options(c[1]):
				empties[str(o.stall)] = int(empties.get(str(o.stall), 0)) + 1
	for c in cand:
		var S: Dictionary = c[1]
		var f := str(S.fam)
		var want: Array = wanted_foods(T, f)
		var pick = null
		var pick_rank := 1e18
		for o in _options(S):
			var sk := str(o.stall)
			var g := str(o.get("good", ""))
			var keep_for := int(empties.get(sk, 0)) if int(lard[f]) > 0 else 0
			var fr := int(free.get(sk, 0)) - keep_for
			if g != "":
				fr = mini(fr, int(freeg.get(sk + "|" + g, 0)) - keep_for)
			fr = mini(fr, _cap_left(T, sk, g, "sold"))
			if fr <= 0:
				continue
			var wi := want.find(g)
			var rank := float(o.eff) + (0.0 if g == "" or wi < 0 else -1e9 + wi * 1e6)
			if rank < pick_rank:
				pick_rank = rank
				pick = o
		if pick == null:
			continue
		var sk2 := str(pick.stall)
		var g2 := str(pick.get("good", ""))
		if int(lard[f]) == 0:
			for o in _options(S):
				empties[str(o.stall)] = maxi(0, int(empties.get(str(o.stall), 0)) - 1)
		free[sk2] = int(free.get(sk2, 0)) - 1
		T.waiting[sk2] = int(T.waiting.get(sk2, 0)) + 1
		if g2 != "":
			freeg[sk2 + "|" + g2] = int(freeg.get(sk2 + "|" + g2, 0)) - 1
			T.waiting[sk2 + "|" + g2] = int(T.waiting.get(sk2 + "|" + g2, 0)) + 1
		T.shopped[f] = true
		_cap_note(T, sk2, g2, "sold", 1)
		T.loads.append({"id": _id(T), "who": "shopper", "carrier": "p2:" + f, "n": 0, "items": [], "from": "home:" + f, "to": sk2,
			"left": t, "arrive": t + _hours(float(pick.eff), "person", t), "eff": float(pick.eff), "fam": f, "leg": "out", "good": g2})


## T2: how many crates a larder holds (old: one meal of fish).
static func larder_size() -> int:
	return int(NewTime.cfg.get("larder", 2)) if NewTime.on else int(cfg.larder)


## T2: is hour t between dawn and dusk (trips may start)?
static func day_time(t: float) -> bool:
	if RealCarry.on and RealCarry.night_looks_only:          # RC1: work goes on round the clock
		return true
	Coin.ready()
	var h := fposmod(t, 24.0)
	return h >= float(Coin.cfg.day.dawn_hour) and h < float(Coin.cfg.day.dusk_hour)


## T2: at sunrise each family eats one crate from its larder. "spare": it ate its last (the spare), a sunrise before
## it goes hungry; "hungry": the larder was empty.
static func sunrise_meal(T: Dictionary) -> void:
	T.fed = {}
	T["spare"] = {}
	T["hungry"] = {}
	var rec: Dictionary = T.get_or_add("ate_log", {})          # T6: a short record of what each family ate
	T["ate_food"] = {}
	for f in T.larder:
		var n := _larder_n(T, f)
		if n > 0:
			var got := _take(T.larder[f], 1, soonest_food(T, f))   # v1.288: what will spoil soonest is eaten first
			var g_ate := food_of(got[0]) if not got.is_empty() else "fish"
			var lg: Array = rec.get(f, [])
			lg.append(g_ate)
			while lg.size() > int(NewTime.cfg.get("variety_keep", 3)):
				lg.pop_front()
			rec[f] = lg
			T.ate_food[f] = g_ate
			T.count.eaten = int(T.count.eaten) + 1
			T.fed[f] = true
			if n == 1:
				T.spare[f] = true
		else:
			T.hungry[f] = true


## House card run HC5 (v1.288; Adam's decision 12): of what is in a family's larder, the food to eat first is the
## one that will spoil soonest, so the longest lasting is kept as the spare and nothing is thrown away to keep one.
## Equal: the kind its variety needs most (T6), then the oldest crate. "" = the larder is empty.
static func soonest_food(T: Dictionary, f: String) -> String:
	var want: Array = wanted_foods(T, f)
	var best := ""
	var best_key := [INF, INF, INF]
	for b in T.larder.get(f, []):
		if int(b[0]) <= 0:
			continue
		var g := food_of(b)
		var kd := Keeping.keeps(g) if NewTime.on else int(cfg.fresh_days)
		var wi := want.find(g)
		var key := [float(int(b[1]) + kd) if kd >= 0 else INF, float(wi if wi >= 0 else 999), float(int(b[1]))]
		if key < best_key:
			best_key = key
			best = g
	return best


## T2/T6: who shops first: an empty larder, then those on their spare, then the rest; among those, the family that
## ate the fewest different kinds lately goes first, so the foods in short supply go round.
static func _order_key(T: Dictionary, f: String) -> int:
	var u := {}
	for g in T.get("ate_log", {}).get(f, []):
		u[g] = true
	return _larder_n(T, f) * 10 + u.size()


## T5: a shopper's choices: [{"stall", "eff", "good"}] (the old plans name one stall and any food).
static func _options(S: Dictionary) -> Array:
	if S.has("options"):
		return S.options
	return [{"stall": str(S.stall), "eff": float(S.eff), "good": ""}]


## T6: the foods a family wants most, best first: the kinds it has not eaten over its last few sunrises.
static func wanted_foods(T: Dictionary, f: String) -> Array:
	if not NewTime.on:
		return []
	var lg: Array = T.get("ate_log", {}).get(f, [])
	var all: Array = NewTime.foods()
	var out := []
	for g in all:
		if not lg.has(g):
			out.append(g)
	for i in range(lg.size() - 1, -1, -1):                 # then the ones eaten longest ago
		if not out.has(lg[i]):
			pass
	for g in lg:
		if not out.has(g):
			out.append(g)
	return out


## T5: take `n` crates of a food from a town's stores, then its stalls (boat routes and the trade post took them).
static func ship_food(T: Dictionary, good: String, n: int) -> int:
	var got := 0
	for pass_k in ["store:", "stall:"]:
		for key in T.places.keys():
			if got >= n or not str(key).begins_with(pass_k):
				continue
			var took := _take(T.places[key], n - got, good)
			_tell(T, "route_out", took)
			got += _sum(took)
	T.count.shipped = int(T.count.shipped) + got
	return got


static func _id(T: Dictionary) -> int:
	T.next_id = int(T.next_id) + 1
	return int(T.next_id)


static func _send(T: Dictionary, items: Array, from: String, to: String, eff: float, who: String, carrier: String, t: float, more := {}) -> void:
	if items.is_empty():
		return
	var h := _hours(eff, who, t)
	T.busy[carrier] = (t + h + _hours(eff, who, t + h)) if NewTime.on else t + h * 2.0   # busy until it is back
	if _said != null:                                          # (K3: the day ahead is being written down)
		_said.append([from, to, items.duplicate(true), t])
	var ld := {"id": _id(T), "who": who, "carrier": carrier, "n": _sum(items), "items": items, "from": from, "to": to, "left": t, "arrive": t + h, "eff": eff}
	ld.merge(more)
	T.loads.append(ld)


static func _arrive(T: Dictionary, ld: Dictionary, still: Array) -> void:
	var P: Dictionary = T.plan
	var to := str(ld.to)
	if str(ld.who) == "shopper":
		if str(ld.leg) == "out":                                # at the stall: the fish set aside is picked up
			T.waiting[to] = maxi(0, int(T.waiting.get(to, 0)) - 1)
			var sg := str(ld.get("good", ""))
			if sg != "":
				T.waiting[to + "|" + sg] = maxi(0, int(T.waiting.get(to + "|" + sg, 0)) - 1)
			var got := _take(T.places.get(to, []), 1, sg)
			if got.is_empty() and sg != "":
				got = _take(T.places.get(to, []), 1)
			ld.items = got
			ld.n = _sum(got)
			_tell(T, "bought", got)
			ld.leg = "home"
			ld.left = float(ld.arrive) if NewTime.on else float(ld.left)   # T1: the walk home is its own leg
			ld.arrive = float(ld.arrive) + _hours(float(ld.eff), "person", float(ld.arrive))
			ld.from = to
			ld.to = "home:" + str(ld.fam)
			still.append(ld)
			return
		var lives := false                                    # home: into the larder (a family whose home is gone puts it back)
		for S in P.get("shoppers", []):
			lives = lives or str(S.fam) == str(ld.fam)
		if lives:
			_larder_add(T, str(ld.fam), ld.items)
		else:
			_put(T, str(ld.from), ld.items)
			_tell(T, "bought", ld.items, -1)
		return
	var stands: Array = P.get("places", [])
	if not stands.has(to) and not to.begins_with("land:"):     # the store house or stall it was going to is gone
		var other := str(P.get("fallback", {}).get(to, ""))
		if other != "" and not bool(ld.get("redirected", false)):
			ld.to = other
			ld.redirected = true
			ld.arrive = float(ld.arrive) + _hours(float(ld.eff) * 0.5, str(ld.who), float(ld.arrive))
			still.append(ld)
			return
		_put(T, str(ld.from), ld.items)                        # nowhere else in reach: back where it came from
		return
	if not Salting.arrived(T, ld):                            # (O7: salted fish from a salting house is the town's stock from now on)
		_put(T, to, ld.items)


static func _larder_add(T: Dictionary, f: String, items: Array) -> void:
	var list: Array = T.larder.get(f, [])
	for b in items:
		if int(b[0]) > 0:
			list.append([int(b[0]), int(b[1])] if b.size() < 3 else [int(b[0]), int(b[1]), str(b[2])])
	T.larder[f] = list


static func _larder_n(T: Dictionary, f: String) -> int:
	var n := 0
	for b in T.larder.get(f, []):
		n += int(b[0])
	return n


## Store houses to stalls. A mule or cart leaves when the first of these is true: it is full; no more fish is
## expected at the store today; it has waited the longest allowed; the stall it serves is empty and families wait.
static func _store_runs(T: Dictionary, t: float) -> void:
	var P: Dictionary = T.plan
	var C: Dictionary = P.get("carriers", {})
	var links: Array = P.get("links", [])
	if NewTime.on:                                            # T3: trips are long now: a store house serves the stall that needs it most first
		links = links.duplicate()
		links.sort_custom(func(a, b): return held(T, str(a.to)) - _waiters(T, str(a.to)) < held(T, str(b.to)) - _waiters(T, str(b.to)))
	for li in links:
		var from := str(li.from)
		var lgoods: Array = li.get("goods", []) if NewTime.on else []     # T5: a stall gets only the foods it sells
		var n := held(T, from)
		if not lgoods.is_empty():
			n = 0
			for g in lgoods:
				n += held_food(T, from, str(g))
		if n <= 0:
			T.waiting.erase("since:" + from)
			continue
		if not T.waiting.has("since:" + from):
			T.waiting["since:" + from] = t
		var expected := false                                 # more fish still on its way here today?
		for L in P.get("landings", []):
			if str(L.to) == from and (not bool(L.get("landed", false)) or held(T, "land:" + str(L.house)) > 0):
				expected = true
		for ld in T.loads:
			if str(ld.to) == from:
				expected = true
		var stall := str(li.to)
		var hungry := held(T, stall) <= 0 and _waiters(T, stall) > 0
		var waited := t - float(T.waiting["since:" + from]) >= float(cfg.wait_h)
		for kind in ["cart", "mule", "porter"]:
			if kind == "cart" and not bool(li.get("cart", false)):
				continue
			var free := ""
			for i in int(C.get(kind, 0)):
				var cid := "%s:%d" % [kind, i]
				if float(T.busy.get(cid, 0.0)) <= t:
					free = cid
					break
			if free == "":
				continue
			var room := load_of("person" if kind == "porter" else kind)
			var full := n >= room
			if kind != "porter" and not (full or not expected or waited or hungry):
				break                                         # it waits where it loads, for a fuller load
			var items := []
			if lgoods.is_empty():
				items = _take(T.places[from], room)
			else:
				for g in lgoods:
					if items.size() >= 0 and _sum(items) < room:
						items.append_array(_take(T.places[from], room - _sum(items), str(g)))
			_send(T, items, from, stall, float(li.eff), "person" if kind == "porter" else kind, free, t)
			T.waiting.erase("since:" + from)
			break


static func _waiters(T: Dictionary, stall: String) -> int:
	var n := 0
	for S in T.plan.get("shoppers", []):
		if str(S.stall) == stall and not T.shopped.has(str(S.fam)) and _larder_n(T, str(S.fam)) < int(cfg.larder):
			n += 1
	return n


## Live goods L3 (v1.224): where a fishing boat parks, from the spots it may use: [{"kind": "anchor"/"ramp"/"berth",
## "at", "eff" (effort from where the catch comes ashore to the drop-off), "row" (hours rowing the catch ashore)}].
## The quickest to the drop-off wins: rowing, the walk, and a mule or cart's quicker loading at a berth or ramp
## (handling), all in hours. Returns the chosen option with "hours" added, or {}.
static func pick_parking(options: Array) -> Dictionary:
	ready()
	var best := {}
	var bt := INF
	for o in options:
		if is_inf(float(o.eff)):
			continue
		var t := float(o.get("row", 0.0)) + _hours(float(o.eff), "person") + float(cfg.parking.handling.get(str(o.kind), 0.0))
		if t < bt - 0.0001 or (absf(t - bt) <= 0.0001 and _rank(str(o.kind)) > _rank(str(best.get("kind", "")))):
			bt = t
			best = o.duplicate()
			best["hours"] = t
	return best


static func _rank(kind: String) -> int:
	return {"anchor": 0, "buoy": 0, "beach": 1, "ramp": 1, "berth": 2}.get(kind, -1)


## Every fish of the town now, by where it is (for the count and the marks).
static func where(T: Dictionary) -> Dictionary:
	var out := {"places": 0, "loads": 0, "larders": 0}
	for k in T.places:
		out.places += held(T, k)
	for ld in T.loads:
		out.loads += _sum(ld.get("items", []))
	for f in T.larder:
		out.larders += _larder_n(T, f)
	return out


## caught + start == eaten + spoiled + salted + shipped + still somewhere, to the last fish.
static func balance(T: Dictionary) -> Dictionary:
	var w := where(T)
	var C: Dictionary = T.count
	var have := int(C.caught) + int(C.start)
	var gone := int(C.eaten) + int(C.spoiled) + int(C.salted) + int(C.shipped) + int(w.places) + int(w.loads) + int(w.larders)
	return {"in": have, "out": gone, "ok": have == gone, "where": w}


## O5 (28 Dec 2026): what became of each food since the town's last day was written down: T.told = {food: {reason: crates}}, the reasons being those of
## data/records.json (made, route_in, eaten, bought, salting, route_out, spoiled). A crate a family has fetched counts as bought and is followed no further.
static func _tell(T: Dictionary, reason: String, items: Array, sign := 1) -> void:
	for b in items:
		_tell_n(T, reason, food_of(b), int(b[0]) * sign)


static func _tell_n(T: Dictionary, reason: String, good: String, n: int) -> void:
	if n == 0:
		return
	var G: Dictionary = (T.get_or_add("told", {}) as Dictionary).get_or_add(good, {})
	G[reason] = int(G.get(reason, 0)) + n
	if reason == "spoiled":                                  # (and since the town began: count.spoiled, food by food)
		var F: Dictionary = T.get_or_add("spoiled_food", {})
		F[good] = int(F.get(good, 0)) + n


static func _tell_landed(T: Dictionary, L: Dictionary) -> void:
	var good := str(L.get("good", "fish"))
	(T.get_or_add("told_of", {}) as Dictionary)[str(L.house)] = true
	var own := (L.get("own", []) as Array).size()
	_tell_n(T, "route_in" if str(L.house).begins_with("boat:") else "made", good, int(L.n) + own)
	_tell_n(T, "eaten", good, own)


## O5: the crates of each food that lie somewhere or are on their way to a store house or a stall (a shopper's are bought).
static func there(T: Dictionary) -> Dictionary:
	var out := {}
	var lists: Array = T.places.values()
	for ld in T.loads:
		if str(ld.get("who", "")) != "shopper":
			lists.append(ld.get("items", []))
	for list in lists:
		for b in list:
			out[food_of(b)] = int(out.get(food_of(b), 0)) + int(b[0])
	return out


## O5: a town's day is over (called at dawn, after what is too old has spoiled): what became of each food, for the records, and the count starts again.
## kept_in = what was there when the last day was written down, kept_out = what is there now, so for each food
## kept_in + made + route_in = eaten + bought + salting + route_out + spoiled + kept_out, to the last crate.
## Returns {"whole": false when the count began in the middle of the day (a town saved before O5), "goods": {food: {reason: n}}, "of": {landing: true} (whose goods
## the count has seen)}.
static func close_day(T: Dictionary) -> Dictionary:
	var goods: Dictionary = T.get("told", {})
	var now := there(T)
	for g in now:
		(goods.get_or_add(g, {}) as Dictionary)["kept_out"] = int(now[g])
	for g in T.get("had", {}):
		(goods.get_or_add(g, {}) as Dictionary)["kept_in"] = int(T.had[g])
	var whole := T.has("had")
	T["had"] = now
	T["told"] = {}
	var of: Dictionary = T.get("told_of", {})
	T["told_of"] = {}
	return {"whole": whole, "goods": goods, "of": of}


## Fish taken away by a boat route or the trade post from a store house or stall (counted as shipped).
static func ship(T: Dictionary, key: String, n: int) -> int:
	var took := _take(T.places.get(key, []), n)
	_tell(T, "route_out", took)
	var got := _sum(took)
	T.count.shipped = int(T.count.shipped) + got
	return got


## K3 (26 Dec 2026): where the live goods of a town go: the one thing the arrows on the map are drawn from (field_daily._live_marks). Nothing is guessed:
## a copy of the town goes by these same rules through the rest of today and all of the next day, and every load it sends is written down (_ahead_go). So a
## changed "Deliver to", a closed stall, a full day or a missing way shows as soon as the plan is made again. Loads already under way go on to where they set
## out for, and have their arrow until they are there. Loads home from a stall are left out (tracking stops at the point of sale).
## The day ahead takes a tenth of a second in a big town, so it is worked out a few thousandths a picture (look_ahead). Until it is ready the plan itself is
## shown: each maker's goods to where they are to be taken, and of the ways seen before, those that the new plan still has.
## Returns [{"from", "to" (place keys), "good", "n" (what goes that way in a day, or is on its way), "now" (on its way at this moment)}].
static var _said = null                # where _send writes the loads of the day ahead
static var _ahead := {}                # town id -> {"key": what it is worked out for, "flows": the answer (missing = not ready), "C", "stage", "today", "tomorrow"}
static var looked_ahead := 0           # how often a day ahead was worked out (for the tests and timings)

static func flows(tid: int) -> Array:
	var T: Dictionary = towns.get(tid, {})
	if T.is_empty() or (T.get("plan", {}) as Dictionary).is_empty():
		return []
	var A := _ahead_of(tid, T)
	var out := {}
	for f in (A.flows if A.has("flows") else _by_plan(T, A.get("before", []))):
		if float(f.get("until", INF)) >= float(T.hour):         # (what only today still went that way, and has gone)
			out["%s>%s|%s" % [f.from, f.to, f.good]] = (f as Dictionary).duplicate()
	var planned := out.duplicate()
	for ld in T.loads:
		if str(ld.who) == "shopper":
			continue
		for b in ld.items:
			var k := "%s>%s|%s" % [str(ld.from), str(ld.to), food_of(b)]
			var f: Dictionary = out.get_or_add(k, {"from": str(ld.from), "to": str(ld.to), "good": food_of(b), "n": 0, "now": 0})
			f.now = int(f.now) + int(b[0])
			if not planned.has(k):
				f.n = int(f.now)
	return out.values()


static func _ahead_of(tid: int, T: Dictionary) -> Dictionary:
	var key := "%d|%s" % [int(T.day), str(T.get("plan_no", 0))]
	var A: Dictionary = _ahead.get(tid, {})
	if str(A.get("key", "")) != key:
		A = {"key": key, "before": A.get("flows", A.get("before", [])), "stage": 0}
		_ahead[tid] = A
	return A


## The ways the plan itself names.
static func _by_plan(T: Dictionary, before: Array) -> Array:
	var out := []
	var links := {}
	for L in T.plan.get("landings", []):
		if not bool(L.get("there", false)) and str(L.get("to", "")) != "" and not is_inf(float(L.eff)) and int(L.n) > 0:
			out.append({"from": "land:" + str(L.house), "to": str(L.to), "good": str(L.get("good", "fish")), "n": int(L.n), "now": 0})
	for li in T.plan.get("links", []):
		if not is_inf(float(li.eff)):
			for g in li.get("goods", ["fish"]):
				links["%s>%s|%s" % [li.from, li.to, g]] = true
	for f in before:
		if links.has("%s>%s|%s" % [f.from, f.to, f.good]):
			out.append(f)
	return out


## Works on the towns' days ahead for at most `ms` thousandths of a second. Returns whether an answer has just come.
static func look_ahead(ms: float) -> bool:
	var end := Time.get_ticks_usec() + int(ms * 1000.0)
	var came := false
	for tid in towns:
		var T: Dictionary = towns[tid]
		if (T.get("plan", {}) as Dictionary).is_empty():
			continue
		var A := _ahead_of(tid, T)
		while not A.has("flows"):
			if Time.get_ticks_usec() >= end:
				return came
			_ahead_go(A, T)
			came = came or A.has("flows")
	return came


## One bit of it: an hour of the copy's day.
static func _ahead_go(A: Dictionary, T: Dictionary) -> void:
	var was := plans
	var dawn := float(Coin.cfg.day.dawn_hour)
	if int(A.stage) == 0:
		looked_ahead += 1
		A["C"] = T.duplicate(true)
		A.C["changed"] = true
		A["today"] = []
		A["tomorrow"] = []
		A["hour"] = float(T.hour)
		A.stage = 1
	_said = A.today if int(A.stage) == 1 else A.tomorrow
	A.hour = minf(float(A.hour) + 0.5, dawn + 24.0)
	advance(A.C, float(A.hour))
	_said = null
	if float(A.hour) >= dawn + 24.0:
		if int(A.stage) == 1:
			var plan: Dictionary = (T.plan as Dictionary).duplicate(true)
			for L in plan.get("landings", []):
				L.erase("landed")
			new_day(A.C, int(T.day) + 1, plan)
			A.hour = dawn
			A.stage = 2
		else:
			A["flows"] = _sums(A.today, A.tomorrow)
			for k in ["C", "today", "tomorrow", "before"]:
				A.erase(k)
	plans = was                                              # (nobody else is to think that there is a new plan)


static func _sums(today: Array, tomorrow: Array) -> Array:
	var out := {}
	for only_today in [false, true]:                           # what goes that way in a whole day; and what only today still does
		var sums := {}
		for s in (today if only_today else tomorrow):
			for b in s[2]:
				var k := "%s>%s|%s" % [s[0], s[1], food_of(b)]
				var f: Dictionary = sums.get_or_add(k, {"from": s[0], "to": s[1], "good": food_of(b), "n": 0, "now": 0})
				f.n = int(f.n) + int(b[0])
				if only_today:
					f["until"] = float(s[3])
		for k in sums:
			if not out.has(k):
				out[k] = sums[k]
	return out.values()


## The families that ate fish at the last meal.
static func fed(T: Dictionary) -> Dictionary:
	return T.get("fed", {})


static var deliver := {}                                      # RC4: house id -> the chosen drop-off's spot (Vector2)

static func to_save() -> Dictionary:
	var d := towns.duplicate(true)                              # the save keeps Vector2 and the like (var_to_str)
	d["_deliver"] = deliver.duplicate()
	return d


static func from_save(d) -> void:
	towns = {}
	_ahead = {}
	plans += 1
	deliver = {}
	if d is Dictionary:
		for k in d:
			if str(k) == "_deliver":
				deliver = (d[k] as Dictionary).duplicate()
				continue
			towns[int(k)] = d[k]


## RC1: a switch was pressed: every town looks at once again at who may go.
static func look_again() -> void:
	for tid in towns:
		towns[tid]["changed"] = true
