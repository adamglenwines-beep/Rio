extends SceneTree
## U3: the lamps beside house doors light the ground at night (scripts/door_lamps.gd).
##   godot --headless --path godot -s tests/door_lamps_test.gd
var n := 0
var bad := 0


func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)


func _initialize() -> void:
	DoorLamps.ready()
	var C := DoorLamps.cfg
	ok(str(C.about).length() > 80, "the numbers are explained in plain words")
	ok(float(C.range) > 2.6 and float(C.range) < 12.0, "a lamp 2 to 2.6 m up reaches the ground, and not the next street")
	ok(float(C.fade.from) >= 150.0, "from his usual height, 100 to 150 m, no lamp is left out")
	await process_frame                                               # (the tree stands after the first frame)
	var wall := Node3D.new()
	get_root().add_child(wall)
	DoorLamps.light(self, 0.0)
	DoorLamps.hang(wall, Vector3(1.0, 2.1, 0.05))
	var l := wall.get_node_or_null("DoorLight") as OmniLight3D
	ok(l != null, "a lamp hung on a wall has its light")
	if l == null:
		print("%d checks, %d failed" % [n, bad])
		quit(1)
		return
	ok(l.position.z > 0.2, "it stands out of the wall, so that the wall itself is lit too")
	ok(not l.shadow_enabled, "without shadows of its own (they would cost too much)")
	ok(l.distance_fade_enabled and is_equal_approx(l.distance_fade_begin, float(C.fade.from)), "it fades far from the camera")
	ok(not l.visible, "by day it is out")
	DoorLamps.light(self, 0.5)
	ok(l.visible and is_equal_approx(l.light_energy, 0.5 * float(C.energy)), "at dusk it comes up slowly")
	DoorLamps.light(self, 1.0)
	ok(is_equal_approx(l.light_energy, float(C.energy)), "at night it is fully lit")
	DoorLamps.hang(wall, Vector3(3.0, 2.1, 0.05))                       # a house built in the middle of the night
	var late: OmniLight3D = wall.get_child(1)
	ok(late.visible and is_equal_approx(late.light_energy, float(C.energy)), "a house built at night is lit at once")
	DoorLamps.on = false
	DoorLamps.light(self, 1.0, true)
	ok(not l.visible and not late.visible, "switched off, all go out")
	DoorLamps.on = true
	DoorLamps.light(self, 1.0, true)
	ok(l.visible and late.visible, "and come back")
	DoorLamps.light(self, 0.0)
	ok(not l.visible and not late.visible, "in the morning they go out")
	wall.free()
	ok(get_nodes_in_group(DoorLamps.GROUP).is_empty(), "a house that goes takes its lights with it")
	print("%d checks, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)
