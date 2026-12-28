class_name LightSet
extends RefCounted
## LOOK1 (Adam, 28 Dec 2026): the light by day, set by the player with six sliders. Here: where they stand and what they do to the light's numbers;
## no drawing. The panel: light_sliders.gd. Numbers and words: data/light.json. main.gd asks twice, in _apply_time: over() and haze().
## They come on top of the light the hour gives, so they do not touch what Menu, Graphics sets, and nothing is written into the materials.
## While every slider is at 0 both hand back exactly what they were given.
## Where the sliders stand is the player's, not the town's: user://light.json, never in a saved game. Start words, for that run only:
## --sliders=sun:20,haze:-100   and --sliders=none (as delivered).

const FILE := "user://light.json"
static var cfg := {}
static var at := {}                       # slider -> -100 to 100
static var old := false                   # he looks at the light as delivered
static var keeps := true                  # false: a run with --sliders, nothing is written


static func ready() -> void:
	if not cfg.is_empty():
		return
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/light.json"))
	at = own()
	read()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sliders="):
			keeps = false
			old = false
			at = own()
			for one in a.trim_prefix("--sliders=").split(",", false):
				put(one.get_slice(":", 0), float(one.get_slice(":", 1)))


static func own() -> Dictionary:
	return sound(cfg.own)


## Six numbers from anything: what is missing or no number is as delivered.
static func sound(d: Variant) -> Dictionary:
	var out := {}
	for k in cfg.order:
		var v = d.get(k) if d is Dictionary else null
		out[k] = clampf(float(v if v is float or v is int else cfg.own[k]), -100.0, 100.0)
	return out


static func put(which: String, v: float) -> void:
	if at.has(which):
		at[which] = clampf(v, -100.0, 100.0)


static func moved() -> bool:
	return at != own()


## The sliders the picture is drawn with now.
static func now() -> Dictionary:
	ready()
	return own() if old else at


## His sliders from the last time. Not after the game's own light has become another: they were set on top of the old one.
static func read() -> void:
	if not FileAccess.file_exists(FILE):
		return
	var js := JSON.new()
	if js.parse(FileAccess.get_file_as_string(FILE)) == OK and js.data is Dictionary and js.data.get("own") is Dictionary and sound(js.data.own) == own():
		at = sound(js.data.get("at"))
		old = js.data.get("old") == true and moved()


static func write() -> void:
	if not keeps:
		return
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"at": at, "own": own(), "old": old}, " "))


## One line for a report: the six in words, only those not as delivered.
static func told(d := at) -> String:
	ready()
	var out := PackedStringArray()
	for k in cfg.order:
		if d[k] != float(cfg.own[k]):
			out.append("%s %+d" % [k, roundi(d[k])])
	return ", ".join(out)


# ---------------------------------------------------------------- what they do

## How much of it there is with the sun this high (0 at 6 am and 6 pm, 1 at noon). Mornings, evenings and nights keep their own light.
static func share(hgt: float) -> float:
	ready()
	return smoothstep(float(cfg.from), float(cfg.to), hgt)


## The light of this hour (Look.shade_at) with the sliders on top. fill_tint: over the colour of the light from the far side.
static func over(sh: Dictionary, hgt: float) -> Dictionary:
	var v := now()
	var w := share(hgt) / 100.0
	if w <= 0.0 or v.values().all(func(x): return x == 0.0):
		return sh
	var E: Dictionary = cfg.effect
	var out := sh.duplicate()
	out.sun = float(sh.sun) * pow(float(E.sun), v.sun * w)
	out.sun_colour = (sh.sun_colour as Color) * _tint(E.warm, v.warm * w)
	var less := pow(float(E.shade), -v.shade * w)
	for k in ["ambient", "fill", "bounce"]:
		out[k] = float(sh[k]) * less
	out.fill_tint = _tint(E.blue, v.blue * w)
	out.shade_colour = (sh.shade_colour as Color) * (out.fill_tint as Color)
	out.colour = float(sh.colour) * pow(float(E.colour), v.colour * w)
	return out


static func _tint(two: Array, v: float) -> Color:
	var c: Array = two[0 if v >= 0.0 else 1]
	return Color.WHITE.lerp(Color(c[0], c[1], c[2]), absf(v))


## The haze of this hour (Environment.fog_density) with its slider on top.
static func haze(density: float, hgt: float) -> float:
	var v: float = now().haze * share(hgt) / 100.0
	return density + v * float(cfg.effect.haze) if v > 0.0 else density * (1.0 + v)
