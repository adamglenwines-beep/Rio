class_name NeighbourTown
extends Node3D
## NEIGH1, the look (30 Dec 2026): the neighbour town across the water. A picture of a town, not a town: no rule of the game reads any of it, nobody lives there, it
## is not saved. It stands on a rock of its own off Porto Vecchio, to be seen from the first moment, and shows what the player's own town can become.
## The pieces are made once by tests/qa/neighbour_make.gd (kit/neighbour/town.res); here they are only hung up, near or far, and lit at night. Plan and numbers: data/neighbour.json.
## The player's switch: Menu, Graphics, Neighbour town (data/quality.json). For everybody: "on" in that file; start words: --neighbour puts it in, --noneighbour leaves it out.

const FILE := "res://kit/neighbour/town.res"
const DecorView := preload("res://scripts/decor_view.gd")
static var cfg := {}
static var now: NeighbourTown = null              # the one that stands in the scene

var m: Node3D                                     # main.gd
var _near := Node3D.new()                         # the town itself; beyond draw.whole the plain copy takes its place
var _far: MeshInstance3D
var _core: MeshInstance3D
var _shade: MeshInstance3D
var _glow: Array[ShaderMaterial] = []             # what burns at night
var _glass: ShaderMaterial
var _lights: Array[OmniLight3D] = []
var _boats := []
var _afloat := false
var _lit := -1.0
var _hour := -1.0
var _close := -1


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/neighbour.json"))


## Is there a neighbour in this game? (Only off Capraia for now: other lands get theirs later.)
static func can_be() -> bool:
	ready()
	var words := OS.get_cmdline_user_args()
	return (bool(cfg.on) or "--neighbour" in words) and PlotField.land == "island" and not Lands.other() and not "--noneighbour" in words and ResourceLoader.exists(FILE)


## ... and does the player want to see it?
static func on() -> bool:
	return can_be() and Quality.on("neighbour")


## The switch on the graphics page was clicked (main.gd): it comes or goes at once, and the foam round its rock with it.
static func switched(main: Node3D) -> void:
	var was := now                                           # (leaving the scene, it forgets itself: _exit_tree)
	if is_instance_valid(was):
		main.remove_child(was)
		was.queue_free()
	start(main)
	main._shore_bake()


static func at() -> Vector2:
	ready()
	return Vector2(cfg.at[0], cfg.at[1])


## How high the ground is for whoever works out a boat's course (field_routes.gd): the neighbour's rock counts as land, so boats keep clear of it. Nothing else reads this.
static func floor_at(x: float, z: float) -> float:
	var c := at()
	return 5.0 if Vector2(x - c.x, z - c.y).length_squared() < float(cfg.round) * float(cfg.round) else PlotField.height(x, z)


## Put it into the scene (main.gd, before the shore is worked out: so the foam finds its rock too).
static func start(main: Node3D) -> void:
	now = null
	if not on():
		return
	now = NeighbourTown.new()
	now.m = main
	now.name = "NeighbourTown"
	now.position = Vector3(cfg.at[0], 0.0, cfg.at[1])
	main.add_child(now)
	now._build()


func _piece(T: Dictionary, what: String, parent: Node3D, shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = what
	mi.mesh = T[what]
	mi.cast_shadow = shadow
	parent.add_child(mi)
	for i in mi.mesh.get_surface_count():
		var mat := _paint(mi.mesh.surface_get_name(i), T)
		if mat != null:
			mi.set_surface_override_material(i, mat)
	return mi


var _made := {}
## The paints that are the game's own and change with it (the hour, the palette), or that need the two stacks of pictures. The rest is kept with the mesh.
func _paint(key: String, T: Dictionary) -> Material:
	if _made.has(key):
		return _made[key]
	var s := ShaderMaterial.new()
	match key:
		"things":
			s.shader = load("res://shaders/neighbour_things.gdshader")
			s.set_shader_parameter("pics", T.pics)
			s.set_shader_parameter("bumps", T.bumps)
		"plants":
			s.shader = load("res://shaders/neighbour_plants.gdshader")
			s.set_shader_parameter("tex", PropKit.PLANTS.get_shader_parameter("tex"))
		"glass":
			s.shader = load("res://shaders/neighbour_glass.gdshader")
			var w := WindowRooms.material()
			for u in w.shader.get_shader_uniform_list():
				s.set_shader_parameter(u.name, w.get_shader_parameter(u.name))
			_glass = s
		"glow", "far":
			s.shader = load("res://shaders/neighbour_%s.gdshader" % key)
			_glow.append(s)
		"rock":
			s.shader = load("res://shaders/neighbour_rock.gdshader")
			s.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
			for k in ["smooth", "beds"]:
				s.set_shader_parameter(k + "_c", load("res://textures/cliff_%s_c.webp" % k))
				s.set_shader_parameter(k + "_n", load("res://textures/cliff_%s_n.webp" % k))
			s.set_shader_parameter("dry_tex", load("res://textures/%s_c.jpg" % str(Island._ground().dry)))
		"bed":
			_made[key] = StoneWall.mortar_material()
			return _made[key]
		"cap":
			_made[key] = StoneWall.cap_material()
			return _made[key]
		_:
			if key != "roof":
				return null
	_made[key] = s
	return s


func _range(n: GeometryInstance3D, from: float, to: float) -> void:
	n.visibility_range_begin = from
	n.visibility_range_end = to


func _build() -> void:
	var T: Dictionary = (load(FILE) as Resource).get_meta("town")
	var D: Dictionary = cfg.draw
	add_child(_near)
	_core = _piece(T, "core", _near)
	var rock := _piece(T, "rock", _near)
	for p in [_core, rock]:
		p.lod_bias = float(D.lod)
	for k in [["roof_near", 2], ["roof_far", 1]]:
		var r := _piece(T, k[0], _near)
		r.set_surface_override_material(0, RoofTiles.material(k[1]))
		if k[1] == 2:
			_range(r, 0.0, float(D.roof_near) + 0.5)
		else:
			_range(r, float(D.roof_near), 0.0)
	var small := _piece(T, "small", _near)
	small.lod_bias = float(D.lod)
	_range(small, 0.0, float(D.small))
	for i in T.stones.size():
		var s := MultiMeshInstance3D.new()
		s.name = "Stones%d" % i
		s.multimesh = T.stones[i]
		s.material_override = StoneWall.material()
		s.lod_bias = float(D.lod_stones)
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_range(s, 0.0, float(D.stones))
		_near.add_child(s)
	_shade = _piece(T, "shade", self, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	var flat := StandardMaterial3D.new()
	flat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_shade.material_override = flat
	_far = _piece(T, "far", self)
	_far.visible = false
	_trees()
	_lamps(T.bulbs)
	_process(0.0)


func _trees() -> void:
	for t in cfg.plan.trees:
		var M := IslandTrees.meshes(str(t[0]))
		var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(float(t[5]))).scaled(Vector3.ONE * float(t[4])), Vector3(t[1], t[2], t[3]))
		for part in ["trunk", "leaves", "far"]:
			var mi := MeshInstance3D.new()
			mi.name = "%s_%s" % [t[0], part]
			mi.mesh = M[part]
			mi.transform = xf
			mi.lod_bias = 0.35 if part == "trunk" else IslandTrees.LEAVES_BIAS
			if part == "leaves":
				_range(mi, 0.0, 60.5)
			elif part == "far":
				_range(mi, 60.0, 0.0)
			_near.add_child(mi)


## Lamp posts and wall lamps are the decorations' own (they are lit and put out with those), bulbs too when he is near.
func _lamps(bulbs: PackedVector3Array) -> void:
	var N: Dictionary = cfg.night
	var P: Dictionary = cfg.plan
	var kinds := {}
	for l in P.lamps:
		var y: float = P.levels[l[2]] if l[2] is String else float(l[2])
		var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(float(l[4]))), Vector3(l[1], y, l[3]))
		if not kinds.has(l[0]):
			kinds[l[0]] = []
		kinds[l[0]].append(xf)
		_light(xf * (Vector3(0, 3.55, 0) if l[0] == "LampPost" else Vector3(0, 3.0, 0.64)), 11.0, 1.0)
	for s in P.strings:                                         # one light under each string of bulbs
		_light(Vector3((s[0][0] + s[1][0]) * 0.5, (s[0][1] + s[1][1]) * 0.5 - float(s[2]) - 0.3, (s[0][2] + s[1][2]) * 0.5), 10.0, 0.8)
	for k in ["BulbIn", "BulbGlass"]:
		kinds[k] = []
		for b in bulbs:
			kinds[k].append(Transform3D(Basis.IDENTITY, b))
	for k: String in kinds:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = DecorView.own(k)
		mm.instance_count = kinds[k].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, kinds[k][i])
		var mi := MultiMeshInstance3D.new()
		mi.name = k
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if k.begins_with("Bulb"):
			_range(mi, 0.0, 45.0)
		_near.add_child(mi)


func _light(p: Vector3, reach: float, how: float) -> void:
	var N: Dictionary = cfg.night
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = Color(N.colour[0], N.colour[1], N.colour[2])
	l.omni_range = reach
	l.omni_attenuation = float(N.attenuation)
	l.light_specular = 0.2
	l.shadow_enabled = false
	l.distance_fade_enabled = true
	l.distance_fade_begin = float(N.from)
	l.distance_fade_length = float(N.over)
	l.visible = false
	l.set_meta("power", how * float(N.energy))
	_near.add_child(l)
	_lights.append(l)


## The moored boats. They ride the game's own swell, and are only there while he is near: beyond draw.life they are taken away again (the sea forgets a boat that is gone by itself).
func _moor(live: bool) -> void:
	_afloat = live
	for n in _boats:
		(n as Node3D).queue_free()
	_boats.clear()
	if not live:
		return
	var P: Dictionary = cfg.plan
	for b in P.boats:
		var ashore: bool = b[7] is String
		var pal := {"HullPaint": Color(b[5][0], b[5][1], b[5][2]), "HullTrim": Color(b[6][0], b[6][1], b[6][2])}
		var n := PropKit.add(self, str(b[0]), Vector3(b[2], float(P.levels[b[7]]) if ashore else 0.0, b[3]), float(b[4]), str(b[1]), pal)
		if n == null:
			continue
		_boats.append(n)
		if not ashore and m.field != null and m.field.float_boat.is_valid():
			m.field.float_boat.call(n)


func _exit_tree() -> void:
	if now == self:
		now = null


func _process(_d: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var D: Dictionary = cfg.draw
	var d := cam.global_position.distance_to(global_position)
	var gap := float(D.margin)
	# the town itself or its plain copy
	var whole: bool = d < float(D.whole) + (gap if _near.visible else 0.0)
	if whole != _near.visible:
		_near.visible = whole
		_far.visible = not whole
	# thin things throw a shadow only close by
	var close := 1 if d < float(D.shade_all) + (gap if _close == 1 else 0.0) else 0
	if close != _close:
		_close = close
		_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if close == 1 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var live: bool = d < float(D.life) + (gap if _afloat else 0.0)
	if live != _afloat:
		_moor(live)
	# the hour
	var lit := DoorLamps.lit
	if absf(lit - _lit) > 0.002:
		_lit = lit
		for g in _glow:
			g.set_shader_parameter("lit", lit)
		for l in _lights:
			l.visible = lit > 0.01
			l.light_energy = float(l.get_meta("power")) * lit
	if _glass != null and WindowRooms.mat != null and _hour != WindowRooms._now:
		_hour = WindowRooms._now
		for u in ["hour", "lamps", "day", "rooms_on"]:
			_glass.set_shader_parameter(u, WindowRooms.mat.get_shader_parameter(u))
