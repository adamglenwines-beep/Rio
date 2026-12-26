extends SceneTree
## T2, the wake: how strong it is, how its points are laid, and that its shader does the same sums as the sea's (a strip that does other sums
## would lie under the water or over it). Run: godot --headless --path godot -s tests/wakes_test.gd

var fails := 0
var n := 0


func ok(what: String, yes: bool) -> void:
	n += 1
	if not yes:
		fails += 1
		print("FAIL ", what)


func _init() -> void:
	var C: Dictionary = BigBoats.numbers().get("wake", {})
	ok("numbers", not C.is_empty() and BigBoats.numbers().has("about_wake"))
	StoneRun.ready()
	ok("a switch in Test tools", StoneRun.cfg.switches.has("wakes") and StoneRun.cfg.switches.wakes.off == "--nowakes")
	ok("none lying still", Wakes.strength(0.0, C) == 0.0)
	ok("none going astern", Wakes.strength(-3.0, C) == 0.0)
	ok("full at speed", is_equal_approx(Wakes.strength(50.0, C), 1.0))
	var last := -1.0
	for v in 12:
		var s := Wakes.strength(v * 0.6, C)
		ok("never weaker when faster (%d)" % v, s >= last)
		last = s
	for k in C.kinds:
		var K: Dictionary = C.kinds[k]
		ok(k + ": long as asked, 15 to 25 m (a small boat's 6 to 12, V14)", (float(K.long) >= 15.0 and float(K.long) <= 25.0) if k != "gozzo" else (float(K.long) >= 6.0 and float(K.long) <= 12.0))
		ok(k + ": widest at its end", float(K.wide[1]) > float(K.wide[0]) and float(K.wide[0]) > float(K.beam))
	# the points: always one gap apart, newest first, whatever the length of a step
	for step: float in [0.05, 0.4, 0.9, 3.7, 14.0]:
		var stern := Vector2(3, 4)
		var t := Wakes.bare(stern)
		var d := 0.0
		while d < 60.0:
			d += step
			stern += Vector2(step, 0)
			t = Wakes.lay(t, stern, 0.8, d, 1.0)
		ok("as many points as the shader has (step %.2f)" % step, t.size() == Wakes.POINTS)
		ok("the newest within a gap of the stern (step %.2f)" % step, Vector2(t[0].x, t[0].y).distance_to(stern) < 0.801)
		var even := true
		for i in Wakes.POINTS - 1:
			even = even and absf(Vector2(t[i].x, t[i].y).distance_to(Vector2(t[i + 1].x, t[i + 1].y)) - 0.8) < 0.01 and t[i].z >= t[i + 1].z
		ok("evenly laid (step %.2f)" % step, even)
	var b := Wakes.bare(Vector2(1, 1))
	ok("a boat lying still lays none", Wakes.lay(b.duplicate(), Vector2(1, 1.1), 0.8, 9.0, 1.0) == b)
	# the shader
	var wake := FileAccess.get_file_as_string("res://shaders/wake.gdshader")
	var water := FileAccess.get_file_as_string("res://shaders/water.gdshader")
	ok("as many points in the shader", wake.contains("const int POINTS = %d;" % Wakes.POINTS) and wake.contains("uniform vec4 trail[%d];" % Wakes.POINTS))
	for sum in ["return p + roll_bend * vec2(sin(p.y * 0.023 + 1.1) + 0.5 * sin(p.y * 0.061 + p.x * 0.013), sin(p.x * 0.019 + 0.4) + 0.5 * sin(p.x * 0.053 - p.y * 0.017));",
		"1.0 + set_amount * sin(set_k * dot(set_dir, ", "- set_w * roll_time + 0.4)", "smoothstep(4.0 * sp, 8.0 * sp, roll_b[i].w)", " - roll_b[i].y * roll_time + roll_b[i].z;",
		"roll_a[i].xy * (roll_b[i].x * amp * cos(f));", "amp * (roll_b[i].w >= set_from ? env : 1.0) * sin(f);", "mix(roll_shore_min, 1.0, smoothstep(roll_calm_from, roll_calm_to, "]:
		ok("the sea's own sum: " + sum.left(40), wake.contains(sum) and water.contains(sum))
	for k in Wakes.FROM_SEA:                                   # what it copies from the sea's material is there under that name, in both
		var r := RegEx.create_from_string("uniform [a-zA-Z0-9]+ %s\\b" % k)
		var inc := FileAccess.get_file_as_string("res://shaders/isles.gdshaderinc")
		ok("the sea has " + k, r.search(wake + inc) != null and r.search(water + inc) != null)
	# Y11: how a boat lies, whatever tipped it: what sea.gd hands to the shaders that keep the sea and the foam out of it
	for k in 60:
		var pitch := -0.6 + 0.021 * k
		var roll := 0.4 - 0.013 * k
		var lying := Basis(Vector3.UP, 0.7 * k) * Basis.from_euler(Vector3(-pitch, 0.0, roll)) * Basis.from_scale(Vector3.ONE * (0.8 + 0.01 * k))
		var tip := Sea.lies(lying)
		ok("lies: roll and pitch of any boat (%d)" % k, absf(tip.x - roll) < 0.0005 and absf(tip.y - pitch) < 0.0005)
		var ramp := Basis(Vector3.UP, 0.3) * Basis(Vector3.RIGHT, -0.25) * Basis.from_euler(Vector3(-0.02, 0.0, 0.0))
		if k == 0:
			ok("lies: up a ramp, and the waves on top", absf(Sea.lies(ramp).y - 0.27) < 0.0005)
	print("Wakes tests: %d checks, %d failed" % [n, fails])
	quit(1 if fails > 0 else 0)
