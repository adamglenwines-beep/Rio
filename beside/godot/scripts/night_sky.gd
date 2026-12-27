class_name NightSky
extends RefCounted
## N41 (28 Dec 2026): the night sky: its blue, the stars, the Milky Way and how they turn. Numbers in data/night_sky.json; drawn by shaders/sky.gdshader.

static var cfg := {}
static var _base := Quaternion.IDENTITY        # turns a direction of the game into the stars' own frame, at midnight
static var _pole := Vector3.UP                 # what the stars turn about: the same line as the sun
static var _turned := INF                      # how far they are turned now (radians); INF = not set yet


## Once, when the sky is made. tilt: how far the sun's arc leans to the south.
static func ready(mat: ShaderMaterial, tilt: float) -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/night_sky.json"))
	_turned = INF
	_pole = Vector3(0.0, sin(tilt), -cos(tilt))
	var M: Dictionary = cfg.milky_way
	var way := deg_to_rad(float(M.heart_way))
	var high := deg_to_rad(float(M.heart_high))
	var heart := Vector3(sin(way) * cos(high), sin(high), cos(way) * cos(high))        # south is +z, east +x
	var left := Vector3.UP.cross(heart).normalized()                                   # to the left of someone who looks at it
	var lean := deg_to_rad(float(M.lean))
	var along := left * cos(lean) + heart.cross(left) * sin(lean)
	_base = Basis(heart, along, heart.cross(along)).get_rotation_quaternion().inverse()
	mat.set_shader_parameter("milky_way", load("res://textures/milky_way.png"))
	mat.set_shader_parameter("star_light", float(cfg.stars.light))
	mat.set_shader_parameter("twinkle", float(cfg.stars.twinkle))
	mat.set_shader_parameter("band_light", float(M.light))
	mat.set_shader_parameter("night_top", _colour(cfg.sky.top))
	mat.set_shader_parameter("night_low", _colour(cfg.sky.low))


static func _colour(a: Array) -> Color:
	return Color(float(a[0]), float(a[1]), float(a[2]))


## What the night changes in the sky's numbers of this hour (main.gd sky_due). night: 0 by day, 1 at night.
static func hour(due: Dictionary, time_h: float, night: float) -> void:
	var C: Dictionary = cfg.clouds
	var dark := 6.0 - absf(_from_midnight(time_h))            # hours since sunset, or until sunrise
	due["night_blue"] = smoothstep(float(cfg.sky.comes[0]), float(cfg.sky.comes[1]), dark)
	due["stars"] = smoothstep(float(cfg.stars.come_out[0]), float(cfg.stars.come_out[1]), dark)
	due["cloud_cover"] = lerpf(0.5, float(C.cover), night)
	due["cloud_thick"] = lerpf(0.88, float(C.thick), night)
	due["cloud_lit"] = (due.cloud_lit as Color).lerp(_colour(C.lit), night)
	due["cloud_shade"] = (due.cloud_shade as Color).lerp(_colour(C.shade), night)


static func _from_midnight(time_h: float) -> float:
	return fposmod(time_h + 12.0, 24.0) - 12.0


## How far the stars are turned at this hour, in radians: 0 at midnight; it jumps back at noon, when nobody sees them.
static func turned(time_h: float) -> float:
	return deg_to_rad(float(cfg.turn.degrees)) * _from_midnight(time_h) / 12.0


## Turns a direction of the game into the stars' own frame (x to the bright heart of the Milky Way), when they are turned this far.
static func into_stars(turn: float) -> Quaternion:
	return _base * Quaternion(_pole, turn)                    # (the stars go from east to west; a direction of ours the other way)


## Every frame: the clock moves a few times a second, the stars run after it softly. A global number: the sky's own would have its light on the town worked out anew.
static func tick(time_h: float, delta: float) -> void:
	var to := turned(time_h)
	if is_equal_approx(to, _turned):
		return
	_turned = to if absf(to - _turned) > 0.1 or _turned == INF else lerpf(_turned, to, 1.0 - exp(-delta / maxf(float(cfg.turn.ease), 0.01)))
	var q := into_stars(_turned)
	RenderingServer.global_shader_parameter_set(&"star_turn", Vector4(q.x, q.y, q.z, q.w))
