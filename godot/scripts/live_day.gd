class_name LiveDay
extends RefCounted
## O11 step 1 (28 Dec 2026): what the live rules (LiveFish) have worked out about a town and keep from one moment to the next, so that at each moment they look only where something has changed. Nothing
## here is a fact of its own: it is all made from the town's state T, is never saved, and can be thrown away at any time (then it is made again and every place is looked at once).
##
## look: the places from which somebody may be able to set off now. A place is looked at when goods come to it or leave it, when more no longer comes to it, when somebody who carries from it is back,
## at last call and at dawn, and with every new plan. A look that sends nobody leaves nothing behind, so looking too often costs time only; not looking when one should would change the game.
## A new kind of way (O11, steps 3 to 7) needs: its place in `origins`, its carriers in `serves` (both through _from), and look_at() wherever its goods change without _put or _send.

const KEEP := 24                                             # so many towns and copies of towns at most (LiveFish.look_ahead plays on copies)
static var _kept: Array[LiveDay] = []

var T: Dictionary
var plan_no := -1
var landings := []                     # [{"L", "key" (land:<house>), "to", "groups"}] in the plan's order
var landing_of := {}                   # house -> L
var links := []                        # [{"from", "to", "eff", "goods", "own", "cart", "groups", "cap", "cap_key"}] in the plan's order
var stock_is = null                    # O11 step 4: the town's stock (its hash) when its crates were last seen to be the same (StockLive.settle); null = look again
var made_now := false                  # made afresh by StockLive.settle, for the moment that comes next
var stock_moved := true                # and whether anything has been carried since
var fams := {}                         # the families that shop here
var origins := {}                      # every place from which something is carried
var serves := {}                       # carrier -> {the places it carries from: true}
var look := {}
var buys_of := {}                      # O11: house -> {good: [the places where it can buy it, the nearest first]}
var buy := {}                          # the goods that families without a walk may buy now (from noon on)
var half := {}                         # {"now", "cls"}: a moment that goes on in the next picture (LiveFish._moment)
var groups_of := {}                    # carrier -> the names of those he goes with (his group)
var due := false                       # loads have arrived (since clock())
var back := false                      # carriers are back
var lands_next := INF                  # when the next boat lands
var _arrive := PackedFloat64Array()    # when each load arrives, the soonest first
var _ends := PackedFloat64Array()      # when each carrier is back, and the hours the rules know of
var _who := PackedStringArray()        # who it is ("" = an hour)
var _last := false                     # last call, daylight: as at the last moment
var _day := false
var _waiting := []                     # see waiting()
var _short := {}
var _stale := true
var _left := {}                        # O7: place -> the groups that take its leftovers
var fetch := {}                        # O11 step 5: "place|good" -> [place, good]: what those who need it there may fetch themselves when nobody comes (WorksLive.fetch_hour)
var keeping := {}                      # the store houses some goods of which may leave only when there is more of it than the player keeps back: more in one of them lets another send
var sated := {}                        # "place|good": enough lies there or is on its way (LiveFish._link_goes); forgotten whenever goods come or go anywhere by another hand
var _landing_no := {}                  # place -> the numbers of its landings
var _links_from := {}                  # place -> the ways that start there
var works_next := -INF                 # and the next hour at which a works or workshop uses up what lies at its door (WorksLive.moment)
var piles := {}                        # O11 step 7: the ways to the quay's piles and the store houses (BoatsLive.moment)
var ways := []                         # O7: [effort, place, salting house], the nearest first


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
		d.look[place] = true
		if not d.keeping.is_empty() and StockLive.is_store(place):
			d.look.merge(d.keeping)
		d._fetch_at(place)
		if place.begins_with("land:") and d.landing_of.has(place.substr(5)):
			d._help_at(place, str(d.landing_of[place.substr(5)].get("good", "fish")))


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
	buys_of = {}
	buy = {}
	groups_of = {}
	half = {}
	ways = []
	piles = {}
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
		var e := {"L": L, "key": "land:" + str(L.house), "to": str(L.get("to", "")), "groups": WhoCarries.of_landing(T, L), "good": good, "cls": int(L.get("cls", GoodsLive.class_of(good))), "keep": int(L.get("keep", 0))}
		landings.append(e)
		_from(e.key, e.groups)
	var caps: Dictionary = P.get("caps", {})
	for li in P.get("links", []):
		_link(li, caps)
	for H in Salting.houses(T):
		_from(str(H.key), leftovers(str(H.key)))
		for k in H.ways:
			ways.append([float(H.ways[k]), str(k), str(H.key)])
	ways.sort()
	sated = {}
	_landing_no = {}
	_links_from = {}
	for i in landings.size():
		(_landing_no.get_or_add(landings[i].key, []) as Array).append(i)
	for e in links:
		(_links_from.get_or_add(e.from, []) as Array).append(e)
	keeping = {}
	fetch = {}                                                 # step 5: when who needs a good may fetch it himself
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
	var noon := float(RealCarry.cfg.fish.others_from_hour)       # O11: from then on one buys without a walk, one good after the other
	var i := 0
	for g in P.get("buys", {}):
		for b in P.buys[g]:
			(buys_of.get_or_add(str(b[1]), {}) as Dictionary)[g] = b[3]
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


## The landings, and the ways from store houses, that start at these places; the landings in the plan's order.
func landings_at(places: Dictionary) -> Array:
	var no := []
	for k in places:
		if _landing_no.has(k):
			no.append_array(_landing_no[k])
	no.sort()
	return no.map(func(i): return landings[i])


func links_at(places: Dictionary) -> Array:
	var out := []
	for k in places:
		if _links_from.has(k):
			out.append_array(_links_from[k])
	return out


## One way from a store house (or from what is set aside in it, step 6) to where its goods are wanted.
func _link(li: Dictionary, caps: Dictionary) -> void:
	var goods: Array = (li.get("goods", ["fish"]) as Array).map(func(g): return str(g))
	var cap: Dictionary = caps.get("%s|%s" % [str(li.to), goods[0]], {})
	links.append({"from": str(li.from), "to": str(li.to), "eff": float(li.eff), "goods": goods, "supply": str(li.to).get_slice(":", 0) in StockLive.OWN, "own": li.has("own"), "leave": int(li.get("leave", 0)), "late": li.has("late"), "keep_back": int(li.get("keep_back", 0)), "fill": int(li.get("fill", -1)), "why": str(li.get("why", "bought")), "groups": WhoCarries.of_link(T, li), "cap": cap, "cls": int(li.get("cls", GoodsLive.class_of(goods[0]))), "no": links.size(),
		"turn": int(li.get("turn", -1)), "wait": str(li.get("wait", li.to))})   # (step 6: turn = begun as the how many-th; wait = the place whose waiting counts for own)
	_from(links[-1].from, links[-1].groups)


## Step 5: when who needs what this way brings may fetch it himself.
func _fetches(e: Dictionary) -> void:
	if e.own:
		(serves.get_or_add("@" + e.wait, {}) as Dictionary)[e.from] = true
		fetch[e.wait + "|" + e.goods[0]] = [e.wait, e.goods[0]]


## O11 step 6: one more way in the middle of a day (BuildLive: something was ordered); who can go goes now.
func add_link(li: Dictionary) -> void:
	_link(li, T.plan.get("caps", {}))
	(_links_from.get_or_add(links[-1].from, []) as Array).append(links[-1])
	_fetches(links[-1])
	if links[-1].own:
		_at(WorksLive.fetch_hour(T, links[-1].wait, links[-1].goods[0]), "@" + links[-1].wait)
	look[str(li.from)] = true
	T["next"] = float(T.hour)


## Step 5: more of this good is wanted at a place of its own (some was used up there): who can bring it is looked for, and later on whoever needs it may go himself.
func wants(place: String, good: String) -> void:
	sated.erase(place + "|" + good)
	for e in links:
		if e.to == place and e.goods[0] == good:
			look[e.from] = true
	_fetch_at(place)


## It is the hour that was noted for this place: does somebody there still wait for goods, or has a carrier set out since?
func _still_waits(place: String, t: float) -> bool:
	for k in fetch:
		if fetch[k][0] == place and not sated.has(k) and WorksLive.fetch_hour(T, place, fetch[k][1]) <= t + 0.0001:
			return true
	return false


func _fetch_at(place: String) -> void:
	for k in fetch:
		if fetch[k][0] == place:
			_at(WorksLive.fetch_hour(T, place, fetch[k][1]), "@" + place)


## The hour from which the town helps to fetch this good from its maker: help_after_h after somebody last came for it.
func _help_at(place: String, good: String) -> void:
	_at(LiveFish.since(T, place, good) + float(GoodsLive.cfg().help_after_h), "@" + place)


func _from(place: String, groups: Array) -> void:
	origins[place] = true
	for g in groups:
		for id in g.ids:
			if not groups_of.has(id) or (groups_of[id] as Array).size() < (g.ids as Array).size():
				groups_of[id] = g.ids
			(serves.get_or_add(id, {}) as Dictionary)[place] = true


func _at(hour: float, id: String) -> void:
	var i := _ends.bsearch(hour)
	_ends.insert(i, hour)
	_who.insert(i, id)


func look_everywhere() -> void:
	sated = {}                                                 # (goods went by another hand: a boat took them)
	look = origins.duplicate()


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
			if _who[i].begins_with("#"):
				buy[_who[i].substr(1)] = true
			elif _who[i].begins_with("@") and _who[i].substr(1).get_slice(":", 0) in StockLive.OWN:
				if _still_waits(_who[i].substr(1), t):
					look.merge(serves.get(_who[i], {}))
			elif _who[i] != "":
				back = true
				look.merge(serves.get(_who[i], {}))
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
	if not fetch.is_empty() and to.get_slice(":", 0) in StockLive.OWN:   # (somebody has set out: who needs it waits again)
		for k in fetch:
			if fetch[k][0] == to:
				LiveFish._moved(T, to, fetch[k][1])
		_fetch_at(to)
	if from.begins_with("land:") and landing_of.has(from.substr(5)):
		_help_at(from, str(landing_of[from.substr(5)].get("good", "fish")))
	if not fetch.is_empty() and from.get_slice(":", 0) in StockLive.OWN:   # (step 6: a building site waits by what lies set aside for it)
		for k in fetch:
			if fetch[k][0] == from:
				_at(WorksLive.fetch_hour(T, from, fetch[k][1]), "@" + from)
	if id.begins_with("dock:") and WhoCarries.dock_done(T) or not (groups_of.get(id, []) as Array).any(func(o): return WhoCarries.is_free(T, o, float(T.hour))):   # O11: the last of them has gone: somebody heavier may now leave with a part of his load
		look.merge(serves.get(id, {}))
	look[from] = true                                         # (less waits there now, which may be enough for somebody heavier to go with a part)
	if from.begins_with("land:") and landing_of.has(from.substr(5)):
		var there := str(landing_of[from.substr(5)].get("to", ""))
		if there != to:
			look[there] = true                                    # (O7: what was to come there went to the salting house instead)


# ---------------------------------------------------------------- the families

## The families that have not shopped today and have room in their larder: [[S (the plan's), family, crates in the larder, who goes first (the lowest)]], in the plan's order.
func waiting() -> Array:
	if _stale:
		_stale = false
		_waiting = []
		_short = {}
		var size := LiveFish.larder_size()
		var least := int(LiveFish.cfg.larder)
		for S in T.plan.get("shoppers", []):
			var f := str(S.fam)
			if T.shopped.has(f):
				continue
			var n := LiveFish._larder_n(T, f)
			if n < least:
				_short[str(S.stall)] = int(_short.get(str(S.stall), 0)) + 1
			if n < size:
				_waiting.append([S, f, n, LiveFish._order_key(T, f)])
	return _waiting


## How many families with an empty larder shop at each stall.
func short() -> Dictionary:
	waiting()
	return _short


func families_changed() -> void:
	_stale = true


# ---------------------------------------------------------------- the ways

## Is more of this good on its way to this place, or soon will be?
func coming(place: String, good: String, t: float) -> bool:
	for ld in T.loads:
		if str(ld.to) == place and (ld.items as Array).any(func(b): return LiveFish.food_of(b) == good):
			return true
	var soon := t + float(RealCarry.cfg.carriers.coming_soon_h)
	for e in landings:
		if e.to == place and e.good == good and ((not bool(e.L.get("landed", false)) and LiveFish.lands(e.L) <= soon) or LiveFish.held(T, e.key) > e.keep):
			return true
	return false


## O7: who takes the leftovers of this place.
func leftovers(place: String) -> Array:
	if not _left.has(place):
		_left[place] = WhoCarries.of_leftovers(T, place)
	return _left[place]
