class_name FirstCause
extends RefCounted
## WHY1 (29 Dec 2026): why does a family go without something? The one place that follows the way of a good back, from the family's door to the first thing that is stuck: the stall, the store house,
## the carriers, the maker, what the maker works with, and what that is made from. Rules only, no drawing, no words for a screen. Causes, their order and numbers: data/first_cause.json.
##
## It has no reasons of its own: it reads those the game keeps already (Trades.work out.why, CarryNow.waiting, the records, the live crates), gathered by why_facts.gd as C. It runs only when asked.
##
## An answer: {"cause" ("" = not known), "sure", "known" (what is certain all the same: sold_out, not_reached, no_goods ...), "good" (the good that is stuck, by the records' names), "chain" (the goods from
##   what the family wants to that one), "at" (where it is stuck, null = nowhere in particular), "key" (the house, stall or heap), "n" (families that miss it because of this), "short" (families that go
##   without), "whole" (this alone explains all of them), "also" (the other causes found, the biggest first)}. {} = nothing is wrong.
## The rule for more than one fault: each says for how many families a day it keeps the good away. One that explains all who go without is the cause (of several the one that stands first in the data);
## else the biggest is named with whole = false, and when it explains less than half, with sure = false. What bars this very family (no stall, too far) comes before what the town lacks, unless there is
## none of it at all.

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/first_cause.json"))
		cfg["order"] = (cfg.causes as Dictionary).keys()


static func num(key: String) -> float:
	return float(cfg.numbers[key])


# ---------------------------------------------------------------- what is asked

## Why this family (one of C.fams) goes without this need. {} = it does not.
static func of(C: Dictionary, fam: Dictionary, need: String) -> Dictionary:
	ready()
	var e: Dictionary = (fam.get("needs", {}) as Dictionary).get(need, {})
	if e.is_empty() or bool(e.get("met", false)):
		return {}
	var N: Dictionary = Households.cfg.needs.get(need, {})
	if N.has("kinds"):
		return _kinds(C, fam, int(N.kinds))
	if need == "delicacy":
		return _one_of(C, fam, N.get("goods", []), need)
	if need == "food":
		return _one_of(C, fam, _foods(C), need)
	var g := good_of(need)
	return _place(C, fam, need, e, N) if g == "" else _bought(C, fam, g, need)


## Every need that a family of this town goes without, and what is behind them: {"families", "without" (families that miss something), "asked" (needs missed), "unsure" (of those, how many have no sure cause),
## "by": [{"cause", "good", "needs": {need: families}, "n", "sure", "at", "key"}], what holds back most first}.
static func town(C: Dictionary) -> Dictionary:
	ready()
	var by := {}
	var out := {"families": (C.fams as Array).size(), "without": 0, "asked": 0, "unsure": 0}
	for fam in C.fams:
		var some := false
		for need in fam.needs:
			var A := of(C, fam, str(need))
			if A.is_empty():
				continue
			some = true
			out.asked += 1
			if not bool(A.sure):
				out.unsure += 1
			var k := "%s|%s|%s" % [A.cause if A.cause != "" else "?" + str(A.known), A.good, A.sure]
			var b: Dictionary = by.get_or_add(k, {"cause": A.cause, "known": A.known, "good": A.good, "needs": {}, "n": 0, "sure": A.sure, "at": A.at, "key": A.key, "one": A})
			b.n += 1
			b.needs[need] = int(b.needs.get(need, 0)) + 1
		if some:
			out.without += 1
	var list := by.values()
	list.sort_custom(func(a, b): return a.n > b.n if a.n != b.n else str(a.cause) + str(a.good) < str(b.cause) + str(b.good))
	out["by"] = list
	return out


## The good (by the records' name) that meets a need, "" = none does (a building does).
static func good_of(need: String) -> String:
	if Trades.cfg.goods.has(need) and Trades.cfg.goods[need] is Dictionary and str(Trades.cfg.goods[need].get("need", "")) == need:
		return need
	for g in Trades.cfg.goods:
		if Trades.cfg.goods[g] is Dictionary and str(Trades.cfg.goods[g].get("need", "")) == need and need != "food":
			return GoodsLive.key_of(str(g))
	return ""


static func _answer(cause: String, sure: bool, good := "", at = null, key := "", more := {}) -> Dictionary:
	var A := {"cause": cause, "sure": sure, "known": "", "good": good, "chain": [good] if good != "" else [], "at": at, "key": key, "n": 1, "short": 1, "whole": true, "also": []}
	A.merge(more, true)
	return A


static func _unsure(known: String, good := "", more := {}) -> Dictionary:
	return _answer("", false, good, null, "", {"known": known, "whole": false}.merged(more, true))


# ---------------------------------------------------------------- a need that a building meets

static func _place(C: Dictionary, fam: Dictionary, need: String, e: Dictionary, N: Dictionary) -> Dictionary:
	if str(e.get("by", "")) == "full":
		return _answer("cistern_full", true, "", _home(C, fam))
	var eff := float(e.get("effort", INF))
	if N.has("town_level") and int(C.book.get("level", 1)) < int(N.town_level) and eff <= float(e.get("reach", N.get("reach", 0))):
		return _answer("town_level", true)
	var stand := []
	var later := []
	for s in C.services:
		if (N.get("from", []) as Array).has(str(s.kind)):
			(later if bool(s.site) else stand).append(s)
	if stand.is_empty():
		return _answer("being_built", true, "", later[0].at) if not later.is_empty() else _answer("not_built", true)
	var A := _reached(C, fam, stand, eff, float(e.get("reach", N.get("reach", 0))))
	return A if not A.is_empty() else _unsure("in_reach")


## A family's way to the nearest of these: {} = within reach.
static func _reached(C: Dictionary, fam: Dictionary, places: Array, eff: float, reach: float, good := "") -> Dictionary:
	var home = _home(C, fam)
	if is_inf(eff):
		return _answer("no_way", true, good, home, str(fam.house))
	if eff <= reach:
		return {}
	var straight := INF
	for s in places:
		if home != null:
			straight = minf(straight, (s.at as Vector2).distance_to(home))
	return _answer("too_steep" if straight * num("climb_ratio") < eff and straight <= reach else "too_far", true, good, home, str(fam.house))


static func _home(C: Dictionary, fam: Dictionary):
	return (C.houses.get(str(fam.house), {}) as Dictionary).get("at")


static func _name(fam: Dictionary) -> String:
	return "%s/%d" % [str(fam.house), int(fam.floor)]


# ---------------------------------------------------------------- a need that a good meets

static func _bought(C: Dictionary, fam: Dictionary, g: String, need: String) -> Dictionary:
	var f := _name(fam)
	for day in ["bought", "bought_last"]:
		if (C.T.get(day, {}).get(g, {}) as Dictionary).has(f):
			return _answer("served", true, g, _home(C, fam))
	var D := _door(C, fam, g)
	var S := _supply(C, g)
	if not D.is_empty() and not bool(S.none):
		return D
	if S.faults.is_empty():
		return D if not D.is_empty() else _unsure(_known(C, fam, [g]), g)
	var picked: Dictionary = C.get_or_add("_picked", {})        # (the same for every family that waits for this good)
	if not picked.has(need):
		picked[need] = _pick(S.faults, _short(C, need), g)
	var A: Dictionary = (picked[need] as Dictionary).duplicate()
	if not D.is_empty():
		A.also = (A.also as Array) + [D]
	return A


## One of these goods would do (food at all; a delicacy). The families it cannot reach are told so; else what lacks in all of them together.
static func _one_of(C: Dictionary, fam: Dictionary, goods: Array, need: String) -> Dictionary:
	var f := _name(fam)
	if need == "food" and (C.T.get("fed", {}).has(f) or not _lying(C.T.get("larder", {}).get(f, []), "").is_empty()):
		return _answer("served", true, "", _home(C, fam))
	if need == "delicacy":
		for g in goods:
			if not _lying(C.T.get("larder", {}).get(f, []), str(g)).is_empty():
				return _answer("served", true, str(g), _home(C, fam))
	var doors := []
	var open := []
	var none := true
	var list := []
	for g in goods:
		var S := _supply(C, str(g))
		var D := _door(C, fam, str(g))
		none = none and bool(S.none)
		if D.is_empty() and not bool(S.none):
			open.append(str(g))
		elif not D.is_empty() and not bool(S.none):
			doors.append(D)
		if not bool(S.none):
			list.append_array(S.faults)
	if none:                                                   # none of them is to be had in the town at all
		var A := {}
		for g in goods:                                          # (somebody was to make one of them: what stops him is the cause)
			var S := _supply(C, str(g))
			if not (S.faults as Array).all(func(q): return _nobody(q, str(g))):
				A = _pick(S.faults, _short(C, need), str(g))
				break
		if A.is_empty():
			A = _answer("no_maker", true, need, null, "", {"n": _short(C, need), "short": _short(C, need)})
		return A
	if open.is_empty():
		doors.sort_custom(func(a, b): return _rank(a) < _rank(b))
		return doors[0].merged({"also": doors.slice(1)}, true) if not doors.is_empty() else _unsure("not_reached", need)
	if need == "delicacy" and C.T.get("fed", {}).has(f) and open.any(func(g): return int(_supply(C, g).lies) > 0 or float(_supply(C, g).could) > 0.0):   # (it can have one, and had another food last sunrise)
		return _answer("ate_other", true, open[0], _home(C, fam))
	list = list.filter(func(q): return not _nobody(q, str(q.chain[0])))
	if list.is_empty():
		var made := 0.0
		for g in goods:
			made += float(_supply(C, str(g)).could)
		var want := _want(C, need)
		if made > 0.0 and made < want - 0.5:
			list.append({"cause": "few_makers", "n": want - made, "good": need, "chain": [need], "at": null, "key": ""})
	return _pick(list, _short(C, need), need) if not list.is_empty() else _unsure(_known(C, fam, open), need)


## So many kinds of food: which ones it can have, and what keeps the nearest other one away.
static func _kinds(C: Dictionary, fam: Dictionary, want: int) -> Dictionary:
	var f := _name(fam)
	var log_: Array = C.T.get("ate_log", {}).get(f, [])
	if log_.size() < want:
		return _answer("new_here", true, "", _home(C, fam)) if not C.T.get("hungry", {}).has(f) else _one_of(C, fam, _foods(C), "food")
	if C.T.get("hungry", {}).has(f):
		return _one_of(C, fam, _foods(C), "food")
	var can: Dictionary = C.get_or_add("_can", {})              # house -> [the foods it can have, the foods that something keeps away]
	if not can.has(str(fam.house)):
		can[str(fam.house)] = _can_have(C, fam)
	var have: Array = can[str(fam.house)][0]
	var held: Array = can[str(fam.house)][1]
	if have.size() < want:                                     # it cannot have that many: what keeps the others away?
		var why := []
		for g in held:
			var D := _door(C, fam, g)
			var S := _supply(C, g)
			if not D.is_empty() and not bool(S.none):
				why.append(D)
			elif not (S.faults as Array).is_empty():
				why.append(_pick(S.faults, _short(C, "food%d" % want), g))
		if have.size() + why.size() == want and why.size() == 1:   # (that one food would do, and there is no other)
			return why[0].merged({"have": have}, true)
		return _answer("few_foods", true, "food", _home(C, fam), "", {"have": have, "also": why})
	# enough kinds within its reach, but it makes one of them itself and has eaten nothing else
	var ate: Array = C.T.get("ate_log", {}).get("%s/%d" % [fam.house, fam.floor], []) if not C.T.is_empty() else []
	for g in have:
		if ate.size() >= want and _makes(C, fam, g) and ate.count(g) == ate.size():
			return _answer("own_food", true, g, _home(C, fam), "", {"have": have})
	# or it did not get them
	var uneven: Dictionary = C.get_or_add("_uneven", {})
	if not uneven.has(want):
		uneven[want] = _uneven(C, want)
	return (uneven[want] as Dictionary).merged({"have": have}, true)


## The foods a family can have (it makes them, or a stall in its reach has them), and those that are about in the town but do not come to it.
static func _can_have(C: Dictionary, fam: Dictionary) -> Array:
	var have := []
	var held := []
	for g in _foods(C):
		var S := _supply(C, str(g))
		var own := _makes(C, fam, str(g))
		if not bool(S.none) and (own or _door(C, fam, str(g)).is_empty()):
			have.append(str(g))
		elif not bool(S.none) or not (S.faults as Array).all(func(q): return _nobody(q, str(g))):   # (some of it is about, or somebody is there to make it)
			held.append(str(g))
	if Gardens.helps_house(str(fam.house)) and not have.has(Gardens.good()):   # DEMO-VEG: a vegetable plot near stands for one kind
		have.append(Gardens.good())
		held.erase(Gardens.good())
	return [have, held]


## Every family eats one crate a sunrise, so of so many sunrises each food can feed a family only once: what there is more of one food than that helps nobody.
static func _uneven(C: Dictionary, want: int) -> Dictionary:
	var all := float((C.fams as Array).size())
	var most := all / float(want)
	var got := 0.0
	var F := []
	for g in _foods(C):
		var S := _supply(C, str(g))
		got += minf(most, float(S.gives))
		if float(S.gives) < most and not bool(S.none):
			F.append_array(S.faults)
	var gap := all - got
	if gap <= 0.5:                                             # (there is enough of each: it is chance, or the way it is shared out)
		return _unsure("few_kinds", "food")
	F.append({"cause": "uneven_foods", "n": gap, "good": "food", "chain": ["food"], "at": null, "key": ""})
	return _pick(F, ceili(gap), "food").merged({"short": _short(C, "food%d" % want)}, true)


## Does this fault only say that nobody makes this good here and nobody brings it? (of a food: then it is none of this town's foods)
static func _nobody(q: Dictionary, g: String) -> bool:
	return str(q.cause) in ["no_maker", "no_import"] and str(q.good) == g or str(q.cause) == "growing" and NewTime.foods().has(g)      # (GROW1: lemons that come in months are no answer to an empty table today)


static func _makes(C: Dictionary, fam: Dictionary, g: String) -> bool:
	var use := str((C.houses.get(str(fam.house), {}) as Dictionary).get("use", "home"))
	if g == Gardens.good() and int(fam.get("floor", 0)) == 0 and not Gardens.of_home(str(fam.house)).is_empty():      # VEG1: its own garden
		return true
	return Trades.cfg.trades.has(use) and GoodsLive.key_of(str(Trades.cfg.trades[use].get("good", ""))) == g


## The foods a stall of this game can sell.
static func _foods(C: Dictionary) -> Array:
	if not C.has("_foods"):
		C["_foods"] = NewTime.foods()
	return C._foods


## What is certain when no cause is: did it lie on the stall and not come to this house, or is there none left?
static func _known(C: Dictionary, fam: Dictionary, goods: Array) -> String:
	for g in goods:
		for k in _stalls(C, str(g)):
			if LiveFish.held_food(C.T, k.key, str(g)) > 0:
				return "not_reached"
	return "sold_out"


# ---------------------------------------------------------------- the family's door and the stall

## The stalls that sell a good, as the day's sum knows them: [{"key", "at", "staffed", "from" ({house: how far})}].
static func _stalls(C: Dictionary, g: String) -> Array:
	var all: Dictionary = C.get_or_add("_stalls", {})
	if not all.has(g):
		var out := []
		for st in C.work.get("stalls", []):
			if GoodsLive.key_of(str(st.good)) != g or int(st.service) >= (C.services as Array).size():
				continue
			var s: Dictionary = C.services[int(st.service)]
			out.append({"key": "stall:%d" % int(s.no), "at": s.at, "staffed": bool(st.get("staffed", false)), "from": st.get("way_from", {})})
		all[g] = out
	return all[g]


## The same for FixFacts.
static func stalls(C: Dictionary, g: String) -> Array:
	ready()
	return _stalls(C, g)


## What keeps this very family from buying the good, however much of it there is: {} = nothing.
static func _door(C: Dictionary, fam: Dictionary, g: String) -> Dictionary:
	var hid := str(fam.house)
	var memo: Dictionary = C.get_or_add("_doors", {})
	var k := hid + "|" + g
	if not memo.has(k):
		memo[k] = _door_of(C, fam, hid, g)
	return (memo[k] as Dictionary).duplicate()


static func _door_of(C: Dictionary, fam: Dictionary, hid: String, g: String) -> Dictionary:
	var sum := GoodsLive.sum_name(g)
	var need := str(Trades.cfg.goods[sum].need)
	var reach := float(Households.cfg.needs[need].reach)
	if C.work.get("caps", C.book.get("caps", {})).get(sum, -1) == 0 and Market.on:
		var st := _stalls(C, g)
		return _answer("market_closed", true, g, st[0].at if not st.is_empty() else null, st[0].key if not st.is_empty() else "")
	if _buyers(C, g).has(hid):
		return {}
	var kinds := []
	for q in Trades.cfg.stalls:
		if Trades.cfg.stalls[q] is Dictionary and (str(Trades.cfg.stalls[q].good) == sum or (Trades.cfg.stalls[q].get("also", []) as Array).has(sum)):
			kinds.append(str(q))
	var stand: Array = C.services.filter(func(s): return kinds.has(str(s.kind)) and not bool(s.site))
	if Furniture.lasts(sum) > 0:                               # (sold at its maker's door)
		return _to_door(C, fam, g, reach)
	if stand.is_empty():
		var later: Array = C.services.filter(func(s): return kinds.has(str(s.kind)))
		return _answer("being_built", true, g, later[0].at) if not later.is_empty() else _answer("no_stall", true, g)
	var best := INF
	var open := INF
	var shut := {}
	for st in _stalls(C, g):
		var e := float(st.from.get(hid, INF))
		best = minf(best, e)
		if bool(st.staffed):
			open = minf(open, e)
		elif e <= reach or shut.is_empty():
			shut = st
	if open <= reach:
		return {}
	if not shut.is_empty() and (float(shut.from.get(hid, INF)) <= reach or is_inf(open) and not is_inf(best)):
		return _answer("no_seller", true, g, shut.at, shut.key)
	return _reached(C, fam, stand, open if not is_inf(open) else best, reach, g)


static func _to_door(C: Dictionary, fam: Dictionary, g: String, reach: float) -> Dictionary:
	var doors: Array = (C.T.get("plan", {}).get("landings", []) as Array).filter(func(L): return str(L.get("good", "")) == g)
	return {} if doors.is_empty() or str(fam.needs.get(g, {}).get("effort", "")) == "" else _reached(C, fam, doors, float(fam.needs[g].effort), reach, g) if not is_inf(float(fam.needs[g].effort)) else _unsure("not_reached", g)


## The houses for which the day's plan has a place to buy this good.
static func _buyers(C: Dictionary, g: String) -> Dictionary:
	var all: Dictionary = C.get_or_add("_buyers", {})
	if not all.has(g):
		var out := {}
		var P: Dictionary = C.T.get("plan", {})
		for b in P.get("buys", {}).get(g, []):
			out[str(b[1])] = true
		for S in P.get("shoppers", []):
			for o in LiveFish._options(S):
				if str(o.good) == g and str(o.stall) != "" and not is_inf(float(o.eff)):
					out[str(S.fam).get_slice("/", 0)] = true
		all[g] = out
	return all[g]


## How a good stands in this town (FixFacts): {"faults", "none", "could", "made", ..}.
static func supply(C: Dictionary, g: String) -> Dictionary:
	ready()
	return _supply(C, g)


# ---------------------------------------------------------------- how much there is, and what keeps the rest away

## {"good", "faults": [{"cause", "n" (families a day), "good", "chain", "at", "key"}], "none" (there is none of it and nobody brings any), "lies" (crates of it now), "could" (families a day its makers can supply), "gives" (families a day it supplies now)}
static func _supply(C: Dictionary, g: String, deep := 0) -> Dictionary:
	var all: Dictionary = C.get_or_add("_supply", {})
	if not all.has(g):
		all[g] = {"good": g, "faults": [], "none": true, "lies": 0, "could": 0.0, "gives": 0.0}   # (so that a ring of goods ends)
		all[g] = _supply_of(C, g, deep)
	return all[g]


static func _supply_of(C: Dictionary, g: String, deep: int) -> Dictionary:
	var sum := GoodsLive.sum_name(g)
	var serves := maxf(1.0, float(Trades.cfg.goods[sum].get("serves", 1))) if Trades.cfg.goods.get(sum) is Dictionary else 1.0
	var F := []
	var add := func(cause: String, n: float, at, key := "", chain := [g], good := g) -> void:
		if cause == "" or n <= 0.0:
			return
		for q in F:                                              # (the same fault at several makers is one, the biggest of them shows where)
			if q.cause == cause and q.good == good:
				if n > float(q.most):
					q.at = at
					q.key = key
					q.most = n
				q.n += n
				return
		F.append({"cause": cause, "n": n, "most": n, "good": good, "chain": chain, "at": at, "key": key})
	# 1. its makers: who works, and why somebody does not
	var trade := _trade(g)
	var each := _each(trade, g) * serves
	var made := 0.0
	var could := 0.0
	var hands := 0
	var idle := 0
	for m in C.work.get("makers", []):
		if _is(C, m, g):
			made += float(m.get("made", 0)) * serves
			could += float(m.get("could", m.get("made", 0))) * serves
			hands += int(m.get("n", 0))
	for y in C.work.get("why", []):
		var id := str(y.get("id", ""))
		if not _is(C, y, g):
			continue
		var n := float(y.get("n", 0)) * each
		var why := str(y.reason)
		if id.begins_with("service "):                          # a store house with no stall in reach (a stall without a seller: _door)
			if why == "out_of_reach":
				add.call("stall_barred" if _stopped(C, int(id.trim_prefix("service ")), sum) else "store_far", float(y.n), y.get("at"), id)
			continue
		if why == "capped":
			add.call("market_cap", float(y.n), y.get("at"), id)
			continue
		if not bool(y.get("soft", false)) or why in ["winter", "store_full"]:
			idle += int(y.get("n", 0))
			if why != "out_of_reach":
				could += n if not why in ["store_full"] else 0.0
		elif why in ["poor_ground", "no_hull", "out_of_reach", "young"]:   # they work, but bring less
			var have := made / maxf(1.0, float(hands))
			n = float(y.get("n", 0)) * maxf(0.0, each - have)
			add.call("no_boat" if why == "no_hull" else "growing" if why == "young" else "poor_place", n, y.get("at"), id)
			continue
		elif why == "enough":
			could += n
		match why:
			"no_input":
				var I := _input(C, str(y.input), deep + 1)
				if str(I.cause) == "":
					F.append({"cause": "", "known": "no_goods", "n": n, "most": n, "good": str(y.input), "chain": [g] + (I.chain as Array), "at": y.get("at"), "key": id})
				else:
					add.call(str(I.cause), n, I.at if I.at != null else y.get("at"), str(I.key), [g] + (I.chain as Array), str(I.good))
			"out_of_reach":
				add.call(_no_outlet(C, g, id), n, y.get("at"), id)
			"enough":                                              # they rest: a fault only where the player's own number is what is "enough"
				if Limits.on and g != "fuel" and (C.book.get("limits", {}) as Dictionary).has(sum):   # (his number for wood is for timber)
					add.call("stop_at", n, y.get("at"), id)
			_:
				add.call(str(cfg.reasons.get(why, "")), n, y.get("at"), id)
	# 2. what is made, but lies and is not fetched
	var late := num("busy_h")
	var E: Dictionary = (C.day.get("goods", {}) as Dictionary).get(g, {})
	var by: Dictionary = E.get("by", {})
	var all_sold: bool = not Routes.stored(g) and float(by.get("bought", 0)) > 0.0 and int(by.get("kept_out", 0)) + int(by.get("spoiled", 0)) <= 0   # (then nothing was held back yesterday, however long a heap lay)
	for w in C.waits:
		if str(w.good) != g or str(w.at).begins_with("aside:"):
			continue
		var c := str(cfg.waits.get(str(w.why), ""))
		if c in ["few_carriers", "store_full", "store_range"] and (all_sold or float(w.since) < late):
			continue
		if c in ["few_carriers", "no_carrier"] and _stairs(C, str(w.at), str(w.to), g):
			c = "stairs"
		if c == "store_range":
			c = _range_cause(C, w, g)
		if c in ["store_full", "store_range"] and _in_stores(C, g) >= int(w.n):   # (there is plenty of it in the store houses: that is not why it is short)
			continue
		add.call(c, float(w.n) * serves, _spot(C, str(w.at)), str(w.at))
	# 3. what comes by boat, over land or from a works
	var brings := 0.0
	for r in C.routes:
		if str(r.good) != sum and str(r.good) != g:
			continue
		brings += float(r.get("last", 0))
		if Routes.paused(r) or bool(r.get("no_dock", false)) or bool(r.get("no_depth", false)) or bool(r.get("no_berth", false)):
			add.call("route_stopped", INF, null, "route %d" % int(r.id))
		elif bool(r.get("empty", false)):
			add.call("route_empty", INF, null, "route %d" % int(r.id))
	brings = maxf(brings, float(E.get("in", 0)) - float(by.get("kept_in", 0)) - float(by.get("ship_in", 0)))
	var ship := _ship(C, sum)                                  # TRADE1: what he has asked the trading ship for
	if not ship.is_empty():
		brings += float(ship.brings)
		if float(ship.no_coin) > 0.0:
			add.call("no_coin", float(ship.no_coin) * serves if float(ship.brings) > 0.0 else INF, null, "ship")
		elif float(ship.brings) <= 0.0 and hands + idle == 0:
			add.call("just_started", INF, null, "ship")           # (ordered, and the ship has not been here since)
	for w in C.day.get("idle", []):                            # (yesterday: a works, an outpost, a boat that could not be paid for)
		if str(w.get("key", w.get("good", ""))) == g and str(w.reason) == "no_coin":
			add.call("no_coin", INF, w.get("at"), str(w.get("id", "")))
	var W := _works(C, g, deep)
	if not W.is_empty():
		if int(W.n) > 0:
			hands += int(W.n)
			could += float(W.could)
			made += float(W.made)
		for q in W.faults:
			add.call(str(q.cause), INF, q.at, str(q.key), [g] + (q.chain as Array).filter(func(x): return x != g), str(q.good))
	# 4. what spoiled before anybody could buy it
	var lost := float(by.get("spoiled", 0))
	if lost > 0.0:
		add.call("spoiled", lost, null)
	# 5. it lies at a stall that nobody keeps, while the others have none for all
	if not Routes.stored(g) or g == "fuel":
		for st in _stalls(C, g):
			if not bool(st.staffed) and not C.T.is_empty():
				add.call("no_seller", float(LiveFish.held_food(C.T, st.key, g)) * serves, st.at, st.key)
	# 6. too few, or nobody
	var quiet: bool = trade != "" and bool(Trades.cfg.trades[trade].get("own_quiet", false))   # (their own share is not in what the day's sum says they make)
	var own := 0.0 if quiet or Routes.stored(g) and g != "fuel" else float(hands + idle)
	if not C.has("_there"):
		C["_there"] = LiveFish.there(C.T) if not C.T.is_empty() else {}
	var lies := int(C._there.get(g, 0))
	if g != "fuel" and Routes.stored(sum) and not C.T.is_empty():   # (the stock's wood is timber, not firewood)
		lies = maxi(lies, int(C.book.get("stock", {}).get(sum, 0)))
	var nobody := hands + idle == 0 and brings <= 0.0 and could <= 0.0 and ship.is_empty()
	if nobody and lies == 0 and F.is_empty():
		add.call("no_maker" if trade != "" or W.has("n") else "no_import", INF, null)
	elif F.is_empty() or could > 0.0:
		var want := _want(C, str(Trades.cfg.goods[sum].need)) if Trades.cfg.goods.get(sum) is Dictionary and str(Trades.cfg.goods[sum].get("need", "")) != "food" else 0.0
		if Furniture.lasts(sum) > 0:
			want = float(Furniture.a_day(sum, int(want)))
		var gives := could + brings * serves - own                 # (what the makers' own families take of it comes first)
		if want > gives + 0.5 and gives > 0.0:
			if made > 0.0 and float(E.get("made", 0)) <= 0.0 and lies == 0 and hands > 0 and brings <= 0.0:   # (yesterday's records know nothing of it: they have only begun)
				add.call("just_started", want, null)
			add.call("few_makers" if hands + idle > 0 else "few_bought" if not ship.is_empty() else "no_import", want - gives, null)
		elif made > 0.0 and float(E.get("made", 0)) <= 0.0 and hands > 0 and F.is_empty():
			add.call("just_started", INF, null)
	var left := float(by.get("kept_out", 0)) * serves if not Routes.stored(g) else 0.0
	if left > 0.0:                                             # (last night there was some left over: so far it is not for want of more of it)
		for q in F:
			if q.cause in ["poor_place", "few_makers"] and q.good == g:
				q.n -= left
		F = F.filter(func(q): return float(q.n) > 0.0)
	if made <= 0.0 and brings <= 0.0:                          # (none of it at all is made: whatever stands in the way of the first of it is the cause, however little he would make)
		for q in F:
			q["start"] = true
	return {"good": g, "faults": F, "none": lies == 0 and made <= 0.0 and brings <= 0.0, "lies": lies, "could": could, "made": made, "gives": made + brings * serves + (float(hands) if quiet else 0.0)}


## TRADE1: this good, as the town's trade post asks the trading ship for it: {"brings": crates a day, by its last call, "no_coin": crates a day the purse did not reach for}. {} = nothing is asked for.
static func _ship(C: Dictionary, sum: String) -> Dictionary:
	var post: Dictionary = C.book.get("post", {})
	if int((post.get("import", {}) as Dictionary).get(sum, 0)) <= 0 or not TradePost.brings(post, sum) or not C.services.any(func(s): return str(s.kind) == "trade_post" and not bool(s.site)):
		return {}
	TradePost.ready()
	var every := float(TradePost.cfg.ship.every_days)
	var last: Dictionary = post.get("last", {})
	return {"brings": float((last.get("bought", {}) as Dictionary).get(sum, 0)) / every, "no_coin": float((last.get("no_coin", {}) as Dictionary).get(sum, 0)) / every}


## What a maker works with is not there: why? An answer as of().
static func _input(C: Dictionary, g: String, deep: int) -> Dictionary:
	if deep > int(num("deepest")):
		return _unsure("no_goods", g)
	var sum := GoodsLive.sum_name(g)
	var there := int(C.book.get("stock", {}).get(sum, 0))
	var back := Limits.reserve(C.book, sum)
	if there > 0 and back > 0 and Limits.usable(C.book.get("reserves", {}), sum, there) <= 0:   # (only where all that lies there is kept back: 10 kept of 800 stop nobody)
		return _answer("keep_back", true, g)
	if Limits.usable(C.book.get("reserves", {}), sum, there) >= int(num("plenty")):   # (there is plenty of it in the store houses: that it is short here is not for want of it)
		return _unsure("no_goods", g)
	var S := _supply(C, g, deep)
	if (S.faults as Array).is_empty():
		if there <= 0 and float(S.could) > 0.0:                   # everybody who makes it works, and all of it is used
			return _answer("few_makers", true, g)
		return _unsure("no_goods", g)
	return _pick(S.faults, 0, g)


## A works (mill, lime kiln, salting house) that makes this good: {} = none does; {"n" (how many stand here), "made", "could", "faults"}.
static func _works(C: Dictionary, g: String, deep: int) -> Dictionary:
	for kind in Works.cfg.get("works", {}):
		var K: Dictionary = Works.cfg.works[kind]
		if not (K.get("makes", {}) as Dictionary).has(g):
			continue
		var mine: Array = C.services.filter(func(s): return str(s.kind) == str(kind) and not bool(s.site))
		var out := {"n": mine.size(), "made": 0.0, "could": 0.0, "faults": []}
		if mine.is_empty():
			return out
		var L: Dictionary = C.book.get("works_last", {}).get(kind, {})
		out.made = float((L.get("made", {}) as Dictionary).get(g, 0))
		out.could = maxf(out.made, float(K.makes[g]) * mine.size())
		var why := str(L.get("why", ""))
		if why == "" or int(L.get("idle", 0)) <= 0:
			return out
		var named := false
		for q in K.get("takes", {}):
			if why.contains(str(q).replace("_", " ")):
				named = true
				var I := _input(C, str(q), deep + 1)
				if str(I.cause) != "":
					out.faults.append({"cause": I.cause, "good": I.good, "chain": I.chain, "at": I.at if I.at != null else mine[0].at, "key": I.key})
				else:
					out.faults.append({"cause": "works_idle", "good": str(q), "chain": [q], "at": mine[0].at, "key": str(kind)})
		if not named and Limits.on and (C.book.get("limits", {}) as Dictionary).has(g):
			out.faults.append({"cause": "stop_at", "good": g, "chain": [g], "at": mine[0].at, "key": str(kind)})
		elif not named and not why.contains("enough"):
			out.faults.append({"cause": "works_idle", "good": g, "chain": [g], "at": mine[0].at, "key": str(kind)})
		return out
	return {}


## Is this line of the day's sum (a maker, or a reason) about this good? Timber and firewood have one name there: timber is the one that is stored.
static func _is(_C: Dictionary, y: Dictionary, g: String) -> bool:
	var good := str(y.get("good", ""))
	return Records.day_key(good) == g if g == "fuel" and not bool(y.get("stored", false)) else good == g and (g != "wood" or bool(y.get("stored", false)))


## The trade whose families make this good, "" = none.
static func _trade(g: String) -> String:
	var sum := GoodsLive.sum_name(g)
	for t in Trades.cfg.trades:
		var K = Trades.cfg.trades[t]
		if K is Dictionary and (str(K.get("good", "")) == sum and g != "wood" or str(K.get("makes", "")) == g or K.get("also") is Dictionary and str(K.also.good) == g):
			return str(t)
	return ""


## How much one family of the trade makes of it in a good day.
static func _each(trade: String, g: String) -> float:
	if trade == "":
		return 1.0
	var K: Dictionary = Trades.cfg.trades[trade]
	if str(K.get("makes", "")) == g and not (g == "fuel"):
		return float(K.get("yield", 1))
	return float(K.also.each) if K.get("also") is Dictionary and str(K.also.good) == g else float(K.get("feeds", 1))


## Why can this maker bring it nowhere? No stall or store house stands, none is joined to his house, or all are too far.
static func _no_outlet(C: Dictionary, g: String, hid: String) -> String:
	var ways := []
	for st in _stalls(C, g):
		ways.append(float(st.from.get(hid, INF)))
	for so in C.work.get("stores", []):
		ways.append(float((so.get("way_from", {}) as Dictionary).get(hid, INF)))
	return "no_stall" if ways.is_empty() else "maker_no_way" if ways.all(func(e): return is_inf(e)) else "maker_far"


## Has the player told this store house (its number among the town's things) not to send to a stall of this good?
static func _stopped(C: Dictionary, service: int, sum: String) -> bool:
	for so in C.work.get("stores", []):
		if int(so.service) == service:
			for l in so.get("links", []):
				if not bool(l.on) and str(C.work.stalls[int(l.stall)].good) == sum:
					return true
	return false


## The store house these crates are meant for takes no more of them: because he forbids the good there, or because of its range? No other says so.
static func _range_cause(C: Dictionary, w: Dictionary, g: String) -> String:
	var S: Dictionary = C.T.get("plan", {}).get("stores", {})
	var mine: Array = [str(w.to)] + (w.get("tos", []) as Array)
	var some := false
	for k in S:
		if not StoreRules.barred(S[k], g):                      # (DEMO-STORE: a yard bars what needs a roof)
			some = some or mine.has(k)
		elif mine.has(k):
			return "store_forbids"
	return "store_range" if some or not S.values().any(func(q): return StoreRules.barred(q, g)) else "store_forbids"


static func _in_stores(C: Dictionary, g: String) -> int:
	var k := 0
	for p in C.T.get("places", {}):
		if str(p).begins_with("store:"):
			k += LiveFish.held_food(C.T, str(p), g)
	return k


## Do carts stand idle in this town because there are stairs on this way?
static func _stairs(C: Dictionary, from: String, to: String, g: String) -> bool:
	var P: Dictionary = C.T.get("plan", {})
	var carts := int((P.get("carriers", {}) as Dictionary).get("cart", 0))
	if carts <= 0:
		return false
	var free := false
	for i in carts:
		free = free or WhoCarries.is_free(C.T, "cart:%d" % i, float(C.T.hour))
	if not free:
		return false
	var D := CarryNow._look(C.T)
	for e in D.landings:
		if e.key == from and e.good == g and e.to == to:
			return not is_inf(float(e.L.eff)) and is_inf(float(e.L.get("eff_cart", e.L.eff)))
	for e in D.links:
		if e.from == from and e.to == to and e.goods.has(g):
			return not is_inf(e.eff) and is_inf(e.eff_cart)
	return false


## Where a heap lies (null = the plan does not say).
static func _spot(C: Dictionary, key: String):
	if key.begins_with("stall:") or key.begins_with("store:") or key.begins_with("salt:"):
		for s in C.services:
			if int(s.no) == int(key.get_slice(":", 1)):
				return s.at
	if key.begins_with("land:"):
		for L in C.T.get("plan", {}).get("landings", []):
			if "land:" + str(L.house) == key:
				return L.at
	return C.T.get("plan", {}).get("spots", {}).get(key)


static func _lying(list: Array, g: String) -> Array:
	return list.filter(func(b): return int(b[0]) > 0 and (g == "" or LiveFish.food_of(b) == g))


## How many families of the town want what this need gives and do not make it themselves; and how many of them go without.
static func _want(C: Dictionary, need: String) -> float:
	return float(_tally(C, need)[0])


static func _short(C: Dictionary, need: String) -> int:
	return int(_tally(C, need)[1])


static func _tally(C: Dictionary, need: String) -> Array:
	var all: Dictionary = C.get_or_add("_tally", {})
	if not all.has(need):
		var want := 0
		var without := 0
		var g := good_of(need)
		for fam in C.fams:
			if (fam.needs as Dictionary).has(need):
				without += 0 if bool(fam.needs[need].met) else 1
				want += 1 if g == "" or not _makes(C, fam, g) else 0
		all[need] = [want, without]
	return all[need]


static func _rank(q: Dictionary) -> int:
	var i: int = (cfg.order as Array).find(str(q.cause))
	return i if i >= 0 else 999


## Of several faults the one to name (see the head of this file). short = families that go without (0 = whatever there is).
static func _pick(faults: Array, short: int, g: String) -> Dictionary:
	var F := faults.duplicate()
	F.sort_custom(func(a, b): return a.n > b.n if a.n != b.n else _rank(a) < _rank(b))
	var full: Array = F.filter(func(q): return float(q.n) >= float(short) and str(q.cause) != "")
	full.sort_custom(func(a, b): return _rank(a) < _rank(b))
	var q: Dictionary = full[0] if not full.is_empty() else F[0]
	var n: int = short if is_inf(float(q.n)) or not full.is_empty() and short > 0 else int(ceil(float(q.n)))
	var sure := str(q.cause) != "" and (not full.is_empty() or q.has("start") or float(q.n) >= num("sure_part") * float(short))
	var also := []
	for o in F:
		if o != q:
			also.append(_answer(str(o.cause), true, str(o.good), o.at, str(o.key), {"chain": o.chain, "n": short if is_inf(float(o.n)) else int(ceil(float(o.n))), "short": short, "whole": false}))
	return _answer(str(q.cause), sure, str(q.good) if str(q.good) != "" else g, q.at, str(q.key), {"known": str(q.get("known", "")) if str(q.cause) == "" else "", "chain": (q.chain as Array).duplicate(), "n": n, "short": short, "whole": not full.is_empty(), "also": also})
