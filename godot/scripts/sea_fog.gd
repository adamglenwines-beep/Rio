class_name SeaFog
extends MeshInstance3D
## FOG1 (30 Dec 2026): the cover over the sea that nobody has seen yet, as in other games of building and discovery (rules and the map of what has been seen:
## unknown_sea.gd; numbers: data/unknown_sea.json; the shader: sea_fog.gdshader). One plain sheet over the finished picture, like the clouds' shadows; an
## island under it is not drawn at all (main_land.gd _chart_look), nor is the sea where the cover hides it wholly. Every boat of his opens it on its way.
## When all is known nothing is drawn. Switch: StoneRun "fog" (Test tools), start word --nofog.

const OPEN := 1e6

var main                                   # the game's scene
var mat: ShaderMaterial
var sea: ShaderMaterial                    # the water: told the same
var _now: ImageTexture                     # the map of what has been seen, for the graphics card
var _was: ImageTexture                     # as it was before the island that opens just now
var _from := Vector3(0.0, 0.0, OPEN)       # where it opens from, and how far it has by now
var _pace := 0.0
var _till := 0.0
var _version := -1
var _look := 0.0
var _then := 0.0
var _safe := 0.0                           # a circle round the home island that never has the cover


func _init() -> void:
	name = "SeaFog"
	var q := QuadMesh.new()
	q.size = Vector2(2.0, 2.0)
	mesh = q
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/sea_fog.gdshader")
	mat.render_priority = 2                                    # after the clouds' shadows, before every mark and number (cloud_shadows.gd)
	sorting_offset = -90000.0
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	custom_aabb = AABB(Vector3.ONE * -50000.0, Vector3.ONE * 100000.0)
	process_priority = 90                                      # after the camera and the boats have moved
	visible = false


static func start(main_, water: ShaderMaterial) -> SeaFog:
	if PlotField.land != "island" or Island.isles.size() <= 1:
		return null
	var f := SeaFog.new()
	f.main = main_
	f.sea = water
	main_.add_child(f)
	f.numbers()
	return f


## Which islands a boat has seen the coast of and nobody has reached yet, as one number (main.gd draws the islands anew when it changes).
func sighted() -> int:
	return UnknownSea.glimpsed.size() if UnknownSea.on() else 0


func _tell(k: String, v: Variant) -> void:
	mat.set_shader_parameter(k, v)
	if sea != null:
		sea.set_shader_parameter(k, v)


## All that does not change while the game runs.
func numbers() -> void:
	UnknownSea.ready()
	var C: Dictionary = UnknownSea.cfg
	var R: Array = C.map.rect
	_now = ImageTexture.create_from_image(UnknownSea.picture())
	_was = ImageTexture.create_from_image(UnknownSea.picture())
	_tell("fog_now", _now)
	_tell("fog_was", _was)
	_tell("fog_rect", Vector4(R[0], R[1], 1.0 / float(R[2]), 1.0 / float(R[3])))
	_tell("fog_open", _from)
	var L: Dictionary = C.look
	mat.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	mat.set_shader_parameter("grain", float(L.grain))
	mat.set_shader_parameter("far", float(L.far))
	mat.set_shader_parameter("haze", float(L.haze))
	mat.set_shader_parameter("size", Vector4(L.grain_metres[0], L.grain_metres[1], L.wave, L.wave_metres))
	_safe = INF
	for k in 48:
		_safe = minf(_safe, UnknownSea.reach(0, Vector2.from_angle(TAU * k / 48.0)))
	_safe += float(C.sight.home) - float(L.wave) * 1.5


## The hour has changed (main.gd _apply_time). low, night: how much of each it is. sky: the sky's colours of the hour.
func hour(low: float, night: float, sky: Dictionary) -> void:
	UnknownSea.ready()
	var L: Dictionary = UnknownSea.cfg.look
	var light := Vector3.ONE.lerp(Vector3(L.low[0], L.low[1], L.low[2]), low).lerp(Vector3(L.night[0], L.night[1], L.night[2]), night)
	var t := Color(L.tone[0], L.tone[1], L.tone[2]).srgb_to_linear()
	mat.set_shader_parameter("tone", Vector3(t.r, t.g, t.b) * light)
	var h: Color = (sky.hor_col as Color).srgb_to_linear()
	mat.set_shader_parameter("horizon", Vector3(h.r, h.g, h.b))


func _process(delta: float) -> void:
	var dt := clampf(Sea.now() - _then, 0.0, 0.25)
	_then = Sea.now()
	_look -= delta
	if _look <= 0.0:                                           # (four times a second; also with the switch off, so that it is right when it is put on again)
		_look = 0.25
		if not UnknownSea.news.is_empty() or not Island.isles.all(func(s): return UnknownSea.given.has(str(s.name))):
			_boats()
	if _from.z < OPEN:
		_from.z += _pace * dt
		_pace += float(UnknownSea.cfg.lift.more) * dt
		if _from.z > _till:
			_from.z = OPEN
		_tell("fog_open", _from)
	if _version != UnknownSea.version:
		_version = UnknownSea.version
		_now.update(UnknownSea.picture())
	var on := UnknownSea.on() and not (UnknownSea.all_known() and _from.z == OPEN)
	_tell("fog_on", 1.0 if on else 0.0)
	visible = on and not _clear_view()


## Every boat of his that is out looks round; an island that is charted now opens from its boat outward.
func _boats() -> void:
	var field = main.field
	var sea_: Sea = main.valley_sea
	if sea_ != null and field != null:
		var traders: Array = field._trade_ships.values()
		for f in sea_.floats:
			var n = f.node
			if is_instance_valid(n) and n is Node3D and n.is_visible_in_tree() and not traders.has(n):
				var at := Vector2(n.global_position.x, n.global_position.z)
				if not UnknownSea.looked(at):                       # (EXPLORE1: one new look in a picture; the next boat has hers a quarter of a second later)
					UnknownSea.look_from(at)
					break
	for t in Chart.trips:
		UnknownSea.follow(t)
	UnknownSea.open_charted()
	var news := UnknownSea.news
	UnknownSea.news = []
	for nm in news:
		var i := Island.index_of(nm)
		if i == 0:
			continue
		var at: Vector2 = Island.isles[i].at
		for t in Chart.trips:
			if str(t.isle) == nm:
				at = Chart.at(t).at
		_was.update(Image.create_from_data(UnknownSea.w, UnknownSea.h, false, Image.FORMAT_LA8, UnknownSea.before))
		_from = Vector3(at.x, at.y, float(UnknownSea.cfg.sight.boat))
		_pace = float(UnknownSea.cfg.lift.first)
		_till = 3400.0 if UnknownSea.all_known() else 2.0 * float(Island.isles[i].half) + 420.0


## Does he look at known water only? Then the sheet is not painted at all: the camera and the four corners of its picture lie in the circle that never has the cover.
func _clear_view() -> bool:
	var cam: Camera3D = main.cam
	if cam == null or get_viewport().get_camera_3d() != cam:
		return false
	var home: Vector2 = Island.isles[0].at
	var at := cam.global_position
	if home.distance_to(Vector2(at.x, at.z)) > _safe:
		return false
	var size := get_viewport().get_visible_rect().size
	for c in [Vector2.ZERO, Vector2(size.x, 0), Vector2(0, size.y), size]:
		var d := cam.project_ray_normal(c)
		if d.y > -0.03 or home.distance_to(Vector2(at.x, at.z) + Vector2(d.x, d.z) * (at.y / -d.y)) > _safe:
			return false
	return true
