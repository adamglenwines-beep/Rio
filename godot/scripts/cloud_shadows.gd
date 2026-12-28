class_name CloudShadows
extends MeshInstance3D
## V5 (26 Dec 2026): large soft shadows of clouds that drift over land, houses, trees and sea with the one wind (wind.gd). One sheet over the finished
## picture (shaders/cloud_shadow.gdshader), only while the sun is up. Drawing only: no rule knows of them. Numbers: data/look.json v5.
## Switch: StoneRun "clouds" (Test tools "Cloud shadows"), start word --noclouds. The picture: tools/clouds/make_cloud_shadow.py.

var mat: ShaderMaterial
var _light := 0.0                       # how much of them is there at this hour, 0 to 1
var _ready_frames := 3                  # painted, unseen, in the first pictures of the game: the graphics card makes its program then, not at the first sunrise


static func cfg() -> Dictionary:
	Look.ready()
	return Look.cfg.v5


## How much of the shadows is there with the sun this high (the sine of its height: 0 at 6 and 18 o'clock, 1 at noon): none at night.
static func light(sun_up: float) -> float:
	return smoothstep(float(cfg().sun.from), float(cfg().sun.to), sun_up)


## How far a copy of the cloud picture has drifted at a time (seconds), in metres. which: "a" or "b".
static func drift(which: String, clock: float) -> Vector2:
	return Wind.way() * float(cfg()[which].speed) * clock


## From metres on the map to the cloud picture, for one of its two copies.
static func turn(which: String) -> Transform2D:
	var C: Dictionary = cfg()[which]
	return Transform2D(deg_to_rad(float(C.turn)), Vector2.ZERO).scaled(Vector2.ONE / float(C.metres))


## Where the shadow begins and where it is full (greys of the two pictures together): it goes up and down a little, so there are clearer and cloudier spells.
static func edge(clock: float) -> Vector2:
	var E: Dictionary = cfg().cover
	var at := float(E.begin) + float(E.spell) * sin(clock * TAU / float(E.spell_seconds))
	return Vector2(at, at + float(E.soft))


## How much of the light goes in full shadow. much: light() of the hour.
static func dark(much: float) -> float:
	return float(cfg().dark) * much


func _init() -> void:
	name = "CloudShadows"
	var q := QuadMesh.new()
	q.size = Vector2(2.0, 2.0)                                   # the whole picture (the shader puts it there)
	mesh = q
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/cloud_shadow.gdshader")
	# after everything solid (0) and the sails, ropes and nets of the big boats (1), before the lines, marks and numbers of the game (2 to 10): first of
	# the ones at 2. (The bag of the tartana's net is at 2 as well and stays a touch brighter.)
	mat.render_priority = 2
	sorting_offset = -100000.0
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	custom_aabb = AABB(Vector3.ONE * -50000.0, Vector3.ONE * 100000.0)      # always in the picture
	mat.set_shader_parameter("clouds", load("res://textures/cloud_shadow.png"))
	again()


## The numbers that do not change with time.
func again() -> void:
	for w in ["a", "b"]:
		mat.set_shader_parameter("turn_" + w, turn(w))
	var D: Array = cfg().deep
	mat.set_shader_parameter("deep", Vector3(float(D[0]), float(D[1]), float(D[2])))
	mat.set_shader_parameter("share_b", float(cfg().b.share))
	mat.set_shader_parameter("far", Vector2(float(cfg().far.from), float(cfg().far.to)))


## The hour has changed (main.gd _apply_time). sun_up: as for light().
func hour(sun_up: float) -> void:
	_light = light(sun_up)
	mat.set_shader_parameter("dark", dark(_light))
	_show()


func _show() -> void:
	var wanted: bool = StoneRun.on("clouds") and Quality.on("clouds")      # GS1: or switched off in the Menu
	visible = _ready_frames > 0 or (_light > 0.0 and wanted)
	if not wanted:
		mat.set_shader_parameter("dark", 0.0)


func _process(_delta: float) -> void:
	if _ready_frames > 0:
		_ready_frames -= 1
		if _ready_frames == 0:
			_show()
	if not visible:
		return
	var now := Sea.now()                                        # the sea's own clock: the clouds keep the waves' time, not the day's, and stand still with them in a pause
	for w in ["a", "b"]:
		var s := turn(w) * drift(w, now)
		mat.set_shader_parameter("shift_" + w, Vector2(fposmod(s.x, 1.0), fposmod(s.y, 1.0)))
	mat.set_shader_parameter("edge", edge(now))
