extends SceneTree
## FAULTS4 (29 Dec 2026): Test tools "New stonework" throws the lanes' numbers away so that they are read again. A piazza that is drawn before the lanes are
## (services_changed goes first) must find them all the same.
##   godot --headless --path godot -s tests/stone_switch_test.gd

func _init() -> void:
	LaneStone.ready()
	var was: Dictionary = LaneStone.cfg.duplicate(true)
	var l := LaneStone.new()
	l.reset()
	var fails := 0
	for good in [not was.is_empty() and LaneStone.cfg == was, LaneStone.cfg.has("paving"), LaneStone.cfg.has("stairs")]:
		fails += 0 if good else 1
	if l.get("root") is Node:
		l.root.free()
	if fails > 0:
		print("FAIL: the lanes' numbers are gone after the switch")
	print("stone_switch_test: 3 checks, %d failed" % fails)
	quit(1 if fails > 0 else 0)
