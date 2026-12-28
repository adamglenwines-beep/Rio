extends Node3D
## The scene of the game: the island (or the valley, the test ground), its sea, light and sky, and the test
## switches (_ui). The game itself is `field` (scripts/plot_field.gd).

const VERSION := "v1.519 · The finder of the first cause (nothing to see yet)"
static var keep_view := {}
var field: PlotField
static var keep_time := -1.0     # remembers the hour when the scene is rebuilt
static var _opened := false      # has the game been opened yet? (a rebuild of the scene is no opening)

# Limewash colours (brighter cousins of the pigment notes), trim, shutters.
const CREAM := Color(0.80, 0.75, 0.65)
const GREEN := Color(0.25, 0.47, 0.27)
const BROWN := Color(0.45, 0.31, 0.24)
const TEAL := Color(0.22, 0.48, 0.50)


# Building types the game places by name (data/households.json): the two harbour houses and the olive press.
## The cart shed: a low rubble-stone building with a cart arch. (It shared the old olive press's model, and stood there unseen when that one went: v1.473 to v1.483.)
const CART_SHED := {
	"name": "Press", "pos": Vector3.ZERO, "rot": 0.0, "w": 12.0, "d": 7.0, "floors": 1,
	"stone_wall": "Bricks078", "trim": CREAM, "shutter": BROWN, "seed": 113, "pitch": 19.0, "flowerbox": 0.0,
	"boat_door": Color(0.46, 0.33, 0.22), "tint": Color(1, 1, 1),
	"sides": {"front": {"bays": 4, "gf": ["win", "boat", "win", "door"]}},
}
var EXTRA := [
	{   # harbour-front tower house: boat stores below, four floors of rooms above
		"name": "Harbour1", "pos": Vector3(53, 0, -9.5), "rot": 0.0, "w": 5.6, "d": 7.0, "floors": 5,
		"tint": Color(0.84, 0.40, 0.36), "wear": 0.6, "trim": CREAM, "shutter": GREEN, "seed": 107,
		"ground_tint": Color(0.74, 0.71, 0.66), "string_course": true,
		"sides": {"front": {"bays": 2, "gf": ["boat", "boat"], "balc": {2: [0], 4: [1]}}, "right": "blank"},
	},
	{
		"name": "Harbour2", "pos": Vector3(58.6, 0, -9.5), "rot": 0.0, "w": 5.6, "d": 7.0, "floors": 4,
		"tint": Color(0.93, 0.76, 0.42), "wear": 0.5, "trim": CREAM, "shutter": TEAL, "seed": 109,
		"ground_tint": Color(0.78, 0.74, 0.68), "boat_door": Color(0.30, 0.42, 0.58),
		"sides": {"front": {"bays": 2, "gf": ["boat", "door"], "balc": {1: [0], 3: [0]}}, "left": "blank"},
	},
]


# The ready-made views of the number keys (v1.18).
var PLOT_VIEWS := [
	{"name": "field", "target": Vector3(0, 0, -4), "yaw": 0.0, "pitch": -50.0, "dist": 92.0, "fov": 42.0},
	{"name": "field-top", "target": Vector3(0, 0, -8), "yaw": 0.0, "pitch": -88.0, "dist": 118.0, "fov": 42.0},
	{"name": "field-east", "target": Vector3(4, 2, -8), "yaw": 62.0, "pitch": -24.0, "dist": 78.0, "fov": 42.0},
	{"name": "field-west", "target": Vector3(-8, 2, -4), "yaw": -48.0, "pitch": -30.0, "dist": 70.0, "fov": 42.0},
	{"name": "field-close", "target": Vector3(-6, 3, 6), "yaw": 24.0, "pitch": -14.0, "dist": 40.0, "fov": 46.0},
	{"name": "field-street", "target": Vector3(0, 2.6, 8), "yaw": 80.0, "pitch": -3.0, "dist": 16.0, "fov": 60.0},
]
var views := []                  # the list in use

var mats := {}
var env: Environment
var sun: DirectionalLight3D
var fill: DirectionalLight3D
var bounce: DirectionalLight3D
var full_renderer := false
var grade_tex: GradientTexture1D
const START_TIME := 15.4         # the scene opens mid-afternoon: sun about 30 degrees up, from the west
var base := {}
var time_h := START_TIME
var time_playing := false
var sun_follows := false         # F2: the sun follows the game's day clock (coin.json day.sun_follows; --fixedsun turns it off)
var moon: DirectionalLight3D
var sky_mat: ShaderMaterial
var time_slider: HSlider
var time_label: Label
const DEFAULT_TIME := 10.33      # the hour at which the sun sits where it always has in this scene
const SUN_TILT := 0.6747         # how far the sun's arc leans towards the sea (south), radians
const DAY_SECONDS := 90.0        # how long a full 24 hours takes when playing
var parallax_mats: Array[ShaderMaterial] = []
var parallax_mode := 2
const PARALLAX_NAMES := ["off", "simple", "deep"]
var valley_water: ShaderMaterial          # the sea (recoloured by the palette)
static var wcfg := {}                    # data/water.json
static var sea2_floor := false            # SEA2: the modelled sea floor at Cala (data/water.json sea2; --nosea2)
static var sea1_look := false             # SEA1: clear water at Cala (data/water.json sea1; Test tools; --nosea1)
var depth_ready := false                 # W1: a depth map was made for this scene's sea (the island map only)
var valley_sea: Sea                      # its moving surface
var rock_cfg: Dictionary = {}            # data/ground.json -> rock (v1.47)
var terrace_grid := []                   # [valley_parts on the 1 m grid, n, half] for the terrace wall pieces (v1.48)
var terrace_walls: TerraceWalls
var terraces: TerraceView                # K7: the terraces the player builds
var terrace_walls_more := []             # V3: the same for each other island
var chart_hide := {}                     # X3: island name -> [nodes hidden while it is uncharted]
var chart_mat: ShaderMaterial = null
var chart_labels := {}                   # X3: island name -> its "not yet charted" sign
var map_buttons := {}
var sea_map_panel: Panel = null           # X5: moved left of the Test tools panel while that is open
var sea_map_shift := 0.0                    # X3: island name -> its button on the small map
var _chart_v := -1
var _crag_args := []
var other_grids := []                    # V3: [parts, n, half, at, near node] of each other island
var terrace_piece_mat: ShaderMaterial    # the material of the wall pieces
var crag_mat: ShaderMaterial             # cliff rock pieces (v1.50)
var crag_holder: Node3D
var cliffs: Array[Cliffs] = []           # C2: the skin of broken rock, one for each island
static var crags_on := true
var crag_xf := []                        # [MultiMesh, transforms, places] per shape, for hiding built-on ones
var terrace_mat: ShaderMaterial
var boulder_mat: StandardMaterial3D
var field_mat: ShaderMaterial            # the open ground
var bed_mat: ShaderMaterial              # V2: a copy of it for the flat sea bed far out, only while the painting order is on (data/less_painting.json); else null
var shot_views := PackedStringArray()
var bushes_btn: Button
var shade_btn: Button
var sea1_btn: Button
var sea3_btn: Button
var sea3_look := true                        # sea round one (22 Dec 2026): new foam and open sea; flag --nosea3
var shore_rect_now := Vector4.ZERO           # the island's shore map's place, for the foam map (scripts/sea_wash.gd)
var sea_rocks_btn: Button
var sea2_btn: Button
var newtime_btn: Button
var rcarry_btn: Button
var _roof_now := false              # R1: build every near roof at once (picture runs)
var cam: Camera3D
var other_islands := []          # J1: the sea's other islands as drawn: {near, far, at, half, is_near}
var other_tris := 0
var other_far_tris := 0
var start_isle := 0               # J1: the island the game opens on (--isle=name)
var sea_map: CanvasLayer         # J1: the small map of the sea


func _ready() -> void:
	var p1_args := Array(OS.get_cmdline_user_args()).filter(func(a): return a != "--play" and not a.begins_with("--report="))   # (FR1: a report opens as he plays)
	if OS.get_cmdline_user_args().has("--nolivefish"):
		LiveFish.off = true
	var his_way := FreshStart.his_way(p1_args)                # C1 (v1.354): --freshstart plays the way Adam does: nothing is switched, so plots are drawn and none come by themselves, as in a game he opens
	var draw_test := p1_args.any(func(a): return str(a).get_slice("=", 0) == "--drawtest")   # C1: that starts the stories (tests/qa/stories.gd), which play that way too
	if not p1_args.is_empty() and not his_way and not draw_test and not p1_args.has("--askplots") and not Engine.has_meta("p1_mode_set"):   # P1: scripted games and tests keep plots along every road unless they ask (once: a load keeps the save's setting)
		Engine.set_meta("p1_mode_set", true)
		Suggest.ready()
		Suggest.mode = "every"
	if not p1_args.is_empty() and not his_way and not draw_test and not p1_args.has("--plotdraw") and not Engine.has_meta("pd_mode_set"):   # plot drawing: scripted games and tests keep the old plots unless they ask (once: a load keeps the save's setting)
		Engine.set_meta("pd_mode_set", true)
		PlotDraw.ready()
		PlotDraw.mode = "off"
	if OS.get_cmdline_user_args().has("--plotdraw") and not Engine.has_meta("pd_mode_set"):
		Engine.set_meta("pd_mode_set", true)
		PlotDraw.ready()
		PlotDraw.mode = "on"
	if OS.get_cmdline_user_args().has("--noplotdraw"):      # plot drawing: the switch off for this run
		PlotDraw.off = true
	if OS.get_cmdline_user_args().has("--nofreezelog"):     # plan Q1
		FreezeLog.ready()
		FreezeLog.on = false
	FreezeLog.start(VERSION)
	FreezeLog.stats = _freeze_counts
	FreezeLog.viewport = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(FreezeLog.viewport, true)
	if OS.get_cmdline_user_args().has("--noquietown"):      # plan F1: read here, before a scripted game plays its days
		Trades.quiet_own_off = true
	if OS.get_cmdline_user_args().has("--nonightboats"):    # plan F4: anchovy boats go out by day with no lamp
		Engine.set_meta("nonightboats", true)
	if OS.get_cmdline_user_args().has("--nofleet"):         # plan F2: a gozzo for every fishing family, no tuna, level 5, as before v1.212
		Trades.fleet_off = true
	if OS.get_cmdline_user_args().has("--norod"):           # N1: a fishing family without a boat is idle, as before
		Trades.rod_off = true
	if OS.get_cmdline_user_args().has("--oneisland"):       # J1: the home island alone in the sea, as before
		Island.only_home = true
	for arg in OS.get_cmdline_user_args():
		if arg == "--bareopenings":
			Kit.bare = true
	_materials()
	_environment()
	var wall_shader: Shader = load("res://shaders/plaster.gdshader")
	var opening := not _opened
	if opening:
		_opened = true
		PlotField.hill = true
		# the game's map is the island (I1); --valley keeps the test valley, as does a missing island file
		PlotField.land = "island" if Island.ready() and not OS.get_cmdline_user_args().has("--valley") else "valley"
	views = PLOT_VIEWS
	_plot_field(wall_shader)
	_shore_bake()

	_set_parallax(parallax_mode if full_renderer else 1)
	cam = Camera3D.new()
	cam.set_script(load("res://scripts/orbit_camera.gd"))
	cam.presets = views
	add_child(cam)
	cam.set_view(views[0])
	if field:
		field.cam = cam
		cam.ground = func(x: float, z: float) -> float: return PlotField.height(x, z)
		if valley_sea:                                          # Y5: and never under the water, nor under the crests
			cam.water = func(x: float, z: float) -> Vector2: return Vector2(valley_sea.rest_y, valley_sea.highest_at(Vector2(x, z)))
		field.jump_to = func(at: Vector2) -> void:              # the top bar's town switch moves the camera to that town's well (F1)
			cam.target = Vector3(at.x, PlotField.height(at.x, at.y), at.y)
	cam.current = true
	_island_views()
	Coin.ready()
	var args_f2 := " ".join(OS.get_cmdline_user_args())
	# pictures keep the fixed afternoon sun unless they ask for the clock (--sunclock or --dayphase=)
	sun_follows = bool(Coin.cfg.day.sun_follows) and not "--fixedsun" in args_f2 and (not "--shots=" in args_f2 or "--sunclock" in args_f2 or "--dayphase=" in args_f2)
	_ui()
	if field and field.game_ui:                              # the game's screen (U1) asks for the test switches when wanted
		field.game_ui.clock_text = func() -> String: 
			var hr: float = field.day_hour()   # in the game the clock is the day (C1, F2)
			var ck := "%02d:%02d" % [int(hr), int(fmod(hr, 1.0) * 60.0)]
			return (NewTime.month_words(Records.today) + "  " + ck) if NewTime.on else ck   # T4: the month half, no date
		field.game_ui.test_tools = func(on: bool) -> void:
			var l := get_node_or_null("UI")
			if l:
				l.visible = on
		field.game_ui.set_test(OS.get_cmdline_user_args().has("--testtools"))
		# overnight 6: one Test tools window with tabs
		var gu = field.game_ui
		var make := func():
			gu.build_test_window([get_node("UI"), field.old_panel], [field.draw_btn, field.delete_btn, field.approve_btn, field.use_btn, field.place_btn])
			gu.set_test(OS.get_cmdline_user_args().has("--testtools"))
		make.call_deferred()
	if opening:                                  # the game opens looking at the valley mouth from above the sea
		Play.ready()
		var pv: Array = Island.cfg.start_view if PlotField.land == "island" else Play.cfg.start_view
		if PlotField.land == "island" and start_isle > 0:        # --isle=name / --playisland=name: open on that island
			pv = Island.start_view(start_isle)
		cam.set_view({"name": "play", "target": Vector3(pv[0], pv[1], pv[2]), "yaw": float(pv[3]), "pitch": float(pv[4]), "dist": float(pv[5]), "fov": float(pv[6])})
	if keep_time >= 0.0:     # coming back from a rebuild: same hour, same view
		_set_time(keep_time)
		cam.set_view(keep_view)

	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--views="):
			shot_views = arg.trim_prefix("--views=").split(",")
		if arg.begins_with("--time="):
			_set_time(float(arg.trim_prefix("--time=")))
		if arg.begins_with("--parallax="):
			_set_parallax(int(arg.trim_prefix("--parallax=")))
	Look.ready()                                         # A1, G1, B1, S1 (data/look.json)
	NewTime.ready()                                      # T section (data/time.json)
	RealCarry.apply()                                    # Real carrying run: one speed, a 12 minute day (data/real_carry.json)
	sea1_look = Island.sea_shelf()                       # SEA1: the look follows the floor at start
	if not Engine.has_meta("sea2_set"):
		Engine.set_meta("sea2_set", true)
		var w2 = JSON.parse_string(FileAccess.get_file_as_string("res://data/water.json"))
		sea2_floor = bool(w2.get("sea2", {}).get("on", false)) if w2 is Dictionary else false
		if "--nosea2" in OS.get_cmdline_user_args():
			sea2_floor = false
	_shore_switch()                                      # v1.307: SEA1 and SEA2 are known only now; before, they came on only once a pier had cleared a rock
	RoofTiles.ready()                                    # R1: the tiled roofs (data/roofs.json)
	_say_switches()
	_roof_now = "--shots" in " ".join(OS.get_cmdline_user_args()) or "--roofsnow" in OS.get_cmdline_user_args()
	# E1: shade under the roof edges (numbers in data/kit.json roof_shade)
	Kit.ready()
	var RS: Dictionary = Kit.rules.get("roof_shade", {})
	if not RS.is_empty():
		RenderingServer.global_shader_parameter_set("roof_shade_k", Vector4(float(RS.line_m), float(RS.line), float(RS.fade_m), float(RS.fade)))
		RenderingServer.global_shader_parameter_set("roof_shade_col", Color(float(RS.colour[0]), float(RS.colour[1]), float(RS.colour[2])))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--cam="):       # an extra view for screenshots: name,x,y,z,yaw,pitch,dist,fov
			var c := arg.trim_prefix("--cam=").split(",")
			views.append({"name": c[0], "target": Vector3(float(c[1]), float(c[2]), float(c[3])), "yaw": float(c[4]),
				"pitch": float(c[5]), "dist": float(c[6]), "fov": float(c[7])})
	LightSliders.start(self, field)                            # LOOK1: before the fault report, which hears the keys first
	FaultReport.start(self, field)                             # FR1: the last child of all
	if FaultReport.open_from_start(self, field):
		return
	if not OS.get_cmdline_user_args().is_empty():
		await play("flags").run()                             # F2: every other start flag, the tests and the picture-taking (tests/play/)


## F2: a file of tests/play/ (the tests and picture-taking that a start flag asks for; `game` in them is this node). Kept, so that what it
## remembers outlives a scene that is built again.
static var _play_scripts := {}
var _plays := {}
func play(file: String) -> Object:
	if not _plays.has(file):
		if not _play_scripts.has(file):
			_play_scripts[file] = load("res://tests/play/%s.gd" % file)
		_plays[file] = _play_scripts[file].new()
		_plays[file].game = self
	return _plays[file]


func _tex(name: String) -> Texture2D:
	return load("res://textures/" + name + ".jpg")


## One of the EXTRA buildings as a mesh at its own origin (used by the
## game for the placeable buildings of B1: households.json services with `building`).
func _extra_one(spec: Dictionary, wall_shader: Shader, tex_shader: Shader) -> MeshInstance3D:
	var wm := ShaderMaterial.new()
	if spec.has("stone_wall"):
		wm.shader = tex_shader
		wm.set_shader_parameter("gain", 1.15)
		wm.set_shader_parameter("tex_scale", 0.45)
		wm.set_shader_parameter("top_y", House.height(spec))
		wm.set_shader_parameter("col_tex", _tex(spec.stone_wall + "_c"))
		wm.set_shader_parameter("nrm_tex", _tex(spec.stone_wall + "_n"))
		_parallax(wm, spec.stone_wall, "")
		wm.set_shader_parameter("rgh_tex", _tex(spec.stone_wall + "_r"))
	else:
		wm.shader = wall_shader
		wm.set_shader_parameter("tint", spec.tint)
		wm.set_shader_parameter("wear", spec.get("wear", 0.35))
		wm.set_shader_parameter("top_y", House.height(spec))
		if spec.has("ground_tint"):
			wm.set_shader_parameter("ground_tint", spec.ground_tint)
			wm.set_shader_parameter("ground_h", House.GF - 0.1)
		wm.set_shader_parameter("detail_tex", load("res://textures/plaster_detail.jpg"))
		wm.set_shader_parameter("brick_tex", load("res://textures/brick.jpg"))
		wm.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	var mi := House.build(spec, mats, wm)
	mi.name = spec.name
	return mi


## A paved forecourt: warm setts flush with the ground, framed by a thin pale stone kerb.
## Give a textured-wall material its height map (if the set has one) so it can use parallax.
func _parallax(m: ShaderMaterial, set_name: String, prefix: String) -> void:
	var path := "res://textures/" + set_name + "_h.jpg"
	if not ResourceLoader.exists(path):
		return
	m.set_shader_parameter(prefix + "hgt_tex", load(path))
	m.set_shader_parameter(prefix + "has_hgt", true)
	m.set_shader_parameter("parallax_mode", parallax_mode)
	if not (m in parallax_mats):
		parallax_mats.append(m)


## 0 = off, 1 = simple (offset limiting), 2 = deep (occlusion)
func _set_parallax(mode: int) -> void:
	parallax_mode = mode
	for m in parallax_mats:
		m.set_shader_parameter("parallax_mode", mode)


func _house_wall_mat(wall_shader: Shader, spec: Dictionary) -> ShaderMaterial:
	var wm := ShaderMaterial.new()
	wm.shader = wall_shader
	wm.set_shader_parameter("tint", spec.tint)
	wm.set_shader_parameter("wear", spec.get("wear", 0.35))
	wm.set_shader_parameter("base_y", float(spec.get("base_y", 0.0)))
	wm.set_shader_parameter("top_y", float(spec.get("base_y", 0.0)) + House.height(spec))
	wm.set_shader_parameter("detail_tex", load("res://textures/plaster_detail.jpg"))
	wm.set_shader_parameter("brick_tex", load("res://textures/brick.jpg"))
	wm.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	if spec.has("bare_tint"):                             # M4: no plaster: the wall's own rough stone shows
		Look.level1_wall(wm, spec)                        # H1: a built stone wall in honey stone
	return wm


## M2: the dressed stone of one house: the shared one, or one in the colour of its own stone.
func _stone_mat(spec: Dictionary, solid: Callable) -> Material:
	if not spec.has("stone_tint"):
		return mats["kit_stone"]
	var c: Color = Color(0.72, 0.69, 0.63) * (spec.stone_tint as Color)
	var key := "kit_stone_" + c.to_html(false)
	if not mats.has(key):
		mats[key] = solid.call(c, 0.9)
	return mats[key]


## Materials for the kit's named slots (the .glb's own colours are only previews). Each piece
## carries a grey shade in its vertex colours, which every slot material multiplies in.
## Slots that are the same on every house are made once and shared.
func _kit_mats(spec: Dictionary, wall: ShaderMaterial) -> Dictionary:
	var solid := func(c: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
		var m := _mat(true, rough, metal)
		m.vertex_color_is_srgb = false
		m.albedo_color = c
		return m
	if not mats.has("kit_glass"):
		mats["kit_glass"] = WindowRooms.material()               # V11: rooms behind the glass, lit and dark at their own times
		mats["kit_sill"] = solid.call(Color(0.74, 0.72, 0.67), 0.85)
		mats["kit_frame"] = solid.call(Color(0.86, 0.84, 0.79), 0.6)
		mats["kit_interior"] = solid.call(Color(0.04, 0.035, 0.03), 1.0)
		mats["kit_iron"] = solid.call(Color(0.07, 0.07, 0.07), 0.5, 0.5)
		mats["kit_stone"] = solid.call(Color(0.72, 0.69, 0.63), 0.9)
		mats["kit_terracotta"] = solid.call(Color(0.74, 0.40, 0.26), 0.85)
		mats["kit_plant"] = solid.call(Color(0.30, 0.47, 0.22), 0.9)
		mats["kit_wood"] = solid.call(Color(0.42, 0.31, 0.22), 0.9)
		mats["kit_cloth"] = solid.call(Color(0.93, 0.91, 0.87), 0.9)
		mats["kit_cloth"].cull_mode = BaseMaterial3D.CULL_DISABLED
		mats["kit_copper"] = solid.call(Color(0.33, 0.25, 0.19), 0.55, 0.4)
	var trim: Color = spec.get("trim", CREAM)
	var shutter: Color = spec.get("shutter", GREEN)
	var door: Color = spec.get("door", shutter.darkened(0.12))
	var paint: Dictionary = Kit.rules.get("paint", {}).get(spec.get("wealth", "middle"), {})
	trim = trim.darkened(float(paint.get("trim_dirt", 0.0)))
	# shutters and doors: painted timber that fades and wears with the household's wealth
	# (kit.json -> rules.paint; shader: shaders/painted_wood.gdshader)
	var wood := func(c: Color) -> ShaderMaterial:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/painted_wood.gdshader")
		m.set_shader_parameter("paint", c)
		m.set_shader_parameter("wear", float(spec.get("paint_wear", paint.get("wear", 0.2))))
		m.set_shader_parameter("fade", float(spec.get("paint_fade", paint.get("fade", 0.1))))
		m.set_shader_parameter("paint_tex", load("res://textures/PaintedWood009A_c.jpg"))
		m.set_shader_parameter("bare_tex", load("res://textures/Planks012_c.jpg"))
		m.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
		return m
	var out := {
		"Plaster": wall,
		"Trim": solid.call(trim, 0.8),
		"Sill": mats["kit_sill"],
		"Frame": mats["kit_frame"],
		"Glass": mats["kit_glass"],
		"Interior": mats["kit_interior"],
		"Shutter": wood.call(shutter),
		"Iron": mats["kit_iron"],
		"Door": wood.call(door),
		"Stone": _stone_mat(spec, solid),
		"Terracotta": mats["kit_terracotta"],
		"Plant": mats["kit_plant"],
		"Flower": solid.call(spec.get("flower", Color(0.86, 0.22, 0.42)), 0.8),
		"Wood": mats["kit_wood"],
		"Cloth": mats["kit_cloth"],
		"Lamp": mats["lamp"],
		"Copper": mats["kit_copper"],
	}
	if spec.has("bare_tint"):       # H2: worked stone in the wall's own colour, not cream paint
		Look.level1_trims(out, spec, wall)
	elif spec.has("foot_stone"):                              # D7
		out["Stone@Plinth"] = Look.level1_foot(str(spec.foot_stone), int(spec.get("seed", 0)), float(spec.get("base_y", 0.0)))
	return out


## The path-drawing test (v1.18): an empty flat field, and the PlotField node that draws lanes
## and fills the plots beside them with kit houses. Rules: scripts/plots.gd, data/plots.json.
func _plot_field(wall_shader: Shader) -> void:
	Kit.ready()
	var fm := ShaderMaterial.new()
	fm.shader = load("res://shaders/field.gdshader")
	fm.render_priority = LessPainting.order("ground")           # V2: painted after what stands on it, if the painting order is on (it is off in the data)
	fm.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	mats["field"] = fm
	# ground textures (data/ground.json)
	var gcfg: Dictionary = JSON.parse_string(FileAccess.open("res://data/ground.json", FileAccess.READ).get_as_text())
	for key in ["scrub", "dry", "soil"]:
		var set_name: String = gcfg[key]
		fm.set_shader_parameter(key + "_tex", _tex(set_name + "_c"))
		fm.set_shader_parameter(key + "_nh", _tex(set_name + "_nh"))
	for key in ["tile_near", "tile_far", "far_from", "far_to", "own_hue", "contrast", "bump", "blend_height", "blend_depth"]:
		fm.set_shader_parameter(key, float(gcfg[key]))
	fm.set_shader_parameter("tex_amount", float(gcfg.amount))
	# rock, pebbles and dry-stone walls (v1.47)
	rock_cfg = gcfg.rock
	fm.set_shader_parameter("rock_tex", load("res://textures/rock_pebble.png"))
	for key in ["rock_tile", "rock_tile_far", "rock_hue", "rock_contrast", "pebble_amount", "pebble_contrast", "pebble_tile", "pebble_tile_far"]:
		fm.set_shader_parameter(key, float(rock_cfg[key]))
	fm.set_shader_parameter("rock_amount", float(rock_cfg.amount))
	var BP: Dictionary = rock_cfg.get("beach", {})                # v1.282: the sea bed's pebbles on the dry beach
	if not BP.is_empty():
		fm.set_shader_parameter("beach_tex", load("res://textures/pebbles_c.jpg"))
		fm.set_shader_parameter("beach_amount", float(BP.amount))
		fm.set_shader_parameter("beach_tile", float(BP.tile))
		fm.set_shader_parameter("beach_tint", Vector3(BP.tint[0], BP.tint[1], BP.tint[2]))
	field_mat = fm
	Look.ground(fm)                                      # G1
	fm.set_shader_parameter("wear_amount", float(gcfg.wear.amount))
	fm.set_shader_parameter("wear_colour", Color(gcfg.wear.colour[0], gcfg.wear.colour[1], gcfg.wear.colour[2]))
	if OS.get_cmdline_user_args().has("--hill"):
		PlotField.hill = true
		PlotField.land = "hill"
	if OS.get_cmdline_user_args().has("--valley"):
		PlotField.hill = true
		PlotField.land = "valley"
	if OS.get_cmdline_user_args().has("--island") and Island.ready():
		PlotField.hill = true
		PlotField.land = "island"
	var on_island := PlotField.hill and PlotField.land == "island"
	# J2: the plots' raster keeps a window for each island's lanes (scripts/plots.gd)
	Plots.isle_of = Island.which_at if on_island and Island.isles.size() > 1 else Callable()
	Plots.isle_box = Island.box_of if on_island and Island.isles.size() > 1 else Callable()
	(func():                                             # the camera is made after the ground
		if cam:
			cam.set("dist_max", (float(Island.sea.get("camera_far", Island.cfg.camera_far)) if Island.isles.size() > 1 else float(Island.cfg.camera_far)) if on_island else 160.0)
			if on_island:
				cam.far = maxf(cam.far, 4000.0)).call_deferred()
	fm.set_shader_parameter("relief", 1.0 if PlotField.land == "valley" or on_island else 0.0)
	if PlotField.hill:
		var rub := ShaderMaterial.new()                      # rubble stone for house bases and retaining walls
		rub.shader = load("res://shaders/plaster_tex.gdshader")
		rub.set_shader_parameter("gain", 1.05)
		rub.set_shader_parameter("tex_scale", 0.45)
		rub.set_shader_parameter("top_y", 1000.0)
		rub.set_shader_parameter("col_tex", _tex("Bricks078_c"))
		rub.set_shader_parameter("nrm_tex", _tex("Bricks078_n"))
		rub.set_shader_parameter("rgh_tex", _tex("Bricks078_r"))
		_parallax(rub, "Bricks078", "")
		mats["rubble"] = rub
	var mb := MeshBuilder.new()
	var s := 400.0
	if not PlotField.hill:
		mb.quad("field", Vector3(-s, 0, s), Vector3(s, 0, s), Vector3(s, 0, -s), Vector3(-s, 0, -s), Vector3.UP)
	elif PlotField.land == "valley":
		_valley_ground(fm)
	elif on_island:
		_island_ground(fm)
	else:
		# the hillside (v1.22): a fine grid where the town is, a coarse one (set a little lower) beyond
		for grid in [[140.0, 2.0, 0.0], [s, 8.0, -0.25]]:
			var half: float = grid[0]
			var st: float = grid[1]
			var x := -half
			while x < half - 0.01:
				var z := -half
				while z < half - 0.01:
					if st > 2.0 and absf(x + st * 0.5) < 136.0 and absf(z + st * 0.5) < 136.0:
						z += st
						continue
					var p00 := Vector3(x, PlotField.height(x, z) + grid[2], z)
					var p10 := Vector3(x + st, PlotField.height(x + st, z) + grid[2], z)
					var p11 := Vector3(x + st, PlotField.height(x + st, z + st) + grid[2], z + st)
					var p01 := Vector3(x, PlotField.height(x, z + st) + grid[2], z + st)
					var nrm := (p01 - p00).cross(p10 - p00).normalized()
					mb.quad("field", p01, p11, p10, p00, nrm)
					z += st
				x += st
	var mi := MeshInstance3D.new()
	mi.mesh = mb.commit(mats)
	mi.name = "Ground"
	add_child(mi)
	PlotField.version_text = VERSION
	TownBar.ready()
	Towns.ready()
	if OS.get_cmdline_user_args().has("--notowns"):
		Towns.on = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--welllook="):
			Towns.look = clampi(int(a.trim_prefix("--welllook=")), 0, 5)
	field = PlotField.new()
	field.main_version = VERSION                             # Q1: for the freeze log
	field.mats = mats
	field.rebuild_hook = _rebuild                             # L3
	field.building_hook = func(root: Node3D, which: String) -> void:   # B1: a piazza-scene building placed in the game
		for spec in EXTRA + [CART_SHED]:
			if str(spec.name) == which:
				root.add_child(_extra_one(spec, wall_shader, load("res://shaders/plaster_tex.gdshader")))
	field.paving_hook = func(m: ShaderMaterial) -> void:
		m.set_shader_parameter("parallax_mode", parallax_mode)
		parallax_mats.append(m)
	# wear and low plants on the open ground (scripts/ground_cover.gd); --noplants
	var cover := GroundCover.new()
	cover.name = "GroundCover"                                # (F2: the redraw check finds it by name)
	cover.field = field
	cover.ground_mat = fm
	cover.cfg = gcfg
	if not bool(gcfg.plants.on) or OS.get_cmdline_user_args().has("--noplants"):
		GroundCover.on = false
	add_child(cover)
	hill_grass = HillGrass.new()                               # L1: dry grass near the camera
	hill_grass.cover = cover
	field.give_way = cover.give_way                          # V3
	cover.planted = func(): hill_grass.town_changed()
	hill_grass.ground_mat = fm
	add_child(hill_grass)
	_hill_switched()
	field.after_refresh = cover.rebuild
	# crags set into the cliffs (v1.50); --nocrags
	if PlotField.hill and (PlotField.land == "valley" or on_island) and bool(gcfg.crags.on):
		if OS.get_cmdline_user_args().has("--nocrags"):
			crags_on = false
		_valley_crags(gcfg.crags, cover)
		field.after_refresh = func():
			cover.rebuild()
			_crags_rehide(gcfg.crags, cover)
	# terrace walls as pieces (v1.48, scripts/terrace_walls.gd)
	if terrace_grid.size() == 3:
		terrace_walls = TerraceWalls.new()
		terrace_walls.cfg = gcfg.terrace_walls
		terrace_walls.vcfg = gcfg.vines
		if OS.get_cmdline_user_args().has("--novines"):
			TerraceWalls.vines_on = false
		terrace_walls.mat = terrace_piece_mat
		terrace_walls.cover = cover
		add_child(terrace_walls)
		terrace_walls.build(terrace_grid[0], terrace_grid[1], terrace_grid[2])
		terrace_walls_more = []
		cliffs = []
		if on_island and crags_on:                                # C2
			var cl1 := Cliffs.new()
			add_child(cl1)
			cl1.build(str(Island.isles[0].name), cover, field_mat)
			cliffs.append(cl1)
		for og in other_grids:                                 # V3: the other islands' terraces get their wall pieces too
			var tw2 := TerraceWalls.new()
			tw2.cfg = gcfg.terrace_walls
			tw2.vcfg = gcfg.vines
			tw2.mat = terrace_piece_mat
			tw2.cover = cover
			tw2.origin = og[3]
			(og[4] as Node3D).add_child(tw2)                      # with the island's near ground: gone when it is far off
			tw2.build(og[0], og[1], og[2])
			terrace_walls_more.append(tw2)
			if on_island and crags_on:                            # C2
				var cl2 := Cliffs.new()
				(og[4] as Node3D).add_child(cl2)
				cl2.build(str(Island.isles[Island.which_at(og[3])].name), cover, field_mat)
				cliffs.append(cl2)
			var tw_isle := Island.which_at(og[3])
			if tw_isle >= 0:
				var twn := str(Island.isles[tw_isle].name)
				chart_hide[twn] = (chart_hide.get(twn, []) as Array) + [tw2] + (cliffs.slice(-1) if on_island and crags_on else [])
				_chart_v = -1
		other_grids = []
		_rock_look()
		_vine_look()
		terrace_grid = []
		if terraces != null:                                  # K7
			terraces.setup(cover, field, gcfg)
		field.after_parts = [func(): cover._paint_wear(), func(): await cover.use.work(), func(): cover.know_ground(), func():
			terrace_walls.rehide()
			for tw3 in terrace_walls_more:
				tw3.rehide()
			if terraces != null:
				terraces.rehide(), func(): await _crags_rehide(gcfg.crags, cover, field.pace), func(): await cover.plant()]   # (V3: the plants last: they take longest)
		field.after_refresh = func():
			for part in field.after_parts:
				(part as Callable).call()
	field.panel_extra = cover.add_button
	if on_island:                                             # the trees (v1.230)
		var trees := IslandTrees.new()
		trees.name = "IslandTrees"
		trees.cover = cover
		trees.field = field
		field.trees = trees
		add_child(trees)
		trees.build()
		for tn in trees.holders:
			chart_hide[tn] = (chart_hide.get(tn, []) as Array) + [trees.holders[tn]]
		_chart_v = -1
		if field.after_parts.is_empty():
			field.after_parts = [field.after_refresh]
			field.after_refresh = func():
				for part in field.after_parts:
					(part as Callable).call()
		field.after_parts.insert(field.after_parts.size() - 1, func(): await trees.rehide(field.pace))
		field.panel_extra = func(box: Control) -> void:
			cover.add_button(box)
			trees.add_button(box)
	field.palette_changed = _palette_env
	PlotField.spread = bool(Play.cfg.get("spread", {}).get("on", true))   # v1.274: drawing spread over frames, in play only: a scripted test wants it done at once
	for a in OS.get_cmdline_user_args():
		if not (a == "--play" or a.begins_with("--quality") or a.begins_with("--graphics") or a.begins_with("--playtimes") or a.begins_with("--report=") or a.begins_with("--redrawcheck") or a == "--nomovers" or a.begins_with("--floor=") or a.begins_with("--wallstyle=")):   # (PL6: the piazza look's switches change the drawing only, so a timing run may carry them)
			PlotField.spread = false
	if Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--playtimes")):   # (28 Dec 2026: that check plays as the player does, whatever other switches it is given: with --plotdraw it timed a way of working that nobody plays with)
		PlotField.spread = true
	_palette_env.call_deferred()
	field.build_house = func(spec: Dictionary) -> Node3D: return _kit_house(spec, wall_shader)
	field.float_boat = func(boat: Node3D) -> void:          # fishing boats ride the valley's sea (v1.59)
		if valley_sea:
			var hh := _hull_half(boat)                           # issue 4: each boat its own length and beam
			valley_sea.add_float(boat, hh.x, hh.y)
	field.dry_boat = func(boat: Node3D, dry: float) -> void:        # R9: on a boat ramp the sea leaves it be
		if valley_sea:
			valley_sea.set_float_dry(boat, dry)
	field.move_boat = func(boat: Node3D, t: Transform3D) -> void:   # and sail on it (C1)
		boat.transform = t
		if valley_sea:
			valley_sea.set_float_base(boat, t)
	field.lean_boat = func(boat: Node3D, lean: float) -> void:      # T2: a boat under sail leans away from the wind
		if valley_sea:
			valley_sea.set_float_lean(boat, lean)
	if PlotField.spread:                       # v1.278: people, mules and carts are there from the start of a game
		Movers.ready()
		MoversView.on = bool(Movers.cfg.on) and not OS.get_cmdline_user_args().has("--nomovers")
	if OS.get_cmdline_user_args().has("--movers"):         # follow-on D: the placeholder movers on
		MoversView.on = true
	field.map_icon_query = func(pos: Vector2) -> String: return map_icon_under(pos)   # overnight 5
	field.reload = func():
		if SaveGame.pending.is_empty():          # issue 12: a rebuild keeps the families' levels (a load has set its own)
			SaveGame.keep_for_reload(field)
		keep_time = time_h
		keep_view = {"target": cam.target, "yaw": rad_to_deg(cam.yaw), "pitch": rad_to_deg(cam.pitch), "dist": cam.dist, "fov": cam.fov}
		get_tree().reload_current_scene()
	field.show_houses = not OS.get_cmdline_user_args().has("--flatplots")
	if OS.get_cmdline_user_args().has("--flatplots"):
		field.view = "plots"
	if OS.get_cmdline_user_args().has("--uses"):         # plots coloured by use (v1.29)
		field.show_houses = false
		field.view = "uses"
	if OS.get_cmdline_user_args().has("--boxes"):        # the boxes view (v1.57)
		field.show_houses = false
		field.view = "boxes"
	for a in OS.get_cmdline_user_args():                 # --choose=x,z,use: a use picked by hand, for screenshots (v1.33)
		if a.begins_with("--choose="):
			var c := a.trim_prefix("--choose=").split(",")
			Uses.choices.append({"at": Vector2(float(c[0]), float(c[1])), "use": c[2]})
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--growspeed="):                   # for timing checks: let it run
			Growth.speed = a.trim_prefix("--growspeed=")
	add_child(field)


## The ground of the fixed valley (v1.30) and its sea. A grid of one-metre squares where the
## town can be and eight-metre squares beyond. Built straight into arrays: 80,000 points are
## too many for MeshBuilder. Where the slopes are terraced (v1.31) each square is cut along
## the terrace lines, so every strip is truly level and every wall is a clean stone face.
func _valley_ground(mat: Material) -> void:
	var am := ArrayMesh.new()
	PlotField.valley_parts(0.0, 0.0)
	var sea_depth: float = PlotField.V.sea_depth
	var tst: float = PlotField.V.terrace_step
	var out := {"tv": PackedVector3Array(), "tn": PackedVector3Array(), "tc": PackedColorArray(), "wv": PackedVector3Array(), "wn": PackedVector3Array()}
	for grid in [[140.0, 1.0, 0.0], [400.0, 8.0, -0.3]]:
		var half: float = grid[0]
		var st: float = grid[1]
		var n := int(round(half * 2.0 / st)) + 1
		var verts := PackedVector3Array()
		var norms := PackedVector3Array()
		var parts := PackedVector3Array()
		var idx := PackedInt32Array()
		if st == 1.0:
			terrace_grid = [parts, n, half]
		verts.resize(n * n)
		norms.resize(n * n)
		parts.resize(n * n)
		for iz in n:
			for ix in n:
				var x := -half + ix * st
				var z := -half + iz * st
				var p := PlotField.valley_parts(x, z)
				parts[iz * n + ix] = p
				verts[iz * n + ix] = Vector3(x, PlotField.terraced(p.x, p.y) * p.z - (1.0 - p.z) * sea_depth + float(grid[2]), z)
				var e := 0.5
				norms[iz * n + ix] = Vector3(PlotField.height(x - e, z) - PlotField.height(x + e, z), 2.0 * e, PlotField.height(x, z - e) - PlotField.height(x, z + e)).normalized()
		for iz in n - 1:
			for ix in n - 1:
				if st > 1.0 and absf(-half + (ix + 0.5) * st) < 136.0 and absf(-half + (iz + 0.5) * st) < 136.0:
					continue                                 # the fine grid covers the middle
				var k := iz * n + ix
				if st == 1.0 and (parts[k].y > 0.0 or parts[k + 1].y > 0.0 or parts[k + n].y > 0.0 or parts[k + n + 1].y > 0.0):
					var c := []
					for kk in [k, k + 1, k + n + 1, k + n]:
						c.append(Vector4(verts[kk].x, verts[kk].z, parts[kk].x / tst, parts[kk].y))
					_terrace_tri([c[0], c[1], c[2]], tst, out)
					_terrace_tri([c[0], c[2], c[3]], tst, out)
					continue
				idx.append_array([k, k + 1, k + n + 1, k, k + n + 1, k + n])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = norms
		arr[Mesh.ARRAY_INDEX] = idx
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.surface_set_material(am.get_surface_count() - 1, mat)
	var wall_mat: ShaderMaterial = mats["rubble"].duplicate()       # dry-stone terrace walls: darker and warmer than house bases
	wall_mat.shader = load("res://shaders/terrace_face.gdshader")   # KA7: gone where the hill is cut away
	mats["terrace_face"] = wall_mat
	terrace_mat = wall_mat
	_rock_look()
	for surf in [["tv", "tn", "tc", mat], ["wv", "wn", "", wall_mat]]:
		if out[surf[0]].size() == 0:
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = out[surf[0]]
		arr[Mesh.ARRAY_NORMAL] = out[surf[1]]
		if surf[2] != "":
			arr[Mesh.ARRAY_COLOR] = out[surf[2]]
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.surface_set_material(am.get_surface_count() - 1, surf[3])
	var g := MeshInstance3D.new()
	g.mesh = am
	g.name = "ValleyGround"
	add_child(g)
	_valley_boulders()
	# the sea, at height 0
	var water := ShaderMaterial.new()
	water.shader = SeaMend.shader()                        # V12
	water.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	valley_water = water
	_water_numbers(water)
	var sea := Sea.new()
	sea.name = "Sea"
	sea.setup(water, 0.0)
	valley_sea = sea
	sea.process_priority = 1 if GozzoNew.on() else 0          # H1: after the boats have moved, else they are drawn flat at sea level and the swell goes over them (--oldgozzo: as it was)
	add_child(sea)


## The ground of the pre-made island (I1, scripts/island.gd) and its sea. Drawn in square tiles
## so only the ones in view are drawn; each tile has a coarse copy for far away, swapped by
## Godot's visibility range (data/islands/*.json -> ground). Terraces are cut as in the valley.
## J1: the sea's other islands (data/sea.json) follow, each at its own place (_other_island).
func _island_ground(mat: Material) -> void:
	var t0 := Time.get_ticks_msec()
	Island.ready()
	PlotField.valley_parts(0.0, 0.0)
	var G: Dictionary = Island.cfg.ground
	var n := Island.n
	var half := Island.half
	var depth := float(Island.cfg.sea_depth)
	var bed_depth := depth                                  # W1: the flat sea bed far out; the tiles stop at mesh_floor (the solid water hides the rest)
	depth = minf(depth, float(Island.cfg.get("mesh_floor", depth)))
	var parts := PackedVector3Array()
	var hf := PackedFloat32Array()                          # the finished height at every point
	parts.resize(n * n)
	hf.resize(n * n)
	for k in n * n:
		var p := Vector3(Island.h[k], Island.tw[k], 1.0)
		parts[k] = p
		hf[k] = PlotField.terraced(p.x, p.y)
	terrace_grid = [parts, n, half]
	var rock := Cliffs.rock_map(str(Island.isles[0].name), n)    # D1
	terraces = TerraceView.new()                                 # K7: the walls the player builds, and this ground whenever they change it
	terraces.main = self
	terraces.name = "PlayerTerraces"
	add_child(terraces)
	var own: Dictionary = Terraces.cells.get(0, {})
	var hf2 := terraces.know(0, {"hf": hf, "parts": parts, "n": n, "half": half, "at": Vector2.ZERO, "depth": depth, "rock": rock, "tiles": {}})
	DrawnGround.know(0, hf2, rock, hf)                            # D4: what stands on the ground asks there how high it is drawn
	var wall_mat: ShaderMaterial = mats["rubble"].duplicate()
	wall_mat.shader = load("res://shaders/terrace_face.gdshader")   # KA7: gone where the hill is cut away
	mats["terrace_face"] = wall_mat
	terrace_mat = wall_mat
	_rock_look()
	var near := Node3D.new()
	near.name = "IslandGround"
	add_child(near)
	var far := Node3D.new()
	far.name = "IslandFar"
	add_child(far)
	var tile := int(G.tile)
	var cc := int(G.coarse_cell)
	var beyond := float(G.coarse_beyond)
	for a in OS.get_cmdline_user_args():                    # --coarse=N: swap to the far copies from N metres (for checking them)
		if a.begins_with("--coarse="):
			beyond = float(a.trim_prefix("--coarse="))
	var tris := 0
	var tz := 0
	while tz < n - 1:
		var tx := 0
		while tx < n - 1:
			var x1 := mini(tx + tile, n - 1)
			var z1 := mini(tz + tile, n - 1)
			var am := _island_tile(hf, parts, n, half, Vector2.ZERO, tx, tz, x1, z1, depth, mat, wall_mat, rock, own)
			if am == null:                                   # open sea: the one big sea bed below covers it
				tx += tile
				continue
			for si in am.get_surface_count():
				tris += am.surface_get_array_len(si) / 3 if am.surface_get_array_index_len(si) == 0 else am.surface_get_array_index_len(si) / 3
			if am.get_surface_count() > 0:
				var g := MeshInstance3D.new()
				g.mesh = am
				g.visibility_range_end = beyond + 1.0              # v1.278: (no waiting margins: a piece first seen from about this far showed neither copy)
				near.add_child(g)
				# the far copy: big squares, set a little lower so no gap shows beside a near tile
				var f := MeshInstance3D.new()
				f.mesh = _island_coarse(hf2, n, half, Vector2.ZERO, tx, tz, x1, z1, cc, float(G.coarse_drop), mat, rock)
				f.visibility_range_begin = beyond
				far.add_child(f)
				terraces.grounds[0].tiles[Vector2i(tx, tz)] = [g, f]      # K7
			tx += tile
		tz += tile
	var t1 := Time.get_ticks_msec()
	terraces.grounds[0]["walled"] = TerraceWalls.walled(parts, n, half, Vector2.ZERO) if TerraceLook.on() else {}
	terraces.mats = [mat, wall_mat]
	for i in range(1, Island.isles.size()):
		_other_island(i, mat, wall_mat)
	# one flat sea bed under everything, out to the horizon
	var bed := MeshBuilder.new()
	var s := 1400.0 if Island.isles.size() <= 1 else float(Island.sea.get("sea_bed_half", 2200.0))
	if LessPainting.order("sea_bed") > 0:                       # V2: painted last, so that hardly any of it is. Off in the data: then it is the ground's own material
		bed_mat = mat.duplicate()
		bed_mat.render_priority = LessPainting.order("sea_bed")
	bed.quad("field", Vector3(-s, -bed_depth - 0.05, s), Vector3(s, -bed_depth - 0.05, s), Vector3(s, -bed_depth - 0.05, -s), Vector3(-s, -bed_depth - 0.05, -s), Vector3.UP)
	var bi := MeshInstance3D.new()
	bi.mesh = bed.commit({"field": bed_mat if bed_mat != null else mat})
	bi.name = "IslandSeaBed"
	add_child(bi)
	_island_boulders()
	_sea_rocks_draw()                                     # K1
	_island_marks()
	var water := ShaderMaterial.new()
	water.shader = SeaMend.shader()                        # V12
	water.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	water.render_priority = LessPainting.order("sea")           # V2: painted after the land that hides it, if the painting order is on (it is off in the data)
	valley_water = water
	_water_numbers(water)
	var sea := Sea.new()
	sea.name = "Sea"
	sea.setup(water, 0.0)
	valley_sea = sea
	sea.after = func() -> void: field.moorings().ride(sea)    # H1: buoys, ropes and oar blades
	sea.process_priority = 1 if GozzoNew.on() else 0          # H1: after the boats have moved, else they are drawn flat at sea level and the swell goes over them (--oldgozzo: as it was)
	add_child(sea)
	add_child(Wakes.new(sea))                                 # T2: foam behind a moving tartana or leudo
	HiddenThings.hills(far)                                   # HI1: what stands behind a hill need not be drawn
	for o in other_islands:
		HiddenThings.hills(o.far)
	if OS.get_cmdline_user_args().has("--timing"):
		print("Island ground: ", near.get_child_count(), " tiles, ", tris, " triangles, ", t1 - t0, " ms")
		if Island.isles.size() > 1:
			print("Other islands: ", Island.isles.size() - 1, " islands, ", other_tris, " triangles in full detail, ", other_far_tris, " from far off, ", Time.get_ticks_msec() - t1, " ms")


## One square tile of an island's ground in full detail: the open ground as a grid, and the
## terraced ground cut into level strips and walls. `at` is the island's middle in the sea.
## Returns null where the whole tile is open sea.
## K7: in two halves: what the tile is made of (this may be worked out on another thread) and the mesh made of it. `own` = the squares that the player's
## terraces change (Terraces.cells of this island); `hf` is the ground before those, `walled` where the island's own terraces have walls.
func _island_tile(hf: PackedFloat32Array, parts: PackedVector3Array, n: int, half: float, at: Vector2, tx: int, tz: int, x1: int, z1: int, depth: float, mat: Material, wall_mat: Material, rock := PackedByteArray(), own := {}) -> ArrayMesh:
	var walled := TerraceWalls.walled(parts, n, half, at) if TerraceLook.on() else {}      # D2: where a wall will stand
	return island_tile_mesh(island_tile_parts(hf, parts, n, half, at, tx, tz, x1, z1, depth, rock, walled, own), mat, wall_mat)


## [] where the whole tile is open sea.
func island_tile_parts(hf: PackedFloat32Array, parts: PackedVector3Array, n: int, half: float, at: Vector2, tx: int, tz: int, x1: int, z1: int, depth: float, rock: PackedByteArray, walled: Dictionary, own: Dictionary) -> Array:
	var tst: float = PlotField.V.terrace_step
	var w := x1 - tx + 1
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()                          # D1: 1 less blue = how much of this spot is under the cliffs' rock, 1 less alpha = how far the ground gives way to it (Cliffs.rock_map)
	var round_it := PackedByteArray()                       # D4: how far it gives way a metre to the left, right, up and down, so that the shader can work out which way the ground faces there
	var idx := PackedInt32Array()
	var out := {"tv": PackedVector3Array(), "tn": PackedVector3Array(), "tc": PackedColorArray(), "wv": PackedVector3Array(), "wn": PackedVector3Array()}
	var land := false
	for iz in range(tz, z1 + 1):
		for ix in range(tx, x1 + 1):
			var k := iz * n + ix
			verts.append(Vector3(-half + ix + at.x, hf[k], -half + iz + at.y))
			var xl := hf[k - 1] if ix > 0 else hf[k]
			var xr := hf[k + 1] if ix < n - 1 else hf[k]
			var zu := hf[k - n] if iz > 0 else hf[k]
			var zd := hf[k + n] if iz < n - 1 else hf[k]
			norms.append(Vector3(xl - xr, 2.0, zu - zd).normalized())
			if not rock.is_empty():
				cols.append(Color(1.0, 1.0, 1.0 - rock[k] / 255.0, 1.0 - rock[n * n + k] / 255.0))
				var g := n * n + k
				for by in [rock[g - 1] if ix > 0 else 0, rock[g + 1] if ix < n - 1 else 0, rock[g - n] if iz > 0 else 0, rock[g + n] if iz < n - 1 else 0]:
					round_it.append(by)
			if hf[k] > -depth + 0.02:
				land = true
	if not land:
		return []
	if TerraceLook.on():
		out["walled"] = walled
	out["hill"] = [parts, n, half, at]                       # D2: for the look of the ground where the terraces fade out
	for iz in range(tz, z1):
		for ix in range(tx, x1):
			var k := iz * n + ix
			if hf[k] <= -depth + 0.02 and hf[k + 1] <= -depth + 0.02 and hf[k + n] <= -depth + 0.02 and hf[k + n + 1] <= -depth + 0.02:
				continue
			if own.has(k):
				_own_terrace(k, own[k], parts, rock, n, half, at, out)
				continue
			if parts[k].y > 0.0 or parts[k + 1].y > 0.0 or parts[k + n].y > 0.0 or parts[k + n + 1].y > 0.0:
				var c := []
				for kk in [k, k + 1, k + n + 1, k + n]:
					c.append(Vector4(-half + (kk % n) + at.x, -half + (kk / n) + at.y, parts[kk].x / tst, parts[kk].y))
				out["cell"] = k
				_terrace_tri([c[0], c[1], c[2]], tst, out)
				_terrace_tri([c[0], c[2], c[3]], tst, out)
				continue
			var v := (iz - tz) * w + (ix - tx)
			idx.append_array([v, v + 1, v + w + 1, v, v + w + 1, v + w])
	return [verts, norms, cols, round_it, idx, out]


func island_tile_mesh(made: Array, mat: Material, wall_mat: Material) -> ArrayMesh:
	if made.is_empty():
		return null
	var verts: PackedVector3Array = made[0]
	var norms: PackedVector3Array = made[1]
	var cols: PackedColorArray = made[2]
	var round_it: PackedByteArray = made[3]
	var idx: PackedInt32Array = made[4]
	var out: Dictionary = made[5]
	var am := ArrayMesh.new()
	if idx.size() > 0:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = norms
		if not cols.is_empty():
			arr[Mesh.ARRAY_COLOR] = cols
		arr[Mesh.ARRAY_INDEX] = idx
		var with := 0
		if round_it.count(0) < round_it.size():
			arr[Mesh.ARRAY_CUSTOM0] = round_it
			with = Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, with)
		am.surface_set_material(am.get_surface_count() - 1, mat)
	for surf in [["tv", "tn", "tc", mat], ["wv", "wn", "", wall_mat]]:
		if out[surf[0]].size() == 0:
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = out[surf[0]]
		arr[Mesh.ARRAY_NORMAL] = out[surf[1]]
		if surf[2] != "":
			arr[Mesh.ARRAY_COLOR] = out[surf[2]]
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.surface_set_material(am.get_surface_count() - 1, surf[3])
	return am


## The same stretch of ground from far off: a point every `cc` grid squares, set `drop` lower.
func _island_coarse(hf: PackedFloat32Array, n: int, half: float, at: Vector2, tx: int, tz: int, x1: int, z1: int, cc: int, drop: float, mat: Material, rock := PackedByteArray()) -> ArrayMesh:
	var cv := PackedVector3Array()
	var cn := PackedVector3Array()
	var cl := PackedColorArray()                              # D1: as in _island_tile
	var ci := PackedInt32Array()
	var cw := (x1 - tx) / cc + 1
	var ch := (z1 - tz) / cc + 1
	for jz in ch:
		for jx in cw:
			var k := mini(tz + jz * cc, n - 1) * n + mini(tx + jx * cc, n - 1)
			cv.append(Vector3(-half + (k % n) + at.x, hf[k] - drop, -half + (k / n) + at.y))
			if not rock.is_empty():
				cl.append(Color(1.0, 1.0, 1.0 - rock[k] / 255.0, 1.0 - rock[n * n + k] / 255.0))
			var a := hf[maxi(k - cc, 0)]
			var b := hf[mini(k + cc, n * n - 1)]
			var u := hf[maxi(k - cc * n, 0)]
			var d := hf[mini(k + cc * n, n * n - 1)]
			cn.append(Vector3(a - b, 2.0 * cc, u - d).normalized())
	for jz in ch - 1:
		for jx in cw - 1:
			var v := jz * cw + jx
			ci.append_array([v, v + 1, v + cw + 1, v, v + cw + 1, v + cw])
	var arr2 := []
	arr2.resize(Mesh.ARRAY_MAX)
	arr2[Mesh.ARRAY_VERTEX] = cv
	arr2[Mesh.ARRAY_NORMAL] = cn
	if not cl.is_empty():
		arr2[Mesh.ARRAY_COLOR] = cl
	arr2[Mesh.ARRAY_INDEX] = ci
	var cm := ArrayMesh.new()
	cm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr2)
	cm.surface_set_material(0, mat)
	return cm


## One of the sea's other islands (J1, data/sea.json): its ground in full-detail tiles for when
## the camera is there, and the whole island as one coarse piece for when it is far off
## (sea.json -> far). _far_islands swaps them. No cliff rocks, wall pieces or vines here.
func _other_island(i: int, mat: Material, wall_mat: Material) -> void:
	var s: Dictionary = Island.isles[i]
	var F: Dictionary = Island.sea.far
	var n: int = s.n
	var half: float = s.half
	var depth := minf(float(s.cfg.sea_depth), float(s.cfg.get("mesh_floor", s.cfg.sea_depth)))     # W1: tiles stop at mesh_floor
	var parts := PackedVector3Array()
	var hf := PackedFloat32Array()
	parts.resize(n * n)
	hf.resize(n * n)
	var sh: PackedFloat32Array = s.h
	var stw: PackedFloat32Array = s.tw
	for k in n * n:
		parts[k] = Vector3(sh[k], stw[k], 1.0)
		hf[k] = PlotField.terraced(sh[k], stw[k])
	var near := Node3D.new()
	near.name = "IslandGround_" + str(s.name)
	add_child(near)
	var rock := Cliffs.rock_map(str(s.name), n)                  # D1
	var own: Dictionary = Terraces.cells.get(i, {})              # K7
	var hf2 := terraces.know(i, {"hf": hf, "parts": parts, "n": n, "half": half, "at": s.at, "depth": depth, "rock": rock, "tiles": {}, "near": near})
	DrawnGround.know(i, hf2, rock, hf)                           # D4
	var tile := int(Island.cfg.ground.tile)
	var tz := 0
	while tz < n - 1:
		var tx := 0
		while tx < n - 1:
			var am := _island_tile(hf, parts, n, half, s.at, tx, tz, mini(tx + tile, n - 1), mini(tz + tile, n - 1), depth, mat, wall_mat, rock, own)
			if am != null and am.get_surface_count() > 0:
				var g := MeshInstance3D.new()
				g.mesh = am
				near.add_child(g)
				terraces.grounds[i].tiles[Vector2i(tx, tz)] = [g, null]
				for si in am.get_surface_count():
					other_tris += am.surface_get_array_len(si) / 3 if am.surface_get_array_index_len(si) == 0 else am.surface_get_array_index_len(si) / 3
			tx += tile
		tz += tile
	var f := MeshInstance3D.new()
	f.mesh = _island_coarse(hf2, n, half, s.at, 0, 0, n - 1, n - 1, int(F.cell), float(F.drop), mat, rock)
	terraces.grounds[i]["far"] = f
	terraces.grounds[i]["walled"] = TerraceWalls.walled(parts, n, half, s.at) if TerraceLook.on() else {}
	f.name = "IslandFar_" + str(s.name)
	f.visible = false
	add_child(f)
	other_far_tris += f.mesh.surface_get_array_index_len(0) / 3
	other_islands.append({"near": near, "far": f, "at": s.at, "half": half, "is_near": true, "name": str(s.name)})
	if not bool(s.get("stand_in", false)):
		other_grids.append([parts, n, half, s.at, near])


## J1: a fixed view of the whole sea ("sea") and one of each island ("isle-<name>"), for
## pictures (--views=) and for moving between islands: Tab / Shift+Tab, the sea key, and the
## small map (sea.json -> jump). --isle=name opens on that island.
func _island_views() -> void:
	if not (PlotField.hill and PlotField.land == "island") or Island.isles.size() <= 1:
		return
	var as_view := func(nm: String, v: Array) -> Dictionary:
		return {"name": nm, "target": Vector3(v[0], v[1], v[2]), "yaw": float(v[3]), "pitch": float(v[4]), "dist": float(v[5]), "fov": float(v[6])}
	var isle_views := []
	for i in Island.isles.size():
		isle_views.append(as_view.call("isle-" + str(Island.isles[i].name), Island.start_view(i)))
	var sea_view: Dictionary = as_view.call("sea", Island.sea.overview)
	views = views.duplicate()
	views.append(sea_view)
	views.append_array(isle_views)
	cam.presets = views
	cam.isle_views = isle_views
	cam.isle_open = func(i: int) -> bool: return Chart.known(str(Island.isles[i].name))      # N33
	cam.sea_view = sea_view
	var J: Dictionary = Island.sea.get("jump", {})
	cam.sea_key = OS.find_keycode_from_string(str(J.get("overview_key", "M")))
	for a in OS.get_cmdline_user_args():
		for pre in ["--isle=", "--playisland="]:
			if a.begins_with(pre):
				start_isle = maxi(Island.index_of(a.trim_prefix(pre)), 0)
				cam.isle_now = start_isle
	if not bool(J.get("map_on", true)):
		return
	# the small map: the islands where they lie in the sea; a click goes there
	var layer := CanvasLayer.new()
	layer.name = "SeaMap"
	add_child(layer)
	var px := float(J.get("map_px", 150))
	var panel := Panel.new()
	panel.name = "Map"
	panel.custom_minimum_size = Vector2(px, px)
	panel.size = Vector2(px, px)
	panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	panel.position = Vector2(-px - float(J.map_margin[0]), -px - float(J.map_margin[1]))
	sea_map_panel = panel
	panel.self_modulate = Color(0.55, 0.75, 0.9, 0.85)
	panel.tooltip_text = "The sea. Click an island to go there (Tab: next island you have charted; %s: the whole sea)." % str(J.get("overview_key", "M"))
	layer.add_child(panel)
	var lo := Vector2(1e9, 1e9)
	var hi := Vector2(-1e9, -1e9)
	for s in Island.isles:
		lo = lo.min(s.at - Vector2(s.half, s.half))
		hi = hi.max(s.at + Vector2(s.half, s.half))
	var k := (px - 8.0) / maxf(hi.x - lo.x, hi.y - lo.y)
	var off := (Vector2(px, px) - (hi - lo) * k) * 0.5
	for i in Island.isles.size():
		var s: Dictionary = Island.isles[i]
		var b := Button.new()
		b.text = str(s.cfg.get("name", s.name)).left(3)
		b.tooltip_text = "Go to %s" % str(s.cfg.get("name", s.name))
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 11)
		var land_half: float = s.half * 0.6
		b.position = off + (s.at - Vector2(land_half, land_half) - lo) * k
		b.size = Vector2(land_half, land_half) * 2.0 * k
		b.pressed.connect(func():
			cam.isle_now = i
			cam.set_view(isle_views[i]))
		panel.add_child(b)
		map_buttons[str(s.name)] = b
	var all := Button.new()
	all.text = "Sea"
	all.tooltip_text = "Show the whole sea"
	all.focus_mode = Control.FOCUS_NONE
	all.add_theme_font_size_override("font_size", 11)
	all.position = Vector2(4, px - 26)
	all.pressed.connect(func(): cam.set_view(sea_view))
	panel.add_child(all)
	sea_map = layer


## X3: draw every uncharted island as plain far-off land (its ground in the chart shader; its rocks,
## wall stones, vines and marks hidden; a sign over it; "?" on the small map), the rest as usual.
func _chart_look() -> void:
	if chart_mat == null:
		Chart.ready()
		chart_mat = ShaderMaterial.new()
		chart_mat.shader = load("res://shaders/chart.gdshader")
		chart_mat.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
		var FL: Dictionary = Chart.cfg.look.far_land               # v1.282: plain far-off land
		chart_mat.set_shader_parameter("haze", float(FL.haze))
		for key in ["land_grass", "land_dry", "land_rock", "land_sand", "haze_col"]:
			chart_mat.set_shader_parameter(key, Vector3(FL[key][0], FL[key][1], FL[key][2]))
	for o in other_islands:
		var nm := str(o.get("name", ""))
		var known := Chart.known(nm)
		var ov: Material = null if known else chart_mat
		for c in (o.near as Node3D).get_children():
			if c is MeshInstance3D:
				(c as MeshInstance3D).material_override = ov
		(o.far as MeshInstance3D).material_override = ov
		for n in chart_hide.get(nm, []):
			if is_instance_valid(n):
				(n as Node3D).visible = known
		if not known and not chart_labels.has(nm):
			var S: Dictionary = Island.isles[Island.index_of(nm)]
			var lb := Label3D.new()
			lb.text = "%s\nnot yet charted" % str(S.cfg.get("name", nm)).get_slice(" (", 0)
			lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lb.fixed_size = true
			lb.pixel_size = 0.0012
			lb.font_size = int(Chart.cfg.look.get("sign_font", 26))
			lb.outline_size = 8
			lb.modulate = Color(0.95, 0.88, 0.70)
			lb.outline_modulate = Color(0.30, 0.20, 0.12)
			lb.no_depth_test = true
			lb.position = Vector3(S.at.x, 40.0, S.at.y)
			add_child(lb)
			chart_labels[nm] = lb
		if chart_labels.has(nm):
			chart_labels[nm].visible = not known
		if map_buttons.has(nm):
			var mb2: Button = map_buttons[nm]
			var S3: Dictionary = Island.isles[Island.index_of(nm)]
			mb2.text = str(S3.cfg.get("name", nm)).left(3) if known else "?"
			mb2.tooltip_text = ("Go to %s" if known else "%s: not yet charted (send a boat from a dock to explore it). Click to look at the old chart.") % str(S3.cfg.get("name", nm))
			mb2.modulate = Color(1, 1, 1) if known else Color(0.95, 0.85, 0.6)
	if not _crag_args.is_empty():
		_crags_rehide(_crag_args[0], _crag_args[1])


## Which of the other islands are drawn in full detail: the ones the camera is at (sea.json ->
## far). Checked every frame; a swap happens only when the camera crosses the line.
func _far_islands() -> void:
	if other_islands.is_empty() or cam == null:
		return
	var F: Dictionary = Island.sea.far
	var spots := [Vector2(cam.global_position.x, cam.global_position.z)]
	if "cur_target" in cam:
		spots.append(Vector2(cam.cur_target.x, cam.cur_target.z))
	for o in other_islands:
		var d := INF
		for p in spots:
			var q: Vector2 = (p - o.at).abs() - Vector2(o.half, o.half)
			d = minf(d, Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length())
		var want: bool = o.is_near
		if d < float(F.near_within):
			want = true
		elif d > float(F.near_within) + float(F.margin):
			want = false
		if want != o.is_near or o.near.visible != want:
			o.is_near = want
			o.near.visible = want
			o.far.visible = not want


## Fallen rocks in the water at the foot of the island's cliffs (as the valley's, v1.31).
var sea_rocks_node: Node3D = null


## K1: the sea rocks at Cala (scripts/sea_rocks.gd), one MultiMesh per model, drawn again when some are cleared.
func _sea_rocks_draw() -> void:
	SeaRocks.ready()
	if sea_rocks_node != null:
		remove_child(sea_rocks_node)                           # (out at once, so the new one gets its name)
		sea_rocks_node.queue_free()
		sea_rocks_node = null
	SeaRocks.redraw_due = false
	if not SeaRocks.on or not (PlotField.hill and PlotField.land == "island"):
		return
	SeaRocks.place()
	sea_rocks_node = Node3D.new()
	sea_rocks_node.name = "SeaRocks"
	add_child(sea_rocks_node)
	var by := {}
	for r in SeaRocks.seen():
		var k := int(r.k)
		if not by.has(k):
			by[k] = []
		by[k].append(r)
	for k in by:
		var ps = load("res://kit/props/rocks/sea_rock_%d.glb" % (k + 1))
		if ps == null:
			continue
		var inst: Node = ps.instantiate()
		var mesh: Mesh = null
		for c in inst.find_children("*", "MeshInstance3D", true, false):
			mesh = (c as MeshInstance3D).mesh
			break
		inst.free()
		if mesh == null:
			continue
		var bb := mesh.get_aabb()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = (by[k] as Array).size()
		var i := 0
		for r in by[k]:
			var wide := maxf(bb.size.x, bb.size.z)
			var b := Basis(Vector3.UP, float(r.yaw)).scaled(Vector3(float(r.s) / wide, float(r.h) / maxf(bb.size.y, 0.01), float(r.s) / wide))
			mm.set_instance_transform(i, Transform3D(b, Vector3((r.p as Vector2).x, float(r.y) - bb.position.y * float(r.h) / maxf(bb.size.y, 0.01), (r.p as Vector2).y)))
			i += 1
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = _sea_rock_mat()
		sea_rocks_node.add_child(mi)
	if OS.get_cmdline_user_args().has("--timing"):
		print("Sea rocks: %d placed, %d standing, %d cleared %s" % [SeaRocks.all.size(), SeaRocks.standing().size(), SeaRocks.cleared.size(), str(SeaRocks.cleared.values())])


var _srm: StandardMaterial3D = null

func _sea_rock_mat() -> StandardMaterial3D:
	if _srm == null:
		_srm = StandardMaterial3D.new()
		_srm.vertex_color_use_as_albedo = true
		var c: Array = Cliffs.S().stones.sea if Cliffs.solid() and TerraceLook.on() else SeaRocks.cfg.get("colour", [0.58, 0.53, 0.47])   # D1: of the cliffs' stone
		_srm.albedo_color = Color(c[0], c[1], c[2])
		_srm.roughness = 0.92
		if boulder_mat and boulder_mat.albedo_texture:          # the boulders' own rock picture, if they have one
			_srm.albedo_texture = boulder_mat.albedo_texture
			_srm.uv1_triplanar = boulder_mat.uv1_triplanar
			_srm.uv1_scale = boulder_mat.uv1_scale
	return _srm


func _island_boulders() -> void:
	var B: Dictionary = PlotField.V.boulders
	var rng := RandomNumberGenerator.new()
	rng.seed = 3131
	SeaWash.boulders.clear()
	var mbs := {}                                            # X3: one mesh per island, so an uncharted one can hide its rocks
	var aside := MeshBuilder.new()                           # D1: never shown (the other rocks stay as they were)
	for S in Island.isles:                                   # V3: every island, the home island first (its rocks are unchanged)
		if not (S.cfg as Dictionary).has("boulders"):
			continue
		var I: Dictionary = S.cfg.boulders
		var mb := MeshBuilder.new()
		mbs[str(S.name)] = mb
		for i in int(I.tries):
			var p := (S.at as Vector2) + Vector2(rng.randf_range(-float(S.half), float(S.half)), rng.randf_range(-float(S.half), float(S.half)))
			var c := Island.coast(p.x, p.y)
			if c > 0.5 or c < -5.0:
				continue                                         # only in the water's edge
			if SeaRocks.covers(p, float(SeaRocks.cfg.get("boulder_margin", 15.0))):
				continue                                         # K1: the new sea rocks take their place here
			var inl := p - Island.seaward(p.x, p.y) * 12.0
			if PlotField.height(inl.x, inl.y) < float(I.above_height):
				continue                                         # beaches and the low shore stay clear
			var r := lerpf(float(B.size_from), float(B.size_to), pow(rng.randf(), 2.0))
			var y := maxf(PlotField.height(p.x, p.y), -0.6)
			var g := rng.randf_range(0.30, 0.46)
			if y < 0.1:
				SeaWash.boulders.append([p, r])
			var hangs := Cliffs.solid() and y > 2.0          # D1: it would stick to a sheer wall of rock
			(aside if hangs else mb).rock("boulder", Vector3(p.x, y + r * 0.2, p.y), Vector3(r, r * rng.randf_range(0.5, 0.8), r * rng.randf_range(0.7, 1.1)),
				Color(g * 1.08, g, g * 0.9), rng, 0.0, Basis(Vector3.UP, rng.randf() * TAU))
	var bm := StandardMaterial3D.new()
	bm.vertex_color_use_as_albedo = true
	bm.roughness = 0.95
	boulder_mat = bm
	_rock_look()
	for nm in mbs:
		var mi := MeshInstance3D.new()
		mi.mesh = (mbs[nm] as MeshBuilder).commit({"boulder": bm})
		mi.name = "Boulders" if nm == str(Island.isles[0].name) else "Boulders_" + str(nm)
		add_child(mi)
		chart_hide[str(nm)] = (chart_hide.get(str(nm), []) as Array) + [mi]
		_chart_v = -1


## K7: the player has built a terrace wall, or taken one away: the rings and tints that cross that ground lie on it again.
var _mark_rings := {}                     # island -> [the drawn rings, what they were made of, their colours, the places]
func marks_on_new_ground(i: int, r: Rect2) -> void:
	if not _mark_rings.has(i) or not (_mark_rings[i][3] as Array).any(func(q): return r.grow(float(q.radius) + 1.0).has_point(q.at)):
		return
	var changed := false
	var mb: MeshBuilder = _mark_rings[i][1]
	for sort in mb.surf:
		var v: PackedVector3Array = mb.surf[sort].v
		for k in v.size():
			if r.has_point(Vector2(v[k].x, v[k].z)):
				var y := PlotField.height(v[k].x, v[k].z) + 0.12 if sort == "tint" else maxf(PlotField.height(v[k].x, v[k].z), 0.0) + 0.25
				changed = changed or absf(y - v[k].y) > 1e-3
				v[k].y = y
		mb.surf[sort].v = v
	if changed:
		(_mark_rings[i][0] as MeshInstance3D).mesh = mb.commit(_mark_rings[i][2])


## Signs over the island's resources and springs (I1): a word on a coloured disc that always
## faces the camera, and a tint on the ground for woods (trees are parked).
func _island_marks() -> void:
	var M: Dictionary = Island.cfg.marks
	var root := Node3D.new()
	root.name = "IslandMarks"
	add_child(root)
	var list := Island.resources()
	Households.ready()
	for q in Households.cfg.springs.get("island", []):
		list.append({"kind": "spring", "at": Vector2(q[0], q[1]), "radius": 0.0})
	for q in Island.springs():                              # the other islands' own springs (J1)
		list.append({"kind": "spring", "at": q, "radius": 0.0})
	var mbs := {}                                            # X3: one mesh of rings and tints per island
	var tint := StandardMaterial3D.new()
	tint.albedo_color = Color(M.woods_tint[0], M.woods_tint[1], M.woods_tint[2], M.woods_tint[3])
	tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var ring_mats := {"tint": tint}
	for r in list:
		var at: Vector2 = r.at
		var r_isle := maxi(Island.which_at(at), 0)
		if not mbs.has(r_isle):
			mbs[r_isle] = MeshBuilder.new()
		var mb: MeshBuilder = mbs[r_isle]
		var y := maxf(PlotField.height(at.x, at.y), 0.0)
		var col := Color(M.colours[r.kind][0], M.colours[r.kind][1], M.colours[r.kind][2])
		var lbl := Label3D.new()
		lbl.text = str(M.letters[r.kind])
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.fixed_size = true
		lbl.pixel_size = 0.0011
		lbl.font_size = int(M.get("font", 20))
		lbl.outline_size = 7
		lbl.modulate = Color(1, 1, 1)
		lbl.no_depth_test = true                            # with the depth test on, the ground cut letters in half
		lbl.outline_modulate = col.darkened(0.45)
		lbl.position = Vector3(at.x, y + float(M.height), at.y)
		lbl.visibility_range_end = float(M.show_within)
		lbl.set_meta("isle", str(Island.isles[r_isle].name))
		lbl.set_meta("layer", "springs" if r.kind == "spring" else "resources")   # overnight 5: Map layers
		root.add_child(lbl)
		map_signs.append(lbl)
		_map_icon(root, r, Vector3(at.x, y + float(M.height), at.y), col, str(Island.isles[r_isle].name))
		if float(r.radius) > 0.0 and r.kind != "woods" and r.kind != "vines":      # a thin ring on the ground (or the water) round the place
			var segs2 := 48
			for isg in segs2:
				var q2 := []
				for c in [[0.0, isg], [0.7, isg], [0.7, isg + 1], [0.0, isg + 1]]:
					var a2: float = TAU * float(c[1]) / segs2
					var p2: Vector2 = at + Vector2(cos(a2), sin(a2)) * (float(r.radius) - float(c[0]))
					q2.append(Vector3(p2.x, maxf(PlotField.height(p2.x, p2.y), 0.0) + 0.25, p2.y))
				mb.quad(r.kind, q2[0], q2[1], q2[2], q2[3], Vector3.UP)
			if not ring_mats.has(r.kind):
				var rm := StandardMaterial3D.new()
				rm.albedo_color = Color(col.r, col.g, col.b, 0.7)
				rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				ring_mats[r.kind] = rm
		if r.kind == "woods":                                # the wooded ground: a tint draped over the slope
			var rad := float(r.radius)
			var rings := 6
			var segs := 28
			for ir in rings:
				for isg in segs:
					var q := []
					for c in [[ir, isg], [ir + 1, isg], [ir + 1, isg + 1], [ir, isg + 1]]:
						var rr: float = rad * c[0] / rings
						var a: float = TAU * c[1] / segs
						var p := at + Vector2(cos(a), sin(a)) * rr * (0.85 + 0.15 * sin(a * 3.0 + at.x))
						q.append(Vector3(p.x, PlotField.height(p.x, p.y) + 0.12, p.y))
					mb.quad("tint", q[0], q[1], q[2], q[3], Vector3.UP)
	for k in mbs:
		var mi := MeshInstance3D.new()
		mi.mesh = (mbs[k] as MeshBuilder).commit(ring_mats)
		_mark_rings[k] = [mi, mbs[k], ring_mats, list.filter(func(r): return float(r.radius) > 0.0 and maxi(Island.which_at(r.at), 0) == k)]
		mi.name = "WoodsTint" if int(k) == 0 else "WoodsTint_%d" % int(k)
		root.add_child(mi)
		var kn := str(Island.isles[int(k)].name)
		chart_hide[kn] = (chart_hide.get(kn, []) as Array) + [mi]
		_chart_v = -1
		mi.set_meta("layer", "resources")                     # overnight 5: the rings and woods tint
	terrace_icons()                                          # K7, step 4: (a loaded game has some already)
	# a sign hides when the ground stands between it and the camera (checked four times a second)
	var tick := Timer.new()
	tick.wait_time = 0.25
	tick.autostart = true
	root.add_child(tick)
	var look := func() -> void:
		if cam == null:
			return
		var from := cam.global_position
		var signs := MapLayers.signs_at(float(cam.cur_dist)) > 0.01   # v1.404: gone when the round icons are well in (_map_fade)
		for cn in chart_labels:                                 # v1.282: the "not yet charted" signs follow the clean view
			if is_instance_valid(chart_labels[cn]):
				(chart_labels[cn] as Node3D).visible = not Chart.known(str(cn)) and MapLayers.shown("resources")
		for c in root.get_children():
			if c is MeshInstance3D and c.has_meta("layer"):
				(c as Node3D).visible = MapLayers.shown(str(c.get_meta("layer")))
			var l := c as Label3D
			if l == null:
				continue
			if not signs or not MapLayers.shown(str(l.get_meta("layer", "resources"))):
				l.visible = false
				continue
			var seen := true
			for i in range(1, 12):
				var p := from.lerp(l.position, i / 12.0)
				if PlotField.height(p.x, p.z) > p.y + 0.5:
					seen = false
					break
			l.visible = seen and Chart.known(str(l.get_meta("isle", "")))   # X3: nothing marked on an uncharted island
	tick.timeout.connect(look)
	look.call_deferred()


## v1.404: the round icons come in and the word signs go as the camera draws back, frame by frame and so without steps (data/map_layers.json).
## The icons go by the ticks in the Map layers panel alone, not by the tool in hand (Adam, 26 Dec 2026).
var map_signs: Array = []
var _faded := []                     # all that decides it, as it was when they were last set
func _map_fade() -> void:
	if cam == null or map_icons.is_empty():
		return
	var far := MapLayers.icons_at(float(cam.cur_dist))
	var signs := MapLayers.signs_at(float(cam.cur_dist))
	var size := MapLayers.icon_size(float(cam.cur_dist))
	var now := [far, signs, size, MapLayers.version, Chart.version]
	if now == _faded:
		return
	_faded = now
	for sp: Sprite3D in map_icons:
		sp.visible = far > 0.004 and MapLayers.ticked(str(sp.get_meta("layer"))) and Chart.known(str(sp.get_meta("isle", "")))
		if sp.visible:
			sp.modulate.a = far
			sp.scale = Vector3.ONE * size
	for l: Label3D in map_signs:
		l.transparency = 1.0 - signs


## The picture of a kind of spot as a round icon with a rim in the spot's colour; made once for each kind.
static var _discs := {}
static func map_disc(kind: String, col: Color) -> Texture2D:
	if _discs.has(kind):
		return _discs[kind]
	MapLayers.ready()
	var n := int(MapLayers.cfg.disc_px)
	var file := str((MapLayers.cfg.icon_files as Dictionary).get(kind, ""))
	var src: Image = null
	if file != "" and ResourceLoader.exists(file):
		src = (load(file) as Texture2D).get_image()
		if src.is_compressed():
			src.decompress()
		src.clear_mipmaps()
		src.convert(Image.FORMAT_RGBA8)
		src.resize(n, n, Image.INTERPOLATE_CUBIC)
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var ground := Color(0.93, 0.89, 0.8).lerp(Color(col.r, col.g, col.b), 0.35)
	var rim := col.darkened(0.45)
	var half := (n - 1) * 0.5
	for yy in n:
		for xx in n:
			var d := Vector2(xx - half, yy - half).length() * 64.0 / n            # as on a disc 64 across
			if d > 32.0:
				continue
			var c := rim
			if d < 28.5:
				c = ground
				if src != null:
					var ic := src.get_pixel(clampi(roundi(half + (xx - half) * 1.25), 0, n - 1), clampi(roundi(half + (yy - half) * 1.25), 0, n - 1))
					c = c.lerp(Color(ic.r, ic.g, ic.b), ic.a)
				c = c.lerp(rim, smoothstep(27.5, 28.5, d))
			c.a = 1.0 - smoothstep(31.0, 32.0, d)
			img.set_pixel(xx, yy, c)
	img.fix_alpha_edges()
	img.generate_mipmaps()
	_discs[kind] = ImageTexture.create_from_image(img)
	return _discs[kind]


## Overnight 5: a resource spot's round map icon, seen when zoomed out (Map layers).
var map_icons: Array = []
func _map_icon(root: Node3D, r: Dictionary, at: Vector3, col: Color, isle: String) -> void:
	var sp := Sprite3D.new()
	sp.texture = map_disc(str(r.kind), col)
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sp.pixel_size = float(MapLayers.cfg.icon_px) * 64.0 / float(MapLayers.cfg.disc_px)
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.fixed_size = true
	sp.no_depth_test = true
	sp.render_priority = 5
	sp.position = at + Vector3(0, 4.0, 0)
	var nm := str((Island.cfg.marks.get("letters", {}) as Dictionary).get(r.kind, str(r.kind).capitalize()))
	if r.has("origin") and str(r.get("origin", "")) != "":
		nm += " (%s)" % str(r.origin)
	var rich := bool(r.get("rich", false)) or str(r.get("origin", "")).to_lower().contains("portoro")
	sp.set_meta("label", ("♛ " if rich else "") + nm + ((" — " + str(MapLayers.cfg.rich)) if rich else ""))
	sp.set_meta("layer", "springs" if r.kind == "spring" else "resources")
	sp.set_meta("isle", isle)
	sp.visible = false
	root.add_child(sp)
	map_icons.append(sp)


## K7, step 4: the player's planted terraces have an icon on the map as the island's own spots have. Walls planted alike that stand close to one
## another (rows up a hill) share one, over the longest of them. Set again when a wall comes, goes or is replanted (scripts/terrace_view.gd).
var _own_icons: Array = []
func terrace_icons() -> void:
	var root := get_node_or_null("IslandMarks") as Node3D
	if root == null:
		return
	for sp in _own_icons:
		map_icons.erase(sp)
		(sp as Node).queue_free()
	_own_icons = []
	_faded = []
	var left := Terraces.walls.filter(func(w) -> bool: return Terraces.is_crop(str(w.crop)))
	left.sort_custom(func(a, b) -> bool: return float(a.len) > float(b.len) or (float(a.len) == float(b.len) and int(a.id) < int(b.id)))
	var done := []                                            # [middle, crop]
	for w in left:
		var mid: Vector2 = w.line[w.line.size() / 2]
		if done.any(func(d) -> bool: return d[1] == w.crop and mid.distance_to(d[0]) < float(Terraces.cfg.crops.one_icon)):
			continue
		done.append([mid, w.crop])
		var c: Array = Island.cfg.marks.colours[w.crop]
		_map_icon(root, {"kind": w.crop}, Vector3(mid.x, PlotField.height(mid.x, mid.y) + float(Island.cfg.marks.height), mid.y), Color(c[0], c[1], c[2]), str(Island.isles[w.isle].name))
		_own_icons.append(map_icons[-1])
	for s in SaltPans.list:                                    # O14: and his salt pans
		_map_icon(root, {"kind": "salt"}, Vector3(s.at.x, float(s.y) + float(Island.cfg.marks.height), s.at.y), Color(0.86, 0.9, 0.92), str(Island.isles[s.isle].name))
		_own_icons.append(map_icons[-1])


## Overnight 5: the name of the map icon under the mouse, or "".
func map_icon_under(pos: Vector2) -> String:
	if cam == null:
		return ""
	var best := ""
	var bd := float(MapLayers.cfg.get("hover_px", 26)) * MapLayers.icon_size(float(cam.cur_dist))
	for sp in map_icons:
		if not is_instance_valid(sp) or not (sp as Sprite3D).visible or (sp as Sprite3D).modulate.a < 0.3:
			continue
		var p3: Vector3 = (sp as Sprite3D).global_position
		if (cam as Camera3D).is_position_behind(p3):
			continue
		var d := (cam as Camera3D).unproject_position(p3).distance_to(pos)
		if d < bd:
			bd = d
			best = str(sp.get_meta("label", ""))
	return best


## The numbers of data/water.json, onto a water material (v1.39).
func _water_numbers(m: ShaderMaterial) -> void:
	if wcfg.is_empty():
		wcfg = JSON.parse_string(FileAccess.open("res://data/water.json", FileAccess.READ).get_as_text())
	if OS.get_cmdline_user_args().has("--nosea3") or not bool(wcfg.get("sea3", {}).get("on", true)):
		sea3_look = false
		Sea.bend_on = false
	for key in ["deep_at", "lagoon_mix", "foam_width"]:
		m.set_shader_parameter(key, float(wcfg[key]))
	for key in ["lagoon_colour", "foam_colour"]:
		m.set_shader_parameter(key, Color(wcfg[key][0], wcfg[key][1], wcfg[key][2]))
	m.set_shader_parameter("bed_tex", load("res://textures/pebbles_c.jpg"))
	var FL: Dictionary = wcfg.get("floor", {}).duplicate()   # W2: the painted floor
	for key in wcfg.get("soft", {}):                         # soft shore: its numbers go to the water shader the same way
		if key.begins_with("soft_"):
			FL[key] = wcfg.soft[key]
	for key in wcfg.get("close", {}):                        # close-up water likewise
		if not key.begins_with("_") and key != "pebble_mix":
			FL[key] = wcfg.close[key]
	for key in FL:
		var fv = FL[key]
		if key.begins_with("_"):
			continue
		if fv is String:
			m.set_shader_parameter(key, load("res://textures/" + fv))
		elif fv is Array and fv.size() == 2:
			m.set_shader_parameter(key, Vector2(fv[0], fv[1]))
		elif fv is Array and fv.size() == 3:                 # (V1: bed_mean is a number to divide by, no colour: as a Color it would arrive as 0)
			m.set_shader_parameter(key, Vector3(fv[0], fv[1], fv[2]) if key == "bed_mean" else Color(fv[0], fv[1], fv[2]))
		elif key == "floor_steps":
			m.set_shader_parameter(key, int(fv))
		else:
			m.set_shader_parameter(key, float(fv))
	for key in ["rough", "gloss"]:                           # (soft: the rolling sea is steep, and a sharp mirror shows the painted sky as hard-edged blots)
		m.set_shader_parameter(key, float(wcfg.rolling[key]))
	SeaMend.numbers(m, wcfg)                                 # V12
	SeaBeds.numbers(m, wcfg)                                 # SEA2, V12b: the floor at Cala and the net of light
	m.set_shader_parameter("foam_age_tex", load("res://textures/foam_age.png"))
	m.set_shader_parameter("ripple_short_tex", load("res://textures/ripple_short_n.png"))
	var S3: Dictionary = wcfg.get("sea3", {})                # sea round one: its numbers, all as sea3_<key>
	for key in S3:
		var v3 = S3[key]
		if key.begins_with("_") or key == "on":
			continue
		if v3 is Array and v3.size() == 3:
			m.set_shader_parameter("sea3_" + key, Vector3(v3[0], v3[1], v3[2]) if key == "absorb" else Color(v3[0], v3[1], v3[2]))
		elif v3 is Array:
			m.set_shader_parameter("sea3_" + key, Vector2(v3[0], v3[1]))
		else:
			m.set_shader_parameter("sea3_" + key, float(v3))
	var S1: Dictionary = wcfg.get("sea1", {})                # SEA1: its numbers, all as sea1_<key>
	for key in S1:
		var sv = S1[key]
		if key.begins_with("_") or key == "on":
			continue
		if sv is Array and sv.size() == 3:
			m.set_shader_parameter("sea1_" + key, Vector3(sv[0], sv[1], sv[2]) if key == "absorb" else Color(sv[0], sv[1], sv[2]))
		elif sv is Array and sv.size() == 2:
			m.set_shader_parameter("sea1_" + key, Vector2(sv[0], sv[1]))
		else:
			m.set_shader_parameter("sea1_" + key, float(sv))
	var D: Dictionary = wcfg.get("depth", {})                # W1: the sea by depth
	for key in D:
		var v = D[key]
		if key.begins_with("_"):
			continue
		var sk: String = "depth_" + key if key in ["far", "absorb", "path"] else key
		if v is Array and v.size() == 3:
			m.set_shader_parameter(sk, Vector3(v[0], v[1], v[2]) if key == "absorb" else Color(v[0], v[1], v[2]))
		elif v is Array and v.size() == 2:
			m.set_shader_parameter(sk, Vector2(v[0], v[1]))
		else:
			m.set_shader_parameter(sk, float(v))
	for key in wcfg.waves:
		if key != "_about":
			m.set_shader_parameter(key, float(wcfg.waves[key]))


## Work out where the water meets the land (scripts/shore_map.gd) and hand the map to the sea's
## material. Run once the scene is built.
func _shore_bake() -> void:
	var sea := get_node_or_null("Sea")
	if valley_water and sea:
		var cell := float(wcfg.cell_valley)
		var sz := float(PlotField.V.get("shore_z", 58.0))
		var r: Dictionary
		if PlotField.land == "island":                      # the whole island, with a margin of sea
			var side := Island.half * 2.0 + 64.0
			var skip := [sea, field, get_node_or_null("IslandFar")]
			for o in other_islands:
				skip.append(o.far)
			r = ShoreMap.build(self, 0.0, Vector2(-side * 0.5, -side * 0.5), Vector2i(int(side / cell), int(side / cell)), cell, skip)
			if Island.isles.size() > 1:
				# several islands (J1): each one's shore is worked out on its own square and the
				# squares are put side by side in one map (Island.pack), the home island's first
				var pk := Island.pack(1)
				var mg := float(Island.sea.get("shore_margin", 32.0))
				var whole := Image.create(int(pk.size.x / cell), int(pk.size.y / cell), false, Image.FORMAT_RF)
				whole.fill(Color(1000.0, 0, 0))
				whole.convert(Image.FORMAT_RH)
				whole.blit_rect(r.img, Rect2i(0, 0, r.img.get_width(), r.img.get_height()), Vector2i.ZERO)
				var lines: int = r.lines
				var ms: int = r.ms
				for i in range(1, Island.isles.size()):
					var isl: Dictionary = Island.isles[i]
					var sd2: float = 2.0 * (float(isl.half) + mg)
					var lo: Vector2 = isl.at - Vector2(sd2, sd2) * 0.5
					var ri := ShoreMap.build(self, 0.0, lo, Vector2i(int(sd2 / cell), int(sd2 / cell)), cell, skip)
					var to: Vector2 = (lo + isl.shift[1] - pk.lo) / cell
					whole.blit_rect(ri.img, Rect2i(0, 0, ri.img.get_width(), ri.img.get_height()), Vector2i(int(round(to.x)), int(round(to.y))))
					lines += int(ri.lines)
					ms += int(ri.ms)
				r = {"tex": ImageTexture.create_from_image(whole), "img": whole, "lines": lines, "ms": ms,
					"rect": Vector4(pk.lo.x, pk.lo.y, 1.0 / pk.size.x, 1.0 / pk.size.y)}
				PlotField.maps_to_shader(valley_water, 1)
				if valley_sea:
					valley_sea.map_spot = func(p: Vector2) -> Vector2: return Island.to_map(p, 1)
		else:
			r = ShoreMap.build(self, 0.0, Vector2(-512.0, sz - 40.0), Vector2i(int(1024.0 / cell), int(128.0 / cell)), cell, [sea, field])
		valley_water.set_shader_parameter("shore_tex", r.tex)
		valley_water.set_shader_parameter("shore_rect", r.rect)
		if PlotField.land == "island":                      # W1: the sea floor's height, laid out as the shore map
			var t0 := Time.get_ticks_msec()
			var dtex := _depth_bake((r.img as Image).get_width(), (r.img as Image).get_height())
			valley_water.set_shader_parameter("depth_tex", dtex)
			valley_water.set_shader_parameter("isle_plan", SeaBeds.plans(dtex.get_width(), dtex.get_height()))      # V13: beds and lanes along every shore
			valley_water.set_shader_parameter("net_ways", SeaBeds.ways(dtex.get_width(), dtex.get_height()))       # KA10: which way the net of light runs
			valley_water.set_shader_parameter("soft_depth_tex", SeaWash.soft_depth(dtex.get_image(), float(wcfg.get("sea3", {}).get("_spread", 14.0))))
			shore_rect_now = r.rect
			SeaWash.fresh()
			ShoreWaves.start(r.rect, wcfg.get("live", {}), dtex, wcfg.get("fronts", {}))       # V14
			depth_ready = true
			if OS.get_cmdline_user_args().has("--timing"):
				print("Depth map (island): ", Time.get_ticks_msec() - t0, " ms")
		if valley_sea:
			valley_sea.set_shore(r.img, r.rect)
		if OS.get_cmdline_user_args().has("--timing"):
			print("Shore map (valley): ", r.lines, " lines, ", r.ms, " ms")
	_shore_switch()


## Ocean run W2: what the painted sea floor needs every frame: the direction of the sun, and the
## boats riding the island's sea nearest the camera (up to 16) for their shadows on the floor.
## Each boat is the float the sea already keeps (scripts/sea.gd): its place, the way its hull
## points (its own z axis) and the hull's half length and half width.
func _floor_light() -> void:
	if valley_water == null:
		return
	if sun:                                                 # W2 floor and W3 glitter
		valley_water.set_shader_parameter("sun_dir", sun.global_transform.basis.z.normalized())
		var up := clampf(sun.light_energy / maxf(float(base.get("sun", 1.0)), 0.01), 0.0, 1.0) if sun.visible else 0.0      # sea round one: no sun glitter at night
		valley_water.set_shader_parameter("sea3_sun", Vector3(sun.light_color.r, sun.light_color.g, sun.light_color.b) * up)
	if sky_due.has("hor_col"):                              # V12: the clear sky the water mirrors at a slant (the hour's own colours: V2 paints the sky itself less often)
		valley_water.set_shader_parameter("sky_clear", (sky_due.hor_col as Color).lerp(sky_due.top_col, float((wcfg.get("mend", {}) as Dictionary).get("sky_high", 0.45))))
	if not depth_ready:
		return
	if valley_sea == null:
		return
	var cam := get_viewport().get_camera_3d()
	var eye := cam.global_position if cam else Vector3.ZERO
	var near := []
	var planes := LessPainting.view_planes(cam)
	for f in valley_sea.floats:
		var nv = f.node
		if not is_instance_valid(nv) or not (nv as Node3D).is_visible_in_tree():
			continue
		var nd: Node3D = nv
		var p := nd.global_position
		if not planes.is_empty() and LessPainting.outside(planes, p, 40.0):
			continue                                          # HI1: its shadow on the sea floor cannot be in the picture
		near.append([Vector2(p.x - eye.x, p.z - eye.z).length_squared(), nd, f])
	near.sort_custom(func(a, b): return a[0] < b[0])
	var pos := []
	var size := []
	for i in mini(near.size(), 16):
		var nd: Node3D = near[i][1]
		var z := nd.global_transform.basis.z
		var d := Vector2(z.x, z.z)
		d = d.normalized() if d.length() > 0.001 else Vector2(0, 1)
		pos.append(Vector4(nd.global_position.x, nd.global_position.z, d.x, d.y))
		size.append(Vector2(float(near[i][2].half_len), float(near[i][2].half_wid)))
	valley_water.set_shader_parameter("shadow_count", pos.size())
	if OS.get_cmdline_user_args().has("--timing") and Engine.get_process_frames() % 120 == 1:
		print("Floor light: sun towards %s, %d boat shadows" % [sun.global_transform.basis.z.normalized() if sun else Vector3.ZERO, pos.size()])
	if pos.size() > 0:
		valley_water.set_shader_parameter("shadow_boats", pos)
		valley_water.set_shader_parameter("shadow_size", size)


## Ocean run W1: the sea floor's height (metres, under 0 = under water) for every square of the shore
## map, in the same layout (one 1 m square per pixel; each island's square with sea.json's
## shore_margin of sea round it, packed as Island.pack(1)). Each island's depth file
## (data/islands/<name>_floor.bin, made by tools/island/sea_floor.py) covers exactly that square;
## an island without one (a stand-in) uses its own height grid. Elsewhere: the flat sea bed.
func _depth_bake(w: int, h: int) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RF)
	img.fill(Color(-float(Island.cfg.sea_depth), 0, 0))
	img.convert(Image.FORMAT_RH)
	var mg := float(Island.sea.get("shore_margin", 32.0))
	var lo0 := Vector2(-(Island.half + mg), -(Island.half + mg))
	for i in Island.isles.size():
		var isl: Dictionary = Island.isles[i]
		var hw: float = float(isl.half) + mg
		var side := int(round(2.0 * hw))
		var sq: Image = null
		var path := "res://data/islands/%s_floor.bin" % str(isl.name)
		if Island.sea_shelf() and FileAccess.file_exists("res://data/islands/%s_sea1_floor.bin" % str(isl.name)):
			path = "res://data/islands/%s_sea1_floor.bin" % str(isl.name)   # SEA1: the gentler shallows round Cala
		if FileAccess.file_exists(path):
			var bytes := FileAccess.get_file_as_bytes(path)
			if bytes.size() == side * side * 2:
				sq = Image.create_from_data(side, side, false, Image.FORMAT_RH, bytes)
			else:
				push_warning("%s is %d bytes; a %d x %d map was wanted (shore_margin changed? run tools/island again)" % [path, bytes.size(), side, side])
		var at: Vector2 = (isl.at as Vector2) - Vector2(hw, hw)
		if sq == null:                                   # a stand-in: its own grid, inside the margin
			var m: int = isl.n
			sq = Image.create_from_data(m, m, false, Image.FORMAT_RF, (isl.h as PackedFloat32Array).to_byte_array())
			sq.convert(Image.FORMAT_RH)
			at += Vector2(mg, mg)
		var to: Vector2 = at + (isl.shift[1] as Vector2) - lo0 if Island.isles.size() > 1 else at - lo0
		img.blit_rect(sq, Rect2i(0, 0, sq.get_width(), sq.get_height()), Vector2i(int(round(to.x)), int(round(to.y))))
	return ImageTexture.create_from_image(img)


## The stone and quay run: one of its switches was pressed in Test tools.
## L1: the hillside's switch, for the ground and the grass on it. The shrubs and stones follow at the next redraw.
var hill_grass: HillGrass
func _hill_switched() -> void:
	if hill_grass == null:
		return
	var yes := StoneRun.on("hill") and PlotField.hill and PlotField.land == "island"
	HillGrass.ground_look(hill_grass.ground_mat, yes)
	hill_grass.visible = yes and GroundCover.on
	RenderingServer.global_shader_parameter_set("wall_broken", 1.0 if StoneRun.on("hill") else 0.0)   # L2
	if not hill_grass.visible:
		hill_grass.clear()


func _stone_switched(what: String) -> void:
	if what == "sail_gozzo" and field:                         # T4: every sailing gozzo is drawn again
		field.redraw_big_boats()
	if what == "rooms":                                        # V11
		WindowRooms.switched()
	if what == "hoist" and field:                              # T3-hoist: every boat that carries goods is drawn again
		field.redraw_big_boats()
	if what == "big_boats" and field:                          # T1: every tartana and leudo is drawn again
		field.redraw_big_boats()
		field.services_changed()                               # and the one on the stocks at the boatyard
		field.refresh()
	if what in ["gozzo", "net", "tarnet", "beach_haul", "toss"] and field:                     # H1, H2, T5: the fishing boats are drawn again
		if valley_sea:
			valley_sea.process_priority = 1 if GozzoNew.on() else 0
		if what == "beach_haul":                                  # P2: and their courses begin elsewhere
			field.moorings().refresh()
			field._land_ways.clear()                                 # (the crew's way round the bow)
			field.services_changed()                                 # and a ramp has its winch, or its old capstan
		field._boats_sig = ""
		field._draw_boats()
	if what == "boat_ramp" and field:                          # Y6: ramps and quays are drawn again; a tossed loop lies as high as the new stone wants it
		field.services_changed()
		field.refresh()
		field._boats_sig = ""
		field._draw_boats()
	if what == "hill" and field:
		_hill_switched()
		field.refresh()
	if what == "use" and hill_grass != null:                   # LOOK2
		hill_grass.cover.use.work()
		hill_grass.cover.replant()
	if what == "plants" and hill_grass != null:                # X3: the same places with the other plants on them
		hill_grass.cover.replant()
	if what == "cliffs" and field:                             # C1, C2
		if terrace_walls != null:
			terrace_walls.again()
			for tw4 in terrace_walls_more:
				tw4.again()
		_rock_look()
		if not _crag_args.is_empty():
			_crags_rehide(_crag_args[0], _crag_args[1])
			(_crag_args[1] as GroundCover).replant()             # D4: without the rock the ground stands, and the plants on it
			if field.trees != null:
				field.trees.rehide()
	if what in ["stairs", "lowstep"] and field:                # X1, X2: only the steps at the doors are drawn again, with the goods that stand beside them, and people find their way over them
		field._draw_steps()
		field._draw_trade_props()
		if field.movers:
			field.movers.dirty = true
		field.live_view._sig_ways = ""
	if what == "softfoot" and field:                           # V10: only what lies at the foot of the walls
		field._draw_house_feet()
		field._draw_lanes()                                     # Y3: and the edges of the paving
		field._draw_yards()                                     # and the ground of the yards
	if what == "weave":
		_shore_switch()
	if what == "clouds" and cloud_shadows != null:             # V5
		_apply_time()
	if what in ["sea_mend", "sea_beds", "sea_waves", "sea_isles", "sea_depth", "sea_shore", "sea_fronts", "sea_open"]:          # V12, V12b, V13: the other way of reading the sea's shader; its numbers stay
		if valley_water:
			valley_water.shader = SeaMend.shader()
			Quality.sea_back(valley_water)
			SeaBeds.numbers(valley_water, wcfg)                # (the floor's pictures are others)
			Quality.sea_look(valley_water)
		for sheet in find_children("*", "MeshInstance3D", true, false):
			if sheet is Sea and (sheet as Sea).mat:
				(sheet as Sea).set_waves()                       # V13: lower waves, for the boats too
	if what == "walk" and field:                               # W1: the ways are found again
		field.services_changed()
		field.refresh()
	if what == "stone" and field:                              # S1 to S4
		StoneWall.reset()
		field.lane_stone.reset()
		field.stone_floors_reset()
		_palette_env()
		field.services_changed()
		field.refresh()


## Tell the seas and the ground which looks are on (some only where there is a depth map: the island; some switched in Test tools).
func _shore_switch() -> void:
	if valley_water:
		var m := valley_water
		Quality.sea_back(m)                                  # GS1
		m.set_shader_parameter("depth_on", 1.0 if depth_ready else 0.0)
		m.set_shader_parameter("sea3_on", 1.0 if sea3_look and depth_ready else 0.0)   # sea round one
		m.set_shader_parameter("roll_bend", Sea.bend_m if Sea.bend_on else 0.0)
		m.set_shader_parameter("sea3_weave", 1.0 if StoneRun.on("weave") else 0.0)   # F2
		m.set_shader_parameter("sea1_on", 1.0 if sea1_look else 0.0)   # SEA1
		m.set_shader_parameter("sea2_on", 1.0 if sea2_floor else 0.0)   # SEA2
		var cuts := []
		for r in SeaRocks.all:
			if int(r.get("spot", 0)) == 0 and (SeaRocks.cleared.has(int(r.id)) or SeaRocks.aside.has(int(r.id))) and cuts.size() < 32:
				cuts.append(Vector4((r.p as Vector2).x, (r.p as Vector2).y, float(r.s) * 0.6, 0.0))
		m.set_shader_parameter("sea2_ncut", cuts.size())
		while cuts.size() < 32:
			cuts.append(Vector4.ZERO)
		m.set_shader_parameter("sea2_cut", cuts)
		m.set_shader_parameter("soft_on", 1.0)
		m.set_shader_parameter("polish_on", 1.0)
		Quality.sea_look(m)
	if field_mat:
		var sw: Dictionary = wcfg.get("soft", {})
		field_mat.set_shader_parameter("wet_height", float(sw.get("wet_height", 0.0)))
		field_mat.set_shader_parameter("pebble_far_flat", float(sw.get("pebble_far_flat", 0.0)))
		field_mat.set_shader_parameter("pebble_mix", float(wcfg.get("close", {}).get("pebble_mix", 0.0)))
		if not wcfg.is_empty():
			field_mat.set_shader_parameter("wet_dark", float(wcfg.wet_dark))


## One triangle of terraced ground (corners: x, z, height in terrace steps, terrace weight),
## cut into its level strips and the wall faces between them.
func _terrace_tri(tri: Array, tst: float, out: Dictionary) -> void:
	var wf: float = PlotField.V.wall_from
	var lo: float = min(tri[0].z, tri[1].z, tri[2].z)
	var hi: float = max(tri[0].z, tri[1].z, tri[2].z)
	for j in range(int(floor(lo)), int(floor(hi)) + 1):
		for band in [[float(j), j + wf, false], [j + wf, j + 1.0, true]]:
			var poly := _clip_k(_clip_k(tri, band[0], 1.0), band[1], -1.0)
			if poly.size() < 3:
				continue
			var pts := []
			var tw := 0.0
			for q in poly:
				pts.append(Vector3(q.x, PlotField.terraced(q.z * tst, q.w), q.y))
				tw += q.w / poly.size()
			var nrm := Vector3.ZERO
			for i in range(1, pts.size() - 1):
				nrm += (pts[i + 1] - pts[0]).cross(pts[i] - pts[0])
			if nrm.length() < 1e-7:
				continue
			nrm = nrm.normalized()
			var wall: bool = band[2] and (tw > 0.5 if not out.has("walled") else tw > 0.3 and out.walled.has(out.cell))      # (D2: a bank without a wall is hill, not masonry)
			for i in range(1, pts.size() - 1):
				for t in [0, i, i + 1]:
					if wall:
						out.wv.append(pts[t])
						out.wn.append(nrm)
					else:
						out.tv.append(pts[t])
						# D2: where the terraces fade out into the hill the light goes over into the hill's own, corner by corner: with one
						# light for each triangle the rock and the grass there met in hard diamonds and saw teeth. The shape stays as it is.
						# A steep bank with no wall before it takes the hill's light too, or it lies there as a patch of bare rock.
						var fade := (1.0 if band[2] and out.has("walled") and not out.walled.has(out.cell) else 1.0 - smoothstep(0.35, 0.8, poly[t].w)) if out.has("hill") and TerraceLook.on() else 0.0
						out.tn.append(nrm if fade <= 0.0 else nrm.lerp(_hill_normal(out.hill, poly[t].x, poly[t].y), fade).normalized())
						out.tc.append(Color(0.0 if band[2] else poly[t].w, 0.0, 0.0))


## K7: one square metre of ground with the player's terraces in it: cut along each wall's foot, its top edge and where its flat ends, so that walls and flats
## are true whatever the grid. The hill between them is left as it is. What is drawn is what Terraces.ground says.
func _own_terrace(k: int, bands: Array, parts: PackedVector3Array, rock: PackedByteArray, n: int, half: float, at: Vector2, out: Dictionary) -> void:
	var H := Terraces.H
	var lean := Terraces.LEAN
	var P := []
	var cov := []                                               # how much bare earth there is before the cliffs
	for kk in [k, k + 1, k + n + 1, k + n]:
		P.append(Vector3(-half + (kk % n) + at.x, -half + (kk / n) + at.y, parts[kk].x))
		cov.append(rock[kk] / 255.0 if not rock.is_empty() else 0.0)
	var strips := []                                            # [from, to, what: 0 hill, 1 a wall's face, 2 its flat, the band]
	var low := -1e9
	for b in bands:
		if b[0] - low > 1e-4:
			strips.append([low, b[0], 0, null])
		strips.append([b[0], b[0] + lean, 1, b])
		strips.append([b[0] + lean, b[0] + H, 2, b])
		low = b[0] + H
	strips.append([low, 1e9, 0, null])
	for tri in [[0, 1, 2], [0, 2, 3]]:
		var lo := minf(minf(P[tri[0]].z, P[tri[1]].z), P[tri[2]].z)
		var hi := maxf(maxf(P[tri[0]].z, P[tri[1]].z), P[tri[2]].z)
		for S in strips:
			if S[0] > hi or S[1] < lo:
				continue
			var what: int = S[2]
			var E: float = S[3][0] if what > 0 else 0.0
			var q: Vector4 = S[3][1] if what > 0 else Vector4.ZERO
			var poly := []
			for i in tri:
				poly.append(Vector4(P[i].x, P[i].y, P[i].z, q[i]))
			poly = _clip_k(_clip_k(poly, S[0], 1.0), S[1], -1.0)
			if poly.size() < 3:
				continue
			# At a wall's end the ground bends between the corners (lower along the hill and less full at once): cut finer there. Only what an edge's own two
			# ends say decides, so the triangle on its other side does the same and no gap opens.
			var fine := []
			for i in poly.size():
				var c0: Vector4 = poly[i]
				var c1: Vector4 = poly[(i + 1) % poly.size()]
				fine.append(c0)
				if what > 0 and absf((c1.w - c0.w) * (c1.z - c0.z)) * (H / lean if what == 1 else 1.0) > 0.04:
					fine.append((c0 + c1) * 0.5)
			if fine.size() > poly.size():
				var mid := Vector4.ZERO
				for c: Vector4 in fine:
					mid += c / fine.size()
				poly = [mid] + fine + [fine[0]]
			var pts := []
			var tw := 0.0
			for c in poly:
				var y: float = c.z
				if what == 1:
					y = lerpf(c.z, E + H * clampf((c.z - E) / lean, 0.0, 1.0), c.w)
				elif what == 2:
					y = lerpf(c.z, E + H, c.w)
				pts.append(Vector3(c.x, y, c.y))
				tw += c.w / poly.size()
			var nrm := Vector3.ZERO
			for i in range(1, pts.size() - 1):
				nrm += (pts[i + 1] - pts[0]).cross(pts[i] - pts[0])
			if nrm.length() < 1e-7:
				continue
			nrm = nrm.normalized()
			var wall := what == 1 and tw > 0.3
			for i in range(1, pts.size() - 1):
				for t in [0, i, i + 1]:
					if wall:
						out.wv.append(pts[t])
						out.wn.append(nrm)
						continue
					out.tv.append(pts[t])
					var fade := 1.0 if what != 2 else 1.0 - smoothstep(0.35, 0.8, poly[t].w)      # (as in _terrace_tri: where the flat runs out the light goes over into the hill's)
					out.tn.append(nrm if fade <= 0.0 else nrm.lerp(_hill_normal(out.hill, poly[t].x, poly[t].y), fade).normalized())
					var u: float = poly[t].x - P[0].x
					var v: float = poly[t].y - P[0].y
					var g := Terraces.full(Vector4(cov[0], cov[1], cov[2], cov[3]), u, v)
					out.tc.append(Color(poly[t].w * float(S[3][2]) / maxf(1.0 - g, 0.2) if what == 2 else 0.0, g, 0.0))


## D2: which way the hill would face at (x, z) if it had no terraces, from its 1 m grid: [parts, n, half, at].
func _hill_normal(g: Array, x: float, z: float) -> Vector3:
	var parts: PackedVector3Array = g[0]
	var n: int = g[1]
	var fx := clampf(x - (g[3] as Vector2).x + float(g[2]), 1.0, n - 2.001)
	var fz := clampf(z - (g[3] as Vector2).y + float(g[2]), 1.0, n - 2.001)
	var k := int(fz) * n + int(fx)
	var u := fx - int(fx)
	var v := fz - int(fz)
	var d := Vector2.ZERO
	for c in [[k, (1.0 - u) * (1.0 - v)], [k + 1, u * (1.0 - v)], [k + n, (1.0 - u) * v], [k + n + 1, u * v]]:
		d += Vector2(parts[c[0] - 1].x - parts[c[0] + 1].x, parts[c[0] - n].x - parts[c[0] + n].x) * float(c[1])
	return Vector3(d.x, 2.0, d.y).normalized()


## The part of a polygon (corners as in _terrace_tri) on one side of a terrace line.
func _clip_k(poly: Array, level: float, side: float) -> Array:
	var res := []
	for i in poly.size():
		var a: Vector4 = poly[i]
		var b: Vector4 = poly[(i + 1) % poly.size()]
		var da := side * (a.z - level)
		var db := side * (b.z - level)
		if da >= 0.0:
			res.append(a)
		if (da > 0.0 and db < 0.0) or (da < 0.0 and db > 0.0):
			var q := a.lerp(b, da / (da - db))
			q.z = level
			res.append(q)
	return res


## Vine rows on or off (v1.49): the rows themselves, and how much painted green stays under them.
func _vine_look() -> void:
	if terrace_walls == null:
		return
	var vines: bool = TerraceWalls.vines_on and bool(terrace_walls.vcfg.on)
	terrace_walls._vine_holder.visible = vines
	for tw3 in terrace_walls_more:
		tw3._vine_holder.visible = vines
	if field_mat != null:
		field_mat.set_shader_parameter("painted_rows", float(terrace_walls.vcfg.paint) if vines else 1.0)


## The rock look (v1.47): the ground shader's rock and pebbles, the terrace walls'
## dry-stone texture and fill light, and the boulders' texture. Numbers: data/ground.json -> rock.
func _rock_look() -> void:
	if field_mat != null:
		field_mat.set_shader_parameter("rock_amount", float(rock_cfg.amount))
		TerraceLook.ground_look(field_mat)
		_rock_fill(_fill_day)                                # V3
	if crag_mat != null:
		crag_mat.set_shader_parameter("rock_amount", float(rock_cfg.amount))
	if terrace_mat != null:
		var w: Dictionary = rock_cfg.wall
		terrace_mat.set_shader_parameter("col_tex", _tex("stone_wall_c"))
		terrace_mat.set_shader_parameter("nrm_tex", _tex("stone_wall_n"))
		terrace_mat.set_shader_parameter("rgh_tex", null)
		terrace_mat.set_shader_parameter("has_hgt", false)
		terrace_mat.set_shader_parameter("tex_scale", float(w.scale))
		var t: Array = w.tint
		terrace_mat.set_shader_parameter("tint", Vector3(t[0], t[1], t[2]))
		var pieces_on := terrace_walls != null
		terrace_mat.set_shader_parameter("gain", float(w.gain) * (float(terrace_walls.cfg.flat_gain) if pieces_on else 1.0))
		terrace_mat.set_shader_parameter("fill", float(w.fill))
		# the wall pieces (v1.48) are separate stones, so they take a plain rock surface, not a
		# picture of a wall; toned to the wall's average colour so far walls (flat) match near ones
		if terrace_piece_mat == null:
			terrace_piece_mat = terrace_mat.duplicate()
			terrace_piece_mat.shader = load("res://shaders/plaster_tex.gdshader")      # (N19: the flat face is drawn another way)
		for key in ["col_tex", "nrm_tex", "rgh_tex", "has_hgt", "tex_scale", "tint", "gain", "fill"]:
			terrace_piece_mat.set_shader_parameter(key, terrace_mat.get_shader_parameter(key))
		terrace_piece_mat.set_shader_parameter("gain", float(w.gain))
		if TerraceLook.on():                       # C1, D2: the walls of single stones have their own material; the flat face, seen beside houses and far off, matches it
			TerraceLook.flat_face(terrace_mat)
		else:
			var pm: Array = w.piece_tint
			terrace_piece_mat.set_shader_parameter("col_tex", _tex(String(w.piece_tex) + "_c"))
			terrace_piece_mat.set_shader_parameter("nrm_tex", _tex(String(w.piece_nrm) + "_n"))
			terrace_piece_mat.set_shader_parameter("tex_scale", float(w.piece_scale))
			terrace_piece_mat.set_shader_parameter("tint", Vector3(t[0] * pm[0], t[1] * pm[1], t[2] * pm[2]))
	if boulder_mat != null:
		var b: Dictionary = rock_cfg.boulder
		boulder_mat.albedo_texture = _tex("boulder_c")
		boulder_mat.uv1_triplanar = true
		boulder_mat.uv1_world_triplanar = true
		boulder_mat.uv1_scale = Vector3.ONE * float(b.scale)
		boulder_mat.albedo_color = Color(1, 1, 1) * float(b.gain)
		if Cliffs.solid() and TerraceLook.on():           # D1: the fallen rocks are of the cliffs' stone
			var fc: Array = Cliffs.S().stones.fallen
			boulder_mat.albedo_color = Color(fc[0], fc[1], fc[2])


## Crags set into the cliffs (v1.50): rock pieces from tools/kit/rocks.py, scattered where the
## valley's ground is steep, turned to face out of the slope and part buried. Drawing only: the
## ground the rules see is unchanged. Numbers: data/ground.json -> crags.
func _valley_crags(cfg: Dictionary, cover: GroundCover) -> void:
	Kit.ready()
	if not Kit.has("crag"):
		return
	var t0 := Time.get_ticks_msec()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(cfg.seed)
	var ledges: Array = Kit.pieces["crag"].get("ledges", ["LedgeA"])
	var starts := []                                    # Vector3 of each run's start, to keep runs apart
	var many := {}
	var shore: float = PlotField.V.shore_z
	var count := 0
	var runs := 0
	var isle := PlotField.land == "island"                 # the island: cliffs anywhere on it, not along one shore line
	var home_tries := int(Island.cfg.crags.tries) if isle else int(cfg.tries)
	var more := PackedInt32Array()                         # V3: one entry per try on another island
	if isle:
		for oi in range(1, Island.isles.size()):
			var os: Dictionary = Island.isles[oi]
			if os.cfg.has("crags"):
				for t in int(os.cfg.crags.tries):
					more.append(oi)
	for i in home_tries + more.size():
		var p := Vector2(rng.randf_range(-138.0, 138.0), rng.randf_range(shore - float(cfg.inland), shore + float(cfg.seaward)))
		if isle:
			p = Vector2(rng.randf_range(-Island.half, Island.half), rng.randf_range(-Island.half, Island.half))
			if i >= home_tries:
				var os2: Dictionary = Island.isles[more[i - home_tries]]
				p = (os2.at as Vector2) + Vector2(rng.randf_range(-float(os2.half), float(os2.half)), rng.randf_range(-float(os2.half), float(os2.half)))
			if Island.coast(p.x, p.y) < 0.0:
				continue
		var y0 := PlotField.height(p.x, p.y)
		if y0 < float(cfg.min_height) or _crag_slope(p).y < float(cfg.min_steep) or PlotField.valley_parts(p.x, p.y).y > 0.02:
			continue                                         # not in the sea, only on steep bare rock, not on farm terraces
		var clash := false
		for q in starts:
			if absf(q.y - y0) < float(cfg.bed_gap) and Vector2(q.x, q.z).distance_to(p) < float(cfg.run_gap):
				clash = true
				break
		if clash:
			continue
		starts.append(Vector3(p.x, y0, p.y))
		runs += 1
		# a bed of rock: ledges one after another along the cliff at this height, both ways
		var size := lerpf(float(cfg.size[0]), float(cfg.size[1]), pow(rng.randf(), float(cfg.size_bias)))
		var thick := size * rng.randf_range(float(cfg.thick[0]), float(cfg.thick[1]))
		var each := int(round(rng.randf_range(float(cfg.run[0]), float(cfg.run[1])) * 0.5))
		for way in [1.0, -1.0]:
			var at := p
			for k in each:
				var sl := _crag_slope(at)
				if sl.y < float(cfg.min_steep) or PlotField.valley_parts(at.x, at.y).y > 0.02:
					break
				var o := Vector2(sl.x, sl.z)
				var zdir := Vector3(o.x, 0.0, o.y).rotated(Vector3.UP, rng.randf_range(-0.12, 0.12))
				var xdir := Vector3.UP.cross(zdir).normalized()
				var sx := size * rng.randf_range(0.85, 1.25)
				var sz := size * rng.randf_range(0.8, 1.3)
				var shape: String = ledges[rng.randi() % ledges.size()]
				if k > 0 or way > 0.0:
					if not many.has(shape):
						many[shape] = {"xf": [], "at": PackedVector2Array()}
					many[shape].xf.append(Transform3D(Basis(xdir * sx, Vector3.UP * thick * rng.randf_range(0.85, 1.15), zdir * sz),
						Vector3(at.x, y0 + rng.randf_range(-0.1, 0.1) * thick, at.y) - zdir * (float(cfg.embed) * sz)))
					many[shape].at.append(at)
					count += 1
				# on along the cliff, then back onto this height
				at += Vector2(xdir.x, xdir.z) * (way * 3.0 * sx * float(cfg.lap))
				for it in 3:
					var g := _crag_slope(at)
					var dy := PlotField.height(at.x, at.y) - y0
					var grade := tan(acos(clampf(1.0 - g.y, 0.05, 1.0)))
					at += Vector2(g.x, g.z) * clampf(dy / maxf(grade, 0.3), -2.0, 2.0)
	crag_mat = ShaderMaterial.new()
	crag_mat.shader = load("res://shaders/rock.gdshader")
	crag_mat.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	crag_mat.set_shader_parameter("rock_tex", load("res://textures/rock_pebble.png"))
	for key in ["rock_tile", "rock_tile_far", "rock_hue", "rock_contrast"]:
		crag_mat.set_shader_parameter(key, float(rock_cfg[key]))
	for key in ["far_from", "far_to", "wet_height", "wet_dark"]:
		if field_mat != null and field_mat.get_shader_parameter(key) != null:
			crag_mat.set_shader_parameter(key, field_mat.get_shader_parameter(key))
	crag_holder = Node3D.new()
	crag_holder.name = "Crags"
	add_child(crag_holder)
	for shape in many:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Kit.mesh("crag", shape)
		mm.instance_count = many[shape].xf.size()
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = crag_mat
		crag_holder.add_child(mmi)
		crag_xf.append([mm, many[shape].xf, many[shape].at])
	crag_holder.visible = crags_on
	_crags_rehide(cfg, cover)
	_rock_look()
	print("Cliff rocks: %d ledges in %d beds, %d ms" % [count, runs, Time.get_ticks_msec() - t0])


## The ground's outward direction on plan (x, z) and its steepness (y: 0 flat, 1 a wall).
func _crag_slope(p: Vector2) -> Vector3:
	var e := 1.0
	var n := Vector3(PlotField.height(p.x - e, p.y) - PlotField.height(p.x + e, p.y), 2.0 * e, PlotField.height(p.x, p.y - e) - PlotField.height(p.x, p.y + e)).normalized()
	var o := Vector2(n.x, n.z)
	if o.length() < 1e-4:
		return Vector3(1.0, 0.0, 0.0)
	o = o.normalized()
	return Vector3(o.x, 1.0 - n.y, o.y)


## Hide crags that stand where the town is built (after every re-plan).
func _crags_rehide(cfg: Dictionary, cover: GroundCover, pace = null) -> void:
	_crag_args = [cfg, cover]
	for cl in cliffs:                                          # C2
		if not await cl.follow(field_mat, pace):              # V3: broken off: the town has changed again
			return
	if crag_holder != null:
		crag_holder.visible = crags_on and not (Cliffs.on() and not cliffs.is_empty())
	var chart_on := field != null and not field.uncharted().is_empty()
	for b in crag_xf:
		var mm: MultiMesh = b[0]
		for i in b[1].size():
			var built: bool = (cover != null and cover.wear_at(b[2][i]) > float(cfg.hide_wear)) or (chart_on and not field.charted_at(b[2][i]))   # X3: no rocks on a chart
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)) if built else b[1][i])


## Fallen rocks along the foot of the cliffs (v1.31). Numbers: plots.json -> valley.boulders.
func _valley_boulders() -> void:
	var B: Dictionary = PlotField.V.boulders
	var rng := RandomNumberGenerator.new()
	rng.seed = 3131
	var mb := MeshBuilder.new()
	var x := -138.0
	while x < 138.0:
		x += float(B.every) * rng.randf_range(0.6, 1.4)
		var z: float = float(PlotField.V.shore_z) - 12.0
		while z < float(PlotField.V.shore_z) + 30.0 and PlotField.height(x, z) > 0.5:
			z += 0.5
		if PlotField.valley_parts(x, z - 14.0).x < float(B.above_height):
			continue                                         # the beach and low shore stay clear
		for i in rng.randi_range(1, 3):
			var r := lerpf(float(B.size_from), float(B.size_to), pow(rng.randf(), 2.0))
			var at := Vector2(x + rng.randf_range(-1.5, 1.5), z + rng.randf_range(0.2, 4.0))
			var y := maxf(PlotField.height(at.x, at.y), -0.6)
			var g := rng.randf_range(0.30, 0.46)
			mb.rock("boulder", Vector3(at.x, y + r * 0.2, at.y), Vector3(r, r * rng.randf_range(0.5, 0.8), r * rng.randf_range(0.7, 1.1)),
				Color(g * 1.08, g, g * 0.9), rng, 0.0, Basis(Vector3.UP, rng.randf() * TAU))
	var bm := StandardMaterial3D.new()
	bm.vertex_color_use_as_albedo = true
	bm.roughness = 0.95
	boulder_mat = bm
	_rock_look()
	var mi := MeshInstance3D.new()
	mi.mesh = mb.commit({"boulder": bm})
	mi.name = "Boulders"
	add_child(mi)


## A house built entirely from kit pieces (scripts/kit_house.gd), placed in the scene.
func _kit_house(spec: Dictionary, wall_shader: Shader) -> Node3D:
	if not spec.has("wear"):
		# how worn the plaster is follows wealth (kit.json -> rules.house.wear)
		var band: Array = Kit.rules.house.wear[spec.get("wealth", "middle")]
		var wr := RandomNumberGenerator.new()
		wr.seed = int(spec.get("seed", 1)) * 31 + 7
		spec["wear"] = lerpf(float(band[0]), float(band[1]), wr.randf())
	var wm := _house_wall_mat(wall_shader, spec)
	if spec.has("ground_tint"):
		wm.set_shader_parameter("ground_tint", spec.ground_tint)
		wm.set_shader_parameter("ground_h", House.GF - 0.1)
	var km := _kit_mats(spec, wm)
	var root := KitHouse.build(spec, mats, wm, km)
	root.position = spec.pos
	root.rotation_degrees.y = spec.get("rot", 0.0)
	add_child(root)
	return root


func _mat(col_from_vertex := true, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = col_from_vertex
	m.vertex_color_is_srgb = true
	m.roughness = rough
	m.metallic = metal
	return m


func _materials() -> void:
	var stone := _mat(true, 0.92)
	mats["stone"] = stone
	mats["wood"] = _mat(true, 0.85)
	mats["paint"] = _mat(true, 0.75)
	mats["iron"] = _mat(true, 0.5, 0.4)
	var glass := _mat(true, 0.1, 0.3)
	glass.metallic_specular = 0.8
	mats["glass"] = glass
	var water := _mat(true, 0.06, 0.1)
	water.emission_enabled = true
	water.emission = Color(0.04, 0.10, 0.11)
	mats["water"] = water
	var cloth := _mat(true, 0.9)
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	mats["cloth"] = cloth
	var lamp := _mat(true, 0.4)
	lamp.emission_enabled = true
	lamp.emission = Color(1.0, 0.75, 0.4)
	lamp.emission_energy_multiplier = 1.5
	mats["lamp"] = lamp
	var roof := ShaderMaterial.new()
	roof.shader = load("res://shaders/roof.gdshader")
	mats["roof"] = roof
	Origins.ready()                                      # M2: the slate roof of a town that has slate
	Origins.force_slate = "--allslate" in OS.get_cmdline_user_args()
	# M6: the scripted checks other than the fresh-start game were written for automatic upgrades
	var ua := OS.get_cmdline_user_args()
	if not ua.is_empty() and not ("--freshstart" in ua) and not ("--byhand" in ua) and FaultReport.asked() == "":
		Upgrades.auto = true
	if ("--playtest" in ua and not ("--chart" in ua)) or "--nochart" in ua:   # X3: the scripted test game sails anywhere without exploring
		Chart.on = false
	if not _opened:                                      # v1.141: only when the game first opens; a reload or a load keeps the chart
		Chart.reset(str(Island.sea.get("home", "capraia")))
	var SR: Dictionary = Origins.cfg.get("looks", {}).get("slate_roof", {})
	if not SR.is_empty():
		var sroof := ShaderMaterial.new()
		sroof.shader = roof.shader
		for k in ["a", "b", "c"]:
			sroof.set_shader_parameter("tile_" + k, Color(SR[k][0], SR[k][1], SR[k][2]))
		sroof.set_shader_parameter("tile_w", float(SR.wide))
		sroof.set_shader_parameter("tile_l", float(SR.long))
		sroof.set_shader_parameter("flat_tiles", 1.0)
		mats["roof_slate"] = sroof
	# paving: [tint, calm colour, contrast]
	for pair in [["cobble", Color(0.98, 0.95, 0.92), Color(0.45, 0.42, 0.38), 0.55],
			["cobble_warm", Color(1.22, 1.10, 0.94), Color(0.64, 0.57, 0.47), 0.75]]:
		var c := ShaderMaterial.new()
		c.shader = load("res://shaders/ground.gdshader")
		c.set_shader_parameter("col_tex", load("res://textures/cobble.jpg"))
		c.set_shader_parameter("nrm_tex", load("res://textures/cobble_n.jpg"))
		c.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
		c.set_shader_parameter("tint", pair[1])
		c.set_shader_parameter("calm_col", pair[2])
		c.set_shader_parameter("contrast", pair[3])
		c.set_shader_parameter("hgt_tex", load("res://textures/cobble_h.jpg"))
		parallax_mats.append(c)
		mats[pair[0]] = c


func _environment() -> void:
	full_renderer = RenderingServer.get_current_rendering_method() == "forward_plus"
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky.gdshader")
	sky_mat.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	NightSky.ready(sky_mat, SUN_TILT)                    # N41
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.fog_enabled = true
	env.fog_light_color = Color(0.74, 0.83, 0.94)
	env.fog_sky_affect = 0.0
	env.glow_enabled = true
	env.adjustment_enabled = true
	# colour grade: one curve per channel, lifting blue in the shadows and red in the highlights
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.75, 1.0])
	g.colors = PackedColorArray([Color(0.0, 0.004, 0.022), Color(0.236, 0.250, 0.272), Color(0.772, 0.750, 0.722), Color(1.0, 0.990, 0.955)])
	grade_tex = GradientTexture1D.new()
	grade_tex.gradient = g
	grade_tex.width = 256
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	FirstPass.begin(we)                                  # HI1: the heavy materials are worked out once a picture, not twice
	HiddenThings.use(get_viewport(), true)               # HI1: what stands behind a house or a hill is left out (off until timed)

	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.94, 0.82)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 110.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_blur = 1.4
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	add_child(sun)
	sun.look_at_from_position(Vector3(15, 25, 20), Vector3.ZERO)

	# soft violet-blue fill from the far side, so shade has colour (no shadows)
	fill = DirectionalLight3D.new()
	fill.light_color = Color(0.62, 0.66, 0.95)
	fill.light_specular = 0.0
	add_child(fill)
	fill.look_at_from_position(Vector3(-18, 10, -12), Vector3.ZERO)
	# warm bounce off the paving
	bounce = DirectionalLight3D.new()
	bounce.light_color = Color(1.0, 0.82, 0.62)
	bounce.light_specular = 0.0
	add_child(bounce)
	bounce.look_at_from_position(Vector3(4, -12, 6), Vector3.ZERO)
	# moonlight: cool, dim, from the opposite side of the sky
	moon = DirectionalLight3D.new()
	moon.light_color = Color(0.55, 0.66, 1.0)
	moon.shadow_enabled = true
	moon.shadow_blur = 2.0
	moon.directional_shadow_max_distance = 110.0
	for l: DirectionalLight3D in [sun, fill, bounce, moon]:
		l.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY          # V2: the sky is told where the sun stands by _sky_paint
	add_child(moon)
	moon.look_at_from_position(Vector3(-14, 22, 16), Vector3.ZERO)
	if full_renderer:                                    # V5: the shadows of clouds, one sheet over the picture
		cloud_shadows = CloudShadows.new()
		add_child(cloud_shadows)
	Look.ready()                                         # the light by day reads its numbers there (data/look.json a1, s1)
	_apply_lighting()


var cloud_shadows: CloudShadows                          # V5 (26 Dec 2026): null without the PC renderer
## The rock of the islands other than the home one has a little light of its own, so that a cliff in shade is not a dark hole (V3; data/ground.json,
## rock.fill_other_islands): by day only. At night it glowed (seen in the pictures of U3, 25 Dec 2026).
var _fill_day := 1.0
func _rock_fill(day: float) -> void:
	_fill_day = day
	var v := float(rock_cfg.get("fill_other_islands", 0.0)) * day
	if field_mat != null:
		field_mat.set_shader_parameter("rock_fill_other", v)
	Cliffs.fill_other(v)


## V4 (25 Dec 2026): the shadows of sun and moon reach as far as he sees (scripts/sun_reach.gd, data/sun_shadows.json). Asked every frame; the
## lights are only told when the answer has changed.
var _sun_blur := 1.4                                       # how soft a shadow's edge is at this hour (_apply_time)
var _reach := {}
var _reach_told := []
func _shadow_reach() -> void:
	if sun == null or cam == null or not ("cur_dist" in cam):
		return
	var plan := SunReach.close_plan()
	if SunReach.on():
		plan = SunReach.plan(cam.cur_dist, asin(clampf(cam.global_transform.basis.z.y, -1.0, 1.0)), deg_to_rad(cam.fov), cam.cur_target.y, _reach)
	_reach = plan
	plan.no_props = Quality.no_props(cam.cur_dist)
	var tell := [plan.reach, plan.one, plan.rings, plan.soft, plan.no_thin, plan.sheets, plan.no_small, _sun_blur, plan.no_props]
	if tell == _reach_told:
		return
	_reach_told = tell
	SunReach.give(sun, plan, _sun_blur, 0.04 * plan.lift_sun)
	SunReach.give(moon, plan, 2.0, 0.1 * plan.lift_moon)
	(cam as Camera3D).set_cull_mask_value(5, not plan.no_props)   # GS1: SunReach.SMALL


## Everything that changes with the hour: sun position and colour, sky, shade, moon, lamps, windows.
func _apply_time() -> void:
	if base.is_empty() or sun == null:
		return
	var a := (time_h - 6.0) / 12.0 * PI
	var hgt := sin(a)
	var dir := Vector3(cos(a), sin(a) * cos(SUN_TILT), sin(a) * sin(SUN_TILT))
	var day: float = smoothstep(-0.08, 0.22, hgt)          # 0 at night, 1 in full daylight
	var low: float = (1.0 - smoothstep(0.0, 0.5, hgt)) * smoothstep(-0.25, 0.02, hgt)   # sunrise and sunset glow
	var night: float = 1.0 - smoothstep(-0.22, 0.02, hgt)
	var lamps: float = 1.0 - smoothstep(-0.02, 0.16, hgt)

	sun.visible = hgt > -0.03
	if sun.visible:
		sun.look_at_from_position(dir * 40.0, Vector3.ZERO)
	sun.light_color = Color(1.0, 0.64, 0.38).lerp(Color(1.0, 0.85, 0.66), smoothstep(0.0, 0.45, hgt)).lerp(Color(1.0, 0.94, 0.82), smoothstep(0.55, 0.95, hgt))
	sun.light_energy = base.sun * smoothstep(-0.03, 0.2, hgt)
	if cloud_shadows != null:
		cloud_shadows.hour(hgt)                          # V5: none at night
	moon.light_energy = 0.32 * night
	moon.visible = night > 0.01
	fill.light_energy = base.fill * day
	bounce.light_energy = base.bounce * day
	if terrace_mat != null and TerraceLook.on():          # D2: the flat face of a terrace has light of its own by day only: it glowed at night beside the walls
		terrace_mat.set_shader_parameter("fill", float(TerraceLook.cfg.wall.flat_fill) * day)
	var sh := LightSet.over(Look.shade_at(hgt), hgt)     # S1: darker shade by day (data/look.json s1), for a sun this high; LOOK1: the light sliders on top
	fill.light_color = Color(0.62, 0.66, 0.95) * (sh.get("fill_tint", Color.WHITE) as Color)
	sun.light_energy *= lerpf(1.0, sh.sun, day)
	sun.light_color *= Color.WHITE.lerp(sh.sun_colour, day)
	fill.light_energy *= lerpf(1.0, sh.fill, day)
	bounce.light_energy *= lerpf(1.0, sh.bounce, day)
	_sun_blur = lerpf(1.4, sh.blur, day)            # V4: _shadow_reach() gives it to the sun
	corner_full = lerpf(2.2, sh.strength, day)
	env.ssao_radius = lerpf(1.2, sh.reach, day)
	env.ssao_power = lerpf(1.5, sh.power, day)
	env.adjustment_saturation = lerpf(1.22, sh.colour, day)
	env.ssao_light_affect = float(sh.in_sun) * day
	_corner_shade()

	var wind := Wind.way()                                   # V5: the sky's clouds run the way the wind blows, like their shadows (before: to the north-west)
	var top: Color = Color(0.02, 0.035, 0.09).lerp(Color(0.22, 0.47, 0.88), day)
	var hor: Color = Color(0.05, 0.07, 0.14).lerp(Color(0.72, 0.84, 0.96), day).lerp(Color(1.0, 0.70, 0.50), low * 0.6)
	var warm: float = 1.0 - smoothstep(0.25, 0.75, hgt)       # how golden the light is
	sky_due = {
		"top_col": top.lerp(Color(0.30, 0.34, 0.62), low * 0.5),
		"hor_col": hor,
		"glow_col": Color(1.0, 0.86, 0.66).lerp(Color(1.0, 0.62, 0.34), low) * day,
		"cloud_lit": Color(0.10, 0.12, 0.18).lerp(Color(1.0, 0.98, 0.95).lerp(Color(1.0, 0.84, 0.68), warm * 0.8), day),
		"cloud_shade": Color(0.03, 0.04, 0.07).lerp(Color(0.66, 0.72, 0.84).lerp(Color(0.62, 0.52, 0.62), warm * 0.7), day),
		"hill_col": Color(0.02, 0.03, 0.05).lerp(Color(0.30, 0.42, 0.36), day),
		"ground_col": Color(0.03, 0.035, 0.06).lerp(Color(0.50, 0.50, 0.56), day),
		"night": night,                                      # (for _palette_sky; the shader has night_blue and stars)
		"cloud_offset": wind * (time_h * -0.0126)}
	NightSky.hour(sky_due, time_h, night)                        # N41: stars, and the clouds before them
	var disc: DirectionalLight3D = sun if sun.visible else fill     # V2: the light the sky's glow and disc stand at (what Godot gave the sky as its first light)
	var dc := disc.light_color.srgb_to_linear()
	sky_due["light_dir"] = disc.global_transform.basis.z.normalized()
	sky_due["light_col"] = Vector3(dc.r, dc.g, dc.b)
	env.fog_light_color = hor.lerp(Color(0.74, 0.83, 0.94), day * 0.7)
	env.fog_density = base.fog * lerpf(1.8, 1.0, day)
	env.fog_density *= lerpf(1.0, float(Look.cfg.a1.day_keep), day)   # A1: no haze by day, a trace kept far off
	env.fog_density = LightSet.haze(env.fog_density, hgt)                              # LOOK1
	env.ambient_light_color = Color(0.20, 0.26, 0.48).lerp(sh.shade_colour, day)      # v1.282: the colour of shade by day (less violet)
	env.ambient_light_energy = base.ambient * lerpf(0.42, 1.0, day)
	Cliffs.daylight(day, low)                            # D1
	if absf(day - _fill_day) > 0.001:
		_rock_fill(day)
	if field_mat:                         # G1: the darker ground eases back towards the old at dusk
		Look.ground(field_mat, day)
		if field != null:
			SandEdge.at_hour(field_mat.get_shader_parameter("g_packed"), field.mats)      # Y3: the sand between a lane's outer stones is that ground
		if bed_mat != null:
			Look.ground(bed_mat, day)
		if hill_grass:                                         # L1: the grass follows the ground
			Look.ground(hill_grass.mat, day)
	env.ambient_light_energy *= lerpf(1.0, sh.ambient, day)                            # S1
	env.glow_intensity = base.glow + 0.55 * lamps
	env.tonemap_exposure = lerpf(1.25, 1.0, day)

	var lamp_mat: StandardMaterial3D = mats["lamp"]
	lamp_mat.emission_energy_multiplier = lerpf(1.5, 7.0, lamps)
	var glass: StandardMaterial3D = mats["glass"]
	glass.emission_enabled = true
	glass.emission = Color(1.0, 0.70, 0.36)
	glass.emission_energy_multiplier = 1.0 * lamps
	WindowRooms.hour(time_h, lamps, day)                     # V11: which windows are lit
	for pg in PropKit.lamp_glow:
		pg.emission_energy_multiplier = lerpf(1.5, 7.0, lamps)
	if is_inside_tree():
		DoorLamps.light(get_tree(), lamps)                    # U3
	if time_label:
		var hh := int(time_h) % 24
		var mm := int((time_h - floor(time_h)) * 60.0)
		time_label.text = " %02d:%02d " % [hh, mm]
	if time_slider and not is_equal_approx(time_slider.value, time_h):
		time_slider.set_value_no_signal(time_h)
	_palette_sky()
	_sky_new = true
	_sky_paint()


## V2 (25 Dec 2026): each change of the sky's numbers makes Godot draw the sky's light picture (what the sky throws on the town and the sea) anew, over
## eight frames; as the hour moves four times a second it was at it most of the time. While no sky is in the picture and the sun is high, it now waits until the hour has moved a
## little further (data/less_painting.json sky). As soon as the camera looks up far enough to see the sky, it is brought up to date at once.
var sky_due := {}
var _sky_new := false                 # there are newer numbers than the sky has
var _sky_at := -100.0                 # the hour it was last given its numbers at
func _sky_paint() -> void:
	if not _sky_new:
		return
	var moved := absf(time_h - _sky_at)
	if moved > 0.0 and moved < LessPainting.sky_step(time_h) and not _sky_seen():       # (the same hour again: other colours were chosen)
		return
	_sky_new = false
	_sky_at = time_h
	for k in sky_due:
		sky_mat.set_shader_parameter(k, sky_due[k])


## Is there any sky in the picture?
func _sky_seen() -> bool:
	return cam == null or not cam.is_inside_tree() or LessPainting.sky_in(-cam.global_rotation.x, deg_to_rad(cam.fov))


## V2 (25 Dec 2026): the soft dark in corners fades out as the camera goes up, and is not worked out at all once it cannot be seen
## (scripts/less_painting.gd). corner_full: its strength at this hour, for a camera close by.
var corner_full := 2.2
func _corner_shade() -> void:
	if env == null:
		return
	env.ssao_intensity = corner_full
	if cam == null or not full_renderer:
		return
	var at: Vector3 = cam.global_position
	var above := minf(at.y - cam.cur_target.y, at.y - cam.ground_h(at.x, at.z))    # over a hill it is nearer than over the spot looked at
	var share := LessPainting.corner_share(cam.cur_dist, LessPainting.nearest(above, -cam.cur_pitch, deg_to_rad(cam.fov)))
	env.ssao_intensity = corner_full * share
	env.ssao_enabled = share > 0.0 and Quality.corners()


func _rebuild() -> void:
	if field and SaveGame.pending.is_empty():     # issue 12: a rebuild keeps the families' levels
		SaveGame.keep_for_reload(field)
	keep_time = time_h
	keep_view = {"target": cam.target, "yaw": rad_to_deg(cam.yaw), "pitch": rad_to_deg(cam.pitch), "dist": cam.dist, "fov": cam.fov}
	get_tree().reload_current_scene()


func _set_time(h: float) -> void:
	time_h = fposmod(h, 24.0)
	_apply_time()


func _process(delta: float) -> void:
	Sea.beat(delta)                                      # the one clock of water, plants, smoke, clouds' shadows and lamps: still in a pause
	RoofTiles.pump(-1.0 if _roof_now else -2.0)          # R1: a few near roofs a frame
	if field != null:
		field.night_pump()                                # T8: the night's work, one town a frame (switch off by default)
	if shore_rect_now.z > 0.0 and field and Engine.get_process_frames() % 20 == 0:
		var wt := SeaWash.build(get_tree(), field.services, shore_rect_now, func(p: Vector2) -> Vector2: return Island.to_map(p, 1))
		if wt:
			valley_water.set_shader_parameter("wash_tex", wt)
			ShoreWaves.walls(field.services, func(p: Vector2) -> Vector2: return Island.to_map(p, 1), wcfg.get("live", {}))   # V14: the calm behind them
	if SeaRocks.redraw_due and sea_rocks_node != null:      # K1: some rocks were cleared for something built
		_sea_rocks_draw()
		_shore_switch()                                  # SEA2: their part under the water goes too
	if field != null:                                        # plan Q1: the freeze log times every frame
		FreezeLog.frame(Records.today, str(Growth.speed), VERSION, delta)
	_shadow_reach()                                      # V4
	_corner_shade()
	_sky_paint()
	NightSky.tick(time_h, delta)                         # N41: the stars turn
	_far_islands()
	_floor_light()
	if valley_sea:
		ShoreWaves.tick(valley_sea, wcfg.get("live", {}))   # V14
	_map_fade()                                              # v1.404
	if sea_map_panel != null and field != null and field.old_panel != null:   # X5: never under the Test tools panel
		var shift := (field.old_panel.size.x + 8.0) if field.old_panel.visible else 0.0
		if absf(sea_map_shift - shift) > 0.5:
			sea_map_panel.offset_left += sea_map_shift - shift
			sea_map_panel.offset_right += sea_map_shift - shift
			sea_map_shift = shift
	if sea_map_panel != null and field != null and field.picker != null:   # O12: the small map steps aside while a card lies over it (as the goal card does): the card's buttons under it took no click
		sea_map_panel.visible = not (field.picker.visible and field.picker.get_global_rect().intersects(sea_map_panel.get_global_rect()))
	if Chart.version != _chart_v and not other_islands.is_empty():   # X3: an island was charted (or the switch moved)
		_chart_v = Chart.version
		_chart_look()
	if time_playing:
		_set_time(time_h + delta * 24.0 / DAY_SECONDS)
	elif sun_follows and field:               # F2: in the game the sun follows the day clock
		var h: float = Coin.hour(field.day_phase())
		if absf(h - time_h) > 0.015:
			_set_time(h)


## GS1: something was chosen in the Menu's Graphics (Quality calls everybody in the group "graphics").
func graphics_changed(what: Array) -> void:
	Quality.apply(get_viewport(), env, sun, moon, valley_water, what)
	if "clouds" in what:
		_apply_time()
	if "small" in what:
		_reach_told = []                                      # (_shadow_reach: the loose things the camera leaves out)
	if "plants" in what and hill_grass:                       # L1: less grass on the lighter settings
		hill_grass.take_colours()
		hill_grass.clear()
		_hill_switched()


## The light as it is before the hour of the day has its say (_apply_time).
func _apply_lighting() -> void:
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.66, 0.64, 0.80)
	env.ambient_light_sky_contribution = 0.25
	env.ambient_light_energy = 0.62
	env.fog_density = 0.0012
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 5.0
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 2.2
	env.fog_aerial_perspective = 0.0
	env.glow_intensity = 0.35
	env.glow_bloom = 0.04
	env.adjustment_saturation = 1.22
	env.adjustment_contrast = 1.04
	sun.light_energy = 1.7
	fill.light_energy = 0.22
	bounce.light_energy = 0.14
	add_to_group(&"graphics")
	Quality.apply(get_viewport(), env, sun, moon)            # GS1: the Menu's graphics settings (the sea's: _shore_switch)
	env.adjustment_color_correction = grade_tex
	base = {"sun": sun.light_energy, "fill": fill.light_energy, "bounce": bounce.light_energy,
		"ambient": env.ambient_light_energy, "glow": env.glow_intensity, "fog": env.fog_density}
	base.fog *= 0.4
	_apply_time()


## Four buttons in Test tools are made (_ui) before their settings are read. In a game just started they said "off" while the thing was on.
func _say_switches() -> void:
	for b in [[rcarry_btn, "Real carrying", RealCarry.on], [newtime_btn, "New time", NewTime.on],
			[sea1_btn, "Clear sea at Cala", sea1_look], [sea2_btn, "Sea floor at Cala", sea2_floor]]:
		if b[0] != null:
			(b[0] as Button).text = " %s: %s " % [b[1], "on" if b[2] else "off"]


func _ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var label := Label.new()
	var keys := "WASD: move · Q/E: turn · Middle-drag: turn and tilt · Right-drag: move · Wheel: zoom to the pointer"
	label.text = VERSION + "\n" + "Build a village: draw a lane, approve plots, place a fountain. The panel on the right says what to do next. · " + keys + " · Buttons: views"
	label.position = Vector2(14, 10)
	label.add_theme_color_override("font_color", Color(1, 1, 1))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.name = "Hint"
	layer.add_child(label)
	# on-screen buttons so the views and zoom also work on a tablet
	var row := HFlowContainer.new()
	row.position = Vector2(14, 64)
	row.custom_minimum_size = Vector2(620, 0)
	layer.add_child(row)
	# the game's own screen (U1): these are test switches, beside the goal card
	label.visible = false
	row.position = Vector2(346, 56)
	for i in views.size():
		var b := Button.new()
		b.text = " %d " % (i + 1)
		b.tooltip_text = views[i].name
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func(): cam.set_view(views[i]))
		row.add_child(b)
	for z in [["  +  ", 0.8], ["  −  ", 1.25]]:
		var b2 := Button.new()
		b2.text = z[0]
		b2.focus_mode = Control.FOCUS_NONE
		b2.pressed.connect(func():
			cam.dist *= z[1]
			cam._apply())
		row.add_child(b2)
	var trow := HBoxContainer.new()
	trow.anchor_top = 1.0
	trow.anchor_bottom = 1.0
	trow.offset_left = 14
	trow.offset_top = -52
	trow.offset_bottom = -14
	# above the game's tool bar
	trow.offset_top = -232
	trow.offset_bottom = -194
	layer.add_child(trow)
	var play := Button.new()
	play.text = " Play day "
	play.tooltip_text = "Run through 24 hours in about a minute and a half"
	play.focus_mode = Control.FOCUS_NONE
	play.pressed.connect(func():
		time_playing = not time_playing
		play.text = " Pause " if time_playing else " Play day ")
	trow.add_child(play)
	time_label = Label.new()
	time_label.name = "TimeLabel"                            # overnight 6: it goes on the Test tools' Time tab
	time_label.add_theme_color_override("font_color", Color(1, 1, 1))
	time_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	trow.add_child(time_label)
	time_slider = HSlider.new()
	time_slider.min_value = 0.0
	time_slider.max_value = 24.0
	time_slider.step = 0.05
	time_slider.custom_minimum_size = Vector2(360, 24)
	time_slider.focus_mode = Control.FOCUS_NONE
	time_slider.value_changed.connect(func(v): _set_time(v))
	trow.add_child(time_slider)
	for preset in [["Dawn", 6.3], ["Morning", DEFAULT_TIME], ["Noon", 12.0], ["Afternoon", START_TIME], ["Golden hour", 17.0], ["Dusk", 18.2], ["Night", 22.0]]:
		var tb := Button.new()
		tb.text = " %s " % preset[0]
		tb.focus_mode = Control.FOCUS_NONE
		tb.pressed.connect(func(): _set_time(preset[1]))
		trow.add_child(tb)
	# F2: the sun follows the game's clock unless this is off
	var follow := CheckBox.new()
	follow.text = "Sun follows the game clock"
	follow.tooltip_text = "On: the sun moves with the game's day. Off: it stays where these buttons put it."
	follow.focus_mode = Control.FOCUS_NONE
	follow.button_pressed = sun_follows
	follow.add_theme_color_override("font_color", Color(1, 1, 1))
	follow.toggled.connect(func(on: bool): sun_follows = on)
	trow.add_child(follow)
	_apply_time()
	var pb := Button.new()
	pb.text = " Parallax: %s " % PARALLAX_NAMES[parallax_mode]
	pb.tooltip_text = "Depth trick on paving and rubble stone: off, simple (offset limiting) or deep (occlusion)"
	pb.focus_mode = Control.FOCUS_NONE
	pb.pressed.connect(func():
		_set_parallax((parallax_mode + 1) % 3)
		pb.text = " Parallax: %s " % PARALLAX_NAMES[parallax_mode])
	row.add_child(pb)
	var rcarry := Button.new()                                # Real carrying run
	rcarry_btn = rcarry
	rcarry.text = " Real carrying: on " if RealCarry.on else " Real carrying: off "
	rcarry.name = "RealCarrySwitch"
	rcarry.tooltip_text = "Real carrying run: one walking speed (1.4 m a second) for what is seen and what is counted, a 12 minute day (9 of daylight, 3 of night), seasons in the top bar. Off = the old short day, and nobody carries: goods are simply where they are wanted"
	rcarry.focus_mode = Control.FOCUS_NONE
	rcarry.pressed.connect(func():
		RealCarry.turn(not RealCarry.on)
		rcarry.text = " Real carrying: on " if RealCarry.on else " Real carrying: off "
		if field != null:
			field._live_sig = ""
			if field.movers != null:
				field.movers.dirty = true
			field.refresh(false))
	row.add_child(rcarry)
	var nlo := Button.new()                                   # RC1
	nlo.text = " Night: looks only " if RealCarry.night_looks_only else " Night: real "
	nlo.tooltip_text = "RC1: looks only = work goes on round the clock and only the light changes. Real = no new trip starts after dusk"
	nlo.focus_mode = Control.FOCUS_NONE
	nlo.pressed.connect(func():
		RealCarry.night_looks_only = not RealCarry.night_looks_only
		RealCarry.apply()
		LiveFish.look_again()
		if field != null and field.movers != null:
			field.movers.dirty = true
		nlo.text = " Night: looks only " if RealCarry.night_looks_only else " Night: real ")
	row.add_child(nlo)
	var pmb := Button.new()                                   # P1
	pmb.text = " Cala piazza model: on " if bool(PlotField.piazza_model({"kind": "well", "at": Vector2.ZERO}).is_empty() == false or PlotField.piazza_models.get("on", false)) else " Cala piazza model: off "
	pmb.name = "PiazzaModelSwitch"
	pmb.tooltip_text = "P1: Cala del Ceppo's piazza as one 3D model (a half circle with a straight sea wall, 2.3 m up) instead of the levelled pad. Takes effect when a game is loaded or started (--piazzamodel)"
	pmb.focus_mode = Control.FOCUS_NONE
	pmb.pressed.connect(func():
		PlotField.piazza_models.on = not bool(PlotField.piazza_models.get("on", false))
		pmb.text = " Cala piazza model: on " if bool(PlotField.piazza_models.on) else " Cala piazza model: off ")
	row.add_child(pmb)
	var otb := Button.new()                                   # OS3
	otb.text = " Osteria: try another look "
	otb.name = "OsteriaTryAgain"
	otb.tooltip_text = "OS3: the game picks again for the osteria house you clicked last (its card). The new look is kept with the game"
	otb.focus_mode = Control.FOCUS_NONE
	otb.pressed.connect(func():
		if field == null:
			return
		for sv in field.services:
			if str(sv.get("house", "")) == field._card_for and field._card_for != "":
				sv["look_try"] = int(sv.get("look_try", 0)) + 1
				field._save_services()
				field.services_changed()
				if field.game_ui:
					field.game_ui.toast("A new look for this osteria.")
				return
		if field.game_ui:
			field.game_ui.toast("Click an osteria house first."))
	row.add_child(otb)
	bushes_btn = Button.new()                                 # B1
	bushes_btn.text = " Hill bushes: on " if Look.b1_on else " Hill bushes: off "
	bushes_btn.tooltip_text = "B1: low Mediterranean bushes in loose patches on the hillsides (no more trees). Turn off if the game runs slowly"
	bushes_btn.focus_mode = Control.FOCUS_NONE
	bushes_btn.pressed.connect(func():
		Look.b1_on = not Look.b1_on
		bushes_btn.text = " Hill bushes: on " if Look.b1_on else " Hill bushes: off "
		var gc := get_node_or_null("GroundCover")
		if gc:
			gc._cands = {}
			gc.rebuild())
	row.add_child(bushes_btn)
	shade_btn = Button.new()                                  # S1
	shade_btn.text = " Shade: %s " % str(Look.shade_step().name)
	shade_btn.tooltip_text = "S1: how dark the shade is by day. \"Deeper, less blue\" is the one in use (D8, 25 Dec 2026); \"softer (v1.282)\" is the one before it. Evenings, nights and lamps stay the same in all of them"
	shade_btn.focus_mode = Control.FOCUS_NONE
	shade_btn.pressed.connect(func():
		Look.shade = (Look.shade + 1) % maxi(1, (Look.cfg.s1.steps as Array).size())
		shade_btn.text = " Shade: %s " % str(Look.shade_step().name)
		_apply_time())
	row.add_child(shade_btn)
	sea3_btn = Button.new()                                   # sea round one
	sea3_btn.text = " Sea: new foam and open sea: on " if sea3_look else " Sea: new foam and open sea: off "
	sea3_btn.tooltip_text = "22 Dec: foam round rocks, pier legs and walls, foam that wears away with age, bending waves, a softer blue. Off = the sea of v1.306"
	sea3_btn.focus_mode = Control.FOCUS_NONE
	sea3_btn.pressed.connect(func():
		sea3_look = not sea3_look
		Sea.bend_on = sea3_look
		sea3_btn.text = " Sea: new foam and open sea: on " if sea3_look else " Sea: new foam and open sea: off "
		_shore_switch())
	row.add_child(sea3_btn)
	StoneRun.buttons(row, _stone_switched)                   # the stone and quay run (data/stone_run.json)
	sea1_btn = Button.new()                                   # SEA1
	sea1_btn.text = " Clear sea at Cala: on " if sea1_look else " Clear sea at Cala: off "
	sea1_btn.tooltip_text = "SEA1: clear green-blue water and the net of light at Cala del Ceppo. The gentler sea floor there is read at start (start with --nosea1 for the old floor)"
	sea1_btn.focus_mode = Control.FOCUS_NONE
	sea1_btn.pressed.connect(func():
		sea1_look = not sea1_look
		sea1_btn.text = " Clear sea at Cala: on " if sea1_look else " Clear sea at Cala: off "
		_shore_switch())
	row.add_child(sea1_btn)
	sea_rocks_btn = Button.new()                              # K1
	sea_rocks_btn.text = " Sea rocks: on " if SeaRocks.on else " Sea rocks: off "
	sea_rocks_btn.tooltip_text = "K1 and F3: rocks standing in the sea from Cala del Ceppo to the north point (in place of the small boulders there). Boats steer round the big ones; a pier or wall built through them clears only those in the way"
	sea_rocks_btn.focus_mode = Control.FOCUS_NONE
	sea_rocks_btn.pressed.connect(func():
		SeaRocks.on = not SeaRocks.on
		SeaRocks._built = false
		sea_rocks_btn.text = " Sea rocks: on " if SeaRocks.on else " Sea rocks: off "
		_sea_rocks_draw()
		if field != null:
			field._pier_sig = "-"
			field._sync_pier_blocks())
	row.add_child(sea_rocks_btn)
	sea2_btn = Button.new()                                   # SEA2
	sea2_btn.text = " Sea floor at Cala: on " if sea2_floor else " Sea floor at Cala: off "
	sea2_btn.tooltip_text = "SEA2: boulders, stones and weed on the sea floor at Cala del Ceppo, seen through the water"
	sea2_btn.focus_mode = Control.FOCUS_NONE
	sea2_btn.pressed.connect(func():
		sea2_floor = not sea2_floor
		sea2_btn.text = " Sea floor at Cala: on " if sea2_floor else " Sea floor at Cala: off "
		_shore_switch())
	row.add_child(sea2_btn)
	newtime_btn = Button.new()                                # T section: the one switch for the new time
	newtime_btn.text = " New time: on " if NewTime.on else " New time: off "
	newtime_btn.tooltip_text = "T1 to T7: a sunrise is a week, food comes in crates, people walk at a believable speed. Off = time as before"
	newtime_btn.focus_mode = Control.FOCUS_NONE
	newtime_btn.pressed.connect(func():
		NewTime.on = not NewTime.on
		newtime_btn.text = " New time: on " if NewTime.on else " New time: off ")
	row.add_child(newtime_btn)
	HousePlants.ready()
	var plb := Button.new()
	plb.text = " Plants: on " if HousePlants.on else " Plants: off "
	plb.tooltip_text = "Plants on the houses (v1.45): flowered window boxes, pots on sills, balconies, doorsteps and walls. Off = the plain window boxes of before. Amounts: data/plants.json"
	plb.focus_mode = Control.FOCUS_NONE
	plb.pressed.connect(func():
		HousePlants.on = not HousePlants.on
		HousePlants.show_all(get_tree())
		plb.text = " Plants: on " if HousePlants.on else " Plants: off ")
	row.add_child(plb)
	if crag_holder != null:
		var cgb := Button.new()
		cgb.text = " Cliff rocks: on " if crags_on else " Cliff rocks: off "
		cgb.tooltip_text = "Rock pieces set into the cliffs to break their smooth shape (v1.50)."
		cgb.focus_mode = Control.FOCUS_NONE
		cgb.pressed.connect(func():
			crags_on = not crags_on
			crag_holder.visible = crags_on and not (Cliffs.on() and not cliffs.is_empty())      # D1: never on top of the new rock
			cgb.text = " Cliff rocks: on " if crags_on else " Cliff rocks: off ")
		row.add_child(cgb)
	if terrace_walls != null and bool(terrace_walls.vcfg.on):
		var vnb := Button.new()
		vnb.text = " Vines: on " if TerraceWalls.vines_on else " Vines: off "
		vnb.tooltip_text = "Rows of low vines on the worked terraces (v1.49). Off = the painted green patches as before."
		vnb.focus_mode = Control.FOCUS_NONE
		vnb.pressed.connect(func():
			TerraceWalls.vines_on = not TerraceWalls.vines_on
			_vine_look()
			vnb.text = " Vines: on " if TerraceWalls.vines_on else " Vines: off ")
		row.add_child(vnb)
	layer.name = "UI"


## Issue 4: half the length (along the boat's z) and half the beam (x) of a boat, from its drawn
## meshes; the hull, not the yard or the bowsprit: the middle 80% of the length is taken. Falls back to
## a gozzo's 2.6 x 0.9 m.
func _hull_half(boat: Node3D) -> Vector2:
	if boat.has_meta("hull_half"):                             # T1: measured on the planking alone (big_boats.gd)
		return boat.get_meta("hull_half")
	var box := AABB()
	var any := false
	var todo: Array = [boat]
	var inv := boat.global_transform.affine_inverse() if boat.is_inside_tree() else Transform3D.IDENTITY
	while not todo.is_empty():
		var nd: Node = todo.pop_back()
		if nd.has_meta("not_hull"):                            # H1: oars and crew
			continue
		todo.append_array(nd.get_children())
		if nd is MeshInstance3D and (nd as MeshInstance3D).mesh and (nd as MeshInstance3D).visible:
			var mi := nd as MeshInstance3D
			var tf: Transform3D = (inv * mi.global_transform) if boat.is_inside_tree() else mi.transform
			var b: AABB = tf * mi.get_aabb()
			if b.position.y > 1.5:                             # masts, yards and sails are not hull
				continue
			box = b if not any else box.merge(b)
			any = true
	if not any or box.size.z < 1.0:
		return Vector2(2.6, 0.9)
	return Vector2(clampf(box.size.z * 0.4, 1.5, 14.0), clampf(box.size.x * 0.45, 0.6, 5.0))


static var _sw_done := {}                 # --switchtest: buttons already pressed (kept through a scene rebuild)
static var _sw_count := 0
static var _sw_last := ""
static var _sw_rebuilt := []
static var _save_test_before := ""


static var _level_before := ""


static var _fixed_before := []
static var fixed_only := ""          # --fixedonly=a: do just that step and stay open (for pictures)


## The active colour palette (v1.37, scripts/palette.gd, data/palettes.json):
## roof tiles, paving and sea here; sky and haze in _palette_sky, which runs with the clock.
func _palette_env() -> void:
	var p := Palette.cur()
	if p.has("roof"):
		var rm: ShaderMaterial = mats["roof"]
		rm.set_shader_parameter("tile_a", Palette.col(p.roof[0]))
		rm.set_shader_parameter("tile_b", Palette.col(p.roof[1]))
		rm.set_shader_parameter("tile_c", Palette.col(p.roof[2]))
		RoofTiles.material(1)
		RoofTiles.material(2)
		RoofTiles.set_colours([Palette.col(p.roof[0]), Palette.col(p.roof[1]), Palette.col(p.roof[2])])
	if p.has("cobble"):
		var cm: ShaderMaterial = mats["cobble"]
		cm.set_shader_parameter("tint", _stone_tone(Palette.col(p.cobble[0])))
		cm.set_shader_parameter("calm_col", _stone_tone(Palette.col(p.cobble[1])))
	if p.has("sea") and valley_water:
		valley_water.set_shader_parameter("shallow", Palette.col(p.sea[0]))
		valley_water.set_shader_parameter("deep", Palette.col(p.sea[1]))
	_apply_time()


## S1: the grey paving turned toward the walls' warm stone at the same lightness: a grey floor goes blue in the shade.
func _stone_tone(c: Color) -> Color:
	if not StoneRun.on("stone"):
		return c
	StoneWall.ready()
	var T: Array = StoneWall.cfg.fit.paving_warm
	return Color(c.r * float(T[0]), c.g * float(T[1]), c.b * float(T[2]))


func _palette_sky() -> void:
	var p := Palette.cur()
	if p.has("sky") and not sky_due.is_empty():
		var day := 1.0 - float(sky_due.night)
		sky_due.top_col = (sky_due.top_col as Color).lerp(Palette.col(p.sky[0]), day)
		sky_due.hor_col = (sky_due.hor_col as Color).lerp(Palette.col(p.sky[1]), day * 0.8)
	if p.has("haze"):
		env.fog_density *= float(p.haze)


static var _pe_before := ""


## Plan W1 (v1.207): the water line in a real town. --waterlineshots=<prefix>.
static var _wl_before := ""


## Plan Q1 (v1.216): what is in the game, for the freeze log's lines.
func _freeze_counts() -> Dictionary:
	if not is_instance_valid(field):
		return {}
	var boats := 0
	if field.boats_node != null:
		boats = field.boats_node.get_child_count()
	return {"towns": Towns.ids().size() if Towns.on else 1, "families": Play.families(), "houses": Play.homes.size(), "building sites": field.sites.size(),
		"lanes": field.plots.paths.size(), "fishing boats": boats, "routes": Routes.list.size(), "voyages": Voyages.list.size(),
		"scene nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), "draw calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"memory MB": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1), "movers": "on" if field.movers != null and field.movers.visible else "off"}


static var _qa_now = null              # A4: the running check script (--qa). Not kept on Engine, which goes after the scripts: the game then crashed while it closed

func _exit_tree() -> void:
	FreezeLog.flush()
	RoofTiles.queue = []                                      # A4: roofs still waiting were for houses of this scene. (They are nameless functions, which must not be kept until the game closes: claude/engine-facts.md)


## Plan W2 (v1.208): a cistern on hill ground beyond the wells, by input events. --cisternshots=<prefix>.
static var _ct_before := ""
