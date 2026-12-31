class_name GameStart
extends RefCounted
## START1 (30 Dec 2026, Adam: "Game settings at start, similar to how manor lords does it"): what the player chose when this game began. Rules only: nothing is drawn here.
## The choices are the rows of data/game_start.json; Calm, Normal and Hard each fill them in, and any other mix is "My own".
## They belong to one game: they are saved with it, and a new game begins as `next` says and else as the usual card, never as the last game did (reset() is in NewGame.forget).

static var cfg := {}
static var now := {}                       # this game: row -> choice
static var next := {}                      # what the game about to begin was given on the screen; reset() takes it


static func _read() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/game_start.json"))


static func ready() -> void:
	_read()
	if now.is_empty():
		now = usual()


## The choices of a card.
static func card(key: String) -> Dictionary:
	_read()
	for c in cfg.cards:
		if str(c.key) == key:
			return (c.set as Dictionary).duplicate()
	return {}


static func usual() -> Dictionary:
	_read()
	return card(str(cfg.usual))


## Which card these choices are, "" = none of them: My own.
static func card_of(what: Dictionary) -> String:
	ready()
	for c in cfg.cards:
		if (cfg.rows as Array).all(func(r): return str(what.get(r.key, "")) == str(c.set[r.key])):
			return str(c.key)
	return ""


static func name_of(what: Dictionary) -> String:
	var k := card_of(what)
	for c in cfg.cards:
		if str(c.key) == k:
			return str(c.name)
	return str(cfg.own.name)


## What stands in the file for this choice of a row: {"key", "name", ...}.
static func choice(row: String, what := {}) -> Dictionary:
	ready()
	var W: Dictionary = now if what.is_empty() else what
	for r in cfg.rows:
		if str(r.key) == row:
			for c in r.choices:
				if str(c.key) == str(W.get(row, "")):
					return c
	return {}


## Any set of choices made whole: what is missing or unknown is as on the usual card.
static func whole(what) -> Dictionary:
	var out := usual()
	if what is Dictionary:
		for r in cfg.rows:
			if (r.choices as Array).any(func(c): return str(c.key) == str(what.get(r.key, ""))):
				out[r.key] = str(what[r.key])
	return out


## A game begins (NewGame.forget): as was chosen for it, else as the program was started for (--begin=, for scripted games and for a game on another land), else the usual.
static func reset() -> void:
	ready()
	now = whole(next) if not next.is_empty() else whole(from_flag())
	next = {}


static func to_save() -> Dictionary:
	ready()
	return now.duplicate()


static func from_save(d) -> void:
	ready()
	now = whole(d)


# ---- the program's start: --begin=calm, or --begin=supplies:double,wells:any ----

static func mine(arg: String) -> bool:
	return arg.begins_with("--begin=")


static func flag_of(what: Dictionary) -> String:
	var k := card_of(what)
	return "--begin=" + (k if k != "" else ",".join((cfg.rows as Array).map(func(r): return "%s:%s" % [r.key, what[r.key]])))


static func from_flag() -> Dictionary:
	for a in OS.get_cmdline_user_args():
		if mine(a):
			return read(a.trim_prefix("--begin="))
	return {}


static func read(words: String) -> Dictionary:
	ready()
	var out := card(words)
	if out.is_empty():
		for w in words.split(",", false):
			out[w.get_slice(":", 0)] = w.get_slice(":", 1)
	return whole(out)


# ---- what the rows do ----

## The stone and wood the first town begins with.
static func store(what := {}) -> Dictionary:
	var S := Founding.store()
	var k := float(choice("supplies", what).get("times", 1.0))
	for g in S:
		S[g] = int(round(int(S[g]) * k))
	return S


## May a well stand on other ground than a spring?
static func anywhere() -> bool:
	ready()
	return str(now.wells) == "any"


## ROUGH1: are there days with a rough sea, when ships wait?
static func rough_sea() -> bool:
	ready()
	return str(now.get("sea", "")) != "none"


## HEATHEN1: a game without Faith? What falls away then: Households.asks, Towns.level_wants, Approval.
static func heathens() -> bool:
	ready()
	return str(now.get("faith", "")) == "none"
