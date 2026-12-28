class_name Lime
extends RefCounted
## M4: lime (rules only, no drawing). A lime kiln burns stone with wood into lime, a stored
## good; a home moving up to level 2 needs lime for its plaster. Numbers: data/lime.json.

static var cfg := {}
static var on: bool:
	get:
		ready()
		return bool(cfg.on)
	set(v):
		ready()
		cfg.on = v


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/lime.json"))


## What a home moving up to `level` needs on top of households.json's cost ({} when off).
static func upgrade_extra(level: int) -> Dictionary:
	ready()
	if not bool(cfg.on):
		return {}
	return cfg.upgrade.get(str(level), {})


## The whole cost of moving up to `level`: households.json's, plus the lime.
static func with_lime(cost: Dictionary, level: int) -> Dictionary:
	var extra := upgrade_extra(level)
	if extra.is_empty() or cost.is_empty():
		return cost
	var out := cost.duplicate()
	for g in extra:
		out[g] = int(out.get(g, 0)) + int(extra[g])
	return out


## Is a house of this level bare stone (no lime plaster yet)?
static func bare(level: int) -> bool:
	ready()
	return bool(cfg.on) and level <= int(cfg.bare_up_to)


## One day at a town's kilns. stock = the town's stock (changed here); kilns = how many it has;
## limits, reserves = the town's own (P4). Each kiln burns kiln.stone stone with kiln.wood wood
## into kiln.lime lime, while the town holds less than keep_most lime (or its own limit on lime).
## Returns {made, stone, wood, idle: kilns that did not burn, why: "" or the reason in words}.
static func burn(stock: Dictionary, kilns: int, limits := {}, reserves := {}) -> Dictionary:
	ready()
	var out := {"made": 0, "stone": 0, "wood": 0, "idle": 0, "why": ""}
	if not bool(cfg.on) or kilns <= 0:
		return out
	var K: Dictionary = cfg.kiln
	var most := int(limits.get("lime", cfg.keep_most)) if Limits.on else int(cfg.keep_most)
	for i in kilns:
		var why := ""
		if int(stock.get("lime", 0)) + int(K.lime) > most:
			why = "the town held enough lime"                # N16: no number: the card shows the limit as it is now, this line is about yesterday
		elif Limits.usable(reserves, "stone", int(stock.get("stone", 0))) < int(K.stone):
			why = "no stone to burn (a kiln takes %d a day)" % int(K.stone)
		elif Limits.usable(reserves, "wood", int(stock.get("wood", 0))) < int(K.wood):
			why = "no wood to fire it (a kiln takes %d a day)" % int(K.wood)
		if why != "":
			out.idle += 1
			out.why = why
			continue
		stock["stone"] = int(stock.get("stone", 0)) - int(K.stone)
		stock["wood"] = int(stock.get("wood", 0)) - int(K.wood)
		stock["lime"] = int(stock.get("lime", 0)) + int(K.lime)
		out.made += int(K.lime)
		out.stone += int(K.stone)
		out.wood += int(K.wood)
	return out
