class_name StartScreen
extends CanvasLayer
## START1 (30 Dec 2026, Adam: "Game settings at start, similar to how manor lords does it"): the screen a new game begins with. Pictures first: which land, then Calm, Normal or Hard,
## and Start. Under "Change" stand the rows of data/game_start.json as small picture buttons; a changed row makes the game "My own".
## It opens from the Menu's "New game", and by itself when a player opens the game. Until Start is pressed nothing has happened: Esc and the cross go back. The game's clock stands still meanwhile.
## Drawing and clicks only: what the choices mean is scripts/game_start.gd.

const LAYER := 50                          # over the game's panels, under a question (AskBox, 60)

var ui                                     # GameUI
var first := false                         # it came by itself, as the game was opened
var land := ""
var what := {}                             # row -> choice, as picked so far
var rows_open := false
var _speed := ""
var _box: VBoxContainer


## Does the game open with this screen? Only as a player opens it: a scripted run (any flag of its own) and a run without a window begin as they always did.
static func wanted() -> bool:
	var args := Array(OS.get_cmdline_user_args())
	if args.has("--startscreen"):
		return true
	return DisplayServer.get_name() != "headless" and Lands.to_open() == "" and not args.any(func(a): return GameStart.mine(a)) \
		and args.all(func(a): return a == "--play" or Lands.mine(a) or a.begins_with("--quality") or a.begins_with("--graphics"))


static func open(ui_, opening := false) -> StartScreen:
	var old: Node = ui_.get_node_or_null("StartScreen")
	if old != null:
		return old
	CardKit.ready()
	GameStart.ready()
	var s := StartScreen.new()
	s.name = "StartScreen"
	s.layer = LAYER
	s.ui = ui_
	s.first = opening
	s.land = Lands.home
	Lands.ready()
	s.what = GameStart.usual()                                # (never what the last game had)
	s._speed = Growth.speed
	Growth.speed = "paused"
	ui_.add_child(s)
	return s


func _ready() -> void:
	var dark := ColorRect.new()
	dark.color = Color(0, 0, 0, 0.45)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dark)
	var mid := CenterContainer.new()
	mid.set_anchors_preset(Control.PRESET_FULL_RECT)
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mid)
	var frame := PanelContainer.new()
	frame.name = "Box"
	frame.add_theme_stylebox_override("panel", CardKit.box_style("box", "edge_dim", 1))
	mid.add_child(frame)
	_box = CardKit.column(frame, 0)
	make()


## Nothing has happened, and the game goes on as it was.
func back() -> void:
	_wake()
	queue_free()
	get_parent().remove_child(self)


func _wake() -> void:
	if Growth.speed == "paused":
		Growth.speed = _speed


func _exit_tree() -> void:
	_wake()


## No key goes past it; Esc goes back. (F1 is the report of a fault.)
func _input(e: InputEvent) -> void:
	if e is InputEventKey and not e.keycode in [KEY_F1, KEY_F11]:
		get_viewport().set_input_as_handled()
		if e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
			back()


# ---- what is on it ----

func make() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var W: Dictionary = GameStart.cfg.words
	var head := PanelContainer.new()
	head.add_theme_stylebox_override("panel", CardKit._head_style())
	head.custom_minimum_size.y = 56
	_box.add_child(head)
	var m := _margin(head, 24, 0)
	var h := CardKit.row(m, 0)
	CardKit.label(h, str(W.title).to_upper(), 24, "800").add_theme_font_override("font", CardKit.font("800", true))
	CardKit.spacer(h)
	CardKit.close_button(h, "StartClose", back)
	var v := CardKit.column(_margin(_box, 24, 20), 18)
	var lands := CardKit.row(v, 14)
	lands.name = "Lands"
	for L in Lands.all():
		_land(lands, L)
	var cards := CardKit.row(v, 14)
	cards.name = "Cards"
	for c in GameStart.cfg.cards:
		_card(cards, c)
	if rows_open:
		var g := GridContainer.new()
		g.name = "Rows"
		g.columns = 2
		g.add_theme_constant_override("h_separation", 14)
		g.add_theme_constant_override("v_separation", 10)
		v.add_child(g)
		for r in GameStart.cfg.rows:
			_row(g, r)
	var foot := CardKit.row(v, 14)
	foot.name = "Foot"
	var ch := CardKit.small(foot, "Change", str(W.change), func():
		rows_open = not rows_open
		make(), "gold" if rows_open else "ink")
	ch.icon = CardKit.mark("down" if rows_open else "right", "gold" if rows_open else "ink", 16)
	ch.tooltip_text = str(W.change_tip)
	if GameStart.card_of(what) == "":
		var own := CardKit.label(foot, str(GameStart.cfg.own.name), 24, "800", "gold")
		own.name = "MyOwn"
	CardKit.spacer(foot)
	if first and SaveGame.any():
		CardKit.small(foot, "SavedGames", str(W.saved), func():
			var u = ui
			back()
			u.open_menu()).tooltip_text = str(W.saved_tip)
	var go := CardKit.bar(foot, "Start", str(W.start), "go", start, 56)
	go.custom_minimum_size.x = 340


func _margin(parent: Node, x: int, y: int) -> MarginContainer:
	var m := MarginContainer.new()
	for s in ["left", "right"]:
		m.add_theme_constant_override("margin_" + s, x)
	for s in ["top", "bottom"]:
		m.add_theme_constant_override("margin_" + s, y)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(m)
	return m


func _size(name: String) -> Vector2:
	var s: Array = GameStart.cfg.sizes[name]
	return Vector2(s[0], s[1])


static func _texture(name: String) -> Texture2D:
	var p := "res://ui/start/%s.jpg" % name
	return load(p) if ResourceLoader.exists(p) else null


## A button that is a picture, with a gold frame when it is the one.
func _pictured(parent: Node, name: String, picture: String, size: Vector2, lit: bool, act: Callable) -> Button:
	var b := CardKit.bare(parent, name, act, StyleBoxEmpty.new())
	b.custom_minimum_size = size
	b.clip_contents = true
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var t := TextureRect.new()
	t.texture = _texture(picture)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := float(GameStart.cfg.sizes.dim)
	t.modulate = Color.WHITE if lit else Color(dim, dim, dim)
	b.add_child(t)
	var edge := Panel.new()
	edge.name = "Edge"
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	edge.add_theme_stylebox_override("panel", CardKit.box_style("", "gold" if lit else "edge_dim", 3 if lit else 1))
	b.add_child(edge)
	if not lit:
		b.mouse_entered.connect(func():
			t.modulate = Color.WHITE
			edge.add_theme_stylebox_override("panel", CardKit.box_style("", "edge", 2)))
		b.mouse_exited.connect(func():
			t.modulate = Color(dim, dim, dim)
			edge.add_theme_stylebox_override("panel", CardKit.box_style("", "edge_dim", 1)))
	return b


## A dark strip along the foot of a picture, for its name.
func _strip(b: Button, high: float) -> HBoxContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", CardKit.box_style("plate"))
	p.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	p.offset_top = -high
	b.add_child(p)
	b.move_child(p, 1)                                         # (under the frame)
	return CardKit.row(_margin(p, 14, 0), 8)


func _land(parent: Node, L: Array) -> void:
	var lit := str(L[0]) == land
	var b := _pictured(parent, "Land_" + str(L[0]), "land_" + str(L[0]), _size("land"), lit, func():
		land = str(L[0])
		make())
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.tooltip_text = str(L[2])
	var h := _strip(b, 32.0)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	CardKit.label(h, str(L[1]), 20, "800", "gold" if lit else "ink")


func _card(parent: Node, c: Dictionary) -> void:
	var lit := GameStart.card_of(what) == str(c.key)
	var b := _pictured(parent, "Card_" + str(c.key), "card_" + str(c.picture), _size("card"), lit, func():
		what = GameStart.card(str(c.key))
		make())
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h := _strip(b, 58.0)
	CardKit.label(h, str(c.name), 30, "800", "gold" if lit else "ink")
	CardKit.spacer(h)
	_goods(h, GameStart.store(c.set), 34)


static func _goods(h: Node, store: Dictionary, px: int) -> void:
	for g in store:
		CardKit.picture(h, str(g), px)
		CardKit.label(h, str(int(store[g])), roundi(px * 0.66), "800")


## One row under Change: its choices side by side.
func _row(parent: Node, r: Dictionary) -> void:
	var h := CardKit.row(parent, 6)
	h.name = "Row_" + str(r.key)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for c in r.choices:
		var lit := str(what[r.key]) == str(c.key)
		var b := CardKit.bare(h, "Pick_%s_%s" % [r.key, c.key], func():
			what[r.key] = str(c.key)
			make(), CardKit.box_style("gold_wash" if lit else "", "gold" if lit else "edge", 2), CardKit.box_style("over", "gold", 2))
		b.custom_minimum_size.y = _size("row").y
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.tooltip_text = "%s: %s" % [r.tip, str(c.name).to_lower()] if not c.has("tip") else str(c.tip)
		var x := CardKit.row(b, 8)
		x.set_anchors_preset(Control.PRESET_FULL_RECT)
		x.alignment = BoxContainer.ALIGNMENT_CENTER
		mark_of(x, str(r.key), c, 34)
		if str(r.key) != "supplies":
			CardKit.label(x, str(c.name), 20, "700", "gold" if lit else "ink")


## The small picture of one choice: the store in numbers, a well on its spring or on plain ground. FAIR1's rows get theirs here.
static func mark_of(h: Node, row: String, c: Dictionary, px: int) -> void:
	match row:
		"supplies":
			_goods(h, GameStart.store({"supplies": c.key}), px)
		"wells":
			var p := Control.new()
			p.custom_minimum_size = Vector2(px * 1.35, px * 1.2)
			p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			p.mouse_filter = Control.MOUSE_FILTER_IGNORE
			h.add_child(p)
			var on_spring := str(c.key) == "springs"
			p.draw.connect(func():
				var mid := Vector2(p.size.x * 0.5, p.size.y * 0.80)
				p.draw_set_transform(mid, 0.0, Vector2(1.0, 0.36))
				if on_spring:                                       # the blue ring of a spring, as on the ground
					p.draw_arc(Vector2.ZERO, px * 0.56, 0.0, TAU, 40, CardKit.col("spring"), 5.0, true)
				else:                                               # ground without one
					p.draw_circle(Vector2.ZERO, px * 0.62, Color("#7d8a4d"), true, -1.0, true)
				p.draw_set_transform(Vector2.ZERO)
				var w := px * 0.92
				p.draw_texture_rect(CardKit.pic("well"), Rect2(mid.x - w * 0.5, mid.y - w * 0.86, w, w), false))
		"faith":                                                    # HEATHEN1: the shrine, or the shrine struck out
			var p := Control.new()
			p.custom_minimum_size = Vector2.ONE * px * 1.2
			p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			p.mouse_filter = Control.MOUSE_FILTER_IGNORE
			h.add_child(p)
			var none := str(c.key) == "none"
			p.draw.connect(func():
				p.draw_texture_rect(CardKit.pic("shrine"), Rect2(Vector2.ZERO, p.size), false, Color(1, 1, 1, 0.55) if none else Color.WHITE)
				if none:
					for w in [[Color(0, 0, 0, 0.55), 0.17], [CardKit.col("bad"), 0.10]]:
						p.draw_line(p.size * 0.10, p.size * 0.90, w[0], px * float(w[1]), true))
		"sea":                                                      # ROUGH1: the red flag, or the flag struck out
			var p := Control.new()
			p.custom_minimum_size = Vector2.ONE * px * 1.2
			p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			p.mouse_filter = Control.MOUSE_FILTER_IGNORE
			h.add_child(p)
			var never := str(c.key) == "none"
			p.draw.connect(func():
				p.draw_texture_rect(CardKit.mark("flag", "quiet" if never else "bad", px), Rect2(Vector2.ZERO, p.size), false, Color(1, 1, 1, 0.55) if never else Color.WHITE)
				if never:
					for w in [[Color(0, 0, 0, 0.55), 0.17], [CardKit.col("bad"), 0.10]]:
						p.draw_line(p.size * 0.10, p.size * 0.90, w[0], px * float(w[1]), true))


## The Menu's line on this game: its land, its card, and what was chosen where that is no card.
static func summary(parent: Node) -> void:
	CardKit.ready()
	GameStart.ready()
	for c in parent.get_children():
		parent.remove_child(c)
		c.queue_free()
	var isle := ""
	for L in Lands.all():
		if L[3]:
			isle = str(L[1])
	CardKit.label(parent, "%s · %s" % [isle, GameStart.name_of(GameStart.now)], 20, "700", "gold").name = "ThisGame"
	for r in GameStart.cfg.rows:
		mark_of(parent, str(r.key), GameStart.choice(str(r.key)), 24)


# ---- Start ----

func start() -> void:
	var same := land == Lands.home
	if first and same and what == GameStart.now:               # the game that has just been opened is this very one
		back()
		return
	ui.leave_for_new(func():
		var u = ui
		var to := land
		var with := what.duplicate()
		back()
		if same:
			GameStart.next = with
			u.field.new_game()
		else:
			Lands.go(u.get_tree(), to, "", with))
