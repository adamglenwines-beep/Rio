class_name StoreFacts
extends RefCounted
## UI4 (28 Dec 2026): what a store house's card says (scripts/cards/store_card.gd draws it), and what can be picked for it on the map (DeliverView). Only asked for while the card is open.
## The rules are StoreRules (space, ranges, not allowed) and Choices (where goods come from and go to); nothing is kept here.


## The store's name for the live rules ("store:12") and for the player's table (by where it stands).
static func key_of(f, s: Dictionary) -> String:
	return "store:%d" % f.services.find(s)


static func name_of(s: Dictionary) -> String:
	return Choices.name_at("store", s.at)


## Everything on the card. goods: [{"good", "n", "low", "high", "yes" (allowed), "set" (he has set something), "coming", "wanted" (still to be fetched, nobody bringing it), "known" (somebody makes it, brings it or uses it here)}]
static func of(f, s: Dictionary) -> Dictionary:
	var tid := int(s.get("town", 0))
	var b := Towns.book(tid)
	var T: Dictionary = LiveFish.towns.get(tid, {})
	var key := key_of(f, s)
	var nm := name_of(s)
	var lv := int(s.get("level", 1))
	var out := {"tid": tid, "key": key, "name": nm, "level": lv, "levels": StoreRules.levels(str(s.kind)), "most": StoreRules.space_of(s), "used": 0, "goods": [],
		"inside": StoreRules.inside_of(s), "yard": StoreRules.yard_of(s), "size": StoreRules.size_of(str(s.kind), StoreRules.area_of(s))}   # DEMO-STORE: under a roof, outside, Small ... Large
	var here := {}
	for q in T.get("places", {}).get(key, []):
		var g := LiveFish.food_of(q)
		here[g] = int(here.get(g, 0)) + int(q[0])
		out.used += int(q[0]) * StoreRules.takes(g)
	var coming := {}
	for ld in T.get("loads", []):
		if str(ld.to) == key and str(ld.who) != "shopper":
			for q in ld.items:
				coming[LiveFish.food_of(q)] = int(coming.get(LiveFish.food_of(q), 0)) + int(q[0])
	var MK := makers(f, tid)
	var TK := takers(f, tid)
	var F := flows(f, s, MK, TK)
	out["from"] = F.from
	out["to"] = F.to
	var made := {}                                             # what somebody in the town makes, or what is brought here
	for p in MK:
		for g in p.goods:
			made[g] = true
	for p in F.from:
		for g in p.goods:
			made[g] = true
	var used := {}
	for p in TK:
		for g in ([p.goods[0]] if str(p.name).begins_with("stall:") else p.goods):   # (what a stall sells besides, tuna, is not asked for)
			used[g] = true
	StoreRules.ready()
	var all: Array = StoreRules.cfg.range.goods.keys()
	for g in here.keys() + coming.keys():
		if not all.has(g):
			all.append(g)
	var M := StoreRules.of(b, nm)
	var S: Dictionary = T.get("plan", {}).get("stores", {})
	var there: Dictionary = StoreRules.tally(T, {key: true})[key] if S.has(key) else {}
	for g in all:
		var most_g: int = out.inside if int(out.yard) > 0 and not StoreRules.outside(g) else out.most   # (DEMO-STORE: what needs a roof has only the space under it)
		var roof := not StoreRules.kind_takes(str(s.kind), g)
		var R := StoreRules.range_of(b, nm, g, most_g)
		var yes := StoreRules.allowed(b, nm, g) and not roof
		var n := int(here.get(g, 0))
		out.goods.append({"good": g, "n": n, "low": int(R[0]), "high": int(R[1]), "yes": yes, "roof": roof, "most": most_g, "set": M.get("range", {}).has(g) or (not yes and not roof), "coming": int(coming.get(g, 0)),
			"wanted": StoreRules.room_of(T, key, g, there, false) if yes and made.has(g) and S.has(key) else 0, "made": made.has(g), "used": used.has(g), "known": n > 0 or coming.has(g) or made.has(g) or used.has(g)})
	out["warn"] = _warn(f, out)
	out["crew"] = crew(f, s, T, b)
	out["cost"] = f.store_cost(s)
	out["no_room"] = "" if str(s.kind) != "dockhouse" or (out.cost as Array).is_empty() else str(f.dockhouse_bigger(s).hits)   # FIX1: what the bigger one would run into
	return out


## What is wrong, in two or three words: [{"pic", "name", "words", "place" (the name of the place it is about, "")}].
static func _warn(f, D: Dictionary) -> Array:
	var W := []
	var good := func(g: String) -> bool: return D.goods.any(func(o): return o.good == g and o.yes)
	var short: Array = CarryNow.waiting(LiveFish.towns.get(int(D.tid), {})).filter(func(w): return str(w.why) == "full" and good.call(str(w.good)))
	if int(D.used) >= int(D.most) or not short.is_empty():   # (no space, or what is left of it is kept for the goods of which there is too little)
		W.append({"pic": "store_house", "name": CardKit.say("store.space"), "words": CardKit.say("store.full"), "place": ""})
	for side in ["from", "to"]:
		for p in D[side]:
			if str(p.why) != "":
				W.append({"pic": p.pic, "name": p.title, "words": CardKit.say("store.why." + str(p.why)), "place": p.name})
	for g in D.goods:
		if g.yes and int(g.n) + int(g.coming) < int(g.low) and not g.made and (g.used or g.set):
			W.append({"pic": g.good, "name": good_name(g.good), "words": CardKit.say("store.no_supplier"), "place": ""})
	return W


static func good_name(g: String) -> String:
	var n := Records.name_of(g).replace(" (placeholder)", "")
	return n.left(1).to_upper() + n.substr(1)


## Porters, mules and carts: [given to this store, how many it may have (-1 = as many as there are), how many are free, how many the town has].
static func crew(f, s: Dictionary, T: Dictionary, b: Dictionary) -> Dictionary:
	var out := {}
	var C: Dictionary = T.get("plan", {}).get("carriers", {})
	var G: Dictionary = T.get("plan", {}).get("given", {})
	for k in ["porter", "mule", "cart"]:
		var all: int = f.town_mules(int(s.get("town", 0))) if k == "mule" else int(C.get(k, 0)) + int(G.get(k, 0))
		var mine := int(Carrying.locks(b, k).get(Carrying.key_service(s.at), 0))
		out[k] = [mine, StoreRules.places_for(str(s.kind), int(s.get("level", 1))) if k == "porter" else -1, maxi(0, all - Carrying.locked_count(b, k)), all]
	return out


## One more (or one less) given to this store. false = it cannot be.
static func give(f, s: Dictionary, kind: String, by: int) -> bool:
	var tid := int(s.get("town", 0))
	var b := Towns.book(tid)
	var c: Array = crew(f, s, LiveFish.towns.get(tid, {}), b)[kind]
	if by > 0 and (int(c[2]) <= 0 or (int(c[1]) >= 0 and int(c[0]) >= int(c[1]))) or by < 0 and int(c[0]) <= 0:
		return false
	Carrying.lock(b, kind, Carrying.key_service(s.at), by, int(c[3]))
	f.refresh(false)
	f.live_replan(tid)
	return true


# ---------------------------------------------------------------- where goods come from and go to

## Every place in the town that makes something a store takes: [{"name", "at", "pic", "title", "goods", "house" (or null), "kind"}].
static func makers(f, tid: int) -> Array:
	var by := {}
	for h in f.plots.houses:
		if int(h.get("town", 0)) != tid or h.kind == "annex":
			continue
		var g: String = f.live_good_of(str(h.get("use", "home")))
		if g != "":
			by["land:" + str(f.house_id(h))] = {"name": "land:" + str(f.house_id(h)), "at": h.m, "pic": g, "title": job(str(h.use)), "goods": [g], "house": h, "kind": ""}
	for L in LiveFish.towns.get(tid, {}).get("plan", {}).get("landings", []):
		var nm := "land:" + str(L.house).get_slice("#", 0)
		var g := str(L.get("good", "fish"))
		if not by.has(nm):
			var w := spot(nm)
			if w == Vector2.INF:
				continue
			var p := place_at(f, tid, w)
			by[nm] = {"name": nm, "at": w, "pic": g, "title": p.title, "goods": [], "house": p.house, "kind": p.kind}
		if not (by[nm].goods as Array).has(g):
			by[nm].goods.append(g)
	return by.values()


## Every place that takes something out of a store: the stalls, and the workshops that are supplied.
static func takers(f, tid: int) -> Array:
	var by := {}
	for sv in f.services:
		if int(sv.get("town", 0)) == tid and not sv.has("site") and Trades.sells(str(sv.kind)):
			var nm := Choices.name_at("stall", sv.at)
			var gs := []
			for g in [Trades.cfg.stalls[str(sv.kind)].good] + Trades.cfg.stalls[str(sv.kind)].get("also", []):
				gs.append(GoodsLive.key_of(str(g)))
			by[nm] = {"name": nm, "at": sv.at, "pic": pic_of(str(sv.kind), gs[0]), "title": kind_name(str(sv.kind)), "goods": gs, "house": null, "kind": str(sv.kind)}
	for li in LiveFish.towns.get(tid, {}).get("plan", {}).get("links", []):
		var to := str(li.to)
		if not to.begins_with("in:"):
			continue
		if not by.has(to):
			var p := place_at(f, tid, spot(to))
			by[to] = {"name": to, "at": spot(to), "pic": p.pic, "title": p.title, "goods": [], "house": p.house, "kind": p.kind}
		for g in li.goods:
			if not (by[to].goods as Array).has(str(g)):
				by[to].goods.append(str(g))
	return by.values()


## Where the goods of this store come from and go to: what he has picked (picked, first), and what the town does by itself now. Each as in makers(), with "picked", "n" (how many such places one picture stands for), "why" ("" / "no_way"), "stop".
static func flows(f, s: Dictionary, MK: Array, TK: Array) -> Dictionary:
	var tid := int(s.get("town", 0))
	var b := Towns.book(tid)
	var T: Dictionary = LiveFish.towns.get(tid, {})
	var key := key_of(f, s)
	var nm := name_of(s)
	var out := {}
	for side in ["from", "to"]:
		var all := {}
		for p in MK if side == "from" else TK:
			all[p.name] = p
		var P := picks(b, side, nm)
		var got := {}
		for o in P:
			var p: Dictionary = (all[o] as Dictionary).duplicate() if all.has(o) else {}
			if p.is_empty():                                         # (its family has another trade now, or nobody works there today)
				if spot(o) == Vector2.INF:
					continue
				p = place_at(f, tid, spot(o)).merged({"name": o, "at": spot(o), "goods": P[o]})
				p["why"] = "idle"
			else:
				p["why"] = "no_way" if is_inf(f.way_effort(p.at, s.at)) else ""
			p["picked"] = true
			got[o] = p
		for e in _now(T, key, side, f):
			if not got.has(e[0]):
				var p: Dictionary = (all[e[0]] as Dictionary).duplicate() if all.has(e[0]) else {}
				if p.is_empty():
					var k := str(e[0]).get_slice(":", 0)
					if e[2] == null or not k in ["quay", "salt"]:
						continue
					p = {"name": e[0], "at": e[2], "pic": "dock" if k == "quay" else "salted_fish", "title": CardKit.say("store.dock") if k == "quay" else kind_name("salting_house"), "house": null, "kind": "dock" if k == "quay" else "salting_house"}
				p["goods"] = []
				p["picked"] = false
				p["why"] = ""
				got[e[0]] = p
			if not (got[e[0]].goods as Array).has(e[1]):
				got[e[0]].goods.append(e[1])
		if side == "to":                                             # the stalls it is never to supply
			for o in Choices.of(b).get("never", {}).get(nm, []):
				if all.has(o):
					got[o] = (all[o] as Dictionary).merged({"picked": false, "why": "", "stop": true})
		out[side] = got.values()
	return out


## What the present plan does for this store: [[the other place's name, good, where], ...].
static func _now(T: Dictionary, key: String, side: String, f) -> Array:
	var out := []
	var P: Dictionary = T.get("plan", {})
	if side == "from":
		for L in P.get("landings", []):
			if str(L.get("to", "")) == key:
				out.append(["land:" + str(L.house).get_slice("#", 0), str(L.get("good", "fish")), L.at])
	for li in P.get("links", []):
		if str(li.to if side == "from" else li.from) != key:
			continue
		var o := str(li.from if side == "from" else li.to)
		var at = f.live_spot(o, T)
		for g in li.goods:
			out.append([CarryNow.by_spot(o, at).get_slice("#", 0), str(g), at])
	return out


## What he has picked for this store: {other place: [goods]}.
static func picks(b: Dictionary, side: String, nm: String) -> Dictionary:
	var out := {}
	var P: Dictionary = Choices.of(b).get(side, {}).get(nm, {})
	for g in P:
		for o in P[g]:
			(out.get_or_add(o, []) as Array).append(g)
	return out


## Picks a place for this store, or takes it off again: for each good it makes (or takes), so that the store's other goods go as before.
static func pick(f, s: Dictionary, side: String, p: Dictionary, on: bool) -> void:
	var tid := int(s.get("town", 0))
	var b := Towns.book(tid)
	var nm := name_of(s)
	var gs: Array = p.goods if on else picks(b, side, nm).get(p.name, [])
	for g in gs.duplicate():
		Choices.pick(b, side, nm, str(g), str(p.name), on)
	if on:
		Choices.set_stop(b, nm, str(p.name), false)
	f.refresh(false)
	f.live_replan(tid)


static func clear(f, s: Dictionary, side: String) -> void:
	Choices.clear_place(Towns.book(int(s.get("town", 0))), side, name_of(s))
	f.refresh(false)
	f.live_replan(int(s.get("town", 0)))


static func stop(f, s: Dictionary, p: Dictionary, on: bool) -> void:
	Choices.set_stop(Towns.book(int(s.get("town", 0))), name_of(s), str(p.name), on)
	f.refresh(false)
	f.live_replan(int(s.get("town", 0)))


## All that can be picked on the map, with how long the trip is: as makers() and takers(), with "pace" and "why" ("" / "no_way" / "far").
static func options(f, s: Dictionary, side: String) -> Array:
	var tid := int(s.get("town", 0))
	var known := {}                                            # {house: effort}, as the day's sum has it
	var first := -1
	for i in f.services.size():
		if int(f.services[i].get("town", 0)) == tid:
			first += 1
			if is_same(f.services[i], s):
				break
	for so in f.trade_by.get(tid, {}).get("stores", []):
		if int(so.service) == first:
			known = so.get("way_from", {})
	var out := []
	for p in makers(f, tid) if side == "from" else takers(f, tid):
		var e := float(known.get(str(p.name).trim_prefix("land:"), INF)) if side == "from" else INF
		if is_inf(e):
			e = NAN if f.late(p.at, s.at) else f.way_effort(p.at, s.at)      # (NAN: not found yet, the card asks again: PlotField.when_known)
		var reach := INF
		if p.house != null and side == "from":
			reach = float(Trades.cfg.trades.get(str(p.house.get("use", "")), {}).get("carry_reach", 1e9)) if Trades.cfg.trades.get(str(p.house.get("use", ""))) is Dictionary else INF
		p["effort"] = e
		p["pace"] = Track.pace_of(e)
		p["why"] = "no_way" if is_inf(e) else "far" if e > reach else ""
		out.append(p)
	return out


# ---------------------------------------------------------------- names and pictures

## Where a place stands, by its name: "land:works:50.0,-50.0", "in:74.2,-46.7", "store:12.0,33.5". INF = its name does not say.
static func spot(nm: String) -> Vector2:
	var q := nm.get_slice("#", 0).get_slice(":", nm.get_slice_count(":") - 1).split(",")
	return Vector2(float(q[0]), float(q[1])) if q.size() == 2 and q[0].is_valid_float() and q[1].is_valid_float() else Vector2.INF


## What stands there: {"title", "pic", "house", "kind"}.
static func place_at(f, tid: int, at: Vector2) -> Dictionary:
	for sv in f.services:
		if int(sv.get("town", 0)) == tid and (sv.at as Vector2).distance_to(at) < 0.5:
			return {"title": kind_name(str(sv.kind)), "pic": pic_of(str(sv.kind), "store_house"), "house": null, "kind": str(sv.kind)}
	var best = null
	for h in f.plots.houses:
		if int(h.get("town", 0)) == tid and (h.m as Vector2).distance_to(at) < 1.0 and (best == null or (h.m as Vector2).distance_to(at) < (best.m as Vector2).distance_to(at)):
			best = h
	if best == null:
		return {"title": CardKit.say("store.workshop"), "pic": "store_house", "house": null, "kind": ""}
	var g: String = f.live_good_of(str(best.get("use", "home")))
	return {"title": job(str(best.get("use", "home"))), "pic": g if g != "" else "home", "house": best, "kind": ""}


static func job(use: String) -> String:
	var t = Trades.cfg.trades.get(use)
	return str(t.job).replace(" (placeholder)", "") if t is Dictionary else CardKit.say("store.home")


static func kind_name(kind: String) -> String:
	var n := str(Households.cfg.services[kind].name) if Households.cfg.services.has(kind) else kind
	return n.left(1).to_upper() + n.substr(1).replace(" (placeholder)", "")


static func pic_of(name: String, or_: String) -> String:
	return name if CardKit.pic(name) != null else or_
