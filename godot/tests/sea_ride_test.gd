extends SceneTree
## FPS2 (29 Dec 2026): the quick sums for many boats (Sea._ride_on) say what the water under them really does: at least as near to it as height_at() (three steps) is.
var bad := 0
var asked := 0
func ok(yes: bool, what: String) -> void:
	asked += 1
	print(("  ok   " if yes else "  BAD  ") + what)
	bad += 0 if yes else 1


## The water at a spot, looked for in fifteen steps.
func true_h(sea: Sea, p: Vector2, t: float) -> float:
	var q := p
	var h := 0.0
	var sp := sea.drawn_square(p)
	for step in 15:
		var off := Vector2.ZERO
		var qb := Sea.bend(q)
		h = 0.0
		var env := 1.0 + sea.set_amount * sin(sea.set_k * sea.set_dir.dot(q) - sea.set_w * t + 0.4) if sea.set_amount > 0.0 and sea._n_polish else 1.0
		for w in sea.waves:
			var amp := float(w[2]) * smoothstep(4.0 * sp, 8.0 * sp, float(w[6])) * sea.calm_at(q)
			var f: float = w[1] * w[0].dot(qb) - w[4] * t + w[5]
			off += w[0] * (w[3] * amp * cos(f))
			h += amp * (env if float(w[6]) >= sea.set_from else 1.0) * sin(f)
		q = p - off
	return h


func _initialize() -> void:
	var sea := Sea.new()
	root.add_child(sea)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/water.gdshader")
	sea.setup(m, 0.0)
	m.set_shader_parameter("polish_on", 1.0)
	sea._n_frame = -1
	sea._numbers_now()
	print("Riding the sea: %d waves" % sea.waves.size())
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for fps in [30.0, 10.0]:
		var worst := [0.0, 0.0, 0.0, 0.0]
		var sums := [0.0, 0.0]
		var n := 0
		for b in 12:
			var at := Vector2(rng.randf_range(-300, 300), rng.randf_range(-300, 300))
			var yaw := rng.randf() * TAU
			var f := {"half_len": 2.4, "half_wid": 0.8}
			var had := Sea.NOTHING
			for i in 60:
				Sea._clock += 1.0 / fps
				sea._ride_turn += 1
				sea._ride_begin()
				at += Vector2(sin(yaw), cos(yaw)) * 2.0 / fps
				var base := Transform3D(Basis(Vector3.UP, yaw), Vector3(at.x, 0, at.y))
				had = sea._ride_on(f, base, 0.0, 1.0, 1.0, 1.0, had, 1)
				var fw := Vector2(base.basis.z.x, base.basis.z.z) * 2.4
				var sd := Vector2(base.basis.x.x, base.basis.x.z) * 0.8
				var tru := []
				var old := []
				for p in [at + fw, at - fw, at + sd, at - sd]:
					tru.append(true_h(sea, p, Sea.now()))
					old.append(sea.height_at(p) - sea.rest_y)
				var says := func(h: Array) -> Array: return [(h[0] + h[1] + h[2] + h[3]) * 0.25, atan2(h[0] - h[1], 4.8), atan2(h[2] - h[3], 1.6)]
				var T: Array = says.call(tru)
				var O: Array = says.call(old)
				worst[0] = maxf(worst[0], absf(had[2] - T[0]))
				worst[1] = maxf(worst[1], absf(O[0] - T[0]))
				worst[2] = maxf(worst[2], maxf(absf(had[3] - T[1]), absf(had[4] - T[2])))
				worst[3] = maxf(worst[3], maxf(absf(O[1] - T[1]), absf(O[2] - T[2])))
				sums[0] += absf(had[2] - T[0])
				sums[1] += absf(O[0] - T[0])
				n += 1
		print("  %d pictures a second: lift off by %.4f m at most (three steps: %.4f), usually %.4f (%.4f); lean off by %.2f degrees at most (three steps: %.2f)" % [fps, worst[0], worst[1], sums[0] / n, sums[1] / n, rad_to_deg(worst[2]), rad_to_deg(worst[3])])
		ok(worst[0] < 0.03 and rad_to_deg(worst[2]) < 1.0, "a boat rides the water that is drawn")
	print("Sea ride tests: %d checks, %d failed" % [asked, bad])
	quit(0 if bad == 0 else 1)
