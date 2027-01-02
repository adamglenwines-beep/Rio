class_name HintView
extends Control
## HELP1 (30 Dec 2026): a hint on the screen: a small pale note with a picture and a few words, and a short arrow to the thing itself. One at a time. Which one and when it is over: hints.gd, data/hints.json.
## It looks for room beside its thing, clear of every button, card, message and map sign, and is not shown while there is none. It takes one click, on itself: then it is gone for good. It never moves the camera.

var ui                                                         # GameUI
var now := ""                                                  # the hint that is up ("" = none)
var step := ""
var N := {}                                                    # its need, as Hints.needs gives it
var still := 0.0                                               # seconds he has not got on
var played := 0.0
var knows := false                                             # the mouse has rested on something, and it explained itself
var log := []                                                  # [[seconds of play, "comes" / "goes" / "clicked away", id, step]], for the tests
var plate: PanelContainer
var ring: Panel                                                # round the button it means, over everything, and no click stops at it
var _sig := ""
var _tick := 0.0
var _gone := 0.0                                               # seconds since it was last needed
var _pause := 0.0
var _hid := 0.0                                                # seconds there was no room for it
var _rest := 0.0
var _off := 0.0                          # seconds in which the note lets clicks through
var _pressed := false
var _clicked := false
var _tipped := false
var _rest_at := Vector2(-1, -1)
var _busy := []                                                # the rectangles that must stay free
var _modal := false
var _way := -1                                                 # which side it stands on: it stays there while it can
var _tip := Vector2.INF                                        # the arrow's point
var _ring := Rect2()                                           # round the button it means
var _mark = null                                               # of several spots that would do: the one it shows
var _drawn := ""


func _init() -> void:
	name = "Hint"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	ring = Panel.new()
	ring.name = "HintRing"
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.visible = false
	visibility_changed.connect(func() -> void: ring.visible = visible and _ring.has_area())


func forget() -> void:
	now = ""
	step = ""
	N = {}
	still = 0.0
	played = 0.0
	knows = false
	log = []
	_sig = ""
	_gone = 0.0
	_pause = 0.0
	_hid = 0.0
	_busy = []
	visible = false


func _process(delta: float) -> void:
	if not Hints.live() or ui == null or ui.field == null or ui.hidden:
		visible = false
		return
	var d := minf(delta, 0.5)
	still += d
	played += d
	_pause = maxf(0.0, _pause - d)
	_mouse(d)
	_tick += d
	if _tick >= (0.1 if _off > 0.0 else 0.25):
		_look(_tick)
		_tick = 0.0
	_place()


## Does he know that things explain themselves? The mouse lay still on something that has a tip, or on a number of the top bar.
func _mouse(d: float) -> void:
	var at := get_viewport().get_mouse_position()
	if at.distance_to(_rest_at) >= 1.0:
		_rest = 0.0
		_clicked = false
	_rest_at = at
	var press := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if press and not _pressed and get_viewport().gui_get_hovered_control() == null:
		still += float(Hints.cfg.click_s)                      # a click on the ground: if it does something, `still` begins anew at the next look; if not, he is stuck the sooner
	_pressed = press
	if press and get_viewport().gui_get_hovered_control() != plate:   # (he clicks on something else, perhaps at once on the next spot: the note is not in his way meanwhile, and is looked at sooner)
		_off = 0.5
	_off = maxf(0.0, _off - d)
	if plate != null:
		plate.mouse_filter = MOUSE_FILTER_IGNORE if _off > 0.0 else MOUSE_FILTER_PASS
	_clicked = _clicked or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)   # (after a click Godot shows no tip until the mouse moves: that it lies there says nothing)
	_rest = 0.0 if _clicked else _rest + d
	if _rest >= float(Hints.cfg.rest_s) and not knows:
		var c := get_viewport().gui_get_hovered_control()
		knows = ui.hover_panel.visible or c != null and c != plate and c.tooltip_text != ""
	var over := get_viewport().gui_get_hovered_control() if _rest > 0.4 else null
	_tipped = over != null and over != plate and over.tooltip_text != ""   # (its own words stand there now, perhaps where the hint does)


# ---------------------------------------------------------------- which one

func _look(d: float) -> void:
	var f = ui.field
	var sig := str([f.services.size(), f.plots.paths.size(), f.drawing.size(), PlotDraw.version, PlotDraw.drawing.size(), Play.approved.size(), Uses.choices.size(), Upgrades.approved.size(), f.picked])
	if sig != _sig:                                            # he gets on
		_sig = sig
		still = 0.0
	var homes: Dictionary = ui.bar_facts.get("homes", {}) if int(ui.bar_facts.get("town", -1)) == Towns.active else {}
	var needs := Hints.needs(f, ui.goal_rows.rows, homes)
	if played >= float(Hints.cfg.play_s):
		if knows and now != "hover":
			Hints.done["hover"] = true
		elif not knows:
			needs["hover"] = {"step": "spot", "at": {"bar": "food"}}
	for H in Hints.cfg.hints:
		if not Hints.done.has(str(H.id)) and str(H.id) != now and Hints.did(f, str(H.id)):
			Hints.done[str(H.id)] = true
	_rects()
	if now == "hover" and Hints.cfg.hints.any(func(H): return str(H.id) != now and not Hints.done.has(str(H.id)) and needs.has(str(H.id)) and str(needs[str(H.id)].step) != "busy" and still >= float(H.still)):
		_drop(0.0)                                             # (that one can wait: it comes again)
	if now != "":
		if needs.has(now):
			_gone = 0.0
			N = needs[now]
			if str(N.step) != step:                               # the next step of the same hint: he has got on, so it waits a little
				step = str(N.step)
				still = 0.0
				_way = -1
			_hid = 0.0 if visible or still < float(Hints.of(now).then) else _hid + d
			if _hid > 3.0:                                        # no room for it, or its thing is out of the picture: another one may come, this one later
				log.append([snappedf(played, 0.1), "waits", now, step])
				_drop(0.0)
			return
		_gone += d
		if _gone < float(Hints.cfg.gone):
			return
		Hints.done[now] = true
		log.append([snappedf(played, 0.1), "goes", now, step])
		_drop(float(Hints.cfg.pause))
	if _pause > 0.0:
		return
	for H in Hints.cfg.hints:
		var id := str(H.id)
		if Hints.done.has(id) or not needs.has(id) or str(needs[id].step) == "busy" or still < float(H.still):
			continue
		now = id
		N = needs[id]
		step = str(N.step)
		_way = -1
		_gone = 0.0
		_hid = 0.0
		still = float(H.still)
		if _spot() == Vector2.INF or not _fill() or not _room():   # (not in the picture, or no room: is another one needed?)
			now = ""
			continue
		log.append([snappedf(played, 0.1), "comes", id, step])
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.25)
		return


func _drop(pause: float) -> void:
	now = ""
	step = ""
	N = {}
	_drawn = ""
	_pause = pause
	_hid = 0.0
	visible = false


## A click on it.
func away() -> void:
	log.append([snappedf(played, 0.1), "clicked away", now, step])
	Hints.done[now] = true
	_drop(float(Hints.cfg.pause))


# ---------------------------------------------------------------- where

## The button it means, null = something on the ground.
func _button() -> Control:
	var A: Dictionary = N.get("at", {})
	if A.has("card"):
		return ui.field.picker_box.find_child(str(A.card), true, false)
	if A.has("tool"):
		return ui.tool_buttons.get(str(A.tool))
	if A.has("strip"):
		var c: Node = ui.strip_box.find_child(str(A.strip), true, false)
		return c if c != null else ui.strip_cards.find_child(str(A.strip), true, false)
	if A.has("square"):
		return ui.function_menu.squares.get(str(A.square))
	if A.has("round"):
		var g: Array = ui._zone_group.get(str(A.round), [])
		return g[0] if not g.is_empty() else null
	if A.has("bar"):
		return ui.bar_items.get(str(A.bar))
	return null


## The point it means on the screen, INF = it is not to be seen.
func _spot() -> Vector2:
	var A: Dictionary = N.get("at", {})
	if A.has("map"):
		return _at_screen(A.map, float(A.up))
	if A.has("maps"):                                           # one of several: the one it shows already, while that is in the picture, else the nearest to the middle
		var of := Vector2.INF
		var mid_ := get_viewport_rect().size * 0.5
		var to = null
		for e in A.maps:
			var p := _at_screen(e[0], float(e[1]))
			if p == Vector2.INF:
				continue
			if e[0] == _mark:
				return p
			if of == Vector2.INF or p.distance_to(mid_) < of.distance_to(mid_):
				of = p
				to = e[0]
		_mark = to
		return of
	if A.has("springs"):                                        # the spring nearest the middle of the picture
		var best := Vector2.INF
		var mid := get_viewport_rect().size * 0.5
		for q in A.springs:
			var p := _at_screen(q, 0.5)
			if p != Vector2.INF and (best == Vector2.INF or p.distance_to(mid) < best.distance_to(mid)):
				best = p
		return best
	var b := _button()
	return b.get_global_rect().get_center() if b != null and is_instance_valid(b) and b.is_visible_in_tree() else Vector2.INF


func _at_screen(m: Vector2, up: float) -> Vector2:
	var cam: Camera3D = ui.field.cam
	var p: Vector3 = ui.field._g3(m, up)
	if cam == null or cam.is_position_behind(p) or cam.global_position.distance_to(p) > float(Hints.cfg.see_m):
		return Vector2.INF
	var q := cam.unproject_position(p)
	return q if get_viewport_rect().grow(-20.0).has_point(q) else Vector2.INF


## What must stay free: every button, card, line and message on the screen, and the signs over the ground.
func _rects() -> void:
	_busy = []
	_modal = false
	var view := get_viewport_rect().size
	var stack := []
	if Time.get_ticks_msec() - _layers_ms > 5000:
		_layers_ms = Time.get_ticks_msec()
		_layers = get_tree().root.find_children("*", "CanvasLayer", true, false)
	for c in _layers:
		if is_instance_valid(c) and (c as CanvasLayer).visible:
			stack.append_array(c.get_children())
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is CanvasLayer:
			continue
		if n is Control:
			var c := n as Control
			if not c.visible or c == self or c == ring or c.modulate.a < 0.05:
				continue
			var r := c.get_global_rect()
			if r.size.x > view.x * 0.9 and r.size.y > view.y * 0.6:   # (a sheet over all of it: what lies on it counts; one that takes the clicks means that something else is open)
				if c.mouse_filter == Control.MOUSE_FILTER_STOP:
					_modal = true
			elif c is Button or c is Panel or c is PanelContainer or c is Label or c is TextureRect or c is ColorRect:
				if r.has_area() and not _busy.any(func(q): return (q as Rect2).encloses(r)):
					_busy.append(r)
				if c is Button or c is Label:
					continue
		stack.append_array(n.get_children())
	var cam: Camera3D = ui.field.cam
	var main = ui.field.get_parent()
	for l in (main.get("map_signs") if main != null and main.get("map_signs") is Array else []):
		if is_instance_valid(l) and (l as Label3D).visible and l.transparency < 0.95 and not cam.is_position_behind(l.global_position):
			var p := cam.unproject_position(l.global_position)
			if get_viewport_rect().has_point(p):
				_busy.append(Rect2(p - Vector2(12.0 + 6.0 * (l as Label3D).text.length(), 16.0), Vector2(24.0 + 12.0 * (l as Label3D).text.length(), 32.0)))


var _layers := []
var _layers_ms := -99999


## Room for the plate beside its thing: _tip, _ring and the plate's place. False: there is none now.
func _room() -> bool:
	var p := _spot()
	if p == Vector2.INF or _modal:
		return false
	var b := _button()
	_ring = b.get_global_rect().grow(4.0) if b != null else Rect2()
	var thing := _ring if b != null else Rect2(p - Vector2(6, 6), Vector2(12, 12))
	if b == null and _busy.any(func(r): return (r as Rect2).has_point(p) and (r as Rect2).get_area() > 6000.0):   # a card lies over it
		return false
	var s := plate.size
	var E := float(Hints.cfg.edge)
	var free := get_viewport_rect().grow(-E)
	var ways := range(6)
	if _way >= 0:
		ways.erase(_way)
		ways.push_front(_way)
	for far in Hints.cfg.far:
		for w in ways:
			var g := float(Hints.cfg.gap) + float(far)
			var at := Vector2.ZERO
			match w:
				0: at = Vector2(p.x - s.x * 0.5, thing.position.y - g - s.y)           # over it
				1: at = Vector2(p.x - s.x * 0.5, thing.end.y + g)                      # under it
				2: at = Vector2(p.x + g, thing.position.y - g - s.y)
				3: at = Vector2(p.x - g - s.x, thing.position.y - g - s.y)
				4: at = Vector2(thing.end.x + g, p.y - s.y * 0.5)
				5: at = Vector2(thing.position.x - g - s.x, p.y - s.y * 0.5)
			if w in [0, 1]:
				at.x = clampf(at.x, free.position.x, free.end.x - s.x)
				if b != null and not (N.at as Dictionary).has("round"):   # (what stands between a tool and the note, the row over the tool bar: past it, and the arrow points across it)
					for again in 3:
						for q: Rect2 in _busy:
							if q.position.x < at.x + s.x and q.end.x > at.x and not q.encloses(thing):
								if w == 0 and q.position.y < thing.position.y and q.end.y > at.y - g * 0.5:
									at.y = minf(at.y, q.position.y - g - s.y)
								elif w == 1 and q.end.y > thing.end.y and q.position.y < at.y + s.y + g * 0.5:
									at.y = maxf(at.y, q.end.y + g)
			var r := Rect2(at.round(), s)
			if not free.encloses(r) or r.grow(2.0).intersects(thing):
				continue
			if _busy.any(func(q): return (q as Rect2).intersects(r.grow(3.0))):
				continue
			var from := _edge_of(r, p)
			var to := _short_of(from, thing, p)
			if _busy.any(func(q): return not (q as Rect2).intersects(thing) and _crosses(q, from, to)):   # the arrow over words or a button
				if b == null or (N.at as Dictionary).has("round") or not w in [0, 1]:
					continue
				to = from + (to - from).normalized() * (g - 4.0)      # (the arrow only points, and the gold ring shows the button)
			_way = w
			_tip = to
			plate.position = r.position
			return true
	return false


static func _edge_of(r: Rect2, p: Vector2) -> Vector2:
	var x := clampf(p.x, r.position.x + 18.0, r.end.x - 18.0)
	if p.y >= r.end.y:
		return Vector2(x, r.end.y)
	if p.y <= r.position.y:
		return Vector2(x, r.position.y)
	return Vector2(r.end.x if p.x > r.end.x else r.position.x, clampf(p.y, r.position.y + 12.0, r.end.y - 12.0))


## Where the arrow ends: at the edge of the thing, not in it.
static func _short_of(from: Vector2, thing: Rect2, p: Vector2) -> Vector2:
	var to := p
	for i in 24:
		var q := from.lerp(p, i / 24.0)
		if thing.has_point(q):
			break
		to = q
	return to


static func _crosses(r: Rect2, a: Vector2, b: Vector2) -> bool:
	for i in range(1, 12):
		if r.has_point(a.lerp(b, i / 12.0)):
			return true
	return false


func _place() -> void:
	var was := visible
	visible = now != "" and still >= float(Hints.of(now).then) and not _tipped and _spot() != Vector2.INF and _fill() and _room()
	if visible or was:
		queue_redraw()
	ring.visible = visible and _ring.has_area()
	if ring.visible:
		ring.position = _ring.position
		ring.size = _ring.size
		var round_ := int(_ring.size.x * 0.5) if (N.at as Dictionary).has("round") else 8
		if int(ring.get_meta("round", -1)) != round_:
			ring.set_meta("round", round_)
			var rs := CardKit.box_style("", "gold", 3)
			rs.set_corner_radius_all(round_)
			ring.add_theme_stylebox_override("panel", rs)


# ---------------------------------------------------------------- how it looks

func _fill() -> bool:
	var pic := str(N.get("pic", Hints.of(now).pic))
	var key := "%s|%s|%s" % [now, pic, Hints.words(now, N)]
	if key == _drawn and plate != null:
		return true
	_drawn = key
	if plate != null:
		remove_child(plate)
		plate.queue_free()
	var C: Dictionary = Hints.cfg
	plate = PanelContainer.new()
	plate.name = "Plate"
	plate.mouse_filter = Control.MOUSE_FILTER_PASS              # (the wheel over it still turns the picture nearer)
	plate.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	plate.tooltip_text = str(C.menu.away)
	var sb := CardKit.box_style("ring", "full", 2)
	sb.set_corner_radius_all(7)
	sb.set_content_margin_all(7)
	sb.content_margin_right = 10
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 5
	plate.add_theme_stylebox_override("panel", sb)
	add_child(plate)
	var h := CardKit.row(plate, 9)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if pic.begins_with("res://"):                                # (the tools' own pictures are pale lines: on a dark ground, as on their buttons)
		var dark := PanelContainer.new()
		dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ds := CardKit.box_style("ring_edge")
		ds.set_corner_radius_all(5)
		ds.set_content_margin_all(4)
		dark.add_theme_stylebox_override("panel", ds)
		h.add_child(dark)
		CardKit.picture(dark, load(pic), int(C.pic_px) - 8).mouse_filter = Control.MOUSE_FILTER_IGNORE
	else:
		CardKit.picture(h, CardKit.pic(pic) if CardKit.pic(pic) != null else GameUI.icon(pic), int(C.pic_px)).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := CardKit.label(h, Hints.words(now, N), int(C.text), "700", "ring_edge")
	l.name = "Words"
	if l.get_minimum_size().x > float(C.wide):
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = float(C.wide)
	CardKit.picture(h, CardKit.mark("close", "ring_edge", 18), 18).mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			plate.accept_event()                                   # (not a click on the ground under it)
			if not e.pressed:
				away())
	plate.reset_size()
	return true


func _draw() -> void:
	if plate == null or not visible:
		return
	var from := _edge_of(Rect2(plate.position, plate.size), _tip)
	var d := _tip - from
	if d.length() < 4.0:
		return
	var n := d.normalized()
	var t := float(Hints.cfg.tail)
	var neck := _tip - n * minf(t * 1.6, d.length())
	draw_line(from, neck, CardKit.col("ring_edge"), 7.0, true)
	draw_line(from, neck, CardKit.col("ring"), 4.0, true)
	draw_colored_polygon(PackedVector2Array([_tip + n * 2.0, neck + n.orthogonal() * (t + 1.5), neck - n.orthogonal() * (t + 1.5)]), CardKit.col("ring_edge"))
	draw_colored_polygon(PackedVector2Array([_tip, neck + n.orthogonal() * t, neck - n.orthogonal() * t]), CardKit.col("ring"))
	if not _ring.has_area():
		draw_arc(_tip + n * 5.0, 6.0, 0.0, TAU, 20, CardKit.col("gold"), 2.0, true)
