class_name DeliverView
extends Node
## O12 (28 Dec 2026, Adam): "Deliver to" on the map. A click on the button of a house's card opens it: the map loses most of its colour, only the places this house's goods can go to keep theirs, each with
## a mark whose colour and chevrons say how long the trip is; one that cannot take them is faint, with the reason. One click chooses and only that house's arrow is shown, until Esc or a click elsewhere.
## "Nearest" stands at the house itself and is chosen as long as he has said nothing. Esc or right click: back, nothing changed.
## Drawing and clicks only: what can be chosen, and what a click does, is CarryChoices. While it is closed there is nothing in the picture and one comparison a frame. Numbers and words: data/who_look.json.

const KEY_HIGH := 32.0                   # the key at the top

static var cfg := {}

var field
var job := {}                             # UI4: it is a store house that is asked for, and several may be picked: {"tid", "s" (the store), "items", "click"(id), "none"() (nothing picked), "still"(), "done"(), "ask"}
var hid := ""                             # the house that is being asked for ("" = closed)
var good := ""
var tid := 0
var items := []                           # [{"id" ("" = nearest), "name_at", "at", "kind", "pace", "why", "root", "want", "size", "c", "p" (its place on the screen), "seen"}]
var hot := ""                             # the one the mouse is on ("-" = none)
var only := ""                            # after the choice: only this house's arrow is shown ...
var only_good := ""                       # ... as long as this good is
var _before := ""                         # the good that was on the map before
var _wash: CanvasLayer
var _rect: ColorRect
var _mask: SubViewport
var _eye: Camera3D
var _layer: CanvasLayer
var _face: Face
var _on := 0.0
var _ways := {}                           # name_at -> the way there, for the arrow under the mouse
var _press := Vector2.INF
var _press_button := 0
var _look := 0.0
var _from := Vector2.ZERO
var _places := []                         # the places' own shapes that are not in the mask yet: [the building, its code]
var _hiders := []                         # what may stand in front of the places and is not in the mask yet
var ms := 0.0                             # how long the opening took (for timings)


static var _pics := []                    # (the pictures, kept: one that is first read while it is being drawn comes out white)


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/who_look.json"))


static func W(key: String) -> String:
	ready()
	return str(cfg.words[key])


static func col(name: String) -> Color:
	ready()
	var c: Array = cfg[name]
	return Color(c[0], c[1], c[2])


## The colour of a trip as it comes out on the map.
static func pace_col(pace: String) -> Color:
	Track.ready()
	var c: Array = Track.cfg.colours[{"easy": "quick", "long": "slow", "hard": "very_slow"}.get(pace, pace)]
	return Color(c[0], c[1], c[2]).linear_to_srgb()


static func panel() -> Color:
	return GameUI.col("panel", 0.95)


func _init(field_ = null) -> void:
	field = field_
	name = "DeliverView"
	process_priority = 60                                      # (after the camera)


func is_open() -> bool:
	return hid != ""


## Which house's arrow alone is shown now ("" = all).
func only_now() -> String:
	if only != "" and Track.good != only_good:                # (he picked another good)
		only = ""
	return only


# ---------------------------------------------------------------- opening and closing

func open(h: Dictionary) -> void:
	var t0 := Time.get_ticks_usec()
	ready()
	put_away()
	good = field.live_good_of(str(h.get("use", "home")))
	if good == "":
		return
	hid = field.house_id(h)
	tid = int(h.get("town", 0))
	_before = Track.good
	Track.stop()                                              # (the arrows would lie over it)
	field.close_picker()
	if field.game_ui != null:
		field.game_ui.slide_back()
	_from = CarryChoices.start_of(field, h)
	_make_items(h)
	for k in items.map(func(it): return str(it.kind)) + ["store_house", Track.icon_of(good)]:
		if not _pics.has(GameUI.icon(k)):
			_pics.append(GameUI.icon(k))
	_make_nodes()
	_make_mask(h)
	_on = 0.0
	hot = "-"
	_words()
	ms = (Time.get_ticks_usec() - t0) / 1000.0


## UI4: the same for a store house (Supplied by, Deliver to): a click picks a place or takes it off again, and it stays open until Esc, a right click or Done.
func open_job(J: Dictionary) -> void:
	ready()
	put_away()
	job = J
	hid = "job"
	good = ""
	tid = int(J.tid)
	_before = Track.good
	Track.stop()
	field.close_picker()
	_from = J.s.at
	items = J.items
	_ways = {}
	items.append({"id": "", "at": J.s.at, "kind": str(J.s.kind), "pace": "easy", "why": "", "gold": J.none.call(), "near": true})
	if not _pics.has(GameUI.icon(str(J.s.kind))):
		_pics.append(GameUI.icon(str(J.s.kind)))
	var small: bool = items.size() > int(cfg.tile.many)
	for it in items:
		it["pace"] = _pace(str(it.pace))
		it["y"] = maxf(0.0, field.lane_y_at(it.at)) + 2.5
		it["size"] = Vector2(200, 50) if it.id == "" else Vector2(cfg.tile.small[0], cfg.tile.small[1]) if small else Vector2(cfg.tile.size[0], cfg.tile.size[1])
		it["small"] = small
		it["c"] = Vector2.INF
	_make_nodes()
	var b := CardKit.bar(_layer, "PickDone", W("done"), "go", finish, 44)
	b.custom_minimum_size.x = 150
	b.set_anchors_preset(Control.PRESET_CENTER_TOP)
	b.offset_left = -75
	b.offset_right = 75
	b.offset_top = float(GameUI.cfg.sizes.bar_height) + KEY_HIGH + 14.0
	b.offset_bottom = b.offset_top + 44.0
	_make_mask({})
	_on = 0.0
	hot = "-"
	_words()


## Esc, a right click or Done: closed, and the store's card is there again.
func finish() -> void:
	var J := job
	put_away(true)
	if not J.is_empty():
		J.done.call()


## The line at the bottom and the plates at the top.
func _words() -> void:
	field._status()
	if field.game_ui != null:
		field.game_ui._track_show()


func _make_items(h: Dictionary) -> void:
	items = []
	_ways = {}
	var P := CarryChoices.places(field, h)
	var chosen := CarryChoices.chosen(field, h)
	var near := {}                                             # what "Nearest" is now: where the goods go as long as nothing is chosen, else the shortest of them
	var goes := CarryChoices.goes_to(field, h)
	for p in P:
		if str(p.why) == "" and (near.is_empty() or (chosen == "" and str(p.name_at) == goes)):
			near = p
	for p in P:
		items.append({"id": str(p.name_at), "at": p.at, "kind": str(p.kind), "pace": _pace(str(p.pace)), "why": str(p.why), "gold": chosen == str(p.name_at)})
	items.append({"id": "", "at": h.m, "kind": str(near.get("kind", "")), "pace": _pace(str(near.get("pace", ""))), "why": "", "gold": chosen == "", "near": true, "c0": h.get("c", h.m)})
	for it in items:
		it["y"] = maxf(0.0, field.lane_y_at(it.at)) + 2.5
		it["size"] = Vector2(cfg.tile.size[0], cfg.tile.size[1]) if it.id != "" else Vector2(200, 50)
		it["c"] = Vector2.INF


static func _pace(p: String) -> String:
	return {"quick": "easy", "slow": "long", "very_slow": "hard"}.get(p, p)


func _make_nodes() -> void:
	_new = true
	_held = []
	_wash = CanvasLayer.new()
	_wash.layer = -1                                           # over the town, under everything written on the screen
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/choose_fade.gdshader")
	var C: Dictionary = cfg.wash
	for k in ["colour", "bright", "veil", "kept"]:
		mat.set_shader_parameter(k, float(C[k]))
	mat.set_shader_parameter("veil_colour", Vector3(C.veil_colour[0], C.veil_colour[1], C.veil_colour[2]))
	var cols := [Color.WHITE, pace_col("easy"), pace_col("long"), pace_col("hard"), col("gold"), col("grey")].map(func(c: Color): return Vector4(c.r, c.g, c.b, 1.0))
	mat.set_shader_parameter("lines", cols)
	_rect.material = mat
	_wash.add_child(_rect)
	add_child(_wash)
	_layer = CanvasLayer.new()
	_layer.layer = 0
	_face = Face.new()
	_face.view = self
	_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_face)
	for it in items:
		var t := Tile.new()
		t.view = self
		t.it = it
		t.name = "Nearest" if it.id == "" else "To_" + str(it.id).validate_node_name()
		_face.add_child(t)
		it["tile"] = t
	add_child(_layer)


## The mask: a small world of its own with nothing in it but the simple shapes of these places, of the house, and of what stands near them (which hides them, as in the real picture).
func _make_mask(h: Dictionary) -> void:
	_mask = SubViewport.new()
	_mask.own_world_3d = true
	_mask.transparent_bg = false
	_mask.msaa_3d = Viewport.MSAA_DISABLED
	_mask.positional_shadow_atlas_size = 0
	_mask.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_eye = Camera3D.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	_eye.environment = env
	_mask.add_child(_eye)
	add_child(_mask)
	_eye.current = true
	var roots := {}                                            # instance id -> [code of the line, number of the place]
	var n := 0
	var at := {}
	for nd in field.services_node.get_children():
		if nd.has_meta("svc_at") and not nd.is_queued_for_deletion():
			at[nd] = nd.get_meta("svc_at")
	for it in items:
		n += 1
		it["root"] = null
		if it.id == "":
			it["root"] = field.house_nodes.get(str(h.get("key", "")), null)
			for nd in (at if not job.is_empty() else {}):
				if (at[nd] as Vector2).distance_to(it.at) < 0.5:
					it.root = nd
			if it.root != null and is_instance_valid(it.root):
				roots[it.root] = [4, n]
			continue
		if it.get("house") != null:                               # UI4: a maker's house
			it["root"] = field.house_nodes.get(str(it.house.get("key", "")), null)
			if it.root != null and is_instance_valid(it.root) and str(it.why) == "":
				roots[it.root] = [{"easy": 1, "long": 2, "hard": 3}.get(it.pace, 1), n]
			continue
		for nd in at:
			if (at[nd] as Vector2).distance_to(it.at) < 0.5 and str(nd.get_meta("svc_kind", it.kind)) == str(it.kind):
				it.root = nd
				if str(it.why) == "":
					roots[nd] = [{"easy": 1, "long": 2, "hard": 3}.get(it.pace, 1), n]
	_places = []                                               # (tool stops: a few in each picture; the map turns grey when they are all there)
	for nd in roots:
		if field.soon():
			_places.append([nd, roots[nd]])
		else:
			_shape(nd, roots[nd])
	var near := []                                             # what may stand in front of them
	var C: Dictionary = cfg.wash
	for hh in field.plots.houses:
		var nd = field.house_nodes.get(str(hh.get("key", "")), null)
		if nd == null or not is_instance_valid(nd) or roots.has(nd):
			continue
		var d := INF
		for it in items:
			if str(it.why) == "":
				d = minf(d, (hh.m as Vector2).distance_to(it.at))
		if d < float(C.hiders_m):
			near.append([d, nd])
	for nd in at:
		if not roots.has(nd):
			var d := INF
			for it in items:
				if str(it.why) == "":
					d = minf(d, (at[nd] as Vector2).distance_to(it.at))
			if d < float(C.hiders_m) and d > 0.5:
				near.append([d, nd])
	near.sort_custom(func(a, b): return a[0] < b[0])
	_hiders = near.slice(0, int(C.hiders)).map(func(q): return q[1])   # (a few a frame: all at once would be felt)


func _shape(root: Node3D, code: Array) -> void:
	var S := InUseShape.of(root, Track.cfg.clear.in_use)
	var shapes: Array = S.whole
	if not (S.idx as PackedInt32Array).is_empty():
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = S.at
		arr[Mesh.ARRAY_INDEX] = S.idx
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		shapes.append([mesh, Transform3D.IDENTITY, null])
	var mat: Material
	if code.is_empty():
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = Color.BLACK
		mat = m
	else:
		var under := ShaderMaterial.new()
		under.shader = load("res://shaders/choose_mask_hidden.gdshader")
		under.render_priority = 0
		under.set_shader_parameter("code", Color(code[0] / 8.0, 0.0, code[1] / 64.0))
		var over := ShaderMaterial.new()
		over.shader = load("res://shaders/choose_mask.gdshader")
		over.render_priority = 1
		over.set_shader_parameter("code", Color(code[0] / 8.0, 1.0, code[1] / 64.0))
		under.next_pass = over
		mat = under
	var stands := root.global_transform if root.is_inside_tree() else root.transform
	for q in shapes:
		var mi := MeshInstance3D.new()
		mi.mesh = q[0]
		mi.material_override = mat
		if q[2] != null:
			mi.visibility_range_begin = (q[2] as GeometryInstance3D).visibility_range_begin
			mi.visibility_range_end = (q[2] as GeometryInstance3D).visibility_range_end
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.transform = stands * (q[1] as Transform3D)
		_mask.add_child(mi)


## The view is dragged with the right or the middle button (or Alt and the left one), and the mouse is on a mark or a pill, at the start or on its way over it: the camera gets it, as anywhere else on the map.
static func drags(field_, e: InputEvent) -> bool:
	if e is InputEventMouseMotion and ((e.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE)) != 0 or (e.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 and e.alt_pressed):
		field_.cam.call("_unhandled_input", e)
		return true
	return false


## Everything of it goes; nothing is chosen by this. back: what was on the map before comes back.
func put_away(back := false) -> bool:
	var was := is_open()
	hid = ""
	job = {}
	items = []
	_hiders = []
	_places = []
	for n in [_wash, _layer, _mask]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	_wash = null
	_layer = null
	_mask = null
	_face = null
	_press = Vector2.INF
	if was and back and _before != "" and Track.good == "":
		Track.toggle(_before)
	if was:
		_words()
	return was


## The one house's arrow: back to what was on the map before.
func leave() -> bool:
	if only_now() == "":
		return false
	only = ""
	if _before != only_good:
		Track.stop()
		if _before != "":
			Track.toggle(_before)
	if field.track_view != null:
		field.track_view.look_now()
	if field.game_ui != null:
		field.game_ui.update()
	return true


func forget() -> void:
	put_away()
	only = ""
	_before = ""


# ---------------------------------------------------------------- the click

## One of the marks (or its building) was clicked: "" = the nearest again.
func choose(id: String) -> void:
	var it := _item(id)
	if it.is_empty() or str(it.why) != "":
		return
	if not job.is_empty():                                    # UI4: picked, or taken off again; more may follow
		job.click.call(id)
		for o in items:
			o["gold"] = job.none.call() if o.id == "" else job.has_.call(o.id)
			o.tile.queue_redraw()
		return
	var h = _house()
	var g := good
	var me := hid
	put_away()
	if h == null:
		return
	CarryChoices.send(field, h, id)
	only = me
	only_good = g
	if Track.good != g:
		Track.toggle(g)
	if field.track_view != null:
		field.track_view.look_now()
	if field.game_ui != null:
		field.game_ui.update()


func _item(id: String) -> Dictionary:
	for it in items:
		if str(it.id) == id:
			return it
	return {}


func _house():
	if not job.is_empty():
		return job if job.still.call() else null
	for h in field.plots.houses:
		if field.house_id(h) == hid and int(h.get("town", 0)) == tid:
			return h
	return null


## The mouse and the keys while it is open, before anything else of the game gets them (plot_field.gd). true: it was for us.
func takes(e: InputEvent) -> bool:
	if not is_open():
		return false
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
		finish()
		return true
	if e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		if e.pressed:
			_press = e.position
			_press_button = e.button_index
		elif e.button_index == _press_button and e.position.distance_to(_press) < 6.0:
			_press = Vector2.INF
			if e.button_index == MOUSE_BUTTON_RIGHT:
				finish()
			else:
				var id := at_mouse(e.position)
				if id != "-":
					choose(id)
		return true
	if e is InputEventMouseMotion and e.button_mask == 0:
		_point(at_mouse(e.position))
		return true
	return false


## Whose building the mouse is on ("-" = none).
func at_mouse(pos: Vector2) -> String:
	var sv = field.service_under(pos)
	if sv != null:
		for it in items:
			if it.id != "" and (it.at as Vector2).distance_to(sv.at) < 0.5 and str(it.kind) == str(sv.kind):
				return str(it.id)
	var h = field.house_under(pos)
	if not job.is_empty():
		for it in items:
			if h != null and it.get("house") != null and field.house_id(it.house) == field.house_id(h):
				return str(it.id)
		return "" if sv != null and is_same(sv, job.s) else "-"
	return "" if h != null and field.house_id(h) == hid else "-"


func _point(id: String) -> void:
	if id == hot:
		return
	hot = id
	if _face != null:
		_face.queue_redraw()
	for it in items:
		it.tile.queue_redraw()
		it.tile.z_index = 1 if str(it.id) == id else 0


# ---------------------------------------------------------------- every frame while it is open

func _process(delta: float) -> void:
	if hid == "":
		return
	_look -= delta
	if _look <= 0.0:                                          # (the town goes on meanwhile: the house or a place may be gone, or he has taken up something else)
		_look = 0.3
		if field.tool != "select" or field.picked != null or Track.good != "" or _house() == null or items.any(func(it): return it.get("root") != null and not is_instance_valid(it.root)):
			put_away()
			return
	var until := Time.get_ticks_usec() + int(float(cfg.wash.shape_ms) * 1000.0)
	while not _places.is_empty() and Time.get_ticks_usec() < until:
		var q: Array = _places.pop_front()
		if is_instance_valid(q[0]):
			_shape(q[0], q[1])
	for i in mini(4, _hiders.size() if _places.is_empty() else 0):
		if i > 0 and field.soon() and Time.get_ticks_usec() > until:
			break
		var nd = _hiders.pop_front()
		if is_instance_valid(nd):
			_shape(nd, [])
	var cam: Camera3D = field.get_viewport().get_camera_3d()
	if cam == null:
		return
	if _places.is_empty():
		_on = minf(1.0, _on + delta / maxf(0.01, float(cfg.wash.fade_s)))
	var root: Viewport = field.get_viewport()
	var see := root.get_visible_rect().size
	var px := Vector2i((see * root.get_final_transform().get_scale()).round())
	if _mask.size != px:
		_mask.size = px
	_eye.global_transform = cam.global_transform
	_eye.fov = cam.fov
	_eye.near = cam.near
	_eye.far = cam.far
	_eye.keep_aspect = cam.keep_aspect
	var mat: ShaderMaterial = _rect.material
	mat.set_shader_parameter("mask", _mask.get_texture())
	mat.set_shader_parameter("on", _on)
	mat.set_shader_parameter("line", float(cfg.wash.line) * px.y / 900.0)
	mat.set_shader_parameter("dash", Vector2(cfg.wash.dash[0], cfg.wash.dash[1]) * px.y / 900.0)
	_place(cam, see)


## Where the marks stand: away from the middle of all of them, and never over each other.
func _place(cam: Camera3D, see: Vector2) -> void:
	var mid := Vector2.ZERO
	var n := 0
	for it in items:
		var p := Vector3(it.at.x, it.y, it.at.y)
		it.seen = not cam.is_position_behind(p)
		if it.seen:
			it.p = cam.unproject_position(p)
			mid += it.p
			n += 1
	mid /= maxf(1.0, n)
	var on := items.filter(func(it): return it.seen)
	if _still(on, see):                                        # IDLE1: the view stands still: so do the signs (they went on making room for each other, and wandered from under the mouse)
		_lay()
		return
	for it in on:
		var d: Vector2 = (it.p - mid) * Vector2(1.0, 0.7)
		var way := (d.normalized() if d.length() > 4.0 else Vector2.ZERO) + Vector2(0.0, -0.8)
		it["want"] = it.p + way.normalized() * float(cfg.tile.away) + (Vector2(70.0 if d.x >= 0.0 else -70.0, 0.0) if it.id == "" else Vector2.ZERO)
		if (it.c as Vector2) == Vector2.INF:
			it.c = it.want
	var fixed := []                                            # the places themselves stay in sight
	for it in on:
		fixed.append(Rect2(it.p - Vector2(12, 12), Vector2(24, 24)))
	var bar := float(GameUI.cfg.sizes.bar_height)
	var low := 0.0 if job.is_empty() else 46.0                 # (UI4: below the Done button)
	for i in (int(cfg.tile.settle) if _new else 1):              # (at the first look at once as far as they would go by and by)
		SpreadBoxes.step(on, fixed, Rect2(8.0, bar + 50.0 + low, see.x - 16.0, see.y - bar - 160.0 - low), float(cfg.tile.gap))
	_new = false
	_lay()


var _held := []                           # IDLE1: [the screen, and where each place stood on it when the signs were last laid out]
var _new := true

## Does everything stand on the screen where it stood when the signs were laid out last?
func _still(on: Array, see: Vector2) -> bool:
	var now := [see, on.size()]
	var same: bool = not _new and _held.size() == on.size() + 2 and _held[0] == see and int(_held[1]) == on.size()
	for i in on.size():
		now.append(on[i].p)
		same = same and (_held[i + 2] as Vector2).distance_to(on[i].p) < float(cfg.tile.still)
	if not same:
		_held = now
	return same


func _lay() -> void:
	for it in items:
		it.tile.visible = it.seen
		if it.seen:
			it.tile.size = it.size
			it.tile.position = it.c - it.size * 0.5
			it.tile.pivot_offset = it.size * 0.5
			it.tile.scale = Vector2.ONE * (float(cfg.tile.big) if hot == str(it.id) and str(it.why) == "" else 1.0)
	_face.queue_redraw()


## The way to a place as it is walked, on the ground.
func way_of(it: Dictionary) -> PackedVector3Array:
	if not _ways.has(it.id):
		var out := PackedVector3Array()
		for p in Track.even_points(field.track_way(_from, it.at), 1.5):
			out.append(Vector3(p.x, field.walk_y(p) + 0.4, p.y))
		_ways[it.id] = out
	return _ways[it.id]


# ---------------------------------------------------------------- what is drawn

## 1, 2 or 3 small chevrons: easy, long, hard, for whoever cannot tell the colours apart. Drawn round `at`, `big` pixels high.
static func chevrons(ci: CanvasItem, at: Vector2, pace: String, c: Color, big := 12.0) -> void:
	var n := int({"easy": 1, "long": 2, "hard": 3}.get(pace, 0))
	var step := big * 0.62
	for i in n:
		var x := at.x + (float(i) - float(n - 1) * 0.5) * step
		ci.draw_polyline(PackedVector2Array([Vector2(x - big * 0.22, at.y - big * 0.5), Vector2(x + big * 0.22, at.y), Vector2(x - big * 0.22, at.y + big * 0.5)]), c, 3.0, true)


## A line with a dot from a mark to what it stands for.
static func leader(ci: CanvasItem, from: Vector2, to: Vector2, c: Color, wide: float, r: float) -> void:
	ci.draw_line(from, to, Color(0.05, 0.05, 0.05, 0.55), wide + 1.6, true)
	ci.draw_line(from, to, c, wide, true)
	ci.draw_circle(to, r + 1.2, Color(0.05, 0.05, 0.05, 0.7))
	ci.draw_circle(to, r, c)


class Face extends Control:
	var view

	func _draw() -> void:
		var C := DeliverView.cfg
		if view.hot != "-":                                      # the way to the one under the mouse
			var it: Dictionary = view._item(view.hot)
			var cam: Camera3D = get_viewport().get_camera_3d()
			if not it.is_empty() and it.id != "" and str(it.why) == "" and cam != null:
				var pts := PackedVector2Array()
				for q in view.way_of(it):
					if not cam.is_position_behind(q):
						pts.append(cam.unproject_position(q))
				if pts.size() > 1:
					draw_polyline(pts, Color(1.0, 0.99, 0.93, 0.95), 8.5, true)
					draw_polyline(pts, DeliverView.pace_col(it.pace), 5.5, true)
					var tip := pts[pts.size() - 1]
					var back := pts[maxi(0, pts.size() - 4)]
					var d := (tip - back).normalized()
					var side := Vector2(-d.y, d.x)
					draw_colored_polygon(PackedVector2Array([tip + d * 12.0, tip - d * 5.0 + side * 10.0, tip - d * 5.0 - side * 10.0]), DeliverView.pace_col(it.pace))
		for it in view.items:
			if it.get("seen", false):
				var c: Color = DeliverView.col("grey") if str(it.why) != "" else DeliverView.col("gold") if it.id == "" else DeliverView.pace_col(it.pace)
				DeliverView.leader(self, it.c, it.p, c, float(C.pill.leader), float(C.pill.dot))
		var font := get_theme_default_font()                      # the key, at the top
		var x := size.x * 0.5 - 130.0
		var y := float(GameUI.cfg.sizes.bar_height) + KEY_HIGH * 0.5 + 4.0
		draw_style_box(DeliverView.box(DeliverView.panel(), 7), Rect2(x, y - KEY_HIGH * 0.5, 260.0, KEY_HIGH))
		for p in ["easy", "long", "hard"]:
			x += 14.0
			var n := {"easy": 1, "long": 2, "hard": 3}[p] as int
			DeliverView.chevrons(self, Vector2(x + n * 5.0, y), p, DeliverView.pace_col(p), 13.0)
			x += n * 10.0 + 6.0
			draw_string(font, Vector2(x, y + 6.0), DeliverView.W(p), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GameUI.col("text"))
			x += font.get_string_size(DeliverView.W(p), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 10.0


static func box(fill: Color, corner: int, rim := Color.TRANSPARENT, wide := 0.0, grow := 0.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.set_corner_radius_all(corner)
	if wide > 0.0:
		sb.border_color = rim
		sb.set_border_width_all(int(round(wide)))
	sb.set_expand_margin_all(grow)
	return sb


class Tile extends Control:
	var view
	var it := {}

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if str(it.why) == "" else Control.CURSOR_ARROW
		mouse_entered.connect(func(): view._point(str(it.id)))
		mouse_exited.connect(func():
			if view.hot == str(it.id):
				view._point("-"))

	var _down := Vector2.INF                # where the right button went down (a drag that begins here moves the view and closes nothing)

	func _gui_input(e: InputEvent) -> void:
		if DeliverView.drags(view.field, e):
			return
		if e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			accept_event()
			if e.button_index == MOUSE_BUTTON_RIGHT:
				if e.pressed:
					_down = e.global_position
				elif _down.distance_to(e.global_position) < 6.0:
					view.finish.call_deferred()
				if not e.pressed:
					_down = Vector2.INF
			elif e.pressed and not e.alt_pressed:
				view.choose.call_deferred(str(it.id))

	func _draw() -> void:
		var C := DeliverView.cfg
		var T: Dictionary = C.tile
		var no := str(it.why) != ""
		var c: Color = DeliverView.col("grey") if no else DeliverView.pace_col(it.pace)
		var r := Rect2(Vector2.ZERO, size)
		var font := get_theme_default_font()
		if bool(it.gold):
			draw_style_box(DeliverView.box(Color.TRANSPARENT, int(T.corner) + 4, DeliverView.col("gold"), float(T.gold), 2.0 + float(T.gold)), r)
		if it.id == "":
			draw_style_box(DeliverView.box(DeliverView.panel(), int(T.corner), DeliverView.col("grey"), 1.0), r)
			var g := GameUI.icon(Track.icon_of(view.good)) if view.job.is_empty() else null
			if g != null:
				draw_texture_rect(g, _fit(g, Rect2(7, 7, 36, 36)), false)
			draw_string(font, Vector2(51, size.y * 0.5 + 6.0), DeliverView.W("nearest"), HORIZONTAL_ALIGNMENT_LEFT, -1, int(T.word_font), GameUI.col("text"))
			var w := font.get_string_size(DeliverView.W("nearest"), HORIZONTAL_ALIGNMENT_LEFT, -1, int(T.word_font)).x
			var p := GameUI.icon(str(it.kind))
			if p != null:
				draw_texture_rect(p, _fit(p, Rect2(59 + w, 9, 44, 32)), false)
			if view.job.is_empty():
				DeliverView.chevrons(self, Vector2(size.x - 19.0, size.y * 0.5), it.pace, c, float(T.mark))
			return
		if no:
			modulate = Color(1, 1, 1, 0.75)
		draw_style_box(DeliverView.box(DeliverView.panel(), int(T.corner), c, float(T.border)), r)
		var pic := GameUI.icon(str(it.kind)) if not it.has("pic") else CardKit.pic(str(it.pic))
		if pic == null:
			pic = GameUI.icon("store_house")
		if it.get("small", false):
			draw_texture_rect(DeliverView.faint(str(it.get("pic", it.kind)), pic) if no else pic, _fit(pic, Rect2(4, 4, size.x - 8.0, size.y - 8.0)), false)
			return
		if pic != null:
			draw_texture_rect(DeliverView.faint(str(it.kind), pic) if no else pic, _fit(pic, Rect2((size.x - float(T.picture[0])) * 0.5, 7.0, float(T.picture[0]), float(T.picture[1]))), false)
		if no:
			draw_string(font, Vector2(2.0, size.y - 11.0), DeliverView.W(str(it.why)), HORIZONTAL_ALIGNMENT_CENTER, size.x - 4.0, int(T.font), GameUI.col("text"))
		else:
			DeliverView.chevrons(self, Vector2(size.x * 0.5, size.y - 16.0), it.pace, c, float(T.mark))

	static func _fit(t: Texture2D, r: Rect2) -> Rect2:
		var s := minf(r.size.x / t.get_width(), r.size.y / t.get_height())
		var z := Vector2(t.get_width(), t.get_height()) * s
		return Rect2(r.get_center() - z * 0.5, z)


## The same picture with hardly any colour left (made once).
static var _faint := {}
static func faint(key: String, t: Texture2D) -> Texture2D:
	if not _faint.has(key):
		var img := t.get_image()
		if img == null:
			return t
		img = img.duplicate()
		if img.is_compressed():
			img.decompress()
		img.clear_mipmaps()
		img.convert(Image.FORMAT_RGBA8)
		ready()
		img.adjust_bcs(1.0, 1.0, float(cfg.pill.faint[0]))
		img.generate_mipmaps()
		_faint[key] = ImageTexture.create_from_image(img)
	return _faint[key]
