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
	version += 1


static func has(id: String) -> bool:
	return list.has(id)


## The work starts on a house, paid for: it takes cfg.days game days.
static func start(id: String, level: int, town: int) -> void:
	ready()
	list[id] = {"level": level, "left": float(cfg.days), "town": town}
	version += 1


## Is the work on this house finished?
static func done(id: String) -> bool:
	return list.has(id) and float(list[id].left) <= 0.0


## Time passes (`days` game days). Returns the houses whose work has just finished.
static func tick(days: float) -> Array:
	var out := []
	for id in list:
		var w: Dictionary = list[id]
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
	return list.duplicate(true)


static func from_save(d) -> void:
	reset()
	if d is Dictionary:
		for id in d:
			list[str(id)] = {"level": int(d[id].level), "left": float(d[id].left), "town": int(d[id].get("town", 0))}
