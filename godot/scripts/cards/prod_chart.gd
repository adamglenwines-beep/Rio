class_name ProdChart
extends Control
## UI2 (28 Dec 2026): the graph of the production screen: made (a line with dots) against wanted (a dashed line), the band where families go without,
## bars for what spoiled, and numbered causes; or one line alone (what is in store). It only draws what it is given.

var lines: Array = []                   # [{"name", "colour": Color, "values": numbers, "dash": bool, "bars": bool}]
var first := 1                          # the day of the first value
var band := {}                          # {"top", "bottom": numbers, "colour"}
var marks: Array = []                   # [{"i": which day, "n": number}]
var empty := ""
var _over := -1                         # the day under the mouse

const LEFT := 44.0
const PAD := 40.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_exited.connect(_point.bind(-1))


func show_lines(l: Array, first_day: int, b := {}, m := [], nothing := "") -> void:
	lines = l
	first = first_day
	band = b
	marks = m
	empty = nothing
	_over = -1
	queue_redraw()


func count() -> int:
	var n := 0
	for s in lines:
		n = maxi(n, s.values.size())
	return n


func _point(i: int) -> void:
	if i != _over:
		_over = i
		queue_redraw()


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		var n := count()
		_point(-1 if n == 0 else (0 if n == 1 else clampi(roundi((ev.position.x - LEFT - PAD) / (size.x - LEFT - 2.0 * PAD) * (n - 1)), 0, n - 1)))


func _x(i: int, n: int) -> float:
	return LEFT + (size.x - LEFT) * 0.5 if n <= 1 else LEFT + PAD + (size.x - LEFT - 2.0 * PAD) * i / (n - 1)


func _draw() -> void:
	var f := CardKit.font("500")
	var n := count()
	var r := Rect2(LEFT, 6.0, size.x - LEFT - 4.0, size.y - 38.0)
	draw_rect(r, Color(0, 0, 0, 0.22))
	if n == 0:
		draw_string(f, Vector2(r.position.x, r.get_center().y), empty, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 22, CardKit.col("quiet"))
		return
	var top := 0.0
	for s in lines:
		for v in s.values:
			top = maxf(top, v)
	var sc := LineChart.scale_for(top * (1.12 if not marks.is_empty() else 1.0))
	var y_of := func(v: float) -> float: return r.end.y - (r.size.y - 10.0) * clampf(v / float(sc[0]), 0.0, 1.0)
	var step := float(sc[1])
	while float(sc[0]) / step > 4.01:                              # (few lines: a quick look is enough)
		step *= 2.0
	var v := 0.0
	while v <= float(sc[0]) + 0.001:
		var y: float = y_of.call(v)
		draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), CardKit.col("edge"), 1.0)
		draw_string(f, Vector2(0, y + 6.0), LineChart._num(v), HORIZONTAL_ALIGNMENT_RIGHT, LEFT - 8.0, 17, CardKit.col("quiet"))
		v += step
	if n == 1:                                                      # one week: bars side by side, each with its number
		var w := minf(90.0, r.size.x / (lines.size() * 2.0))
		for k in lines.size():
			var x := r.position.x + r.size.x * (k + 0.5) / lines.size() - w * 0.5
			var y: float = y_of.call(float(lines[k].values[0]))
			draw_rect(Rect2(x, y, w, r.end.y - y), lines[k].colour)
			draw_string(CardKit.font("800"), Vector2(x - 40.0, maxf(y - 6.0, r.position.y + 20.0)), LineChart._num(float(lines[k].values[0])), HORIZONTAL_ALIGNMENT_CENTER, w + 80.0, 22, CardKit.col("ink"))
			draw_string(f, Vector2(x - 60.0, r.end.y + 22.0), str(lines[k].name), HORIZONTAL_ALIGNMENT_CENTER, w + 120.0, 17, CardKit.col("quiet"))
		return
	var every := maxi(1, ceili(n / 7.0))
	for i in range(n - 1, -1, -every):
		draw_string(f, Vector2(_x(i, n) - 40.0, r.end.y + 22.0), CardKit.say("production.now") if i == n - 1 else str(first + i), HORIZONTAL_ALIGNMENT_CENTER, 80.0, 17, CardKit.col("quiet"))
	if not band.is_empty():
		for i in range(1, n):
			var a := float(band.top[i - 1])
			var b := float(band.top[i])
			var a0 := float(band.bottom[i - 1])
			var b0 := float(band.bottom[i])
			if a <= a0 and b <= b0:
				continue
			var p := [Vector2(_x(i - 1, n), y_of.call(a)), Vector2(_x(i, n), y_of.call(b)), Vector2(_x(i, n), y_of.call(b0)), Vector2(_x(i - 1, n), y_of.call(a0))]
			if a <= a0:                                                 # (three corners: a corner twice over is not drawn)
				p.remove_at(3)
			elif b <= b0:
				p.remove_at(2)
			draw_colored_polygon(PackedVector2Array(p), band.colour)
	for s in lines:
		if bool(s.get("bars", false)):
			var w := clampf((r.size.x - PAD) / n * 0.5, 1.0, 26.0)
			for i in s.values.size():
				if s.values[i] > 0.0:
					var y: float = y_of.call(float(s.values[i]))
					draw_rect(Rect2(_x(i, n) - w * 0.5, y, w, r.end.y - y), s.colour)
	var there := {}
	for m in marks:                                                 # the numbered causes, each above the week it began (more of one week: side by side)
		var x := _x(int(m.i), n)
		var k := int(there.get(int(m.i), 0))
		there[int(m.i)] = k + 1
		var o := Vector2((23.0 if int(m.i) < n - 1 else -23.0) * k, 0.0)
		if k == 0:
			draw_dashed_line(Vector2(x, r.position.y + 22.0), Vector2(x, r.end.y), CardKit.col("wait"), 1.0, 5.0)
		draw_circle(o + Vector2(x, r.position.y + 12.0), 10.0, CardKit.col("glass"))
		draw_arc(o + Vector2(x, r.position.y + 12.0), 10.0, 0.0, TAU, 24, CardKit.col("wait"), 1.5, true)
		draw_string(CardKit.font("800"), o + Vector2(x - 20.0, r.position.y + 17.5), str(int(m.n)), HORIZONTAL_ALIGNMENT_CENTER, 40.0, 16, CardKit.col("ink"))
	var dots := n <= int(CardKit.cfg.production.dots_to)
	for s in lines:
		if bool(s.get("bars", false)):
			continue
		var pts := PackedVector2Array()
		for i in s.values.size():
			pts.append(Vector2(_x(i, n), y_of.call(float(s.values[i]))))
		for i in range(1, pts.size()):                                # each piece on its own: a long polyline breaks up on steep pieces
			if bool(s.get("dash", false)) and dots:
				draw_dashed_line(pts[i - 1], pts[i], s.colour, 4.0, 11.0, true, true)
			else:
				draw_line(pts[i - 1], pts[i], s.colour, 4.5 if dots else 2.0, true)
		if dots and not bool(s.get("dash", false)):
			for p in pts:
				draw_circle(p, 6.0, s.colour, true, -1.0, true)
	if _over >= 0 and _over < n:
		_draw_day(_over, _x(_over, n), r)


## What the week under the mouse was.
func _draw_day(i: int, x: float, r: Rect2) -> void:
	draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), CardKit.col("gold"), 1.0)
	var box := Rect2(x + 14.0, r.position.y + 28.0, 170.0, 34.0 + 25.0 * lines.size())
	if box.end.x > r.end.x:
		box.position.x = x - 14.0 - box.size.x
	draw_rect(box, Color(CardKit.col("box"), 1.0))
	draw_rect(box, CardKit.col("edge"), false, 1.0)
	draw_string(CardKit.font("700"), box.position + Vector2(12, 22), CardKit.say("production.now") if i == count() - 1 else str(first + i), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, CardKit.col("quiet"))
	for k in lines.size():
		var y := box.position.y + 46.0 + 25.0 * k
		draw_rect(Rect2(box.position.x + 12.0, y - 11.0, 12.0, 12.0), lines[k].colour)
		draw_string(CardKit.font("500"), Vector2(box.position.x + 32.0, y), str(lines[k].name), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, CardKit.col("ink"))
		draw_string(CardKit.font("800"), Vector2(box.position.x, y), LineChart._num(float(lines[k].values[i])), HORIZONTAL_ALIGNMENT_RIGHT, box.size.x - 12.0, 19, CardKit.col("ink"))
