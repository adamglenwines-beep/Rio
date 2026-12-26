class_name WaterLine
## Plan W1 (v1.207): no house plots beyond the water line. Rules and words only: no drawing, no mouse.
## The measure itself is the water need's (scripts/households.gd, house_efforts): this file only says
## what counts as in reach, which band a spot is in, and what to tell the player.

static var cfg := {}
static var off := false               # flag --nowaterline

static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/water_line.json"))


static func on() -> bool:
	ready()
	return bool(cfg.on) and not off


## The water need's own numbers.
static func reach() -> float:
	Households.ready()
	return float(Households.cfg.needs.water.reach)


static func kinds() -> Array:
	Households.ready()
	return Households.cfg.needs.water.from


## May a plot be suggested where the nearest water is this much effort away?
static func in_reach(effort: float) -> bool:
	return effort <= reach()


## 0 = in reach, 1 = in reach but near the limit, 2 = beyond the line.
static func band(effort: float) -> int:
	ready()
	if effort > reach():
		return 2
	return 1 if effort > reach() * float(cfg.amber_from) else 0


static func band_name(b: int) -> String:
	return ["in", "edge", "out"][clampi(b, 0, 2)]


static func colour(b: int) -> Color:
	ready()
	var a: Array = cfg.colours[band_name(b)]
	return Color(a[0], a[1], a[2], a[3])


## The hover line for a lane stretch whose nearest water is `effort` away.
static func say(effort: float) -> String:
	ready()
	if is_inf(effort):
		return str(cfg.words.cut)
	return str(cfg.words[band_name(band(effort))]).replace("{n}", str(roundi(effort))).replace("{lim}", str(roundi(reach())))


## The towns that have water of their own: {town id: true}. A town with none is not limited.
static func towns_with_water(services: Array) -> Dictionary:
	var out := {}
	var from := kinds()
	for s in services:
		if from.has(str(s.get("kind", ""))) and not s.has("site"):
			out[int(s.get("town", 0))] = true
	return out


## Which of these spots lose their plot: [{"town", "effort"}] in, the indexes of those beyond the line out.
static func beyond(spots: Array, watered: Dictionary) -> Array:
	var out := []
	for i in spots.size():
		if watered.has(int(spots[i].town)) and not in_reach(float(spots[i].effort)):
			out.append(i)
	return out
