extends CompositorEffect
## BOOK3 (29 Dec 2026): what the one who draws for the town's book sees: the colours as they are painted (the small view has no light) and how far off everything is, taken after the solid things and before
## whatever one sees through: so no sign, no ring, no number and no smoke is in it. The card hands it over some pictures later (got), and nothing waits for it.

static var _shader := RID()
static var _pipe := RID()
static var _soft := RID()

var want := true
var got := PackedByteArray()               # colours, then depths (shaders/book_eye.glsl)
var went_wrong := false
var _buf := RID()


func _init() -> void:
	effect_callback_type = CompositorEffect.EFFECT_CALLBACK_TYPE_POST_OPAQUE
	access_resolved_color = true
	access_resolved_depth = true


static func can() -> bool:
	return RenderingServer.get_rendering_device() != null and RenderingServer.get_current_rendering_method() == "forward_plus" and DisplayServer.get_name() != "headless"


static func _make(rd: RenderingDevice) -> bool:
	if not _shader.is_valid():
		_shader = rd.shader_create_from_spirv((load("res://shaders/book_eye.glsl") as RDShaderFile).get_spirv())
		if _shader.is_valid():
			_pipe = rd.compute_pipeline_create(_shader)
			_soft = rd.sampler_create(RDSamplerState.new())
	return _pipe.is_valid()


## While a town opens: its own small program is made, so that the first look has not to wait for it. (All others the card has already: 0 are made in a look, counted 29 Dec 2026.)
static func prepare() -> void:
	RenderingServer.call_on_render_thread(func() -> void: _make(RenderingServer.get_rendering_device()))


func _render_callback(_type: int, data: RenderData) -> void:
	if not want:
		return
	want = false
	var rd := RenderingServer.get_rendering_device()
	var B: RenderSceneBuffersRD = data.get_render_scene_buffers()
	if B == null or not _make(rd):
		went_wrong = true
		return
	var size := B.get_internal_size()
	_buf = rd.storage_buffer_create(size.x * size.y * 8)
	var us: Array[RDUniform] = []
	for t in [B.get_color_layer(0), B.get_depth_layer(0)]:
		var u := RDUniform.new()
		u.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
		u.binding = us.size()
		u.add_id(_soft)
		u.add_id(t)
		us.append(u)
	var o := RDUniform.new()
	o.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
	o.binding = 2
	o.add_id(_buf)
	us.append(o)
	var set_ := rd.uniform_set_create(us, _shader, 0)
	var cl := rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(cl, _pipe)
	rd.compute_list_bind_uniform_set(cl, set_, 0)
	rd.compute_list_set_push_constant(cl, PackedInt32Array([size.x, size.y, 0, 0]).to_byte_array(), 16)
	rd.compute_list_dispatch(cl, ceili(size.x / 8.0), ceili(size.y / 8.0), 1)
	rd.compute_list_end()
	if rd.buffer_get_data_async(_buf, _here) != OK:
		went_wrong = true


func _here(d: PackedByteArray) -> void:
	got = d


## The card's memory is given back (once it has been read, or nobody wants it any more).
func let_go() -> void:
	if _buf.is_valid():
		var b := _buf
		_buf = RID()
		RenderingServer.call_on_render_thread(func() -> void: RenderingServer.get_rendering_device().free_rid(b))


## The game closes, or another town opens: nothing of it stays on the card.
static func clear() -> void:
	if _shader.is_valid():
		var all := [_pipe, _shader, _soft]
		_pipe = RID()
		_shader = RID()
		_soft = RID()
		RenderingServer.call_on_render_thread(func() -> void:
			for r: RID in all:
				if r.is_valid():
					RenderingServer.get_rendering_device().free_rid(r))
