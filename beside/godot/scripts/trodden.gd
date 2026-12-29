class_name Trodden
extends RefCounted
## GROUND5 (29 Dec 2026): where people walk on a piazza (the ways from stall to stall, the dirt round the stalls, the worn tracks to the well) as one small picture from above, painted by the graphics card
## once whenever something on that piazza changes (shaders/trodden.gdshader). shaders/paving.gdshader looks it up once at each dot; before, each dot asked up to 24 ways and 6 tracks how far off they are.
## Drawing only. One picture for each piazza and kind of floor; the floors that lie in the same piazza share it.

const WIDE := 256                                              # dots across: a piazza is 15 to 45 m wide, and nothing on this picture is narrower than half a metre
const MORE := 4.0                                              # metres round the piazza (its ragged edge, the slabs that run out among a lane's cobbles)
const SAME := ["wear", "track_w", "skirt_gap", "way_w", "under_r"]      # the numbers it is painted with: the floor's own (data/piazza_look.json)

static var _made := {}                                         # which piazza and kind -> {"sv": the picture's little stage, "mat", "of": what it was painted from, "floors": the materials that read it}


## The floor `m` of the piazza at `at` gets the picture. tracks, ways: as many as there are, each [from x, z, to x, z]. `root` = where the little stage hangs.
static func give(root: Node, m: ShaderMaterial, at: Vector2, tracks: PackedVector4Array, ways: PackedVector4Array) -> void:
	m.set_shader_parameter("track_n", tracks.size())
	m.set_shader_parameter("trod_well", at)
	if DisplayServer.get_name() == "headless":
		return
	var key := "%s %s" % [at.snapped(Vector2(0.01, 0.01)), m.get_shader_parameter("wear")]
	var P: Dictionary = _made.get(key, {})
	if P.is_empty() or not is_instance_valid(P.sv):
		P = {"sv": SubViewport.new(), "mat": ShaderMaterial.new(), "of": 0, "floors": []}
		_made[key] = P
		P.sv.name = "Trodden"
		P.sv.size = Vector2i(WIDE, WIDE)
		P.sv.disable_3d = true
		P.sv.use_hdr_2d = true                                 # (finer than 256 steps, and room for metres)
		P.sv.transparent_bg = true
		P.sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
		P.mat.shader = load("res://shaders/trodden.gdshader")
		P.mat.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
		var all := ColorRect.new()
		all.size = Vector2(WIDE, WIDE)
		all.material = P.mat
		P.sv.add_child(all)
		root.add_child(P.sv)
	var r := Rect2(at, Vector2.ZERO)
	for p: Vector2 in Towns.piazza(at, MORE):
		r = r.expand(p)
	var box := Vector3(r.position.x, r.position.y, maxf(r.size.x, r.size.y))
	m.set_shader_parameter("trod_box", box)
	m.set_shader_parameter("trod_tex", P.sv.get_texture())
	if not m in P.floors:
		P.floors.append(m)
	var own := SAME.map(func(k: String) -> Variant: return m.get_shader_parameter(k))
	var of := hash([box, tracks, ways, own])
	if of == P.of:
		return
	P.of = of
	for i in SAME.size():
		P.mat.set_shader_parameter(SAME[i], own[i])
	P.mat.set_shader_parameter("trod_box", box)
	for w: Array in [["tracks", "track_n", tracks, 6], ["ways", "way_n", ways, StoneWall.WAYS_MOST]]:
		var full: PackedVector4Array = w[2].duplicate()
		P.mat.set_shader_parameter(w[1], mini(full.size(), w[3]))
		full.resize(w[3])
		P.mat.set_shader_parameter(w[0], full)
	P.sv.render_target_update_mode = SubViewport.UPDATE_ONCE


## Another game.
static func reset() -> void:
	for k in _made:
		for m: ShaderMaterial in _made[k].floors:
			m.set_shader_parameter("trod_tex", null)
		if is_instance_valid(_made[k].sv):
			_made[k].sv.queue_free()
	_made = {}
