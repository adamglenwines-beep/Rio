class_name StoreRules
extends RefCounted
## SH1 (28 Dec 2026, Adam): what a store house takes in. Rules only, no drawing. Numbers: data/store_house.json.
##
##   Space    a level 1 store has 100 spaces, level 2 200, shared by all goods (stone takes 2). More than that is never thrown away: a store that holds more (from an older game) only takes each good up to its first number, and only when its maker has no room left.
##   Range    for each good [fetch below, fill to]: below the first number it is fetched, up to the second; then nobody sets out for it until there is less than the first again.
##   Never    goods the player does not allow here are not brought. What is there stays until it is used.
##   Loads    who fills a store waits for a full load, unless the store has none, the food would spoil this night, or the maker has no room left (part()).
##
## What he has set is in the town's book, by where the store stands (Choices.name_at): book.stores = {place: {"range": {good: [low, high]}, "never": {good: true}}}; its level is the building's own (services[i].level).
## Where goods come from and go to is Choices (O12): one table. Every plan has plan.stores = {"store:<n>": {"most", "range" (what he has set), "never", "times", "low" ...}}; without it (tests, old rules) everything fits.
## T.rest = {"store:<n>|<good>": true}: it has reached its high number and is not fetched before it is below the low one.
##
## DEMO-STORE (3 Jan 2027, Adam): four sizes. Small and Medium = a store yard (kind "store_yard"), a plot with no building: its space follows its area, and it takes only the goods that may lie
## outside (cfg.outside: "not Cheese or fish, but stone and wood ok"). Normal = the store house placed alone, as before. Large = a store house on a plot: its building's space for any good, and its
## yard's space (from the plot's area) for outside goods only. A store's plan has "inside" (spaces under a roof) when it has a yard; inside goods never take more than that.

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/store_house.json"))


static func on() -> bool:
	ready()
	return bool(cfg.on)


# ---------------------------------------------------------------- what the player has set

## Is this kind of building a store with rules of its own?
static func is_kind(kind: String) -> bool:
	ready()
	return cfg.space.has(kind) and cfg.space[kind] is Array


static func levels(kind: String) -> int:
	return (cfg.space[kind] as Array).size() if is_kind(kind) else 1


static func space(kind: String, level: int) -> int:
	ready()
	var L: Array = cfg.space.get(kind, cfg.space.store_house)
	return int(L[clampi(level - 1, 0, L.size() - 1)])


# ---------------------------------------------------------------- DEMO-STORE: yards and what may lie outside

## May this good lie in the open (a yard)?
static func outside(good: String) -> bool:
	ready()
	return (cfg.outside.goods as Array).has(good)


## A store kind with no building of its own (a store yard)?
static func no_roof(kind: String) -> bool:
	ready()
	return (cfg.yard.kinds as Array).has(kind)


## Does a store of this kind take this good at all? (An inside good never goes to a yard.)
static func kind_takes(kind: String, good: String) -> bool:
	return not no_roof(kind) or outside(good)


## The outside spaces of a store of this kind on a plot of this area (0: none). Store yard: Small and Medium; store house on a plot: Large.
static func yard_space(kind: String, area: float) -> int:
	ready()
	var Y: Dictionary = cfg.yard
	if no_roof(kind):
		return clampi(roundi(area * float(Y.per_m2)), int(Y.least), int(Y.most))
	if kind == "store_house" and area > 0.0:
		return clampi(roundi((area - float(Y.large_from)) * float(Y.large_per_m2)), 0, int(Y.large_most))
	return 0


## The area of its own plot (0: none).
static func area_of(s: Dictionary) -> float:
	return float((s.get("own_plot", {}) as Dictionary).get("area", 0.0))


## Spaces under a roof (any good), outside (outside goods only), and all of them.
static func inside_of(s: Dictionary) -> int:
	return 0 if no_roof(str(s.kind)) else space(str(s.kind), int(s.get("level", 1)))


static func yard_of(s: Dictionary) -> int:
	return yard_space(str(s.kind), area_of(s)) if s.has("own_plot") or no_roof(str(s.kind)) else 0


static func space_of(s: Dictionary) -> int:
	return inside_of(s) + yard_of(s)


## "small", "medium", "normal" or "large" (the words: data/cards.json store.sizes).
static func size_of(kind: String, area: float) -> String:
	ready()
	if no_roof(kind):
		return "small" if yard_space(kind, area) <= int(cfg.yard.small_most) else "medium"
	return "large" if kind == "store_house" and area > 0.0 else "normal"


## This store of the plan never takes this good: he has said never, or it needs a roof and the store has none.
static func barred(S: Dictionary, good: String) -> bool:
	return (S.get("never", {}) as Dictionary).has(good) or (S.has("inside") and int(S.inside) <= 0 and not outside(good))


## The spaces that inside goods take of these crates ({good: crates}, as tally gives them).
static func inside_used(h: Dictionary) -> int:
	var n := 0
	for g: String in h:
		if g != "" and not outside(g):
			n += int(h[g]) * takes(g)
	return n


## The same from what lies there now and is on its way (while the day goes on).
static func _inside_now(D: LiveDay, store: String) -> int:
	var h := (D.have(store) as Dictionary).duplicate()
	ready()
	for g: String in cfg.range.goods:
		var r := D.on_road(store + "|" + g)
		if r > 0:
			h[g] = int(h.get(g, 0)) + r
	return inside_used(h)


static func takes(good: String) -> int:
	ready()
	return int(cfg.space.takes.get(good, 1))


## The range while he has set nothing: a bigger store takes more. back = what he has told the town to keep back of it (Production screen): the store must hold more than that, or nothing of it is ever used.
static func usual(good: String, most: int, back := 0) -> Array:
	ready()
	var R: Array = cfg.range.goods.get(good, cfg.range.default)
	var k := float(most) / float(cfg.space.store_house[0])
	var more := mini(back, most / takes(good) / 3)
	return [int(round(float(R[0]) * k)) + more, int(round(float(R[1]) * k)) + more]


static func of(book: Dictionary, place: String) -> Dictionary:
	return book.get("stores", {}).get(place, {})


static func range_of(book: Dictionary, place: String, good: String, most: int) -> Array:
	return of(book, place).get("range", {}).get(good, usual(good, most, int(book.get("reserves", {}).get(good, 0))))


static func allowed(book: Dictionary, place: String, good: String) -> bool:
	return not (of(book, place).get("never", {}) as Dictionary).has(good)


## Sets one end of a range (end 0 = fetch below, 1 = fill to). The other end gives way; both stay within what the store can hold.
static func set_range(book: Dictionary, place: String, good: String, end: int, n: int, most: int) -> Array:
	var top := most / takes(good)
	var R: Array = range_of(book, place, good, most).duplicate()
	n = clampi(n, 0 if end == 0 else 1, top)
	R[end] = n
	if end == 0:
		R[1] = maxi(int(R[1]), maxi(n, 1))
	else:
		R[0] = mini(int(R[0]), n)
	((_mine(book, place).get_or_add("range", {})) as Dictionary)[good] = R
	return R


## Back to the usual range.
static func clear_range(book: Dictionary, place: String, good: String) -> void:
	(_mine(book, place).get_or_add("range", {}) as Dictionary).erase(good)
	_clean(book, place)


static func allow(book: Dictionary, place: String, good: String, yes: bool) -> void:
	var N: Dictionary = _mine(book, place).get_or_add("never", {})
	if yes:
		N.erase(good)
	else:
		N[good] = true
	_clean(book, place)


## The building is taken away.
static func gone(book: Dictionary, place: String) -> void:
	(book.get("stores", {}) as Dictionary).erase(place)


static func _mine(book: Dictionary, place: String) -> Dictionary:
	return (book.get_or_add("stores", {}) as Dictionary).get_or_add(place, {})


static func _clean(book: Dictionary, place: String) -> void:
	var M := of(book, place)
	for k in M.keys():
		if (M[k] as Dictionary).is_empty():
			M.erase(k)
	if M.is_empty():
		gone(book, place)


## How many porters may be given to this store.
static func places_for(kind: String, level: int) -> int:
	ready()
	var L: Array = cfg.workers.porter.get(kind, [])
	return int(L[clampi(level - 1, 0, L.size() - 1)]) if not L.is_empty() else 0


## What the next level costs ({} = it has no higher one).
static func next_cost(kind: String, level: int) -> Dictionary:
	ready()
	var L: Array = cfg.upgrade.get(kind, [])
	return L[level] if level < L.size() else {}


# ---------------------------------------------------------------- the plan

## A store as the day's plan has it.
## sv = the building itself (DEMO-STORE: a yard's space follows its plot); {} = as a store of this kind and level placed alone.
static func in_plan(book: Dictionary, place: String, kind: String, level: int, sv := {}) -> Dictionary:
	var M := of(book, place)
	var S := {"most": space(kind, level), "range": (M.get("range", {}) as Dictionary).duplicate(true), "never": (M.get("never", {}) as Dictionary).duplicate(), "back": book.get("reserves", {})}
	var yard := yard_of(sv) if not sv.is_empty() else yard_space(kind, 0.0) if no_roof(kind) else 0
	if yard > 0 or no_roof(kind):
		S["inside"] = 0 if no_roof(kind) else int(S.most)
		S.most = int(S.inside) + yard
	return S


## What lies in each store of this plan and is on its way there: {store: {good: crates, "": spaces taken}}. For choosing while the plan is made (counted once).
static func tally(T: Dictionary, stores: Dictionary) -> Dictionary:
	var out := {}
	for k in stores:
		out[k] = {"": 0}
	for k in stores:
		for b in T.get("places", {}).get(k, []):
			_count(out[k], b)
	for ld in T.get("loads", []):
		if out.has(str(ld.to)) and str(ld.who) != "shopper":
			for b in ld.items:
				_count(out[str(ld.to)], b)
	return out


static func _count(h: Dictionary, b: Array) -> void:
	var g := LiveFish.food_of(b)
	h[g] = int(h.get(g, 0)) + int(b[0])
	h[""] = int(h[""]) + int(b[0]) * takes(g)


## The store this maker's (or this boat's) goods go to: of the stores it may go to (stores: [[key, ...], ...], the best first) the first that takes it now, else the first that has room for it at all, else the first.
static func choose(T: Dictionary, P: Dictionary, there: Dictionary, stores: Array, good: String, urgent := false) -> Array:
	for u in ([true] if urgent else [false, true]):
		for s in stores:
			var h: Dictionary = there.get(str(s[0]), {})
			var S: Dictionary = P.stores.get(str(s[0]), {})
			var used := int(h.get("", 0))
			var full: bool = not S.is_empty() and used >= int(S.most)
			if full and (not u or used == int(S.most)):         # (as in room: nobody need count what is kept free)
				continue
			if fits(S, T.get("rest", {}), str(s[0]), good, int(h.get(good, 0)), used, _kept(S, h, good) if not S.is_empty() and not full else Vector2i.ZERO, u, inside_used(h)) > 0:
				return s
	for s in stores:                                           # (DEMO-STORE: never a yard for a good that needs a roof, while another store may take it)
		if not barred(P.stores.get(str(s[0]), {}), good):
			return s
	return stores[0]


## How many crates of a good fit into this store: S = plan.stores[key], there = crates of it there and on their way, used = the spaces taken. urgent: up to the high number, also while nobody would set out for it
## (what lies on a quay; a maker who has no room left). kept = the spaces kept free for the others (_kept): x once there is enough of this one, y (their first few crates) always.
## in_used = the spaces that goods needing a roof take there (DEMO-STORE: they never take more than S.inside).
static func fits(S: Dictionary, rest: Dictionary, key: String, good: String, there: int, used: int, kept := Vector2i.ZERO, urgent := false, in_used := 0) -> int:
	if S.is_empty():
		return 1 << 30
	if barred(S, good):
		return 0
	var R := _range(S, good)
	if there >= int(R[1]) or (not urgent and there >= int(R[0]) and rest.has(key + "|" + good)):
		return 0
	var w := takes(good)
	var free_ := int(S.most) - used
	var roof := 1 << 30                                        # (DEMO-STORE: what is left under the roof, for a good that needs one)
	if S.has("inside") and not outside(good):
		roof = floori(float(int(S.inside) - in_used) / w)
		if roof <= 0:
			return 0
		free_ = mini(free_, int(S.inside) - in_used)
		var yard_free := maxi(0, int(S.most) - int(S.inside) - (used - in_used))   # (the room kept for the others may lie in the yard)
		kept = Vector2i(maxi(0, kept.x - yard_free), maxi(0, kept.y - yard_free))
	if free_ < 0 and urgent:                                  # (it holds more than its space, from before there was one: that does not keep the others out for good, each comes in up to its first number)
		return maxi(0, mini(roof, int(R[0]) - there))
	var first := mini(first_of(S, good) - there, floori(float(free_) / w))
	var low := mini(int(R[0]) - there, floori(float(free_ - kept.y) / w))
	return maxi(0, mini(int(R[1]) - there, maxi(maxi(first, low), floori(float(free_ - kept.x) / w))))


## The first crates of a good, for which there is always room: of what the works of the town use, and of what no stall sells (S.first, laid with the plan). A store full of timber let the baker's flour lie at the mill.
static func first_of(S: Dictionary, good: String) -> int:
	return mini(int(cfg.range.first), int(_range(S, good)[0])) if (S.get("first", {}) as Dictionary).has(good) else 0


## The range of a good in a store of the plan (looked up once a plan).
static func _range(S: Dictionary, good: String) -> Array:
	if not S.range.has(good):
		S.range[good] = usual(good, most_for(S, good), int(S.get("back", {}).get(good, 0)))
	return S.range[good]


## The spaces a good may use in this store of the plan: a good that needs a roof only those under it (DEMO-STORE).
static func most_for(S: Dictionary, good: String) -> int:
	return int(S.inside) if S.has("inside") and not outside(good) else int(S.most)


## Is this good brought here? (what the space kept free is for)
static func comes(P: Dictionary, store: String, good: String) -> void:
	if (P.get("stores", {}) as Dictionary).has(store):
		(P.stores[store].get_or_add("goods", {}) as Dictionary)[good] = true


## The spaces to be left for the other goods: x = so that each that is brought here can reach its first number, y = so that there is room for the first crates of each (first_of). h: {good: crates there and on their way}.
static func _kept(S: Dictionary, h: Dictionary, good: String) -> Vector2i:
	var n := Vector2i.ZERO
	if not S.has("lows_0") or int(S.lows_0[0]) != (S.get("goods", {}) as Dictionary).size():   # (more goods are added while the plan is made)
		S["lows_0"] = [(S.get("goods", {}) as Dictionary).size(), _lows(S, "")]
	for L: Array in S.lows_0[1]:
		if L[0] != good:
			var is_ := int(h.get(L[0], 0))
			n += Vector2i(maxi(0, L[1] - is_), maxi(0, L[4] - is_)) * int(L[3])
	return n


## The same from what the rules keep.
static func _kept_now(S: Dictionary, D: LiveDay, store: String, good: String) -> Vector2i:
	if not S.has("lows"):                                     # (once a plan: it is asked for every maker who waits)
		S["lows"] = _lows(S, store + "|")
	var n := Vector2i.ZERO
	var have := D.have(store)
	for L: Array in S.lows:
		if L[0] != good:
			var is_: int = have.get(L[0], 0)
			if is_ < L[1]:
				is_ += D.on_road(L[2])
				n += Vector2i(maxi(0, L[1] - is_), maxi(0, L[4] - is_)) * int(L[3])
	return n


## [good, its first number (or, if it is not brought here, its first crates), before + good, the spaces a crate takes, its first crates] of all goods for which space is kept free here.
static func _lows(S: Dictionary, before: String) -> Array:
	var out := []
	if bool(cfg.range.keep_free):
		var G: Dictionary = S.get("goods", {})
		for g: String in G.keys() + (S.get("first", {}) as Dictionary).keys().filter(func(x): return not G.has(x)):
			if not barred(S, g):
				var f := first_of(S, g)
				out.append([g, int(_range(S, g)[0]) if G.has(g) else f, before + g, takes(g), f])
	return out


# ---------------------------------------------------------------- while the day goes on

static func has_rules(T: Dictionary, place: String) -> bool:
	return T.plan.has("stores") and (T.plan.stores as Dictionary).has(place)


## How many more crates of a good this store takes now, those on their way counted.
static func room(T: Dictionary, D: LiveDay, store: String, good: String, urgent := false) -> int:
	var S: Dictionary = T.plan.get("stores", {}).get(store, {})
	if S.is_empty():
		return 1 << 30
	var rest: Dictionary = T.get_or_add("rest", {})
	var key := store + "|" + good
	var there: int = D.have(store).get(good, 0) + D.on_road(key)
	if rest.has(key) and there < int(_range(S, good)[0]):
		rest.erase(key)
	if there >= int(_range(S, good)[1]):
		return 0
	var used: int = D.used(store)
	if used >= int(S.most) and (not urgent or used == int(S.most)):   # (full: nobody need count what is kept free)
		return 0
	return fits(S, rest, store, good, there, used, _kept_now(S, D, store, good) if used < int(S.most) else Vector2i.ZERO, urgent, _inside_now(D, store) if S.has("inside") and not outside(good) else 0)


## The spaces that are free there, all goods together.
static func room_left(T: Dictionary, D: LiveDay, store: String) -> int:
	return maxi(0, int(T.plan.stores[store].most) - D.used(store))


## A maker's goods find no room there: he is asked again when there is less of this good, or, when the whole store is full, as soon as anything leaves it.
static func waits(T: Dictionary, D: LiveDay, store: String, good: String, place: String) -> void:
	if has_rules(T, store):
		var R := _range(T.plan.stores[store], good)
		var there: int = D.have(store).get(good, 0) + D.on_road(store + "|" + good)
		D.waits_for(store, good if there >= int(R[1]) or (T.get("rest", {}) as Dictionary).has(store + "|" + good) else "", place)


## Why these n crates of a maker's do not go to a store house now: "full" (no space), "rest" (enough of it there), "fill" (not a full load yet); "" = the store house is not the reason. (CarryNow.waiting)
static func why_waits(T: Dictionary, D: LiveDay, e: LiveDay.Land, n: int, t: float) -> String:
	var stops := door_full(T, D, e)
	var enough := false
	var full := false
	for k in [e.to] + e.others.map(func(o): return o[0]):
		if room(T, D, k, e.good, stops) > 0:
			return "fill" if n < LiveFish.load_of("person", e.good) and not part(T, D, e.key, k, e.good, stops, t) else ""
		if T.plan.stores.has(k):                                # (there is enough of it, or he does not want it there; else the store is what is too small)
			var R := _range(T.plan.stores[k], e.good)
			enough = enough or (not barred(T.plan.stores[k], e.good) and ((T.get("rest", {}) as Dictionary).has(str(k) + "|" + e.good) or D.have(k).get(e.good, 0) + D.on_road(str(k) + "|" + e.good) >= int(R[1])))
			full = full or not barred(T.plan.stores[k], e.good)
	return "rest" if enough or not full else "full"


## The same without what the rules keep (cards, lists; the game may be paused).
static func room_at(T: Dictionary, store: String, good: String, urgent := true) -> int:
	if not has_rules(T, store):
		return 1 << 30
	return room_of(T, store, good, tally(T, {store: true})[store], urgent)


## The same with what is there already counted (tally).
static func room_of(T: Dictionary, store: String, good: String, there: Dictionary, urgent := true) -> int:
	return fits(T.plan.stores[store], T.get("rest", {}), store, good, int(there.get(good, 0)), int(there[""]), _kept(T.plan.stores[store], there, good), urgent, inside_used(there))


## Somebody has set out for a store: has it all it wants of this good now?
static func sent(T: Dictionary, D: LiveDay, store: String, good: String) -> void:
	var S: Dictionary = T.plan.get("stores", {}).get(store, {})
	if not S.is_empty() and D.have(store).get(good, 0) + D.on_road(store + "|" + good) >= int(_range(S, good)[1]):
		(T.get_or_add("rest", {}) as Dictionary)[store + "|" + good] = true


## May a carrier who fills this store set out with less than he can take? place = where the goods lie; stops = the maker has no room left at his door.
static func part(T: Dictionary, D: LiveDay, place: String, store: String, good: String, stops: bool, t: float) -> bool:
	if not bool(cfg.loads.on) or stops:
		return true
	if D.have(store).get(good, 0) + D.on_road(store + "|" + good) <= 0:
		return true
	if t - LiveFish.since(T, place, good) >= float(cfg.loads.wait_most_h):
		return true
	if not LiveFish._keeps(good):                              # it spoils this night
		var last := int(T.day) - int(RealCarry.cfg.fish.spoil_days)
		for b in T.places.get(place, []):
			if int(b[1]) <= last and LiveFish.food_of(b) == good:
				return true
	return false


## The maker of these goods would have to stop: what he makes in a day no longer fits at his door. (A mill and a boat never stop: for them it is so when door_days days of it lie there.)
static func door_full(T: Dictionary, D: LiveDay, e: LiveDay.Land) -> bool:
	ready()                                                    # (right after loading nobody has asked for the numbers yet)
	return int(D.have(e.key).get(e.good, 0)) + int(e.L.n) > int(e.L.get("door_most", int(e.L.n) * int(cfg.loads.door_days)))


## The building's number has changed (LiveFish.place_gone): no(old name) -> new name, "" = gone.
static func renumber(T: Dictionary, no: Callable) -> void:
	var rest := {}
	for k in T.get("rest", {}):
		var kn: String = no.call(str(k).get_slice("|", 0))
		if kn != "":
			rest["%s|%s" % [kn, str(k).get_slice("|", 1)]] = true
	T["rest"] = rest
	var S := {}
	for k in T.get("plan", {}).get("stores", {}):
		var kn: String = no.call(str(k))
		if kn != "":
			S[kn] = T.plan.stores[k]
	if T.get("plan", {}).has("stores"):
		T.plan["stores"] = S
