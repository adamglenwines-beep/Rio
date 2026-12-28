class_name WhoCarries
extends RefCounted
## O11 step 1 (28 Dec 2026): the ONE place that decides who carries: for every way of every good. Rules only, no drawing. Nobody else writes T.busy (tests/who_carries_test.gd reads the scripts and
## fails on it). Numbers: data/real_carry.json carriers and loads.
##
## The carriers of a way are GROUPS: [{"ids": [names], "kind": person / child / mule / cart / handcart, "room": how much of this good one of them takes, "may"}]. Everybody in a group is alike, so the first who is
## free goes. The order of the groups counts where two would leave equally full.
## A carrier's name: "p1:<house>", "c2:<house>" the family; "m1:<house>" a mule given to it; "porter:3", "mule:town:0", "cart:0" the town's; "mule:store:12:0" a mule given to a store house;
## "s1:<house>" the family that keeps a stall; "dock:0" a man of the dockhouse (step 7): with his hand cart or by hand (HC1).
##
## The rule (RC2; Adam): of the free carriers the one who would leave fullest goes; equally full, the bigger load. Part full only when nothing more is coming and nobody lighter who is free could take it full;
## O11: while the lighter ones are out, only from a third of a load on (live_goods part_full).
## O11: every family that works in a house carries, each with one adult and one child ("p1:<house>", "p1:<house>:1" ...). A group with "help" is the town's: it fetches from a maker only a full mule or
## cart load, or when nobody has come for help_after_h hours (pick: helped).

static var went := 0                                         # goes up whenever somebody sets off: until then the same carriers are free (Pool)


## A group of carriers of one way.
class Crew extends RefCounted:
	var ids: Array
	var pool: Pool
	var kind := ""
	var room := 0
	var may := 0                             # O12: 1 = the player prefers this kind on this way, 0 = it may go like any other
	var help := false
	var person := false
	var full := 0                            # from so many crates on he counts as fully laden: `room`, but with a hand cart (HC1) what he would carry by hand
	var eff := 0.0                           # HC1: how far it is for him, and
	var other := []                          # [room, eff] of the same men by hand (or with their carts), where both ways lead there; [] = there is no choice

	## HC1: do these bring all n crates there sooner than the same men the other way (more a trip, or a shorter way)?
	func sooner(n: int) -> bool:
		var mine := _takes(n, room, eff)
		var theirs := _takes(n, other[0], other[1])
		var l := float(RealCarry.cfg.handcart.longer)
		return mine <= theirs * l if kind == "handcart" else mine * l < theirs

	func _takes(n: int, r: int, e: float) -> float:              # there and back for every trip but the last, which is over when it is there
		return float(2 * ceili(ceilf(float(n) / maxf(1.0, r)) / ids.size()) - 1) * e


## The same carriers, whatever they carry and wherever: who of them is free is looked up once a moment, however many ways ask.
class Pool extends RefCounted:
	var ids: Array
	var places := {}                         # LiveDay: the places they carry from
	var dock: Variant = null                 # step 7: the men of the dockhouse of this town (T): when they have carried all they carry in a day nobody of them is free (dock_done)
	var known := false                       # and that it has them in its lists
	var _first := -1
	var _t := -INF
	var _went := -1

	## The number of the first who is free, -1 = nobody.
	func first(busy: Dictionary, t: float) -> int:
		if _t == t and _went == WhoCarries.went:
			return _first
		_t = t
		_went = WhoCarries.went
		_first = -1
		if dock != null and WhoCarries.dock_done(dock):
			return -1
		for i in ids.size():
			if busy.get(ids[i], 0.0) <= t:
				_first = i
				break
		return _first


# ---------------------------------------------------------------- who there is

static func _add(out: Array, T: Dictionary, ids: Array, kind: String, good: String, way: String, help := false, pools := {}) -> void:
	if ids.is_empty():
		return
	var g := Crew.new()
	g.ids = ids
	var name := "%s/%d" % [ids[0], ids.size()]
	while pools.has(name) and pools[name].ids != ids:          # (another group that begins with the same one)
		name += "+"
	g.pool = pools.get(name)
	if g.pool == null:
		g.pool = Pool.new()
		g.pool.ids = ids
		pools[name] = g.pool
	g.kind = kind
	g.room = LiveFish.load_of(kind, good)
	g.full = g.room if kind != "handcart" else mini(g.room, LiveFish.load_of("person", good))
	g.help = help
	g.person = kind == "person"
	out.append(g)


static var _names := {}                                      # (written once: the names of all porters are asked for with every way of every plan)

static func _many(name: String, n: int) -> Array:
	var of: Dictionary = _names.get_or_add(name, {})
	if not of.has(n):
		of[n] = range(n).map(func(i): return name % i)
	return of[n]                                               # (nobody may write in it: the same list for all)


## The people and mules of the town that belong to no building.
static func _town(out: Array, T: Dictionary, good: String, way: String, help := false, pools := {}) -> void:
	var C: Dictionary = T.plan.get("carriers", {})
	_add(out, T, _many("porter:%d", int(C.get("porter", 0))), "person", good, way, help, pools)
	_add(out, T, _many("mule:town:%d", int(C.get("mule", 0))), "mule", good, way, help, pools)   # K3: the town's mules that are locked to nothing roam to this job as to any other


## O12: the picture on the pill that stands for a kind of carrier: everybody who goes on foot is "porter".
static func icon(kind: String) -> String:
	return kind if kind in ["mule", "cart"] else "porter"


## O12: what the player has set for this way (may: Choices.may): the forbidden kinds go. Whoever he prefers comes for less than a full load too, and so do the others when nobody is left whose own way it is.
static func _obey(out: Array, may: Dictionary) -> Array:
	out = out.filter(func(g): return int(may.get(icon(g.kind), 0)) >= 0)
	var own := out.any(func(g): return not g.help)
	for g: Crew in out:
		g.may = int(may.get(icon(g.kind), 0))
		if g.kind in ["mule", "cart"] and (g.may > 0 or not own):
			g.help = false
	return out


## SH1: the porters, mules and carts given to this store house. They carry what leaves it, and help to fetch what is brought there.
static func _given(out: Array, store: String, n: Dictionary, good: String, carts: bool, help: bool, pools: Dictionary) -> void:
	for kind in n:
		if kind != "cart" or carts:
			_add(out, {}, _many("%s:%s:%%d" % [kind, store], int(n[kind])), "person" if kind == "porter" else kind, good, "", help, pools)


## Is he given to a store house?
static func is_given(g: Crew) -> bool:
	return str(g.ids[0]).contains(":store:")


## Who carries away what a boat (or a house) has landed: the mules given to the house, else the fisher and a child. L: a landing of the plan.
## O12: once the player has set anything for this way (L.may), everybody he has not forbidden is asked, also where a mule given to the house would go alone.
static func of_landing(T: Dictionary, L: Dictionary, pools := {}) -> Array:
	var out := _of_landing(T, L, L.get("may", {}), pools)
	_given(out, str(L.get("to", "")), L.get("given", {}), str(L.get("good", "fish")), bool(L.get("cart", false)), true, pools)
	return out if not L.has("may") else _obey(out, L.may)


static func _of_landing(T: Dictionary, L: Dictionary, may: Dictionary, pools: Dictionary) -> Array:
	var out := []
	var house := str(L.house)
	var good := str(L.get("good", "fish"))
	var way := "land:%s>%s" % [house, str(L.get("to", ""))]
	var crew := str(L.get("crew", ""))
	if crew == "rod":                                          # N1: he brings it himself
		_add(out, T, ["p1:" + house], "person", good, way, false, pools)
		return out
	_add(out, T, range(int(L.get("mules", 0))).map(func(i): return "m%d:%s" % [i + 1, house]), "mule", good, way, false, pools)
	if crew == "works":                                        # O11 step 5: what a kiln or a mill has made: nobody lives there, so it is the town's, and the nearest family's when nobody comes
		_town(out, T, good, way, false, pools)
		_add(out, T, L.get("fetch", []), "person", good, way, true, pools)
		if not may.is_empty() and bool(L.get("cart", false)):
			_add(out, T, _many("cart:%d", int((T.plan.get("carriers", {}) as Dictionary).get("cart", 0))), "cart", good, way, false, pools)
		return out
	if crew == "porters":                                      # K3: a boat route's load: nobody's own, so the town's porters take it
		_add(out, T, _many("porter:%d", int((T.plan.get("carriers", {}) as Dictionary).get("porter", 0))), "person", good, way, false, pools)
	if out.is_empty() or not may.is_empty() and crew != "porters":
		var kinds: Array = RealCarry.cfg.carriers.boat_leg
		for i in kinds.size():
			var ids := []
			for f in maxi(1, int(L.get("fams", 1))):
				ids.append("%s%d:%s%s" % ["c" if str(kinds[i]) == "child" else "p", i + 1, house, "" if f == 0 else ":%d" % f])
			_add(out, T, ids, str(kinds[i]), good, way, false, pools)
	if crew != "porters":                                      # O11: and the town helps
		_town(out, T, good, way, true, pools)
		if bool(L.get("cart", false)):
			_add(out, T, _many("cart:%d", int((T.plan.get("carriers", {}) as Dictionary).get("cart", 0))), "cart", good, way, true, pools)
	elif not may.is_empty():
		var C: Dictionary = T.plan.get("carriers", {})
		_add(out, T, _many("mule:town:%d", int(C.get("mule", 0))), "mule", good, way, false, pools)
		if bool(L.get("cart", false)):
			_add(out, T, _many("cart:%d", int(C.get("cart", 0))), "cart", good, way, false, pools)
	return out


## Who takes goods from a store house to a stall, a workshop, a building site: the mules given to the store house, else the town's; its carts too where the way has no steps. li: a link of the plan.
## keep (O11 step 9, GoodsLive.keepers): the family that keeps the stall: an adult of it fetches for this stall, so that no stall stands empty because the town has no porter.
static func of_link(T: Dictionary, li: Dictionary, pools := {}) -> Array:
	var out := _of_link(T, li, li.get("may", {}), pools)
	if li.has("given"):
		var own: Dictionary = (li.given as Dictionary).duplicate()
		own.erase("mule")                                      # (they are in it already)
		_given(out, str(li.of) if str(li.get("of", "")) != "" else str(li.from), own, str((li.get("goods", ["fish"]) as Array)[0]), bool(li.get("cart", false)), false, pools)
	return out if not li.has("may") else _obey(out, li.may)


static func _of_link(T: Dictionary, li: Dictionary, may: Dictionary, pools: Dictionary) -> Array:
	var out := []
	var good := str((li.get("goods", ["fish"]) as Array)[0])
	var way := "%s>%s" % [str(li.from), str(li.to)]
	_add(out, T, _many("mule:%s:%%d" % (str(li.of) if str(li.get("of", "")) != "" else str(li.from)), int(li.get("mules", 0))), "mule", good, way)   # (step 6: of = the store house in which it is set aside)
	if out.is_empty() or not may.is_empty():                     # (O12: the pill on this one way comes before the lock)
		_town(out, T, good, way, false, pools)
		if bool(li.get("beasts", false)):                       # O11 step 7: a road to another town: mules and carts; people only where a town has neither
			var C: Dictionary = T.plan.get("carriers", {})
			if int(may.get("porter", 0)) < 1 and (int(C.get("mule", 0)) > 0 and int(may.get("mule", 0)) >= 0 or int(C.get("cart", 0)) > 0 and bool(li.get("cart", false)) and int(may.get("cart", 0)) >= 0):
				out = out.filter(func(g): return g.kind != "person")
	_add(out, T, li.get("keep", []), "person", good, way, false, pools)   # O11 step 9: whoever keeps the stall fetches for it too, and nothing else
	if bool(li.get("dock", false)):                            # step 7: to or from the quay: the dockhouse's own men, before the town's people
		var men := []
		var names := _many("dock:%d", int(T.plan.get("dock", {}).get("men", 0)))
		if li.has("hand_cart"):                                # HC1: each has a hand cart, where one can go: li.hand_cart = how far it is that way
			_add(men, T, names, "handcart", good, way, false, pools)
		if men.is_empty() or float(li.eff) < float(li.hand_cart):   # (by hand only where that is any shorter)
			_add(men, T, names, "person", good, way, false, pools)
		for g: Crew in men:
			g.pool.dock = T
			g.eff = float(li.hand_cart) if g.kind == "handcart" else float(li.eff)
		if men.size() == 2:
			men[0].other = [men[1].room, men[1].eff]
			men[1].other = [men[0].room, men[0].eff]
		out = men + out
	if str(li.get("late", "")) != "":                          # step 7: nobody comes to the quay: the family that is to sell it
		_add(out, T, ["s1:" + str(li.late)], "person", good, way, true, pools)
	if bool(li.get("cart", false)):
		_add(out, T, _many("cart:%d", int((T.plan.get("carriers", {}) as Dictionary).get("cart", 0))), "cart", good, way, false, pools)
	_add(out, T, li.get("own", []), "person", good, way, true, pools)   # step 5: who needs it there, when nobody has come for long
	return out


## O7: who may carry fish off to a salting house, or salted fish from it: the town's porters and mules, and those of the place: the mules of the store house, the family that keeps the stall, the
## crew of the boat.
static func of_leftovers(T: Dictionary, place: String, pools := {}) -> Array:
	var out := []
	var way := place + ">"
	_town(out, T, "fish", way, false, pools)
	for li in T.plan.get("links", []):
		if str(li.from) == place:
			_add(out, T, _many("mule:%s:%%d" % place, int(li.get("mules", 0))), "mule", "fish", way, false, pools)
			break
	var seller := str(T.plan.get("salting", {}).get("sellers", {}).get(place, ""))
	if seller != "":
		var kinds: Array = Salting.rule().takes_live.stall_family
		for i in kinds.size():
			_add(out, T, ["s%d:%s" % [i + 1, seller]], str(kinds[i]), "fish", way, false, pools)
	if place.begins_with("land:"):
		for L in T.plan.get("landings", []):
			if "land:" + str(L.house) == place and str(L.get("crew", "")) != "porters":
				out.append_array(_of_landing(T, L, {}, pools).filter(func(g): return not g.help))   # (the town's are in it already)
	var may: Dictionary = T.plan.get("salting", {}).get("may", {}).get(place, {})   # O12
	return out if may.is_empty() else _obey(out, may)


# ---------------------------------------------------------------- who goes

static func is_free(T: Dictionary, id: String, t: float) -> bool:
	return float(T.busy.get(id, 0.0)) <= t


static func first_free(T: Dictionary, group: Crew, t: float) -> String:
	var i := group.pool.first(T.busy, t)
	return "" if i < 0 else str(group.ids[i])


static func any_free(T: Dictionary, groups: Array, t: float) -> bool:
	return any_of(groups, T.busy, t)


static func any_of(groups: Array, busy: Dictionary, t: float) -> bool:
	var now := went
	for g: Crew in groups:
		var p := g.pool
		if (p._first if p._t == t and p._went == now else p.first(busy, t)) >= 0:   # (Pool.first, without the call: this is asked thousands of times a day)
			return true
	return false


## From last_call_h hours before dusk anybody may leave part full, so that nothing waits past dusk.
static func last_call(t: float) -> bool:
	return fposmod(t, 24.0) >= float(Coin.cfg.day.dusk_hour) - float(RealCarry.cfg.carriers.last_call_h)


## The one to send now: {"id", "kind", "room"}, or {} to wait. n: how much waits there; coming: more is on its way to that place; helped: the town's own may fetch less than a full load too.
static func pick(T: Dictionary, groups: Array, n: int, coming: bool, t: float, helped := true) -> Dictionary:
	var g := choose(T, groups, n, coming, t, helped)
	return {} if g == null else {"id": first_free(T, g, t), "kind": g.kind, "room": g.room, "help": g.help}


## O6: what waits for this group: the goods themselves and what else one of it could take along on a round (more: Rounds.beside).
static func _with(n: int, g: Crew, more: Array) -> int:
	for m in more:
		if (m[1] as Dictionary).has(g.pool):
			n += int(m[3])
	return n


## The same: the group whose first free one goes, null = wait. D: whether more is coming is only asked for (LiveDay.coming) when it matters: D, and the place and good.
## must (SH1, filling a store house): 1 = nobody goes with less than he can take, and no child by itself; 2 = the same, and a child may go along (there was a full load for a grown-up).
## O12: is somebody free whom the player prefers here, only those are asked; and while they wait for a full load the others wait too. Nobody of them free: everybody who may.
static func choose(T: Dictionary, groups: Array, n: int, coming: bool, t: float, helped := true, D: LiveDay = null, place := "", good := "", more := [], must := 0) -> Crew:
	var busy: Dictionary = T.busy
	for g: Crew in groups:
		if g.may > 0 and g.room > 0 and g.pool.first(busy, t) >= 0:
			groups = groups.filter(func(o): return o.may > 0)
			break
	var least := 1 << 30                                       # the least that somebody who is free takes in one go
	var lightest := 1 << 30                                    # and that anybody here takes, free or not
	var own := n
	for g: Crew in groups:
		var r := g.full
		if not more.is_empty():
			n = _with(own, g, more)
		if not g.other.is_empty() and not g.sooner(n):                  # HC1
			continue
		if r <= 0 or (not helped and g.help and (n < r or g.person)):
			continue
		if r < lightest:
			lightest = r
		if r < least and g.pool.first(busy, t) >= 0:
			least = r
	if least == 1 << 30:
		return null
	var last := last_call(t)
	var best: Crew = null
	var fill := 0.0
	var part := float(GoodsLive.cfg().get("part_full", 0.3333))
	for g: Crew in groups:
		var room := g.full
		if not more.is_empty():
			n = _with(own, g, more)
		if not g.other.is_empty() and not g.sooner(n):
			continue
		if room <= 0 or (not helped and g.help and (n < room or g.person)) or g.pool.first(busy, t) < 0:
			continue
		var take := mini(room, n)
		if must > 0 and (take < room or must == 1 and g.kind == "child"):
			continue
		if take < room and not last:                             # part full: only when nothing more is coming, and nobody lighter who is free could take it full
			if coming or (least < room and least <= n) or (lightest < least and float(take) < float(room) * part):
				continue
			if D != null:
				if D.coming(place, good, t):
					coming = true
					continue
				D = null
		var f := float(take) / float(room)
		if best == null or f > fill + 0.0001 or (absf(f - fill) <= 0.0001 and g.room > best.room):
			best = g
			fill = f
	return best


# ---------------------------------------------------------------- who is out

## HC1: does he go the way a cart goes, without steps?
static func rolls(kind: String) -> bool:
	return kind == "cart" or kind == "handcart"


## HC1: how many of these crates count for the dockhouse's day: with a hand cart no more than he would have taken by hand, so that he goes as often as before and brings more.
static func counts(kind: String, n: int, good: String) -> int:
	return mini(n, maxi(1, LiveFish.load_of("person", good))) if kind == "handcart" else n


## He sets off with n crates and is back at `until`.
static func goes(T: Dictionary, id: String, until: float, n := 0) -> void:
	T.busy[id] = until
	went += 1
	if id.begins_with("dock:"):
		T["dock_used"] = int(T.get("dock_used", 0)) + n


## Step 7: the dockhouse's men have carried what they carry in a day (haul.json dockhouse.crane, and more in calm water).
static func dock_done(T: Dictionary) -> bool:
	return int(T.get("dock_used", 0)) >= int(T.plan.get("dock", {}).get("most", 0))


## A new day: the hours begin again, whoever is out stays out.
static func new_day(T: Dictionary) -> void:
	went += 1
	T.erase("dock_used")
	for k in T.busy.keys():
		T.busy[k] = float(T.busy[k]) - 24.0


## A placed thing is taken away: the mules of a store house get its new number. no: old name of a place -> new name, "" = gone.
static func renumber(T: Dictionary, no: Callable) -> void:
	var busy := {}
	for k in T.busy:
		var p := str(k).split(":")                              # ("mule:store:12:0": the mules of a store house)
		if p.size() == 4 and p[1] == "store":
			var kn: String = no.call("store:" + p[2])
			if kn != "":
				busy["%s:%s:%s" % [p[0], kn, p[3]]] = T.busy[k]
		else:
			busy[k] = T.busy[k]
	T.busy = busy
	went += 1
