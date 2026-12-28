class_name LineChart
extends Control
## P2: a small line chart for the game's panels. It only draws what it is given: `series` =
## [{"name", "colour": Color, "values": [numbers]}], all on ONE scale from zero. `first` = the
## day number of the first value, `unit` = what the numbers count. With one value each it
## draws bars side by side. Moving the mouse over it shows that day's numbers.

var series: Array = []
var first := 1
var unit := ""
var empty_text := "Nothing recorded yet. The first numbers come with the next rent day."
var _hover := -1
## v1.170: extras for the production graph. shade = {"top": [numbers], "bottom": [numbers], "colour": Color}:
## the band between the two is filled where top is above bottom. numbered = [{"i": index of the day, "n": number}]:
## a numbered dot above that day with a dotted line down. A series may carry "dash": true (a dashed line),
## or (O5) "bars": true: a bar for each day from zero up, behind the lines.
var shade := {}
var numbered: Array = []

const PAD_L := 46.0
const PAD_R := 14.0
const PAD_T := 10.0
const PAD_B := 24.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_exited.connect(func():
		_hover = -1
		queue_redraw())


func show_data(s: Array, first_day: int, unit_words: String) -> void:
	series = s
	first = first_day
	unit = unit_words
	_hover = -1
	shade = {}
	numbered = []
	queue_redraw()


## v1.170: the band and the numbered marks (call after show_data).
func show_extras(band: Dictionary, dots: Array) -> void:
	shade = band
	numbered = dots
	queue_redraw()


func count() -> int:
	var n := 0
	for s in series:
		n = maxi(n, (s.values as Array).size())
	return n


## A round number at or above `v` for the top of the scale, and the step between lines.
static func scale_for(v: float) -> Array:
	if v <= 0.0:
		return [4.0, 1.0]
	var steps := [1.0, 2.0, 5.0]
	var mag := pow(10.0, floor(log(v) / log(10.0)) - 1.0)
	while true:
		for s in steps:
			var step: float = s * mag
			if step * 4.0 >= v:
				return [step * ceil(v / step), step]
		mag *= 10.0
	return [v, v]


func _plot() -> Rect2:
	return Rect2(PAD_L, PAD_T, maxf(10.0, size.x - PAD_L - PAD_R), maxf(10.0, size.y - PAD_T - PAD_B))


func _x(i: int, n: int, r: Rect2) -> float:
	return r.position.x + (r.size.x * 0.5 if n <= 1 else r.size.x * float(i) / float(n - 1))


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		var n := count()
		var r := _plot()
		var h := -1
		if n > 1:
			h = clampi(int(round((ev.position.x - r.position.x) / r.size.x * float(n - 1))), 0, n - 1)
		elif n == 1:
			h = 0
		if h != _hover:
			_hover = h
			queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	var fs := int(GameUI.cfg.sizes.quiet)
	var quiet := GameUI.col("quiet")
	var grid := GameUI.col("quiet", 0.16)
	var r := _plot()
	var n := count()
	if n == 0:
		draw_string(font, r.position + Vector2(0, r.size.y * 0.5), empty_text, HORIZONTAL_ALIGNMENT_LEFT, r.size.x, fs, quiet)
		return
	var top := 0.0
	for s in series:
		for v in s.values:
			top = maxf(top, float(v))
	for v2 in shade.get("top", []):
		top = maxf(top, float(v2))
	var sc := scale_for(top)
	var y_of := func(v: float) -> float:
		return r.end.y - r.size.y * clampf(v / float(sc[0]), 0.0, 1.0)
	var v := 0.0
	while v <= float(sc[0]) + 0.0001:                        # the level lines and their numbers
		var y: float = y_of.call(v)
		draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), grid if v > 0.0 else GameUI.col("quiet", 0.45), 1.0)
		var words := str(int(v)) if float(sc[1]) >= 1.0 else "%.1f" % v
		draw_string(font, Vector2(0, y + fs * 0.35), words, HORIZONTAL_ALIGNMENT_RIGHT, PAD_L - 8.0, fs, quiet)
		v += float(sc[1])
	if n == 1:                                              # one day: bars side by side, each with its number
		var w := minf(90.0, r.size.x / (series.size() * 2.0))
		for k in series.size():
			var val := float(series[k].values[0])
			var x := r.position.x + r.size.x * (float(k) + 0.5) / float(series.size()) - w * 0.5
			var y: float = y_of.call(val)
			draw_rect(Rect2(x, y, w, r.end.y - y), series[k].colour)
			draw_string(font, Vector2(x - 40.0, y - 5.0), _num(val), HORIZONTAL_ALIGNMENT_CENTER, w + 80.0, fs, GameUI.col("text"))
			draw_string(font, Vector2(x - 60.0, r.end.y + fs + 4.0), str(series[k].name), HORIZONTAL_ALIGNMENT_CENTER, w + 120.0, fs, quiet)
		return
	var marks := [0, n - 1] if n < 5 else [0, (n - 1) / 2, n - 1]   # day numbers along the bottom
	for i in marks:
		var a := HORIZONTAL_ALIGNMENT_LEFT if i == 0 else (HORIZONTAL_ALIGNMENT_RIGHT if i == n - 1 else HORIZONTAL_ALIGNMENT_CENTER)
		var x0 := _x(i, n, r) - (0.0 if i == 0 else (120.0 if i == n - 1 else 60.0))
		draw_string(font, Vector2(x0, r.end.y + fs + 4.0), "%s %d" % ["week" if NewTime.on else "day", first + i], a, 120.0, fs, quiet)
	if shade.has("top") and (shade.top as Array).size() == n and (shade.bottom as Array).size() == n:   # v1.170: the shortage band
		for i in range(1, n):
			var t0 := maxf(float(shade.top[i - 1]), float(shade.bottom[i - 1]))
			var t1 := maxf(float(shade.top[i]), float(shade.bottom[i]))
			if t0 - float(shade.bottom[i - 1]) <= 0.0 and t1 - float(shade.bottom[i]) <= 0.0:
				continue
			draw_colored_polygon(PackedVector2Array([Vector2(_x(i - 1, n, r), y_of.call(t0)), Vector2(_x(i, n, r), y_of.call(t1)),
				Vector2(_x(i, n, r), y_of.call(float(shade.bottom[i]))), Vector2(_x(i - 1, n, r), y_of.call(float(shade.bottom[i - 1])))]), shade.colour)
	for s in series:                                        # O5: bars, behind the lines
		if bool(s.get("bars", false)):
			_draw_bars(s, n, r, y_of)
	for m in numbered:                                      # v1.170: numbered causes, each above its day
		if int(m.i) < 0 or int(m.i) >= n:
			continue
		var mx := _x(int(m.i), n, r)
		var yy := r.position.y + 14.0
		while yy < r.end.y:
			draw_line(Vector2(mx, yy), Vector2(mx, minf(yy + 3.0, r.end.y)), GameUI.col("problem", 0.8), 1.0)
			yy += 7.0
		draw_circle(Vector2(mx, r.position.y + 4.0), 9.0, GameUI.col("problem_plate"))
		draw_arc(Vector2(mx, r.position.y + 4.0), 9.0, 0.0, TAU, 20, GameUI.col("problem"), 1.0, true)
		draw_string(font, Vector2(mx - 20.0, r.position.y + 4.0 + fs * 0.36), str(int(m.n)), HORIZONTAL_ALIGNMENT_CENTER, 40.0, fs, GameUI.col("text"))
	for s in series:
		if bool(s.get("bars", false)):
			continue
		var pts := PackedVector2Array()
		for i in (s.values as Array).size():
			pts.append(Vector2(_x(i, n, r), y_of.call(float(s.values[i]))))
		for i in range(1, pts.size()):                        # each piece on its own: a long polyline breaks up on steep pieces
			if bool(s.get("dash", false)):
				draw_dashed_line(pts[i - 1], pts[i], s.colour, 2.0, 7.0, true, true)
				continue
			draw_line(pts[i - 1], pts[i], s.colour, 2.0, true)
			draw_circle(pts[i], 1.0, s.colour)
		if pts.size() <= 12:
			for p in pts:
				draw_circle(p, 4.0, s.colour)
	if _hover >= 0 and _hover < n:                          # the day under the mouse
		var hx := _x(_hover, n, r)
		draw_line(Vector2(hx, r.position.y), Vector2(hx, r.end.y), GameUI.col("quiet", 0.6), 1.0)
		var lines := ["Day %d" % (first + _hover)]
		for s in series:
			if _hover < (s.values as Array).size():
				draw_circle(Vector2(hx, y_of.call(float(s.values[_hover]))), 5.0, GameUI.col("panel"))
				draw_circle(Vector2(hx, y_of.call(float(s.values[_hover]))), 4.0, s.colour)
				lines.append("%s: %s" % [str(s.name), _num(float(s.values[_hover]))])
		var bw := 0.0
		for l in lines:
			bw = maxf(bw, font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
		var box := Rect2(hx + 10.0, r.position.y + 4.0, bw + 34.0, lines.size() * (fs + 5.0) + 10.0)
		if box.end.x > r.end.x:
			box.position.x = hx - 10.0 - box.size.x
		draw_rect(box, GameUI.col("panel", 0.96))
		draw_rect(box, GameUI.col("accent"), false, 1.0)
		for i in lines.size():
			var ty := box.position.y + 6.0 + (i + 1) * (fs + 5.0) - 5.0
			if i > 0:
				draw_rect(Rect2(box.position.x + 8.0, ty - fs * 0.75, 10.0, 10.0), series[i - 1].colour)
			draw_string(font, Vector2(box.position.x + (8.0 if i == 0 else 24.0), ty), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, GameUI.col("text"))


## O5: one bar for each day; the first and the last stay inside the frame.
func _draw_bars(s: Dictionary, n: int, r: Rect2, y_of: Callable) -> void:
	var w := clampf(r.size.x / float(n) * 0.5, 1.0, 26.0)
	for i in (s.values as Array).size():
		if float(s.values[i]) <= 0.0:
			continue
		var y: float = y_of.call(float(s.values[i]))
		var x := clampf(_x(i, n, r) - w * 0.5, r.position.x + 1.0, r.end.x - w)
		draw_rect(Rect2(x, y, w, r.end.y - y), s.colour)


static func _num(v: float) -> String:
	return str(roundi(v)) if absf(v - round(v)) < 0.05 else "%.1f" % v
