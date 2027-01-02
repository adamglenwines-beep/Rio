class_name LiveDay
extends RefCounted
## O11 step 1 (28 Dec 2026): what the live rules (LiveFish) have worked out about a town and keep from one moment to the next, so that at each moment they look only where something has changed. Nothing
## here is a fact of its own: it is all made from the town's state T, is never saved, and can be thrown away at any time (then it is made again and every place is looked at once).
##
## look: the places from which somebody may be able to set off now. A place is looked at when goods come to it or leave it, when more no longer comes to it, when somebody who carries from it is back,
## at last call and at dawn, and with every new plan. A look that sends nobody leaves nothing behind, so looking too often costs time only; not looking when one should would change the game.
## A new kind of way (O11, steps 3 to 7) needs: its place in `origins`, its carriers' pools (both through _from), and `touched` wherever its goods change without _put or _send; inside a moment, whoever takes crates tells it with `taken` or `wants`.

const KEEP := 24                                             # so many towns and copies of towns at most (LiveFish.look_ahead plays on copies)
static var _kept: Array[LiveDay] = []


## What is made at a maker's or landed, and where it goes (a landing of the plan, L).
class Land extends RefCounted:
	var L: Dictionary
	var key := ""                          # land:<house>
	var to := ""
	var good := ""
	var cls := 1
	var keep := 0
	var groups: Array
	var moved_key := ""                    # key|good, as T.moved has it
	var no_way := false
	var to_heap := false                   # it goes to the loose heap, which is small
	var mates: Variant = null               # O6: whose goods may be fetched along with these (Rounds.near_lands); null = not asked yet
	var limited := false                   # SH1: it goes to a store house with a space and ranges of its own (StoreRules)
	var others := []                       # and the other store houses it may go to when that one takes no more: [[store, effort], ...], the nearest first
	var far := []                          # and the stalls that sell it, when no store house takes it: as `near`
	var near := []                         # stalls nearer than where it goes, which get what they need of it first: [[effort, stall, a cart's effort], ...]


## A way from a store house (or from what is set aside in it) to a stall, a works, a building site.
class Way extends RefCounted:
	var from := ""
	var to := ""
	var eff := INF
	var eff_cart := INF
	var goods: Array
	var good := ""                         # the first of them
	var supply := false
	var own := false
	var keep_back := 0
	var leave := 0                         # step 7: so many stay for the neighbours who fetch it here
	var limited := false                   # SH1: it ends at a store house with a space and ranges of its own
	var late := false                      # step 7: he who needs it comes when it has lain on the quay for so long
	var fill := -1
	var spill := ""                        # TRADE1: only while this store house has no room (what the trading ship sold, straight from the quay to a stall)
	var fresh := -1                        # only crates landed on this day or later, the freshest first (seafood for a boat: BoatsLive)
	var why := ""
	var groups: Array
	var cap: Dictionary
	var cls := 1
	var no := 0
	var turn := -1                         # step 6: begun as the how many-th
	var wait := ""                         # the place whose waiting counts for own
	var moved_key := ""                    # from|good
	var to_key := ""                       # to|good
	var most := 0                          # how many crates the one takes who goes now (LiveFish._link_goes)
	var base := ""                         # O6: where he sets out: `from`, or the store house in which it is set aside (Rounds.base_of)
	var near: Variant = null               # the other ways that may join it on a round (Rounds.near_ways); null = not asked yet
	var may: Dictionary = {}               # O12: what the player has set for this way
	var more: Array = []                   # and what could go along when it was last asked who goes (Rounds.beside)


## A family that buys its food at the market. The stalls it may go to and what they sell are numbers here (LiveDay.stalls, kinds).
class Shopper extends RefCounted:
	var S: Dictionary
	var fam := ""
	var first := true                      # it has no other food: it may go before noon
	var way := true
	var at: PackedInt32Array               # the stall of each choice
	var kind: PackedInt32Array             # and which food there
	var n := 0                             # crates in its larder
	var ate := 0                           # how many different foods it ate lately
	var is_short := false                  # counted in _short
	var wants := false                     # it has not shopped today and there is room in its larder


var T: Dictionary
var plan_no := -1
var landings: Array[Land] = []         # in the plan's order
var landing_of := {}                   # house -> L
var links: Array[Way] = []             # in the plan's order
var stock_is = null                    # O11 step 4: the town's stock (its hash) when its crates were last seen to be the same (StockLive.settle); null = look again
var made_now := false                  # made afresh by StockLive.settle, for the moment that comes next
var stock_moved := true                # and whether anything has been carried since
var fams := {}                         # the families that shop here
var origins := {}                      # every place from which something is carried
var serves := {}                       # "@place" (it is time for this place) -> {the places from which it is brought: true}
var look := {}
var _buys_of := {}                     # see buys_of()
var _buys_stale := true
var buy := {}                          # the goods that families without a walk may buy now (from noon on)
var half := {}                         # {"now", "cls"}: a moment that goes on in the next picture (LiveFish._moment)
var pools_of := {}                     # carrier -> the pools he is in (WhoCarries.Pool: those who are alike; each knows the places they carry from)
var due := false                       # loads have arrived (since clock())
var back := false                      # carriers are back
var lands_next := INF                  # when the next boat lands
var _arrive := PackedFloat64Array()    # when each load arrives, the soonest first
var _ends := PackedFloat64Array()      # when each carrier is back, and the hours the rules know of
var _who := PackedStringArray()        # who it is ("" = an hour)
var _last := false                     # last call, daylight: as at the last moment
var _day := false
var shoppers: Array[Shopper] = []      # in the plan's order; see waiting()
var stalls: PackedStringArray = []     # every stall somebody shops at
var stall_no := {}                     # its number
var kinds: Array = []                  # every food at a stall: [number of the stall, food, "stall|food", the most its market sells a day (-1 = no such bound), its count in T.capped]
var kind_no := {}                      # "stall|food" -> its number
var _shopper_of := {}                  # family -> [Shopper]
var _short := {}
var _stale := true
var _moved := {}                       # T.moved
var _day_h := 0.0                      # the hours of all days before today
var _waited_h := 24.0
var _have := {}                        # place -> {good: crates, "": all of them}: counted once a moment (have)
var _road := {}                        # "place|good" -> crates on their way there (on_road)
var _road_stale := true
var _road_sp := {}                     # SH1: store house -> the spaces that what is on its way there will take
var shut := {}                         # SH1: store house -> {good: {places from which it is brought, and which wait until there is less of it there}}; good "" = until anything leaves
var _pools := {}                       # name -> WhoCarries.Pool
var _crews := {}                       # way -> [what its groups were made from, the groups]: tomorrow's plan mostly has the same ways (_crew)
var _crews_for := []                   # and what they all hang on
var _wanters := {}                     # "place|good" -> the families that have this place as their nearest for this good
var sold := {}                         # the goods that are bought on the way (GoodsLive.keys) -> how many families a crate serves
var _left := {}                        # O7: place -> the groups that take its leftovers
var fetch := {}                        # O11 step 5: "place|good" -> [place, good]: what those who need it there may fetch themselves when nobody comes (WorksLive.fetch_hour)
var _fetch_goods := {}                 # the same: place -> [goods]
var keeping := {}                      # the store houses some goods of which may leave only when there is more of it than the player keeps back: more in one of them lets another send
var sated := {}                        # "place|good": enough lies there or is on its way (LiveFish._link_goes); forgotten whenever goods come or go anywhere by another hand
var _landing_no := {}                  # place -> the numbers of its landings
var by_base := {}                      # O6: place where one sets out -> the ways from there
var lands_to := {}                     # place -> the landings whose goods go there
var hops := {}                         # "a>b" -> [effort, a cart's, DEMO-EFFORT2: the same from b to a] between two places (Rounds.plan)
var _along := {}                       # place -> [the places whose goods may go along with what lies there]: something new there is a reason to look at them too
var _shared := {}                      # the store houses for which that is still to be written down
var rounds := false                    # may one trip have several stops
var _links_from := {}                  # place -> {good: the ways that start there with it}
var _links_to := {}                    # place -> the ways that end there
var _lands_to := {}                    # "place|good" -> the landings whose goods go there
var piece_hours := []                 # O16: the hours at which families go for furniture (Furniture.hours)
var works_next := -INF                 # and the next hour at which a works or workshop uses up what lies at its door (WorksLive.moment)
var sites := {}                        # O11 step 6: the building sites to which something has come since BuildLive.after looked last
var sites_all := true                  # ... all of them (a town just loaded, or a LiveDay just made)
var piles: BoatsLive.Piles = null      # O11 step 7: what the boats take, looked up once (BoatsLive.moment)
var ways := []                         # O7: [effort, place, salting house], the nearest first
var salts := {}                        # and the salting houses' own places
var salt_from := INF                   # from this hour on they take leftovers


## What is kept for this very town (not for another that looks the same: a copy has its own).
static func of(town: Dictionary, afresh := false) -> LiveDay:
	for d in _kept:
		if is_same(d.T, town):
			if afresh or d.plan_no != int(town.get("plan_no", 0)):
				d.build()
			return d
	var d := LiveDay.new()
	d.T = town
	d.build()
	_kept.append(d)
	if _kept.size() > KEEP:
		_kept.pop_front()
	return d


## The same, or null when nothing is kept for it.
static func kept(town: Dictionary) -> LiveDay:
	for d in _kept:
		if is_same(d.T, town):
			return d
	return null


static func forget(town := {}) -> void:
	if town.is_empty():
		_kept.clear()
	else:
		_kept = _kept.filter(func(d): return not is_same(d.T, town))


## Goods have come to this place or gone from it by another hand than the rules'.
static func touched(town: Dictionary, place := "") -> void:
	var d := kept(town)
	if d == null:
		return
	d.sated = {}
	if place == "":
		d.look_everywhere()
	else:
		d._touched(place)


## Goods have come to this place. (Nothing more is wanted anywhere for that, so what had enough still has.)
static func came(town: Dictionary, place: String) -> void:
	var d := kept(town)
	if d != null:
		d._touched(place)


func _touched(place: String) -> void:
	_have.erase(place)
	look[place] = true
	if shut.has(place):
		_opens(place, "")
	if not keeping.is_empty() and StockLive.is_store(place):
		look.merge(keeping)
	_fetch_at(place)
	if place.begins_with("site:"):
		sites[place] = true
	elif place.begins_with("land:") and landing_of.has(place.substr(5)):
		_help_at(place, str(landing_of[place.substr(5)].get("good", "fish")))


## Everything afresh, from T as it is.
func build() -> void:
	plan_no = int(T.get("plan_no", 0))
	var P: Dictionary = T.get("plan", {})
	landings = []
	landing_of = {}
	links = []
	fams = {}
	origins = {}
	serves = {}
	_left = {}
	_buys_stale = true
	buy = {}
	pools_of = {}
	var all_for := [P.get("carriers", {}), LiveFish.cfg.loads.duplicate(), RealCarry.on, P.get("dock", {}).get("men", 0)]
	if _crews_for != all_for:                                  # (more porters, or another number of crates to a load: all groups anew. What the player may choose for a way, O12, belongs here too)
		_crews_for = all_for.duplicate(true)
		_crews = {}
		_pools = {}
	for k in _pools:
		(_pools[k] as WhoCarries.Pool).places = {}
		(_pools[k] as WhoCarries.Pool).known = false
	var had := _crews
	_crews = {}
	_wanters = {}
	_have = {}
	_road_stale = true
	shut = {}
	_waited_h = float(GoodsLive.cfg().get("waited_h", 24.0))
	sold = {}
	for g in GoodsLive.keys():
		sold[g] = StockLive.serves(g)
	half = {}
	ways = []
	piles = null
	salts = {}
	salt_from = Salting.from_hour()
	stock_is = null
	stock_moved = true
	made_now = false
	_stale = true
	_arrive = PackedFloat64Array()
	_ends = PackedFloat64Array()
	_who = PackedStringArray()
	for S in P.get("shoppers", []):
		fams[str(S.fam)] = true
	for L in P.get("landings", []):
		if not landing_of.has(str(L.house)):
			landing_of[str(L.house)] = L
	if not RealCarry.on:
		return
	for L in P.get("landings", []):
		var good := str(L.get("good", "fish"))
		var e := Land.new()
		e.L = L
		e.key = "land:" + str(L.house)
		e.to = str(L.get("to", ""))
		e.groups = _crew(had, "%s>%s" % [e.key, e.to], [good, L.get("crew", ""), L.get("mules", 0), L.get("fams", 1), L.get("cart", false), L.get("fetch", []), L.get("may", {}), L.get("given", {})], L, true)
		e.good = good
		e.cls = int(L.get("cls", GoodsLive.class_of(good)))
		e.keep = int(L.get("keep", 0))
		e.moved_key = e.key + "|" + good
		e.no_way = e.to == "" or is_inf(float(L.eff))
		e.to_heap = e.to == StockLive.HEAP and StockLive.has(good)
		e.limited = StoreRules.has_rules(T, e.to)
		e.others = L.get("others", [])
		for s in L.get("far", []):
			e.far.append([s[0], s[1], s[2], e.groups])
		for s in L.get("near", []):                           # (O12: each way has its own pill, so its own carriers once he has set anything on it or on the other)
			var own: Dictionary = s[3] if s.size() > 3 else {}
			var g: Array = e.groups
			if not own.is_empty() or L.has("may"):
				var L2: Dictionary = L.duplicate()
				L2.erase("may")
				if not own.is_empty():
					L2["may"] = own
				L2["cart"] = not is_inf(float(s[2])) and int(own.get("cart", 0)) >= 0
				g = _crew(had, "%s>%s" % [e.key, s[1]], [good, L.get("crew", ""), L.get("mules", 0), L.get("fams", 1), L2.cart, L.get("fetch", []), own], L2, true)
				_from(e.key, g)
			e.near.append([s[0], s[1], s[2], g])
		landings.append(e)
		_from(e.key, e.groups)
	var caps: Dictionary = P.get("caps", {})
	_links_from = {}
	_links_to = {}
	by_base = {}
	lands_to = {}
	rounds = Rounds.on()
	hops = P.get("hops", {})
	if rounds:
		_along = {}
		_shared = {}
		for e in landings:
			(lands_to.get_or_add(e.to, []) as Array).append(e)
		for k: String in hops:
			if k.begins_with("land:"):
				var a := k.get_slice(">", 0)
				var b := k.get_slice(">", 1)
				(_along.get_or_add(a, []) as Array).append(b)
				(_along.get_or_add(b, []) as Array).append(a)
	for li in P.get("links", []):
		_link(li, caps, had)
	for H in Salting.houses(T):
		salts[str(H.key)] = true
		_from(str(H.key), leftovers(str(H.key)))
		for k in H.ways:
			ways.append([float(H.ways[k]), str(k), str(H.key)])
	ways.sort()
	sated = {}
	_landing_no = {}
	_lands_to = {}
	for i in landings.size():
		(_landing_no.get_or_add(landings[i].key, []) as Array).append(i)
		(_lands_to.get_or_add(landings[i].to + "|" + landings[i].good, []) as Array).append(landings[i])
	keeping = {}
	fetch = {}                                                 # step 5: when who needs a good may fetch it himself
	_fetch_goods = {}
	for e in links:
		if e.keep_back > 0:
			keeping[e.from] = true
		_fetches(e)
	works_next = -INF
	# the moments to come
	for ld in T.loads:
		_arrive.append(float(ld.arrive))
	_arrive.sort()
	var now := float(T.hour)
	for id in T.busy:
		if float(T.busy[id]) > now:
			_at(float(T.busy[id]), id)
	var soon := float(RealCarry.cfg.carriers.coming_soon_h)
	lands_next = INF
	for L in P.get("landings", []):
		if not bool(L.get("landed", false)):
			var h := LiveFish.lands(L)
			_at(h, "")
			_at(h - soon, "")
			lands_next = minf(lands_next, h)
	var D: Dictionary = Coin.cfg.day
	var dusk := float(D.dusk_hour)
	for h in [float(D.dawn_hour), float(RealCarry.cfg.fish.others_from_hour), Salting.from_hour(), dusk - float(RealCarry.cfg.carriers.last_call_h), dusk, float(RealCarry.cfg.fish.spoil_hour)]:
		_at(h, "")
	for h in BoatsLive.hours(T):                               # O11 step 7
		_at(h, "")
	piece_hours = Furniture.hours(P)                           # O16
	for h in piece_hours:
		_at(h, "")
	var noon := float(RealCarry.cfg.fish.others_from_hour)       # O11: from then on one buys without a walk, one good after the other
	var i := 0
	for g in P.get("buys", {}):
		_at(noon + i * float(GoodsLive.cfg().noon_step_h), "#" + g)
		if now > noon:
			buy[g] = true
		i += 1
	for e in landings:                                         # O11: when the town's people may come for what a maker has lying there
		serves["@" + e.key] = {e.key: true}
		if LiveFish.held(T, e.key) > 0:
			_help_at(e.key, e.good)
	for k in fetch:
		if not (T.get("moved", {}) as Dictionary).has(k):        # (a new place: it is waited for from now on. Here and not while planning: a plan may be made several times before one is kept)
			LiveFish._moved(T, fetch[k][0], fetch[k][1])
		_at(WorksLive.fetch_hour(T, fetch[k][0], fetch[k][1]), "@" + str(fetch[k][0]))
	for U in P.get("works", []):
		if not bool(U.get("cut", false)) and not is_inf(float(U.hour)):
			_at(float(U.hour), "")
	due = true
	back = true
	look_everywhere()


## The landings at these places from which somebody can bring something now, in the plan's order. (Also those with no way at all, and those that had none until now: LiveFish._boat_leg notes it.)
func landings_at(places: Dictionary, t: float) -> Array[Land]:
	var no := PackedInt32Array()
	var lying: Dictionary = T.places
	var busy: Dictionary = T.busy
	var stuck: Dictionary = T.stuck
	for k in places:
		if not _landing_no.has(k) or not lying.has(k) or lying[k].is_empty():
			continue
		var all: int = have(k)[""]
		for i: int in _landing_no[k]:
			var e := landings[i]
			if all > e.keep and (e.no_way or stuck.has(k) or WhoCarries.any_of(e.groups, busy, t)):
				no.append(i)
	if no.size() > 1:
		no.sort()
	var out: Array[Land] = []
	for i in no:
		out.append(landings[i])
	return out


## The ways that start at these places, have something to bring and somebody who is free. (From a store house go dozens of ways, of a dozen goods: only those of the goods that lie there are gone through.)
func links_at(places: Dictionary, t: float) -> Array[Way]:
	var out: Array[Way] = []
	var lying: Dictionary = T.places
	var busy: Dictionary = T.busy
	for k in places:
		if not _links_from.has(k) or not lying.has(k) or lying[k].is_empty():
			continue
		var by: Dictionary = _links_from[k]
		for g in have(k):
			if by.has(g):
				for e: Way in by[g]:
					if not (e.fill >= 0 and sated.has(e.to_key)) and e.eff < INF and WhoCarries.any_of(e.groups, busy, t) and (e.goods.size() == 1 or not out.has(e)):
						out.append(e)
	return out


## The groups of carriers of a way: yesterday's if nothing about them has changed.
func _crew(had: Dictionary, way: String, by: Array, of: Dictionary, landing: bool) -> Array:
	var k: Array = had.get(way, [])
	if k.is_empty() or k[0] != by:
		k = [by, WhoCarries.of_landing(T, of, _pools) if landing else WhoCarries.of_link(T, of, _pools)]
	_crews[way] = k
	return k[1]


## O6: how far it is from one stop to another: [on foot, by cart]; [] = not near each other.
func hop(a: String, b: String) -> Array:
	return hops.get(a + ">" + b if a < b else b + ">" + a, [])


## O6: these places and those whose goods may go along with theirs.
func with_neighbours(places: Dictionary) -> Dictionary:
	for base in _shared:
		var froms := {}
		for e: Way in by_base[base]:
			froms[e.from] = true
		for k in froms:
			_along[k] = froms.keys()
	_shared = {}
	if _along.is_empty():
		return places
	var more := {}
	for k in places:
		for o in _along.get(k, []):
			more[o] = true
	places.merge(more)
	return places


## One way from a store house (or from what is set aside in it, step 6) to where its goods are wanted.
func _link(li: Dictionary, caps: Dictionary, had := {}) -> Way:
	var e := Way.new()
	e.goods = (li.get("goods", ["fish"]) as Array).map(func(g): return str(g))
	e.good = e.goods[0]
	e.from = str(li.from)
	e.to = str(li.to)
	e.eff = float(li.eff)
	e.eff_cart = float(li.get("eff_cart", li.eff))              # (N5b: a cart's own way, without steps)
	e.to_key = e.to + "|" + e.good
	e.moved_key = e.from + "|" + e.good
	e.cap = caps.get(e.to_key, {})
	e.supply = e.to.get_slice(":", 0) in StockLive.OWN
	e.limited = StoreRules.has_rules(T, e.to)
	e.own = li.has("own")
	e.leave = int(li.get("leave", 0))
	e.late = li.has("late")
	e.may = li.get("may", {})
	e.keep_back = int(li.get("keep_back", 0))
	e.fill = int(li.get("fill", -1))
	e.spill = str(li.get("spill", ""))
	e.why = str(li.get("why", "bought"))
	e.groups = _crew(had, "%s>%s|%s" % [e.from, e.to, e.good], [e.goods, li.get("mules", 0), li.get("cart", false), li.get("of", ""), li.get("own", []), li.get("dock", false), li.get("hand_cart", INF), e.eff if li.has("hand_cart") else 0.0, li.get("late", ""), li.get("beasts", false), li.get("keep", []), li.get("may", {}), li.get("given", {})], li, false)
	e.cls = int(li.get("cls", GoodsLive.class_of(e.good)))
	e.no = links.size()
	e.turn = int(li.get("turn", -1))                           # (step 6: turn = begun as the how many-th; wait = the place whose waiting counts for own)
	e.wait = str(li.get("wait", li.to))
	links.append(e)
	for g in e.goods:
		((_links_from.get_or_add(e.from, {}) as Dictionary).get_or_add(g, []) as Array).append(e)
	(_links_to.get_or_add(e.to, []) as Array).append(e)
	if rounds:
		e.base = Rounds.base_of(li)
		for o: Way in by_base.get_or_add(e.base, []):
			o.near = null
		by_base[e.base].append(e)
		if e.base != e.from:                                     # (set aside in a store house: all that lies in it may go along)
			_shared[e.base] = true
	_from(e.from, e.groups)
	return e


## Step 5: when who needs what this way brings may fetch it himself.
func _fetches(e: Way) -> void:
	if e.own:
		(serves.get_or_add("@" + e.wait, {}) as Dictionary)[e.from] = true
		var k := e.wait + "|" + e.good
		if not fetch.has(k):
			(_fetch_goods.get_or_add(e.wait, []) as Array).append(e.good)
		fetch[k] = [e.wait, e.good]


## O11 step 6: one more way in the middle of a day (BuildLive: something was ordered); who can go goes now.
func add_link(li: Dictionary) -> void:
	var e := _link(li, T.plan.get("caps", {}))
	_fetches(e)
	if e.own:
		_at(WorksLive.fetch_hour(T, e.wait, e.good), "@" + e.wait)
	look[e.from] = true
	T["next"] = float(T.hour)


## Step 5: more of this good is wanted at a place of its own (some was used up there): who can bring it is looked for, and later on whoever needs it may go himself.
func wants(place: String, good: String) -> void:
	_have.erase(place)
	sated.erase(place + "|" + good)
	for e: Way in _links_to.get(place, []):
		if e.good == good:
			look[e.from] = true
	_fetch_at(place)


## It is the hour that was noted for this place: does somebody there still wait for goods, or has a carrier set out since?
func _still_waits(place: String, t: float) -> bool:
	for g: String in _fetch_goods.get(place, []):
		if not sated.has(place + "|" + g) and WorksLive.fetch_hour(T, place, g) <= t + 0.0001:
			return true
	return false


func _fetch_at(place: String) -> void:
	for g: String in _fetch_goods.get(place, []):
		_at(WorksLive.fetch_hour(T, place, g), "@" + place)


## The hour from which the town helps to fetch this good from its maker: help_after_h after somebody last came for it.
func _help_at(place: String, good: String) -> void:
	_at(LiveFish.since(T, place, good) + float(GoodsLive.cfg().help_after_h), "@" + place)


func _from(place: String, groups: Array) -> void:
	origins[place] = true
	for g: WhoCarries.Crew in groups:
		var p := g.pool
		if not p.known:
			p.known = true
			for id in p.ids:
				if pools_of.has(id):
					pools_of[id].append(p)
				else:
					pools_of[id] = [p]
		p.places[place] = true


## This carrier may be free again (or his whole group has gone): the places he carries from are looked at.
func _look_of(id: String) -> void:
	for p: WhoCarries.Pool in pools_of.get(id, []):
		look.merge(p.places)


func _at(hour: float, id: String) -> void:
	var i := _ends.bsearch(hour)
	_ends.insert(i, hour)
	_who.insert(i, id)


func look_everywhere() -> void:
	sated = {}                                                 # (goods went by another hand: a boat took them)
	look = origins.duplicate()
	_have.clear()


# ---------------------------------------------------------------- the hours

## It is `t` now: who has arrived, who is back.
func clock(t: float) -> void:
	var n := _arrive.bsearch(t, false)
	due = due or n > 0
	if n > 0:
		_arrive = _arrive.slice(n)
	n = _ends.bsearch(t, false)
	if n > 0:
		for i in n:
			var w := _who[i]
			if w == "":
				continue
			if w.begins_with("#"):
				buy[w.substr(1)] = true
			elif w.begins_with("@") and w.substr(1).get_slice(":", 0) in StockLive.OWN:
				if _still_waits(w.substr(1), t):
					look.merge(serves.get(w, {}))
			elif w.begins_with("@"):
				back = true
				look.merge(serves.get(w, {}))
			else:
				back = true
				_look_of(w)
		_ends = _ends.slice(n)
		_who = _who.slice(n)
	var last := WhoCarries.last_call(t)
	var day := LiveFish.day_time(t)
	if last != _last or day != _day:
		_last = last
		_day = day
		look_everywhere()


## The next moment after `t` at which anything can change.
func next(t: float) -> float:
	var after := t + 0.00001
	var e := INF
	var i := _arrive.bsearch(after, false)
	if i > 0:
		e = t + 0.001                                           # (never left behind)
	if i < _arrive.size():
		e = minf(e, _arrive[i])
	i = _ends.bsearch(after, false)
	if i < _ends.size():
		e = minf(e, _ends[i])
	return e


## Somebody is on his way and arrives then.
func sent(arrives: float) -> void:
	_arrive.insert(_arrive.bsearch(arrives), arrives)


## A carrier has set off with goods from `from`; he is back at `until`.
func gone(from: String, to: String, arrives: float, id: String, until: float) -> void:
	sent(arrives)
	_at(until, id)
	if _fetch_goods.has(to):                                  # (somebody has set out: who needs it waits again)
		for g: String in _fetch_goods[to]:
			LiveFish._moved(T, to, g)
		_fetch_at(to)
	if _fetch_goods.has(from):                                # (step 6: a building site waits by what lies set aside for it)
		_fetch_at(from)
	var L: Dictionary = landing_of.get(from.substr(5), {}) if from.begins_with("land:") else {}
	if not L.is_empty():
		_help_at(from, str(L.get("good", "fish")))
	var most := 0                                              # O11: the last of them has gone: somebody heavier may now leave with a part of his load
	var free := false
	for p: WhoCarries.Pool in pools_of.get(id, []):
		if p.ids.size() > most:                                  # (those he goes with: the largest group he is in)
			most = p.ids.size()
			free = p.first(T.busy, float(T.hour)) >= 0
	if not free:
		_look_of(id)
	look[from] = true                                         # (less waits there now, which may be enough for somebody heavier to go with a part)
	if not L.is_empty():
		var there := str(L.get("to", ""))
		if there != to:
			look[there] = true                                    # (O7: what was to come there went to the salting house instead)


# ---------------------------------------------------------------- the families

## Who shops here, in numbers. What a family has in its larder and whether it has been out is asked by _look_at. A family whose choices are the same as yesterday stays as it was.
func _shoppers() -> void:
	shoppers = []
	var had := _shopper_of
	_shopper_of = {}
	if kinds.size() > 300:                                      # (stalls come and go: once in a while the numbers begin anew)
		had = {}
		stalls = []
		stall_no = {}
		kinds = []
		kind_no = {}
	for S: Dictionary in T.plan.get("shoppers", []):
		var fam: String = S.fam
		var s: Shopper = null
		if had.has(fam) and had[fam][0].S == S:
			s = had[fam][0]
			s.is_short = false
		else:
			s = Shopper.new()
			s.S = S
			s.fam = fam
			s.first = bool(S.get("first", true))
			s.way = not is_inf(float(S.eff))
			for o: Dictionary in LiveFish._options(S):
				var food: String = o.get("good", "")
				var k: String = o.stall + "|" + food
				var no: int = kind_no.get(k, -1)
				if no < 0:
					no = kinds.size()
					kind_no[k] = no
					if not stall_no.has(o.stall):
						stall_no[o.stall] = stalls.size()
						stalls.append(o.stall)
					kinds.append([stall_no[o.stall], food, k, -1, ""])
				s.kind.append(no)
				s.at.append(kinds[no][0])
		s.ate = LiveFish._kinds_eaten(T, fam)
		shoppers.append(s)
		if _shopper_of.has(fam):
			_shopper_of[fam].append(s)
		else:
			_shopper_of[fam] = [s]
	var caps: Dictionary = T.plan.get("caps", {})
	for K: Array in kinds:
		var c: Dictionary = caps.get(K[2], {})
		K[3] = -1 if c.is_empty() else int(c.most)
		K[4] = "" if c.is_empty() else "sold|%s|%s" % [str(c.market), str(c.good)]


func _look_at(s: Shopper) -> void:
	var out: bool = T.shopped.has(s.fam)
	if not out:
		s.n = LiveFish._larder_n(T, s.fam)
	s.wants = not out and s.n < LiveFish.larder_size() and not (T.get("at_maker", {}) as Dictionary).has(s.fam)   # (at_maker: its grown-up is fetching furniture)
	if s.wants and s.S.has("own") and OwnFood.waits(T, s.S, s.n):   # FOOD1: its own food comes today, and that is what it needs
		s.wants = false
	var short_ := not out and s.n < int(LiveFish.cfg.larder)
	if short_ != s.is_short:
		s.is_short = short_
		var stall := str(s.S.stall)
		_short[stall] = int(_short.get(stall, 0)) + (1 if short_ else -1)


## The families that shop here; those with `wants` have not been out today and have room in their larder.
func waiting() -> Array[Shopper]:
	if _stale:
		_stale = false
		_shoppers()
		_short = {}
		for s in shoppers:
			_look_at(s)
	return shoppers


## How many families with an empty larder shop at each stall.
func short() -> Dictionary:
	waiting()
	return _short


## This family's larder has changed, or it has set out.
func family_changed(fam: String) -> void:
	if not _stale:
		for s: Shopper in _shopper_of.get(fam, []):
			_look_at(s)


func families_changed() -> void:
	_stale = true


## O11: where a house can buy what is bought on the way: {good: [the places, the nearest first]}. (Put together when the first of the day comes by.)
func buys_of(house: String) -> Dictionary:
	if _buys_stale:
		_buys_stale = false
		_buys_of = {}
		var buys: Dictionary = T.plan.get("buys", {})
		for g in buys:
			for b: Array in buys[g]:
				var h: String = b[1]
				if _buys_of.has(h):
					_buys_of[h][g] = b[3]
				else:
					_buys_of[h] = {g: b[3]}
	return _buys_of.get(house, {})


## How many crates of a good this stall can use: [for families who have not bought today, for a whole day of them all]. For food: the families that may buy it here, whatever else they may choose.
func needs(stall: String, good: String) -> Array:
	if sold.has(good):
		return [GoodsLive.want_at(T, stall, good), ceili(float(wanters(stall, good).size()) / float(sold[good]))]
	var now := 0
	var all := 0
	waiting()
	var no: int = kind_no.get(stall + "|" + good, -1)
	for s in shoppers:
		if no >= 0 and s.kind.has(no):
			all += 1
			now += 1 if s.wants else 0
	return [now, all]


## The families that have this place as their nearest for a good that is bought on the way.
func wanters(place: String, good: String) -> PackedStringArray:
	var k := place + "|" + good
	if not _wanters.has(k):
		var out := PackedStringArray()
		for b in T.plan.get("buys", {}).get(good, []):
			if str(b[3][0]) == place:
				for f in int(b[2]):
					out.append("%s/%d" % [str(b[1]), f])
		_wanters[k] = out
	return _wanters[k]


# ---------------------------------------------------------------- what lies where, and what is on the road

## What lies at a place: {good: crates, "": all of them}. Counted once a moment and again when something is taken there or laid down (_touched, gone, wants, taken). Only for the rules inside a moment.
func have(place: String) -> Dictionary:
	if _have.has(place):
		return _have[place]
	var h := {"": 0}
	var all := 0
	for b: Array in T.places.get(place, []):
		var n: int = b[0]
		var g: String = b[2] if b.size() > 2 else "fish"
		h[g] = h.get(g, 0) + n
		all += n
	h[""] = all
	_have[place] = h
	return h


## SH1: the spaces taken in this store house, what is on its way there counted.
func used(place: String) -> int:
	on_road(place)
	StoreRules.ready()
	var h := have(place)
	var n: int = _road_sp.get(place, 0) + int(h.get("", 0))    # (every crate one space, and the more for those that take more)
	for g: String in StoreRules.cfg.space.takes:
		n += int(h.get(g, 0)) * (StoreRules.takes(g) - 1)
	return n


static func _spaces(items: Array) -> int:
	var n := 0
	for b: Array in items:
		n += int(b[0]) * StoreRules.takes(b[2] if b.size() > 2 else "fish")
	return n


## SH1: the goods here wait until there is less of this good in the store house (good "" = until anything leaves it): then this place is looked at again.
func waits_for(store: String, good: String, place: String) -> void:
	((shut.get_or_add(store, {}) as Dictionary).get_or_add(good, {}) as Dictionary)[place] = true


func _opens(store: String, good: String) -> void:
	for g in ([good, ""] if good != "" else (shut[store] as Dictionary).keys()):
		if shut[store].has(g):
			look.merge(shut[store][g])
			shut[store].erase(g)


## These crates have just been taken away from there: by a carrier, or by a family that buys them.
func taken(place: String, items: Array) -> void:
	var known := _have.has(place)
	var h: Dictionary = _have[place] if known else {}
	for b: Array in items:
		var g: String = b[2] if b.size() > 2 else "fish"
		if not sated.is_empty():
			sated.erase(place + "|" + g)                          # (there may be room for more now)
		if shut.has(place):
			_opens(place, g)
		if known:
			var left: int = h.get(g, 0) - b[0]
			h[""] -= b[0]
			if left > 0:
				h[g] = left
			else:
				h.erase(g)


## A new moment: what others did in between is seen.
func new_moment() -> void:
	_have.clear()
	_moved = T.get("moved", {})
	_day_h = float(T.day) * 24.0


## Has this good waited here for a whole day? key: "place|good".
func waited(key: String, t: float) -> bool:
	return _moved.has(key) and t - (_moved[key] - _day_h) >= _waited_h


## How many crates of a good are on their way to a place. key: "place|good".
func on_road(key: String) -> int:
	if _road_stale:
		_road_stale = false
		_road.clear()
		_road_sp.clear()
		for ld in T.loads:
			if ld.who != "shopper":
				if ld.to.begins_with("store:"):
					_road_sp[ld.to] = _road_sp.get(ld.to, 0) + _spaces(ld.items)
				for b in ld.items:
					var k: String = ld.to + "|" + (b[2] if b.size() > 2 else "fish")
					_road[k] = _road.get(k, 0) + int(b[0])
	return _road.get(key, 0)


## A load has set out (sign 1) or has come (-1); without items: some have turned round, it is all counted again.
func road(to := "", items := [], sign := 1) -> void:
	if items.is_empty():
		_road_stale = true
	elif not _road_stale:
		if to.begins_with("store:"):
			_road_sp[to] = _road_sp.get(to, 0) + sign * _spaces(items)
		for b: Array in items:
			var k: String = to + "|" + (b[2] if b.size() > 2 else "fish")
			_road[k] = _road.get(k, 0) + sign * int(b[0])


# ---------------------------------------------------------------- the ways

## Is more of this good on its way to this place, or soon will be?
func coming(place: String, good: String, t: float) -> bool:
	var k := place + "|" + good
	if on_road(k) > 0:
		return true
	var soon := t + float(RealCarry.cfg.carriers.coming_soon_h)
	for e: Land in _lands_to.get(k, []):
		if (not bool(e.L.get("landed", false)) and LiveFish.lands(e.L) <= soon) or have(e.key)[""] > e.keep:
			return true
	return false


## O7: who takes the leftovers of this place.
func leftovers(place: String) -> Array:
	if not _left.has(place):
		_left[place] = WhoCarries.of_leftovers(T, place, _pools)
	return _left[place]
