class_name OneDay
extends RefCounted
## DAY1 (29 Dec 2026): one person's day: who somebody on the lanes is, what they are doing at this moment, and their day so far. Rules only: no nodes, and nothing here is asked by any other rule. It only reads;
## following somebody changes nothing. Words: data/one_day.json. The camera, the line on the screen and the click: one_day_view.gd.
##
## What is said is what the game knows, and no more. It knows two sorts of people on foot:
##   by name     the carriers of the live rules (LiveFish, Angling): "p1:<house>" a grown-up, "c2:<house>" a child, "p2:<house>/<floor>" who does the shopping, "s1:<house>" of the stall's family, "p1:<house>#rod",
##               "porter:3", "dock:0", "mason:..". The same name = the same person, all day and every day. Only in a house with a boat two people go by one name: the one of the boat, and somebody else while it is out.
##   by the walk the trips of the day (Movers.day): water, the seller, the picker. Such a walk is a house's, not a person's. The drawing makes somebody of it from the home and the hour (MoversView: "the same every day"),
##               so tomorrow's same walk is the same person, but the second walk for water today is somebody else.

static var cfg := {}
static var log_ := {}                  # town -> {"day", "of": {name: [[the hour of leaving home, the load itself], ..]}}: what everybody who has a name has done today. Never saved, read only here.


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/one_day.json"))


## A new game, or another one loaded: nobody has done anything yet.
static func forget() -> void:
	log_ = {}


## Somebody with a name sets off (LiveFish). The load itself is kept: what became of it (what the shopper got, where it had to go instead) can be read in it later. Not for the days worked out ahead.
static func note(T: Dictionary, ld: Dictionary) -> void:
	if LiveFish._said != null or str(ld.who) in ["mule", "cart"]:
		return
	for tid in LiveFish.towns:
		if is_same(LiveFish.towns[tid], T):
			(_of(tid, str(ld.carrier)) as Array).append([float(ld.left), ld])
			return


static func _of(tid: int, id: String) -> Array:
	var day := int(LiveFish.towns[tid].day)
	var L: Dictionary = log_.get(tid, {})
	if L.is_empty() or int(L.day) != day:
		L = {"day": day, "of": {}}
		log_[tid] = L
	return L.of.get_or_add(id, [])


## Somebody followed who was under way before anything was written down (before this morning, or before the game was loaded).
static func note_late(P: Dictionary, ld: Dictionary) -> void:
	if not ld.has("items") or not ld.has("n"):                 # (a way back)
		return
	var all := _of(P.tid, P.id)
	if not all.any(func(e): return is_same(e[1], ld) or e[1].get("id", -1) == ld.get("id", -2)):
		all.append([float(ld.left), ld])


# ---------------------------------------------------------------- who

## A person: {"by": "name" or "walk", "tid", "hid" (the house, "" = none), "fam" (which family of it, -1 = not known), ..}
##   by name: "id", "crew": "" one name, one person; "crew" the one of the boat; "others" who goes by that name while the boat is out
##   by the walk: "home" (the spot), "why" ("water", "sell", "gather"), "start", "trip" (the walk itself)

## Whose name is this: {"hid", "fam", "sort": family / child / porter / store / dock / mason}
static func owner(f, id: String) -> Dictionary:
	var head := id.get_slice(":", 0)
	var rest := id.substr(head.length() + 1)
	if head in ["porter", "mule"]:
		return {"hid": "", "fam": -1, "sort": "store" if rest.begins_with("store:") else "porter"}
	if head in ["dock", "mason"]:
		return {"hid": "", "fam": -1, "sort": head}
	var sort := "child" if head in ["c1", "c2", "s2"] else "family"
	var hid := rest.get_slice("#", 0).get_slice("/", 0)
	var tail := rest.get_slice("#", 1) if rest.contains("#") else ""
	var k := int(tail.get_slice(":", 1)) if tail.contains(":") else 0
	if rest.contains("/"):                                     # the shopper: the name says the floor
		return {"hid": hid, "fam": int(rest.get_slice("/", 1)), "sort": sort, "floor": true}
	if not f.fam_by_house.has(hid) and hid.contains(":") and f.fam_by_house.has(hid.left(hid.rfind(":"))):   # ("p1:zone:4:2:1": the second family of zone:4:2)
		k = int(hid.substr(hid.rfind(":") + 1))
		hid = hid.left(hid.rfind(":"))
	if tail.begins_with("rod"):                                # (who has no boat: the families of the boats come first, as on the house card)
		k = (f.fishing_day()._crews.get(hid, []) as Array).size() + (0 if head == "p1" else int(head.trim_prefix("p")) - 10)
	return {"hid": hid, "fam": k, "sort": sort}


## The person with this name who is under way from hour `a` to `b` (there and back).
static func by_name(f, tid: int, id: String, a: float, b: float) -> Dictionary:
	var o := owner(f, id)
	return {"by": "name", "tid": tid, "id": id, "hid": o.hid, "fam": o.fam, "sort": o.sort, "floor": o.has("floor"), "crew": _crew(f, id, o, a, b)}


static func boat_house(o: Dictionary) -> String:
	return str(o.hid) + ("/%d" % int(o.fam) if int(o.fam) > 0 else "")


## The names that the one (and the child) of a house's boat go by, and others of the house while it is out.
static func may_be_crew(id: String) -> bool:
	return id.get_slice(":", 0) in ["p1", "c2"] and not id.contains("#")


static func _crew(f, id: String, o: Dictionary, a: float, b: float) -> String:
	if str(o.hid) == "" or not may_be_crew(id) or not FishingDay.on():
		return ""
	return f.fishing_day().who_walks(boat_house(o), FishingDay.seconds(a), FishingDay.seconds(b))


## Whose hour is it in a house with a boat ("" = no boat)?
static func crew_at(f, P: Dictionary, hour: float) -> String:
	return _crew(f, P.id, P, hour, hour + 0.01)


static func by_walk(f, t: Dictionary) -> Dictionary:
	var h := _house_at(f, t.path[0])
	return {"by": "walk", "tid": int(h.get("town", 0)), "hid": f.house_id(h) if not h.is_empty() else "", "fam": 0 if str(t.get("why", "")) == "" else -1, "sort": "family",
		"home": t.path[0], "why": why_of(t), "start": float(t.start), "trip": t}


static func why_of(t: Dictionary) -> String:
	return str(t.get("why", "sell"))


static func _house_at(f, p: Vector2) -> Dictionary:
	var best := {}
	var bd := 9.0
	for h in f.plots.houses:
		if str(h.get("kind", "")) == "annex":
			continue
		var d := (h.m as Vector2).distance_squared_to(p)
		if d < bd:
			bd = d
			best = h
	return best


static func same(a: Dictionary, b: Dictionary) -> bool:
	if a.is_empty() or b.is_empty() or a.by != b.by or a.tid != b.tid:
		return false
	return a.id == b.id and a.crew == b.crew if a.by == "name" else a.why == b.why and (a.home as Vector2).distance_to(b.home) < 0.5 and absf(a.start - b.start) < 0.06


## Is there still such a person: the town, the house, the family?
static func lives(f, P: Dictionary) -> bool:
	if not LiveFish.towns.has(P.tid) and P.by == "name" or Towns.on and not Towns.books.has(P.tid):
		return false
	if P.hid == "":
		return P.by == "name"
	var fams: Array = f.fam_by_house.get(P.hid, [])
	if fams.is_empty():
		return false
	return fams.any(func(q): return int(q.floor) == int(P.fam)) if P.get("floor", false) else int(P.fam) < fams.size()


static func who(f, P: Dictionary) -> String:
	ready()
	var W: Dictionary = cfg.who
	if P.hid == "":
		return str(W.get(P.sort, W.porter))
	var fams := HomeFacts.families(f, P.hid)
	var name_ := func(i: int) -> String: return HomeFacts.surname(P.hid, i)
	if P.get("floor", false):
		return str(W.family).replace("{a}", name_.call(int(P.fam)))
	if fams.is_empty():
		return str(W.house)
	if int(P.fam) >= 0:
		return str(W.child if P.sort == "child" else W.family).replace("{a}", name_.call(int(fams[mini(int(P.fam), fams.size() - 1)].floor)))
	var a: String = name_.call(int(fams[0].floor))
	match fams.size():
		1:
			return str(W.family).replace("{a}", a)
		2:
			return str(W.two).replace("{a}", a).replace("{b}", name_.call(int(fams[1].floor)))
	return str(W.more).replace("{a}", a).replace("{n}", _number(fams.size() - 1))


static func _number(n: int) -> String:
	return str(cfg.numbers[n]) if n < (cfg.numbers as Array).size() else str(n)


# ---------------------------------------------------------------- now

## What this person does at hour `hour` (field.live_hour()):
##   "does"   which of data/one_day.json now
##   "words"  {"{place}": .., "{goods}": .., "{good}": ..}
##   "leg"    somebody under way by name: the load or the way back, as LiveView reads it, or {}
##   "walk"   {"t": a trip, "now": the second} or {"way": .., "s": metres}: the same for the others
##   "at"     where they stay when they are not under way: a place of the live rules ("home:..", "store:3"), a Vector2, or null = where they were last
##   "over"   they are indoors or waiting: nobody walks
static func now(f, P: Dictionary, hour: float) -> Dictionary:
	ready()
	return _named(f, P, hour) if P.by == "name" else _walks(f, P)


static func _walks(f, P: Dictionary) -> Dictionary:
	var t: Dictionary = P.trip
	var w := Movers.where(t, Coin.clock)
	if not bool(w.seen):
		return {"does": "home", "words": {}, "leg": {}, "walk": {}, "at": P.home, "over": true}
	var does := str({"water": "water", "gather": "pick"}.get(P.why, "sell")) + ("_back" if bool(w.back) else "_at" if bool(w.still) else "_out")
	return {"does": does, "words": _trip_words(f, P), "leg": {}, "walk": {"t": t, "now": Coin.clock}, "at": null, "over": false}


static func _trip_words(f, P: Dictionary) -> Dictionary:
	var t: Dictionary = P.trip
	if P.why == "gather":
		return {"{good}": good_name(str(t.good)), "pick": str(t.good)}
	if P.why == "sell":
		return {"{place}": _stall_at(f, t.path[-1])}
	return {}


static func _stall_at(f, p: Vector2) -> String:
	var best := "the stall"
	var bd := 36.0
	for i in f.services.size():
		var s: Dictionary = f.services[i]
		if Trades.sells(str(s.kind)) and (s.at as Vector2).distance_squared_to(p) < bd:
			bd = (s.at as Vector2).distance_squared_to(p)
			best = place(f, "stall:%d" % i, 0)
	return best


static func _named(f, P: Dictionary, hour: float) -> Dictionary:
	var T: Dictionary = LiveFish.towns.get(P.tid, {})
	var out := {"does": "home", "words": {}, "leg": {}, "walk": {}, "at": null, "over": true}
	if T.is_empty():
		return out
	var rod := Angling.is_rod(P.id)
	if rod:
		for q in f.angling().walking(hour):
			if q[1].carrier == P.id and is_same(q[0], T):
				var back: bool = str(q[1].to).begins_with("home:")
				return {"does": "rod_back" if back else "rod_out", "words": {}, "leg": q[1], "walk": {}, "at": null, "over": false}
	# with a load, or out for one
	var mine := []
	for ld in T.get("loads", []):
		if str(ld.carrier) == P.id and _is_mine(f, P, ld, false):
			mine.append(ld)
	if not mine.is_empty():
		for l in mine:
			note_late(P, l)
		var ld: Dictionary = Rounds.seen(mine, hour) if mine[0].has("round") else mine[0]
		return _with_load(f, P, ld, out)
	for r in T.get("returns", []):
		if str(r.carrier) == P.id and float(r.left) <= hour and float(r.arrive) > hour and _is_mine(f, P, r, true):
			out.leg = r
			out.over = false
			var home := _is_home(P, str(r.to), T, f)
			out.does = "empty_home" if home else "empty"
			out.words = {"{place}": place(f, str(r.to), P.tid, P)}
			return out
	if rod:
		for L in T.get("plan", {}).get("landings", []):
			if str(L.get("park", "")) == "shore" and P.id.ends_with(str(L.house)):
				var i := 0 if P.id.begins_with("p1:") else int(P.id.get_slice(":", 0).trim_prefix("p")) - 10
				if i < (L.men as Array).size() and str(Angling.now(T, L, i, hour).does) in ["fishing", "carrying"]:
					out.does = "rod_at"
					out.at = L.men[i].at
					return out
		out.at = "home:" + P.hid
		return out
	if P.crew == "crew":
		var B := _boat(f, P)
		if not B.is_empty():
			return B
	# neither: where they were last; and by night the house card says of everybody who has a house that they are at home
	if not _daylight(hour):
		out.does = "home" if P.hid != "" else "done"
		out.at = "home:" + P.hid if P.hid != "" else null
		return out
	var at := str(P.get("last_at", ""))                       # (OneDayView: where the last walk it saw went to)
	if P.hid != "" and (at == "" or _is_home(P, at, T, f)):
		out.at = "home:" + P.hid
		return out
	out.at = at if at != "" else null
	out.does = "wait_boat" if at.begins_with("land:") and P.crew != "others" and not at.ends_with("#rod") and place(f, at, P.tid, P) == str(RealCarry.cfg.card.landing) else "wait_land" if at.begins_with("land:") and P.crew == "others" else "wait"
	out.words = {"{place}": place(f, at, P.tid, P)} if at != "" else {}
	if at == "":
		out.does = "done"
	return out


static func _daylight(hour: float) -> bool:
	var h := fposmod(hour, 24.0)
	return h >= float(Coin.cfg.day.dawn_hour) and h < float(Coin.cfg.day.dusk_hour)


static func _is_mine(f, P: Dictionary, ld: Dictionary, back: bool) -> bool:
	if P.crew == "":
		return true
	var a := float(ld.left)
	var b := float(ld.arrive)
	return _crew(f, P.id, P, 2.0 * a - b if back else a, b if back else 2.0 * b - a) == P.crew


## Is this place their own house?
static func _is_home(P: Dictionary, place: String, T: Dictionary, f) -> bool:
	if P.hid == "":
		return false
	if place.begins_with("home:"):
		return true
	if not place.begins_with("land:"):
		return false
	if place.substr(5).get_slice("#", 0) != P.hid and not place.substr(5).get_slice("#", 0).begins_with(P.hid + ":"):
		return false
	for L in T.get("plan", {}).get("landings", []):            # (the crates of wine or clay lie at the door of the house that makes them)
		if str(L.house) == place.substr(5):
			return str(L.get("park", "anchor")) == "house" and not L.has("picked")   # (DEMO-LOGI: lemons lie at the trees)
	return false


static func _with_load(f, P: Dictionary, ld: Dictionary, out: Dictionary) -> Dictionary:
	var T: Dictionary = LiveFish.towns[P.tid]
	out.leg = ld
	out.over = false
	var W := {"{goods}": goods(ld.get("items", [])), "{good}": good_name(str(ld.get("good", ""))), "{place}": place(f, str(ld.to), P.tid, P)}
	if str(ld.who) == "shopper":
		if str(ld.leg) == "out":
			out.does = "shop_out" if str(ld.get("good", "")) == "" else "shop_out_good"
		else:
			out.does = "shop_back" if W["{goods}"] != "" else "shop_none" if str(ld.get("good", "")) != "" else "shop_home"
	else:
		var home := _is_home(P, str(ld.to), T, f)
		out.does = ("carry_home" if home else "carry") if W["{goods}"] != "" else ("empty_home" if home else "empty")
	out.words = W
	return out


## The one of the boat, while it is out: on the way down to it, or aboard. {} = the boat lies at home.
static func _boat(f, P: Dictionary) -> Dictionary:
	var c: Dictionary = f.fishing_day().crew(boat_house(P))
	if c.is_empty():
		return {}
	var full := FishingDay.day_s()
	var t := Coin.clock
	var b = c.get("boat")
	var H: BeachHaulShow = b.get_meta("haul") if is_instance_valid(b) and b.has_meta("haul") else null
	var before := H.sets_out() if H != null else 0.0
	var leave := float(c.leave)
	if t + full > leave - before and t + full < float(c.home):   # (it left last evening)
		t += full
	if t < leave - before or t >= float(c.home):
		return {}
	var out := {"does": "sea", "words": {}, "leg": {}, "walk": {}, "at": null, "over": true}
	if t < leave and H != null:
		var boy: bool = P.sort == "child"
		var W: Dictionary = H.way_to.call(boy)
		var left := BeachHaul.comes(t - leave, float(BeachHaul.cfg.times.hold), float(W.get("far", W.len)), BeachHaulShow.pace(), boy) if not W.is_empty() else INF
		if left == INF:
			return {"does": "home", "words": {}, "leg": {}, "walk": {}, "at": "home:" + P.hid, "over": true}
		return {"does": "boat_out", "words": {}, "leg": {}, "walk": {"way": W, "s": float(W.len) * (1.0 - left / float(W.get("far", W.len)))}, "at": null, "over": false}
	if H != null:
		out.at = H.at
	elif is_instance_valid(b) and b.has_meta("home"):
		out.at = b.get_meta("home")
	return out


## What a place of the live rules is called ("(placeholder)" and the like are for whoever builds the game).
static func place(f, key: String, tid: int, P := {}) -> String:
	if key.begins_with("land:") and key.ends_with("#rod"):     # (his fish lies where he stands)
		return str(cfg.shore)
	if key.begins_with("land:") and str(P.get("crew", "")) == "others":   # (their boat is at sea: it is not "the boat" they go to)
		return str(cfg.landing)
	return str(f._carry_place(key, tid)).get_slice(" (", 0)


static func good_name(g: String) -> String:
	return Records.name_of(g).to_lower() if g != "" else ""


## "fish and lemons"
static func goods(items: Array) -> String:
	var all := PackedStringArray()
	for b in items:
		var n := good_name(LiveFish.food_of(b))
		if not all.has(n):
			all.append(n)
	return _list(all)


static func _list(all: PackedStringArray) -> String:
	return "".join(all) if all.size() < 2 else ", ".join(all.slice(0, all.size() - 1)) + str(cfg["and"]) + all[-1]


# ---------------------------------------------------------------- the words

static func _say(text: String, W: Dictionary) -> String:
	var pick: Array = cfg.pick_words.get(str(W.get("pick", "")), cfg.pick_words.default)
	if W.has("pick"):
		text = text.replace("Picked", pick[2]).replace("picking", pick[1]).replace("pick ", str(pick[0]) + " ")
	for k in W:
		if str(k).begins_with("{"):
			text = text.replace(k, str(W[k]))
	return text


## The line. `first`: with who it is.
static func line(f, P: Dictionary, S: Dictionary, first: bool) -> String:
	var what := _say(str(cfg.now[S.does]), S.words)
	return HomeFacts_cap(who(f, P) + ", " + what if first else what) + "."


static func HomeFacts_cap(s: String) -> String:
	return s.left(1).to_upper() + s.substr(1)


## Their day so far: [[hour, words], ..], what is over by `hour`, the first thing first.
static func so_far(f, P: Dictionary, hour: float) -> Array:
	ready()
	var D: Dictionary = cfg.did
	var all := []                                              # [hour, words without the full stop]
	if P.by == "walk":
		var t: Dictionary = P.trip
		if Coin.clock > float(t.end):
			all.append([NewTime.hour_at(float(t.start)), _say(str(D[{"water": "water", "gather": "pick"}.get(P.why, "sell")]), _trip_words(f, P))])
	else:
		var T: Dictionary = LiveFish.towns.get(P.tid, {})
		var L: Dictionary = log_.get(P.tid, {})
		if not L.is_empty() and int(L.day) == int(T.get("day", -1)):
			_loads_done(f, P, L.of.get(P.id, []), hour, all)
		if P.crew == "crew":
			var c: Dictionary = f.fishing_day().crew(boat_house(P))
			for e in [["leave", "boat"], ["home", "land"]]:
				var at: float = fposmod(float(c.get(e[0], INF)), FishingDay.day_s()) if not c.is_empty() else INF
				if at <= Coin.clock:
					all.append([NewTime.hour_at(at), str(D[e[1]])])
		if Angling.is_rod(P.id):
			for A in T.get("plan", {}).get("landings", []):
				if str(A.get("park", "")) == "shore" and P.id.ends_with(str(A.house)):
					var i := 0 if P.id.begins_with("p1:") else int(P.id.get_slice(":", 0).trim_prefix("p")) - 10
					if i < (A.men as Array).size() and str(Angling.now(T, A, i, hour).does) in ["back", "home", "carrying"] and hour > float(Angling.hours(A, i).there):
						all.append([float(Angling.hours(A, i).there), str(D.rod)])
	all.sort_custom(func(a, b): return a[0] < b[0])
	var out := []
	for i in all.size():
		var n := 1
		if i > 0 and all[i - 1][1] == all[i][1]:
			continue
		while i + n < all.size() and all[i + n][1] == all[i][1]:
			n += 1
		out.append([all[i][0], all[i][1] + (str(cfg.times[n]) if n < (cfg.times as Array).size() else str(cfg.times_more)) + "."])
	return out


static func _loads_done(f, P: Dictionary, legs: Array, hour: float, all: Array) -> void:
	var D: Dictionary = cfg.did
	var T: Dictionary = LiveFish.towns[P.tid]
	var rounds := {}
	for e in legs:
		var ld: Dictionary = e[1]
		if float(ld.arrive) > hour or str(ld.get("leg", "")) == "out" and str(ld.who) == "shopper":
			continue                                              # (still under way with it)
		if P.crew != "":
			if e.size() < 3:                                        # who of the two it was: asked once, while the hours of their boat are the day's
				e.append(_crew(f, P.id, P, float(e[0]), 2.0 * float(ld.arrive) - float(e[0])))
			if e[2] != P.crew:
				continue
		if ld.has("round"):
			var R: Dictionary = rounds.get_or_add(int(ld.round), {"items": [], "to": PackedStringArray(), "row": []})
			if (R.row as Array).is_empty():
				R.row = [float(ld.set), ""]
				all.append(R.row)
			R.items += ld.items
			var pl: String = place(f, str(ld.to), P.tid, P)
			if not R.to.has(pl):
				R.to.append(pl)
			R.row[1] = _say(str(D.carry), {"{goods}": goods(R.items), "{place}": _list(R.to)})
			continue
		var got := goods(ld.get("items", []))
		if str(ld.who) == "shopper":
			var W := {"{goods}": got, "{good}": good_name(str(ld.get("good", ""))), "{place}": place(f, str(ld.from), P.tid, P)}
			all.append([e[0], _say(str(D.shop if got != "" else D.shop_none if str(ld.get("good", "")) != "" else D.went), W)])
		elif got != "":
			all.append([e[0], _say(str(D.carry_home if _is_home(P, str(ld.to), T, f) else D.carry), {"{goods}": got, "{place}": place(f, str(ld.to), P.tid, P)})])
