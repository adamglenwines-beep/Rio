class_name FoundFacts
extends RefCounted
## UI6 (28 Dec 2026): what the New town page of the dock card says, read from the game and the plan (field.fleet_plan, found_fleet.gd). No drawing. Asked only while the page is open.

const ROWS := ["stone", "wood", "coin", "settlers", "food"]

static var _mix_for := ""                                      # the mixes that carry this load, kept while nothing about it changes
static var _mix := {}


static func _say(path: String) -> String:
	return CardKit.say(path)


## The plan put right where the game has changed: a spring somebody else took, a site that has all it wants. {} when there is no place any more.
static func still_good(f, tid: int) -> bool:
	var P: Dictionary = f.fleet_plan
	if P.is_empty() or int(P.town) != tid or not P.has("site"):
		return false
	var w = FoundFleet.well_at(f, P.site)
	if w == null:
		if f.services.any(func(s): return (s.at as Vector2).distance_to(P.site) < 1.0):
			return false
		return true
	if not Founding.is_site(w):                                # (founded meanwhile: what is left in the plan stays at home)
		return false
	var left: Dictionary = f.site_wants_left(int(w.town))
	P.need = {"stone": int(left.get("stone", 0)), "wood": int(left.get("wood", 0)), "coin": int(left.get("coin", 0))}
	P.plots = 0
	P.name = f.site_name(int(w.town))
	return true


## How many of each he has. Food is bought: what the purse still pays for.
static func have(f, tid: int, P: Dictionary) -> Dictionary:
	var b := Towns.book(tid)
	return {"stone": int(b.stock.get("stone", 0)), "wood": int(b.stock.get("wood", 0)), "coin": int(b.purse), "settlers": FoundFleet.families(f, tid),
		"food": maxi(0, int(b.purse) - int(P.take.coin)) / maxi(1, int(Voyages.cfg.cargo.food.price))}


## One press of + or - (by = 1 or -1) for a good or "settlers": how much is taken then. It stops at what the site needs, at nothing and at all there is.
static func stepped(P: Dictionary, H: Dictionary, g: String, by: int) -> int:
	var now := int(P.settlers) if g == "settlers" else int(P.take[g])
	var to := now + by * (1 if g == "settlers" else int(Voyages.cfg.step[g]))
	var need := int(P.need.get(g, 0))
	if need > 0 and (now - need) * (to - need) < 0:
		to = need
	var most := int(H[g])
	if g == "coin":
		most -= int(P.take.food) * int(Voyages.cfg.cargo.food.price)
	return clampi(to, 0, maxi(0, most)) if by > 0 else maxi(0, mini(to, maxi(0, most)))


## The kinds the page speaks of: those the town has, and the gozzo.
static func kinds(f, tid: int) -> Array:
	var own: Dictionary = f.boat_book(tid).get("boats", {})
	return Voyages.cfg.boats.keys().filter(func(k): return str(k) == "gozzo" or not Boatyard.on or int(own.get(k, 0)) > 0)


## Everything the page shows. way = the course (FoundFleet.way), rows = DockFacts.boats (what each boat of the town does).
static func page(f, tid: int, way: Dictionary, rows: Array) -> Dictionary:
	var P: Dictionary = f.fleet_plan
	var F: Dictionary = Voyages.cfg.fleet
	var H := have(f, tid, P)
	var out := {"rows": [], "load": 0, "why": "", "short": {}, "need": [], "coming": []}
	for g in ROWS:
		var n := int(P.settlers) if g == "settlers" else int(P.take[g])
		var sub := ""
		if g == "food" and n > 0 and int(P.settlers) > 0:
			sub = _say("found.day") if n / int(P.settlers) == 1 else _say("found.days") % (n / int(P.settlers))
		out.rows.append({"good": g, "need": int(P.need.get(g, 0)) if P.need.has(g) else -1, "have": int(H[g]), "take": n, "sub": sub, "ok": n >= int(P.need.get(g, 0)), "more": stepped(P, H, g, 1) > n, "less": n > 0, "over": n > int(H[g])})
	# the boats: those at home that he can send, and what they carry
	var fish := {}
	for r in rows:
		if r.job == "fish":
			fish[r.pic] = int(fish.get(r.pic, 0)) + r.boats.filter(func(b): return b.where == "home").size()
	var use := FoundFleet.usable(f, tid, P.fishing, fish)
	var most: Dictionary = kinds(f, tid).reduce(func(d, k): d[k] = int(F.most); return d, {})
	var can: Dictionary = kinds(f, tid).reduce(func(d, k): d[k] = mini(int(F.most), int(use[k])); return d, {})
	var sig := str([P.take, P.settlers, most, can])
	if sig != _mix_for:
		_mix_for = sig
		_mix = {"all": Voyages.mixes(P.take, int(P.settlers), most), "can": Voyages.mixes(P.take, int(P.settlers), can)}
	if bool(P.auto):
		P.boats = (_mix.can[0] as Dictionary).duplicate() if not _mix.can.is_empty() else can.duplicate()
	for k in P.boats.keys():
		P.boats[k] = mini(int(P.boats[k]), int(use[k]))
	out["use"] = use
	out["empty"] = int(P.settlers) <= 0 and P.take.values().all(func(n): return int(n) <= 0)
	out["fits"] = not out.empty and not Voyages.in_order(P.boats).is_empty() and Voyages.fits(P.boats, P.take, int(P.settlers))
	out["units"] = [Voyages.units(P.take), Voyages.space(P.boats, "hold")]
	out["seats"] = [int(P.settlers), Voyages.space(P.boats, "seats")]
	# "3 gozzi or 1 tartana": all in the smallest boats, and the fewest boats
	if not out.empty:
		var small: Array = _mix.all.filter(func(m): return Voyages.in_order(m).all(func(k): return k == "gozzo"))
		out.need = small.slice(0, 1)
		for m in _mix.all:
			if out.need.size() < 2 and not small.has(m):
				out.need.append(m)
	out["auto"] = not out.fits and not _mix.can.is_empty()        # (there are enough at home, he only took too few)
	if not out.fits and not out.empty and not out.auto:
		for k in most:
			var n := Voyages.more_of(str(k), P.boats, P.take, int(P.settlers), int(F.most))
			if n > 0:
				out.short = {"kind": str(k), "n": n, "order": n}
				break
	# what is on its way to being free
	for r in rows:
		if r.job in ["home", "build"]:
			out.coming.append({"kind": r.pic, "n": r.boats.size(), "say": r.sub})
			if not out.short.is_empty() and r.pic == out.short.kind:
				out.short.order -= r.boats.size()
		elif r.job == "fish" and int(P.fishing.get(r.pic, 0)) > int(fish.get(r.pic, 0)):
			out.coming.append({"kind": r.pic, "n": int(P.fishing[r.pic]) - int(fish.get(r.pic, 0)), "say": r.sub})
	if not out.short.is_empty() and int(out.short.order) > 0:
		var why := DockFacts.no_order(f, tid)
		out.short["why"] = why
		if why == "":
			var O := DockFacts.order(f, tid, {"town": tid, "kind": out.short.kind, "n": int(out.short.order)})
			out.short.order = mini(int(out.short.order), int(O.most))
			out.short["why"] = O.why
			out.short["costs"] = O.needs
		else:
			var C: Dictionary = Boatyard.cfg.build[out.short.kind]
			out.short["costs"] = [{"pic": "wood", "need": int(C.wood) * int(out.short.order)}, {"pic": "coin", "need": int(C.coin) * int(out.short.order)}]
	# what those chosen would take now
	var S := Voyages.share_out(P.boats, P.take, int(P.settlers))
	out["aboard"] = S.aboard
	out["left"] = S.left
	# may they sail
	if out.empty:
		out.why = _say("why.empty_load")
	elif out.rows.any(func(r): return r.over):
		var r: Dictionary = out.rows.filter(func(x): return x.over)[0]
		out.why = _say({"stone": "why.short_stone", "wood": "why.short_wood", "coin": "why.short_coin", "food": "why.short_coin", "settlers": "why.no_family"}[r.good])
	out["send_why"] = out.why if out.why != "" else (_say("why.no_boat") if Voyages.in_order(P.boats).is_empty() else (_say("why.empty_load") if S.aboard.values().all(func(n): return int(n) == 0) else ""))
	if out.why == "" and not out.fits:
		out.why = _say("why.few")
	out["when"] = when(f, tid, P, way)
	return out


## "There today, about 15:10"; with stone or timber to be carried to the quay first nobody knows when they cast off: how long they are at sea.
static func when(f, tid: int, P: Dictionary, way: Dictionary) -> String:
	if way.is_empty() or Voyages.in_order(P.boats).is_empty():
		return ""
	var secs := 0.0
	for k in Voyages.in_order(P.boats):
		secs = maxf(secs, SeaSpeed.seconds(k, float(way.metres)))
	if BoatsLive.on(tid) and int(P.take.stone) + int(P.take.wood) > 0:
		var m := maxi(10, roundi(secs / float(Coin.cfg.rent.every_seconds) * 144.0) * 10)
		return _say("found.after") % ("%d:%02d h" % [m / 60, m % 60])
	secs += LieOff.adds(f, -1, Coin.clock, secs)               # LH1: a place still being built has no light: a boat that is there after dusk waits for daylight
	return "%s %s" % [_say("found.there"), SeaSpeed.there(Coin.clock, secs)]


## "12 stone, 50 coin, 1 family".
static func words(aboard: Dictionary) -> String:
	var bits := PackedStringArray()
	for g in Voyages.cfg.fleet.first:
		var n := int(aboard.get(g, 0))
		if n > 0:
			bits.append(_say("found.family" if n == 1 else "found.families") % n if str(g) == "settlers" else "%d %s" % [n, _say("found.goods." + str(g)).to_lower()])
	return ", ".join(bits)


static func many(kind: String, n: int) -> String:
	return str(CardKit.cfg.words.found.names[kind][0 if n == 1 else 1])
