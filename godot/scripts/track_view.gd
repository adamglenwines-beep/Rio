class_name TrackView
extends Node3D
## Plan T3 (v1.203): draws a tracked good on the map (Track has the rules): the good's picture over each
## place with its words, orange where something is stuck, and a green arrow along the way each load goes
## (live goods L1: no number on it; the amounts are on the marks). Made again only when the tracked good, the day or the town changes, and then at most
## every track.json redraw_s; between those nothing runs each frame but one comparison.

var field: PlotField
var build_ms := 0                      # how long the last making took
var builds := 0
var last := {"marks": [], "lines": []} # what is on show, every town together (for tests and the report)
var _sig := ""
var _wait := 0.0
var _line_mat: StandardMaterial3D
var _edge_mat: StandardMaterial3D


func sync(delta: float) -> void:
	_wait = maxf(0.0, _wait - delta)
	var sig := "%s|%d|%d|%d" % [Track.good, Track.version, field.track_tick, Records.today]
	if sig == _sig:
		return
	if Track.good != "" and _wait > 0.0 and _sig.begins_with(Track.good + "|%d|" % Track.version):
		return                                                # the town changed a moment ago: not again yet
	_sig = sig
	build()


func build() -> void:
	var t0 := Time.get_ticks_usec()
	for c in get_children():
		c.queue_free()
	last = {"marks": [], "lines": []}
	if Track.good == "" or not Track.on():
		return
	var C: Dictionary = Track.cfg
	_wait = float(C.redraw_s)
	for tid in Towns.ids():
		var res := Track.marks(field.track_facts(tid, Track.good))
		for m in res.marks:
			m["town"] = tid
		last.marks.append_array(res.marks)
		last.lines.append_array(res.lines)
	var pic := GameUI.icon(Track.icon_of(Track.good))
	var unit := float(C.unit)
	var col_text := _col(C.colours.text)
	var col_stuck := _col(C.colours.stuck)
	for m in last.marks:
		var at: Vector2 = m.at
		var pos := Vector3(at.x, maxf(0.0, PlotField.height(at.x, at.y)) + float(C.above), at.y)
		var stuck := bool(m.stuck)
		if pic != null:
			var sp := Sprite3D.new()
			sp.texture = pic
			sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			sp.fixed_size = true
			sp.no_depth_test = true
			sp.render_priority = 6
			sp.pixel_size = unit * float(C.icon) / float(pic.get_width())
			sp.position = pos
			if stuck:
				sp.modulate = col_stuck.lerp(Color.WHITE, 0.35)
			add_child(sp)
		var lb := Label3D.new()
		var words: Array = ([str(m.head)] if m.has("head") else []) + (m.lines as Array)
		lb.text = "\n".join(words) if pic != null else Records.name_of(Track.good) + "\n" + "\n".join(words)
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.fixed_size = true
		lb.no_depth_test = true
		lb.render_priority = 7
		lb.outline_render_priority = 6
		lb.pixel_size = unit
		lb.font_size = int(C.font)
		lb.outline_size = int(C.outline)
		lb.outline_modulate = Color(0.08, 0.07, 0.06, 0.95)
		lb.modulate = col_stuck if stuck else (_col(C.colours.site) if m.roles == ["site"] else col_text)
		var rows: int = lb.text.count("\n") + 1
		lb.offset = Vector2(0, -(float(C.icon) * 0.5 + 4.0 + float(rows) * float(C.font) * 0.66)) if pic != null else Vector2.ZERO
		lb.position = pos
		add_child(lb)
	if not (last.lines as Array).is_empty():
		_lines(C)
	build_ms = int((Time.get_ticks_usec() - t0) / 1000)
	builds += 1


func _col(a: Array) -> Color:
	return Color(a[0], a[1], a[2], a[3] if a.size() > 3 else 1.0)


## Live goods L1: the loads on the move, as green arrows along the ways they take: joined where lines share
## a stretch, side by side where they go opposite ways, a thin dark rim, and no number (Track has the rules).
func _lines(C: Dictionary) -> void:
	if _line_mat == null:
		_line_mat = _flat_mat(5)
		_edge_mat = _flat_mat(4)
	var mb := MeshBuilder.new()
	var col := _col(C.colours.line)
	var edge := _col(C.colours.edge)
	var e := float(C.edge)
	var fl := Track.flows(last.lines)
	var rib := Track.ribbons(fl)
	last["flows"] = fl
	last["ribbons"] = rib
	var y_of := func(p: Vector2, sea: bool) -> float:
		return float(C.sea_y) if sea else maxf(0.0, PlotField.height(p.x, p.y)) + float(C.line_y)
	for r in rib:
		var sea := bool(r.sea)
		var q := [r.p0, r.p1, r.p2, r.p3]
		var P := []
		for p in q:
			P.append(Vector3(p.x, y_of.call(p, sea), p.y))
		var d: Vector2 = r.dir
		var sd := Vector2(d.y, -d.x) * e
		var dd := d * e * 0.5
		var Q := [q[0] - sd - dd, q[1] + sd - dd, q[2] + sd + dd, q[3] - sd + dd]
		var E := []
		for p in Q:
			E.append(Vector3(p.x, y_of.call(p, sea) - 0.02, p.y))
		mb.quad("edge", E[0], E[1], E[2], E[3], Vector3.UP, edge)
		mb.quad("line", P[0], P[1], P[2], P[3], Vector3.UP, col)
	var hd := Track.heads(last.lines, rib)
	last["heads"] = hd
	for h in hd:
		var d: Vector2 = h.dir
		var left := Vector2(d.y, -d.x)
		var c: Vector2 = (h.at as Vector2) + left * float(h.off)
		var half := minf(float(C.head_wide) * float(h.w), minf(1.45 - float(h.off), float(h.off)))
		var L := float(C.arrow)
		var tip := c + d * L * 0.5
		var bl := c - d * L * 0.5 + left * half
		var br := c - d * L * 0.5 - left * half
		var y := float(y_of.call(c, bool(h.sea)))
		var T := Vector3(tip.x, y + 0.01, tip.y)
		var A := Vector3(bl.x, y + 0.01, bl.y)
		var B := Vector3(br.x, y + 0.01, br.y)
		var ee := e * 1.4
		mb.tri("edge", T + Vector3(d.x, 0, d.y) * ee, A + Vector3(left.x - d.x, 0, left.y - d.y) * ee, B + Vector3(-left.x - d.x, 0, -left.y - d.y) * ee, Vector3.UP, edge)
		mb.tri("line", T, A, B, Vector3.UP, col)
	var mi := MeshInstance3D.new()
	mi.name = "Lines"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.mesh = mb.commit({"line": _line_mat, "edge": _edge_mat})
	add_child(mi)


func _flat_mat(prio: int) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = true
	m.render_priority = prio
	return m
