extends Node
## PHOTO1 (30 Dec 2026): takes the large picture: a view of its own, larger than the screen, looks once from where the player's camera stands, and another processor writes it down. The town's window (window_eye.gd) has to be
## taken unnoticed, band by band; here he has just pressed the button and the game stands still, so one longer moment does no harm, and light, sea, grass and shadows are already as they should be.
## Without the PC's own renderer (the old one, or none) the picture is the one on the screen.

const Art := preload("res://scripts/book_art.gd")

signal done(path: String)                   # "" = it could not be saved

var busy := false
var image: Image                            # the last picture, for the town's book
var how := ""                               # how the last one was taken: "large" or "screen" (tests)
var _vp: SubViewport
var _thread: Thread
var _out := []


func _init() -> void:
	name = "PhotoEye"
	set_process(false)


func _exit_tree() -> void:
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null


## before: called just before a picture of the screen itself is taken; after: once it is.
func take(cam: Camera3D, path: String, before: Callable, after: Callable) -> void:
	if busy:
		return
	busy = true
	Photo.ready()
	var root := get_viewport()
	var im: Image = null
	how = "large"
	if Art.Eye.can():
		im = await _large(cam, Photo.size_for(Vector2(root.get_window().size)))
	if im == null or im.is_empty():
		how = "screen"
		before.call()
		for i in 2:
			await get_tree().process_frame
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			im = root.get_texture().get_image()
		after.call()
	if im == null or im.is_empty():
		busy = false
		done.emit("")
		return
	_out = [null, false]
	_thread = Thread.new()
	_thread.start(_work.bind(im, float(Photo.cfg.good), path, _out))
	set_process(true)


func _process(_d: float) -> void:
	if _thread == null or _thread.is_alive():
		return
	_thread.wait_to_finish()
	_thread = null
	set_process(false)
	image = _out[0]
	busy = false
	done.emit(_path_of(_out))


func _path_of(o: Array) -> String:
	return str(o[2]) if o.size() > 2 and bool(o[1]) else ""


# ---------------------------------------------------------------- larger than the screen

## The whole picture in one go, at its large size. (In level bands, as the town's window takes it, some of them lost a part of the houses' shadows: seen 30 Dec 2026, a hard edge across the sea.)
func _large(cam: Camera3D, size: Vector2i) -> Image:
	var root := get_viewport()
	_vp = SubViewport.new()
	_vp.name = "PhotoEyeView"
	_vp.size = size
	_vp.msaa_3d = root.msaa_3d                                  # (as the game's own picture, so that the card has all its programs ready)
	_vp.screen_space_aa = root.screen_space_aa
	_vp.mesh_lod_threshold = root.mesh_lod_threshold
	_vp.anisotropic_filtering_level = root.anisotropic_filtering_level
	_vp.positional_shadow_atlas_size = root.positional_shadow_atlas_size
	_vp.positional_shadow_atlas_16_bits = root.positional_shadow_atlas_16_bits
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var c := Camera3D.new()
	c.cull_mask = cam.cull_mask
	c.compositor = Compositor.new()                             # (none of the player's own: first_pass.gd is told about his eye alone)
	c.fov = cam.fov
	c.near = cam.near
	c.far = cam.far
	_vp.add_child(c)
	add_child(_vp)
	c.global_transform = Transform3D(cam.global_basis, cam.global_position + Vector3(0, 0.03, 0))      # (three centimetres up: never quite where the player's eye is, see first_pass.gd)
	c.current = true
	await RenderingServer.frame_post_draw
	var im := _vp.get_texture().get_image()
	_vp.queue_free()
	_vp = null
	return im


## On another processor: it is written down, never over a file that is there. out: [the picture, is it saved?, where]
static func _work(im: Image, good: float, path: String, out: Array) -> void:
	im.convert(Image.FORMAT_RGB8)
	out[0] = im
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if FileAccess.file_exists(path):
		return
	out[1] = im.save_jpg(path + ".part", good) == OK and DirAccess.rename_absolute(path + ".part", path) == OK
	out.append(path)
