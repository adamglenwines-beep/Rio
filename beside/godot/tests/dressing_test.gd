extends SceneTree
## V2: pots take the colour of their town's clay. Run: godot --headless --path godot --script tests/dressing_test.gd
## (The pots on piazzas, on their steps and round their wells went in v1.355, G2.)
const D := preload("res://scripts/dressing.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	D.ready()
	var cs := D.clay_slots(Color(0.5, 0.5, 0.52))
	ok(cs.Terracotta == Color(0.5, 0.5, 0.52) and (cs.TerracottaAged as Color).v < 0.5, "pots take the town's clay colour, the weathered parts darker")
	D.cfg.clay.on = false
	ok(D.clay_slots(Color.RED).is_empty(), "switched off in the data: terracotta as before")
	D.cfg.clay.on = true
	ok(D.cfg.keys() == ["about", "clay"], "no rule for pots on piazzas is left in the data (%s)" % str(D.cfg.keys()))
	print("dressing: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
