class_name SeaChart
extends Control
## UI1 (28 Dec 2026): the sea chart of the dock card: the islands (ui/cards/chart.png), the towns, the ways between them and boats, each at its
## real place. It draws what it is given and says what was clicked; it reads nothing of the game itself. Numbers: data/cards.json -> chart.
##   towns: [{"id", "at": Vector2, "name", "here": bool (the card's own town), "dashed": bool (being built)}]
##   lines: [{"id", "way": PackedVector2Array, "lit": bool}]
##   boats: [{"id", "at", "pic", "text", "lit", "dim": bool, "n": how many it stands for, "beside": Vector2 (UI5: it lies in harbour there: small, beside that town's ring and never on it)}]
##   dark: [{"isle", "at", "half", "name", "lit"}] islands nobody has been to

const PicturesAhead := preload("res://scripts/pictures_ahead.gd")

signal town_picked(id: int)
signal boat_picked(id: String)
signal isle_picked(isle: String)

var towns: Array = []
var lines: Array = []
var boats: Array = []
var dark: Array = []
var shows := Rect2()                    # what is seen, in metres
var picture := true                     # (the valley and the test grounds have no chart: plain sea)
var fog := false                        # FOG1: fog lies on what nobody has sailed, and the "?" of `dark` stand for a side of the sea, not for a place
var _over := ""                         # what the mouse is on: "town 2", "boat r5", "isle palmaria"
var _labels: Array = []                 # Rect2 of each town's name, worked out once a change
var _beside := {}                       # boat id -> the middle of a boat in harbour, and
var _beside_for := ""                   # for which boats


var _chart: Texture2D                   # (kept: a picture that nobody holds is gone before it is drawn)
var _land: Texture2D


static func rect_of_sea() -> Rect2:
	CardKit.ready()
	var r: Array = CardKit.cfg.chart.rect
	return Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))


func _init() -> void:
	name = "SeaChart"
	_chart = PicturesAhead.have("res://ui/cards/chart.png")
	_land = PicturesAhead.have("res://ui/cards/land.png")
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_exited.connect(func() -> void:
		_over = ""
		queue_redraw())


## New things to show: the names find their places again.
func show_these() -> void:
	_labels = []
	_beside_for = ""
	queue_redraw()


func to_px(p: Vector2) -> Vector2:
	return (p - shows.position) / shows.size * size


static var _veil: ImageTexture
static var _veil_for := -1


## The cover on what nobody has seen: the same map as in the world, made anew only when something of it was opened.
func _fog() -> Texture2D:
	if _veil_for != UnknownSea.version or UnknownSea.given.size() < Chart.seen.size():
		var pic := UnknownSea.picture()
		_veil_for = UnknownSea.version
		_veil = ImageTexture.create_from_image(pic)
	return _veil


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


## The sea chart itself. UI6: where more is shown than the picture has (the low, wide chart of the New town page), its water goes on mirrored at the left and right edges.
func _sheet(sea: Rect2) -> void:
	var k := _chart.get_size() / sea.size
	var mid := shows.intersection(sea)
	var parts := [[mid, mid, 1.0]]
	var l := sea.position.x - shows.position.x
	var r := shows.end.x - sea.end.x
	if l > 0.0:
		parts.append([Rect2(shows.position.x, mid.position.y, l, mid.size.y), Rect2(sea.position.x, mid.position.y, l, mid.size.y), -1.0])
	if r > 0.0:
		parts.append([Rect2(sea.end.x, mid.position.y, r, mid.size.y), Rect2(sea.end.x - r, mid.position.y, r, mid.size.y), -1.0])
	for p in parts:
		var a := to_px(p[0].position)
		draw_texture_rect_region(_chart, Rect2(a, (to_px(p[0].end) - a) * Vector2(p[2], 1.0)), Rect2((p[1].position - sea.position) * k, p[1].size * k))


func _draw() -> void:
	var all := Rect2(Vector2.ZERO, size)
	draw_rect(all, CardKit.col("sea"))
	if picture:
		var sea := rect_of_sea()                                 # (UI6: a part of it, where only a part is shown)
		_sheet(sea)
		if fog:
			var M: Array = UnknownSea.cfg.map.rect
			var a_ := to_px(Vector2(M[0], M[1]))
			draw_texture_rect(_fog(), Rect2(a_, to_px(Vector2(M[0] + M[2], M[1] + M[3])) - a_), false, CardKit.col("fog"))
		for d in ([] if fog else dark):
			var r := Rect2(to_px(d.at - Vector2.ONE * float(d.half)), Vector2.ONE * float(d.half) * 2.0 / shows.size * size).intersection(all)
			if not r.has_area():
				continue
			var k := shows.size / size / sea.size * _land.get_size()
			draw_texture_rect_region(_land, r, Rect2((shows.position - sea.position) / sea.size * _land.get_size() + r.position * k, r.size * k), CardKit.col("veil"))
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
	_place_names()
	_place_beside()
	for b in boats:
		var m := boat_px(b)
		var lit: bool = bool(b.get("lit", false)) or _over == "boat " + str(b.id)
		var s: float = float(CardKit.cfg.chart.beside) if _beside.has(str(b.id)) else (px if str(b.get("text", "")) == "" else 60.0)
		if lit and str(b.get("text", "")) != "":
			draw_circle(m, s * 0.55, CardKit.col("halo"))
		var t := CardKit.pic(str(b.pic))
		if t != null:
			draw_texture_rect(t, Rect2(m - Vector2.ONE * s * 0.5, Vector2.ONE * s), false, Color(1, 1, 1, 0.45 if bool(b.get("dim", false)) else 1.0))
		if str(b.get("text", "")) != "":
			var w := _word(str(b.text), 18)
			_plate(Rect2(m + Vector2(-w.x * 0.5, s * 0.5 - 7.0), w), str(b.text), 18, "gold" if lit else "ink")
		if int(b.get("n", 1)) > 1:
			var many := "×%d" % int(b.n)
			var at := m + Vector2(s * 0.5 - 12.0, s * 0.5 - 12.0)
			draw_string_outline(CardKit.font("800"), at, many, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, CardKit.col("glass"))
			draw_string(CardKit.font("800"), at, many, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, CardKit.col("gold"))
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
				bad += 40.0 if q != t and r.grow(22.0).has_point(to_px(q.at)) else 0.0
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


## The middle of a boat as it is drawn.
func boat_px(b: Dictionary) -> Vector2:
	return _beside.get(str(b.id), to_px(b.at))


## UI5: the boats in harbour, each beside its town's ring where it covers the least: no name, no way, no other boat, no ring. They stay where they are while the same boats lie there.
func _place_beside() -> void:
	var here := boats.filter(func(b): return b.has("beside"))
	var sig := str(here.map(func(b): return [b.id, b.beside, str(b.text).length()]))
	if sig == _beside_for:
		return
	_beside_for = sig
	_beside = {}
	var ways := []
	for l in lines:
		ways.append(_soft(l.way))
	var s := float(CardKit.cfg.chart.beside)
	var taken: Array = _labels.duplicate()
	for b in here:
		var m := to_px(b.beside)
		var w := maxf(s, _word(str(b.text), 18).x if str(b.text) != "" else 0.0)
		var best := m
		var least := INF
		for ring in [46.0, 64.0, 86.0, 112.0]:
			for i in 16:
				var q := m + Vector2.from_angle(TAU * i / 16.0) * Vector2(ring + (w - s) * 0.3, ring)
				var r := Rect2(q.x - w * 0.5, q.y - s * 0.42, w, s * (1.2 if str(b.text) != "" else 0.84))
				var bad: float = ring * 0.25 + i * 0.05 + q.distance_to(to_px(b.at)) * 0.4   # (on the side where it really lies)
				bad += 0.0 if Rect2(Vector2.ZERO, size).grow(-4.0).encloses(r) else 200.0
				for t in taken:
					bad += 100.0 if (t as Rect2).grow(1.0).intersects(r) else 0.0
				for t in towns:
					bad += 100.0 if r.grow(9.0).has_point(to_px(t.at)) else 0.0
				for d in dark:
					bad += 60.0 if r.grow(30.0).has_point(to_px(d.at)) else 0.0
				for y: PackedVector2Array in ways:
					for p in y:
						bad += 4.0 if r.has_point(p) else 0.0
				if bad < least:
					least = bad
					best = q
		_beside[str(b.id)] = best
		taken.append(Rect2(best.x - w * 0.5, best.y - s * 0.42, w, s * (1.2 if str(b.text) != "" else 0.84)))


## What lies under a point: boats first, then towns with their names, then the dark islands.
func under(p: Vector2) -> String:
	var best := ""
	var d := 30.0
	for b in boats:
		if boat_px(b).distance_to(p) < d:
			d = boat_px(b).distance_to(p)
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
