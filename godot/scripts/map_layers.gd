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
	return bool(on.get(layer, true))


static func set_layer(layer: String, show: bool) -> void:
	ready()
	on[layer] = show
	version += 1
