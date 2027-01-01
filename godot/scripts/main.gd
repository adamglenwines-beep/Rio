extends "res://scripts/main_land.gd"
## The scene of the game: the island (or the valley, the test ground), its sea, light and sky, and the test
## switches (_ui). The game itself is `field` (scripts/plot_field.gd).

const VERSION := "MOCK-UP cottages · v1.609 · Bigger ships for bigger towns"
static var keep_view := {}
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
var env: Environment
var fill: DirectionalLight3D
var bounce: DirectionalLight3D
var full_renderer := false
var grade_tex: GradientTexture1D
const START_TIME := 15.4         # the scene opens mid-afternoon: sun about 30 degrees up, from the west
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
var sea_map_shift := 0.0                    # X3: island name -> its button on the small map
var shot_views := PackedStringArray()
var bushes_btn: Button
var shade_btn: Button
var sea1_btn: Button
var sea3_btn: Button
var sea_rocks_btn: Button
var sea2_btn: Button
var newtime_btn: Button
var rcarry_btn: Button
var _roof_now := false              # R1: build every near roof at once (picture runs)


func _ready() -> void:
	var painting: LoadingScreen = null
	if LoadingScreen.wanted(_opened):                         # LOAD1: an old painting while the game opens or a saved town is loaded (never in a scripted game)
		painting = LoadingScreen.open(get_tree())
		process_mode = Node.PROCESS_MODE_DISABLED              # (nothing of the town is there yet: it must not be asked for anything)
		await painting.drawn()
		if not is_inside_tree():
			return
		process_mode = Node.PROCESS_MODE_INHERIT
	if OS.has_feature("template"):
		get_window().title = "Borgo"                          # EXE1: the project keeps its old name (Borgo Godot Test), because the folder of the saves is called after it
	var p1_args := Array(OS.get_cmdline_user_args()).filter(func(a): return a != "--play" and not a.begins_with("--report=") and not Lands.mine(a))   # (FR1: a report opens as he plays)
	if OS.get_cmdline_user_args().has("--nolivefish"):
		LiveFish.off = true
	var his_way := FreshStart.his_way(p1_args)                # C1 (v1.354): --freshstart plays the way Adam does: nothing is switched, so plots are drawn and none come by themselves, as in a game he opens
	var draw_test := p1_args.any(func(a): return str(a).get_slice("=", 0) == "--drawtest")   # C1: that starts the stories (tests/qa/stories.gd), which play that way too
	Hints.by_itself = (p1_args.is_empty() or p1_args.has("--hints")) and not p1_args.has("--nohints")   # HELP1: a note on the screen would take a click that a scripted game means for the ground
	if not _opened:
		Hints.reset()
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
	NeighbourTown.start(self)                                # NEIGH1: the neighbour town on its rock across the water
	_shore_bake()

	_set_parallax(parallax_mode if full_renderer else 1)
	cam = Camera3D.new()
	cam.set_script(load("res://scripts/orbit_camera.gd"))
	cam.presets = views
	add_child(cam)
	cam.set_view(views[0])
	if field:
		field.cam = cam
		cam.over_panel = func(e: InputEvent) -> bool: return field.game_ui != null and field.game_ui.visible and field.game_ui.takes_wheel(e)      # FIT1
		cam.hand_turns = field.hand_turns                       # R turns what is in hand, or else tilts the camera
		cam.ground = UnknownSea.ground                          # (FOG1: over an island nobody has seen, the sea: the camera does not rise over a hidden hill)
		field.feast.sea = valley_sea                            # FEAST1: how high the water is under a light that drifts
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
		var pv: Array = (NeighbourTown.cfg.view if NeighbourTown.on() else Island.cfg.start_view) if PlotField.land == "island" else Play.cfg.start_view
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
	sea1_look = Island.sea_shelf() and not Lands.other()                       # SEA1: the look follows the floor at start
	if not Engine.has_meta("sea2_set"):
		Engine.set_meta("sea2_set", true)
		var w2 = JSON.parse_string(FileAccess.get_file_as_string("res://data/water.json"))
		sea2_floor = bool(w2.get("sea2", {}).get("on", false)) if w2 is Dictionary else false
		if "--nosea2" in OS.get_cmdline_user_args():
			sea2_floor = false
		if Lands.other():                                    # CT1: that floor is painted for Cala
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
	SeaChartView.start(self, field)                            # CHART1: the old sea chart far out (before the two below, which hear the keys first)
	ShadeMap.start(self)                                       # LIGHT2: the map of light (off as delivered)
	if field != null and field.game_ui != null:
		preload("res://scripts/news_buttons.gd").start(field.game_ui)   # AHOY1: good news at the edge of the screen
	LightSliders.start(self, field)                            # LOOK1: before the fault report, which hears the keys first
	WindowView.start(self, field)                              # WINDOW1: one window for each town
	PhotoView.start(self, field)                               # PHOTO1: the camera button (after the ones above: it hears the keys before them)
	FaultReport.start(self, field)                             # FR1: the last child of all
	if painting != null:
		painting.stands(field)                                 # LOAD1: from here on it goes as soon as the town stands
	if FaultReport.open_from_start(self, field):
		return
	if opening and Lands.to_open() != "" and FaultReport.asked() == "":   # CT1: a town of another land was asked for, and the game opened again for it
		field.load_game(Lands.to_open())
		return
	if opening and field != null and field.game_ui != null and StartScreen.wanted():
		var start := StartScreen.open(field.game_ui, true)                      # START1: a player opens the game: which land, Calm, Normal or Hard
		if painting != null:
			painting.behind(start)                               # LOAD1: the New game screen stands before the painting
	if not OS.get_cmdline_user_args().is_empty() and ResourceLoader.exists("res://tests/play/flags.gd"):   # (EXE1: the program of its own comes without the tests)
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
		Brush.paint(wm, int(spec.get("seed", 1)), float(spec.get("wear", 0.35)))      # BRUSH1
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
	else:
		Brush.paint(wm, int(spec.get("seed", 1)), float(spec.get("wear", 0.35)))      # BRUSH1: the hand that painted it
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


var _alike := {}                         # what a material is made from -> the material (_kit_mats)


## Materials for the kit's named slots (the .glb's own colours are only previews). Each piece
## carries a grey shade in its vertex colours, which every slot material multiplies in.
## Slots that are the same on every house are made once and shared.
func _kit_mats(spec: Dictionary, wall: ShaderMaterial) -> Dictionary:
	# FPS2: what is painted exactly alike on two houses is one material: the engine then draws the shutters, trims and flowers of both in one go
	var solid := func(c: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
		var key := ["solid", c, rough, metal]
		if _alike.has(key):
			return _alike[key]
		var m := _mat(true, rough, metal)
		m.vertex_color_is_srgb = false
		m.albedo_color = c
		_alike[key] = m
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
		mats["kit_cloth"] = (solid.call(Color(0.93, 0.91, 0.87), 0.9) as Material).duplicate()      # (its own: seen from both sides)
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
		var worn := float(spec.get("paint_wear", paint.get("wear", 0.2)))
		var pale := float(spec.get("paint_fade", paint.get("fade", 0.1)))
		var key := ["wood", c, worn, pale]
		if _alike.has(key):
			return _alike[key]
		var m := ShaderMaterial.new()
		_alike[key] = m
		m.shader = load("res://shaders/painted_wood.gdshader")
		m.set_shader_parameter("paint", c)
		m.set_shader_parameter("wear", worn)
		m.set_shader_parameter("fade", pale)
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
		if not (a == "--play" or Lands.mine(a) or a.begins_with("--quality") or a.begins_with("--graphics") or a.begins_with("--playtimes") or a.begins_with("--report=") or a.begins_with("--redrawcheck") or a == "--nomovers" or a.begins_with("--floor=") or a.begins_with("--wallstyle=")):   # (PL6: the piazza look's switches change the drawing only, so a timing run may carry them)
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
	var ua := PackedStringArray(Array(OS.get_cmdline_user_args()).filter(func(a): return not Lands.mine(a)))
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
		Rain.see(self, false)                                # RAIN1
		sea_fog = SeaFog.start(self, valley_water)           # FOG1: the cover over the unknown sea, another such sheet
	Look.ready()                                         # the light by day reads its numbers there (data/look.json a1, s1)
	_apply_lighting()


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
	plan.wider = float(Quality.numbers("soft").get("wider", 1.0))
	var tell := [plan.reach, plan.one, plan.rings, plan.soft, plan.wider, plan.no_thin, plan.sheets, plan.no_small, _sun_blur, plan.no_props]
	if tell == _reach_told:
		return
	_reach_told = tell
	SunReach.give(sun, plan, _sun_blur, 0.04 * plan.lift_sun)
	SunReach.give(moon, plan, 2.0, 0.1 * plan.lift_moon)
	(cam as Camera3D).set_cull_mask_value(5, not plan.no_props)   # GS1: SunReach.SMALL


## Everything that changes with the hour: sun position and colour, sky, shade, moon, lamps, windows.
## time_h: the clock's hour. light_h: the hour whose light there is then (WINTER1, scripts/day_length.gd): all below goes by it.
var light_h := 12.0
var _evening := 0.0                                        # how much later the sun sets on the day this was last worked out for


func _apply_time() -> void:
	_evening = DayLength.evening()
	light_h = fposmod(DayLength.light(time_h), 24.0)
	if base.is_empty() or sun == null:
		return
	var a := (light_h - 6.0) / 12.0 * PI
	var hgt := sin(a)
	var dir := Vector3(cos(a), sin(a) * cos(SUN_TILT), sin(a) * sin(SUN_TILT))
	var day: float = smoothstep(-0.08, 0.22, hgt)          # 0 at night, 1 in full daylight
	var low: float = (1.0 - smoothstep(0.0, 0.5, hgt)) * smoothstep(-0.25, 0.02, hgt)   # sunrise and sunset glow
	var night: float = 1.0 - smoothstep(-0.22, 0.02, hgt)
	var lamps: float = 1.0 - smoothstep(-0.02, 0.16, hgt)

	sun.visible = hgt > -0.03
	if sun.visible:
		sun.look_at_from_position(LightSet.sun_way(dir, light_h) * 40.0, Vector3.ZERO)      # LOOK4: higher or lower, only where it stands; all below goes by the clock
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
	var sh := LightSet.over(Look.shade_at(hgt), light_h)     # S1: darker shade by day (data/look.json s1), for a sun this high; LOOK1: the light sliders on top
	sea_due = LightSet.sea(light_h)                          # LIGHT3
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
	env.adjustment_contrast = 1.04 * float(sh.get("contrast", 1.0))                     # LOOK4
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
		"cloud_offset": wind * (light_h * -0.0126)}
	if sea_fog != null:
		sea_fog.hour(low, night, sky_due)                     # FOG1
	NightSky.hour(sky_due, light_h, night)                        # N41: stars, and the clouds before them
	var disc: DirectionalLight3D = sun if sun.visible else fill     # V2: the light the sky's glow and disc stand at (what Godot gave the sky as its first light)
	var dc := disc.light_color.srgb_to_linear()
	sky_due["light_dir"] = disc.global_transform.basis.z.normalized()
	sky_due["light_col"] = Vector3(dc.r, dc.g, dc.b)
	env.fog_light_color = hor.lerp(Color(0.74, 0.83, 0.94), day * 0.7)
	env.fog_density = base.fog * lerpf(1.8, 1.0, day)
	env.fog_density *= lerpf(1.0, float(Look.cfg.a1.day_keep), day)   # A1: no haze by day, a trace kept far off
	env.fog_density = LightSet.haze(env.fog_density, light_h)                              # LOOK1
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
	env.tonemap_exposure = lerpf(1.25, 1.0, day) * float(sh.get("bright", 1.0))         # LOOK4

	var lamp_mat: StandardMaterial3D = mats["lamp"]
	lamp_mat.emission_energy_multiplier = lerpf(1.5, 7.0, lamps)
	var glass: StandardMaterial3D = mats["glass"]
	glass.emission_enabled = true
	glass.emission = Color(1.0, 0.70, 0.36)
	glass.emission_energy_multiplier = 1.0 * lamps
	WindowRooms.hour(DayLength.window(time_h), lamps, day)                     # V11: which windows are lit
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
	if rain != null:
		rain.dull(day)                                    # RAIN1: greyer while it rains
	_sky_new = true
	_sky_paint()


var brush_btn: Button                 # BRUSH1: the switch in Test tools
var rain: Rain                        # RAIN1: there only while it is switched on
var _sky_new := false                 # there are newer numbers than the sky has
var _sky_at := -100.0                 # the hour it was last given its numbers at


func _sky_paint() -> void:
	if not _sky_new:
		return
	var moved := absf(light_h - _sky_at)
	if moved > 0.0 and moved < LessPainting.sky_step(light_h) and not _sky_seen():       # (the same hour again: other colours were chosen)
		return
	_sky_new = false
	_sky_at = light_h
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
	share *= ShadeMap.corners_left()                         # LIGHT2: none where the map of light takes their place (1 while it is off)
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
			ShoreWaves.walls(field.services, func(p: Vector2) -> Vector2: return Island.to_map(p, 1))   # V14: the calm behind them
	if SeaRocks.redraw_due and sea_rocks_node != null:      # K1: some rocks were cleared for something built
		_sea_rocks_draw()
		_shore_switch()                                  # SEA2: their part under the water goes too
	if field != null:                                        # plan Q1: the freeze log times every frame
		FreezeLog.frame(Records.today, str(Growth.speed), VERSION, delta)
	_shadow_reach()                                      # V4
	_corner_shade()
	_sky_paint()
	NightSky.tick(light_h, delta)                         # N41: the stars turn
	_far_islands()
	_floor_light()
	if valley_sea:
		Sea.storm = RoughSea.storm(field.day_phase()) if field != null and field.land == "island" else 0.0   # ROUGH1
		ShoreWaves.tick(valley_sea, wcfg.get("live", {}))   # V14
	_map_fade()                                              # v1.404
	if sea_map_panel != null and field != null and field.old_panel != null:   # X5: never under the Test tools panel
		var shift := (field.old_panel.size.x + 8.0) if field.old_panel.visible else 0.0
		if absf(sea_map_shift - shift) > 0.5:
			sea_map_panel.offset_left += sea_map_shift - shift
			sea_map_panel.offset_right += sea_map_shift - shift
			sea_map_shift = shift
	var seen_now := Chart.version * 8 + (sea_fog.sighted() if sea_fog != null else 0)      # FOG1: or one was sighted
	if seen_now != _chart_v and not other_islands.is_empty():   # X3: an island was charted (or the switch moved)
		_chart_v = seen_now
		_chart_look()
	if time_playing:
		_set_time(time_h + delta * 24.0 / DAY_SECONDS)
	elif sun_follows and field:               # F2: in the game the sun follows the day clock
		var h: float = Coin.hour(field.day_phase())
		if absf(h - time_h) > 0.015:
			_set_time(h)
	if DayLength.evening() != _evening:                  # WINTER1: another season (a town was loaded, or the button was pressed)
		_apply_time()


## GS1: something was chosen in the Menu's Graphics (Quality calls everybody in the group "graphics").
func graphics_changed(what: Array) -> void:
	Quality.apply(get_viewport(), env, sun, moon, valley_water, what)
	if "clouds" in what:
		_apply_time()
	if "brush" in what and brush_btn != null:                 # BRUSH1 (the marks themselves: quality.gd)
		brush_btn.text = " Brush marks: on " if Brush.on else " Brush marks: off "
	if "rain" in what:                                        # RAIN1
		Rain.see(self)
	if "small" in what:
		_reach_told = []                                      # (_shadow_reach: the loose things the camera leaves out)
	if "neighbour" in what:                                   # NEIGH1: the town across the water comes or goes
		NeighbourTown.switched(self)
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
	label.text = VERSION + "\n" + "Build a village: draw a lane, " + PlotDraw.how() + ", place a fountain. The panel on the right says what to do next. · " + keys + " · Buttons: views"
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
		b.pressed.connect(func(): cam.to_preset(i))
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
		tb.pressed.connect(func(): _set_time(DayLength.clock(preset[1])))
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
	var tun := Button.new()                                   # TUNA1
	TunaRun.ready()
	tun.name = "TunaRunSwitch"
	tun.text = " %s " % str(TunaRun.C().words.button[TunaRun.mode])
	tun.tooltip_text = str(TunaRun.C().words.button_tip)
	tun.focus_mode = Control.FOCUS_NONE
	tun.pressed.connect(func():
		TunaRun.next_mode()
		tun.text = " %s " % str(TunaRun.C().words.button[TunaRun.mode])
		if field != null:
			field._live_sig = ""
			field.refresh(false))
	row.add_child(tun)
	var rgh := Button.new()                                   # ROUGH1
	RoughSea.ready()
	rgh.name = "RoughSeaTomorrow"
	rgh.text = " Rough sea tomorrow "
	rgh.tooltip_text = str(RoughSea.cfg.words.button_tip)
	rgh.focus_mode = Control.FOCUS_NONE
	rgh.pressed.connect(func():
		RoughSea.tomorrow()
		if field != null and field.game_ui:
			field.game_ui.toast(str(RoughSea.cfg.words.button_done)))
	row.add_child(rgh)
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
	Brush.ready()                                             # BRUSH1
	var brb := Button.new()
	brb.text = " Brush marks: on " if Brush.on else " Brush marks: off "
	brb.name = "BrushSwitch"
	brb.tooltip_text = "BRUSH1: the strokes of the lime brush on painted walls. Off = the smooth walls of before. How deep, how broad, which way: data/brush.json"
	brb.focus_mode = Control.FOCUS_NONE
	brb.pressed.connect(func():
		Quality.set_one("brush", "off" if Brush.on else "now"))      # the same switch as the row in Menu, Graphics
	brush_btn = brb
	row.add_child(brb)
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
		"picture": Quality.level(), "lanes": field.plots.paths.size(), "fishing boats": boats, "routes": Routes.list.size(), "voyages": Voyages.list.size(),
		"scene nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), "draw calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"memory MB": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1), "movers": "on" if field.movers != null and field.movers.visible else "off"}


static var _qa_now = null              # A4: the running check script (--qa). Not kept on Engine, which goes after the scripts: the game then crashed while it closed


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		FreezeLog.away = what == NOTIFICATION_APPLICATION_FOCUS_OUT      # SMOOTH1: with another window in front the pictures say nothing about how the game feels


func _exit_tree() -> void:
	FreezeLog.sum(VERSION)                                    # SMOOTH1
	FreezeLog.flush()
	# Nothing may still stand in line for another processor when the game closes, or Godot 4.8 waits for ever (29 Dec 2026: v1.552 hung when it was closed soon after a town had opened; the reason: claude/engine-facts.md).
	# The line is first come, first served: once this last, empty job has had its turn, all the others have had theirs, files read ahead included.
	WorkerThreadPool.wait_for_task_completion(WorkerThreadPool.add_task(func() -> void: pass, false, "the last in the line"))
	RoofTiles.queue = []                                      # A4: roofs still waiting were for houses of this scene. (They are nameless functions, which must not be kept until the game closes: claude/engine-facts.md)
	Lands.gone()                                              # (v1.603: another land was chosen: open it, when nothing of this game is at work any more)


## Plan W2 (v1.208): a cistern on hill ground beyond the wells, by input events. --cisternshots=<prefix>.
static var _ct_before := ""


## MOCK-UP: F9 switches the cottages between the new kit houses and the old models.
func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F9 and field:
		var K = load("res://scripts/cottage_kit.gd")
		K.on = not K.on
		field.refresh(false)
		if field.game_ui:
			field.game_ui.toast("Cottages: %s (F9)" % ("NEW" if K.on else "old"))
