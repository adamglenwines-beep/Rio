class_name FoundFleet
extends RefCounted
## UI6 (28 Dec 2026): a town founded from the dock card: first the place, then what to take, then the boats, any mix. This is what is done with the plan
## (field.fleet_plan); how a load is shared out over the boats is voyages.gd (share_out), numbers: data/boats.json.
## The plan: {"town": who sends, "site": where the well will stand, "name", "isle", "need": {"stone", "coin"} what the site asks, "take": {good: n}, "settlers",
##  "boats": {kind: n}, "auto": the page picks the boats itself until he touches them, "fishing": {kind: n} taken from the fishing families, "plots": approved plots there give way}
## Nothing leaves the town before "Set sail". f = the PlotField.


## The families of a town that are free to go: no job, and not promised to another new town already.
static func families(f, tid: int) -> int:
	var n: int = f.jobless_homes(tid).size()
	for v in Voyages.list:
		if int(v.from) == tid:
			n -= int(v.settlers)
	return maxi(0, n - due(tid))


## Those who are still to move to the towns this one has founded.
static func due(tid: int) -> int:
	var n := 0
	for t in Towns.ids():
		if int(Towns.book(t).get("from", -1)) == tid:
			n += int(Towns.book(t).get("due", 0))
	return n


## Where a town can be founded from here, by sea: every free spring of a charted island, and the sites that boats supply and that still want something:
## [{"at", "isle": name on the chart, "index", "name", "need": {"stone", "coin"}, "site": town id or -1, "plots": approved plots that would give way}].
static func spots(f, tid: int) -> Array:
	var out := []
	var sites: Dictionary = f.town_sites()
	for t in sites:
		if bool(sites[t].site.get("boat", false)):
			var w: Dictionary = f.site_wants_left(t)
			if not w.is_empty():
				out.append({"at": sites[t].at, "isle": f.isle_name_at(sites[t].at), "name": f.site_name(t), "need": {"stone": int(w.get("stone", 0)), "coin": int(w.get("coin", 0))}, "site": t, "plots": 0})
	for q in f.springs():
		var s := spot(f, tid, q)
		if not s.is_empty():
			out.append(s)
	return out


## One spring, or {} where no town can be begun now.
static func spot(f, tid: int, at: Vector2) -> Dictionary:
	if not f.charted_at(at) or f.services.any(func(s): return (s.at as Vector2).distance_to(at) < 1.0):
		return {}
	if _may(f, tid, at, true) != "":
		return {}
	var why := _may(f, tid, at, false)
	return {"at": at, "isle": f.isle_name_at(at), "name": Towns.name_for(at, f._named_places(), Towns.books.size() + 1), "site": -1, "plots": 0 if why == "" else f.approved_under(f.service_keep(str(Towns.cfg.well), at, float(Households.cfg.services.clear), 0)).size(),
		"need": {"stone": int(Founding.cfg().stone) + int(f.level_cost(at)), "coin": int(Founding.cfg().coin)}}


## The game's own rule for a well there, asked for a founding by sea (nothing is changed).
static func _may(f, tid: int, at: Vector2, plots: bool) -> String:
	f.sea_from = tid
	var why: String = f.place_service(str(Towns.cfg.well), at, plots, true)
	f.sea_from = -1
	return why


## The place is chosen: what it needs is filled in; what he had put aboard besides stays.
static func choose(f, tid: int, s: Dictionary) -> void:
	Voyages.ready()
	var P: Dictionary = f.fleet_plan
	var D: Dictionary = Voyages.cfg.default
	if P.is_empty() or int(P.town) != tid:
		var fams := 0 if int(s.site) >= 0 else mini(int(D.settlers), families(f, tid))
		P = {"town": tid, "need": {"stone": 0, "coin": 0}, "take": {"stone": 0, "coin": 0, "food": int(D.food) if fams > 0 else 0, "wood": 0}, "settlers": fams, "boats": {}, "auto": true, "fishing": {}}
	for g in ["stone", "coin"]:
		P.take[g] = maxi(0, int(P.take[g]) - int(P.need[g])) + int(s.need[g])
	P["need"] = (s.need as Dictionary).duplicate()
	P["site"] = s.at
	P["name"] = s.name
	P["isle"] = s.isle
	P["plots"] = int(s.plots)
	f.fleet_plan = P


## The site of the plan as it is now: the well that stands there, or null.
static func well_at(f, at: Vector2):
	for s in f.services:
		if Towns.is_well(str(s.kind)) and (s.at as Vector2).distance_to(at) < 0.5:
			return s
	return null


## The boats this town can send at this moment: {kind: n}. Those that do nothing, and of the fishing families' as many as he took (extra), when they are at home.
static func usable(f, tid: int, extra := {}, fish_home := {}) -> Dictionary:
	Voyages.ready()
	if not Boatyard.on:                                        # (Test tools: boats free for all)
		return Voyages.cfg.boats.keys().reduce(func(d, k): d[k] = int(Voyages.cfg.fleet.most); return d, {})
	var own: Dictionary = f.boat_book(tid).get("boats", {})
	var used: Dictionary = f.boats_used(tid)
	var out := {}
	for k in Voyages.cfg.boats:
		out[k] = maxi(0, int(own.get(k, 0)) - int(used.get(k, 0))) + mini(int(extra.get(k, 0)), int(fish_home.get(k, 0)))
	return out


## Why this cannot be sent, in the rules' own words, or "". (Whether it fits is the caller's: send() takes what fits and says what is left.)
static func cannot(f, tid: int, take: Dictionary, settlers: int, boats: Dictionary) -> String:
	Voyages.ready()
	var b := Towns.book(tid)
	if f._dock_of(tid) == null:
		return "%s has no dock." % str(b.name)
	if Voyages.in_order(boats).is_empty():
		return "No boat is chosen."
	if settlers <= 0 and take.values().all(func(n): return int(n) <= 0):
		return "There is nothing aboard."
	if Boatyard.on:                                            # (not those of a route, a camp or away; the fishing families may lose theirs, as when one is sent exploring)
		var held: Dictionary = f.boats_held(tid)
		for k in boats:
			if int(boats[k]) > int(f.boat_book(tid).boats.get(k, 0)) - int(held.get(k, 0)):
				return "The town has not so many boats free (%s)." % str(Voyages.cfg.boats[k].name)
	if settlers > families(f, tid):
		return "Only %d families of %s are free to go." % [families(f, tid), str(b.name)]
	for g in ["stone", "wood"]:
		if int(take.get(g, 0)) > int(b.stock.get(g, 0)):
			return "%s has only %d %s." % [str(b.name), int(b.stock.get(g, 0)), g]
	if Voyages.coin_needed(take) > int(b.purse):
		return "That takes %d coin (the coin carried, and the food bought); %s has %d." % [Voyages.coin_needed(take), str(b.name), int(b.purse)]
	return ""


## The fleet sets sail: the well's site is begun where it stands free, the load is shared out over the boats (stone and coin first), each is loaded at the quay, and when all are ready they leave one
## after another. What found no room stays in the town. Returns {"why", "left": {good: n, "settlers": n}, "voyages": [...]}.
static func send(f, tid: int, at: Vector2, take: Dictionary, settlers: int, boats: Dictionary, plots := false) -> Dictionary:
	var out := {"why": cannot(f, tid, take, settlers, boats), "left": {}, "voyages": []}
	if out.why != "":
		return out
	var S := Voyages.share_out(boats, take, settlers)
	out.left = S.left
	var well = well_at(f, at)
	if well == null:
		f.sea_from = tid
		out.why = f.place_service(str(Towns.cfg.well), at, plots)
		f.sea_from = -1
		if out.why != "":
			return out
		well = well_at(f, at)
	var fb := Towns.book(tid)
	var idle := {}                                             # where each of them lies before the first one goes
	for e in f.moored_boats():
		if int(e.town) == tid:
			idle[str(e.kind)] = int(idle.get(str(e.kind), 0)) + 1
	var parts: Array = (S.parts as Array).filter(func(p): return int(p.settlers) > 0 or p.cargo.values().any(func(n): return int(n) > 0))   # (a boat with nothing aboard stays at home)
	var lies := parts.map(func(p):
		idle[p.boat] = int(idle.get(p.boat, 0)) - 1
		return {} if int(idle[p.boat]) < 0 else {"n": idle[p.boat], "spot": f._lay_at(tid, "idle:%d:%s:%d" % [tid, p.boat, idle[p.boat]])})
	var secs := 0.0
	for i in parts.size():
		var p: Dictionary = parts[i]
		var from: Vector2 = f.cast_off_at(tid, well.at)
		var to: Vector2 = f.landing_for(well.at, from)
		var r := Voyages.sail(tid, fb, p.boat, p.cargo, int(p.settlers), int(p.settlers), from, to, well.at, f._open_way(from, to))
		if str(r.why) != "":                                     # (it was all asked before: this would be a fault)
			push_error("UI6: a boat of the fleet stays behind: " + str(r.why))
			continue
		var v: Dictionary = r.voyage
		if not lies[i].is_empty():                              # out of the place it lies in, which stays its own until it casts off; and it keeps its colours
			v["looks"] = ["idle:%d" % tid, int(lies[i].n)]
			f._from_mooring(v, lies[i].spot)
			if v.has("berth") and str(v.berth.key) != "":
				f.moorings().rename(str(v.berth.key), "found:%d" % int(v.id))
				v.berth.key = "found:%d" % int(v.id)
		Boatyard.sail_away(f.boat_book(tid), p.boat)            # S3: the boat leaves for good
		out.voyages.append(v)
		secs = maxf(secs, float(v.secs))
		if parts.size() > 1:
			v["fleet"] = int(out.voyages[0].id)
	for i in out.voyages.size():                               # they sail as a group: as long as the slowest, one after another
		out.voyages[i].secs = secs
		out.voyages[i].gone = -float(Voyages.cfg.fleet.gap) * i
	if BoatsLive.on(tid):
		BoatsLive.order(f, tid, out.voyages)                     # O11 step 7: their stone and timber are brought to the quay first
	if out.voyages.any(func(v): return v.has("loading")):
		f.note = "%s loading at %s. %s when all of it is on the quay." % ["%d boats are" % out.voyages.size() if out.voyages.size() > 1 else Voyages.words(str(out.voyages[0].boat), out.voyages[0].cargo, int(out.voyages[0].settlers)) + " is", str(fb.name), "They sail" if out.voyages.size() > 1 else "It sails"]
		if f.game_ui:
			f.game_ui.toast(f.note)
	elif not out.voyages.is_empty():
		f.founding_sails(out.voyages[0])
	return out


## Still at the quay: he thinks better of it. The boat, its coin (also what the food cost) and its families are the town's again at once; its crates are landed goods of the quay and are carried back.
static func call_off(f, v: Dictionary) -> String:
	if not Voyages.waits(v) and float(v.gone) >= 0.0:
		return "It has sailed."
	var tid := int(v.from)
	var fb := Towns.book(tid)
	var loading: Dictionary = v.get("loading", {})
	Voyages.list.erase(v)
	var coin := Voyages.coin_needed(v.cargo)
	fb.purse = int(fb.purse) + coin
	Records.note(tid, "coin", "back", coin)
	Boatyard.add(f.boat_book(tid), str(v.boat))
	var stone: Dictionary = v.get("stone_from", {})
	if not loading.is_empty():
		BoatsLive.given_up(f, tid, stone)
	else:
		for g in ["stone", "wood"]:
			var n := int(v.cargo.get(g, 0))
			if n > 0 and BoatsLive.on(tid):
				BoatsLive.land(f, tid, g, n, "back", stone if g == "stone" else {})
			elif n > 0:
				Stock.put(fb, g, n, "boat_back")
				Records.note(tid, g, "back", n)
				if g == "stone":
					Origins.gain_parts(fb, stone)
	return ""


## About how long a boat of each kind is under way to that place: {"way": its course, "metres"}. (Looked for once, when the place is chosen.)
static func way(f, tid: int, at: Vector2) -> Dictionary:
	var from: Vector2 = f.cast_off_at(tid, at)
	var to: Vector2 = f.landing_for(at, from)
	var c: PackedVector2Array = f._open_way(from, to)
	if c.size() < 2:
		c = PackedVector2Array([from, to])
	return {"way": c, "metres": SeaLanes.length(c)}
