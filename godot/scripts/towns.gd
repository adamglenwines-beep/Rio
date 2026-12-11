class_name Towns
## Towns (W1): the well is the heart of a town. Rules only, nothing drawn here.
## A placed well founds a town with a piazza round it; stalls go only in a piazza and belong to
## that town; the well's look follows the town's families. Numbers in data/towns.json.

static var cfg := {}
static var on := true
static var look := 0                    # 0 = the look follows the families; 1 to 5 = shown as that look (Test tools)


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


## May this placed thing be taken away? A well with stalls in its piazza may not.
static func remove_check(index: int, services: Array) -> String:
	if index < 0 or index >= services.size() or not is_well(str(services[index].kind)):
		return ""
	for s in services:
		if is_stall(str(s.kind)) and town_at(s.at, services) == index:
			return "Take the stalls in its piazza away first."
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
