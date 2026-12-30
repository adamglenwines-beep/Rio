class_name WhoPills
extends Node
## O12 (28 Dec 2026, Adam): beside each arrow of the good on the map a small pill with three pictures: porter, mule, cart. Each is allowed (plain), goes first (gold ring and star) or is forbidden (faded, a red
## line through it). Click: the next of the three. Right click on the pill: back to normal. Control: the same for every way of that good in this town. The last one that can go cannot be forbidden: it shakes.
## A cart where the way has steps is grey with a stair. Close by every arrow has its pill; from further off only the ones he changed, and the one the mouse is on.
## Drawing and clicks only: the ways, and what a click does, are CarryChoices. No arrows on the map = nothing here but one comparison a frame. Numbers: data/who_look.json -> pill.

const KINDS := ["porter", "mule", "cart"]

var field
var pills := {}                           # "good|way" -> Pill
var _layer: CanvasLayer
var _face: Face
var _pics := []
var _made := -1                           # for which drawing of the arrows (TrackView.builds)
var _ways := {}                           # town -> its ways (CarryChoices.ways), for the drawing _ways_for
var _ways_for := -1
var _cam_was := Transform3D.IDENTITY
var _settle := 0.0                        # so long after the last change the pills still make room for each other
var _mouse := Vector2.INF
var _aim := 0.0
var _big := Vector2.ZERO
var ms := 0.0                             # how long the last making took (for timings)


func _init(field_ = null) -> void:
	field = field_
	name = "WhoPills"
	process_priority = 61


func _ready() -> void:
	DeliverView.ready()
	for k in KINDS:                                            # (read now: a picture that is first read while it is being drawn comes out white)
		_pics.append(GameUI.icon(str(DeliverView.cfg.pictures[k])))
	_layer = CanvasLayer.new()
	_layer.layer = 0                                           # under the bars and the cards
	_face = Face.new()
	_face.pills = self
	_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_face)
	_layer.visible = false
	add_child(_layer)


func put_away() -> void:
	for id in pills:
		pills[id].queue_free()
	pills = {}
	_made = -1
	if _layer != null:
		_layer.visible = false


## The arrows as they were drawn last: which of them have a pill, and what stands on it.
func _make() -> void:
	var t0 := Time.get_ticks_usec()
	_made = field.track_view.builds
	var now := {}
	var routes: Array = field.track_view.last.get("routes", [])
	var _fn := FreezeLog.now()
	if _ways_for != _made:
		_ways_for = _made
		_ways = {}
	for r in routes:
		var tid := int(r.town)
		if _ways.has(tid):
			continue
		if not field.soon():
			_ways[tid] = CarryChoices.ways(field, tid)
			continue
		var got := []                                            # (tool stops: whether a cart can go each of a town's ways was looked for in one picture: up to 0.3 s on Adam's PC. Now they are looked for first, a few in each picture, and one town in each)
		var missing: Array = field.ways_missing(func() -> void: got.append(CarryChoices.ways(field, tid)))
		if missing.is_empty():
			_ways[tid] = got[0]
			_look_again()
		field.ask_ways("Pills", missing, _look_again)
		FreezeLog.fine("pills: ways", _fn)
		return
	var ways := _ways
	_ways_for = -1
	for r in routes:
		var tid := int(r.town)
		var key := Choices.way_key(str(r.key))
		var w = (ways[tid].get(r.good, {}) as Dictionary).get(key)
		var id := "%d|%s|%s" % [tid, r.good, key]
		if w == null or now.has(id) and not str(now[id].key).ends_with("#cart"):
			continue
		now[id] = r
		var P: Pill = pills.get(id)
		if P == null:
			P = Pill.new()
			P.pills = self
			P.name = "Pill_" + id.validate_node_name()
			P.visible = false
			_face.add_child(P)
			pills[id] = P
		P.town = tid
		P.good = str(r.good)
		P.key = key
		P.way = w
		P.at = r.at
		P.pts = r.pts
		P.colour = DeliverView.pace_col(str(r.pace))
		P.look()
	for id in pills.keys():
		if not now.has(id):
			pills[id].queue_free()
			pills.erase(id)
	_layer.visible = not pills.is_empty()
	_settle = 0.8
	FreezeLog.fine("pills: made", _fn)
	ms = (Time.get_ticks_usec() - t0) / 1000.0


func _look_again() -> void:
	_made = -1


func _process(delta: float) -> void:
	var on: bool = Track.good != "" and field.track_view != null and not (field.track_view.last.get("routes", []) as Array).is_empty() and (field.game_ui == null or not field.game_ui.hidden)
	if not on:
		if not pills.is_empty():
			put_away()
		return
	if _made != field.track_view.builds:
		_make()
	if pills.is_empty():
		return
	var cam: Camera3D = field.get_viewport().get_camera_3d()
	if cam == null:
		return
	var C: Dictionary = DeliverView.cfg.pill
	var dist: float = field.track_view._cam_dist() if cam.get("cur_dist") == null else float(cam.cur_dist)
	var close := dist < float(C.near_m)
	if not cam.global_transform.is_equal_approx(_cam_was):
		_cam_was = cam.global_transform
		_settle = 0.8
	_aim -= delta
	if not close and _aim <= 0.0:
		_aim = 0.08
		_point(cam)
	var show_change := false
	for id in pills:
		var P: Pill = pills[id]
		P.stay = maxf(0.0, P.stay - delta)
		P.run(delta)
		var yes := close or P.changed or P.stay > 0.0 or P.inside
		if yes != P.wanted:
			P.wanted = yes
			P.c = Vector2.INF
			show_change = true
	if show_change:
		_settle = 0.8
	if _settle > 0.0:
		_settle -= delta
		_place(cam, clampf((dist - float(C.near_m) + float(C.blend_m) * 0.5) / float(C.blend_m), 0.0, 1.0))


## From further off: the arrows the mouse is on show their pills, and a little longer, so that he can get from the arrow to the pill.
func _point(cam: Camera3D) -> void:
	var over: Control = field.get_viewport().gui_get_hovered_control()
	if over != null and not over is Pill:
		return
	var m: Vector2 = field.get_viewport().get_mouse_position()
	var C: Dictionary = DeliverView.cfg.pill
	var near := []
	for id in pills:
		var P: Pill = pills[id]
		var d := INF
		var last = null
		for q in P.pts:
			if cam.is_position_behind(q):
				last = null
				continue
			var p := cam.unproject_position(q)
			if last != null and minf(absf(p.x - m.x), absf(last.x - m.x)) < 60.0:
				d = minf(d, Geometry2D.get_closest_point_to_segment(m, last, p).distance_to(m))
			last = p
		if d < float(C.reach):
			near.append([d, id])
	near.sort()
	for q in near.slice(0, int(C.most)):
		pills[q[1]].stay = float(C.stay_s)


## Each pill beside its arrow, on the side away from the others; it gives way to the numbers and to other pills.
func _place(cam: Camera3D, far: float) -> void:
	var C: Dictionary = DeliverView.cfg.pill
	var see: Vector2 = field.get_viewport().get_visible_rect().size
	var icon := lerpf(float(C.near[0]), float(C.far[0]), far)
	var pad := lerpf(float(C.near[1]), float(C.far[1]), far)
	var gap := lerpf(float(C.near[2]), float(C.far[2]), far)
	_big = Vector2(icon * 3.0 + gap * 2.0 + pad * 2.0, icon + pad * 2.0)
	var mid := Vector2.ZERO
	var on := []
	for id in pills:
		var P: Pill = pills[id]
		P.p = Vector2.INF
		if P.wanted and not cam.is_position_behind(P.at):
			var p := cam.unproject_position(P.at)
			if Rect2(Vector2.ZERO, see).has_point(p):
				P.p = p
				mid += p
				on.append(P)
		P.visible = P.p != Vector2.INF
	mid /= maxf(1.0, on.size())
	var list := []
	var held := []
	var fixed := []
	for P: Pill in on:
		var d: Vector2 = P.p - mid
		P.want = P.p + (d.normalized() if d.length() > 6.0 else Vector2(0.8, -0.6)) * Vector2(1.0, 0.75) * (float(C.away) + _big.x * 0.2)
		if P.c == Vector2.INF:
			P.c = P.want
		if P.inside:                             # (the one the mouse is on stays where it is: the next click must meet it)
			held.append({"size": _big, "c": P.c, "P": P})
			fixed.append(Rect2(P.c - _big * 0.5, _big))
		else:
			list.append({"want": P.want, "size": _big, "c": P.c, "P": P})
		fixed.append(Rect2(P.p - Vector2(9, 9), Vector2(18, 18)))
	for it in field.track_view.numbers_on_screen:
		var up: float = field.track_view.number_up(str(it.id))
		fixed.append(Rect2(float(it.x) - float(it.w) * 0.5, float(it.y) - up - float(it.h) * 0.5, float(it.w), float(it.h)))
	var bar: float = field.game_ui._under_track() + (40.0 if Growth.speed == "paused" else 0.0) if field.game_ui != null else 50.0   # (under the words at the top, and under "Paused")
	SpreadBoxes.step(list, fixed, Rect2(6.0, bar + 6.0, see.x - 12.0, see.y - bar - 130.0), float(C.gap), 5, Engine.get_process_frames() % maxi(1, list.size()))
	for q in list + held:
		var P: Pill = q.P
		P.c = q.c
		P.icon = icon
		P.pad = pad
		P.gap = gap
		P.size = _big
		P.position = P.c - _big * 0.5
		P.queue_redraw()
	_face.queue_redraw()


## A click on a picture. all (Control): every way of this good in this town.
func click(P: Pill, kind: String, all: bool) -> void:
	var R := CarryChoices.click(field, P.town, P.good, P.key, kind, all)
	if field.track_view != null:
		field.track_view.look_now()
	for id in pills:
		var q: Pill = pills[id]
		if q.town != P.town or q.good != P.good:
			continue
		q.look()
		if all:
			q.stay = float(DeliverView.cfg.pill.all_s)
		if (R.shake as Array).has(q.key):
			q.shake(kind)
			q.stay = maxf(q.stay, 1.0)
		elif q == P or all:
			q.jump(kind)
	P.stay = maxf(P.stay, float(DeliverView.cfg.pill.stay_s))
	_settle = 0.8


## Right click: back to normal.
func back(P: Pill, all: bool) -> void:
	CarryChoices.back(field, P.town, P.good, P.key, all)
	if field.track_view != null:
		field.track_view.look_now()
	for id in pills:
		var q: Pill = pills[id]
		if q.town == P.town and q.good == P.good:
			q.look()
			if all:
				q.stay = float(DeliverView.cfg.pill.all_s)
	_settle = 0.8


class Face extends Control:
	var pills

	func _draw() -> void:
		var C: Dictionary = DeliverView.cfg.pill
		for id in pills.pills:
			var P = pills.pills[id]
			if P.visible:
				DeliverView.leader(self, P.c, P.p, P.colour, float(C.leader), float(C.dot))


class Pill extends Control:
	var pills
	var town := 0
	var good := ""
	var key := ""
	var way := {}                         # {"a", "b", "can", "steps"}
	var at := Vector3.ZERO                # where on the arrow
	var pts := PackedVector3Array()       # the whole arrow, for the mouse
	var colour := Color.WHITE
	var may := {}                         # what he has set here: {"porter": -1, ...}
	var changed := false
	var stay := 0.0
	var inside := false
	var wanted := false
	var want := Vector2.ZERO
	var c := Vector2.INF
	var p := Vector2.INF
	var icon := 38.0
	var pad := 6.0
	var gap := 7.0
	var _move := {}                       # kind -> ["shake" or "jump", seconds left]
	var shook := {}                       # for tests: kind -> how often it shook

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		mouse_entered.connect(func(): inside = true)
		mouse_exited.connect(func():
			inside = false
			stay = float(DeliverView.cfg.pill.stay_s))

	func look() -> void:
		may = Choices.may(Towns.book(town), good, key).duplicate()
		changed = not may.is_empty()
		queue_redraw()

	func kind_at(x: float) -> int:
		return clampi(int((x - pad + gap * 0.5) / (icon + gap)), 0, 2)

	func middle(i: int) -> Vector2:
		return Vector2(pad + icon * 0.5 + float(i) * (icon + gap), size.y * 0.5)

	var _down := Vector2.INF              # where the right button went down: a drag that begins on a pill moves the view, it does not put the pill back

	func _gui_input(e: InputEvent) -> void:
		if DeliverView.drags(pills.field, e):
			return
		if e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			accept_event()
			var all: bool = e.ctrl_pressed or e.meta_pressed
			if e.button_index == MOUSE_BUTTON_RIGHT:
				if e.pressed:
					_down = e.global_position
				elif _down.distance_to(e.global_position) < 6.0:
					pills.back(self, all)
				if not e.pressed:
					_down = Vector2.INF
			elif e.pressed and not e.alt_pressed:          # (Alt and dragging turns the view)
				pills.click(self, KINDS[kind_at(e.position.x)], all)

	func _get_tooltip(at_: Vector2) -> String:
		return DeliverView.W("steps") if KINDS[kind_at(at_.x)] == "cart" and bool(way.get("steps", false)) else ""

	func shake(kind: String) -> void:
		shook[kind] = int(shook.get(kind, 0)) + 1
		_move[kind] = ["shake", float(DeliverView.cfg.pill.shake[2])]

	func jump(kind: String) -> void:
		_move[kind] = ["jump", float(DeliverView.cfg.pill.jump[1])]

	func run(delta: float) -> void:
		if _move.is_empty():
			return
		for k in _move.keys():
			_move[k][1] -= delta
			if _move[k][1] <= 0.0:
				_move.erase(k)
		queue_redraw()

	func _draw() -> void:
		var C: Dictionary = DeliverView.cfg.pill
		draw_style_box(DeliverView.box(DeliverView.panel(), int(C.corner), Color(0, 0, 0, 0.5), 1.0), Rect2(Vector2.ZERO, size))
		for i in 3:
			var k: String = KINDS[i]
			var m := middle(i)
			var s := icon
			if _move.has(k):
				var left: float = _move[k][1]
				if _move[k][0] == "shake":
					m.x += sin((1.0 - left / float(C.shake[2])) * TAU * float(C.shake[1])) * float(C.shake[0])
				else:
					s *= lerpf(1.0, float(C.jump[0]), sin(clampf(left / float(C.jump[1]), 0.0, 1.0) * PI))
			var r := Rect2(m - Vector2(s, s) * 0.5, Vector2(s, s))
			var pic := GameUI.icon(str(DeliverView.cfg.pictures[k]))
			var steps: bool = k == "cart" and bool(way.get("steps", false))
			var st := int(may.get(k, 0))
			var big := s / float(C.near[0])
			if pic != null:
				if steps or st < 0:
					draw_texture_rect(DeliverView.faint(k, pic), r, false, Color(1, 1, 1, float(C.faint[1])))
				else:
					draw_texture_rect(pic, r, false)
			if steps:                                               # a small stair: no cart comes up here (what he set for it stays, and is back when the steps are gone)
				var w := float(C.stair) * big
				var o := r.end - Vector2(w * 0.86, w * 0.1)
				var pts2 := PackedVector2Array([o])
				for q in 3:
					pts2.append(o + Vector2(w / 3.0 * float(q), -w / 3.6 * float(q + 1)))
					pts2.append(o + Vector2(w / 3.0 * float(q + 1), -w / 3.6 * float(q + 1)))
				draw_polyline(pts2, Color(0.08, 0.08, 0.08), 6.5 * big, true)
				draw_polyline(pts2, Color.WHITE, 3.6 * big, true)
			elif st < 0:
				var a := r.position + Vector2(s * 0.1, s * 0.9)
				var b := r.position + Vector2(s * 0.9, s * 0.1)
				draw_line(a, b, Color(0.1, 0.02, 0.02, 0.9), float(C.line) * big + 2.4, true)
				draw_line(a, b, DeliverView.col("red"), float(C.line) * big, true)
			elif st > 0:
				draw_style_box(DeliverView.box(Color.TRANSPARENT, int(6.0 * big), DeliverView.col("gold"), maxf(2.0, float(C.ring) * big), 1.0), r)
				_star(r.position + Vector2(s, 0.0), float(C.star) * big * 0.5)

	func _star(o: Vector2, r: float) -> void:
		for ring in [[r + 1.8, Color(0.16, 0.11, 0.02)], [r, DeliverView.col("gold")]]:
			var pts2 := PackedVector2Array()
			for i in 10:
				var a := -PI * 0.5 + float(i) * PI / 5.0
				pts2.append(o + Vector2(cos(a), sin(a)) * float(ring[0]) * (1.0 if i % 2 == 0 else 0.46))
			draw_colored_polygon(pts2, ring[1])
