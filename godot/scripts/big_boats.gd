class_name BigBoats
extends RefCounted
## T1: draws the new tartana and leudo. make() gives the boat for PropKit.add, in place of kit/props/boats/tartana.glb and leudo.glb: two parts,
## the hull with everything that stands on it (kit/props/bigboats/<boat>.res, made by tools/bake_big_boats.gd) and the rig (scripts/big_rig.gd:
## yard, sails and ropes in one mesh that the graphics card moves). Numbers: data/big_boats.json. Drawing only: berths, room, depth, hours and
## prices still read the old models' sizes (kit_boats.json, BoatSizes, boatyard.json), so nothing in the rules changes by a digit.
## Off (Test tools "New big boats", --oldbigboats): the boats of v1.372.

const KINDS := ["tartana", "leudo"]

static var cfg := {}
static var _paint := {}                # boat -> the hull's material, shared by all boats of the kind (their colours are instance uniforms)
static var _rig := {}                  # boat -> {"mesh", "mat"}
static var _hull := {}                 # boat -> what its .res holds: "hull" (the mesh), "skin" (the planking that keeps the sea out)
static var _logs := {}                 # boat -> the rollers and props it lies on when hauled out
static var _clock := 0.0


static func on() -> bool:
	return StoneRun.on("big_boats")


## Is this the model of a boat that has a new one, and is the switch on?
static func has(id: String) -> bool:
	return id in KINDS and on() and ResourceLoader.exists("res://kit/props/bigboats/%s.res" % id)


static func numbers() -> Dictionary:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/big_boats.json"))
	return cfg


static func ready(id: String) -> void:
	if _rig.has(id):
		return
	numbers()
	var L: Dictionary = cfg.look
	var m := BigRig.make(cfg[id])
	var mat := BigRig.paint(cfg[id], L)
	m.surface_set_material(0, mat)
	_rig[id] = {"mesh": m, "mat": mat}
	var made: Resource = load("res://kit/props/bigboats/%s.res" % id)
	_hull[id] = {"hull": made.get_meta("hull"), "skin": made.get_meta("skin")}
	var p := _skin(id)
	p.set_shader_parameter("axis_foot", BigRig.v3(cfg[id].rig.rudder_axis[0]))
	p.set_shader_parameter("axis_head", BigRig.v3(cfg[id].rig.rudder_axis[1]))
	_paint[id] = p
	var hull: ArrayMesh = _hull[id].hull
	for i in hull.get_surface_count():
		hull.surface_set_material(i, p)
	hull.set_meta("hull_skin", _hull[id].skin)                # what keeps the sea out (Sea.hull_shape)
	var far := Vector2.ZERO                                    # half the length and half the beam it rides the waves by, as main.gd _hull_half has them: the planking, not mast, yard or bowsprit
	for q: Vector3 in _hull[id].skin:
		far = far.max(Vector2(absf(q.z), absf(q.x)))
	_hull[id]["half"] = Vector2(clampf(far.x * 0.8, 1.5, 14.0), clampf(far.y * 0.9, 0.6, 5.0))


static func _skin(id: String) -> ShaderMaterial:
	var p := ShaderMaterial.new()
	p.shader = load("res://shaders/big_hull.gdshader")
	for e in [["colour", "c"], ["bumps", "n"], ["paint_map", "m"]]:
		p.set_shader_parameter(e[0], load("res://kit/props/bigboats/%s_%s.webp" % [id, e[1]]))
	p.set_shader_parameter("wood", float(cfg.look.wood))
	p.set_shader_parameter("paint", float(cfg.look.paint))
	return p


## The half-built tartana on its stocks, at a boatyard that builds them (PropKit "boat_frame", Tartana).
static func half_ready() -> bool:
	return on() and ResourceLoader.exists("res://kit/props/bigboats/tartana_half.res")


static func make_half() -> Node3D:
	numbers()
	if not _hull.has("tartana_half"):
		var m: ArrayMesh = (load("res://kit/props/bigboats/tartana_half.res") as Resource).get_meta("hull")
		var p := _skin("tartana_half")
		for i in m.get_surface_count():
			m.surface_set_material(i, p)
		_hull["tartana_half"] = {"hull": m}
	var root := Node3D.new()
	var mi := _part(root, "Half", _hull["tartana_half"].hull, float(cfg.look.lighter.hull))
	mi.rotation.y = PI / 2                                    # the old frame lay along x
	mi.scale = Vector3.ONE * float(cfg.tartana.get("half_size", 1.0))
	return root


## What it stands on when hauled out, one mesh: four round logs across the keel, and wooden props against the bilge on both sides, each on a
## block that takes up what the ground falls away.
static func _rollers(id: String) -> ArrayMesh:
	if not _logs.has(id):
		var B: Dictionary = cfg[id].beached
		var long := float(cfg[id].rig.hull_length)
		var wide := float(cfg[id].rig.beam) * 0.475
		var r := float(B.roller)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 4:
			var mid := Vector3([0.1, -0.15, 0.05, 0.12][k], r - 0.02, long * (-0.29 + 0.195 * k))
			var way := Vector3(wide, 0, 0).rotated(Vector3.UP, [0.05, -0.04, 0.02, -0.06][k])
			_log(st, mid - way, mid + way, r, r * 0.94, 9)
		var tip := _ashore(B)
		for z: float in B.props:
			for side: float in [-1.0, 1.0]:
				var top := tip * Vector3(side * _bilge(id, float(B.prop_at), z * long), float(B.prop_at), z * long)
				var foot := Vector3(top.x + side * top.y * float(B.prop_out), -0.35, top.z - 0.12 * signf(z))
				_log(st, foot, top + (top - foot).normalized() * 0.05, float(B.prop), float(B.prop) * 0.85, 7)
				_log(st, top + Vector3(0, -0.10, -0.34), top + Vector3(0, -0.10, 0.34), float(B.prop) * 0.9, float(B.prop) * 0.9, 4)   # the pad between prop and planks
		var m := st.commit()
		var wood := StandardMaterial3D.new()                     # the grain of the yard's wood (rig/canvas.py)
		wood.albedo_texture = load("res://kit/props/bigboats/sail_c.webp")
		wood.albedo_color = Color(cfg.look.yard[0], cfg.look.yard[1], cfg.look.yard[2]).lightened(0.12)
		wood.roughness = 0.95
		m.surface_set_material(0, wood)
		_logs[id] = m
	return _logs[id]


## How the hull lies ashore: heeled a little, its keel on the rollers.
static func _ashore(B: Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3.BACK, deg_to_rad(float(B.tip))), Vector3(0, float(B.lift), 0))


## How far out the planking is at this height and place along the hull.
static func _bilge(id: String, y: float, z: float) -> float:
	var skin: PackedVector3Array = _hull[id].skin
	for i in range(0, skin.size() - 2, 3):
		var hit = Geometry3D.ray_intersects_triangle(Vector3(9, y, z), Vector3.LEFT, skin[i], skin[i + 1], skin[i + 2])
		if hit != null and hit.x > 0.0:
			return hit.x
	return float(cfg[id].rig.beam) * 0.4


## A round stick from a to b, its grain from the picture of the rig, with sawn ends.
static func _log(st: SurfaceTool, a: Vector3, b: Vector3, ra: float, rb: float, sides: int) -> void:
	var way := (b - a).normalized()
	var x := way.cross(Vector3(0.3, 0.2, 0.93)).normalized()
	var z := way.cross(x)                                      # this way round the outside faces out
	var from := a.x * 0.13 + a.z * 0.37                        # no two alike
	var bands := Vector2(BigRig.BANDS.y + 0.004, BigRig.BANDS.z - 0.004)
	var put := func(k: int, end: int, normal := Vector3.ZERO) -> void:
		var out := x * cos(TAU * k / sides) + z * sin(TAU * k / sides)
		st.set_normal(out if normal == Vector3.ZERO else normal)
		var along := from + (0.0 if end == 0 else a.distance_to(b) * 0.22)
		st.set_uv(Vector2(along, lerpf(bands.x, bands.y, float(k) / sides)) if normal == Vector3.ZERO else Vector2(from + 0.01 * cos(TAU * k / sides), 0.93 + 0.01 * sin(TAU * k / sides)))
		st.add_vertex((a if end == 0 else b) + out * (ra if end == 0 else rb))
	for k in sides:
		for q in [[k, 0], [k, 1], [k + 1, 0], [k + 1, 0], [k, 1], [k + 1, 1]]:
			put.call(q[0], q[1])
	for k in range(1, sides - 1):
		for q in [[0, 0], [k, 0], [k + 1, 0]]:
			put.call(q[0], q[1], -way)
		for q in [[0, 1], [k + 1, 1], [k, 1]]:
			put.call(q[0], q[1], way)


## Lays a hauled-out boat on sloping ground: it leans with the slope and rests on its rollers. ground(x, z) = the height there; the boat keeps
## its place and its yaw. For whoever puts one ashore, after PropKit.add(..., "Beached").
static func lie(boat: Node3D, ground: Callable) -> void:
	var R: Dictionary = numbers()[boat.get_meta("big_boat")].rig
	var turned := Basis(Vector3.UP, boat.rotation.y)
	var fore := turned.z * float(R.hull_length) * 0.29
	var port := turned.x * float(R.beam) * 0.35
	var h := func(p: Vector3) -> float: return ground.call(boat.position.x + p.x, boat.position.z + p.z)
	var up_z: float = (h.call(fore) - h.call(-fore)) / (2.0 * fore.length())
	var up_x: float = (h.call(port) - h.call(-port)) / (2.0 * port.length())
	var z := (turned.z + Vector3.UP * up_z).normalized()
	var y := z.cross(turned.x + Vector3.UP * up_x).normalized()
	var lies := Basis(y.cross(z), y, z)
	var rest := -INF                                           # the highest ground under the keel carries it
	for k in 7:
		var p := fore * (k / 3.0 - 1.0)
		rest = maxf(rest, h.call(p) - up_z * p.dot(turned.z))
	boat.transform = Transform3D(lies, Vector3(boat.position.x, rest - 0.03, boat.position.z))


static func _part(to: Node, name: String, mesh: Mesh, sooner: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh
	mi.lod_bias = sooner
	to.add_child(mi)
	return mi


## The boat, for PropKit.add. variant: "Afloat" = the sail rolled up, "Sailing" = set and full, "Beached" = rolled up, heeled over on rollers.
static func make(id: String, variant: String, colours: Dictionary) -> Node3D:
	ready(id)
	var L: Dictionary = cfg.look
	var root := Node3D.new()
	root.set_meta("hull_key", "big_" + id)
	root.set_meta("big_boat", id)
	root.set_meta("hull_half", _hull[id].half)
	var body := Node3D.new()
	body.name = "Boat"
	root.add_child(body)
	var hull := _part(body, "Hull", _hull[id].hull, float(L.lighter.hull))
	var own: Dictionary = cfg[id].colours
	for e in [["hull", "HullPaint"], ["trim", "HullTrim"]]:
		var c: Color = colours.get(e[1], Color(own[e[0]][0], own[e[0]][1], own[e[0]][2]))
		var lin := c.srgb_to_linear()
		hull.set_instance_shader_parameter(e[0], Vector3(lin.r, lin.g, lin.b))
	var rig := _part(body, "Rig", _rig[id].mesh, float(L.lighter.rig))
	rig.set_meta("not_hull", true)
	stand(root, "sea" if variant == "Sailing" else "berth")
	if variant == "Beached":                                 # hauled out: heeled a little, on rollers and props
		var B: Dictionary = cfg[id].beached
		body.transform = _ashore(B)
		var rollers := _part(root, "Rollers", _rollers(id), 1.0)
		rollers.set_meta("not_hull", true)
	return root


## Which model a boat drawn by PropKit.add is ("tartana", "leudo", "gozzo"), old or new.
static func kind_of(boat: Node3D) -> String:
	if boat.has_meta("big_boat"):
		return str(boat.get_meta("big_boat"))
	return boat.scene_file_path.get_file().get_basename() if boat.scene_file_path != "" else "gozzo"


static func is_new(boat: Node3D) -> bool:
	return boat.has_meta("big_boat")


## Where a mooring rope is made fast on this boat (its own frame): the bitt at the bow or the stern, on the side (x) it leads to.
static func bitt(boat: Node3D, bow: bool, x: float) -> Vector3:
	var b: Dictionary = numbers()[boat.get_meta("big_boat")].rig.bitts
	var p := BigRig.v3(b.bow if bow else b.stern)
	return Vector3(-absf(p.x) if x < 0.0 else absf(p.x), p.y, p.z)


## Where that rope leaves the boat at the bow: round the front of the stem, under the bowsprit when it leads to starboard (x < 0), where that lies.
static func round_stem(boat: Node3D, x: float) -> Vector3:
	var b: Dictionary = numbers()[boat.get_meta("big_boat")]
	var s: Array = b.sail.fast.stem
	var y := float(s[0]) - 0.1
	if x < -0.01:
		var from := BigRig.v3(b.rig.bowsprit[0])
		var to := BigRig.v3(b.rig.bowsprit[1])
		y = minf(y, lerpf(from.y, to.y, (float(s[1]) - from.z) / (to.z - from.z)) - float(b.rig.bowsprit_thick[0]) - 0.05)
	return Vector3((-1.0 if x < -0.01 else 1.0) * float(s[2]) * 0.8, y, float(s[1]) + float(s[3]) * 0.7)


## The rig of a boat made here, or null (an old one).
static func rig_of(boat: Node3D) -> MeshInstance3D:
	return boat.get_node_or_null("Boat/Rig") if boat.has_meta("big_boat") else null


## Put a boat's sail as one of the states in big_boats.json ("berth" or "sea"), at once. T2 goes from one to the other in its own time.
static func stand(boat: Node3D, state: String) -> void:
	if not boat.has_meta("big_boat") or str(boat.get_meta("sail_state", "")) == state:
		return
	boat.set_meta("sail_state", state)
	set_sail(boat, numbers().states[state])


## The sail's numbers, as in big_boats.json `states`: open, side, full, flutter, yard, sheet, jib (and `own`, 0 to 1: its own beat).
static func set_sail(boat: Node3D, w: Dictionary) -> void:
	var rig := rig_of(boat)
	if rig == null:
		return
	rig.set_instance_shader_parameter("sail", Vector4(w.open, w.side, w.full, w.flutter))
	rig.set_instance_shader_parameter("trim", Vector4(w.yard, w.sheet, w.jib, float(w.get("own", (boat.get_instance_id() >> 3) % 97 / 97.0))))   # the last: so that no two sails shake together


## T2: the seconds the sails flutter by; stands still while the game is paused.
static func tick(seconds: float) -> void:
	_clock += seconds
	for id in _rig:
		(_rig[id].mat as ShaderMaterial).set_shader_parameter("clock", _clock)


## Which way the wind blows, as a direction on the ground (x, z): the way the biggest wave runs (data/water.json, rolling, the preset in use).
static func wind(sea: Sea) -> Vector2:
	return sea.waves[0][0] if sea != null and not sea.waves.is_empty() else Vector2(0, -1)
