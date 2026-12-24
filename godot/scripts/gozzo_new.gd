class_name GozzoNew
extends RefCounted
## H1: draws the new gozzo and its crew (kit/props/gozzo/gozzo.res, made by tools/bake_gozzo.gd). make() gives the boat for PropKit; one
## GozzoNew for each fishing boat (board()) shows the man and the child while it is out and moves him with the stroke. The rules of the
## rowing are in scripts/rowing.gd, the numbers in data/gozzo.json. Off (--oldgozzo): the boat of v1.354, with nobody in it.

static var parts := {}                 # gozzo.res: "boat", "oars_in", "child", "rower" (a mesh for each moment), "sit", "at", "rest", "skin"
static var _paint: ShaderMaterial      # one material for every boat and oar; the hull's colours are each boat's own (instance uniforms)

var rowing: Rowing
var boat: Node3D
var man: MeshInstance3D
var child: MeshInstance3D
var laid: MeshInstance3D               # the oars in the boat, while nobody is aboard
var _shown := -2                       # the moment drawn (-1 = sitting)
var _on := -1.0
var _last := Vector2.INF


static func on() -> bool:
	return StoneRun.on("gozzo")


static func ready() -> void:
	if not parts.is_empty():
		return
	Rowing.ready()
	var L: Dictionary = Rowing.cfg.look
	parts = (load("res://kit/props/gozzo/gozzo.res") as Resource).get_meta("gozzo")
	_paint = ShaderMaterial.new()
	_paint.shader = load("res://shaders/gozzo.gdshader")
	for e in [["colour", "gozzo_c"], ["bumps", "gozzo_n"], ["paint_map", "gozzo_m"]]:
		_paint.set_shader_parameter(e[0], load("res://kit/props/gozzo/%s.webp" % e[1]))
	_paint.set_shader_parameter("wood", float(L.wood))
	_paint.set_shader_parameter("paint", float(L.paint))
	var him := _figure("res://kit/people/man")
	(parts.child as ArrayMesh).surface_set_material(0, _figure("res://kit/props/gozzo/child"))
	for m: ArrayMesh in [parts.boat, parts.oars_in]:
		m.surface_set_material(0, _paint)
	for m: ArrayMesh in (parts.rower as Array) + [parts.sit]:
		m.surface_set_material(0, him)
		m.surface_set_material(1, _paint)
	(parts.boat as ArrayMesh).set_meta("hull_skin", parts.skin)   # what keeps the sea out (Sea.hull_shape)


static func _figure(sheet: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/crew.gdshader")
	m.set_shader_parameter("colour", load(sheet + "_c.webp"))
	m.set_shader_parameter("bumps", load(sheet + "_n.webp"))
	return m


static func _mesh(to: Node, name: String, mesh: Mesh, sooner: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh
	mi.lod_bias = sooner
	to.add_child(mi)
	return mi


## The boat in place of kit/props/boat/gozzo.glb, its oars laid in: "Afloat", or "Beached" on two rollers. For PropKit.add.
static func make(variant: String, colours: Dictionary) -> Node3D:
	ready()
	var L: Dictionary = Rowing.cfg.look
	var root := Node3D.new()
	root.set_meta("hull_key", "gozzo_new")
	root.set_meta("gozzo_new", true)
	var hull := _mesh(root, "Hull", parts.boat, float(L.lighter.boat))
	var c := {"hull": colours.get("HullPaint", Color(L.hull[0], L.hull[1], L.hull[2])), "trim": colours.get("HullTrim", Color(L.trim[0], L.trim[1], L.trim[2]))}
	for k in c:
		var lin: Color = (c[k] as Color).srgb_to_linear()
		hull.set_instance_shader_parameter(k, Vector3(lin.r, lin.g, lin.b))
	_mesh(hull, "OarsIn", parts.oars_in, float(L.lighter.crew)).set_meta("not_hull", true)
	if variant == "Beached":                                 # as the old one lay: heeled a little, on the same rollers
		var was: Node3D = (load("res://kit/props/boat/gozzo.glb") as PackedScene).instantiate()
		hull.transform = (was.get_node("Beached/Beached_boat") as Node3D).transform
		var rollers := was.get_node("Beached/Beached_rollers")
		rollers.owner = null
		rollers.reparent(root, false)
		was.free()
	return root


## The crew of a fishing boat: not aboard yet. place: whose boat it is, as a number; it picks their clothes and his way of rowing.
static func board(to: Node3D, place: int) -> GozzoNew:
	if not to.has_meta("gozzo_new"):
		return null
	var g := GozzoNew.new()
	g.boat = to
	g.rowing = Rowing.new(place, float(parts.rest))
	g.laid = to.get_node("Hull/OarsIn")
	var L: Dictionary = Rowing.cfg.look
	g.man = _mesh(to, "Man", parts.sit, float(L.lighter.crew))
	g.child = _mesh(to, "Child", parts.child, float(L.lighter.crew))
	for mi: MeshInstance3D in [g.man, g.child]:
		mi.set_meta("not_hull", true)
		mi.visible = false
		mi.extra_cull_margin = 0.5
		mi.visibility_range_end = float(L.crew_seen)
	g.man.set_instance_shader_parameter("pick", clothes(place))
	g.child.set_instance_shader_parameter("pick", clothes(place + 1))
	to.set_meta("crew", g)
	return g


## Whose clothes: red picks the shirt, green the trousers, blue the cap, as people.gdshader and the movers do ("look").
static func clothes(place: int) -> Vector3:
	if not bool(Rowing.cfg.look.clothes):
		return Vector3.ZERO
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([place, "clothes"])
	return Vector3(rng.randf(), rng.randf(), rng.randf())


## Where the boat is and what it does now (BoatRoutes' state; "slide" on a ramp or beach), every frame it is out. seconds: real ones, 0 while
## the game is paused. Gives back how far ahead of its place it is drawn (Rowing.surge).
func sail(state: String, at: Vector2, yaw: float, home: Vector2, seconds: float) -> float:
	if state == "moored":
		if rowing.aboard:
			rowing.ashore()
			_last = Vector2.INF
			_show()
		return 0.0
	var went := 0.0
	if _last != Vector2.INF:
		var d := at - _last
		went = d.length()
		if d.dot(Vector2(sin(yaw), cos(yaw))) < -float(Rowing.cfg.stroke.astern) * went:
			went = -went
	_last = at
	if seconds <= 0.0 and rowing.aboard:
		return rowing.surge()
	rowing.go(state, went, at.distance_to(home), seconds)
	_show()
	return rowing.surge()


## The man's mesh for the moment he is in, and how far on he is to the next.
func _show() -> void:
	if man.visible != rowing.aboard:
		man.visible = rowing.aboard
		child.visible = rowing.aboard
		laid.visible = not rowing.aboard
	if not rowing.aboard:
		return
	var i := -1
	var part := smoothstep(0.0, 1.0, rowing.out)
	if rowing.out >= 1.0:
		var m := Rowing.moment(parts.at, rowing.phase)
		i = int(m.x)
		part = m.y
	if i != _shown:
		_shown = i
		man.mesh = parts.sit if i < 0 else parts.rower[i]
	if part != _on:
		_on = part
		man.set_instance_shader_parameter("onward", part)
