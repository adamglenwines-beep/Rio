class_name Sea
extends MeshInstance3D
## The rolling sea (data/water.json -> rolling, shaders/water.gdshader).
##
## The surface itself rises and falls: a handful of long waves (Gerstner waves, the usual way
## games do a swell) are added together. Everything is worked out from where a spot is in the
## world, never from this sheet's own corners, so every sea in the game is the same sea: two
## islands a kilometre apart share one unbroken swell, and a later, bigger sea needs no change here.
##
## The same sums are done twice on purpose: in the shader (to draw) and in `height_at` below (so
## the game can ask "how high is the water here, right now": boats ride on that answer).
##
## Waves die away near land by rule: the shore map (scripts/shore_map.gd) says how far each spot
## is from the nearest land, and the waves are scaled down as that distance shrinks. Nothing is
## placed by hand, so a new island or harbour is calm at its own edges without being told.
##
## The sheet is one grid, fine in the middle and coarser outwards, that slides along under the
## camera in whole steps (so nothing swims) and grows when the camera pulls back. Waves too short
## for the grid where they are drawn are left out of the shape there and kept in the light only.

const MAX_WAVES := 8
static var cfg := {}                 # data/water.json -> rolling
static var grid_less := true          # SEA5: off for comparing (tests/qa)
static var _meshes := {}             # the grid, built once per set of mesh numbers
static var preset := ""              # which named sea is in use (data: rolling.preset; flag --sea=name)
static var _clock := 0.0             # the sea's own clock: game time, so it keeps step when a film is recorded
static var _clock_frame := -1
static var _pace := 1.0              # Y7: how fast it goes just now: 1 as time does, 0 = the game is paused
static var _step := 0.0              # Y7: by how many seconds it went on in this frame

var mat: ShaderMaterial
var rest_y := 0.0
var _num := {}                       # V13: this sea's own numbers, as setup() put them together
var strength := 1.0                  # this sea's own share of the wave heights (a harbour is calmer)
var shore_min := 0.0                 # how much of the waves is left right at the shore
var calm_from := 2.0
var calm_to := 34.0
var shore_img: Image                 # the shore map, kept for height_at
var shore_rect := Vector4(0, 0, 1, 1)
var after := Callable()               # H1: called each frame once every boat lies on the water: what hangs between boat and water (Mooring.ride)
var map_spot := Callable()           # optional: (Vector2) -> the spot's place in the shore map, or (INF, INF)
var waves: Array = []                # each: [dir: Vector2, k, height, reach, omega, phase, length]
var floats: Array = []               # things riding the water: {node, base, half_len, half_wid}
var _zoom := 1.0
var _even := 1.0                      # SEA5: how big the grid's squares count for the waves' shape: like _zoom, but it grows evenly with the distance
var _longest := 44.0                  # metres: the longest wave there is
var _coarse := 1.0                    # SEA5: which grid is on: squares this many times as big in the middle as the finest, over the same stretch of sea (0 = the flat one)
static var bend_on := true            # sea round one: crests bend (the shader does the same sums); Test tools, Sea: new foam
static var bend_m := 5.0             # metres (water.json rolling.bend)
var set_on := false                  # W3: the long waves rise and fall in sets (the shader does the same sums)
var set_dir := Vector2(0, -1)
var set_k := 0.0
var set_w := 0.0
var set_amount := 0.0
var set_from := 25.0


static func numbers() -> Dictionary:
	if cfg.is_empty():
		var all: Dictionary = JSON.parse_string(FileAccess.open("res://data/water.json", FileAccess.READ).get_as_text())
		cfg = all.get("rolling", {})
		cfg["calmer"] = all.get("lace", {})
		cfg["rough"] = all.get("rough", {})
		cfg["caps"] = all.get("open", {}).get("caps", [])
	return cfg


## V13: how much lower and rounder the waves are than the numbers in rolling.presets (data/water.json -> lace: height, sharp).
static func calmer() -> Dictionary:
	return numbers().get("calmer", {})


## ROUGH1: 0 = the sea of every day, 1 = that of a rough one (RoughSea.storm; main.gd tells it), and what each sea's waves are made for.
static var storm := 0.0
static var wave_no := 0                       # goes up whenever a sea's waves are made anew
var _storm := 0.0


## How many times as high as every day the waves of the open sea are now. (What gets in behind a wall is that much less a share of it: ShoreWaves.)
static func lift() -> float:
	return lerpf(1.0, float(numbers().get("rough", {}).get("height", 1.0)), storm)


## Sea round one (22 Dec 2026): where the waves think a spot is. Moving it a few metres to and fro along slow curves
## bends the crests, so the swell is no longer straight rows. The shader's bend() does the same.
static func bend(p: Vector2) -> Vector2:
	if not bend_on or bend_m <= 0.0:
		return p
	return p + bend_m * Vector2(sin(p.y * 0.023 + 1.1) + 0.5 * sin(p.y * 0.061 + p.x * 0.013), sin(p.x * 0.019 + 0.4) + 0.5 * sin(p.x * 0.053 - p.y * 0.017))


## The one clock every sea and every boat reads, in seconds. Since Y7 (26 Dec 2026) it is the ripples', the foam's, the net of light's and the
## boat ramps' too (their shaders went by Godot's own TIME, which goes on in a pause), and it stands still while the game is paused.
## Since 26 Dec 2026 (Adam: "Stop those too") everything else that moves by itself goes by it as well: clouds' shadows, grass and plants, smoke and fires, the lamps in the rooms.
## It counts from the start of the game and never starts again, so nothing jumps; after ten hours in one sitting a shader still knows it to 0.004 s.
static func now() -> float:
	return _clock


## Y7: is the water to stand still?
static func still() -> bool:
	return GameClock.paused()


## Y7: how fast the water's clock goes `delta` seconds later (0 to 1): it slows down to nothing within `eases` seconds of a pause and gathers way again after it.
static func pace(was: float, stop: bool, delta: float, eases: float) -> float:
	return move_toward(was, 0.0 if stop else 1.0, delta / maxf(eases, 0.001))


## How fast that clock goes just now (1 as time does, 0 = the game is paused), and by how many seconds it went on in this frame: for what has a clock of its own (kiln_smoke.gd).
static func going() -> float:
	return _pace


static func step() -> float:
	return _step


## Once a frame, whoever asks first (main.gd, or a sea where there is no main.gd): so it goes on too where there is no sea to be seen.
static func beat(delta: float) -> void:
	if Engine.get_process_frames() != _clock_frame:
		_clock_frame = Engine.get_process_frames()
		tick(delta)


## Y7: one frame goes by: the one place where the water's clock goes on, and where the shaders that have no sea of their own (boat ramps, plants, windows) are told the time.
static func tick(delta: float) -> void:
	_pace = pace(_pace, still(), delta, float(numbers().get("pause", {}).get("eases", 0.4)))
	_step = delta * _pace
	_clock += _step
	RenderingServer.global_shader_parameter_set(&"sea_now", _clock)


## m: the water material. y: the height of still water.
func setup(m: ShaderMaterial, y: float) -> void:
	numbers()
	mat = m
	rest_y = y
	var c := cfg.duplicate()
	# a preset is a named set of numbers laid over the ones above (calm, middle, lively)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sea="):
			preset = a.trim_prefix("--sea=")
	if preset == "":
		preset = str(cfg.get("preset", ""))
	var look: Dictionary = cfg.get("look", {}).duplicate()
	for key in cfg.get("presets", {}).get(preset, {}):
		if key == "look":
			look.merge(cfg.presets[preset].look, true)
		else:
			c[key] = cfg.presets[preset][key]
	for key in look:
		if key != "_about":
			m.set_shader_parameter(key, float(look[key]))
	m.set_shader_parameter("ripple_tex", load("res://textures/ripple_n.png"))
	m.set_shader_parameter("lace_tex", load("res://textures/foam_lace.png"))
	_num = c
	set_waves()
	bend_m = float(cfg.get("bend", 0.0))
	mat.set_shader_parameter("roll_bend", bend_m if bend_on else 0.0)
	mesh = _grid(cfg.get("mesh", {}))
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16000.0
	position = Vector3(0, y, 0)


## The waves from the numbers setup() put together: their heights, their shape and the sets. Called there, and again at the press of "Sea: calmer waves, lace foam" (V13).
func set_waves() -> void:
	var c := _num
	strength = float(c.get("scale", 1.0))
	shore_min = float(c.get("shore_min", 0.0))
	calm_from = float(c.get("calm_from", 2.0))
	calm_to = float(c.get("calm_to", 34.0))
	var steep := float(c.get("steep", 0.7))
	if SeaMend.lace():                                       # V13: lower and rounder; everything that asks for the water's height gets the same
		strength *= float(calmer().get("height", 1.0))
		steep *= float(calmer().get("sharp", 1.0))
	_storm = storm                                           # ROUGH1
	wave_no += 1
	var R: Dictionary = numbers().get("rough", {})
	var caps: Array = numbers().get("caps", [])
	if not R.is_empty():
		strength *= lift()
		steep = minf(steep * lerpf(1.0, float(R.sharp), storm), maxf(steep, 0.95))   # (at 1 they would fold over)
		if caps.size() == 2:
			mat.set_shader_parameter("open_caps", Vector2(caps[0], caps[1]).lerp(Vector2(R.caps[0], R.caps[1]), storm))
	var speed := float(c.get("speed", 1.0))
	waves.clear()
	_waves_told = true
	_longest = 0.0
	var list: Array = c.get("waves", [])
	var n: int = min(list.size(), MAX_WAVES)
	var total := 0.0
	for i in n:
		total += float(list[i][2]) * strength
	total = maxf(total, 0.001)
	for i in n:
		var w: Array = list[i]
		var ang := deg_to_rad(float(w[0]))
		var length := float(w[1])
		var height := float(w[2]) * strength
		var k := TAU / length
		# reach: how far the water slides forward and back, as a multiple of the height. It is
		# what sharpens the crests. The sharpening is shared out by height (the big swell gets
		# most of it), and adds up to `steep`, so the waves can never fold over one another.
		var reach: float = steep / (k * total)
		_longest = maxf(_longest, length)
		waves.append([Vector2(sin(ang), -cos(ang)), k, height, reach, sqrt(9.81 * k) * speed, float(i) * 1.7, length])
	var a: Array[Vector4] = []
	var b: Array[Vector4] = []
	for w in waves:
		a.append(Vector4(w[0].x, w[0].y, w[1], w[2]))
		b.append(Vector4(w[3], w[4], w[5], w[6]))
	while a.size() < MAX_WAVES:
		a.append(Vector4(0, 1, 1, 0))
		b.append(Vector4(0, 0, 0, 1.0e6))
	mat.set_shader_parameter("roll_count", waves.size())
	mat.set_shader_parameter("roll_a", a)
	mat.set_shader_parameter("roll_b", b)
	mat.set_shader_parameter("roll_total", maxf(total, 0.001))
	mat.set_shader_parameter("roll_calm_from", calm_from)
	mat.set_shader_parameter("roll_calm_to", calm_to)
	mat.set_shader_parameter("roll_shore_min", shore_min)
	mat.set_shader_parameter("roll_shade", float(c.get("shade", 1.0)))
	mat.set_shader_parameter("roll_bump", float(c.get("bump", 1.0)))
	mat.set_shader_parameter("whitecaps", float(c.get("whitecaps", 0.0)))
	mat.set_shader_parameter("cap_at", float(c.get("cap_at", 0.5)))
	# W3: sets. Groups of higher and lower long waves, waves_per_set of the longest wave to a group,
	# travelling the longest wave's way at half its speed (the speed of a group of real waves).
	var P: Dictionary = cfg.get("polish", {})
	set_amount = float(P.get("set_amount", 0.0)) if waves.size() > 0 else 0.0
	set_from = float(P.get("set_from", 25.0))
	if waves.size() > 0:
		var w0: Array = waves[0]
		set_dir = w0[0]
		set_k = float(w0[1]) / float(P.get("waves_per_set", 7.0))
		set_w = set_k * 0.5 * float(w0[4]) / float(w0[1])
	mat.set_shader_parameter("set_dir", set_dir)
	mat.set_shader_parameter("set_k", set_k)
	mat.set_shader_parameter("set_w", set_w)
	mat.set_shader_parameter("set_amount", set_amount)
	mat.set_shader_parameter("set_from", set_from)
	for key in P:
		var v = P[key]
		if key.begins_with("_") or key in ["set_amount", "set_from", "waves_per_set"]:
			continue
		if key == "glitter_turn_deg":
			mat.set_shader_parameter("glitter_turn", Vector2(cos(deg_to_rad(float(v))), sin(deg_to_rad(float(v)))))
		elif v is Array and v.size() == 2:
			mat.set_shader_parameter(key, Vector2(v[0], v[1]))
		elif v is Array:
			mat.set_shader_parameter(key, Color(v[0], v[1], v[2]))
		else:
			mat.set_shader_parameter(key, float(v))


## Hand over the shore map, so height_at can calm the waves near land as the shader does.
func set_shore(img: Image, rect: Vector4) -> void:
	shore_img = img
	_shore_w = float(img.get_width() - 1) if img != null else 0.0
	_shore_h = float(img.get_height() - 1) if img != null else 0.0
	shore_rect = rect


## Something that floats: it rises, falls and tips with the water under it.
func add_float(node: Node3D, half_len: float, half_wid: float) -> void:
	floats.append({"node": node, "base": node.transform, "half_len": half_len, "half_wid": half_wid, "hull": hull_kind(node), "roll": 0.0, "pitch": 0.0})


static var hull_keys := {}                    # v1.167: a boat model's file -> its kind number (a block of rows in the hull picture)
static var hull_tex: ImageTexture             # v1.313: every kind's half-widths, HULL_ROWS heights by HULL_N places along the hull
static var _hull_img: Image
static var hull_reach := PackedFloat32Array() # each kind's half length covered by the picture, in metres as drawn
const HULL_N := 64
const HULL_ROWS := 16
const HULL_KINDS := 8                          # (T1: eight, for whoever turns "New gozzo" and "New big boats" off and on in one sitting; water.gdshader has the same number)


## v1.167: the kind number of a boat's hull outline, measured once per model (see hull_shape).
static func hull_kind(node: Node3D) -> int:
	var key: String = node.scene_file_path if node.scene_file_path != "" else str(node.get_meta("hull_key", node.name))
	if hull_keys.has(key):
		return int(hull_keys[key])
	if _hull_img == null:
		_hull_img = Image.create_empty(HULL_N, HULL_ROWS * HULL_KINDS, false, Image.FORMAT_RF)
		hull_reach.resize(HULL_KINDS)
		hull_reach.fill(1.0)
	var k := mini(hull_keys.size(), HULL_KINDS - 1)       # a ninth kind shares the last one's outline (none yet)
	if hull_keys.size() < HULL_KINDS:
		var o := hull_shape(node)
		for r in HULL_ROWS:
			for i in HULL_N:
				_hull_img.set_pixel(i, k * HULL_ROWS + r, Color((o.half as PackedFloat32Array)[r * HULL_N + i], 0, 0))
		hull_reach[k] = float(o.reach)
		var img := _hull_img.duplicate() as Image
		img.convert(Image.FORMAT_RH)
		hull_tex = ImageTexture.create_from_image(img)
	hull_keys[key] = k
	return k


## v1.313: a boat's hull cut level by level, in metres as drawn, in the boat's own frame: HULL_ROWS heights from
## hulls.low to hulls.high over its waterline, each with the hull's half-width at HULL_N places along it (0 = no hull
## there). Read from the skin itself (the meshes' triangles in the hull paints, hulls.skins), so the hole in the sea
## can stay inside it at every height. Before, one outline was taken from the widest point in a band and widened, and a
## boat drawn smaller than its model (the tartana) got the hole of the full-size one.
static func hull_shape(boat: Node3D) -> Dictionary:
	var H: Dictionary = cfg.get("hulls", {})
	var lo := float(H.get("low", -0.6))
	var hi := float(H.get("high", 0.9))
	var skins: Array = H.get("skins", ["HullPaint", "HullBottom"])
	var tris := PackedVector3Array()
	var s := boat.transform.basis.get_scale()               # the size it is drawn at (BoatSizes)
	for m in boat.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		var shown := true
		var n: Node = mi
		while n != null and n != boat:                       # only what is shown (the other variants are hidden)
			if n is Node3D:
				shown = shown and (n as Node3D).visible
			n = n.get_parent()
		if not shown:
			continue
		if mi.mesh.has_meta("hull_skin"):                     # H1: one painted sheet for the whole boat: its planking is told apart in the model
			for q in (mi.mesh.get_meta("hull_skin") as PackedVector3Array):
				tris.append(q * s)
			continue
		for sidx in mi.mesh.get_surface_count():
			var mat0: Material = mi.mesh.surface_get_material(sidx)
			if mat0 == null or not mat0.resource_name in skins:
				continue
			var arr := mi.mesh.surface_get_arrays(sidx)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
			for i in idx:
				tris.append(v[i] * s)                          # the mesh's own frame: afloat, even for a hull lying tipped on a beach
	var half := PackedFloat32Array()
	half.resize(HULL_N * HULL_ROWS)
	var reach := 0.5
	for p in tris:
		reach = maxf(reach, absf(p.z))
	var gap := 2.0 * reach / float(HULL_N - 1)
	var rise := (hi - lo) / float(HULL_ROWS - 1)
	for t in range(0, tris.size(), 3):
		var t0 := tris[t]
		var t1 := tris[t + 1]
		var t2 := tris[t + 2]
		var r0 := maxi(int(ceil((minf(t0.y, minf(t1.y, t2.y)) - lo) / rise)) - 1, 0)
		var r1 := mini(int(floor((maxf(t0.y, maxf(t1.y, t2.y)) - lo) / rise)) + 1, HULL_ROWS - 1)
		for r in range(r0, r1 + 1):
			var y := lo + rise * r + 0.0003                  # (a hair off, so no corner lies exactly on the cut)
			var cut: Array[Vector3] = []
			for e in 3:
				var a := tris[t + e]
				var b := tris[t + (e + 1) % 3]
				if (a.y - y) * (b.y - y) < 0.0:
					cut.append(a.lerp(b, (y - a.y) / (b.y - a.y)))
			if cut.size() != 2:
				continue
			var p := cut[0] if cut[0].z < cut[1].z else cut[1]
			var q := cut[1] if cut[0].z < cut[1].z else cut[0]
			for i in range(maxi(int(ceil((p.z + reach) / gap)), 0), mini(int(floor((q.z + reach) / gap)), HULL_N - 1) + 1):
				var x := p.x if q.z - p.z < 0.00001 else lerpf(p.x, q.x, (i * gap - reach - p.z) / (q.z - p.z))
				half[r * HULL_N + i] = maxf(half[r * HULL_N + i], absf(x))
	# above the gunwale the skin ends: the hull keeps its last width there, so high water is still kept out
	for r in range(1, HULL_ROWS):
		for i in HULL_N:
			if half[r * HULL_N + i] <= 0.0 and lerpf(lo, hi, float(r) / float(HULL_ROWS - 1)) > 0.0:
				half[r * HULL_N + i] = half[(r - 1) * HULL_N + i]
	return {"half": half, "reach": reach}


## v1.167: tell the sea where the boats are, so it is left out inside them: the nearest to the camera
## first, at most hulls.most (the shader holds 32).
## Y11: how a thing that floats really lies, whatever tipped it (the waves, its sail, a boat ramp or a beach): x roll, y pitch (bow up), radians, as the water shader
## undoes them. Until 26 Dec 2026 only what the waves did was handed on: a boat drawn up a ramp had the sea in its stern.
static func lies(b: Basis) -> Vector2:
	var o := b.orthonormalized()
	return Vector2(atan2(o.x.y, o.y.y), asin(clampf(o.z.y, -1.0, 1.0)))


static var also := Vector3.INF          # WINDOW1: boats near this eye are on the list too (a town's window, for a moment; INF = none)


func _feed_hulls() -> void:
	var H: Dictionary = cfg.get("hulls", {})
	if mat == null:
		return
	if floats.is_empty():
		mat.set_shader_parameter("boat_count", 0)
		return
	var near := []
	var planes := LessPainting.view_planes(get_viewport().get_camera_3d() if is_inside_tree() else null)
	var also_near := []
	for f in floats:
		if not is_instance_valid(f.node):
			continue
		var t: Transform3D = (f.node as Node3D).global_transform if (f.node as Node3D).is_inside_tree() else (f.node as Node3D).transform
		if not planes.is_empty() and LessPainting.outside(planes, t.origin, 14.0):
			if also.is_finite():
				also_near.append([t.origin.distance_squared_to(also), f, t])
			continue                                          # HI1: every dot of the sea asks each boat on this list: only those in the picture
		near.append([Vector2(t.origin.x, t.origin.z).distance_squared_to(_cam_xz), f, t])
	near.sort_custom(func(a, b): return a[0] < b[0])
	var most := mini(int(H.get("most", 32)), 32)
	if not also_near.is_empty():                             # (where there is still room for them)
		also_near.sort_custom(func(a, b): return a[0] < b[0])
		near.append_array(also_near)
	var bs := PackedVector4Array()
	var tl := PackedVector4Array()
	for e in near.slice(0, most):
		var t: Transform3D = e[2]
		var fz := Vector2((e[1].base as Transform3D).basis.z.x, (e[1].base as Transform3D).basis.z.z).normalized()
		bs.append(Vector4(t.origin.x, t.origin.z, fz.y, fz.x))
		var tip := lies(t.basis)
		tl.append(Vector4(float(e[1].hull), tip.x, tip.y, t.origin.y))
	var n := bs.size()
	while bs.size() < 32:
		bs.append(Vector4(0, -9999, 1, 0))
		tl.append(Vector4.ZERO)
	mat.set_shader_parameter("boat_count", n)
	mat.set_shader_parameter("boats", bs)
	mat.set_shader_parameter("boat_tilt", tl)
	mat.set_shader_parameter("hull_tex", hull_tex)
	mat.set_shader_parameter("hull_reach", hull_reach)
	mat.set_shader_parameter("hull_low", float(H.get("low", -0.6)))
	mat.set_shader_parameter("hull_high", float(H.get("high", 0.9)))
	mat.set_shader_parameter("hull_inset", float(H.get("inset", 0.015)))


## FPS2: which entry of `floats` is this thing's? Remembered, because every boat that sails is asked for several times in every picture.
var _entry := {}                        # instance id -> its entry
func _float_of(node: Node3D) -> Dictionary:
	var f = _entry.get(node.get_instance_id())
	if f != null and is_same(f.node, node):
		return f
	for g in floats:
		if is_same(g.node, node):
			_entry[node.get_instance_id()] = g
			return g
	return {}


## Move a floating thing: it rides the sea at its new place from the next frame (C1).
func set_float_base(node: Node3D, base: Transform3D) -> void:
	var f := _float_of(node)
	if not f.is_empty():
		f.base = base


## Y1 (26 Dec 2026, Adam: "what jumped out was how much the boat was rocking"): is this boat tied up? A boat has its mooring rope on show exactly while it lies at
## a berth or a buoy (mooring.gd tie(), field_harbour.gd). The outpost's boat and the trading ship have none: they say so with "lies".
static func tied(node: Node3D) -> bool:
	if node.has_meta(&"lies"):
		return bool(node.get_meta(&"lies"))
	var line: Node3D = node.get_node_or_null(^"MooringLine")
	return line != null and line.visible


## H2: how much a floating thing leans besides what the waves do: a man's weight in it (radians: x sideways as roll, y lengthways as pitch).
func set_float_sway(node: Node3D, sway: Vector2) -> void:
	var f := _float_of(node)
	if not f.is_empty():
		f["sway"] = sway


## R9: how far out of the water a floating thing is: 1 = on a boat ramp (the sea leaves it be), 0 = afloat.
func set_float_dry(node: Node3D, dry: float) -> void:
	var f := _float_of(node)
	if not f.is_empty():
		f["dry"] = dry


## T2: how far a floating thing leans by itself, in radians, on top of riding the waves (a boat under sail; + = its port side goes up).
func set_float_lean(node: Node3D, lean: float) -> void:
	var f := _float_of(node)
	if not f.is_empty():
		f["lean"] = lean


## How much of the waves is left at p (x, z): 1 in open water, shore_min at the land's edge.
func calm_at(p: Vector2) -> float:
	if shore_img == null:
		return 1.0
	if map_spot.is_valid():                                 # several islands share the map (J1)
		p = map_spot.call(p)
		if is_inf(p.x):
			return 1.0
	var u := clampf((p.x - shore_rect.x) * shore_rect.z, 0.0, 1.0) * (shore_img.get_width() - 1)
	var v := clampf((p.y - shore_rect.y) * shore_rect.w, 0.0, 1.0) * (shore_img.get_height() - 1)
	var sd := shore_img.get_pixel(int(u), int(v)).r
	return lerpf(shore_min, 1.0, smoothstep(calm_from, calm_to, sd)) * (ShoreWaves.left(p, shore_rect) if map_spot.is_valid() else 1.0)      # (BW1: less behind walls)


## Y5 (26 Dec 2026): the highest the water can come at a spot: every wave at its top at once, in a set of high ones. It does not change with the clock, so the
## camera can keep clear of it without bobbing (orbit_camera.gd).
func highest_at(p: Vector2) -> float:
	var h := 0.0
	for w in waves:
		h += float(w[2]) * (1.0 + (set_amount if float(w[6]) >= set_from else 0.0))
	return rest_y + h * calm_at(p)


## Height of the water's surface at the spot (x, z) of the world, now (or at time t).
## The waves slide the water sideways as well as lifting it, so the answer is found by stepping
## back to the water that has been carried to this spot (two steps is plenty).
## Issue 4 (v1.149): `drawn` = only the waves the sea's grid actually shows there (the shader leaves out
## waves shorter than a few of its squares, and the moving surface stops far from the camera), so a
## boat rides the surface that is drawn, not waves nobody can see. false = every wave, as before.
func height_at(p: Vector2, t := -1.0, drawn := true) -> float:
	_numbers_now()
	if t < 0.0:
		t = now()
	var q := p
	var h := 0.0
	var sp := drawn_square(p) if drawn else 0.0
	var far := 1.0
	if drawn and _n_polish and _cam_seen:
		far = 1.0 - smoothstep(_n_far_from, _n_far_to, p.distance_to(_cam_xz))
	if far <= 0.0:                                          # the drawn sea is still there
		return rest_y
	var fits := PackedFloat32Array()                        # each wave's height here, worked out once (v1.273)
	for w in waves:
		fits.append(float(w[2]) * (smoothstep(4.0 * sp, 8.0 * sp, float(w[6])) if drawn else 1.0))
	var sets: bool = set_amount > 0.0 and _n_polish
	for step in 3:
		var calm := calm_at(q) * far
		var off := Vector2.ZERO
		var qb := bend(q)
		h = 0.0
		var env := 1.0
		if sets:   # W3: sets, as the shader
			env = 1.0 + set_amount * sin(set_k * set_dir.dot(q) - set_w * t + 0.4)
		for i in fits.size():
			var amp: float = fits[i] * calm                 # as the shader's `fit`
			if amp == 0.0:
				continue
			var w: Array = waves[i]
			var f: float = w[1] * w[0].dot(qb) - w[4] * t + w[5]
			off += w[0] * (w[3] * amp * cos(f))
			h += amp * (env if float(w[6]) >= set_from else 1.0) * sin(f)
		q = p - off
	return rest_y + h


## v1.273: the numbers height_at needs from the material, read once a frame (reading a material is slow).
var _n_frame := -1
var _n_polish := false
var _n_far_from := 400.0
var _n_far_to := 1000.0
func _numbers_now() -> void:
	if _n_frame == Engine.get_process_frames():
		return
	_n_frame = Engine.get_process_frames()
	if mat == null:
		return
	var v = mat.get_shader_parameter("polish_on")
	_n_polish = v != null and float(v) > 0.5
	v = mat.get_shader_parameter("wave_far_from")
	_n_far_from = float(v) if v != null else 400.0
	v = mat.get_shader_parameter("wave_far_to")
	_n_far_to = float(v) if v != null else 1000.0


## Issue 4: the size of the sea grid's squares at p (metres), as the shader sees it (UV.x * roll_zoom).
func drawn_square(p: Vector2) -> float:
	var m: Dictionary = cfg.get("mesh", {})
	var cell := float(m.get("cell", 1.0))
	var inner := float(m.get("inner", 56.0))
	var grow := float(m.get("grow", 1.07))
	var lx := absf(p.x - position.x) / _zoom
	var lz := absf(p.y - position.z) / _zoom
	var d := maxf(lx, lz)
	var step := cell if d < inner else cell + (d - inner) * (grow - 1.0)
	return step * _even


var _cam_xz := Vector2.ZERO
var _cam_seen := false


func _process(_delta: float) -> void:
	var _fz := Time.get_ticks_usec()                         # O4: a named part of the freeze log
	_all_afloat(_delta)
	FreezeLog.part("the sea and wakes", _fz)


func _all_afloat(_delta: float) -> void:
	if mat == null:
		return
	var cam3 := get_viewport().get_camera_3d()
	if cam3:
		_cam_xz = Vector2(cam3.global_position.x, cam3.global_position.z)
		_cam_seen = true
	beat(_delta)                                         # once a frame, however many seas there are
	mat.set_shader_parameter("roll_time", now())
	if storm != _storm and (absf(storm - _storm) > 0.02 or storm == 0.0 or storm == 1.0):   # ROUGH1: it gets up and goes down slowly
		set_waves()
	_follow_camera()
	if floats.is_empty():
		_feed_hulls()
		return
	var bob: Dictionary = cfg.get("bob", {})
	var planes: Array = cam3.get_frustum() if cam3 else []
	var follow := float(bob.get("follow", 1.0))
	var tip := float(bob.get("tip", 1.0))
	var most := deg_to_rad(float(bob.get("max_tip_deg", 9.0)))
	var B: Dictionary = bob.get("berth", {})                 # Y1: how a boat lies that is tied up
	var quiet_lift := float(B.get("follow", 1.0))
	var quiet_tip := float(B.get("tip", 1.0))
	var G: Dictionary = B.get("big", {})                     # (a tartana or a leudo: heavier, so it moves less)
	var slow := float(B.get("slow", 1.0))
	var settles := maxf(0.01, float(B.get("settles", 1.0)))
	for i in range(floats.size() - 1, -1, -1):               # boats that have gone (v1.59: fishing boats come and go)
		if not is_instance_valid(floats[i].node):
			floats.remove_at(i)
			_entry.clear()                                     # (FPS2: found again when next asked for)
	_ride_turn += 1
	_ride_begin()
	var eye3 := cam3.global_position if cam3 else Vector3.ZERO
	var mid_sq := pow(float(bob.get("mid_m", INF)), 2.0) if cam3 else INF
	var far_sq := pow(float(bob.get("far_m", INF)), 2.0) if cam3 else INF
	var nth := 0
	for f in floats:
		var node: Node3D = f.node
		if not is_instance_valid(node):
			continue
		var base: Transform3D = f.base
		var rests := 1.0 if tied(node) else 0.0                # Y1: goes over into the quiet of its berth in a few seconds, and out of it again
		f["rest"] = move_toward(float(f.get("rest", rests)), rests, _step / settles)      # (Y7: the sea's own seconds: in a pause it stays as it lies)
		# v1.273: a boat nowhere near the picture (30 m or more outside it) does not bob
		if cam3 and planes.size() > 0:
			var out := false
			for pl in planes:
				if pl.distance_to(base.origin) > 30.0:
					out = true
					break
			if out:
				continue
		var wet := 1.0 - float(f.get("dry", 0.0))
		if follow * wet <= 0.0:
			f.roll = float(f.get("lean", 0.0)) * wet
			node.transform = base if f.roll == 0.0 else Transform3D(base.basis * Basis(Vector3.BACK, f.roll), base.origin)
			f.pitch = 0.0
			continue
		var calm := smoothstep(0.0, 1.0, float(f.rest))        # Y1: 0 = free on the sea, 1 = tied up
		# FPS2: far from the eye the water under a boat is asked for every second or third picture only; what it does to the boat stays until then (the boat itself sails on in each)
		var every := 1
		var off2 := base.origin.distance_squared_to(eye3)
		if off2 > far_sq:
			every = 3 if calm > 0.5 else 2                      # (one that is free on the sea rocks far more)
		elif off2 > mid_sq and calm > 0.5:
			every = 2
		var had: PackedFloat64Array = f.get("had", NOTHING)      # [the picture it was worked out in, the picture it was last seen in, lift, up, over]
		nth += 1
		if every == 1 or had.is_empty() or had[1] != _ride_turn - 1 or (_ride_turn + nth) % every == 0:
			var big := calm > 0.0 and node.has_meta(&"big_boat")
			had = _ride_on(f, base, calm, float(G.get("follow", quiet_lift)) if big else quiet_lift, float(G.get("tip", quiet_tip)) if big else quiet_tip, slow, had, every)
		had[1] = _ride_turn
		f["had"] = had
		var lift := had[2] * follow * wet
		var up := had[3] * tip * (1.0 - calm) + had[5]
		var over := had[4] * tip * (1.0 - calm) + had[6]
		var pitch := clampf(up, -most, most) * wet
		var roll := clampf(over, -most, most) * wet + float(f.get("lean", 0.0)) * wet   # T2: the hole in the sea leans with it (_feed_hulls)
		var sway: Vector2 = f.get("sway", Vector2.ZERO)        # H2
		roll += sway.x * wet
		pitch += sway.y * wet
		var t := base
		t.basis = base.basis * Basis.from_euler(Vector3(-pitch, 0.0, roll))
		t.origin.y += lift
		node.transform = t
		f.roll = roll
		f.pitch = pitch
	_feed_hulls()
	if after.is_valid():
		after.call()


# ---------------------------------------------------------------- FPS2: many boats at once
# The same sums as height_at(), for the four spots under a boat together: what is the same for all boats is worked out once a picture, what is the same for the four spots once a boat.
# The waves carry the water to and fro, so height_at() looks for the water that has been carried to a spot in three steps. A boat seen in the last picture begins where that one ended: one step.
const NOTHING: PackedFloat64Array = []
var _ride_turn := 0
var _w_dir := PackedVector2Array()      # each wave: which way it runs, times how close its crests are
var _w_off := PackedVector2Array()      # ... and times how far it carries the water
var _w_high := PackedFloat64Array()
var _w_long := PackedFloat64Array()
var _w_pace := PackedFloat64Array()
var _w_from := PackedFloat64Array()
var _w_sets := PackedByteArray()
var _w_of: Array = []
var _calm_now := false                  # does the calm behind walls count just now? (ShoreWaves.on, once a picture)
var _waves_told := false                # set_waves() made them anew
var _shore_w := 0.0                     # the shore's picture: its last column and row
var _shore_h := 0.0


func _ride_begin() -> void:
	_numbers_now()
	if not is_same(_w_of, waves) or _w_high.size() != waves.size() or _waves_told:
		_waves_told = false
		_w_of = waves
		_w_dir.clear(); _w_off.clear(); _w_high.clear(); _w_long.clear(); _w_pace.clear(); _w_from.clear(); _w_sets.clear()
		for w in waves:
			_w_dir.append((w[0] as Vector2) * float(w[1]))
			_w_off.append((w[0] as Vector2) * float(w[3]))
			_w_high.append(float(w[2]))
			_w_long.append(float(w[6]))
			_w_pace.append(float(w[4]))
			_w_from.append(float(w[5]))
			_w_sets.append(1 if float(w[6]) >= set_from else 0)
	_calm_now = map_spot.is_valid() and ShoreWaves.on()


## [picture, picture, lift, up, over (as they follow from the open water), up, over (what the ropes leave of it)] for a boat at `base`.
func _ride_on(f: Dictionary, base: Transform3D, calm: float, lifts: float, tips: float, slow: float, had: PackedFloat64Array, every: int) -> PackedFloat64Array:
	var hl := float(f.half_len)
	var hw := float(f.half_wid)
	var c := Vector2(base.origin.x, base.origin.z)
	var fw := Vector2(base.basis.z.x, base.basis.z.z).normalized() * hl
	var sd := Vector2(base.basis.x.x, base.basis.x.z).normalized() * hw
	var warm := had.size() == 7 and _ride_turn - int(had[0]) <= every + 1 and f.has("offs") and c.distance_squared_to(f.was_at) < 1.0
	var offs: PackedVector2Array = f.offs if warm else PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	var far := 1.0
	if _n_polish and _cam_seen:
		far = 1.0 - smoothstep(_n_far_from, _n_far_to, c.distance_to(_cam_xz))
	var out := PackedFloat64Array([_ride_turn, _ride_turn, 0.0, 0.0, 0.0, 0.0, 0.0])
	f["was_at"] = c
	if far <= 0.0:                                          # the drawn sea is still there
		return out
	var sp := drawn_square(c)
	var shift := Vector2.ZERO                               # (its island's place in the packed map; INF = no island near)
	if map_spot.is_valid():
		shift = map_spot.call(c) - c
	var steps := 1 if warm else 3
	var t := now()
	var h := _four(c, fw, sd, sp, far, shift, t, offs, 0, steps)
	out[2] = (h.x + h.y + h.z + h.w) * 0.25 * lerpf(1.0, lifts, calm)
	if calm < 1.0:
		out[3] = atan2(h.x - h.y, 2.0 * hl)
		out[4] = atan2(h.z - h.w, 2.0 * hw)
	if calm > 0.0:                                         # its ropes hold it: a small share of the lean, on a slower sea
		var h2 := _four(c, fw, sd, sp, far, shift, t * slow, offs, 4, steps)
		out[5] = atan2(h2.x - h2.y, 2.0 * hl) * tips * calm
		out[6] = atan2(h2.z - h2.w, 2.0 * hw) * tips * calm
	f["offs"] = offs
	return out


## How high the drawn water stands over its rest at c + fw, c - fw, c + sd and c - sd. offs: how far the water there has been carried, from k0 on; the new answer goes back into it.
func _four(c: Vector2, fw: Vector2, sd: Vector2, sp: float, far: float, shift: Vector2, t: float, offs: PackedVector2Array, k0: int, steps: int) -> Vector4:
	var out := Vector4.ZERO
	var sets: bool = set_amount > 0.0 and _n_polish
	var bends := bend_on and bend_m > 0.0
	var open := is_inf(shift.x)
	var n := _w_high.size()
	var high := PackedFloat64Array()
	var phase := PackedFloat64Array()
	var which := PackedInt32Array()
	for i in n:
		var a := _w_high[i] * far
		if sp * 8.0 > _w_long[i]:
			a *= smoothstep(4.0 * sp, 8.0 * sp, _w_long[i])
		if a > 0.0:
			which.append(i)
			high.append(a)
			phase.append(_w_from[i] - _w_pace[i] * t)
	var m := which.size()
	for p in 4:
		var at := c + (fw if p == 0 else -fw if p == 1 else sd if p == 2 else -sd)
		var off := offs[k0 + p]
		var h := 0.0
		for step in steps:
			var q := at - off
			var calm := 1.0
			if shore_img != null and not open:
				calm = _calm(q + shift)
			off = Vector2.ZERO
			h = 0.0
			if calm > 0.0:
				var env := 1.0
				if sets:   # W3: sets, as the shader
					env = 1.0 + set_amount * sin(set_k * set_dir.dot(q) - set_w * t + 0.4)
				var qb := q
				if bends:
					qb = q + bend_m * Vector2(sin(q.y * 0.023 + 1.1) + 0.5 * sin(q.y * 0.061 + q.x * 0.013), sin(q.x * 0.019 + 0.4) + 0.5 * sin(q.x * 0.053 - q.y * 0.017))
				for i in m:
					var w := which[i]
					var a := high[i] * calm
					var x := _w_dir[w].dot(qb) + phase[i]
					off += _w_off[w] * (a * cos(x))
					h += (a * env if _w_sets[w] == 1 else a) * sin(x)
		offs[k0 + p] = off
		out[p] = h
	return out


## calm_at() for a spot of the packed map.
func _calm(p: Vector2) -> float:
	var u := clampf((p.x - shore_rect.x) * shore_rect.z, 0.0, 1.0) * _shore_w
	var v := clampf((p.y - shore_rect.y) * shore_rect.w, 0.0, 1.0) * _shore_h
	var k := lerpf(shore_min, 1.0, smoothstep(calm_from, calm_to, shore_img.get_pixel(int(u), int(v)).r))
	return k * ShoreWaves.left_there(p, shore_rect) if _calm_now else k


## Keep the fine middle of the grid under what the camera is looking at.
func _follow_camera() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var L := _lie(cam.global_position, -cam.global_transform.basis.z, cam.fov)
	if L.coarse != _coarse:
		_coarse = L.coarse
		mesh = _grid(cfg.get("mesh", {}), _coarse)
	if L.even != _even:
		_even = L.even
		mat.set_shader_parameter("roll_even", _even)
	position = L.at
	if L.wide != _zoom:
		_zoom = L.wide
		scale = Vector3(_zoom, 1.0, _zoom)
		mat.set_shader_parameter("roll_zoom", _zoom)


## Where the grid lies and how large its squares are for an eye at `from` that looks along `dir`: {"coarse", "even", "wide", "at"}.
func _lie(from: Vector3, dir: Vector3, fov: float) -> Dictionary:
	var focus := Vector3(from.x, rest_y, from.z)
	var dist := absf(from.y - rest_y)
	if dir.y < -0.02 and from.y > rest_y:
		var t: float = minf((rest_y - from.y) / dir.y, 600.0)
		focus = from + dir * t
		dist = t
	# further away, the same grid is stretched: bigger squares, wider cover, in doublings
	var M: Dictionary = cfg.get("mesh", {})
	var zoom: float = pow(2.0, floor(log(maxf(dist / float(M.get("zoom_at", 70.0)), 1.0)) / log(2.0)))
	zoom = minf(zoom, 8.0)
	# SEA5: and the nearest water in the picture says how big the squares may be. Where triangles are only a few dots wide the graphics card works out every dot
	# along their edges two or three times, so there are no more of them than the waves need; from high up, where the waves are not raised at all any more, hardly any.
	var even := zoom
	var coarse := 1.0
	if grid_less and dir.y < -0.02:
		var near := (from.y - rest_y) / sin(minf(asin(-dir.y) + deg_to_rad(fov) * 0.5, PI * 0.5))
		even = maxf(zoom, near / float(M.get("even_at", 40.0)))
		coarse = maxf(pow(2.0, floor(log(maxf(near / float(M.get("near_at", 19.0)), 1.0)) / log(2.0))) / zoom, 1.0)
		if even * float(M.get("cell", 1.0)) * 4.0 >= _longest:      # (no wave has any height left: see `fit` in the shader)
			coarse = 0.0
	var wide := zoom * maxf(coarse, 1.0)
	var snap := 8.0 * wide
	return {"coarse": coarse, "even": even, "wide": wide, "at": Vector3(snappedf(focus.x, snap), rest_y, snappedf(focus.z, snap))}


## WINDOW1: the same sea as it lies for another eye, as a thing of its own (the town's window, for a moment: wherever the player is, the horizon stands at the same height in its picture).
## again(): what goes on in the sea from picture to picture is handed on to it.
func other(eye: Vector3, dir: Vector3, fov: float) -> MeshInstance3D:
	var L := _lie(eye, dir, fov)
	var o := MeshInstance3D.new()
	o.mesh = _grid(cfg.get("mesh", {}), L.coarse)
	var om: ShaderMaterial = mat.duplicate()
	om.set_shader_parameter("roll_even", L.even)
	om.set_shader_parameter("roll_zoom", L.wide)
	o.material_override = om
	o.extra_cull_margin = extra_cull_margin
	o.cast_shadow = cast_shadow
	o.position = L.at
	o.scale = Vector3(L.wide, 1.0, L.wide)
	return o


func again(o: MeshInstance3D) -> void:
	for k in [&"roll_time", &"boats", &"boat_tilt", &"boat_count"]:
		(o.material_override as ShaderMaterial).set_shader_parameter(k, mat.get_shader_parameter(k))


## One grid: squares of `cell` metres out to `inner`, then each one `grow` times the last, out
## to `reach`. Every point carries the size of the squares round it (in UV.x), so the shader
## knows which waves the grid can hold there.
## SEA5: coarse: this grid is drawn so many times as large as the plain one would be, and reaches just as far; 0 = for a sea without waves: a few big squares.
static func _grid(m: Dictionary, coarse := 1.0) -> ArrayMesh:
	var cell := float(m.get("cell", 1.0))
	var inner := float(m.get("inner", 56.0))
	var grow := float(m.get("grow", 1.07))
	var reach := float(m.get("reach", 1500.0))
	var key := "%s/%s/%s/%s/%s" % [cell, inner, grow, reach, coarse]
	if _meshes.has(key):
		return _meshes[key]
	var half := PackedFloat32Array([0.0])
	var x := 0.0
	var step := cell
	while x < reach:
		if x >= inner:
			step *= grow
		x += step
		half.append(x)
	if coarse != 1.0:                                         # SEA5: it ends where the plain one does
		var end := x
		half = PackedFloat32Array([0.0])
		x = 0.0
		step = cell if coarse > 0.0 else float(m.get("flat", 32.0))
		if coarse == 0.0:
			inner = end
		else:
			end /= coarse
		while x + step < end:
			if x >= inner:
				step *= grow
			x += step
			half.append(minf(x, end))
		if half[-1] < end:
			half.append(end)
	var axis := PackedFloat32Array()
	for i in range(half.size() - 1, 0, -1):
		axis.append(-half[i])
	axis.append_array(half)
	var n := axis.size()
	var gap := PackedFloat32Array()
	gap.resize(n)
	for i in n:
		var a: float = axis[i] - axis[i - 1] if i > 0 else 0.0
		var b: float = axis[i + 1] - axis[i] if i < n - 1 else 0.0
		gap[i] = maxf(a, b)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	verts.resize(n * n)
	norms.resize(n * n)
	uvs.resize(n * n)
	for iz in n:
		for ix in n:
			var k := iz * n + ix
			verts[k] = Vector3(axis[ix], 0.0, axis[iz])
			norms[k] = Vector3.UP
			uvs[k] = Vector2(maxf(gap[ix], gap[iz]), 0.0)
	var idx := PackedInt32Array()
	idx.resize((n - 1) * (n - 1) * 6)
	var o := 0
	for iz in n - 1:
		for ix in n - 1:
			var p := iz * n + ix
			idx[o] = p
			idx[o + 1] = p + 1
			idx[o + 2] = p + n
			idx[o + 3] = p + 1
			idx[o + 4] = p + n + 1
			idx[o + 5] = p + n
			o += 6
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_meshes[key] = am
	return am
