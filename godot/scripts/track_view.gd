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
	if Track.good == "fish" and Play.on and LiveFish.on():    # L5: live fish: the marks follow the fish, every five game minutes
		sig += "|%d" % int(field.live_hour() * 12.0)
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
	var B: Dictionary = C.badge
	for m in last.marks:                                      # L1b: the good's picture on a pale tile and one number, how many are there now
		var at: Vector2 = m.at
		var pos := Vector3(at.x, maxf(0.0, PlotField.height(at.x, at.y)) + float(C.above), at.y)
		var text := str(int(m.n))
		var tile := float(B.tile)
		var bh := float(B.box_h)
		var bw := float(B.pad) * 2.0 + float(B.digit) * float(text.length())
		var wide := tile + float(B.gap) + bw
		var tile_x := -wide * 0.5 + tile * 0.5
		var box_x := wide * 0.5 - bw * 0.5
		var num_col := _col(C.colours.red_number) if bool(m.red) else (_col(C.colours.site) if m.roles == ["site"] else _col(C.colours.number))
		_sprite(_rounded(int(tile), int(tile), int(B.radius), _col(C.colours.tile), _col(C.colours.tile_rim)), pos, unit, Vector2(tile_x, 0), 6)
		if pic != null:
			var sp := _sprite(pic, pos, unit * (tile - float(B.inset) * 2.0) / float(pic.get_width()), Vector2(tile_x, 0), 7)
			sp.offset = Vector2(tile_x, 0) * unit / sp.pixel_size
		_sprite(_rounded(int(bw), int(bh), int(B.radius), _col(C.colours.box), _col(C.colours.box))
			, pos, unit, Vector2(box_x, 0), 7)
		var lb := Label3D.new()
		lb.text = text
		lb.font = _bold()
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.fixed_size = true
		lb.no_depth_test = true
		lb.render_priority = 9
		lb.outline_render_priority = 8
		lb.pixel_size = unit
		lb.font_size = int(B.font)
		lb.outline_size = 0
		lb.modulate = num_col
		lb.offset = Vector2(box_x, 0)
		lb.position = pos
		add_child(lb)
	if not (last.lines as Array).is_empty():
		_lines(C)
	build_ms = int((Time.get_ticks_usec() - t0) / 1000)
	builds += 1


static var _tex := {}
static var _font: FontVariation


## A Sprite3D that keeps one size on screen, `off` (in track.json units) from the mark's middle.
func _sprite(tex: Texture2D, pos: Vector3, px: float, off: Vector2, prio: int) -> Sprite3D:
	var sp := Sprite3D.new()
	sp.texture = tex
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.fixed_size = true
	sp.no_depth_test = true
	sp.render_priority = prio
	sp.pixel_size = px
	sp.offset = off * float(Track.cfg.unit) / px
	sp.position = pos
	add_child(sp)
	return sp


## A rounded box of one colour with a thin rim, made once for each size.
static func _rounded(w: int, h: int, r: int, fill: Color, rim: Color) -> Texture2D:
	var key := "%d/%d/%d/%s/%s" % [w, h, r, fill.to_html(), rim.to_html()]
	if _tex.has(key):
		return _tex[key]
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var dx := maxf(0.0, maxf(float(r) - float(x) - 0.5, float(x) + 0.5 - float(w - r)))
			var dy := maxf(0.0, maxf(float(r) - float(y) - 0.5, float(y) + 0.5 - float(h - r)))
			var d := sqrt(dx * dx + dy * dy) - float(r)       # < 0 inside
			var a := clampf(0.5 - d, 0.0, 1.0)
			var c := rim if d > -2.5 else fill
			img.set_pixel(x, y, Color(c.r, c.g, c.b, c.a * a))
	var t := ImageTexture.create_from_image(img)
	_tex[key] = t
	return t


static func _bold() -> FontVariation:
	if _font == null:
		_font = FontVariation.new()
		_font.base_font = ThemeDB.fallback_font
		_font.variation_embolden = 0.9
	return _font


func _col(a: Array) -> Color:
	return Color(a[0], a[1], a[2], a[3] if a.size() > 3 else 1.0)


## Live goods L1: the loads on the move, as arrows along the ways they take: joined where lines share a
## stretch, side by side where they go opposite ways, a thin bright line with a pale edge and a faint dark
## outline, small dark chevrons along it, one large head where it arrives, coloured by how quick the trip
## is (Track has the rules), and a soft white outline round the buildings the goods go to. No number on it.
func _lines(C: Dictionary) -> void:
	if _line_mat == null:
		_line_mat = _flat_mat(5)
		_edge_mat = _flat_mat(4)
	for ln in last.lines:                                     # how hard each trip is, one way, on the ground really walked
		var p: PackedVector2Array = ln.path
		if bool(ln.get("sea", false)):
			ln["effort"] = 0.0
			continue
		var ys := PackedFloat32Array()
		for q in p:
			ys.append(maxf(0.0, PlotField.height(q.x, q.y)))
		ln["effort"] = Track.effort_of(p, ys)
		var flat := Track.effort_of(p, PackedFloat32Array())
		ln["climb_share"] = (float(ln.effort) - flat) / maxf(float(ln.effort), 0.01)
	var mb := MeshBuilder.new()
	var cols := {"quick": _col(C.colours.quick), "slow": _col(C.colours.slow), "very_slow": _col(C.colours.very_slow)}
	var pale := _col(C.colours.pale)
	var edge := _col(C.colours.edge)
	var chev := _col(C.colours.chevron)
	var e := float(C.edge)
	var pw := float(C.pale)
	var fl := Track.flows(last.lines)
	var rib := Track.ribbons(fl)
	last["flows"] = fl
	last["ribbons"] = rib
	var y_of := func(p: Vector2, sea: bool) -> float:
		return float(C.sea_y) if sea else maxf(0.0, PlotField.height(p.x, p.y)) + float(C.line_y)
	var band := func(r: Dictionary, grow: float, lift: float, col: Color, layer: String) -> void:
		var d: Vector2 = r.dir
		var sd := Vector2(d.y, -d.x) * grow
		var dd := d * grow * 0.5
		var Q := [(r.p0 as Vector2) - sd - dd, (r.p1 as Vector2) + sd - dd, (r.p2 as Vector2) + sd + dd, (r.p3 as Vector2) - sd + dd]
		var P := []
		for q in Q:
			P.append(Vector3(q.x, y_of.call(q, bool(r.sea)) + lift, q.y))
		mb.quad(layer, P[0], P[1], P[2], P[3], Vector3.UP, col)
	for r in rib:                                             # outline, then the pale edge, then the line
		band.call(r, pw + e, -0.03, edge, "edge")
	for r in rib:
		band.call(r, pw, -0.015, pale, "edge")
	for r in rib:
		band.call(r, 0.0, 0.0, cols.get(str(r.pace), cols.quick), "line")
	var ch := Track.chevrons(rib)
	last["chevrons"] = ch
	var cs := float(C.chevron)
	for c in ch:                                              # a small dark V pointing the way
		var d: Vector2 = c.dir
		var left := Vector2(d.y, -d.x)
		var half := minf(cs * 0.6, float(c.w) * 0.46)
		var at: Vector2 = c.at
		var y := float(y_of.call(at, bool(c.sea))) + 0.01
		var tip := at + d * cs * 0.35
		var arm := cs * 0.34
		for sgn in [1.0, -1.0]:
			var back: Vector2 = at - d * cs * 0.35 + left * half * float(sgn)
			var n: Vector2 = Vector2(-(tip - back).y, (tip - back).x).normalized() * arm * 0.5
			mb.quad("line", Vector3(back.x - n.x, y, back.y - n.y), Vector3(back.x + n.x, y, back.y + n.y), Vector3(tip.x + n.x, y, tip.y + n.y), Vector3(tip.x - n.x, y, tip.y - n.y), Vector3.UP, chev)
	var hd := Track.heads(last.lines, rib)
	last["heads"] = hd
	var L := float(C.arrow)
	var half_w := float(C.head_wide)
	for h in hd:                                              # one large head where the goods arrive, much wider than the line
		var d: Vector2 = h.dir
		var left := Vector2(d.y, -d.x)
		var tip: Vector2 = (h.at as Vector2) + left * float(h.off)
		var base := tip - d * L
		var y := float(y_of.call(tip, bool(h.sea))) + 0.02
		var col: Color = cols.get(str(h.pace), cols.quick)
		var T := Vector3(tip.x, y, tip.y)
		var A := Vector3(base.x + left.x * half_w, y, base.y + left.y * half_w)
		var B := Vector3(base.x - left.x * half_w, y, base.y - left.y * half_w)
		var g := pw + e
		mb.tri("edge", T + Vector3(d.x, 0, d.y) * g * 1.6, A + Vector3(left.x - d.x, 0, left.y - d.y) * g, B + Vector3(-left.x - d.x, 0, -left.y - d.y) * g, Vector3.UP, edge)
		mb.tri("edge", T + Vector3(d.x, 0, d.y) * pw * 1.6, A + Vector3(left.x - d.x, 0, left.y - d.y) * pw * 0.8, B + Vector3(-left.x - d.x, 0, -left.y - d.y) * pw * 0.8, Vector3.UP, pale)
		mb.tri("line", T, A, B, Vector3.UP, col)
	_in_use(C, mb)
	var mi := MeshInstance3D.new()
	mi.name = "Lines"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.mesh = mb.commit({"line": _line_mat, "edge": _edge_mat})
	add_child(mi)


## Live goods L1: a soft white outline round each store house, stall and workshop a line goes to (and each
## store house a line leaves), so the places in use stand out.
func _in_use(C: Dictionary, mb: MeshBuilder) -> void:
	var ends := []
	for ln in last.lines:
		if bool(ln.get("sea", false)):
			continue
		var p: PackedVector2Array = ln.path
		ends.append(p[p.size() - 1])
		ends.append(p[0])
	var shapes := []
	var seen := {}
	for at in ends:
		for i in field.services.size():
			var s: Dictionary = field.services[i]
			if (s.at as Vector2).distance_to(at) < 1.0 and not seen.has("s%d" % i):
				seen["s%d" % i] = true
				shapes.append(PlotField.service_shape(s, float(C.in_use_m)))
	for ln in last.lines:                                     # a workshop: the house a line arrives at
		if bool(ln.get("sea", false)) or str(ln.get("kind", "")) != "user":
			continue
		var p: PackedVector2Array = ln.path
		for h in field.plots.houses:
			if h.has("m") and h.has("poly") and (h.m as Vector2).distance_to(p[p.size() - 1]) < 1.0 and not seen.has(str(h.m)):
				seen[str(h.m)] = true
				shapes.append(_grown(h.poly, float(C.in_use_m)))
	var col := _col(C.colours.in_use)
	var w := float(C.in_use_wide)
	var lift := float(C.line_y) * 0.6
	for sh in shapes:
		var c := Vector2.ZERO
		for q in sh:
			c += q
		c /= float(sh.size())
		for i in sh.size():
			var a: Vector2 = sh[i]
			var b: Vector2 = sh[(i + 1) % sh.size()]
			var ai := a + (c - a).normalized() * w
			var bi := b + (c - b).normalized() * w
			var ya := maxf(0.0, PlotField.height(a.x, a.y)) + lift
			var yb := maxf(0.0, PlotField.height(b.x, b.y)) + lift
			mb.quad("edge", Vector3(a.x, ya, a.y), Vector3(b.x, yb, b.y), Vector3(bi.x, yb, bi.y), Vector3(ai.x, ya, ai.y), Vector3.UP, col)
	last["in_use"] = shapes.size()


func _grown(poly: Array, by: float) -> Array:
	var c := Vector2.ZERO
	for q in poly:
		c += q
	c /= float(poly.size())
	var out := []
	for q in poly:
		out.append((q as Vector2) + ((q as Vector2) - c).normalized() * by)
	return out


func _flat_mat(prio: int) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = true
	m.render_priority = prio
	return m
