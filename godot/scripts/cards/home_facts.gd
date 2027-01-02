class_name HomeFacts
extends RefCounted
## UI3 (28 Dec 2026): what the new house card says beyond HouseFacts (scripts/house_facts.gd): the families' names, what each of them is doing now, the
## round pictures of its needs, and where a need is met and how far that is. Reads the game and changes nothing; no drawing. What the game does not know is
## left out.

static var _names := {}


static func C() -> Dictionary:
	CardKit.ready()
	return CardKit.cfg.house


static func say(path: String) -> String:
	return CardKit.say("house." + path)


## The name of the family on floor `floor` of a house: always the same for the same house, and never twice in one house (the number of names is a prime).
static func surname(id: String, floor: int) -> String:
	if _names.is_empty():
		_names = JSON.parse_string(FileAccess.get_file_as_string("res://data/surnames.json"))
	var L: Array = _names.names
	return str(L[posmod(hash(id + "name") + floor * (1 + posmod(hash(id + "step"), L.size() - 1)), L.size())])


## LH1: the floor of its lowest family (the one that keeps a lighthouse, when this house does).
static func first_floor(f, id: String) -> int:
	var fams := families(f, id)
	return int(fams[0].floor) if not fams.is_empty() else 1


## The families of a house, lowest floor first.
static func families(f, id: String) -> Array:
	var fams: Array = (f.fam_by_house.get(id, []) as Array).duplicate()
	fams.sort_custom(func(a, b): return int(a.floor) < int(b.floor))
	return fams


static func town(h: Dictionary) -> Dictionary:
	return LiveFish.towns.get(int(h.get("town", 0)), {}) if LiveFish.on() else {}


# ---- what a family is doing now ----

## What the i-th family does now, in two or three words, and "bad" when it stands idle. Its boat and its rod first, then what it carries, then its stall and
## its shopping; else its work by day and its home by night. `why`: the town's list of who stands idle or rests.
static func doing(f, h: Dictionary, fam: Dictionary, i: int) -> Dictionary:
	var id: String = f.house_id(h)
	var use := str(h.get("use", "home"))
	var tid := int(h.get("town", 0))
	var T := town(h)
	var W := "doing."
	var now := float(T.get("hour", 12.0))
	var crews: Array = f.fishing_day()._crews.get(id, [])
	if i < crews.size():
		var c: Dictionary = crews[i]
		var t := Coin.clock
		var day := FishingDay.day_s()
		for s in [t, t + day]:
			if s >= float(c.leave) and s < float(c.home):
				var F: Dictionary = f.fishing_day().fishing(c.boat) if is_instance_valid(c.get("boat")) else {}
				return {"say": say(W + ("fishing" if bool(F.get("now", false)) else "sea"))}
	var L := {}
	for e in (T.get("plan", {}) as Dictionary).get("landings", []):
		if str(e.house) == id + Angling.MARK and str(e.get("park", "")) == "shore" and e.has("men"):
			L = e
	var man := i - crews.size()
	if not L.is_empty() and man >= 0 and man < (L.men as Array).size():
		var does := str(Angling.now(T, L, man, now).does)
		if does != "home":
			return {"say": say(W + "carries") % Records.name_of(str(L.get("good", "fish"))) if does == "carrying" else say(W + str({"out": "rod_out", "fishing": "rod", "back": "back"}[does]))}
	var mine := ["p1:" + id if i == 0 else "p1:%s:%d" % [id, i], "c2:" + id if i == 0 else "c2:%s:%d" % [id, i]]
	if i == 0:
		mine.append_array(["s1:" + id, "s2:" + id])
	for ld in T.get("loads", []):
		if mine.has(str(ld.get("carrier", "")).get_slice("#", 0)):
			return {"say": say(W + "carries") % Records.name_of(LiveFish.food_of(ld.items[0])) if int(ld.get("n", 0)) > 0 and not (ld.get("items", []) as Array).is_empty() else say(W + "fetches")}
	for m in mine:
		if float((T.get("busy", {}) as Dictionary).get(m, 0.0)) > now:
			return {"say": say(W + "back")}
	var by_day := LiveFish.day_time(now) and fposmod(now, 24.0) >= float(Coin.cfg.day.dawn_hour) and fposmod(now, 24.0) < float(Coin.cfg.day.dusk_hour)
	var work: Dictionary = f.trade_by.get(tid, f.trade)
	if by_day and i == 0:
		for st in work.get("stalls", []):
			if str(st.get("seller", "")) == id:
				return {"say": say(W + "stall") % plain(str(Households.cfg.services[str(st.kind)].name))}
	var fk := "%s/%d" % [id, int(fam.floor)]
	for ld in T.get("loads", []):
		if str(ld.get("carrier", "")) == "p2:" + fk:
			return {"say": say(W + ("shopped" if str(ld.get("to", "")).begins_with("home") else "shopping"))}
	var n_fams: int = (f.fam_by_house.get(id, []) as Array).size()
	for y in work.get("why", []):
		if str(y.get("id", "")) != id:
			continue
		if str(y.get("reason", "")) == "enough":
			if str(y.get("how", "")) == "all" or i >= int(y.get("of", 1)) - int(y.get("n", 0)) and str(y.get("how", "")) == "rest":
				return {"say": say(W + "rests")}
		elif not bool(y.get("soft", false)) and i >= int(y.get("of", n_fams)) - int(y.get("n", n_fams)):
			return {"say": say(W + "idle"), "bad": true}
	if not by_day and i == 0 and Lighthouse.keeps(f, Play.plot_id(h)):   # LH1
		return {"say": say(W + "light")}
	if not by_day:
		return {"say": say(W + "night")}
	if str(f.trade.get("jobs", {}).get(id, "")) != "":
		if not Trades.growing(use, h.get("near", {})).is_empty():   # GROW1
			return {"say": say(W + "waits")}
		if Trades.no_ground(use, h.get("near", {})):
			return {"say": say(W + "idle"), "bad": true}
		var wp: Dictionary = f.work_place(h)
		if use == "fishing" or wp.is_empty():
			return {"say": say(W + ("home" if use == "fishing" else "house"))}
		var where := plain(str(wp.name))
		return {"say": say(W + "at") % (where if where.get_slice(" ", 0) in ["the", "a", "an", "its", "their"] else "the " + where)}
	if i == 0 and Boatyard.on and f.boatwrights(tid).has(Play.plot_id(h)):
		return {"say": say(W + "yard")}
	return {"say": say(W + "home")}


static func plain(words: String) -> String:
	return words.trim_suffix(" (placeholder)").trim_suffix(" (placeholder raw material)")


# ---- its needs as round pictures ----

static func need_pic(need: String) -> String:
	return str(C().need_pics.get(need, need))


static func need_name(need: String) -> String:
	if C().need_names.has(need):
		return str(C().need_names[need])
	var W: Dictionary = GameUI.cfg.house_card.new.words.need_names
	return str(W.get(need, HouseFacts.cap(need.replace("_", " "))))


static func is_market(need: String) -> bool:
	return need != "osteria" and (GameUI.cfg.house_card.market as Array).has(need)


## The needs of one family: {"market": [row], "town": [row]}; a row = {"name", "slots": [{"need", "pic", "good", "state", "count", "name"}]}. Food is one row with
## a picture for each kind it should have: what it ate lately, and how much of that is at home. met = met, low = met and none left at home, not = not met.
static func needs(h: Dictionary, id: String, fam: Dictionary) -> Dictionary:
	var out := {"market": [], "town": []}
	var T := town(h)
	var fk := "%s/%d" % [id, int(fam.floor)]
	var foods := kinds_of(T, fk)
	var food := {"name": need_name("food"), "slots": []}
	for need in fam.needs:
		var met := bool(fam.needs[need].get("met", false))
		if str(need) in ["food", "food2", "food3"]:
			var k := (food.slots as Array).size()
			var s := {"need": str(need), "pic": "food", "good": "", "state": "met" if met else "not", "count": "", "name": need_name(str(need))}
			if not T.is_empty() and k < foods.size() and (met or k == 0):
				s.good = str(foods[k][0])
				s.pic = s.good
				s.name = HouseFacts.cap(Records.name_of(s.good))
				s.count = str(int(foods[k][1]))
				if met and int(foods[k][1]) <= 0:
					s.state = "low"
			food.slots.append(s)
			if food.slots.size() == 1:
				out.market.append(food)
			continue
		(out.market if is_market(str(need)) else out.town).append({"name": need_name(str(need)), "slots": [{"need": str(need), "pic": need_pic(str(need)), "good": "", "state": "met" if met else "not", "count": "", "name": need_name(str(need))}]})
	_plot_slot(food.slots, fk)
	return out


## DEMO-VEG: a vegetable plot near stands for one kind of food: the slot it fills (the first of two or three kinds that has no food of its own, else the one with vegetables, else the last) gets "plot".
static func _plot_slot(slots: Array, fk: String) -> void:
	if slots.size() < 2 or not Gardens.helps(fk) or str(slots[0].state) == "not":    # (it has to eat first)
		return
	var veg := Gardens.good()
	var at := -1
	for k in range(1, slots.size()):
		if str(slots[k].good) == "" and at < 0:
			at = k
	for k in range(1, slots.size()):
		if str(slots[k].good) == veg and at < 0:
			at = k
	at = slots.size() - 1 if at < 0 else at
	slots[at]["plot"] = true
	if str(slots[at].good) == "":
		slots[at].pic = veg
		slots[at].name = HouseFacts.cap(Records.name_of(veg))


## The foods this family has at home or ate lately, most at home first: [[good, how much is at home], ..].
static func kinds_of(T: Dictionary, fk: String) -> Array:
	var n := {}
	var log: Array = (T.get("ate_log", {}) as Dictionary).get(fk, [])
	for i in range(log.size() - 1, -1, -1):
		n[str(log[i])] = 0
	for b in (T.get("larder", {}) as Dictionary).get(fk, []):
		var g := LiveFish.food_of(b)
		n[g] = int(n.get(g, 0)) + int(b[0])
	var out := n.keys().map(func(g): return [g, n[g]])
	out.sort_custom(func(a, b): return int(a[1]) > int(b[1]))
	return out


# ---- where it is met ----

## The placed kinds that can meet a need, or that sell a good.
static func kinds_for(need: String, good := "") -> Array:
	var out := []
	var goods: Array = [good] if good != "" else (Households.cfg.needs.get(need, {}) as Dictionary).get("goods", [])
	for k in Trades.cfg.stalls:
		if Trades.cfg.stalls[k] is Dictionary and goods.any(func(g): return PlotField._stall_takes(str(k), str(g))):
			out.append(str(k))
	return out if not goods.is_empty() else (Households.cfg.needs.get(need, {}) as Dictionary).get("from", [])


## The place that serves this family, or the nearest that could: {"at", "kind", "name", "metres" (-1 = no way), "effort", "most"}; {} = the town has none.
static func place(f, h: Dictionary, need: String, good := "") -> Dictionary:
	var kinds := kinds_for(need, good)
	var best := {}
	var d := INF
	var late := false                                          # (a way is not found yet: which one is the nearest is known a moment later)
	var maker := str((Households.cfg.needs.get(need, {}) as Dictionary).get("maker", ""))
	if maker != "":                                             # O16: no stall: it is fetched at the door of who makes it
		for o in f.plots.houses:
			if str(o.get("kind", "")) != "annex" and str(o.get("use", "home")) == maker and int(o.get("town", 0)) == int(h.get("town", 0)):
				var e: float = f.walk_effort(h.m, o.m)
				late = late or is_nan(e)
				if best.is_empty() or e < d:
					d = e
					best = {"at": o.m, "kind": maker}
	for s in f.services:
		if kinds.has(str(s.kind)) and not s.has("site") and int(s.get("town", 0)) == int(h.get("town", 0)):
			var e: float = f.walk_effort(h.m, s.at)
			late = late or is_nan(e)
			if best.is_empty() or e < d:
				d = e
				best = s
	if best.is_empty() or late:
		return {}
	return {"at": best.at, "kind": str(best.kind), "name": HouseFacts.cap(str(Uses.cfg.uses[maker].brush) if maker != "" else plain(str(Households.cfg.services[best.kind].name))), "metres": metres(f, h.m, best.at) if not is_inf(d) else -1, "effort": d, "most": float((Households.cfg.needs.get(need, {}) as Dictionary).get("reach", 0.0))}


static func metres(f, a: Vector2, b: Vector2) -> int:
	return roundi(BoatRoutes.length(f.track_way(a, b)))


## What can be built for a need the town has nothing for, or "".
static func to_build(f, h: Dictionary, need: String) -> String:
	var from: Array = kinds_for(need)
	for s in f.services:
		if from.has(str(s.kind)) and int(s.get("town", 0)) == int(h.get("town", 0)):
			return ""
	for k in from:
		if f.service_order().has(k):
			return str(k)
	return ""


# ---- the upgrade ----

## The rows Need and Have of the upgrade: what is not met first in the count, last on the card: goods, boats, buildings, then the families' own needs.
static func price(f, h: Dictionary, F: Dictionary, fams: Array) -> Array:
	var U: Dictionary = F.upgrade
	var out := []
	for c in U.get("costs", []):
		var boat := str(c.key) == "boat"
		out.append({"key": str(c.key), "pic": str(c.name).trim_prefix("free ") if boat else str(c.key), "name": say("boat") % str(c.name).trim_prefix("free ") if boat else HouseFacts.cap(Records.name_of(str(c.key))), "need": int(c.need), "have": int(c.have)})
	for b in U.get("fleet", []):
		if str(b.key) != "free":
			out.append({"key": str(b.key), "pic": "boatyard" if str(b.key) == "boatyard" else "berths", "name": say(str(b.key)), "need": 1, "have": 1 if bool(b.met) else 0, "tip": "" if bool(b.met) else str(b.words)})
	var seen := {}
	var T := town(h)
	for fam in fams:
		for need in fam.needs:
			if bool(fam.needs[need].get("met", false)):
				continue
			var row := {"key": str(need), "pic": need_pic(str(need)), "name": need_name(str(need)), "need": 1, "have": 0}
			if str(need) in ["food2", "food3"]:
				row.key = "kinds"
				row.name = say("kinds")
				row.need = int(Households.cfg.needs[need].kinds)
				row.have = mini(LiveFish._kinds_eaten(T, "%s/%d" % [f.house_id(h), int(fam.floor)]) if not T.is_empty() else 1, int(row.need) - 1)
			var was: Dictionary = seen.get(row.key, {})
			if was.is_empty() or int(row.need) - int(row.have) > int(was.need) - int(was.have):
				seen[row.key] = row
	out.append_array(seen.values())
	return out
