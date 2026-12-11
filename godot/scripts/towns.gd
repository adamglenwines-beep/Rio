class_name Towns
## Towns (W1): the well is the heart of a town. Rules only, nothing drawn here.
## A placed well founds a town with a piazza round it; stalls go only in a piazza and belong to
## that town; the well's look follows the town's families. Numbers in data/towns.json.

static var cfg := {}
static var on := true
static var look := 0                    # 0 = the look follows the families; 1 to 5 = shown as that look (Test tools)

## F1: every town keeps its own book: purse, stock, goals, arrival clock, settlers and the food
## they brought. A book is a plain Dictionary, found by the town's number (its id). The id is
## written on the town's well ("town") and on every house and placed thing that belongs to it.
## `active` is the town the top bar shows. Book 0 always exists: it is the first town (and the
## only one on test grounds with no wells).
static var books := {}
static var active := 0
static var _next := 1


## Start again: one empty book, number 0, for the first town.
static func reset_books() -> void:
	books = {}
	_next = 1
	active = 0
	books[0] = _blank(0)


static func _blank(id: int) -> Dictionary:
	return {"id": id, "name": "", "at": Vector2.ZERO, "placed": false, "founded": true, "from": -1,
		"purse": 0, "stock": {}, "goal": 0, "goals": "goals", "last_rent": 0, "last_upkeep": 0, "kept": [], "rent_days": 0,
		"grow_t": 0.0, "due": 0, "food": 0, "moved": 0}


## The book of town `id` (-1 or an unknown number = the active town's).
static func book(id := -1) -> Dictionary:
	if books.is_empty():
		reset_books()
	if id < 0 or not books.has(id):
		id = active if books.has(active) else 0
	return books[id]


## A well has been placed at `at`: the book it gets. The first well takes book 0 (the first
## town, with the starting purse already in it); every later one gets a new, empty book, not
## founded yet if it starts as a construction site. `from` = the town that founds it.
static func open_book(at: Vector2, name: String, founded: bool, from := -1) -> int:
	if books.is_empty():
		reset_books()
	var b: Dictionary = books[0]
	if bool(b.placed):
		b = _blank(_next)
		_next += 1
		b.goals = "goals_later"
		books[int(b.id)] = b
	b.placed = true
	b.at = at
	b.name = name
	b.founded = founded
	b.from = from
	return int(b.id)


## A well was taken away again: its book goes (book 0 is only emptied of its place).
static func close_book(id: int) -> void:
	if id == 0 or not books.has(id):
		if books.has(0):
			books[0].placed = false
		return
	books.erase(id)
	if active == id:
		active = 0


## The towns' numbers, in order. `founded_only` leaves out towns still being founded.
static func ids(founded_only := true) -> Array:
	if books.is_empty():
		reset_books()
	var out := []
	for id in books:
		if not founded_only or bool(books[id].founded):
			out.append(id)
	out.sort()
	return out


## The next town after the active one, for the top bar's switch.
static func next_active() -> int:
	var l := ids()
	var i := l.find(active)
	active = int(l[(i + 1) % l.size()]) if not l.is_empty() else 0
	return active


## A name for a town founded at `at`: the nearest named place within `name_within` metres
## (`places`: [{"at": Vector2, "label": String}]), or "Town N".
static func name_for(at: Vector2, places: Array, n: int) -> String:
	ready()
	var best := ""
	var bd := float(cfg.get("name_within", 40.0))
	for p in places:
		var d := (p.at as Vector2).distance_to(at)
		if d < bd:
			bd = d
			best = str(p.label)
	return best if best != "" else "Town %d" % n


## The town (id) of the well nearest `at` in a straight line, among the wells given by
## `services`; `with_sites` counts towns still being founded too. -1 when there is none.
static func nearest_id(at: Vector2, services: Array, with_sites := false) -> int:
	ready()
	var best := -1
	var bd := INF
	for s in services:
		if str(s.kind) != str(cfg.well) or (s.has("site") and not with_sites):
			continue
		var d := (s.at as Vector2).distance_to(at)
		if d < bd:
			bd = d
			best = int(s.get("town", 0))
	return best


## The well of town `id` in `services` (its place in that list), or -1.
static func well_of(id: int, services: Array) -> int:
	ready()
	for i in services.size():
		if str(services[i].kind) == str(cfg.well) and int(services[i].get("town", 0)) == id:
			return i
	return -1


## The look of every well from each town's own count of families (F1): {well's place in
## services: 1 to 5}. `counts`: {town id: families}.
static func looks_by(services: Array, counts: Dictionary) -> Dictionary:
	var out := {}
	for i in wells(services):
		out[i] = look_for(int(counts.get(int(services[i].get("town", 0)), 0)))
	return out


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/towns.json"))
		on = bool(cfg.on)


static func is_well(kind: String) -> bool:
	ready()
	return on and kind == str(cfg.well)


static func is_stall(kind: String) -> bool:
	ready()
	return on and (cfg.stalls as Array).has(kind)


## The wells among the placed services, as their places in that list.
static func wells(services: Array) -> Array:
	ready()
	var out := []
	for i in services.size():
		if is_well(str(services[i].kind)) and not services[i].has("site"):   # a site is not a town yet (T2)
			out.append(i)
	return out


## The town (its well's place in `services`) whose piazza holds this spot, or -1.
static func town_at(at: Vector2, services: Array) -> int:
	for i in wells(services):
		if (services[i].at as Vector2).distance_to(at) <= float(cfg.piazza_radius):
			return i
	return -1


## The town a house belongs to: the nearest well. -1 when there is none.
static func town_of(at: Vector2, services: Array) -> int:
	var best := -1
	var bd := INF
	for i in wells(services):
		var d := (services[i].at as Vector2).distance_to(at)
		if d < bd:
			bd = d
			best = i
	return best


## May this thing go here, as far as towns are concerned? "" or the reason not. `pad` = half
## the width of the thing's own base.
static func stall_check(kind: String, at: Vector2, services: Array, pad: float) -> String:
	if not is_stall(kind):
		return ""
	if wells(services).is_empty():
		return "Place a well first: a stall stands in a town's piazza, round its well."
	var t := town_at(at, services)
	if t < 0:
		return "A stall can only stand in a town's piazza: click on the paved ground round a well."
	var d := (services[t].at as Vector2).distance_to(at)
	if d < float(cfg.well_keep) + pad:
		return "Too close to the well: leave room to draw water."
	if d > float(cfg.piazza_radius) - pad:
		return "Too near the edge of the piazza: click a little closer to the well."
	return ""


## Does this kind front a piazza (G3: the osteria)? Such a building stands just outside the
## paved ring, facing the well (towns.json fronting).
static func fronts(kind: String) -> bool:
	ready()
	return on and (cfg.get("fronting", {}).get("kinds", []) as Array).has(kind)


## The well (its place in `services`) whose piazza a fronting building at `at` would face, or -1.
static func front_town(at: Vector2, services: Array) -> int:
	var F: Dictionary = cfg.get("fronting", {})
	var best := -1
	var bd := INF
	for i in wells(services):
		var d := (services[i].at as Vector2).distance_to(at)
		if d >= float(F.from) and d <= float(F.to) and d < bd:
			bd = d
			best = i
	return best


## May a fronting building go here? "" or the reason not.
static func front_check(kind: String, at: Vector2, services: Array) -> String:
	if not fronts(kind):
		return ""
	if wells(services).is_empty():
		return "Place a well first: this stands at the edge of a town's piazza."
	if front_town(at, services) < 0:
		return "This fronts a piazza: click just outside the paved ground round a well (%d to %d m from it)." % [int(cfg.fronting.from), int(cfg.fronting.to)]
	return ""


## May this placed thing be taken away? A well with stalls in its piazza may not.
static func remove_check(index: int, services: Array) -> String:
	if index < 0 or index >= services.size() or not is_well(str(services[index].kind)):
		return ""
	for s in services:
		if is_stall(str(s.kind)) and town_at(s.at, services) == index:
			return "Take the stalls in its piazza away first."
		if fronts(str(s.kind)) and front_town(s.at, services) == index:
			return "Take the %s on its piazza away first." % str(s.kind).replace("_", " ")
	return ""


## Families in each town: {well's place in services: families}. A family's house is named by
## where it stands ("x,z").
static func families(services: Array, fams: Array) -> Dictionary:
	var out := {}
	for i in wells(services):
		out[i] = 0
	for f in fams:
		var p := str(f.house).split(",")
		if p.size() != 2:
			continue
		var t := town_of(Vector2(float(p[0]), float(p[1])), services)
		if t >= 0:
			out[t] += 1
	return out


## The look (1 to 5) for a town of this many families.
static func look_for(n: int) -> int:
	ready()
	if look > 0:
		return clampi(look, 1, (cfg.levels as Array).size())
	var lv := 1
	for i in (cfg.look_families as Array).size():
		if n >= int(cfg.look_families[i]):
			lv = i + 1
	return clampi(lv, 1, (cfg.levels as Array).size())


## The look of every well: {well's place in services: 1 to 5}.
static func looks(services: Array, fams: Array) -> Dictionary:
	var out := {}
	var f := families(services, fams)
	for i in f:
		out[i] = look_for(int(f[i]))
	return out


## The piazza's outline as a polygon (for keeping houses out), `extra` metres wider.
static func piazza(at: Vector2, extra := 0.0) -> Array:
	ready()
	var out := []
	var r := (float(cfg.piazza_radius) + extra) / cos(PI / 12.0)
	for k in 12:
		out.append(at + Vector2(cos(TAU * k / 12.0), sin(TAU * k / 12.0)) * r)
	return out
