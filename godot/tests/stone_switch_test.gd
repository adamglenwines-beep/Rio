extends SceneTree
## FAULTS4 (29 Dec 2026): Test tools "New stonework" throws the lanes' numbers away so that they are read again. A piazza that is drawn before the lanes are
## (services_changed goes first) must find them all the same.
##   godot --headless --path godot -s tests/stone_switch_test.gd

func _init() -> void:
	LaneStone.ready()
	var was: Dictionary = LaneStone.cfg.duplicate(true)
	var l := LaneStone.new()
	l.reset()
	var ok: bool = not was.is_empty() and LaneStone.cfg == was and LaneStone.cfg.has("paving") and LaneStone.cfg.has("stairs")
	if l.get("root") is Node:
		l.root.free()
	print("stone_switch_test: %s" % ("passed, 0 failed" if ok else "1 failed: the lanes' numbers are gone after the switch"))
	quit(0 if ok else 1)
