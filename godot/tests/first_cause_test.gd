extends SceneTree
## WHY1 (29 Dec 2026): the finder of the first cause (scripts/first_cause.gd). Small towns on one lane, played for three days by the game's own rules (the day's sum, then the crates carried live); each has
## one fault put in on purpose and the finder must name it. A healthy town: it must say nothing.
##   godot --headless --path godot -s tests/first_cause_test.gd [-- --only=stairs]

var n := 0
var bad := 0
var T := {}
var book := {}
var hh: Households
var seen := {}                         # the causes that were named here


func _init() -> void:
	for C in [Trades, Households, Records, NewTime, RealCarry, LiveFish, StoreRules, Carrying, Works, Market, Coin, Routes, FirstCause]:
		C.ready()
	RealCarry.on = true
	NewTime.on = true
	Records.on = true
	RealCarry.apply()
	Salting.rule()
	towns()
	answers()
	lines()
	print("first_cause_test: %d checks, %d failed; %d of the %d causes named here; not: %s" % [n, bad, FirstCause.cfg.order.filter(func(c): return seen.has(c)).size(), FirstCause.cfg.causes.size(), str(FirstCause.cfg.order.filter(func(c): return not seen.has(c)))])
	quit(1 if bad else 0)


# ---------------------------------------------------------------- a small town

func lane(x0: float, x1: float, y := 0.0) -> Dictionary:
	var pts := []
	var ys := []
	for i in int(absf(x1 - x0)) + 1:
		pts.append(Vector2(x0 + i, y))
		ys.append(0.0)
	return {"pts": pts, "ys": ys}


func house(id: String, x: float, use := "home", fams := 1, more := {}) -> Dictionary:
	return {"id": id, "at": Vector2(x, 4.0), "y": 0.0, "home_floors": fams, "function": use, "level": 1}.merged(more, true)


func svc(kind: String, x: float, more := {}) -> Dictionary:
	return {"kind": kind, "at": Vector2(x, -4.0), "y": 0.0}.merged(more, true)


## A town where everybody has all a first level family wants: nine other families, fish for fifteen, firewood for twenty.
func healthy() -> Dictionary:
	return {"lanes": [lane(0, 1200)], "houses": [house("fish", 100, "fishing", 3), house("wood", 110, "woodcutter", 2, {"near": {"woods": 5.0}}), house("a", 120, "home", 2), house("b", 130, "home", 2), house("c", 140, "home", 3), house("d", 150, "home", 2)],
		"services": [svc("fountain", 125), svc("shrine", 145), svc("fish_stall", 128), svc("wood_store", 134), svc("store_house", 115)], "stock": {}, "carriers": {"mule": 0, "cart": 0, "porter": 6}, "levels": {}}


## The same with one thing changed: "-id" takes a house or the first building of that kind away; "+" adds; a name of a house or building with a dictionary changes it; the rest goes into the town itself.
func with(change: Dictionary, base := healthy()) -> Dictionary:
	for k in change:
		var v = change[k]
		if str(k).begins_with("-"):
			var what := str(k).substr(1)
			base.houses = base.houses.filter(func(h): return str(h.id) != what)
			base.services = base.services.filter(func(s): return str(s.kind) != what)
		elif str(k) == "+":
			for x in v:
				(base.houses if x.has("id") else base.services).append(x)
		elif str(k).begins_with("@"):
			for x in base.houses + base.services:
				if str(x.get("id", x.get("kind", ""))) == str(k).substr(1):
					x.merge(v, true)
		else:
			base[k] = v
	return base


## Plays it for some days and up to 14:00 of the next; then what WhyFacts would gather.
func lived(town: Dictionary, days := 3) -> Dictionary:
	LiveFish.reset()
	LiveDay.forget()
	CarryNow.forget()
	Records.days = {}
	T = LiveFish.blank(1)
	LiveFish.towns = {0: T}
	hh = Households.new()
	hh.pay_upgrade = func(_a, _b) -> bool: return false       # (every house stays at the level it has here)
	book = {"id": 0, "at": Vector2(125, 0), "stock": town.stock.duplicate(), "level": 1, "kept": town.services.filter(func(s): return not s.has("site")).map(func(s): return str(s.kind))}
	book.merge(town.get("book", {}), true)
	Towns.books = {0: book}
	for h in town.houses:
		hh.house_levels[h.id] = int(town.levels.get(h.id, 1))
	var w := {}
	var ask := town.duplicate()
	ask.services = town.services.filter(func(s): return true)
	ask.live = {}
	for g in NewTime.foods() + GoodsLive.cfg().goods.map(func(q): return GoodsLive.sum_name(q)):
		ask.live[g] = true
	ask.limits = Limits.of(book).limits
	ask.reserves = Limits.of(book).reserves
	ask.caps = Market.of(book)
	for d in range(1, days + 2):
		if d > 1:
			var entry := Records.close(0, d - 1, book.stock, 0, w, town.get("idle", []), {})
			Records.live_day(entry, LiveFish.close_day(T), w)
			Keeping.day(book, w.goods, {})
			Keeping.live(book, LiveFish.there(T))
			for g in w.made:
				book.stock[g] = int(book.stock.get(g, 0)) + int(w.made[g])
			for g in w.used:
				book.stock[g] = int(book.stock.get(g, 0)) - int(w.used[g])
			book["works_last"] = Works.day(book.stock, book.kept, ask.limits, ask.reserves)
			if town.has("works_last"):
				book.works_last.merge(town.works_last, true)
		ask.stock = book.stock
		ask.rest = Keeping.resting(book)
		w = Trades.work(ask, hh)
		LiveFish.new_day(T, d, plan(town, w))
		w.fed = T.fed.duplicate()
		w.supplied["food"] = w.fed
		GoodsLive.join(T, w)
		LiveFish.advance(T, 30.0 if d <= days else float(town.get("until", 14.0)))
	var supply: Dictionary = w.supplied.duplicate()
	for k in [2, 3]:
		supply["food%d" % k] = {}
		for f in T.ate_log:
			var u := {}
			for g in (T.ate_log[f] as Array).slice(-k):
				u[g] = true
			if u.size() >= k:
				supply["food%d" % k][f] = "x"
	var had := {}
	for f in T.ate_food:
		(had.get_or_add(T.ate_food[f], {}) as Dictionary)[f] = "x"
	supply["delicacy"] = Households.delicacy(had)
	var fams := hh.step({"lanes": town.lanes, "houses": town.houses, "services": town.services.filter(func(s): return not s.has("site")), "supply": supply, "town_levels": {0: int(book.level)}})
	var C := {"tid": 0, "book": book, "work": w, "T": T, "fams": fams, "houses": {}, "services": [], "waits": CarryNow.waiting(T), "day": Records.days[0][-1] if Records.days.has(0) else {}, "days": days, "routes": town.get("routes", [])}
	for h in town.houses:
		C.houses[h.id] = {"at": h.at, "use": h.function}
	for i in town.services.size():
		C.services.append({"no": i, "kind": town.services[i].kind, "at": town.services[i].at, "site": town.services[i].has("site")})
	return C


## The live plan of a day, from what the day's sum decided (as field_daily makes it, on one straight lane).
func plan(town: Dictionary, w: Dictionary) -> Dictionary:
	var at := {}
	for h in town.houses:
		at[h.id] = h.at
	var P := {"landings": [], "links": [], "shoppers": [], "carriers": town.carriers, "places": [], "fallback": {}, "stores": {}, "sellers": {}, "caps": {}, "spots": {}}
	var spot := {}
	for i in town.services.size():
		var s: Dictionary = town.services[i]
		var kind := "store" if Trades.cfg.stores.has(s.kind) else "stall" if Trades.cfg.stalls.has(s.kind) else ""
		if kind != "":
			spot["%s:%d" % [kind, i]] = s.at
			P.places.append("%s:%d" % [kind, i])
		if kind == "store":
			P.stores["store:%d" % i] = StoreRules.in_plan(book, str(s.at), str(s.kind), 1)
	var way := func(a: Vector2, b: Vector2) -> float: return a.distance_to(b)
	for st in w.stalls:
		var g := GoodsLive.key_of(str(st.good))
		if GoodsLive.has(g):
			(P.sellers.get_or_add(g, []) as Array).append("stall:%d" % int(st.service))
		if book.get("caps", {}).has(st.good):
			P.caps["stall:%d|%s" % [int(st.service), g]] = {"market": "", "good": g, "most": int(book.caps[st.good])}
	GoodsLive.plan(0, w, P, at, spot, func(kind, i): return "%s:%d" % [kind, i], way, func(_h, _g): return "")
	for tr in w.trips:
		var g := str(tr.good)
		if not NewTime.foods().has(g) and g != "fish":
			continue
		var to := "store:%d" % int(tr.store) if tr.has("store") else "stall:%d" % int(tr.stall)
		var own := []
		for m in w.makers:
			if str(m.id) == str(tr.id) and str(m.good) == g:
				own = range(int(m.n)).map(func(q): return "%s/%d" % [tr.id, q])
		P.landings.append({"house": str(tr.id) + ("" if g == "fish" else "#" + g), "at": at[tr.id], "n": int(tr.n), "own": own, "to": to, "good": g, "park": "house", "row": 0.0, "eff": way.call(at[tr.id], spot[to]), "hour": float(town.get("lands", 8.0)), "ashore": float(town.get("lands", 8.0))})
	for so in w.stores:
		for l in so.links:
			var g := GoodsLive.key_of(str(w.stalls[l.stall].good))
			if bool(l.on):
				P.links.append({"from": "store:%d" % int(so.service), "to": "stall:%d" % int(w.stalls[l.stall].service), "eff": float(l.effort), "cart": true, "goods": [g]})
	for L in P.links:
		if town.has("no_cart"):
			L["cart"] = false
			L["eff_cart"] = INF
	for h in town.houses:
		var opts := []
		for st in w.stalls:
			if bool(st.staffed) and NewTime.foods().has(str(st.good)) and str(Trades.cfg.trades.get(h.function, {}).get("good", "")) != str(st.good) and float(st.way_from[h.id]) <= float(Households.cfg.needs.food.reach):
				opts.append({"stall": "stall:%d" % int(st.service), "eff": float(st.way_from[h.id]), "good": str(st.good)})
		for q in int(h.home_floors) if not opts.is_empty() else 0:
			P.shoppers.append({"fam": "%s/%d" % [h.id, q], "stall": opts[0].stall, "eff": opts[0].eff, "first": true, "options": opts.duplicate(true)})
	if town.has("plan"):
		town.plan.call(P)
	return P


# ---------------------------------------------------------------- the checks

func ok(yes: bool, what: String) -> void:
	n += 1
	if not yes:
		bad += 1
		print("FAILED: ", what)


## In this town the family `id` goes without `need`, because of `cause` (of this good), and that is sure.
func fault(name: String, town: Dictionary, id: String, need: String, cause: String, good := "", days := 3) -> Dictionary:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only=") and not name.contains(a.trim_prefix("--only=")):
			return {}
	var C := lived(town, days)
	var A := {}
	for fam in C.fams:
		if "%s/%d" % [fam.house, fam.floor] == id or str(fam.house) == id:
			A = FirstCause.of(C, fam, need)
			if not A.is_empty():
				break
	ok(str(A.get("cause", "nothing wrong")) == cause and bool(A.get("sure", false)) and (good == "" or str(A.good) == good), "%s: %s asked, %s said (%s)" % [name, cause, str(A.get("cause", "nothing wrong")), str(A)])
	seen[str(A.get("cause", ""))] = true
	if "--say" in OS.get_cmdline_user_args():
		print("%-14s %-9s %s" % [name, need, str(A)])
		print("     loads %s" % str(T.loads.filter(func(l): return str(l.who) != "shopper").map(func(l): return "%s %.1f-%.1f" % [l.to, l.left, l.arrive])))
		print("     ate %s larder %s" % [str(T.get("ate_log", {})), str(T.larder)])
		print("     waits %s why %s day %s" % [str(C.waits), str(C.work.why.map(func(y): return "%s %s" % [y.id, y.words])), str(C.day.get("goods", {}).get(str(A.get("good", "")), {}).get("by"))])
	return A


func towns() -> void:
	var C := lived(healthy())
	var R := FirstCause.town(C)
	if "--say" in OS.get_cmdline_user_args():
		print("healthy: places %s fed %s bought %s plan links %s buys %s" % [str(T.places), str(T.fed.size()), str(T.get("bought")), str(T.plan.links), str(T.plan.buys)])
	ok(R.families == 14 and R.asked == 0 and (R.by as Array).is_empty(), "a healthy town: nothing is wrong (%s)" % str(R))
	# --- buildings
	fault("no well", with({"-fountain": 1}), "a", "water", "not_built")
	fault("well in building", with({"@fountain": {"site": {}}}), "a", "water", "being_built")
	fault("well too far", with({"@fountain": {"at": Vector2(420, -4)}}), "a", "water", "too_far")
	fault("well too steep", with({"@fountain": {"at": Vector2(200, -4), "y": 60.0}, "lanes": [steep(), lane(400, 1200)]}), "a", "water", "too_steep")
	fault("no lane", with({"lanes": [lane(0, 260), lane(700, 900, 300)], "+": [{"id": "z", "at": Vector2(800, 304), "y": 0.0, "home_floors": 1, "function": "home"}]}), "z", "water", "no_way")
	fault("cistern full", with({"-fountain": 1, "@a": {}, "full": true}), "a", "water", "not_built")
	# --- the stall
	fault("no stall", with({"-fish_stall": 1}), "a", "food", "no_stall", "fish")
	fault("stall in building", with({"@fish_stall": {"site": {}, "kind": "fish_stall_"}}), "a", "food", "no_stall", "fish")
	fault("no seller", with({"-a": 1, "-b": 1, "-c": 1, "-d": 1, "+": [house("stone", 140, "quarry", 2)]}), "stone", "food", "no_seller", "fish")
	fault("stall too far", with({"+": [house("z", 500)]}), "z", "food", "too_far", "fish")
	fault("closed", with({"book": {"caps": {"fish": 0}}}), "a", "food", "market_closed", "fish")
	fault("market cap", with({"book": {"caps": {"fish": 3}}}), "d", "food", "market_cap", "fish")
	# --- the makers
	fault("no maker", with({"-fish": 1}), "a", "food", "no_maker", "food")
	fault("empty house", with({"@fish": {"home_floors": 0}}), "a", "food", "no_worker", "fish")
	fault("few makers", with({"+": [house("e", 160, "home", 9), house("g", 170, "home", 6)]}), "g", "food", "few_makers")
	fault("no boat", with({"hulls": {"gozzo": 0}}), "d", "food", "no_boat", "fish")
	fault("maker far", with({"@fish": {"at": Vector2(700, 4)}, "@d": {}}), "a", "food", "maker_far", "fish")
	fault("maker no lane", with({"lanes": [lane(0, 260), lane(700, 900, 300)], "@fish": {"at": Vector2(800, 304)}}), "a", "food", "maker_no_way", "fish")
	fault("woods far", with({"@wood": {"near": {"woods": 79.0}}, "+": [house("e", 160, "home", 5)]}), "d", "fuel", "poor_place", "fuel")
	fault("just begun", with({"@wood": {"home_floors": 1}, "until": 7.0, "-c": 1}), "d", "fuel", "just_started", "fuel", 0)
	# --- the store house and who carries
	fault("nobody carries", with({"carriers": {"mule": 0, "cart": 0, "porter": 0}, "plan": nobody}), "a", "food", "no_carrier", "fish")
	fault("few carriers", with({"carriers": {"mule": 0, "cart": 0, "porter": 1}, "plan": slow}), "d", "food", "few_carriers", "fish")
	fault("stairs", with({"carriers": {"mule": 0, "cart": 1, "porter": 1}, "no_cart": true, "plan": slow}), "d", "food", "stairs", "fish")
	fault("way cut", with({"plan": func(P): P.links.map(func(l): l.eff = INF)}), "a", "food", "maker_no_way", "fish")
	fault("he forbade it", with({"plan": forbidden}), "a", "food", "barred", "fish")
	fault("store far", with({"@store_house": {"at": Vector2(100, -4)}, "@fish": {"at": Vector2(20, 4)}, "@fish_stall": {"at": Vector2(440, -4)}, "@a": {"at": Vector2(430, 4)}, "@b": {"at": Vector2(420, 4)}}), "a", "food", "store_far", "fish")
	fault("stall barred", with({"book": {"choices": {"stops": {str(Vector2(115, -4)): {}}}}, "choices": stop()}), "a", "food", "stall_barred", "fish")
	fault("store full", with({"plan": filled}), "a", "food", "store_full", "fish")
	fault("not let in", with({"book": {"stores": {str(Vector2(115, -4)): {"never": {"fish": true}}}}, "plan": only_store}), "a", "food", "store_forbids", "fish")
	fault("range", with({"book": {"stores": {str(Vector2(115, -4)): {"range": {"fish": [0, 1]}}}}, "plan": only_store_shut}), "a", "food", "store_range", "fish")
	fault("spoiled", with({"plan": late, "carriers": {"mule": 0, "cart": 0, "porter": 60}}), "a", "food", "spoiled", "fish")
	# --- what a maker works with
	var rich := {"levels": {"d": 3, "c": 3}}
	fault("no wine", with(rich.merged({"+": [svc("osteria", 138)]})), "d", "osteria", "no_maker", "wine")
	var by_ship := func(more: Dictionary) -> Dictionary: return with(rich.merged({"+": [svc("osteria", 138), svc("trade_post", 190)], "book": {"post": {"import": {"wine": 5}, "last": more}}}))   # TRADE1
	fault("ship on its way", by_ship.call({}), "d", "osteria", "just_started", "wine")
	fault("ship brings too little", by_ship.call({"bought": {"wine": 1}}), "d", "osteria", "few_bought", "wine")
	fault("ship, no coin", by_ship.call({"bought": {}, "no_coin": {"wine": 5}}), "d", "osteria", "no_coin", "wine")
	fault("wine stops", with(rich.merged({"+": [svc("osteria", 138), house("wine", 155, "winemaker", 1, {"near": {"vines": 5.0}})], "book": {"limits": {"wine": 0}}})), "d", "osteria", "stop_at", "wine")
	fault("no terrace", with(rich.merged({"+": [svc("osteria", 138), house("wine", 155, "winemaker", 1, {"near": {"vines": INF}})]})), "d", "osteria", "no_terrace", "wine")
	fault("no fibre", with(rich.merged({"+": [svc("clothing_stall", 138), house("ws", 155, "clothing_workshop", 1)]})), "d", "clothing", "no_maker", "fibre")
	fault("kept back", with(rich.merged({"stock": {"fibre": 20}, "+": [svc("clothing_stall", 138), house("ws", 155, "clothing_workshop", 1)], "book": {"reserves": {"fibre": 30}}})), "d", "clothing", "keep_back", "fibre")
	fault("fibre maker empty", with(rich.merged({"+": [svc("clothing_stall", 138), house("ws", 155, "clothing_workshop", 1), house("fib", 165, "fibre_gatherer", 0)]})), "d", "clothing", "no_worker", "fibre")
	var four := {"levels": {"d": 4, "c": 4}}
	fault("no press", with(four.merged({"+": [svc("oil_stall", 138), house("oil", 155, "olive_grower", 1, {"near": {"olives": 5.0}})]})), "d", "oil", "no_press", "oil")
	var bread := {"-fish": 1, "-fish_stall": 1, "+": [svc("bread_stall", 138), svc("mill", 180), house("baker", 155, "baker", 2)]}
	var A := fault("no grain", with(bread.duplicate(true)), "d", "food", "no_import", "grain")
	ok(A.is_empty() or A.chain == ["bread", "flour", "grain"], "the chain: focaccia, flour, grain (%s)" % str(A.get("chain")))
	fault("no mill", with(bread.merged({"+": [svc("bread_stall", 138), house("baker", 155, "baker", 2)]}, true)), "d", "food", "no_maker", "flour")
	fault("grain boat paused", with(bread.merged({"routes": [{"id": 1, "from": 1, "to": 0, "good": "grain", "paused": true, "last": 0}]})), "d", "food", "route_stopped", "grain")
	fault("grain boat empty", with(bread.merged({"routes": [{"id": 1, "from": 1, "to": 0, "good": "grain", "empty": true, "last": 0}]})), "d", "food", "route_empty", "grain")
	fault("no coin", with(bread.merged({"idle": [{"good": "grain", "key": "grain", "reason": "no_coin", "n": 1, "at": Vector2.ZERO, "id": "outpost", "words": ""}]})), "d", "food", "no_coin", "grain")
	var salt := {"levels": {"d": 4, "c": 4}, "+": [svc("salted_fish_stall", 138), svc("salting_house", 180), house("salt", 155, "salt_worker", 2)], "pans": [], "pan_yield": 10, "works_last": {"salting_house": {"n": 1, "made": {}, "used": {}, "idle": 1, "why": "no salt"}}}
	fault("no pans", with(salt.duplicate(true)), "d", "delicacy", "no_pans", "salt")
	fault("winter", with(salt.merged({"pans": [[Vector2(158, 10), 20.0]], "pan_yield": 0}, true)), "d", "delicacy", "winter", "salt")
	fault("no luxuries", with({"levels": {"d": 5}, "+": [svc("luxury_stall", 138)]}), "d", "luxury", "no_import", "luxuries")
	# --- kinds of food
	fault("one food", with({"levels": {"d": 2}}), "d", "food2", "few_foods")
	fault("new here", with({"levels": {"d": 2}}), "d", "food2", "new_here", "", 0)
	fault("uneven", with({"levels": {"d": 2, "c": 2, "b": 2, "a": 2}, "+": [svc("shellfish_stall", 142), house("shell", 152, "shellfish", 1, {"near": {"shellfish": 5.0}})]}), "d", "food2", "uneven_foods")
	fault("own food", with({"levels": {"shell": 2}, "+": [svc("shellfish_stall", 142), house("shell", 152, "shellfish", 2, {"near": {"shellfish": 5.0}})]}), "shell", "food2", "own_food", "shellfish", 9)
	fault("piazza", with({"levels": {"d": 4}}), "d", "piazza", "town_level")


func steep() -> Dictionary:
	var L := lane(0, 400)
	for i in L.ys.size():
		L.ys[i] = clampf((L.pts[i].x - 160.0) * 1.5, 0.0, 60.0)
	return L


func stop() -> Dictionary:
	var B := {}
	Choices.set_stop(B, Choices.name_at("store", Vector2(115, -4)), Choices.name_at("stall", Vector2(128, -4)), true)
	return Choices.of(B)


## Nothing but the store house takes the catch, and only its links bring it on.
func only_store(P: Dictionary) -> void:
	for L in P.landings:
		if L.good == "fish":
			L["others"] = []
			L["far"] = []
			L["near"] = []


func only_store_shut(P: Dictionary) -> void:
	only_store(P)


func nobody(P: Dictionary) -> void:
	for l in P.links:
		l["keep"] = []


## One man for all the ways, and each takes him most of a day.
func slow(P: Dictionary) -> void:
	for l in P.links:
		l.eff = 4000.0


func forbidden(P: Dictionary) -> void:
	for l in P.links:
		l["may"] = {"porter": -1, "mule": -1, "cart": -1}


## Salted fish lies in the store house up to the roof.
func filled(P: Dictionary) -> void:
	only_store(P)
	if LiveFish.held_food(T, "store:4", "salted_fish") == 0:
		LiveFish._put(T, "store:4", [[100, 1, "salted_fish"]])


## There are people enough to carry it, but the way takes so long that it spoils.
func late(P: Dictionary) -> void:
	for l in P.links:
		l.eff = 1590.0


## So long a way that the crates are still on it.
func very_late(P: Dictionary) -> void:
	for l in P.links:
		l.eff = 6000.0


## FOOD1: "To fix it" on the Production screen: the line of before (was) and what the finder makes of it.
func lines() -> void:
	CardKit.ready()
	var ropes := with({"levels": {"d": 3}, "+": [svc("clothing_stall", 138), house("ws", 155, "clothing_workshop", 1)]})
	line("nobody makes wine", with({"levels": {"d": 3}, "+": [svc("osteria", 138)]}), "wine", {"words": "A family is missing here", "why": "no_workers"}, "Add a winemaker family")
	line("fish, no family for the stall", with({"-a": 1, "-b": 1, "-c": 1, "-d": 1, "+": [house("stone", 140, "quarry", 2)]}), "fish", {"words": "Add 1 fisher family", "why": "add"}, "A family is missing here")
	line("the carriers are too few", with({"carriers": {"mule": 0, "cart": 0, "porter": 0}, "plan": func(P): P.carriers.porter = 0}), "fish", {"words": "Add 1 fisher family", "why": "add"}, "More porters or mules")
	line("all kept back", with({"levels": {"d": 3}, "stock": {"fibre": 20}, "+": [svc("clothing_stall", 138), house("ws", 155, "clothing_workshop", 1)], "book": {"reserves": {"fibre": 30}}}), "clothing",
		{"words": "Bring in more fibre", "why": "no_input"}, "Keep back less")
	line("fish enough", with({"levels": {"d": 2}}), "fish", {"words": "Add 1 fisher family", "why": "add"}, "")
	# FIX1: nothing to build or add, but why they went without is said (before: "Short by 6 families" and nothing beside it)
	var ropes_ok := {"levels": {"d": 3}, "stock": {"fibre": 90}, "+": [svc("clothing_stall", 138), house("ws", 155, "clothing_workshop", 2)]}
	why_short("fish, and other food too", healthy(), "fish", 1.0)
	why_short("any food at all", healthy(), "food", 1.0)
	why_short("too few hands make food", with({"@fish": {"families": 1}, "@fish_stall": {}, "+": [house("e", 142, "home", 9), house("f", 143, "home", 9)]}), "food", 9.0)
	why_short("clothing, makers enough", with(ropes_ok), "clothing", 1.0)
	why_short("firewood, all have bought", healthy(), "fuel", 1.0)
	line("no line for this cause", with({"plan": forbidden}), "fish", {"words": "Get it to the stalls", "why": "stalls"}, "Get it to the stalls")
	FixFacts.facts = Callable()
	for w in [["olive grower", "Add an olive grower family"], ["anchovy fisher", "Add an anchovy fisher family"], ["potter", "Add a potter family"]]:
		ok(ProdFacts.one_more(str(CardKit.cfg.production.mend.nobody.words), w[0]) == w[1], w[1])
	# 10 kept back of 800 is not the reason, whatever the maker's own word is; 30 kept of 20 is
	Towns.books = {0: {"stock": {"fibre": 800}, "reserves": {"fibre": 10}}}
	ok(FixFacts.lies_plenty({"town": 0, "input": "fibre"}), "800 lie there and 10 are kept back: not for want of it")
	Towns.books[0].stock.fibre = 20
	Towns.books[0].reserves.fibre = 30
	ok(not FixFacts.lies_plenty({"town": 0, "input": "fibre"}), "20 lie there and 30 are kept back: that is why")
	# and the day's sum itself: one who has not worked today with plenty there is not told of the reserve
	for left in [800, 9]:
		var w := lived(ropes.merged({"stock": {"fibre": left}, "book": {"reserves": {"fibre": 10}}, "live_stock": {"doors": {"ws": {"done": 0}}, "outside": {}, "on_stalls": {}}}, true))["work"] as Dictionary
		var said_: Array = w.why.filter(func(y): return str(y.get("input", "")) == "fibre")
		ok(said_.size() == 1 and str(said_[0].words).contains("reserve") == (left == 9), "%d in store, 10 kept back: %s" % [left, str(said_)])


func line(name: String, town: Dictionary, key: String, was: Dictionary, now: String) -> void:
	var C := lived(town)
	FixFacts.facts = func(_t) -> Dictionary: return C
	var got := FixFacts.better([0], {"key": key, "short": 1.0, "made": 0.0, "stopped": false}, was)
	var words := str(got.get("words", ""))
	ok(words.begins_with(now) if now != "" else words == "", "%s: %s asked, %s said" % [name, now, str(got)])


## FIX1: the screen has no line of what to do, and families go without: it says why, and that it is a reason.
func why_short(name: String, town: Dictionary, key: String, short: float) -> void:
	var C := lived(town)
	FixFacts.facts = func(_t) -> Dictionary: return C
	var R := {"key": key, "short": short, "made": 5.0, "stopped": false}
	var got := FixFacts.reason([0], R)
	print("  %s: %s (%s)" % [name, got.get("words", "-"), got.get("sub", "")])
	ok(str(got.get("words", "")) != "" and bool(got.get("tells", false)), "%s: a reason is said (%s)" % [name, got])


## What needs no fault in the town, and what the finder must not claim.
func answers() -> void:
	for hour in [6.5, 9.0, 12.0, 20.0, 29.0]:
		var H := FirstCause.town(lived(with({"until": hour})))
		ok(int(H.asked) == 0, "a healthy town at %.1f: nothing is wrong (%s)" % [hour, str(H.by)])
	# it has bought it since the card was made
	var C := lived(healthy())
	var fam: Dictionary = C.fams.filter(func(f): return str(f.house) == "a")[0]
	fam.needs.fuel.met = false
	said("served", FirstCause.of(C, fam, "fuel"))
	fam.needs.fuel.met = true
	ok(FirstCause.of(C, fam, "fuel").is_empty() and FirstCause.of(C, fam, "luxury").is_empty(), "a need that is met, or that it does not have: no answer")
	fam.needs.water.merge({"met": false, "by": "full"}, true)
	said("cistern_full", FirstCause.of(C, fam, "water"))
	# it can buy a delicacy, and had fish at the last sunrise
	C = lived(with({"levels": {"a": 4, "b": 4, "c": 4, "d": 4}, "+": [svc("shellfish_stall", 142), house("shell", 152, "shellfish", 1, {"near": {"shellfish": 5.0}})]}))
	var other := {}
	for f in C.fams:
		var A := FirstCause.of(C, f, "delicacy")
		if not A.is_empty():
			other[str(A.cause)] = true
			if A.cause == "ate_other":
				seen["ate_other"] = true
	ok(other.has("ate_other") and other.keys().all(func(c): return c in ["ate_other", "served"]), "a delicacy in reach, another food eaten: %s" % str(other))
	# one maker stands idle with plenty in the store house, a little of it kept back: that is not why
	C = lived(healthy())
	C.book.stock["fibre"] = 800
	C.book["reserves"] = {"fibre": 10}
	var I := FirstCause._input(C, "fibre", 1)
	ok(str(I.cause) == "" and not bool(I.sure), "10 kept back of 800 stop nobody (%s)" % str(I))
	# the mill stands still, and the game does not say why in a way the finder knows
	fault("mill odd", with({"-fish": 1, "-fish_stall": 1, "+": [svc("bread_stall", 138), svc("mill", 180), house("baker", 155, "baker", 2)], "works_last": {"mill": {"n": 1, "made": {}, "used": {}, "idle": 1, "why": "the wind is still"}}}), "d", "food", "works_idle", "flour")
	# not known: the catch is on the road, nothing lies anywhere and nothing has spoiled yet
	C = lived(with({"plan": very_late, "carriers": {"mule": 0, "cart": 0, "porter": 60}}))
	for f in C.fams:
		if str(f.house) == "a":
			var A := FirstCause.of(C, f, "food")
			ok(str(A.cause) == "" and not bool(A.sure) and str(A.known) == "sold_out", "nothing is certain but that there is none left: it says no more (%s)" % str(A))


func said(cause: String, A: Dictionary) -> void:
	ok(str(A.get("cause", "")) == cause and bool(A.get("sure", false)), "%s asked, said %s" % [cause, str(A)])
	seen[str(A.get("cause", ""))] = true
