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
		"grow_t": 0.0, "due": 0, "food": 0, "moved": 0, "level": 1, "points": 0, "perks": []}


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
		if OS.get_cmdline_user_args().has("--nostore"):          # START1: a new town begins with nothing, as before (to compare the two)
			cfg.founding.store = {"stone": 0, "wood": 0}
		on = bool(cfg.on)


static func is_well(kind: String) -> bool:
	if cfg.is_empty():
		ready()
	return on and kind == str(cfg.well)


## B1 (v1.186): a piazzetta, a small square the player draws. It has a piazza and no well.
static func is_piazzetta(kind: String) -> bool:
	ready()
	return on and bool(cfg.get("piazzetta", {}).get("on", false)) and kind == str(cfg.piazzetta.kind)


## Does this placed thing carry a piazza (levelled, walled, paved, fronted by plots)? A well or a piazzetta.
static func has_piazza(kind: String) -> bool:
	return is_well(kind) or is_piazzetta(kind) or is_second(kind)


## B4 (v1.190): a second well of a town: its own kind of placed thing. It has a piazza and gives water, but it
## founds no town: it is never one of wells().
static func is_second(kind: String) -> bool:
	ready()
	return on and kind == str(cfg.get("second_well", {}).get("kind", "second_well"))


## B4: the founded town whose well is nearest to `at` within second_well.near metres: {"index": its well's
## place in services, "town": its id, "dist"} or {} (also when the rule is off). `same` = a test the game
## gives: are these two spots on the same island?
static func second_for(at: Vector2, services: Array, same := Callable()) -> Dictionary:
	ready()
	var Z: Dictionary = cfg.get("second_well", {})
	var best := {}
	if not on or not bool(Z.get("on", false)):
		return best
	for i in wells(services):
		var w: Vector2 = services[i].at
		var d := w.distance_to(at)
		if d < 0.5 or d > float(Z.near) or (same.is_valid() and not bool(same.call(w, at))):
			continue
		if best.is_empty() or d < float(best.dist):
			best = {"index": i, "town": int(services[i].get("town", 0)), "dist": d}
	return best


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
		if on_piazza(services[i].at, at):
			return i
	return piazzetta_at(at, services)                        # B2: or the piazzetta that holds it


## B2: the piazzetta (its place in `services`) whose paving holds this spot, or -1.
static func piazzetta_at(at: Vector2, services: Array) -> int:
	ready()
	if not bool(cfg.piazzetta.get("stalls", true)):          # the off switch: a piazzetta holds no market
		return -1
	for i in services.size():
		var s: Dictionary = services[i]
		if is_piazzetta(str(s.kind)) and not s.has("site") and s.has("piazza_poly") and Geometry2D.is_point_in_polygon(at, s.piazza_poly):
			return i
	return -1


## B2: the market a stall at `at` belongs to: "" = its town's main piazza, else the key of the piazzetta
## it stands on. Each market has its own list of selling caps (market.gd).
static func market_of(at: Vector2, services: Array) -> String:
	var i := piazzetta_at(at, services)
	return "" if i < 0 else _rkey(services[i].at)


## The town a house belongs to: the nearest well. -1 when there is none.
static func town_of(at: Vector2, services: Array, known := []) -> int:   # (O15: known = its wells, where many ask one after the other)
	var best := -1
	var bd := INF
	for i in (known if not known.is_empty() else wells(services)):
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
		return "A stall can only stand in a town's piazza or on a piazzetta: click on the paved ground."
	if is_piazzetta(str(services[t].kind)):                   # B2: anywhere on the paving, clear of its edge
		if PiazzaShape.edge_dist(services[t].piazza_poly, at) > -pad:
			return "Too near the edge of the piazzetta: click a little further in."
		return ""
	var d := (services[t].at as Vector2).distance_to(at)
	if d < float(cfg.well_keep) + pad:
		return "Too close to the well: leave room to draw water."
	if d > rim(services[t].at, ((at - (services[t].at as Vector2)) as Vector2).angle()) - pad:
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
		var grown := radius_at(services[i].at) - float(cfg.piazza_radius)   # L2: a bigger piazza pushes its fronting ring out
		if d >= float(F.from) + grown and d <= float(F.to) + grown and d < bd:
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


## May this placed thing be deleted? A well with stalls in its piazza may not.
static func remove_check(index: int, services: Array) -> String:
	if index < 0 or index >= services.size() or not is_well(str(services[index].kind)):
		return ""
	for s in services:
		if is_stall(str(s.kind)) and town_at(s.at, services) == index:
			return "Delete the stalls on its piazza first."
		if fronts(str(s.kind)) and front_town(s.at, services) == index:
			return "Delete the %s on its piazza first." % str(s.kind).replace("_", " ")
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


# ---- L2: piazza size (towns.json piazza) ----

static var shapes := {}                    # follow-on B: "x,z" of a well -> its piazza's outline (PackedVector2Array), when it is not round
static var well_r := {}                 # "x,z" of a well -> its piazza's radius, where the player enlarged it


static func _rkey(at: Vector2) -> String:
	return "%d,%d" % [int(round(at.x * 10.0)), int(round(at.y * 10.0))]


## The radius of the piazza round the well at `at` (the usual one unless it was enlarged).
static func radius_at(at: Vector2) -> float:
	ready()
	return float(well_r.get(_rkey(at), cfg.piazza_radius))


## The game tells the rules how big each well's piazza is (plot_field, at each refresh).
static func set_radii(services: Array) -> void:
	well_r = {}
	shapes = {}
	for s in services:
		if has_piazza(str(s.kind)) and s.has("piazza_r"):
			well_r[_rkey(s.at)] = float(s.piazza_r)
		if has_piazza(str(s.kind)) and s.has("piazza_poly"):
			shapes[_rkey(s.at)] = PackedVector2Array(s.piazza_poly)


## The outline of the piazza round the well at `at`, or an empty array when it is round.
static func shape_of(at: Vector2) -> PackedVector2Array:
	return shapes.get(_rkey(at), PackedVector2Array())


static func set_shape(at: Vector2, poly: PackedVector2Array) -> void:
	shapes[_rkey(at)] = poly


## How far from the well the piazza's edge is in the direction of angle `a` (the radius when round).
static func rim(at: Vector2, a: float) -> float:
	var sh := shape_of(at)
	return radius_at(at) if sh.is_empty() else PiazzaShape.rim(sh, at, a)


## Is `p` on the piazza round the well at `at` (within `extra` metres of it)?
static func on_piazza(at: Vector2, p: Vector2, extra := 0.0) -> bool:
	var sh := shape_of(at)
	if sh.is_empty():
		return at.distance_to(p) <= radius_at(at) + extra
	return PiazzaShape.edge_dist(sh, p) <= extra


static func area_of(r: float) -> int:
	return int(round(PI * r * r))


## The next size up from radius `r`: {"r", "stone", "coin"}, or {} at the largest.
static func next_size(r: float) -> Dictionary:
	ready()
	var sizes: Array = cfg.piazza.sizes
	for i in sizes.size():
		if float(sizes[i].r) > r + 0.01:
			return sizes[i]
	return {}


## The share (0 to 1) of a piazza's edge with a building at it: the edge is cut into
## cfg.piazza.sectors slices; a slice is fronted when one of `points` (the middles of houses
## and placed buildings) lies in it, between the rim and front_within metres beyond.
static func fronted(at: Vector2, r: float, points: Array) -> float:
	ready()
	var n := int(cfg.piazza.sectors)
	var hit := {}
	for p in points:
		var v: Vector2 = (p as Vector2) - at
		var d := v.length()
		if d >= r - 1.0 and d <= r + float(cfg.piazza.front_within):
			hit[int(floor(fposmod(v.angle(), TAU) / TAU * n)) % n] = true
	return float(hit.size()) / float(n)


## Does the piazza count for a town level asking `want` square metres? Size, and enough of
## its edge fronted by buildings.
## B3: the piazza area a town level is judged by: the main piazza plus every piazzetta of the town (and, with
## B4, a second well's piazza), not only the largest. `others` = their areas in m². With piazza.total off it
## is the main piazza alone, as before v1.189. Returns {"total", "n": piazzettas counted, "extra": their m²}.
static func piazza_total(main: int, others: Array) -> Dictionary:
	ready()
	var extra := 0.0
	var n := 0
	if bool(cfg.piazza.get("total", true)):
		for a in others:
			extra += float(a)
			n += 1
	return {"total": main + int(round(extra)), "n": n, "extra": int(round(extra))}


## B3: the town's piazza space in words, for the town card.
static func piazza_words(counts: Dictionary) -> String:
	if int(counts.get("piazzettas", 0)) <= 0:
		return "Piazza: %d m²" % int(counts.get("piazza_area", 0))
	var n := int(counts.piazzettas)
	return "Piazzas: %d m² in all (main piazza %d m², %d piazzetta%s %d m²)" % [int(counts.piazza_area), int(counts.get("piazza_main", 0)), n, "" if n == 1 else "s", int(counts.get("piazzetta_area", 0))]


static func piazza_counts(area: int, share: float, want: int) -> bool:
	ready()
	return want <= 0 or not bool(cfg.piazza.counts) or (area >= want and share >= float(cfg.piazza.front_share) - 0.0001)


## The piazza's outline as a polygon (for keeping houses out), `extra` metres wider.
static func piazza(at: Vector2, extra := 0.0) -> Array:
	ready()
	var sh := shape_of(at)
	if not sh.is_empty():                                     # follow-on B: its own outline
		return Array(PiazzaShape.grown(sh, extra))
	var out := []
	var r := (radius_at(at) + extra) / cos(PI / 12.0)
	for k in 12:
		out.append(at + Vector2(cos(TAU * k / 12.0), sin(TAU * k / 12.0)) * r)
	return out


# ---- G8: town levels, development points and perks (towns.json town_levels, perks) ----

## The level (1 to 5) a town with these families and buildings has earned. `counts` =
## {"families": n, "l2": houses at level 2 or more, "l3": at level 3 or more, ...}; `kinds` =
## {building kind: true} for what stands in the town. Each level also needs every level below.
static func level_for(counts: Dictionary, kinds: Dictionary) -> int:
	ready()
	var L: Array = cfg.town_levels.levels
	var lv := 1
	for i in range(1, L.size()):
		if not level_missing(i + 1, counts, kinds).is_empty():
			break
		lv = i + 1
	return lv


## What is still missing for `level`, as plain lines (empty = everything is there).
static func level_missing(level: int, counts: Dictionary, kinds: Dictionary) -> Array:
	return level_wants(level, counts, kinds).map(func(w): return w.words)


## GOAL2: the same as numbers, one for each thing that is still missing: {"id", "have", "want", "words"}. id: "families", "l2" to "l5" (houses at that level or more), "piazza" (m²; "front": [share of its edge
## built on, share asked], in hundredths, when that is short), "portoro", "landmark" ("kind": the building that is asked for). The town's panel and the goal box both read this.
static func level_wants(level: int, counts: Dictionary, kinds: Dictionary) -> Array:
	ready()
	var L: Array = cfg.town_levels.levels
	if level < 2 or level > L.size():
		return []
	var W: Dictionary = L[level - 1]
	var out := []
	# overnight 2: houses at each level, not families
	for k in [["families", "families", "famil%s"], ["l2", "level2", "house%s at level 2 or more"], ["l3", "level3", "house%s at level 3 or more"], ["l4", "level4", "house%s at level 4 or more"], ["l5", "level5", "house%s at level 5"]]:
		var want := int(W.get(k[1], 0))
		var have := int(counts.get(k[0], 0))
		if have < want:
			var plural := ("" if want == 1 else "s") if str(k[2]).begins_with("house") else ("y" if want == 1 else "ies")
			out.append({"id": k[0], "have": have, "want": want, "words": "%d %s (now %d)" % [want, str(k[2]) % plural, have]})
	var area := int(counts.get("piazza_area", 0))
	var share := float(counts.get("piazza_front", 0.0))
	if not piazza_counts(area, share, int(W.get("piazza", 0))):   # L2
		var ask := int(round(float(cfg.piazza.front_share) * 100.0))
		var built := int(round(share * 100.0))
		var one := {"id": "piazza", "have": area, "want": int(W.piazza)}
		if not piazza_counts(int(W.piazza), share, int(W.piazza)):   # (just short of it is never written as enough)
			built = mini(built, ask - 1)
			one["front"] = [built, ask]
		if int(counts.get("piazzettas", 0)) > 0:               # B3: the total, and the main piazza's edge
			one["words"] = "%d m² of piazza in all, the main piazza %d%% built round (now %d m², %d%%)" % [int(W.piazza), ask, area, built]
		else:
			one["words"] = "a piazza of %d m², %d%% built round (now %d m², %d%%)" % [int(W.piazza), ask, area, built]
		out.append(one)
	if int(W.get("portoro", 0)) > 0 and Origins.luxury_on() and int(counts.get("portoro", 0)) < int(W.portoro):   # X2
		out.append({"id": "portoro", "have": int(counts.get("portoro", 0)), "want": int(W.portoro), "words": "%d pieces of Portoro for the fountain (now %d)" % [int(W.portoro), int(counts.get("portoro", 0))]})
	if W.has("landmark") and not (bool(W.landmark.get("faith", false)) and GameStart.heathens()):   # HEATHEN1
		var found := false
		for kind in W.landmark.kinds:
			found = found or kinds.has(kind)
		if not found:
			out.append({"id": "landmark", "have": 0, "want": 1, "kind": str(W.landmark.kinds[0]), "words": str(W.landmark.name)})
	return out


## GOAL2: a town at the highest level with every goal reached: the day it came there, so that the goal box says so on that day only.
static func note_top(b: Dictionary, goals: int, today: int) -> void:
	ready()
	if not b.has("top_day") and int(b.get("level", 1)) >= (cfg.town_levels.levels as Array).size() and int(b.get("goal", 0)) >= goals:
		b["top_day"] = today


## Raise a town's book to the level it has earned (a town never drops a level). Each new level
## gives one development point. Returns the levels gained.
static func raise(b: Dictionary, counts: Dictionary, kinds: Dictionary) -> int:
	ready()
	var lv := level_for(counts, kinds)
	var gained := maxi(0, lv - int(b.get("level", 1)))
	if gained > 0:
		b["level"] = lv
		b["points"] = int(b.get("points", 0)) + gained * int(cfg.town_levels.points_per_level)
	return gained


## X2: the Portoro the levels from `from_level` + 1 up to `to_level` use up (0 when the rule is off).
static func level_portoro(from_level: int, to_level: int) -> int:
	ready()
	if not Origins.luxury_on():
		return 0
	var L: Array = cfg.town_levels.levels
	var n := 0
	for lv in range(from_level + 1, mini(to_level, L.size()) + 1):
		n += int(L[lv - 1].get("portoro", 0))
	return n


static func level_name(level: int) -> String:
	ready()
	return str(cfg.town_levels.levels[clampi(level, 1, (cfg.town_levels.levels as Array).size()) - 1].name)


static func perk(id: String) -> Dictionary:
	ready()
	for p in cfg.perks.list:
		if str(p.id) == id:
			return p
	return {}


## Spend one development point of this book on a perk. "" or why not.
static func take_perk(b: Dictionary, id: String) -> String:
	if perk(id).is_empty():
		return "There is no such perk."
	if (b.get("perks", []) as Array).has(id):
		return "This town already has that."
	if int(b.get("points", 0)) < 1:
		return "No development point to spend: the town earns one with each new level."
	b["points"] = int(b.points) - 1
	(b.perks as Array).append(id)
	return ""


## A number the town's perks change. Keys ending in "_factor" multiply (start 1.0); every other
## key adds up (start 0.0). `tid` -1 = the active town.
static func effect(key: String, tid := -1) -> float:
	ready()
	var factor := key.ends_with("_factor")
	var v := 1.0 if factor else 0.0
	if not cfg.has("perks"):
		return v
	for id in book(tid).get("perks", []):
		var e: Dictionary = perk(str(id)).get("effects", {})
		if e.has(key):
			v = v * float(e[key]) if factor else v + float(e[key])
	return v


## Extra families each trade's house supplies in this town: {trade: add} (perk keys "yield:<trade>").
static func yields(tid := -1) -> Dictionary:
	ready()
	var out := {}
	for id in book(tid).get("perks", []):
		var e: Dictionary = perk(str(id)).get("effects", {})
		for k in e:
			if str(k).begins_with("yield:"):
				out[str(k).trim_prefix("yield:")] = int(out.get(str(k).trim_prefix("yield:"), 0)) + int(e[k])
	return out


## A cost in goods with this town's perks taken off (perk keys "less:<good>"; never below 0).
static func trim(cost: Dictionary, tid := -1) -> Dictionary:
	var out := cost.duplicate()
	for g in cost:
		out[g] = maxi(0, int(cost[g]) - int(effect("less:" + str(g), tid)))
	return out


## The lines of the town panel: level, what the next one needs, perks held and open.
static func level_lines(b: Dictionary, counts: Dictionary, kinds: Dictionary) -> String:
	ready()
	var lv := int(b.get("level", 1))
	var n := (cfg.town_levels.levels as Array).size()
	var t := "Town level %d of %d: %s." % [lv, n, level_name(lv)]
	# overnight 2: the houses it is counted by
	t += "\nHouses at level 2 or more: %d; level 3+: %d; level 4+: %d; level 5: %d. Families: %d." % [int(counts.get("l2", 0)), int(counts.get("l3", 0)), int(counts.get("l4", 0)), int(counts.get("l5", 0)), int(counts.get("families", 0))]
	if counts.has("piazza_area") and bool(cfg.piazza.counts):   # L2
		t += "\n%s, buildings round %d%% of %s edge." % [piazza_words(counts), int(round(float(counts.get("piazza_front", 0.0)) * 100.0)), "the main piazza's" if int(counts.get("piazzettas", 0)) > 0 else "its"]
	if lv < n:
		var miss := level_missing(lv + 1, counts, kinds)
		t += "\nNext, %s: %s." % [level_name(lv + 1), "everything is there" if miss.is_empty() else "still needs " + ";\n   ".join(PackedStringArray(miss))]
	var held := PackedStringArray()
	for id in b.get("perks", []):
		held.append(str(perk(str(id)).get("name", id)))
	t += "\nPerks: %s. Development points to spend: %d." % [", ".join(held) if not held.is_empty() else "none yet", int(b.get("points", 0))]
	return t

