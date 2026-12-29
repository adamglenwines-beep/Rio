extends Node
## WINDOW1 (30 Dec 2026): takes the picture from a town's window (town_window.gd says when), so that nobody feels it. Taken the way BOOK3 takes its looks (book_eye.gd, book_art.gd): a small view of its own that is
## painted once, handed over by the card some pictures later, and finished and written down on another processor. As it is a whole picture with its light, 25 to 60 ms on a GTX 1050 Ti in one go, it is taken in
## level bands from the top down, one in each picture of the game.
##
## What the player's own camera decides for its picture must not show in this one, wherever the player is: how far the sun's shadows reach (given to the lights for this view alone and taken back before the
## player's picture is painted), the soft dark in corners, the full shape of an island far from the player, the grass near the window. Not in it: signs, icons and outlines (a layer of their own, MARK), and the
## drifting shadows of clouds, so that the light is the same every time.

const Art := preload("res://scripts/book_art.gd")
const Rules := preload("res://scripts/sea_chart_rules.gd")
const Glance := preload("res://scripts/window_glance.gd")
const DIR := "user://saves/windows"
const MARK := 1 << 18                       # seen by the player's camera only
const NEAR := 1 << 19                       # seen by the window only

signal taken(tid: int)                      # a new picture is in its row

static var _tidied := false                 # (once each time the game is opened)

var m                                       # main.gd
var f                                       # the field
var state := ""                             # "" nothing to do, "ready" the signs are put aside, "take" band after band, "wait" for the card, "write"
var pace := 0.0                             # the longest part of its work that one picture of the game had to carry, in ms (tests)
var log_ := []                              # what became of each (tests)
var _tid := -1
var _row: Dictionary
var _day := 0
var _k := 0
var _vp: SubViewport
var _cam: Camera3D
var _glance
var _bands := []                            # what the card has handed over, band by band
var _since := 0
var _thread: Thread
var _stop := [false]
var _result := [null]
var _gone := {}                             # town -> the day it did not work: not again on that day
var _plan := {}
var _isles := []
var _sea: MeshInstance3D                    # the sea as it lies for the window
var _sea_was := 1
var _todo := []                             # where signs are still to be looked for
var _of := [0, 0, 0]                        # which pictures are still wanted (a number that goes up with each)


static func C() -> Dictionary:
	TownWindow.ready()
	return TownWindow.cfg


func setup(main, field) -> void:
	m = main
	f = field
	name = "WindowEye"
	process_priority = 100                                      # (after the camera and the light)
	if not _tidied:
		_tidied = true
		Art.tidy("user://saves", Time.get_unix_time_from_system() - 3600.0, "windows", "_panes")
	set_process(TownWindow.on() and Art.Eye.can())


func _exit_tree() -> void:
	forget()


## Another game, or none: whatever was being taken is dropped.
func forget() -> void:
	_stop[0] = true
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null
	_shut()
	_gone = {}
	state = ""
	HillGrass.also = Vector3.INF
	Sea.also = Vector3.INF


# ---------------------------------------------------------------- when

func _process(_d: float) -> void:
	var t0 := Time.get_ticks_usec()
	match state:
		"":
			if TownWindow.of.is_empty():
				return
			_look()
		"ready":
			if _marks():
				state = "take"
				_next_band()
		"take":
			_next_band()
		"wait":
			_come_in()
		"write":
			if not _thread.is_alive():
				_thread.wait_to_finish()
				_thread = null
				_done(_result[0])
	pace = maxf(pace, (Time.get_ticks_usec() - t0) / 1000.0)


## Asked in every picture of the game: only sums.
func _look() -> void:
	var day := Records.today
	var hour: float = f.live_hour()
	var T := TownWindow.of.keys().filter(func(t): return Towns.books.has(t) and _gone.get(t) != day)
	var t := TownWindow.due(T, day, hour)
	if t >= 0 and at_rest() and m.sun_follows and absf(fposmod(m.time_h - hour + 12.0, 24.0) - 12.0) < 0.1:
		_begin(t)
		return
	var s := t if t >= 0 else TownWindow.due(T, day, hour, float(C().early))
	HillGrass.also = TownWindow.now(s).view.eye if s >= 0 else Vector3.INF
	Sea.also = HillGrass.also


## Is the town shown as it is, does everything stand, and holds nobody a tool over it?
func at_rest() -> bool:
	return Rules.needs_ground(f) in ["", "no sea"] and f.tool == "select" and f.view == "houses" and Art.all_up(f)


# ---------------------------------------------------------------- how

func _begin(tid: int) -> void:
	_tid = tid
	_row = TownWindow.now(tid)
	_day = Records.today
	_k = 0
	_bands = []
	_of[0] += 1
	var V: Dictionary = _row.view
	var W: Array = C().size
	var high := int(W[1]) / int(C().bands)
	_plan = SunReach.plan(V.dist, -float(V.pitch), deg_to_rad(V.lens), V.ground) if SunReach.on() else SunReach.close_plan()
	_plan.wider = float(Quality.numbers("soft").get("wider", 1.0))
	_far_isles(V)
	_vp = SubViewport.new()
	_vp.name = "WindowEye"
	_vp.size = Vector2i(_wide(W), high + 2 * int(C().over))
	var root := get_viewport()
	_vp.msaa_3d = root.msaa_3d                                  # (as the game's own picture, so that the card has all its programs ready)
	_vp.screen_space_aa = root.screen_space_aa
	_vp.mesh_lod_threshold = root.mesh_lod_threshold
	_vp.anisotropic_filtering_level = root.anisotropic_filtering_level
	_vp.positional_shadow_atlas_size = root.positional_shadow_atlas_size
	_vp.positional_shadow_atlas_16_bits = root.positional_shadow_atlas_16_bits
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_cam = Camera3D.new()
	_cam.cull_mask = (0xFFFFF & ~MARK) & (~16 if Quality.no_props(V.dist) else -1)
	var env: Environment = m.env.duplicate()                     # (the sky in it is the game's own)
	if env.ssao_enabled or Quality.corners():
		var above := minf(V.eye.y - float(V.ground), V.eye.y - f.cam.ground_h(V.eye.x, V.eye.z))
		var share := LessPainting.corner_share(V.dist, LessPainting.nearest(above, -float(V.pitch), deg_to_rad(V.lens)))
		env.ssao_intensity = m.corner_full * share
		env.ssao_enabled = share > 0.0 and Quality.corners()
	_cam.environment = env
	_glance = Glance.new()
	_glance.after = _lights.bind(m.sun, m.moon)
	var c := Compositor.new()
	c.compositor_effects = [_glance]
	_cam.compositor = c
	_vp.add_child(_cam)
	add_child(_vp)
	if m.valley_sea != null:                                    # (a sheet of its own: where the sea ends goes by the eye, and the horizon must not move from one picture to the next)
		_sea = m.valley_sea.other(V.eye, -(Basis(Vector3.UP, V.yaw) * Basis(Vector3.RIGHT, V.pitch)).z, V.lens)
		_sea.layers = NEAR
		_sea_was = m.valley_sea.layers
		(f.cam as Camera3D).cull_mask &= ~NEAR
		m.valley_sea.get_parent().add_child(_sea)
		m.valley_sea.layers = MARK
	_cam.global_transform = Transform3D(Basis(Vector3.UP, V.yaw) * Basis(Vector3.RIGHT, V.pitch), V.eye)
	_cam.current = true
	_since = Engine.get_process_frames()
	if not RenderingServer.frame_pre_draw.is_connected(_before):
		RenderingServer.frame_pre_draw.connect(_before)
		RenderingServer.frame_post_draw.connect(_after)
	_todo = m.get_children() + f.get_children()
	state = "ready"


func _next_band() -> void:
	if not _bands.is_empty() and _bands[-1] == null:            # (nothing is painted just now, the game's window is put away for instance)
		if absf(f.live_hour() - float(_row.hour)) > 3.0 * float(C().late):
			_shut()                                             # (then on another day)
			state = ""
		return
	var n := int(C().bands)
	if _k >= n:
		state = "wait"
		_since = Engine.get_process_frames()
		_isles_back()
		return
	var W: Array = C().size
	var V: Dictionary = _row.view
	var high := float(W[1]) / n
	var near: float = f.cam.near
	var up := 2.0 * near * tan(deg_to_rad(V.lens) * 0.5) / float(W[1])      # one dot, at the near edge
	var mid := (float(W[1]) * 0.5 - (_k + 0.5) * high) * up
	if _sea != null:
		m.valley_sea.again(_sea)
	_cam.set_frustum((high + 2.0 * int(C().over)) * up, Vector2(0.0, mid), near, f.cam.far)
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_bands.append(null)
	_k += 1


## So many dots wide is each band. The engine lays the sun's shadows round an eye that looks straight ahead, whatever the band; the bands above and below the middle would lose them at their
## corners (a dark triangle on the sea, 29 Dec 2026). As wide as the whole picture is from corner to corner, every band has them everywhere; what is too much at the sides is cut away.
static func _wide(W: Array) -> int:
	return ceili(Vector2(W[0], W[1]).length() * 0.5) * 2 + 16


## Just before the game's picture is painted: the lights are told how far their shadows reach in this view. (This view is painted first; as soon as it is done, _lights gives them back what the player's own has.)
func _before() -> void:
	if state != "take" or _vp == null or _bands.is_empty() or _bands[-1] != null:
		return
	var L: Array = [m.sun, m.moon]
	_glance.was = L.map(func(l): return LIGHT.map(func(k): return l.get(k)))
	SunReach.give(m.sun, _plan, m._sun_blur, 0.04 * float(_plan.lift_sun))
	SunReach.give(m.moon, _plan, 2.0, 0.1 * float(_plan.lift_moon))
	_glance.want = true


const LIGHT: Array[StringName] = [&"directional_shadow_max_distance", &"directional_shadow_split_1", &"directional_shadow_split_2", &"directional_shadow_split_3", &"directional_shadow_fade_start",
	&"shadow_blur", &"shadow_bias", &"directional_shadow_mode", &"shadow_caster_mask"]


static func _lights(was: Array, sun, moon) -> void:
	for i in 2:
		var l = [sun, moon][i]
		if is_instance_valid(l):
			for k in LIGHT.size():
				if l.get(LIGHT[k]) != was[i][k]:
					l.set(LIGHT[k], was[i][k])


## The picture of the game is painted, and with it this band: the card is asked for it, and nobody waits.
func _after() -> void:
	if _vp == null or _glance == null:
		return
	if _glance.want:                                            # (nothing was painted, a hidden window for instance: the lights go back all the same)
		_glance.want = false
		_lights(_glance.was, m.sun, m.moon)
		return
	if _bands.is_empty() or _bands[-1] != null:
		return
	var at := _bands.size() - 1
	_bands[at] = 0                                              # (asked for)
	var rd := RenderingServer.get_rendering_device()
	var t := RenderingServer.texture_get_rd_texture(_vp.get_texture().get_rid())
	if rd.texture_get_data_async(t, 0, _got.bind(at, _of[0])) != OK:
		_bands[at] = -1


func _got(d: PackedByteArray, at: int, no: int) -> void:
	if no == _of[0] and at < _bands.size():
		_bands[at] = d


func _come_in() -> void:
	var there := _bands.all(func(b): return b is PackedByteArray)
	if there:
		var B := _bands
		_bands = []
		_shut()
		_stop = [false]
		_result = [null]
		_thread = Thread.new()
		var W: Array = C().size
		_thread.start(_work.bind(B, Vector2i(int(W[0]), int(W[1])), int(C().over), float(C().good), TownWindow.file_words(_tid, _day) + " ", ProjectSettings.globalize_path(DIR), _stop, _result), Thread.PRIORITY_LOW)
		state = "write"
	elif _bands.any(func(b): return typeof(b) == TYPE_INT and b < 0) or Engine.get_process_frames() - _since > 400:
		_shut()
		_none("nothing seen")


## On another processor: the bands are laid together and written down. out[0]: the file's name, "" = it could not be.
static func _work(B: Array, size: Vector2i, over: int, good: float, first: String, dir: String, stop: Array, out: Array) -> void:
	out[0] = ""
	var high := size.y / B.size()
	var all := PackedByteArray()
	var wide: int = B[0].size() / (4 * (high + 2 * over))
	for b: PackedByteArray in B:
		if b.size() != wide * (high + 2 * over) * 4 or wide < size.x:
			return
		all.append_array(b.slice(wide * over * 4, wide * (over + high) * 4))
	if stop[0]:
		return
	var im := Image.create_from_data(wide, high * B.size(), false, Image.FORMAT_RGBA8, all)
	im.convert(Image.FORMAT_RGB8)
	if wide > size.x:
		im = im.get_region(Rect2i((wide - size.x) / 2, 0, size.x, size.y))
	var d := im.save_jpg_to_buffer(good)
	if stop[0]:
		return
	out[0] = Art.keep(d, dir, ".jpg", first)


func _done(file) -> void:
	if file == null or str(file) == "":
		_none("it could not be written")
		return
	state = ""
	if not is_same(TownWindow.now(_tid), _row):                 # (the window was moved meanwhile, or the town is gone)
		log_.append("nobody's")
		return
	TownWindow.add(_row, _day, str(file))
	log_.append(str(file))
	taken.emit(_tid)


func _none(why: String) -> void:
	_gone[_tid] = Records.today
	log_.append("none: " + why)
	state = ""


func _shut() -> void:
	_of[0] += 1
	_isles_back()
	if RenderingServer.frame_pre_draw.is_connected(_before):
		RenderingServer.frame_pre_draw.disconnect(_before)
		RenderingServer.frame_post_draw.disconnect(_after)
	if _glance != null and _glance.want:
		_lights(_glance.was, m.sun, m.moon)
	_glance = null
	if _vp != null:
		_vp.queue_free()
		_vp = null
		_cam = null


# ---------------------------------------------------------------- what is not to be in it, and what is

## Signs, icons and the outlines of plots stand on a layer of their own from now on; new ones come over with the next picture. A little in each picture of the game; true when all are done.
func _marks() -> bool:
	var t0 := Time.get_ticks_usec()
	while not _todo.is_empty():
		var top = _todo.pop_back()
		if is_instance_valid(top) and top != f:
			for n in [top] + top.find_children("*", "Label3D", true, false) + top.find_children("*", "Sprite3D", true, false):
				if (n is Label3D or n is SpriteBase3D) and n.no_depth_test:
					n.layers = MARK
		if Time.get_ticks_usec() - t0 > float(C().ms) * 1000.0:
			return false
	for n in [f.empty_mi, f.preview_mi, m.cloud_shadows]:
		if n != null:
			n.layers = MARK
	return true


## An island far from the player is drawn as one rough piece (main_land.gd, _far_islands). For the window it has its full shape, on a layer the player's camera does not see.
func _far_isles(V: Dictionary) -> void:
	_isles = []
	for o in m.other_islands:
		if o.is_near:
			continue
		var d := INF
		for p: Vector3 in [V.eye, V.aim]:
			var q: Vector2 = (Vector2(p.x, p.z) - o.at).abs() - Vector2(o.half, o.half)
			d = minf(d, Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length())
		if d >= float(Island.sea.far.near_within):
			continue
		var L := []
		for g: VisualInstance3D in o.near.find_children("*", "VisualInstance3D", true, false):
			L.append([g, g.layers])
			g.layers = NEAR
		for g: VisualInstance3D in ([o.far] if o.far is VisualInstance3D else []) + o.far.find_children("*", "VisualInstance3D", true, false):
			L.append([g, g.layers])
			g.layers = MARK
		o["window"] = true                                      # (_far_islands leaves it alone)
		o.near.visible = true
		_isles.append([o, L])
	if not _isles.is_empty():
		(f.cam as Camera3D).cull_mask &= ~NEAR


func _isles_back() -> void:
	if _sea != null:
		if is_instance_valid(_sea):
			_sea.queue_free()
		_sea = null
		if is_instance_valid(m.valley_sea):
			m.valley_sea.layers = _sea_was
	for e in _isles:
		e[0].erase("window")
		if is_instance_valid(e[0].near):
			e[0].near.visible = e[0].is_near
		for q in e[1]:
			if is_instance_valid(q[0]):
				q[0].layers = q[1]
	_isles = []
