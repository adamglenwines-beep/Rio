class_name Calm
extends RefCounted
## Live goods plan W1 (v1.225): calm water behind breakwalls. Rules only. From a boat's spot, look out over the water
## in `rays` directions as far as `look_m`: a direction is open when it reaches that far without meeting land or a
## breakwall (piers on posts do not block the view). The share of open directions gives three steps: open, half
## sheltered, calm. Boats in calmer water unload and load faster. Numbers and words in data/calm.json.

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/calm.json"))


static func on() -> bool:
	ready()
	return bool(cfg.on)


## The share (0 to 1) of directions from `at` that look out to open sea. `blocked` = (Vector2) -> true where land or
## a breakwall stands.
static func open_share(at: Vector2, blocked: Callable) -> float:
	ready()
	var n := int(cfg.rays)
	var far := float(cfg.look_m)
	var step := float(cfg.step_m)
	var open := 0
	for k in n:
		var d := Vector2.from_angle(TAU * float(k) / float(n))
		var clear := true
		var t := step
		while t <= far:
			if bool(blocked.call(at + d * t)):
				clear = false
				break
			t += step
		if clear:
			open += 1
	return float(open) / float(maxi(1, n))


## The step for a share of open directions: "open", "half" or "calm".
static func band(share: float) -> String:
	ready()
	if share <= float(cfg.calm_below):
		return "calm"
	if share <= float(cfg.half_below):
		return "half"
	return "open"


## How much faster a boat unloads and loads in this water than in open water (open water is the time the game had
## before v1.225, so no harbour loses by it).
static func speed(b: String) -> float:
	ready()
	return float(cfg.speed.get(b, 1.0))


## Hours a fishing boat takes to unload before its catch is ashore.
static func unload_h(b: String) -> float:
	ready()
	return float(cfg.unload_h) / speed(b)


static func words(b: String) -> String:
	ready()
	return str(cfg.words.get(b, ""))
