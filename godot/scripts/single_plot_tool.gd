extends RefCounted
## PLOT1 (31 Dec 2026): the Plots tool's second way, one plot with one house: its corners, what is seen while it is drawn or pulled, its two buttons, and the plan it makes. Which house fits is
## scripts/single_plot.gd; numbers and words are data/single_plot.json. Used by preload, without a class_name; PlotField.singles() has it.
##
## Four clicks. From the second corner on the house stands there and follows the pointer: the outline at once, the house a moment later, first as a plain shape and, when the pointer rests, as it will be
## built. Red = no house, with the reason beside the pointer. The plot is then a zone of plot_draw.gd with "one": true, "turn" (which front), "fronts" (how many there are) and "looks": hammer, bin, undo
## and save are those of every drawn shape. Pulling a corner later shows the same.

const Rules := preload("res://scripts/single_plot.gd")

var f: PlotField
var rules: Rules
var turn := 0                               # which front, for the plot being drawn
var now := {}                               # what fits the shape under the hand: what Rules.plan gives, and "C" (its corners), "h" (the house as it will stand), "for"
var ms := {}                                # how long things took (for the checks): "look" = the longest piece in one picture, "all" = the last whole search, "model"
var _looks := {}                            # how the house being drawn is painted
var _for := 0                               # what the search under way is for
var _job := {}
var _still := 0                             # when the plan last changed
var _models := {}                           # "hand" or a planned house's id -> {"sig", "node"}
var _dressed := {}                          # a planned house's id -> [what it hangs on, the house as it will stand]
var _tag: PanelContainer
var _spent := 0
var _stale := false                         # what is drawn under the hand is not what `now` says


func _init(field: PlotField) -> void:
	f = field
	Rules.ready()
	rules = Rules.new(field)


static func offers() -> bool:
	Rules.ready()
	return bool(Rules.cfg.on) and PlotDraw.on()


## Is one plot drawn at a time?
func on() -> bool:
	return PlotDraw.one and f.tool == "zone" and offers()


func one(zid: int) -> bool:
	return PlotDraw.zones.has(zid) and bool(PlotDraw.zones[zid].get("one", false))


## Is a corner of this finished plot being pulled now?
func pulling(zid := -1) -> bool:
	return f.zd_drag >= 0 and f.zd_drag_zone >= 0 and one(f.zd_drag_zone) and (zid < 0 or zid == f.zd_drag_zone)


func pick(single: bool) -> void:
	if PlotDraw.one == single:
		return
	if not PlotDraw.drawing.is_empty():
		PlotDraw.snapshot()
		PlotDraw.drawing = []
	PlotDraw.one = single
	drop()
	f.note = ""
	f._zd_changed()


## Nothing in the hand any more.
func drop() -> void:
	now = {}
	turn = 0
	_for = 0
	_job = {}
	_looks = {}
	_no_model("hand")


## The tool was put away, or a new game begins.
func away() -> void:
	if _models.is_empty() and now.is_empty() and _job.is_empty() and (_tag == null or not _tag.visible):
		return
	drop()
	for k in _models.keys():
		_no_model(k)
	_dressed = {}
	if _tag != null:
		_tag.visible = false


# ------------------------------------------------------------------ the corners

## The corner under the pointer: caught by a lane, a piazza or a house as in every drawn shape; else where it makes a right angle, or the fourth corner of a parallelogram.
func corner(s: Dictionary) -> Dictionary:
	var d := PlotDraw.drawing
	if str(s.kind) != "" or d.size() < 2 or not PlotDraw.snap_on or f.zd_drag >= 0:
		return s
	var near := minf(PlotDraw.reach(f._zd_ppm(f._hover)), 1.5)
	var p: Vector2 = s.p
	if d.size() == 3:
		var q: Vector2 = (d[0].p as Vector2) + (d[2].p as Vector2) - (d[1].p as Vector2)
		if q.distance_to(p) < near:
			s["p"] = q
		return s
	var side := ((d[1].p as Vector2) - (d[0].p as Vector2)).normalized()
	var off := (p - (d[1].p as Vector2)).dot(side)
	if absf(off) < near * 0.7:
		s["p"] = p - side * off
	return s


static func loose(p: Vector2) -> Dictionary:
	return {"p": p, "ring": "", "s": 0.0, "corner": false, "kind": ""}


## The plot as it would be if he clicked now ([] = there is no shape yet).
func corners() -> Array:
	if pulling():
		return PlotDraw.zones[f.zd_drag_zone].pts
	var d := PlotDraw.drawing
	if d.size() < 2:
		return []
	if f.zd_drag >= 0 or f.zd_hover.is_empty():
		return d if d.size() > 2 else []
	var s: Dictionary = f.zd_hover
	if d.size() > 2:
		return d if f._zd_screen(d[0].p).distance_to(f._zd_screen(s.p)) <= float(PlotDraw.cfg.close_px) else d + [s]
	return d + [s, loose((d[0].p as Vector2) + (s.p as Vector2) - (d[1].p as Vector2))]


# ------------------------------------------------------------------ what fits

## The pointer or a corner has moved: which house fits now?
func look() -> void:
	var C := corners()
	if C.is_empty():
		if not now.is_empty() or not _job.is_empty():
			var t := turn
			drop()
			turn = t
		return
	var key := _key(C)
	if key == _for:
		return
	_for = key
	_still = Time.get_ticks_msec()
	_job = _begin(C)
	_go_on()


func _key(C: Array) -> int:
	return hash([C.map(func(c): return ((c.p as Vector2) / float(Rules.cfg.find.step_m)).round()), _turn(), f._zd_key(), f.zd_drag_zone])


func _turn() -> int:
	return int(PlotDraw.zones[f.zd_drag_zone].get("turn", 0)) if pulling() else turn


func _begin(C: Array) -> Dictionary:
	var paint := _looks
	var mine := ""
	if pulling():
		var z: Dictionary = PlotDraw.zones[f.zd_drag_zone]
		paint = z.looks
		mine = _pid(z)
	elif paint.is_empty():
		_looks = rules.looks(PlotDraw.drawing[0].p)
		paint = _looks
	var J := rules.begin(PlotDraw.outline(C, f.zd_rings()), C[0].p, _turn(), paint, mine)
	J["C"] = C.duplicate(true)
	J["for"] = _for
	return J


static func _pid(z: Dictionary) -> String:
	return str((z.houses as Dictionary).keys()[0]) if not (z.houses as Dictionary).is_empty() else ""


## Some milliseconds of the search in each picture; the outline has followed the pointer already.
func _go_on() -> void:
	if _job.is_empty():
		return
	var t0 := Time.get_ticks_usec()
	while not rules.step(_job):
		if Time.get_ticks_usec() - t0 > float(Rules.cfg.find.each_ms) * 1000.0:
			_note_time(t0)
			return
	_found(_job)
	_job = {}
	_note_time(t0)


func _note_time(t0: int) -> void:
	var t := (Time.get_ticks_usec() - t0) / 1000.0
	_spent = _spent + int(t * 1000.0)
	ms["look"] = maxf(float(ms.get("look", 0.0)), t)
	if _job.is_empty():
		ms["all"] = _spent / 1000.0
		_spent = 0


func _found(J: Dictionary) -> void:
	now = J.out
	now["C"] = J.C
	now["for"] = J["for"]
	if now.why == "":
		now["h"] = rules.dress(now.house, str(J.mine))
	elif PlotDraw.drawing.size() == 2 and not pulling() and now.why == "small":      # (the pointer has hardly left the second corner)
		now["why"] = "soon"
	_no_model("hand")
	_stale = true
	_say_now()


func _say_now() -> void:
	if f.game_ui and f.game_ui.strip_hint:
		f.game_ui.strip_hint.text = f.tool_hint()


## The answer for the shape as it is at this moment, all in one go if it is not known yet. Its "C" are the corners it holds for: a click lands a hair beside where the pointer was, and the house that was
## shown is the one to build, so the plot takes those.
func _answer(C: Array) -> Dictionary:
	if not now.is_empty() and now.has("C") and now.C.size() == C.size() and _job.is_empty() and (int(now["for"]) == _key(C) or range(C.size()).all(func(i): return (now.C[i].p as Vector2).distance_to(C[i].p) < 0.05)):
		return now
	_for = _key(C)
	var J := _begin(C)
	while not rules.step(J):
		pass
	_job = {}
	_found(J)
	return now


# ------------------------------------------------------------------ the plan it makes

## Is a house in hand that Shift + wheel turns (DEMO-ROTATE; was R and T): one being drawn, or a chosen one with more than one front?
func turns() -> bool:
	if f.tool != "zone" or not f.zd_on():
		return false
	if not PlotDraw.drawing.is_empty():
		return on()
	return one(PlotDraw.picked) and int(PlotDraw.zones[PlotDraw.picked].get("fronts", 1)) > 1



## Another front, for the plot being drawn or the one that is picked.
func turn_by(n: int) -> bool:
	if on() and not PlotDraw.drawing.is_empty():
		turn += n
		look()
		return true
	var zid := PlotDraw.picked
	if f.tool != "zone" or not one(zid) or not PlotDraw.drawing.is_empty() or int(PlotDraw.zones[zid].get("fronts", 1)) < 2:
		return on() or one(zid)
	PlotDraw.snapshot()
	PlotDraw.zones[zid]["turn"] = int(PlotDraw.zones[zid].get("turn", 0)) + n
	var why := fill(zid)
	if why != "":
		_back_to(zid)
		f._zd_say(_kept(why))
	else:
		f.replan_plots()
	f._zd_changed()
	return true


## The last corner, or Enter: the house that is shown is planned. True when it is.
func finish(last := {}) -> bool:
	var d := PlotDraw.drawing
	var C: Array = d + [last] if not last.is_empty() else corners()
	if C.size() < 3:
		f._zd_say(Rules.words("need"))
		return false
	var P := _answer(C)
	if P.why != "":
		f._zd_say(Rules.words("none") % Rules.words("small" if P.why == "soon" else P.why).to_lower())
		return false
	var t0 := Time.get_ticks_usec()
	PlotDraw.snapshot()
	PlotDraw.drawing = []
	C = P.C
	var zid := PlotDraw.add_zone(C, P.piece, f.owner_town(P.piece.at, true))
	var z: Dictionary = PlotDraw.zones[zid]
	z["one"] = true
	z["turn"] = turn
	z["looks"] = _looks
	z["shape"] = zid
	_put(zid, P)
	if _models.has("hand"):                                       # (the same house goes on standing there)
		_models[_pid(z)] = _models.hand
		_models.erase("hand")
	PlotDraw.picked = zid
	drop()
	PlotDraw.version += 1
	f.note = ""                                                   # (the line over the tool bar says it: hint())
	f.replan_plots()                                             # (draws and says everything anew: once is enough)
	ms["finish"] = (Time.get_ticks_usec() - t0) / 1000.0
	return true


func _put(zid: int, P: Dictionary) -> void:
	var z: Dictionary = PlotDraw.zones[zid]
	var pid := _pid(z)
	if pid == "":
		pid = PlotDraw.new_pid(zid)
	var h: Dictionary = (P.house as Dictionary).duplicate(true)
	h["pid"] = pid
	h["zone"] = zid
	h["hand"] = true
	z.houses = {pid: h}
	z.wedges = []
	z.poly = P.piece.poly
	z.holes = P.piece.holes
	z.at = P.piece.at
	z["fronts"] = int(P.fronts)
	z["had"] = true
	z["why"] = ""


## The house of a finished plot looked for again: "" = it stands, else why not (then nothing has changed).
func fill(zid: int) -> String:
	var z: Dictionary = PlotDraw.zones[zid]
	var P := rules.plan(PlotDraw.outline(z.pts, f.zd_rings()), z.pts[0].p, int(z.get("turn", 0)), z.looks, _pid(z))
	if P.why == "":
		_put(zid, P)
	return str(P.why)


## A corner of a finished plot was pulled and let go.
func reshape(zid: int) -> void:
	var t0 := Time.get_ticks_usec()
	var P := _answer(PlotDraw.zones[zid].pts)                     # (asked while it still counts as pulled)
	f.zd_drag = -1
	f.zd_drag_zone = -1
	if P.why != "":
		_back_to(zid)
		f._zd_say(_kept(P.why))
		f._zd_changed()
		return
	PlotDraw.zones[zid].pts = P.C
	_put(zid, P)
	var pid := _pid(PlotDraw.zones[zid])
	if _models.has("hand"):
		_no_model(pid)
		_models[pid] = _models.hand
		_models.erase("hand")
	PlotDraw.version += 1
	f.replan_plots()
	ms["reshape"] = (Time.get_ticks_usec() - t0) / 1000.0


## As it was before the step just begun.
func _back_to(zid: int) -> void:
	var was: Dictionary = PlotDraw.undo.pop_back()
	if was.zones.has(zid):
		PlotDraw.zones[zid] = was.zones[zid]


func _kept(why: String) -> String:
	return Rules.words("kept") % Rules.words("small" if why == "soon" else why).to_lower()


## A lane or a piazza has come to a plot whose house had none: its house turns to it. True when it did.
func road_came(zid: int) -> bool:
	var z: Dictionary = PlotDraw.zones[zid]
	var pid := _pid(z)
	if pid == "" or bool(z.houses[pid].get("road", true)):
		return false
	var P := rules.plan(PlotDraw.outline(z.pts, f.zd_rings()), z.pts[0].p, 0, z.looks, pid)
	if P.why != "" or not bool(P.house.get("road", true)):
		if f.zd_reached(z.houses[pid]):
			z.houses[pid]["road"] = true
			return true
		return false
	z["turn"] = 0
	_put(zid, P)
	return true


# ------------------------------------------------------------------ what is seen

## Every picture while the Plots tool is in hand.
func tick() -> void:
	_go_on()
	var want := {}
	if f.show_houses:
		if now.get("why", "none") == "" and _job.is_empty() and not corners().is_empty() and Time.get_ticks_msec() - _still >= int(Rules.cfg.find.rest_ms):
			want["hand"] = now.h
		for zid in PlotDraw.zones:
			if one(zid) and not pulling(zid):
				var pid := _pid(PlotDraw.zones[zid])
				if pid != "":
					want[pid] = _as_built(pid, PlotDraw.zones[zid].houses[pid])
	for k in _models.keys():
		if not want.has(k) or int(_models[k].sig) != _sig(want[k]):
			if k == "hand" or not want.has(k):
				_no_model(k)
	for k in want:
		if _models.has(k) and int(_models[k].sig) == _sig(want[k]):
			continue
		_no_model(k)
		var t0 := Time.get_ticks_usec()
		_models[k] = {"sig": _sig(want[k]), "node": _model(want[k])}
		ms["model"] = (Time.get_ticks_usec() - t0) / 1000.0
		if k == "hand":
			_stale = true
		break                                                      # (one in each picture)
	if _stale:
		f._zd_draw_lines()
	_place_tag()


func _as_built(pid: String, h: Dictionary) -> Dictionary:
	var key := hash([h.poly, h.path, f._usable.size(), f.plots.paths.size(), f.services.size(), Play.fixed.size()])
	if not _dressed.has(pid) or int(_dressed[pid][0]) != key:
		_dressed[pid] = [key, rules.dress(h, pid)]
	return _dressed[pid][1]


static func _sig(h: Dictionary) -> int:
	return hash([h.poly, h.floor_y, h.door_at, h.faces, h.buried, h.doors, h.seed])


## What the house is built from, without taking a stone or a roof out of the town's list for it.
func spec(h: Dictionary) -> Dictionary:
	var c := h.duplicate(true)
	c["pid"] = "single:shown"
	var b := Towns.book(int(c.town))
	var hq: Array = b.get("home_stone", [])
	Play.stone_of[c.pid] = str(hq[0]) if not hq.is_empty() else str(b.get("stone_origin", Origins.of_island(f.isle_name(c.m))))
	var out := f.house_spec(c, "Shown")
	Play.stone_of.erase(c.pid)
	Play.roof_of.erase(c.pid)
	return out


func _model(h: Dictionary) -> Node3D:
	var node: Node3D = f.build_house.call(spec(h))
	for g in node.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).transparency = float(Rules.cfg.show.clear)
	return node


func _no_model(k: String) -> void:
	if _models.has(k):
		if is_instance_valid(_models[k].node):
			(_models[k].node as Node).queue_free()
		_models.erase(k)


static func colour(n: String) -> Color:
	var c: Array = Rules.cfg.show[n]
	return Color(c[0], c[1], c[2], c[3])


## The plot under the hand: its outline, its free ground, the front, and the house as a plain shape until it stands there itself.
func draw(mb: MeshBuilder, mpp: float) -> void:
	_stale = false
	var C := corners()
	if C.is_empty():
		return
	var good: bool = now.is_empty() or now.why in ["", "soon"]
	var ring := PlotDraw.outline(C, f.zd_rings())
	if ring.size() < 3:
		return
	if good and not now.is_empty() and not (now.piece as Dictionary).is_empty() and _job.is_empty() and not _models.has("hand"):      # (never over the house itself)
		_flat(mb, now.piece.poly, colour("free"))
	elif not good:
		_flat(mb, ring, colour("no_fill"))
	_rim(mb, ring, [[mpp * 5.0, Color(0.17, 0.13, 0.09, 0.85), 0.14], [mpp * 3.0, colour("rim" if good else "no"), 0.16]])
	if good and now.has("h"):
		_front_bar(mb, now.h)
		if not _models.has("hand"):
			_mass(mb, now.h)


## Its outline: lines = [[how wide, colour, how high over the ground]]. The heights are asked for once for all of them, a metre apart (it is drawn over everything): it is made anew with every move.
func _rim(mb: MeshBuilder, ring: PackedVector2Array, lines: Array) -> void:
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		var L := a.distance_to(b)
		if L < 0.01:
			continue
		var n := (b - a).orthogonal() / L * 0.5
		var k := ceili(L)
		var p0 := a
		var y0 := PlotField.height(a.x, a.y)
		for j in k:
			var p1 := a.lerp(b, float(j + 1) / k)
			var y1 := PlotField.height(p1.x, p1.y)
			for l in lines:
				var o: Vector2 = n * float(l[0])
				var up := float(l[2])
				mb.quad("zline", f._v3(p0 - o, y0 + up), f._v3(p0 + o, y0 + up), f._v3(p1 + o, y1 + up), f._v3(p1 - o, y1 + up), Vector3.UP, l[1])
			p0 = p1
			y0 = y1


func _flat(mb: MeshBuilder, q: PackedVector2Array, c: Color) -> void:
	var tri := Geometry2D.triangulate_polygon(q)
	for i in range(0, tri.size(), 3):
		mb.tri("zline", f._g3(q[tri[i]], 0.12), f._g3(q[tri[i + 1]], 0.12), f._g3(q[tri[i + 2]], 0.12), Vector3.UP, c)


## Its door side: green (DEMO-ENTRY), or yellow while no lane reaches it, as on every planned house.
func _front_bar(mb: MeshBuilder, h: Dictionary) -> void:
	var a: Vector2 = h.poly[0]
	var b: Vector2 = h.poly[1]
	var o := -(h.back as Vector2)
	var c := PlotDraw.colour("front_noroad" if not bool(h.get("road", true)) else "front")
	mb.quad("zline", f._g3(a + o * 0.1, 0.2), f._g3(b + o * 0.1, 0.2), f._g3(b + o * 0.6, 0.2), f._g3(a + o * 0.6, 0.2), Vector3.UP, c)


## Walls, a roof, and the base under them where the ground falls away. Only the sides one can see (it is drawn over everything).
func _mass(mb: MeshBuilder, h: Dictionary) -> void:
	var cam := f.get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	var y := float(h.floor_y)
	var up := y + Kit.dim("ground_h") + Kit.dim("upper_h") * (int(h.floors) - 1)
	var top := up + float(Rules.cfg.show.roof_up)
	var P: Array = h.poly
	var n := P.size()
	var mid := f._v3(h.c, (y + up) * 0.5)
	var put := func(q: Array, c: Color) -> void:
		var nor: Vector3 = ((q[1] as Vector3) - q[0]).cross((q[2] as Vector3) - q[0]).normalized()
		if nor.dot((q[0] as Vector3) - mid) < 0.0:
			nor = -nor
		if nor.dot(eye - (q[0] as Vector3)) <= 0.0:
			return
		var cc := c.darkened(0.28 * (0.5 - 0.5 * nor.dot(Vector3(0.45, 0.75, 0.48))))
		cc.a = c.a
		for k in range(1, q.size() - 1):
			mb.tri("zline", q[0], q[k], q[k + 1], nor, cc)
	for i in n:
		var a: Vector2 = P[i]
		var b: Vector2 = P[(i + 1) % n]
		var la := PlotField.height(a.x, a.y)
		var lb := PlotField.height(b.x, b.y)
		if minf(la, lb) < y - 0.1:
			put.call([f._v3(a, minf(la, y)), f._v3(b, minf(lb, y)), f._v3(b, y), f._v3(a, y)], colour("base"))
		put.call([f._v3(a, maxf(y, minf(la, up))), f._v3(b, maxf(y, minf(lb, up))), f._v3(b, up), f._v3(a, up)], colour("wall"))
	if n == 4:                                                    # its ridge runs along the front
		var r0 := f._v3(((P[0] as Vector2) + P[3]) * 0.5, top)
		var r1 := f._v3(((P[1] as Vector2) + P[2]) * 0.5, top)
		put.call([f._v3(P[0], up), f._v3(P[1], up), r1, r0], colour("roof"))
		put.call([f._v3(P[2], up), f._v3(P[3], up), r0, r1], colour("roof"))
		put.call([f._v3(P[1], up), f._v3(P[2], up), r1], colour("wall"))
		put.call([f._v3(P[3], up), f._v3(P[0], up), r0], colour("wall"))
	else:
		for i in n:
			put.call([f._v3(P[i], up), f._v3(P[(i + 1) % n], up), f._v3(h.c, top)], colour("roof"))


## Beside the pointer: how large the house is, or why there is none.
func tag_text() -> String:
	if corners().is_empty() or now.is_empty() or now.why == "soon":
		return ""
	if now.why != "":
		return Rules.words(now.why)
	var h: Dictionary = now.house
	var t := Rules.words("size") % [float(h.w), float(h.d)]
	return t + "\n" + Rules.words("no_road") if not bool(h.get("road", true)) else t


func _place_tag() -> void:
	var t := tag_text()
	if t == "" or f.game_ui == null:
		if _tag != null:
			_tag.visible = false
		return
	if _tag == null or not is_instance_valid(_tag):
		_tag = PanelContainer.new()
		_tag.name = "OnePlotTag"
		_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := GameUI.panel_style()
		sb.set_content_margin_all(6)
		_tag.add_theme_stylebox_override("panel", sb)
		var l := GameUI.style_label(Label.new())
		l.name = "Words"
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tag.add_child(l)
		f.game_ui.add_child(_tag)
		f.game_ui.move_child(_tag, 0)
	var label: Label = _tag.get_node("Words")
	if label.text != t:
		label.text = t
		_tag.reset_size()
	label.modulate = Color(1.0, 0.55, 0.45) if now.why != "" else Color.WHITE
	_tag.visible = true
	var vs := f.get_viewport().get_visible_rect().size
	var held: Dictionary = PlotDraw.zones[f.zd_drag_zone].pts[f.zd_drag] if pulling() else f.zd_hover
	var at: Vector2 = (f._zd_screen(held.p) if not held.is_empty() else f.get_viewport().get_mouse_position()) + Vector2(24, 20)
	_tag.position = at.clamp(Vector2(8, 60), vs - _tag.size - Vector2(8, 120)).round()


# ------------------------------------------------------------------ words and buttons

func hint() -> String:
	var n := PlotDraw.drawing.size()
	if n == 0 and one(PlotDraw.picked):
		return Rules.words("done")
	return Rules.words(["start", "next", "third", "last"][mini(n, 3)])


func ui_key() -> String:
	return "one%s%s" % [offers(), PlotDraw.one]


## Two pictures over the tool bar, before Undo: several houses, or one.
func buttons(row: HBoxContainer) -> void:
	if f.tool != "zone" or not offers():
		return
	for single: bool in [false, true]:
		var n := "one" if single else "many"
		var b: Button = f.game_ui._button(row, "", GameUI.wrap_tip("%s\n%s" % [Rules.words(n), Rules.words(n + "_tip")]), pick.bind(single))
		b.name = "Plot_" + n
		b.icon = load("res://ui/tools/%s.svg" % ("own_plot" if single else "plots"))
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 26)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.custom_minimum_size = Vector2(46, 34)
		GameUI.square_style(b, PlotDraw.one == single, true)
