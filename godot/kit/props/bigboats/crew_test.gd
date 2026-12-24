extends SceneTree
## Shows the crew of the big boats (crew.res) without the game. In a window:
##   godot --path godot -s res://kit/props/bigboats/crew_test.gd -- --boat=leudo
##     the helmsman turns the tiller from side to side; the rope man rests, hauls, gathers, lowers and sits, one after the other
## As pictures, a row of men for a row of moments (and quits):
##   godot --path godot --resolution 1900x420 -s res://kit/props/bigboats/crew_test.gd -- --boat=tartana --row=haul --out=/some/folder [--count=8] [--from=2.2,1.6,-2.6]       --row: any clip, or "steer"
##   ... -- --boat=tartana --film=12 --out=/some/folder                                          12 seconds of both men, 24 pictures a second
## Boxes and sticks stand for bench, tiller, rope and hatch.

const CrewPlay := preload("res://kit/props/bigboats/crew_play.gd")

var boat := "tartana"
var out := ""
var clock := 0.0
var frame := 0
var film := 0.0
var row := ""
var count := 8
var helm: MeshInstance3D
var tiller: Node3D
var man: MeshInstance3D
var play
var net: Array = []
var eye := Vector3(2.4, 1.75, 2.6)
var plan := [[0.0, "rest"], [3.0, "haul"], [9.0, "rest"], [11.5, "gather"], [18.0, "rest"], [20.0, "lower"], [25.0, "sit"], [33.0, "rest"]]


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--boat="): boat = a.trim_prefix("--boat=")
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
		if a.begins_with("--row="): row = a.trim_prefix("--row=")
		if a.begins_with("--count="): count = int(a.trim_prefix("--count="))
		if a.begins_with("--film="): film = float(a.trim_prefix("--film="))
		if a.begins_with("--from="):
			var v := a.trim_prefix("--from=").split_floats(",")
			eye = Vector3(v[0], v[1], v[2])
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.30, 0.45, 0.55)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.82, 0.95)
	env.environment.ambient_light_energy = 0.4
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 35, 0)
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 30.0
	root.add_child(sun)
	var cam := Camera3D.new()
	root.add_child(cam)
	if row != "":
		_row(cam)
	else:
		_boat(cam)
	cam.current = true


func _box(size: Vector3, at: Vector3, colour: Color, to: Node) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	(m.mesh as BoxMesh).size = size
	var s := StandardMaterial3D.new()
	s.albedo_color = colour
	s.roughness = 0.9
	m.material_override = s
	m.position = at
	to.add_child(m)
	return m


func _stick(a: Vector3, b: Vector3, r: float, colour: Color, to: Node) -> void:
	var m := _box(Vector3.ONE, (a + b) * 0.5, colour, to)
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = a.distance_to(b)
	m.mesh = c
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	m.basis = Basis(x, y, x.cross(y))


const WOOD := Color(0.62, 0.46, 0.30)
const ROPE := Color(0.80, 0.72, 0.55)


## What a man holds on to, in the frame of his station.
func _things(what: String, to: Node) -> void:
	var b: Dictionary = CrewPlay.crew().boats[boat]
	if what == "rope" or what == "sit":
		var l: Array = b.rope_line
		var p := Vector3(l[0][0], l[0][1], l[0][2])
		var q := Vector3(l[1][0], l[1][1], l[1][2])
		if what == "rope":
			_stick(p - (q - p) * 0.05, p + (q - p) * 2.2, 0.014, ROPE, to)
		var e: Array = b.hatch_edge
		if boat == "tartana" or what == "sit":
			_box(Vector3(1.1, 0.36 if boat == "tartana" else 0.40, 1.2), Vector3(e[0] - 0.26, 0.18 if boat == "tartana" else 0.20, e[2] - 0.6), WOOD.darkened(0.2), to)
	elif what == "net":
		var l: Array = b.net.line
		var p := Vector3(l[0][0], l[0][1], l[0][2])
		_stick(p, Vector3(l[1][0], l[1][1], l[1][2]), 0.028, Color(0.35, 0.45, 0.40), to)
		_stick(p, p + Vector3(0, -0.9, 0.35), 0.028, Color(0.35, 0.45, 0.40), to)
		_box(Vector3(1.3, p.y - 0.05, 0.06), Vector3(0, (p.y - 0.05) * 0.5, 0.03), WOOD, to)
	elif what == "tiller":
		var t: Dictionary = b.tiller
		_box(Vector3(0.40, 0.05, 0.95), Vector3(-0.72, t.seat[1] - 0.025, 0.87), WOOD, to)


func _tiller(angle: float, to: Node) -> Node3D:
	var t: Dictionary = CrewPlay.crew().boats[boat].tiller
	var n := Node3D.new()
	to.add_child(n)
	n.position = Vector3(0, t.high, 0)
	var ax := Vector3(t.axis[0], t.axis[1], t.axis[2]).normalized()
	n.basis = Basis(ax, deg_to_rad(angle))
	_stick(Vector3.ZERO, Vector3(0, 0, 1.2), 0.022, WOOD.darkened(0.3), n)
	_stick(-ax * 0.8, ax * 0.1, 0.05, WOOD.darkened(0.3), n)
	return n


func _row(cam: Camera3D) -> void:
	var gap := 1.7 if row != "steer" else 2.3
	_box(Vector3(60, 0.05, 60), Vector3(0, -0.025, 0), Color(0.72, 0.62, 0.48), root)
	var side := Vector3(eye.z, 0, -eye.x).normalized()                    # they stand in a row across the picture
	for i in count:
		var at := Node3D.new()
		root.add_child(at)
		at.position = side * (i - (count - 1) * 0.5) * gap
		var him := CrewPlay.man(Vector3(0.2, 0.0, 0.0))
		at.add_child(him)
		if row == "steer":
			var a := lerpf(-25.0, 25.0, float(i) / (count - 1))
			CrewPlay.steer(him, a, 0.0, 0.0)
			_things("tiller", at)
			_tiller(a, at)
			him.position = Vector3.ZERO
		else:
			play = CrewPlay.new(boat)
			var c: Dictionary = play._clip(row)
			var m := CrewPlay.moment(c, float(c.length) * i / (count if c.loop else count - 1))
			CrewPlay.set_moment(him, m[0], m[1])
			_things("net" if "net" in row else "sit" if row == "sit" else "rope", at)
	cam.fov = 2.0 * rad_to_deg(atan(1.12 / 14.0))
	var mid := Vector3(0, 1.0, -0.1) if row != "steer" else Vector3(-0.3, 0.75, 0.9)
	cam.look_at_from_position(mid + Vector3(eye.x, eye.y - 1.0, eye.z).normalized() * 14.0, mid)


func _boat(cam: Camera3D) -> void:
	var b: Dictionary = CrewPlay.crew().boats[boat]
	var hull := Node3D.new()
	root.add_child(hull)
	for what in ["tiller", "rope"]:
		var at := Node3D.new()
		hull.add_child(at)
		at.transform = CrewPlay.station(boat, what)
		_box(Vector3(2.4, 0.04, 2.4), Vector3(0, -0.02, 0.3), Color(0.72, 0.62, 0.48), at)
		_things(what, at)
		var him := CrewPlay.man(Vector3(0.2, 0.0, 0.0) if what == "rope" else Vector3(0.6, 0.3, 0.4))
		at.add_child(him)
		if what == "rope":
			man = him
		else:
			helm = him
			tiller = _tiller(0.0, at)
	play = CrewPlay.new(boat)
	var mid := (Vector3(b.rope.at[0], b.rope.at[1], b.rope.at[2]) + Vector3(b.tiller.at[0], b.tiller.at[1], b.tiller.at[2])) * 0.5 + Vector3(0, 0.9, 0)
	cam.fov = 34
	cam.look_at_from_position(mid + eye.normalized() * (8.5 if boat == "tartana" else 11.0), mid)


func _process(delta: float) -> bool:
	frame += 1
	if row != "":
		if frame == 4:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, boat, row])
			quit()
		return false
	if film > 0.0:
		delta = 1.0 / 24.0
	clock += delta
	for p in plan:
		if fmod(clock, 38.0) >= p[0]:
			play.goal = p[1]
	play.go(delta)
	play.show(man)
	var a := 25.0 * sin(clock * 0.8)
	CrewPlay.steer(helm, a, clock)
	var t: Dictionary = CrewPlay.crew().boats[boat].tiller
	tiller.basis = Basis(Vector3(t.axis[0], t.axis[1], t.axis[2]).normalized(), deg_to_rad(a))
	if film > 0.0:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/f%04d.jpg" % [out, frame], 0.9)
		if clock >= film:
			quit()
	return false
