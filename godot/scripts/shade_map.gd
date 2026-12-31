class_name ShadeMap
extends Node
## LIGHT2 (30 Dec 2026): a map of light, so that shade knows where it is. Until now ambient, fill and bounce are the same at every spot: a narrow lane gets as much light as the open quay. The map is a box of points round
## the town he looks at, a metre apart: how much sky is seen from there, and how much sunlight comes back from the ground and the walls round about, in six directions. All of it is worked out on the graphics card, a
## little in each picture (shaders/shade_map_look.glsl, shade_map_work.glsl); nothing is ever read back, so nothing waits. Drawing only: no rule of the game asks for it. Numbers and words: data/shade_map.json.
##
## What happens, in this order (step):
##   paint   every material that is lit gets a second copy of its shader that asks the map; made one by one, and it changes nothing yet
##   land    the lie of the land far round, coarse, for the hill before the sun
##   look    small views straight from above, one square a picture: how high everything stands, and its colour
##   work    the points, a slice a picture. Then the map is faded in.
##   ready   from here on: a square is looked at anew when something was built there; the points are worked out anew when the sun has moved or a square has changed
## Off = none of this is there: the materials have their own shaders again, the two lights shine everywhere, and the picture is the same to the last dot.
##
## The shader copies are put in on the side of the renderer (RenderingServer.material_set_shader): the material, its numbers and whoever holds it notice nothing. Godot's own StandardMaterial3D does not say which shader it
## has, so each of those gets a twin with the few things ours use, and the renderer is told to draw with the twin; the nodes and meshes still hold the first one.
## The fill and bounce lights shine on the sea only while the map is on (their light_cull_mask); on everything else the copies say what the two would give (outside the box, at dusk, while the map fades).

const TOP := 1 << 15                       # the roofs' far pictures: a thin part (SunReach.THIN), but the small view has to see them
const HID := 1 << 16                       # seen by every camera but the small one from above
const LIT := 1 << 17                       # still lit by fill and bounce (the sea), and the layer the lights themselves are on, so that the small view has none

const WORDS := "
global uniform sampler3D sm_map : filter_linear, repeat_disable;
global uniform vec4 sm_from;
global uniform vec4 sm_over;
global uniform vec4 sm_sky;
global uniform vec4 sm_sun;
global uniform vec4 sm_fill;
global uniform vec4 sm_fill_way;
global uniform vec4 sm_bounce;
global uniform vec4 sm_bounce_way;
vec4 sm_light(vec3 sm_at, vec3 sm_n) {
	if (sm_fill.w < 0.5) { return vec4(0.0); }
	vec3 sm_old = sm_fill.rgb * max(dot(sm_n, sm_fill_way.xyz), 0.0) + sm_bounce.rgb * max(dot(sm_n, sm_bounce_way.xyz), 0.0);
	float sm_w = 0.0;
	vec3 sm_new = vec3(0.0);
	if (sm_sky.w > 0.0) {
		vec3 sm_u = (sm_at + sm_n * vec3(0.6, 0.5, 0.6) - sm_from.xyz) * sm_over.xyz;
		vec3 sm_e = min(sm_u, 1.0 - sm_u);
		sm_w = sm_sky.w * clamp(min(sm_e.x, sm_e.z) * sm_fill_way.w, 0.0, 1.0) * clamp((1.0 - sm_u.y) * 10.0, 0.0, 1.0) * clamp(1.0 + sm_at.y * sm_bounce_way.w, 0.0, 1.0);
		if (sm_w > 0.0) {
			float sm_h = clamp(sm_u.y * sm_from.w, 0.5, sm_from.w - 0.5);
			vec3 sm_way = sm_n * sm_n;
			vec3 sm_neg = step(sm_n, vec3(0.0));
			vec4 sm_v = textureLod(sm_map, vec3(sm_u.xz, (sm_h + sm_neg.x * sm_from.w) * sm_over.w), 0.0) * sm_way.x;
			sm_v += textureLod(sm_map, vec3(sm_u.xz, (sm_h + (2.0 + sm_neg.y) * sm_from.w) * sm_over.w), 0.0) * sm_way.y;
			sm_v += textureLod(sm_map, vec3(sm_u.xz, (sm_h + (4.0 + sm_neg.z) * sm_from.w) * sm_over.w), 0.0) * sm_way.z;
			sm_new = sm_v.a * sm_sky.rgb + sm_v.rgb * sm_sun.rgb;
		}
	}
	float sm_a = max(sm_w, 1.0 / 512.0);
	return vec4((sm_new * sm_w + sm_old * (1.0 - sm_w)) / sm_a, sm_a);
}
"
const READ_PLAIN := "
	IRRADIANCE = sm_light((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz));
"
const READ_BUMPS := "
	{
		vec2 sm_b = NORMAL_MAP.xy * 2.0 - 1.0;
		vec3 sm_t = normalize(mix(NORMAL, TANGENT * sm_b.x + BINORMAL * sm_b.y + NORMAL * sqrt(max(0.0, 1.0 - dot(sm_b, sm_b))), NORMAL_MAP_DEPTH));
		IRRADIANCE = sm_light((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize((INV_VIEW_MATRIX * vec4(sm_t, 0.0)).xyz));
	}
"
const MADE := "user://shade_map_made.json"
const GLOBALS := [&"sm_from", &"sm_over", &"sm_sky", &"sm_sun", &"sm_fill", &"sm_fill_way", &"sm_bounce", &"sm_bounce_way"]

static var cfg := {}
static var wanted := -1                    # -1: as the data say; 0, 1: the button. Not kept for the next time the game is opened
static var _left := 1.0                    # how much of the soft dark in corners is drawn (corners_left)
static var _globals := false               # the shaders' shared numbers are there (they stay until the game closes)
static var _copies := {}                   # a shader (its id on the card; for twins: what they can) -> [its copy, or null; the shader]. They stay: the next time is quicker
# Copies that are still being made, a little at a time (_cook): what they are for -> {"make": gives the copy, "own", "s": the copy, "at": 0 asked, 1 the words are being translated, 2 the card's programs are being made,
# "when": (ms) that should be done, "cold": never made on this machine, "meshes": one of each build that will wear it, "rids"}
static var _pot := {}
static var _made := {}                     # what this machine has made before and keeps on its disk (user://shade_map_made.json): that takes a moment only
static var salt := 0                       # (tests: other than 0 = copies this machine has never seen)

var main
var step := "off"
var weight := 0.0                          # 0: the light as today, 1: the map
var btn: Button
var town := -1
var passes := 0                            # how often the points have been worked out (tests)
var looks := 0
var _foot := false                          # the foot of the walls has been told that there are no dark corners
var why := ""                              # what is wrong, if anything
var _told := {}                            # the shaders' numbers, as they were last told
# the materials
var _hold := false                         # nothing is given out yet: the copies are not all ready
var _next_made := 0                        # when (ms) the next copy may be begun
var _slow := 1.0                           # this machine needs so many times longer than the data say
var _gave := 0                             # when (ms) a copy was last given to the card: did the picture after it wait?
var _given := 0                            # materials that got their copies in this picture: Godot then goes through everything that wears them
var _asked := 0                            # copies asked for since it was switched on, for the button
var _todo := []                            # nodes to look at
var _fresh := []                           # nodes that have just come
var _mats := {}                            # material id -> [the material (weak), its own shader's id]
var _twins := {}                           # one of Godot's own materials -> its twin, or null
var _put := []                             # [node (weak), surface (-1: all)]: drawn with a twin
var _meshes := {}                          # [mesh, surface]: the same, for all who have that mesh
var _seen := {}                            # node id -> the materials it had when it was looked at
var _seen_most := 1 << 30
var _laid := []                            # [node (weak), its layers before]
var _aside := false                        # (tests)
var _whole := false                        # every node has been looked at once
# the box
var box := AABB()
var _n := Vector3i.ZERO
var _hm := Vector2i.ZERO
var _hm_at := Vector2.ZERO
var _lm_at := Vector2.ZERO
var _land := PackedFloat32Array()
var _row := 0
var _stage := 0                            # a new box: how far it is
var _houses := -1
var _tiles := Vector2i.ZERO
var _due := {}                             # square -> when (ms) it may be looked at
var _next_tile := 0
var _again := 0.0
var _high := 0.0
var _eye_busy := 0
var _vp: SubViewport
var _cam: Camera3D
var _eye: Eye
# the work
var _jobs := []
var _sun_done := Vector3.ZERO
var _sun_now := Vector3.ZERO
var _stale := false
var _t := {}                               # what lies on the card
var _pic: Texture3DRD
static var _none: ImageTexture3D


## The small view hands its depths and colours straight to the picture of heights, on the card.
class Eye extends CompositorEffect:
	var of: WeakRef
	var to := Vector4i.ZERO
	var how := Vector4.ZERO
	var want := false

	func _init() -> void:
		effect_callback_type = CompositorEffect.EFFECT_CALLBACK_TYPE_POST_OPAQUE
		access_resolved_color = true
		access_resolved_depth = true

	func _render_callback(_type: int, data: RenderData) -> void:
		var m = of.get_ref() if of != null else null
		if not want or m == null or m._t.is_empty():
			return
		want = false
		var B: RenderSceneBuffersRD = data.get_render_scene_buffers()
		if B != null:
			m._copy_view(B.get_color_layer(0), B.get_depth_layer(0), to, how)


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/shade_map.json"))


static func on() -> bool:
	ready()
	return bool(cfg.on) or "--shademap" in OS.get_cmdline_user_args() if wanted < 0 else wanted == 1


static func can() -> bool:
	return RenderingServer.get_rendering_device() != null and RenderingServer.get_current_rendering_method() == "forward_plus" and DisplayServer.get_name() != "headless"


## main.gd asks before every picture: how much of the soft dark in corners is still drawn. 1 while the map is off.
static func corners_left() -> float:
	return _left


static func start(m: Node3D) -> void:
	ready()
	var s := ShadeMap.new()
	s.name = "ShadeMap"
	s.main = m
	m.add_child(s)
	s.set_process(false)
	if on():
		s.switch(true)


## The button in Test tools, Look (light_sliders.gd puts it there).
func put_button(page: Node, at: int) -> void:
	btn = Button.new()
	btn.name = "ShadeMapButton"
	btn.tooltip_text = str(cfg.words.tip)
	btn.focus_mode = Control.FOCUS_NONE
	btn.disabled = not can()
	btn.pressed.connect(func() -> void: switch(step == "off"))
	page.add_child(btn)
	page.move_child(btn, at)
	_say()


func _say() -> void:
	if btn != null:
		var t := " %s: %s " % [cfg.words.button, cfg.words.off if step == "off" else cfg.words.on if step == "ready" else str(cfg.words.wait) + (" (%d / %d)" % [_asked - _pot.size(), _asked] if _hold and _asked > 0 else "")]
		if btn.text != t:
			btn.text = t


func switch(yes: bool) -> void:
	wanted = 1 if yes else 0
	if not yes or not can():
		_end()
		return
	if step != "off":
		return
	if not _make_globals():
		return
	_read_made()
	step = "paint"
	weight = 0.0
	_todo = [main]
	_whole = false
	_hold = true
	_asked = _pot.size()
	_next_made = 0
	_seen_most = 20000
	if not get_tree().node_added.is_connected(_came):
		get_tree().node_added.connect(_came)
	set_process(true)
	_say()


## For timing: the old picture at once, with everything of the map left lying ready (true), and back (false). As good as off: own shaders, both lights, dark corners.
func aside(yes: bool) -> void:
	if step == "off" or yes == _aside:
		return
	_aside = yes
	set_process(not yes)
	_tell_lights(not yes)
	_swap(yes)
	if yes:
		_left = 1.0
	elif _pic != null:
		RenderingServer.global_shader_parameter_set(&"sm_map", _pic)
	if not yes:
		_tell()


func _exit_tree() -> void:
	if get_tree().node_added.is_connected(_came):
		get_tree().node_added.disconnect(_came)
	_end()


func _end() -> void:
	set_process(false)
	_left = 1.0
	weight = 0.0
	if _foot:
		_foot = false
		preload("res://scripts/soft_foot.gd").corners(Quality.corners())
	if step == "off":
		return
	step = "off"
	_aside = false
	if get_tree().node_added.is_connected(_came):
		get_tree().node_added.disconnect(_came)
	_tell_lights(false)
	_swap(true)
	for k in _pot:                                               # (what is begun goes on by itself; it is looked at again the next time)
		_out_of_sight(_pot[k])
		_pot[k].at = mini(_pot[k].at, 1)
	_keep_made()
	_mats = {}
	_twins = {}
	_put = []
	_meshes = {}
	_seen = {}
	for l in _laid:
		var n = (l[0] as WeakRef).get_ref()
		if n != null and n.layers == l[2]:
			_set_layers(n, l[1])
	_laid = []
	_todo = []
	_fresh = []
	_drop_box()
	_say()


# ---------------------------------------------------------------- the materials

func _make_globals() -> bool:
	if _globals:
		return true
	var R := RenderingServer
	if _none == null:
		_none = ImageTexture3D.new()
		var im := Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
		_none.create(Image.FORMAT_RGBA8, 1, 1, 1, false, [im] as Array[Image])
	R.global_shader_parameter_add(&"sm_map", R.GLOBAL_VAR_TYPE_SAMPLER3D, _none)
	for g in GLOBALS:
		R.global_shader_parameter_add(g, R.GLOBAL_VAR_TYPE_VEC4, Vector4.ZERO)
	_globals = true
	return true


func _came(n: Node) -> void:
	if n is GeometryInstance3D:
		_fresh.append(n)


static func word(m: Material) -> String:
	return m.shader.resource_path.get_file().get_basename() if m is ShaderMaterial and m.shader != null else m.get_class()


## So many thousandths of a second for the nodes: new ones first, then all of them round and round (a material may be given to a node later).
## At first (_hold) they are only asked what they will need; when all of it is ready they go round once more and get it.
func _paint(ms: float) -> void:
	var t0 := Time.get_ticks_usec()
	_given = 0
	while Time.get_ticks_usec() - t0 < ms * 1000.0 and _given < int(cfg.ahead.give):
		var n
		if not _fresh.is_empty():
			n = _fresh.pop_back()
			if is_instance_valid(n) and n.is_inside_tree():
				_node(n, _whole)
			continue
		if _todo.is_empty():
			if _hold:
				if not _pot.is_empty():
					return
				_hold = false
				_todo = [main]
				return                                               # (first the box: _process)
			_whole = true
			_todo = [main]
			if _seen.size() > _seen_most:                         # (what is gone need not be remembered)
				for id in _seen.keys():
					if not is_instance_id_valid(id):
						_seen.erase(id)
				_put = _put.filter(func(q): return (q[0] as WeakRef).get_ref() != null)
				_laid = _laid.filter(func(q): return (q[0] as WeakRef).get_ref() != null)
				_seen_most = _seen.size() * 3 / 2 + 1000
			if step == "paint":
				return
		n = _todo.pop_back()
		if not is_instance_valid(n) or n is Control or n is CanvasLayer:
			continue
		_todo.append_array(n.get_children())
		if n is GeometryInstance3D:
			_node(n, false)


## One thing: its materials get their copies; what the small view is not to see goes on a layer of its own; what is built makes its square due. If a copy is not ready yet, it keeps what it has and is asked again the next time round.
func _node(n: GeometryInstance3D, new: bool) -> void:
	if n is Label3D or n is SpriteBase3D or n is GPUParticles3D or n is CPUParticles3D:
		return
	var mesh: Mesh = n.mesh if n is MeshInstance3D else (n.multimesh.mesh if n is MultiMeshInstance3D and n.multimesh != null else null)
	var over := n.material_override
	var ms := [over] if over != null else []
	var own := []                                                  # for each: does the node itself hold it (true), or its mesh?
	if over == null and mesh != null:
		for i in mesh.get_surface_count():
			var o: Material = n.get_surface_override_material(i) if n is MeshInstance3D else null
			own.append(o != null)
			ms.append(o if o != null else mesh.surface_get_material(i))
	var id := n.get_instance_id()
	var seen: Array = _seen.get(id, [])
	if seen != ms or new:
		var built := false
		var all := not _hold
		for m: Material in ms + [n.material_overlay]:
			if m != null and not word(m) in cfg.leave:
				all = _known(m, mesh) and (m.next_pass == null or _known(m.next_pass, mesh)) and all
		for i in ms.size():
			var m: Material = ms[i]
			if m == null:
				continue
			var w := word(m)
			built = built or w in cfg.built or w == "StandardMaterial3D"
			if w in cfg.leave:
				_lay(n, n.layers | LIT)
				continue
			if (w in cfg.not_seen or m is BaseMaterial3D and m.backlight_enabled) and n.layers == 1:     # (sun comes through: the crown of a tree; as a solid block it made the ground under it black)
				_lay(n, HID)
			if n.layers == SunReach.THIN and w == "roof_tiles":
				_lay(n, SunReach.THIN | TOP)
			if not all:
				continue
			_give(m)
			if m.next_pass != null:
				_give(m.next_pass)
			if m is BaseMaterial3D and _twins.get(m) != null:
				var t: RID = _twins[m].get_rid()
				if over != null:
					RenderingServer.instance_geometry_set_material_override(n.get_instance(), t)
					_put.append([weakref(n), -1])
				elif own[i]:
					RenderingServer.instance_set_surface_override_material(n.get_instance(), i, t)
					_put.append([weakref(n), i])
				elif not _meshes.has([mesh, i]):
					RenderingServer.mesh_surface_set_material(mesh.get_rid(), i, t)
					_meshes[[mesh, i]] = true
		if all:
			if n.material_overlay != null:
				_give(n.material_overlay)
			_seen[id] = ms
		if new and built and n.layers & (1 | SunReach.WALL) and n.is_visible_in_tree():
			_changed(n.global_transform * n.get_aabb())


func _lay(n: VisualInstance3D, to: int) -> void:
	if n.layers != to:
		_laid.append([weakref(n), n.layers, to])
		_set_layers(n, to)


## With other layers Godot forgets whether a thing with a near and a far picture was seen; and just between the two it then shows neither (IslandTrees, K7: a tree without its crown).
## So there is no "between" until four pictures have been painted. (On the card only: the node's own numbers stay, others read them.)
static func _set_layers(n: VisualInstance3D, to: int) -> void:
	n.layers = to
	var g := n as GeometryInstance3D
	if g == null or g.visibility_range_begin_margin + g.visibility_range_end_margin <= 0.0 or g.visibility_range_fade_mode != GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED or not g.is_inside_tree():
		return
	RenderingServer.instance_geometry_set_visibility_range(g.get_instance(), g.visibility_range_begin, g.visibility_range_end, 0.0, 0.0, RenderingServer.VISIBILITY_RANGE_FADE_DISABLED)
	var t := g.get_tree()
	var left := 4
	while left > 0:
		await t.process_frame
		if not is_instance_valid(g) or not g.is_inside_tree():
			return
		left -= 0 if g.get_viewport().disable_3d else 1
	RenderingServer.instance_geometry_set_visibility_range(g.get_instance(), g.visibility_range_begin, g.visibility_range_end, g.visibility_range_begin_margin, g.visibility_range_end_margin, RenderingServer.VISIBILITY_RANGE_FADE_DISABLED)


## Its shader gets its copy, or it gets its twin (both have been made by then: _known).
func _give(m: Material) -> void:
	if m is BaseMaterial3D:
		if not _twins.has(m):
			_twins[m] = _twin(m)
			_given += 1
		return
	var own: RID = m.shader.get_rid() if m is ShaderMaterial and m.shader != null else RID()
	var id := m.get_instance_id()
	if not own.is_valid() or not _copies.has(own) or _mats.has(id) and _mats[id][1] == own:
		return
	_mats[id] = [weakref(m), own]
	_given += 1
	var c = _copies[own][0]
	if c != null:
		RenderingServer.material_set_shader(m.get_rid(), c.get_rid())


# ---------------------------------------------------------------- the copies, made ahead

## Is there a copy for this material? If not, it is asked for: `mesh` is what will wear it.
func _known(m: Material, mesh: Mesh) -> bool:
	var key
	if m is BaseMaterial3D:
		if _twins.has(m) or not _can_twin(m):
			return true
		key = str(_parts(m))
	elif m is ShaderMaterial and m.shader != null:
		key = m.shader.get_rid()
	else:
		return true
	if _copies.has(key):
		return true
	if not _pot.has(key):
		_asked += 1
		_pot[key] = {"at": 0, "when": 0, "cold": true, "meshes": {}, "rids": [], "s": null, "own": null if m is BaseMaterial3D else m.shader,
			"make": (func() -> Shader: return _twin_shader(m)) if m is BaseMaterial3D else (func() -> Shader: return _copy(m.shader.code))}
	if mesh != null and _pot[key].at < 2:
		var M: Dictionary = _pot[key].meshes                         # (the card's programs differ with what a surface holds: colours, second coordinates ...)
		if mesh is ArrayMesh:
			for i in mesh.get_surface_count():
				var how := [mesh.surface_get_primitive_type(i), mesh.surface_get_format(i), mesh.shadow_mesh != null]
				if not M.has(how):
					M[how] = mesh
		elif not M.has(mesh.get_class()):
			M[mesh.get_class()] = mesh
	return false


## One step of making a copy, every picture. Godot translates a new shader on other processors, and the card's programs as well; but whoever uses it before that is done waits for it: on Adam's PC up to three
## seconds each, for 76 of them (measured 30 Dec 2026). So a copy is begun and left alone for a while; then something nobody sees wears it, so that the programs are made; and only after that the town gets it.
func _cook() -> void:
	if _pot.is_empty():
		return
	var A: Dictionary = cfg.ahead
	var now := Time.get_ticks_msec()
	if _gave > 0 and now - _gave > int(float(A.waited) * 1000.0) + int(1000.0 / maxf(Engine.get_frames_per_second(), 1.0)):
		_slow = minf(_slow * 1.25, float(A.slowest))              # (the picture waited all the same)
	_gave = 0
	var begun := false
	for key in _pot.keys():
		var P: Dictionary = _pot[key]
		var k := 0 if P.cold else 1
		match int(P.at):
			0:
				if begun or now < _next_made or _hold and not _todo.is_empty():      # (first everybody is asked: which builds will wear it?)
					continue
				begun = true
				P.s = (P.make as Callable).call()
				P.erase("make")
				if P.s == null:
					_copies[key] = [null, P.own]                     # (not lit, or not understood)
					_pot.erase(key)
					continue
				P.s.get_rid()                                        # (only now does Godot begin: a shader's words lie idle until somebody asks for its number)
				P.cold = not _made.has(str(P.s.code.hash()))
				k = 0 if P.cold else 1
				P.at = 1
				P.when = now + int(float(A.words[k]) * 1000.0 * _slow)
				_next_made = now + int(float(A.apart[k]) * 1000.0 * _slow)
			1:
				if now < P.when or _gave > 0:
					continue
				_gave = now
				P.at = 2
				P.when = now + int(float(A.programs[k]) * 1000.0 * _slow)
				P.mat = ShaderMaterial.new()
				P.mat.shader = P.s
				var had := {}
				for mesh: Mesh in P.meshes.values():
					if had.has(mesh):
						continue
					had[mesh] = true
					var r := RenderingServer.instance_create2(mesh.get_rid(), main.get_world_3d().scenario)
					RenderingServer.instance_geometry_set_material_override(r, P.mat.get_rid())
					RenderingServer.instance_set_layer_mask(r, 0)       # (no camera and no light looks for it)
					P.rids.append(r)
			2:
				if now < P.when:
					continue
				_out_of_sight(P)
				_made[str(P.s.code.hash())] = 1
				_copies[key] = [P.s, P.own]                          # (its own shader is held too: as long as this list knows its number, nobody else may get it)
				_pot.erase(key)
	_say()
	if _pot.is_empty():
		_keep_made()


static func _out_of_sight(P: Dictionary) -> void:
	for r in P.rids:
		RenderingServer.free_rid(r)
	P.rids = []


## What was made is only on the disk for this Godot and this card.
static func _machine() -> String:
	return "%s, %s" % [Engine.get_version_info().string, RenderingServer.get_video_adapter_name()]


static func _keep_made() -> void:
	if salt == 0 and not _made.is_empty():
		var f := FileAccess.open(MADE, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify({"for": _machine(), "made": _made}))


static func _read_made() -> void:
	if _made.is_empty() and FileAccess.file_exists(MADE):
		var d = JSON.parse_string(FileAccess.get_file_as_string(MADE))
		if d is Dictionary and d.get("for") == _machine() and d.get("made") is Dictionary:
			_made = d.made


## All of them back to their own (true), or to the copies again (false).
func _swap(back: bool) -> void:
	for id in _mats:
		var m = (_mats[id][0] as WeakRef).get_ref()
		if m != null and m.shader != null:
			var own: RID = m.shader.get_rid()
			var c = _copies[own][0] if _copies.has(own) else null
			RenderingServer.material_set_shader(m.get_rid(), own if back or c == null else c.get_rid())
	for q in _put:
		var n = (q[0] as WeakRef).get_ref()
		if n == null:
			continue
		var m: Material = n.material_override if q[1] < 0 else n.get_surface_override_material(q[1]) if n.mesh != null and q[1] < n.mesh.get_surface_count() else null
		var r: RID = RID() if m == null else m.get_rid() if back or _twins.get(m) == null else _twins[m].get_rid()
		if q[1] < 0:
			RenderingServer.instance_geometry_set_material_override(n.get_instance(), r)
		elif n.mesh != null and q[1] < n.mesh.get_surface_count():
			RenderingServer.instance_set_surface_override_material(n.get_instance(), q[1], r)
	for q in _meshes:
		var m: Material = q[0].surface_get_material(q[1]) if q[1] < q[0].get_surface_count() else null
		if m != null:
			RenderingServer.mesh_surface_set_material(q[0].get_rid(), q[1], m.get_rid() if back or _twins.get(m) == null else _twins[m].get_rid())


## A twin of one of Godot's own materials, with the things those of the game use (counted 30 Dec 2026: 45 kinds in two towns). false: it is left as it is: seen through, without light of its own from outside, or
## glowing by itself (those change with the hour, and at night they are what counts).
static func _can_twin(m: BaseMaterial3D) -> bool:
	return not (m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or m.emission_enabled or m.transparency in [BaseMaterial3D.TRANSPARENCY_ALPHA, BaseMaterial3D.TRANSPARENCY_ALPHA_HASH, BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS] \
			or m.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED or m.grow or m.disable_ambient_light)


## What it can: those with the same parts share one shader.
static func _parts(m: BaseMaterial3D) -> Dictionary:
	return {"cull": m.cull_mode, "vc": m.vertex_color_use_as_albedo, "srgb": m.vertex_color_is_srgb, "tex": m.albedo_texture != null, "metal": m.metallic_texture != null, "rough": m.roughness_texture != null,
		"mc": m.metallic_texture_channel, "rc": m.roughness_texture_channel, "bumps": m.normal_enabled and m.normal_texture != null, "three": m.uv1_triplanar, "world": m.uv1_world_triplanar, "cut": m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR}


static func _twin_shader(m: BaseMaterial3D) -> Shader:
	var parts := _parts(m)
	var three: bool = parts.three
	var get_ := func(t: String) -> String: return ("three(%s, pos)" if three else "texture(%s, UV)") % t
	var ch := ["r", "g", "b", "a", "r"]
	var c := "shader_type spatial;\nrender_mode blend_mix, depth_draw_opaque, %s, diffuse_burley, specular_schlick_ggx;\n" % ["cull_back", "cull_front", "cull_disabled"][m.cull_mode]
	c += "uniform vec4 albedo : source_color;\nuniform float roughness;\nuniform float metallic;\nuniform float specular;\nuniform float cut;\nuniform float normal_scale;\nuniform vec3 uv1_scale;\nuniform vec3 uv1_offset;\nuniform float sharp;\n"
	for t in [["tex", "texture_albedo : source_color"], ["metal", "texture_metallic : hint_default_white"], ["rough", "texture_roughness : hint_default_white"], ["bumps", "texture_normal : hint_roughness_normal"]]:
		if parts[t[0]]:
			c += "uniform sampler2D %s, filter_linear_mipmap, repeat_enable;\n" % t[1]
	if three:
		c += "varying vec3 pos;\nvarying vec3 share;\nvec4 three(sampler2D t, vec3 p) { return texture(t, p.xy) * share.z + texture(t, p.xz) * share.y + texture(t, p.zy * vec2(-1.0, 1.0)) * share.x; }\n"
	c += "void vertex() {\n"
	if m.vertex_color_is_srgb:
		c += "if (!OUTPUT_IS_SRGB) { COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) * (1.0 / (1.0 + 0.055)), vec3(2.4)), COLOR.rgb * (1.0 / 12.92), lessThan(COLOR.rgb, vec3(0.04045))); }\n"
	if three:
		c += "vec3 n = %s;\nshare = pow(abs(n), vec3(sharp));\nshare /= dot(share, vec3(1.0));\npos = %s * uv1_scale + uv1_offset;\npos *= vec3(1.0, -1.0, 1.0);\n" % (
			["normalize(MODEL_NORMAL_MATRIX * NORMAL)", "(MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz"] if m.uv1_world_triplanar else ["NORMAL", "VERTEX"])
		c += "TANGENT = vec3(0.0, 0.0, -1.0) * abs(n.x) + vec3(1.0, 0.0, 0.0) * (abs(n.y) + abs(n.z));\nBINORMAL = vec3(0.0, 1.0, 0.0) * (abs(n.x) + abs(n.z)) + vec3(0.0, 0.0, -1.0) * abs(n.y);\n"
		if m.uv1_world_triplanar:
			c += "TANGENT = inverse(MODEL_NORMAL_MATRIX) * normalize(TANGENT);\nBINORMAL = inverse(MODEL_NORMAL_MATRIX) * normalize(BINORMAL);\n"
	else:
		c += "UV = UV * uv1_scale.xy + uv1_offset.xy;\n"
	c += "}\nvoid fragment() {\nvec4 a = %s;\n" % (get_.call("texture_albedo") if parts.tex else "vec4(1.0)")
	if m.vertex_color_use_as_albedo:
		c += "a *= COLOR;\n"
	c += "ALBEDO = albedo.rgb * a.rgb;\nMETALLIC = metallic%s;\nROUGHNESS = roughness%s;\nSPECULAR = specular;\n" % [(" * %s.%s" % [get_.call("texture_metallic"), ch[m.metallic_texture_channel]]) if parts.metal else "",
		(" * %s.%s" % [get_.call("texture_roughness"), ch[m.roughness_texture_channel]]) if parts.rough else ""]
	if parts.cut:
		c += "ALPHA = albedo.a * a.a;\nALPHA_SCISSOR_THRESHOLD = cut;\n"
	if parts.bumps:
		c += "NORMAL_MAP = %s.rgb;\nNORMAL_MAP_DEPTH = normal_scale;\n" % get_.call("texture_normal")
	return _copy(c + "}\n")


## null: _can_twin.
static func _twin(m: BaseMaterial3D) -> ShaderMaterial:
	if not _can_twin(m):
		return null
	var key := str(_parts(m))
	if not _copies.has(key):
		_copies[key] = [_twin_shader(m), null]
	var t := ShaderMaterial.new()
	t.shader = _copies[key][0]
	t.render_priority = m.render_priority
	t.next_pass = m.next_pass
	for k in [["albedo", m.albedo_color], ["roughness", m.roughness], ["metallic", m.metallic], ["specular", m.metallic_specular], ["cut", m.alpha_scissor_threshold], ["normal_scale", m.normal_scale], ["uv1_scale", m.uv1_scale],
			["uv1_offset", m.uv1_offset], ["sharp", m.uv1_triplanar_sharpness], ["texture_albedo", m.albedo_texture], ["texture_metallic", m.metallic_texture], ["texture_roughness", m.roughness_texture], ["texture_normal", m.normal_texture if m.normal_enabled else null]]:
		if k[1] != null:
			t.set_shader_parameter(k[0], k[1])
	return t


## The shader's own words, with the map asked at the end of its fragment(). null: it is not lit, or it cannot be done.
static func _copy(words_: String) -> Shader:
	var code := _plain(words_)
	if not "shader_type spatial" in code or "sm_light" in code:
		return null
	for l in code.split(";"):
		if "render_mode" in l and ("unshaded" in l or "ambient_light_disabled" in l):
			return null
	if not "void fragment()" in code:                             # it lies in one of its includes
		code = _put_in(code)
	var at := code.find("void fragment()")
	if at < 0:
		return null
	var i := code.find("{", at) + 1
	var deep := 1
	while deep > 0 and i > 0:
		var a := code.find("{", i)
		var b := code.find("}", i)
		if b < 0:
			return null
		if a >= 0 and a < b:
			deep += 1
			i = a + 1
		else:
			deep -= 1
			i = b + 1
	var body := code.substr(at, i - 1 - at)
	if "return" in body:
		return null
	var s := Shader.new()
	s.code = code.left(at) + WORDS + body + (READ_BUMPS if "NORMAL_MAP" in body else READ_PLAIN) + ("" if salt == 0 else "\tIRRADIANCE.r *= 1.0 + 0.00000012 * float(%d);\n" % salt) + code.substr(i - 1)
	return s


## Without its notes, so that the brackets can be counted.
static func _plain(code: String) -> String:
	var re := RegEx.create_from_string("(?s)/\\*.*?\\*/")
	var out := PackedStringArray()
	for l in re.sub(code.replace("\r", ""), "", true).split("\n"):
		var at := l.find("//")
		out.append(l.left(at) if at >= 0 and not "res://" in l else l)
	return "\n".join(out)


static func _put_in(code: String) -> String:
	var out := PackedStringArray()
	for l in code.split("\n"):
		if l.strip_edges().begins_with("#include"):
			var inc: ShaderInclude = load(l.get_slice("\"", 1))
			if inc != null and "void fragment()" in inc.code:
				out.append(_plain(inc.code))
				continue
		out.append(l)
	return "\n".join(out)


# ---------------------------------------------------------------- the lights

## yes: fill and bounce shine on the sea only, and the copies say what they would give elsewhere.
func _tell_lights(yes: bool) -> void:
	for l: DirectionalLight3D in [main.fill, main.bounce]:
		if is_instance_valid(l):
			l.light_cull_mask = LIT if yes else 0xFFFFFFFF
	for l: DirectionalLight3D in [main.sun, main.moon, main.fill, main.bounce]:
		if is_instance_valid(l):
			l.layers = LIT if yes else 1
	_told = {}
	if not yes and _globals:
		RenderingServer.global_shader_parameter_set(&"sm_fill", Vector4.ZERO)
		RenderingServer.global_shader_parameter_set(&"sm_sky", Vector4.ZERO)
		RenderingServer.global_shader_parameter_set(&"sm_map", _none)


static func _lin(c: Color, k: float) -> Vector3:
	var l := c.srgb_to_linear()
	return Vector3(l.r, l.g, l.b) * k


## Every picture: the light of this hour, for the copies.
func _tell() -> void:
	var fw: Vector3 = main.fill.global_transform.basis.z.normalized()
	var bw: Vector3 = main.bounce.global_transform.basis.z.normalized()
	var f := _lin(main.fill.light_color, main.fill.light_energy)
	var b := _lin(main.bounce.light_color, main.bounce.light_energy)
	_say_one(&"sm_fill", Vector4(f.x, f.y, f.z, 1.0))
	_say_one(&"sm_bounce", Vector4(b.x, b.y, b.z, 0.0))
	_say_one(&"sm_fill_way", Vector4(fw.x, fw.y, fw.z, 1.0 / float(cfg.box.edge)))
	_say_one(&"sm_bounce_way", Vector4(bw.x, bw.y, bw.z, 1.0 / float(cfg.box.below)))
	var e: Environment = main.env
	var a := _lin(e.ambient_light_color, e.ambient_light_energy)
	var sky := (a + f * maxf(fw.y, 0.0)) * float(cfg.sky)
	var h := LightSet.height(float(main.light_h))
	var day := smoothstep(float(cfg.day[0]), float(cfg.day[1]), h)
	var was: float = main.base.bounce * smoothstep(-0.08, 0.22, h)      # (what the hour alone would give the bounce: main.gd _apply_time; what is left is the shade's own numbers and his slider)
	var s: Vector3 = _lin(main.sun.light_color, main.sun.light_energy if main.sun.visible else 0.0) * float(cfg.sun) * (main.bounce.light_energy / maxf(was, 0.0001))
	_say_one(&"sm_sky", Vector4(sky.x, sky.y, sky.z, weight * day))
	_say_one(&"sm_sun", Vector4(s.x, s.y, s.z, 0.0))
	_left = 1.0 - weight * day * _inside()
	if (_left <= 0.0) != _foot:
		_foot = _left <= 0.0
		preload("res://scripts/soft_foot.gd").corners(Quality.corners() and not _foot)      # (without the dark corners the foot of the walls makes its own shade close by too: V10)


func _say_one(what: StringName, v: Vector4) -> void:
	if _told.get(what) != v:
		_told[what] = v
		RenderingServer.global_shader_parameter_set(what, v)


## Does he look at the box? 1 inside it, 0 well outside.
func _inside() -> float:
	if box.size.x <= 0.0 or main.cam == null:
		return 0.0
	var t: Vector3 = main.cam.cur_target
	var c := box.get_center()
	var d := Vector2(absf(t.x - c.x) - box.size.x * 0.5, absf(t.z - c.z) - box.size.z * 0.5)
	return 1.0 - smoothstep(-6.0, 14.0, maxf(d.x, d.y))


# ---------------------------------------------------------------- every picture

func _process(dt: float) -> void:
	_cook()
	if not _whole and step == "box":                              # (nothing is given out before the box is there: the map is a picture, and whoever wears a copy when it changes is gone through anew by Godot,
		_make_box()                                                # all in one picture: 140 to 290 ms on Adam's PC, 30 Dec 2026)
		return
	_paint(float(cfg.ms) if _whole else 4.0)
	if step == "paint":
		if not _whole:
			if not _hold and town < 0 and main.field != null and main.field.plots != null:
				_where()
			return
		_tell_lights(true)
		step = "land"
		return
	_tell()
	var f = main.field
	if f == null or f.plots == null:
		return
	_where()
	if town < 0:
		weight = 0.0
		return
	var real := dt / maxf(Engine.time_scale, 0.001) if Engine.time_scale > 0.0 else 1.0 / 60.0
	match step:
		"box":
			_make_box()
		"land":
			_land_rows()
		"look":
			if _look() and _due.is_empty():
				step = "work"
				_plan_all(3)
		"work":
			if _jobs.is_empty():
				step = "ready"
				_say()
			else:
				_do_work()
		"ready":
			weight = move_toward(weight, 1.0, real / float(cfg.fade))
			_again += real
			if _again > float(cfg.look.again):
				_again = 0.0
				_next_tile = (_next_tile + 1) % (_tiles.x * _tiles.y)
				_due[Vector2i(_next_tile % _tiles.x, _next_tile / _tiles.x)] = 0
			_look()
			if not _jobs.is_empty():
				_do_work()
			elif _stale and _due.is_empty() or _sun_way().angle_to(_sun_done) > deg_to_rad(float(cfg.work.sun)) and _sun_way().y > 0.0:
				_plan_all(1)


## Which town is looked at, and is its box still big enough?
func _where() -> void:
	var t: Vector3 = main.cam.cur_target
	var best := -1
	var bd := INF
	for id in Towns.ids(false):
		var b := Towns.book(id)
		if bool(b.placed):
			var d := (b.at as Vector2).distance_to(Vector2(t.x, t.z))
			if d < bd:
				bd = d
				best = int(id)
	var n: int = main.field.plots.houses.size() + main.field.services.size()
	if best == town and step == "leave":                          # (he came back)
		step = "ready"
	if best == town and n == _houses:
		return
	if best != town and town >= 0 and weight > 0.0 and best >= 0:      # another town: the old one's map goes slowly, for it may still be in the picture
		weight = maxf(weight - 1.0 / 40.0, 0.0)
		if weight > 0.0:
			step = "leave"
			return
	var same := best == town
	town = best
	_houses = n
	var want := _box_for(best) if best >= 0 else AABB()
	if same and box.size.x > 0.0 and box.grow(0.5).encloses(want):
		for i in _tiles.x * _tiles.y:                             # (something is gone, or something new stands there)
			_due[Vector2i(i % _tiles.x, i / _tiles.x)] = Time.get_ticks_msec() + int(float(cfg.look.calm) * 1000.0)
		return
	_drop_box()
	town = best
	_houses = n
	if best < 0:
		return
	box = want.grow(0.0) if not same else want.merge(AABB(want.position - Vector3(8, 0, 8), want.size + Vector3(16, 0, 16)))      # (it grows: some room to spare)
	step = "box"
	_stage = -1
	_say()


func _box_for(id: int) -> AABB:
	var C: Dictionary = cfg.box
	var well: Vector2 = Towns.book(id).at
	var a := well
	var b := well
	var low: float = main.cam.ground_h(well.x, well.y)
	var high := low
	var at := []
	for h in main.field.plots.houses:
		at.append(h.m if h.has("m") else ((h.a as Vector2) + h.b) * 0.5)
	for s in main.field.services:
		if s.has("at"):
			at.append(s.at)
	for p: Vector2 in at:
		if p.distance_to(well) > float(C.town) or Towns.nearest_id(p, main.field.services, true) != id:
			continue
		a = a.min(p)
		b = b.max(p)
		var y: float = main.cam.ground_h(p.x, p.y)
		low = minf(low, y)
		high = maxf(high, y)
	var size := (b - a + Vector2.ONE * 2.0 * float(C.round)).clamp(Vector2.ONE * float(C.least), Vector2.ONE * float(C.most)).ceil()
	var from := ((a + b) * 0.5 - size * 0.5).floor()
	low = maxf(low - 6.0, -1.5)
	var layers := clampi(ceili((high + float(C.roof) - low) / float(C.layer)), 8, 40)
	return AABB(Vector3(from.x, low, from.y), Vector3(size.x, layers * float(C.layer), size.y))


## A new box, one thing a picture.
func _make_box() -> void:
	_stage += 1
	match _stage:
		1:
			_lay_out()
			RenderingServer.call_on_render_thread(_make_programs)
		2:
			RenderingServer.call_on_render_thread(_make_on_card)
			if _t.is_empty() or not _t.has("work_set"):
				why = "the card has no room for it"
				_end()
		3:
			_make_eye()
		4:
			_pic = Texture3DRD.new()
			_pic.texture_rd_rid = _t.map
			var R := RenderingServer
			R.global_shader_parameter_set(&"sm_from", Vector4(box.position.x, box.position.y, box.position.z, _n.y))
			R.global_shader_parameter_set(&"sm_over", Vector4(1.0 / box.size.x, 1.0 / box.size.y, 1.0 / box.size.z, 1.0 / (_n.y * 6)))
			R.global_shader_parameter_set(&"sm_map", _pic)
		5:
			step = "land" if _whole else "paint"


func _lay_out() -> void:
	_n = Vector3i(int(box.size.x), roundi(box.size.y / float(cfg.box.layer)), int(box.size.z))
	var sq := float(cfg.look.square)
	var spare := 10.0
	_hm_at = Vector2(box.position.x, box.position.z) - Vector2(spare, spare)
	_tiles = Vector2i(ceili((box.size.x + spare * 2.0) / sq), ceili((box.size.z + spare * 2.0) / sq))
	_hm = _tiles * int(sq / float(cfg.look.dot))
	var c := box.get_center()
	_lm_at = Vector2(c.x, c.z) - Vector2.ONE * float(cfg.land.metres) * 0.5
	_land = PackedFloat32Array()
	_row = 0
	_high = 0.0
	_due = {}
	_jobs = []
	passes = 0


func _drop_box() -> void:
	weight = 0.0
	_jobs = []
	_due = {}
	box = AABB()
	town = -1
	_houses = -1
	if _vp != null:
		_eye.want = false
		_vp.queue_free()
		_vp = null
		_cam = null
		_eye = null
	if _globals:
		RenderingServer.global_shader_parameter_set(&"sm_map", _none)
	if _pic != null:
		_pic.texture_rd_rid = RID()
		_pic = null
	if not _t.is_empty():
		var all := _t
		_t = {}
		RenderingServer.call_on_render_thread(_free_on_card.bind(all))


func _land_rows() -> void:
	var L: Dictionary = cfg.land
	var n := int(float(L.metres) / float(L.dot))
	for r in int(L.rows):
		if _row >= n:
			break
		for i in n:
			var y: float = maxf(main.cam.ground_h(_lm_at.x + (i + 0.5) * float(L.dot), _lm_at.y + (_row + 0.5) * float(L.dot)), 0.0)
			_land.append(y)
			_high = maxf(_high, y) if absf(_lm_at.x + (i + 0.5) * float(L.dot) - box.get_center().x) < box.size.x * 0.5 + 24.0 and absf(_lm_at.y + (_row + 0.5) * float(L.dot) - box.get_center().z) < box.size.z * 0.5 + 24.0 else _high
		_row += 1
	if _row >= n:
		RenderingServer.call_on_render_thread(_land_to_card.bind(_land.to_byte_array()))
		for i in _tiles.x * _tiles.y:
			_due[Vector2i(i % _tiles.x, i / _tiles.x)] = 0
		step = "look"


# ---------------------------------------------------------------- the small view from above

func _make_eye() -> void:
	var sq := float(cfg.look.square)
	var dots := int(sq / float(cfg.look.dot)) * int(cfg.look.sharp) + 8
	_vp = SubViewport.new()
	_vp.name = "ShadeMapEye"
	_vp.size = Vector2i(dots, dots)
	_vp.debug_draw = Viewport.DEBUG_DRAW_UNSHADED
	_vp.positional_shadow_atlas_size = 0
	_vp.msaa_3d = main.get_viewport().msaa_3d                    # (as the game's own picture, so that the card has all its programs ready: book_art.gd)
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.size = dots * float(cfg.look.dot) / float(cfg.look.sharp)
	_cam.near = 1.0
	_cam.far = 900.0
	_cam.cull_mask = 0xFFFFF & ~(HID | LIT | (1 << 18) | (1 << 19) | SunReach.SMALL | SunReach.THIN)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.BLACK
	_cam.environment = e
	_eye = Eye.new()
	_eye.of = weakref(self)
	var c := Compositor.new()
	c.compositor_effects = [_eye]
	_cam.compositor = c
	_vp.add_child(_cam)
	add_child(_vp)
	_cam.current = true


## One square a picture, if one is due. false = nothing to do.
func _look() -> bool:
	if _eye == null:
		return false
	if _eye_busy > 0:                                            # (the picture asked for has been drawn by now)
		_eye_busy -= 1
		if _eye_busy > 0:
			return true
		if _eye.want:                                            # it was not drawn (the window is hidden): once more
			_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
			_eye_busy = 2
			return true
	var now := Time.get_ticks_msec()
	for s in _due:
		if int(_due[s]) > now:
			continue
		_due.erase(s)
		var sq := float(cfg.look.square)
		var cells := int(sq / float(cfg.look.dot))
		var c := _hm_at + (Vector2(s) + Vector2(0.5, 0.5)) * sq
		var up := _high + 60.0
		_cam.look_at_from_position(Vector3(c.x, up, c.y), Vector3(c.x, 0.0, c.y), Vector3.FORWARD)
		_eye.to = Vector4i(s.x * cells, s.y * cells, cells, 4)
		_eye.how = Vector4(_cam.near, _cam.far, up, float(cfg.look.sharp))
		_eye.want = true
		_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		_eye_busy = 1
		looks += 1
		return true
	return step == "look"


## Something stands there that did not before.
func _changed(b: AABB) -> void:
	if box.size.x <= 0.0 or b.size.x > 70.0 or b.size.z > 70.0 or maxf(b.size.x, b.size.z) < 1.0:
		return
	var sq := float(cfg.look.square)
	var a := Vector2i(((Vector2(b.position.x, b.position.z) - _hm_at) / sq).floor())
	var c := Vector2i(((Vector2(b.end.x, b.end.z) - _hm_at) / sq).floor())
	for y in range(maxi(a.y, 0), mini(c.y, _tiles.y - 1) + 1):
		for x in range(maxi(a.x, 0), mini(c.x, _tiles.x - 1) + 1):
			_due[Vector2i(x, y)] = Time.get_ticks_msec() + int(float(cfg.look.calm) * 1000.0)
			_stale = true


# ---------------------------------------------------------------- the work, in slices

func _sun_way() -> Vector3:
	return main.sun.global_transform.basis.z.normalized() if main.sun.visible else Vector3.DOWN


## All points once: first the shadows, then layer by layer; what lies inside something last (`deep` times, the first time more, so that the light finds its way in under the arches).
func _plan_all(deep: int) -> void:
	_stale = false
	_sun_now = _sun_way()
	_jobs = []
	for r in range(0, _hm.y, 64):
		_jobs.append([0, r, 0, _hm.x * 64 / 3])
	var rows := 24
	for what in [1] + range(deep).map(func(_i): return 2):
		for l in _n.y:
			for r in range(0, _n.z, rows):
				_jobs.append([what, r, l, _n.x * rows / (1 if what == 1 else 6)])
	_jobs.reverse()


func _do_work() -> void:
	var left := int(cfg.work.points)
	var now := []
	while left > 0 and not _jobs.is_empty():
		if not now.is_empty() and _jobs[-1][0] != now[-1][0]:       # (one kind of work a picture: the next kind reads what this one writes)
			break
		var j: Array = _jobs.pop_back()
		left -= int(j[3])
		now.append(j)
	RenderingServer.call_on_render_thread(_work_on_card.bind(now, _sun_now))
	if _jobs.is_empty():
		_sun_done = _sun_now
		passes += 1


# ---------------------------------------------------------------- on the card (everything below runs where the renderer runs)

static func _sampler(rd: RenderingDevice, soft: bool) -> RID:
	var s := RDSamplerState.new()
	if soft:
		s.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
		s.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	return rd.sampler_create(s)


func _make_programs() -> void:
	var rd := RenderingServer.get_rendering_device()
	var t := {}
	for k in [["look", "res://shaders/shade_map_look.glsl"], ["work", "res://shaders/shade_map_work.glsl"]]:
		t[k[0]] = rd.shader_create_from_spirv((load(k[1]) as RDShaderFile).get_spirv())
		if not (t[k[0]] as RID).is_valid():
			_free_on_card(t)
			return
		t[k[0] + "_pipe"] = rd.compute_pipeline_create(t[k[0]])
	t.hard = _sampler(rd, false)
	t.soft = _sampler(rd, true)
	_t = t


func _make_on_card() -> void:
	if _t.is_empty():
		return
	var rd := RenderingServer.get_rendering_device()
	var t := _t
	_t = {}
	var n := int(float(cfg.land.metres) / float(cfg.land.dot))
	var D := RenderingDevice
	for k in [["high", D.DATA_FORMAT_R32_SFLOAT, _hm.x, _hm.y, 1], ["paint", D.DATA_FORMAT_R8G8B8A8_UNORM, _hm.x, _hm.y, 1], ["dark", D.DATA_FORMAT_R32_SFLOAT, _hm.x, _hm.y, 1],
			["land", D.DATA_FORMAT_R32_SFLOAT, n, n, 1], ["map", D.DATA_FORMAT_R16G16B16A16_SFLOAT, _n.x, _n.z, _n.y * 6]]:
		var f := RDTextureFormat.new()
		f.format = k[1]
		f.width = k[2]
		f.height = k[3]
		f.depth = k[4]
		f.texture_type = D.TEXTURE_TYPE_3D if k[4] > 1 else D.TEXTURE_TYPE_2D
		f.usage_bits = D.TEXTURE_USAGE_SAMPLING_BIT | D.TEXTURE_USAGE_STORAGE_BIT | D.TEXTURE_USAGE_CAN_COPY_TO_BIT | D.TEXTURE_USAGE_CAN_UPDATE_BIT | D.TEXTURE_USAGE_CAN_COPY_FROM_BIT
		t[k[0]] = rd.texture_create(f, RDTextureView.new())
		if not (t[k[0]] as RID).is_valid():
			_free_on_card(t)
			return
		rd.texture_clear(t[k[0]], Color(0, 0, 0, 0.3), 0, 1, 0, 1)
	var us: Array[RDUniform] = []
	for k in [["high", "hard"], ["paint", "hard"], ["land", "soft"]]:
		us.append(_uniform(D.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, us.size(), [t[k[1]], t[k[0]]]))
	for k in ["dark", "map"]:
		us.append(_uniform(D.UNIFORM_TYPE_IMAGE, us.size(), [t[k]]))
	t.work_set = rd.uniform_set_create(us, t.work, 0)
	_t = t


static func _uniform(type: int, at: int, ids: Array) -> RDUniform:
	var u := RDUniform.new()
	u.uniform_type = type
	u.binding = at
	for i in ids:
		u.add_id(i)
	return u


static func _free_on_card(t: Dictionary) -> void:
	var rd := RenderingServer.get_rendering_device()
	for k in ["work_set", "map", "land", "dark", "paint", "high", "soft", "hard", "work_pipe", "work", "look_pipe", "look"]:
		if t.has(k) and (t[k] as RID).is_valid() and (k != "work_set" or rd.uniform_set_is_valid(t[k])):
			rd.free_rid(t[k])


func _land_to_card(d: PackedByteArray) -> void:
	if not _t.is_empty():
		RenderingServer.get_rendering_device().texture_update(_t.land, 0, d)


func _copy_view(colour: RID, depth: RID, to: Vector4i, how: Vector4) -> void:
	var rd := RenderingServer.get_rendering_device()
	var D := RenderingDevice
	var us: Array[RDUniform] = [_uniform(D.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, 0, [_t.hard, colour]), _uniform(D.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, 1, [_t.hard, depth]),
		_uniform(D.UNIFORM_TYPE_IMAGE, 2, [_t.high]), _uniform(D.UNIFORM_TYPE_IMAGE, 3, [_t.paint])]
	var set_ := UniformSetCacheRD.get_cache(_t.look, 0, us)
	var cl := rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(cl, _t.look_pipe)
	rd.compute_list_bind_uniform_set(cl, set_, 0)
	var p := PackedInt32Array([to.x, to.y, to.z, to.w]).to_byte_array() + PackedFloat32Array([how.x, how.y, how.z, how.w]).to_byte_array()
	rd.compute_list_set_push_constant(cl, p, p.size())
	rd.compute_list_dispatch(cl, ceili(to.z / 8.0), ceili(to.z / 8.0), 1)
	rd.compute_list_end()


func _work_on_card(jobs: Array, sun: Vector3) -> void:
	if _t.is_empty():
		return
	var rd := RenderingServer.get_rendering_device()
	var W: Dictionary = cfg.work
	var head := PackedFloat32Array([box.position.x, box.position.y, box.position.z, _n.y, _hm_at.x, _hm_at.y, float(cfg.look.dot), float(cfg.box.layer), _lm_at.x, _lm_at.y, float(cfg.land.dot), float(W.ground),
		sun.x, sun.y, sun.z, float(W.far)]).to_byte_array()
	var tail := PackedInt32Array([_n.x, _n.z, _hm.x, _hm.y]).to_byte_array() + PackedFloat32Array([W.wall[0], W.wall[1], W.wall[2], float(W.ways), 0.0, 0.0, float(W.inside), float(W.even)]).to_byte_array()
	var cl := rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(cl, _t.work_pipe)
	rd.compute_list_bind_uniform_set(cl, _t.work_set, 0)
	for j in jobs:
		if j[0] == 2:
			rd.compute_list_add_barrier(cl)
		var p := head + PackedInt32Array([0, j[1], j[2], j[0]]).to_byte_array() + tail
		rd.compute_list_set_push_constant(cl, p, p.size())
		rd.compute_list_dispatch(cl, ceili((_hm.x if j[0] == 0 else _n.x) / 8.0), 8 if j[0] == 0 else 3, 1)
	rd.compute_list_end()
