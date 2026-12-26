extends SceneTree
## Y7 (26 Dec 2026): the water's one clock: it stands still in a pause, slows down and gathers way without a jump, and every shader of the water goes by it.
## godot --headless --path godot -s tests/sea_pause_test.gd

var _n := 0
var _bad := 0


func ok(what: String, good: bool) -> void:
	_n += 1
	if not good:
		_bad += 1
		print("FAIL ", what)


func _initialize() -> void:
	_run.call_deferred()


## `n` frames of `step` seconds: how far the clock went in each.
func go(n: int, step: float) -> Array:
	var by := []
	for i in n:
		var was := Sea.now()
		Sea.tick(step)
		by.append(Sea.now() - was)
	return by


func _run() -> void:
	Play.ready()
	var P: Dictionary = Sea.numbers().get("pause", {})
	var eases := float(P.get("eases", -1.0))
	ok("the numbers say what they are", str(P.get("_about", "")).contains("Y7") and eases >= 0.0 and eases <= 1.0)
	var step := 1.0 / 60.0
	Play.on = true
	for sp in ["slow", "fast", "fastest"]:                     # 1x, 5x, 10x: the water keeps its own pace
		Growth.speed = sp
		go(60, step)
		ok("at speed %s it goes as time does" % sp, absf(go(60, step).reduce(func(a, b): return a + b) - 1.0) < 0.0001)
	# the pause begins
	Growth.speed = "paused"
	var down := go(60, step)
	ok("no step in the slowing down is greater than one in running", down.max() <= step + 0.000001)
	ok("each step is smaller than the one before", range(1, 60).all(func(i): return down[i] <= down[i - 1] + 0.000001))
	ok("it stands still once it has slowed down", range(int(ceil(eases / step)) + 1, 60).all(func(i): return down[i] == 0.0))
	ok("it went on by no more than half that time", down.reduce(func(a, b): return a + b) <= eases * 0.5 + step)
	var at := Sea.now()
	go(600, step)
	ok("ten seconds later it stands where it stood", Sea.now() == at)
	# and ends
	Growth.speed = "slow"
	var up := go(60, step)
	ok("it goes on from where it stood", up[0] > 0.0 and up[0] < step and up.max() <= step + 0.000001)
	ok("and is back at its pace after it", absf(up[59] - step) < 0.000001)
	# a pause within the slowing down: still no jump
	var worst := 0.0
	var was := step
	for k in 12:
		Growth.speed = "paused" if k % 2 == 0 else "slow"
		for d in go(5, step):
			worst = maxf(worst, absf(d - was))
			was = d
	ok("pause and go again quickly: the pace never jumps", worst <= step * step / maxf(eases, step) + 0.000001)
	# a very long frame
	Growth.speed = "paused"
	go(60, step)
	at = Sea.now()
	Sea.tick(3.0)
	ok("one very long frame in a pause does not move it", Sea.now() == at)
	# the scenes for looking at: no play, no pause
	Play.on = false
	go(60, step)
	ok("without play it goes on though the speed says paused", absf(go(1, step)[0] - step) < 0.000001)

	# a boat that floats: it rides in running and lies quite still in a pause, also one that has just tied up
	var sea := Sea.new()
	root.add_child(sea)
	sea.set_process(false)
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	sea.mat = mat
	sea.waves = [[Vector2(0, 1), TAU / 40.0, 0.4, 0.0, TAU / 6.8, 0.0, 40.0], [Vector2(0.8, 0.6), TAU / 17.0, 0.2, 0.0, TAU / 4.1, 1.0, 17.0]]
	var boat := Node3D.new()
	root.add_child(boat)
	boat.position = Vector3(0, 0, 90)
	sea.add_float(boat, 2.6, 0.9)
	Play.on = true
	Growth.speed = "slow"
	go(60, step)
	var frame := func() -> Transform3D:
		Sea._clock_frame = -1                                    # (many frames of the sea within one of the test's)
		sea._process(step)
		return boat.transform
	var t0: Transform3D = frame.call()
	for i in 60:
		frame.call()
	ok("a boat rides the waves while the game runs", boat.transform.origin.distance_to(t0.origin) > 0.01)
	var line := Node3D.new()
	line.name = "MooringLine"
	boat.add_child(line)                                       # it ties up, and the pause comes at once
	Growth.speed = "paused"
	for i in 40:
		frame.call()
	t0 = boat.transform
	for i in 200:
		frame.call()
	ok("in a pause it lies quite still, half settled or not", boat.transform == t0)
	Growth.speed = "slow"
	var most := 0.0
	var before: Transform3D = t0
	for i in 60:
		var t: Transform3D = frame.call()
		most = maxf(most, t.origin.distance_to(before.origin))
		before = t
	ok("and goes on from there without a jump", most < 0.03 and boat.transform != t0)

	# J1 (26 Dec 2026, Adam: "Stop those too"): the clouds' shadows, smoke and fire
	Growth.speed = "slow"
	go(60, step)
	var sky := CloudShadows.new()
	root.add_child(sky)
	sky.set_process(false)
	sky.hour(1.0)
	var spots := func() -> Array:
		sky._process(step)
		return [sky.mat.get_shader_parameter("shift_a"), sky.mat.get_shader_parameter("shift_b"), sky.mat.get_shader_parameter("edge")]
	var c0: Array = spots.call()
	go(60, step)
	ok("the clouds' shadows drift while the game runs", spots.call() != c0)
	Growth.speed = "paused"
	go(60, step)
	c0 = spots.call()
	go(600, step)
	ok("the clouds' shadows stand still in a pause", spots.call() == c0)
	Growth.speed = "slow"
	go(1, step)
	ok("and go on from there", (spots.call()[0] as Vector2).distance_to(c0[0]) < 0.001 and spots.call() != c0)
	sky.free()
	Growth.speed = "slow"
	go(60, step)
	var fire := KilnSmoke.make("kiln")
	root.add_child(fire)
	fire.set_working(true)
	var seen := DisplayServer.get_name() != "headless"          # (the puffs themselves are only there with a window: xvfb-run ... --rendering-driver opengl3; without one: how fast they are told to go)
	var plume := func(n: int) -> Array:                         # so many real frames; the plume's own box and the fire's light after them
		for i in n:
			Sea.tick(step)
			await process_frame
		return [fire.puffs.capture_aabb() if seen else fire.puffs.speed_scale, fire.glow.light_energy]
	var p0: Array = await plume.call(10)
	ok("a kiln that burns has its whole plume at once", (p0[0] as AABB).size.y > 3.0 if seen else p0[0] == 1.0)
	ok("smoke climbs and the fire flickers while the game runs", (await plume.call(5)) != p0)
	Growth.speed = "paused"
	await plume.call(40)
	p0 = await plume.call(1)
	ok("smoke and fire stand still in a pause", (await plume.call(40)) == p0)
	fire.set_working(false)
	ok("so do the last puffs of a fire that is out", (await plume.call(40))[0] == p0[0])
	Growth.speed = "slow"
	ok("and drift away after it", (await plume.call(40))[0] != p0[0] and fire.is_processing())
	Growth.speed = "paused"
	go(60, step)
	var second := KilnSmoke.make("kiln")
	root.add_child(second)
	second.set_working(true)
	var first := second.puffs.speed_scale
	await plume.call(6)
	var s0 := second.puffs.capture_aabb()
	await plume.call(10)
	ok("a game loaded in a pause has its plume too, and it stands", (s0.size.y > 3.0 or not seen) and second.puffs.capture_aabb() == s0 and first == 1.0 and second.puffs.speed_scale == 0.0)
	fire.free()
	second.free()

	# no shader goes by Godot's own time, which cannot be stopped
	var dir := DirAccess.open("res://shaders")
	var own := []
	for file in dir.get_files():
		if not (file.ends_with(".gdshader") or file.ends_with(".gdshaderinc")):
			continue
		var text := FileAccess.get_file_as_string("res://shaders/" + file)
		var re := RegEx.create_from_string("(?m)//.*$")
		if RegEx.create_from_string("\\bTIME\\b").search(re.sub(text, "", true)) != null:
			own.append(file)
	ok("no shader goes by Godot's own time: %s" % str(own), own.is_empty())
	ok("the boat ramps' shader is told the time", FileAccess.get_file_as_string("res://shaders/ramp_wash.gdshader").contains("global uniform float sea_now") and ProjectSettings.has_setting("shader_globals/sea_now"))
	print("Sea pause tests: %d checks, %d failed" % [_n, _bad])
	quit(1 if _bad else 0)
