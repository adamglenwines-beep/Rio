class_name Salting
extends RefCounted
## O7 (28 Dec 2026): the salting house takes the leftover fish. Families shop first. From from_hour the porters and the free mules carry the fish that would spoil that night (landed
## yesterday or before, nobody has set out for it), and with them an adult and a child of the family that keeps the stall, and the fishers themselves, from the stalls, landing places and store houses to the nearest salting house. What has arrived when fish spoils (22:00) is salted; next
## morning it is carried to a store house and is in the town's stock from the moment it is there. Every piece is a crate that somebody carries: places "salt:<number of the building>".
## Numbers: data/works.json salting_house (takes_live). The upper part is rules only: it knows a town's live state T (LiveFish). The lower part joins it to the field and the town's book.
##
## T.plan.salting = {"houses": [{"key", "at" (as words, for the card), "ways": {place: effort}, "store" (place it is brought to, "" = none in reach), "eff"}],
##   "sellers": {stall: the house of the family that keeps it}}
## T.salt_book = {"salt", "room"}: what the town's stock can give and take, told before the hours move on (field side: tell()).
## T.salt_done = {"salt": used, "fish": brought to a store house}: what the stock is still to be told (take()).
## T.salt_note = {"day", "saved": {house: n}, "salt", "fish", "why": {reason: fish that spoiled}}: last night, for the card.

const MARK := "salt:"


## The numbers, or {} when works are switched off.
static func rule() -> Dictionary:
	Works.ready()
	return Works.cfg.works.salting_house if Works.on else {}


static func _good() -> String:
	return str((Works.cfg.works.salting_house.makes as Dictionary).keys()[0])


static func houses(T: Dictionary) -> Array:
	if not RealCarry.on or rule().is_empty():
		return []
	return (T.get("plan", {}).get("salting", {}) as Dictionary).get("houses", [])


static func from_hour() -> float:
	Works.ready()
	return float(Works.cfg.works.salting_house.takes_live.from_hour)


static func _spoils() -> float:
	return float(RealCarry.cfg.fish.spoil_hour)


## Would somebody who leaves at `t` be there before the fish spoils?
static func _in_time(eff: float, kind: String, t: float) -> bool:
	return not is_inf(eff) and t + NewTime.trip_hours(eff, kind, t) < _spoils() - 0.001


## Fish that lies in a salting house or is on its way there ("" = in all of them).
static func inside(T: Dictionary, key := "") -> int:
	var n := 0
	for k in T.places:
		if str(k) == key or key == "" and str(k).begins_with(MARK):
			n += LiveFish.held(T, str(k)) - LiveFish.held_food(T, str(k), _good())
	for ld in T.loads:
		if str(ld.to) == key or key == "" and str(ld.to).begins_with(MARK):
			n += LiveFish._sum(ld.items)
	return n


## Salted fish that is not in the town's stock yet: in the salting houses and on its way from there.
static func fresh(T: Dictionary) -> int:
	var n := 0
	for k in T.places:
		if str(k).begins_with(MARK):
			n += LiveFish.held_food(T, str(k), _good())
	for ld in T.loads:
		if str(ld.from).begins_with(MARK):
			n += LiveFish._sum(ld.items)
	return n


## O11 step 5: the salt lies in the salting house itself (H.salt: its door, WorksLive), carried there by somebody. Without that key: the town's stock, as before.
static func _salt_at(T: Dictionary, H: Dictionary) -> int:
	return LiveFish.held_food(T, str(H.salt), "salt") * int(rule().takes_live.each_salt) if H.has("salt") else _salt_for(T)


static func _house(T: Dictionary, key: String) -> Dictionary:
	for H in houses(T):
		if str(H.key) == key:
			return H
	return {}


## How many fish the town's salt is still enough for, and how much salted fish it still has room for.
static func _salt_for(T: Dictionary) -> int:
	return maxi(0, int(T.get("salt_book", {}).get("salt", 0)) - int(T.get("salt_done", {}).get("salt", 0))) * int(rule().takes_live.each_salt)


static func _room_for(T: Dictionary) -> int:
	return maxi(0, int(T.get("salt_book", {}).get("room", 0)) - int(T.get("salt_done", {}).get("fish", 0)) - fresh(T))


## The fish at a place that would spoil tonight and that nobody has set out for: {good: n}.
static func leftover(T: Dictionary, place: String) -> Dictionary:
	var last := int(T.day) - int(RealCarry.cfg.fish.spoil_days)
	var out := {}
	var old := {}                                              # (O11: gone through once for all of them)
	var all := {}
	for b: Array in T.places.get(place, []):
		var g: String = b[2] if b.size() > 2 else "fish"
		all[g] = all.get(g, 0) + int(b[0])
		if int(b[1]) <= last:
			old[g] = old.get(g, 0) + int(b[0])
	if old.is_empty():
		return out
	var left := 1 << 30
	var stall := place.begins_with("stall:")
	if stall:
		left = LiveFish.held(T, place) - int(T.waiting.get(place, 0))
	for g in rule().takes_live.goods:
		if not old.has(g):
			continue
		var n := mini(mini(old[g], all[g] - int(T.waiting.get("%s|%s" % [place, g], 0))), left)
		if n > 0 and not stall:
			n = mini(n, all[g] - _for_families(T, place, str(g)))
		if n > 0:
			out[g] = n
			left -= n
	return out


## Families first: how many of the crates of a food in this store house or landing place can still be brought to a stall and bought there today.
static func _for_families(T: Dictionary, place: String, good: String) -> int:
	var P: Dictionary = T.plan
	var store := place
	var stalls := {}
	if place.begins_with("land:"):
		store = ""
		for L in P.get("landings", []):
			if "land:" + str(L.house) == place:
				store = str(L.to)
				if store.begins_with("stall:"):
					stalls[store] = float(L.eff)
	for li in P.get("links", []):
		if str(li.from) == store and (li.get("goods", ["fish"]) as Array).has(good) and LiveFish._cap_left(T, str(li.to), good, "sent") > 0:
			stalls[str(li.to)] = float(li.eff)
	var n := 0
	for k in stalls.keys():
		if is_inf(stalls[k]) or not LiveFish.day_time(float(T.hour) + NewTime.trip_hours(stalls[k], "person", float(T.hour))):
			stalls.erase(k)                                        # (it would not be there before the families stay at home)
			continue
		n -= LiveFish.held_food(T, k, good) - int(T.waiting.get("%s|%s" % [k, good], 0))
		for ld in T.loads:
			if str(ld.to) == k and str(ld.who) != "shopper":
				for b in ld.items:
					n -= int(b[0]) if LiveFish.food_of(b) == good else 0
	for S in (P.get("shoppers", []) if not stalls.is_empty() else []):
		if T.shopped.has(str(S.fam)) or LiveFish._larder_n(T, str(S.fam)) >= LiveFish.larder_size():
			continue
		if LiveFish._options(S).any(func(o): return stalls.has(str(o.stall)) and str(o.get("good", "")) in ["", good]):
			n += 1
	return maxi(0, n)


## Is it the hour of the leftovers? (LiveFish then lets the families choose before anything is carried off.)
static func open(T: Dictionary, t: float) -> bool:
	return t >= from_hour() and t < _spoils() and LiveFish.day_time(t) and not houses(T).is_empty()


## The leftovers go to the salting houses: the nearest pairs of place and house first; a house that has all it can do in a day is passed over for the next.
static func collect(T: Dictionary, t: float, D: LiveDay) -> void:
	var most := int(rule().takes_live.most)
	var lies := {}                                             # place -> what of it is left over (O11: asked once, until somebody sets out: most of the time there is nothing)
	for w in D.ways:
		if (T.places.get(w[1], []) as Array).is_empty():
			continue
		if not lies.has(w[1]):
			lies[w[1]] = leftover(T, w[1])
		if (lies[w[1]] as Dictionary).is_empty():
			continue
		var who := D.leftovers(w[1])
		if not WhoCarries.any_free(T, who, t):                # (asked first: most of the time everybody is out)
			continue
		who = who.filter(func(g): return _in_time(w[0], g.kind, t))
		while WhoCarries.any_free(T, who, t):
			var old := leftover(T, w[1])
			var n := 0
			for g in old:
				n += int(old[g])
			if n > 0:
				var H := _house(T, w[2])
				var salt := _salt_at(T, H) - (inside(T, w[2]) if H.has("salt") else inside(T))
				n = mini(n, mini(most - inside(T, w[2]), mini(salt, _room_for(T) - inside(T))))
			if n <= 0:
				break
			var c := WhoCarries.pick(T, who, n, false, t)
			if c.is_empty():
				break
			var items := []
			for g in old:
				items.append_array(LiveFish._take(T.places[w[1]], mini(int(old[g]), mini(n, int(c.room)) - LiveFish._sum(items)), str(g)))
			LiveFish._send(T, items, w[1], w[2], w[0], str(c.kind), str(c.id), t)
			lies = {}


## The hour at which fish spoils: what lies in the salting houses is salted. Then why the rest was not saved.
static func night(T: Dictionary) -> void:
	if houses(T).is_empty():
		return
	var R := rule()
	var most := int(R.takes_live.most)
	var note := {"day": int(T.day), "saved": {}, "salt": 0, "fish": 0, "why": {}}
	var own_salt := 0
	for H in houses(T):
		var left := mini(_salt_at(T, H) - (0 if H.has("salt") else int(note.fish)), _room_for(T) - int(note.fish))
		var n := 0
		for g in R.takes_live.goods:
			var got := LiveFish._take(T.places.get(H.key, []), mini(left, most) - n, str(g))
			LiveFish._tell(T, "salting", got)
			n += LiveFish._sum(got)
		note.saved[str(H.at)] = n
		note.fish = int(note.fish) + n
		if n > 0:
			H["_new"] = n
			if H.has("salt"):                                        # (used up here; the records had it when it left the store house)
				own_salt += WorksLive.use_up(T, LiveDay.kept(T), str(H.salt), "salt", ceili(float(n) / float(R.takes_live.each_salt)))
	note.salt = own_salt if own_salt > 0 else ceili(float(note.fish) / float(R.takes_live.each_salt))
	var done: Dictionary = T.get_or_add("salt_done", {"salt": 0, "fish": 0})
	done.salt = int(done.salt) + int(note.salt) - own_salt
	T.count.salted = int(T.count.salted) + int(note.fish)
	T.count.caught = int(T.count.caught) + int(note.fish)           # (the salted fish begins here: a crate like any other)
	LiveFish._tell_n(T, "made", _good(), int(note.fish))
	for H in houses(T):
		if H.has("_new"):
			LiveFish._put(T, str(H.key), [[int(H._new), int(T.day), _good()]])
			H.erase("_new")
			if str(H.store) == "":                                   # (nobody can take it to a store house: the town has it from here)
				var got := LiveFish._take(T.places[H.key], 1 << 30, _good())
				_in_stock(T, got)
				if StockLive.has(_good()):
					LiveFish._put(T, StockLive.first_for(T, _good()), got)
	var last := int(T.day) - int(RealCarry.cfg.fish.spoil_days)
	for k in T.places:
		var n := 0
		for b in T.places[k]:
			n += int(b[0]) if (R.takes_live.goods as Array).has(LiveFish.food_of(b)) and int(b[1]) <= last else 0
		if n > 0:
			var y := _why(T, str(k), note)
			note.why[y] = int(note.why.get(y, 0)) + n
	T["salt_note"] = note


## Why the fish at this place was not saved tonight: "salt" (none left), "full" (the town has enough), "far" (nobody who carries here gets there in time), "busy" (each house near enough has
## had all it can do in a day) or "hands" (too few carriers).
static func _why(T: Dictionary, place: String, note: Dictionary) -> String:
	var most := int(rule().takes_live.most)
	var done := func(H: Dictionary) -> bool: return int(note.saved.get(str(H.at), 0)) >= most   # (TUNA1: only so much salt is brought to it as it can use in a day: a house that has salted its 20 has none left, but that is not why)
	if houses(T).all(func(H): return done.call(H) or _salt_at(T, H) <= 0) and not houses(T).all(done):
		return "salt"
	if _room_for(T) <= 0:
		return "full"
	if place.begins_with(MARK):
		return "busy"
	var kinds := {}
	for g in LiveDay.of(T).leftovers(place):
		kinds[g.kind] = true
	var near := houses(T).filter(func(H): return kinds.keys().any(func(k): return _in_time(float((H.ways as Dictionary).get(place, INF)), str(k), from_hour())))
	if near.is_empty():
		return "far"
	return "busy" if near.all(func(H): return int(note.saved.get(str(H.at), 0)) >= int(rule().takes_live.most)) else "hands"


## In the morning, first of all: the salted fish goes to the store house. (Last of all, it lay there for a day and more in a town whose few porters are always out; and the way is short.)
static func bring(T: Dictionary, t: float, D: LiveDay) -> void:
	for H in houses(T):
		var key := str(H.key)
		if not D.look.has(key):
			continue
		D.look.erase(key)
		while str(H.store) != "":
			var n := LiveFish.held_food(T, key, _good())
			if n <= 0:
				break
			var c := WhoCarries.pick(T, D.leftovers(key), n, false, t)
			if c.is_empty():
				break
			LiveFish._send(T, LiveFish._take(T.places[key], int(c.room), _good()), key, str(H.store), float(H.eff), str(c.kind), str(c.id), t)


## A load has come to a store house or stall. Salted fish from a salting house: it is in the town's stock now (true), which gives it out to the stalls day by day.
static func arrived(T: Dictionary, ld: Dictionary) -> bool:
	if not str(ld.from).begins_with(MARK) or not str(ld.to).begins_with("store:"):
		return false
	_in_stock(T, ld.items)
	return not StockLive.has(_good())                          # (O11 step 4: LiveFish lays it down there)


static func _in_stock(T: Dictionary, items: Array) -> void:
	var n := LiveFish._sum(items)
	var done: Dictionary = T.get_or_add("salt_done", {"salt": 0, "fish": 0})
	done.fish = int(done.fish) + n
	if StockLive.has(_good()):                                 # O11 step 4: it lies in the store house as a crate, and the stock counts what lies there
		return
	T.count.shipped = int(T.count.shipped) + n
	LiveFish._tell_n(T, "route_out", _good(), n)


## A placed thing is taken away (LiveFish.place_gone): the plan's own names of places. no: old name -> new name, "" = gone.
static func renumber(P: Dictionary, no: Callable) -> void:
	if not P.has("salting"):
		return
	for H in P.salting.houses:
		H.key = no.call(str(H.key))
		H.store = no.call(str(H.store)) if str(H.store) != "" else ""
		var ways := {}
		for k in H.ways:
			if no.call(str(k)) != "":
				ways[no.call(str(k))] = H.ways[k]
		H.ways = ways
	var sellers := {}
	for k in P.salting.get("sellers", {}):
		if no.call(str(k)) != "":
			sellers[no.call(str(k))] = P.salting.sellers[k]
	P.salting["sellers"] = sellers
	var may := {}                                              # (O12)
	for k in P.salting.get("may", {}):
		if no.call(str(k)) != "":
			may[no.call(str(k))] = P.salting.may[k]
	if P.salting.has("may"):
		P.salting["may"] = may
	P.salting.houses = (P.salting.houses as Array).filter(func(H): return str(H.key) != "")


# ------------------------------------------------------------------ the field

## The town's salting houses in the day's plan (field_daily.live_plan): the way to each from every place where such fish can lie, if it is short enough for a mule, and to the nearest store house.
static func plan(f, tid: int, w: Dictionary, out: Dictionary, at_key: Dictionary, idx: Array, eff: Callable, breathe := Callable()) -> void:
	if not RealCarry.on or rule().is_empty():
		return
	var mine := idx.filter(func(i): return str(f.services[i].kind) == "salting_house" and not f.services[i].has("site"))
	if mine.is_empty():
		return
	f.walk_facts()                                             # (F1: forgets the ways found on another map)
	var way := func(a: Vector2, b: Vector2) -> float:
		var k := "%d,%d>%d,%d" % [int(a.x), int(a.y), int(b.x), int(b.y)]
		if not f._way_cache.has(k):
			f._way_cache[k] = eff.call(a, b)
		return float(f._way_cache[k])
	var goods: Array = rule().takes_live.goods
	var from := {}                                             # place -> where it is
	var sellers := {}
	for st in w.get("stalls", []):
		if goods.has(str(st.good)) and int(st.service) < idx.size():
			from["stall:%d" % int(idx[int(st.service)])] = f.services[idx[int(st.service)]].at
			if str(st.get("seller", "")) != "":
				sellers["stall:%d" % int(idx[int(st.service)])] = str(st.seller)
	var stores := {}
	for k in at_key:
		if str(k).begins_with("store:"):
			from[k] = at_key[k]
			stores[k] = at_key[k]
	for L in out.landings:
		if goods.has(str(L.get("good", "fish"))) and not bool(L.get("there", false)):
			from["land:" + str(L.house)] = L.at
	var list := []
	for i in mine:
		var at: Vector2 = f.services[i].at
		var H := {"key": MARK + str(i), "at": str(at), "ways": {}, "store": "", "eff": INF}
		for k in from:
			if breathe.is_valid() and await breathe.call():
				return
			if _in_time((from[k] as Vector2).distance_to(at), "mule", from_hour()):
				var e: float = way.call(from[k], at)
				if _in_time(e, "mule", from_hour()):
					H.ways[k] = e
		for k in stores:
			if (stores[k] as Vector2).distance_to(at) < float(H.eff):
				var e: float = way.call(at, stores[k])
				if e < float(H.eff):
					H.eff = e
					H.store = k
		if WorksLive.on():
			H["salt"] = WorksLive.key_of(at)
		list.append(H)
		out.places.append(H.key)
	out["salting"] = {"houses": list, "sellers": sellers}


## Before the hours move on: what the town's stock has for them.
static func tell(T: Dictionary, book: Dictionary) -> void:
	if houses(T).is_empty():
		return
	var L := Limits.of(book)
	T["salt_book"] = {"salt": Limits.usable(L.reserves, "salt", int(book.stock.get("salt", 0))), "room": room_in(book)}


static func room_in(book: Dictionary) -> int:
	var l := Limits.limit(book, _good())
	return maxi(0, (l if l >= 0 else int(Works.cfg.works.salting_house.keep_most)) - int(book.stock.get(_good(), 0)))


## After them: the salt that was used and the salted fish that was brought, into the stock and the records.
static func take(T: Dictionary, tid: int, book: Dictionary) -> void:
	if T.has("salt_done"):
		var W: Dictionary = Works.cfg.works.salting_house
		var d: Dictionary = T.salt_done
		T.erase("salt_done")
		if int(d.salt) > 0:
			Stock.take(book, "salt", mini(int(d.salt), Stock.lying(book, "salt")), "works_in")
			Records.note(tid, "salt", str(W.used_reason), int(d.salt))
		if int(d.fish) > 0:
			if not StockLive.has(_good()):                       # (O11 step 4: StockLive.follow)
				Stock.put(book, _good(), int(d.fish), "works_out")
			Records.note(tid, _good(), str(W.made_reason), int(d.fish))
	var note: Dictionary = T.get("salt_note", {})
	if not note.is_empty() and not bool(note.get("told", false)):
		note["told"] = true
		var why := ""
		for y in note.why:
			if why == "" or int(note.why[y]) > int(note.why[why]):
				why = y
		(book.get_or_add("works_last", {}) as Dictionary)["salting_house"] = {"n": (note.saved as Dictionary).size(), "made": {_good(): int(note.fish)} if int(note.fish) > 0 else {}, "used": {"salt": int(note.salt)} if int(note.salt) > 0 else {},
			"idle": (note.saved as Dictionary).values().count(0), "why": str(Works.cfg.works.salting_house.words.why[why]) if why != "" else "", "note": note}


## The lines of a salting house's card: [{"icon", "words", "bad"}].
static func card(book: Dictionary, at: String) -> Array:
	var W: Dictionary = Works.cfg.works.salting_house.words
	var note: Dictionary = (book.get("works_last", {}).get("salting_house", {}) as Dictionary).get("note", {})
	var out := []
	if note.is_empty() or not (note.saved as Dictionary).has(at):
		out.append({"icon": _good(), "words": str(W.first), "bad": false})
	else:
		out.append({"icon": _good(), "words": str(W.saved) % int(note.saved[at]), "bad": false})
		for y in note.why:
			out.append({"icon": "fish", "words": str(W.spoiled) % [int(note.why[y]), str(W.why[y])], "bad": true})
	var stock := int(book.stock.get(_good(), 0))
	if room_in(book) <= 0:
		out.append({"icon": _good(), "words": str(W.enough) % stock, "bad": false})
	var T: Dictionary = LiveFish.towns.get(int(book.get("id", -1)), {})
	var here := 0                                              # O11 step 5: what lies in the salting houses already, or is on its way there
	for H in (T.get("plan", {}).get("salting", {}) as Dictionary).get("houses", []):
		here += WorksLive.at_door(T, str(H.salt), "salt", true) if H.has("salt") else 0
	if Limits.usable(Limits.of(book).reserves, "salt", int(book.stock.get("salt", 0))) + here <= 0:
		out.append({"icon": "trade_post", "words": str(W.no_salt), "bad": true})
	else:
		out.append({"icon": "trade_post", "words": str(W.salt) % (int(book.stock.get("salt", 0)) + here), "bad": false})
	return out


## What lies there, without the salted fish that is still at a salting house or on its way from it (that is not on any stall, and will be the stock's).
static func less(T: Dictionary, there: Dictionary) -> Dictionary:
	var n := fresh(T)
	if n > 0:
		there[_good()] = int(there.get(_good(), 0)) - n
	return there
