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


func _init() -> void:
	process_priority = 50                                     # X4: _process() places the numbers when the camera, boats and carriers have moved


func sync(delta: float) -> void:
	_wait = maxf(0.0, _wait - delta)
	var sig := "%s|%d|%d|%d|%d" % [Track.good, Track.version, field.track_tick, Records.today, -99 if clearer() else _zoom_step()]   # L1c: and the zoom, a step at a time (X4: the clearer lines need no making again for that)
	var food := Track.shown().any(func(g): return field.is_live_food(str(g)))
	if food:   # L5: live fish: the marks follow the fish, every five game minutes (K3: and at once when the carriers have a new plan)
		sig += "|%d|%d" % [int(field.live_hour() * 12.0), LiveFish.plans]
	_plan_look -= delta
	if food and _plan_look <= 0.0:
		_plan_look = float(Track.cfg.clear.move.look_s)
		var _fl := FreezeLog.now()
		field.live_look()                                       # (in a pause: was something built or taken away?)
		FreezeLog.fine("map: anything new", _fl)
	var _fa := FreezeLog.now()
	var ahead := food and LiveFish.look_ahead(float(Track.cfg.clear.move.ahead_ms))
	FreezeLog.fine("map: the carriers' day ahead", _fa)
	if ahead:   # K3: the carriers' day ahead is ready: the lines may show all of it
		_ways_came()
	if _making:
		if _now or _made_for != _what() or not field.soon():     # (something else is wanted now)
			_stop()
		else:
			_go_on()
			return
	_look_again -= delta
	if sig == _sig and not (_missing and _look_again <= 0.0):
		return
	if Track.good != "" and _wait > 0.0 and _sig.begins_with(Track.good + "|%d|" % Track.version):
		return                                                # the town changed a moment ago: not again yet
	_sig = sig
	_now = false
	if field.soon() and clearer():
		_go_on(_make)
	else:
		build()


## K3: the player has just changed where goods go: look again in the next frame, however short a while ago the last time was.
func look_now() -> void:
	_sig = ""
	_wait = 0.0
	_now = true


# Tool stops (29 Dec 2026): on Adam's PC the Map stood still for 4 to 13 s when he first pressed "all food" in a big town, and for 0.2 to 0.7 s each time something changed after that. Now the marks and the lines are made a little in
# each picture (track.json picture_ms) and put in place when they are ready; what was there stays till then. A way that nobody has walked yet is looked for by the field in quiet moments, the nearest to the middle of the
# picture first: its line comes when it is found; its places have their marks at once. In a test everything is made in one go, as before (build).

var _bits: RefCounted = preload("res://scripts/pace.gd").new()
var _making := false
var _made_for := ""                    # which good, and which press of its button, that is
var _shown_for := "|0"                 # and what is on show
var _now := false                      # look_now
var _side := []                        # the marks and white outlines being made, not to be seen yet
var _missing := false                  # some lines are not there yet: their ways are being looked for
var _look_again := 0.0
var _new_rows := []                    # _rows and _kept_last of the lines being made
var _new_last := {"links": {}, "heads": [], "dots": [], "chevrons": [], "outlined": 0, "flows": [], "routes": []}


func _what() -> String:
	return "%s|%d" % [Track.good, Track.version]


## A little of the making, in this picture.
func _go_on(start := Callable()) -> void:
	var again: bool = _shown_for == _what() and not (last.lines as Array).is_empty() or field.looking_for_ways()
	_bits.share(Time.get_ticks_usec() + int(float(Track.cfg.picture_ms[int(again)]) * 1000.0), start)


func _stop() -> void:
	_making = false
	_bits.drop()
	for n in _side:
		if is_instance_valid(n):
			n.queue_free()
	_side = []


## All of it in one go.
func build() -> void:
	_stop()
	_bits.share(0, _make)


func _make() -> void:
	var t0 := Time.get_ticks_usec()
	_making = true
	_made_for = _what()
	var me: int = _bits.begin("map")
	var breathe := func() -> bool: return _bits.over() and await _bits.gone("map", me)
	_clear_outline()                                          # L1c
	var clear := clearer() and Track.good != "" and Track.on()
	var in_one_go: bool = int(_bits._until) == 0
	if not clear or in_one_go or _shown_for != _made_for:
		for c in get_children():
			if not (clear and c in _kept):                          # X4: the lines stay while the trips do
				c.queue_free()
			elif _shown_for != _made_for:                           # (another good's: gone from the picture; a building's white line may be wanted again)
				c.visible = false
		_badges = []
		last = {"marks": [], "lines": []}
		_kept_for = 0 if _shown_for != _made_for else _kept_for
		if not in_one_go:
			_rows = []
	if not clear:
		_kept = []
		_kept_for = 0
	_shown_for = _made_for
	_missing = false
	if Track.good == "" or not Track.on():
		field.ask_ways("Map", [], Callable())
		_making = false
		return
	var C: Dictionary = Track.cfg
	_wait = float(C.redraw_s)
	var new := {"marks": [], "lines": []}
	var ways := []
	for tid in Towns.ids():
		var res := {}
		for g in Track.shown():
			var facts := func() -> void: res[g] = Track.marks(field.track_facts(tid, str(g)))
			if in_one_go:
				facts.call()
				continue
			var _fn := FreezeLog.now()
			ways.append_array(field.ways_missing(facts))
			FreezeLog.fine("map: facts", _fn)
			if await breathe.call():
				return
		var R: Dictionary = Track.together(Track.shown().map(func(g): return {"name": Records.name_of(str(g)), "res": res[g]})) if Track.good == "food" else res[Track.good]      # RC5: every food together
		for m in R.marks:
			m["town"] = tid
		for l in R.lines:                                       # (O12: the pill beside it knows its town)
			l["town"] = tid
		new.marks.append_array(R.marks)
		new.lines.append_array(R.lines)
	_missing = not ways.is_empty()
	if not in_one_go:
		field.ask_ways("Map", ways, _ways_came)
	_only_one(new)
	var badges := []
	var pic := GameUI.icon(Track.icon_of(Track.good))
	var unit := float(C.unit)
	var B: Dictionary = C.badge
	for m in new.marks:                                       # L1b: the good's picture on a pale tile and one number, how many are there now
		if RealCarry.on and int(m.n) == 0 and not bool(m.red):   # RC5: a place with nothing to report shows no mark (a red 0 stays)
			continue
		var at: Vector2 = m.at
		var pos := Vector3(at.x, maxf(0.0, PlotField.height(at.x, at.y)) + float(C.above), at.y)
		var text := str(int(m.n))
		var tile := float(B.tile)
		var bh := float(B.box_h)
		var bw := float(B.pad) * 2.0 + float(B.digit) * float(text.length())
		var wide := tile + float(B.gap) + bw
		var tile_x := -wide * 0.5 + tile * 0.5
		var box_x := wide * 0.5 - bw * 0.5
		var holder: Node3D = self
		if clear:                                               # X4: a number moves as a whole, so that it can make room for another
			holder = Node3D.new()
			holder.position = pos
			holder.visible = false
			_side.append(holder)
			add_child(holder)
			badges.append({"id": "%s %s" % [str(at.round()), Track.good], "node": holder, "at": pos, "wide": wide, "high": tile, "beside": 0.0})
			pos = Vector3.ZERO
		var num_col := _col(C.colours.red_number) if bool(m.red) else (_col(C.colours.site) if m.roles == ["site"] else _col(C.colours.number))
		_sprite(_rounded(int(tile), int(tile), int(B.radius), _col(C.colours.tile), _col(C.colours.tile_rim)), pos, unit, Vector2(tile_x, 0), 6, holder)
		if pic != null:
			var sp := _sprite(pic, pos, unit * (tile - float(B.inset) * 2.0) / float(pic.get_width()), Vector2(tile_x, 0), 7, holder)
			sp.offset = Vector2(tile_x, 0) * unit / sp.pixel_size
		_sprite(_rounded(int(bw), int(bh), int(B.radius), _col(C.colours.box), _col(C.colours.box))
			, pos, unit, Vector2(box_x, 0), 7, holder)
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
		holder.add_child(lb)
		if clear and await breathe.call():
			return
	last.marks = new.marks                                    # the marks are ready: the new ones for the old ones
	for b in _badges:
		b.node.queue_free()
	for b in badges:
		b.node.visible = true
	_badges = badges
	_side = []
	if clear:
		if await _clear_lines(C, new, breathe):
			return
	else:
		last.lines = new.lines
		if not (last.lines as Array).is_empty():
			_lines(C)
	build_ms = int((Time.get_ticks_usec() - t0) / 1000)
	builds += 1
	_look_again = maxf(float(C.redraw_s) * 2.0, build_ms / 1000.0 * 2.0)
	_making = false


## All the ways that were missing are there.
func _ways_came() -> void:
	_sig = ""
	_wait = 0.0


static var _tex := {}
static var _font: FontVariation


## A Sprite3D that keeps one size on screen, `off` (in track.json units) from the mark's middle.
func _sprite(tex: Texture2D, pos: Vector3, px: float, off: Vector2, prio: int, holder: Node3D = null) -> Sprite3D:
	var sp := Sprite3D.new()
	sp.texture = tex
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.fixed_size = true
	sp.no_depth_test = true
	sp.render_priority = prio
	sp.pixel_size = px
	sp.offset = off * float(Track.cfg.unit) / px
	sp.position = pos
	(holder if holder != null else self).add_child(sp)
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


static func _col(a: Array) -> Color:
	return Color(a[0], a[1], a[2], a[3] if a.size() > 3 else 1.0)


## Live goods L1: the loads on the move, as arrows along the ways they take: joined where lines share a
## stretch, side by side where they go opposite ways, a thin bright line with a pale edge and a faint dark
## outline, small dark chevrons along it, one large head where it arrives, coloured by how quick the trip
## is (Track has the rules), and a soft white outline round the buildings the goods go to. No number on it.
## L1c: how far the camera is, in steps (each about 40% further), so the lines are made again only when it changes much.
func _zoom_step() -> int:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return 0
	return int(floor(log(maxf(1.0, _cam_dist()) / float(Track.cfg.get("zoom_ref_m", 60.0))) / log(1.4)))


func _cam_dist() -> float:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return float(Track.cfg.get("zoom_ref_m", 60.0))
	var fwd := -cam.global_transform.basis.z
	var t := (cam.global_position.y - 0.0) / maxf(0.05, -fwd.y)      # where the view meets the ground (sea level)
	return clampf(t, 1.0, 5000.0)


## L1c: the lines keep a least width on screen: from further than zoom_ref_m every size grows with the distance (to at
## most zoom_most times), so they are still seen from high up, and the two ways never touch.
func _lines(C0: Dictionary) -> void:
	var k := clampf(_cam_dist() / float(C0.get("zoom_ref_m", 60.0)), 1.0, float(C0.get("zoom_most", 2.2)))
	var C: Dictionary = C0.duplicate(true)
	for key in ["edge", "pale", "chevron", "chevron_every", "arrow", "head_wide"]:
		C[key] = float(C0[key]) * k
	for key in ["min", "max", "per", "gap"]:
		C.width[key] = float(C0.width[key]) * k
	last["zoom"] = k
	Track.cfg = C                                             # (the rules read the sizes from here; put back below)
	_lines_at(C)
	Track.cfg = C0


func _lines_at(C: Dictionary) -> void:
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
	# L1c (v1.229): the ways as drawn: a short link from a door to the lane left out, every bend rounded, and each way cut
	# back where its head begins, so the line stops at the back of the head and the head stops just outside the building
	var drawn := []
	var heads := []
	for ln in last.lines:
		var p: PackedVector2Array = ln.path
		var sea := bool(ln.get("sea", false))
		if not sea:
			p = Track.round_corners(Track.drop_door_links(p, float(C.door_link)), float(C.corner))
		var total := Track.length_of(p)
		if total < 0.5:
			continue
		var stop := total - (_stop_back(p, C) if not sea else 0.0)
		var at_stop := _at_dist(p, stop)
		var Lh := clampf(minf(float(C.arrow), float(at_stop.straight) * 0.9), 0.6, float(C.arrow))   # shorter when the last stretch is short
		var d2: Dictionary = ln.duplicate()
		d2.path = Track.cut(p, maxf(0.05, stop - Lh))
		drawn.append(d2)
		heads.append({"tip": at_stop.at, "dir": at_stop.dir, "len": Lh, "sea": sea, "pace": Track.pace_of(float(ln.get("effort", 0.0)), sea), "body": d2.path})
	var fl := Track.flows(drawn)
	var rib := Track.ribbons(fl)
	last["flows"] = fl
	last["ribbons"] = rib
	last["drawn"] = drawn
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
	for r in rib:                                             # the faint dark outline, then the pale edge, then the line
		band.call(r, pw + e, -0.03, edge, "edge")
	for r in rib:
		band.call(r, pw, -0.015, pale, "edge")
	for r in rib:
		band.call(r, 0.0, 0.0, cols.get(str(r.pace), cols.quick), "line")
	var ch := Track.chevrons_along(drawn, rib, float(C.chevron_every))   # evenly along each whole way
	last["chevrons"] = ch
	var cs := float(C.chevron)
	for c in ch:                                              # a small dark V pointing the way
		var d: Vector2 = c.dir
		var left := Vector2(d.y, -d.x)
		var half := minf(cs * 0.6, float(c.w) * 0.5)
		var at: Vector2 = c.at
		var y := float(y_of.call(at, bool(c.sea))) + 0.01
		var tip := at + d * cs * 0.35
		var arm := cs * 0.3
		for sgn in [1.0, -1.0]:
			var back: Vector2 = at - d * cs * 0.35 + left * half * float(sgn)
			var n: Vector2 = Vector2(-(tip - back).y, (tip - back).x).normalized() * arm * 0.5
			mb.quad("line", Vector3(back.x - n.x, y, back.y - n.y), Vector3(back.x + n.x, y, back.y + n.y), Vector3(tip.x + n.x, y, tip.y + n.y), Vector3(tip.x - n.x, y, tip.y - n.y), Vector3.UP, chev)
	var wide := {}
	for r in rib:
		wide[Track._seg_key(r.a, r.b, bool(r.sea))] = r
	var hd := []
	var half_w := float(C.head_wide)
	for h in heads:                                           # one whole straight head, on the ground, pointing into the building
		var body: PackedVector2Array = h.body
		var r = wide.get(Track._seg_key(body[maxi(0, body.size() - 2)], body[body.size() - 1], bool(h.sea))) if body.size() >= 2 else null
		var off: float = float(r.off) if r != null else float(C.width.gap) * 0.5 + Track.width_of(1) * 0.5
		var same := false
		for o in hd:
			same = same or ((o.tip as Vector2).distance_to(h.tip) < 0.6 and (o.dir as Vector2).dot(h.dir) > 0.9)
		if same:
			continue
		var d: Vector2 = h.dir
		var left := Vector2(d.y, -d.x)
		var tip: Vector2 = (h.tip as Vector2) + left * off
		var base := tip - d * float(h.len)
		var y := float(y_of.call(tip, bool(h.sea))) + 0.02
		var col: Color = cols.get(str(h.pace), cols.quick)
		var T := Vector3(tip.x, y, tip.y)
		var A := Vector3(base.x + left.x * half_w, y, base.y + left.y * half_w)
		var B := Vector3(base.x - left.x * half_w, y, base.y - left.y * half_w)
		var g := pw + e
		mb.tri("edge", T + Vector3(d.x, 0, d.y) * g * 1.6, A + Vector3(left.x - d.x, 0, left.y - d.y) * g, B + Vector3(-left.x - d.x, 0, -left.y - d.y) * g, Vector3.UP, edge)
		mb.tri("edge", T + Vector3(d.x, 0, d.y) * pw * 1.6, A + Vector3(left.x - d.x, 0, left.y - d.y) * pw * 0.8, B + Vector3(-left.x - d.x, 0, -left.y - d.y) * pw * 0.8, Vector3.UP, pale)
		mb.tri("line", T, A, B, Vector3.UP, col)
		hd.append({"tip": tip, "dir": d, "len": float(h.len), "pace": str(h.pace), "at": h.tip, "off": off})
	last["heads"] = hd
	_in_use(C, mb)
	var mi := MeshInstance3D.new()
	mi.name = "Lines"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.mesh = mb.commit({"line": _line_mat, "edge": _edge_mat})
	add_child(mi)


## L1c: how far back from a way's end its head's tip stands: just outside the building (or house) it ends in.
func _stop_back(p: PackedVector2Array, C: Dictionary) -> float:
	var e: Vector2 = p[p.size() - 1]
	var shape := []
	for s in field.services:
		if (s.at as Vector2).distance_to(e) < 1.0:
			shape = PlotField.service_solid(s, float(C.head_gap))
			break
	if shape.is_empty():
		for h in field.plots.houses:
			if h.has("m") and h.has("poly") and (h.m as Vector2).distance_to(e) < 1.0:
				shape = _grown(h.poly, float(C.head_gap))
				break
	if shape.is_empty():
		return float(C.head_gap)
	var poly := PackedVector2Array(shape)
	var total := Track.length_of(p)
	var back := 0.0
	while back < minf(total - 0.2, 30.0):
		if not Geometry2D.is_point_in_polygon(_at_dist(p, total - back).at, poly):
			return back
		back += 0.2
	return minf(float(C.head_gap), total * 0.5)


## L1c: the point `dist` metres along a way, the way it heads there, and how long the straight stretch before it is.
func _at_dist(p: PackedVector2Array, dist: float) -> Dictionary:
	var run := 0.0
	var straight := 0.0
	var last_dir := Vector2.RIGHT
	for i in p.size() - 1:
		var seg := p[i].distance_to(p[i + 1])
		if seg < 0.0001:
			continue
		var d := (p[i + 1] - p[i]) / seg
		straight = straight + seg if d.dot(last_dir) > 0.985 else seg
		if run + seg >= dist:
			var into := dist - run
			return {"at": p[i] + d * into, "dir": d, "straight": straight - seg + into}
		last_dir = d
		run += seg
	return {"at": p[p.size() - 1], "dir": last_dir, "straight": straight}


## Live goods L1: a soft white outline round each store house, stall and workshop a line goes to (and each
## store house a line leaves), so the places in use stand out. L1c (v1.229): round the building's own shape, as seen
## on screen (an outline shell on its model); a building with no model found keeps the outline on the ground.
var _outlined := []
var _outline_mat: StandardMaterial3D


func _clear_outline() -> void:
	for n in _outlined:
		if is_instance_valid(n):
			(n as GeometryInstance3D).material_overlay = null
	_outlined = []


func _outline_node(root: Node) -> int:
	if _outline_mat == null:
		_outline_mat = StandardMaterial3D.new()
		_outline_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var oc: Array = Track.cfg.colours.in_use
		_outline_mat.albedo_color = Color(oc[0], oc[1], oc[2], 1.0)
		_outline_mat.cull_mode = BaseMaterial3D.CULL_FRONT
		_outline_mat.grow = true
		_outline_mat.grow_amount = float(Track.cfg.outline_grow)
		_outline_mat.render_priority = 3
	var n := 0
	for m in root.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.visible and mi.layers != SunReach.SHEET and not str(mi.name).begins_with("PLACEHOLDER"):
			mi.material_overlay = _outline_mat
			_outlined.append(mi)
			n += 1
	return n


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
				var lit := 0
				if field.services_node != null:                     # L1c: the white outline on the building's own shape
					for nd in field.services_node.get_children():
						if nd.has_meta("svc_at") and (nd.get_meta("svc_at") as Vector2).distance_to(s.at) < 0.5:
							lit += _outline_node(nd)
				if lit == 0:
					shapes.append(PlotField.service_solid(s, float(C.in_use_m)))
				last["outlined"] = int(last.get("outlined", 0)) + (1 if lit > 0 else 0)
	for ln in last.lines:                                     # a workshop: the house a line arrives at
		if bool(ln.get("sea", false)) or str(ln.get("kind", "")) != "user":
			continue
		var p: PackedVector2Array = ln.path
		for h in field.plots.houses:
			if h.has("m") and h.has("poly") and (h.m as Vector2).distance_to(p[p.size() - 1]) < 1.0 and not seen.has(str(h.m)):
				seen[str(h.m)] = true
				var hn = field.house_nodes.get(str(h.get("key", "")), null)
				if hn != null and is_instance_valid(hn) and _outline_node(hn) > 0:
					last["outlined"] = int(last.get("outlined", 0)) + 1
				else:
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


# ------------------------------------------------------------------ X4 (25 Dec 2026): clearer goods arrows (Adam's approved picture)
# One line for the ways that nearly match (Track.net has the rule), on the ground, faint behind houses, with a dot where a trip starts and a small
# head where it ends. Made once for each set of trips; the shader makes it wider with distance (shaders/arrows.gdshaderinc). Numbers: track.json clear.

var _kept := []                        # the nodes of the lines and of the white outlines, kept while the trips and the buildings stay the same
var _kept_for := 0                     # what they were made for
var _badges := []                      # the numbers over places: [{"id", "node", "at", "wide", "high", "beside"}]
var _spread := NumberSpread.new()
var numbers_on_screen := []            # for tests: what the numbers were given last time (NumberSpread items)
var lines_made := 0                    # how often the lines were really made


static func clearer() -> bool:
	return StoneRun.on("arrows")


## O12: he has just chosen where one house's goods go: only its own arrow, and the numbers at both ends of it.
func _only_one(new: Dictionary) -> void:
	var one: String = field.deliver_view.only_now() if field.deliver_view != null else ""
	if one == "":
		return
	new.lines = new.lines.filter(func(l):
		var from := str(l.get("key", "")).get_slice(">", 0)
		return from == "land:" + one or from.begins_with("land:%s#" % one))
	var near := float(Track.cfg.merge_m) * 0.5
	new.marks = new.marks.filter(func(m): return new.lines.any(func(l): return (l.path[0] as Vector2).distance_to(m.at) < near or (l.path[-1] as Vector2).distance_to(m.at) < near))


## O12: for the pill beside an arrow: the middle of the longest stretch that only this way uses (or that the fewest share), and the whole way for the mouse.
func _routes(N: Dictionary, trips: Array, mids: PackedVector3Array, looks: Dictionary) -> void:
	for w in N.ways:
		var ln: Dictionary = trips[w.trip].line
		if not ln.has("key") or str(ln.get("kind", "")) == "gather":
			continue
		var row: PackedInt32Array = w.i
		var pts := PackedVector3Array()
		var best := [INF, 0.0, 0, 0]                               # how many share it, how long, from, to
		var from := 0
		for i in range(1, row.size()):
			var k := int(N.links[Vector2i(row[i - 1], row[i])].k)
			var more := i + 1 < row.size() and int(N.links[Vector2i(row[i], row[i + 1])].k) == k
			if not more:
				var long := 0.0
				for q in range(from, i):
					long += mids[row[q]].distance_to(mids[row[q + 1]])
				if k < best[0] or k == best[0] and long > best[1]:
					best = [k, long, from, i]
				from = i
		for i in row.size():
			var a: int = row[maxi(0, i - 1)]
			var b: int = row[mini(row.size() - 1, i + 1)]
			var d := mids[b] - mids[a]
			var on := Vector2(d.x, d.z).normalized()
			var o := float((looks[Vector2i(row[i - 1], row[i])] if i > 0 else looks[Vector2i(row[0], row[1])])[1])
			pts.append(mids[row[i]] + Vector3(on.y, 0.0, -on.x) * o)
		var half := float(best[1]) * 0.5
		var at := pts[best[2]]
		for q in range(int(best[2]), int(best[3])):
			var s := pts[q].distance_to(pts[q + 1])
			if half <= s:
				at = pts[q].lerp(pts[q + 1], half / maxf(s, 0.001))
				break
			half -= s
			at = pts[q + 1]
		_new_last.routes.append({"town": int(ln.get("town", 0)), "good": str(ln.get("good", Track.good)), "key": str(ln.key), "at": at, "pts": pts, "pace": Track.pace_of(float(ln.get("effort", 0.0)))})


## True: it was not wanted any more, and nothing is changed.
func _clear_lines(C: Dictionary, new: Dictionary, breathe: Callable) -> bool:
	for ln in new.lines:                                      # how hard each trip is: as before
		_effort(ln)
		if await breathe.call():
			return true
	var _fn := FreezeLog.now()
	var ends := _in_use_roots(new.lines)
	var key := hash([new.lines.map(func(l): return [l.path, l.n, l.sea, l.kind, l.get("good", ""), l.get("key", ""), l.get("route", -1)]), field.track_tick, ends.map(func(r): return r.get_instance_id())])
	if key == _kept_for and _kept.all(func(n): return is_instance_valid(n)):
		new.merge(_kept_last)
		last = new
		return false
	FreezeLog.fine("map: buildings in use", _fn)
	_new_rows = []
	var G := {"solid": _Paint.new(), "behind": _Paint.new(), "marks": _Paint.new()}
	_new_last = {"links": {}, "heads": [], "dots": [], "chevrons": [], "outlined": ends.size(), "flows": [], "routes": []}
	for sea in [false, true]:
		var trips := []
		for ln in new.lines:
			if bool(ln.get("sea", false)) == sea:
				var p := _seen_part(ln, C)
				if p.size() >= 2:
					trips.append({"path": p, "n": int(ln.n), "effort": float(ln.get("effort", 0.0)), "line": ln})
				if await breathe.call():
					return true
		if trips.is_empty():
			continue
		var N := Track.net_begin(trips, C.clear.sea if sea else C.clear.net)
		for t in N.order:
			Track.net_lay(N, t)
			if await breathe.call():
				return true
		_fn = FreezeLog.now()
		var net := Track.net_end(N)
		FreezeLog.fine("map: net", _fn)
		if await breathe.call() or await _draw_net(net, trips, sea, C.clear, C.colours, G, breathe):
			return true
	_fn = FreezeLog.now()
	var mesh := ArrayMesh.new()
	for what in ["behind", "marks", "solid"]:
		(G[what] as _Paint).add_to(mesh, _arrow_mat(what))
	FreezeLog.fine("map: mesh", _fn)
	var there := {}
	for n in _kept:
		if is_instance_valid(n) and n.has_meta("round"):
			there[n.get_meta("round")] = true
	var white := {}
	for r in ends:                                            # the white lines of the buildings that have none yet
		if await breathe.call():
			return true
		if is_instance_valid(r) and not there.has(r.get_instance_id()):
			_fn = FreezeLog.now()
			white[r.get_instance_id()] = _white_line(r)
			FreezeLog.fine("map: white line", _fn)
			for n in white[r.get_instance_id()]:
				n.visible = false
				_side.append(n)
	if await breathe.call():
		return true
	# everything is ready: the new lines for the old ones
	for n in _kept:
		if is_instance_valid(n) and not n.has_meta("round"):
			n.queue_free()
	var had := {}                                              # a building's white line stays while that building is there and in use
	for n in _kept:
		if is_instance_valid(n) and n.has_meta("round"):
			(had.get_or_add(n.get_meta("round"), []) as Array).append(n)
	_kept = []
	_kept_for = key
	_rows = _new_rows
	_kept_last = _new_last
	lines_made += 1
	new.merge(_kept_last)
	last = new
	_side = []
	_fn = FreezeLog.now()
	_look_who_moves(true)
	FreezeLog.fine("map: who moves", _fn)
	if mesh.get_surface_count() > 0:
		var mi := MeshInstance3D.new()
		mi.name = "Lines"
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 4.0                               # (the shader makes it wider)
		mi.mesh = mesh
		add_child(mi)
		_kept.append(mi)
	for r in ends:
		if not is_instance_valid(r):
			continue
		var id: int = r.get_instance_id()
		var L: Array = had[id] if had.has(id) else white[id] if white.has(id) else _white_line(r)
		for n in L:
			n.visible = true
		_kept.append_array(L)
		had.erase(id)
	for id in had:
		for n in had[id]:
			n.queue_free()
	return false


var _kept_last := {}


## L1: how hard a trip is, one way, on the ground really walked, and how much of that is climbing.
func _effort(ln: Dictionary) -> void:
	if bool(ln.get("sea", false)):
		ln["effort"] = 0.0
		return
	var p: PackedVector2Array = ln.path
	var ys := PackedFloat32Array()
	for q in p:
		ys.append(maxf(0.0, PlotField.height(q.x, q.y)))
	ln["effort"] = Track.effort_of(p, ys)
	ln["climb_share"] = (float(ln.effort) - Track.length_of(p)) / maxf(float(ln.effort), 0.01)


## The part of a trip that is drawn: from just outside the building it leaves to just outside the one it goes to; a boat's from where it lies.
func _seen_part(ln: Dictionary, C: Dictionary) -> PackedVector2Array:
	var p: PackedVector2Array = ln.path
	if bool(ln.get("sea", false)):
		return p
	var from := p[0]
	var to := p[p.size() - 1]
	p = Track.no_hooks(Track.drop_door_links(p, float(C.door_link)), float(C.clear.hook[0]), float(C.clear.hook[1]))
	p = Track.round_corners(p, float(C.corner))
	if Track.length_of(p) >= float(C.clear.net.least):
		p = p.duplicate()                                       # (never turn the way itself round: the game keeps it for those who walk it)
		p.reverse()
		p = _outside(p, C)
		p.reverse()
		if not ln.has("home"):                                  # (fish: from the boat)
			p = _outside(p, C)
	return _long_enough(p, from, to, float(C.clear.net.least))


## A trip between two neighbours, with hardly any ground between them, still has its arrow: a short one from the one towards the other, over the gap.
static func _long_enough(p: PackedVector2Array, from: Vector2, to: Vector2, least: float) -> PackedVector2Array:
	if Track.length_of(p) >= least:
		return p
	if from.distance_to(to) < 0.2:
		return PackedVector2Array()
	var mid := (p[0] + p[p.size() - 1]) * 0.5 if p.size() >= 2 else (from + to) * 0.5
	var half := (to - from).normalized() * least * 0.55
	return PackedVector2Array([mid - half, mid, mid + half])


## A way without its first part, as far as that lies in the building it starts from (or a hand's breadth, where there is none).
func _outside(p: PackedVector2Array, C: Dictionary) -> PackedVector2Array:
	var poly := _shape_at(p[0], float(C.head_gap))
	var i := 0
	var from := p[0]
	if poly.is_empty():
		from = p[0].move_toward(p[1], minf(float(C.head_gap), p[0].distance_to(p[1]) * 0.5))
	else:
		while i < p.size() - 1 and Geometry2D.is_point_in_polygon(p[i + 1], poly):
			i += 1
		if i >= p.size() - 1:                                    # it never comes out: only its last bit
			i = p.size() - 2
			from = p[i].lerp(p[i + 1], 0.5)
		else:
			from = p[i]
			for q in poly.size():
				var x = Geometry2D.segment_intersects_segment(p[i], p[i + 1], poly[q], poly[(q + 1) % poly.size()])
				if x != null and (x as Vector2).distance_to(p[i]) >= from.distance_to(p[i]):
					from = x
	var out := PackedVector2Array([from])
	out.append_array(p.slice(i + 1))
	return out


## The building (or house) a way ends in, `by` metres bigger, or nothing.
func _shape_at(at: Vector2, by: float) -> PackedVector2Array:
	for s in field.services:
		if (s.at as Vector2).distance_to(at) < 1.0:
			return PackedVector2Array(PlotField.service_solid(s, by))
	for h in field.plots.houses:
		if h.has("m") and h.has("poly") and (h.m as Vector2).distance_to(at) < 1.0:
			return PackedVector2Array(_grown(h.poly, by))
	return PackedVector2Array()


## Corners and colours of one kind of surface, put together quickly.
class _Paint:
	var at := PackedVector3Array()
	var off := PackedColorArray()                                # (four plain numbers a corner; a "colour" because that goes in in one go)
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	var uv := PackedVector2Array()                               # K3: see arrows.gdshaderinc: how far along the way, how far across the line;
	var uv2 := PackedVector2Array()                              # which row of _busy, and whether the small arrows glide here
	var row := -1.0                                              # what goes into those (-1 = always in full colour)
	var glide := Vector2.INF                                     # (along, across) of the next corner

	## A corner: its place on the middle of the line, and how far from there it lies (near by).
	func put(m: Vector3, o: Vector3, c: Color) -> int:
		at.append(m)
		off.append(Color(o.x, o.y, o.z, 0.0))
		col.append(c)
		uv.append(Vector2.ZERO if glide == Vector2.INF else glide)
		uv2.append(Vector2(row, 0.0 if glide == Vector2.INF else 1.0))
		return at.size() - 1

	func tri(m: Vector3, a: Vector3, b: Vector3, c: Vector3, k: Color) -> void:
		for o in [a, b, c]:
			idx.append(put(m, o, k))

	## What another has, too.
	func add(o: _Paint) -> void:
		var first := at.size()
		at.append_array(o.at)
		off.append_array(o.off)
		uv.append_array(o.uv)
		uv2.append_array(o.uv2)
		col.append_array(o.col)
		if first == 0:
			idx.append_array(o.idx)
			return
		for i in o.idx:
			idx.append(first + i)

	func add_to(mesh: ArrayMesh, mat: Material) -> void:
		if idx.is_empty():
			return
		var A := []
		A.resize(Mesh.ARRAY_MAX)
		A[Mesh.ARRAY_VERTEX] = at
		A[Mesh.ARRAY_COLOR] = col
		A[Mesh.ARRAY_TEX_UV] = uv
		A[Mesh.ARRAY_TEX_UV2] = uv2
		A[Mesh.ARRAY_CUSTOM0] = off.to_byte_array().to_float32_array()
		A[Mesh.ARRAY_INDEX] = idx
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		mesh.surface_set_material(mesh.get_surface_count() - 1, mat)


static var _mats := {}


## The order things are painted in: the white outlines (1, 2), the faint lines (3) and the marks on them (4), the lines (5), the numbers (6 to 9).
static func _arrow_mat(what: String) -> ShaderMaterial:
	if not _mats.has(what):
		var X: Dictionary = Track.cfg.clear
		var m := ShaderMaterial.new()
		m.shader = load({"solid": "res://shaders/arrows.gdshader", "behind": "res://shaders/arrows_behind.gdshader", "marks": "res://shaders/arrows_behind_marks.gdshader",
			"mask": "res://shaders/in_use_mask.gdshader", "line": "res://shaders/in_use_line.gdshader"}[what.trim_suffix("_house")])
		m.render_priority = {"mask": 1, "line": 2, "behind": 3, "marks": 4, "solid": 5}[what.trim_suffix("_house")]
		if what.trim_suffix("_house") in ["mask", "line"]:
			var near: Array = X.in_use.nearer_house if what.ends_with("_house") else X.in_use.nearer
			m.set_shader_parameter("nearer", float(near[1 if what.begins_with("line") else 0]))
			if what.begins_with("line"):
				m.set_shader_parameter("line", float(X.in_use.line))
				m.set_shader_parameter("share", float(X.in_use.share))
				m.set_shader_parameter("ground", float(X.in_use.ground))
				m.set_shader_parameter("foot", float(X.in_use.foot))
		else:
			for k in ["near_m", "most", "nearer"]:
				m.set_shader_parameter(k, float(X[k]))
			if what == "behind":
				m.set_shader_parameter("behind", float(X.behind))
				m.set_shader_parameter("behind_marks", float(X.behind_marks))
			var M: Dictionary = X.marks                              # K3
			m.set_shader_parameter("every", float(M.every))
			m.set_shader_parameter("sea_apart", float(M.sea))
			m.set_shader_parameter("mark_shape", Vector4(float(M.long) * 0.5, float(M.thick), float(M.wide) * 2.0, float(M.thin)))
			m.set_shader_parameter("mark_colour", _col(X.mark))
			m.set_shader_parameter("idle_colour", _col(X.move.idle_colour))
			m.set_shader_parameter("idle_marks", float(X.move.idle_marks))
		_mats[what] = m
	return _mats[what]


const EDGES := [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]


## One net of ways: its lines, small marks, heads and dots.
## (True: not wanted any more.)
func _draw_net(N: Dictionary, trips: Array, sea: bool, X: Dictionary, colours: Dictionary, G: Dictionary, breathe := func() -> bool: return false) -> bool:
	if (N.ways as Array).is_empty():
		return false
	var at: PackedVector2Array = N.at
	var links: Dictionary = N.links
	var W: Dictionary = X.width
	var cols := {"quick": _col(colours.quick), "slow": _col(colours.slow), "very_slow": _col(colours.very_slow)}
	var y := PackedFloat32Array()                               # how high the line lies: on the ground, stairs and paving, as people walk
	y.resize(at.size())
	y.fill(float(Track.cfg.sea_y) if sea else NAN)
	if not sea:
		if await _heights(y, at, N.ways, breathe):
			return true
	var mids := PackedVector3Array()
	var up := y.duplicate()
	if not sea:
		for k: Vector2i in links:                                 # over the edge of a step, not into it
			var h := (y[k.x] + y[k.y]) * 0.5
			up[k.x] = maxf(up[k.x], h)
			up[k.y] = maxf(up[k.y], h)
		var more := {}                                            # a head or a dot beside the edge of a quay lies on the quay, not cut in two by it: how much higher
		for way in N.ways:
			for tip: int in [way.i[0], way.i[-1]]:
				if more.has(tip) or not _by_an_edge(at[tip], float(X.edge_m) + 1.0):
					continue
				var h := up[tip]
				for o: Vector2 in EDGES:
					var hh := field.walk_y(at[tip] + o * float(X.edge_m))
					if hh < up[tip] + float(X.edge_up):
						h = maxf(h, hh)
				more[tip] = h - up[tip]
				if await breathe.call():
					return true
		for i: int in more:
			up[i] += float(more[i])
		var _fn := FreezeLog.now()
		_soft_rise(up, at, links, float(X.steep), int(X.soft_times))
		FreezeLog.fine("map: soft rise", _fn)
		if await breathe.call():
			return true
	var lift := float(X.lift)
	for i in at.size():
		mids.append(Vector3(at[i].x, up[i] + lift, at[i].y))
	var side := Track.aside(links, int(X.aside_times))
	var looks := {}                                             # each stretch: [width, how far its middle lies aside, colour]
	for k: Vector2i in links:
		var L: Dictionary = links[k]
		var w := Track.line_width(int(L.n))
		var pace := Track.pace_of(float(L.effort), sea)
		looks[k] = [w, float(side[k]) * (w * 0.5 + float(W.gap)), cols[pace]]
		_new_last.flows.append({"a": at[k.x], "b": at[k.y], "n": int(L.n), "k": int(L.k), "effort": float(L.effort), "sea": sea, "pace": pace})
	var rim := _col(X.rim)
	if await breathe.call():
		return true
	var solid: _Paint = G.solid
	var behind: _Paint = G.behind
	var marks: _Paint = G.marks
	var B := _Paint.new()                                       # the lines themselves, over every pale edge
	var top := _Paint.new()                                     # and over those the dots and heads
	var row_of := _rows_of(N, trips, sea)                       # K3: for each stretch, which row of _busy tells whether something is on it now
	var gone := {}                                              # K3: and how far along its way each end of it lies, so that the small arrows glide on over every join
	var H: Dictionary = X.head
	var done := {}
	var marked := []
	var heads := []
	var dots := {}
	var tips := []                                              # where the heads lie as drawn, and the last bit of line behind them: no dot there
	for w in N.ways:
		var last: PackedInt32Array = w.i
		var p := at[last[-1]]
		var on := (p - at[last[maxi(0, last.size() - 4)]]).normalized()
		p += Vector2(on.y, -on.x) * float(looks[Vector2i(last[-2], last[-1])][1])
		tips.append([p, p - on * float(X.dot.clear)])
	for way in N.ways:
		if await breathe.call():
			return true
		var row: PackedInt32Array = way.i
		var n := row.size()
		var i := 0
		while i < n - 1:                                          # the stretches nobody drew yet
			if done.has(Vector2i(row[i], row[i + 1])):
				i += 1
				continue
			var j := i
			while j < n - 1 and not done.has(Vector2i(row[j], row[j + 1])):
				done[Vector2i(row[j], row[j + 1])] = true
				j += 1
			_stretch(maxi(0, i - 1), mini(n - 1, j + 1), i, j, row, mids, looks, X, sea, [solid, B], rim, marked, row_of, gone)
			i = j
		var first: Array = looks[Vector2i(row[0], row[1])]
		var end: Array = looks[Vector2i(row[n - 2], row[n - 1])]
		var tip := at[row[n - 1]]                                  # the head where the goods arrive: its point stands where the line ends, outside the building
		var back := row[maxi(0, n - 4)]
		var hd := (tip - at[back]).normalized()
		if not heads.any(func(q): return (q[0] as Vector2).distance_to(tip) < float(H.heads_near) and (q[1] as Vector2).dot(hd) > float(H.same_way)):
			heads.append([tip, hd])
			_new_last.heads.append({"tip": tip, "dir": hd, "at": tip, "sea": sea, "pace": Track.pace_of(float(links[Vector2i(row[n - 2], row[n - 1])].effort), sea)})
			top.row = float(row_of[Vector2i(row[n - 2], row[n - 1])])
			marks.row = top.row
			var rise := clampf((mids[row[n - 1]].y - mids[back].y) / maxf(0.3, tip.distance_to(at[back])), -0.8, 0.8)
			_head(top, mids[row[n - 1]], hd, rise, end[1], H, end[2], rim)
			_head(marks, mids[row[n - 1]], hd, rise, end[1], H, Color(end[2], float(X.behind_heads)), Color(0, 0, 0, 0))
		var sd := (at[row[1]] - at[row[0]]).normalized()
		var spot := at[row[0]] + Vector2(sd.y, -sd.x) * float(first[1])
		if not dots.has(row[0]) and not tips.any(func(q): return spot.distance_to(Geometry2D.get_closest_point_to_segment(spot, q[0], q[1])) < float(X.dot.beside)):
			dots[row[0]] = true
			_new_last.dots.append({"at": at[row[0]], "sea": sea})
			var D: Dictionary = X.dot
			top.row = float(row_of[Vector2i(row[0], row[1])])
			marks.row = top.row
			var so := Vector3(sd.y, 0.0, -sd.x) * float(first[1])
			_dot(top, mids[row[0]], so, float(D.radius) + float(D.rim), rim)
			_dot(top, mids[row[0]], so, float(D.radius), first[2])
			_dot(marks, mids[row[0]], so, float(D.radius), Color(first[2], float(X.behind_heads)))
	for q in marked:
		_new_last.chevrons.append({"at": q[0], "dir": q[1], "sea": sea})
	behind.add(B)                                               # (how faint: the shader knows)
	solid.add(B)
	solid.add(top)
	_new_last["links"].merge(links)
	if not sea:
		_routes(N, trips, mids, looks)
	return await breathe.call()


## How high people walk at each point. Asking is most of the work, so first only every fourth point is asked, and of those between only the ones
## where the ground does not go on evenly, level or up or down.
func _heights(y: PackedFloat32Array, at: PackedVector2Array, ways: Array, breathe: Callable) -> bool:
	for w in ways:
		if await breathe.call():
			return true
		var row: PackedInt32Array = w.i
		var n := row.size()
		var apart := 4
		for i in range(0, n, apart):
			if is_nan(y[row[i]]):
				y[row[i]] = maxf(0.0, field.walk_y(at[row[i]]))
		while apart > 1:
			var half := apart / 2
			for i in range(half, n, apart):
				if not is_nan(y[row[i]]):
					continue
				var even := false
				var a := y[row[i - half]]
				var b := a
				if i + half < n:
					b = y[row[i + half]]
					var before := y[row[i - half - apart]] if i - half >= apart else a * 2.0 - b
					var after := y[row[i + half + apart]] if i + half + apart < n else b * 2.0 - a
					even = absf((a - before) - (b - a)) < 0.06 * half and absf((after - b) - (b - a)) < 0.06 * half and (absf(a - b) > 0.04 or absf(before - after) < 0.12)
				y[row[i]] = (a + b) * 0.5 if even else maxf(0.0, field.walk_y(at[row[i]]))
			apart = half
	for R in field._walk_rounds:                                 # ST3: round a spiral on the turn it is on, not on the highest
		for w in ways:
			var last := NAN
			for i: int in w.i:
				var on := preload("res://scripts/stair_round.gd").height(R[1], at[i], last, func(p): return field._pave_y(p)) if (R[0] as Rect2).has_point(at[i]) else NAN
				y[i] = on if not is_nan(on) else y[i]
				last = y[i]
		if await breathe.call():
			return true
	return false


## Is a quay, a piazza or a pier so near that its edge could be here? (A quick look; elsewhere nobody needs to feel round for one.)
func _by_an_edge(p: Vector2, near: float) -> bool:
	for s in field.quays().standing():
		if (s.at as Vector2).distance_to(p) < float(s.far) + near:
			return true
	for P in Levelling.pads:
		if (P.at as Vector2).distance_to(p) < float(P.r) + near:
			return true
	for s in field._walk_docks:
		if (s.at as Vector2).distance_to(p) < (40.0 if str(s.kind) == "slipway" else float(s._line.len) + 4.0) + near:
			return true
	return false


## Where the ground jumps (the edge of a quay, the wall behind a piazza) the line comes up to it as a ramp and not as a zigzag: nowhere steeper than `steep`
## metres a metre, and with a soft foot. It is only ever raised, so it never goes into the ground.
static func _soft_rise(up: PackedFloat32Array, at: PackedVector2Array, links: Dictionary, steep: float, times: int) -> void:
	var a := PackedInt32Array()
	var b := PackedInt32Array()
	var most := PackedFloat32Array()
	for k: Vector2i in links:
		if k.x < k.y or not links.has(Vector2i(k.y, k.x)):         # (each stretch once)
			a.append(k.x)
			b.append(k.y)
			most.append(at[k.x].distance_to(at[k.y]) * steep)
	var todo := true
	var rounds := 0
	while todo and rounds < 200:
		todo = false
		rounds += 1
		for i in a.size():
			var d := up[a[i]] - up[b[i]]
			if d > most[i] + 0.001:
				up[b[i]] = up[a[i]] - most[i]
				todo = true
			elif d < -most[i] - 0.001:
				up[a[i]] = up[b[i]] - most[i]
				todo = true
	if rounds < 2:
		return
	for t in times:                                             # the foot of a ramp: no lower than halfway between the points beside it
		var sum := PackedFloat32Array()
		var n := PackedFloat32Array()
		sum.resize(up.size())
		n.resize(up.size())
		for i in a.size():
			sum[a[i]] += up[b[i]]
			sum[b[i]] += up[a[i]]
			n[a[i]] += 1.0
			n[b[i]] += 1.0
		for i in up.size():
			if n[i] > 1.0:
				up[i] = maxf(up[i], sum[i] / n[i])


## Part of one way: the pale edge and the line from point a to point b of its row (one more at either end than what is new, so that nothing
## gapes where it meets what is there), and the small marks on the new part, from i to j. P = [where the edges, the lines and the marks go].
func _stretch(a: int, b: int, i: int, j: int, row: PackedInt32Array, mids: PackedVector3Array, looks: Dictionary, X: Dictionary, sea: bool, P: Array, rim: Color, marked: Array, row_of: Dictionary, gone: Dictionary) -> void:
	var n := row.size()
	var edge := float(X.width.rim)
	var under := float(X.head.long) * float(X.head.under)          # at its end the line stops short: under the head
	var S: _Paint = P[0]
	var B: _Paint = P[1]
	var dirs := PackedVector3Array()
	var os := PackedFloat32Array()
	_along(a, b, i, j, row, mids, X, sea, gone)
	var before: Array = looks[Vector2i(row[maxi(0, a - 1)], row[a])] if a > 0 else looks[Vector2i(row[0], row[1])]
	for q in range(a, b + 1):                                 # at each point: which way on, how wide, how far aside, which colour
		var here := row[q]
		var after: Array = looks[Vector2i(here, row[q + 1])] if q < n - 1 else before
		var d := mids[row[mini(n - 1, q + 1)]] - mids[row[maxi(0, q - 1)]]
		d.y = 0.0
		d = d.normalized()
		var l := Vector3(d.z, 0.0, -d.x)
		var w := (float(before[0]) + float(after[0])) * 0.25      # (half of the width)
		var o := (float(before[1]) + float(after[1])) * 0.5
		var c: Color = before[2] if before[2] == after[2] else (before[2] as Color).lerp(after[2], 0.5)
		var short := d * -under if q == n - 1 else Vector3.ZERO
		var m := mids[here]
		var k := S.put(m, l * (o - w - edge) + short, rim)
		S.put(m, l * (o + w + edge) + short, rim)
		if q > a:
			S.idx.append_array([k - 2, k - 1, k + 1, k - 2, k + 1, k])
		for side in 2:                                           # K3: each stretch has its own corners: the same place, its own row and its own metres
			if (side == 0 and q == a) or (side == 1 and q == b):
				continue
			var link := Vector2i(row[q - 1], here) if side == 0 else Vector2i(here, row[q + 1])
			var s := float(gone[link][1 - side])
			B.row = float(row_of[link])
			B.glide = Vector2(s, -1.0)
			var e := B.put(m, l * (o - w) + short, c)
			B.glide.x = s
			B.glide.y = 1.0
			B.put(m, l * (o + w) + short, c)
			if side == 0:
				B.idx.append_array([e - 2, e - 1, e + 1, e - 2, e + 1, e])
		dirs.append(d)
		os.append(o)
		before = after
	var M: Dictionary = X.marks                                # where the small marks stand when nothing moves (for the tests; the shader paints them)
	var same := float(X.head.same_way)
	var every := float(M.every) * (float(M.sea) if sea else 1.0)
	var total := 0.0
	for q in range(i, j):
		total += mids[row[q]].distance_to(mids[row[q + 1]])
	var count := floori(total / every - 0.4)
	if count < 1:
		return
	var run := 0.0
	var next := (total - every * (count - 1)) * 0.5
	var said := 0
	var others := marked.size()                               # (its own marks stand evenly apart: only those of other stretches can be near)
	for q in range(i, j):
		var p0 := mids[row[q]]
		var p1 := mids[row[q + 1]]
		var seg := p0.distance_to(p1)
		while said < count and next <= run + seg + 0.0001:
			var u := clampf((next - run) / maxf(seg, 0.001), 0.0, 1.0)
			var d3 := dirs[q - a].lerp(dirs[q - a + 1], u).normalized()
			var d := Vector2(d3.x, d3.z)
			var o := lerpf(os[q - a], os[q - a + 1], u)
			var p := p0.lerp(p1, u)
			said += 1
			next += every
			var spot := Vector2(p.x, p.z) + Vector2(d.y, -d.x) * o
			var near := false
			for o2 in others:
				var g: Array = marked[o2]
				if (g[0] as Vector2).distance_squared_to(spot) < every * every * 0.5 and (g[1] as Vector2).dot(d) > same:
					near = true
					break
			if near:
				continue
			marked.append([spot, d])
		run += seg


## A round spot.
func _dot(P: _Paint, at: Vector3, aside: Vector3, r: float, col: Color) -> void:
	var mid := P.put(at, aside, col)
	for q in 14:
		P.put(at, aside + Vector3(cos(TAU * q / 14.0), 0.0, sin(TAU * q / 14.0)) * r, col)
		P.idx.append_array([mid, mid + 1 + q, mid + 1 + (q + 1) % 14])


## K3 (26 Dec 2026): how far along its way (in metres) each new stretch from i to j begins and ends: on from the line it leaves, and stretched by a hair so
## that it meets the line it joins in step. So the small arrows glide on over a join without a jump.
func _along(a: int, b: int, i: int, j: int, row: PackedInt32Array, mids: PackedVector3Array, X: Dictionary, sea: bool, gone: Dictionary) -> void:
	var s := 0.0
	if i > a and gone.has(Vector2i(row[i - 1], row[i])):
		s = float(gone[Vector2i(row[i - 1], row[i])][1])
	var long := 0.0
	for q in range(i, j):
		long += mids[row[q]].distance_to(mids[row[q + 1]])
	var by := 1.0
	if b > j and gone.has(Vector2i(row[j], row[j + 1])) and long > 0.1:
		var turn := float(X.marks.every) * (float(X.marks.sea) if sea else 1.0) * 2.0
		var more := wrapf(float(gone[Vector2i(row[j], row[j + 1])][0]) - s - long, -turn * 0.5, turn * 0.5)
		if absf(more) < long * float(X.move.stretch):
			by = (long + more) / long
	for q in range(i, j):
		var on := s + mids[row[q]].distance_to(mids[row[q + 1]]) * by
		gone[Vector2i(row[q], row[q + 1])] = [s, on]
		s = on


## K3: which trips go over each stretch of a net: {stretch: its row in _rows}. Stretches with the same trips share a row.
func _rows_of(N: Dictionary, trips: Array, sea: bool) -> Dictionary:
	var by := {}
	for w in N.ways:
		var row: PackedInt32Array = w.i
		for q in row.size() - 1:
			(by.get_or_add(Vector2i(row[q], row[q + 1]), []) as Array).append(int(w.trip))
	var had := {}
	var out := {}
	for k in by:
		var name := str(by[k])
		if not had.has(name):
			had[name] = _new_rows.size()
			_new_rows.append({"lines": (by[k] as Array).map(func(t): return trips[t].line), "sea": sea, "to": 0.0, "is": 0.0})
		out[k] = had[name]
	return out


var _rows := []                        # K3: [{"lines": the trips of one or more stretches, "sea", "to" (1 = something is on its way there now), "is" (what is shown: eased)}]
var _busy: ImageTexture                # K3: what is shown of each, for the shader: red = something is on its way, green = by sea
var _gone := [0.0, 0.0]                # K3: how many metres the small arrows have glided so far: where goods are on the way, and where none are now
var _pace := 1.0                       # K3: 1 = they glide, 0 = the game is paused
var _look := 0.0
var _plan_look := 0.0
var _busy_changes := 0                 # for tests and timings: how often the texture was sent


## K3: is something on each way now? (field_daily.moving_on: the carriers' own loads.) at_once: no easing (the lines are new).
func _look_who_moves(at_once := false) -> void:
	_look = float(Track.cfg.clear.move.look_s)
	if _rows.is_empty():
		return
	var ends := field.moving_ends()
	var one: bool = field.deliver_view != null and field.deliver_view.only_now() != ""   # (O12: the way he has just chosen shows at its full strength)
	for r in _rows:
		r.to = 1.0 if one or (r.lines as Array).any(func(l): return field.moving_on(l, ends)) else 0.0
		if at_once:
			r.is = r.to
	if at_once:
		_send_busy()


func _send_busy() -> void:
	var img := Image.create_empty(_rows.size(), 1, false, Image.FORMAT_RG8)
	for i in _rows.size():
		img.set_pixel(i, 0, Color(smoothstep(0.0, 1.0, float(_rows[i].is)), 1.0 if bool(_rows[i].sea) else 0.0, 0.0))
	if _busy != null and _busy.get_width() == _rows.size():
		_busy.update(img)
	else:
		_busy = ImageTexture.create_from_image(img)
	_busy_changes += 1
	for what in ["solid", "behind", "marks"]:
		_arrow_mat(what).set_shader_parameter("busy", _busy)


## K3: one frame of gliding: two numbers for the shader. Only while there are lines on show (_process); in a pause they come to rest as the sea does.
func _glide(delta: float) -> void:
	if _rows.is_empty():
		return
	var V: Dictionary = Track.cfg.clear.move
	_look -= delta
	if _look <= 0.0:
		_look_who_moves()
	var turned := false
	for r in _rows:
		if float(r.is) != float(r.to):
			r.is = move_toward(float(r.is), float(r.to), delta / maxf(0.01, float(V.eases_s)))
			turned = true
	if turned:
		_send_busy()
	_pace = Sea.pace(_pace, bool(V.pause_stops) and Sea.still(), delta, float(V.pause_s))
	if _pace <= 0.0:
		return
	var turn := float(Track.cfg.clear.marks.every) * float(Track.cfg.clear.marks.sea) * 2.0   # (after so many metres it looks the same again)
	for k in 2:
		_gone[k] = fposmod(float(_gone[k]) + delta * _pace * float(V.busy if k == 0 else V.idle), turn)
	for what in ["solid", "behind"]:
		var m := _arrow_mat(what)
		m.set_shader_parameter("gone_busy", _gone[0])
		m.set_shader_parameter("gone_idle", _gone[1])


## A head: its point where the line ends, so that it stays outside the building from near and far.
func _head(P: _Paint, at: Vector3, d: Vector2, rise: float, o: float, H: Dictionary, col: Color, rim: Color) -> void:
	var f := Vector3(d.x, rise, d.y)
	var l := Vector3(d.y, 0.0, -d.x)
	var g := float(H.rim)
	var m := l * o - f * g * 1.7
	if rim.a > 0.0:
		P.tri(at, m + f * g * 1.7, m - f * (float(H.long) + g) + l * (float(H.wide) + g * 1.3), m - f * (float(H.long) + g) - l * (float(H.wide) + g * 1.3), rim)
	P.tri(at, m, m - f * float(H.long) + l * float(H.wide), m - f * float(H.long) - l * float(H.wide), col)


## The drawn buildings in use: each store house, stall and workshop a line goes to or leaves (as L1's _in_use).
func _in_use_roots(lines: Array = last.lines) -> Array:
	var out := []
	var spots := {}
	for ln in lines:
		if bool(ln.get("sea", false)):
			continue
		var p: PackedVector2Array = ln.path
		spots[p[p.size() - 1]] = true
		if not ln.has("home"):
			spots[p[0]] = true
	if field.services_node != null:
		var roots := field.services_node.get_children().filter(func(nd): return nd.has_meta("svc_at") and not nd.is_queued_for_deletion())
		for s in field.services:
			if spots.keys().any(func(at): return (s.at as Vector2).distance_to(at) < 1.0):
				for nd in roots:
					if (nd.get_meta("svc_at") as Vector2).distance_to(s.at) < 0.5 and not nd in out:
						out.append(nd)
	for ln in lines:                                     # a workshop: the house a line arrives at
		if bool(ln.get("sea", false)) or str(ln.get("kind", "")) != "user":
			continue
		var p: PackedVector2Array = ln.path
		for h in field.plots.houses:
			if h.has("m") and h.has("poly") and (h.m as Vector2).distance_to(p[p.size() - 1]) < 1.0:
				var hn = field.house_nodes.get(str(h.get("key", "")), null)
				if hn != null and is_instance_valid(hn) and not hn in out:
					out.append(hn)
	return out


## One white line round a whole building: a simple shape of it (InUseShape), seen first by the mask, then drawn eight times a few pixels to each side.
func _white_line(root: Node3D) -> Array:
	var S := InUseShape.of(root, Track.cfg.clear.in_use)
	var out := []
	var shapes: Array = S.whole
	if not (S.idx as PackedInt32Array).is_empty():
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = S.at
		arr[Mesh.ARRAY_INDEX] = S.idx
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		shapes.append([mesh, Transform3D.IDENTITY, null])
	var tiles := _near_roofs(root)
	var kind := "" if root.has_meta("svc_at") else "_house"
	var stands := root.global_transform if root.is_inside_tree() else root.transform
	for q in shapes:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = q[0]
		mm.instance_count = 8
		for i in 8:
			mm.set_instance_transform(i, Transform3D.IDENTITY)
		var line := MultiMeshInstance3D.new()
		line.multimesh = mm
		line.material_override = _arrow_mat("line" + kind)
		var mask := MeshInstance3D.new()
		mask.mesh = q[0]
		mask.material_override = _arrow_mat("mask" + kind)
		for gi: GeometryInstance3D in [mask, line]:
			gi.name = "InUse"
			gi.set_meta("round", root.get_instance_id())
			gi.set_meta("tiles", tiles)
			if q[2] != null:                                         # (the near and the far roof tiles take turns by distance)
				gi.visibility_range_begin = (q[2] as GeometryInstance3D).visibility_range_begin
				gi.visibility_range_end = (q[2] as GeometryInstance3D).visibility_range_end
			gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			gi.extra_cull_margin = 1.0
			gi.transform = stands * (q[1] as Transform3D)
			add_child(gi)
			out.append(gi)
	return out


## The near roof tiles of a new house are made a few a frame (RoofTiles.pump), so its white line may be there before them. Made again then: the tiles
## stand up in front of the plain roof, and a mask without them lets the line be painted all over that slope (X4, third go, 25 Dec 2026).
func _roofs_came() -> void:
	if RoofTiles.built == _roofs_seen:
		return
	_roofs_seen = RoofTiles.built
	var again := {}
	for n in _kept:
		if is_instance_valid(n) and n.has_meta("round"):
			var root = instance_from_id(int(n.get_meta("round")))
			if is_instance_valid(root) and _near_roofs(root) > int(n.get_meta("tiles")):
				again[root] = true
	for root in again:
		var id: int = root.get_instance_id()
		for n in _kept.filter(func(k): return is_instance_valid(k) and k.has_meta("round") and int(k.get_meta("round")) == id):
			_kept.erase(n)
			n.queue_free()
		_kept.append_array(_white_line(root))


static func _near_roofs(root: Node) -> int:
	return root.find_children("*RoofTilesNear*", "MeshInstance3D", true, false).size()


var _roofs_seen := -1


## The numbers: once the camera and whatever carries a number have moved, each is put where it covers no other (NumberSpread has the rule).
func _process(delta: float) -> void:
	var _fz := Time.get_ticks_usec()                         # O4: a named part of the freeze log
	_place_numbers(delta)
	FreezeLog.part("numbers over the town", _fz)


func _place_numbers(delta: float) -> void:
	var live: Dictionary = field.live_view._nodes if field != null and field.live_view != null else {}
	var clear := clearer() and Track.good != "" and Track.on()
	var cam := get_viewport().get_camera_3d()
	if not clear or cam == null:
		if not numbers_on_screen.is_empty():                     # switched off: every number back on its own place
			for k in live:
				(live[k].badge as Node3D).position = Vector3(0, float(field.live_view.cfg.badge_above), 0)
			numbers_on_screen = []
			_spread = NumberSpread.new()
		return
	_roofs_came()
	_glide(delta)
	var C: Dictionary = Track.cfg
	var size := get_viewport().get_visible_rect().size
	var tall := tan(deg_to_rad(cam.fov * 0.5))
	var px := float(C.unit) * size.y * 0.5 / tall                # one of track.json's units in pixels
	var items := []
	var all := []
	var from := cam.global_transform.affine_inverse()
	var B: Dictionary = C.badge
	var live_wide := float(B.tile) + float(B.gap) + float(B.pad) * 2.0 + float(B.digit) * 2.0
	var above := Vector3(0, float(field.live_view.cfg.badge_above), 0)
	var beside := float(field.live_view.cfg.badge_beside)
	for b in _badges:
		all.append([b.id, b.node, b.at, float(b.wide), 0.0])
	for k in live:
		all.append([k, live[k].badge, (live[k].root as Node3D).position + above, live_wide, beside])
	var used := []
	for a in all:
		var p: Vector3 = from * (a[2] as Vector3)
		if p.z > -0.5:
			continue
		var s := Vector2(size.x * 0.5 + p.x / -p.z / tall * size.y * 0.5 + float(a[4]) * px, size.y * 0.5 - p.y / -p.z / tall * size.y * 0.5)
		if s.x < -200.0 or s.y < -200.0 or s.x > size.x + 200.0 or s.y > size.y + 400.0:
			continue
		items.append({"id": a[0], "x": s.x, "y": s.y, "w": float(a[3]) * px, "h": float(B.tile) * px})
		used.append([a, -p.z])
	var ups := _spread.step(items, delta, C.clear.numbers, size.y / 900.0)
	var up_dir := cam.global_transform.basis.y
	for i in items.size():
		(used[i][0][1] as Node3D).global_position = (used[i][0][2] as Vector3) + up_dir * float(ups[items[i].id]) * 2.0 * tall * float(used[i][1]) / size.y
	numbers_on_screen = items


## How far up, in pixels, a moving number stands now (for a click on it).
func number_up(id: String) -> float:
	return float(_spread.ups.get(id, 0.0)) if clearer() else 0.0
