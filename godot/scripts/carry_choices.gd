class_name CarryChoices
extends RefCounted
## O12 (28 Dec 2026): the player's choices as the map and the cards use them: which ways there are, who could go on each, where a house's goods could go, and what one click does. It knows the running town (f, the
## field), draws nothing and keeps nothing: what is decided stands in Choices, and after every click the carriers' plan is made again at once (live_replan).


## Every way of a town that has a pill: {good: {key: {"a", "b" (its ends), "can": {"porter", "mule", "cart": could this kind go here today}, "steps": carts are kept here but the way has steps}}}. key as in Choices.
## None for: whoever fishes with a rod (he brings it himself), the way from the trees to the house, boats at sea.
static func ways(f, tid: int) -> Dictionary:
	var out := {}
	var T: Dictionary = LiveFish.towns.get(tid, {})
	var P: Dictionary = T.get("plan", {})
	var mules: bool = f.town_mules(tid) > 0
	var carts: bool = f.town_has_carts(tid)
	var add := func(good: String, from: String, to: String, a, b) -> void:
		if a == null or b == null:
			return
		var key := Choices.way_key("%s>%s" % [CarryNow.by_spot(from, a), CarryNow.by_spot(to, b)])
		var W: Dictionary = out.get_or_add(good, {})
		if not W.has(key):
			var flat: bool = f._cart_way(a, b)
			W[key] = {"a": a, "b": b, "can": {"porter": true, "mule": mules, "cart": carts and flat}, "steps": not flat}
	for L in P.get("landings", []):
		if str(L.get("crew", "")) != "rod" and not bool(L.get("there", false)) and str(L.get("to", "")) != "" and not is_inf(float(L.eff)):
			add.call(str(L.get("good", "fish")), "land:" + str(L.house), str(L.to), L.at, f.live_spot(str(L.to), T))
			for s in L.get("near", []):                          # (O11: stalls nearer than that, which get theirs first)
				add.call(str(L.get("good", "fish")), "land:" + str(L.house), str(s[1]), L.at, f.live_spot(str(s[1]), T))
	for li in P.get("links", []):
		if not is_inf(float(li.eff)):
			for g in li.get("goods", ["fish"]):
				add.call(str(g), str(li.from), str(li.to), f.live_spot(str(li.from), T), f.live_spot(str(li.to), T))
	for H in P.get("salting", {}).get("houses", []):           # (O7: the salting houses' own ways)
		var at = f.live_spot(str(H.key), T)
		for k in H.ways:
			add.call("fish", str(k), str(H.key), f.live_spot(str(k), T), at)
		if str(H.store) != "":
			add.call("salted_fish", str(H.key), str(H.store), at, f.live_spot(str(H.store), T))
	return out


## One click on a picture of a pill. every (Control): the state this pill gets is set on every way of this good in this town. Returns {"state": the new state, "shake": the ways where this kind is the last that can
## go: there it cannot be forbidden. On the pill he clicked it is allowed again, and with `every` on all of them}. A cart where there are steps cannot be clicked: it only shakes.
static func click(f, tid: int, good: String, key: String, kind: String, every := false) -> Dictionary:
	var b := Towns.book(tid)
	var all: Dictionary = ways(f, tid).get(good, {})
	key = Choices.way_key(key)
	if not all.has(key) or kind == "cart" and bool(all[key].steps):
		return {"state": int(Choices.may(b, good, key).get(kind, 0)), "shake": [key]}
	var n := Choices.next(Choices.may(b, good, key), kind, all[key].can)
	var shake := []
	if n[1]:
		shake.append(key)
	Choices.set_may(b, good, key, kind, n[0])
	if every:
		for k in all:
			if k == key:
				continue
			if int(n[0]) < 0 and Choices.is_last(Choices.may(b, good, k), kind, all[k].can):
				shake.append(k)
				continue
			Choices.set_may(b, good, k, kind, n[0])
	f.live_replan(tid)
	return {"state": n[0], "shake": shake}


## Right click: this pill back to normal; every (Control): the whole good in this town.
static func back(f, tid: int, good: String, key: String, every := false) -> void:
	Choices.clear_may(Towns.book(tid), good, "" if every else key)
	f.live_replan(tid)


# ---------------------------------------------------------------- Deliver to

## Where this house's goods set out: at its boat, else at its door.
static func start_of(f, h: Dictionary) -> Vector2:
	var hid: String = f.house_id(h)
	var good: String = f.live_good_of(str(h.get("use", "home")))
	for L in LiveFish.towns.get(int(h.get("town", 0)), {}).get("plan", {}).get("landings", []):
		if str(L.house).get_slice("#", 0) == hid and str(L.get("good", "fish")) == good and str(L.get("crew", "")) != "rod":
			return L.at
	return h.m


## Every store house of the town, and every stall that sells it: [{"name_at" (as Choices names it), "at", "i" (its number among the placed things), "kind", "effort" (from where the goods set out, as the arrow has it),
## "pace": "easy" / "long" / "hard", "why": "" = it can be chosen, "far", "no_way", "closed" = nobody sells there}], those that can be chosen first, the shortest trip first.
static func places(f, h: Dictionary) -> Array:
	var out := []
	var tid := int(h.get("town", 0))
	var good: String = f.live_good_of(str(h.get("use", "home")))
	if good == "":
		return out
	var from := start_of(f, h)
	var reach := float(Trades.cfg.trades[str(h.use)].get("carry_reach", 220.0))
	var idx := []
	for i in f.services.size():
		if int(f.services[i].get("town", 0)) == tid:
			idx.append(i)
	var open := {}
	for st in f.trade_by.get(tid, {}).get("stalls", []):
		if bool(st.get("staffed", false)) and int(st.service) < idx.size():
			open[idx[int(st.service)]] = true
	for i in idx:
		var sv: Dictionary = f.services[i]
		var store: bool = Trades.cfg.get("stores", {}).has(str(sv.kind))
		if sv.has("site") or not (store or f._stall_takes(str(sv.kind), good) and not StockLive.has(good)):   # (goods of the stock, stone or fibre, go to a store house first)
			continue
		var e: float = f.way_effort(from, sv.at)
		var door: float = f.way_effort(h.m, sv.at)                 # (in reach along the lanes from his door, as the trade counts it)
		out.append({"name_at": Choices.name_at("store" if store else "stall", sv.at), "at": sv.at, "i": i, "kind": str(sv.kind), "effort": e, "pace": Track.pace_of(e),
			"why": "roof" if store and not StoreRules.kind_takes(str(sv.kind), good) else "no_way" if is_inf(e) or is_inf(door) else "far" if door > reach else "closed" if not store and not open.has(i) else ""})   # (DEMO-STORE: a yard takes only what may lie outside)
	out.sort_custom(func(x, y): return [str(x.why) != "", x.effort, x.name_at] < [str(y.why) != "", y.effort, y.name_at])
	return out


## What is chosen for this house: a name as in places(), "" = the nearest.
static func chosen(f, h: Dictionary) -> String:
	var P := Choices.picked(Towns.book(int(h.get("town", 0))), "to", "land:" + str(f.house_id(h)), f.live_good_of(str(h.get("use", "home"))))
	return "" if P.is_empty() else str(P[0])


## Where its goods go now, chosen or not: a name as in places(), "" = nowhere.
static func goes_to(f, h: Dictionary) -> String:
	var hid: String = f.house_id(h)
	var T: Dictionary = LiveFish.towns.get(int(h.get("town", 0)), {})
	var good: String = f.live_good_of(str(h.get("use", "home")))
	for L in T.get("plan", {}).get("landings", []):
		if str(L.house).get_slice("#", 0) == hid and str(L.get("good", "fish")) == good and str(L.get("to", "")) != "":
			return CarryNow.by_spot(str(L.to), f.live_spot(str(L.to), T))
	return ""


## The click: what this house brings goes there from now on; "" = the nearest again. A store house takes all of it. A stall only what it sells: the choice is kept for those goods, so a woodcutter whose firewood goes
## to a wood store still brings his timber to the nearest store house, and a house that gets another trade is not held to a stall that does not sell its new goods.
static func send(f, h: Dictionary, name_at: String) -> void:
	choose(f, h, name_at)
	f.live_replan(int(h.get("town", 0)))


static func choose(f, h: Dictionary, name_at: String) -> void:
	var b := Towns.book(int(h.get("town", 0)))
	var me := "land:" + str(f.house_id(h))
	Choices.clear_place(b, "to", me)
	if not name_at.begins_with("stall:"):
		Choices.only(b, "to", me, "", name_at)
		return
	for sv in f.services:
		if Choices.name_at("stall", sv.at) == name_at and Trades.sells(str(sv.kind)):
			for g in [str(Trades.cfg.stalls[str(sv.kind)].good)] + Trades.cfg.stalls[str(sv.kind)].get("also", []):
				Choices.pick(b, "to", me, GoodsLive.key_of(str(g)), name_at)
