extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## G3 (plots, checks and cliffs run): does the well stand on its piazza, whatever the player does with it? Played with the real mouse in a saved game, or in a new one: a new
## town's well is placed and its piazza raised, made bigger, raised again and lowered with the buttons on its card; a second well is placed; a piazzetta is drawn;
## a stall is put on each of them. Then the game is saved and loaded, and the piazza raised once more. Each time the foot of whatever stands on the paving is held
## against the paving as it is DRAWN (read from its mesh), and the way over the paving to the well against the height people walk at.
## (tests/qa/piazza_level.gd goes through every level of the piazzas that are there already, without a window.) It needs a window:
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility \
##     --resolution 1600x900 -- --play --qa=res://tests/qa/piazza_clicks.gd [--qasave=<slot>]
## Prints a line a step and "Piazza clicks: N looked at, M wrong". With --out=<dir>: a picture of each step too (then in the PC renderer).

static var kept := {}                  # the script starts again after the load

var m
var hand                               # the mouse and keys (tests/play/play_test.gd)
var f: PlotField
var seen := 0
var bad := 0
var shots := 0


func run(main) -> void:
	m = main
	hand = m.play("play_test")
	f = m.field
	m.get_viewport().disable_3d = true
	Chart.on = false                       # (the other islands need not be charted, and a town is founded at once: not the question here)
	Founding.cfg().on = false
	await _settle()
	if not kept.is_empty():
		await _after_load()
		return
	for id in Towns.ids():
		_rich(Towns.book(int(id)))
	var pair := _springs()
	if pair.is_empty():
		print("Piazza clicks: no two free springs near each other in this game: WRONG")
		m.get_tree().quit(1)
		return
	var n0 := f.services.size()
	await _place("fountain", pair[0])
	if f.services.size() == n0:
		print("the well could not be placed at %s: '%s'" % [str(pair[0]), f.note])
		m.get_tree().quit(1)
		return
	var s: Dictionary = f.services[-1]
	_rich(Towns.book(int(s.town)))
	await _look(s, "a new town's well, just placed")
	await _stall(s)
	await _look(s, "with a stall")
	for step in [["PiazzaUp", 3], ["PiazzaGrow", 1], ["PiazzaUp", 2], ["PiazzaGrow", 1], ["PiazzaDown", 2]]:
		for k in int(step[1]):
			await _button(s, str(step[0]))
		await _look(s, {"PiazzaUp": "raised", "PiazzaGrow": "made bigger", "PiazzaDown": "lowered"}[step[0]] + " (%d press%s)" % [int(step[1]), "" if int(step[1]) == 1 else "es"])
	for k in 20:
		var was := float(s.pad_y)
		await _button(s, "PiazzaDown")
		if is_equal_approx(was, float(s.pad_y)):
			break
	await _look(s, "at the lowest")
	for k in 3:
		await _button(s, "PiazzaUp")
	await _look(s, "raised again (3 presses)")

	# a second well: the game asks which it is to be
	n0 = f.services.size()
	await _place("fountain", pair[1])
	if f.second_box != null:
		await hand._in_press("AskSecond", f.second_box)
	await _away()
	await _settle()
	var two: Dictionary = f.services[-1]
	_count(f.services.size() == n0 + 1 and Towns.is_second(str(two.kind)), "a second well is there")
	if f.services.size() > n0:
		await _look(two, "a second well")
		print("  buttons on the second well's card: %s" % await _buttons(two))

	# a piazzetta, drawn
	var q := _pz_spots(s.at)
	if q.is_empty():
		print("  no room for a piazzetta here")
	else:
		n0 = f.services.size()
		await _view(q[0], 60.0)
		await hand._in_build("piazzetta")
		for p in q:
			await hand._in_click(hand._in_at(p))
		await _away()
		await _settle()
		_count(f.services.size() == n0 + 1, "a piazzetta is there")
		if f.services.size() > n0:
			var pz: Dictionary = f.services[-1]
			await _stall(pz)
			await _look(pz, "a drawn piazzetta with a stall")
			print("  buttons on the piazzetta's card: %s" % await _buttons(pz))
			await _look(two, "the second well again")
	kept = {"seen": seen, "bad": bad, "shots": shots, "at": s.at, "pad": float(s.pad_y), "all": f.services.filter(func(o): return Towns.has_piazza(str(o.kind))).map(func(o): return [o.at, float(o.get("pad_y", 0.0))])}
	f.save_game("piazza_clicks")
	f.load_game("piazza_clicks")


func _after_load() -> void:
	seen = kept.seen
	bad = kept.bad
	shots = kept.shots
	for a in kept.all:
		var o = _svc(a[0])
		_count(o != null and absf(float(o.get("pad_y", 0.0)) - float(a[1])) < 0.001, "after the load the piazza at %s is as high as before" % str((a[0] as Vector2).round()), false)
		if o != null and o.has("pad_y"):
			await _look(o, "loaded", false)
	var s: Dictionary = _svc(kept.at)
	for k in 2:
		await _button(s, "PiazzaUp")
	await _look(s, "saved, loaded and raised (2 presses)")
	print("Piazza clicks: %d looked at, %d wrong" % [seen, bad])
	m.get_tree().quit(1 if bad > 0 else 0)


func _svc(at: Vector2):
	for o in f.services:
		if (o.at as Vector2).distance_to(at) < 0.1:
			return o
	return null


func _count(good: bool, what: String, say := true) -> void:
	seen += 1
	if not good:
		bad += 1
	if say or not good:
		print("  %s%s" % [what, "" if good else ": WRONG"])


func _rich(b: Dictionary) -> void:
	b.stock["stone"] = 9999
	b.purse = 99999


func _settle() -> void:
	for i in 12:
		await m.get_tree().process_frame
	f.finish_steps()
	for i in 4:
		await m.get_tree().process_frame


## Two free springs a second well's distance apart, furthest from the towns that are there.
func _springs() -> Array:
	var free := f.springs().filter(func(q): return f.services.all(func(o): return (o.at as Vector2).distance_to(q) > 45.0))
	var best := []
	var most := -1.0
	for a in free:
		for b in free:
			var d := (a as Vector2).distance_to(b)
			if a == b or d < 30.0 or d > float(Towns.cfg.second_well.near) - 4.0 or Island.which(a.x, a.y) != Island.which(b.x, b.y):
				continue
			var hs := f.level_heights(a)
			var steep := float(Levelling.spread(hs).hi) - float(Levelling.spread(hs).lo)
			var other := f.second_town(a)
			if not other.is_empty():
				continue
			if steep > most:
				most = steep
				best = [a, b]
	print("two free springs: %s; the ground under the first piazza rises %.1f m" % [str(best), most])
	return best


func _view(q: Vector2, dist := 55.0) -> void:
	await hand._in_look(q, dist)


func _away() -> void:
	await hand._in_key(KEY_ESCAPE)
	await hand._in_key(KEY_ESCAPE)


func _place(kind: String, q: Vector2) -> void:
	await _view(q)
	var why: String = await hand._in_build(kind)
	if why != "":
		print("  Build, %s: %s" % [kind, why])
	await hand._in_click(hand._in_at(q))
	if f.second_box == null:
		await _away()
	await _settle()


func _stall(s: Dictionary) -> void:
	var n0 := f.services.size()
	for r in [5.5, 4.6, 3.6, 2.5, 0.0]:
		for k in 8:
			await _place("fish_stall", (s.at as Vector2) + Vector2.from_angle(TAU * k / 8.0) * r)
			if f.services.size() > n0:
				return
	print("  no stall could be put on the piazza at %s: '%s'" % [str((s.at as Vector2).round()), f.note])


## The card of a well: click it, its Piazza tab, and a button.
func _open(s: Dictionary) -> void:
	await hand._wl_tool("select")
	await _view(s.at)
	await hand._in_click(hand._in_at(s.at))
	if f.picker_box.find_child("Tab1", true, false) != null:
		await hand._in_press("Tab1", f.picker_box)


func _button(s: Dictionary, nm: String) -> void:
	_rich(Towns.book(int(s.get("town", 0))))
	await _open(s)
	var pressed: bool = await hand._in_press(nm, f.picker_box)
	if not pressed:
		print("  the button %s is not on the card" % nm)
	await _away()
	await _settle()


func _buttons(s: Dictionary) -> String:
	await _open(s)
	var out := f.picker_box.find_children("*", "Button", true, false).filter(func(b): return (b as Button).is_visible_in_tree()).map(func(b): return (b as Button).text.strip_edges())
	await _away()
	return ", ".join(out)


## The height of the paving drawn at a spot (the highest level face of the piazza's own mesh there), or NAN.
func _paving(root: Node3D, q: Vector2) -> float:
	var top := NAN
	for n: MeshInstance3D in root.find_children("Piazza", "MeshInstance3D", true, false):
		for k in n.mesh.get_surface_count():
			var A := n.mesh.surface_get_arrays(k)
			var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
			var I: PackedInt32Array = A[Mesh.ARRAY_INDEX] if A[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(V.size()))
			for t in range(0, I.size() - 2, 3):
				var a := n.global_transform * V[I[t]]
				var b := n.global_transform * V[I[t + 1]]
				var c := n.global_transform * V[I[t + 2]]
				if maxf(a.y, maxf(b.y, c.y)) - minf(a.y, minf(b.y, c.y)) > 0.05:
					continue
				if Geometry2D.point_is_inside_triangle(q, Vector2(a.x, a.z), Vector2(b.x, b.z), Vector2(c.x, c.z)) and (is_nan(top) or a.y > top):
					top = a.y
	return top


## Everything on the piazza of `s`: its foot against the drawn paving; and people can walk over the paving to the well.
func _look(s: Dictionary, what: String, shoot := true) -> void:
	var roots := f.services_node.get_children().filter(func(n): return n.has_meta("svc_at") and not n.is_queued_for_deletion())
	var own: Node3D = null
	for n in roots:
		if (n.get_meta("svc_at") as Vector2).distance_to(s.at) < 0.1:
			own = n
	if own == null:
		_count(false, "%s: nothing is drawn at %s" % [what, str(s.at)])
		return
	var words := []
	if s.has("pad_y"):                                        # the hill is cut away wherever it stood higher than the paving
		var over := 0
		var mr: Rect2 = f.maps_rect()
		for ix in range(-40, 41):
			for iz in range(-40, 41):
				var q := (s.at as Vector2) + Vector2(ix, iz) * 0.5
				if Towns.on_piazza(s.at, q, -0.4) and f.height_raw(q.x, q.y) > float(s.pad_y) + 0.2:
					var c := Vector2i((f.map_spot(q) - mr.position) / PlotField.CUT_CELL)
					if f.cut[c.y * int(mr.size.x / PlotField.CUT_CELL) + c.x] == 0:
						over += 1
		seen += 1
		if over > 0:
			bad += 1
			words.append("the hill still lies over %.0f m² of it WRONG" % (over * 0.25))
	for n in roots:
		var at: Vector2 = n.get_meta("svc_at")
		var kind := str(n.get_meta("svc_kind"))
		if (n != own and not Towns.on_piazza(s.at, at)) or (n == own and Towns.is_piazzetta(kind)):
			continue
		var pave := _paving(own, at + Vector2(2.2, 0.3)) if n == own else _paving(own, at + Vector2(0.07, 0.04))   # (not on the very edge of a stone)
		var foot := (n as Node3D).global_position.y
		seen += 1
		var good := not is_nan(pave) and absf(foot - pave) <= 0.12
		if not good:
			bad += 1
		words.append("%s foot %.2f, paving %.2f%s" % [kind, foot, pave, "" if good else " WRONG"])
	var where := Vector2.ZERO
	var worst := 0.0                                          # the way in: from 1.6 m to 5 m out, all round
	for k in 16:
		for r in [1.6, 3.0, 5.0]:
			var q: Vector2 = (s.at as Vector2) + Vector2.from_angle(TAU * k / 16.0) * float(r)
			var p := _paving(own, q)
			if not is_nan(p) and absf(f.walk_y(q) - p) > worst:
				worst = absf(f.walk_y(q) - p)
				where = q
	seen += 1
	if worst > 0.12:
		bad += 1
	print("  %s, %d m², level %.2f: %s; people walk within %.2f m of the paving%s" % [what, int(PI * pow(Towns.radius_at(s.at), 2.0)), float(s.get("pad_y", s.y)), "; ".join(words), worst, "" if worst <= 0.12 else " WRONG, at %s they walk at %.2f" % [str(where.snapped(Vector2(0.1, 0.1))), f.walk_y(where)]])
	if QA.arg("out") != "" and shoot:
		await _shot(s, what)


func _shot(s: Dictionary, what: String) -> void:
	shots += 1
	m.get_viewport().disable_3d = false
	var hidden := []
	for c in m.find_children("*", "CanvasLayer", true, false):
		if (c as CanvasLayer).visible:
			(c as CanvasLayer).visible = false
			hidden.append(c)
	m.sun_follows = false
	m._set_time(10.0)
	QA.look(m, Vector3(s.at.x, float(s.get("pad_y", s.y)) + 0.5, s.at.y), float(QA.arg("yaw", "30")), -28.0, 30.0)
	await QA.snap(m, "%s/%02d-%s.png" % [QA.arg("out"), shots, what.replace(" ", "-").replace(",", "").replace("(", "").replace(")", "").replace("'", "")], 8)
	for c in hidden:
		c.visible = true
	m.get_viewport().disable_3d = true


## Three spots beside a lane, near `near` first, where a piazzetta may be built (as in half_drawn.gd), on ground that is not steep: high up a steep slope its flight
## of steps grows so long that it comes down across whatever lies below, another piazza too.
func _pz_spots(near: Vector2) -> Array:
	var best := []
	var d := INF
	for li in f.plots.lines.size():
		var ln: Dictionary = f.plots.lines[li]
		for k in range(4, ln.pts.size() - 24, 6):
			for g in [1.0, -1.0]:
				var a: Vector2 = (ln.pts[k] as Vector2) + (ln.nrm[k] as Vector2) * g * (f.plots.half_w + 0.4)
				if a.distance_to(near) >= d:
					continue
				var b: Vector2 = a + ((ln.pts[k + 16] as Vector2) - (ln.pts[k] as Vector2)).normalized() * 9.0
				var c: Vector2 = a + (ln.nrm[k] as Vector2) * g * 9.0
				if _gentle(a, b, c) and str(f.piazzetta_plan(PlotField.piazzetta_rect(a, b, c)).why) == "":
					best = [a, b, c]
					d = a.distance_to(near)
	for r in range(18, 60, 3):                                # no lane near (a new game): on open ground
		for k in 24:
			if d <= float(r):
				return best
			var a := near + Vector2.from_angle(TAU * k / 24.0) * r
			for t in 4:
				var b := a + Vector2.from_angle(t * PI / 4.0) * 9.0
				var c := a + Vector2.from_angle(t * PI / 4.0 + PI / 2.0) * 9.0
				if _gentle(a, b, c) and str(f.piazzetta_plan(PlotField.piazzetta_rect(a, b, c)).why) == "":
					return [a, b, c]
	return best


func _gentle(a: Vector2, b: Vector2, c: Vector2) -> bool:
	var hs := [a, b, c, b + c - a].map(func(q): return PlotField.height_raw(q.x, q.y))
	return float(hs.max()) - float(hs.min()) < 3.0
