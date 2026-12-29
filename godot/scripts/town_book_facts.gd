class_name TownBookFacts
extends RefCounted
## BOOK1 (29 Dec 2026): what the town's book is told: once a week (rent day), after the records of the week are written, how each town stands (TownBook.look has
## the list). It reads what records.gd, play.gd, towns.gd, trade_post.gd and the placed things know already, and changes nothing. No drawing.

static var ms := 0.0                      # how long the last look took, all towns together


## The week is over (field_daily.gd, after records_day).
static func day(f) -> void:
	if not TownBook.on() or not Records.on:
		return
	var t0 := Time.get_ticks_usec()
	_gone()
	var every := _everybody()
	for tid in Towns.ids():
		if bool(Towns.book(tid).placed):
			var ev: Dictionary = TownBook.evening.get(tid, {})
			TownBook.look(tid, of(f, tid, every, ev))
	TownBook.evening = {}
	ms = (Time.get_ticks_usec() - t0) / 1000.0


## A game was loaded that had no book yet: it is begun at once.
static func begin_late(f) -> void:
	if not TownBook.on() or TownBook.late.is_empty():
		return
	_gone()
	var every := _everybody()
	for tid in TownBook.late.keys():
		if not Towns.books.has(tid) or not bool(Towns.book(tid).placed) or not bool(Towns.book(tid).founded):
			TownBook.late.erase(tid)                             # (no town yet: its book begins with its well)
			continue
		var F := of(f, tid, every, {})
		F["week_over"] = false
		TownBook.begin_late(tid, F)


## The last hour of a day of town `tid`: did its fishing boats bring fish, and where did they come ashore? T: LiveFish.towns[tid], before the new day begins.
static func evening(tid: int, T: Dictionary) -> void:
	if not TownBook.on():
		return
	var B: Dictionary = TownBook.books.get(tid, {})
	if not B.is_empty() and B.done.has("first_boat") and B.done.has("pier"):
		return                                                 # (nothing more to know)
	var E := {}
	for L in T.get("plan", {}).get("landings", []):
		if str(L.get("good", "fish")) != "fish" or not bool(L.get("landed", false)) or int(L.n) + (L.get("own", []) as Array).size() <= 0:
			continue
		var park := str(L.get("park", ""))
		if park in ["anchor", "buoy", "beach", "ramp", "berth"]:   # (house, shore: caught with a rod)
			E["out"] = true
			E["beach" if park == "beach" else "other"] = true
	if not E.is_empty():
		TownBook.evening[tid] = E


## Books of towns whose well was taken away.
static func _gone() -> void:
	for tid in TownBook.books.keys():
		if not Towns.books.has(tid) or not bool(Towns.book(tid).placed):
			TownBook.drop(tid)


static func _everybody() -> int:
	var n := 0
	for id in Play.homes:
		n += int(Play.homes[id])
	for t in Play.waiting_by:
		n += int(Play.waiting_by[t])
	return n


static func of(f, tid: int, every: int, ev: Dictionary) -> Dictionary:
	TownBook.ready()
	var b := Towns.book(tid)
	var C := TownBook.cfg
	Households.ready()
	var F := {"day": Records.today, "name": str(b.name), "at": b.at, "homes": {}, "plots": {}, "stands": {}, "spots": {}, "floors": {}, "name_of": HomeFacts.surname,
		"total": every, "arrived": Play.arrived, "from": "", "moved": int(b.get("moved", 0)), "things": [], "made": {}, "want": {}, "purse": int(b.purse), "boat": ev, "ship": {},
		"towns": [], "isle": f.isle_name_at(b.at), "year": _year.bind(f, tid), "goods_known": {}}
	if int(b.get("from", -1)) >= 0 and Towns.books.has(int(b.from)):
		F.from = str(Towns.book(int(b.from)).name)
	var n := 0
	for id in Play.homes:
		if int(Play.home_town.get(id, 0)) == tid:
			F.homes[id] = int(Play.homes[id])
			n += int(Play.homes[id])
	F["families"] = n
	for h in Play.fixed_list():                                # every approved plot, lived in or not
		F.plots[Play.plot_id(h)] = true
	for h in f.plots.houses:
		if h.kind == "annex":
			continue
		var id: String = f.house_id(h)
		F.plots[id] = true
		if F.homes.has(id):
			F.spots[id] = h.m
			F.floors[id] = int(h.floors)
			if f._site_for(id) == null and BuildLive.home(id).is_empty():
				F.stands[id] = true
	for s in f.services:
		if int(s.get("town", 0)) == tid:
			F.things.append({"kind": str(s.kind), "at": s.at, "up": not s.has("site") and not HarbourSite.still_laid(s), "name": str(Households.cfg.services.get(str(s.kind), {}).get("name", ""))})
	for w in Terraces.walls:
		if int(w.town) == tid:
			F.things.append({"kind": "terrace", "at": w.line[w.line.size() / 2], "up": not Terraces.under_way(w), "name": ""})
	for m in preload("res://scripts/own_stairs.gd").made:
		if int(m.get("town", 0)) == tid:
			F.things.append({"kind": "stairs", "at": m.at, "up": true, "name": ""})
	for o in Towns.ids():
		var ob := Towns.book(o)
		if o != tid and int(ob.get("from", -1)) == tid:
			F.towns.append({"id": o, "name": str(ob.name), "isle": f.isle_name_at(ob.at), "at": ob.at, "moved": int(ob.get("moved", 0))})
	var last: Dictionary = (b.get("post", {}) as Dictionary).get("last", {}) if b.get("post") is Dictionary else {}
	if not last.is_empty():
		F.ship = {"bought": _most(last.get("sold", {})), "sold": _most(last.get("bought", {}))}     # (the post's words are the town's: what it sold, the ship bought)
	var list: Array = Records.days.get(tid, [])
	var G: Dictionary = list[-1].goods if not list.is_empty() else {}
	for g in G:
		if g != "coin" and int(G[g].made) > 0:
			F.made[g] = int(G[g].made)
	if TownBook.late.has(tid):
		for e in list:
			for g in e.goods:
				if int(e.goods[g].made) > 0:
					F.goods_known[g] = true
	for g in C.short.goods:
		F.want[g] = _want(f, tid, str(g), G)
	return F


## How much of a good the families wanted this week, how many had it, and how much of it there was: made, brought in and in stock when the week began.
static func _want(f, tid: int, g: String, G: Dictionary) -> Dictionary:
	var W := {"wanted": 0, "got": 0, "supply": 0}
	var told := false
	for k in G:
		if not (Records.is_food(str(k)) if g == "food" else str(k) == g):
			continue
		var e: Dictionary = G[k]
		W.supply += int(e.made) + int(e.in) + int(e.start)
		if e.has("wanted") and not told:
			W.wanted = int(e.wanted)
			W.got = int(e.got)
			told = true
	if not told:
		var t: Dictionary = f.need_tally([tid], g)
		W.wanted = int(t.get("wanted", 0))
		W.got = int(t.get("got", 0))
	return W


static func _most(d: Dictionary) -> String:
	var best := ""
	for g in d:
		if best == "" or int(d[g]) > int(d[best]):
			best = str(g)
	return Records.name_of(best) if best != "" else ""


## Asked when a year ends: the town's boats, and the good of which more was made than in any year before.
static func _year(f, tid: int) -> Dictionary:
	var n := 0
	var fleet: Dictionary = f.boat_book(tid).get("boats", {})
	for k in fleet:
		n += int(fleet[k])
	for id in f.house_fn:                                      # the big boats belong to the fishing houses that had them built
		if int(f.house_town.get(id, -1)) == tid:
			var fb: Dictionary = Trades.fleet_of(str(f.house_fn[id]), f.households.house_level_of(id)).get("boats", {})
			for k in fb:
				if k != "gozzo":
					n += int(fb[k])
	return {"boats": n, "best": best_good(Records.days.get(tid, []), Records.today - 1)}


## The good made more of in the year that ends with week t than in any year before: the one that grew most, as the book calls it; "" if there is none. Only when the
## records go back to the town's first week, and only with a year before.
static func best_good(list: Array, t: int) -> String:
	Records.ready()
	if list.is_empty() or list.size() >= int(Records.cfg.keep_days):
		return ""
	var by := {}                                              # year -> {good: made}
	for e in list:
		var y := int(TownBook.date(int(e.day) - 1).year)
		var Y: Dictionary = by.get_or_add(y, {})
		for g in e.goods:
			if g != "coin" and int(e.goods[g].made) > 0:
				Y[g] = int(Y.get(g, 0)) + int(e.goods[g].made)
	var now := int(TownBook.date(t).year)
	var best := ""
	var most := 1.0
	for g in by.get(now, {}):
		var was := 0
		for y in by:
			if int(y) < now:
				was = maxi(was, int(by[y].get(g, 0)))
		if was > 0 and float(by[now][g]) / was > most:
			most = float(by[now][g]) / was
			best = str(g)
	return str(TownBook.cfg.goods.get(best, Records.name_of(best))) if best != "" else ""
