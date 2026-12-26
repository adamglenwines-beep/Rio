extends SceneTree
## Y1 (26 Dec 2026): a boat that is tied up lies quiet, one at sea rides as before, and it goes over from the one to the other without a jump.
## godot --headless --path godot -s tests/sea_berth_test.gd

var _n := 0
var _bad := 0


func ok(what: String, good: bool) -> void:
	_n += 1
	if not good:
		_bad += 1
		print("FAIL ", what)


func _initialize() -> void:
	_run.call_deferred()


func boat(sea: Sea, x: float, rope: bool) -> Node3D:
	var b := Node3D.new()
	root.add_child(b)
	b.position = Vector3(x, 0, 90)
	if rope:
		var line := Node3D.new()
		line.name = "MooringLine"
		b.add_child(line)
	sea.add_float(b, 2.6, 0.9)
	return b


func lean(b: Node3D) -> float:
	return rad_to_deg(b.basis.y.angle_to(Vector3.UP))


func _run() -> void:
	var water: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/water.json"))
	var at := FileAccess.get_file_as_string("res://data/water.json")
	ok("the numbers say what they are", at.contains("Y1 (26 Dec 2026)"))
	var sea := Sea.new()
	root.add_child(sea)
	sea.cfg = water.rolling if water.has("rolling") else water
	if sea.has_method("setup_for_test"):
		sea.call("setup_for_test")
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	sea.mat = mat
	sea.set_process(false)
	# three plain waves, as the sea keeps them: way, 2 pi / length, height, how far they push the water sideways, pace, start, length
	sea.waves = [[Vector2(0, 1), TAU / 40.0, 0.4, 0.0, TAU / 6.8, 0.0, 40.0], [Vector2(0.8, 0.6), TAU / 17.0, 0.2, 0.0, TAU / 4.1, 1.0, 17.0]]
	var free := boat(sea, 0.0, false)
	var tied := boat(sea, 0.0, true)
	var goes := boat(sea, 0.0, false)
	var step := 1.0 / 30.0
	var most_free := 0.0
	var most_tied := 0.0
	var up_free := 0.0
	var up_tied := 0.0
	for i in 1800:
		sea._clock += step
		sea._process(0.0 if i == 0 else step)
		most_free = maxf(most_free, lean(free))
		most_tied = maxf(most_tied, lean(tied))
		up_free = maxf(up_free, absf(free.position.y))
		up_tied = maxf(up_tied, absf(tied.position.y))
	print("lean at most: at sea %.1f degrees, tied up %.1f; up and down %.2f and %.2f m" % [most_free, most_tied, up_free, up_tied])
	ok("at sea it leans as before", most_free > 4.0)
	ok("tied up it leans less than a fifth of that", most_tied < most_free * 0.2 and most_tied > 0.1)
	ok("tied up it still goes up and down with the water", up_tied > up_free * 0.5 and up_tied < up_free)
	# ties up in the middle: no jump
	var line := Node3D.new()
	line.name = "MooringLine"
	goes.add_child(line)
	var was := goes.transform
	var jump := 0.0
	var turn := 0.0
	for i in 240:
		if i == 170:
			line.visible = false                                 # and casts off again
		sea._clock += step
		sea._process(step)
		jump = maxf(jump, absf(goes.position.y - was.origin.y))
		turn = maxf(turn, rad_to_deg(goes.basis.y.angle_to(was.basis.y)))
		was = goes.transform
	print("from one picture to the next at most %.3f m and %.2f degrees" % [jump, turn])
	ok("no jump as it ties up or casts off", jump < 0.05 and turn < 1.0)
	print("Sea berth tests: %d checks, %d failed" % [_n, _bad])
	quit(1 if _bad else 0)
