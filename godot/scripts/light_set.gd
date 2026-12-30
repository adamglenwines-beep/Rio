class_name LightSet
extends RefCounted
## LOOK1 (Adam, 28 Dec 2026): the light by day, set by the player with sliders. LOOK4 (29 Dec): ten of them, and three sets: morning, noon, late
## afternoon. Here: where they stand and what they do to the light's numbers; no drawing. The panel: light_sliders.gd. Numbers and words: data/light.json.
## main.gd asks in _apply_time: sun_way(), over() and haze(). They come on top of the light the hour gives, so they do not touch what Menu, Graphics
## sets, and nothing is written into the materials. While every slider is at 0 all three hand back exactly what they were given.
## How much each set counts follows the hour (weights()), never the height the sun was moved to. Between two sets the sliders themselves glide.
## Where the sliders stand is the player's, not the town's: user://light.json, never in a saved game. Start words, for that run only:
## --sliders=sun:20,late.haze:-100,all.warm:30 (a slider without a set: noon)   and --sliders=none (as delivered).
## LIGHT1 (30 Dec 2026): the game's own light is no longer all 0. The one before it: before (Test tools "Light: before 30 December"; --oldlight).
## LIGHT3 (30 Dec): touches: what the game adds to the sliders at some hours of its own (data/light.json), also to four numbers that have no slider: how
## much rose is taken out of the shade, and the sea's own colours. The light of v1.559 to v1.563 is kept as well: first (Test tools; --light559).

const FILE := "user://light.json"
static var cfg := {}
static var at := {}                       # set -> slider -> -100 to 100
static var old := false                   # he looks at the light as delivered
static var before := false                # he looks at the light of before 30 December, whatever the sliders say; not kept for the next time
static var first := false                 # LIGHT3: he looks at the light of v1.559, the first new one; as before: not kept
static var keeps := true                  # false: a run with --sliders, nothing is written


static func ready() -> void:
	if not cfg.is_empty():
		return
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/light.json"))
	at = own()
	before = "--oldlight" in OS.get_cmdline_user_args()
	first = not before and "--light559" in OS.get_cmdline_user_args()
	read()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sliders="):
			keeps = false
			old = false
			at = own()
			for one in a.trim_prefix("--sliders=").split(",", false):
				say(one)


## One start word: "sun:20", "late.sun:20" or "all.sun:20".
static func say(one: String) -> void:
	var which := one.get_slice(":", 0)
	var sets: Array = ["noon"]
	if "." in which:
		sets = cfg.sets if which.get_slice(".", 0) == "all" else [which.get_slice(".", 0)]
		which = which.get_slice(".", 1)
	for s in sets:
		put(which, float(one.get_slice(":", 1)), s)


static func own() -> Dictionary:
	return sound(cfg.own)


## Three sets of ten numbers from anything: what is missing or no number is as delivered. Six numbers without sets (LOOK1, v1.511 to v1.533) are the noon set.
static func sound(d: Variant) -> Dictionary:
	var out := {}
	var flat: bool = d is Dictionary and not cfg.sets.any(func(s): return d.has(s))
	for s in cfg.sets:
		var from = null
		if d is Dictionary:
			from = (d if s == "noon" else null) if flat else d.get(s)
		out[s] = {}
		for k in cfg.order:
			var v = from.get(k) if from is Dictionary else null
			out[s][k] = clampf(float(v if v is float or v is int else cfg.own[s][k]), -100.0, 100.0)
	return out


static func put(which: String, v: float, s := "noon") -> void:
	if at.has(s) and at[s].has(which):
		at[s][which] = clampf(v, -100.0, 100.0)


static func moved() -> bool:
	return at != own()


## The sliders the picture is drawn with now.
static func now() -> Dictionary:
	ready()
	if before:
		return sound(cfg.before)
	if first:
		return sound(cfg.first)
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


## One line for a report: every slider in words, only those not as delivered.
static func told(d := at) -> String:
	ready()
	var out := PackedStringArray()
	for s in cfg.sets:
		var one := PackedStringArray()
		for k in cfg.order:
			if d[s][k] != float(cfg.own[s][k]):
				one.append("%s %+d" % [k, roundi(d[s][k])])
		if not one.is_empty():
			out.append("%s: %s" % [s, ", ".join(one)])
	return "; ".join(out)


# ---------------------------------------------------------------- what they do

## The sine of the height the clock gives the sun: 0 at 6 am and 6 pm, 1 at noon.
static func height(hour: float) -> float:
	return sin((hour - 6.0) / 12.0 * PI)


## How much each set counts at this hour, 0 to 1. Noon counts as it did when it was the only one; before and after it the other two take over, and both
## are gone before the first lamp is lit. At night nothing counts.
static func weights(hour: float) -> Dictionary:
	ready()
	var up := height(hour)
	var noon := smoothstep(float(cfg.from), float(cfg.to), up)
	var side := (1.0 - noon) * smoothstep(float(cfg.night.from), float(cfg.night.to), up)
	var early := fposmod(hour, 24.0) < 12.0
	return {"morning": side if early else 0.0, "noon": noon, "late": 0.0 if early else side}


## The set that belongs to this hour (at night: the one that is nearer).
static func set_of(hour: float) -> String:
	if weights(hour).noon >= 0.5:
		return "noon"
	return "morning" if fposmod(hour, 24.0) < 12.0 else "late"


## LIGHT3: how much a touch counts at this hour: it comes from its first hour to its second and goes from its third to its fourth.
static func touch_weight(t: Dictionary, hour: float) -> float:
	var h := fposmod(hour, 24.0)
	return smoothstep(float(t.hours[0]), float(t.hours[1]), h) * (1.0 - smoothstep(float(t.hours[2]), float(t.hours[3]), h))


## The sliders as they work at this hour, -1 to 1: the sets laid over each other, and the touches of the hour. {} = nothing is moved.
static func mix(hour: float) -> Dictionary:
	var sets := now()
	var w := weights(hour)
	var out := {}
	var any := false
	for k in cfg.order:
		var v := 0.0
		for s in w:
			v += float(sets[s][k]) * w[s] / 100.0
		out[k] = v
		any = any or v != 0.0
	if not (before or first):
		for t: Dictionary in cfg.touches:
			var much := touch_weight(t, hour)
			if much > 0.0:
				any = true
				for k in t.add:
					out[k] = clampf(float(out.get(k, 0.0)) + float(t.add[k]) * much / 100.0, -1.0, 1.0)
	return out if any else {}


## Towards the sun: the same way round, only higher or lower. dir: where the clock puts it (one long).
static func sun_way(dir: Vector3, hour: float) -> Vector3:
	var v: float = mix(hour).get("high", 0.0)
	if v == 0.0:
		return dir
	var H: Dictionary = cfg.effect.high
	var was := rad_to_deg(asin(clampf(dir.y, -1.0, 1.0)))
	var end := was + float(H.up) if v > 0.0 else minf(was, maxf(was * float(H.down), float(H.least)))
	var high := deg_to_rad(lerpf(was, end, absf(v)))
	var flat := Vector2(dir.x, dir.z).normalized() * cos(high)
	return Vector3(flat.x, sin(high), flat.y)


## The light of this hour (Look.shade_at) with the sliders on top. fill_tint: over the colour of the light from the far side; contrast, bright: times
## the picture's own.
static func over(sh: Dictionary, hour: float) -> Dictionary:
	var v := mix(hour)
	if v.is_empty():
		return sh
	var E: Dictionary = cfg.effect
	var out := sh.duplicate()
	out.sun = float(sh.sun) * pow(float(E.sun), v.sun)
	out.sun_colour = (sh.sun_colour as Color) * _tint(E.warm, v.warm)
	var less := pow(float(E.shade), -v.shade)
	for k in ["ambient", "fill", "bounce"]:
		out[k] = float(sh[k]) * less
	out.fill_tint = _tint(E.blue, v.blue) * _tint(E.rose, v.get("rose", 0.0))
	out.shade_colour = (sh.shade_colour as Color) * (out.fill_tint as Color)
	out.colour = float(sh.colour) * pow(float(E.colour), v.colour)
	out.contrast = pow(float(E.contrast), v.contrast)
	out.bright = pow(float(E.bright), v.bright)
	out.strength = float(sh.strength) * (1.0 + v.corner * (float(E.corner) - 1.0 if v.corner > 0.0 else 1.0))
	return out


## LIGHT3: how strong and how bright the sea's own colours are at this hour, and how far its deep is pushed to blue (1, 1, 0 = as in data/water.json).
## main_land.gd gives them to the sea.
const SEA := Vector3(1.0, 1.0, 0.0)
static func sea(hour: float) -> Vector3:
	var v := mix(hour)
	return Vector3(pow(float(cfg.effect.sea), v.get("sea", 0.0)), pow(float(cfg.effect.sea_bright), v.get("sea_bright", 0.0)), v.get("sea_blue", 0.0))


static func sea_colour(c: Color, by: Vector3, deep := false) -> Color:
	if by == SEA:
		return c
	var l := c.srgb_to_linear()
	var grey := l.r * 0.2126 + l.g * 0.7152 + l.b * 0.0722
	var one := func(x: float) -> float: return maxf(0.0, (grey + (x - grey) * by.x) * by.y)
	var blue := _tint(cfg.effect.sea_blue, by.z if deep else 0.0)
	return Color(one.call(l.r) * blue.r, one.call(l.g) * blue.g, one.call(l.b) * blue.b).linear_to_srgb()


static func _tint(two: Array, v: float) -> Color:
	var c: Array = two[0 if v >= 0.0 else 1]
	return Color.WHITE.lerp(Color(c[0], c[1], c[2]), absf(v))


## The haze of this hour (Environment.fog_density) with its slider on top.
static func haze(density: float, hour: float) -> float:
	var v: float = mix(hour).get("haze", 0.0)
	return density + v * float(cfg.effect.haze) if v > 0.0 else density * (1.0 + v)
