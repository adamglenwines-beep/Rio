extends SceneTree
## Every building that data/households.json places by name has a model in main.gd. (The cart shed's went away with the old olive press, v1.473 to v1.483.)
##   godot --headless --path godot --script res://tests/named_buildings_test.gd


func _init() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/households.json"))
	var checks := 0
	var failed := 0
	for kind: String in cfg.services:
		var S = cfg.services[kind]
		if S is Dictionary and S.has("building"):
			checks += 1
			if not src.contains("\"name\": \"%s\"" % S.building):
				failed += 1
				print("FAIL: %s has no building called %s" % [kind, S.building])
	print("%d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 or checks == 0 else 0)
