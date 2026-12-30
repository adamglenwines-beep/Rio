class_name PlaceHelp
extends Node
## PL1 (28 Dec 2026, Adam): three helps with the Build tool. Drawing, clicks and keys only; what may be chosen, what it costs and which are "the others" is PlaceRules. Numbers: data/place_help.json.
##   Level    a building that has levels: the row of numbered buttons over the tool bar, or the keys 1 to 5, choose the level it is placed at. Beside the building in hand small numbers say which one it is
##            and what it costs in all, and a thin frame shows how big it will be.
##   Arrows   thin green arrows from the building in hand to the nearest others of its kind in that town, whatever their level. One that is out of view: its arrow stops at the edge and says how far it is.
##   Visit    a right-click on a building's button in the Build menu: the camera goes to those of the town, one after another, and the one it looks at glows for a moment.
## Nothing in the Build tool's hand and nothing glowing: one comparison a frame.

var field
var _layer: CanvasLayer
var _face: Face
var tag: Tag
var list := []                            # what the arrows go to: [{"at", "s" or "h", "polys" (its outline on the ground)}]
var arrows := []                          # as they were last drawn: [{"from", "to", "far" (metres), "out" (its building is out of view)}]; for the tests too
var town := -1                            # whose they are
var _for := []                            # what the list was made for
var _look := 0.0
var parts := []                           # (the arrows, the tag)
var ms := 0.0                             # how long the last drawing took (for timings)
var _show := 1.0                          # 1 = plain to see, less while the pointer moves fast
var _was_at := Vector2.INF
var _ghost_was := {}
var _ghosts := 0
var _seen := []                           # what the last drawing was made from
var round_ := {}                          # the visit: {"kind", "tid", "stops", "n" (which one, from 0), "sig"}
var glow := {}                            # the one that glows: {"polys", "left" (seconds)}


func _init(field_ = null) -> void:
	field = field_
	name = "PlaceHelp"


## A new game or a load: as if it had just been made (it makes its drawing again when it is needed).
func forget() -> void:
	if _layer != null:
		_layer.queue_free()
	_layer = null
	_face = null
	tag = null
	list = []
	arrows = []
	town = -1
	_for = []
	_look = 0.0
	parts = []
	ms = 0.0
	_show = 1.0
	_was_at = Vector2.INF
	_ghost_was = {}
	_ghosts = 0
	_seen = []
	round_ = {}
	glow = {}


# ---------------------------------------------------------------- the level

## Is a building in hand whose level can be chosen?
func choosing() -> bool:
	return field.tool == "place" and PlaceRules.most(field.place_kind) > 1 and not (field.game_ui != null and field.game_ui.cards_open)


func pick(level: int) -> void:
	if not PlaceRules.pick(field.place_kind, level):
		return
	field._take_warn = {}                                      # (plots he had agreed to give up: it may be others now)
	field._ghost = {}
	if field._hover_ok:
		field._update_ghost()
	field._draw_preview()
	field._status()


func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed or e.echo or e.ctrl_pressed or e.meta_pressed or e.alt_pressed or not choosing():
		return
	var n: int = e.keycode - KEY_0 if e.keycode < KEY_KP_0 else e.keycode - KEY_KP_0
	if n < 1 or n > 9:
		return
	pick(n)                                                    # (a number it has no level for does nothing: the camera's own views on these keys wait until the building is placed)
	get_viewport().set_input_as_handled()


## The row over the tool bar: one button for each level, with its whole price (red: the town has too little of it).
func level_row(row: HBoxContainer) -> void:
	if not choosing():
		return
	var kind: String = field.place_kind
	var ui = field.game_ui
	var now := PlaceRules.picked(kind)
	var book := Towns.book()
	var looks := PlaceRules.looks(kind)
	if looks.is_empty():
		var head := GameUI.style_label(Label.new(), "quiet")
		head.text = str(PlaceRules.cfg.words.level)
		row.add_child(head)
	for lv in range(1, PlaceRules.most(kind) + 1):
		var no := PlaceRules.lacks(kind, lv, book)
		var called := "%s %d" % [str(PlaceRules.cfg.words.level), lv] if looks.is_empty() else str(looks[lv - 1].name).capitalize()
		var b: Button = ui._button(row, "", "%s (%d): %s" % [called, lv, PlaceRules.price_words(kind, lv)], pick.bind(lv))
		b.name = "Level_%d" % lv
		b.set_meta("lacks", no)
		GameUI.square_style(b, false, false)
		if lv == now:
			for state in ["normal", "hover", "pressed"]:
				var sb := b.get_theme_stylebox(state) as StyleBoxFlat
				sb.border_color = GameUI.col("accent")
				sb.set_border_width_all(3)
		if not looks.is_empty():                                   # SHR1: its picture; the price is the same for all and stands beside the building
			var face := TextureRect.new()
			face.texture = load(str(looks[lv - 1].pic))
			face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
			face.mouse_filter = Control.MOUSE_FILTER_IGNORE
			face.modulate.a = 1.0 if no.is_empty() else 0.5
			b.add_child(face)
			b.custom_minimum_size = Vector2(64.0, 64.0)
			continue
		var v := VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", 0)
		b.add_child(v)
		var l := GameUI.style_label(Label.new(), "heading" if lv == now else "text" if no.is_empty() else "quiet")
		l.text = str(lv)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not no.is_empty():
			l.modulate.a = 0.6
		v.add_child(l)
		var bits := HBoxContainer.new()
		bits.alignment = BoxContainer.ALIGNMENT_CENTER
		bits.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bits.add_theme_constant_override("separation", 3)
		v.add_child(bits)
		var P := PlaceRules.price(kind, lv)
		if P.is_empty():
			var w := GameUI.style_label(Label.new(), "quiet")
			w.text = str(GameUI.cfg.bar.free)
			w.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bits.add_child(w)
		for g in P:
			var pic := TextureRect.new()
			pic.texture = GameUI.icon(str(g))
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pic.custom_minimum_size = Vector2.ONE * float(GameUI.cfg.bar.badge)
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bits.add_child(pic)
			var n := GameUI.style_label(Label.new(), "text")
			n.text = str(int(P[g]))
			n.add_theme_font_size_override("font_size", int(GameUI.cfg.bar.card_text))
			n.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if no.has(g):
				n.add_theme_color_override("font_color", GameUI.col("problem"))
			bits.add_child(n)
		b.custom_minimum_size = Vector2(maxf(64.0, bits.get_combined_minimum_size().x + 16.0), 52.0)


# ---------------------------------------------------------------- the visit

## Each card of the Build menu, when it is made: it listens to the right button, and says how far the round of its kind has come.
func on_card(b: Button, kind: String) -> void:
	PlaceRules.ready()
	b.tooltip_text += "\n" + str(PlaceRules.cfg.words.tip)
	b.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
			visit(kind, b))
	if str(round_.get("kind", "")) == kind and int(round_.tid) == Towns.active:
		_badge(b)


## The next one of this kind in the town of the top bar; round and round.
func visit(kind: String, b: Button = null) -> void:
	var tid := Towns.active
	var all := PlaceRules.others(field.services, field.plots.houses, kind, tid)
	var sig := hash(all.map(func(o): return o.at))
	if str(round_.get("kind", "")) != kind or int(round_.tid) != tid or int(round_.sig) != sig:
		var from: Vector3 = field.cam.target
		round_ = {"kind": kind, "tid": tid, "sig": sig, "stops": PlaceRules.tour(all, Vector2(from.x, from.z)), "n": -1}
	if b != null:
		for c in b.get_parent().get_children():                    # (only the one he clicks says a number)
			if c != b and c.has_node("Visit"):
				c.get_node("Visit").visible = false
	if all.is_empty():
		glow = {}
		_badge(b)
		_shake(b)
		return
	round_.n = (int(round_.n) + 1) % all.size()
	var o: Dictionary = round_.stops[round_.n]
	field.cam.dist = minf(float(field.cam.dist), float(PlaceRules.cfg.visit.from_at_most))
	if field.jump_to.is_valid():
		field.jump_to.call(o.at)
	glow = {"polys": _polys(o), "left": float(PlaceRules.cfg.visit.seconds), "at": o.at}
	_badge(b)


func _badge(b: Button) -> void:
	if b == null:
		return
	var p := b.get_node_or_null("Visit") as PanelContainer
	if p == null:
		p = PanelContainer.new()
		p.name = "Visit"
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := GameUI.panel_style(true)
		sb.set_content_margin_all(2)
		sb.content_margin_left = 6
		sb.content_margin_right = 6
		p.add_theme_stylebox_override("panel", sb)
		p.position = Vector2(4, 4)
		var l := GameUI.style_label(Label.new(), "heading")
		l.name = "N"
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(l)
		b.add_child(p)
	var all: int = (round_.stops as Array).size()
	(p.get_node("N") as Label).text = "0" if all == 0 else str(PlaceRules.cfg.words.of) % [int(round_.n) + 1, all]
	p.visible = true
	p.reset_size()


func _shake(b: Button) -> void:
	if b == null:
		return
	b.pivot_offset = b.size * 0.5
	var t := b.create_tween()
	for k in 5:
		t.tween_property(b, "rotation", [0.05, -0.05, 0.04, -0.03, 0.0][k], float(PlaceRules.cfg.visit.shake_s) / 5.0)


# ---------------------------------------------------------------- every frame

func _process(delta: float) -> void:
	var placing: bool = field.tool == "place"
	if not placing and glow.is_empty():
		if _layer != null and _layer.visible:
			_layer.visible = false
			round_ = {}
			list = []
			arrows = []
			_for = []
		return
	var ui = field.game_ui
	if _layer == null:
		_make()
	_layer.visible = ui != null and not ui.hidden
	if not _layer.visible:
		return
	var cam: Camera3D = field.get_viewport().get_camera_3d()
	if not glow.is_empty():
		glow.left = float(glow.left) - minf(delta, 0.1)          # (a slow picture does not swallow it)
		if glow.left <= 0.0:
			glow = {}
	var held: bool = placing and not ui.cards_open and field._hover_ok and bool(PlaceRules.cfg.arrows.on) and not _begun()
	var at: Vector2 = field._ghost.at if not field._ghost.is_empty() else field._hover
	if held:
		_look -= delta
		_find(at)
	elif not list.is_empty():
		list = []
		_for = []
	var A: Dictionary = PlaceRules.cfg.arrows                  # while the pointer moves fast they fade
	var m: Vector2 = field._mouse_at
	var v := _was_at.distance_to(m) / maxf(delta, 0.001) if _was_at != Vector2.INF else 0.0
	_was_at = m
	var want := lerpf(1.0, float(A.faint), clampf((v - float(A.fast)) / (float(A.gone) - float(A.fast)), 0.0, 1.0))
	_show = lerpf(_show, want, 1.0 - exp(-float(A.ease) * delta))
	if absf(_show - want) < 0.01:
		_show = want
	if not is_same(_ghost_was, field._ghost):                  # (worked out anew: another dictionary)
		_ghost_was = field._ghost
		_ghosts += 1
	var now := [cam.global_transform, at, _show, _ghosts, list.size(), _for, held, glow.get("left", 0.0), Towns.book().purse]
	if now != _seen:                                           # (nothing moved: the drawing stands as it is)
		_seen = now
		_face.queue_redraw()


## Has he begun to draw a pier, a quay, a breakwall or a piazzetta? Then the arrows are done with.
func _begun() -> bool:
	return not (field.pier_pts.is_empty() and field.wall_pts.is_empty() and field.pz_pts.is_empty()) or field.quays().drawing() and not (field.quays().pts as Array).is_empty()


## The nearest others, looked for again when the pointer has gone some way or something was built.
func _find(at: Vector2) -> void:
	var kind: String = field.place_kind
	var tid := int(field._ghost.get("town", -1))
	if tid < 0:
		tid = Towns.nearest_id(at, field.services)
	if not _for.is_empty() and _look > 0.0 and _for[0] == kind and _for[1] == tid and _for[2] == field.services.size() and (_for[3] as Vector2).distance_to(at) < 2.0:
		return
	_look = 0.5
	_for = [kind, tid, field.services.size(), at]
	town = tid
	list = [] if tid < 0 or Towns.is_well(kind) else PlaceRules.nearest(PlaceRules.others(field.services, field.plots.houses, kind, tid), at, int(PlaceRules.cfg.arrows.most))
	for o in list:
		o["polys"] = _polys(o)


## A building's outline on the ground, as points in the world.
func _polys(o: Dictionary) -> Array:
	var flat := []
	if o.has("h"):
		flat = [field.whole_outline(o.h)]
	else:
		var s: Dictionary = o.s
		match str(s.kind):
			"quay" when s.has("poly"): flat = [s.poly]
			"breakwall" when s.has("pts"): flat = Breakwall.shapes(s.pts)
			"pier", "dock": flat = Piers.shapes(Piers.line_of(s, PlotField.dock_length() - Piers.head()))
			_: flat = [PlotField.service_solid(s)]
	return flat.map(func(q): return _up(q, float((o.get("s", {}) as Dictionary).get("y", -99.0))))


func _up(q, least: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var deck := float(PlotField.harbour_cfg().deck_above_water)
	for p: Vector2 in q:
		var h: float = field.height(p.x, p.y)
		out.append(Vector3(p.x, maxf(h if h > 0.0 else deck, least) + 0.2, p.y))
	return out


## The frame of the building in hand: [its corners on the ground, how high it is], or [] for a kind without levels.
func frame() -> Array:
	var g: Dictionary = field._ghost
	if g.has("title"):                                         # YARD1: with a plot of its own: also what has no levels
		var high := PropKit.size(str(Households.cfg.services[str(g.kind)].props[0].prop)).y
		if PlaceRules.cfg.size.has(str(g.kind)):
			high = float(PlaceRules.cfg.size[str(g.kind)].high[PlaceRules.picked(str(g.kind)) - 1])
		return [_up(PlotField.service_solid(g), float(g.get("deck_y", -99.0))), high]
	if g.is_empty() or not choosing() or not PlaceRules.cfg.size.has(str(g.kind)):
		return []
	var S: Dictionary = PlaceRules.cfg.size[str(g.kind)]
	var lv := PlaceRules.picked(str(g.kind)) - 1
	var q: Array = []
	if S.has("sides"):
		if not g.has("way"):
			return []
		var d: Vector2 = (g.way as Vector2).normalized()
		var e := d.orthogonal() * float(S.sides[lv][0])
		var a: Vector2 = (g.at as Vector2) + d * float(S.sides[lv][1])
		var b: Vector2 = (g.at as Vector2) + d * float(S.sides[lv][2])
		q = [a - e, a + e, b + e, b - e]
	else:
		q = PlotField.service_solid(g)
	return [_up(q, float(g.get("deck_y", -99.0))), float(S.high[lv])]


func _make() -> void:
	PlaceRules.ready()
	_layer = CanvasLayer.new()
	_layer.layer = 0                                           # under the bars and the cards
	_face = Face.new()
	_face.help = self
	_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_face)
	tag = Tag.new()
	tag.name = "Tag"
	tag.visible = false
	_layer.add_child(tag)
	add_child(_layer)


# ---------------------------------------------------------------- what is drawn

class Face extends Control:
	var help
	var cam: Camera3D

	static func _col(c: Array, a := 1.0) -> Color:
		return Color(c[0], c[1], c[2], float(c[3]) * a)

	## Points of the world on the screen; [] if one of them lies behind the camera.
	func _px(q: PackedVector3Array) -> PackedVector2Array:
		var out := PackedVector2Array()
		for p in q:
			if cam.is_position_behind(p):
				return PackedVector2Array()
			out.append(cam.unproject_position(p))
		return out

	func _draw() -> void:
		cam = get_viewport().get_camera_3d()
		if cam == null:
			return
		var t0 := Time.get_ticks_usec()
		var C := PlaceRules.cfg
		if not help.glow.is_empty():
			var t := 1.0 - float(help.glow.left) / float(C.visit.seconds)
			var beat := 0.35 + 0.65 * absf(sin(t * PI * float(C.visit.beats)))
			_glow(help.glow.polys, _col(C.visit.colour, beat * minf(1.0, (1.0 - t) * 4.0)), 2.0)
		var t1 := Time.get_ticks_usec()
		_arrows()
		var t2 := Time.get_ticks_usec()
		_tag()
		help.parts = [(t2 - t1) / 1000.0, (Time.get_ticks_usec() - t2) / 1000.0]
		help.ms = (Time.get_ticks_usec() - t0) / 1000.0

	func _glow(polys: Array, c: Color, big := 1.0) -> void:
		for q in polys:
			var p := _px(q)
			if p.size() < 3:
				continue
			p.append(p[0])
			for w in [[11.0, 0.12], [6.5, 0.2], [2.2, 0.9]]:
				draw_polyline(p, Color(c.r, c.g, c.b, c.a * float(w[1])), float(w[0]) * big, true)

	func _arrows() -> void:
		var A: Dictionary = PlaceRules.cfg.arrows
		help.arrows = []
		if help.list.is_empty():
			return
		var f = help.field
		var here: Vector2 = f._hover
		var mine := PackedVector2Array()                         # the ground of the building in hand: the arrows begin outside it
		if not f._ghost.is_empty():
			var sq := PlotField.service_solid(f._ghost)
			here = Vector2.ZERO
			for p: Vector2 in sq:
				here += p / float(sq.size())
			mine = _px(help._up(sq, float(f._ghost.get("deck_y", -99.0))))
		var w := _px(help._up([here], float(f._ghost.get("deck_y", -99.0))))
		if w.is_empty():
			return
		var from := w[0]
		var low := size.y - float(A.edge[2])                     # above the bar and the row over it
		var strip: Control = f.game_ui.strip
		if strip != null and strip.visible:
			low = minf(low, strip.get_global_rect().position.y - 12.0)
		var see := Rect2(Vector2(float(A.edge[1]), float(A.edge[0])), Vector2(size.x - float(A.edge[1]) * 2.0, low - float(A.edge[0])))
		if not see.has_point(from):
			return
		var c := _col(A.colour, help._show)
		var font := get_theme_default_font()
		var dashes := PackedVector2Array()                       # (all of them in one go, not dash by dash: that was slower)
		var heads := []
		var far_ones := []
		for o in help.list:
			var p3: Vector3 = help._up([o.at], -99.0)[0]
			var far: float = (o.at as Vector2).distance_to(here)
			var to := cam.unproject_position(p3)
			var behind := cam.is_position_behind(p3)
			if behind:                                             # (the picture of what lies behind is upside down)
				to = from - (to - from).normalized() * 9999.0
			var out := behind or not see.has_point(to)
			if out:
				to = _edge(from, to, see)
			else:
				_glow(o.polys, _col(A.glow, help._show))
			var d := (to - from).normalized()
			var a := from + d * float(A.start)
			for k in mine.size():
				var x = Geometry2D.segment_intersects_segment(from, from + d * 4000.0, mine[k], mine[(k + 1) % mine.size()])
				if x != null:
					a = (x as Vector2) + d * 10.0
			var b := to - d * (float(A.stop) if not out else 0.0)
			help.arrows.append({"from": a, "to": b, "far": far, "out": out})
			if (b - a).dot(d) < float(A.head) * 1.5:                # (it stands right beside: no room for an arrow, and no need)
				continue
			var tip := float(A.head)
			var s := d.orthogonal() * tip * 0.42
			var e := b - d * tip
			var dash := float(A.dash)
			var go := 0.0
			while go < a.distance_to(e):
				dashes.append(a + d * go)
				dashes.append(a + d * minf(go + dash, a.distance_to(e)))
				go += dash * 2.0
			heads.append(PackedVector2Array([b, e + s, e - s]))
			if out:
				var t: String = str(PlaceRules.cfg.words.metres) % int(round(far / 5.0) * 5.0)
				var wide := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(A.font)).x
				var q := b - d * (tip + 22.0) + d.orthogonal() * (wide * 0.5 * absf(d.y) + 14.0) * (1.0 if d.x >= 0.0 else -1.0)
				q.x = clampf(q.x, wide * 0.5 + 6.0, size.x - wide * 0.5 - 6.0)
				far_ones.append([q + Vector2(-wide * 0.5, 6.0), t])
		if dashes.is_empty():
			return
		draw_multiline(dashes, Color(0.05, 0.1, 0.05, c.a * 0.45), float(A.wide) + 2.0)
		draw_multiline(dashes, c, float(A.wide))
		for h in heads:
			draw_colored_polygon(h, c)
		for t in far_ones:
			draw_string_outline(font, t[0], t[1], HORIZONTAL_ALIGNMENT_LEFT, -1, int(A.font), 5, Color(0.05, 0.1, 0.05, 0.75 * help._show))
			draw_string(font, t[0], t[1], HORIZONTAL_ALIGNMENT_LEFT, -1, int(A.font), Color(0.85, 1.0, 0.85, help._show))

	## Where the way from a point inside the frame to one outside it goes through the frame.
	func _edge(from: Vector2, to: Vector2, r: Rect2) -> Vector2:
		var d := to - from
		var t := 1.0
		if d.x != 0.0:
			t = minf(t, ((r.end.x if d.x > 0.0 else r.position.x) - from.x) / d.x)
		if d.y != 0.0:
			t = minf(t, ((r.end.y if d.y > 0.0 else r.position.y) - from.y) / d.y)
		return from + d * maxf(t, 0.0)

	## The frame of the building in hand, and beside it its level and its price.
	func _tag() -> void:
		var F: Array = help.frame()
		if F.is_empty():
			help.tag.visible = false
			return
		var f = help.field
		var kind: String = f.place_kind
		var low := _px(F[0])
		var up := PackedVector3Array()
		var top := -INF
		for p: Vector3 in F[0]:
			top = maxf(top, p.y)
		for p: Vector3 in F[0]:
			up.append(Vector3(p.x, top + float(F[1]), p.z))
		var high := _px(up)
		if low.is_empty() or high.is_empty():
			help.tag.visible = false
			return
		var c := Color(0.75, 1.0, 0.75, 0.75) if str(f._ghost.why) == "" else Color(1.0, 0.65, 0.6, 0.75)
		for k in high.size():
			draw_line(low[k], high[k], c, 1.6, true)
			draw_line(high[k], high[(k + 1) % high.size()], c, 1.6, true)
			draw_line(low[k], low[(k + 1) % low.size()], c, 1.6, true)
		var box := Rect2(low[0], Vector2.ZERO)
		for p in low + high:
			box = box.expand(p)
		var tag: Tag = help.tag
		tag.look(f, kind)
		var at := Vector2(box.end.x + float(PlaceRules.cfg.tag.away), box.get_center().y - tag.size.y * 0.5)
		if at.x + tag.size.x > size.x - 8.0:
			at.x = box.position.x - float(PlaceRules.cfg.tag.away) - tag.size.x
		tag.position = at.clamp(Vector2(8.0, 60.0), Vector2(maxf(8.0, size.x - tag.size.x - 8.0), maxf(60.0, size.y - tag.size.y - 190.0)))
		tag.visible = true


## The small plate beside the building in hand: its levels and the whole price. Drawn anew only when one of them changes; else it is only moved.
class Tag extends Control:
	var kind := ""
	var book := {}
	var foot := 0
	var more := {}                            # YARD1: what its plot costs, and how large that is, in words
	var title := ""
	var _key := []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func look(f, kind_: String) -> void:
		var tid := int(f._ghost.get("town", -1))
		book = Towns.book(tid if tid >= 0 else Towns.active)
		kind = kind_
		foot = int(f._ghost.get("footing", 0))
		more = f._ghost.get("more", {})
		title = str(f._ghost.get("title", ""))
		var key := [kind, PlaceRules.picked(kind), foot, book.id, book.purse, book.stock.get("stone", 0), book.stock.get("wood", 0), book.stock.get("lime", 0), more, title]
		if key == _key:
			return
		_key = key
		var T: Dictionary = PlaceRules.cfg.tag
		var P := _price()
		var wide := _wide(str(GameUI.cfg.bar.free)) if P.is_empty() else -10.0
		for g in P:
			wide += float(T.icon) + 14.0 + _wide(str(int(P[g])))
		var top := _levels() * (_side() + float(T.gap)) - float(T.gap)
		if title != "":
			top += _wide(title) + 10.0
		size = Vector2(maxf(top, wide) + 16.0, _side() + float(T.icon) + 22.0)
		queue_redraw()

	func _levels() -> int:
		return PlaceRules.most(kind) if PlaceRules.most(kind) > 1 or title == "" else 0

	## The whole price: the building at its level, and (YARD1) the ground it gets with it.
	func _price() -> Dictionary:
		var P := PlaceRules.price(kind, PlaceRules.picked(kind), foot)
		if more.is_empty():
			return P
		P = P.duplicate()
		for g in more:
			if int(more[g]) > 0:
				P[g] = int(P.get(g, 0)) + int(more[g])
		return P

	## SHR1: a square with a picture in it is larger.
	func _side() -> float:
		return float(PlaceRules.cfg.tag.side if PlaceRules.looks(kind).is_empty() else PlaceRules.cfg.tag.side_look)

	func _wide(t: String) -> float:
		return get_theme_default_font().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(PlaceRules.cfg.tag.price_font)).x

	func _draw() -> void:
		var T: Dictionary = PlaceRules.cfg.tag
		var now := PlaceRules.picked(kind)
		var side := _side()
		var looks := PlaceRules.looks(kind)
		var font := get_theme_default_font()
		draw_style_box(DeliverView.box(DeliverView.panel(), 7), Rect2(Vector2.ZERO, size))
		if title != "":
			draw_string(font, Vector2(8.0 + _levels() * (side + float(T.gap)), 8.0 + side * 0.5 + 6.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, int(T.price_font), GameUI.col("text"))
		for lv in range(1, _levels() + 1):
			var r := Rect2(Vector2(8.0 + (lv - 1) * (side + float(T.gap)), 8.0), Vector2(side, side))
			var can: bool = PlaceRules.lacks(kind, lv, book, foot).is_empty()
			var lit := lv == now
			draw_style_box(DeliverView.box(GameUI.col("accent") if lit else GameUI.col("raised"), 5), r)
			if not looks.is_empty():
				draw_texture_rect(load(str(looks[lv - 1].pic)), r.grow(-3.0), false, Color(1, 1, 1, 1.0 if can else 0.45))
				continue
			draw_string(font, Vector2(r.position.x, r.position.y + side * 0.5 + 6.0), str(lv), HORIZONTAL_ALIGNMENT_CENTER, side, int(T.font), GameUI.col("panel") if lit else GameUI.col("text", 1.0 if can else 0.4))
		var P := _price()
		var no := PlaceRules.lacks(kind, now, book, foot) if more.is_empty() else P.keys().filter(func(g): return int(P[g]) > PlaceRules.held(book, str(g)))
		var x := 8.0
		var y := side + 14.0
		var line := y + float(T.icon) * 0.5 + 6.0
		if P.is_empty():
			draw_string(font, Vector2(x, line), str(GameUI.cfg.bar.free), HORIZONTAL_ALIGNMENT_LEFT, -1, int(T.price_font), GameUI.col("quiet"))
		for g in P:
			var pic := GameUI.icon(str(g))
			if pic != null:
				draw_texture_rect(pic, DeliverView.Tile._fit(pic, Rect2(x, y, float(T.icon), float(T.icon))), false)
			x += float(T.icon) + 4.0
			var t := str(int(P[g]))
			draw_string(font, Vector2(x, line), t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(T.price_font), GameUI.col("problem") if no.has(g) else GameUI.col("text"))
			x += _wide(t) + 10.0
