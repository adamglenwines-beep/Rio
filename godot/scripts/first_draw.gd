class_name FirstDraw
extends Node
## FIRST1 (29 Dec 2026): no small stops the first time something is seen. When a thing of a new kind is drawn for the first time, the graphics card has to prepare a
## drawing program for it, and the picture stands still for that long. So one small sample of every kind is put into the scene, hidden, just after the game opens:
## the engine then prepares its program beside the game, and nobody waits for it (measured: claude/engine-facts.md). Nothing of it is ever drawn in the picture.
## The one list of kinds: data/first_draw.json. A kind is what decides the program: "material | form of the mesh | sort of surface (| form of the twin that
## throws its shadow)", as kinds_of() writes it.
## Something new prepares programs in play? tools/run/first_seen.sh says so, with the words to put on the list.

const FORM := 0xffffffff & ~Mesh.ARRAY_FORMAT_INDEX       # what of a mesh's form counts (not whether its corners are numbered)
static var cfg := {}
static var kept := []                      # the samples' materials: as long as they are there, so are their programs
static var done := false                   # all are there (also over a load or a new game: the programs stay)
static var took := [0.0, 0.0]               # ms of the game's own time it took in all, and in the longest picture (for the timing scripts)
static var _plain := {}                    # class of a material -> one as it comes, to compare with
static var _sigs := {}

var _after := 0
var _left := []
var _nodes := []
var _flat: SubViewport


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/first_draw.json"))


static func start(main: Node) -> void:
	ready()
	var args := OS.get_cmdline_user_args()
	if done or not bool(cfg.on) or DisplayServer.get_name() == "headless" or args.has("--nofirstdraw") or str(RenderingServer.get_current_rendering_method()) != "forward_plus":
		return
	if RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_CPU and not args.has("--firstdraw"):
		return                                                   # (no graphics card, as in the cloud: there the processor paints, and these programs would only take room: 4 GB)
	var n := FirstDraw.new()
	n.name = "FirstDraw"
	main.add_child(n)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_left = (cfg.kinds as Array).duplicate()
	add_to_group(&"graphics")


## Menu, Graphics: another smoothing of the edges needs other programs: all once more, so the play after it has no stops either.
func graphics_changed(what: Array) -> void:
	if "edges" in what:
		done = false
		_left = (cfg.kinds as Array).duplicate()
		set_process(true)


func _process(_delta: float) -> void:
	_after += 1
	if _after < int(cfg.after):                                # (the first pictures wait for programs of their own: these come behind them)
		return
	if not _left.is_empty():
		if _nodes.is_empty():                                    # (from the first lamp on, every thing needs one program more, for the shadows of lamps: so a lamp comes first. It is dark, 1 cm wide and under the sea)
			var l := OmniLight3D.new()
			l.light_energy = 0.0
			l.omni_range = 0.01
			l.position = Vector3(0.0, -900.0, 0.0)
			_nodes.append(l)
			add_child(l)
		var t0 := Time.get_ticks_usec()
		var until := t0 + int(float(cfg.ms) * 1000.0)
		while not _left.is_empty() and Time.get_ticks_usec() < until:
			var s := sample(str(_left.pop_front()))
			if s != null:
				_nodes.append(s)
				add_child(s)
		if _left.is_empty():
			_after = int(cfg.after)
			_flat_ones()
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		took = [took[0] + ms, maxf(took[1], ms)]
		return
	if _after == int(cfg.after) + 1:
		_other_edges(true)
	elif _after == int(cfg.after) + 2:
		_other_edges(false)
	if _after < int(cfg.after) + int(cfg.stay):
		return
	for n in _nodes:
		n.queue_free()
	_nodes.clear()
	if _flat:
		_flat.queue_free()
		_flat = null
	done = true
	set_process(false)


## The little picture of the house on its card has smoother edges than the game's own picture (home_card.gd), and that takes other programs: 83 of them at the first
## click on a house. The engine makes ready for the smoothing that stands in the project's settings: so for one picture that one stands there, and it makes ready
## everything there is once more, on the side. (For this session only; the picture itself keeps its own: Quality.)
func _other_edges(yes: bool) -> void:
	var own := int(get_viewport().msaa_3d)
	if own != int(cfg.card_edges):
		ProjectSettings.set_setting(Quality.SAMPLES, int(cfg.card_edges) if yes else own)


# ---------------------------------------------------------------- what kind a thing is

## All kinds of a thing in the scene (empty: it draws nothing).
static func kinds_of(x: GeometryInstance3D) -> Array:
	var out := []
	if x is Label3D or x is SpriteBase3D:
		out.append("%s %d %d %d %d %d" % [x.get_class(), x.billboard, int(x.no_depth_test), int(x.shaded), x.alpha_cut, x.texture_filter])
		return out
	var mesh: Mesh
	if x is MeshInstance3D: mesh = x.mesh
	elif x is MultiMeshInstance3D and x.multimesh: mesh = x.multimesh.mesh
	elif x is CPUParticles3D: mesh = x.mesh
	elif x is GPUParticles3D: mesh = x.draw_pass_1
	if mesh == null:
		return out
	for i in mesh.get_surface_count():
		var mat: Material = x.material_override
		if mat == null and x is MeshInstance3D: mat = x.get_surface_override_material(i)
		if mat == null: mat = mesh.surface_get_material(i)
		var bits := 0x17                                          # (a box, a ball, a sheet of the engine's own)
		var sort: int = Mesh.PRIMITIVE_TRIANGLES
		if mesh is ArrayMesh:
			bits = mesh.surface_get_format(i) & FORM
			sort = mesh.surface_get_primitive_type(i)
		elif mesh is ImmediateMesh:
			var S := RenderingServer.mesh_get_surface(mesh.get_rid(), i)
			bits = int(S.get("format", 0x17)) & FORM
			sort = int(S.get("primitive", sort))
		var form := str(bits)
		var shade := ""
		if mesh is ArrayMesh and mesh.shadow_mesh != null and i < mesh.shadow_mesh.get_surface_count():      # (a model from a file has a simpler twin that throws its shadow: a program of its own)
			shade = " | %d" % (mesh.shadow_mesh.surface_get_format(i) & FORM)
		for m in [mat, x.material_overlay]:
			while m != null or (m == mat and mat == null):
				var k := "%s | %s | %d%s" % [sig(m), form, sort, shade]
				if not k in out: out.append(k)
				if m == null: break
				m = m.next_pass
	return out


## What of a material decides its program: the file of its shader, or the switches of an ordinary one.
static func sig(mat: Material) -> String:
	if mat == null:
		return "none"
	var id := mat.get_instance_id()
	if _sigs.has(id):
		return _sigs[id]
	var s := ""
	if mat is ShaderMaterial:
		if mat.shader == null: s = "none"
		elif mat.shader.has_meta("made_by"): s = "made:" + ":".join(Array(mat.shader.get_meta("made_by")).map(func(a): return str(a).replace(":", ";")))
		elif mat.shader.resource_path != "": s = mat.shader.resource_path.trim_prefix("res://")
		else: s = "code%d" % mat.shader.code.hash()
	else:
		var c := mat.get_class()
		if not _plain.has(c): _plain[c] = ClassDB.instantiate(c)
		s = c
		for q in mat.get_property_list():
			if q.type in [TYPE_BOOL, TYPE_INT] and q.usage & PROPERTY_USAGE_STORAGE and not str(q.name) in ["render_priority", "stencil_reference"] and not "/" in q.name:
				var a = mat.get(q.name)
				if a != _plain[c].get(q.name): s += " %s=%d" % [q.name, int(a)]
	_sigs[id] = s
	return s


# ---------------------------------------------------------------- a sample of a kind

## A hidden thing of this kind, one triangle small. null: the list names something that is no longer there.
static func sample(kind: String) -> GeometryInstance3D:
	if kind.begins_with("Label3D ") or kind.begins_with("Sprite3D "):
		var w := kind.split(" ")
		var l: GeometryInstance3D = ClassDB.instantiate(w[0])
		l.billboard = int(w[1])
		l.no_depth_test = w[2] == "1"
		l.shaded = w[3] == "1"
		l.alpha_cut = int(w[4])
		l.texture_filter = int(w[5])
		if l is Label3D: l.text = "1"
		else: l.texture = _dot()
		l.visible = false
		return l
	var p := kind.split(" | ")
	if p.size() < 3:
		return null
	var mat := material(p[0])
	if mat == null and p[0] != "none":
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(int(p[1]), int(p[2]), int(p[3]) if p.size() > 3 else 0)
	mi.material_override = mat
	mi.visible = false
	if mat != null and not mat in kept:
		kept.append(mat)
	return mi


static var _mats := {}

static func material(s: String) -> Material:
	if _mats.has(s):
		return _mats[s]
	var out: Material = null
	if s.begins_with("made:"):                                 # a shader the game writes itself: "made:script:function[:word]"
		var w := s.split(":")
		var file := "res://scripts/%s.gd" % w[1]
		if ResourceLoader.exists(file):
			var sh = load(file).callv(w[2], Array(w.slice(3)).map(func(a): return null if a == "plain" else load(a.replace(";", ":")) if a.ends_with(".gdshader") else a))
			if sh is Shader:
				out = ShaderMaterial.new()
				out.shader = sh
			elif sh is Material:
				out = sh
	elif s.ends_with(".gdshader"):
		if ResourceLoader.exists("res://" + s):
			out = ShaderMaterial.new()
			out.shader = load("res://" + s)
	elif s != "none":
		var w := s.split(" ")
		out = ClassDB.instantiate(w[0]) as Material
		if out != null:
			for q in w.slice(1):
				out.set(q.get_slice("=", 0), int(q.get_slice("=", 1)))
	_mats[s] = out
	return out


static var _meshes := {}

## One triangle in the form of `format` (the bits of Mesh.ArrayFormat).
static func mesh(format: int, sort: int, shade := 0) -> ArrayMesh:
	var key := [format, sort, shade]
	if _meshes.has(key):
		return _meshes[key]
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.UP])
	a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK]) if format & Mesh.ARRAY_FORMAT_NORMAL else null
	a[Mesh.ARRAY_TANGENT] = PackedFloat32Array([1, 0, 0, 1, 1, 0, 0, 1, 1, 0, 0, 1]) if format & Mesh.ARRAY_FORMAT_TANGENT else null
	a[Mesh.ARRAY_COLOR] = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE]) if format & Mesh.ARRAY_FORMAT_COLOR else null
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN]) if format & Mesh.ARRAY_FORMAT_TEX_UV else null
	a[Mesh.ARRAY_TEX_UV2] = PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN]) if format & Mesh.ARRAY_FORMAT_TEX_UV2 else null
	for i in 4:
		if format & (Mesh.ARRAY_FORMAT_CUSTOM0 << i):
			var t := (format >> (Mesh.ARRAY_FORMAT_CUSTOM_BASE + i * Mesh.ARRAY_FORMAT_CUSTOM_BITS)) & Mesh.ARRAY_FORMAT_CUSTOM_MASK
			if t <= Mesh.ARRAY_CUSTOM_RGBA_HALF:               # bytes
				var b := PackedByteArray()
				b.resize(3 * (4 if t in [Mesh.ARRAY_CUSTOM_RGBA8_UNORM, Mesh.ARRAY_CUSTOM_RGBA8_SNORM, Mesh.ARRAY_CUSTOM_RG_HALF] else 8))
				a[Mesh.ARRAY_CUSTOM0 + i] = b
			else:                                              # floats, one to four
				var f := PackedFloat32Array()
				f.resize(3 * (t - Mesh.ARRAY_CUSTOM_R_FLOAT + 1))
				a[Mesh.ARRAY_CUSTOM0 + i] = f
	if format & Mesh.ARRAY_FORMAT_BONES:
		var n := 8 if format & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS else 4
		var bo := PackedInt32Array()
		bo.resize(3 * n)
		var we := PackedFloat32Array()
		we.resize(3 * n)
		a[Mesh.ARRAY_BONES] = bo
		a[Mesh.ARRAY_WEIGHTS] = we
	if sort == Mesh.PRIMITIVE_LINES:
		for i in a.size():                                     # (lines go by twos)
			if a[i] != null: a[i].resize(a[i].size() / 3 * 2)
	var flags := format & (Mesh.ARRAY_FLAG_USE_2D_VERTICES | Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE | Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS | Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	flags |= format & (((1 << (4 * Mesh.ARRAY_FORMAT_CUSTOM_BITS)) - 1) << Mesh.ARRAY_FORMAT_CUSTOM_BASE)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(sort, a, [], {}, flags)
	if shade != 0:
		m.shadow_mesh = mesh(shade, sort)
	_meshes[key] = m
	return m


static func _dot() -> Texture2D:
	return PlaceholderTexture2D.new()


# ---------------------------------------------------------------- panels, signs and lines on the screen

## The programs of flat things are only made as they are drawn: so each sort of them is drawn once, in a picture of its own of a few dots that is never shown.
func _flat_ones() -> void:
	if not bool(cfg.flat):
		return
	_flat = SubViewport.new()
	_flat.size = Vector2i(8, 8)
	_flat.disable_3d = true
	_flat.render_target_update_mode = SubViewport.UPDATE_ONCE
	var c := Control.new()
	c.size = Vector2(8, 8)
	c.draw.connect(_draw_flat.bind(c))
	_flat.add_child(c)
	add_child(_flat)


static func _draw_flat(c: Control) -> void:
	var pts := PackedVector2Array([Vector2(1, 1), Vector2(6, 1), Vector2(6, 6), Vector2(1, 5)])
	var cols := PackedColorArray([Color.WHITE, Color.RED, Color.WHITE, Color.RED])
	var pic := _dot()
	c.draw_rect(Rect2(1, 1, 3, 3), Color.WHITE)
	c.draw_texture_rect(pic, Rect2(1, 1, 3, 3), false)
	c.draw_line(Vector2(1, 1), Vector2(5, 4), Color.WHITE)
	c.draw_line(Vector2(1, 1), Vector2(5, 4), Color.WHITE, 2.0, true)
	c.draw_multiline(pts, Color.WHITE)
	c.draw_multiline(pts, Color.WHITE, 2.0)
	c.draw_multiline_colors(pts, PackedColorArray([Color.WHITE, Color.RED]))
	c.draw_polyline(pts, Color.WHITE)
	c.draw_polyline(pts, Color.WHITE, 2.0)
	c.draw_polyline(pts, Color.WHITE, 2.0, true)
	c.draw_polyline_colors(pts, cols, 2.0)
	c.draw_colored_polygon(pts, Color.WHITE)
	c.draw_polygon(pts, cols)
	c.draw_circle(Vector2(4, 4), 2.0, Color.WHITE)
	c.draw_arc(Vector2(4, 4), 2.0, 0.0, 3.0, 8, Color.WHITE)
	for n in [1, 2, 3, 4]:
		c.draw_primitive(pts.slice(0, n), cols.slice(0, n), PackedVector2Array())
	var box := StyleBoxFlat.new()
	box.set_border_width_all(1)
	box.set_corner_radius_all(2)
	box.shadow_size = 1
	c.draw_style_box(box, Rect2(0, 0, 6, 6))
	var tex := StyleBoxTexture.new()
	tex.texture = pic
	c.draw_style_box(tex, Rect2(0, 0, 6, 6))
	c.draw_string(c.get_theme_default_font(), Vector2(0, 7), "1", HORIZONTAL_ALIGNMENT_LEFT, -1, 8)
	c.draw_mesh(mesh(1, Mesh.PRIMITIVE_TRIANGLES), pic)
