class_name WhyGo
extends RefCounted
## WHY2 (30 Dec 2026): the first cause (first_cause.gd) on the screen: one plain line, and what a click on it does. Words and clicks: data/why.json. Nothing is worked out here that the finder does not know, and nothing
## runs unless a card, a list or a line is open. A line = {"cause", "words", "go": {} = there is nothing to do, else {"do", "at", "kind", "use", "good", "h"}}.
##   WhyGo.line(field, tid, FirstCause.of(C, fam, need), need)      the line of one answer, {} = the finder is not sure: the words of before stay
##   WhyGo.need(field, tid, need)                                   what holds this need back for the most families of a town
##   WhyGo.go(field, line.go)                                       the click

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/why.json"))


static func line(f, tid: int, A: Dictionary, need: String) -> Dictionary:
	ready()
	var cause := str(A.get("cause", ""))
	if cause == "new":
		return {"cause": cause, "words": str(cfg.food.new), "go": {}}
	if A.is_empty() or not bool(A.sure) or not cfg.causes.has(cause):
		return {}
	var g := str(A.good)
	var G := grows(f, tid, g) if cause in ["no_maker", "no_import", "growing"] else {}      # GROW1
	if cause != "growing" and bool(G.get("more", false)):         # (young vines bear a part: somebody to work there comes first)
		G = {}
	if cause in ["no_maker", "no_import", "growing"] and can_buy(f, tid, g):   # TRADE1
		cause = "buy_it"
	elif not G.is_empty() and (TradePost.of(Towns.book(tid)).import as Dictionary).has(GoodsLive.sum_name(g) if not Routes.stored(g) else g) and f.has_trade_post(tid):
		cause = "few_bought"
	elif not G.is_empty():
		cause = "growing"
	elif cause == "growing":
		return {}
	var W: Dictionary = cfg.causes[cause]
	var maker := maker_of(g)
	var kind := str(W.get("place", ""))
	var stuck := ""
	if A.at is Vector2:                                        # (what stands where it is stuck, by its own name)
		for s in f.services:
			if (s.at as Vector2).distance_to(A.at) < 0.5 and int(s.get("town", 0)) == tid:
				stuck = str(s.kind)
	if kind == "":
		kind = stuck if str(W.get("go", "")) == "at" and stuck != "" else seller(f, need, g)
	if str(W.words).contains("{place}") and kind == "":        # (nothing to name: the words of before say more)
		return {}
	var food := need in ["food", "food2", "food3"]
	var words := str(cfg.food[cause]) if need == "food" and cfg.food.has(cause) and g in ["", "food"] or food and cause == "served" else str(W.get("works", W.words)) if maker != "" and not Trades.cfg.trades.has(maker) else str(W.words)
	if (words.contains("{maker}") or words.contains("{family}")) and maker == "":
		if not cause in ["no_maker", "few_makers"]:
			return {}
		words = str(cfg.materials.none)
	if words.contains("{good}") and g == "":
		return {}
	if cause == "growing":
		words = str(W.more if bool(G.more) else W.one if int(G.left) == 1 else W.words).format({"what": G.what, "n": G.left})
		A = A.merged({"at": G.at}, true)
	words = words.replace("{place}", place_name(kind)).replace("{good}", Records.name_of(g)).replace("{maker}", maker_name(maker)).replace("{family}", family_name(maker))
	return {"cause": cause, "words": HouseFacts.cap(words), "go": _go_of(f, tid, str(W.get("go", "")), A, kind, maker, g)}


## Of all the families of this town that go without this need: the cause that holds back the most, its line, and "n" of them. {} = nobody goes without, or it is not known.
## The first cause, and where the finder is not sure: is it a family that came after this morning, with nothing in its larder yet? At the next sunrise it is given a full one (LiveFish.new_day), if it can get to a stall.
static func cause(C: Dictionary, fam: Dictionary, what: String) -> Dictionary:
	var A := FirstCause.of(C, fam, what)
	return A if A.is_empty() or bool(A.sure) or what != "food" or not new_here(C.T, FirstCause._name(fam)) else {"cause": "new", "sure": true, "good": "", "chain": [], "at": null}


## TRADE1: nobody here can make this good, but the trading ship sells it, and the town has a trade post and has asked for none.
static func can_buy(f, tid: int, g: String) -> bool:
	var sum := GoodsLive.sum_name(g) if not Routes.stored(g) else g
	if not TradePost.brings(TradePost.of(Towns.book(tid)), sum) or not f.has_trade_post(tid) or TradePost.of(Towns.book(tid)).import.has(sum):
		return false
	var maker := maker_of(g)
	return maker == "" or Trades.cfg.trades.has(maker) and (free_home(f, tid, maker) == null or not bool(grows(f, tid, g).get("more", true)))


## GROW1: this good comes from trees or vines that still grow on this town's terraces, and from none that bear all they can: {"what", "left" (sunrises until the first of it, or until there is more), "more" (some
## bears already), "at" (the terrace)}; {} = no.
static func grows(f, tid: int, g: String) -> Dictionary:
	var maker := maker_of(g)
	if maker == "" or not Trades.planted(maker) or not Terraces.some and not FlatFields.any():
		return {}
	var T: Dictionary = Trades.cfg.trades[maker]
	var best := {}
	var isle := Island.which_at(Towns.book(tid).at)
	for w in Terraces.walls:
		if str(w.crop) != str(T.near) or int(w.isle) != isle:
			continue
		if not Terraces.young(w):
			if not Terraces.fields(w).is_empty():
				return {}
			continue
		for r in Terraces._fields(w):
			if float(r.bears) >= 1.0:
				return {}
			var some := float(r.bears) > 0.0
			if best.is_empty() or some and not best.more or some == best.more and int(r.left) < int(best.left):
				best = {"what": Terraces.crop_of(str(w.crop)).what, "left": int(r.left), "more": some, "at": r.at}
	for F in FlatFields.list:                                  # DEMO-TERR3: and the flat fields
		if str(F.crop) != str(T.near) or int(F.isle) != isle:
			continue
		var r := FlatFields.ground_of(F)
		if float(r.bears) >= 1.0:
			return {}
		var some := float(r.bears) > 0.0
		if best.is_empty() or some and not best.more or some == best.more and int(r.left) < int(best.left):
			best = {"what": Terraces.crop_of(str(F.crop)).what, "left": int(r.left), "more": some, "at": r.at}
	return best


static func new_here(T: Dictionary, f: String) -> bool:
	return T.has("larder") and not (T.larder as Dictionary).has(f) and not (T.get("shopped", {}) as Dictionary).has(f)


static func need(f, tid: int, what: String) -> Dictionary:
	var C := WhyFacts.of(f, tid)
	var by := {}
	for fam in C.fams:
		var A := cause(C, fam, what)
		if A.is_empty():
			continue
		var k := "%s|%s|%s" % [A.cause, A.good, A.sure]
		if not by.has(k):
			by[k] = {"n": 0, "A": A}
		by[k].n += 1
	var best := {}
	for k in by:
		if best.is_empty() or int(by[k].n) > int(best.n):
			best = by[k]
	if best.is_empty():
		return {}
	var L := line(f, tid, best.A, what)
	if not L.is_empty():
		L["n"] = int(best.n)
	return L


## A building material the town has too little of (stone for a new home, lime for a bigger house): the click that brings more of it. A family that makes it: its house. Nobody: the work, or the works, to begin with.
static func material(f, tid: int, g: String) -> Dictionary:
	ready()
	var maker := maker_of(g)
	for h in f.plots.houses:
		if maker != "" and str(h.get("use", "home")) == maker and str(h.get("kind", "")) != "annex" and int(h.get("town", 0)) == tid:
			return {"do": "at", "at": h.m}
	for s in f.services:
		if maker != "" and str(s.kind) == maker and int(s.get("town", 0)) == tid:
			return {"do": "at", "at": s.at}
	return _work(f, tid, maker, g)


## What the button for this click says.
static func button(G: Dictionary) -> String:
	ready()
	var B: Dictionary = cfg.buttons
	match str(G.do):
		"place":
			return str(B.place) % place_name(str(G.kind))
		"work":
			return str(B.work) % family_name(str(G.use))
	return str(B.get(str(G.do), B.at))


## A line of the list "Cannot go on" (PlotField.bar_facts), from who stands idle and why (Trades out.why): the click that mends it. Nothing stands that takes what they make: that is in hand; else the camera goes there.
static func entry(f, tid: int, e: Dictionary) -> Dictionary:
	if str(e.get("reason", "")) == "out_of_reach" and not str(e.get("id", "")).begins_with("service "):
		var kinds := HomeFacts.kinds_for("", str(e.get("good", "")))
		if not kinds.is_empty() and not f.services.any(func(s): return int(s.get("town", 0)) == tid and (kinds.has(str(s.kind)) or str(s.kind) == "store_house")):
			var k := seller(f, "", str(e.good))
			if f.service_order().has(k):
				return {"do": "place", "kind": k, "at": e.get("at")}
	return {"do": "at", "at": e.at} if e.get("at") is Vector2 else {}


## The goods of `cost` that this stock does not hold, by their names: "stone and wood".
static func lacking(cost: Dictionary, stock: Dictionary, coin := 0, purse := 0) -> Array:
	var out := []
	if coin > purse:
		out.append("coin")
	for g in cost:
		if int(stock.get(g, 0)) < int(cost[g]):
			out.append(str(g))
	return out


## "1 stone and 2 wood": how much of each is missing.
static func names(goods: Array, cost := {}, stock := {}) -> String:
	return " and ".join(PackedStringArray(goods.map(func(g): return ("%d " % (int(cost[g]) - int(stock.get(g, 0))) if cost.has(g) else "") + Records.name_of(str(g)))))


# ---------------------------------------------------------------- names

## Who makes this good: a work of a family, or a building; "" = nobody can.
static func maker_of(g: String) -> String:
	return FirstCause._trade(g) if FirstCause._trade(g) != "" else ProdFacts.trade_of(g)


static func maker_name(maker: String) -> String:
	return ProdFacts.job_of(maker) if Trades.cfg.trades.has(maker) else maker.replace("_", " ")


## As the Functions menu calls it: "woodcutter", "fishing", "quarry" (family).
static func family_name(trade: String) -> String:
	return HomeFacts.plain(str(Trades.cfg.trades[trade].name)).trim_suffix(" family") if Trades.cfg.trades.has(trade) else trade.replace("_", " ")


static func place_name(kind: String) -> String:
	return HomeFacts.plain(str(Households.cfg.services[kind].name)) if Households.cfg.services.has(kind) else kind.replace("_", " ")


## What serves a need, or sells this good: the kind that stands in the town, else the first that can be built.
static func seller(f, need: String, g: String) -> String:
	var kinds: Array = HomeFacts.kinds_for(need, GoodsLive.sum_name(g) if g != "" and g != "food" else "")
	for s in f.services:
		if kinds.has(str(s.kind)):
			return str(s.kind)
	for k in kinds:
		if f.service_order().has(k):
			return str(k)
	return ""


# ---------------------------------------------------------------- where a click goes

static func _go_of(f, tid: int, what: String, A: Dictionary, kind: String, maker: String, g: String) -> Dictionary:
	match what:
		"at":
			return {"do": "at", "at": A.at} if A.at is Vector2 else {}
		"lane":
			return {"do": "lane", "at": A.at} if A.at is Vector2 else {}
		"place":
			return {"do": "place", "kind": kind, "at": A.at} if f.service_order().has(kind) else {}
		"work":
			return _work(f, tid, maker, g)
		"good":
			return {"do": "good", "good": g}
		"food", "coin":
			return {"do": "good", "good": what}
		"well", "market", "dock", "trade":
			return {"do": what, "tid": tid}
	return {}


## The Functions tool at the free home that does this work best; a works: the Build tool.
static func _work(f, tid: int, maker: String, g: String) -> Dictionary:
	if g == "food":                                            # (any food would do: the first that a free home here can bring in)
		for t in cfg.food_trades:
			if free_home(f, tid, str(t)) != null:
				return {"do": "work", "use": str(t), "tid": tid}
	if maker == "":
		return {"do": "good", "good": g} if g != "food" else {"do": "good", "good": "food"}
	if not Trades.cfg.trades.has(maker):
		return {"do": "place", "kind": maker, "at": null} if f.service_order().has(maker) else {}
	return {"do": "work", "use": maker, "tid": tid}


## A plain home with a family that can take up this work, the best placed first; null = there is none.
static func free_home(f, tid: int, use: String):
	var best = null
	var most := -1
	for h in f.plots.houses:
		if str(h.get("kind", "")) == "annex" or str(h.get("use", "home")) != "home" or int(h.get("town", 0)) != tid or int(Play.homes.get(Play.plot_id(h), 0)) <= 0 or Uses.can(h, use) != "" or not Trades.growing(use, h.get("near", {})).is_empty():      # (GROW1: no work there yet)
			continue
		var n := Trades.supplies(use, h.get("near", {}))
		if n > most:
			most = n
			best = h
	return best


## The click. The camera goes there, and what can mend it is open or in hand.
static func go(f, G: Dictionary) -> void:
	if G.is_empty():
		return
	ready()
	var ui = f.game_ui
	var at = G.get("at")
	match str(G.do):
		"at":
			_jump(f, at)
			_open(f, at)
		"lane":
			_jump(f, at)
			f.close_picker()
			f.set_tool("draw")
		"plots":
			f.close_picker()
			f.set_tool("zone")
			if G.has("zone") and PlotDraw.zones.has(int(G.zone)):   # GOAL1: with its big hammer beside it
				PlotDraw.picked = int(G.zone)
				PlotDraw.version += 1
				var z: PackedVector2Array = PackedVector2Array(PlotDraw.zones[int(G.zone)].poly)
				at = PlotDraw._bb(z).get_center() if not z.is_empty() else null
			_jump(f, at)
		"tool":                                                   # GOAL1
			f.close_picker()
			f.set_tool(str(G.tool))
		"use":                                                    # GOAL1: this very house, with the square of that work marked
			f.close_picker()
			f.set_tool("use")
			_jump(f, at)
			_open(f, at)
			f.note = str(cfg.words.choose) % family_name(str(G.use))
			if ui:
				ui.function_menu.asked = str(G.use)
		"place":
			f.close_picker()
			f.place_kind = str(G.kind)
			f.set_tool("place")
			if ui:                                                # (its own drawer behind it, not the one that was open last)
				for g in ui.build_groups():
					if (g.kinds as Array).has(str(G.kind)):
						ui.build_group = str(g.id)
				ui.cards_open = false
			_jump(f, at)
		"work":
			f.close_picker()
			var h = free_home(f, int(G.tid), str(G.use))
			if h == null:                                          # (no home for it: the brush for that work is in hand, and why is said)
				f.brush_use = str(G.use)
				f.set_tool("paint")
				if ui:
					ui.toast(str(cfg.words.no_house) % family_name(str(G.use)))
				return
			f.set_tool("use")
			_jump(f, h.m)
			_open(f, h.m)
			f.note = str(cfg.words.choose) % family_name(str(G.use))
			if ui:
				ui.function_menu.asked = str(G.use)
		"good":
			if ui:
				ui.production.open(str(G.good))
		"well", "market":
			for s in f.services:
				if Towns.is_well(str(s.kind)) and int(s.get("town", 0)) == int(G.tid):
					f.well_tab = 2 if str(G.do) == "market" else 0
					_jump(f, s.at)
					_open(f, s.at)
					break
		"trade":
			for s in f.services:
				if str(s.kind) == "trade_post" and int(s.get("town", 0)) == int(G.tid) and not s.has("site"):
					_jump(f, s.at)
					_open(f, s.at)
					break
		"dock":
			var d = f._dock_of(int(G.tid))
			if d != null:
				_jump(f, d.at)
				_open(f, d.at)
			else:
				go(f, {"do": "place", "kind": "dock", "at": null})
	if ui:
		ui.update()


static func _jump(f, at) -> void:
	if at is Vector2 and f.jump_to.is_valid():
		f.jump_to.call(at)


## The card of the house or building that stands there, as a click on it opens it.
static func _open(f, at) -> void:
	if not at is Vector2:
		return
	for h in f.plots.houses:
		if str(h.get("kind", "")) != "annex" and (h.m as Vector2).distance_to(at) < 0.5:
			if f.tool != "use":
				f.set_tool("select")
			f.picked = h.m
			f._fill_picker()
			return
	for s in f.services:
		if (s.at as Vector2).distance_to(at) < 0.5:
			f.set_tool("select")
			f.picked = null
			f._fill_service_popup(s)
			return
	var w := Terraces.wall_at(at) if Terraces.some else {}     # GROW1: his terrace
	if not w.is_empty():
		f.set_tool("select")
		f.open_terrace(w)
