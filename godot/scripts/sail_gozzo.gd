class_name SailGozzo
extends RefCounted
## T4 (26 Dec 2026): draws the new sailing gozzo (routes, founding trips, outposts, idle boats) for PropKit.add, in place of
## kit/props/boats/gozzo_vela.glb: the rowing gozzo's own hull with its paint and grain, and on it mast, rudder, tiller and oars
## (kit/props/gozzo/sail_gozzo.res, made by tools/bake_sail_gozzo.gd) and the rig of the big boats (scripts/big_rig.gd: yard, sail and
## ropes in one mesh). Three parts. Numbers: data/sail_gozzo.json. Drawing only: berths, room, loads, speed and the tartana's length still
## read the old model's size (kit_boats.json). SAIL1: under way its sail is set and taken in as the big boats' is (scripts/sailing_boat.gd); nobody is aboard.
## Off (Test tools "New sailing gozzo", --oldsailgozzo): the boat of v1.403, all of them white and blue.

const MODEL := "gozzo_vela"

static var cfg := {}
static var _hull: ArrayMesh
static var _fittings: ArrayMesh
static var _rig: ArrayMesh


static func on() -> bool:
	return StoneRun.on("sail_gozzo")


## Is this the model that has a new boat, and is the switch on?
static func has(id: String) -> bool:
	return id == MODEL and on()


static func numbers() -> Dictionary:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/sail_gozzo.json"))
	return cfg


static func ready() -> void:
	if _hull != null:
		return
	numbers()
	GozzoNew.ready()
	var made: Resource = load("res://kit/props/gozzo/sail_gozzo.res")
	_fittings = made.get_meta("fittings")
	_rig = BigRig.make(cfg)
	var look: Dictionary = BigBoats.numbers().look.duplicate()
	look.merge(cfg.look, true)
	_rig.surface_set_material(0, BigRig.paint(cfg, look))
	var p := ShaderMaterial.new()                              # the big boats' way of drawing it: it can turn the rudder with the tiller, for the day the boat is steered
	p.shader = load("res://shaders/big_hull.gdshader")
	for e in [["colour", "sail_c"], ["bumps", "sail_n"], ["paint_map", "sail_m"]]:
		p.set_shader_parameter(e[0], load("res://kit/props/gozzo/%s.webp" % e[1]))
	p.set_shader_parameter("wood", float(Rowing.cfg.look.wood))
	p.set_shader_parameter("paint", float(Rowing.cfg.look.paint))
	p.set_shader_parameter("axis_foot", BigRig.v3(cfg.rig.rudder_axis[0]))
	p.set_shader_parameter("axis_head", BigRig.v3(cfg.rig.rudder_axis[1]))
	_fittings.surface_set_material(0, p)
	_hull = made.get_meta("hull")
	_hull.surface_set_material(0, GozzoNew.paint())
	_hull.set_meta("hull_skin", made.get_meta("skin"))        # what keeps the sea out (Sea.hull_shape)


## Whose boat it is picks its colours, from the fishing boats' list (trades.json boats.hulls, trim): owner = "route", "idle:<town>", ...; number =
## which of them. The next number is the next colour of the list, so that boats beside each other differ. It asks nothing else, so a boat keeps
## its colours whether its sail is up or down, and wherever it ties up.
static func colours(owner: String, number: int) -> Dictionary:
	Trades.ready()
	var B: Dictionary = Trades.cfg.boats
	var n := (B.hulls as Array).size()
	var c: Array = B.hulls[posmod(hash(owner) % n + number, n)]
	return {"HullPaint": Color(c[0], c[1], c[2]), "HullTrim": Color(B.trim[0], B.trim[1], B.trim[2])}


## The boat, for PropKit.add. variant: "Afloat" = the sail rolled up along the yard, "Sailing" = set and full, "Beached" = rolled up, heeled over on two rollers.
static func make(variant: String, colours_: Dictionary) -> Node3D:
	ready()
	var root := Node3D.new()
	root.set_meta("hull_key", "gozzo_new")                    # (the rowing gozzo's hull: the same hole in the sea)
	root.set_meta("sail_gozzo", true)
	var body := Node3D.new()
	body.name = "Boat"
	root.add_child(body)
	var L: Dictionary = cfg.look.lighter
	var hull := GozzoNew._mesh(body, "Hull", _hull, float(L.hull))
	var fit := GozzoNew._mesh(body, "Fittings", _fittings, float(L.fittings))
	var rig := GozzoNew._mesh(body, "Rig", _rig, float(L.rig))
	var own: Dictionary = cfg.colours
	for e in [["hull", "HullPaint"], ["trim", "HullTrim"]]:
		var c: Color = colours_.get(e[1], Color(own[e[0]][0], own[e[0]][1], own[e[0]][2]))
		var lin := c.srgb_to_linear()
		for part in [hull, fit]:
			part.set_instance_shader_parameter(e[0], Vector3(lin.r, lin.g, lin.b))
	for part in [fit, rig]:                                    # neither makes the hole in the sea longer, nor the way it rides the swell (main.gd _hull_half)
		part.set_meta("not_hull", true)
	var w: Dictionary = cfg.states["sea" if variant == "Sailing" else "berth"]
	rig.set_instance_shader_parameter("sail", Vector4(w.open, w.side, w.full, w.flutter))
	rig.set_instance_shader_parameter("trim", Vector4(w.yard, w.sheet, w.jib, 0.0))
	if variant == "Beached":
		GozzoNew.ashore(root, body)
	return root
