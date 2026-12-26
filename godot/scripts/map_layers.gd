class_name MapLayers
extends RefCounted
## Overnight 5 (v1.159): which map layers are shown (the Map layers button). State only; numbers and
## names in data/map_layers.json. `version` goes up on every change, so drawing code can follow it.

static var cfg := {}
static var on := {}
static var version := 0


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/map_layers.json"))
		on = (cfg.layers as Dictionary).duplicate()


static func shown(layer: String) -> bool:
	ready()
	if quiet and clean_on() and (cfg.clean.layers as Array).has(layer):
		return false                                          # v1.282: a clean view while no building tool is chosen
	return bool(on.get(layer, true))


## v1.282: is the layer ticked in the Map layers menu (whether or not the clean view hides it just now)?
static func ticked(layer: String) -> bool:
	ready()
	return bool(on.get(layer, true))


## v1.282, the clean view (data/map_layers.json clean): with no building tool chosen, the resource rings, signs and
## round icons and the spring rings are not drawn, so the town is seen as it is. `quiet` = no tool chosen (the field says).
static var quiet := false
static var clean := -1
static func clean_on() -> bool:
	ready()
	if clean < 0:
		clean = 1 if bool(cfg.get("clean", {}).get("on", false)) else 0
		var args := OS.get_cmdline_user_args()
		if args.has("--cleanview"):
			clean = 1
		if args.has("--nocleanview"):
			clean = 0
	return clean == 1


static func set_clean(v: bool) -> void:
	clean = 1 if v else 0
	version += 1


static func set_quiet(q: bool) -> void:
	if q != quiet:
		quiet = q
		version += 1


static func set_layer(layer: String, show: bool) -> void:
	ready()
	on[layer] = show
	version += 1
