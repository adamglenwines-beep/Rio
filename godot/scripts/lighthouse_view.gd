class_name LighthouseView
extends Node3D
## LH1 (30 Dec 2026): what is seen of the light at night: a warm lamp in every lighthouse that is kept, with one slow, faint beam; one real light at most, at the one nearest the camera; and a lamp at the
## stern of every boat that lies off a harbour until first light. Drawing only. Numbers: data/lighthouse.json. The rules: lighthouse.gd (who keeps it) and lie_off.gd (who waits).

static var cfg := {}
static var _halo: GradientTexture2D

var field
var _lamps := {}                            # where a lighthouse stands -> its lamp
var _light: OmniLight3D
var _turn := 0.0
var _next := 0.0
var spent := 0                              # microseconds (for the test)


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/lighthouse.json"))
		if "--nobeam" in OS.get_cmdline_user_args():           # (to time it)
			cfg.beam.on = false
		if "--nolight" in OS.get_cmdline_user_args():
			cfg.light.on = false


func _init(f = null) -> void:
	field = f
	name = "Lighthouses"


func _process(delta: float) -> void:
	ready()
	var t0 := Time.get_ticks_usec()
	var lit := DoorLamps.lit
	_next -= delta
	if _next <= 0.0:                                           # what stands, and which boats wait, changes slowly
		_next = 0.4
		_look()
		_boats(lit)
	if not _lamps.is_empty() and lit > 0.01:
		if Growth.speed != "paused":
			_turn = fposmod(_turn + delta * TAU / float(cfg.beam.turn), TAU)
		for k in _lamps:
			_shine(_lamps[k], lit)
		_nearest(lit)
	elif _light != null:
		_light.visible = false
	if lit <= 0.01:
		for k in _lamps:
			(_lamps[k] as Node3D).visible = false
	spent = Time.get_ticks_usec() - t0


## A lamp for every lighthouse that is kept, and none for the others.
func _look() -> void:
	var now := {}
	for s in field.services:
		if str(s.kind) == "lighthouse" and Lighthouse.burns(s):
			var lv := clampi(int(s.get("level", 1)), 1, (cfg.lamp_at as Array).size())
			now["%s %d" % [str(s.at), lv]] = field._g3(s.at, 0.0) + Vector3.UP * float(cfg.lamp_at[lv - 1])
			if s.has("pad_y"):
				now["%s %d" % [str(s.at), lv]].y = float(s.pad_y) + float(cfg.lamp_at[lv - 1])
	for k in _lamps.keys():
		if not now.has(k):
			(_lamps[k] as Node3D).queue_free()
			_lamps.erase(k)
	for k in now:
		if not _lamps.has(k):
			_lamps[k] = _lamp()
			_lamps[k].visible = false
			_lamps[k].set_meta("shift", float(posmod(hash(k), 628)) * 0.01)      # (two lighthouses do not turn together)
		(_lamps[k] as Node3D).position = now[k]


func _lamp() -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var c := Color(cfg.colour[0], cfg.colour[1], cfg.colour[2])
	n.add_child(core(float(cfg.core.radius), c, float(cfg.core.energy)))
	n.add_child(halo(float(cfg.halo.across), float(cfg.halo.alpha)))
	if bool(cfg.beam.on):
		var B: Dictionary = cfg.beam
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rows := 6
		for i in rows:
			for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var v := float(i + q[1]) / rows
				st.set_uv(Vector2(q[0], v))
				st.add_vertex(Vector3((q[0] - 0.5) * 0.1, (q[0] - 0.5) * 0.1, v))
		var m := MeshInstance3D.new()
		m.name = "Beam"
		m.mesh = st.commit()
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/light_beam.gdshader")
		mat.set_shader_parameter("colour", Color(B.colour[0], B.colour[1], B.colour[2]))
		mat.set_shader_parameter("wide", float(B.wide))
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.scale = Vector3(1.0, 1.0, float(B.length))
		m.extra_cull_margin = float(B.wide)
		n.add_child(m)
	return n


func _shine(n: Node3D, lit: float) -> void:
	n.visible = true
	(n.get_child(1) as Sprite3D).modulate = Color(1.3, 1.2, 1.05, float(cfg.halo.alpha) * lit)
	((n.get_child(0) as MeshInstance3D).material_override as StandardMaterial3D).emission_energy_multiplier = float(cfg.core.energy) * lit
	var m := n.get_node_or_null("Beam") as MeshInstance3D
	if m != null:
		var B: Dictionary = cfg.beam
		m.basis = Basis(Vector3.UP, _turn + float(n.get_meta("shift", 0.0))) * Basis(Vector3.RIGHT, atan2(float(B.down), float(B.length))) * Basis.from_scale(Vector3(1.0, 1.0, float(B.length)))
		(m.material_override as ShaderMaterial).set_shader_parameter("strength", float(B.alpha) * lit)


## The one real light.
func _nearest(lit: float) -> void:
	var L: Dictionary = cfg.light
	if not bool(L.on):
		return
	var cam: Camera3D = field.cam
	var best = null
	var bd := float(L.far)
	if cam != null:
		for k in _lamps:
			var d := cam.global_position.distance_to((_lamps[k] as Node3D).global_position)
			if d < bd:
				bd = d
				best = _lamps[k]
	if _light == null:
		if best == null:
			return
		_light = OmniLight3D.new()
		_light.light_color = Color(cfg.colour[0], cfg.colour[1], cfg.colour[2])
		_light.omni_range = float(L.range)
		_light.omni_attenuation = float(L.attenuation)
		_light.light_specular = 0.2
		_light.shadow_enabled = false
		add_child(_light)
	_light.visible = best != null
	if best != null:
		_light.position = (best as Node3D).position + Vector3(0.0, 0.7, 0.0)
		_light.light_energy = float(L.energy) * lit * smoothstep(0.0, 60.0, float(L.far) - bd)


## The lamp of every boat that lies off a harbour, or is on its way there, or in from there, while it is dark.
func _boats(lit: float) -> void:
	for d: Dictionary in [field._route_boats, field._voyage_boats]:
		for k in d:
			var n = d[k]
			if n == null or not is_instance_valid(n):
				continue
			var has: Node3D = n.get_node_or_null("OffLamp")
			var want: bool = n.has_meta(&"lies_off") and lit > 0.05
			if want and has == null:
				_hang(n)
			elif not want and has != null:
				n.remove_child(has)
				has.queue_free()


func _hang(boat: Node3D) -> void:
	var B: Dictionary = cfg.boat
	var N: Dictionary = Trades.cfg.night_boats
	var kind := str(boat.get_meta(&"lies_kind", "gozzo"))
	var at: Array = (B.at as Dictionary).get(kind, B.at.gozzo)
	var n := Node3D.new()
	n.name = "OffLamp"
	n.position = Vector3(at[0], at[1], at[2])
	boat.add_child(n)
	PropKit.add(n, "lampara", Vector3.ZERO, float(N.lamp_yaw))
	var glass := Vector3(N.glass_at[0], N.glass_at[1], N.glass_at[2])
	var c := core(float(B.glow), Color(N.colour[0], N.colour[1], N.colour[2]), float(B.energy))
	c.position = glass
	n.add_child(c)
	var h := halo(float(B.halo), float(cfg.halo.alpha))
	h.position = glass
	n.add_child(h)


static func core(radius: float, c: Color, energy: float) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 10
	sm.rings = 5
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	var mi := MeshInstance3D.new()
	mi.mesh = sm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## A soft warm shine that always faces the camera (as the anchovy boats' lamps have).
static func halo(across: float, alpha: float) -> Sprite3D:
	if _halo == null:
		var c := Color(cfg.colour[0], cfg.colour[1], cfg.colour[2])
		var gr := Gradient.new()
		gr.set_color(0, Color(c.r, c.g, c.b, 1.0))
		gr.set_color(1, Color(c.r, c.g * 0.8, c.b * 0.6, 0.0))
		gr.add_point(0.1, Color(c.r, c.g, c.b, 0.5))
		gr.add_point(0.28, Color(c.r, c.g * 0.92, c.b * 0.75, 0.17))
		gr.add_point(0.6, Color(c.r, c.g * 0.85, c.b * 0.65, 0.035))
		_halo = GradientTexture2D.new()
		_halo.fill = GradientTexture2D.FILL_RADIAL
		_halo.fill_from = Vector2(0.5, 0.5)
		_halo.fill_to = Vector2(1.0, 0.5)
		_halo.width = 64
		_halo.height = 64
		_halo.gradient = gr
	var s := Sprite3D.new()
	s.texture = _halo
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.transparent = true
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	s.pixel_size = across / 64.0
	s.modulate = Color(1.3, 1.2, 1.05, alpha)
	return s
