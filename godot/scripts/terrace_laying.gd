class_name TerraceLaying
extends Node3D
## N17 (27 Dec 2026): a terrace wall while the masons build it. Drawing only; how far they are is scripts/terrace_work.gd.
## The wall's own stones are laid out once, as they will stand (scripts/terrace_walls.gd own_lay), each knowing how many metres of work come before it:
## along the wall, and a little later the higher it lies. What is not laid yet the shader leaves out, so in each picture one number is set and nothing is
## built again. Round it: stakes with a rope along what is still to come, a heap of its stone, and over it how far it is, as at a quay
## (scripts/harbour_site_view.gd, whose look and numbers they have).

static var _meshes := {}                  # number of a stretch's shape -> the same with every stone's middle in CUSTOM0
static var _shader_: Shader = null        # the walls' shader, with what is not laid left out

var w: Dictionary
var f: PlotField
var _mats: Array[ShaderMaterial] = []
var _turns := []                          # what appears or goes when the masons come to it: [metres, comes (else it goes), node or [MultiMesh, number, place]]
var _done := -1                           # how many of them have had their turn
var _heaps := []
var _mark: Label3D = null
var _shown := -1.0
var _size := -1


func _init(field: PlotField, wall: Dictionary, walls: TerraceWalls) -> void:
	f = field
	w = wall
	name = "Works%d" % int(w.id)
	PropKit.ready()
	Upgrades.ready_cfg()
	HarbourSite.ready()
	var laid := {}
	Terraces.as_finished(w, func() -> void: laid.merge(walls.works_lay(w)))
	_stones(walls, laid)
	var before := Terraces.old_of(w)                           # TH1: the wall whose place it takes: its stones go where the masons come to
	if not before.is_empty():
		var there := {}
		Terraces.as_finished(w, func() -> void: there.merge(walls.works_lay(before)), true)
		_stones(walls, there, true)
	_stakes()
	_heap_and_mark()
	_turns.sort_custom(func(a, b) -> bool: return a[0] < b[0])
	look()


## Metres of the wall from the end the work begins at to a spot beside it.
func along(p: Vector2) -> float:
	var t := Terraces.near_on(w.line, Terraces.lengths(w.line), p).x
	return float(w.len) - t if w.far else t


## `goes`: these are taken away when the masons come to them (TH1), instead of laid.
func _stones(walls: TerraceWalls, many: Dictionary, goes := false) -> void:
	var B := TerraceWork.cfg()
	var old := []                                              # the walls it goes on from: their own stones are there
	for o in Terraces.walls:
		if not w.has("instead") and o.isle == w.isle and o.K == w.K and not Terraces.under_way(o):
			old.append([o.line, Terraces.lengths(o.line)])
	for key: String in many:
		var m: Dictionary = many[key]
		var keep := []
		for i in m.at.size():
			var p: Vector2 = m.at[i]
			if not old.any(func(o) -> bool:
					var on: Vector2 = Terraces.near_on(o[0], o[1], p)
					return on.y < 1.2 and on.x > 2.0 and on.x < o[1][o[1].size() - 1] - 2.0):
				keep.append(i)
		if keep.is_empty():
			continue
		var now := {"xf": [], "at": PackedVector2Array(), "col": PackedColorArray(), "cus": PackedColorArray(), "feet": PackedVector2Array()}
		for i in keep:
			for k in ["xf", "at", "col", "cus"]:
				now[k].append(m[k][i])
		var made := walls._batch(key, now)
		if made.is_empty():
			continue
		var mmi: MultiMeshInstance3D = made[0]
		var mm: MultiMesh = made[1].mm
		add_child(mmi)
		if not key.begins_with("Wall"):                          # the shade at its foot, the boulders at its ends
			for i in mm.instance_count:
				var none := Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), (now.xf[i] as Transform3D).origin)
				_turns.append([along(now.at[i]) + 0.8, true, [mm, i, none if goes else now.xf[i]]])
				mm.set_instance_transform(i, now.xf[i] if goes else none)
			continue
		mm.mesh = _mesh(int(key.get_slice("/", 0).trim_prefix("Wall")))
		var at := PackedVector2Array()                           # for each stretch: the metres to its middle, and whether its own left to right goes with the work (1) or against it (-1)
		for i in mm.instance_count:
			var xf: Transform3D = now.xf[i]
			mm.set_instance_transform(i, xf)
			var x := Vector2(xf.basis.x.x, xf.basis.x.z)
			var mid := Vector2(xf.origin.x, xf.origin.z)
			at.append(Vector2(along(mid), 1.0 if along(mid + x * 0.5) >= along(mid - x * 0.5) else -1.0))
		at.resize(64)
		var mat := TerraceLook.wall_material().duplicate() as ShaderMaterial
		mat.shader = _shader()
		mat.set_shader_parameter("lay_at", at)
		mat.set_shader_parameter("lay_lead", float(B.lead))
		mat.set_shader_parameter("lay_top", float(B.top_lead))
		mat.set_shader_parameter("lay_drop", float(B.drop))
		mat.set_shader_parameter("lay_goes", goes)
		mmi.material_override = mat
		_mats.append(mat)


## A stretch's stones with, for every point, the middle of the stone it belongs to (x, y) and whether it is a stone at all (z = 0: the dark sheet behind them).
static func _mesh(i: int) -> ArrayMesh:
	if not _meshes.has(i):
		var a := TerraceLook.walls()[i].surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var k: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
		var box := {}
		for q in v.size():
			if k[q].y != 0.0 and k[q].y != 0.5:
				var key := k[q]
				box[key] = (box[key] as AABB).expand(v[q]) if box.has(key) else AABB(v[q], Vector3.ZERO)
		var c := PackedFloat32Array()
		for q in v.size():
			var b = box.get(k[q])
			var m: Vector3 = (b as AABB).get_center() if b != null else v[q]
			c.append_array([m.x, m.y, 1.0 if b != null else 0.0])
		a[Mesh.ARRAY_CUSTOM0] = c
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		_meshes[i] = mesh
	return _meshes[i]


static func _shader() -> Shader:
	if _shader_ != null:
		return _shader_
	var code := (load("res://shaders/terrace_wall.gdshader") as Shader).code
	var put := {}
	put["varying flat vec3 tone;"] = "uniform vec2 lay_at[64];\nuniform float lay_front = 0.0;\nuniform float lay_was = 0.0;\nuniform float lay_upto = 0.0;\nuniform float lay_fall = 0.1;\nuniform float lay_lead = 1.2;\nuniform float lay_top = 0.5;\nuniform float lay_drop = 0.3;\nuniform bool lay_goes = false;\nvarying float v_lay;\nvarying flat float v_sheet;\n"
	put["	p = mix(vec3(0.0, -60.0, 0.0), p, w.drawn);"] = "	vec2 lay_here = lay_at[INSTANCE_ID];\n	float lay_up = max(0.0, UV2.x >= 0.75 ? 0.0 : w.high + CUSTOM0.y);\n	v_lay = lay_here.x + lay_here.y * CUSTOM0.x * length(MODEL_MATRIX[0].xyz) + lay_lead * lay_up + (top_row ? lay_top : 0.0);\n	v_sheet = CUSTOM0.z;\n	if (CUSTOM0.z > 0.5) {\n		float lay_come = v_lay <= lay_was ? 1.0 : clamp((lay_front - v_lay) / lay_fall, 0.0, 1.0) * step(v_lay, lay_upto);\n		lay_come = lay_goes ? 1.0 - step(0.0001, lay_come) : lay_come;\n		p.y += lay_goes ? 0.0 : lay_drop * (1.0 - lay_come) * (1.0 - lay_come);\n		w.drawn *= step(0.0001, lay_come);\n	}\n"
	put["	float l = dot(texture(col_tex, v_uv).rgb"] = "	if (v_sheet < 0.5 && (v_lay + 0.25 > lay_front) != lay_goes) {\n		discard;\n	}\n"
	for before: String in put:                                 # (each before the line that begins so)
		assert(code.contains(before))
		code = code.replace(before, put[before] + before)
	code = code.replace("skip_vertex_transform,", "skip_vertex_transform, cull_disabled,")      # (from above one sees behind the courses that are not filled up yet)
	_shader_ = Shader.new()
	_shader_.code = code
	_shader_.set_meta("made_by", ["terrace_laying", "_shader"])      # (FIRST1: how the list of data/first_draw.json gets one)
	return _shader_


## Stakes with a rope along the front of what is still to come: each is pulled out when the masons come to it.
func _stakes() -> void:
	var B := TerraceWork.cfg()
	var L: Dictionary = HarbourSite.cfg.look
	var view := f.harbour_sites()
	var line: PackedVector2Array = w.line
	var acc := Terraces.lengths(line)
	var from := float(w.skip[0])
	var to := float(w.len) - float(w.skip[1])
	var n := maxi(1, roundi((to - from) / float(B.stake_every)))
	var big := float(L.stake_size)
	var was := Vector3.INF
	for i in n + 1:
		var s := lerpf(from, to, float(i) / n)
		var t := float(w.len) - s if w.far else s
		var p := Terraces.at_length(line, acc, t)
		var down := -Terraces.grad(w.isle, p).normalized()
		p += down * float(B.stake_front)
		var at := Vector3(p.x, PlotField.height(p.x, p.y), p.y)
		var stake := PropKit.add(self, "townsite_stake", at, rad_to_deg(atan2(-down.x, -down.y)), "Stake", {}, big)
		if stake:
			_turns.append([s + 0.1, false, stake])
		var top := at + Vector3.UP * 0.76 * big
		if was != Vector3.INF:
			var ropes := MeshBuilder.new()
			view._rope(ropes, was, top)
			_turns.append([s - float(B.stake_every) + 0.1, false, view._marked(self, ropes)])
		was = top


func _heap_and_mark() -> void:
	var L: Dictionary = HarbourSite.cfg.look
	var q: Vector2 = w.at
	var fall := HarbourSiteView.fall(q)
	for size in [2, 3]:                                          # look() shows the one that fits
		var heap := PropKit.add(self, "townsite_stone", Vector3(q.x, PlotField.height(q.x, q.y), q.y), 40.0, "Heap%d" % size, {}, float(TerraceWork.cfg().heap))
		if heap:
			heap.basis = Basis(Quaternion(Vector3.UP, Vector3(-fall.x, 1.0, -fall.y).normalized())) * heap.basis
			heap.visible = false
			_heaps.append(heap)
	if not HarbourSite.is_one(w):
		return
	_mark = Label3D.new()                                      # as over a quay (HarbourSiteView.draw)
	_mark.name = "Mark"
	_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_mark.no_depth_test = true
	_mark.fixed_size = true
	_mark.pixel_size = float(L.mark_size)
	_mark.visibility_range_end = float(L.mark_far)
	_mark.render_priority = 3
	_mark.outline_render_priority = 2
	_mark.font_size = 32
	_mark.outline_size = 9
	_mark.modulate = Color(Upgrades.cfg.mark.colour[0], Upgrades.cfg.mark.colour[1], Upgrades.cfg.mark.colour[2])
	var mid := Terraces.at_length(w.line, Terraces.lengths(w.line), float(w.len) * 0.5)
	_mark.position = Vector3(mid.x, Terraces.top_of(w) - Terraces.H + float(L.mark_up), mid.y)
	add_child(_mark)


## In every picture: how far the masons are.
func look() -> void:
	var site := HarbourSite.is_one(w)
	if _mark != null:
		_mark.visible = site
		if site:
			_mark.text = str(HarbourSite.cfg.words.mark) % [HouseFacts.cap(TerraceTool.say("name")), floori(HarbourSite.share(w.site) * 100.0)]
	var N := TerraceWork.now(w)
	if N[0] == _shown:
		return
	_shown = N[0]
	for m in _mats:
		m.set_shader_parameter("lay_front", N[0])
		m.set_shader_parameter("lay_was", N[1])
		m.set_shader_parameter("lay_upto", N[2])
		m.set_shader_parameter("lay_fall", N[3])
	var far := minf(N[0], N[2])
	while _done + 1 < _turns.size() and (float(_turns[_done + 1][0]) < far or w.has("laying") and HarbourSite.laid(w)[4] >= 1.0):
		_done += 1
		var t: Array = _turns[_done]
		if t[2] is Array:
			(t[2][0] as MultiMesh).set_instance_transform(t[2][1], t[2][2])
		else:
			(t[2] as Node3D).visible = false
	var waits := 1.0 - float(HarbourSite.laid(w)[0]) if w.has("laying") else maxf(0.0, HarbourSite.share(w.site) - float(HarbourSite.laid(w)[0])) * 2.0
	var size := -1 if waits <= 0.03 else (0 if waits < 0.4 else 1)
	if size != _size:
		_size = size
		for i in _heaps.size():
			(_heaps[i] as Node3D).visible = i == size
