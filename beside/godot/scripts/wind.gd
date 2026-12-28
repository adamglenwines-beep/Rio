class_name Wind
extends RefCounted
## T2: the one wind of the whole game. Rules only, nothing here draws. It blows the way the big waves run (data/water.json), so that sea and
## sails agree; numbers in data/wind.json.

static var cfg := {}
static var _way := Vector2.ZERO
static var _for := "-"                 # the sea it was worked out for


static func numbers() -> Dictionary:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/wind.json"))
	return cfg


## Where it blows to, as a direction on the ground (x, z), one long.
static func way() -> Vector2:
	numbers()
	Sea.numbers()
	var sea := Sea.preset if Sea.preset != "" else str(Sea.cfg.get("preset", ""))
	if sea != _for or _way == Vector2.ZERO:
		_for = sea
		var deg := float(cfg.way)
		var waves: Array = Sea.cfg.get("presets", {}).get(sea, {}).get("waves", Sea.cfg.get("waves", []))
		if bool(cfg.with_waves) and not waves.is_empty():
			var big: Array = waves[0]
			for w in waves:
				if float(w[2]) > float(big[2]):
					big = w
			deg = float(big[0])
		var a := deg_to_rad(deg + float(cfg.turn))
		_way = Vector2(sin(a), -cos(a))                          # (as sea.gd counts the waves' directions)
	return _way


## How strong it is at a place just now: 1 on the whole, a little more and less as it breathes. clock: seconds.
static func gust(at: Vector2, clock: float) -> float:
	var G: Dictionary = numbers().gust
	var a := (at.x + at.y * 0.7) / float(G.metres) * TAU
	return 1.0 + float(G.amount) * (0.65 * sin(clock * TAU / float(G.seconds[0]) + a) + 0.35 * sin(clock * TAU / float(G.seconds[1]) + a * 2.3))
