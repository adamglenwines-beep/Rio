class_name LoadingScreen
extends CanvasLayer
## LOAD1 (31 Dec 2026): an old painting while the game opens and while a saved town is loaded. Each time another one, picked at random from the
## folder of data/loading.json. It hangs beside the scene, not in it, takes no click and no key, and goes softly once the town stands.
## A scripted game, a test and a run without a window never see it (wanted()).
## DEMO-LOAD1 (2 Jan 2027, Adam: "Have series of tips displayed at start up on loading screen"): one short tip on a soft dark band near the foot, another each time
## (never the one shown last: kept in a file too), and the next one after some seconds while it loads. Words and numbers: data/loading.json tips.

const LAYER := 120                         # over everything
const BEHIND := 49                         # just under the New game screen (StartScreen.LAYER, 50)
const LAST := "user://loading_last.txt"    # the picture shown last (another land opens the game anew, so it is kept in a file)
const LAST_TIP := "user://loading_last_tip.txt"   # DEMO-LOAD1: the tip shown last (its place in the list)

static var due := false                    # a saved town is being loaded: the next building of the scene shows a painting
static var cfg := {}

var _town = null                           # the field
var _stands := false                       # it is built (main.gd)
var file := ""                             # the picture that is shown ("": none could be read)
var _all: Control                          # what fades
var _words: Array[Control] = []
var _waited := 0.0
var _held := false
var _going := false
var tip_at := -1                           # DEMO-LOAD1: which tip is shown (its place in cfg.tips; -1: one is picked in make())
var _tip: Label
var _band: PanelContainer
var _tip_t := 0.0


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/loading.json"))


static func wanted(opened: bool) -> bool:
	var asked := due or not opened
	due = false
	return asked and DisplayServer.get_name() != "headless" and Array(OS.get_cmdline_user_args()).all(func(a): return a == "--play" or Lands.mine(a) \
		or a.begins_with("--quality") or a.begins_with("--graphics"))


## The pictures there are (in a finished program too, where only Godot's own copies lie in the folder).
static func files(folder: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in ResourceLoader.list_directory(folder):
		if f.get_extension().to_lower() in ["jpg", "jpeg", "png", "webp"]:
			out.append(f)
	return out


## One of them by chance, not `last` unless there is no other; one that cannot be read is passed over. [name, picture], or ["", null].
static func pick(folder: String, names: PackedStringArray, last: String) -> Array:
	var order := Array(names)
	order.shuffle()
	if order.has(last):
		order.erase(last)
		order.append(last)
	for f: String in order:
		var path := folder.path_join(f)
		var t := (ResourceLoader.load(path, "Texture2D", ResourceLoader.CACHE_MODE_IGNORE) if ResourceLoader.exists(path) else null) as Texture2D
		if t != null and t.get_width() > 0:
			return [f, t]
	return ["", null]


## DEMO-LOAD1: a tip by chance out of `n`, not `last` unless there is no other; -1 when there are none.
static func pick_tip(n: int, last: int) -> int:
	if n <= 0:
		return -1
	if n == 1:
		return 0
	var i := randi() % (n - 1)
	return i + 1 if last >= 0 and last < n and i >= last else i


static func _keep_tip(i: int) -> void:
	var f := FileAccess.open(LAST_TIP, FileAccess.WRITE)
	if f != null:
		f.store_string(str(i))


static func open(tree: SceneTree) -> LoadingScreen:
	ready()
	var old := tree.root.get_node_or_null("LoadingScreen")
	if old != null and not old._going:                        # (the game opened only to load a town at once: the same painting stays)
		old._stands = false
		return old
	if old != null:                                           # (one still fading from the load before)
		tree.root.remove_child(old)
		old.queue_free()
	var got := pick(str(cfg.folder), files(str(cfg.folder)), FileAccess.get_file_as_string(LAST) if FileAccess.file_exists(LAST) else "")
	if got[0] != "":
		var f := FileAccess.open(LAST, FileAccess.WRITE)
		if f != null:
			f.store_string(got[0])
	var s := LoadingScreen.new()
	s.tip_at = pick_tip((cfg.get("tips", []) as Array).size(), int(FileAccess.get_file_as_string(LAST_TIP)) if FileAccess.file_exists(LAST_TIP) else -1)
	_keep_tip(s.tip_at)
	s.name = "LoadingScreen"
	s.layer = LAYER
	s.make(got[0], got[1])
	tree.root.add_child.call_deferred(s)                      # (the root is busy while the scene is being put into it)
	return s


## Until it has been on the screen once.
func drawn() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	for i in 3:
		await tree.process_frame


## The scene is built: from here on the painting goes as soon as the town is drawn.
func stands(field) -> void:
	_town = field
	_stands = true
	_waited = 0.0


## The New game screen stands before it: the painting stays, without its words, until that screen goes.
func behind(screen: Node) -> void:
	_held = true
	layer = BEHIND
	for w in _words:
		w.visible = false
	screen.tree_exited.connect(func() -> void: _held = false)


func _process(delta: float) -> void:
	if _tip != null and not _held and not _going:              # DEMO-LOAD1: a long load: the next tip after a while
		_tip_t += delta
		if _tip_t >= float(cfg.tip_every_s):
			next_tip()
	if not _stands or _held or _going:
		return
	if not is_instance_valid(_town):
		_go()
		return
	_waited += delta
	if _town._steps.is_empty() or _town._only_ground() or _waited >= float(cfg.wait_most_s):
		_go()


func _go() -> void:
	_going = true
	var t := create_tween()
	t.tween_interval(0.05)                                    # (the first picture of the town is slow: the fade begins after it)
	t.tween_property(_all, "modulate:a", 0.0, float(cfg.fade_s))
	t.tween_callback(queue_free)


## DEMO-LOAD1: the next tip, fading out and in again.
func next_tip() -> void:
	_tip_t = 0.0
	var tips: Array = cfg.get("tips", [])
	if _tip == null or tips.size() < 2:
		return
	tip_at = pick_tip(tips.size(), tip_at)
	_keep_tip(tip_at)
	var half := float(cfg.tip_fade_s) * 0.5
	var t := create_tween()
	t.tween_property(_band, "modulate:a", 0.0, half)
	t.tween_callback(func() -> void:
		_tip.text = str(tips[tip_at])
		_band.reset_size())
	t.tween_property(_band, "modulate:a", 1.0, half)


# ---- what is on it ----

func make(name_: String, pic: Texture2D) -> void:
	ready()
	CardKit.ready()
	file = name_
	var P: Dictionary = cfg.pictures.get(name_, {})
	_all = Control.new()
	_all.set_anchors_preset(Control.PRESET_FULL_RECT)
	_all.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_all)
	var ground := ColorRect.new()
	ground.color = Color(cfg.ground[0], cfg.ground[1], cfg.ground[2])
	ground.set_anchors_preset(Control.PRESET_FULL_RECT)
	_add(ground)
	var art := TextureRect.new()
	art.texture = pic
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_SCALE
	_add(art)
	var shade := TextureRect.new()                            # a soft dark along the bottom, for the small lines
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(0, 0, 0, 0.7))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_to = Vector2(0, 1)
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_add(shade)
	var big := _line(str(cfg.words.name).to_upper(), int(cfg.name_px), "800")
	var small := _line(str(cfg.words.loading), 22, "500")
	var who := PackedStringArray()
	for k in ["painter", "title", "year"]:
		if str(P.get(k, "")) != "":
			who.append(str(P[k]))
	var by := _line(", ".join(who), 17, "500")
	_words = [big, small, by, shade]
	var tips: Array = cfg.get("tips", [])
	if tip_at < 0 or tip_at >= tips.size():
		tip_at = pick_tip(tips.size(), -1)
	if tip_at >= 0:                                           # DEMO-LOAD1: one tip on a soft dark band, so it reads over any painting
		var st := StyleBoxFlat.new()
		var B: Array = cfg.band
		st.bg_color = Color(B[0], B[1], B[2], B[3])
		st.set_corner_radius_all(12)
		st.content_margin_left = float(cfg.pad[0])
		st.content_margin_right = float(cfg.pad[0])
		st.content_margin_top = float(cfg.pad[1])
		st.content_margin_bottom = float(cfg.pad[1])
		_band = PanelContainer.new()
		_band.add_theme_stylebox_override("panel", st)
		_add(_band)
		_tip = _line(str(tips[tip_at]), int(cfg.tip_px), "500")
		_all.remove_child(_tip)
		_band.add_child(_tip)
		_band.resized.connect(func() -> void: _band.position = Vector2((_all.size.x - _band.size.x) * 0.5, _all.size.y - float(cfg.from_foot) - _band.size.y))
		_words.append(_band)
	var place := func() -> void:
		var S := _all.size
		var at := Vector2(0.5, 0.45) * S
		shade.position = Vector2(0, S.y - 130)
		shade.size = Vector2(S.x, 130)
		if pic != null:
			var p := pic.get_size()
			var whole := bool(P.get("whole", p.x < float(cfg.small_px) or p.x / p.y < float(cfg.tall_ratio)))
			var k := minf(S.x / p.x, S.y / p.y) if whole else maxf(S.x / p.x, S.y / p.y)
			art.size = p * k
			var keep: Array = P.get("keep", [0.5, 0.5])
			art.position = (S - art.size) * (Vector2(1.0, 0.5) if whole else Vector2(keep[0], keep[1]))
			var n: Array = P.get("name_at", [0.5, 0.2])
			at = Vector2(n[0], n[1]) * S
			if whole and art.position.x > big.get_minimum_size().x * 0.5:
				# tall: the picture moves in from the edge, and the name has the ground beside it
				art.position.x -= maxf(0.0, (art.position.x - big.get_minimum_size().x * 1.6) * 0.35)
				at = Vector2(maxf(art.position.x * 0.5, big.get_minimum_size().x * 0.5 + 24), S.y * 0.45)
		for l: Label in [big, small, by]:
			l.size = l.get_minimum_size()
		big.position = at - big.size * 0.5
		small.position = Vector2(at.x - small.size.x * 0.5, big.position.y + big.size.y - 4)
		by.position = Vector2(28, S.y - by.size.y - 20)
		if _band != null:
			_band.reset_size()
			_band.position = Vector2((S.x - _band.size.x) * 0.5, S.y - float(cfg.from_foot) - _band.size.y)
	_all.resized.connect(func() -> void: place.call_deferred())      # (the words know their size only once they are in the tree)


func _add(c: Control) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_all.add_child(c)


func _line(text: String, px: int, weight: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", CardKit.font(weight, true))
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", Color(cfg.ink[0], cfg.ink[1], cfg.ink[2]))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.add_theme_constant_override("shadow_outline_size", maxi(6, px / 6))
	_add(l)
	return l
