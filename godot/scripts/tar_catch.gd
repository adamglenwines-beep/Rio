class_name TarCatch
extends RefCounted
## T3-net (26 Dec 2026): what comes up with a tartana's net: the fish (in the bag, falling on the deck, jumping there, gone into the crates one by one), the water that
## runs off the net, and the rings on the sea where it comes up. Drawing only. The meshes are made once from data/tar_net.json and from the net's own movement
## (tar_net.res) and are the same for all boats; each boat hands a few numbers a frame to tar_fish.gdshader and net_drops.gdshader.

static var _fish_mesh: ArrayMesh
static var _drop_mesh: ArrayMesh
static var _fish_look: ShaderMaterial
static var _drop_look: ShaderMaterial
static var _bags := PackedVector3Array()                 # the bag at each moment of the net's file: [its neck in the after man's hands, in the fore man's, its middle]
static var _fps := 8.0
static var _bag_mesh: ArrayMesh
static var _bag_look: ShaderMaterial
static var rings := []                                   # [second, x, z, strength, metres wide]

var fish: MeshInstance3D
var drops: MeshInstance3D
var pouch: MeshInstance3D                                # the bag round the fish (try 2, 26 Dec)
var own := 0.5                                           # this boat's own number (TarNet.own): its heap of fish lies in its own way
var _boat: Node3D
var _t := -1000.0                                        # as last drawn
var _was := Vector4(-9, 0, 0, 0)


static func ready(file: Dictionary) -> void:
	if _fish_mesh != null:
		return
	var F: Dictionary = TarNet.cfg.fish
	_fish_look = ShaderMaterial.new()
	_fish_look.shader = load("res://shaders/tar_fish.gdshader")
	_fish_look.set_shader_parameter("jump", float(F.jump))
	_fish_look.set_shader_parameter("tires", float(F.tires))
	_fish_look.set_shader_parameter("falls", float(F.falls))
	_drop_look = ShaderMaterial.new()
	_drop_look.shader = load("res://shaders/net_drops.gdshader")
	_fish_mesh = _make_fish(F)
	var im: Image = (file.places as Texture2D).get_image()
	var last := int(file.moments) - 1
	_bags = file.bag
	_fps = float(file.fps)
	_fish_look.set_shader_parameter("heap", Vector2(F.heap[0], F.heap[1]))
	var G: Dictionary = TarNet.cfg.bag
	var L: Dictionary = TarNet.cfg.look
	_bag_look = ShaderMaterial.new()
	_bag_look.shader = load("res://shaders/tar_bag.gdshader")
	_bag_look.render_priority = 2
	_bag_look.set_shader_parameter("cord", Color(L.cord[0], L.cord[1], L.cord[2]).darkened(0.25))
	_bag_look.set_shader_parameter("meshes", float(G.mesh))
	_bag_look.set_shader_parameter("close", float(G.close))
	_bag_look.set_shader_parameter("deep", float(L.deep))
	_bag_mesh = _make_bag()
	_drop_mesh = _make_drops(im, file, last)
	_make_rings(im, file, last)


## Let go of what was made once (a test that ends without the game: what is still held then is freed too late).
static func forget() -> void:
	_fish_mesh = null
	_drop_mesh = null
	_bag_mesh = null
	_bag_look = null
	_fish_look = null
	_drop_look = null


## The deck's height there: the boards at tiller, nets and hatch, a little lower to the sides (the same as tools/kit/props/big_boats/crew/ways.py deck()).
static func deck(x: float, z: float) -> float:
	var y := remap(z, -2.55, -1.05, 0.485, 0.463) if z > -2.55 else remap(z, -4.15, -2.55, 0.586, 0.485)
	return y - 0.05 * x * x


## The bag: a grid round and down it; tar_bag.gdshader gives it its shape.
static func _make_bag() -> ArrayMesh:
	const ROUND := 28
	const DOWN := 18
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for d in DOWN + 1:
		for q in ROUND + 1:
			v.append(Vector3(q, d, 0))
			uv.append(Vector2(float(q) / ROUND, float(d) / DOWN))
	for d in DOWN:
		for q in ROUND:
			var a := d * (ROUND + 1) + q
			idx.append_array([a, a + 1, a + ROUND + 1, a + 1, a + ROUND + 2, a + ROUND + 1])
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = v
	A[Mesh.ARRAY_TEX_UV] = uv
	A[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	m.custom_aabb = AABB(Vector3(-1.0, -5.0, -5.0), Vector3(10.0, 7.0, 7.0))
	return m


## The bag at second t of the net's clock with `share` (0 to 1) of the most fish that are drawn in it, and with a tuna or without:
## half its width and half its height in metres, how far its bottom is open, and 1 = not to be seen.
static func shape(t: float, share: float, tuna: bool) -> Vector4:
	var G: Dictionary = TarNet.cfg.bag
	var e := t - float(TarNet.C.end)
	var full := lerpf(float(G.small), float(G.fish), pow(clampf(share, 0.0, 1.0), 0.334))
	if tuna:
		full = float(G.tuna)
	var out := smoothstep(float(G.opens) + 0.1, float(G.empty) + 0.1, e)                 # the fish are out: it hangs limp
	var wide := lerpf(full, float(G.small), out)
	var is_full := clampf((wide - float(G.small)) / (float(G.fish) - float(G.small)), 0.0, 1.0)
	var high := lerpf(float(G.small) * 4.0, wide * float(G.tuna_tall if tuna else G.tall), sqrt(is_full))
	var open := smoothstep(float(G.opens) - 0.05, float(G.opens) + 0.35, e) * (1.0 - smoothstep(float(G.lets_go) - 0.3, float(G.lets_go) + 0.2, e))
	var hides := maxf(1.0 - smoothstep(0.0, 3.0, t - float(G.from)), smoothstep(0.0, 2.0, t - float(TarNet.C.last) - 1.0))
	return Vector4(wide, high, open, hides)


## One mesh of all the fish that can lie there, and the tuna after them.
static func _make_fish(F: Dictionary) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var c0 := PackedFloat32Array()
	var c1 := PackedFloat32Array()
	var idx := PackedInt32Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	# half height and half width along it, from the root of the tail to the nose (a fish one metre long)
	var S := [[-0.36, 0.022, 0.016], [-0.22, 0.062, 0.042], [-0.02, 0.108, 0.070], [0.16, 0.118, 0.078], [0.32, 0.098, 0.068], [0.43, 0.056, 0.042], [0.50, 0.010, 0.010]]
	var most := int(F.most)
	for i in most + int(F.tunas):
		var tuna := i >= most
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf())
		var x := float(F.heap[0]) + cos(a) * r * float(F.heap[2])
		var z := float(F.heap[1]) + sin(a) * r * float(F.heap[3])
		var size := lerpf(float(F.long[0]), float(F.long[1]), rng.randf())
		var y := deck(x, z) + 0.07 * size + (0.13 * (1.0 - r) * float(i) / most)       # the later ones lie on the first
		var yaw := rng.randf() * TAU
		var own := rng.randf()
		var when := lerpf(float(F.spill[0]), float(F.spill[1]), minf(1.0, (float(i) + rng.randf()) / most))
		if tuna:
			var nr := i - most
			var lies: Array = F.tuna_at[nr % (F.tuna_at as Array).size()]
			x = float(F.heap[0]) + float(lies[0])
			z = float(F.heap[1]) + float(lies[1])
			y = deck(x, z) + float(lies[2])
			yaw = deg_to_rad(float(lies[3]))
			size = float(F.tuna) * float(lies[4])
			own += 2.0
			when = lerpf(float(F.spill[0]), float(F.spill[1]), 0.45 + 0.25 * nr)
		var stout := 1.12 if tuna else 1.0
		var base := v.size()
		var put := func(p: Vector3, nn: Vector3, t: Vector2) -> void:
			v.append(p)
			n.append(nn.normalized())
			uv.append(t)
			c0.append_array([x, y, z, (i + 0.5) / most if not tuna else i - most + 0.5])
			c1.append_array([when, yaw, size, own])
		const SIDES := 8
		for k in S.size():
			for q in SIDES + 1:
				var w := TAU * q / SIDES                                                # 0 = its back
				var d := Vector3(sin(w) * float(S[k][2]), cos(w) * float(S[k][1]), 0) * stout
				put.call(d + Vector3(0, 0, S[k][0]), Vector3(sin(w) / float(S[k][2]), cos(w) / float(S[k][1]), 0) * 0.05, Vector2(float(S[k][0]) + 0.5, absf(1.0 - 2.0 * q / SIDES) * 0.5 + 0.5))
		for k in S.size() - 1:
			for q in SIDES:
				var b := base + k * (SIDES + 1) + q
				idx.append_array([b, b + SIDES + 1, b + 1, b + 1, b + SIDES + 1, b + SIDES + 2])
		# tail, back fin, belly fin: thin blades
		for B in [[Vector3(0, 0, -0.33), Vector3(0, 0.15, -0.50), Vector3(0, 0, -0.43)], [Vector3(0, 0, -0.33), Vector3(0, 0, -0.43), Vector3(0, -0.15, -0.50)],
				[Vector3(0, 0.10, 0.12), Vector3(0, 0.17, 0.02), Vector3(0, 0.10, -0.04)], [Vector3(0, -0.08, -0.06), Vector3(0, -0.06, -0.18), Vector3(0, -0.13, -0.16)]]:
			var b := v.size()
			for p: Vector3 in B:
				put.call(p, Vector3(1, 0.3, 0), Vector2(0.04, 1.0))
			idx.append_array([b, b + 1, b + 2])
	return _mesh(v, uv, c0, c1, idx, n, PackedVector2Array(), AABB(Vector3(-1.4, 0.2, -3.2), Vector3(3.4, 1.8, 2.8)))


static func _mesh(v: PackedVector3Array, uv: PackedVector2Array, c0: PackedFloat32Array, c1: PackedFloat32Array, idx: PackedInt32Array, n: PackedVector3Array, uv2: PackedVector2Array, box: AABB) -> ArrayMesh:
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = v
	A[Mesh.ARRAY_TEX_UV] = uv
	if not n.is_empty():
		A[Mesh.ARRAY_NORMAL] = n
	if not uv2.is_empty():
		A[Mesh.ARRAY_TEX_UV2] = uv2
	A[Mesh.ARRAY_CUSTOM0] = c0
	A[Mesh.ARRAY_CUSTOM1] = c1
	A[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	m.custom_aabb = box
	return m


## The water off the net: from places of the net that were in the water a moment before and now hang clear of it outside the rail.
static func _make_drops(im: Image, file: Dictionary, last: int) -> ArrayMesh:
	var W: Dictionary = TarNet.cfg.wet
	var fps := float(file.fps)
	var nv := int(file.nv)
	var nu := int(file.nu)
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var c0 := PackedFloat32Array()
	var c1 := PackedFloat32Array()
	var idx := PackedInt32Array()
	var tries := 0
	var from := float(file.clock.back)
	var to := float(file.clock.end) + 0.5
	while v.size() < int(W.drops) * 4 and tries < 40000:
		tries += 1
		var t := lerpf(from, to, rng.randf())
		if rng.randf() < 0.35:                                              # the bag streams most of all
			t = lerpf(to - 5.0, float(file.clock.end) + float(TarNet.cfg.bag.opens), pow(rng.randf(), 1.3))
			var m := bag(t)
			var round_ := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, -0.2), rng.randf_range(-1, 1)).normalized() * float(TarNet.cfg.bag.fish)
			if m.y + round_.y > 0.12:
				_drop(m + round_, Vector3(rng.randf_range(-0.1, 0.1), -0.1, rng.randf_range(-0.1, 0.1)), t, rng.randf_range(float(W.size[0]), float(W.size[1])), 0.0 if m.x > 1.45 else 0.45, v, uv, uv2, c0, c1, idx)
			continue
		var r := clampi(int(t * fps), 1, last)
		var knot := rng.randi_range(0, nu - 1) * nv + rng.randi_range(0, nv - 1)
		var c := im.get_pixel(knot, r)
		if c.r < 1.62 or c.g < 0.12:
			continue
		var ago := -1.0                                                  # seconds since it came out of the water
		for b in range(1, int(float(W.runs) * fps * 3.0)):
			if r - b < 0:
				break
			if im.get_pixel(knot, r - b).g < 0.03:
				ago = b / fps
				break
		if ago < 0.0 or rng.randf() > exp(-ago / float(W.runs)):
			continue
		var was := im.get_pixel(knot, r - 1)
		var way := Vector3(c.r - was.r, c.g - was.g, c.b - was.b) * fps * 0.5 + Vector3(rng.randf_range(-0.12, 0.12), rng.randf_range(-0.2, 0.1), rng.randf_range(-0.12, 0.12))
		_drop(Vector3(c.r, c.g, c.b), way, t, rng.randf_range(float(W.size[0]), float(W.size[1])), 0.0, v, uv, uv2, c0, c1, idx)
	return _mesh(v, uv, c0, c1, idx, PackedVector3Array(), uv2, AABB(Vector3(0.0, -0.6, -6.0), Vector3(8.0, 2.6, 9.0)))


## One drop: from `at`, on its way, at second t; until it is back in the water or on the deck (`low`).
static func _drop(at: Vector3, way: Vector3, t: float, size: float, low: float, v: PackedVector3Array, uv: PackedVector2Array, uv2: PackedVector2Array, c0: PackedFloat32Array, c1: PackedFloat32Array, idx: PackedInt32Array) -> void:
	var lasts := (way.y + sqrt(way.y * way.y + 2.0 * 9.8 * maxf(at.y - low, 0.0))) / 9.8
	var a := v.size()
	idx.append_array([a, a + 1, a + 2, a, a + 2, a + 3])
	for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		v.append(at)
		uv.append(q)
		uv2.append(Vector2(size, 0))
		c0.append_array([at.x, at.y, at.z, t])
		c1.append_array([way.x, way.y, way.z, lasts])


## Rings: where the net goes through the water nearest to each man while he pays out or hauls, and the big one where the bag comes up.
static func _make_rings(im: Image, file: Dictionary, last: int) -> void:
	var W: Dictionary = TarNet.cfg.wet
	var fps := float(file.fps)
	var nv := int(file.nv)
	var nu := int(file.nu)
	var C: Dictionary = file.clock
	rings.clear()
	for part in [[0.6, float(C.out) - 0.6], [float(C.haul), float(C.end) - 4.0]]:
		for k in 2:
			var t: float = part[0] + (0.5 * float(W.rings) if k == 1 else 0.0)
			while t < part[1]:
				var r := clampi(int(t * fps), 0, last)
				var best := Vector3(99, 0, 0)
				for i in range(0, nu / 2) if k == 0 else range(nu / 2 + 1, nu):
					for j in [0, 4, 8, 12]:
						var c := im.get_pixel(i * nv + j, r)
						if absf(c.g) < 0.14 and c.r > 1.65 and c.r < best.x:
							best = Vector3(c.r, c.g, c.b)
				if best.x < 4.0:
					rings.append([t, best.x, best.z, float(W.ring), 0.05])
				t += float(W.rings)
	var b := int((float(C.end) - 8.0) * fps)
	while b < last and bag(b / fps).y < 0.0:
		b += 1
	rings.append([b / fps, bag(b / fps).x, bag(b / fps).z, float(W.burst), 0.5])
	rings.sort_custom(func(p, q): return p[0] < q[0])


func _init(boat: Node3D, add: Callable) -> void:
	_boat = boat
	fish = MeshInstance3D.new()
	fish.mesh = _fish_mesh
	fish.material_override = _fish_look
	drops = MeshInstance3D.new()
	drops.mesh = _drop_mesh
	drops.material_override = _drop_look
	drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add.call(fish)
	add.call(drops)
	pouch = MeshInstance3D.new()
	pouch.mesh = _bag_mesh
	pouch.material_override = _bag_look
	pouch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add.call(pouch)
	pouch.visible = false
	pouch.visibility_range_end = float(TarNet.cfg.fish.seen) * 1.5
	fish.visibility_range_end = float(TarNet.cfg.fish.seen)
	drops.visibility_range_end = float(TarNet.cfg.wet.seen)
	fish.visible = false
	drops.visible = false


## One look at second `t` of the net's clock (it goes on running once the net is in). units, tuna: the fish and the tuna of the catch that came up with it;
## crates: how much of both is in the crates (0 to 1). work: is the net being worked.
func show(t: float, units: int, tuna: int, crates: float, work: bool) -> void:
	var F: Dictionary = TarNet.cfg.fish
	var stowed := int(floorf(units * crates))
	var big := mini(tuna, int(F.tunas)) if int(floorf(tuna * crates)) < tuna else 0
	big = mini(big, tuna - int(floorf(tuna * crates)))
	var up := t > float(TarNet.cfg.bag.from) and (units > stowed or big > 0)
	if fish.visible != up:
		fish.visible = up
	if up:
		var share := float(F.each) / float(F.most)
		var N := Vector4(t, stowed * share, minf(units * share, 1.0), big)
		if units * share > 1.0:
			N.y = float(stowed) / units
		fish.set_instance_shader_parameter(&"now", N)
		fish.set_instance_shader_parameter(&"own_boat", own)
		if t < float(F.spill[1]) + 1.0:
			var full := shape(minf(t, float(F.spill[0])), minf(units * share, 1.0), big > 0)
			fish.set_instance_shader_parameter(&"bag", bag(t))
			fish.set_instance_shader_parameter(&"hang", (bag(t) - (_bag(t, 0) + _bag(t, 1)) * 0.5 + Vector3(0, -0.001, 0)).normalized())
			fish.set_instance_shader_parameter(&"full", Vector2(full.x, full.y))
	var S := shape(t, minf(units * float(F.each) / float(F.most), 1.0), big > 0)
	var held := t > float(TarNet.cfg.bag.from) and S.w < 1.0
	if pouch.visible != held:
		pouch.visible = held
	if held:
		pouch.set_instance_shader_parameter(&"a", _bag(t, 0))
		pouch.set_instance_shader_parameter(&"b", _bag(t, 1))
		pouch.set_instance_shader_parameter(&"c", _bag(t, 2))
		pouch.set_instance_shader_parameter(&"shape", S)
	var wet := work and t > float(TarNet.C.back) and t < float(TarNet.C.end) + 1.5
	if drops.visible != wet:
		drops.visible = wet
	if wet:
		drops.set_instance_shader_parameter(&"now", t)
	if work and t > _t and t - _t < 1.0:
		for r in rings:
			if r[0] > _t and r[0] <= t:
				NetShow.ring_at(_boat, Vector2(r[1], r[2]), r[4], r[3])
	_t = t


static func bag(t: float) -> Vector3:
	return _bag(t, 2)


## 0, 1: its neck in the after and in the fore man's hands; 2: its middle.
static func _bag(t: float, what: int) -> Vector3:
	var last := _bags.size() / 3 - 1
	var f := clampf(t * _fps, 0.0, last - 0.001)
	var i := int(f)
	return _bags[i * 3 + what].cubic_interpolate(_bags[i * 3 + 3 + what], _bags[maxi(i - 1, 0) * 3 + what], _bags[mini(i + 2, last) * 3 + what], f - i)


## How the water lies round the boat (TarShow.ride).
func ride(w: Vector3) -> void:
	if drops.visible:
		drops.set_instance_shader_parameter(&"water", w)
	if pouch.visible:
		pouch.set_instance_shader_parameter(&"water", w)
		fish.set_instance_shader_parameter(&"water", w)

