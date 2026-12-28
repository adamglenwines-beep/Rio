extends SceneTree
## LOOK3: the calmer piazza stones: smaller and closer in colour, the switch gives the old ones back to the last digit, and nothing else changes.
##   godot --headless --path godot -s tests/piazza_stones_test.gd
const ALL := ["tex_scale", "parallax_depth", "vary", "warm", "joint_dark", "hue_keep", "punch", "keep_far", "bump", "earth", "tint", "calm_col", "calm_start", "calm_end"]
var checks := 0
var fails := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func said(m: ShaderMaterial) -> Array:
	return ALL.map(func(k): return m.get_shader_parameter(k))


func _init() -> void:
	StoneWall.ready()
	ok(StoneWall.calm, "the game opens with the new stones")
	var made := {}
	for on in [false, true]:
		StoneWall.calm = on
		made[on] = {"floor_1_slabs": StoneWall.floor_material(1, "slabs"), "floor_5_slabs": StoneWall.floor_material(5, "slabs"), "floor_3_cobbles": StoneWall.floor_material(3, "cobbles")}
	var old: ShaderMaterial = made[false].floor_1_slabs
	var new: ShaderMaterial = made[true].floor_1_slabs
	ok(new.get_shader_parameter("tex_scale") > old.get_shader_parameter("tex_scale") * 1.2, "the stones are smaller")
	for k in ["vary", "warm", "hue_keep", "punch"]:
		ok(new.get_shader_parameter(k) < old.get_shader_parameter(k), "and closer to each other in colour (%s)" % k)
	ok(new.get_shader_parameter("tint") == old.get_shader_parameter("tint") and new.shader == old.shader, "the floor's own colour and its shader stay")
	ok(said(made[true].floor_3_cobbles) == said(made[false].floor_3_cobbles), "cobbles are not touched")
	StoneWall.calm = true
	var mats := {"wall": StandardMaterial3D.new()}
	mats.merge(made[true])
	StoneWall.set_calm(false, mats)
	for k in made[false]:
		ok(said(mats[k]) == said(made[false][k]), "the switch: the old stones, as if laid with them (%s)" % k)
	StoneWall.set_calm(true, mats)
	ok(said(mats.floor_1_slabs) == said(StoneWall.floor_material(1, "slabs")), "and the new ones again")
	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
