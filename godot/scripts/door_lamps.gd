class_name DoorLamps
extends RefCounted
## U3 (25 Dec 2026): the lamp beside a house's door lights the ground at night. Drawing only. Numbers: data/door_lamps.json.
## The light is made with the house (kit_house.gd) and hangs in its wall, so it comes, moves and goes with it, on houses built later too, and a
## house still being built has none. Real lights without shadows; Godot leaves out those that are far from the camera or out of the picture.

const GROUP := "door_lamps"
static var cfg := {}
static var on := true
static var lit := 0.0                     # how far the lamps are lit now: 0 by day, 1 at night (main.gd _apply_time)


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/door_lamps.json"))
		on = bool(cfg.on) and not "--nodoorlights" in OS.get_cmdline_user_args()


## A light for the lamp at this spot of a wall (`wall`: x along it, y up, z out of it).
static func hang(wall: Node3D, at: Vector3) -> void:
	ready()
	var l := OmniLight3D.new()
	l.name = "DoorLight"
	l.position = at + Vector3(cfg.at[0], cfg.at[1], cfg.at[2])
	l.light_color = Color(cfg.colour[0], cfg.colour[1], cfg.colour[2])
	l.omni_range = float(cfg.range)
	l.omni_attenuation = float(cfg.attenuation)
	l.light_specular = float(cfg.specular)
	l.shadow_enabled = false
	l.distance_fade_enabled = true
	l.distance_fade_begin = float(cfg.fade.from)
	l.distance_fade_length = float(cfg.fade.over)
	l.add_to_group(GROUP)
	_shine(l)
	wall.add_child(l)
	wall.set_meta("door_lamps", (wall.get_meta("door_lamps", []) as Array) + [at.x])      # V11: a lit window near it leaves the ground to this lamp


static func _shine(l: OmniLight3D) -> void:
	l.visible = on and lit > 0.01
	l.light_energy = float(cfg.energy) * lit


## The hour has moved on (or the switch was pressed): all of them so far lit.
static func light(tree: SceneTree, how: float, afresh := false) -> void:
	ready()
	if not afresh and absf(how - lit) < 0.002:
		return
	lit = how
	for l in tree.get_nodes_in_group(GROUP):
		_shine(l)
