class_name Outposts
## Outposts (J5). Rules only: nothing here draws. Numbers in data/outposts.json.
##
## An outpost is a work camp at a resource on another island, with no town. It is one record:
##   {"home": town id, "kind": resource kind ("stone", "woods"), "boat": boat type,
##    "workers": families sent, "last": {"workers", "made", "why"} what happened yesterday}
## Each day the boat ferries the workers out in the morning and home in the evening with the
## day's produce, which goes into the home town's own stock. Nothing else moves.

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/outposts.json"))


## A new outpost of this resource kind for this home town.
static func blank(home: int, kind: String) -> Dictionary:
	ready()
	return {"home": home, "kind": kind, "boat": str(cfg.start.boat), "workers": int(cfg.start.workers), "last": {}}


## Which camp a resource kind gives ("" = none).
static func camp_for(resource: String) -> String:
	ready()
	return resource if cfg.kinds.has(resource) else ""


## Why this outpost cannot work today, in plain words, or "". `metres` = dock to camp by sea;
## `jobless` = families of the home town with no job; `purse` = the home town's coin.
static func cannot(o: Dictionary, metres: float, jobless: int, purse: int) -> String:
	ready()
	var B: Dictionary = cfg.boats[o.boat]
	if metres < 0.0:
		return "The home town has no dock for the boat."
	if metres > float(B.reach):
		return "Too far for a %s: the camp is %d m from the dock and it can serve %d m." % [str(B.name), int(round(metres)), int(B.reach)]
	if int(o.workers) <= 0:
		return "No workers are sent."
	if jobless <= 0:
		return "No family at home is free to go: all have jobs."
	if purse < int(B.upkeep):
		return "The home town cannot pay the boat (%d coin a day)." % int(B.upkeep)
	return ""


## How many workers go today: those sent, as many as the boat ferries and as are free.
static func crew(o: Dictionary, jobless: int) -> int:
	ready()
	return maxi(0, mini(mini(int(o.workers), int(cfg.boats[o.boat].crew)), jobless))


## One day. Changes the home town's `book` (stock up, purse down by the boat's upkeep) and
## o.last. Returns {"workers", "made", "good", "why"}.
static func day(o: Dictionary, book: Dictionary, metres: float, jobless: int) -> Dictionary:
	ready()
	var K: Dictionary = cfg.kinds[o.kind]
	var B: Dictionary = cfg.boats[o.boat]
	var why := cannot(o, metres, jobless, int(book.purse))
	var out := {"workers": 0, "made": 0, "good": str(K.good), "why": why}
	var lim := Limits.limit(book, str(K.good))                # P4: the home town's limit on this good
	if why == "" and lim >= 0 and int(book.get("stock", {}).get(K.good, 0)) >= lim:
		why = "The home town's %s is at its limit (%d): the boat stays in." % [str(K.good), lim]
		out.why = why
	if why == "":
		out.workers = crew(o, jobless)
		out.made = mini(out.workers * int(K.per_worker), RealCarry.hold_for(int(B.hold), str(K.good)))   # RC2: stone takes 2 spaces
		if lim >= 0:
			out.made = mini(int(out.made), lim - int(book.get("stock", {}).get(K.good, 0)))
		book.purse = int(book.purse) - int(B.upkeep)
		if str(K.good) == "stone" and Origins.on:               # M1: a camp's stone is of its own quarry (o.origin = the spot's kind, o.island = its island)
			Origins.settle_book(book)
			for i in int(out.made):
				Origins.add(Origins.heap(book), Origins.quarried(str(o.get("origin", "")), str(o.get("island", "")), int(o.get("pieces", 0))), 1)
				o["pieces"] = int(o.get("pieces", 0)) + 1
		book.stock[K.good] = int(book.stock.get(K.good, 0)) + int(out.made)
		Records.note(int(book.get("id", 0)), "coin", "boats", int(B.upkeep))
		Records.note(int(book.get("id", 0)), str(K.good), "outpost", int(out.made))
	o.last = out
	return out


## The next boat type / a change of workers (the panel's buttons).
static func next_boat(o: Dictionary) -> void:
	ready()
	var names: Array = cfg.boats.keys()
	o.boat = names[(names.find(o.boat) + 1) % names.size()]
	o.workers = mini(int(o.workers), int(cfg.boats[o.boat].crew))


static func change_workers(o: Dictionary, by: int) -> void:
	ready()
	o.workers = clampi(int(o.workers) + by, 0, int(cfg.boats[o.boat].crew))


## Where the boat is at this time of day (`phase` 0 dawn to 1 dusk), between the dock end `a`
## and the landing `b`. Returns {"at", "heading", "state": "home" / "out" / "camp" / "back",
## "aboard": workers are on the boat}.
static func at(a: Vector2, b: Vector2, phase: float, course := PackedVector2Array()) -> Dictionary:
	ready()
	var S: Dictionary = cfg.sail
	var dir := (b - a).normalized()
	if course.size() >= 2:                                    # K2: the boat keeps to its course round the land
		var w := at(a, b, phase)
		if str(w.state) == "out" or str(w.state) == "back":
			var t0 := a.distance_to(w.at) / maxf(0.001, a.distance_to(b))
			var c := SeaLanes.along(course, t0)
			w.at = c.at
			w.heading = c.heading if str(w.state) == "out" else -(c.heading as Vector2)
		elif str(w.state) == "camp":
			w.heading = -(SeaLanes.along(course, 1.0).heading as Vector2)
		else:
			w.heading = SeaLanes.along(course, 0.0).heading
		return w
	if phase < float(S.out[0]):
		return {"at": a, "heading": dir, "state": "home", "aboard": false}
	if phase < float(S.out[1]):
		var t := smoothstep(0.0, 1.0, (phase - float(S.out[0])) / (float(S.out[1]) - float(S.out[0])))
		return {"at": a.lerp(b, t), "heading": dir, "state": "out", "aboard": true}
	if phase < float(S.home[0]):
		return {"at": b, "heading": -dir, "state": "camp", "aboard": false}
	if phase < float(S.home[1]):
		var t2 := smoothstep(0.0, 1.0, (phase - float(S.home[0])) / (float(S.home[1]) - float(S.home[0])))
		return {"at": b.lerp(a, t2), "heading": -dir, "state": "back", "aboard": true}
	return {"at": a, "heading": dir, "state": "home", "aboard": false}


## Yesterday in words.
static func words(o: Dictionary) -> String:
	ready()
	var K: Dictionary = cfg.kinds[o.kind]
	var L: Dictionary = o.get("last", {})
	if L.is_empty():
		return "The boat has not sailed yet."
	if str(L.why) != "":
		return "Yesterday nothing came home. " + str(L.why)
	return "Yesterday the %s ferried %d worker famil%s and brought home %d %s." % [str(cfg.boats[o.boat].name), int(L.workers), "y" if int(L.workers) == 1 else "ies", int(L.made), str(K.good)]
