class_name Origins
extends RefCounted
## M1 (depth run): stone remembers where it came from. Rules only; the kinds and the
## plain-words account are in data/stone.json. Stone stays ONE good: this only keeps, beside a
## stock of stone, how much of it came from where: a "heap" = {origin: pieces}. A town's heap
## is book.stone_from; a founding site's is site.stone_from; a boat's is cargo.stone_from.

static var cfg := {}
static var on: bool:
	get:
		ready()
		return bool(cfg.on)
	set(v):
		ready()
		cfg.on = v


## M2: do buildings show the stone they are made of? (Test tools: "Local materials")
static var looks: bool:
	get:
		ready()
		return bool(cfg.on) and bool(cfg.get("looks", {}).get("on", false))
	set(v):
		ready()
		cfg.looks.on = v


## M2: what to multiply a stone-coloured surface by so it takes an origin's colour: the kind's
## colour against plain stone's, mixed in by `mix` (0 = no change).
static func tint(origin: String, mix: float) -> Color:
	var c := colour(origin)
	var p := colour("plain")
	return Color(1, 1, 1).lerp(Color(c.r / p.r, c.g / p.g, c.b / p.b), clampf(mix, 0.0, 1.0))


static var force_slate := false   # for pictures (--allslate)

## M2: the roof a building gets on the day it is built: "slate" if its town holds slate.
static func roof_for(book: Dictionary) -> String:
	if not looks:
		return "tile"
	if force_slate:
		return "slate"
	return "slate" if roofing(heap(book)) >= int(cfg.looks.get("slate_least", 1)) else "tile"


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/stone.json"))


## The heap kept in a book (or a site, or a cargo): made if it is not there.
static func heap(holder: Dictionary) -> Dictionary:
	if not holder.has("stone_from"):
		holder["stone_from"] = {}
	return holder.stone_from


static func total(h: Dictionary) -> int:
	var n := 0
	for k in h:
		n += int(h[k])
	return n


## The ordinary stone of an island (by its name), or "plain".
static func of_island(island: String) -> String:
	ready()
	return str(cfg.islands.get(island, "plain"))


## What a quarry gives: `spot` = the origin of the stone spot its house is by ("" = none),
## `island` = the island's name, `count` = how many pieces that spot has given before this one.
## A rare kind comes only every rare_every-th piece.
static func quarried(spot: String, island: String, count: int) -> String:
	ready()
	if spot == "" or not cfg.kinds.has(spot):
		return of_island(island)
	if bool(cfg.kinds[spot].get("rare", false)) and (count + 1) % int(cfg.rare_every) != 0:
		return of_island(island)
	return spot


## Put `n` pieces of an origin on a heap.
static func add(h: Dictionary, origin: String, n: int) -> void:
	if n > 0:
		h[origin] = int(h.get(origin, 0)) + n


## Take `n` pieces off a heap: every origin gives its share, the biggest heaps first when the
## shares do not divide. Returns what was taken, {origin: pieces} (less than n if the heap is short).
static func take(h: Dictionary, n: int) -> Dictionary:
	var out := {}
	var all := total(h)
	n = mini(n, all)
	if n <= 0:
		return out
	var keys: Array = h.keys()
	keys.sort_custom(func(a, b): return int(h[a]) > int(h[b]) or (int(h[a]) == int(h[b]) and str(a) < str(b)))
	var left := n
	for k in keys:
		var share := int(floor(float(int(h[k])) * float(n) / float(all)))
		out[k] = share
		left -= share
	for k in keys:                                             # the odd pieces, from the biggest heaps
		if left <= 0:
			break
		if int(out[k]) < int(h[k]):
			out[k] = int(out[k]) + 1
			left -= 1
	for k in keys:
		h[k] = int(h[k]) - int(out[k])
		if int(h[k]) <= 0:
			h.erase(k)
		if int(out[k]) <= 0:
			out.erase(k)
	return out


## X2: is the luxury-stone rule on (Portoro for the fountain and the church)?
static func luxury_on() -> bool:
	ready()
	return on and bool(cfg.get("luxury", {}).get("on", false))


## X2: how many pieces of a building's stone must be the luxury stone (0 = none).
static func luxury_for(kind: String) -> int:
	if not luxury_on():
		return 0
	return int(cfg.luxury.buildings.get(kind, 0))


## X2: how many pieces of the luxury stone a town holds.
static func luxury_held(book: Dictionary) -> int:
	if not luxury_on():
		return 0
	settle_book(book)
	return int(heap(book).get(str(cfg.luxury.origin), 0))


## X2: take up to `n` pieces of one origin off a town's heap (the caller takes them off the
## stock). Returns how many were taken.
static func take_of(book: Dictionary, origin: String, n: int) -> int:
	if not on or n <= 0:
		return 0
	settle_book(book)
	var h := heap(book)
	var k := mini(n, int(h.get(origin, 0)))
	if k > 0:
		h[origin] = int(h[origin]) - k
		if int(h[origin]) <= 0:
			h.erase(origin)
	return k


## Put everything of one heap (or of what take() returned) on another.
static func pour(parts: Dictionary, onto: Dictionary) -> void:
	for k in parts:
		add(onto, str(k), int(parts[k]))


## Move `n` pieces from one heap to another. Returns what moved.
static func move(from: Dictionary, to: Dictionary, n: int) -> Dictionary:
	var parts := take(from, n)
	pour(parts, to)
	return parts


## Make a heap add up to `stock`: pieces nobody accounted for are of `origin`; pieces that went
## without being taken are taken now (by share). Called after anything that changes a stock
## without saying where the stone came from or went.
static func settle(h: Dictionary, stock: int, origin: String) -> void:
	var have := total(h)
	if stock > have:
		add(h, origin, stock - have)
	elif stock < have:
		take(h, have - stock)


## The origin most of a heap is of ("" for an empty one).
static func main(h: Dictionary) -> String:
	var best := ""
	for k in h:
		if best == "" or int(h[k]) > int(h[best]) or (int(h[k]) == int(h[best]) and str(k) < best):
			best = str(k)
	return best


## Has a heap any stone that can roof a house (slate)?
static func roofing(h: Dictionary) -> int:
	ready()
	var n := 0
	for k in h:
		if bool(cfg.kinds.get(k, {}).get("roof", false)):
			n += int(h[k])
	return n


static func name_of(origin: String) -> String:
	ready()
	return str(cfg.kinds.get(origin, cfg.kinds.plain).name)


static func colour(origin: String) -> Color:
	ready()
	var c: Array = cfg.kinds.get(origin, cfg.kinds.plain).colour
	return Color(c[0], c[1], c[2])


## "40 Capraia dark stone, 12 Palmaria grey stone, 3 Portoro" (biggest first), or "none".
static func words(h: Dictionary) -> String:
	var keys: Array = h.keys().filter(func(k): return int(h[k]) > 0)
	if keys.is_empty():
		return "none"
	keys.sort_custom(func(a, b): return int(h[a]) > int(h[b]) or (int(h[a]) == int(h[b]) and str(a) < str(b)))
	var parts := PackedStringArray()
	for k in keys:
		parts.append("%d %s" % [int(h[k]), name_of(str(k))])
	return ", ".join(parts)


## A town book's heap made to add up to its stone stock (stone that came in unaccounted is the
## town's own: book.stone_origin). Does nothing when origins are off.
static func settle_book(book: Dictionary) -> void:
	if on and book.has("stock"):
		settle(heap(book), int(book.stock.get("stone", 0)), str(book.get("stone_origin", "plain")))


## A town is about to spend `n` stone (the caller takes it off the stock): what it is made of.
static func spend(book: Dictionary, n: int) -> Dictionary:
	if not on:
		return {}
	settle_book(book)
	return take(heap(book), n)


## A town is about to gain `n` stone of an origin (the caller adds it to the stock).
static func gain(book: Dictionary, origin: String, n: int) -> void:
	if on:
		settle_book(book)
		add(heap(book), origin, n)


## The same for a heap of parts ({origin: pieces}).
static func gain_parts(book: Dictionary, parts: Dictionary) -> void:
	if on:
		settle_book(book)
		pour(parts, heap(book))
