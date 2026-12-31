extends SceneTree
## Terrace walls, a little weaker (Adam, 26 Dec, after v1.441): still the walls of single stones of v1.367, but nearer to the hill in tone, with earth
## and grass creeping over them. The numbers of data/cliff_look.json must stay between the walls of v1.366 and those of v1.367, and must reach the shader.
##   godot --headless --path godot -s tests/terrace_blend_test.gd
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _light(a: Array) -> float:
	return 0.2126 * float(a[0]) + 0.7152 * float(a[1]) + 0.0722 * float(a[2])


func _init() -> void:
	PlotField.hill = true
	PlotField.land = "island"
	Island.ready()
	TerraceLook.ready()
	var C: Dictionary = TerraceLook.cfg
	# --- weaker, but still a wall
	var over := _light(C.wall.colour) / _light(C.soil.dry)
	ok(over > 1.25 and over < 1.75, "a wall is somewhat paler than the soil, not twice as pale (%.2f times; v1.367 had 1.9)" % over)
	var pale := float(C.top.light) * float(C.top.far_light)
	ok(pale > 1.1 and pale < 1.5, "from afar the top row stands out a little from the face (%.2f times; v1.367 had 1.9)" % pale)
	ok(float(C.top.shade) > 0.6, "no hard dark line under the top row")
	ok(float(C.shade.dark) > 0.3 and float(C.shade.dark) < 0.8, "there is shade at the foot, but not all the light is gone")
	# --- earth and grass creep over it, in places
	ok(C.has("blend"), "the numbers for the blending are there")
	if C.has("blend"):
		var B: Dictionary = C.blend
		ok(B.creep_earth == C.soil.dry and B.creep_grass == C.soil.grass, "what creeps over a wall has the colours of the strips it comes from")
		for k in ["top_share", "foot_share", "creep_most", "sink", "far_by"]:
			ok(float(B[k]) > 0.0 and float(B[k]) < 1.0, "%s: in places or in part, not nowhere and not everywhere" % k)
		ok(float(B.hang) + float(B.climb) < 1.0, "it leaves stones to be seen between the top and the foot of a wall 1.2 m high")
		ok(float(B.far_to) > float(B.far_from) and float(B.far_from) >= 40.0, "the wall fades with distance, not within 40 m")
		var m := TerraceLook.wall_material()
		var code: String = m.shader.code
		for k in B:
			if k != "about":
				var v = m.get_shader_parameter(k)
				ok(code.contains(" %s " % k) or code.contains(" %s;" % k), "the shader knows %s" % k)
				ok(v != null and (v.is_equal_approx(Vector3(B[k][0], B[k][1], B[k][2])) if B[k] is Array else is_equal_approx(v, float(B[k]))), "%s reaches the shader" % k)
	# --- the same walls as before: stones, rows, coping
	var walls := TerraceLook.walls()
	ok(walls.size() == (TerraceLook.SHAPES + 1) * 3 and walls[0].get_surface_count() == 1, "the walls are still built of single stones (TH1: each shape three times, for normal, higher and the highest walls)")
	ok(float(C.wall.stand_out) == 0.07 and C.top.height[0] == 0.13 and C.top.height[1] == 0.25 and C.top.out[0] == 0.06 and C.top.out[1] == 0.13, "their shape and their top row have the measures of v1.367")
	print("Terrace blend tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails else 0)
