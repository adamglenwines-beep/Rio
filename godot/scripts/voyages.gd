class_name Voyages
extends RefCounted
## Founding by boat, with chosen cargo (J3). Rules only; numbers in data/boats.json.
##
## The player picks a boat type at a town, chooses what to load and how many settler families
## sail, and where it lands. A voyage under way:
##   {"id", "from": town id, "boat", "cargo": {good: amount}, "settlers", "a": Vector2 start,
##    "b": Vector2 landing, "site": Vector2 the well site it sails for, "secs": how long the whole way takes
##    (N34, sea_speed.gd), "gone": how long it has been under way; both in seconds of the game's clock,
##    LH1: "lies": where it waits for first light, if it does (lie_off.gd); "path" ends there and "secs" has that waiting in it;
##    "fleet": the id of the first boat of those that sail together (UI6): each has its own load, none casts off before
##    all are loaded, all take as long as the slowest; "gone" below 0 = it leaves so much later than the first}
## When it lands, its stone, wood and coin count toward the construction site (Founding); the rest
## goes into the new town's own book. Nothing else moves between towns.

static var cfg := {}
static var list: Array = []
static var _next := 1


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/boats.json"))


static func reset() -> void:
	list = []
	_next = 1


## Units of hold this cargo takes.
static func units(cargo: Dictionary) -> int:
	ready()
	var n := 0
	for g in cargo:
		if cfg.cargo.has(g) and int(cargo[g]) > 0 and int(cfg.cargo[g].per_unit) > 0:   # N30: 0 = it takes no room (coin)
			n += int(ceil(float(cargo[g]) / float(cfg.cargo[g].per_unit))) * RealCarry.space_of(str(g))   # RC2: stone takes 2 spaces
	return n


## Coin the loading costs the sending town: the coin carried, and the food bought.
static func coin_needed(cargo: Dictionary) -> int:
	ready()
	return int(cargo.get("coin", 0)) + int(cargo.get("food", 0)) * int(cfg.cargo.food.price)


## Why this boat cannot sail with this load from the town of `book`, in plain words, or "".
## `jobless` = families there with no job.
static func cannot(boat: String, cargo: Dictionary, settlers: int, book: Dictionary, jobless: int) -> String:
	ready()
	if not cfg.boats.has(boat):
		return "There is no such boat."
	var B: Dictionary = cfg.boats[boat]
	for g in cargo:
		if not cfg.cargo.has(g):
			return "A boat cannot carry that."
		if int(cargo[g]) < 0:
			return "A load cannot be less than nothing."
	if units(cargo) > int(B.hold):
		return "Too much for a %s: it carries %d units and this is %d." % [str(B.name), int(B.hold), units(cargo)]
	if settlers > int(B.seats):
		return "A %s takes %d settler famil%s at most." % [str(B.name), int(B.seats), "y" if int(B.seats) == 1 else "ies"]
	if settlers > jobless:
		return "Only %d famil%s here %s no job; settlers must be free to go." % [jobless, "y" if jobless == 1 else "ies", "has" if jobless == 1 else "have"]
	for g in ["stone", "wood"]:
		if int(cargo.get(g, 0)) > int(book.stock.get(g, 0)):
			return "The town has only %d %s." % [int(book.stock.get(g, 0)), g]
	if coin_needed(cargo) > int(book.purse):
		return "That takes %d coin (the coin carried, and the food bought); the town has %d." % [coin_needed(cargo), int(book.purse)]
	return ""


## Load and sail. Takes the cargo out of the sending town's book. Returns
## {"why": "" or the reason, "voyage": the voyage}.
static func sail(from: int, book: Dictionary, boat: String, cargo: Dictionary, settlers: int, jobless: int, a: Vector2, b: Vector2, site: Vector2, course := PackedVector2Array()) -> Dictionary:
	var why := cannot(boat, cargo, settlers, book, jobless)
	if why != "":
		return {"why": why, "voyage": {}}
	var stone_parts := Origins.spend(book, int(cargo.get("stone", 0)))   # M1: the stone aboard keeps its origin
	for g in ["stone", "wood"]:
		if int(cargo.get(g, 0)) > 0:
			Stock.take(book, g, int(cargo[g]), "founding_out")
			Records.note(int(book.get("id", 0)), g, "founding_out", int(cargo[g]))
	book.purse = int(book.purse) - coin_needed(cargo)
	Records.note(int(book.get("id", 0)), "coin", "founding_out", coin_needed(cargo))
	var secs := SeaSpeed.seconds(boat, a.distance_to(b) if course.size() < 2 else SeaLanes.length(course))   # K2: the distance sailed, round the land
	var v := {"id": _next, "from": from, "boat": boat, "cargo": cargo.duplicate(), "settlers": settlers, "a": a, "b": b, "site": site, "secs": secs, "gone": 0.0}
	if course.size() >= 2:
		v["path"] = course
	if not stone_parts.is_empty():
		v["stone_from"] = stone_parts
	_next += 1
	list.append(v)
	return {"why": "", "voyage": v}


## So many seconds go by for every boat under way. True when one of them is there now.
static func go(seconds: float) -> bool:
	var there := false
	for v in list:
		if waits(v):                                           # O11 step 7: carriers still bring its load to the quay
			continue
		v.gone = float(v.gone) + seconds
		there = there or float(v.gone) >= float(v.secs)
	return there


## Does this boat still lie at the quay: its own load is on its way there, or (UI6) that of another boat of its fleet?
static func waits(v: Dictionary) -> bool:
	return v.has("loading") or v.has("rough") or (v.has("fleet") and list.any(func(o): return int(o.get("fleet", 0)) == int(v.fleet) and (o.has("loading") or o.has("rough"))))


## UI6: the boats of one founding, any mix. boats = {kind: n}. The kinds in a row, the biggest first: they are loaded in this order.
static func in_order(boats: Dictionary) -> Array:
	ready()
	var out := []
	for k in cfg.boats:
		for i in int(boats.get(k, 0)):
			out.append(str(k))
	out.sort_custom(func(a, b): return int(cfg.boats[a].hold) > int(cfg.boats[b].hold) or (int(cfg.boats[a].hold) == int(cfg.boats[b].hold) and str(a) < str(b)))
	return out


## Shares a load out over the boats: stone, coin and wood first, then as many families as have a seat, then food (boats.json fleet.first).
## {"parts": [{"boat", "cargo", "settlers"}], "left": what found no room, {good: n, "settlers": n}, "aboard": the same for what did}.
static func share_out(boats: Dictionary, take: Dictionary, settlers: int) -> Dictionary:
	var parts := in_order(boats).map(func(k): return {"boat": k, "cargo": {}, "settlers": 0})
	var room := parts.map(func(p): return int(cfg.boats[p.boat].hold))
	var left := {}
	var aboard := {}
	for g in cfg.fleet.first:
		var n := settlers if str(g) == "settlers" else maxi(0, int(take.get(g, 0)))
		var all := n
		for i in parts.size():
			var fits := n
			if str(g) == "settlers":
				fits = int(cfg.boats[parts[i].boat].seats)
			elif int(cfg.cargo[g].per_unit) > 0:
				fits = int(room[i]) / RealCarry.space_of(str(g)) * int(cfg.cargo[g].per_unit)
			var k := mini(n, fits)
			if k <= 0:
				continue
			n -= k
			if str(g) == "settlers":
				parts[i].settlers = k
			else:
				parts[i].cargo[g] = k
				room[i] = int(room[i]) - units({g: k})
		left[g] = n
		aboard[g] = all - n
	return {"parts": parts, "left": left, "aboard": aboard}


static func fits(boats: Dictionary, take: Dictionary, settlers: int) -> bool:
	return share_out(boats, take, settlers).left.values().all(func(n): return int(n) == 0)


static func space(boats: Dictionary, what: String) -> int:
	var n := 0
	for k in in_order(boats):
		n += int(cfg.boats[k][what])
	return n


## The fewest boats of one kind that carry it together with those in `have` (-1: more than `most`).
static func more_of(kind: String, have: Dictionary, take: Dictionary, settlers: int, most := 20) -> int:
	for n in most + 1:
		var b := have.duplicate()
		b[kind] = int(b.get(kind, 0)) + n
		if fits(b, take, settlers) and not in_order(b).is_empty():
			return n
	return -1


## The mixes that carry it and have no boat too many: [{kind: n}], the fewest boats first, then the least empty room. most = {kind: n at most}.
static func mixes(take: Dictionary, settlers: int, most: Dictionary) -> Array:
	ready()
	var kinds: Array = in_order(most.keys().reduce(func(d, k): d[k] = mini(1, int(most[k])); return d, {}))
	if kinds.is_empty():
		return []
	var all := [{}]
	for i in kinds.size():
		var next := []
		for m in all:
			if i == kinds.size() - 1:                           # (the smallest fills up what is still wanted)
				var n := more_of(kinds[i], m, take, settlers, int(most[kinds[i]]))
				if n >= 0:
					next.append(m.merged({kinds[i]: n}))
				continue
			for n in int(most[kinds[i]]) + 1:
				next.append(m.merged({kinds[i]: n}))
				if fits(next[-1], take, settlers) and not in_order(next[-1]).is_empty():
					break
		all = next
	var out := all.filter(func(m):
		for k in m:
			if int(m[k]) > 0 and in_order(m).size() > 1 and fits(m.merged({k: int(m[k]) - 1}, true), take, settlers):
				return false
		return true)
	out.sort_custom(func(a, b): return [in_order(a).size(), space(a, "hold")] < [in_order(b).size(), space(b, "hold")])
	return out


## The voyages that have come to their landing (they leave the list).
static func landed() -> Array:
	var out := list.filter(func(v): return float(v.gone) >= float(v.secs))
	list = list.filter(func(v): return float(v.gone) < float(v.secs))
	return out


## The boat lands: its stone, wood (START1) and coin go to the construction site, up to what the site still
## wants; the rest of them and the food go into the new town's book. `site` is the
## Founding site ({"stone", "wood", "coin", ...}); `wants` = Founding.wants(site). Returns what went
## to the site: {"stone", "wood", "coin"}.
static func unload(v: Dictionary, site: Dictionary, wants: Dictionary, book: Dictionary) -> Dictionary:
	var c: Dictionary = v.cargo
	var s := mini(int(c.get("stone", 0)), int(wants.get("stone", 0)))
	var t := mini(int(c.get("wood", 0)), int(wants.get("wood", 0)))
	var k := mini(int(c.get("coin", 0)), int(wants.get("coin", 0)))
	if Origins.on:                                           # M1: to the site first, the rest into the new town's stock
		var aboard: Dictionary = (v.get("stone_from", {}) as Dictionary).duplicate()
		Origins.settle(aboard, int(c.get("stone", 0)), "plain")
		Origins.move(aboard, Origins.heap(site), s)
		Origins.gain_parts(book, aboard)
	site.stone = int(site.get("stone", 0)) + s
	site.wood = int(site.get("wood", 0)) + t
	site.coin = int(site.get("coin", 0)) + k
	Stock.put(book, "stone", int(c.get("stone", 0)) - s, "founding_in")
	Stock.put(book, "wood", int(c.get("wood", 0)) - t, "founding_in")
	book.purse = int(book.purse) + int(c.get("coin", 0)) - k
	Records.note(int(book.get("id", 0)), "stone", "founding_in", int(c.get("stone", 0)) - s)
	Records.note(int(book.get("id", 0)), "wood", "founding_in", int(c.get("wood", 0)) - t)
	Records.note(int(book.get("id", 0)), "coin", "founding_in", int(c.get("coin", 0)) - k)
	book["boat_food"] = int(book.get("boat_food", 0)) + int(c.get("food", 0))
	book["boat_settlers"] = int(book.get("boat_settlers", 0)) + int(v.settlers)
	return {"stone": s, "wood": t, "coin": k}


## SAIL1: how its way begins and ends (SailPace.ends): out of its berth, if it left from one, and in to the landing.
static func legs(v: Dictionary, course: PackedVector2Array) -> Vector2:
	return SailPace.ends(course, "lane" if v.has("berth") else 0.0, 0.0)


## Where the boat is, `more` seconds after the rules last looked (it is drawn between their steps, too); it casts off `waits` seconds after it was sent. Returns
## {"at": Vector2, "heading": Vector2, "t": 0..1 of the whole way}.
static func at(v: Dictionary, more := 0.0, course := PackedVector2Array(), waits := 0.0, way_in := PackedVector2Array()) -> Dictionary:
	var off := LieOff.at(v, float(v.gone) + more, way_in)       # LH1: it lies off the harbour until first light, or comes in from there
	if not off.is_empty():
		return off
	var secs := float(v.lies.reach) if v.has("lies") else float(v.secs)
	var t := SailPace.gone((float(v.gone) + more - waits) / maxf(0.001, secs - waits), SeaSpeed.gather(secs), secs - waits, SeaLanes.length(course) if course.size() >= 2 else (v.a as Vector2).distance_to(v.b), str(v.boat),
		legs(v, course))
	var a: Vector2 = v.a
	var b: Vector2 = v.b
	if v.has("path"):                                         # K2: along its course round the land
		var w := SeaLanes.along(course if course.size() >= 2 else v.path, t)   # E3: to the side, where it would meet another boat
		return {"at": w.at, "heading": w.heading, "t": t}
	return {"at": a.lerp(b, t), "heading": (b - a).normalized(), "t": t}


## A load in words.
static func words(boat: String, cargo: Dictionary, settlers: int) -> String:
	ready()
	var parts := PackedStringArray()
	for g in cfg.cargo:
		if int(cargo.get(g, 0)) > 0:
			parts.append("%d %s" % [int(cargo[g]), str(cfg.cargo[g].name)])
	if settlers > 0:
		parts.append("%d settler famil%s" % [settlers, "y" if settlers == 1 else "ies"])
	return "%s with %s (%d of %d units)" % [str(cfg.boats[boat].name).capitalize(), ", ".join(parts) if parts.size() > 0 else "nothing aboard", units(cargo), int(cfg.boats[boat].hold)]
