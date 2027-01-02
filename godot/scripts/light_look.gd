class_name LightLook
extends RefCounted
## DEMO-LIGHT2 (2 Jan 2027): the two switches on the Light tab of Menu, Graphics: the colour handling (Filmic or ACES) and far haze tinted by
## the sky. Words and numbers: data/light_tab.json. Where they stand is the player's (user://light_look.json), never in a saved game.
## Both start as the game had them until now (main.gd _apply_lighting), so nothing looks different until he changes them.

const FILE := "user://light_look.json"
static var cfg := {}
static var tone := "filmic"
static var haze := false


static func ready() -> void:
	if not cfg.is_empty():
		return
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/light_tab.json"))
	tone = str(cfg.tone.start)
	haze = bool(cfg.haze.start)
	if FileAccess.file_exists(FILE):
		var d = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if d is Dictionary:
			if (cfg.tone.choices as Dictionary).has(str(d.get("tone", ""))):
				tone = str(d.tone)
			haze = bool(d.get("haze", haze))


static func write() -> void:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"tone": tone, "haze": haze}))


## Puts both on the world's environment.
static func apply(env: Environment) -> void:
	ready()
	env.tonemap_mode = Environment.TONE_MAPPER_ACES if tone == "aces" else Environment.TONE_MAPPER_FILMIC
	env.fog_aerial_perspective = float(cfg.haze.haze_on) if haze else 0.0


static func set_tone(t: String, env: Environment) -> void:
	ready()
	tone = t
	write()
	if env != null:
		apply(env)


static func set_haze(on: bool, env: Environment) -> void:
	ready()
	haze = on
	write()
	if env != null:
		apply(env)
