class_name HoistShow
extends RefCounted
## T3-hoist (27 Dec 2026): draws a leudo's load on its boards, the hoist at a pier, and the men aboard the boats that carry goods while these lie tied
## up. scripts/hoist.gd says where everything is at any moment; here it is only put there. One for each such boat, kept on it as the meta "hoist";
## field_harbour.gd asks for berth() or sea() once a frame, and Late (below) does it once the sea has lifted and tipped the boat. A boat out of the picture costs a look at where it is. The man at the tiller and the one at
## the rope under sail are sailing_boat.gd's; the third man of a leudo is drawn from here, at sea too. They belong to no family of the town.

const CrewPlay := preload("res://kit/props/bigboats/crew_play.gd")
const FAR := 60.0                                          # seconds a day's rest clock is spread over

static var all := false                                    # work on every boat, seen or not (for checks)
static var _files := []
static var _held := []
static var _parts := {}                                    # meshes and materials, made when first needed

var boat: Node3D
var kind := ""
var who := 0
var own := 0.0
var off := []                                              # groups that come off, and that go on: [{"g": Hoist.groups' entry, "node", "ring": its ring, "legs"}]
var put_on := []
var _sig := {"off": "", "on": ""}
var _asked := {}
var plan := {}
var _plan_for := []
var place := {}                                            # where on the pier: {"edge", "shift", "y": the deck's height, "side"}; empty = there is no hoist here
var mate: MeshInstance3D
var guide: MeshInstance3D
var hand: MeshInstance3D
var helm: MeshInstance3D
var sitter: MeshInstance3D
var plank: MeshInstance3D
var _rig := {}                                             # the hoist's own things: "fall", "strop", "line": 3 ropes, "block", "hook", "coil"
var _live := false                                         # is a lift shown as it goes (not in a fast game)
var _step := []                                            # the lift last shown
var _seen := false
var _done := -1
var mate_at := 0                                           # the group the mate stands behind
var _run := 0.0
var _sits := false
var walk := {}                                             # Hoist.walks at this berth; empty = nobody goes ashore
var walker := {}                                           # where he is on his way in this frame: {"at", "dir", "metres"}; empty = he does not walk now
var _came := false
var sits_at := Vector3.INF                                 # where he is, in the boat's frame, while he gets up from the tiller or sits down (for the checks)
var _moved := false                                        # the man at the tiller has been taken from his place there
var _out_way := false                                      # he went back aboard: he has the way over the deck still before him when the boat leaves
var _next := {}                                            # the berth the boat comes to: {"at", "side"}: looked at once, just before it is there

var stays := []                                            # boards still aboard that the rules have delivered already
var _ropes_off := []                                       # rails whose rope is unhooked for the plank
var _rope_for := []
var _pace := 0.0                                           # the game's speed this berth's show is played at: its clock is the game's seconds divided by it, so that
var _last := -INF                                          # nobody hurries; another speed in the middle of it, and lifts are no longer shown, only over

var below := []                                            # the others under way: up from below deck in the morning, or down again: [{"at", "dir"}]
var mouth: Node3D                                          # the way out of below deck, open while somebody goes through it
var _ways := []                                            # who goes which way (_who_goes)
var _ways_for := []
var _all_up := 0.0                                         # seconds until all of them are at their places
var _sitting := false                                      # the third man sits, the tartana's hand sits: settled while nobody looked
var _hand_sits := false
var _side := 0.0                                           # the side the hoist's block hangs on: 1 port, -1 starboard
var _side_t := 0.0

static var crews := []                                     # the men under way on foot, for MoversView, which draws them and empties this


## T3-hoist (28 Dec 2026): the sea lifts and tips the boats after the town has put them in their places (main.gd: its process_priority is 1). Blocks, ropes,
## loads, the plank and the men on deck go where the boat then is, so they are drawn after that, and before MoversView draws those who walk.
class Late extends Node:
	const TURN := 2
	var asked: Array[Callable] = []

	func _init() -> void:
		name = "HoistLate"
		process_priority = TURN

	func _process(_delta: float) -> void:
		var now := asked
		asked = []
		for c in now:
			if c.is_valid():                                      # (a boat taken away in this frame takes its show with it)
				c.call()


static func of(node: Node3D, key: String) -> HoistShow:
	if node.has_meta(&"hoist"):
		return node.get_meta(&"hoist")
	if not node.has_meta(&"big_boat"):
		return null
	var h := HoistShow.new()
	h.boat = node
	h.kind = str(node.get_meta(&"big_boat"))
	h.who = hash(key)                                        # (as SailingBoat.of: the same men, in the same clothes)
	h.own = float(posmod(h.who, 997)) / 997.0
	h._sits = posmod(h.who / 7, 3) == 0
	node.set_meta(&"hoist", h)
	if _files.is_empty():
		_files = [HoistMan.FILE, CrewPlay.FILE, "res://kit/people/man_c.webp", "res://kit/people/man_n.webp"]
		for p: String in _files:
			ResourceLoader.load_threaded_request(p)
	return h


## The men's files are read beside the game (as sailing_boat.gd does). Are they in?
static func _read() -> bool:
	if _held.size() == _files.size():
		return true
	for p: String in _files:
		if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
	for p: String in _files:
		_held.append(ResourceLoader.load_threaded_get(p) if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_LOADED else load(p))
	return true


# ---------------------------------------------------------------- meshes and materials

static func _made(what: String):
	if _parts.has(what):
		return _parts[what]
	var r
	match what:
		"rope", "thin":
			var LC: Dictionary = HarbourMaster.cfg.line if not HarbourMaster.cfg.is_empty() else JSON.parse_string(FileAccess.get_file_as_string("res://data/mooring.json")).line
			r = ShaderMaterial.new()
			r.shader = load("res://shaders/hoist_rope.gdshader")
			r.set_shader_parameter("colour", Color(LC.colour[0], LC.colour[1], LC.colour[2]))
			r.set_shader_parameter("thick", float(Hoist.cfg[what]))
			r.set_shader_parameter("twist", load("res://kit/props/bigboats/sail_c.webp"))
			r.set_shader_parameter("gone", Vector2(Hoist.cfg.fades[0], Hoist.cfg.fades[1]))
		"strip":                                              # one metre of rope along z that hangs down by one metre
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var n := 10
			for i in n + 1:
				var u := float(i) / n
				for e: float in [-1.0, 1.0]:
					st.set_normal(Vector3(0, -4.0 * (1.0 - 2.0 * u), 1.0))
					st.set_uv(Vector2(e, u))
					st.add_vertex(Vector3(0, -4.0 * u * (1.0 - u), u))
			for i in n:
				for q in [0, 1, 2, 2, 1, 3]:
					st.add_index(i * 2 + q)
			r = st.commit()
		"wood", "iron", "elm", "coil":
			r = StandardMaterial3D.new()
			r.albedo_color = _look_of(what)
			r.roughness = 0.9
			r.vertex_color_use_as_albedo = what == "wood"
			r.vertex_color_is_srgb = true
		"board":
			r = _board()
		"ring":
			r = TorusMesh.new()
			r.inner_radius = 0.045
			r.outer_radius = 0.075
			r.rings = 14
			r.ring_segments = 6
			r.material = _made("iron")
		"coil_mesh":
			r = TorusMesh.new()
			r.inner_radius = 0.13
			r.outer_radius = 0.25
			r.rings = 18
			r.ring_segments = 6
			r.material = _made("coil")
		"dark":                                               # what one sees of below deck: nothing
			r = StandardMaterial3D.new()
			r.albedo_color = _look_of(what)
			r.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			r.cull_mode = BaseMaterial3D.CULL_DISABLED
		"plank":                                              # one metre long, on z; its cleats every so often
			var pt := SurfaceTool.new()
			pt.begin(Mesh.PRIMITIVE_TRIANGLES)
			var P: Dictionary = Hoist.cfg.walk.plank
			for e: float in [-0.5, 0.5]:
				_box(pt, Vector3(e * float(P.wide) * 0.5, float(P.thick) * 0.5, 0.5), Vector3(float(P.wide) * 0.49, P.thick, 1.0), Color(1, 1, 1) * (1.0 + e * 0.1))
			for i in 7:
				_box(pt, Vector3(0, float(P.thick) + 0.008, 0.1 + i * 0.133), Vector3(float(P.wide) - 0.06, 0.02, 0.014), Color(0.72, 0.72, 0.72))
			pt.set_material(_made("wood"))
			r = pt.commit()
		"nothing":
			r = ShaderMaterial.new()
			r.shader = Shader.new()
			r.shader.code = "shader_type spatial;\nvoid fragment() { discard; }"
		"block":
			r = SphereMesh.new()
			r.radius = 0.12
			r.height = 0.30
			r.radial_segments = 10
			r.rings = 5
			r.material = _made("elm")
		"hook":
			r = _hook()
	_parts[what] = r
	return r


static func _look_of(what: String) -> Color:
	var c: Array = Hoist.cfg.looks[what]
	return Color(c[0], c[1], c[2])


## Four planks on two bearers.
static func _board() -> ArrayMesh:
	var B: Array = Hoist.cfg.board
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var w: float = B[0] / 4.0
		var c: float = [0.92, 1.05, 0.86, 0.99][i]
		_box(st, Vector3((i - 1.5) * w, B[2] * 0.75, 0.0), Vector3(w - 0.012, B[2] * 0.5, B[1] - 0.02 * (i % 2)), Color(c, c, c))
	for z: float in [-0.32, 0.32]:
		_box(st, Vector3(0, B[2] * 0.25, z * B[1]), Vector3(B[0] - 0.04, B[2] * 0.5, 0.09), Color(0.7, 0.7, 0.7))
	st.set_material(_made("wood"))
	return st.commit()


static func _box(st: SurfaceTool, at: Vector3, size: Vector3, c: Color) -> void:
	for n: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
		var a := Vector3(n.y, n.z, n.x)
		var b := n.cross(a)
		var q := []
		for e in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
			q.append(at + (n + a * e[0] + b * e[1]) * size * 0.5)
		for i in [0, 2, 1, 0, 3, 2]:
			st.set_color(c)
			st.set_normal(n)
			st.add_vertex(q[i])


## A small iron hook, its bend at the ring's height, its eye above.
static func _hook() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := [Vector3(0, 0.27, 0), Vector3(0, 0.12, 0)]
	for i in 7:
		var a := deg_to_rad(60.0 - 45.0 * i)
		p.append(Vector3(cos(a) * 0.07 + 0.0, 0.03 + sin(a) * 0.07, 0))
	for i in p.size() - 1:
		BigBoats._log(st, p[i], p[i + 1], 0.017, 0.017, 6)
	st.set_material(_made("iron"))
	return st.commit()


static func _rope(to: Node3D, thick: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = _made("strip")
	m.material_override = _made(thick)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = float(Hoist.cfg.fades[1]) + 5.0
	m.set_meta(&"not_hull", true)
	to.add_child(m)
	return m


## Lays a rope from a to b (in the world), hanging `sag` metres at its middle.
static func _lay(m: MeshInstance3D, a: Vector3, b: Vector3, sag := 0.0) -> void:
	var z := b - a
	var long := z.length()
	m.visible = long > 0.01
	if not m.visible:
		return
	var y := Vector3.UP - z * (z.y / (long * long))          # (the part of "down" that is across the rope)
	if y.length() < 0.05:
		y = z.cross(Vector3.RIGHT)
	y = y.normalized()
	var x := y.cross(z).normalized()
	m.global_transform = Transform3D(Basis(x, y * maxf(sag, 0.004), z), a)
	m.set_instance_shader_parameter(&"long", long)


# ---------------------------------------------------------------- the load

## What a leudo has aboard (Hoist.groups) as nodes on it. which: "off" what it came with, "on" what it is to take. Gives back whether it was drawn anew.
## turns: what it took on at one pier it puts down at the next: the same boards stay where they are.
func stow(which: String, cargo: Dictionary, most := 4, turns := true) -> bool:
	var asked := hash([cargo, most])
	if asked == int(_asked.get(which, 0)):
		return false
	_asked[which] = asked
	var gs := Hoist.groups(cargo, most)
	var sig := ",".join(gs.map(func(g): return str(g.good)))
	if sig == _sig[which]:
		return false
	var other := "on" if which == "off" else "off"
	if turns and sig != "" and _sig[which] == "" and _sig[other] == sig:
		var was := off
		off = put_on
		put_on = was
		_sig[which] = sig
		_sig[other] = ""
		_asked[other] = hash([{}, most])
		_plan_for = []
		return false
	_sig[which] = sig
	var list: Array = off if which == "off" else put_on
	for e in list:
		if is_instance_valid(e.node):
			if str(e.get("is", "")) == "pier":
				_leave(e.node)
			elif _seen and e.node.visible and gs.is_empty():       # there was no time for it in a fast game: it goes when nobody looks
				stays.append(e.node)
			else:
				(e.node as Node).queue_free()
	list.clear()
	for k in gs.size():
		list.append(_group(gs[k], k))
	_done = -1
	_plan_for = []
	return true


func _group(g: Dictionary, k: int) -> Dictionary:
	var n := Node3D.new()
	n.name = "Load_%s" % g.good
	n.set_meta(&"not_hull", true)
	boat.add_child(n)
	var b := MeshInstance3D.new()
	b.mesh = _made("board")
	n.add_child(b)
	var up: float = Hoist.cfg.board[2]
	for i in g.places.size():
		var p: Array = g.places[i]
		var cols := {}
		for slot in g.colours:
			cols[slot] = Color(g.colours[slot][0], g.colours[slot][1], g.colours[slot][2])
		var little := fposmod(own * 37.0 + k * 0.37 + i * 0.61, 1.0) - 0.5       # (no two boards are stowed quite alike)
		PropKit.add(n, str(g.prop), Vector3(p[0], float(p[1]) + up, p[2]), float(p[3]) + little * 7.0, str(g.variant), cols, float(g.scale) * (1.0 + little * 0.04))
	# the sling: from each corner up the load's side, over its edge and to the ring
	var B: Array = Hoist.cfg.board
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var high := float(g.box[1]) + up + 0.05
	var over: Array = g.get("over", [float(g.box[1]) * 0.93, float(g.box[0]) * 0.80, float(g.box[2]) * 0.60])
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var p := [Vector3(x * B[0] * 0.46, 0.0, z * B[1] * 0.40), Vector3(x * (float(g.box[0]) + 0.015), up + float(over[0]), z * (float(over[3] if over.size() > 3 else g.box[2] * 0.72) + 0.01)), Vector3(x * float(over[1]), up + float(g.box[1]) + 0.02, z * float(over[2])), Vector3(0, high, 0)]
			for i in 3:
				var w: Vector3 = (p[i + 1] as Vector3) - p[i]
				for q in [[0, -1.0], [0, 1.0], [1, -1.0], [1, -1.0], [0, 1.0], [1, 1.0]]:
					st.set_normal(w.normalized())
					st.set_uv(Vector2(q[1], w.length() * q[0]))
					st.set_uv2(Vector2(1.0 if i == 2 and q[0] == 1 else 0.0, 0.0))
					st.add_vertex(p[i + q[0]])
	var legs := MeshInstance3D.new()
	legs.mesh = st.commit()
	legs.material_override = _made("thin")
	legs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	legs.visibility_range_end = float(Hoist.cfg.fades[1]) + 5.0
	legs.extra_cull_margin = 0.6
	n.add_child(legs)
	var r := MeshInstance3D.new()
	r.mesh = _made("ring")
	r.position.y = high
	r.visibility_range_end = float(Hoist.cfg.ring_seen)
	n.add_child(r)
	var out := {"g": g, "node": n, "ring": r, "legs": legs, "high": high, "is": "", "k": k}
	_aboard(out)
	return out


func _aboard(e: Dictionary) -> void:
	if e.is == "boat":
		return
	e.is = "boat"
	var a: Array = Hoist.cfg.aboard[e.k]
	(e.node as Node3D).top_level = false
	(e.node as Node3D).transform = Transform3D(Basis(Vector3.UP, _askew(e.k)), Vector3(a[0], Hoist.cfg.hatch, a[1]))
	_ring(e, e.high)


func _askew(k: int) -> float:
	return deg_to_rad((fposmod(own * 53.0 + k * 0.71, 1.0) - 0.5) * 7.0)


func _on_pier(e: Dictionary, j: int, base: Transform3D) -> void:
	if e.is == "pier":
		return
	e.is = "pier"
	(e.node as Node3D).top_level = true
	(e.node as Node3D).global_transform = Transform3D(base.basis * Basis(Vector3.UP, _askew(j + 5)), base * _landing(j))
	_ring(e, e.high)


func _ring(e: Dictionary, y: float) -> void:
	(e.ring as Node3D).position.y = y
	(e.legs as GeometryInstance3D).set_instance_shader_parameter(&"ring", y - float(e.high))


## A load on the pier whose boat is gone: it is fetched when nobody looks (tidy()).
func _leave(n: Node3D) -> void:
	var to := boat.get_parent()
	var t := n.global_transform
	boat.remove_child(n)
	to.add_child(n)
	n.global_transform = t
	n.add_to_group(&"hoist_left")


## Looked at now and then: what stands on the piers and may go. It stays as long as somebody may be looking at it; at the latest the next load that comes
## down on the same spot takes its place (_make_plan).
static func tidy(tree: SceneTree, planes: Array, dark: bool) -> void:
	for n: Node3D in tree.get_nodes_in_group(&"hoist_left"):
		var out := planes.is_empty() or dark
		for p: Plane in planes:
			out = out or p.distance_to(n.global_position) > float(Hoist.cfg.left)
		if out:
			n.queue_free()


# ---------------------------------------------------------------- where it lies

## The place of load j in the row on the pier (its board's underside), in the frame of the boat as it lies there.
func _landing(j: int) -> Vector3:
	return Vector3(place.edge + place.side * float(Hoist.cfg["in"]), place.y, Hoist.row(j, plan.row, place.side, place.shift))


## Which side the pier is on and how far off, and where the row fits. base: the boat as it lies; feet: the town's FootWays.
func _look_round(base: Transform3D, n: int, feet) -> void:
	place = {}
	feet.look()
	var C := Hoist.cfg
	var deck := func(p: Vector2) -> bool:
		var w := base * Vector3(p.x, 0.0, p.y)
		return feet._on_deck(Vector2(w.x, w.z))
	for side: float in [1.0, -1.0]:
		for z: float in [float(C.block[2]), 1.0, 4.5, -0.5]:
			var x := float(C.edge[0])
			while x < float(C.edge[1]) and not deck.call(Vector2(side * x, z)):
				x += 0.05
			if x >= float(C.edge[1]) or x < float(C.edge[0]) + 0.01:
				continue
			for m in range(n, 0, -1):
				var s := Hoist.fit(m, side * x, deck)
				if s != INF:
					if place.is_empty() or m > int(place.n):
						place = {"edge": side * x, "side": side, "shift": s, "n": m, "y": float(PlotField.harbour_cfg().deck_above_water)}
					break
			break
	# a short pier: fewer loads, if there is room for the plank then; without one nobody could get to the pier, so there is no hoist here
	while not place.is_empty() and not _plank_fits(deck):
		var m := int(place.n) - 1
		var s := Hoist.fit(m, place.edge, deck) if m > 0 else INF
		if s == INF:
			place = {}
		else:
			place.n = m
			place.shift = s


## Where the plank lies: beside the shrouds, further aft if the loads reach there, where there is deck under it and under his way to the loads.
func _plank_fits(deck: Callable) -> bool:
	var C := Hoist.cfg
	var P: Dictionary = C.walk.plank
	var side: float = place.side
	var low := INF
	for j in int(place.n):
		low = minf(low, Hoist.row(j, int(place.n), side, place.shift))
	var z := minf(float(P.z), low - float(P.clear))
	var way := float(C["in"]) + float(C.behind) + float(C.walk.off)
	for i in 5:
		var ok := z > float(P.z) - float(P.aft)
		for q in [[float(P.out), z - 0.2], [float(P.out), z + 0.2], [way, z], [way + 0.2, (z + low) * 0.5]]:
			ok = ok and deck.call(Vector2(place.edge + side * float(q[0]), float(q[1])))
		if ok:
			place["plank"] = z
			return true
		z -= 0.3
	return false


## Is it in the picture, and near enough? planes, eye: the camera's.
func sees(at: Vector3, planes: Array, eye: Vector3) -> bool:
	if all:
		return true
	if at.distance_to(eye) > float(Hoist.cfg.seen):
		return false
	for p: Plane in planes:
		if p.distance_to(at) > float(Hoist.cfg.margin):
			return false
	return not planes.is_empty()


# ---------------------------------------------------------------- at sea

## Under way: everything aboard, the third man of a leudo at the hatch. crew: SailingBoat.rule.aboard.
## more: "gone": seconds of the game's day since it left its berth, "left": until it is at the next one, "next": how it will lie there, "feet": as in
## berth(), "fast": the game's speed.
func sea(base: Transform3D, crew: bool, planes: Array, eye: Vector3, more := {}) -> void:
	_begin()
	_sea(base, crew, planes, eye, more)
	_fades(sees(base.origin, planes, eye))


func _sea(base: Transform3D, crew: bool, planes: Array, eye: Vector3, more: Dictionary) -> void:
	if _done != -2:
		_done = -2
		plan = {}
		_plan_for = []
		_live = false
		_step = []
		for e in off + put_on:
			if e.is != "pier":
				_aboard(e)
		_hoist_away()
		_shut()
		for m in [guide, hand, helm]:
			if m != null:
				m.visible = false
	if plank != null and plank.visible:                        # it is drawn in as the boat goes
		_push_plank(1.0 - float(more.get("gone", INF)) / maxf(1.0, _pace) / float(Hoist.cfg.walk.pushed), base)
	if kind != "leudo":
		return
	var now := crew and sees(base.origin, planes, eye)
	if not now:
		_seen = false
		_all_right()
		if mate != null:
			mate.visible = false
		if sitter != null:
			sitter.visible = false
		_hoist_away()
		return
	if not _read():
		return
	_over_deck(more, eye)
	if not _seen:                                             # (he changes his place only when nobody sees it)
		_settle()
		_seen = true
		if not off.is_empty() or not put_on.is_empty():
			mate_at = 0
	_rigged(_next.get("side", 0.0), eye)
	_third(_sitting)


## Nobody has seen the boat until now: whoever may sit, sits.
func _settle() -> void:
	_sitting = kind == "leudo" and _sits and off.is_empty() and put_on.is_empty() and stays.is_empty()
	_hand_sits = CrewPlay.can_sit(kind) and posmod(who, 3) != 0
	_side_t = -INF


## The hoist when there is nothing to lift: block and empty hook hang under the mast's head, at sea too, and are brought over to the side of the next pier.
func _rigged(side: float, eye: Vector3) -> void:
	_ready_rig()
	if side == 0.0:
		side = _side if _side != 0.0 else 1.0
	_side = side if _side_t == -INF else move_toward(_side, side, absf(SailingBoat.clock - _side_t) * 2.0 / float(Hoist.cfg.turns))
	_side_t = SailingBoat.clock
	var near := boat.global_position.distance_to(eye) < float(Hoist.cfg.rigged) or all
	for k in _rig:
		(_rig[k] as Node3D).visible = near and k in ["fall", "strop", "block", "hook"]
	if near:
		var b := boat.global_transform * Vector3(float(Hoist.cfg.block[0]) * _side, Hoist.cfg.block[1], Hoist.cfg.block[2])
		_hangs(b, b + Vector3.DOWN * float(Hoist.cfg.stowed), boat.global_transform)   # (the hook hangs straight down, however the boat leans)


## Nobody looks: what is aboard is what the rules say.
func _all_right() -> void:
	for n in stays:
		if is_instance_valid(n):
			n.queue_free()
	stays.clear()
	if off.is_empty():
		for e in put_on:
			if e.is == "boat":
				e.node.visible = true


## The man at the tiller on his way over the deck: back from the pier when the boat has just left it, and to where the plank will be when it is all but there.
func _over_deck(more: Dictionary, eye: Vector3) -> void:
	walker = {}
	sits_at = Vector3.INF
	if more.is_empty() or float(more.fast) > float(Hoist.cfg.fast):
		_out_way = false
		_at_tiller(-1.0, Vector2.ZERO)
		return
	var v := float(Hoist.cfg.walk.speed) / (float(more.fast) if float(more.fast) > 0.5 else maxf(1.0, _pace))   # (a second of the game's day is short in a fast game)
	var way: PackedVector3Array
	var d := 0.0
	var sit := float(Hoist.cfg.walk.sits) * float(Hoist.cfg.walk.speed)      # (his sitting down, counted as metres of his way)
	if _out_way and not place.is_empty():
		way = Hoist.deck_way(place.side)
		d = Hoist.metres(way) - float(more.gone) * v
		if d <= -sit:
			_out_way = false
	if not _out_way and float(more.left) * v < float(Hoist.cfg.walk.before) and more.feet != null and off.size() + put_on.size() > 0:   # (an empty boat has no hoist: nobody goes ashore)
		var N: Transform3D = more.next
		if _next.is_empty() or _next.at != N.origin:
			_look_round(N, 1, more.feet)
			_next = {"at": N.origin, "side": place.get("side", 0.0) if place.has("plank") else 0.0}
		if _next.side != 0.0:
			way = Hoist.deck_way(_next.side)
			d = Hoist.metres(way) - float(more.left) * v
	var b: SailingBoat = boat.get_meta(&"sailing") if boat.has_meta(&"sailing") else null
	var at_helm := way.is_empty() or d <= 0.0
	if b != null and b.helmsman != null:
		b.helmsman.visible = at_helm and b.rule.aboard
	if way.is_empty() or d > 0.0 or d <= -sit or b == null or b.helmsman == null:
		_at_tiller(-1.0, Vector2.ZERO)
	else:                                                     # he turns round and sits down; or gets up and turns to where he goes
		var first := Vector2(way[1].x - way[0].x, way[1].z - way[0].z).normalized()
		_at_tiller(-d / sit, -first if _out_way else first)
	if not at_helm:
		var S := Hoist.along(way, d)
		var back: bool = _out_way
		_walks(boat.global_transform * (S.at as Vector3), boat.global_basis * Vector3(S.dir.x, 0, S.dir.y) * (-1.0 if back else 1.0), -d if back else d, 0, S.at)


## The man at the tiller between standing and sitting: u = 0 he stands where his walk ends, facing `faces` (in the boat's frame), 1 he sits with the tiller
## in his hand; below 0: he sits there as sailing_boat.gd has him. He sits down as the tartana's man does, whose seat is put where this one's is.
func _at_tiller(u: float, faces: Vector2) -> void:
	var b: SailingBoat = boat.get_meta(&"sailing") if boat.has_meta(&"sailing") else null
	if b == null or b.helmsman == null:
		return
	var him := b.helmsman
	var home := CrewPlay.station(kind, "tiller")
	if u < 0.0:
		if _moved:
			_moved = false
			him.transform = home
			CrewPlay.steer(him, b.rule.tiller, SailingBoat.clock + b._own * 19.0)
		return
	_moved = true
	_sit_at_tiller(him, u, faces, b.rule.tiller)


func _sit_at_tiller(him: MeshInstance3D, u: float, faces: Vector2, tiller: float) -> void:
	var home := CrewPlay.station(kind, "tiller")
	var c: Dictionary = CrewPlay.crew().boats.tartana.clips.sit_down
	var turns := float(Hoist.cfg.walk.turns)
	var m := CrewPlay.moment(c, float(c.length) * smoothstep(-0.12, 1.12, u))
	var edge: Array = CrewPlay.crew().boats.tartana.hatch_edge
	var seat: Array = CrewPlay.crew().boats[kind].tiller.seat
	var mine := Transform3D(Basis.IDENTITY, Vector3(seat[0] - edge[0] + float(Hoist.cfg.seat.over), 0.0, seat[2] - edge[2]))
	var stands := Vector3(Hoist.cfg.seat.stands[0], 0.0, Hoist.cfg.seat.stands[1])                 # (where the middle of him is as that movement begins)
	var turn := Basis(Vector3.UP, atan2(faces.x, faces.y) * (1.0 - smoothstep(0.0, turns, u)))
	him.transform = home * mine * Transform3D(turn, stands - turn * stands)
	sits_at = him.transform * stands
	var s: Dictionary = CrewPlay.crew().steer                 # at the end into the pose he steers in
	var k := smoothstep(0.80, 1.0, u)
	var n: int = s.angles.size()
	var a := clampf(inverse_lerp(float(s.angles[0]), float(s.angles[-1]), tiller), 0.0, 1.0) * (n - 1)
	var i := mini(int(a), n - 2)
	if k <= 0.0:
		CrewPlay.set_moment(him, m[0], m[1])
	else:
		var two := CrewPlay._two(m[0], m[1])
		# (the places of the one pose are counted from another spot than those of the other: his node goes from there to here with them)
		him.transform = him.transform.interpolate_with(home, k)
		CrewPlay.set_moment(him, Vector4(two[0], two[1], int(s.first) + i, int(s.first) + i + 1), Vector4(two[2] * (1.0 - k), two[3] * (1.0 - k), (1.0 - a + i) * k, (a - i) * k))


## deck: his spot in the boat's own frame while he is aboard (for the checks).
func _walks(at: Vector3, dir: Vector3, metres: float, which := 0, deck = null) -> void:
	_afoot[which] = crews.size()
	var c := SailingBoat._clothes(who + which)
	var d := Vector2(dir.x, dir.z).normalized()
	if which == 0:
		walker = {"at": at, "dir": d, "metres": metres, "deck": deck}
	else:
		below.append({"at": at, "dir": d, "deck": deck})
	crews.append({"which": which, "kind": "people", "who": "man", "aside": 0.0, "tall": 1.0, "step": own, "look": Color(c.x, c.y, c.z, 0.0), "n": 0,
		"w": {"at": Vector2(at.x, at.z), "y": at.y, "dir": d, "still": false, "walked": metres, "back": false}})


## The way he takes from the plank's inner end to his place behind load j, in the frame of the boat as it lies; the first spot rides with the boat.
func _pier_way(j: int, ride: Transform3D) -> PackedVector3Array:
	var P: Dictionary = Hoist.cfg.walk.plank
	var side: float = place.side
	var st := _landing(j)
	var x: float = st.x + side * float(Hoist.cfg.behind)
	var off_: float = x + side * float(Hoist.cfg.walk.off)
	var z: float = place.plank
	return PackedVector3Array([ride * Vector3(float(P["in"]) * side, float(P.in_y) + float(P.thick), z), Vector3(place.edge + side * float(P.out), place.y + float(P.thick), z),
		Vector3(place.edge + side * (float(P.out) + 0.15), place.y, z), Vector3(off_, place.y, z), Vector3(off_, place.y, st.z), Vector3(x, place.y, st.z)])


## Is he on his way between boat and pier now? Then he walks there, and nobody stands on the pier.
func _to_and_fro(since: float, base: Transform3D, fast: float) -> void:
	if walk.is_empty() or fast > float(Hoist.cfg.fast) or fast != _pace or guide == null:
		return
	var in_: bool = since < walk["in"][1]
	if not in_ and since < walk.out[0]:
		_out_way = false
		return
	var e: Array = walk["in"] if in_ else walk.out
	var ride := base.affine_inverse() * boat.global_transform
	var way := _pier_way(_first_and_last()[0 if in_ else 1], ride)
	if in_ and _up:                                            # in the morning he comes up from below deck first
		var deck := Hoist.up_way(kind, "plank", place.side)
		for i in deck.size() - 1:
			way.insert(i, ride * deck[i])
	var u := clampf((since - e[0]) / maxf(0.01, e[1] - e[0]), 0.0, 1.0)
	_out_way = not in_
	var long := Hoist.metres(way)
	var S := Hoist.along(way, long * (u if in_ else 1.0 - u))
	_walks(base * (S.at as Vector3), base.basis * Vector3(S.dir.x, 0, S.dir.y) * (1.0 if in_ else -1.0), long * u)
	guide.visible = false
	if not _rig.is_empty() and _rig.line.visible:              # he has the hand line with him: it comes down to him at first, and he lets it go at last
		var ends := walker.at + Vector3(walker.dir.x * float(Hoist.cfg.walk.fore), float(Hoist.cfg.walk.hand), walker.dir.y * float(Hoist.cfg.walk.fore)) as Vector3
		var held := smoothstep(0.0, float(Hoist.cfg.walk.lets_go), (since - e[0] - (float(e[1]) - 5.0 if _up else 0.0)) if in_ else float(e[1]) - since)
		_lay(_rig.line, _rig.hook.global_position, (_rig.hook.global_position as Vector3).lerp(ends, held), float(Hoist.cfg.slack[0]) * held)
		for k in ["line2", "line3", "coil"]:
			_rig[k].visible = false


## The load on the pier he goes to first, and the one he leaves last (their numbers in the row).
func _first_and_last() -> Array:
	var a: Dictionary = plan.parts[0]
	var z: Dictionary = plan.parts[-1]
	return [int(a.row) + (int(a.n) - 1 if a.way < 0 else 0), int(z.row) + (int(z.n) - 1 if z.way > 0 else 0)]


## The plank between the boat's deck and the pier while it is pushed out or drawn in: part 1 = it lies there, 0 = it is all aboard.
## It slides along the line on which it lies in the end. base: the boat as it lies or goes, without the swell.
func _push_plank(part: float, base: Transform3D) -> void:
	if part <= 0.0:
		plank.visible = false
		_open_rope(Vector3.INF)
		return
	if not place.has("plank"):
		plank.visible = false
		return
	_lay_plank(base, 1.0 - smoothstep(0.0, 1.0, part))


## Puts the plank with its inner end on the boat's deck and its outer one on the pier; back: this part of its length it is drawn in.
func _lay_plank(base: Transform3D, back: float) -> void:
	var P: Dictionary = Hoist.cfg.walk.plank
	var a := boat.global_transform * Vector3(float(P["in"]) * place.side, float(P.in_y), place.plank)
	var b := base * Vector3(place.edge + place.side * float(P.out), place.y, place.plank)
	var z := b - a
	var x := Vector3.UP.cross(z).normalized()
	plank.global_transform = Transform3D(Basis(x, z.cross(x).normalized(), z), a - z * back)


## The plank from deck to pier: it lies there as long as the boat is tied up. since: seconds since that.
func _plank(base: Transform3D, eye: Vector3, since: float) -> void:
	var there: bool = not walk.is_empty() and base.origin.distance_to(eye) < float(Hoist.cfg.walk.plank.seen)
	if plank == null:
		if not there:
			return
		plank = MeshInstance3D.new()
		plank.mesh = _made("plank")
		plank.set_meta(&"not_hull", true)
		boat.add_child(plank)
		plank.top_level = true
	plank.visible = there
	if not there:
		_open_rope(Vector3.INF)
		return
	if _came and since < float(Hoist.cfg.walk.pushed):
		_push_plank(maxf(0.01, since / float(Hoist.cfg.walk.pushed)), base)
		return
	_lay_plank(base, 0.0)
	if _rope_for != _plan_for:
		_rope_for = _plan_for
		_open_rope(base * Vector3(place.edge, place.y, place.plank))


## Where the plank comes over a pier's edge, the rope of its rail is unhooked between two posts as long as the boat lies there. at: the plank at the
## edge; INF: hooked in again.
func _open_rope(at: Vector3) -> void:
	_hook_in(_ropes_off)
	if at == Vector3.INF:
		_rope_for = []
		return
	for n: Node3D in boat.get_tree().get_nodes_in_group(&"dock_rail"):
		var p := n.global_transform.affine_inverse() * at
		if absf(p.y) > 1.0 or absf(p.x + 1.28) > 0.6 or p.z < 0.0 - float(Hoist.cfg.walk.plank.wide) * 0.5 or p.z > 2.4 + float(Hoist.cfg.walk.plank.wide) * 0.5:
			continue
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				var m := mi.mesh.surface_get_material(i)
				if m != null and m.resource_name.begins_with("Rope"):
					mi.set_surface_override_material(i, _made("nothing"))
					_ropes_off.append(mi)


static func _hook_in(rails: Array) -> void:
	for mi in rails:
		if is_instance_valid(mi):
			for i in mi.mesh.get_surface_count():
				mi.set_surface_override_material(i, null)
	rails.clear()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and not _ropes_off.is_empty():   # (only a static function can still be called here)
		HoistShow._hook_in(_ropes_off)


## The third man: he stands between the loads on the hatch, or sits on its after edge.
func _third(sits: bool) -> void:
	var t := SailingBoat.clock + own * FAR
	if sits:
		if sitter == null:
			sitter = _man(CrewPlay.man(SailingBoat._clothes(who + 2)))
			sitter.transform = CrewPlay.station(kind, "hatch")
		HoistMan.show(sitter, CrewPlay.crew().boats[kind].clips, _sat(fposmod(t, 6.0)))
	else:
		_mate()
		mate.transform = Hoist.mate_place(mate_at)
		HoistMan.show(mate, HoistMan.hand().clips, {"clip": "rest", "t": fposmod(t, 6.0), "was": "", "in": 0.0})
	if mate != null:
		mate.visible = not sits
	if sitter != null:
		sitter.visible = sits


## Somebody who sits; and gets up when it is time to go below.
var _bed := -INF                                           # seconds since they were to go below (below 0: until then)
func _sat(t: float) -> Dictionary:
	var long := float(CrewPlay.crew().boats[kind].clips.sit_down.length)
	if _bed > -long:
		return {"clip": "sit_down", "t": clampf(-_bed, 0.0, long), "was": "", "in": 0.0}
	return {"clip": "sit", "t": t, "was": "", "in": 0.0}


# ---------------------------------------------------------------- up from below deck in the morning, and down at night

## Who comes up which way, in the frame of the boat as it lies: [{"who": 0 the man from the tiller, 1 the one at the rope, 2 the third, "way", "wait": seconds
## before he begins, "metres", "sits": seconds he needs to sit down at the end}]. The man who goes ashore goes his whole way in _to_and_fro.
func _who_goes() -> void:
	var for_ := [_plan_for, _sitting, mate_at, place.is_empty()]
	if for_ == _ways_for:
		return
	_ways_for = for_
	_ways = []
	var v := float(Hoist.cfg.walk.speed)
	if place.is_empty() or walk.is_empty():
		_helm()
		_ways.append({"who": 0, "way": Hoist.up_way(kind, "tiller"), "sits": float(Hoist.cfg.walk.sits)})
	if kind == "leudo":
		var way := Hoist.up_way(kind, "sit")
		if not _sitting:
			var at := Hoist.mate_place(mate_at).origin
			way = Hoist.up_way(kind, "hatch", signf(at.x))
			way.append(at)
		_ways.append({"who": 2, "way": way, "sits": 0.0})
	_ways.append({"who": 1, "way": Hoist.up_way(kind, "rope"), "sits": 0.0})
	_all_up = 0.0
	for i in _ways.size():
		var e: Dictionary = _ways[i]
		e["metres"] = Hoist.metres(e.way)
		e["wait"] = float(Hoist.cfg.up.opens) + float(Hoist.cfg.up.gap) * (i + (0 if e.who == 0 or _ways[0].who == 0 else 1))
		_all_up = maxf(_all_up, e.wait + e.metres / v + e.sits)


## The men on their way: u seconds after they began to come up; back: they go down again (the same backwards). Those who are not at their place yet are hidden
## there, and walk.
func _up_and_down(u: float, back: bool) -> void:
	var v := float(Hoist.cfg.walk.speed)
	var him := [helm, hand, sitter if _sitting else mate]
	var last := 0.0
	for e in _ways:
		last = maxf(last, e.wait)
		var d: float = (u - e.wait) * v
		if d >= e.metres + e.sits * v:
			continue
		if d >= e.metres:                                      # (the man at the tiller sits down, or gets up)
			var way: PackedVector3Array = e.way
			var dir := Vector2(way[-1].x - way[-2].x, way[-1].z - way[-2].z).normalized()
			_sit_at_tiller(helm, (d - e.metres) / (e.sits * v), dir, 0.0)
			continue
		him[e.who].visible = false
		if d > 0.0:
			var S := Hoist.along(e.way, d)
			_walks(boat.global_transform * (S.at as Vector3), boat.global_basis * Vector3(S.dir.x, 0, S.dir.y) * (-1.0 if back else 1.0), -d if back else d, e.who, S.at)
	if not walk.is_empty():
		last = maxf(last, float(Hoist.cfg.up.opens))
	_open(minf(u, last + float(Hoist.cfg.up.after) + float(Hoist.cfg.up.opens) - u) / float(Hoist.cfg.up.opens))


## The way out of below deck: 0 = shut, 1 = open.
func _open(part: float) -> void:
	if part <= 0.0:
		_shut()
		return
	var D: Dictionary = Hoist.cfg.mouth[kind]
	if mouth == null:
		mouth = _mouth(D)
		boat.add_child(mouth)
		var hull := boat.get_node_or_null("Boat/Hull") as GeometryInstance3D   # (lid and doors are painted as the boat's trim is)
		var t = hull.get_instance_shader_parameter(&"trim") if hull != null else null
		if t is Vector3:
			var paint := StandardMaterial3D.new()
			paint.albedo_color = Color(t.x, t.y, t.z).linear_to_srgb()
			paint.roughness = 0.75
			paint.vertex_color_use_as_albedo = true
			for i in 3 if D.has("doors") else 1:
				(mouth.get_child(i) as GeometryInstance3D).material_override = paint
	mouth.visible = true
	var p := smoothstep(0.0, 1.0, part)
	mouth.get_child(0).position.z = lerpf(0.0, float(D.lid[0]), p)
	if D.has("doors"):
		for i in 2:
			mouth.get_child(1 + i).rotation.y = deg_to_rad(float(D.doors[4])) * p * (1.0 if i == 0 else -1.0)


func _shut() -> void:
	if mouth != null:
		mouth.visible = false


## Its things: first the lid, then the two leaves of the door, then the dark behind them.
static func _mouth(D: Dictionary) -> Node3D:
	var out := Node3D.new()
	out.set_meta(&"not_hull", true)
	var H: Array = D.hole
	var add := func(size: Vector3, at: Vector3, hinge: Vector3, what: String) -> void:
		var m := MeshInstance3D.new()
		var key := "mouth %s %s" % [what, str(size)]
		if not _parts.has(key):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var n := 4 if what == "wood" else 1                   # (boards)
			for i in n:
				var c := 1.0 - 0.13 * (i % 2)
				_box(st, at + Vector3(size.x * ((i + 0.5) / n - 0.5), 0, 0), Vector3(size.x / n - (0.008 if n > 1 else 0.0), size.y, size.z), Color(c, c, c))
			st.set_material(_made(what))
			_parts[key] = st.commit()
		m.mesh = _parts[key]
		m.position = hinge
		m.set_meta(&"not_hull", true)
		m.visibility_range_end = float(Hoist.cfg.mouth.seen)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if what == "dark" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		out.add_child(m)
	var long: float = H[3] - H[2]
	add.call(Vector3(H[0] * 2.0 + 0.06, D.lid[1], long + 0.04), Vector3(0, H[1] + D.lid[1] * 0.5 + 0.008, (H[2] + H[3]) * 0.5), Vector3.ZERO, "wood")
	if D.has("doors"):
		var B: Array = D.doors
		for x: float in [1.0, -1.0]:
			add.call(Vector3(B[0], B[2] - B[1], 0.03), Vector3(-x * B[0] * 0.5, (B[1] + B[2]) * 0.5, 0.0), Vector3(x * B[0], 0.0, B[3] - 0.02), "wood")
		add.call(Vector3(B[0] * 2.0, B[2] - B[1], 0.004), Vector3(0, (B[1] + B[2]) * 0.5, B[3]), Vector3.ZERO, "dark")
	add.call(Vector3(H[0] * 2.0, 0.004, long), Vector3(0, H[1], (H[2] + H[3]) * 0.5), Vector3.ZERO, "dark")
	return out


func _man(m: MeshInstance3D) -> MeshInstance3D:
	m.set_meta(&"not_hull", true)
	m.lod_bias = float(Hoist.cfg.lighter)
	m.visibility_range_end = float(Hoist.cfg.seen)
	boat.add_child(m)
	return m


func _helm() -> void:
	if helm == null:
		helm = _man(CrewPlay.man(SailingBoat._clothes(who)))
		helm.transform = CrewPlay.station(kind, "tiller")


func _hand() -> void:
	if hand == null:
		hand = _man(CrewPlay.man(SailingBoat._clothes(who + 1)))
		hand.transform = CrewPlay.station(kind, "rope")


func _mate() -> void:
	if mate == null:
		mate = _man(HoistMan.man(SailingBoat._clothes(who + 2)))


# ---------------------------------------------------------------- tied up

## One frame at a berth. base: the boat as it lies, without the swell. since: seconds of the game's day since it was tied up (below 0: not yet, but
## what it is to take stands ready); stay: how long it lies there in all, in the same seconds. fast: the game's speed (0.01: paused). day: is it light enough
## to work. feet: the town's FootWays, or null when there is no pier here. came: did it come in to this berth now (else it lay here overnight).
## hours: "opens": seconds after the berth's beginning at which the work begins, "up": since the men were to come up from below deck (below 0: not yet; INF:
## they came with the boat), "down": since they were to go below (below 0: until then), all in seconds of the game's day.
## Everything comes from these, so it stands still when the game does.
func berth(base: Transform3D, since: float, stay: float, fast: float, day: bool, planes: Array, eye: Vector3, feet, came := false, hours := {}) -> void:
	_begin()
	_berth(base, since, stay, fast, day, planes, eye, feet, came, hours)
	_fades(sees(base.origin, planes, eye))


func _berth(base: Transform3D, since: float, stay: float, fast: float, day: bool, planes: Array, eye: Vector3, feet, came: bool, hours: Dictionary) -> void:
	if _done == -2 or _pace == 0.0 or since < _last or (_last < 0.0 and since >= 0.0):   # a new berth, or a new day at it
		if _done == -2:
			_done = -1
			_next = {}
		_plan_for = []
		_pace = fast if fast > 0.5 else 1.0                       # (paused: 1)
	_last = since
	if fast < 0.5:
		fast = _pace if _speed == 0.0 else _speed
	_speed = fast
	since /= _pace
	stay /= _pace
	var up := float(hours.get("up", INF)) / fast
	var down := float(hours.get("down", -INF)) / fast
	var opens := float(hours.get("opens", 0.0)) / _pace
	_up = not came and hours.has("up")
	var for_ := [base.origin.snapped(Vector3.ONE * 0.1), snappedf(stay, 0.1), off.size(), put_on.size(), feet._seen if feet != null else 0, came]
	if for_ != _plan_for:
		_plan_for = for_
		_came = came
		_make_plan(base, stay, feet, opens)
	var W := Hoist.at(plan, since)
	var works: bool = W.part >= 0 and since >= 0.0
	var now := sees(base.origin, planes, eye)
	# in a fast game, or from far off, a load is simply over when its lift would be
	if not works or not now or fast > float(Hoist.cfg.fast) or fast != _pace or not day:
		_live = false
		_step = []
	elif not _live and (not _seen or _step != [W.part, W.k, W.phase]):
		_live = _read()
	if works and _read():
		_step = [W.part, W.k, W.phase]
	var done: int = W.done + (100 * W.part if W.part > 0 else 0)
	if done != _done or _live:
		_done = done
		_stand(W, base, W.k if _live and W.phase == "lift" else -1)
	below = []
	walker = {}
	sits_at = Vector3.INF
	if not now or not _read():
		_seen = now and _seen
		if not _seen:
			_all_right()
		_men_away()
		if not now:
			_hoist_away()
			if plank != null:
				plank.visible = false
		return
	if not _seen:
		_settle()
		_seen = true
	_plank(base, eye, since)
	if up < 0.0 and down <= 0.0:                               # by night: nobody on deck
		_sitting = false
		_hand_sits = false
	var hurry := fast > float(Hoist.cfg.fast)
	if walk.is_empty():
		_bed = down
	else:                                                     # (they work until the boat sails)
		_bed = -INF
	if up < _all_up + float(Hoist.cfg.up.stand) and not hurry:
		_sitting = false
		_hand_sits = false
	if W.part >= 0:
		mate_at = W.k
	_who_goes()
	if up < 0.0 or (_bed >= 0.0 and (hurry or _bed >= _all_up)):
		_men_away()
		_shut()
		if kind == "leudo":
			_rigged(place.get("side", 0.0), eye)
		return
	if _live:
		_lift(W, base)
	else:
		_rest(W, base, eye)
	if not hurry and up < _all_up:
		_up_and_down(up, false)
	elif not hurry and _bed >= 0.0:
		_up_and_down(_all_up - _bed, true)
	else:
		_shut()
	_to_and_fro(since, base, fast)
	var b: SailingBoat = boat.get_meta(&"sailing") if boat.has_meta(&"sailing") else null
	if b != null and b.men() > 0:                              # (the last of its sail comes in: the men are drawn from here already)
		b.helmsman.visible = false
		b.hand.visible = false


var _up := false                                           # do they come up from below deck at this berth
var _speed := 0.0                                          # the game's speed when it last went on


func _make_plan(base: Transform3D, stay: float, feet, opens: float) -> void:
	place = {}
	walk = {}
	plan = Hoist.plan(stay, 0, 0)
	_done = -1
	if kind != "leudo" or feet == null or off.size() + put_on.size() == 0:
		return
	var P := Hoist.plan(stay, off.size(), put_on.size(), opens)
	if P.row == 0:
		return
	_look_round(base, P.row, feet)
	if place.is_empty():
		return
	if int(place.n) < int(P.row):                             # a short end: fewer lifts
		var on := mini(put_on.size(), maxi(1, int(place.n) / 2)) if not off.is_empty() and not put_on.is_empty() else mini(put_on.size(), int(place.n))
		P = Hoist.plan(stay, mini(off.size(), int(place.n) - on), on, opens)
	plan = P
	for n: Node3D in boat.get_tree().get_nodes_in_group(&"hoist_left"):   # (what still stands from the boat before, where the new loads come down)
		for j in int(P.row):
			if n.global_position.distance_to(base * _landing(j)) < float(Hoist.cfg.apart):
				n.queue_free()
	if not P.parts.is_empty():
		var m := []
		for j in _first_and_last():
			m.append(Hoist.metres(_pier_way(j, Transform3D.IDENTITY)))
		if _up:
			m[0] += Hoist.metres(Hoist.up_way(kind, "plank", place.side)) + float(Hoist.cfg.up.opens) * float(Hoist.cfg.walk.speed)
		walk = Hoist.walks(plan, stay, _came or _up, m)


## Every load where it stands: aboard, or on the pier; but for the one that hangs (busy: its number in this part).
func _stand(W: Dictionary, base: Transform3D, busy: int) -> void:
	for i in off.size():
		var over: bool = i < int(plan.off) and (W.part > 0 or (W.part == 0 and not W.back and i < W.done))
		if plan.parts.is_empty() or W.part < 0 or i >= int(plan.off):
			over = false
		if W.part == 0 and not W.back and i == busy:
			off[i].is = "hangs"
		elif over:
			_on_pier(off[i], i, base)
		else:
			_aboard(off[i])
	for i in put_on.size():
		var part := 1 if int(plan.off) > 0 else 0
		var waits: bool = i < int(plan.on) and (W.part < part or (W.part == part and i < int(plan.on) - W.done))
		if W.part == part and part < plan.parts.size() and i == busy and W.back:
			put_on[i].is = "hangs"
		elif waits:
			_on_pier(put_on[i], int(plan.off) + i, base)
		else:
			_aboard(put_on[i])
			if not off.is_empty() and i >= int(plan.on):       # (the trading ship: no room for it while the other load is aboard)
				put_on[i].node.visible = false


func _men_away() -> void:
	for m in [mate, guide, hand, helm, sitter]:
		if m != null:
			m.visible = false


func _hoist_away() -> void:
	for k in _rig:
		(_rig[k] as Node3D).visible = false


## The men of the hoist, and its ropes, made when first needed.
func _ready_men() -> void:
	_mate()
	_hand()
	if guide == null:                                         # the man from the tiller
		guide = _man(HoistMan.man(SailingBoat._clothes(who)))
		guide.top_level = true
	_ready_rig()


func _ready_rig() -> void:
	if _rig.is_empty():
		for k in ["fall", "strop"]:
			_rig[k] = _rope(boat, "rope")
		for k in ["line", "line2", "line3"]:
			_rig[k] = _rope(boat, "thin")
		for k in ["block", "hook", "coil"]:
			var m := MeshInstance3D.new()
			m.mesh = _made("coil_mesh" if k == "coil" else k)
			m.visibility_range_end = float(Hoist.cfg.rigged)
			m.set_meta(&"not_hull", true)
			boat.add_child(m)
			_rig[k] = m
		for k in _rig:
			(_rig[k] as Node3D).top_level = true


## A frame of the show.
func _lift(W: Dictionary, base: Transform3D) -> void:
	_ready_men()
	var C := Hoist.cfg
	_rigged(place.side, Vector3.INF)                          # (the block on this side)
	var Q: Dictionary = plan.parts[W.part]
	var groups: Array = put_on if W.back else off
	var side: float = place.side
	var k: int = W.k
	var n: int = Q.n
	var u: float = W.u
	var lift: bool = W.phase == "lift"
	var more: bool = plan.parts.size() > W.part + 1             # the other half of the trading ship's work comes after this one
	# everything in the frame of the boat as it lies; ride: how the swell has lifted and tipped the boat itself
	var ride := base.affine_inverse() * boat.global_transform
	var block := ride * Vector3(float(C.block[0]) * _side, C.block[1], C.block[2])
	var from := ride * _over(k)
	var to := _landing(int(Q.row) + k) + Vector3(0, Hoist.LO, 0)
	var next := ride * _over(mini(k + 1, n - 1))
	var M := Hoist.marks(block, from, to)
	# the ring
	var ring: Vector3
	var R := {"loaded": false, "over": 0.0}
	if lift:
		R = Hoist.ring(u, block, from, to, next)
		ring = R.ring
	else:
		var spot := from if W.phase == "before" else next
		ring = (block + Vector3.DOWN * float(C.stowed)).lerp(spot, Hoist.hook_down(W.phase, u))
	var sw := Hoist.swing(u, M, fposmod(own + k * 0.37, 1.0)) if lift else [0.0, 0.0, 0.0, 0.0]
	ring.z += sw[0]
	# the load on it
	var e: Dictionary = groups[k]
	var node: Node3D = e.node
	var up := float(C.ring)
	if lift:
		var a := float(C.haul[0])
		var d := float(C.lower[1])
		if u < a:
			_ring(e, lerpf(e.high, up + 0.02, smoothstep(a - 1.25, a - 0.8, u)))
			e.is = "hangs"
			_put(node, base, ride * Transform3D(Basis(Vector3.UP, _askew(k)), Vector3(C.aboard[k][0], C.hatch, C.aboard[k][1])))
		elif u < d:
			var turn := lerp_angle(_askew(k), _askew(int(Q.row) + k + 5), smoothstep(0.0, 1.0, (u - a) / (d - a))) + deg_to_rad(sw[3])
			var tilt := Basis(Vector3.RIGHT, deg_to_rad(sw[1])) * Basis(Vector3.BACK, deg_to_rad(sw[2]))
			_ring(e, up + 0.02)
			# it leans with the boat as long as it stands there or the mate has hold of it, then it hangs straight down
			var lean := ride.basis.orthonormalized().slerp(Basis.IDENTITY, smoothstep(a + 0.3, float(M.high) + 0.4, u))
			var hang := Transform3D(lean * tilt * Basis(Vector3.UP, turn), ring)
			_put(node, base, hang * Transform3D(Basis.IDENTITY, Vector3(0, -up - 0.02, 0)))
		else:
			_ring(e, lerpf(up + 0.02, e.high, smoothstep(d + 0.55, d + 1.1, u)))
			_put(node, base, Transform3D(Basis(Vector3.UP, _askew(int(Q.row) + k + 5)), _landing(int(Q.row) + k)))
	# the mate
	var walks := lift and k < n - 1
	var D: Dictionary
	mate_at = k + (1 if W.phase == "after" and k < n - 1 else 0)
	if lift:
		var T := Hoist.mate(M, walks)
		D = Hoist.doing(T, u)
		if D.clip == "steer":
			D.t = HoistMan.steered(clampf(_over(k).y + Hoist.HI - Hoist.LO - (ride.affine_inverse() * ring).y, 0.0, Hoist.HI - Hoist.LO))   # (as he sees it, on the leaning deck)
		mate.transform = Hoist.mate_place(k)
		if walks:
			var w: float = T[-2][0]
			if u >= w + Hoist.STEP:
				mate.transform = Hoist.mate_place(k + 1)
				mate_at = k + 1
			elif u >= w:
				mate.transform = Hoist.mate_walks(k, u - w)
	else:
		D = {"clip": "rest", "t": fposmod(u + W.wait, 6.0), "was": "", "in": 0.0}
		mate.transform = Hoist.mate_place(k)
	HoistMan.show(mate, HoistMan.hand().clips, D)
	# the man on the pier
	var j: int = int(Q.row) + k
	if lift:
		D = Hoist.doing(Hoist.guide(M, walks), u)
		if D.clip == "steer":
			D.t = HoistMan.steered(clampf(to.y + Hoist.HI - Hoist.LO - ring.y, 0.0, Hoist.HI - Hoist.LO))
	else:
		D = {"clip": "rest", "t": fposmod(u + W.wait, 6.0), "was": "", "in": 0.0}
		if more and W.phase == "after":
			D = Hoist.doing([[0.0, "rest", 1, 1.0], [0.4, "step", 1, 1.0], [1.9, "rest", 1, 1.0]], u)
			if u >= 1.9:
				j += 1
	guide.global_transform = _station(j, base)
	HoistMan.show(guide, HoistMan.hand().clips, D)
	_lines(D, base, ring)
	# the man at the rope, and his rope
	var H: Array = Hoist.hand(k == 0, k == n - 1) if lift else (Hoist.hand_before() if W.phase == "before" else Hoist.hand_after())
	D = Hoist.doing(H, u + maxf(0.0, W.wait))
	HoistMan.show(hand, CrewPlay.crew().boats[kind].clips, D)
	_pulled(block.distance_to(ring))
	# the hoist itself
	var bw := base * block
	var hw := base * (ring + Vector3(0, 0.0, 0))
	_hangs(bw, hw, base)
	for m in [mate, guide, hand]:
		m.visible = true
	for m in [helm, sitter]:
		if m != null:
			m.visible = false


func _over(k: int) -> Vector3:
	var a: Array = Hoist.cfg.aboard[k]
	return Vector3(a[0], float(Hoist.cfg.hatch) + Hoist.LO, a[1])


func _put(n: Node3D, base: Transform3D, t: Transform3D) -> void:
	n.top_level = true
	n.global_transform = base * t


## The place of the man on the pier behind load j, facing the boat.
func _station(j: int, base: Transform3D) -> Transform3D:
	var at := _landing(j)
	at.x += place.side * float(Hoist.cfg.behind)
	return base * Transform3D(Basis(Vector3.UP, -PI * 0.5 * place.side), at)


## The fall from the block to the hook, the block and what it hangs from.
func _hangs(bw: Vector3, hw: Vector3, base: Transform3D) -> void:
	var way := (bw - hw).normalized()
	var mast := boat.global_transform * Hoist.v3(Hoist.cfg.strop)
	_lay(_rig.strop, mast, bw + way * 0.1)
	_lay(_rig.fall, bw - way * 0.1, hw + way * 0.25)
	var y := way
	var x := y.cross(base.basis.z).normalized()
	_rig.block.global_transform = Transform3D(Basis(x, y, x.cross(y)), bw)
	_rig.hook.global_transform = Transform3D(Basis(x, y, x.cross(y)), hw)
	for k in ["block", "hook"]:
		_rig[k].visible = true


## The hand line: from the ring through his hands to the coil at his feet; when his hands are on the load it hangs straight down to the coil.
func _lines(D: Dictionary, base: Transform3D, ring: Vector3) -> void:
	var g := guide.global_transform
	var h := HoistMan.hands(D)
	var hook := base * ring
	var coil := g * Vector3(float(Hoist.cfg.coil[0]) + (float(Hoist.cfg.apart) * Hoist.stepped(D.t) if D.clip == "step" else 0.0), 0.045, Hoist.cfg.coil[1])   # beside his heels, clear of the loads; he takes it along
	var right := g * (h[1] as Vector3)
	var left := g * (h[0] as Vector3)
	var out := right                                          # the hand nearer to the load, and the other
	var in_ := right
	var free := 0.0                                           # 1 = the line does not go through his hands
	var slack := float(Hoist.cfg.slack[0])
	match str(D.clip):
		"to_pull":
			var u: float = D.t / Hoist.LONG.to_pull
			out = right.lerp(left, smoothstep(0.55, 0.95, u))
			slack = lerpf(slack, Hoist.cfg.slack[1], u)
		"pull", "take":
			if (h[0] as Vector3).z >= (h[1] as Vector3).z:
				out = left
			else:
				out = right
				in_ = left
			slack = float(Hoist.cfg.slack[1])
			free = smoothstep(0.25, 0.6, D.t / Hoist.LONG.take) if D.clip == "take" else 0.0
		"steer", "off":
			free = 1.0
		"leave":
			free = 1.0 - smoothstep(0.45, 0.95, D.t / Hoist.LONG.leave)
	out = out.lerp(hook, free)
	in_ = in_.lerp(hook, free)
	_lay(_rig.line, hook, out, slack * clampf(hook.distance_to(out) / 4.0, 0.0, 1.0))
	_lay(_rig.line2, out, in_)
	_lay(_rig.line3, in_, coil, float(Hoist.cfg.slack[2]))
	_rig.coil.global_transform = Transform3D(g.basis.scaled(Vector3(1, 0.55, 1)), coil - Vector3(0, 0.02, 0))
	_rig.coil.visible = true


## The rope in the hands of the man at the mast runs as the hoist's rope does.
func _pulled(rope: float) -> void:
	if absf(rope - _run) > 0.002:
		_run = rope
		(boat.get_node("Boat/Rig") as GeometryInstance3D).set_instance_shader_parameter(&"pulled", fposmod(-rope, 2.0))


## Nothing to lift now: each does something quiet, seeded from the boat, no two boats alike.
func _rest(W: Dictionary, base: Transform3D, eye: Vector3) -> void:
	if kind == "leudo":
		_rigged(place.get("side", 0.0), eye)
	var t := SailingBoat.clock + own * FAR
	var clips: Dictionary = CrewPlay.crew().boats[kind].clips
	_hand()
	var r6 := fposmod(t * 0.93 + 2.0, 6.0)
	HoistMan.show(hand, clips, _sat(r6) if _hand_sits else {"clip": "rest", "t": r6, "was": "", "in": 0.0})
	hand.visible = true
	var pier: bool = kind == "leudo" and not place.is_empty()
	if pier:                                                  # he stands where the hoist had him, or will have him
		_ready_men()
		var j := 0
		if W.part >= 0:
			j = int(plan.parts[W.part].row) + W.k
		guide.global_transform = _station(j, base)
		HoistMan.show(guide, HoistMan.hand().clips, {"clip": "rest", "t": fposmod(t * 1.07, 6.0), "was": "", "in": 0.0})
		if W.part >= 0:
			mate_at = W.k
	else:
		_helm()
		CrewPlay.steer(helm, 0.0, t)
	if guide != null:
		guide.visible = pier
	if helm != null:
		helm.visible = not pier
	if kind == "leudo":
		_third(_sitting and not pier)


# ---------------------------------------------------------------- they fade in and out

var _afoot := {}                                           # which of the three walks in this frame -> his place in `crews`
var _there := {}                                           # everybody who is drawn, whole or in part: a node, or 0 to 2 for somebody on foot -> how much of him is there (0 to 1)
var _last_walk := {}                                       # the last frame of each who was on foot: he fades away where he was
var _going := []                                           # those of them who are on their way out
var _watched := false
var _fade_t := -INF


func _begin() -> void:
	_afoot = {}
	for m: Node3D in _going:                                   # (who is still wanted is shown again)
		m.visible = false
	_going = []


## 26 Dec 2026 (Adam: "when men appear on deck they should fade in"): whoever of a boat's men comes or goes does it as the gozzo's crew does (StepAshore, data/berthing.json "fade").
## Called when all is settled for this frame. The same man in another picture of himself at the same spot (he sits down, he sets off) is no coming or going, and what was
## not in the picture a moment ago is there at once. Real seconds: in a pause he stays as he is.
func _fades(now: bool) -> void:
	var F: Dictionary = Berthing.cfg.fade if StepAshore.on() else {}
	var past := maxf(0.0, SailingBoat.clock - _fade_t)
	var fresh: bool = not now or not _watched or F.is_empty() or past > 1.0
	_fade_t = SailingBoat.clock
	_watched = now
	var b: SailingBoat = boat.get_meta(&"sailing") if boat.has_meta(&"sailing") else null
	var men := [[helm, guide, b.helmsman if b != null else null, 0], [hand, b.hand if b != null else null, 1], [mate, sitter, 2]]      # each man, and all the ways he is drawn
	for i in 3:
		var before := []                                      # as how he was drawn, and is no more
		var here := []
		for m in men[i]:
			var is_on: bool = _afoot.has(i) if m is int else (m != null and m.visible)
			if is_on:
				here.append(m)
			elif m != null and float(_there.get(m, 0.0)) > 0.0:
				before.append(m)
		for m in here:
			if _there.has(m) and not fresh:
				_there[m] = minf(1.0, float(_there[m]) + past / float(F["in"]))
				continue
			_there[m] = 1.0 if fresh else 0.0
			for q in before:
				if not fresh and _spot(q).distance_to(_spot(m)) < float(Hoist.cfg.same):
					_there[m] = _there[q]
					_there.erase(q)
					before.erase(q)
					break
		for m in before:
			var left := 0.0 if fresh else float(_there[m]) - past / float(F.out)
			_there.erase(m)
			if left <= 0.0:
				continue
			if b != null and not m is int and m in [b.helmsman, b.hand]:   # (sailing_boat.gd shows and hides those two itself: the same man in the same place is drawn from here)
				var own_man := _double(i)
				own_man.visible = true
				_there[own_man] = left
				_going.append(own_man)
				continue
			_there[m] = left
			if m is int:                                        # (he fades away where he was)
				_afoot[m] = crews.size()
				crews.append(_last_walk[m])
			else:
				m.visible = true
				_going.append(m)
	var toss: BigToss = boat.get_meta(&"big_toss") if boat.has_meta(&"big_toss") else null
	var tosser := [mate, sitter] if kind == "leudo" else ([hand, b.hand] if b != null else [hand])       # (who is at the bow with the rope is not here)
	for m in _there.keys():
		if m is int:
			if _afoot.has(m):
				_last_walk[m] = crews[_afoot[m]]
				_last_walk[m]["seen"] = _there[m]
			else:
				_there.erase(m)
		elif not m.visible:
			_there.erase(m)
		else:
			var much: float = _there[m] * (toss.away if toss != null and m in tosser else 1.0)
			if much != float(m.get_meta(&"fades", 1.0)):
				m.set_meta(&"fades", much)
				m.set_instance_shader_parameter(&"seen", much)
			if m == guide and much < 0.5 and not _rig.is_empty():    # (his line comes and goes with him)
				for k in ["line", "line2", "line3", "coil"]:
					_rig[k].visible = false


## The man at the tiller (0) or at the rope (1) as he sits or stands there at rest.
func _double(i: int) -> MeshInstance3D:
	if i == 0:
		_helm()
		CrewPlay.steer(helm, 0.0, 0.0)
		return helm
	_hand()
	HoistMan.show(hand, CrewPlay.crew().boats[kind].clips, {"clip": "rest", "t": 0.0, "was": "", "in": 0.0})
	return hand


## Where on the boat or beside it somebody stands who is drawn that way.
func _spot(m) -> Vector3:
	if m is int:
		return Vector3(_last_walk[m].w.at.x, _last_walk[m].w.y, _last_walk[m].w.at.y) if not _afoot.has(m) else Vector3(crews[_afoot[m]].w.at.x, crews[_afoot[m]].w.y, crews[_afoot[m]].w.at.y)
	if m == guide or m == mate:
		return m.global_position
	var way := Hoist.up_way(kind, "sit" if m == sitter else ("rope" if m.name == "RopeMan" or m == hand else "tiller"))
	if sits_at != Vector3.INF and not m in [sitter, hand] and m.name != "RopeMan":
		return boat.global_transform * sits_at
	return boat.global_transform * way[-1]


## Men to be seen now, aboard or beside it. For the checks.
func men() -> int:
	return [mate, guide, hand, helm, sitter].filter(func(m): return m != null and m.visible and not _going.has(m)).size() + (0 if walker.is_empty() else 1) + below.size()
