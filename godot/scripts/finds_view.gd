class_name FindsView
extends Node3D
## EXPLORE1, round 3: how the small finds look (rules: finds.gd). Each is put together once from things the game has already (rocks, casks, crates, timber, jars, the shrine, the ribs of a boat), the chest and the
## whale from a few plain shapes. None is there before a boat of his has seen its water; what floats rides the sea; the whale comes up, breathes and goes down.

const Look := 0.5                           # seconds between two looks at what is to be seen

var field
var nodes := {}                             # id -> its node
var hold := ""                              # the one that is being drawn for the town's book: it keeps still on the surface
var still := false                          # (the tests' pictures: a renderer whose sea has no waves)
var _for := -1
var _wait := 0.0
var _mats := {}


func _init(field_ = null) -> void:
	field = field_
	name = "Finds"


## Another game.
func forget() -> void:
	for id in nodes:
		nodes[id].queue_free()
	nodes = {}
	_for = -1
	hold = ""


func _process(dt: float) -> void:
	_wait -= dt
	if _wait <= 0.0:
		_wait = Look
		_look()
	for id in nodes:
		var n: Node3D = nodes[id]
		if n.visible and Finds.cfg.finds[id].where == "sea":
			_ride(id, n)


func _look() -> void:
	if not Finds.on() or PlotField.land != "island":
		return
	var S := Finds.spots()
	if _for != Finds._spots_for.hash():
		forget()
		_for = Finds._spots_for.hash()
	for id in S:
		var yes := Finds.there(id) and UnknownSea.seen_at(S[id].at)
		if yes and not nodes.has(id):
			nodes[id] = _make(id, S[id])
		if nodes.has(id):
			nodes[id].visible = yes
	var art = field.game_ui.book.art if field.game_ui != null and field.game_ui.book != null else null
	hold = str(art._e.get("what", "")).trim_prefix("find:") if art != null and art.state != "" else ""


func _make(id: String, s: Dictionary) -> Node3D:
	var n := Node3D.new()
	n.name = "Find_" + id
	add_child(n)
	var at: Vector2 = s.at
	var low := PlotField.height(at.x, at.y)                     # (it stands on the lowest ground under it: nothing hangs in the air)
	for k in 8:
		var q := at + Vector2.from_angle(TAU * k / 8.0) * 0.6
		low = minf(low, PlotField.height(q.x, q.y))
	n.position = Vector3(at.x, maxf(0.0, low), at.y)
	var sea: Vector2 = s["in"]
	n.rotation.y = atan2(sea.x, sea.y)                          # its own z points out to sea
	match id:
		"wreck":
			n.position.y = 0.0
			_wreck(n)
		"chest":
			_chest(n)
		"cave":
			n.position.y = 0.0
			_cave(n)
		"jars":
			_prop(n, "amphora_group", Vector3.ZERO, 20.0, 1.0, Vector3(8, 0, 6))
			_prop(n, "amphora", _foot(n, Vector2(1.3, 0.9), 0.06), 70.0, 1.0, Vector3(0, 0, 84))
			_prop(n, "amphora", _foot(n, Vector2(-1.2, 1.3), 0.06), -30.0, 1.0, Vector3(80, 0, 0))
		"shrine":
			n.add_child(load("res://kit/props/shrines/ShrineStone.glb").instantiate())
		"whale":
			_whale(n)
		"casks":
			for c in [[Vector3(0, 0, 0), 10.0], [Vector3(2.2, 0, 1.1), 70.0], [Vector3(-1.5, 0, 2.0), 130.0], [Vector3(0.9, 0, -2.3), 35.0]]:
				_prop(n, "barrel", c[0] + Vector3(0, 0.05, 0), c[1], 1.25, Vector3(90, 0, 0))
		"timber":
			for c in [[Vector3(0, -0.1, 0), 8.0], [Vector3(2.6, -0.1, 1.4), 50.0], [Vector3(-2.2, -0.1, -1.6), -24.0]]:
				_prop(n, "plank_stack" if c[1] > 40.0 else "log_pile", c[0], c[1], 0.8)
	return n


## A piece of it: a prop of the game's own kit. lean: degrees about its own axes.
func _prop(n: Node3D, id: String, at: Vector3, yaw := 0.0, size := 1.0, lean := Vector3.ZERO) -> Node3D:
	var p := PropKit.add(n, id, at, yaw, "", {}, size)
	if p != null and lean != Vector3.ZERO:
		p.rotation_degrees = Vector3(lean.x, yaw + lean.y, lean.z)
	return p


## A spot beside it, on the ground there (and so much over it).
func _foot(n: Node3D, off: Vector2, over := 0.0) -> Vector3:
	var p := n.transform * Vector3(off.x, 0.0, off.y)
	return Vector3(off.x, PlotField.height(p.x, p.z) - n.position.y + over, off.y)


## A rock: one of the eight of the sea rocks, so wide and so high (metres), in the stone of this land. y: its foot.
func _rock(n: Node3D, k: int, at: Vector3, yaw: float, wide: float, high: float) -> void:
	var inst: Node = load("res://kit/props/rocks/sea_rock_%d.glb" % k).instantiate()
	var mi := MeshInstance3D.new()
	mi.mesh = (inst.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	inst.free()
	var b := mi.mesh.get_aabb()
	var w := maxf(b.size.x, b.size.z)
	mi.scale = Vector3(wide / w, high / maxf(b.size.y, 0.01), wide / w)
	mi.position = at - Vector3(0, b.position.y * mi.scale.y, 0)
	mi.rotation_degrees.y = yaw
	mi.material_override = field.get_parent()._sea_rock_mat()
	n.add_child(mi)


func _mat(name_: String, col: Color, rough := 0.9) -> StandardMaterial3D:
	if not _mats.has(name_):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = rough
		_mats[name_] = m
	return _mats[name_]


func _put(n: Node3D, mb: MeshBuilder, mats: Dictionary) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mb.commit(mats)
	n.add_child(mi)
	return mi


## The ribs of a boat on the rocks, leaning on her side, some of her load beside her.
func _wreck(n: Node3D) -> void:
	_prop(n, "boat_frame", Vector3(0, -0.7, 1.5), 62.0, 1.15, Vector3(0, 0, 24))
	_rock(n, 3, Vector3(-3.4, -1.2, -0.4), 40.0, 3.4, 2.3)
	_rock(n, 5, Vector3(3.6, -1.2, 3.4), 110.0, 2.6, 1.8)
	_prop(n, "crate", Vector3(3.2, -0.1, -0.6), 25.0, 1.0, Vector3(14, 0, 9))
	_prop(n, "crate", Vector3(-1.2, -0.15, 4.0), 70.0, 1.0, Vector3(-10, 0, 16))


func _chest(n: Node3D) -> void:
	var wood := Color(0.33, 0.21, 0.12)
	var iron := Color(0.20, 0.18, 0.17)
	var mb := MeshBuilder.new()
	mb.box("wood", Vector3(0, 0.27, 0), Vector3(1.05, 0.54, 0.62))
	for k in 6:                                                # the lid, arched
		var a0 := PI * k / 6.0
		var a1 := PI * (k + 1) / 6.0
		var p := [Vector3(-0.53, 0.54 + sin(a0) * 0.24, cos(a0) * 0.31), Vector3(0.53, 0.54 + sin(a0) * 0.24, cos(a0) * 0.31), Vector3(0.53, 0.54 + sin(a1) * 0.24, cos(a1) * 0.31), Vector3(-0.53, 0.54 + sin(a1) * 0.24, cos(a1) * 0.31)]
		mb.quad("wood", p[0], p[1], p[2], p[3], Vector3(0, sin((a0 + a1) * 0.5), cos((a0 + a1) * 0.5)))
		for side: float in [-0.53, 0.53]:
			mb.tri("wood", Vector3(side, 0.54, 0), Vector3(side, p[0].y, p[0].z), Vector3(side, p[2].y, p[2].z), Vector3(signf(side), 0, 0))
	for x: float in [-0.36, 0.36]:                             # two iron bands, and a lock
		mb.box("iron", Vector3(x, 0.27, 0), Vector3(0.07, 0.56, 0.66))
		for k in 6:
			var a := PI * (k + 0.5) / 6.0
			mb.box("iron", Vector3(x, 0.54 + sin(a) * 0.245, cos(a) * 0.315), Vector3(0.07, 0.17, 0.03), Basis(Vector3.RIGHT, a * -1.0))
	mb.box("iron", Vector3(0, 0.5, 0.33), Vector3(0.16, 0.18, 0.05))
	var mi := _put(n, mb, {"wood": _mat("wood", wood), "iron": _mat("iron", iron, 0.55)})
	mi.rotation_degrees = Vector3(-7, 24, 5)
	mi.position.y = -0.06
	_rock(n, 2, Vector3(-1.5, -0.35, -0.6), 30.0, 1.5, 1.0)


## A dark mouth at the foot of the cliff, rocks about it.
func _cave(n: Node3D) -> void:
	var mb := MeshBuilder.new()
	var rim := []
	for k in 13:
		var a := PI * k / 12.0
		rim.append(Vector3(-cos(a) * (3.9 + 0.25 * sin(k * 2.3)), -1.0 + sin(a) * (6.3 + 0.35 * sin(k * 1.7)), 0.0))
	for k in 12:                                               # the hole, and its sides, darker the deeper
		mb.tri("dark", Vector3(0, -1.0, -0.6), rim[k], rim[k + 1], Vector3(0, 0, 1))
	_put(n, mb, {"dark": _mat("dark", Color(0.018, 0.022, 0.028), 1.0)}).position = Vector3(0, 0, 1.9)
	for r in [[1, Vector3(-4.3, -1.5, 2.0), 20.0, 4.6, 5.0], [4, Vector3(4.4, -1.5, 1.8), 200.0, 4.8, 4.6], [6, Vector3(-3.5, 2.4, 1.2), 80.0, 4.0, 3.0], [7, Vector3(3.5, 2.2, 1.2), 150.0, 4.2, 3.2],
			[2, Vector3(-1.3, 3.9, 1.1), 10.0, 4.4, 2.6], [5, Vector3(1.6, 3.9, 1.0), 95.0, 4.2, 2.8], [3, Vector3(3.2, -1.3, 5.0), 50.0, 2.4, 1.9]]:
		_rock(n, r[0], r[1], r[2], r[3], r[4])


## Her back, a small fin far behind, and her tail; and the breath she blows.
func _whale(n: Node3D) -> void:
	var b := Node3D.new()
	b.name = "Body"
	b.scale = Vector3.ONE * 1.25
	n.add_child(b)
	var mb := MeshBuilder.new()
	var rings := []
	var bend := func(z: float) -> float: return -0.042 * (z - 0.5) * (z - 0.5)      # her back is arched: nose and tail lie under the water
	for k in 15:                                               # from her nose (z = 7) to the root of her tail (z = -7)
		var u := k / 14.0
		var r := 1.25 * pow(sin(PI * clampf(u * 0.86 + 0.07, 0.0, 1.0)), 0.75) * (1.0 - 0.45 * u)
		var ring := []
		for j in 13:
			var a := TAU * j / 12.0
			ring.append(Vector3(cos(a) * r, sin(a) * r * 0.9 + bend.call(7.0 - 14.0 * u), 7.0 - 14.0 * u))
		rings.append(ring)
	var mid := func(k: int) -> Vector3: return Vector3(0, bend.call(7.0 - k), 7.0 - k)
	for k in 14:
		for j in 12:
			var q := [rings[k][j], rings[k][j + 1], rings[k + 1][j + 1], rings[k + 1][j]]
			var N := []
			for i in 4:                                            # (straight out from her own middle there)
				N.append((q[i] - (mid.call(k if i < 2 else k + 1) as Vector3)).normalized())
			mb.tri3("skin", q[0], q[1], q[2], N[0], N[1], N[2])
			mb.tri3("skin", q[0], q[2], q[3], N[0], N[2], N[3])
	var back := bend.call(-2.2) as float + 0.75
	mb.tri("skin", Vector3(0, back, -1.9), Vector3(0, back + 0.34, -2.9), Vector3(0, back - 0.25, -3.1), Vector3(1, 0, 0))      # the fin
	mb.tri("skin", Vector3(0, back, -1.9), Vector3(0, back - 0.25, -3.1), Vector3(0, back + 0.34, -2.9), Vector3(-1, 0, 0))
	for side: float in [-1.0, 1.0]:                            # the tail
		for up: float in [1.0, -1.0]:
			var low: float = bend.call(-6.8)
			mb.tri("skin", Vector3(0, low, -6.6), Vector3(side * 2.1, low - 0.1, -8.4), Vector3(0, low - 0.1, -7.9), Vector3(0, up, 0))
	var skin := _mat("skin", Color(0.13, 0.16, 0.19), 0.35)
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	_put(b, mb, {"skin": skin})
	var blow := CPUParticles3D.new()
	blow.name = "Blow"
	blow.amount = 40
	blow.lifetime = 1.6
	blow.one_shot = true
	blow.explosiveness = 0.7
	blow.emitting = false
	blow.direction = Vector3.UP
	blow.spread = 9.0
	blow.initial_velocity_min = 4.0
	blow.initial_velocity_max = 6.5
	blow.gravity = Vector3(0, -5.0, 0)
	blow.scale_amount_min = 0.5
	blow.scale_amount_max = 1.1
	var puff := QuadMesh.new()
	puff.size = Vector2(0.7, 0.7)
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.93, 0.96, 0.98, 0.20)
	m.albedo_texture = _soft()
	puff.material = m
	blow.mesh = puff
	blow.position = Vector3(0, 1.0, 4.6)
	b.add_child(blow)


static func _soft() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 32
	t.height = 32
	return t


## What floats rides the sea. The whale: up for a third of the time, her back arching over, and under for the rest, a little way on each time.
func _ride(id: String, n: Node3D) -> void:
	var at: Vector2 = Finds.spots()[id].at
	var every := float(Finds.cfg.whale.every)
	var round_ := floorf(Sea.now() / every)
	if id == "whale":                                          # (each time a little way on)
		at += Vector2(sin(round_ * 2.4), cos(round_ * 2.4)) * float(Finds.cfg.whale.roams)
	var sea = field.get_parent().get("valley_sea") if field.get_parent() != null else null
	var y: float = sea.height_at(at) if sea != null and not still else 0.0
	if id != "whale":
		n.position.y = y
		n.rotation.z = sin(Sea.now() * 0.9) * 0.05
		return
	var t := fposmod(Sea.now(), every) / every                  # she comes up at 0.1, goes down by 0.45
	if hold == id:
		t = 0.27
	var b: Node3D = n.get_node("Body")
	var up := sin(PI * clampf((t - 0.1) / 0.35, 0.0, 1.0))
	n.position = Vector3(at.x, y, at.y)
	n.rotation.y = round_ * 2.4 + 0.8
	b.position = Vector3(0, lerpf(-5.5, -0.15, up), (t - 0.27) * every * 1.1)
	b.rotation.x = lerpf(-0.22, 0.26, clampf((t - 0.1) / 0.35, 0.0, 1.0))
	b.visible = up > 0.0
	var blow: CPUParticles3D = b.get_node("Blow")
	if t > 0.17 and t < 0.22 and not blow.emitting and int(n.get_meta(&"blew", -1)) != int(round_):
		n.set_meta(&"blew", int(round_))
		blow.restart()
		blow.emitting = true
