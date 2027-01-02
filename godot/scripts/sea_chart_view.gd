class_name SeaChartView
extends CanvasLayer
## CHART1 (29 Dec 2026; Adam: "once we're zoomed out all the way, or almost all the way, potentially changing to a old C charting map style view"):
## zoomed far out, the picture becomes an old sea chart. The chart is a sheet of paper that lies on the sea, in a small world of its own (a viewport
## beside the game's), seen by the same camera: so every coast is where it was, and the wheel, turning and tilting work as always. It fades in over the
## picture. Once it covers it, the game's own 3D picture is not drawn at all (the window's `disable_3d`): no node is hidden or changed for it, so
## everything is as before when it comes back, and the game goes on meanwhile. Rules: sea_chart_rules.gd; numbers: data/sea_chart.json; the drawings:
## tools/seachart/draw_chart.py. Scripted games and tests never see it, unless they start with --seachart.

const Rules := preload("res://scripts/sea_chart_rules.gd")
const DIR := "res://ui/seachart/"
const LETTERS := 96                       # dots a letter is made with; its size on the sheet is in metres

static var allowed := -1                  # may it come at all in this run? (start words)

var main
var f
var cam: Camera3D
var share := 0.0                          # how far it has come: 0 = the game's picture, 1 = the chart
var build_ms := 0.0                         # how long the making of the sheet took, once a game
var is_on := false                        # it is wanted
var why := ""                             # why it is not, while the camera is far enough off
var full := false                         # the game's own picture is not drawn now
var switched := true                      # Menu, Graphics
var fly := {}                             # the flight to a town under way
var picked := ""                          # the boat whose slip is open
var over := ""                            # what the mouse is on: "town 2", "boat ..."
var ships := {}                           # id -> {"b": facts, "p", "to", "a": how strong, "right", "sea"}
var towns := []                           # [{"id", "at", "name", "stage", "dim", "half", "tall", "label", "place"}]
var beasts := {}                          # CHART3: id and place -> {"b": facts (sea_chart_rules.gd, beasts), "a": how strong, "there": it belongs on the chart, "up": nothing is over it, "ways": courses near it}
var ms := 0.0                             # how long the last look at the boats took

var _vp: SubViewport
var _eye: Camera3D
var _pic: TextureRect
var _slip: PanelContainer
var _slip_for := ""
var _isles := {}                          # name -> {"mat", "label", "low", "known", "s", "coast"}
var _town_mm: MultiMesh
var _ship_mm: MultiMesh
var _beast_mm: MultiMesh
var _wave_mm: MultiMesh
var _terra := []                          # FOG1: "Terra incognita" on water nobody has sailed: [{"label", "at", "on"}]
var _wave_isle := PackedInt32Array()      # FOG1: the island a small wave would lie on (-1: none)
var _wave_at := PackedVector2Array()
var _wave_pic := PackedInt32Array()
var _courses := []                        # the lines of the routes, and those of single boats on their way
var _ways := []
var _beast_sig := ""
var _beast_seen := ""
var _beast_news := ""
var _mats := []                           # those that turn with the view
var _routes: MeshInstance3D
var _lit: MeshInstance3D
var _routes_sig := ""
var _lit_sig := ""
var _fonts := {}
var _noise: Texture2D
var _then := 0                            # the real clock at the last picture (the game's speed and pause do not touch the change)
var _look := 0.0
var _look_towns := 0.0
var _warm := 0
var _trying := false                      # it is being drawn unseen, in this one picture
var _yaw := INF                           # how the names were last laid out: turned so far, and so tall
var _tall_was := 1.0
var _hand := false


static func start(main_, field_) -> void:
	Rules.ready()
	if allowed < 0:
		var args := OS.get_cmdline_user_args()
		allowed = 1 if args.has("--seachart") or Array(args).all(func(a): return a == "--play" or a.begins_with("--report=") or Lands.mine(a)) else 0
	if allowed == 0 or field_ == null or field_.land != "island":
		return
	var v := SeaChartView.new()
	v.main = main_
	v.f = field_
	v.cam = main_.cam
	main_.add_child(v)


static func can(yes: bool) -> void:
	allowed = 1 if yes else 0


func _init() -> void:
	name = "SeaChart"
	layer = -1                                                # over the 3D picture, under every sign, panel and button
	process_priority = 100                                    # after the camera has moved


func _ready() -> void:
	add_to_group(&"graphics")
	graphics_changed([])
	visible = false


func _exit_tree() -> void:
	_bare(false)
	_cursor(false)


## Menu, Graphics: the switch.
func graphics_changed(_what: Array) -> void:
	switched = Quality.on("chart")


## The game's own picture, drawn or not.
func _bare(yes: bool) -> void:
	if yes == full:
		return
	full = yes
	get_tree().root.disable_3d = yes


# ---------------------------------------------------------------- the change

func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var dt := minf((now - _then) / 1e6, 0.1)                   # (a slow picture does not make it jump)
	_then = now
	_fly(dt)
	why = "off" if not switched else Rules.needs_ground(f)
	var sliders = main.get_node_or_null("LightSliders")
	if why == "" and sliders != null and sliders.seen():
		why = "light"                                          # F2: he is setting the light: it has to be seen
	is_on = Rules.wanted(cam.cur_dist, is_on, why == "")
	if _trying:
		_try_over()
	if _warm < int(Rules.cfg.warm) and not full:
		_warm += 1
	if _vp == null and switched and _warm >= int(Rules.cfg.try.after):
		_build()                                               # with the first pictures of the town, which are long ones anyway (or as he switches it on): later it would be a hitch in his first zoom out
		_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		if not is_on and share == 0.0:
			_try()
	if not is_on and share == 0.0:
		return
	if _warm <= 1 and is_on:
		share = 1.0                                            # a game that opens far out opens on the chart
	share = move_toward(share, 1.0 if is_on else 0.0, dt / float(Rules.cfg.fade))
	if _vp == null:
		_build()
	var shown := share > 0.0
	if visible != shown:
		visible = shown
		_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if shown else SubViewport.UPDATE_DISABLED
		_look = 0.0
		_look_towns = 0.0
		if not shown:
			_shut()
	_bare(share >= 1.0 and _warm >= int(Rules.cfg.warm))
	if not shown:
		return
	var size := get_window().size
	if _vp.size != size:
		_vp.size = size
	_eye.global_transform = cam.global_transform
	_eye.fov = cam.fov
	_pic.modulate = Color(1, 1, 1).lerp(_c(Rules.cfg.night.lamp), _night())
	_pic.modulate.a = Rules.soft(share)
	_turn()
	_look_towns -= dt
	if _look_towns <= 0.0:
		_look_towns = 1.0
		_see_towns()
	_look -= dt
	if _look <= 0.0:
		_look = float(Rules.cfg.boats.every)
		_see_boats()
	_sail(dt)
	_see_beasts(dt)
	_slip_place()


## CHARTFIRST: the sheet is drawn once, unseen, so that the card has its programs, pictures and letters before he zooms out (on his PC the first zoom out
## had one picture of 192 ms, for that). It is seen from where the whole of it fits; on the screen it is one dot in the corner, a hundredth strong.
func _try() -> void:
	_trying = true
	var T: Dictionary = Rules.cfg.try
	_eye.global_transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(T.at[0], T.at[1], T.at[2]))
	_eye.fov = cam.fov
	_pic.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_pic.size = Vector2.ONE
	_pic.modulate = Color(1, 1, 1, float(T.strong))
	_see_towns()
	_turn()
	_see_boats()
	_sail(1.0)
	_see_beasts(1000.0)
	visible = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


## The picture after: everything as if it had never been drawn.
func _try_over() -> void:
	_trying = false
	visible = false
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ships.clear()                                              # (they are put where they are when the chart comes)
	beasts.clear()
	_beast_sig = ""
	_yaw = INF


## How dark it is outside (0 by day, 1 at night), as the lamps have it.
func _night() -> float:
	return 1.0 - smoothstep(-0.12, 0.12, sin((float(main.light_h) - 6.0) / 12.0 * PI))


func _shut() -> void:
	beasts.clear()                                             # (when the chart comes again they are simply there)
	_beast_sig = ""
	picked = ""
	over = ""
	_cursor(false)


func _cursor(hand: bool) -> void:
	if hand != _hand:
		_hand = hand
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hand else Input.CURSOR_ARROW)


# ---------------------------------------------------------------- the sheet

static func _c(a: Array) -> Color:
	return Color(a[0], a[1], a[2])


static func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


func _rect() -> Rect2:
	var r: Array = Rules.cfg.sheet.rect
	return Rect2(r[0], r[1], r[2], r[3])


func _font(which: String, spaced := 0) -> Font:
	var key := which + str(spaced)
	if not _fonts.has(key):
		var v := FontVariation.new()
		v.base_font = load(DIR + "font/IMFeP%s28P.ttf" % which)
		v.spacing_glyph = spaced
		_fonts[key] = v
	return _fonts[key]


func _mat(shader: String, over_: int, more := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/sea_chart_%s.gdshader" % shader)
	m.render_priority = over_
	var S: Dictionary = Rules.cfg.sheet
	for k in {"paper": 0, "ink": 0, "table": 0}:
		m.set_shader_parameter(k, _v(S[k]))
	m.set_shader_parameter("rect", Vector4(S.rect[0], S.rect[1], S.rect[2], S.rect[3]))
	m.set_shader_parameter("margin", float(S.margin))
	m.set_shader_parameter("noise_tex", _noise)
	for k in more:
		m.set_shader_parameter(k, more[k])
	return m


func _put(mesh: Mesh, mat: Material, at := Vector2.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = Vector3(at.x, 0.0, at.y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vp.add_child(mi)
	return mi


func _flat(w: float, h: float) -> PlaneMesh:
	var p := PlaneMesh.new()
	p.size = Vector2(w, h)
	return p


func _build() -> void:
	var t0 := Time.get_ticks_usec()
	_noise = load("res://textures/noise.png")
	_vp = SubViewport.new()
	_vp.name = "Paper"
	_vp.own_world_3d = true
	_vp.world_3d = World3D.new()
	_vp.msaa_3d = Viewport.MSAA_DISABLED                       # (every edge on it is soft by itself)
	_vp.gui_disable_input = true
	_vp.handle_input_locally = false
	_vp.positional_shadow_atlas_size = 0
	_vp.size = get_window().size
	add_child(_vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = _c(Rules.cfg.sheet.table)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	_eye = Camera3D.new()
	_eye.near = 5.0
	_eye.far = 9000.0
	_vp.add_child(_eye)
	_eye.current = true
	_pic = TextureRect.new()
	_pic.texture = _vp.get_texture()
	_pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pic)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var S: Dictionary = Rules.cfg.sheet
	_put(_flat(float(S.far) * 2.0, float(S.far) * 2.0), _mat("sheet", 0, {"frame": float(S.frame), "bar": float(S.bar)}))
	_winds()
	for i in Island.isles.size():
		_isle(i)
	_waves()
	UnknownSea.ready()
	for q in UnknownSea.cfg.words.at:
		var l := _label(str(Rules.cfg.isles.unknown[0]), "Iit", float(UnknownSea.cfg.words.size), 4, int(UnknownSea.cfg.words.spaced))
		l.modulate.a = 0.72
		l.visible = false
		_terra.append({"label": l, "at": Vector2(q[0], q[1]), "on": false})
	_beast_mm = _signs("beasts", Vector2(4, 2), Vector2(0.5, 0.5), 2)
	_beast_mm.instance_count = 16
	_beast_mm.visible_instance_count = 0
	_ornaments()
	_routes = _put(null, _mat("line", 5, _dots()))
	var red := _dots()
	red.col = Vector3(0.62, 0.14, 0.08)
	red.strong = 1.0
	red.wide = float(Rules.cfg.boats.route.wide) * 1.5
	_lit = _put(null, _mat("line", 6, red))
	var T: Dictionary = Rules.cfg.towns
	_town_mm = _signs("towns", Vector2(3, 3), Vector2(0.5, float(T.foot)), 7)
	_ship_mm = _signs("ships", Vector2(4, 2), Vector2(0.5, 0.76), 9)
	_build_slip()
	build_ms = (Time.get_ticks_usec() - t0) / 1000.0


func _dots() -> Dictionary:
	var R: Dictionary = Rules.cfg.boats.route
	return {"col": _v(Rules.cfg.sheet.ink), "wide": float(R.wide), "dash": float(R.dash), "gap": float(R.gap), "strong": float(R.strong)}


## Many small drawings from one picture (shaders/sea_chart_sign.gdshader).
func _signs(picture: String, cells: Vector2, foot: Vector2, over_: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _flat(1.0, 1.0)
	mm.custom_aabb = AABB(Vector3(-5000, -10, -5000), Vector3(10000, 20, 10000))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _mat("sign", over_, {"pic": load(DIR + picture + ".png"), "cells": cells, "foot": foot})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vp.add_child(mi)
	_mats.append(mi.material_override)
	return mm


## Straight and bent lines as one mesh: [[points, Color]]. UV.x = metres along, UV.y = metres across.
static func lines_mesh(list: Array) -> ArrayMesh:
	const PAD := 4.0                                           # room beside a line for its soft edge
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	for l in list:
		var p: PackedVector2Array = l[0]
		var run := 0.0
		for i in p.size():
			var d := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized()
			var n := Vector2(-d.y, d.x) * PAD
			if i > 0:
				run += p[i].distance_to(p[i - 1])
				var k := v.size()
				idx.append_array([k - 2, k - 1, k, k, k - 1, k + 1])
			for s in [-1.0, 1.0]:
				v.append(Vector3(p[i].x + n.x * s, 0.0, p[i].y + n.y * s))
				uv.append(Vector2(run, PAD * s))
				col.append(l[1])
	if v.is_empty():
		return null
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## The lines of the winds: from the rose, and from the points of a hidden ring round it.
func _winds() -> void:
	var L: Dictionary = Rules.cfg.lines
	var mid := Vector2(Rules.cfg.rose.at[0], Rules.cfg.rose.at[1])
	var r := _rect()
	var list := []
	var points := [mid]
	for k in 16:
		var p := mid + Vector2.from_angle(TAU * k / 16.0) * float(L.ring)
		if r.has_point(p):
			points.append(p)
	for i in points.size():
		for w in Rules.winds(points[i], r):
			if i == 0 or int(w[2]) < 2:
				list.append([PackedVector2Array([w[0], w[1]]), _c(L.colours[w[2]])])
	_put(lines_mesh(list), _mat("line", 1, {"col": Vector3.ONE, "wide": float(L.wide), "strong": float(L.strong)}))


func _isle(i: int) -> void:
	var s: Dictionary = Island.isles[i]
	var nm := str(s.name)
	var path := DIR + "isle_%s.png" % nm
	var S: Dictionary = Rules.cfg.sheet
	var o := {"s": s, "known": 1.0 if Chart.known(nm) else 0.0, "coast": [], "reach": 0.0}
	if ResourceLoader.exists(path):
		o["mat"] = _mat("isle", 3, {"pic": load(path), "wash": _v(S.wash.get(nm, S.wash.other)), "wash_much": float(S.wash_much), "known": o.known})
		o["sheet"] = _put(_flat(s.half * 2.0, s.half * 2.0), o.mat, s.at)
	var k := maxi(int(6.0 / float(s.cell)), 1)
	for z in range(0, int(s.n), k):
		for x in range(0, int(s.n), k):
			if float(s.sd[z * int(s.n) + x]) > 0.0 and float(s.sd[z * int(s.n) + x]) < 14.0:
				o.coast.append(Vector2(x, z) * float(s.cell) - Vector2.ONE * float(s.half))
				o.reach = maxf(o.reach, o.coast[-1].length())
	var words := str(s.cfg.get("name", nm)).get_slice(" (", 0)
	o["label"] = _label(words.to_upper(), "Irm", float(Rules.cfg.isles.name), 4, 12)
	var U: Array = Rules.cfg.isles.unknown
	o["dark"] = _label(str(U[0]), "Iit", float(Rules.cfg.isles.unknown_size[0]), 4)
	o["dark2"] = _label(str(U[1]), "Iit", float(Rules.cfg.isles.unknown_size[1]), 4)
	_isles[nm] = o


## Words on the sheet. high: how tall its letters are, in metres.
func _label(text: String, font: String, high: float, over_: int, spaced := 0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = _font(font, spaced)
	l.font_size = LETTERS
	l.pixel_size = high / LETTERS
	l.outline_size = 14
	l.modulate = _c(Rules.cfg.sheet.ink)
	l.outline_modulate = Color(_c(Rules.cfg.sheet.paper), 0.85)
	l.no_depth_test = true
	l.double_sided = true
	l.shaded = false
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	l.render_priority = over_ + 1
	l.outline_render_priority = over_
	l.alpha_cut = Label3D.ALPHA_CUT_DISABLED
	_vp.add_child(l)
	return l


func _waves() -> void:
	var W: Dictionary = Rules.cfg.waves
	var rng := RandomNumberGenerator.new()
	rng.seed = int(W.seed)
	var r := _rect().grow(-30.0)
	var R: Dictionary = Rules.cfg.rose
	var C: Dictionary = Rules.cfg.scroll
	var clear := [Rect2(R.at[0] - R.size * 0.55, R.at[1] - R.size * 0.55, R.size * 1.1, R.size * 1.1), Rect2(C.at[0] - C.size[0] * 0.55, C.at[1] - C.size[1] * 0.55, C.size[0] * 1.1, C.size[1] * 1.4)]
	for w in Rules.cfg.winds.at:
		clear.append(Rect2(w[0], w[1], 0, 0).grow(float(Rules.cfg.winds.size) * 0.5))
	var put := []
	for i in int(W.tries):
		var p := Vector2(rng.randf_range(r.position.x, r.end.x), rng.randf_range(r.position.y, r.end.y))
		if clear.any(func(q): return q.has_point(p)) or put.any(func(q): return q.distance_to(p) < float(W.apart)):
			continue
		if range(16).any(func(k): 
			var q := p + Vector2.from_angle(TAU * k / 16.0) * float(W.off)
			return Island.which(q.x, q.y) == 0 and Island.coast(q.x, q.y) > -20.0):
			continue
		put.append(p)
		var on_ := -1
		for k in 16:                                          # (FOG1: a wave where another island lies is there until that is known)
			var q := p + Vector2.from_angle(TAU * k / 16.0) * float(W.off)
			if Island.which(q.x, q.y) > 0 and Island.coast(q.x, q.y) > -20.0:
				on_ = Island.which(q.x, q.y)
		_wave_isle.append(on_)
	var mm := _signs("waves", Vector2(4, 2), Vector2(0.5, 0.5), 2)
	_wave_mm = mm
	_wave_at = PackedVector2Array(put)
	mm.instance_count = put.size()
	for i in put.size():
		var s := float(W.size) * rng.randf_range(0.85, 1.2)
		mm.set_instance_transform(i, _at(put[i], Vector2(s, s * 0.5)))
		_wave_pic.append(rng.randi() % 8)
		mm.set_instance_custom_data(i, Color(_wave_pic[i], 1.0, 0.8, 0.0))


## (the sign's shader lays the drawing out round its foot: only its size and place are here)
static func _at(p: Vector2, size: Vector2) -> Transform3D:
	return Transform3D(Basis(Vector3(size.x, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, size.y)), Vector3(p.x, 0.0, p.y))


## The rose of the winds, the scroll with the title, and the bar that shows how long two hundred passi are.
func _ornaments() -> void:
	var R: Dictionary = Rules.cfg.rose
	var C: Dictionary = Rules.cfg.scroll
	var W: Dictionary = Rules.cfg.winds
	for o in [["rose", R.at, [R.size, R.size]], ["scroll", C.at, C.size], ["winds", W.at[0], [W.size, W.size], 0], ["winds", W.at[1], [W.size, W.size], 1]]:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = load(DIR + str(o[0]) + ".png")
		m.albedo_color = Color(1, 1, 1, 0.92)
		if o.size() > 3:                                       # (the two heads share a picture)
			m.uv1_scale = Vector3(0.5, 1, 1)
			m.uv1_offset = Vector3(0.5 * o[3], 0, 0)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.no_depth_test = true
		m.disable_fog = true
		m.render_priority = 4
		_put(_flat(o[2][0], o[2][1]), m, Vector2(o[1][0], o[1][1]))
	var B: Dictionary = Rules.cfg.scale
	var long := float(B.passi) * float(B.metres)
	var one := long / float(B.parts)
	var a := Vector2(float(B.at[0]) - long * 0.5, float(B.at[1]))
	var ink := Color.WHITE
	var thin := []
	var thick := []
	for y in [-2.5, 2.5]:
		thin.append([PackedVector2Array([a + Vector2(0, y), a + Vector2(long, y)]), ink])
	for i in int(B.parts) + 1:
		thin.append([PackedVector2Array([a + Vector2(one * i, -5.5), a + Vector2(one * i, 2.5)]), ink])
		var n := _label(str(int(float(B.passi) / float(B.parts) * i)), "Iit", 13.0, 4)
		n.position = Vector3(a.x + one * i, 0.0, a.y - 13.0)
		n.rotation.x = -PI / 2.0
		if i % 2 == 0 and i < int(B.parts):
			thick.append([PackedVector2Array([a + Vector2(one * i, 0), a + Vector2(one * (i + 1), 0)]), ink])
	_put(lines_mesh(thin), _mat("line", 4, {"wide": 0.9, "strong": 0.95}))
	_put(lines_mesh(thick), _mat("line", 4, {"wide": 4.6, "strong": 0.85}))
	var w := _label("Scala di passi", "Iit", 15.0, 4)
	w.position = Vector3(a.x + long * 0.5, 0.0, a.y + 14.0)
	w.rotation.x = -PI / 2.0


# ---------------------------------------------------------------- what turns with the view

func _lay(l: Label3D, at: Vector2, yaw: float, tall: float) -> void:
	l.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3(1.0, tall, 1.0)), Vector3(at.x, 0.0, at.y))


## How much longer things are drawn where the view is laid flat, so that they can still be read.
func _tall() -> float:
	return clampf(1.0 / maxf(sin(-cam.cur_pitch), 0.1), 1.0, 1.7)


var _seen_pic: ImageTexture = null        # EXPLORE1: the map of what has been seen, for islands that are seen in part
var _seen_for := -1


func _turn() -> void:
	var yaw: float = cam.cur_yaw
	var tall := _tall()
	for m in _mats:
		m.set_shader_parameter("turn", yaw)
		m.set_shader_parameter("tall", tall)
	for nm in _isles:
		var o: Dictionary = _isles[nm]
		var known := 1.0 if Chart.known(nm) else 0.0
		var partly := 1.0 if known < 0.5 and UnknownSea.on() and UnknownSea.shows(nm) else 0.0   # EXPLORE1: its coast is inked in as his boats pass it
		if o.known != known or o.get("partly", 0.0) != partly:
			o.known = known
			o["partly"] = partly
			if o.has("mat"):
				o.mat.set_shader_parameter("known", maxf(known, partly))
				o.mat.set_shader_parameter("partly", partly)
			_yaw = INF
		if partly > 0.5 and o.has("mat") and o.get("seen_v", -1) != UnknownSea.version:
			o["seen_v"] = UnknownSea.version
			if _seen_pic == null:
				_seen_pic = ImageTexture.create_from_image(UnknownSea.picture())
			elif _seen_for != UnknownSea.version:
				_seen_pic.update(UnknownSea.picture())
			_seen_for = UnknownSea.version
			var R: Array = UnknownSea.cfg.map.rect
			o.mat.set_shader_parameter("seen", _seen_pic)
			o.mat.set_shader_parameter("seen_rect", Vector4(R[0], R[1], 1.0 / float(R[2]), 1.0 / float(R[3])))
		o.label.visible = known > 0.5
		o.dark.visible = known < 0.5 and not UnknownSea.on()
		o.dark2.visible = known < 0.5 and not UnknownSea.on()
		if o.has("sheet"):                                    # FOG1: what nobody has seen is not drawn
			o.sheet.visible = maxf(known, partly) > 0.5 or not UnknownSea.on()
	if is_inf(_yaw) or absf(angle_difference(_yaw, yaw)) > 0.12 or absf(_tall_was - tall) > 0.08:
		_yaw = yaw
		_tall_was = tall
		_place_names()
	for nm in _isles:
		var o: Dictionary = _isles[nm]
		_lay(o.label, o.place, yaw, tall)
		_lay(o.dark, o.s.at, yaw, tall)
		_lay(o.dark2, o.s.at + Rules.seen_from(yaw, 0.0, 19.0 * tall), yaw, tall)
	for t in towns:
		_lay(t.label, t.at + Rules.seen_from(yaw, t.place.x, t.place.y), yaw, tall)
	for q in _terra:
		q.label.visible = UnknownSea.on() and q.on
		_lay(q.label, q.at, yaw, tall)


# ---------------------------------------------------------------- CHART3: the monsters and pictures

## Which there are and where, worked out again when an island is charted, a town or a route comes or goes, or another game begins.
func _plan_beasts() -> void:
	if Chart.beasts == 0:                                      # a new game: its own number, kept in its save (a scripted game always has the same)
		Chart.beasts = 1 if OS.get_cmdline_user_args().has("--seachart") else randi_range(1, 1 << 30)
	var known := _isles.keys().filter(func(nm): return Chart.known(nm))
	known.append(UnknownSea.on())
	var places := towns.map(func(t): return {"at": t.at.snapped(Vector2(20, 20)), "reach": t.half + 26.0 + _wide(t.label), "name": t.name})
	var ends := _courses.map(func(w): return [w.size(), w[0].snapped(Vector2.ONE), w[-1].snapped(Vector2.ONE)])
	var sig := "%d %s %s %s" % [Chart.beasts, known, ends, places]
	if sig == _beast_sig:
		_near_ways()
		return
	_beast_sig = sig
	var isles := []
	for nm in _isles:
		isles.append({"name": nm, "at": _isles[nm].s.at, "reach": _isles[nm].reach, "known": Chart.known(nm)})
	var dark := UnknownSea.on()
	var list := Rules.beasts(Chart.beasts, isles, _courses, places, UnknownSea.dark_round if dark else Callable(), int(UnknownSea.cfg.words.monsters) if dark else 0)
	for q in _terra:
		q.on = dark and UnknownSea.dark_round(q.at, 70.0)
	for id in beasts:
		beasts[id].there = false
	for b in list:
		var o: Dictionary = beasts.get_or_add("%s %d %d" % [b.id, b.at.x, b.at.y], {"a": -1.0, "up": true})
		o.b = b
		o.there = true
	for i in _wave_at.size():                                  # no small wave under one
		var free := list.all(func(b): return b.at.distance_to(_wave_at[i]) > b.room * 0.86 + 8.0)
		if _wave_isle[i] > 0 and (not dark or Chart.known(str(Island.isles[_wave_isle[i]].name))):
			free = false
		if dark and not UnknownSea.seen_at(_wave_at[i]):       # FOG1: bare paper where nobody has sailed
			free = false
		_wave_mm.set_instance_custom_data(i, Color(_wave_pic[i], 1.0, 0.8 if free else 0.0, 0.0))
	_yaw = INF
	_near_ways()


## Which courses come near which of them (single boats set out and arrive: only this is looked at anew).
func _near_ways() -> void:
	for id in beasts:
		var b: Dictionary = beasts[id].b
		beasts[id].ways = (_courses + _ways).filter(func(w): return Rules.near_way(b.at, w) < b.room + float(Rules.cfg.beasts.calm))
	_beast_seen = ""


## The boxes of all that nothing may lie under: names, towns and ships; as he sees them, in metres.
func _in_the_way(r: Vector2, d: Vector2, k: float) -> Array:
	var out := []
	for nm in _isles:
		var o: Dictionary = _isles[nm]
		for l in [o.label, o.dark, o.dark2]:
			if l.visible:
				out.append(_name_box(l, r, d, k))
	for q in _terra:
		if q.label.visible:
			out.append(_name_box(q.label, r, d, k))
	for t in towns:
		var q := Vector2(t.at.dot(r), t.at.dot(d))
		out.append(_name_box(t.label, r, d, k))
		out.append(Rect2(q.x - t.half, q.y - t.tall * k, t.half * 2.0, t.tall * k + 10.0))
	for id in ships:
		var s: Dictionary = ships[id]
		if s.there or s.a > 0.0:
			var size := float((Rules.cfg.boats.kinds.get(str(s.b.kind), Rules.cfg.boats.kinds.gozzo) as Array)[1])
			out.append(Rect2(s.p.dot(r) - size * 0.5, s.p.dot(d) - size * 0.76 * k, size, size * k))
	return out


func _name_box(l: Label3D, r: Vector2, d: Vector2, k: float) -> Rect2:
	if not l.has_meta(&"wide"):
		l.set_meta(&"wide", _wide(l))
	var at := Vector2(l.position.x, l.position.z)
	var size := Vector2(l.get_meta(&"wide"), LETTERS * l.pixel_size * 1.1 * k)
	return Rect2(Vector2(at.dot(r), at.dot(d)) - size * 0.5, size)


## They come up and dive. Looked at when the view turns or the boats have moved, not in every picture.
func _see_beasts(dt: float) -> void:
	var news := "%d %d %s %s" % [Chart.beasts, Chart.version, _routes_sig, get_meta(&"towns", "")]
	if news != _beast_news or Chart.beasts == 0 or _beast_sig == "":
		_beast_news = news
		_plan_beasts()
	if is_inf(_yaw):
		_turn()                                                # (the names find their places first)
	var B: Dictionary = Rules.cfg.beasts
	var now := "%.3f %.3f" % [cam.cur_yaw, cam.cur_pitch]
	if now != _beast_seen or _look == float(Rules.cfg.boats.every):
		_beast_seen = now
		var k := _tall()
		var r := Rules.seen_from(cam.cur_yaw, 1.0, 0.0)
		var d := Rules.seen_from(cam.cur_yaw, 0.0, 1.0)
		var over_it := _in_the_way(r, d, k)
		for id in beasts:
			var o: Dictionary = beasts[id]
			var box := Rules.beast_box(o.b.cell, o.b.mirrored, k)
			box.position += Vector2(o.b.at.dot(r), o.b.at.dot(d))
			box = box.grow(float(B.shy if o.up else B.calm))
			o.up = o.there and not over_it.any(func(q): return box.intersects(q)) and not o.ways.any(func(w): return Rules.way_crosses(w, r, d, box))
	var i := 0
	for id in beasts.keys():
		var o: Dictionary = beasts[id]
		o.a = float(o.up) if o.a < 0.0 and share < 1.0 else move_toward(maxf(o.a, 0.0), float(o.up), dt * float(B.dive))
		if o.a <= 0.0:
			if not o.there:
				beasts.erase(id)
			continue
		if i < _beast_mm.instance_count:
			_beast_mm.set_instance_transform(i, _at(o.b.at, Vector2(B.size[0], B.size[1])))
			_beast_mm.set_instance_custom_data(i, Color(o.b.cell, -1.0 if o.b.mirrored else 1.0, o.a * float(B.strong), 0.0))
			i += 1
	_beast_mm.visible_instance_count = i


func _wide(l: Label3D) -> float:
	return l.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, LETTERS).x * l.pixel_size


## Each name finds its place beside its island or town: where it covers no land, no drawing and no other name. Boxes are as he sees them, in metres.
func _place_names() -> void:
	var yaw := _yaw
	var k := _tall_was
	var r := Vector2(cos(yaw), -sin(yaw))
	var d := Vector2(sin(yaw), cos(yaw))
	var seen := func(p: Vector2) -> Vector2: return Vector2(p.dot(r), p.dot(d))
	var taken: Array = []
	for t in towns:
		var c: Vector2 = seen.call(t.at)
		taken.append(Rect2(c.x - t.half, c.y - t.tall * k, t.half * 2.0, t.tall * k + 10.0))
	for nm in _isles:
		if _isles[nm].known < 0.5 and not UnknownSea.on():
			var c: Vector2 = seen.call(_isles[nm].s.at)
			var w := _wide(_isles[nm].dark)
			taken.append(Rect2(c.x - w * 0.5, c.y - 14.0 * k, w, 42.0 * k))
	for t in towns:
		var w := _wide(t.label)
		var h := float(Rules.cfg.towns.name) * k
		var up: float = t.tall * k
		var c: Vector2 = seen.call(t.at)
		t["place"] = _best(c, [Vector2(t.half + 6.0 + w * 0.5, -up * 0.32), Vector2(-t.half - 6.0 - w * 0.5, -up * 0.32), Vector2(0.0, 14.0 + h * 0.5), Vector2(0.0, -up - h * 0.6),
			Vector2(t.half * 0.7 + w * 0.5, 12.0 + h * 0.4), Vector2(-t.half * 0.7 - w * 0.5, 12.0 + h * 0.4)], Vector2(w, h * 0.9), taken, r, d) - c
	for q in _terra:
		if UnknownSea.on() and q.on:
			var c: Vector2 = seen.call(q.at)
			var w := _wide(q.label)
			taken.append(Rect2(c.x - w * 0.5, c.y - 18.0 * k, w, 36.0 * k))
	for nm in _isles:
		var o: Dictionary = _isles[nm]
		if o.known < 0.5 and UnknownSea.on():                 # (its name takes no room before it is known)
			o["place"] = o.s.at
			continue
		var lo := Vector2.INF
		var hi := -Vector2.INF
		for p in o.coast:
			var q: Vector2 = seen.call(p)
			lo = lo.min(q)
			hi = hi.max(q)
		if o.coast.is_empty():
			lo = -Vector2.ONE * 60.0
			hi = Vector2.ONE * 60.0
		var c: Vector2 = seen.call(o.s.at)
		var w := _wide(o.label)
		var h := float(Rules.cfg.isles.name) * k
		var m := (lo + hi) * 0.5
		var to := _best(c, [Vector2(m.x, hi.y + h), Vector2(m.x, lo.y - h * 0.9), Vector2(hi.x + w * 0.5 + 22.0, m.y), Vector2(lo.x - w * 0.5 - 22.0, m.y), Vector2(hi.x, hi.y + h * 0.6), Vector2(lo.x, hi.y + h * 0.6),
			Vector2(hi.x, lo.y - h * 0.4), Vector2(lo.x, lo.y - h * 0.4), Vector2(m.x, hi.y + h * 2.1)], Vector2(w, h * 0.9), taken, r, d)
		o["place"] = r * to.x + d * to.y


func _best(c: Vector2, tries: Array, size: Vector2, taken: Array, r: Vector2, d: Vector2) -> Vector2:
	var best := c
	var least := INF
	var sheet := _rect()
	for i in tries.size():
		var m: Vector2 = c + tries[i]
		var box := Rect2(m - size * 0.5, size)
		var bad := i * 0.4
		for k in 14:
			var q := m + Vector2(size.x * ((k % 7) / 6.0 - 0.5), size.y * (0.5 if k > 6 else -0.5))
			var p := r * q.x + d * q.y
			bad += 1.0 if Island.which(p.x, p.y) >= 0 and not UnknownSea.hides(p) and Island.coast(p.x, p.y) > -3.0 else 0.0
			bad += 0.0 if sheet.has_point(p) else 2.0
		for id in beasts:
			if beasts[id].there:
				var b: Dictionary = beasts[id].b
				var own := Rules.beast_box(b.cell, b.mirrored, _tall_was)
				own.position += Vector2(b.at.dot(r), b.at.dot(d))
				bad += float(Rules.cfg.beasts.avoid) if own.grow(8.0).intersects(box) else 0.0
		for t in taken:
			bad += 30.0 if (t as Rect2).grow(3.0).intersects(box) else 0.0
		if bad < least:
			least = bad
			best = m
	taken.append(Rect2(best - size * 0.5, size))
	return best


# ---------------------------------------------------------------- the towns

func _see_towns() -> void:
	var names: Dictionary = f.town_names()
	var sites: Dictionary = f.town_sites()
	var at := {}
	var n := {}
	for h in f.plots.houses:
		var pid := Play.plot_id(h)
		if h.kind == "annex" or int(Play.homes.get(pid, 0)) <= 0:
			continue                                           # nobody lives there: no house yet
		var t := int(Play.home_town.get(pid, 0))
		at[t] = at.get(t, Vector2.ZERO) + (h.m as Vector2)
		n[t] = int(n.get(t, 0)) + 1
	var list := []
	for t in names:
		if not Towns.ids().has(int(t)) and not sites.has(int(t)):
			continue
		var k := int(n.get(int(t), 0))
		if k == 0 and not sites.has(int(t)) and not bool(Towns.book(int(t)).placed):
			continue                                           # a new game: no well yet, so no town
		var place: Vector2 = at[int(t)] / k if k > 0 else (sites[int(t)].at if sites.has(int(t)) else Towns.book(int(t)).at)
		if place == Vector2.INF or not is_finite(place.x):
			continue
		list.append({"id": int(t), "at": place, "name": str(names[t]), "stage": Rules.stage(k), "dim": sites.has(int(t)), "houses": k})
	var sig := str(list)
	if sig == str(get_meta(&"towns", "")):
		return
	set_meta(&"towns", sig)
	for t in towns:
		t.label.queue_free()
	towns = list
	var T: Dictionary = Rules.cfg.towns
	_town_mm.instance_count = towns.size()
	for i in towns.size():
		var t: Dictionary = towns[i]
		var strong := float(T.dim) if t.dim else 1.0
		t["half"] = float(T.size) * [0.06, 0.09, 0.13, 0.16, 0.22, 0.19, 0.28, 0.27, 0.34][t.stage]
		t["tall"] = float(T.size) * [0.11, 0.15, 0.17, 0.2, 0.36, 0.38, 0.42, 0.42, 0.44][t.stage]
		t["label"] = _label(str(t.name), "Iit", float(T.name), 10)
		t.label.transparency = 1.0 - strong
		t["place"] = Vector2.ZERO
		_town_mm.set_instance_transform(i, _at(t.at, Vector2.ONE * float(T.size)))
	_yaw = INF
	_paint_towns()


func _paint_towns() -> void:
	for i in towns.size():
		var t: Dictionary = towns[i]
		var on := over == "town %d" % int(t.id)
		_town_mm.set_instance_custom_data(i, Color(t.stage, 1.0, float(Rules.cfg.towns.dim) if t.dim else 1.0, 1.0 if on else 0.0))
		t.label.modulate = Color(0.60, 0.13, 0.07) if on else _c(Rules.cfg.sheet.ink)


# ---------------------------------------------------------------- the boats

func _see_boats() -> void:
	var t0 := Time.get_ticks_usec()
	var lists := {}
	for t in Towns.ids():
		lists[int(t)] = DockFacts.boats(f, int(t))
	var all := Rules.boats(lists)
	for t in f._trade_ships:                                  # the traders from beyond the islands
		var node = f._trade_ships[t]
		if is_instance_valid(node) and node.visible:
			var post := TradePost.of(Towns.book(int(t)))
			var goods: Array = (post.get("export", {}) as Dictionary).keys() + (post.get("import", {}) as Dictionary).keys()
			all.append({"id": "trader %d" % int(t), "at": Vector2(node.position.x, node.position.z), "kind": "trader", "sea": true, "town": int(t), "say": "",
				"row": {"job": "trade", "title": str(f.town_names().get(int(t), "?")), "good": str(goods[0]) if not goods.is_empty() else "", "n": "", "sub": ""}})
	var B: Dictionary = Rules.cfg.boats
	var kept := {}
	for id in ships:
		if ships[id].there and ships[id].sea:
			kept[id] = true
	for id in ships:
		ships[id].there = false
	for b in Rules.apart(all, float(B.apart), kept):
		_ship(b.id, b, b.at, true)
	for t in towns:
		var kinds := Rules.in_harbour(all, t.id)
		if kinds.is_empty():
			continue
		var q := _off_quay(DockFacts.town_at(f, t.id))
		for i in kinds.size():
			var side := Vector2(-q[1].y, q[1].x) * float(B.harbour.step) * (i - (kinds.size() - 1) * 0.5)
			_ship("harbour %d %s" % [t.id, kinds[i]], {"id": "", "kind": kinds[i], "town": t.id, "at": q[0] + side, "row": {}}, q[0] + side, false)
	_see_routes()
	ms = (Time.get_ticks_usec() - t0) / 1000.0


func _ship(id: String, b: Dictionary, at: Vector2, sea: bool) -> void:
	var s: Dictionary = ships.get_or_add(id, {"p": at, "to": at, "a": 0.0, "right": true, "from": at, "t": 1.0})
	s.b = b
	s.sea = sea
	s.there = true
	if s.to.distance_to(at) > 120.0:                          # (set down somewhere else: it does not fly there)
		s.p = at
	s.right = Rules.to_right(at - s.to, cam.cur_yaw, s.right)
	s.from = s.p
	s.to = at
	s.t = 0.0


## The water off a town's quay: [the spot, the way out to sea].
func _off_quay(p: Vector2) -> Array:
	var out := Island.seaward(p.x, p.y)
	for i in 40:
		if Island.coast(p.x, p.y) < -float(Rules.cfg.boats.harbour.first):
			break
		out = Island.seaward(p.x, p.y)
		p += out * 4.0
	return [p, out]


func _sail(dt: float) -> void:
	var B: Dictionary = Rules.cfg.boats
	for id in ships.keys():
		var s: Dictionary = ships[id]
		s.t = minf(s.t + dt / float(B.every), 1.0)
		s.p = (s.from as Vector2).lerp(s.to, s.t)
		s.a = move_toward(s.a, 1.0 if s.there else 0.0, dt * 3.0)
		if s.a <= 0.0 and not s.there:
			ships.erase(id)
	if _ship_mm.instance_count < ships.size():
		_ship_mm.instance_count = ships.size() + 8
	_ship_mm.visible_instance_count = ships.size()
	var i := 0
	for id in ships:
		var s: Dictionary = ships[id]
		var K: Array = B.kinds.get(str(s.b.kind), B.kinds.gozzo)
		var size := float(K[1]) * (1.0 if s.sea else float(B.harbour.size))
		_ship_mm.set_instance_transform(i, _at(s.p, Vector2.ONE * size))
		_ship_mm.set_instance_custom_data(i, Color(int(K[0]) + (0 if s.sea else 4), 1.0 if s.right else -1.0, s.a, 1.0 if id == picked or over == "boat " + id else 0.0))
		i += 1


## The dotted courses of the routes, and in red the one of the boat whose slip is open.
func _see_routes() -> void:
	var list := []
	var said := {}
	for r in Routes.list:
		if Routes.is_land(r) or said.has("%d %d" % [mini(r.from, r.to), maxi(r.from, r.to)]):
			continue
		var w: PackedVector2Array = f._route_course(r)
		if w.size() > 1:
			said["%d %d" % [mini(r.from, r.to), maxi(r.from, r.to)]] = true
			list.append([soft_line(w), Color.WHITE])
	var fixed := list.size()
	for id in ships:
		if ships[id].sea and (ships[id].b.row as Dictionary).has("way") and (ships[id].b.row.way as PackedVector2Array).size() > 1:
			list.append([soft_line(ships[id].b.row.way), Color.WHITE])
	var sig := str(list.map(func(l): return [l[0].size(), l[0][0].snapped(Vector2.ONE), l[0][-1].snapped(Vector2.ONE)]))
	if sig != _routes_sig:
		_routes_sig = sig
		_routes.mesh = lines_mesh(list)
		var lines := list.map(func(l): return l[0])
		_courses = lines.slice(0, fixed)
		_ways = lines.slice(fixed)
	var lit := PackedVector2Array()
	if ships.has(picked):
		var row: Dictionary = ships[picked].b.row
		if row.has("routes") and not (row.routes as Array).is_empty():
			lit = f._route_course(row.routes[0])
		elif row.has("way"):
			lit = row.way
	var ls := "%s %d" % [picked, lit.size()]
	if ls != _lit_sig:
		_lit_sig = ls
		_lit.mesh = lines_mesh([[soft_line(lit), Color.WHITE]]) if lit.size() > 1 else null


## A course with its corners rounded.
static func soft_line(way: PackedVector2Array) -> PackedVector2Array:
	var a := PackedVector2Array()
	for p in way:
		if a.is_empty() or a[-1].distance_to(p) > 1.0:
			a.append(p)
	for k in 3:
		if a.size() < 3:
			break
		var b := PackedVector2Array([a[0]])
		for i in a.size() - 1:
			b.append(a[i].lerp(a[i + 1], 0.25))
			b.append(a[i].lerp(a[i + 1], 0.75))
		b.append(a[-1])
		a = b
	return a


# ---------------------------------------------------------------- the slip of paper beside a boat

func _build_slip() -> void:
	_slip = PanelContainer.new()
	_slip.name = "Slip"
	_slip.visible = false
	_slip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var b := StyleBoxFlat.new()
	b.bg_color = _c(Rules.cfg.sheet.paper).lightened(0.18)
	b.border_color = _c(Rules.cfg.sheet.ink)
	b.set_border_width_all(1)
	b.set_corner_radius_all(2)
	b.shadow_color = Color(0.1, 0.05, 0.0, 0.35)
	b.shadow_size = 5
	b.shadow_offset = Vector2(2, 3)
	b.content_margin_left = 13
	b.content_margin_right = 13
	b.content_margin_top = 7
	b.content_margin_bottom = 9
	_slip.add_theme_stylebox_override("panel", b)
	add_child(_slip)


func _slip_line(to: Control, text: String, size: int, font := "Iit") -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", _font(font))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", _c(Rules.cfg.sheet.ink))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	to.add_child(l)


func _slip_place() -> void:
	if picked == "" or not ships.has(picked) or not ships[picked].there:
		picked = ""
		_slip.visible = false
		_slip_for = ""
		return
	var s: Dictionary = ships[picked]
	var C := Rules.card(s.b, f.town_names())
	if str(C) + picked != _slip_for:
		_slip_for = str(C) + picked
		for c in _slip.get_children():
			_slip.remove_child(c)
			c.queue_free()
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 1)
		_slip.add_child(v)
		var K: Dictionary = Rules.cfg.card
		_slip_line(v, str(C.title), int(K.font) + 3)
		if str(C.way) != "":
			_slip_line(v, str(C.way), int(K.font))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		if str(C.good) != "" and CardKit.pic(str(C.good)) != null:
			CardKit.picture(h, str(C.good), 30)
		if str(C.n) != "":
			_slip_line(h, str(C.n), int(K.font) + 1)
		if h.get_child_count() > 0:
			v.add_child(h)
		else:
			h.free()
		if str(C.when) != "":
			_slip_line(v, str(C.when), int(K.small))
		_slip.reset_size()
	var at := cam.unproject_position(Vector3(s.p.x, 0.0, s.p.y)) + Vector2(Rules.cfg.card.off[0], Rules.cfg.card.off[1])
	var room := get_viewport().get_visible_rect().size - _slip.size - Vector2(8, 8)
	_slip.position = at.clamp(Vector2(8, 8), room).round()
	_slip.visible = not cam.is_position_behind(Vector3(s.p.x, 0.0, s.p.y))


# ---------------------------------------------------------------- the mouse

## The spot on the sheet under the mouse, or INF.
func _spot(pos: Vector2) -> Vector2:
	var o := cam.project_ray_origin(pos)
	var d := cam.project_ray_normal(pos)
	if d.y > -0.01:
		return Vector2.INF
	var p := o + d * (-o.y / d.y)
	return Vector2(p.x, p.z)


## What lies under the mouse: a boat first, then a town, its drawing or its name.
func at_mouse(pos: Vector2) -> String:
	var best := ""
	var near := float(Rules.cfg.boats.hit) * get_viewport().get_visible_rect().size.y / 900.0
	for id in ships:
		var s: Dictionary = ships[id]
		if not s.sea or not s.there:
			continue
		var K: Array = Rules.cfg.boats.kinds.get(str(s.b.kind), Rules.cfg.boats.kinds.gozzo)
		var mid: Vector2 = s.p + Rules.seen_from(cam.cur_yaw, 0.0, -float(K[1]) * float(Rules.cfg.boats.lift))
		var d := cam.unproject_position(Vector3(mid.x, 0.0, mid.y)).distance_to(pos)
		if d < near:
			near = d
			best = "boat " + str(id)
	if best != "":
		return best
	var p := _spot(pos)
	if p == Vector2.INF:
		return ""
	var r := Rules.seen_from(cam.cur_yaw, 1.0, 0.0)
	var dn := Rules.seen_from(cam.cur_yaw, 0.0, 1.0)
	for t in towns:
		var q: Vector2 = p - t.at
		var u := Vector2(q.dot(r), q.dot(dn))
		var w := _wide(t.label)
		var h := float(Rules.cfg.towns.name) * _tall()
		var up: float = t.tall * _tall()
		if Rect2(-t.half, -up, t.half * 2.0, up + 8.0).grow(6.0).has_point(u) or Rect2(t.place - Vector2(w, h) * 0.5, Vector2(w, h)).has_point(u):
			return "town %d" % int(t.id)
	return ""


func _unhandled_input(e: InputEvent) -> void:
	if not (is_on and share > 0.5):
		return
	if f.helm != null and f.helm.takes(e):                     # EXPLORE1: points on the water, here too
		get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseMotion and (e.button_mask & (MOUSE_BUTTON_MASK_MIDDLE | MOUSE_BUTTON_MASK_RIGHT)) == 0 and not e.alt_pressed:
		var o := at_mouse(e.position)
		if o != over:
			over = o
			_paint_towns()
			_cursor(o != "")
		get_viewport().set_input_as_handled()                  # (nothing on the ground, which is not seen, lights up under it)
	elif e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		get_viewport().set_input_as_handled()                  # (nor is anything there clicked)
		if e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not e.alt_pressed:
			click(at_mouse(e.position))
	elif e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE and picked != "":
		picked = ""
		get_viewport().set_input_as_handled()


func click(what: String) -> void:
	picked = what.trim_prefix("boat ") if what.begins_with("boat ") else ""
	for t in Chart.trips:                                      # EXPLORE1: a boat out exploring: he takes her in hand
		if picked == "x%d" % int(t.id) and not t.has("home") and f.helm != null:
			f.helm.take_trip(t)
	_look = 0.0
	if what.begins_with("town "):
		for t in towns:
			if t.id == int(what.trim_prefix("town ")):
				fly_to(t.at)


## To a town: straight down to it, slower at both ends. The wheel or a key takes the camera back at any moment.
func fly_to(at: Vector2) -> void:
	cam._take_over()
	var F: Dictionary = Rules.cfg.fly
	fly = {"t": 0.0, "a": cam.target, "b": Vector3(at.x, cam.top_h(at.x, at.y), at.y), "d0": cam.dist, "d1": float(F.dist), "p0": cam.pitch, "p1": deg_to_rad(float(F.pitch)), "set": [cam.target, cam.dist, cam.pitch, cam.yaw]}


func _fly(dt: float) -> void:
	if fly.is_empty():
		return
	if fly.set != [cam.target, cam.dist, cam.pitch, cam.yaw]:
		fly = {}                                               # (he moved the camera himself)
		return
	fly.t = minf(fly.t + dt / float(Rules.cfg.fly.seconds), 1.0)
	var u := Rules.soft(fly.t)
	var d: float = float(fly.d0) * pow(float(fly.d1) / float(fly.d0), u)
	var w := (float(fly.d0) - d) / maxf(float(fly.d0) - float(fly.d1), 0.001)      # (the town goes to the middle of the screen in a straight line)
	cam.target = (fly.a as Vector3).lerp(fly.b, w)
	cam.dist = d
	cam.pitch = lerpf(fly.p0, fly.p1, u)
	cam._apply()
	fly.set = [cam.target, cam.dist, cam.pitch, cam.yaw]
	if fly.t >= 1.0:
		fly = {}
