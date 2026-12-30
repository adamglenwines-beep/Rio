class_name FertilityView
extends Control
## O13 (28 Dec 2026): shows what grows where (scripts/fertility.gd has the rule; numbers and words: data/fertility.json). Drawing and buttons only.
##   The wash: the ground's own shader colours the land while a crop is in the terrace tool, or while the layer is on. Every crop is in one picture, made
##   once beside the game, so to show another one is one number for the graphics card. While nothing is shown it does nothing.
##   The layer: turned on and off with the button in the terrace tool's row; a column of icons at the left of the screen changes its crop. It stays while he
##   moves about and with other tools in hand; the lit icon, the button or Esc puts it away.
##   Beside the pointer: the crop, and whether it would give all, half or nothing there.
##   Over the islands: what grows on them, while no town of his stands there.

var field: PlotField
var layer := false                        # the button's own layer is on
var shown := ""                           # the crop that is shown now ("" = none)
var _planted := ""                        # the crop in the terrace tool ("" = none, or another tool)
var _last := ""                           # what the layer showed when it was last on
var _mat: ShaderMaterial
var _job := {}                            # the picture, being made beside the game: {id, out}
var _set := false                         # the ground's shader has it
var _on := 0.0
var _crop := Vector4(1, 0, 0, 0)
var _grid := 0.0
var _column: PanelContainer
var _buttons := {}
var _legend: Array = []                   # the three rows under the icons
var _chip: PanelContainer
var _chip_now := [null, null]             # what the disc beside the pointer shows
var _signs := {}                          # island -> Sprite3D
var _signs_for := []


func setup(field_: PlotField) -> void:
	field = field_
	field.fertility_view = self
	Fertility.ready()
	name = "Fertility"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_make_column()
	_make_chip()


func _ready() -> void:
	set_process(false)
	get_tree().create_timer(float(Fertility.cfg.look.make_after)).timeout.connect(_make)
	var slow := Timer.new()                                    # the icons over the islands: looked at four times a second
	slow.wait_time = 0.25
	slow.autostart = true
	slow.timeout.connect(_isle_signs)
	add_child(slow)


# ---------------------------------------------------------------- what is asked of it

## The terrace tool has this crop in hand now ("" = none).
func planting(kind: String) -> void:
	var other := kind != _planted
	_planted = kind
	if layer and kind != "" and other:                         # (a crop picked in the tool's row: the layer goes with it)
		_last = kind
	_look()


## The button in the terrace tool's row.
func toggle() -> void:
	layer = not layer
	if layer:
		_last = _planted if _planted != "" else _last if _last != "" else _first()
	_look()
	if field.game_ui:
		field.game_ui.update()


## Esc, or the lit icon. False when the layer was not on.
func put_away() -> bool:
	if not layer:
		return false
	toggle()
	return true


## An icon of the column.
func choose(kind: String) -> void:
	if kind == shown and layer:
		put_away()
		return
	_last = kind
	_look()


## What the layer opens on: the first that grows on the island he looks at.
func _first() -> String:
	var i := 0
	if field.cam != null and "cur_target" in field.cam:
		i = maxi(0, Island.which(field.cam.cur_target.x, field.cam.cur_target.z))
	for k in Fertility.kinds():
		if Fertility.on_isle(i, k) > Fertility.NONE:
			return k
	return str(Fertility.kinds()[0])


func _look() -> void:
	shown = _last if layer else _planted
	_column.visible = layer
	for k in _buttons:
		GameUI.square_style(_buttons[k], k == shown, false)
	_legend[1].visible = shown != "salt"
	for i in 3:
		_legend[i].tooltip_text = str(Fertility.cfg.say[(["salt_full", "half", "salt_none"] if shown == "salt" else ["full", "half", "none"])[i]])
	if layer:
		_column.reset_size()                                   # (salt has no "half": the column is shorter)
		_column_place()
	if shown != "":
		if Fertility.picture.is_empty():
			_make()
		set_process(true)


# ---------------------------------------------------------------- the wash

## The picture: about half a second's work for another processor, once.
func _make() -> void:
	if Fertility.picture.is_empty() and _job.is_empty() and is_inside_tree():
		var out := {}
		_job = {"out": out, "id": WorkerThreadPool.add_task(func() -> void: out.merge(Fertility.make_picture()), false, "fertility")}
		set_process(true)
	elif not Fertility.picture.is_empty() and not _set:
		set_process(true)


func _exit_tree() -> void:
	if not _job.is_empty():
		WorkerThreadPool.wait_for_task_completion(_job.id)
		_job = {}


func _process(dt: float) -> void:
	if not _job.is_empty() and WorkerThreadPool.is_task_completed(_job.id):
		WorkerThreadPool.wait_for_task_completion(_job.id)
		Fertility.picture = _job.out
		_job = {}
	if not _set and not Fertility.picture.is_empty():
		_give()
	var L: Dictionary = Fertility.cfg.look
	var to := 1.0 if shown != "" and _set else 0.0
	var step := 1.0 if Engine.time_scale == 0.0 and dt == 0.0 else 1.0 / maxf(float(L.fade) * 60.0, 1.0)      # (pictures: at once)
	if _set and (_on != to or _on > 0.0):
		var was := _on
		_on = move_toward(_on, to, step)
		if shown != "":
			var want := Vector4.ZERO
			want[Fertility.kinds().find(shown)] = 1.0
			if was == 0.0:
				_crop = want
				_mat.set_shader_parameter("soil_crop", _crop)
			elif _crop != want:
				var way := want - _crop
				_crop = want if step == 1.0 or way.length() < step * 1.5 else _crop + way.normalized() * step * 1.5
				_mat.set_shader_parameter("soil_crop", _crop)
		if _on != was:
			_mat.set_shader_parameter("soil_on", _on)
		if field.cam != null and "cur_dist" in field.cam:
			var far := maxf(1.0, float(field.cam.cur_dist) / float(L.sign_from))
			var g := pow(2.0, clampf(ceilf(log(far) / log(2.0) - 0.001), 0.0, 3.0))
			if g != _grid:
				_grid = g
				_mat.set_shader_parameter("soil_sign", Vector3(float(L.sign[0]) * g, float(L.sign[1]) * g, float(L.sign[2])))
	_pointer()
	if shown == "" and _on == 0.0 and _job.is_empty() and (_set or Fertility.picture.is_empty()):
		set_process(false)


## The graphics card gets the picture, once, while nobody waits for it.
func _give() -> void:
	if field.terrace_view == null or field.terrace_view.mats.is_empty():
		return
	_mat = field.terrace_view.mats[0]
	var M := Fertility.picture
	var L: Dictionary = Fertility.cfg.look
	_mat.set_shader_parameter("soil_map", ImageTexture.create_from_image(Image.create_from_data(M.w, M.h, false, Image.FORMAT_RGBA8, M.bytes)))
	_mat.set_shader_parameter("soil_box", Vector4(M.from.x, M.from.y, M.w * M.cell, M.h * M.cell))
	for i in 3:
		var k: String = ["full", "half", "none"][i]
		_mat.set_shader_parameter("soil_" + k, Vector4(L[k][0], L[k][1], L[k][2], L.how_much[i]))
	_mat.set_shader_parameter("soil_dim", float(L.dim))
	_set = true


# ---------------------------------------------------------------- the column of icons, and what is beside the pointer

static func soil_icon(level: int) -> Texture2D:
	return load(str(Fertility.cfg.icons[["none", "half", "full"][level]]))


static func _pic(tex: Texture2D, px: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(px, px)
	t.mouse_filter = Control.MOUSE_FILTER_PASS
	return t


## A small disc in the corner of a button: full, half, or a cross.
static func badge(b: Control, level: int, px := 15.0) -> void:
	var d := _pic(soil_icon(level), px)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	d.offset_left = -px - 2.0
	d.offset_right = -2.0
	d.offset_top = 2.0
	d.offset_bottom = 2.0 + px
	b.add_child(d)


func _make_column() -> void:
	_column = PanelContainer.new()
	_column.name = "FertilityColumn"
	_column.add_theme_stylebox_override("panel", GameUI.panel_style())
	add_child(_column)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_column.add_child(v)
	for k in Fertility.kinds():
		var b := Button.new()
		b.name = "Fertility_" + k
		b.icon = load(Fertility.icon(k))
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(52, 52)
		b.add_theme_constant_override("icon_max_width", 42)
		b.tooltip_text = Fertility.title(k)
		b.pressed.connect(choose.bind(k))
		v.add_child(b)
		_buttons[k] = b
	v.add_child(HSeparator.new())
	for l: int in [Fertility.FULL, Fertility.HALF, Fertility.NONE]:
		var p := _pic(soil_icon(l), 26)
		p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(p)
		_legend.append(p)
	_column.visible = false


## At the left, in the middle of the screen, but clear of the goal card above it.
func _column_place() -> void:
	var high := _column.get_combined_minimum_size().y
	var view := get_viewport_rect().size.y
	var top := (view - high) * 0.5
	var goal: Control = field.game_ui.get("goal_card") if field.game_ui else null
	if goal != null and goal.visible:
		top = maxf(top, goal.get_global_rect().end.y + 10.0)
	_column.position = Vector2(10, minf(top, view - high - 10.0))


func _make_chip() -> void:
	_chip = PanelContainer.new()
	_chip.name = "FertilityHere"
	var sb := GameUI.panel_style()
	sb.set_content_margin_all(4)
	_chip.add_theme_stylebox_override("panel", sb)
	_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_chip)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chip.add_child(row)
	for i in 2:
		var p := _pic(null, 26)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(p)
	_chip.visible = false


func _pointer() -> void:
	var level := -1
	if shown != "" and field._hover_ok and get_viewport().gui_get_hovered_control() == null:
		level = field.terraces().soil_at(shown, field._hover)
	_chip.visible = level >= 0
	if level < 0:
		return
	var now := [shown, level]
	if now != _chip_now:
		_chip_now = now
		var row := _chip.get_child(0)
		(row.get_child(0) as TextureRect).texture = load(Fertility.icon(shown))
		(row.get_child(1) as TextureRect).texture = soil_icon(level)
	_chip.position = get_viewport().get_mouse_position() + Vector2(20, 14)


# ---------------------------------------------------------------- an island's chart

## What grows on an island, as a row of icons with a full or half disc on each (for a dock's page).
static func grows_row(isle: int, px := 30.0) -> HBoxContainer:
	Fertility.ready()
	var row := HBoxContainer.new()
	row.name = "Grows"
	row.tooltip_text = str(Fertility.cfg.say.chart)
	for k in Fertility.kinds():
		var l := Fertility.on_isle(isle, k)
		if l == Fertility.NONE:
			continue
		var p := _pic(load(Fertility.icon(k)), px)
		p.tooltip_text = Fertility.title(k)
		var d := _pic(soil_icon(l), px * 0.5)
		d.position = Vector2(px * 0.6, px * 0.6)
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(d)
		row.add_child(p)
	return row


static var _rows := {}                    # island -> the same as one picture, for the map
static func grows_picture(isle: int) -> Texture2D:
	if _rows.has(isle):
		return _rows[isle]
	Fertility.ready()
	var ks := Fertility.kinds().filter(func(k) -> bool: return Fertility.on_isle(isle, k) > Fertility.NONE)
	var n := 96
	var img := Image.create(n * ks.size() + 12 * maxi(0, ks.size() - 1), n, false, Image.FORMAT_RGBA8)
	for i in ks.size():
		var at := i * (n + 12)
		_put(img, load(Fertility.icon(ks[i])), Rect2i(at, 0, n, n))
		_put(img, soil_icon(Fertility.on_isle(isle, ks[i])), Rect2i(at + 48, 48, 48, 48))
	img.fix_alpha_edges()
	img.generate_mipmaps()
	_rows[isle] = ImageTexture.create_from_image(img)
	return _rows[isle]


static func _put(img: Image, tex: Texture2D, to: Rect2i) -> void:
	var src := tex.get_image()
	if src.is_compressed():
		src.decompress()
	src.clear_mipmaps()
	src.convert(Image.FORMAT_RGBA8)
	var k := minf(float(to.size.x) / src.get_width(), float(to.size.y) / src.get_height())
	src.resize(maxi(1, int(src.get_width() * k)), maxi(1, int(src.get_height() * k)), Image.INTERPOLATE_LANCZOS)
	img.blend_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), to.position + (to.size - src.get_size()) / 2)


## Over every island on which no town of his stands: from far off, as the round icons of the map come in; and over one that is not yet charted with its sign.
func _isle_signs() -> void:
	if field.cam == null or PlotField.land != "island":
		return
	var dist := float(field.cam.cur_dist) if "cur_dist" in field.cam else 0.0
	var far := MapLayers.icons_at(dist)
	var on := MapLayers.ticked("resources")
	var now := [snappedf(far, 0.02), on, layer, Chart.version, Towns.books.size(), field.services.size()]
	if now == _signs_for:
		return
	_signs_for = now
	var lived := {}
	for t in Towns.ids(false):
		var at = Towns.book(t).get("at", null)
		if at is Vector2 and field.services.any(func(s) -> bool: return Towns.has_piazza(str(s.kind)) and int(s.get("town", 0)) == int(t)):
			lived[Island.which(at.x, at.y)] = true
	for i in Island.isles.size():
		var dark := not Chart.known(str(Island.isles[i].name))      # (not yet charted: no wash there, so the layer shows its icons from near, too)
		var look := 1.0 if layer and dark else far
		var show := on and (dark or not layer) and not lived.has(i) and look > 0.004 and not (dark and UnknownSea.on())      # (FOG1: no sign over the fog)
		if not show and not _signs.has(i):
			continue
		if not _signs.has(i):
			var sp := Sprite3D.new()
			sp.name = "Grows"
			sp.texture = grows_picture(i)
			sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			sp.fixed_size = true
			sp.no_depth_test = true
			sp.render_priority = 6
			sp.pixel_size = 0.00042
			sp.offset = Vector2(0, -110)                          # (under the island's sign)
			sp.position = Vector3(Island.isles[i].at.x, 40.0, Island.isles[i].at.y)
			field.add_child(sp)
			_signs[i] = sp
		_signs[i].visible = show
		_signs[i].modulate.a = look
