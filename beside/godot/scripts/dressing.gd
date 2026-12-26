class_name Dressing
## V2: the colour of a town's pots: the clay it digs. Numbers: data/dressing.json. (The pots that stood on piazzas, on their steps and round
## their wells by rule are gone since v1.355: Adam finds them clutter. The pots at house walls and on balconies are facade.gd's and house_plants.gd's.)

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/dressing.json"))


## The clay colour put on a pot's terracotta, or {} when that is switched off.
static func clay_slots(clay: Color) -> Dictionary:
	ready()
	if not bool(cfg.clay.on):
		return {}
	return {"Terracotta": clay, "TerracottaAged": clay.darkened(float(cfg.clay.aged))}
