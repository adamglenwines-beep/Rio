class_name FirstPass
extends CompositorEffect
## HI1 (28 Dec 2026): tells the materials which of its two paintings of the solid things Godot is at (shaders/first_pass.gdshaderinc). With the soft dark in corners on, the first one works out the
## direction of every dot and ran each material nearly whole for it: the sea (under the island too), the ground, the walls and the roofs were all worked out twice. Now they stop early there.
## How: one dot in the card's memory, black before the picture is begun, white as soon as the first painting is done (PRE_OPAQUE comes right after it). Drawing only.
## Switch: data/less_painting.json first_pass, start word --allpainting.

static var on := false                                         # is it at work? (told by set_on)
static var _dot := RID()                                       # the dot, on the card
static var _pic: Texture2DRD
static var _white: ImageTexture
static var _eye := Vector3.INF


## main.gd, once the picture's own light is there. cam: the player's camera.
static func begin(we: WorldEnvironment) -> void:
	if _white == null:
		var im := Image.create_empty(1, 1, false, Image.FORMAT_R8)
		im.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(im)
	RenderingServer.global_shader_parameter_set(&"first_pass_dot", _white)
	on = false
	LessPainting.ready()
	if RenderingServer.get_rendering_device() == null or not LessPainting.on or not bool(LessPainting.cfg.first_pass.on):
		return
	var c := Compositor.new()
	var e := FirstPass.new()
	e.effect_callback_type = CompositorEffect.EFFECT_CALLBACK_TYPE_PRE_OPAQUE
	c.compositor_effects = [e]
	we.compositor = c
	set_on(true)


static func set_on(yes: bool) -> void:
	if yes and _dot == RID():
		RenderingServer.call_on_render_thread(_make)
		if _dot == RID():
			return
	on = yes
	RenderingServer.global_shader_parameter_set(&"first_pass_dot", _pic if on else _white)
	RenderingServer.global_shader_parameter_set(&"first_pass_ground", float(LessPainting.cfg.first_pass.ground_near))
	if not RenderingServer.frame_pre_draw.is_connected(_before):
		RenderingServer.frame_pre_draw.connect(_before)


static func _make() -> void:
	var rd := RenderingServer.get_rendering_device()
	var f := RDTextureFormat.new()
	f.format = RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM
	f.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT | RenderingDevice.TEXTURE_USAGE_COLOR_ATTACHMENT_BIT
	_dot = rd.texture_create(f, RDTextureView.new())
	rd.texture_clear(_dot, Color.WHITE, 0, 1, 0, 1)
	_pic = Texture2DRD.new()
	_pic.texture_rd_rid = _dot


## Before every picture: whose eye it is, and the dot black.
static func _before() -> void:
	if not on:
		return
	var tree := Engine.get_main_loop() as SceneTree
	var cam := tree.root.get_camera_3d() if tree != null else null
	if cam == null:
		return
	var at := cam.global_position
	if at != _eye:
		_eye = at
		RenderingServer.global_shader_parameter_set(&"first_pass_eye", Vector4(at.x, at.y, at.z, float(LessPainting.cfg.first_pass.near)))
	RenderingServer.call_on_render_thread(_paint.bind(Color.BLACK))


static func _paint(c: Color) -> void:
	RenderingServer.get_rendering_device().texture_clear(_dot, c, 0, 1, 0, 1)


func _render_callback(_type: int, _data: RenderData) -> void:
	if on:
		_paint(Color.WHITE)
