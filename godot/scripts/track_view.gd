class_name TrackView
extends Node3D
## Plan T3 (v1.203): draws a tracked good on the map (Track has the rules): the good's picture over each
## place with its words, orange where something is stuck, and a line along the way each load goes with
## its amount. Made again only when the tracked good, the day or the town changes, and then at most
## every track.json redraw_s; between those nothing runs each frame but one comparison.

var field: PlotField
var build_ms := 0                      # how long the last making took
var builds := 0
var last := {"marks": [], "lines": []} # what is on show, every town together (for tests and the report)
var _sig := ""
var _wait := 0.0
var _line_mat: StandardMaterial3D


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


## The loads on the move: a ribbon along each way with an arrow head part of the way and the amount.
func _lines(C: Dictionary) -> void:
	if _line_mat == null:
		_line_mat = StandardMaterial3D.new()
		_line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_line_mat.vertex_color_use_as_albedo = true
		_line_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_line_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_line_mat.no_depth_test = true
		_line_mat.render_priority = 4
	var mb := MeshBuilder.new()
	var col := _col(C.colours.line)
	var hw := float(C.line_width) * 0.5
	for ln in last.lines:
		var path: PackedVector2Array = ln.path
		var sea := bool(ln.sea)
		var pts := PackedVector3Array()
		var length := 0.0
		for i in path.size():
			var p := path[i]
			pts.append(Vector3(p.x, float(C.sea_y) if sea else maxf(0.0, PlotField.height(p.x, p.y)) + float(C.line_y), p.y))
			if i > 0:
				length += path[i].distance_to(path[i - 1])
		for i in pts.size() - 1:
			var d2 := (path[i + 1] - path[i])
			if d2.length() < 0.01:
				continue
			var n2 := d2.normalized().orthogonal() * hw
			var n := Vector3(n2.x, 0, n2.y)
			mb.quad("preview", pts[i] - n, pts[i] + n, pts[i + 1] + n, pts[i + 1] - n, Vector3.UP, col)
		# the arrow head and the amount, six tenths of the way along
		var want := length * 0.6
		var run := 0.0
		for i in pts.size() - 1:
			var seg := path[i].distance_to(path[i + 1])
			if seg > 0.01 and run + seg >= want:
				var f := (want - run) / seg
				var at := pts[i].lerp(pts[i + 1], f)
				var dir2 := (path[i + 1] - path[i]).normalized()
				var dir := Vector3(dir2.x, 0, dir2.y)
				var side := Vector3(-dir2.y, 0, dir2.x) * float(C.arrow) * 0.6
				var back := at - dir * float(C.arrow)
				mb.quad("preview", at + dir * float(C.arrow) * 0.4, back + side, back + dir * float(C.arrow) * 0.35, back - side, Vector3.UP, col)
				var lb := Label3D.new()
				lb.text = str(int(ln.n))
				lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				lb.fixed_size = true
				lb.no_depth_test = true
				lb.render_priority = 7
				lb.outline_render_priority = 6
				lb.pixel_size = float(C.unit)
				lb.font_size = int(C.font)
				lb.outline_size = int(C.outline)
				lb.outline_modulate = Color(0.08, 0.07, 0.06, 0.95)
				lb.modulate = Color(col.r, col.g, col.b)
				lb.position = at + Vector3(0, 2.0, 0)
				add_child(lb)
				break
			run += seg
	var mi := MeshInstance3D.new()
	mi.name = "Lines"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.mesh = mb.commit({"preview": _line_mat})
	add_child(mi)
