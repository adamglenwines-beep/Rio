class_name SeaChart
extends Control
## UI1 (28 Dec 2026): the sea chart of the dock card: the islands (ui/cards/chart.png), the towns, the ways between them and boats, each at its
## real place. It draws what it is given and says what was clicked; it reads nothing of the game itself. Numbers: data/cards.json -> chart.
##   towns: [{"id", "at": Vector2, "name", "here": bool (the card's own town), "dashed": bool (being built)}]
##   lines: [{"id", "way": PackedVector2Array, "lit": bool}]
##   boats: [{"id", "at", "pic", "text", "lit", "dim": bool}]
##   dark: [{"isle", "at", "half", "name", "lit"}] islands nobody has been to

signal town_picked(id: int)
signal boat_picked(id: String)
signal isle_picked(isle: String)

var towns: Array = []
var lines: Array = []
var boats: Array = []
var dark: Array = []
var shows := Rect2()                    # what is seen, in metres
var picture := true                     # (the valley and the test grounds have no chart: plain sea)
var _over := ""                         # what the mouse is on: "town 2", "boat r5", "isle palmaria"
var _labels: Array = []                 # Rect2 of each town's name, worked out once a change


var _chart: Texture2D                   # (kept: a picture that nobody holds is gone before it is drawn)
var _land: Texture2D


static func rect_of_sea() -> Rect2:
	CardKit.ready()
	var r: Array = CardKit.cfg.chart.rect
	return Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))


func _init() -> void:
	name = "SeaChart"
	_chart = load("res://ui/cards/chart.png")
	_land = load("res://ui/cards/land.png")
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_exited.connect(func() -> void:
		_over = ""
		queue_redraw())


## New things to show: the names find their places again.
func show_these() -> void:
	_labels = []
	queue_redraw()


func to_px(p: Vector2) -> Vector2:
	return (p - shows.position) / shows.size * size


## A course drawn softly: straight pieces with their corners taken off, never off the way by more than a boat's length or two.
func _soft(way: PackedVector2Array) -> PackedVector2Array:
	var a := PackedVector2Array()
	for p in way:
		var q := to_px(p)
		if a.is_empty() or a[-1].distance_to(q) > 3.0:
			a.append(q)
	if a.size() < 2 and way.size() >= 2:
		a = PackedVector2Array([to_px(way[0]), to_px(way[-1])])
	for k in int(CardKit.cfg.chart.round):
		if a.size() < 3:
			break
		var b := PackedVector2Array([a[0]])
		for i in a.size() - 1:
			b.append(a[i].lerp(a[i + 1], 0.25))
			b.append(a[i].lerp(a[i + 1], 0.75))
		b.append(a[-1])
		a = b
	return a


func _boat_px() -> float:
	return float(CardKit.cfg.chart.sail)


func _draw() -> void:
	var all := Rect2(Vector2.ZERO, size)
	draw_rect(all, CardKit.col("sea"))
	if picture:
		draw_texture_rect(_chart, all, false)
		for d in dark:
			var r := Rect2(to_px(d.at - Vector2.ONE * float(d.half)), Vector2.ONE * float(d.half) * 2.0 / shows.size * size).intersection(all)
			var k := _land.get_size() / size
			draw_texture_rect_region(_land, r, Rect2(r.position * k, r.size * k), CardKit.col("veil"))
	for pass_ in 2:
		for l in lines:
			if bool(l.lit) != (pass_ == 1):
				continue
			var w := _soft(l.way)
			if w.size() < 2:
				continue
			draw_polyline(w, CardKit.col("line_under"), 12.0 if l.lit else 7.0, true)
			if l.lit:
				draw_polyline(w, CardKit.col("gold"), 7.0, true)
				for e in [w[0], w[-1]]:
					draw_circle(e, 3.5, CardKit.col("gold"))
			else:
				_dots(w, CardKit.col("ink"))
	for t in towns:
		var m := to_px(t.at)
		var r := 11.0 if bool(t.get("here", false)) else 8.0
		draw_circle(m, r, CardKit.col("ring"))
		var on: bool = _over == "town %d" % int(t.id)
		var edge := CardKit.col("gold") if on else CardKit.col("ring_edge")
		if bool(t.get("dashed", false)):
			for i in 8:
				draw_arc(m, r, TAU * i / 8.0, TAU * (i + 0.6) / 8.0, 6, edge, 3.0, true)
		else:
			draw_arc(m, r, 0.0, TAU, 32, edge, 4.0 if bool(t.get("here", false)) else 3.0, true)
	for d in dark:
		var m := to_px(d.at)
		var lit: bool = bool(d.get("lit", false)) or _over == "isle " + str(d.isle)
		var c := CardKit.col("gold" if lit else "ink")
		draw_circle(m, 32.0, CardKit.col("plate"))
		for i in 26:
			draw_arc(m, 31.0, TAU * i / 26.0, TAU * (i + 0.55) / 26.0, 4, c, 3.0, true)
		var f := CardKit.font("800")
		draw_string(f, m + Vector2(-20.0, 13.0), "?", HORIZONTAL_ALIGNMENT_CENTER, 40, 38, c)
		_plate(Rect2(m + Vector2(46.0, -14.0), _word(str(d.name), 18)), str(d.name), 18, "gold" if lit else "ink")
	var px := _boat_px()
	for b in boats:
		var m := to_px(b.at)
		var lit: bool = bool(b.get("lit", false)) or _over == "boat " + str(b.id)
		if lit and str(b.get("text", "")) != "":
			draw_circle(m, 33.0, CardKit.col("halo"))
		var s := px if str(b.get("text", "")) == "" else 60.0
		var t := CardKit.pic(str(b.pic))
		if t != null:
			draw_texture_rect(t, Rect2(m - Vector2.ONE * s * 0.5, Vector2.ONE * s), false, Color(1, 1, 1, 0.45 if bool(b.get("dim", false)) else 1.0))
		if str(b.get("text", "")) != "":
			var w := _word(str(b.text), 18)
			_plate(Rect2(m + Vector2(-w.x * 0.5, 23.0), w), str(b.text), 18, "gold" if lit else "ink")
	_place_names()
	for i in towns.size():
		_plate(_labels[i], str(towns[i].name), 20 if bool(towns[i].get("here", false)) else 18, "gold" if bool(towns[i].get("here", false)) else "ink")


func _word(text: String, px: int) -> Vector2:
	return Vector2(CardKit.font("700").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 16.0, px + 8.0)


func _plate(r: Rect2, text: String, px: int, colour: String) -> void:
	draw_rect(r, CardKit.col("plate"))
	var f := CardKit.font("700")
	draw_string(f, Vector2(r.position.x + 8.0, r.position.y + (r.size.y + f.get_ascent(px) - f.get_descent(px)) * 0.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, CardKit.col(colour))


## Dots along a line, evenly.
func _dots(w: PackedVector2Array, c: Color) -> void:
	var next := 0.0
	for i in w.size() - 1:
		var seg := w[i].distance_to(w[i + 1])
		while next <= seg and seg > 0.0:
			draw_circle(w[i].lerp(w[i + 1], next / seg), 2.4, c)
			next += 13.0
		next -= seg


## Each town's name beside its ring: right, left, over or under it, where it covers the least.
func _place_names() -> void:
	if _labels.size() == towns.size():
		return
	_labels = []
	var ways := []
	for l in lines:
		ways.append(_soft(l.way))
	for t in towns:
		var m := to_px(t.at)
		var s := _word(str(t.name), 20 if bool(t.get("here", false)) else 18)
		var best := Rect2()
		var least := INF
		var i := 0
		for o in [Vector2(16.0, -s.y * 0.5), Vector2(-16.0 - s.x, -s.y * 0.5), Vector2(16.0, 6.0), Vector2(16.0, -6.0 - s.y), Vector2(-s.x * 0.5, 16.0), Vector2(-s.x * 0.5, -16.0 - s.y), Vector2(-16.0 - s.x, 8.0), Vector2(-16.0 - s.x, -8.0 - s.y)]:
			var r := Rect2(m + o, s)
			var bad := float(i) * 0.5
			i += 1
			if not Rect2(Vector2.ZERO, size).grow(-4.0).encloses(r):
				bad += 200.0
			for q in _labels:
				bad += 100.0 if (q as Rect2).grow(3.0).intersects(r) else 0.0
			for q in towns:
				bad += 40.0 if q != t and r.grow(8.0).has_point(to_px(q.at)) else 0.0
			for d in dark:
				bad += 60.0 if r.grow(34.0).has_point(to_px(d.at)) else 0.0
			for w: PackedVector2Array in ways:
				for p in w:
					bad += 3.0 if r.has_point(p) else 0.0
			if bad < least:
				least = bad
				best = r
		best.position = best.position.clamp(Vector2(4, 4), size - s - Vector2(4, 4))
		_labels.append(best)


## What lies under a point: boats first, then towns with their names, then the dark islands.
func under(p: Vector2) -> String:
	var best := ""
	var d := 30.0
	for b in boats:
		if to_px(b.at).distance_to(p) < d:
			d = to_px(b.at).distance_to(p)
			best = "boat " + str(b.id)
	if best != "":
		return best
	for i in towns.size():
		if to_px(towns[i].at).distance_to(p) < 16.0 or (i < _labels.size() and (_labels[i] as Rect2).has_point(p)):
			return "town %d" % int(towns[i].id)
	for q in dark:
		if to_px(q.at).distance_to(p) < 36.0:
			return "isle " + str(q.isle)
	return ""


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		var o := under(e.position)
		if o != _over:
			_over = o
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if o != "" else Control.CURSOR_ARROW
			queue_redraw()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var o := under(e.position)
		if o.begins_with("boat "):
			boat_picked.emit(o.trim_prefix("boat "))
		elif o.begins_with("town "):
			town_picked.emit(int(o.trim_prefix("town ")))
		elif o.begins_with("isle "):
			isle_picked.emit(o.trim_prefix("isle "))
		accept_event()
