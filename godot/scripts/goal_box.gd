class_name GoalBox
extends RefCounted
## GOAL1 (30 Dec 2026): what the box at the top left says under the goal. Four first-time players out of four were sent to the wrong tool by it, and then told of lemons while their people had no food and no homes could
## be built. So: the steps of a new town, one at a time, each let go of as soon as it is done; then what the town lacks now, first what can be mended at once; the hill only when nothing basic is missing.
## Nothing is worked out here: what is missing and why comes from the finder of the first cause (WhyGo.need) and from PlotField.bar_facts "homes" (WHY2). It changes nothing. Words and sizes: data/goal_box.json.
##   GoalBox.rows(field, homes)  -> [{"id", "words", "pic", "go" (WhyGo.go; {} = nothing to click), "need": {good: [there are, it takes]}, "hand": its tool is in hand, "tip"}], the first one first
##   GoalBox.level(facts)        -> GOAL2: when every goal is reached: the town's next level and what it still wants, from the numbers of the town's own panel (bar_facts "level"); {} = there is nothing to say
##   GoalBox.price(field)        -> what the homes drawn, or approved and waiting, will take: {"homes", "free", "wait", "need": {good: [there are, they take]}, "left": free homes still to come after these}

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/goal_box.json"))


## asked: what the finder said of each need, and when (GoalRows keeps it; without it everything is asked anew). In a town of hundreds one such question takes some milliseconds: so one at a time, and not again at once.
## level: bar_facts "level" of this town (GOAL2).
static func rows(f, homes := {}, asked := {}, level := {}) -> Array:
	ready()
	WhyGo.ready()
	var first := steps(f)
	if not first.is_empty() and bool(first[0].get("alone", false)):
		return first.slice(0, int(cfg.rows))
	var out := first + lacks(f, homes, asked, level)
	if out.is_empty() and not at_top():                        # (GOAL2: a town at its highest level hears only of what holds its families up)
		out.append(_after(f))
	return out.slice(0, int(cfg.rows))


# ---------------------------------------------------------------- after the last goal: the town's next level (GOAL2)

static func goals_done() -> bool:
	return Coin.goal >= Coin.goals_of().size()


static func at_top() -> bool:
	return goals_done() and int(Towns.book().get("level", 1)) >= (Towns.cfg.town_levels.levels as Array).size()


## {"level", "of", "name": of the next one ("" = this is the highest), "items": [{"id", "pic", "have", "want", "unit", "sign": in the corner of the picture, "corner": a small picture there}], "tip"}.
static func level(facts: Dictionary) -> Dictionary:
	ready()
	if not goals_done() or facts.is_empty():
		return {}
	var W: Dictionary = cfg.level
	var out := {"level": int(facts.level), "of": int(facts.of), "name": str(facts.next), "items": [], "tip": "\n".join(PackedStringArray(facts.missing))}
	if out.name == "":
		return out if int(Towns.book().get("top_day", Records.today)) == Records.today else {}
	for w in facts.wants:
		var id := str(w.id)
		var P: Dictionary = W.pics.get(id, {})
		var one := {"id": id, "pic": str(w.get("kind", P.get("pic", ""))), "have": int(w.have), "want": int(w.want), "unit": str(P.get("unit", "")), "sign": str(P.get("sign", "")), "corner": "", "tint": str(P.get("tint", ""))}
		if id != "piazza" or one.have < one.want:
			out.items.append(one)
		if w.has("front"):                                       # (how much of its edge has houses: a small house in the corner)
			var F: Dictionary = W.pics.front
			out.items.append({"id": "front", "pic": str(F.pic), "have": int(w.front[0]), "want": int(w.front[1]), "unit": str(F.unit), "sign": "", "corner": str(F.corner), "tint": ""})
	return out


# ---------------------------------------------------------------- the steps of a new town

static func steps(f) -> Array:
	var tid: int = Towns.active
	if Towns.on and Towns.wells(f.services).is_empty():
		return [_step("well", {"do": "place", "kind": "fountain", "at": null}, f.tool == "place" and Towns.is_well(str(f.place_kind)))]
	if f.plots.paths.is_empty():
		return [_step("road", {"do": "lane", "at": null}, f.tool == "draw")]
	var has := Play.families(tid) + int(Play.waiting_by.get(tid, 0))
	var room := int(Play.room_by.get(tid, 0))
	var out := []
	if not PlotDraw.on():                                      # (Test tools: plots are suggested, and approved with the brush)
		return [_step("brush", {"do": "tool", "tool": "approve"}, f.tool == "approve")] if has + room == 0 else []
	var planned := _planned(-1)
	if f.tool == "zone" and has + room > 0 and PlotDraw.drawing.size() >= int(PlotDraw.cfg.min_points):   # (a later shape is under the hand: the tick comes next there too)
		out.append(_step("corner" if PlotDraw.one else "tick", {}, true))
	elif planned > 0 and int(_reached(f).all) > 0:
		out.append(_step("hammer", {"do": "plots", "zone": _zone(f)}, false))
	elif planned > 0:
		out.append(_step("off", {"do": "lane", "at": _reached(f).off}, f.tool == "draw"))
	elif has + room == 0 and PlotDraw.drawing.is_empty() and old_plots(f):
		out.append(_step("old", {"do": "tool", "tool": "approve"}, f.tool == "approve"))
	elif has + room == 0:
		if PlotDraw.drawing.size() >= int(PlotDraw.cfg.min_points):
			out.append(_step("corner" if PlotDraw.one else "tick", {}, f.tool == "zone"))
		else:
			out.append(_step("plots", {"do": "plots"}, f.tool == "zone"))
	if not out.is_empty() and has + room == 0:
		out[0]["alone"] = true
	var w := _woods(f, tid, has, room)
	if not w.is_empty():
		out.append(w)
	var goals: Array = Coin.goals_of()                         # the first goal is about homes: is there room for all of them?
	if has > 0 and Coin.goal < goals.size() and planned == 0 and room > 0 and not out.any(func(r): return r.id in ["tick", "corner"]):
		var g: Dictionary = goals[Coin.goal]
		if int(g.get("families", 0)) > has + room and not g.has("needs") and not g.has("prosperous_share"):
			var s := _step("more", {"do": "plots"}, f.tool == "zone")
			s.words = str(s.words) % (int(g.families) - has - room)
			out.append(s)
	if has == 0 and room > 0 and out.is_empty():
		out.append(_step("come", {}, false))
	return out


static func _step(id: String, go: Dictionary, hand: bool) -> Dictionary:
	var S: Dictionary = cfg.steps[id]
	return {"id": id, "words": str(S.hand) if hand and S.has("hand") else str(S.words), "pic": str(S.pic), "go": go, "need": {}, "hand": hand, "tip": ""}


## With Draw plots on: planned plots that no drawn shape holds (an old save). No hammer stands on them: the key O approves them.
static func old_plots(f) -> bool:
	return f != null and PlotDraw.on() and f._usable.any(func(h): return f.edit_can_pick(h) and not h.has("cottage"))


## Homes drawn and not approved yet (of one shape, or all).
static func _planned(zid: int) -> int:
	var n := 0
	for z in PlotDraw.zones:
		if zid < 0 or int(z) == zid:
			n += (PlotDraw.zones[z].houses as Dictionary).size()
	return n


## The planned homes the hammer can approve: {shape: how many a lane or a piazza reaches}, and where the first of the others stands ("off"). The hammer skips a home that nobody can walk to: without this the box said
## "the red hammer" for ever. Looked at anew when a shape or a lane has changed, and once a second.
static var _seen := {}


static func forget() -> void:                               # (a new game)
	_seen = {}


static func _reached(f) -> Dictionary:
	var out := {"n": {}, "all": 0, "off": null}
	if f == null:                                              # (the rule tests: no lanes there)
		for z in PlotDraw.zones:
			out.n[z] = _planned(int(z))
			out.all += int(out.n[z])
		return out
	var key := [PlotDraw.version, f.plots.paths.size(), f.plots.fronts.size(), Time.get_ticks_msec() / 1000]
	if _seen.get("key") == key:
		return _seen.out
	for z in PlotDraw.zones:
		var n := 0
		for h in (PlotDraw.zones[z].houses as Dictionary).values():
			if f.zd_reached(h):
				n += 1
			elif out.off == null:
				out.off = h.c
		out.n[z] = n
		out.all += n
	_seen = {"key": key, "out": out}
	return out


## The shape whose big hammer is to be shown: the one picked now, else the newest with homes it can approve.
static func _zone(f) -> int:
	var n: Dictionary = _reached(f).n
	if int(n.get(PlotDraw.picked, 0)) > 0:
		return PlotDraw.picked
	var best := -1
	for z in n:
		if int(n[z]) > 0:
			best = maxi(best, int(z))
	return best


## A town's first homes are free, the later ones take wood, and wood comes only from a home near the woods. When all of them stand too far away nobody in this town can ever cut any (tests/qa/no_wood.gd): so it is said
## while more homes can still come without it: the free ones, and those the first store pays for (START1).
static func _woods(f, tid: int, has: int, room: int) -> Dictionary:
	var free := int(Play.cfg.home_cost.free_families)
	var more := without_wood(tid, has)
	if f.land != "island" or has >= free + Founding.store_homes(tid) or more <= 0 or has + room + _planned(-1) == 0 or Island.resources("woods").is_empty():
		return {}
	for h in f._usable:
		if str(h.get("kind", "")) != "annex" and (Play.is_approved(h) or h.has("zone")) and _cuts(h.m):
			return {}
	for z in PlotDraw.zones:
		for pid in PlotDraw.zones[z].houses:
			if _cuts(PlotDraw.zones[z].houses[pid].m):
				return {}
	var s := _step("woods", _to_woods(f, tid), false)
	s.tip = str(cfg.tips.woods) % [int(Trades.cfg.trades.woodcutter.near_within), more]
	return s


## START1: how many more homes can come to this town before anybody has cut wood: the free ones left, and what lies in store pays for.
static func without_wood(tid: int, has: int) -> int:
	var free := int(Play.cfg.home_cost.free_families)
	var each := int(Towns.trim(Play.home_cost(free), tid).get("wood", 0))
	return maxi(0, free - has) + (int(Towns.book(tid).stock.get("wood", 0)) / each if each > 0 else 0)


static func _cuts(at: Vector2) -> bool:
	return float(PlotField.near_dists(at).get("woods", INF)) <= float(Trades.cfg.trades.woodcutter.near_within)


## Where a home could cut wood: the nearest stretch of lane to the well that is near enough (the Plots tool), else the edge of the nearest woods (the Roads tool).
static func _to_woods(f, tid: int) -> Dictionary:
	var well: Vector2 = Towns.book(tid).get("at", Vector2.ZERO) if Towns.on else Vector2.ZERO
	var near := float(Trades.cfg.trades.woodcutter.near_within) * float(cfg.near_woods)
	var best := INF
	var at = null
	for p in f.plots.paths:
		for q in p.pts:
			if (q as Vector2).distance_to(well) < best and float(PlotField.near_dists(q).get("woods", INF)) <= near:
				best = (q as Vector2).distance_to(well)
				at = q
	if at != null:
		return {"do": "plots", "at": at}
	for r in Island.resources("woods"):
		var d := maxf(0.0, (r.at as Vector2).distance_to(well) - float(r.radius))
		if d < best:
			best = d
			at = well.move_toward(r.at, maxf(0.0, d - near))
	return {"do": "lane", "at": at}


# ---------------------------------------------------------------- what the town lacks now

static func lacks(f, homes: Dictionary, asked := {}, level := {}) -> Array:
	var tid: int = Towns.active
	if Play.families(tid) <= 0:
		return []
	var purse := int(Towns.book(tid).purse)
	var out := []
	for id in cfg.lacks:
		var r := {}
		match str(id):
			"homes":
				r = _homes(f, tid, homes)
			"plots":
				r = _plots(tid, level, f)
			_:
				r = _need(f, tid, str(id), asked)
		if r.is_empty():
			continue
		r["rank"] = out.size() + (0 if not (r.go as Dictionary).is_empty() and not bool(r.get("waits", false)) and not _poor(r.need, purse) else 100)
		out.append(r)
	out.sort_custom(func(a, b): return int(a.rank) < int(b.rank))
	return out


static func _poor(need: Dictionary, purse: int) -> bool:
	return need.has("coin") and int(need.coin[1]) > purse


static func _homes(f, tid: int, homes: Dictionary) -> Dictionary:
	if (homes.get("need", {}) as Dictionary).is_empty():
		return {}
	var out := {"id": "homes", "words": str(WhyGo.cfg.sign.waits if bool(homes.waits) else WhyGo.cfg.sign.none), "pic": "home", "go": homes.get("go", {}), "need": homes.need, "hand": false, "tip": str(homes.words), "waits": bool(homes.waits)}
	if (homes.need as Dictionary).has("wood") and str(out.go.get("use", "")) == "woodcutter" and WhyGo.free_home(f, tid, "woodcutter") == null:
		for h in f.plots.houses:                                  # (nobody free for it: a home with another work that could do it)
			if str(h.get("kind", "")) != "annex" and int(h.get("town", 0)) == tid and int(Play.homes.get(Play.plot_id(h), 0)) > 0 and Uses.can(h, "woodcutter") == "":
				out.go = {"do": "use", "use": "woodcutter", "at": h.m}
				return out
		out = _step("no_woods", {"do": "place", "kind": "fountain", "at": null}, f.tool == "place" and Towns.is_well(str(f.place_kind)))   # nobody can: only another town has wood
		out.tip = str(cfg.tips.no_woods) % int(Trades.cfg.trades.woodcutter.near_within)
		var takes := int(Founding.needs().wood)
		if int(Towns.book(tid).stock.get("wood", 0)) < takes:       # START1: a second town takes wood too, so here only the trading ship is left
			var post: bool = f.services.any(func(s): return str(s.kind) == "trade_post" and int(s.get("town", 0)) == tid)
			var kind := "trade_post" if f._dock_of(tid) != null else "dock"
			out = _step("buy_wood", {} if post else {"do": "place", "kind": kind, "at": null}, not post and f.tool == "place" and str(f.place_kind) == kind)
			out.tip = str(cfg.tips.buy_wood) % [int(Trades.cfg.trades.woodcutter.near_within), takes]
	return out


static func _plots(tid: int, level := {}, f = null) -> Dictionary:
	if int(Play.room_by.get(tid, 0)) > 0 or not PlotDraw.on() or _planned(-1) > 0:
		return {}
	var n := int(Play.waiting_by.get(tid, 0))
	var s := _step("waiting" if n > 0 else "full", {"do": "plots"}, false)
	if n > 0:
		s.words = str(s.words) % n
	elif goals_done() and not (level.get("wants", []) as Array).any(func(w): return str(w.id) == "families"):   # (every goal reached: how big the town gets is his own affair, unless its next level asks for more families)
		return {}
	if old_plots(f):
		return _step("old", {"do": "tool", "tool": "approve"}, f.tool == "approve")
	return s


## What holds back this need for the most families, said and clicked as everywhere else (WHY2).
static func _need(f, tid: int, need: String, asked := {}) -> Dictionary:
	var n: Array = f.game_ui._need_count(need)
	if need == "food":                                         # (what lies in their larders is eaten at the next sunrise)
		n[0] += int(f.food_at_home(tid)[0])
	if int(n[1]) <= 0 or int(n[0]) >= int(n[1]):
		return {}
	var L := _why(f, tid, need, n, asked)
	var many := [need, n[0], n[1]]
	for k in GameUI.cfg.need_groups.get(need, [need]):           # (of a number that stands for several needs: the first of them that somebody goes without)
		var one: Array = f.shown().get("needs", {}).get(k, [0, 0])
		var have := int(one[0]) + (int(f.food_at_home(tid)[0]) if str(k) == "food" else 0)
		if have < int(one[1]):
			many = [str(k), have, int(one[1])]
			break
	var out := {"id": need, "words": str(cfg.short) % [HomeFacts.need_name(many[0]), many[1], many[2]], "pic": str(cfg.needs[need]), "go": {}, "need": {}, "hand": false, "tip": "", "waits": true}
	if L.is_empty():                                           # (the finder is not sure: only how many)
		return out
	out.words = str(L.words)
	out.go = L.go
	out.waits = (L.go as Dictionary).is_empty()
	if str(L.go.get("do", "")) == "place":                     # what it costs, while it cannot be paid
		var k := str(L.go.kind)
		out.hand = f.tool == "place" and str(f.place_kind) == k
		if Coin.cost(k) > int(Towns.book(tid).purse):
			out.need["coin"] = [int(Towns.book(tid).purse), Coin.cost(k)]
		if Coin.cost_stone(k) > int(Towns.book(tid).stock.get("stone", 0)):
			out.need["stone"] = [int(Towns.book(tid).stock.get("stone", 0)), Coin.cost_stone(k)]
	return out


static func _why(f, tid: int, need: String, n: Array, asked: Dictionary) -> Dictionary:
	var key := "%d|%s" % [tid, need]
	var was: Dictionary = asked.get(key, {})
	var now := Time.get_ticks_msec()
	var fams := Play.families(tid)
	var as_ := [n, f.services.size()]
	if not was.is_empty():
		var old := now - int(was.ms)
		var wait := 1000.0 * (float(cfg.again_s) + float(cfg.again_each_s) * fams)
		if not f._steps.is_empty() and old < 1000.0 * float(cfg.settle_s):       # (something has just been put down and the lanes are not worked out anew: for a moment "No lane to the fish stall" would stand here)
			return was.L
		if old < wait and (was["as"] == as_ or fams > int(cfg.small)) or fams > int(cfg.small) and now - int(asked.get("last", -9999)) < 400:
			return was.L
	var L := {}
	for k in GameUI.cfg.need_groups.get(need, [need]):
		if L.is_empty():
			L = WhyGo.need(f, tid, str(k))
	asked[key] = {"L": L, "ms": now, "as": as_}
	asked["last"] = now
	return L


## Nothing is missing: the hill, with the words the terraces have for it.
static func _after(f) -> Dictionary:
	var G: Dictionary = f.terraces_growing()                   # GROW1: all that is planted has yet to bear: the next step is only time
	if not G.is_empty():
		var g := _step("growing", {"do": "at", "at": G.at}, false)
		g.words = str(g.words).format({"what": HouseFacts.cap(str(G.what)), "n": G.n})
		g.pic = str(G.icon)
		g.tip = str(Terraces.cfg.say.next_growing).format(G)
		return g
	var t: String = f.terraces_next()
	if t == "":
		var w := _step("well_off", {}, false)
		w.tip = f.plots_line()
		return w
	var s := _step("terrace", {"do": "tool", "tool": "terrace"}, f.tool == "terrace")
	s.tip = t
	return s


# ---------------------------------------------------------------- the price of the homes

## What homes will take, in the order they come: the town's first few are free, the others take goods from the stock. Of those drawn and not approved yet; are there none, of the approved ones that wait; waits none,
## of the next one. approved: only of the approved ones. {} = no towns.
static func price(f, approved := false) -> Dictionary:
	ready()
	if not Towns.on:
		return {}
	var tid: int = Towns.active
	var has := Play.families(tid) + int(Play.waiting_by.get(tid, 0))
	var room := int(Play.room_by.get(tid, 0))
	var drawn := 0 if approved else int(_reached(f).all)
	var there: Dictionary = (Towns.book(tid).stock as Dictionary).duplicate()   # (a copy: nothing is taken here)
	var out := _price_of(tid, has, room, there)
	if drawn > 0 or out.wait == 0 and not approved:            # (every approved one is paid or free: so of those drawn now, or of the next one; what the approved ones take is gone from the stock)
		for g in out.need:
			there[g] = maxi(0, int(there.get(g, 0)) - int(out.need[g][1]))
		out = _price_of(tid, has + room, drawn, there)
	out["left"] = maxi(0, int(Play.cfg.home_cost.free_families) - has - room - drawn)
	return out


## n homes, beginning with the town's home number `from`; of none: what the next one takes.
static func _price_of(tid: int, from: int, n: int, there: Dictionary) -> Dictionary:
	var out := {"homes": n, "free": 0, "wait": 0, "need": {}}
	for i in maxi(n, 1):
		var cost: Dictionary = Towns.trim(Play.home_cost(from + i), tid)
		if cost.is_empty():
			out.free += 1
			continue
		var short := false
		for g in cost:
			if not out.need.has(g):
				out.need[g] = [int(there.get(g, 0)), 0]
			out.need[g][1] += int(cost[g])
			short = short or int(out.need[g][1]) > int(out.need[g][0])
		out.wait += 1 if short else 0
	return out
