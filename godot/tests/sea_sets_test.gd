extends SceneTree
## Ocean run W3: the long waves come in sets, and scripts/sea.gd (which boats ride) does the same sums.
##   godot --headless --path godot --script res://tests/sea_sets_test.gd

var checks := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAILED: ", what)


## The switch in the shader's own numbers. The sea reads those once a frame (v1.273), and this whole test is one frame, so
## it is told that a new frame has begun (before A4 it was not, and every height came out with the sets on).
func polish(m: ShaderMaterial, sea: Sea, on: bool) -> void:
	m.set_shader_parameter("polish_on", 1.0 if on else 0.0)
	sea._n_frame = -1


func _initialize() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/water.gdshader")
	var sea := Sea.new()
	root.add_child(sea)
	sea.setup(m, 0.0)
	m.set_shader_parameter("roll_on", 1.0)
	ok(sea.set_amount > 0.0 and sea.set_k > 0.0, "sets are set up (amount %.2f, %.0f m a set)" % [sea.set_amount, TAU / maxf(sea.set_k, 0.0001)])
	ok(is_equal_approx(float(m.get_shader_parameter("set_k")), sea.set_k) and is_equal_approx(float(m.get_shader_parameter("set_amount")), sea.set_amount), "the shader is given the same set numbers")
	var period := TAU / maxf(sea.set_w, 0.0001)
	var p := Vector2(37.0, -12.0)
	# the highest the water gets at one spot in each quarter of a set's passing, with sets and without
	var hi_on := []
	var hi_off := []
	for q in 4:
		var a := 0.0
		var b := 0.0
		for i in 200:
			var t := period * (q + i / 200.0) / 4.0
			polish(m, sea, true)
			a = maxf(a, sea.height_at(p, t))
			polish(m, sea, false)
			b = maxf(b, sea.height_at(p, t))
		hi_on.append(a)
		hi_off.append(b)
	var spread_on: float = hi_on.max() / maxf(hi_on.min(), 0.001)
	var spread_off: float = hi_off.max() / maxf(hi_off.min(), 0.001)
	ok(spread_on > spread_off * 1.2, "with sets, some quarters of a set are clearly higher than others (%.2f against %.2f without)" % [spread_on, spread_off])
	polish(m, sea, false)
	var h0 := sea.height_at(p, 12.3)
	Sea.polish = false
	polish(m, sea, true)
	ok(is_equal_approx(sea.height_at(p, 12.3), h0), "Sea: open-sea polish off gives the waves of v1.132")
	Sea.polish = true
	print("Sea set tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
