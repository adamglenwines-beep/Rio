extends CanvasLayer
## AHOY1 (30 Dec 2026; Adam: "If land sighted, get land ahoy or similar alert (like whiskerwood red flag alert, but maybe a green flag alert or telescope icon alert or ship sail)"): each piece of good news in
## news.gd as a round button at the edge of the screen. A new one rings and shows its words for a while; a click goes there. It looks for a place where it lies over nothing: no box, sign, bar or card.
## Numbers: data/news.json.

const News := preload("res://scripts/news.gd")
const AWAY := ["Toast", "HoverPanel"]      # what comes and goes by itself: the buttons do not run from it

var ui                                    # GameUI
var box: Control                          # everything drawn, put where there is room
var rows := {}                            # key -> {"row", "button", "plate", "line": Label, "words": seconds they still stand there}
var ring: AudioStreamPlayer
var at := ""                              # where they stand: "right 0", "left 2" ... ("" = nowhere yet)
var _db := 0.0
var _look := 0.0


static func start(game_ui) -> void:
	var n := new()
	n.ui = game_ui
	game_ui.add_child(n)


func _init() -> void:
	name = "NewsButtons"
	layer = 1                                                  # over the map and its signs, under every bar, card and question
	News.ready()


func _ready() -> void:
	box = Control.new()
	box.name = "Box"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	ring = AudioStreamPlayer.new()
	ring.name = "Ring"
	add_child(ring)
	for k in News.cfg.kinds:                                   # (fetched now, not in the middle of a picture)
		_sound(str(News.cfg.kinds[k].sound))
		_picture(str(News.cfg.kinds[k].picture))


func _exit_tree() -> void:
	ring.stop()                                                # (or it is counted as left in use when the game closes)
	ring.stream = null


var _kept := {}
func _sound(n: String) -> AudioStream:
	if n != "" and not _kept.has(n):
		_kept[n] = load("res://sounds/%s.ogg" % n)
	return _kept.get(n)


func _picture(n: String) -> Texture2D:
	if not _kept.has(n):
		_kept[n] = load("res://ui/news/%s.svg" % n)
	return _kept[n]


func _process(delta: float) -> void:
	_loudness()
	if News.list.is_empty() and rows.is_empty():
		visible = false
		_look = 0.0
		return
	News.tidy()
	var changed := false
	for k in rows.keys():
		if not News.has(k):
			rows[k].row.queue_free()
			rows.erase(k)
			changed = true
	for e in News.list:
		var k := str(e.key)
		if not rows.has(k):
			_row(e)
			changed = true
		var R: Dictionary = rows[k]
		if News.fresh.has(k):
			News.fresh.erase(k)
			R.words = float(News.cfg.words_s)
			_bell(News.cfg.kinds[str(e.kind)])
		R.line.text = str(e.line)
		R.line.visible = str(e.line) != ""
		if visible:                                            # (they wait while a card leaves no room for them)
			R.words = maxf(0.0, float(R.words) - delta)
		R.plate.visible = float(R.words) > 0.0 or R.button.is_hovered()
	_look -= delta
	if changed or _look <= 0.0:
		_look = 0.2
		_place()
	visible = ui.visible and at != ""


# ---------------------------------------------------------------- the bell

## Not while one still rings: two islands in one moment ring once.
func _bell(K: Dictionary) -> void:
	if ring.playing or str(K.sound) == "":
		return
	ring.stream = _sound(str(K.sound))
	_db = float(K.db)
	_loudness()
	ring.play()


## The slider and the switch of the sound of the place (Menu) count for it, while it rings too. It is heard at every speed.
func _loudness() -> void:
	var P = ui.place_sounds
	if ring.stream == null or P == null:
		return
	ring.volume_db = linear_to_db(maxf(float(P.volume) * float(P.volume) * float(P.held), 0.00001)) + float(P.cfg.db) + _db


# ---------------------------------------------------------------- the buttons

func _row(e: Dictionary) -> void:
	var C: Dictionary = News.cfg
	var K: Dictionary = C.kinds[str(e.kind)]
	var key := str(e.key)
	var row := Control.new()
	row.name = "News_" + key.validate_node_name()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row)
	var b := Button.new()
	b.name = "Go"
	var wide := float(C.button)
	b.icon = _picture(str(K.picture))
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.size = Vector2(wide, wide)
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(str(K.colour)).lightened(0.14 if st == "hover" else 0.0).darkened(0.12 if st == "pressed" else 0.0)
		sb.set_corner_radius_all(int(wide * 0.5))
		sb.corner_detail = 16
		sb.set_border_width_all(2)
		sb.border_color = GameUI.col("heading")
		sb.set_content_margin_all((wide - float(C.picture)) * 0.5)
		sb.shadow_color = Color(0, 0, 0, 0.35)
		sb.shadow_size = 4
		b.add_theme_stylebox_override(st, sb)
	b.pressed.connect(func() -> void: go(key))
	row.add_child(b)
	var plate := PanelContainer.new()
	plate.name = "Words"
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", GameUI.panel_style(true))
	row.add_child(plate)
	var lines := VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_theme_constant_override("separation", -2)
	plate.add_child(lines)
	var head := GameUI.style_label(Label.new(), "heading")
	head.text = str(K.words)
	head.add_theme_font_size_override("font_size", int(C.heading))
	lines.add_child(head)
	var line := GameUI.style_label(Label.new(), "text")
	line.name = "Line"
	line.text = str(e.line)
	line.add_theme_font_size_override("font_size", int(C.line))
	lines.add_child(line)
	rows[key] = {"row": row, "button": b, "plate": plate, "line": line, "words": 0.0}


## A click: the camera goes there, out of the old sea chart if that is showing, and the button is done.
func go(key: String) -> void:
	for e in News.list:
		if str(e.key) == key:
			_fly(e.at, News.cfg.kinds[str(e.kind)].dist)
	News.drop(key)


func _fly(to: Vector2, dist: Array) -> void:
	var cam = ui.field.cam
	if cam == null:
		return
	if cam.get("led") != null:                                 # (it was following somebody)
		cam.led.let_go()
	var chart = ui.field.get_parent().get_node_or_null("SeaChart")
	if chart != null and chart.is_on:
		chart.fly_to(to)
		return
	cam._take_over()
	if ui.field.jump_to.is_valid():
		ui.field.jump_to.call(to)
	cam.dist = clampf(cam.dist, float(dist[0]), float(dist[1]))


# ---------------------------------------------------------------- where they stand

## How much room they take at that edge, words included (also while those are away: they come back under the mouse).
func _size() -> Vector2:
	var wide := float(News.cfg.button)
	var s := Vector2(wide, rows.size() * (wide + float(News.cfg.gap)) - float(News.cfg.gap))
	for k in rows:
		s.x = maxf(s.x, wide + 8.0 + rows[k].plate.get_combined_minimum_size().x)
	return s


func _spot(where: String, s: Vector2) -> Rect2:
	var view := get_viewport().get_visible_rect().size
	var edge := float(News.cfg.edge)
	var y := view.y * float(News.cfg.heights[int(where.get_slice(" ", 1))])
	return Rect2(Vector2(edge if where.begins_with("left") else view.x - edge - s.x, y).round(), s)


## The first free place, the right edge first; when a card closes they go back. Not from under the mouse.
func _place() -> void:
	if rows.is_empty():
		at = ""
		return
	var over := covers()
	var s := _size()
	var tries := [at] if at != "" and rows.values().any(func(R): return R.button.is_hovered()) else []
	for side in ["right", "left"]:
		for i in (News.cfg.heights as Array).size():
			tries.append("%s %d" % [side, i])
	at = ""
	for w in tries:
		if _free(_spot(w, s), over):
			at = w
			break
	if at == "":
		return
	var r := _spot(at, s)
	var left := at.begins_with("left")
	var wide := float(News.cfg.button)
	var y := 0.0
	box.position = r.position
	box.size = r.size
	for e in News.list:
		var R: Dictionary = rows.get(str(e.key), {})
		if R.is_empty():
			continue
		R.row.position = Vector2(0.0 if left else s.x - wide, y)
		R.plate.reset_size()
		R.plate.position = Vector2(wide + 8.0 if left else -8.0 - R.plate.size.x, (wide - R.plate.size.y) * 0.5).round()
		y += wide + float(News.cfg.gap)


func _free(r: Rect2, over: Array) -> bool:
	var view := get_viewport().get_visible_rect()
	var wider := r.grow(float(News.cfg.room))
	return view.encloses(r) and not over.any(func(o: Rect2) -> bool: return o.intersects(wider))


## Everything of the screen that stands there now: boxes, bars, buttons, signs and cards of the game's own layers (the map's names and marks, on layer 0 and below, go under the buttons).
func covers() -> Array:
	var out := []
	var layers: Array = [ui]
	for n in ui.get_parent().get_children() + ui.field.get_parent().get_children():
		if n is CanvasLayer and n.layer > 0 and n != ui and n != self:
			layers.append(n)
	for l in layers:
		if l.visible:
			for c in l.get_children():
				_gather(c, out)
	return out


func _gather(n: Node, out: Array) -> void:
	var c := n as Control
	if c == null or not c.visible or AWAY.has(str(c.name)):
		return
	if c is Panel or c is PanelContainer or c is BaseButton or c is ColorRect or c is Label or c.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		out.append(c.get_global_rect())
	else:
		for k in c.get_children():
			_gather(k, out)
