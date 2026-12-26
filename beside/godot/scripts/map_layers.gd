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


## v1.282, the clean view (data/map_layers.json clean): with no building tool chosen, the resource and spring rings and their signs are
## not drawn, so the town is seen as it is. `quiet` = no tool chosen (the field says). v1.404: the round icons far off do not go by it.
## The tick is the player's, not the saved game's, so it is kept on its own, as the picture setting is (Quality).
const FILE := "user://map_layers.json"
static var quiet := false
static var clean := -1
static func clean_on() -> bool:
	ready()
	if clean < 0:
		clean = 1 if bool(cfg.get("clean", {}).get("on", false)) else 0
		if FileAccess.file_exists(FILE):
			var kept = JSON.parse_string(FileAccess.get_file_as_string(FILE))
			if kept is Dictionary and kept.has("clean"):
				clean = 1 if bool(kept.clean) else 0
		if OS.get_cmdline_user_args().has("--nocleanview"):
			clean = 0
	return clean == 1


static func set_clean(v: bool) -> void:
	clean = 1 if v else 0
	version += 1
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"clean": v}))


## v1.404: how far the round icons have come in (0 to 1) with the camera this many metres off.
static func icons_at(dist: float) -> float:
	ready()
	return smoothstep(float(cfg.icons_from), float(cfg.icons_full), dist)


## ... how large they are then: smaller with the island once they are full, so that they do not pile up on it.
static func icon_size(dist: float) -> float:
	ready()
	return clampf(float(cfg.icons_full) / maxf(dist, 1.0), float(cfg.icon_least), 1.0)


## ... and how much is left of the word signs, which go as the icons come.
static func signs_at(dist: float) -> float:
	ready()
	return 1.0 - smoothstep(float(cfg.signs_from), float(cfg.signs_gone), dist)


static func set_quiet(q: bool) -> void:
	if q != quiet:
		quiet = q
		version += 1


static func set_layer(layer: String, show: bool) -> void:
	ready()
	on[layer] = show
	version += 1
