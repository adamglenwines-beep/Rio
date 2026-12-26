class_name Growth
extends RefCounted
## The speed at which families come (v1.34), and what makes one free place better than another. Who lives where
## is worked out in play.gd (settle). Numbers are in data/growth.json.

static var cfg := {}
static var speed := "slow"       # paused / slow / fast / fastest


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/growth.json"))
