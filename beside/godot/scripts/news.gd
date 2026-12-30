extends RefCounted
## AHOY1 (30 Dec 2026): good news that waits for a click. Rules only: what there is to tell, where it is and since which day; news_buttons.gd draws it. Numbers and kinds: data/news.json.
## Other good news: a kind in that file, and one line where it happens:
##   preload("res://scripts/news.gd").tell("land", "land:giannutri", at, "Giannutri")
## (Used by preload, without a class_name, so that no checkout has to be imported anew for it.)

static var cfg := {}
static var list: Array = []              # [{"kind", "key", "at": Vector2, "line": the second line, "day": the day it came}], oldest first
static var fresh: Array = []             # the keys that are new since the buttons last looked: these ring and show their words


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/news.json"))


## Something good has happened there. The same key twice is one button.
static func tell(kind: String, key: String, at: Vector2, line := "") -> void:
	ready()
	if not cfg.kinds.has(kind) or has(key):
		return
	list.append({"kind": kind, "key": key, "at": at, "line": line, "day": Records.today})
	fresh.append(key)


static func has(key: String) -> bool:
	return list.any(func(e): return str(e.key) == key)


## Its second line says something else now (nothing happens when the button is gone).
static func say(key: String, line: String) -> void:
	for e in list:
		if str(e.key) == key:
			e.line = line


static func drop(key: String) -> void:
	list = list.filter(func(e): return str(e.key) != key)
	fresh.erase(key)


## What nobody clicked for so many sunrises goes.
static func tidy() -> void:
	if not list.is_empty():
		ready()
		list = list.filter(func(e): return Records.today - int(e.day) < int(cfg.sunrises))


static func reset() -> void:
	list = []
	fresh = []


static func to_save() -> Array:
	return list


## A loaded game: its buttons stand there again, without bell or words.
static func from_save(d) -> void:
	list = d if d is Array else []
	fresh = []
