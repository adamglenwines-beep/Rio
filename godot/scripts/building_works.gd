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
	BuildLive.reset()
	version += 1


static func has(id: String) -> bool:
	return list.has(id)


## The work starts on a house, paid for: it takes cfg.days game days. at = where it stands.
static func start(id: String, level: int, town: int, need := {}, coin := 0, at := Vector2.ZERO) -> void:
	ready()
	var n := {}                                                # U2: what must be carried there first
	for g in need:
		if int(need[g]) > 0:
			n[str(g)] = int(need[g])
	list[id] = {"level": level, "left": float(cfg.days), "town": town, "need": n, "coin": coin, "why": "", "key": BuildLive.order(town, "up", id, at, n) if BuildLive.on() and not n.is_empty() else ""}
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


## The house has moved up: the work and the scaffolding go, and what was brought is built in.
static func finish(id: String) -> void:
	if list.has(id):
		BuildLive.used(str(list[id].get("key", "")))
		list.erase(id)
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
	BuildLive.rekey(moved)


static func to_save() -> Dictionary:
	return {"list": list.duplicate(true), "live": BuildLive.to_save()}


static func from_save(d) -> void:
	reset()
	if not (d is Dictionary):
		return
	var L: Dictionary = d.get("list", d) if d.has("list") else d   # a v1.222 save kept the list alone
	for id in L:
		var w: Dictionary = L[id]
		list[str(id)] = {"level": int(w.level), "left": float(w.left), "town": int(w.get("town", 0)), "need": w.get("need", {}), "coin": int(w.get("coin", 0)), "why": str(w.get("why", "")), "key": str(w.get("key", ""))}
	BuildLive.from_save(d.get("live", null))


# ---- Live goods plan U2 (v1.227): the materials are carried to the house before the builders start ----
# On approval the town's goods for the upgrade are set aside (taken from the stock, so nothing else can spend them). O11 step 6: the town's own live carriers bring them (BuildLive; "key" = its order there);
# until then this file had carriers and a clock of its own. The building time of U1 runs only once everything has come.

## What has come to this house so far: {good: n}.
static func came(id: String) -> Dictionary:
	if not list.has(id):
		return {}
	var key := str(list[id].get("key", ""))
	return BuildLive.orders[key].came if BuildLive.orders.has(key) else list[id].get("need", {})


## Has everything this house needs come?
static func supplied(id: String) -> bool:
	return list.has(id) and BuildLive.supplied(str(list[id].get("key", "")))


## Words for the card: "4 of 10 stone, 2 of 6 wood carried".
static func carried_words(id: String) -> String:
	if not list.has(id):
		return ""
	var w: Dictionary = list[id]
	var there := came(id)
	var parts := []
	for g in w.get("need", {}):
		parts.append("%d of %d %s" % [int(there.get(g, 0)), int(w.need[g]), str(g)])
	if parts.is_empty():
		return ""
	return str(cfg.words.carried) % ", ".join(parts)
