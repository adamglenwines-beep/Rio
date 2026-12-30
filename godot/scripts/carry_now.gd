class_name CarryNow
extends RefCounted
## O11 step 8 (28 Dec 2026): what the screens say about carrying: the ONE place that is asked. Everything comes from the live count (LiveFish.towns[town] = T): crates that lie somewhere, loads that are
## on the road, carriers that are out. Nothing is guessed and nothing is changed here: no rule reads it. It costs nothing until a screen that is open asks.
##
## A place is named as in the live rules ("store:12", "land:<house>#clay", "in:<spot>" ...). A good is named as in the records ("fuel" = firewood, "wood" = timber).

const KINDS := ["porter", "mule", "cart"]
const NOBODY := ["none", "busy", "kept", "theirs", "steps", "beasts", "barred"]   # why nobody comes: there is nobody, or whoever may take it is out, or is not allowed to (IDLE1: "busy" was said for all of it)


## A town's live state, or {} (live carrying is off, or the town has not begun).
## Every good that is carried live, a crate at a time, by the records' names: foods, what is sold besides, and all of the stock (stone, timber, clay, tiles, lime, flour, salt, grain ...).
## The one place to ask: marks, arrows, numbers on carriers, the top bar. (Step 8 asked NewTime.goods() for that, which has only what families buy, so stone and timber went on telling the day's sum.)
static func goods() -> Array:
	if not LiveFish.on():
		return []
	var out: Array = NewTime.goods() if NewTime.on else ["fish"]
	for g in StockLive.goods():
		if not out.has(g):
			out.append(g)
	return out


static func is_live(good: String) -> bool:
	return good != "" and (NewTime.on and (NewTime.goods().has(good) or StockLive.has(good)) or good == "fish") and LiveFish.on()


static func town(tid: int) -> Dictionary:
	return LiveFish.towns.get(tid, {}) if LiveFish.on() else {}


# ---------------------------------------------------------------- who carries

## What a carrier is, by his name: "porter", "mule", "cart" the town's (a mule given to a building too); "dock" a man of the dockhouse; "own" somebody of the family whose goods they are, or who needs them.
static func kind_of(id: String) -> String:
	if id.begins_with("porter:"):
		return "porter"
	if id.begins_with("mule:") or (id.length() > 2 and id[0] == "m" and id[1].is_valid_int()):
		return "mule"
	if id.begins_with("cart:"):
		return "cart"
	if id.begins_with("dock:"):
		return "dock"
	return "own"


## The town's carriers at this moment: {"porter": [out, all], "mule": [...], "cart": [...]}. Out = from setting off until he is back. mules = all the town has, those given to a building too.
static func carriers(T: Dictionary, mules := -1) -> Dictionary:
	var C: Dictionary = T.get("plan", {}).get("carriers", {})
	var out := {}
	for k in KINDS:
		out[k] = [0, int(C.get(k, 0)) + int(T.get("plan", {}).get("given", {}).get(k, 0))]   # (SH1: those given to a store house too)
	if mules >= 0:
		out.mule[1] = mules
	var now := float(T.get("hour", 0.0))
	for id in T.get("busy", {}):
		if float(T.busy[id]) > now:
			var k := kind_of(str(id))
			if out.has(k):
				out[k][0] = mini(int(out[k][0]) + 1, int(out[k][1]))
	return out


## Somebody sets out (LiveFish._send tells it): what each day's record needs: T.carried = {day: {"who": {kind: {"trips", "n", "hours"}}, "good": {good: {kind: crates}}, "late": {good: crates}, "in": {good: {store house: crates}}}}.
static func went(T: Dictionary, id: String, items: Array, from: float, until: float, to: String, first := true) -> void:
	var D := _day(T, int(T.day))
	var k := kind_of(id)
	var W: Dictionary = D.who.get_or_add(k, {"trips": 0, "n": 0, "hours": 0.0})
	if first:                                                 # (O6: the further stops of a round are the same trip)
		W.trips = int(W.trips) + 1
		W.hours = float(W.hours) + until - from
	for b in items:
		W.n = int(W.n) + int(b[0])
		var G: Dictionary = D.good.get_or_add(LiveFish.food_of(b), {})
		G[k] = int(G.get(k, 0)) + int(b[0])
		if to.begins_with("store:"):
			var S: Dictionary = (D.get_or_add("in", {}) as Dictionary).get_or_add(LiveFish.food_of(b), {})
			S[to] = int(S.get(to, 0)) + int(b[0])


static func _day(T: Dictionary, day: int) -> Dictionary:
	var all: Dictionary = T.get_or_add("carried", {})
	if not all.has(day):
		for d in all.keys():                                   # (today and yesterday are kept)
			if int(d) < day - 1:
				all.erase(d)
		all[day] = {"who": {}, "good": {}}
	return all[day]


## Dusk (field_daily._live_hours asks at every step, it is noted once a day): what still waits for a carrier when nobody sets out any more.
## IDLE1: why it waits is looked up once before the last hour of the day: at dusk itself everything waits "for morning", and all of that was written down as "carriers busy", beside mules that stood free.
static func evening(T: Dictionary) -> void:
	var dusk := float(Coin.cfg.day.dusk_hour)
	if float(T.hour) >= dusk - float(RealCarry.cfg.carriers.last_call_h) and float(T.hour) < dusk and int((T.get("day_why", {}) as Dictionary).get("day", -1)) != int(T.day):
		var by := {}
		for w in waiting(T):
			var k := "%s|%s" % [w.at, w.good]
			if not by.has(k) or str(w.why) in NOBODY:
				by[k] = str(w.why)
		T["day_why"] = {"day": int(T.day), "why": by}
	if float(T.hour) < dusk:
		return
	var D := _day(T, int(T.day))
	if D.has("late"):
		return
	var late := {}
	var at_store := {}
	var at := []
	var lacking := 0
	var seen: Dictionary = T.get("day_why", {})
	for w in waiting(T):
		if str(w.why) in NOBODY + ["load", "own", "night"]:
			late[w.good] = int(late.get(w.good, 0)) + int(w.n)
			if str(w.at).begins_with("store:"):
				at_store[w.good] = int(at_store.get(w.good, 0)) + int(w.n)
			var why := str(w.why) if str(w.why) in ["none", "barred"] else "busy" if int(seen.get("day", -1)) != int(T.day) else str(seen.why.get("%s|%s" % [w.at, w.good], "night"))   # (night: it came too late in the day for anybody; nobody looked before dusk: as before)
			lacking += int(w.n) if why in NOBODY else 0
			at.append({"at": w.at, "good": w.good, "n": w.n, "why": why, "since": w.since})
	D["late"] = late
	var n := LiveFish._sum(late.values().map(func(x): return [x]))
	T["short_days"] = int(T.get("short_days", 0)) + 1 if mini(n, lacking) >= int(RealCarry.cfg.waits.short.crates) else 0      # how many days running so much was left because nobody came (IDLE1: not what waits for a full load)
	D["lacking"] = lacking
	D["late_store"] = at_store
	D["late_at"] = at


## The last day whose daylight is over, as it was carried: {"who", "good", "late"}; {} when nothing is known of one.
static func last_day(T: Dictionary) -> Dictionary:
	var best := -1
	for d in T.get("carried", {}):
		if (T.carried[d] as Dictionary).has("late"):
			best = maxi(best, int(d))
	return {} if best < 0 else T.carried[best]


## Too few carriers for days (waits.short in real_carry.json): {"n": crates left at the last dusk, "days": days running}; {} = no.
static func short_of(T: Dictionary) -> Dictionary:
	var D := last_day(T)
	if D.is_empty() or int(T.get("short_days", 0)) < int(RealCarry.cfg.waits.short.days):
		return {}
	return {"n": int(D.get("lacking", LiveFish._sum((D.late as Dictionary).values().map(func(x): return [x])))), "days": int(T.short_days)}


static func short_words(T: Dictionary) -> String:
	var S := short_of(T)
	if S.is_empty():
		return ""
	var t := str(RealCarry.cfg.waits.short.words) % [int(S.days), int(S.n)]
	return NewTime.weekly(t) if NewTime.on else t              # (a sunrise is a week)


## Who fetches for these stalls besides the town's carriers (step 9, GoodsLive.keepers): the names of the plan, "s1:<house>" its family, "p1:<house>" a maker's.
static func keepers(T: Dictionary, places: Array) -> Array:
	var out := []
	for li in T.get("plan", {}).get("links", []):
		if places.has(str(li.to)):
			for id in li.get("keep", []):
				if not out.has(id):
					out.append(id)
	return out


## The stalls for which this house fetches: {place of the stall: what it sells}.
static func fetches(T: Dictionary, hid: String) -> Dictionary:
	var out := {}
	for li in T.get("plan", {}).get("links", []):
		if (li.get("keep", []) as Array).any(func(id): return str(id).get_slice(":", 1) == hid):
			out[str(li.to)] = str((li.goods as Array)[0])
	return out


## That day for the records: how many of the town's carriers it took (their hours out, in working days), what went by cart, what still waited at dusk (good by good).
static func record(T: Dictionary, mules: int) -> Dictionary:
	var D := last_day(T)
	if D.is_empty():
		return {}
	var all := carriers(T, mules)
	var day := float(Coin.cfg.day.dusk_hour) - float(Coin.cfg.day.dawn_hour)
	var out := {"porters": int(all.porter[1]), "mules": int(all.mule[1]), "carts": int(all.cart[1]), "by_cart": int(D.who.get("cart", {}).get("n", 0)), "waited": (D.late as Dictionary).duplicate(), "waiting": 0}
	for k in KINDS:
		out["busy_%ss" % k] = clampi(int(ceil(float(D.who.get(k, {}).get("hours", 0.0)) / day - 0.001)), 0, int(all[k][1]))
	for g in D.late:
		out.waiting = int(out.waiting) + int(D.late[g])
	# a cart that nothing went by: is there a way at all that a cart can take?
	var P: Dictionary = T.get("plan", {})
	out["cart_blocked"] = 0 if int(all.cart[1]) == 0 or (P.get("links", []) + P.get("landings", [])).any(func(w): return bool(w.get("cart", false))) else 1
	return out


# ---------------------------------------------------------------- what lies where, and what is coming

## What lies at these places: {good: crates}.
static func lying(T: Dictionary, places: Array) -> Dictionary:
	var out := {}
	for p in places:
		for b in T.get("places", {}).get(p, []):
			if int(b[0]) > 0:
				out[LiveFish.food_of(b)] = int(out.get(LiveFish.food_of(b), 0)) + int(b[0])
	for ld in T.get("loads", []):                              # (O6: whoever fetches it on his round is not here yet)
		if ld.has("fetched") and places.has(str(ld.from)) and not _fetched(T, ld):
			for b in ld.items:
				out[LiveFish.food_of(b)] = int(out.get(LiveFish.food_of(b), 0)) + int(b[0])
	return out


static func _fetched(T: Dictionary, ld: Dictionary) -> bool:
	return not ld.has("fetched") or float(ld.set) + float(ld.fetched) <= float(T.hour) + 0.0001


## What is on its way there at this moment: {good: crates}.
static func coming(T: Dictionary, places: Array) -> Dictionary:
	return _road(T, places, "to")


## What has been fetched there and has not arrived yet.
static func leaving(T: Dictionary, places: Array) -> Dictionary:
	return _road(T, places, "from")


static func _road(T: Dictionary, places: Array, end: String) -> Dictionary:
	var out := {}
	for ld in T.get("loads", []):
		if places.has(str(ld[end])) and str(ld.who) != "shopper" and _fetched(T, ld):
			for b in ld.items:
				if int(b[0]) > 0:
					out[LiveFish.food_of(b)] = int(out.get(LiveFish.food_of(b), 0)) + int(b[0])
	return out


## Who is on this way now, by kind: {"porter": [people, crates], ...}. to: the end of the place's name ("#r3": a route's load), or the whole name.
static func on_road(T: Dictionary, to: String) -> Dictionary:
	var out := {}
	for ld in T.get("loads", []):
		if str(ld.to).ends_with(to) and int(ld.get("n", 0)) > 0:
			var k := kind_of(str(ld.carrier))
			var e: Array = out.get_or_add(k, [0, 0])
			e[0] += 1
			e[1] += int(ld.n)
	return out


# ---------------------------------------------------------------- what waits, and why

## Every heap that is to go somewhere and lies: [{"at" (place), "good", "n", "to", "since" (hours it has lain), "why"}], one entry a place and good. why (data/real_carry.json waits):
##   none = the town has nobody who could carry it    busy = all of the town's carriers are out   (IDLE1) kept = those who are free are kept for a building    theirs = it goes with the mules kept for this building, and they are out    steps = only a cart is free, and steps are on the way    beasts = only porters are free, and it goes to another town    load = somebody is free and waits until there is a full load for him    own = its own family comes for it first, others help a little later
##   night = nobody sets out in the dark              no_way = no lane leads there        full = there is no room where it is to go
##   rest = SH1: the store houses have enough of it (up to their high number, or nothing is fetched yet)    fill = SH1: too little for a full load, and a store house is only filled with full loads
##   barred = O12: the player has forbidden everybody who could go this way (his mules are gone since, or steps were built)
static func waiting(T: Dictionary) -> Array:
	var out := []
	if (T.get("plan", {}) as Dictionary).is_empty():
		return out
	var t := float(T.hour)
	var D := _look(T)
	var seen := {}
	var night := not LiveFish.day_time(t)
	for e in D.landings:
		var n: int = LiveFish.held(T, e.key) - e.keep
		if n <= 0 or e.to == "" or not bool(e.L.get("landed", false)):
			continue
		var room := StockLive.room_at(T, e.to, e.good) if not e.limited else n
		var store := StoreRules.why_waits(T, D, e, n, t) if e.limited else ""   # SH1
		var why := "barred" if e.L.has("barred") else "no_way" if is_inf(float(e.L.eff)) else store if store != "" else "full" if room <= 0 else _by_night(night, _why(T, e.groups, t, t - LiveFish.since(T, e.key, e.good) >= float(GoodsLive.cfg().help_after_h), e.L.get("may", {})))
		_put(out, seen, T, e.key, e.good, mini(n, room) if room > 0 else n, e.to, why, e.groups)
	var left := {}                                             # a heap from which several ways start is counted once
	for e in D.links:
		for g in e.goods:
			var k := "%s|%s" % [e.from, g]
			if not left.has(k):
				left[k] = LiveFish.held_food(T, e.from, g) - int(T.waiting.get(k, 0))
			var n: int = int(left[k]) - e.leave
			if n <= 0:
				continue
			n = mini(n, LiveFish._cap_free(T, e.cap, "sent"))
			if e.fill >= 0:
				n = mini(n, StockLive.wanted(T, e.to, g, e.fill))
				if n > 0 and e.keep_back > 0:
					n = mini(n, StockLive.spare(T, g, e.keep_back))
			if e.spill != "" and StoreRules.room(T, D, e.spill, g, true) > 0:   # TRADE1: it goes to the store house first
				continue
			if n > 0 and e.limited:                               # SH1: from a quay or the heap into a store house
				var open := StoreRules.room(T, D, e.to, g, true)
				if open < n:
					_put(out, seen, T, e.from, g, n - open, e.to, "full" if StoreRules.room_left(T, D, e.to) < StoreRules.takes(g) else "rest", e.groups)
				n = open
				if n > 0 and n < LiveFish.load_of("person", g) and not StoreRules.part(T, D, e.from, e.to, g, false, t):
					_put(out, seen, T, e.from, g, n, e.to, "fill", e.groups)
					n = 0
			if n <= 0:
				continue
			var helped: bool = (not e.own or t >= WorksLive.fetch_hour(T, e.wait, g)) and (not e.late or t >= BoatsLive.fetch_hour(T, e.from, g))
			_put(out, seen, T, e.from, g, n, e.to, "no_way" if is_inf(e.eff) else _by_night(night, _why(T, e.groups, t, helped, e.may)), e.groups)
			left[k] = int(left[k]) - n
	return out


## At night a heap waits for the morning; one that nobody may take waits for him, also at night (the list "Cannot go on" is written in the evening).
static func _by_night(night: bool, why: String) -> String:
	return "night" if night and why != "barred" else why


static func _put(out: Array, seen: Dictionary, T: Dictionary, at: String, good: String, n: int, to: String, why: String, groups := []) -> void:
	var k := "%s|%s|%s" % [at, good, why]
	if seen.has(k):
		seen[k].groups = seen[k].groups + groups                 # (IDLE1: whose it could be; a new list, the rules' own stays as it is)
		seen[k].n = int(seen[k].n) + n
		(seen[k].tos as Array).append(to)
		return
	seen[k] = {"at": at, "good": good, "n": n, "to": to, "tos": [to], "since": maxf(0.0, float(T.hour) - LiveFish.since(T, at, good)), "why": why, "groups": groups}
	out.append(seen[k])


## Why does nobody set out? helped: those who only help (the town at a maker's, the family that needs it) may come by now.
static func _why(T: Dictionary, groups: Array, t: float, helped: bool, may := {}) -> String:
	var any := false
	var soon := false
	var town_soon := false
	var town_out := false
	for g: WhoCarries.Crew in groups:
		if g.room <= 0 or g.ids.is_empty():
			continue
		any = true
		if WhoCarries.first_free(T, g, t) != "":
			if not g.help or helped:
				return "load"
			soon = true
			town_soon = town_soon or kind_of(str(g.ids[0])) in KINDS
		elif not g.help and kind_of(str(g.ids[0])) in KINDS:
			town_out = true                                    # (the town's carriers are the first who should come, and are out)
	if soon and (town_soon or not town_out):                   # (IDLE1: town_soon: a porter who is free and comes a little later is not "busy")
		return "own"
	return _who_may(T, groups, t) if any else "none" if not may.values().has(-1) else "barred"


## IDLE1: nobody who may take it is free. Is anybody of the town free all the same? Then that is what is said, and why it is not his: "busy" only when all are out.
static func _who_may(T: Dictionary, groups: Array, t: float) -> String:
	var free := CarriersNow.free_kinds(T, t)
	if free.is_empty():
		return "busy"
	var roam := false
	for k in free:
		roam = roam or bool(free[k])
	if not roam:
		return "kept"
	if free.get("cart", false) and not free.get("mule", false) and not free.get("porter", false):
		return "steps" if not groups.any(func(g): return g.kind == "cart") else "busy"
	if free.get("porter", false) and not free.get("mule", false) and not groups.any(func(g): return kind_of(str(g.ids[0])) == "porter"):
		return "beasts" if groups.any(func(g): return g.kind in ["mule", "cart"]) else "kept"
	if groups.any(func(g): return WhoCarries.is_given(g) or str(g.ids[0]).begins_with("m1:")):
		return "theirs"                                        # (this building has mules of its own: nobody else takes it)
	return "busy" if groups.any(func(g): return kind_of(str(g.ids[0])) in KINDS) else "own"


## The ways of the plan in force. What the rules keep is used when it is of this plan; else (paused, just after a change) it is made for this look alone and leaves no trace.
static func _look(T: Dictionary) -> LiveDay:
	var D := LiveDay.kept(T)
	if D != null and D.plan_no == int(T.get("plan_no", 0)):
		return D
	var moved = T.get("moved", {}).duplicate()
	D = LiveDay.new()
	D.T = T
	D.build()
	T["moved"] = moved
	return D


static var _was := {}                                        # town -> [when it was asked, the answer]: the top bar, a card and the map ask in the same picture

## waiting() of a town, looked at again when its hour has moved on by a few minutes or its plan has changed.
static func waits_of(tid: int) -> Array:
	var T := town(tid)
	if T.is_empty():
		return []
	var key := "%d %d %d" % [int(T.day), int(float(T.hour) * 20.0), int(T.get("plan_no", 0))]
	var was: Array = _was.get(tid, [])
	if was.is_empty() or str(was[0]) != key or not is_same(was[2], T):
		was = [key, waiting(T), T]
		_was[tid] = was
	return was[1]


## How many crates of a town wait because no carrier is free or there is none ("" = of every good; places = lying at one of them, or wanted there).
static func want(tid: int, good := "", places := []) -> Dictionary:
	var out := {"n": 0, "why": ""}
	for w in waits_of(tid):
		if not str(w.why) in NOBODY or (good != "" and str(w.good) != good) or not (places.is_empty() or places.has(w.at) or (w.tos as Array).any(func(p): return places.has(p))):
			continue
		out.n = int(out.n) + int(w.n)
		out.why = str(w.why) if out.why == "" or str(w.why) in ["none", "barred"] else out.why
	return out


static func forget() -> void:
	_was = {}


# ---------------------------------------------------------------- names by spot

## A place's name by where it stands, for whatever must hold when buildings come and go (the arrows; O12): "store:12" -> "store:120.5,33.0". Makers go by their house, the rest has its spot in its name already.
static func by_spot(place: String, spot) -> String:
	if spot == null or not place.get_slice(":", 0) in ["store", "stall", "salt"]:
		return place
	return "%s:%.1f,%.1f" % [place.get_slice(":", 0), (spot as Vector2).x, (spot as Vector2).y]


## The places of the live count that belong to a building: at = where it stands, i = its number among the placed things (-1: a house), hid = the house.
static func places_of(T: Dictionary, at: Vector2, i := -1, hid := "") -> Array:
	var out := []
	var all := {}
	for k in T.get("places", {}):
		all[str(k)] = true
	for ld in T.get("loads", []):
		all[str(ld.to)] = true
		all[str(ld.from)] = true
	for k in T.get("plan", {}).get("spots", {}):
		all[str(k)] = true
	var spots: Dictionary = T.get("plan", {}).get("spots", {})
	for k in all:
		var kind: String = k.get_slice(":", 0)
		if kind in ["store", "stall", "salt"]:
			if i >= 0 and int(k.get_slice(":", 1)) == i:
				out.append(k)
		elif kind == "land":
			var rest: String = k.substr(5)
			if hid != "" and rest.get_slice("#", 0) == hid or rest.begins_with("works:") and _near(rest.substr(6).get_slice("#", 0), at):
				out.append(k)
		elif kind != "home" and (spots.has(k) and (spots[k] as Vector2).distance_squared_to(at) < 0.3 or not spots.has(k) and _near(k.get_slice(":", 1).get_slice("#", 0), at)):
			out.append(k)
	return out


## Every crate that was paid for this site and is not built in yet: put by in a store house, on the road, lying there. All of it is the town's again when the site is given up (BuildLive.call_off).
static func given_up(key: String) -> Dictionary:
	var o: Dictionary = BuildLive.orders.get(key, {})
	var out: Dictionary = (o.get("fresh", {}) as Dictionary).duplicate()
	var T := town(int(o.get("town", -1)))
	if o.is_empty() or T.is_empty():
		return out
	for F in [lying(T, BuildLive._asides(T, key) + [key]), coming(T, [key])]:
		for g in F:
			out[g] = int(out.get(g, 0)) + int(F[g])
	return out


static func _near(spot: String, at: Vector2) -> bool:
	var p := spot.trim_suffix("+").split(",")
	return p.size() == 2 and p[0].is_valid_float() and p[1].is_valid_float() and Vector2(float(p[0]), float(p[1])).distance_squared_to(at) < 1.0


## One building for its card: {"here": {good: n}, "aside": {good: n} (put by for a site or a boat), "coming": {good: n}, "waits": [entries of waiting: what lies here and is to go, or lies elsewhere and is wanted here]}.
static func card(tid: int, at: Vector2, i := -1, hid := "") -> Dictionary:
	var T := town(tid)
	if T.is_empty():
		return {}
	var P := places_of(T, at, i, hid)
	var aside := P.filter(func(k): return k.begins_with("aside:"))
	var mine := P.filter(func(k): return not k.begins_with("aside:"))
	for k in P:
		if k.begins_with("site:"):                             # (a building site: what lies in the store houses for it)
			aside.append_array(BuildLive._asides(T, k).filter(func(q): return not aside.has(q)))
	return {"places": P, "here": lying(T, mine), "aside": lying(T, aside), "coming": coming(T, mine),
		"waits": waits_of(tid).filter(func(w): return P.has(w.at) or (w.tos as Array).any(func(p): return mine.has(p)))}
