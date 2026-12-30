class_name Wakes
extends Node3D
## T2: the wakes of the tartane and leudi (V14, 26 Dec 2026: and of the gozzi, rowed or under sail, smaller): one flat strip of foam behind each while it moves (shaders/wake.gdshader lays it on the waves). Drawing only.
## It looks at what floats on the sea (Sea.floats) and picks out the boats of the kinds in data/big_boats.json, block "wake", old models and new; nothing
## else has to tell it anything. For each it keeps a handful of points where the stern has been. A strip is drawn only near the eye.
## Off: Test tools "Wakes", --nowakes.

const POINTS := 24                      # as in the shader
## what the strip needs of the sea's own numbers, by the same names
const FROM_SEA: Array[StringName] = ["noise_tex", "foam_age_tex", "shore_tex", "shore_rect", "isle_n", "isle_home", "isle_box", "isle_shift", "roll_count", "roll_a", "roll_b",
	"roll_calm_from", "roll_calm_to", "roll_shore_min", "roll_bump", "roll_bend", "polish_on", "set_dir", "set_k", "set_w", "set_amount", "set_from", "wave_far_from", "wave_far_to",
	"sea3_foam", "sea3_air", "hull_tex", "hull_reach", "hull_low", "hull_high", "hull_inset"]

static var _mesh: ArrayMesh

var sea: Sea
var cfg := {}
var wakes := {}                         # boat's instance id -> what is known of it (see _new)
var _clock := 0.0                       # seconds, standing still on pause
var _look := 0.0
var _round := 1                         # goes up when all wakes are taken away: then everything that floats is looked at anew
var _part := 0                          # which of the sea's slow numbers are handed on next
var _turn := 0                          # counts frames: a trail is laid one frame in three, far from the eye one in nine


func _init(of: Sea) -> void:
	sea = of
	name = "Wakes"
	cfg = BigBoats.numbers().get("wake", {})
	process_priority = 5                                       # after the boats have moved and the sea has its clock


static func on() -> bool:
	return StoneRun.on("wakes")


## How strong a wake is at so many metres a second (0 to 1). ahead: how fast it goes the way it points; astern there is none.
static func strength(ahead: float, C: Dictionary) -> float:
	var v: Array = C.speed
	return pow(clampf((ahead - float(v[0])) / (float(v[1]) - float(v[0])), 0.0, 1.0), float(C.rise))


## The stern has come to `stern`: lay points behind it, one every `gap` metres, newest first. trail: [x, z, when, how strong] each.
static func lay(trail: PackedVector4Array, stern: Vector2, gap: float, when: float, strong: float) -> PackedVector4Array:
	var last := Vector2(trail[0].x, trail[0].y)
	var left := last.distance_to(stern)
	var n := 0
	while left >= gap and n < POINTS:
		last = last.move_toward(stern, gap)
		left -= gap
		trail.insert(0, Vector4(last.x, last.y, when, strong))
		n += 1
	trail.resize(POINTS)
	return trail


## Nothing behind it yet: every point lies at the stern and is long worn out.
static func bare(stern: Vector2) -> PackedVector4Array:
	var t := PackedVector4Array()
	t.resize(POINTS)
	t.fill(Vector4(stern.x, stern.y, -1000.0, 0.0))
	return t


func _process(delta: float) -> void:
	var _fz := Time.get_ticks_usec()                         # O4: a named part of the freeze log
	_all_wakes(delta)
	FreezeLog.part("the sea and wakes", _fz)


func _all_wakes(delta: float) -> void:
	if not on() or cfg.is_empty() or sea == null or sea.mat == null:
		if not wakes.is_empty():
			clear()
		return
	var dt := 0.0 if Growth.speed == "paused" else delta
	_clock += dt
	_look -= delta
	var fresh := _look <= 0.0
	if fresh:                                                 # twice a second: which boats there are, and the sea's slow numbers
		_look = 0.5
		_part = (_part + 1) % 5
		_find()
	var cam := get_viewport().get_camera_3d()
	var eye := cam.global_position if cam != null else Vector3(0, 1e6, 0)
	var planes: Array = cam.get_frustum() if cam != null else []
	_turn = (_turn + 1) % 9
	var n := 0
	for id in wakes.keys():
		var w: Dictionary = wakes[id]
		n += 1
		if w.still:                                             # T2, 25 Dec: it lies at its berth and what it left is worn away (most boats): one look in nine frames whether it moves
			w.late += dt
			if (_turn + n) % 9 != 0:
				continue
		var near: bool = eye.distance_squared_to(Vector3(w.at.x, sea.rest_y, w.at.y)) < pow(float(cfg.gone[1]) + 20.0, 2.0)
		if not w.still:
			w.late += dt
		if (_turn + n) % (3 if near else 9) == 0:              # (what is drawn is at the stern in every frame all the same: _draw, and the shader's first piece)
			_follow(w, w.late)
			w.laid = true
			w.still = _clock - float(w.moved) > float(cfg.life)
			w.late = 0.0
		if w.node == null and _clock - float(w.moved) > float(cfg.life):
			_drop(id)
			continue
		var seen := near and _clock - float(w.moved) < float(cfg.life)
		if seen:                                              # not in the picture: nothing to hand to the graphics card
			var reach := float(cfg.kinds[w.kind].long) + 12.0
			for p: Plane in planes:
				if p.distance_to(Vector3(w.at.x, sea.rest_y, w.at.y)) > reach:
					seen = false
					break
		_draw(w, seen, fresh)


func clear() -> void:
	for id in wakes.keys():
		_drop(id)
	_round += 1


func _drop(id: int) -> void:
	if wakes[id].mi != null:
		wakes[id].mi.queue_free()
	wakes.erase(id)


func _find() -> void:
	for f in sea.floats:
		if int(f.get("wake", 0)) == _round:                    # T2, 25 Dec: looked at already (most of what floats leaves none)
			continue
		f["wake"] = _round
		if not is_instance_valid(f.node) or wakes.has((f.node as Node3D).get_instance_id()):
			continue
		var kind := BigBoats.kind_of(f.node)
		if not cfg.kinds.has(kind) and kind.contains("gozzo"):
			kind = "gozzo"                                     # V14: one kind of wake for every boat, the small ones too (not with the shore of before)
		if not cfg.kinds.has(kind) or (kind == "gozzo" and not StoneRun.on("sea_shore")):
			continue
		var base: Transform3D = f.base
		var h := Vector2(base.basis.z.x, base.basis.z.z).normalized()
		var at := Vector2(base.origin.x, base.origin.z)
		var reach := float(Sea.hull_reach[int(f.hull)])
		wakes[(f.node as Node3D).get_instance_id()] = {"node": f.node, "float": f, "kind": kind, "at": at, "head": h, "strong": 0.0, "reach": reach, "moved": -1000.0, "run": 0.0, "late": 0.0, "still": false, "laid": true, "grid": Vector4.ZERO,
			"trail": bare(at - h * reach), "mi": null, "mat": null}


## Where the boat is now, how fast it goes, and the points behind it.
func _follow(w: Dictionary, dt: float) -> void:
	if w.node != null and not is_instance_valid(w.node):      # the boat is gone: what it left wears away
		w.node = null
	if dt <= 0.0:
		return
	var want := 0.0
	if w.node != null and (w.node as Node3D).is_visible_in_tree():
		var base: Transform3D = w.float.base
		var at := Vector2(base.origin.x, base.origin.z)
		w.head = Vector2(base.basis.z.x, base.basis.z.z).normalized()
		var step: Vector2 = at - w.at
		w.at = at
		var stern: Vector2 = at - w.head * float(w.reach)
		if step.length() > float(cfg.jump) or (step.dot(w.head) < -0.001 and w.strong < 0.02):   # set down somewhere else, or backing off its berth
			w.trail = bare(stern)
			w.strong = 0.0
		else:
			want = strength(step.dot(w.head) / dt, cfg) * float(cfg.kinds[w.kind].get("strong", 1.0)) * (1.0 - float(w.float.get("dry", 0.0)))
			w.strong = lerpf(want, w.strong, exp(-dt / float(cfg.settle)))
			var newest := Vector2(w.trail[0].x, w.trail[0].y)
			w.run = fmod(w.run + _gap(w) * floorf(newest.distance_to(stern) / _gap(w) + 0.0001), 3000.0)
			w.trail = lay(w.trail, stern, _gap(w), _clock, w.strong)
	else:
		w.strong = lerpf(0.0, w.strong, exp(-dt / float(cfg.settle)))
	if w.strong > 0.01:
		w.moved = _clock


func _gap(w: Dictionary) -> float:
	return float(cfg.kinds[w.kind].long) / float(POINTS - 2)


func _draw(w: Dictionary, seen: bool, fresh: bool) -> void:
	if w.mi != null:
		w.mi.visible = seen
	if not seen:
		return
	var made: bool = w.mi == null
	if made:
		var mi := MeshInstance3D.new()
		mi.mesh = _strip()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var r := float(cfg.kinds[w.kind].long) + 12.0
		mi.custom_aabb = AABB(Vector3(-r, -3, -r), Vector3(2 * r, 6, 2 * r))
		w.mat = ShaderMaterial.new()
		w.mat.shader = load("res://shaders/wake.gdshader")
		mi.material_override = w.mat
		add_child(mi)
		w.mi = mi
		_look_numbers(w)
	var m: ShaderMaterial = w.mat
	if made or fresh:
		for i in range(0 if made else _part, FROM_SEA.size(), 1 if made else 5):   # (a fifth of them each time)
			var k: StringName = FROM_SEA[i]
			var v = sea.mat.get_shader_parameter(k)
			if v != null:
				m.set_shader_parameter(k, v)
	var at: Vector2 = w.at
	var head: Vector2 = w.head
	if w.node != null and is_instance_valid(w.node):          # (its trail is a frame or two behind)
		var base: Transform3D = w.float.base
		at = Vector2(base.origin.x, base.origin.z)
		head = Vector2(base.basis.z.x, base.basis.z.z).normalized()
	w.mi.position = Vector3(at.x, sea.rest_y, at.y)
	m.set_shader_parameter(&"roll_time", Sea.now())
	m.set_shader_parameter(&"boat", Vector4(at.x, at.y, head.x, head.y))
	if w.node != null and is_instance_valid(w.node):          # (how it leans, pitches and rides just now: no foam inside it)
		m.set_shader_parameter(&"lies", Vector3(Sea.lies((w.node as Node3D).global_basis).x, Sea.lies((w.node as Node3D).global_basis).y, (w.node as Node3D).global_position.y))
	var g := Vector4(sea.position.x, sea.position.z, sea._zoom, sea.rest_y)
	if g != w.grid:                                           # (only while the camera moves)
		w.grid = g
		m.set_shader_parameter(&"grid", g)
	if sea._even != w.get("even", 0.0):                       # SEA5
		w["even"] = sea._even
		m.set_shader_parameter(&"grid_even", sea._even)
	if w.laid:                                                # T2, 25 Dec: the trail and what goes with it only when it was laid anew, one frame in three
		w.laid = false
		m.set_shader_parameter(&"strong", w.strong)
		m.set_shader_parameter(&"now", _clock)
		m.set_shader_parameter(&"run", float(w.run))
		m.set_shader_parameter(&"trail", w.trail)


func _look_numbers(w: Dictionary) -> void:
	var m: ShaderMaterial = w.mat
	var K: Dictionary = cfg.kinds[w.kind]
	var M: Dictionary = Sea.cfg.get("mesh", {})
	m.set_shader_parameter("grid_cells", Vector3(float(M.get("cell", 1.0)), float(M.get("inner", 56.0)), float(M.get("grow", 1.07))))
	m.set_shader_parameter("kind", int(w.float.hull))
	m.set_shader_parameter("spacing", _gap(w))
	m.set_shader_parameter("longest", float(K.long))
	m.set_shader_parameter("wide", Vector2(K.wide[0], K.wide[1]))
	m.set_shader_parameter("beam", float(K.beam))
	m.set_shader_parameter("tile", Vector2(cfg.tile[0], cfg.tile[1]))
	m.set_shader_parameter("gone", Vector2(cfg.gone[0], cfg.gone[1]))
	for k in ["life", "milk", "bow", "sides", "middle", "arms", "lace", "bubbles", "most", "nearer"]:
		m.set_shader_parameter(k, float(cfg[k]))


## The strip, the same for every boat: 9 points across, 9 rows along the hull and 2 for each point of the trail. The shader puts them in their places.
static func _strip() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var rows := PackedFloat32Array()
	for i in 9:
		rows.append(i / 8.0)
	rows.append(1.0001)                                        # the stern again, now as the trail's first point
	for i in range(1, (POINTS - 1) * 2 + 1):
		rows.append(1.0 + i * 0.5)
	var across := [-1.0, -0.8, -0.55, -0.28, 0.0, 0.28, 0.55, 0.8, 1.0]
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for r in rows.size():
		for c in across.size():
			v.append(Vector3(across[c], 0.0, -rows[r]))
			uv.append(Vector2(across[c], rows[r]))
			if r > 0 and c > 0:
				var k := r * across.size() + c
				idx.append_array([k - across.size() - 1, k - across.size(), k, k - across.size() - 1, k, k - 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	_mesh = ArrayMesh.new()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return _mesh
