extends SceneTree
## Shows the crew of the big boats (crew.res) without the game. In a window:
##   godot --path godot -s res://kit/props/bigboats/crew_test.gd -- --boat=leudo
##     the helmsman turns the tiller from side to side; the rope man rests, hauls, gathers, lowers and sits, one after the other
## As pictures, a row of men for a row of moments (and quits):
##   godot --path godot --resolution 1900x420 -s res://kit/props/bigboats/crew_test.gd -- --boat=tartana --row=haul --out=/some/folder [--count=8] [--from=2.2,1.6,-2.6]       --row: any clip, or "steer"
##   ... -- --boat=tartana --film=12 --out=/some/folder                                          12 seconds of both men, 24 pictures a second
##   ... -- --boat=leudo --hull --shot=1,5,13 --near=tiller,rope --from=3,2.5,2 --out=/some/folder   aboard the real boat (also in a window): a picture at each of these
##     seconds, near each of these places ("tiller", "rope", "net", "hatch"), seen from that side of it (metres, the boat's frame); --zoom=2 nearer
##   godot --headless --path godot -s res://kit/props/bigboats/crew_test.gd -- --check           no pictures: gives him a new goal at any moment for ten minutes
##     and says how far any point of him ever moves in a 60th of a second (a jump would show), that the moments' weights always make one, and whether any of him is inside the real boat
## Boxes and sticks stand for bench, tiller, rope and hatch.

const CrewPlay := preload("res://kit/props/bigboats/crew_play.gd")

var boat := "tartana"
var out := ""
var clock := 0.0
var frame := 0
var film := 0.0
var row := ""
var hull := false                                      # the real boat under them
var real: Node3D
var shots: PackedFloat64Array = []
var near: PackedStringArray = ["rope"]
var camera: Camera3D
var count := 8
var helm: MeshInstance3D
var tiller: Node3D
var man: MeshInstance3D
var play
var busy := false
var zoom := 1.0
var taken := 0
var others: Array = []                                 # [player, man, seconds he begins later]
var eye := Vector3(2.4, 1.75, 2.6)
var plan := [[0.0, "rest"], [3.0, "haul"], [9.0, "rest"], [11.5, "gather"], [18.0, "rest"], [20.0, "lower"], [25.0, "sit"], [33.0, "rest"]]


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--boat="): boat = a.trim_prefix("--boat=")
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
		if a.begins_with("--row="): row = a.trim_prefix("--row=")
		if a.begins_with("--count="): count = int(a.trim_prefix("--count="))
		if a.begins_with("--film="): film = float(a.trim_prefix("--film="))
		if a == "--hull": hull = true
		if a.begins_with("--shot="): shots = a.trim_prefix("--shot=").split_floats(",")
		if a.begins_with("--zoom="): zoom = float(a.trim_prefix("--zoom="))
		if a.begins_with("--near="): near = a.trim_prefix("--near=").split(",")
		if a.begins_with("--from="):
			var v := a.trim_prefix("--from=").split_floats(",")
			eye = Vector3(v[0], v[1], v[2])
	if "--check" in OS.get_cmdline_user_args():
		_check()
		quit()
		return
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.30, 0.45, 0.55)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.82, 0.95)
	env.environment.ambient_light_energy = 0.3
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 35, 0)
	sun.light_energy = 0.75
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
	camera = cam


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


const WOOD := Color(0.42, 0.30, 0.19)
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
		if not hull:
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
	var gap := 1.35 if row != "steer" else 1.75
	_box(Vector3(60, 0.05, 60), Vector3(0, -0.025, 0), Color(0.36, 0.33, 0.28), root)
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


## Aboard the real boat nothing has to stand for it.
func _stand_in(what: String, at: Node3D) -> void:
	if not hull:
		_things(what, at)


func _boat(cam: Camera3D) -> void:
	var b: Dictionary = CrewPlay.crew().boats[boat]
	var deck := Node3D.new()
	root.add_child(deck)
	if hull:
		var boats: GDScript = load("res://scripts/big_boats.gd")
		real = boats.call("make", boat, "Afloat", {})
		deck.add_child(real)
	if boat == "tartana":                                                 # T3: two men at the net, half a round apart
		_two_at_the_net(deck)
	else:
		var at := Node3D.new()
		deck.add_child(at)
		at.transform = CrewPlay.station(boat, "hatch")
		var him := CrewPlay.man(Vector3(0.8, 0.5, 0.2))
		at.add_child(him)
		others.append([CrewPlay.new(boat, 2.0, "hatch"), him, 0.0])
		if not hull:
			_box(Vector3(2.2, 0.40, 0.8), Vector3(0, 0.20, -0.45), WOOD, at)
	for what in ["tiller", "rope"]:
		var at := Node3D.new()
		deck.add_child(at)
		at.transform = CrewPlay.station(boat, what)
		if not hull:
			_box(Vector3(2.4, 0.04, 2.4), Vector3(0, -0.02, 0.3), Color(0.72, 0.62, 0.48), at)
		_stand_in(what, at)
		if what == "rope" and hull:                                       # the rope he hauls, as T2 will draw it: straight, through his fists
			var r: Dictionary = load("res://scripts/big_boats.gd").call("numbers")[boat].rig.rope_man
			_stick(Vector3(r.rope_from[0], r.rope_from[1], r.rope_from[2]), Vector3(r.rope_to[0], r.rope_to[1], r.rope_to[2]), 0.014, ROPE, deck)
		var him := CrewPlay.man(Vector3(0.2, 0.0, 0.0) if what == "rope" else Vector3(0.6, 0.3, 0.4))
		at.add_child(him)
		if what == "rope":
			man = him
		else:
			helm = him
			tiller = _tiller(0.0, at) if not hull else Node3D.new()
	play = CrewPlay.new(boat)
	var mid := (Vector3(b.rope.at[0], b.rope.at[1], b.rope.at[2]) + Vector3(b.tiller.at[0], b.tiller.at[1], b.tiller.at[2])) * 0.5 + Vector3(0, 0.9, 0)
	cam.fov = 34
	cam.look_at_from_position(mid + eye.normalized() * (8.5 if boat == "tartana" else 11.0), mid)


func _two_at_the_net(deck: Node3D) -> void:
	for k in 2:
		var at := Node3D.new()
		deck.add_child(at)
		at.transform = CrewPlay.station(boat, "net") * Transform3D(Basis.IDENTITY, Vector3(k - 0.5, 0, 0))
		_things("net", at)                                                # aboard the real boat its net and poles are out (`moves` z and w), and the net is drawn here
		var him := CrewPlay.man(Vector3(0.5 + 0.4 * k, 0.6 * k, 0.3))
		at.add_child(him)
		others.append([CrewPlay.new(boat, 0.0, "net"), him, 1.0 + k * float(CrewPlay.crew().boats[boat].clips.net.length) * 0.5])


func _process(delta: float) -> bool:
	if helm == null and row == "":
		return true
	frame += 1
	if row != "":
		if frame == 4:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, boat, row])
			quit()
		return false
	if busy:
		return false
	if film > 0.0 or not shots.is_empty():
		delta = 1.0 / 24.0
	_step(delta)
	while not shots.is_empty() and clock < shots[taken]:            # not drawn on the way there
		_step(delta)
	if not shots.is_empty():
		busy = true
		_take()
		return false
	if film > 0.0:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/f%04d.jpg" % [out, frame], 0.9)
		if clock >= film:
			quit()
	return false


func _take() -> void:
	for where in near:
		var s := CrewPlay.station(boat, where)
		var mid := s.origin + Vector3(0, 0.95, 0) + (s.basis * Vector3(-0.3, 0, 0.7) if where == "tiller" else Vector3.ZERO)
		camera.fov = 30.0 / zoom
		camera.look_at_from_position(mid + eye.normalized() * 6.0, mid)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%s_%s_%.1f.jpg" % [out, boat, where, shots[taken]], 0.92)
	taken += 1
	busy = taken >= shots.size()
	if busy:
		quit()


func _step(delta: float) -> void:
	clock += delta
	for p in plan:
		if fmod(clock, 38.0) >= p[0]:
			play.goal = p[1]
	play.go(delta)
	play.show(man)
	for o in others:
		if clock >= o[2]:
			o[0].goal = "net" if fmod(clock - o[2], 24.0) < 16.0 else "rest"
			o[0].go(delta)
		o[0].show(o[1])
	var a := 25.0 * sin(clock * 0.8)
	CrewPlay.steer(helm, a, clock)
	var t: Dictionary = CrewPlay.crew().boats[boat].tiller
	if real != null:
		(real.get_node("Boat/Hull") as MeshInstance3D).set_instance_shader_parameter("moves", Vector4(deg_to_rad(a), 0, 1 if boat == "tartana" else 0, 1 if boat == "tartana" else 0))
	tiller.basis = Basis(Vector3(t.axis[0], t.axis[1], t.axis[2]).normalized(), deg_to_rad(a))


func _check() -> void:
	var img: Image = (CrewPlay.crew().places as Texture2D).get_image()
	var n: int = CrewPlay.crew().points
	var bad := 0
	for who in [["tartana", "rope"], ["leudo", "rope"], ["tartana", "net"], ["leudo", "hatch"]]:
		var b: String = who[0]
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		play = CrewPlay.new(b, 0.0, who[1])
		var goals := ["rest", "net"] if who[1] == "net" else ["rest", "haul", "gather", "lower", "sit"]
		var was: Array = []
		var most := 0.0
		var at := ""
		var seen := {}
		var wait := 0.0
		for f in 36000:
			wait -= 1.0 / 60.0
			if wait < 0.0:
				wait = rng.randf_range(0.1, 9.0)
				play.goal = goals[rng.randi() % goals.size()]
			var from: String = play.doing
			play.go(1.0 / 60.0)
			seen[play.doing] = seen.get(play.doing, 0) + 1
			var m: Array = play.now()
			if absf(m[1].x + m[1].y + m[1].z + m[1].w - 1.0) > 0.001:
				bad += 1
			var now: Array = []
			for p in range(0, n, 151):
				var v := Vector3.ZERO
				for k in 4:
					if m[1][k] != 0.0:
						var i := int(m[0][k]) * n + p
						var c := img.get_pixel(i & 2047, i >> 11)
						v += Vector3(c.r, c.g, c.b) * m[1][k]
				now.append(v)
			if not was.is_empty():
				for k in now.size():
					var d: float = now[k].distance_to(was[k])
					if d > most:
						most = d
						at = "%s to %s at %.2f s" % [from, play.doing, play.t]
			was = now
		print("%s, %s: ten minutes, the largest step of any point in a 60th of a second: %.1f cm (%s); seconds in each: %s" % [b, who[1], most * 100.0, at, seen.keys().map(func(k): return "%s %d" % [k, seen[k] / 60])])
	print("weights that do not make one: %d" % bad)
	for b in ["tartana", "leudo"]:
		_check_hull(b, img, n)


## Is any part of him inside the real hull or what stands on it (post, mast, hatch, bench)? Every third point of him, rays to four sides: an odd number of walls each way = inside.
func _check_hull(b: String, img: Image, n: int) -> void:
	var f: PackedVector3Array = (load("res://kit/props/bigboats/%s.res" % b).get_meta("hull") as ArrayMesh).get_faces()
	var clips: Dictionary = CrewPlay.crew().boats[b].clips
	var todo := []                                      # [name, station, [rows, parts]...]
	for c in clips:
		if b == "leudo" and c == "sit_down":            # not played there
			continue
		var set := []
		for k in 9:
			set.append(CrewPlay.moment(clips[c], clips[c].length * k / 9.0))
		if "net" in c:
			for side in [-0.5, 0.5]:
				todo.append([c + " %+.1f" % side, CrewPlay.station(b, "net") * Transform3D(Basis.IDENTITY, Vector3(side, 0, 0)), set])
		else:
			todo.append([c, CrewPlay.station(b, "hatch" if b == "leudo" and c == "sit" else "rope"), set])
	var s: Dictionary = CrewPlay.crew().steer
	var steer := []
	for k in s.angles.size():
		steer.append([Vector4(s.first + k, 0, 0, 0), Vector4(1, 0, 0, 0)])
	todo.append(["tiller", CrewPlay.station(b, "tiller"), steer])
	for job in todo:
		var to: Transform3D = (job[1] as Transform3D).affine_inverse()
		var near: PackedVector3Array = []
		for i in range(0, f.size(), 3):
			var p := [to * f[i], to * f[i + 1], to * f[i + 2]]
			var lo: Vector3 = p[0].min(p[1]).min(p[2])
			var hi: Vector3 = p[0].max(p[1]).max(p[2])
			if lo.y < 2.1 and hi.y > 0.05 and lo.x < 0.9 and hi.x > -0.9 and lo.z < 1.4 and hi.z > -1.4:
				near.append_array(PackedVector3Array(p))
		var worst := 0
		var said := ""
		for k in job[2].size():
			var m: Array = job[2][k]
			var inside := 0
			var sum := Vector3.ZERO
			for q in range(0, n, 3):
				var v := Vector3.ZERO
				for j in 4:
					if m[1][j] != 0.0:
						var i := int(m[0][j]) * n + q
						var c := img.get_pixel(i & 2047, i >> 11)
						v += Vector3(c.r, c.g, c.b) * m[1][j]
				if v.y < 0.06:
					continue
				var walled := true
				for way: Vector3 in [Vector3(1, 0.0007, 0.0003), Vector3(-1, 0.0005, 0.0004), Vector3(0.0003, 0.0006, 1), Vector3(0.0004, 0.0003, -1)]:
					var hits := 0
					for i in range(0, near.size(), 3):
						if v.y < minf(near[i].y, minf(near[i + 1].y, near[i + 2].y)) - 0.001 or v.y > maxf(near[i].y, maxf(near[i + 1].y, near[i + 2].y)) + 0.001:
							continue
						if Geometry3D.ray_intersects_triangle(v, way, near[i], near[i + 1], near[i + 2]) != null:
							hits += 1
					if hits % 2 == 0:
						walled = false
						break
				if walled:
					inside += 1
					sum += v
			if inside > worst:
				worst = inside
				said = ", most at look %d of %d, about %s" % [k, job[2].size(), (sum / inside).snappedf(0.01)]
		print("%s %s: %d of %d points inside the boat%s" % [b, job[0], worst, n / 3, said])
