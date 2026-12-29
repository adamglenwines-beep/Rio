class_name SideCard
extends Control
## UI3 (28 Dec 2026): a narrow dark card at the left of the screen with a box beside it: what the house card (home_card.gd) is made on, and meant for the
## store house card too (UI4). Drawing only.
## The box beside it opens on pointing at something and stays, so that its buttons can be used, until something else is pointed at or the mouse goes back to
## the town. Opened by a click it stays until the next click. While it is open an arc may lead from the building to a place in the town.
## Sizes: data/cards.json side.

var f                                   # the PlotField
var card: PanelContainer
var column: VBoxContainer               # what is under the head
var side: PanelContainer = null         # the box beside the card, or null
var side_id := ""                       # what it tells about
var pinned := false                     # opened by a click
var places := []                        # where the arcs go: [{"at": Vector3, "words", "bad": bool}]
var outline := PackedVector3Array()     # corners of the building: the line round it
var start := Vector3.ZERO               # where the arcs begin
var _points := {}                       # id -> {"c": Control, "fill": Callable, "wide"}
var _wanted := ""
var _wanted_t := 0.0
var _away := 0.0
var _over_there := false                # FIX1: the box stands on the other side of the building: the way across to it counts as being on it
var _arcs: Control
var _mouse := Vector2.ZERO              # where it was seen last


static func S() -> Dictionary:
	CardKit.ready()
	return CardKit.cfg.side


func begin(field) -> void:
	f = field
	_mouse = field.get_viewport().get_mouse_position()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arcs = Control.new()
	_arcs.name = "Arcs"
	_arcs.top_level = true                                      # over the town, under every card and button
	_arcs.z_index = -1
	_arcs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arcs.draw.connect(_draw_arcs)
	add_child(_arcs)


## The card made anew: its head and an empty column. What was open beside it is opened again by filled().
func fresh(title: String, beside: String, under: String, close: Callable) -> void:
	_points = {}
	if card != null:
		remove_child(card)
		card.queue_free()
	card = PanelContainer.new()
	card.name = "Card"
	var g := CardKit.box_style("glass")
	g.shadow_color = Color(0, 0, 0, 0.4)
	g.shadow_size = 18
	g.shadow_offset = Vector2(0, 8)
	card.add_theme_stylebox_override("panel", g)
	card.custom_minimum_size.x = float(S().width)
	add_child(card)
	column = CardKit.column(card, 0)
	column.name = "Column"
	CardKit.head_two(column, title, beside, under, close, float(S().width))


## After the card has been filled: its size, and the box beside it once more.
func filled() -> void:
	card.reset_size()
	custom_minimum_size = card.size
	size = card.size
	if side_id == "":
		return
	if _points.has(side_id):
		_show(side_id)
	else:
		close_side()


## A heading on its brown band, with the card's margins.
func part(text: String, name := "") -> void:
	var m := margin(column, float(S().pad), 8.0, 3.0)
	var b := CardKit.band(m, text)
	if name != "":
		b.name = name


static func margin(parent: Node, sides: float, top := 0.0, bottom := 0.0) -> MarginContainer:
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for s in [["left", sides], ["right", sides], ["top", top], ["bottom", bottom]]:
		m.add_theme_constant_override("margin_" + str(s[0]), int(s[1]))
	parent.add_child(m)
	return m


# ---- the box beside the card ----

## Pointing at `c` opens the box `id`; fill(v: VBoxContainer) puts its lines in then, never before. `click`: a click keeps it open.
func point(c: Control, id: String, fill: Callable, wide := 0.0, click := true) -> void:
	_points[id] = {"c": c, "fill": fill, "wide": wide if wide > 0.0 else float(S().side)}
	c.set_meta(&"side", id)
	c.mouse_entered.connect(func() -> void:
		if pinned and side_id != "":
			return
		_wanted = id
		_wanted_t = 0.0 if side == null else float(S().turn_s))    # (on the way to the open box one crosses other lines)
	c.mouse_exited.connect(func() -> void:
		if _wanted == id:
			_wanted = "")
	if click and c is Button:
		(c as Button).pressed.connect(func() -> void: open_side(id, not (pinned and side_id == id)))


## Another page in the same box, which no pointing opens (the list of works).
func page(id: String, c: Control, fill: Callable, wide := 0.0) -> void:
	_points[id] = {"c": c, "fill": fill, "wide": wide if wide > 0.0 else float(S().side)}


func open_side(id: String, stay := false) -> void:
	if not _points.has(id):
		return
	pinned = stay
	_wanted = ""
	_away = 0.0
	_show(id)


func close_side() -> void:
	side_id = ""
	pinned = false
	places = []
	if side != null:
		side.visible = false
		side.name = "SideGone"
		side.queue_free()
		side = null


## The same box with what is true now.
func again() -> void:
	if side_id != "" and _points.has(side_id):
		_show(side_id)


func _show(id: String) -> void:
	var stay := pinned
	# FIX1: filled anew under the mouse, or while it is kept open: it stays where it is (the view may still be moving, and it jumped to the other side of the building just when one clicked in it)
	var held := side.position if side != null and side_id == id and (pinned or side.get_global_rect().has_point(_mouse)) else Vector2.INF
	var there := _over_there
	close_side()
	pinned = stay
	side_id = id
	var P: Dictionary = _points[id]
	side = PanelContainer.new()
	side.name = "Side"
	side.set_meta(&"of", id)
	var s := CardKit.box_style("box", "gold" if pinned else "edge", 1, 0)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 12
	s.content_margin_bottom = 14
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 14
	side.add_theme_stylebox_override("panel", s)
	side.custom_minimum_size.x = float(P.wide)
	add_child(side)
	var v := CardKit.column(side, 2)
	v.name = "Lines"
	f.when_known("side", (P.fill as Callable).bind(v), again)      # (tool stops)
	if v.get_child_count() == 0:
		close_side()
		return
	_place_side()
	if held != Vector2.INF:
		var view := get_viewport().get_visible_rect().size.y - global_position.y
		side.position = Vector2(held.x, clampf(held.y, minf(0.0, view - 6.0 - side.size.y), maxf(0.0, view - 6.0 - side.size.y)))
		_over_there = there


## Beside what it tells about: its top at that line's top, on the screen, and above the tools where it can be.
func _place_side() -> void:
	if side == null or not _points.has(side_id):
		return
	side.reset_size()
	var c: Control = _points[side_id].c
	var y := 0.0
	if is_instance_valid(c) and c.is_inside_tree():
		y = c.global_position.y - global_position.y - 12.0
	var view := get_viewport().get_visible_rect().size.y - global_position.y
	var low := view - float(S().foot)
	y = minf(y, maxf(low - side.size.y, 0.0))
	y = clampf(y, minf(0.0, view - 6.0 - side.size.y), maxf(0.0, view - 6.0 - side.size.y))
	side.position = Vector2(card.size.x + float(S().gap), y).round()
	_step_aside(low)


## FIX1: the box never lies over the building it tells about: a little higher or lower where that is enough (it still touches its line's height, so that the mouse goes straight across), else on the building's other side.
## Where neither has room it stays.
func _step_aside(low: float) -> void:
	_over_there = false
	var on := on_screen()
	if on.size == Vector2.ZERO:
		return
	var gap := float(S().gap)
	var now := Rect2(global_position + side.position, side.size)
	if now.intersection(on).get_area() <= on.get_area() * float(S().cover):
		return
	var c: Control = _points[side_id].c
	var line := c.get_global_rect().get_center().y if is_instance_valid(c) and c.is_inside_tree() else now.position.y
	var best := INF
	for y in [on.position.y - gap - now.size.y, on.end.y + gap]:
		if y >= global_position.y and y + now.size.y <= global_position.y + low and line > y + 10.0 and line < y + now.size.y - 10.0 and absf(y - now.position.y) < absf(best - now.position.y):
			best = y
	if best < INF:
		side.position.y = roundf(best - global_position.y)
	elif on.end.x + gap + now.size.x <= get_viewport().get_visible_rect().size.x - 6.0:
		side.position.x = roundf(on.end.x + gap - global_position.x)
		_over_there = true


## Where the building stands in the picture (its outline); no size = it is not to be seen.
func on_screen() -> Rect2:
	var r := Rect2()
	if f == null or f.cam == null or outline.is_empty():
		return r
	for i in outline.size():
		if f.cam.is_position_behind(outline[i]):
			return Rect2()
		var q: Vector2 = f.cam.unproject_position(outline[i])
		r = Rect2(q, Vector2.ZERO) if i == 0 else r.expand(q)
	return r.intersection(get_viewport().get_visible_rect())


## A heading of the box, with a line under it; `right` = the names of the columns at its right.
static func title(v: VBoxContainer, text: String, colour := "ink", right := []) -> void:
	var h := CardKit.row(v, 0)
	h.name = "Title"
	CardKit.label(h, text, 21, "800", colour)
	CardKit.spacer(h)
	for r in right:
		var l := CardKit.label(h, str(r), 18, "700", "quiet")
		l.custom_minimum_size.x = 56
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var m := margin(v, 0.0, 4.0, 4.0)
	CardKit.rule(m, true)


# ---- while it is open ----

func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse = event.position


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		_wanted = ""
		return
	if _wanted != "":
		_wanted_t -= delta
		if _wanted_t <= 0.0 and (side_id != _wanted):
			open_side(_wanted)
		elif _wanted_t <= 0.0:
			_wanted = ""
	if side != null and not pinned:
		var m := _mouse
		var on := card.get_global_rect().merge(side.get_global_rect()).has_point(m) and (_over_there or card.get_global_rect().grow(4.0).has_point(m) or side.get_global_rect().grow_individual(float(S().gap) + 4.0, 4.0, 4.0, 4.0).has_point(m))
		_away = 0.0 if on else _away + delta
		if _away > float(S().away_s):
			close_side()
	_arcs.size = get_viewport().get_visible_rect().size
	_arcs.queue_redraw()


# ---- the building and its ways, over the town ----

func _draw_arcs() -> void:
	var cam: Camera3D = f.cam
	if cam == null:
		return
	var gold := CardKit.col("gold")
	var pts := PackedVector2Array()
	for p in outline:
		if cam.is_position_behind(p):
			return
		pts.append(cam.unproject_position(p))
	if pts.size() >= 3:
		var hull := Geometry2D.convex_hull(pts)
		_arcs.draw_colored_polygon(hull, Color(gold, 0.10))
		_arcs.draw_polyline(hull, gold, 3.0, true)
	for w in places:
		if cam.is_position_behind(w.at) or cam.is_position_behind(start):
			continue
		var a := cam.unproject_position(start)
		var z := cam.unproject_position(w.at)
		var c := CardKit.col("bad") if bool(w.get("bad", false)) else gold
		var top := Vector2((a.x + z.x) * 0.5, minf(a.y, z.y) - clampf(a.distance_to(z) * 0.45, 40.0, 230.0))
		var line := PackedVector2Array()
		for i in 33:
			line.append(a.bezier_interpolate(a.lerp(top, 0.667), z.lerp(top, 0.667), z, i / 32.0))
		_arcs.draw_polyline(line, Color(CardKit.col("glass"), 0.45), 9.0, true)
		_arcs.draw_polyline(line, c, 4.0, true)
		_arcs.draw_set_transform(z, 0.0, Vector2(1.0, 0.6))
		_arcs.draw_circle(Vector2.ZERO, 34.0, Color(c, 0.2))
		_arcs.draw_arc(Vector2.ZERO, 34.0, 0.0, TAU, 40, c, 4.0, true)
		_arcs.draw_set_transform(Vector2.ZERO)
		var t := str(w.get("words", ""))
		if t != "":
			var fn := CardKit.font("700")
			var wide := fn.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
			var r := Rect2(z + Vector2(30.0, -52.0), Vector2(wide + 20.0, 28.0))
			_arcs.draw_rect(r, CardKit.col("plate"))
			_arcs.draw_string(fn, r.position + Vector2(10.0, 21.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, c)
