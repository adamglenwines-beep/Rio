extends SceneTree
## Y5 (26 Dec 2026): the camera never goes under the sea. It flies about over deep water, the shore and land, zoomed right in, low and steep, and at every
## step it must be clear of the water as it lies there at that moment; it must not bob with the waves; and over land all is as it was.
## godot --headless --path godot -s tests/sea_camera_test.gd

var bad := 0
var n := 0


func ok(yes: bool, what: String) -> void:
	n += 1
	if not yes:
		bad += 1
		print("  FAILED: ", what)


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var sea := Sea.new()
	var mat := ShaderMaterial.new()
	mat.shader = load(SeaMend.FILE)
	sea.setup(mat, 0.0)
	# a coast that runs along x = 0: land rises to the left, the sea falls to 24 m on the right. The shore map says how far each spot is from it.
	var img := Image.create(256, 4, false, Image.FORMAT_RF)
	for x in 256:
		for y in 4:
			img.set_pixel(x, y, Color(maxf(float(x) - 100.0, 0.0), 0, 0))
	sea.set_shore(img, Vector4(-100.0, -400.0, 1.0 / 256.0, 1.0 / 800.0))
	var land := func(x: float, _z: float) -> float: return -x * 0.35 if x < 0.0 else maxf(-x * 0.4, -24.0)

	ok(sea.highest_at(Vector2(150, 0)) > 0.6 and sea.highest_at(Vector2(150, 0)) < 2.0, "the highest crest over deep water is a metre or so: %.2f" % sea.highest_at(Vector2(150, 0)))
	ok(is_equal_approx(sea.highest_at(Vector2(0, 0)), 0.0), "at the land the water is still")
	var over := 0.0
	for k in 4000:
		var p := Vector2(60.0 + float(k % 80), float(k) * 3.1)
		over = maxf(over, sea.height_at(p, float(k) * 0.71, false) - sea.highest_at(p))
	ok(over <= 0.001, "no wave ever stands higher than highest_at says (%.3f)" % over)

	var cam := Camera3D.new()
	cam.set_script(load("res://scripts/orbit_camera.gd"))
	root.add_child(cam)
	cam.ground = land
	cam.water = func(x: float, z: float) -> Vector2: return Vector2(sea.rest_y, sea.highest_at(Vector2(x, z)))
	cam.set_view({"target": Vector3(120, 0, 0), "yaw": 200.0, "pitch": -40.0, "dist": 90.0})
	cam._take_over()
	ok(absf(cam.target.y) < 0.01, "over deep water it turns round the surface, not the floor: %.2f" % cam.target.y)

	# all the way in, as the wheel does it
	for i in 40:
		cam._zoom(0.88, null)
		for j in 6:
			cam._process(0.016)
	ok(cam.dist <= 4.01, "it can still be zoomed right in")
	var low: float = cam.global_position.y - sea.highest_at(Vector2(cam.global_position.x, cam.global_position.z))
	ok(low > 1.45 and low < 3.5, "zoomed right in over deep water it stands %.2f m over the highest crest" % low)

	# a wild flight: random turns, tilts, zooms and moves, seeded, over deep water, the shore and land
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var least := 1.0e9
	var land_least := 1.0e9
	for i in 6000:
		match r.randi_range(0, 3):
			0: cam._zoom(r.randf_range(0.5, 1.9), null)
			1: cam.yaw += r.randf_range(-1.0, 1.0)
			2: cam.pitch += r.randf_range(-0.8, 0.8)
			3: cam.target += Vector3(r.randf_range(-20, 20), 0, r.randf_range(-20, 20))
		cam.target.x = clampf(cam.target.x, -40.0, 150.0)
		cam.dist = minf(cam.dist, 60.0) if i % 3 else cam.dist
		cam._apply()
		for j in r.randi_range(1, 12):
			cam._process(0.03)
		var p: Vector3 = cam.global_position
		if land.call(p.x, p.z) < 0.0:
			least = minf(least, p.y - sea.height_at(Vector2(p.x, p.z), float(i) * 0.37, false))
		else:
			land_least = minf(land_least, p.y - float(land.call(p.x, p.z)))
	ok(least > 1.3, "on the whole flight the camera is never nearer than %.2f m to the water under it" % least)
	print("  (over land the nearest was %.2f m)" % land_least)

	# it does not bob: the sea goes on, nobody touches the camera
	cam.target = Vector3(130, 0, 10)
	cam.dist = 5.0
	cam.pitch = -0.2
	cam._apply()
	for j in 200:
		cam._process(0.05)
	var y0: float = cam.global_position.y
	for j in 100:
		Sea._clock += 0.1
		cam._process(0.05)
	ok(absf(cam.global_position.y - y0) < 0.002, "it stands still while the waves go by")

	# over land nothing changes: the same steps with and without the water end in the same place
	var ends := []
	for wet in [true, false]:
		var c2 := Camera3D.new()
		c2.set_script(load("res://scripts/orbit_camera.gd"))
		root.add_child(c2)
		c2.ground = land
		if wet:
			c2.water = cam.water
		c2.set_view({"target": Vector3(-60, 21, 0), "yaw": 30.0, "pitch": -30.0, "dist": 20.0})
		c2._take_over()
		for i in 30:
			c2._zoom(0.9 if i % 4 else 1.2, null)
			c2.yaw += 0.1
			c2.pitch += 0.05
			c2._apply()
			c2._process(0.05)
		ends.append(c2.global_transform)
		c2.free()
	ok((ends[0] as Transform3D).is_equal_approx(ends[1]), "over land the camera does what it did before")
	print("sea_camera_test: %d checks, %d failed" % [n, bad])
	cam.water = Callable()
	sea.free()
	quit(1 if bad else 0)
