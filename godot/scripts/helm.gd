class_name Helm
extends Node
## EXPLORE1, round 2 (3 Jan 2027, Adam: "Explore islands by moving ship yourself"; "Shift click to set up waypoints, clicking on mini map too"): a boat of his steered by points on the water.
## A boat is taken in hand from the dock card ("Steer her") or by a click on one that is out exploring. Each click on the water, with Shift or without, puts a point: in the usual view, on the old sea chart, or
## on the small map. Backspace or a right-click takes the last one back, Enter or the button sends her, Esc gives it up. Here: what is in hand, the clicks, the line, the bar of buttons. The trip itself:
## field_routes.gd (sail_out, sail_on); what she sees: lookout.gd. Numbers and words: data/helm.json.
##
## Nothing about the line or the hours may tell of land that nobody has seen: the legs go round known land only (SeaLanes.blind), and a point on hidden land is taken like any other. She finds out herself: she
## stops off that land and waits there for new points.

static var cfg := {}
static var _sea := []                       # the sea as he knows it (SeaLanes.blind), and
static var _sea_for := []                   # ... what it was made for

var field
var tid := -1
var boat := ""                              # the boat in hand: its kind; "" = nothing in hand
var trip = null                             # its trip, if it is at sea already
var points := PackedVector2Array()          # his points
var legs := []                              # the way to each of them from the one before
var _layer: CanvasLayer
var _face: Face
var _bar: PanelContainer
var _small: Small
var _press := Vector2.INF
var _press_button := 0
var _over := Vector2.INF                    # the spot on the water under the pointer
var _bar_for := []
var _start := Vector2.INF


func _init(field_ = null) -> void:
	field = field_
	name = "Helm"
	ready_()


static func ready_() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/helm.json"))


static func say(what: String) -> String:
	ready_()
	return str(cfg.words[what])


func is_open() -> bool:
	return boat != ""


# ---------------------------------------------------------------- what is in hand

## A boat that lies in the harbour of this town. "" or why not.
func take(tid_: int, kind: String) -> String:
	var why: String = field.cannot_sail(tid_, kind)
	if why != "":
		_toast(why)
		return why
	_open(tid_, kind, null)
	return ""


## One that is at sea. "" or why not.
func take_trip(t: Dictionary) -> String:
	var why := cannot_steer(t)
	if why != "":
		_toast(why)
		return why
	_open(int(t.from), str(t.boat), t)
	return ""


static func cannot_steer(t: Dictionary) -> String:
	if t.has("home"):
		return say("called_home")
	if t.has("rough"):
		return say("rough")
	if t.has("lies") and float(t.gone) >= float(t.lies.reach) or Chart.whole(t) - float(t.gone) < float(cfg.home_soon):
		return say("home_soon")
	return ""


func _open(tid_: int, kind: String, t) -> void:
	if field.tool != "select":
		field.set_tool("select")
	field.close_picker()
	tid = tid_
	boat = kind
	trip = t
	points = PackedVector2Array()
	legs = []
	_over = Vector2.INF
	_start = Vector2.INF
	_bar_for = []
	_make()
	_say_hint()


func put_away() -> void:
	boat = ""
	trip = null
	points = PackedVector2Array()
	legs = []
	_over = Vector2.INF
	if _bar != null:
		_bar.visible = false
	_say_hint()


## Another game.
func forget() -> void:
	put_away()
	_sea = []
	_sea_for = []


# ---------------------------------------------------------------- the points

## Where her line begins: where she is, or the open water off the dock.
func start() -> Vector2:
	if trip != null:
		return Chart.at(trip, field._since_step()).at
	if _start == Vector2.INF:
		_start = field.sea_end_of(field._dock_of(tid), 6.0)
	return _start


## The sea as he knows it: land that nobody has seen is open water there.
static func known_sea(f) -> Array:
	var now := [UnknownSea.version if not UnknownSea.all_known() else 0, UnknownSea.on(), SeaLanes.blocks_version, SeaLanes._nx, SeaLanes._nz]
	if _sea.is_empty() or _sea_for != now:
		f.sea_path(Vector2.ZERO, Vector2.ZERO)                     # (the sea is set up, its piers are as they stand now)
		now = [now[0], now[1], SeaLanes.blocks_version, SeaLanes._nx, SeaLanes._nz]
		_sea_for = now
		var boxes := []
		if UnknownSea.on():
			for i in range(1, Island.isles.size()):
				var s: Dictionary = Island.isles[i]
				if not Chart.known(str(s.name)):
					boxes.append(Rect2((s.at as Vector2) - Vector2.ONE * (float(s.half) + 20.0), Vector2.ONE * (float(s.half) * 2.0 + 40.0)))
		_sea = SeaLanes.blind(boxes, func(p: Vector2) -> bool: return not UnknownSea.seen_at(p))
	return _sea


## The leg between two spots, round known land; empty: there is no way.
static func leg(f, a: Vector2, b: Vector2) -> PackedVector2Array:
	var sea := known_sea(f)
	return SeaLanes.path_on(sea, a, b)


## Put a point there. "" or why not.
func add(p: Vector2) -> String:
	if not is_open():
		return say("none")
	var why := ""
	var R: Array = UnknownSea.cfg.map.rect
	if not Rect2(R[0], R[1], R[2], R[3]).grow(-float(cfg.edge)).has_point(p):
		why = say("far")
	elif points.size() >= int(cfg.most):
		why = say("most") % int(cfg.most)
	else:
		var q := SeaLanes.nearest_on(known_sea(field), p, float(cfg.ashore))
		if q == Vector2.INF:
			why = say("land")
		else:
			var from: Vector2 = points[-1] if not points.is_empty() else start()
			if from.distance_to(q) < float(cfg.apart):
				return ""                                         # (a second click on the same spot)
			var l := leg(field, from, q)
			if l.size() < 2:
				why = say("no_way")
			else:
				points.append(q)
				legs.append(l)
	if why != "":
		_toast(why)
	_say_hint()
	return why


func back() -> bool:
	if points.is_empty():
		return false
	points.remove_at(points.size() - 1)
	legs.pop_back()
	_say_hint()
	return true


## The line as it is drawn: from where she is now through every point.
func line() -> PackedVector2Array:
	var out := PackedVector2Array([start()])
	for l: PackedVector2Array in legs:
		out.append_array(l.slice(1))
	return out


## Off she goes. "" or why not.
func send() -> String:
	if points.is_empty():
		_toast(say("first"))
		return say("first")
	var why: String = field.sail_out(tid, boat, points) if trip == null else field.sail_on(trip, points)
	if why != "":
		_toast(why)
		return why
	put_away()
	return ""


## Home from where she is now.
func home() -> void:
	if trip != null:
		field.sail_home(trip)
	put_away()


# ---------------------------------------------------------------- the clicks

## The field and the old sea chart ask here first. True: it was for the helm.
func takes(e: InputEvent) -> bool:
	if not is_open():
		return false
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ENTER, KEY_KP_ENTER:
				send()
				return true
			KEY_BACKSPACE:
				back()
				return true
			KEY_ESCAPE:
				put_away()
				return true
		if e.keycode == KEY_Z and (e.ctrl_pressed or e.meta_pressed):
			back()
			return true
		return false
	if e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT] and not e.alt_pressed:
		if e.pressed:
			_press = e.position
			_press_button = e.button_index
		elif e.button_index == _press_button and e.position.distance_to(_press) < 6.0:
			_press = Vector2.INF
			if e.button_index == MOUSE_BUTTON_RIGHT:
				back()
			else:
				var p := on_water(e.position)
				if p != Vector2.INF:
					add(p)
		return true
	if e is InputEventMouseMotion and e.button_mask == 0:
		_over = on_water(e.position)
		return true
	return false


## The spot of the sea under a spot of the screen. Ground that he can see is ground; what is hidden is sea.
func on_water(pos: Vector2) -> Vector2:
	var cam: Camera3D = field.cam
	var o := cam.project_ray_origin(pos)
	var d := cam.project_ray_normal(pos)
	if d.y > -0.005:
		return Vector2.INF
	if not _chart_on():
		var g = cam.call("ground_under", pos)
		if g != null and g.y > 0.5:
			return Vector2(g.x, g.z)                               # (on land: add() looks for the nearest water, or says no)
	var t := o.y / -d.y
	return Vector2(o.x + d.x * t, o.z + d.z * t)


func _chart_on() -> bool:
	var c = field.get_parent().get_node_or_null("SeaChart") if field.get_parent() != null else null
	return c != null and c.is_on and c.share > 0.5


## Which of the boats out exploring is under this spot of the screen: its trip, or null.
func at_mouse(pos: Vector2):
	var best = null
	var near := float(cfg.click_px)
	for t in Chart.trips:
		var n = field._voyage_boats.get("x%d" % int(t.id))
		if n == null or not is_instance_valid(n) or t.has("home"):
			continue
		var p3: Vector3 = n.global_position + Vector3(0, 2.0, 0)
		if (field.cam as Camera3D).is_position_behind(p3):
			continue
		var d := (field.cam as Camera3D).unproject_position(p3).distance_to(pos)
		if d < near:
			near = d
			best = t
	return best


func _toast(t: String) -> void:
	field.note = t
	if field.game_ui:
		field.game_ui.toast(t)


func _say_hint() -> void:
	if field.game_ui != null and field.game_ui.strip_hint != null:
		field.game_ui.strip_hint.text = field.tool_hint()


func hint() -> String:
	return say("ask") if points.is_empty() else say("more")


# ---------------------------------------------------------------- what he sees

func _make() -> void:
	if _layer != null:
		_bar.visible = true
		return
	_layer = CanvasLayer.new()
	_layer.name = "HelmLayer"
	_layer.layer = 1
	add_child(_layer)
	_face = Face.new()
	_face.helm = self
	_layer.add_child(_face)
	_bar = PanelContainer.new()
	_bar.name = "HelmBar"
	var s := CardKit.box_style("plate", "edge", 1, 0)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	_bar.add_theme_stylebox_override("panel", s)
	_layer.add_child(_bar)


## The line of a boat he has sent: what is left of it, as he drew it.
static func planned(t: Dictionary, since := 0.0) -> PackedVector2Array:
	if not t.has("plan") or float(t.gone) + since >= float(t.secs):
		return PackedVector2Array()
	var long := SeaLanes.length(t.plan)
	return UnknownSea.part(t.plan, minf(clampf(float(Chart.at(t, since).t), 0.0, 1.0) * SeaLanes.length(t.path), long), long)


## Are there lines to draw at all?
func busy() -> bool:
	return is_open() or Chart.trips.any(func(t): return t.has("plan"))


func _process(_dt: float) -> void:
	if is_open():
		if field.tool != "select" or trip != null and (not Chart.trips.any(func(t): return is_same(t, trip)) or cannot_steer(trip) != ""):
			put_away()                                             # (he took another tool; or she is home)
	elif not busy():
		if _layer != null and _layer.visible:
			_layer.visible = false
			if _small != null:
				_small.visible = false
		return
	if _layer == null:
		_make()
		_bar.visible = false
	var ui = field.game_ui
	_layer.visible = ui == null or ui.visible and not ui.hidden
	_face.queue_redraw()
	_see_small()
	if is_open():
		_see_bar()


## The small map takes points too: a sheet over it, there while a boat is in hand or has a line.
func _see_small() -> void:
	var panel = field.get_parent().get("sea_map_panel") if field.get_parent() != null else null
	if panel == null or not panel.has_meta(&"to_map"):
		return
	if _small == null or not is_instance_valid(_small):
		_small = Small.new()
		_small.helm = self
		_small.name = "HelmPoints"
		_small.to = panel.get_meta(&"to_map")
		_small.set_anchors_preset(Control.PRESET_FULL_RECT)
		panel.add_child(_small)
	_small.visible = true
	_small.mouse_filter = Control.MOUSE_FILTER_STOP if is_open() else Control.MOUSE_FILTER_IGNORE
	_small.queue_redraw()


## When she would be there and home again, by the line he drew: [seconds to the last point, seconds until home].
func hours() -> Array:
	if points.is_empty():
		return []
	var out := SeaSpeed.seconds(boat, SeaLanes.length(line()))
	var way := leg(field, points[-1], start() if trip == null else Chart.way_home(trip)[0])
	return [out, out + float(cfg.wait) + float(SeaSpeed.cfg.explore.turn) + SeaSpeed.seconds(boat, SeaLanes.length(way))]


func _see_bar() -> void:
	var now := [boat, trip == null, points.size(), int(Coin.clock / 10.0)]
	if now != _bar_for:
		_bar_for = now
		for c in _bar.get_children():
			_bar.remove_child(c)
			c.queue_free()
		var row := CardKit.row(_bar, 12)
		CardKit.picture(row, boat, 50)
		var v := CardKit.column(row, 0)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.custom_minimum_size.x = 270
		CardKit.label(v, say("title") % CardKit.say("boats." + boat), 21, "800")
		var h := hours()
		CardKit.label(v, say("ask_short") if h.is_empty() else say("hours") % [points.size(), SeaSpeed.there(Coin.clock, h[1])], 17)
		if trip == null:
			var cost := CardKit.fact(row, "coin", "", str(int(Chart.cfg.provisions)))
			cost.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var go := CardKit.bar(row, "HelmSend", say("send"), "go" if not points.is_empty() else "no", func() -> void: send(), 46)
		go.custom_minimum_size.x = 120
		if points.is_empty():
			CardKit.why(go, say("first"))
		CardKit.small(row, "HelmBack", say("back"), func() -> void: back(), "ink", not points.is_empty())
		if trip != null and not bool(Chart.at(trip).back):
			CardKit.small(row, "HelmHome", say("home"), func() -> void: home())
		CardKit.small(row, "HelmOff", say("off"), func() -> void: put_away())
		_bar.reset_size()
	var ui = field.game_ui
	var view := _bar.get_viewport_rect().size
	var low := view.y - 150.0
	if ui != null and ui.strip != null and ui.strip.visible:
		low = minf(low, ui.strip.get_global_rect().position.y - float(cfg.bar_up))
	_bar.position = Vector2((view.x - _bar.size.x) * 0.5, low - _bar.size.y)


## The lines over the picture: thin and dashed, with a ring at each point. Drawn over the finished picture, so that the cover and the old chart need nothing of their own.
class Face extends Control:
	var helm: Helm

	func _init() -> void:
		name = "Lines"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var C: Dictionary = Helm.cfg.look
		var chart := helm._chart_on()
		var ink := _c(C.ink_chart if chart else C.ink)
		for t in Chart.trips:
			if t.has("plan") and not is_same(t, helm.trip if helm.points.size() > 0 else null):
				var left := Helm.planned(t, helm.field._since_step())
				if left.size() >= 2:
					way(left, Color(ink, ink.a * float(C.under_way)), chart)
					ring(left[-1], Color(ink, ink.a * float(C.under_way)), chart)
		if not helm.is_open():
			return
		var l := helm.line()
		way(l, ink, chart)
		for p in helm.points:
			ring(p, ink, chart)
		if helm._over != Vector2.INF:
			way(PackedVector2Array([l[-1], helm._over]), Color(ink, ink.a * 0.45), chart)

	static func _c(a: Array) -> Color:
		return Color(a[0], a[1], a[2], a[3])

	## Where a spot of the water is on the screen; INF: behind the camera, or hidden by ground he knows.
	func spot(p: Vector2, chart: bool) -> Vector2:
		var cam: Camera3D = helm.field.cam
		var at := Vector3(p.x, 0.2, p.y)
		if cam.is_position_behind(at):
			return Vector2.INF
		if not chart and _hides(p, at, cam.global_position):
			return Vector2.INF
		return cam.unproject_position(at)

	var _hid := {}                                             # spots of the lines -> does ground stand before them? As long as the camera stands still and no more is seen of the land
	var _hid_for := []

	func _hides(p: Vector2, at: Vector3, from: Vector3) -> bool:
		var now := [from, UnknownSea.version]
		if now != _hid_for:
			_hid_for = now
			_hid.clear()
		var key := Vector2i(p.round())
		if not _hid.has(key):
			_hid[key] = false
			for k in range(1, 9):
				var q := at.lerp(from, k / 9.0 * minf(1.0, 130.0 / maxf(1.0, from.y)))      # (no ground is higher than that)
				if UnknownSea.ground(q.x, q.z) > q.y:
					_hid[key] = true
					break
		return _hid[key]

	func way(w: PackedVector2Array, col: Color, chart: bool) -> void:
		if w.size() < 2:
			return
		var long := SeaLanes.length(w)
		if long < 1.0:
			return
		var C: Dictionary = Helm.cfg.look
		var gap := maxf(10.0, long / 160.0)                       # (counted from its far end, so that its dashes stand still while she sails along it)
		var n := ceili(long / gap)
		var was := Vector2.INF
		var left := 0.0                                          # of the dash or the gap it is in, in dots of the screen
		var on := true
		var view := get_viewport_rect().grow(200.0)
		for i in n + 1:
			var s := spot(SeaLanes.along(w, maxf(0.0, 1.0 - i * gap / long)).at, chart)
			if s == Vector2.INF or was == Vector2.INF or not view.has_point(s) and not view.has_point(was):
				was = s
				continue
			var a := was
			var d := a.distance_to(s)
			var go := (s - a) / maxf(d, 0.001)
			while d > 0.0:
				if left <= 0.0:
					on = not on
					left = float(C.dash if on else C.gap)
				var k := minf(left, d)
				if on:
					draw_line(a, a + go * k, Color(0, 0, 0, col.a * float(C.shade)), float(C.wide) + 2.0, true)
					draw_line(a, a + go * k, col, float(C.wide), true)
				a += go * k
				d -= k
				left -= k
			was = s

	func ring(p: Vector2, col: Color, chart: bool) -> void:
		var s := spot(p, chart)
		if s == Vector2.INF:
			return
		var r := float(Helm.cfg.look.ring)
		draw_arc(s, r, 0.0, TAU, 20, Color(0, 0, 0, col.a * float(Helm.cfg.look.shade)), float(Helm.cfg.look.wide) + 2.0, true)
		draw_arc(s, r, 0.0, TAU, 20, col, float(Helm.cfg.look.wide), true)


## The same on the small map, where a click puts a point too.
class Small extends Control:
	var helm: Helm
	var to := []                                               # [the corner of the sea, dots a metre, the map's edge]

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and helm.is_open():
			if e.button_index == MOUSE_BUTTON_LEFT:
				helm.add((e.position - (to[2] as Vector2)) / float(to[1]) + (to[0] as Vector2))
				accept_event()
			elif e.button_index == MOUSE_BUTTON_RIGHT:
				helm.back()
				accept_event()
		elif e is InputEventMouseMotion and helm.is_open():
			helm._over = (e.position - (to[2] as Vector2)) / float(to[1]) + (to[0] as Vector2)

	func _at(p: Vector2) -> Vector2:
		return (p - (to[0] as Vector2)) * float(to[1]) + (to[2] as Vector2)

	func _draw() -> void:
		var ink := Face._c(Helm.cfg.look.ink)
		for t in Chart.trips:
			if not t.has("home") and not t.has("rough"):
				var p := _at(Chart.at(t, helm.field._since_step()).at)
				if Rect2(Vector2.ZERO, size).has_point(p):
					draw_circle(p, 3.0, ink)
			if t.has("plan") and not is_same(t, helm.trip):
				_way(Helm.planned(t, helm.field._since_step()), Color(ink, ink.a * 0.6))
		if helm.is_open():
			_way(helm.line(), ink)
			for p in helm.points:
				var q := _at(p)
				if Rect2(Vector2.ZERO, size).has_point(q):
					draw_arc(q, 3.0, 0.0, TAU, 12, ink, 1.5)

	func _way(w: PackedVector2Array, col: Color) -> void:
		for i in w.size() - 1:
			var c := Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([_at(w[i]), _at(w[i + 1])]), PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]))
			for s in c:
				draw_dashed_line(s[0], s[1], col, 1.5, 4.0)
