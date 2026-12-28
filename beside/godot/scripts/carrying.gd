class_name Carrying
extends RefCounted
## C1: what carrying on land is made of: how many mules a stable has and carts a shed, how steep a cart can go, what a good weighs, which mules are given to one building. Numbers: data/carrying.json.
## Who carries what, and when, is not here: the live carriers do it, crate by crate (who_carries.gd, live_day.gd). O11 step 8 took out the day's sum of carrying work that was here before.

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/carrying.json"))


static func weight(good: String) -> float:
	ready()
	return float(cfg.weights.get(good, cfg.weights.default))


## M1: is this kind of building a mule stable, and how many mules live in one?
static func is_stable(kind: String) -> bool:
	return stable_mules(kind) > 0


static func stable_mules(kind: String) -> int:
	ready()
	var S: Dictionary = cfg.get("stables", {"mule_stable": int(cfg.mules_per_stable)})
	return int(S[kind]) if S.has(kind) and kind != "about" else 0


## The mules of a town with these built stables (their kinds).
static func mules_of(kinds: Array) -> int:
	var n := 0
	for k in kinds:
		n += stable_mules(str(k))
	return n


static func carts(sheds: int) -> int:
	ready()
	return sheds * int(cfg.carts_per_shed)


## Mules plan C1: a building's key for a lock: a house by its id, a placed thing by where it stands.
static func key_house(id) -> String:
	return "h:" + str(id)


static func key_service(at: Vector2) -> String:
	return "s:%d,%d" % [int(round(at.x * 10.0)), int(round(at.y * 10.0))]


## How many mules are locked, by a town's book (book.mule_locks = {key: n}).
static func locked_count(book: Dictionary) -> int:
	var n := 0
	for k in book.get("mule_locks", {}):
		n += int(book.mule_locks[k])
	return n


## Lock one more mule to a building (steps +1) or free one (-1). `mules` = all the town has. Returns how
## many are locked to it now. A mule is only locked while one roams free.
static func lock(book: Dictionary, key: String, steps: int, mules: int) -> int:
	ready()
	if not book.has("mule_locks"):
		book["mule_locks"] = {}
	var now := int(book.mule_locks.get(key, 0))
	var free := mules - locked_count(book)
	var next := clampi(now + steps, 0, now + maxi(0, free))
	if next <= 0:
		book.mule_locks.erase(key)
	else:
		book.mule_locks[key] = next
	return maxi(0, next)


## The locks that still hold: only for buildings that still stand (`keys` = {key: true}), and never more
## than the town's mules (a stable taken away frees the last locked first). The others are dropped from the book.
static func drop_locks(book: Dictionary, keys: Dictionary, mules: int) -> void:
	var left := mules
	var L: Dictionary = book.get("mule_locks", {})
	for k in L.keys():
		var n := mini(int(L[k]), left) if keys.has(k) else 0
		if n <= 0:
			L.erase(k)
			continue
		L[k] = n
		left -= n


## The most of a stored good that may wait at a maker's (`a_day` = what the house makes a day).
static func queue_most(a_day: int) -> int:
	ready()
	return a_day * int(cfg.queue_days)
