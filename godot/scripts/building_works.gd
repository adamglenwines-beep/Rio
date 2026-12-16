class_name BuildingWorks
extends RefCounted
## Live goods plan U1 (v1.222): a house approved to move up a level is built bigger over about a game day.
## Rules only. On approval the town pays as before and the work starts: scaffolding goes up round the house
## (drawn by plot_field), the family goes on living there at its old level, and when the time is up the house
## moves up. Numbers and words in data/building_works.json. U2 will make the work wait for its materials.

static var cfg := {}
static var list := {}                  # house id -> {"level": the level it is going to, "left": game days left, "town": id}
static var version := 0


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/building_works.json"))


static func on() -> bool:
	ready()
	return bool(cfg.on)


static func reset() -> void:
	list = {}
	loads = []
	busy = {}
	clock = 0.0
	next_id = 1
	version += 1


static func has(id: String) -> bool:
	return list.has(id)


## The work starts on a house, paid for: it takes cfg.days game days.
static func start(id: String, level: int, town: int, need := {}, coin := 0) -> void:
	ready()
	var n := {}
	if bool(cfg.get("carried", true)):                         # U2: what must be carried there first
		for g in need:
			if int(need[g]) > 0:
				n[str(g)] = int(need[g])
	list[id] = {"level": level, "left": float(cfg.days), "town": town, "need": n, "came": {}, "coin": coin, "why": ""}
	version += 1


## Is the work on this house finished?
static func done(id: String) -> bool:
	return list.has(id) and float(list[id].left) <= 0.0


## Time passes (`days` game days). Returns the houses whose work has just finished.
static func tick(days: float) -> Array:
	var out := []
	for id in list:
		var w: Dictionary = list[id]
		if float(w.left) > 0.0 and (w.get("need", {}) as Dictionary).size() > 0 and not supplied(str(id)):
			continue                                          # U2: the builders wait for their materials
		if float(w.left) > 0.0:
			w.left = float(w.left) - days
			if float(w.left) <= 0.0:
				w.left = 0.0
				out.append(id)
	if not out.is_empty():
		version += 1
	return out


## The house has moved up: the work and the scaffolding go.
static func finish(id: String) -> void:
	if list.erase(id):
		version += 1


## How many game hours are left, rounded up.
static func hours_left(id: String) -> int:
	if not list.has(id):
		return 0
	return int(ceil(float(list[id].left) * 24.0 - 0.001))


## The card's words.
static func words(id: String) -> String:
	ready()
	if list.has(id) and (list[id].get("need", {}) as Dictionary).size() > 0 and not supplied(id):
		var t := carried_words(id)
		if str(list[id].get("why", "")) != "":
			t += "\n" + str(list[id].why)
		return t
	var h := hours_left(id)
	if h <= 0:
		return str(cfg.words.soon)
	return str(cfg.words.left) % [h, "" if h == 1 else "s"]


## Plots that moved a little keep their work (like Play.rekey).
static func rekey(moved: Dictionary) -> void:
	var out := {}
	for id in list:
		out[str(moved.get(id, id))] = list[id]
	list = out


static func to_save() -> Dictionary:
	return {"list": list.duplicate(true), "loads": loads.duplicate(true), "busy": busy.duplicate(), "clock": clock, "next": next_id}


static func from_save(d) -> void:
	reset()
	if not (d is Dictionary):
		return
	var L: Dictionary = d.get("list", d) if d.has("list") else d   # a v1.222 save kept the list alone
	for id in L:
		var w: Dictionary = L[id]
		list[str(id)] = {"level": int(w.level), "left": float(w.left), "town": int(w.get("town", 0)), "need": w.get("need", {}), "came": w.get("came", {}), "coin": int(w.get("coin", 0)), "why": str(w.get("why", ""))}
	loads = d.get("loads", [])
	busy = d.get("busy", {})
	clock = float(d.get("clock", 0.0))
	next_id = int(d.get("next", 1))


# ---- Live goods plan U2 (v1.227): the materials are carried to the house before the builders start ----
# On approval the town's goods for the upgrade are set aside (taken from the stock, so nothing else can spend them);
# they wait in the store house or at the well's heap until a carrier takes them, in real loads (LiveFish.load_of:
# a person 3, a mule 8, a cart 20; stone takes 2 places). The building time of U1 runs only once everything has come.
static var loads := []                 # [{"id", "house", "town", "good", "n", "who", "carrier", "left", "arrive", "back"}] on the road
static var busy := {}                  # carrier id -> hour it is free again
static var clock := 0.0                # the builders' own hours since the game began (saved)
static var next_id := 1


## What is still to be carried to this house: {good: n} (set aside, not yet on the road or arrived).
static func wanting(id: String) -> Dictionary:
	var out := {}
	if not list.has(id):
		return out
	var w: Dictionary = list[id]
	for g in w.get("need", {}):
		var n := int(w.need[g]) - int(w.get("came", {}).get(g, 0))
		for ld in loads:
			if str(ld.house) == id and str(ld.good) == g:
				n -= int(ld.n)
		if n > 0:
			out[g] = n
	return out


## Has everything this house needs come?
static func supplied(id: String) -> bool:
	if not list.has(id):
		return false
	var w: Dictionary = list[id]
	for g in w.get("need", {}):
		if int(w.get("came", {}).get(g, 0)) < int(w.need[g]):
			return false
	return true


## Send carriers off, and bring in the loads that arrive, up to hour `t` of the builders' clock. carriers = {town:
## {"cart": n, "mule": n, "porter": n}}; eff = (house id) -> effort from the town's store house to the house (INF = no
## way); cart_ok = (house id) -> a cart can get there; speed = {kind: effort an hour}. Returns the houses whose goods
## have all come.
static func carry(t: float, carriers: Dictionary, eff: Callable, cart_ok: Callable, speed: Dictionary) -> Array:
	clock = t
	var done := []
	var still := []
	for ld in loads:                                          # loads arrive; the carrier walks back empty
		if float(ld.arrive) > t:
			still.append(ld)
			continue
		if list.has(str(ld.house)):
			var w: Dictionary = list[str(ld.house)]
			var came: Dictionary = w.get_or_add("came", {})
			came[str(ld.good)] = int(came.get(str(ld.good), 0)) + int(ld.n)
			if supplied(str(ld.house)):
				done.append(str(ld.house))
	loads = still
	for id in list:                                           # in the order the houses were approved
		var w: Dictionary = list[id]
		var want := wanting(str(id))
		if want.is_empty():
			continue
		var e := float(eff.call(str(id)))
		w["why"] = "" if not is_inf(e) else str(cfg.words.no_way)
		if is_inf(e):
			continue
		var C: Dictionary = carriers.get(int(w.get("town", 0)), {})
		for g in want:
			var left := int(want[g])
			for kind in ["cart", "mule", "porter"]:
				if kind == "cart" and not bool(cart_ok.call(str(id))):
					continue
				for i in int(C.get(kind, 0)):
					if left <= 0:
						break
					var cid := "%d/%s:%d" % [int(w.get("town", 0)), kind, i]
					if float(busy.get(cid, -1.0)) > t:
						continue
					var room := LiveFish.load_of("person" if kind == "porter" else kind, str(g))
					var n := mini(room, left)
					var h := e / maxf(1.0, float(speed.get("person" if kind == "porter" else kind, 2400.0)))
					loads.append({"id": next_id, "house": str(id), "town": int(w.get("town", 0)), "good": str(g), "n": n, "who": "person" if kind == "porter" else kind,
						"carrier": cid, "left": t, "arrive": t + h, "back": t + 2.0 * h, "eff": e})
					next_id += 1
					busy[cid] = t + 2.0 * h
					left -= n
	if not done.is_empty():
		version += 1
	return done


## The upgrade is called off (or the house is gone): the goods set aside go back, loads on the way turn back.
## Returns {good: n} to put back in the town's stock.
static func call_off(id: String) -> Dictionary:
	var back := {}
	if not list.has(id):
		return back
	var w: Dictionary = list[id]
	for g in w.get("need", {}):
		back[g] = int(w.need[g])
	loads = loads.filter(func(ld): return str(ld.house) != id)
	finish(id)
	return back


## Words for the card: "4 of 10 stone, 2 of 6 wood carried".
static func carried_words(id: String) -> String:
	if not list.has(id):
		return ""
	var w: Dictionary = list[id]
	var parts := []
	for g in w.get("need", {}):
		parts.append("%d of %d %s" % [int(w.get("came", {}).get(g, 0)), int(w.need[g]), str(g)])
	if parts.is_empty():
		return ""
	return str(cfg.words.carried) % ", ".join(parts)



static func along_or(p: PackedVector2Array, a: Vector2, b: Vector2, u: float) -> Vector2:
	return BoatRoutes.along(p, u).at if p.size() >= 2 else a.lerp(b, u)
