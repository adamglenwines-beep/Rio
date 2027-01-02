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
static var moments := 0                # FPS2: goes up with each moment of a live day that is worked out: whoever is under way can only have changed then
static var plans := 0                  # H1: goes up when any town's plan changes (the boats read their landings again)
static var back_way := Callable()      # DEMO-EFFORT2: (T, from, to, eff, who) -> the effort of walking back from `to` to `from` (set by the field: PlotField.way_back); unset = the same as the way out
static var both_legs := Callable()     # DEMO-EFFORT3: (T, from, to, effort as the reach of a need counts it) -> [the walk there, the walk back] (set by the field: PlotField.walk_legs)


static func legs(T: Dictionary, from: String, to: String, eff: float) -> Array:
	return both_legs.call(T, from, to, eff) if both_legs.is_valid() else [eff, eff]


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/live_fish.json"))


static func on() -> bool:
	ready()
	return bool(cfg.on) and not off


static func reset() -> void:
	towns = {}
	_ahead = {}
	LiveDay.forget()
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
			if str(ld.get("who", "")) == "shopper" and not ld.has("piece"):   # (O16: who fetches furniture)
				T.shopped[str(ld.fam)] = true
	T.plan = {}                                               # a new day: every boat goes out again
	for ld in T.loads:                                        # L6: the day's hours start again: what is under way keeps its time
		ld.left = float(ld.left) - 24.0
		ld.arrive = float(ld.arrive) - 24.0
		if ld.has("set"):                                       # (O6: a round's own hour)
			ld.set = float(ld.set) - 24.0
	WhoCarries.new_day(T)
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
	GoodsLive.new_day(T)                                      # O11
	var lsize := larder_size()
	for s in plan.get("shoppers", []) + _own_fams(plan):
		var f := str(s.fam) if s is Dictionary else str(s)
		if not T.larder.has(f):
			T.larder[f] = [[lsize, day]]
			T.count.start = int(T.count.start) + lsize
	if NewTime.on:                                            # T2: no meal hour: every family eats at sunrise
		var still := []
		for ld in T.loads:                                    # a shopper still on the way home counts as home
			if str(ld.get("who", "")) == "shopper" and str(ld.get("leg", "")) == "home" and not ld.has("piece"):
				_larder_add(T, str(ld.fam), ld.items)
			else:
				still.append(ld)
		T.loads = still
		sunrise_meal(T)


static func _own_fams(plan: Dictionary) -> Array:
	var out := []
	for L in plan.get("landings", []):
		if not GoodsLive.has(str(L.get("good", "fish"))):       # (O11: a larder is for food)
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
	BoatsLive.kept(T)                                         # O11 step 7


## N1 (28 Dec 2026): in the middle of the day a family got a boat, or its boat went elsewhere and it takes its rod. What it caught this morning is not caught again: whoever had
## his own fish already has it, and what still waits where it was landed goes with the house's landing that there is now.
static func _boat_or_rod(T: Dictionary, was: Array) -> void:
	var had := {}                                              # house -> its families that have had their fish today
	for L in was:
		if bool(L.get("landed", false)) and str(L.get("good", "fish")) == "fish":
			(had.get_or_add(str(L.house).trim_suffix(Angling.MARK), []) as Array).append_array((L.get("own", []) as Array) + (L.get("gave", []) as Array))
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
## other a load goes back to where it came from, and what lay there goes where there is room for it (O11, 29 Dec 2026): other = {good: a place, by its number before the change}, "*" = for every good
## that is not named. What fits nowhere is lost (counted as spoiled). Returns [{good: crates} moved so, {good: crates} lost].
static func place_gone(i: int, instead := -1, other := {}) -> Array:
	var moved := {}
	var lost := {}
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
				for g in StockLive.goods():                          # O11 step 4: what is the town's is not lost. What lay in a store house the stock still counts (StockLive.settle lays it down in another); from a stall it goes back
					var own := _take(T.places[k], 1 << 30, g)
					if not own.is_empty() and kn.begins_with("store:"):
						T.count.shipped = int(T.count.shipped) + _sum(own)
					elif not own.is_empty():
						places[kn] = (places.get(kn, []) as Array) + own
				var left := []
				for b in T.places[k]:
					var g := food_of(b)
					var to := str(other.get(g, other.get("*", "")))
					var into := moved if to != "" else lost
					into[g] = int(into.get(g, 0)) + int(b[0])
					if to != "":
						(places.get_or_add(no.call(to), []) as Array).append(b)
					else:
						left.append(b)
				T.count.spoiled = int(T.count.spoiled) + _sum(left)
				_tell(T, "spoiled", left)
				continue
			if not places.has(kn):
				places[kn] = []
			(places[kn] as Array).append_array(T.places[k])
		T.places = places
		for ld in T.loads + T.get("returns", []):
			var back: bool = str(ld.get("who", "")) == "shopper" and str(ld.get("leg", "")) == "out" and no.call(str(ld.to)) == ""
			ld.to = "stall:gone" if back else to_now.call(str(ld.to))   # (who was going to shop there finds nothing)
			ld.from = to_now.call(str(ld.from))
		Rounds.renumber(T, to_now)                                # O6
		for what in ["waiting", "stuck"]:
			var had: Dictionary = T.get(what, {})
			var now := {}
			for k in had:
				if no.call(str(k)) != "":
					now[no.call(str(k))] = had[k]
			T[what] = now
		WhoCarries.renumber(T, no)
		StoreRules.renumber(T, no)                                # SH1
		var P: Dictionary = T.get("plan", {})                     # (the plan itself is made anew as soon as the day's sum has been; until then)
		if P.is_empty():
			continue
		P["places"] = (P.get("places", []) as Array).map(func(k): return no.call(str(k))).filter(func(k): return k != "")
		P["fallback"] = {}
		Salting.renumber(P, no)
		for li in P.get("links", []):
			li["from"] = no.call(str(li.from))
			li["to"] = no.call(str(li.to))
			if str(li.get("of", "")) != "":                       # (step 6: set aside in that store house)
				li["of"] = no.call(str(li.of))
				li["from"] = "" if li.of == "" else li.from
		P["links"] = (P.get("links", []) as Array).filter(func(li): return li.from != "" and li.to != "")
		for L in P.get("landings", []):
			L["to"] = to_now.call(str(L.get("to", ""))) if str(L.get("to", "")) != "" else ""
			if str(L.to).ends_with(":gone"):
				L["to"] = ""
			if L.has("near"):                                       # (the stalls nearer than that, which get theirs first, have other numbers now too; so have the lists below)
				L["near"] = (L.near as Array).map(func(q): return [q[0], no.call(str(q[1]))] + q.slice(2)).filter(func(q): return q[1] != "")
			if L.has("others"):
				L["others"] = (L.others as Array).map(func(q): return [no.call(str(q[0])), q[1]]).filter(func(q): return q[0] != "")
				L["far"] = (L.far as Array).map(func(q): return [q[0], no.call(str(q[1])), q[2]]).filter(func(q): return q[1] != "")
		for g in P.get("sellers", {}):
			P.sellers[g] = (P.sellers[g] as Array).map(func(k): return no.call(str(k))).filter(func(k): return k != "")
		var caps := {}
		for k in P.get("caps", {}):
			if no.call(str(k)) != "":
				caps[no.call(str(k))] = P.caps[k]
		if P.has("caps"):
			P["caps"] = caps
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
	return [moved, lost]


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
	for b in items:
		var g := food_of(b)
		if held_food(T, key, g) <= 0:                         # (O11: it begins to wait now)
			_moved(T, key, g)
		if GoodsLive.has(g):
			var D := LiveDay.kept(T)
			if D != null and not key.begins_with("store:"):
				D.buy[g] = true
		elif key.begins_with("stall:"):
			T["shop"] = true
	LiveDay.came(T, key)
	T.places[key] = _heaped(T.places.get(key, []), items)
	if StockLive.is_store(key):
		StockLive.moved(T)


## O8 (28 Dec 2026): crates laid down where others lie. Crates of one food and one day are one heap, and so are all crates of a food that never spoils, however old: so
## the lists do not grow longer with every day of kept goods. Oldest first, as before; what never spoils lies last, so that what spoils goes first.
static func _heaped(list: Array, items: Array) -> Array:
	for b in items:
		if int(b[0]) <= 0:
			continue
		var g := food_of(b)
		var same := -1                                          # (most of the time its own heap is the first of its food: then nobody needs to know how long it keeps)
		for i in list.size():
			if food_of(list[i]) == g:
				same = i
				break
		if same >= 0 and int(list[same][1]) == int(b[1]):
			list[same][0] = int(list[same][0]) + int(b[0])
			continue
		if list.is_empty():
			list.append([int(b[0]), int(b[1])] if b.size() < 3 else [int(b[0]), int(b[1]), str(b[2])])
			continue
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


## O11: somebody has just taken some of this good away from here, or the first of it has come: how long it waits is counted from then.
static func _moved(T: Dictionary, key: String, good: String) -> void:
	(T.get_or_add("moved", {}) as Dictionary)[key + "|" + good] = float(T.day) * 24.0 + float(T.hour)


## The hour (of today's hours; below 0 = before today) since which what lies here of a good has waited.
static func since(T: Dictionary, key: String, good: String) -> float:
	return float(T.get("moved", {}).get(key + "|" + good, float(T.day) * 24.0 + float(T.hour))) - float(T.day) * 24.0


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


## The same, the freshest first and none landed before day `from`: seafood that is to be good still when its boat is there.
static func _take_fresh(list: Array, n: int, good: String, from: int) -> Array:
	var out := []
	for i in range(list.size() - 1, -1, -1):
		var b: Array = list[i]
		if n <= 0 or food_of(b) != good or int(b[1]) < from:
			continue
		var t := mini(n, int(b[0]))
		out.append([t, int(b[1])] if b.size() < 3 else [t, int(b[1]), str(b[2])])
		b[0] = int(b[0]) - t
		n -= t
		if int(b[0]) <= 0:
			list.remove_at(i)
	return out


## How many crates of a food lie here that were landed on day `from` or later.
static func held_fresh(T: Dictionary, key: String, good: String, from: int) -> int:
	var n := 0
	for b in T.places.get(key, []):
		if food_of(b) == good and int(b[1]) >= from:
			n += int(b[0])
	return n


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


## Will anything happen in this town when its day moves on to `hour`?
static func due(T: Dictionary, hour: float) -> bool:
	return T.has("half") or T.get("changed", true) or T.get("next", INF) <= hour or not RealCarry.on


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
## O11: in a window a moment that takes long (dawn: every family sets out at once) goes on in the next picture, at the same hour (slice_until, set by field_daily._live_hours; 0 = all in one go).
## It stops only between two parts of it, and what is done is not looked at again, so the day is the same either way.
static var slice_until := 0
static func _over() -> bool:
	return slice_until > 0 and Time.get_ticks_usec() >= slice_until


static func _advance_events(T: Dictionary, hour: float) -> void:
	if T.has("half"):                                         # the rest of the last picture's moment
		if _go_on(T, float(T.hour)):
			return
	if bool(T.get("changed", true)) and float(T.hour) <= hour:   # a new day or a new plan: look at once
		var was := LiveDay.kept(T)
		var N := LiveDay.of(T, was == null or not was.made_now)  # (StockLive.settle may have made it a moment ago)
		N.made_now = false
		T["changed"] = false
		T["shop"] = true
		if _over():                                           # (in a window: all that is known of the day has just been put together, which is enough for this picture)
			T["half"] = true
			return
		if _go_on(T, float(T.hour), N):
			return
	if float(T.get("next", INF)) <= hour:
		var D := LiveDay.of(T)
		var dawn := float(Coin.cfg.day.dawn_hour)
		var noon := float(RealCarry.cfg.fish.others_from_hour)
		var guard := 0
		while float(T.next) <= hour and guard < 20000:
			guard += 1
			var t := float(T.next)
			T.hour = t
			if absf(t - dawn) < 0.0001 or absf(t - noon) < 0.0001:
				T["shop"] = true
			if _go_on(T, t, D):
				return
	T.hour = maxf(float(T.hour), hour)


## One moment, or the rest of it. Returns whether some of it is left for the next picture.
static func _go_on(T: Dictionary, t: float, D: LiveDay = null) -> bool:
	if D == null:
		D = LiveDay.of(T)
	if _moment(T, t, D):
		T["half"] = true
		return true
	T.erase("half")
	T["next"] = D.next(t)
	return false


## RC3: one moment of the day with Real carrying. O11 step 1: only where something has changed since the last one (D, LiveDay).
static func _moment(T: Dictionary, t: float, D: LiveDay) -> bool:
	moments += 1
	var P: Dictionary = T.plan
	var day := int(T.day)
	D.new_moment()
	D.clock(t)
	if t >= D.works_next:
		WorksLive.moment(T, t, D)                                  # O11 steps 5, 6, 7: what works, building sites and boats do at hours of their own
	BuildLive.moment(T, t, D)
	BoatsLive.moment(T, t, D)
	if not D.piece_hours.is_empty():
		Furniture.moment(T, t, D)                                # O16
	# 1. boats land where they park; the family keeps its own share first
	if t >= D.lands_next:
		D.lands_next = INF
		for e: LiveDay.Land in D.landings:
			if bool(e.L.get("landed", false)):
				continue
			var h := lands(e.L)
			if t < h:
				D.lands_next = minf(D.lands_next, h)
				continue
			_land(T, e.L, day)
			D.look[e.key] = true
			D.look[e.to] = true                                  # (nothing more may be coming there)
	# 1b. RC1: fish (O9: all seafood) spoils at a fixed hour, the day after it was landed (one check a day for each place, no timers)
	if not T.has("spoil_checked") and t >= float(RealCarry.cfg.fish.spoil_hour):
		T["spoil_checked"] = true
		Salting.night(T)                                       # O7: what the salting houses have by now is saved
		_spoils(T, day - int(RealCarry.cfg.fish.spoil_days))
		D.look_everywhere()
	# 2. loads arrive; the carrier walks back empty-handed, and is seen doing it
	if D.due:
		D.due = false
		var all: Array = T.loads
		var over := PackedInt32Array()
		for i in all.size():
			var ld: Dictionary = all[i]
			if ld.arrive > t:
				continue
			D.look[str(ld.to)] = true
			D.look[str(ld.from)] = true
			var carried: bool = ld.who != "shopper"
			if carried:
				D.road(ld.to, ld.items, -1)
			if _arrive(T, ld):
				D.sent(float(ld.arrive))
				if carried:
					D.road(ld.to, ld.items)                          # (it goes on to another place)
				continue
			over.append(i)
			if carried:
				var back := float(T.busy.get(str(ld.carrier), float(ld.arrive)))
				var home := {"from": str(ld.to), "to": str(ld.from)} if not ld.has("round") else Rounds.home_from(T, ld)   # (O6: after the last stop of a round)
				if back > float(ld.arrive) and not home.is_empty():
					(T.get_or_add("returns", []) as Array).append({"who": str(ld.who), "carrier": str(ld.carrier), "from": home.from, "to": home.to, "left": float(ld.arrive), "arrive": back, "n": 0})
		for i in range(over.size() - 1, -1, -1):
			all.remove_at(over[i])
	if D.back:                                                # walks back that are over are dropped
		D.back = false
		var walks: Array = T.get("returns", [])
		for i in range(walks.size() - 1, -1, -1):
			if walks[i].arrive <= t:
				walks.remove_at(i)
	var light := day_time(t)                                  # T2: no new trip after dusk
	# 3, 4. who can set off does: O11: food first, then building materials, then the rest; each time from the makers, then from the store houses. A place where something changes meanwhile is looked at once more
	var guard := 0
	while light and (guard == 0 or not D.look.is_empty() or not D.half.is_empty()) and guard < 200:   # (once in any case: the salting houses open by the hour)
		guard += 1
		var now := D.look
		var first := 1
		if D.half.is_empty():
			D.look = {}
			if D.rounds:
				now = D.with_neighbours(now)                          # O6
		else:                                                    # (the last picture stopped before the goods of this class)
			now = D.half.now
			first = D.half.cls
			D.half = {}
		var here := D.landings_at(now, t)                           # (step 5: only what starts at these places is gone through, not every way of the town three times a moment; and of that only where something lies)
		var ways := D.links_at(now, t)
		var salt: bool = not D.salts.is_empty() and (t >= D.salt_from or D.salts.keys().any(func(k): return now.has(k)))
		if here.is_empty() and ways.is_empty() and not salt:
			continue                                              # (nearly half of all looks end here)
		for cls in range(first, 4):
			# the family (or its mule) carries what was landed to the drop-off; the fullest goes first
			for e in here:
				if _in_turn(D, e.cls, e.moved_key, cls, t):
					_boat_leg(T, e, D, t)
			if cls == 1 and salt:
				# O7: late in the day the leftovers go to the salting houses, before anything else is carried; families choose first
				var marks := D.look
				D.look = now.duplicate()                           # (Salting looks at the same places)
				if Salting.open(T, t):
					if bool(T.get("shop", true)) and _shop_new(T, P, t):
						D.half = {"now": now, "cls": 1}
						D.look = marks
						return true
					Salting.collect(T, t, D)
				Salting.bring(T, t, D)                             # first of all last night's salted fish goes to a store house (O7)
				for k in now:
					D.look.erase(k)
				D.look.merge(marks)
			# store houses send on to their stalls: the mules given to them, else the town's people
			if not ways.is_empty():
				_store_legs(T, t, D, ways, cls)
			if cls < 3 and _over():
				D.half = {"now": now, "cls": cls + 1}
				return true
	# 5. a family goes shopping: looked at again only when goods have reached a stall, at dawn, at noon, or with a new plan
	if light and bool(T.get("shop", true)) and _shop_new(T, P, t):
		return true
	# 6. O11: from noon on whoever has none yet buys firewood, wine and the like without a walk
	if light and GoodsLive.from_noon(t):
		for g in D.buy.keys():
			GoodsLive.rest_of(T, D, g)
			D.buy.erase(g)
			if _over():
				return true
	return false


## O11: is it the turn of this good at this place (cls: of these goods)? What has waited here a whole day moves up one class. own: the good's own class; key: "place|good".
static func _in_turn(D: LiveDay, own: int, key: String, cls: int, t: float) -> bool:
	if own == cls:
		return cls == 1 or not D.waited(key, t)
	return own == cls + 1 and D.waited(key, t)


## A boat lands (or a house has made its goods).
static func _land(T: Dictionary, L: Dictionary, day: int) -> void:
	L["landed"] = true
	OwnFood.share(T, L)                                       # FOOD1: a family that wants other food today sends its own crate on with the rest
	var own: Array = L.get("own", [])
	var lg := str(L.get("good", "fish"))
	if GoodsLive.has(lg):                                     # O11
		GoodsLive.own(T, L)
	else:
		for f in own:
			_larder_add(T, str(f), [[1, day] if lg == "fish" else [1, day, lg]])
	if L.has("stock"):                                        # O11 step 4: a day's work in stone, timber and the like: as much as there is room for at his door
		L.n = StockLive.made(T, L)
	T.count.caught = int(T.count.caught) + int(L.n) + own.size()
	_tell_landed(T, L)
	_put(T, str(L.to) if bool(L.get("there", false)) else "land:" + str(L.house), [[int(L.n), day] if lg == "fish" else [int(L.n), day, lg]])   # (K3: there = it lies in the store house already)


## RC1: the fish that was landed on day `last` or before is thrown away, wherever it lies.
static func _spoils(T: Dictionary, last: int) -> void:
	for key in T.places.keys():
		var keep2 := []
		for b in T.places[key]:
			if (RealCarry.cfg.fish.foods as Array).has(food_of(b)) and int(b[1]) <= last:   # (O9: all seafood)
				T.count.spoiled = int(T.count.spoiled) + int(b[0])
				_tell(T, "spoiled", [b])
				var sa2: Dictionary = T.get_or_add("spoiled_at", {})
				sa2[str(key).get_slice(":", 0)] = int(sa2.get(str(key).get_slice(":", 0), 0)) + int(b[0])
			else:
				keep2.append(b)
		T.places[key] = keep2


## The same in fixed steps, without Real carrying (the switch in the Test tools).
static func _step(T: Dictionary, t: float) -> void:
	var P: Dictionary = T.plan
	# 1. boats land where they park; the family keeps its own share first
	for L in P.get("landings", []):
		if not bool(L.get("landed", false)) and t >= lands(L):
			_land(T, L, int(T.day))
	# 2. loads arrive
	var still := []
	for ld in T.loads:
		if float(ld.arrive) > t or _arrive(T, ld):
			still.append(ld)
	T.loads = still
	# 3. person 1 of each fishing house carries the catch from the landing to the drop-off, 3 at a time
	for L in (P.get("landings", []) if not (NewTime.on and not day_time(t)) else []):   # T2: no new trip after dusk
		var key := "land:" + str(L.house)
		if held(T, key) <= 0:
			continue
		if is_inf(float(L.eff)) or str(L.get("to", "")) == "":
			T.stuck[key] = str(cfg.words.no_way)
			continue
		T.stuck.erase(key)
		var who := "p1:" + str(L.house)
		if not WhoCarries.is_free(T, who, t):
			continue
		_send(T, _take(T.places[key], load_of("person")), key, str(L.to), float(L.eff), "person", who, t, {"at": L.at})
	# 4. store houses send on to their stalls: mules and carts wait for a full load, porters take 3
	if not (NewTime.on and not day_time(t)):
		_store_runs(T, t)
	# 5. person 2 of each family walks to its stall and back with one crate, once a day, when the larder has room
	if NewTime.on:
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


## RC2, RC4: what was landed goes to its drop-off: the mules given to this house, or the family (e: LiveDay.landings; WhoCarries decides who).
## O11: what the neighbours fetch at his door (keep) stays; the town helps when nobody has come for a while.
static func _boat_leg(T: Dictionary, e: LiveDay.Land, D: LiveDay, t: float) -> void:
	var L := e.L
	var n: int = D.have(e.key)[""] - e.keep
	if e.to_heap:
		n = mini(n, StockLive.room_at(T, e.to, e.good))           # (O11 step 4: the loose heap is small)
	if n <= 0:
		return
	if is_inf(float(L.eff)) or e.to == "":
		T.stuck[e.key] = str(cfg.words.no_way)
		return
	T.stuck.erase(e.key)
	var rest := 0                                              # what a stall on the way still needs: nobody carries that past it
	for s in e.near:
		if n > rest:
			rest += _to_the_near(T, e, s, n - rest, D, t)
			n = D.have(e.key)[""] - e.keep
	n -= rest
	var must := 0
	if e.limited and n > 0 and not WhoCarries.any_free(T, e.groups, t):   # (nobody could go anyway: he is asked again when somebody is free)
		return
	if e.limited and n > 0:                                    # SH1: what the store house takes, and only full loads
		var stops := StoreRules.door_full(T, D, e)
		var open := StoreRules.room(T, D, e.to, e.good, stops)
		if open <= 0:
			_elsewhere(T, e, n, D, t, stops)
			return
		rest = maxi(rest, D.have(e.key)[""] - e.keep - open)
		n = mini(n, open)
		must = _must(T, D, e.key, e.to, e.good, n, stops, t)
	while n > 0 and WhoCarries.any_free(T, e.groups, t):
		var helped: bool = t - since(T, e.key, e.good) >= float(GoodsLive.cfg().help_after_h) - 0.0001
		var more := Rounds.beside_land(T, D, e) if D.rounds and Rounds.roomy(e.groups, n, T.busy, t) else []   # O6: a neighbour's goods may go along
		var c := WhoCarries.choose(T, e.groups, n, not bool(L.get("landed", false)), t, helped, null, "", "", more, must)
		if c == null:
			if must > 0:
				D.waits_for(e.to, e.good, e.key)
			return
		if not more.is_empty():
			var got := Rounds.share_out(D, e, more, c, mini(n, c.room), n, Callable())
			if got.size() > 1:
				var by := got.map(func(q): return _take(T.places[q[0].key], int(q[1])))
				Rounds.send(T, D, got, by, c.kind, WhoCarries.first_free(T, c, t), t)
				n = D.have(e.key)[""] - e.keep
				if e.limited:
					for q in got:
						StoreRules.sent(T, D, e.to, q[0].good)
					n = mini(n, StoreRules.room(T, D, e.to, e.good, StoreRules.door_full(T, D, e)))
				continue
		_send(T, _take(T.places[e.key], mini(n, c.room)), e.key, e.to, float(L.eff if c.kind != "cart" else L.get("eff_cart", L.eff)), c.kind, WhoCarries.first_free(T, c, t), t, {"at": L.at})
		n = D.have(e.key)[""] - e.keep - rest
		if e.limited:
			StoreRules.sent(T, D, e.to, e.good)
		if e.to_heap:
			n = mini(n, StockLive.room_at(T, e.to, e.good))


## SH1: must the carrier who fills this store house be full (WhoCarries.choose: must)?
static func _must(T: Dictionary, D: LiveDay, from: String, store: String, good: String, n: int, stops: bool, t: float) -> int:
	return 0 if StoreRules.part(T, D, from, store, good, stops, t) else 2 if n >= load_of("person", good) else 1


## SH1: the store house these n crates are meant for takes no more of them now: the next nearest that does, else the stalls that sell it, as much as their families still want. Else they wait: at the maker's door,
## in the boat.
static func _elsewhere(T: Dictionary, e: LiveDay.Land, n: int, D: LiveDay, t: float, stops: bool) -> void:
	for o in e.others:
		var open := StoreRules.room(T, D, o[0], e.good, stops)
		if open > 0:
			n = mini(n, open)
			var must := _must(T, D, e.key, o[0], e.good, n, stops, t)
			while n > 0 and WhoCarries.any_free(T, e.groups, t):
				var c := WhoCarries.choose(T, e.groups.filter(func(g): return g.kind != "cart" and not WhoCarries.is_given(g)), n, not bool(e.L.get("landed", false)), t, t - since(T, e.key, e.good) >= float(GoodsLive.cfg().help_after_h) - 0.0001, null, "", "", [], must)
				if c == null:
					break
				var k := mini(n, c.room)
				_send(T, _take(T.places[e.key], k), e.key, o[0], float(o[1]), c.kind, WhoCarries.first_free(T, c, t), t, {"at": e.L.at})
				StoreRules.sent(T, D, o[0], e.good)
				n -= k
			D.waits_for(o[0], e.good, e.key)
			break
		StoreRules.waits(T, D, o[0], e.good, e.key)
	for s in e.far:
		if n <= 0:
			break
		n -= maxi(0, _went_near(T, e, s, n, D, t))
	while n > 0 and not e.far.is_empty() and WhoCarries.any_free(T, e.groups, t):   # what is left goes to the stall that has least of it, as the store houses send it on without a bound too
		var best := []
		for s in e.far:
			var has: int = D.have(s[1]).get(e.good, 0) + D.on_road(s[1] + "|" + e.good)
			if _cap_left(T, s[1], e.good, "sent") > 0 and (best.is_empty() or has < int(best[0])):
				best = [has, s]
		if best.is_empty():
			break
		var c := WhoCarries.choose(T, e.groups.filter(func(g): return g.kind != "cart" and not WhoCarries.is_given(g)), n, not bool(e.L.get("landed", false)), t, t - since(T, e.key, e.good) >= float(GoodsLive.cfg().help_after_h) - 0.0001)
		if c == null:
			break
		var k := mini(mini(n, c.room), _cap_left(T, best[1][1], e.good, "sent"))
		_cap_note(T, best[1][1], e.good, "sent", k)
		_send(T, _take(T.places[e.key], k), e.key, best[1][1], float(best[1][0]), c.kind, WhoCarries.first_free(T, c, t), t, {"at": e.L.at})
		n -= k
	StoreRules.waits(T, D, e.to, e.good, e.key)


static func _went_near(T: Dictionary, e: LiveDay.Land, s: Array, n: int, D: LiveDay, t: float) -> int:
	var was: int = D.have(e.key)[""]
	_to_the_near(T, e, s, n, D, t)
	return was - D.have(e.key)[""]


## O11: up to n crates of a landing go to a stall that is nearer than the store house they are meant for, if it needs them: what its families still want today; and of goods that keep, a day's sale more, so
## that it need not come back from the store house in the morning (but not while another stall that sells it has too little for today). Returns how many it still needs of those n that nobody is free to bring.
static func _to_the_near(T: Dictionary, e: LiveDay.Land, near: Array, n: int, D: LiveDay, t: float) -> int:
	var stall: String = near[1]
	var want := near_want(T, e, stall, D)
	if want <= 0 or (near[3] as Array).is_empty():             # (O12: he lets nobody go there: then nothing is kept back for it)
		return 0
	want = mini(n, maxi(want, load_of("person", e.good)))       # (nobody walks for one crate when he can carry three)
	var crew: Array = near[3]
	while want > 0 and WhoCarries.any_free(T, crew, t):
		var helped: bool = t - since(T, e.key, e.good) >= float(GoodsLive.cfg().help_after_h) - 0.0001
		var c := WhoCarries.choose(T, crew, want, not bool(e.L.get("landed", false)), t, helped)
		if c == null or c.kind == "cart" and is_inf(float(near[2])):
			break
		var k := mini(want, c.room)
		_cap_note(T, stall, e.good, "sent", k)
		_send(T, _take(T.places[e.key], k), e.key, stall, float(near[0] if c.kind != "cart" else near[2]), c.kind, WhoCarries.first_free(T, c, t), t, {"at": e.L.at})
		want -= k
	return want


## How many crates of what lies at a maker's door this nearer stall wants of it now (0 = none).
static func near_want(T: Dictionary, e: LiveDay.Land, stall: String, D: LiveDay) -> int:
	var need: Array = D.needs(stall, e.good)
	var there: int = D.have(stall).get(e.good, 0) + D.on_road(stall + "|" + e.good)
	var want: int = need[0] - there
	if want < int(need[1]) + int(need[0]) - there and _keeps(e.good) and not (T.plan.get("sellers", {}).get(e.good, []) as Array).any(func(o): return o != stall and D.have(o).get(e.good, 0) + D.on_road(o + "|" + e.good) < int(D.needs(o, e.good)[0])):
		want = int(need[0]) + int(need[1]) - there
	want = mini(want, _cap_left(T, stall, e.good, "sent"))
	return maxi(0, want)


## Does this good keep from one day to the next? (Seafood does not.)
static func _keeps(good: String) -> bool:
	return not (RealCarry.cfg.fish.foods as Array).has(good)


## RC2, RC4: store houses send on to the stalls they supply by the same rule: the mules given to the store house, else the town's porters; a town's carts too where the lane has no steps. The stall in
## most need first. Everyone who may go goes now, not one an event; each trip leaves less behind, so it ends. from: the ways that start where something has changed; cls: only the goods whose turn it is (O11).
static func _store_legs(T: Dictionary, t: float, D: LiveDay, from: Array[LiveDay.Way], cls: int) -> void:
	var ways: Array[LiveDay.Way] = []
	for e in from:
		if (e.cls == cls or e.cls == cls + 1) and WhoCarries.any_free(T, e.groups, t) and _in_turn(D, e.cls, e.moved_key, cls, t) and _link_goes(T, e, D, t) != null:
			ways.append(e)
	var wait := {}
	while not ways.is_empty():
		var rank := []
		if ways.size() == 1:
			rank.append([0, 0, 0])
		else:
			for i in ways.size():
				var e := ways[i]
				if e.turn >= 0:
					rank.append([e.turn, e.no, i])                       # (step 6: of the building sites the one begun first)
					continue
				var k := e.to_key
				if not wait.has(k):
					wait[k] = GoodsLive.want_at(T, e.to, e.good) if D.sold.has(e.good) else int(D.short().get(e.to, 0))
				rank.append([D.have(e.to).get(e.good, 0) - int(wait[k]), e.no, i])
			rank.sort()
		for r in rank:
			var e: LiveDay.Way = ways[r[2]]
			var c := _link_goes(T, e, D, t)
			if c == null:
				continue
			if D.rounds and _goes_round(T, D, e, c, wait, t):   # O6
				if e.turn >= 0:
					break
				continue
			var items := []
			var n := 0
			for g in e.goods:
				if n < e.most:
					items.append_array(_take(T.places[e.from], e.most - n, g) if e.fresh < 0 else _take_fresh(T.places[e.from], e.most - n, g, e.fresh))
					n = _sum(items)
			if items.is_empty():
				continue
			_cap_note(T, e.to, e.good, "sent", n)
			StockLive.sent(T, e, items)
			_send(T, items, e.from, e.to, e.eff if not WhoCarries.rolls(c.kind) else e.eff_cart, c.kind, WhoCarries.first_free(T, c, t), t, {"own": true} if e.own and c.help else {})
			if not e.cap.is_empty():                                # (what one trip takes of a market's most for the day counts for the other store houses too)
				for o in D.links:
					if o.from != e.from and not o.cap.is_empty() and str(o.cap.market) == str(e.cap.market) and str(o.cap.good) == str(e.cap.good):
						D.look[o.from] = true
			if e.turn >= 0:                                         # (step 6: the site begun first gets all it can before the next one: in turns each would have half)
				break
		var still: Array[LiveDay.Way] = []
		for e in ways:
			if _link_goes(T, e, D, t) != null:
				still.append(e)
		ways = still


## O6: he takes something else along: a round. Returns false when it is an ordinary trip after all.
static func _goes_round(T: Dictionary, D: LiveDay, e: LiveDay.Way, c: WhoCarries.Crew, wait: Dictionary, t: float) -> bool:
	if c.help:
		return false
	var lacks := func(o: LiveDay.Way) -> int:                   # how many crates that place lacks at this moment
		if o.fill >= 0:
			return wanted(T, o, D)
		if not wait.has(o.to_key):
			wait[o.to_key] = GoodsLive.want_at(T, o.to, o.good) if D.sold.has(o.good) else int(D.short().get(o.to, 0))
		return int(wait[o.to_key]) - D.have(o.to).get(o.good, 0) - D.on_road(o.to_key)
	var lack: int = lacks.call(e)
	if e.more.is_empty() and lack > 0 and lack < e.most:       # (he would be full with this alone, but it lacks less than that: what others lack goes first)
		e.more = Rounds.beside(T, D, e, lack)
	if e.more.is_empty():
		return false
	var got := Rounds.share_out(D, e, e.more, c, e.most, D.have(e.from).get(e.good, 0) - e.leave, lacks)
	if got.size() < 2:
		return false
	var items := []
	for q in got:
		var o: LiveDay.Way = q[0]
		items.append(_take(T.places[o.from], int(q[1]), o.good) if o.fresh < 0 else _take_fresh(T.places[o.from], int(q[1]), o.good, o.fresh))
		_cap_note(T, o.to, o.good, "sent", int(q[1]))
		StockLive.sent(T, o, items[-1])
		if not o.cap.is_empty():                                 # (as in _store_legs)
			for p in D.links:
				if p.from != o.from and not p.cap.is_empty() and str(p.cap.market) == str(o.cap.market) and str(p.cap.good) == str(o.cap.good):
					D.look[p.from] = true
	Rounds.send(T, D, got, items, c.kind, WhoCarries.first_free(T, c, t), t)
	return true


## Whom this way from a store house to a stall sends now (the first of this group), null = nobody; and how much he takes at most (e.most).
static func _link_goes(T: Dictionary, e: LiveDay.Way, D: LiveDay, t: float) -> WhoCarries.Crew:
	if is_inf(e.eff) or not WhoCarries.any_free(T, e.groups, t):
		return null
	var n := wanted(T, e, D)
	if n <= 0:
		return null
	var all: bool = e.supply and n < D.have(e.from).get(e.good, 0)   # (step 5: no more than that is wanted there, so nobody waits for more to come)
	var helped: bool = (not e.own or t >= WorksLive.fetch_hour(T, e.wait, e.good) - 0.0001) and (not e.late or t >= BoatsLive.fetch_hour(T, e.from, e.good) - 0.0001)   # (step 7: late = it has lain on the quay for so long)
	e.more = Rounds.beside(T, D, e, n) if D.rounds and Rounds.roomy(e.groups, n, T.busy, t) else []   # O6: what else he could take along
	var c := WhoCarries.choose(T, e.groups, n, false, t, helped, null if all else D, e.from, e.good, e.more, _must(T, D, e.from, e.to, e.good, n, false, t) if e.limited else 0)
	if c != null:
		e.most = mini(c.room, _cap_free(T, e.cap, "sent") if e.fill < 0 and not e.limited else n)
	return c


## How many crates this way has to bring now.
static func wanted(T: Dictionary, e: LiveDay.Way, D: LiveDay) -> int:
	var there := D.have(e.from)
	var n := 0
	for g in e.goods:
		n += there.get(g, 0) - e.leave - (int(T.waiting.get(e.from + "|" + g, 0)) if e.fill >= 0 else 0)   # (step 7: what the neighbours or a shopper on the way have a claim to)
	if n <= 0:
		return 0
	if e.spill != "" and StoreRules.room(T, D, e.spill, e.good, true) > 0:   # TRADE1: straight from the quay to a stall only while the store house on the way has no room
		return 0
	if e.limited:                                              # SH1: from a quay, the heap, a building site to a store house
		n = mini(n, StoreRules.room(T, D, e.to, e.good, true))
		if n <= 0:
			StoreRules.waits(T, D, e.to, e.good, e.from)
			return 0
	if not e.cap.is_empty():
		n = mini(n, _cap_free(T, e.cap, "sent"))                  # K3: no more than its market may sell in a day
	if e.fill >= 0:                                            # O11 step 4: plain cloth, luxuries, salted fish: the stall is filled up to so many, the rest stays in the stock
		n = mini(n, maxi(0, e.fill - D.have(e.to).get(e.good, 0) - D.on_road(e.to_key)))   # (StockLive.wanted)
		if n <= 0:
			D.sated[e.to_key] = true                               # (step 5: all that is wanted there lies there or is on its way: not asked again until something changes)
		if n > 0 and e.fresh >= 0:
			n = mini(n, held_fresh(T, e.from, e.good, e.fresh))
		if n > 0 and e.keep_back > 0:                            # step 5: what the player keeps back stays
			n = mini(n, StockLive.spare(T, e.good, e.keep_back))
	return n


## K3 (26 Dec 2026): A1's cap: how many more crates this stall's market may get ("sent") or sell ("sold") today; no cap = as many as you like.
static func _cap_left(T: Dictionary, stall: String, good: String, what: String) -> int:
	var caps: Dictionary = T.plan.get("caps", {})
	return 1 << 30 if caps.is_empty() else _cap_free(T, caps.get(stall + "|" + good, {}), what)


static func _cap_free(T: Dictionary, c: Dictionary, what: String) -> int:
	if c.is_empty():
		return 1 << 30
	return maxi(0, int(c.most) - int(T.get("capped", {}).get("%s|%s|%s" % [what, str(c.market), str(c.good)], 0)))


static func _cap_note(T: Dictionary, stall: String, good: String, what: String, n: int) -> void:
	var caps: Dictionary = T.plan.get("caps", {})
	if caps.is_empty():
		return
	var c: Dictionary = caps.get(stall + "|" + good, {})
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
			"left": t, "arrive": t + _hours(float(S.get("eff_walk", S.eff)), "person", t), "eff": float(S.eff), "eff_home": float(S.get("eff_home", S.eff)), "fam": f, "leg": "out"})


## T2/T3/T5/T6: the shopping with the new time. Who goes first: an empty larder, then those on their spare, then the
## rest; among equals the family that ate the fewest kinds lately. A family that still has a crate leaves a stall's
## crates to the empty larders of that stall. Each picks the food its variety needs most, else the nearest. Free crates
## are counted once a step.
## O11: returns whether it had to stop halfway (_over); T.shop says whether there is anything left to look for.
static func _shop_new(T: Dictionary, P: Dictionary, t: float) -> bool:
	T["shop"] = false
	if not day_time(t):
		return false                                          # T2: no new trip after dusk
	var D := LiveDay.of(T)
	var all := D.waiting()
	var free := PackedInt32Array()                             # for each stall: crates that nobody has set out for
	var freeg := PackedInt32Array()                            # and for each food there
	free.resize(D.stalls.size())
	freeg.resize(D.kinds.size())
	var any := false
	for i in D.stalls.size():
		var k := D.stalls[i]
		var quay := k.begins_with("quay:")                        # (step 7: food that nobody fetches from the quay)
		var n_all := 0
		for b: Array in T.places.get(k, []):
			var g: String = b[2] if b.size() > 2 else "fish"
			if D.sold.has(g) or quay and not (T.get("quay_open", {}) as Dictionary).has(k + "|" + g):
				continue                                          # (O11: bought on the same walk: GoodsLive)
			var kn: int = D.kind_no.get(k + "|" + g, -1)
			if kn >= 0:
				freeg[kn] += int(b[0])
			n_all += int(b[0])
		if n_all > 0:
			free[i] = n_all - int(T.waiting.get(k, 0))
			any = any or free[i] > 0
	if not any:
		return false
	var caps := not (P.get("caps", {}) as Dictionary).is_empty()
	var stall_of := PackedInt32Array()                         # (for each food: its stall)
	for i in D.kinds.size():
		var K: Array = D.kinds[i]
		stall_of.append(K[0])
		freeg[i] = 1 << 30 if K[1] == "" else freeg[i] - int(T.waiting.get(K[2], 0))
	var early := RealCarry.on and t < float(RealCarry.cfg.fish.others_from_hour)
	var cand := PackedInt64Array()                             # who may go: who goes first (an empty larder first, then who ate the fewest foods lately), then the plan's order
	var full := false                                          # (somebody among them still has a crate; and somebody has none)
	var none := false
	var empties := PackedInt32Array()                          # for each stall: the families with an empty larder that may come there
	empties.resize(D.stalls.size())
	for i in all.size():
		var s := all[i]
		if not s.wants or not s.way or early and not s.first:
			continue                                          # a family with other food leaves the fish to those without until noon
		cand.append((s.n * 10 + s.ate) * 100000 + i)
		if s.n == 0:
			none = true
			for o in s.at:
				empties[o] += 1
		else:
			full = true
	# is there anything for anybody? (most looks end here)
	var some := false
	for k in freeg.size():
		var i := stall_of[k]
		if free[i] > 0 and freeg[k] > 0 and (none or full and mini(free[i], freeg[k]) > empties[i]) and (not caps or _kind_left(T, D.kinds[k]) > 0):
			some = true
			break
	if not some:
		return false
	cand.sort()
	var gone := 0
	for c in cand:
		if gone >= 10 and _over():
			T["shop"] = true
			return true
		var s := all[c % 100000]
		var options := _options(s.S)
		var want: Variant = null                              # (T6: worked out when there is something to choose)
		var best := -1
		var best_rank := 1e18
		var one := -1                                          # (as long as there is only one choice nothing needs to be compared)
		for j in s.kind.size():
			var i := s.at[j]
			if free[i] <= 0:
				continue
			var k := s.kind[j]
			var keep_for := empties[i] if s.n > 0 else 0         # one that still has a crate leaves those to the empty larders of that stall
			if free[i] <= keep_for or freeg[k] <= keep_for or caps and _kind_left(T, D.kinds[k]) <= 0:
				continue
			if one == -1:
				one = j
				continue
			if want == null:
				want = OwnFood.wants(T, s.S, wanted_foods(T, s.fam))
				best_rank = _rank_of(options[one], want)
				best = one if best_rank < 1e18 else -1
				best_rank = minf(best_rank, 1e18)
			var rank := _rank_of(options[j], want)
			if rank < best_rank:
				best_rank = rank
				best = j
		if want == null and one >= 0 and float(options[one].eff) < 1e17:
			best = one
		if best < 0:
			continue
		var pick: Dictionary = options[best]
		var f := s.fam
		var sk2 := str(pick.stall)
		var g2 := str(pick.get("good", ""))
		if s.n == 0:
			for o in s.at:
				empties[o] = maxi(0, empties[o] - 1)
		free[s.at[best]] -= 1
		T.waiting[sk2] = int(T.waiting.get(sk2, 0)) + 1
		if g2 != "":
			var k2 := sk2 + "|" + g2
			freeg[s.kind[best]] -= 1
			T.waiting[k2] = int(T.waiting.get(k2, 0)) + 1
		T.shopped[f] = true
		if caps:
			_cap_note(T, sk2, g2, "sold", 1)
		var there := t + _hours(float(pick.get("eff_walk", pick.eff)), "person", t)   # DEMO-EFFORT3: the whole of the walk, climb and all
		T.loads.append({"id": _id(T), "who": "shopper", "carrier": "p2:" + f, "n": 0, "items": [], "from": "home:" + f, "to": sk2,
			"left": t, "arrive": there, "eff": float(pick.eff), "eff_home": float(pick.get("eff_home", pick.eff)), "fam": f, "leg": "out", "good": g2})
		OneDay.note(T, T.loads[-1])
		D.sent(there)
		D.family_changed(f)
		gone += 1
	return false


static func _rank_of(o: Dictionary, want: Array) -> float:
	var g := str(o.get("good", ""))
	var wi: int = want.find(g)
	return float(o.eff) + (0.0 if g == "" or wi < 0 else -1e9 + wi * 1e6)


## How many more crates of this food this stall's market may sell today (LiveDay.kinds; _cap_free).
static func _kind_left(T: Dictionary, K: Array) -> int:
	return 1 << 30 if K[3] < 0 else maxi(0, K[3] - int(T.get("capped", {}).get(K[4], 0)))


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
	var all: Array = T.larder.get(f, [])
	if all.size() == 1 and int(all[0][0]) > 0:                # (nothing to choose)
		return food_of(all[0])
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
	return _larder_n(T, f) * 10 + _kinds_eaten(T, f)


static func _kinds_eaten(T: Dictionary, f: String) -> int:
	var u := {}
	for g in T.get("ate_log", {}).get(f, []):
		u[g] = true
	return u.size()


## T5: a shopper's choices: [{"stall", "eff", "good"}] (the old plans name one stall and any food). DEMO-EFFORT3: "eff" = how near it counts as (held to the need's reach), for choosing;
## "eff_walk", "eff_home" = the effort of the walk there and of the walk home, which take the time (without them: eff).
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
	for g in lg:                                              # then the ones eaten longest ago
		if not out.has(g):
			out.append(g)
	return out


## T5: take `n` crates of a food from a town's stores, then its stalls (boat routes and the trade post took them).
static func ship_food(T: Dictionary, good: String, n: int) -> int:
	var got := 0
	for pass_k in ["store:", "stall:"] + (["land:"] if GoodsLive.has(good) else []):   # (O11: and what lies at a maker's door)
		for key in T.places.keys():
			if got >= n or not str(key).begins_with(pass_k):
				continue
			var took := _take(T.places[key], n - got, good)
			_tell(T, "route_out", took)
			got += _sum(took)
	LiveDay.touched(T)
	T.count.shipped = int(T.count.shipped) + got
	return got


static func _id(T: Dictionary) -> int:
	T.next_id = int(T.next_id) + 1
	return int(T.next_id)


static func _send(T: Dictionary, items: Array, from: String, to: String, eff: float, who: String, carrier: String, t: float, more := {}) -> void:
	if items.is_empty():
		return
	var h := _hours(eff, who, t)
	var until := (t + h + _hours(back_eff(T, from, to, eff, who), who, t + h)) if NewTime.on else t + h * 2.0   # DEMO-EFFORT2: the way back takes its own time
	WhoCarries.goes(T, carrier, until, WhoCarries.counts(who, _sum(items), food_of(items[0])))                         # busy until it is back
	set_off(T, items, from, to, eff, who, carrier, t, t + h, until, more)


## DEMO-EFFORT2 (2 Jan 2027): the effort of walking back empty from `to` to `from` after a trip of `eff` the other way (households.json effort.down: going down
## costs only its metres). Without the field (tests of the rules alone): `eff`, the same as the way out.
static func back_eff(T: Dictionary, from: String, to: String, eff: float, who: String) -> float:
	if not back_way.is_valid():
		return eff
	var e = back_way.call(T, from, to, eff, who)
	return float(e) if e is float and not is_nan(e) else eff


## One load is on the road from now on. (O6: a round has one for each stop; first = the first of them, which counts as the trip.)
static func set_off(T: Dictionary, items: Array, from: String, to: String, eff: float, who: String, carrier: String, t: float, arrive: float, until: float, more := {}, first := true) -> void:
	for b in (items if not more.has("own") else []):          # (step 6: who fetches it himself is no sign that a carrier has come)
		_moved(T, from, food_of(b))
	CarryNow.went(T, carrier, items, t, until, to, first)                   # (step 8: for the day's record; no rule reads it)
	var D := LiveDay.kept(T)
	if D != null:
		D.taken(from, items)
		D.gone(from, to, arrive, carrier, until)
		D.road(to, items)
	if _said != null:                                          # (K3: the day ahead is being written down)
		_said.append([from, to, items.duplicate(true), t, WhoCarries.rolls(who)])
	var ld := {"id": _id(T), "who": who, "carrier": carrier, "n": _sum(items), "items": items, "from": from, "to": to, "left": t, "arrive": arrive, "eff": eff}
	ld.merge(more)
	T.loads.append(ld)
	OneDay.note(T, ld)                                         # (DAY1: for somebody's day so far; no rule reads it)


## A load has come to where it was going. Returns whether it goes on: a family on its way home from the stall, or somebody whose store house is gone.
static func _arrive(T: Dictionary, ld: Dictionary) -> bool:
	var P: Dictionary = T.plan
	var to := str(ld.to)
	if ld.has("piece"):                                       # O16
		return Furniture.arrived(T, ld)
	if str(ld.who) == "shopper":
		if str(ld.leg) == "out":                                # at the stall: the fish set aside is picked up
			T.waiting[to] = maxi(0, int(T.waiting.get(to, 0)) - 1)
			var sg := str(ld.get("good", ""))
			if sg != "":
				T.waiting[to + "|" + sg] = maxi(0, int(T.waiting.get(to + "|" + sg, 0)) - 1)
			var got := _take(T.places.get(to, []), 1, sg)
			if got.is_empty() and sg != "" and not to.begins_with("quay:"):
				got = _take(T.places.get(to, []), 1)
			LiveDay.of(T).taken(to, got)
			ld.items = got
			ld.n = _sum(got)
			_tell(T, "bought", got)
			GoodsLive.walk(T, LiveDay.of(T), str(ld.fam))         # O11: the rest of its shopping
			ld.leg = "home"
			ld.left = float(ld.arrive) if NewTime.on else float(ld.left)   # T1: the walk home is its own leg
			ld.arrive = float(ld.arrive) + _hours(float(ld.get("eff_home", ld.eff)), "person", float(ld.arrive))   # DEMO-EFFORT2: the way home its own effort
			ld.from = to
			ld.to = "home:" + str(ld.fam)
			return true
		if LiveDay.of(T).fams.has(str(ld.fam)):               # home: into the larder (a family whose home is gone puts it back)
			_larder_add(T, str(ld.fam), ld.items)
		else:
			_put(T, str(ld.from), ld.items)
			_tell(T, "bought", ld.items, -1)
		return false
	var stands: Array = P.get("places", [])
	if not stands.has(to) and not to.begins_with("land:"):     # the store house or stall it was going to is gone
		if Rounds.turns_back(T, ld):                             # O6: on a round it stays with him and comes home
			return true
		var other := str(P.get("fallback", {}).get(to, ""))
		if other != "" and not bool(ld.get("redirected", false)):
			ld.to = other
			ld.redirected = true
			ld.arrive = float(ld.arrive) + _hours(float(ld.eff) * 0.5, str(ld.who), float(ld.arrive))
			LiveDay.of(T).sated.clear()                          # (it does not come to where it was awaited)
			return true
		LiveDay.of(T).sated.clear()
		_put(T, str(ld.from), ld.items)                        # nowhere else in reach: back where it came from
		return false
	if not Salting.arrived(T, ld):                            # (O7: salted fish from a salting house is the town's stock from now on)
		StockLive.arrived(T, ld)
		_put(T, to, ld.items)
	return false


static func _larder_add(T: Dictionary, f: String, items: Array) -> void:
	var list: Array = T.larder.get(f, [])
	for b in items:
		if int(b[0]) > 0:
			list.append([int(b[0]), int(b[1])] if b.size() < 3 else [int(b[0]), int(b[1]), str(b[2])])
	T.larder[f] = list
	var D := LiveDay.kept(T)
	if D != null:
		D.family_changed(f)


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
				if WhoCarries.is_free(T, cid, t):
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
## data/records.json (made, route_in, ship_in, eaten, bought, salting, route_out, spoiled). A crate a family has fetched counts as bought and is followed no further.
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
## kept_in + made + route_in + ship_in = eaten + bought + salting + route_out + spoiled + kept_out, to the last crate.
## Returns {"whole": false when the count began in the middle of the day (a town saved before O5), "goods": {food: {reason: n}}, "of": {landing: true} (whose goods
## the count has seen)}.
static func close_day(T: Dictionary) -> Dictionary:
	var goods: Dictionary = T.get("told", {})
	var now := there(T)
	if T.get("plan", {}).has("stock_at"):                    # O11 step 4: the goods of the stock have lines of their own (StockLive.follow)
		for g in StockLive.goods():
			now.erase(g)
			goods.erase(g)
	for g in now:
		(goods.get_or_add(g, {}) as Dictionary)["kept_out"] = int(now[g])
	for g in T.get("had", {}):
		(goods.get_or_add(g, {}) as Dictionary)["kept_in"] = int(T.had[g])
	var whole := T.has("had")
	if whole:                                                 # (what the families buy of each food in a day: BoatsLive leaves them so much)
		var sells: Dictionary = T.get_or_add("sells", {})
		for g in RealCarry.cfg.fish.foods:
			var last: Array = sells.get_or_add(g, [])
			last.append(int((goods.get(g, {}) as Dictionary).get("bought", 0)))
			if last.size() > int(BoatsLive.cfg().sells_days):
				last.pop_front()
	T["had"] = now
	T["told"] = {}
	var of: Dictionary = T.get("told_of", {})
	T["told_of"] = {}
	return {"whole": whole, "goods": goods, "of": of}


## Fish taken away by a boat route or the trade post from a store house or stall (counted as shipped).
static func ship(T: Dictionary, key: String, n: int) -> int:
	var took := _take(T.places.get(key, []), n)
	LiveDay.touched(T, key)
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
			if WhoCarries.rolls(str(ld.who)):
				f["cart_now"] = int(f.get("cart_now", 0)) + int(b[0])
			if not planned.has(k):
				f.n = int(f.now)
				f["cart"] = int(f.get("cart_now", 0))
	return out.values()


static func _ahead_of(tid: int, T: Dictionary) -> Dictionary:
	var key := "%d|%s" % [int(T.day), str(T.get("plan_no", 0))]
	var A: Dictionary = _ahead.get(tid, {})
	if str(A.get("key", "")) != key:
		if A.has("C"):
			LiveDay.forget(A.C)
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
			LiveDay.forget(A.C)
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
				if bool(s[4]):                                    # (step 8: how much of it goes by cart: a cart has its own way)
					f["cart"] = int(f.get("cart", 0)) + int(b[0])
				if only_today:
					f["until"] = float(s[3])
		for k in sums:
			if not out.has(k):
				out[k] = sums[k]
	return out.values()


## The families that ate fish at the last meal.
static func fed(T: Dictionary) -> Dictionary:
	return T.get("fed", {})


static func to_save() -> Dictionary:
	var d := towns.duplicate(true)                              # the save keeps Vector2 and the like (var_to_str)
	return d


static func from_save(d) -> void:
	towns = {}
	LiveDay.forget()
	_ahead = {}
	plans += 1
	if d is Dictionary:
		for k in d:
			if str(k) != "_deliver":                               # (a game saved before O12 has the drop-offs here: Choices has them now)
				towns[int(k)] = d[k]


## RC1: a switch was pressed: every town looks at once again at who may go.
static func look_again() -> void:
	for tid in towns:
		towns[tid]["changed"] = true
