class_name Rain
extends MultiMeshInstance3D
## RAIN1 (31 Dec 2026): rain, for the looks only: no rule of the game knows of it. Numbers: data/rain.json. The node is there only while the switch is on
## (Menu, Graphics, "Rain"; or Test tools "Rain now", start word --rain): with Off nothing is drawn or worked out.
## Which days are wet hangs on the game's own number (Chart.beasts, kept in the save) and the day, so it is the same after loading.

static var cfg := {}

var main: Node
var mat: ShaderMaterial
var wet := 0.0                         # how hard it rains, 0 to 1
static var ground := 0.0               # RAIN2: how wet roofs, paving and stone are, 0 to 1: the shaders' rain_wet
var _told := 0.0                       # what the sky was last painted for


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/rain.json"))


# ---------------------------------------------------------------- when

static func on() -> bool:
	return Quality.on("rain") or StoneRun.on("rain_now")


## The season of a day of the island; "other" where days have no seasons.
static func season(day: int) -> String:
	if not RealCarry.on:
		return "other"
	RealCarry.ready()
	var Z: Dictionary = RealCarry.cfg.seasons
	return str(Z.names[(maxi(0, day - 1) / maxi(1, int(Z.per_season))) % (Z.names as Array).size()])


## The rain of one day: x = when it begins, y = when it is over, in hours after dawn, when a day begins; (0, 0) = a dry day.
static func spell(game: int, day: int, of_season: String) -> Vector2:
	ready()
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([game, day, "rain"])
	if dice.randf() >= float(cfg.chance.get(of_season, cfg.chance.other)):
		return Vector2.ZERO
	var long := dice.randf_range(float(cfg.hours[0]), float(cfg.hours[1]))
	var from := dice.randf_range(0.0, 24.0 - long)
	return Vector2(from, from + long)


## How hard it rains at an hour of the clock, 0 to 1.
static func at(game: int, day: int, hour: float, of_season: String, dawn := 6.0) -> float:
	var s := spell(game, day, of_season)
	var h := fposmod(hour - dawn, 24.0)
	var slow := float(cfg.slow)
	return smoothstep(0.0, slow, h - s.x) * smoothstep(0.0, slow, s.y - h) if s.y > 0.0 else 0.0


## RAIN2: how wet the ground is at an hour of the clock, 0 to 1: soon wet in the rain, slowly dry after it. Yesterday's rain may still be drying.
static func soaked(game: int, day: int, hour: float, dawn := 6.0) -> float:
	var h := fposmod(hour - dawn, 24.0)
	var most := 0.0
	for back in (2 if day > 1 else 1):
		var s := spell(game, day - back, season(day - back))
		var t := h + 24.0 * back
		if s.y > 0.0:
			most = maxf(most, smoothstep(0.0, float(cfg.wet.soak), t - s.x) * (1.0 - smoothstep(0.0, float(cfg.wet.dry), t - s.y)))
	return most


static func _wet_ground(k: float) -> void:
	if k == ground or (absf(k - ground) < 0.004 and k > 0.0 and k < 1.0):
		return
	ground = k
	RenderingServer.global_shader_parameter_set(&"rain_wet", k)


# ---------------------------------------------------------------- the picture

## The switch was turned, or the game begins. tell: paint the light anew.
static func see(m: Node, tell := true) -> void:
	if on() == (m.rain != null):
		return
	if m.rain != null:
		m.rain.queue_free()
		m.rain = null
		_wet_ground(0.0)
	else:
		m.rain = Rain.new()
		m.rain.main = m
		m.add_child(m.rain)
	if tell:
		m._sky_at = -100.0
		m._apply_time()


func _init() -> void:
	ready()
	name = "Rain"
	RenderingServer.global_shader_parameter_set(&"rain_wet_look", Vector2(float(cfg.wet.darker), float(cfg.wet.richer)))
	var D: Dictionary = cfg.drops
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = q
	multimesh.instance_count = int(D.count)
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	for i in int(D.count):                                      # each streak's place in the box, 0 to 1 (the shader puts it there)
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(dice.randf(), dice.randf(), dice.randf())))
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/rain.gdshader")
	mat.render_priority = 3                                     # after the clouds' shadows
	material_override = mat
	mat.set_shader_parameter("box", _v(D.box))
	mat.set_shader_parameter("ahead", float(D.ahead))
	mat.set_shader_parameter("size", Vector2(float(D.wide), float(D.long)))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	custom_aabb = AABB(Vector3.ONE * -50000.0, Vector3.ONE * 100000.0)      # always in the picture
	visible = false


static func _v(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


func _exit_tree() -> void:
	_wet_ground(0.0)


func _now() -> float:
	if StoneRun.on("rain_now"):
		return 1.0
	if not Quality.on("rain") or main.field == null:
		return 0.0
	if Chart.beasts == 0:                                       # a new game whose sea chart was not drawn yet: its own number, given as there
		var dice := RandomNumberGenerator.new()                  # (of its own: the game's dice fall as without rain)
		dice.randomize()
		Chart.beasts = dice.randi_range(1, 1 << 30)
	return at(Chart.beasts, Records.today, main.time_h, season(Records.today), Coin.hour(0.0))


func _process(_delta: float) -> void:
	wet = _now()
	if StoneRun.on("rain_now"):
		_wet_ground(1.0)
	else:
		_wet_ground(soaked(Chart.beasts, Records.today, main.time_h, Coin.hour(0.0)) if Quality.on("rain") and main.field != null else 0.0)
	if absf(wet - _told) > 0.08 or (wet != _told and (wet == 0.0 or wet == 1.0)):       # the sky in small steps: each makes its light on the town anew
		_told = wet
		main._sky_at = -100.0
		main._apply_time()
	var D: Dictionary = cfg.drops
	var much: float = wet * (1.0 - smoothstep(float(D.far[0]), float(D.far[1]), main.cam.cur_dist))
	visible = much > 0.01
	if not visible:
		return
	var w := Wind.way() * float(D.slant)
	var way := Vector3(w.x, -1.0, w.y)
	var gone := way * float(D.speed) * Sea.now()                # the sea's clock: it stands still in a pause
	mat.set_shader_parameter("way", way.normalized())
	mat.set_shader_parameter("gone", gone.posmodv(_v(D.box)))
	mat.set_shader_parameter("strong", much * float(D.strong) * lerpf(0.35, 1.0, 1.0 - float(main.sky_due.get("night", 0.0))))


## The hour has given sun and sky their numbers (main.gd _apply_time): duller and greyer while it rains. day: 0 at night, 1 by day.
func dull(day: float) -> void:
	if wet <= 0.0:
		return
	var L: Dictionary = cfg.light
	var sky: Dictionary = main.sky_due
	var sun := lerpf(1.0, float(L.sun), wet)
	main.sun.light_energy *= sun
	main.moon.light_energy *= sun
	main.env.ambient_light_energy *= lerpf(1.0, float(L.shade), wet)
	main.env.adjustment_saturation *= lerpf(1.0, float(L.colour), wet)
	if main.cloud_shadows != null:                              # no patches of sun under a closed sky
		main.cloud_shadows.mat.set_shader_parameter("dark", CloudShadows.dark(main.cloud_shadows._light) * (1.0 - wet))
	var grey := float(L.grey) * wet
	var light := lerpf(0.07, 1.0, day)
	for k in ["top_col", "hor_col", "cloud_lit", "cloud_shade"]:
		var g := _v(L.cloud_grey if k == "cloud_shade" else L.sky_grey) * light
		sky[k] = (sky[k] as Color).lerp(Color(g.x, g.y, g.z), grey)
	sky.glow_col = (sky.glow_col as Color) * (1.0 - grey)
	sky.light_col = (sky.light_col as Vector3) * (1.0 - wet)
	for k in ["stars", "night_blue"]:
		if sky.has(k):
			sky[k] = float(sky[k]) * (1.0 - grey)
	main.env.fog_light_color = main.env.fog_light_color.lerp(sky.hor_col, grey)
