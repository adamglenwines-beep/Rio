class_name Works
extends RefCounted
## S1: works (rules only, no drawing). A works is a placed building that turns stored goods
## into other stored goods each rent day: the mill grinds grain into flour. Numbers and the
## list of works: data/works.json. (The lime kiln of M4 has its own rules in lime.gd.)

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
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/works.json"))


## Is this kind of placed building a works?
static func is_works(kind: String) -> bool:
	ready()
	return cfg.works.has(kind)


## One day at a town's works. stock = the town's stock (changed here); kept = the kinds of
## the town's finished buildings (one entry each); limits, reserves = the town's own (P4).
## Each works takes its `takes` goods and adds its `makes` goods, unless the town already holds
## keep_most of what it makes (or the town's own limit), or an input is short.
## Returns {kind: {n, made: {good: n}, used: {good: n}, idle, why}} for each kind the town has.
static func day(stock: Dictionary, kept: Array, limits := {}, reserves := {}) -> Dictionary:
	ready()
	var out := {}
	if not bool(cfg.on):
		return out
	for kind in cfg.works:
		var n := kept.count(kind)
		if n <= 0:
			continue
		var W: Dictionary = cfg.works[kind]
		var r := {"n": n, "made": {}, "used": {}, "idle": 0, "why": ""}
		for i in n:
			var why := ""
			for g in W.makes:
				var most := int(limits.get(g, W.keep_most)) if Limits.on else int(W.keep_most)
				if int(stock.get(g, 0)) + int(W.makes[g]) > most:
					why = "the town holds enough %s (%d; it stops at %d)" % [g, int(stock.get(g, 0)), most]
			if why == "":
				for g in W.takes:
					if Limits.usable(reserves, g, int(stock.get(g, 0))) < int(W.takes[g]):
						why = "no %s (it takes %d a day)" % [g, int(W.takes[g])]
						break
			if why != "":
				r.idle += 1
				r.why = why
				continue
			for g in W.takes:
				stock[g] = int(stock.get(g, 0)) - int(W.takes[g])
				r.used[g] = int(r.used.get(g, 0)) + int(W.takes[g])
			for g in W.makes:
				stock[g] = int(stock.get(g, 0)) + int(W.makes[g])
				r.made[g] = int(r.made.get(g, 0)) + int(W.makes[g])
		out[kind] = r
	return out
