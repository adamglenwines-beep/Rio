class_name QuayTool
extends RefCounted
## Q1 (stone and quay run): the Quay tool, and the quays that stand, for plot_field.gd: what the player clicks, the preview, building
## and taking away. Rules in scripts/quay.gd, drawing in scripts/quay_stone.gd, numbers and words in data/quay.json.
## D3 (plots, checks and cliffs run): each stretch of its edge is straight or curved, chosen with the key V or two buttons in the strip.

var f: PlotField
var pts := []                               # the places clicked so far
var bent := []                              # D3: is the stretch from each to the next one a curve
static var curved = null                    # D3: is the stretch in hand a curve (kept from one quay to the next)
var plan := {}                              # what would be built of them
var _hover := Vector2.INF                   # ... with the pointer as the next corner
var _hover_plan := {}
var _looked := 0                            # D3: when that was worked out (it takes some hundredths of a second)
var _later := false                         # ... and is it to be done again in a moment
var _words := ""                            # what is said of the plan shown, whose words they are, and since when
var _words_of := {}
var _said := 0


func _init(field: PlotField) -> void:
	f = field
	Quay.ready()
	if curved == null:
		curved = str(Quay.cfg.curve.start) == "curved"


static func deck() -> float:
	return float(PlotField.harbour_cfg().deck_above_water)


## (W1: not one that is still being built: nothing starts from it, lies at it or walks on it.)
func standing() -> Array:
	if _holding:                                               # O15: whoever holds the quays asks this for each of many spots
		if _held_all.is_empty():
			_held_all = [f.services.filter(func(s): return str(s.kind) == "quay" and s.has("poly") and not s.has("site"))]
		return _held_all[0]
	return f.services.filter(func(s): return str(s.kind) == "quay" and s.has("poly") and not s.has("site"))


## The quay a spot is on (or within `near` metres of), or {}.
func at(p: Vector2, near := 0.0) -> Dictionary:
	for s in standing():
		if (s.at as Vector2).distance_to(p) < float(s.get("far", 60.0)) + near and Quay.away(s.poly, p) <= near:
			return s
	return {}


## The run of a quay's edge a spot is on, and how far along it: [run, metres], or [].
func run_at(p: Vector2) -> Array:
	for s in standing():
		if (s.at as Vector2).distance_to(p) > float(s.far) + 1.0:
			continue
		var best := 0.6
		var out := []
		for L in Quay.runs(s.poly, s.pts, 0.0, s.get("turns")):
			var e := Quay.nearest(L, p)
			if e[0] < best:
				best = e[0]
				out = [L, e[1]]
		if not out.is_empty():
			return out
	return []


## The way out to sea from a spot on a quay's edge (square to it), or ZERO.
func seaward(p: Vector2) -> Vector2:
	var r := run_at(p)
	return Quay.spot(r[0], r[1])[2] if not r.is_empty() else Vector2.ZERO


## Where a ramp leaves a quay its edge has no cap stones: [[middle, half width], ...]
func gaps(s: Dictionary) -> Array:
	var out := []
	for o in f.services:
		if str(o.kind) == "slipway" and not o.has("site") and Quay.away(s.poly, o.at) < 0.8:
			out.append([o.at, float(PlotField.harbour_cfg().slipway.join.half)])
		if str(o.kind) == "breakwall" and o.has("pts") and not o.has("site") and Quay.away(s.poly, o.at) < 0.8:   # G5: nor where a breakwall goes out from it
			out.append([o.at, float(Breakwall.cfg.width) * 0.5 - 0.1])
	return out


## What Quay.plan asks. `but` = a quay left out (when it is drawn again). begun = with what is still being built (W1: nothing may be
## laid over that, but a quay beside it is drawn as if it were not there yet).
func world(mid: Vector2, far: float, but := {}, begun := true) -> Dictionary:
	var C := Quay.cfg
	var keep := float(C.keep)
	var list := []                                            # [outline, its box, name]
	var add := func(poly: Array, name: String) -> void:
		var p := PackedVector2Array(poly)
		var box := Rect2(p[0], Vector2.ZERO)
		for q in p:
			box = box.expand(q)
		if box.grow(1.0).has_point(mid) or Rect2(mid - Vector2.ONE * far, Vector2.ONE * far * 2.0).intersects(box):
			list.append([p, box, name])
	for h in f.plots.houses:
		if (h.poly[0] as Vector2).distance_squared_to(mid) > (far + 30.0) * (far + 30.0):
			continue                                             # D3: (most are nowhere near; growing them all took half the time)
		if h.has("pid") or h.has("of_pid") or Play.is_approved(h) or str(h.get("kind", "")) == "annex":
			add.call(_grown(h.poly, keep), "house")
	for id in Play.fixed:
		if Play.fixed[id].has("poly"):
			add.call(_grown(Play.fixed[id].poly, keep), "plot you approved")
	for s in f.services:
		if s == but or not begun and HarbourSite.is_one(s):
			continue
		var kind := str(s.kind)
		var name := str((Households.cfg.services.get(kind, {}) as Dictionary).get("name", kind))
		if Towns.has_piazza(kind):
			var m := (float(Levelling.cfg.margin) if s.has("pad_y") else 0.0) + float(C.lane_keep)
			var ring := []
			for k in 48:
				ring.append((s.at as Vector2) + Vector2.from_angle(TAU * k / 48.0) * (Towns.rim(s.at, TAU * k / 48.0) + m))
			add.call(ring, "piazza")
		elif kind in ["dock", "pier"]:
			for q in Piers.shapes(Piers.line_of(s, PlotField.dock_length() - Piers.head()), 0.1):
				add.call(q, name)
		elif kind == "breakwall":
			for q in Breakwall.shapes(s.pts, 0.1):
				add.call(q, name)
			if not (s.get("land", []) as Array).is_empty():       # G5: nor over the slope up to it
				add.call(_grown(s.land, 0.1), name)
		elif kind == "quay":
			add.call(s.poly, name)
		elif kind == "slipway":
			var d: Vector2 = (s.dir as Vector2).normalized()
			var side := d.orthogonal() * (float(f.harbour_cfg().slipway.join.half) + 0.12)
			add.call([(s.at as Vector2) - d * 1.0 - side, (s.at as Vector2) - d * 1.0 + side, (s.at as Vector2) + d * 9.0 + side, (s.at as Vector2) + d * 9.0 - side], name)
			var r := f._ramp_run(s)                              # and its stone way in
			add.call(Array(RampJoin.shape(r, float(f.harbour_cfg().slipway.join.half) + 0.1)), name)
		elif s.has("pools") or s.has("own_plot"):                 # O14: salt pans, piece by piece; YARD1: a building with its plot
			for q in PlotField.service_shapes(s, keep):
				add.call(q, name)
		else:
			add.call(PlotField.service_shape(s, keep), name)
	var lanes := []
	var hw := f.plots.half_w + float(C.lane_keep)
	for L in f.plots.lines:
		var p: PackedVector2Array = L.pts
		for i in p.size() - 1:
			if Geometry2D.get_closest_point_to_segment(mid, p[i], p[i + 1]).distance_to(mid) < far + hw:
				lanes.append([p[i], p[i + 1]])
	var own := PackedVector2Array(but.get("poly", []))
	var walls := {}                                            # KA4: what may shut a small gap in, laid together once and only when it is asked for
	var cells := {}                                            # D3: what is near each 2 m square, looked up once: hardly any has something
	return {
		"ground": func(p: Vector2) -> float:
			if not own.is_empty() and Geometry2D.is_point_in_polygon(p, own):
				return PlotField.height_raw(p.x, p.y)
			return PlotField.height(p.x, p.y),
		"land": func(p: Vector2) -> float: return PlotField.height_raw(p.x, p.y),
		"walls": func(box: Rect2) -> Dictionary:
			if walls.is_empty() or not (walls.box as Rect2).encloses(box):
				walls.merge(_walls(box.grow(4.0), list), true)          # (a little more: the pointer moves on)
			return walls,
		"stop": func(p: Vector2) -> String:
			var c := Vector2i((p * 0.5).floor())
			if not cells.has(c):
				var box := Rect2(Vector2(c) * 2.0, Vector2(2, 2)).grow(0.01)
				var m := box.get_center()
				cells[c] = [list.filter(func(e): return box.intersects(e[1])),
					lanes.filter(func(l): return Geometry2D.get_closest_point_to_segment(m, l[0], l[1]).distance_to(m) < hw + 1.5)]
			for e in cells[c][0]:
				if (e[1] as Rect2).has_point(p) and Geometry2D.is_point_in_polygon(p, e[0]):
					return e[2]
			for l in cells[c][1]:
				if Geometry2D.get_closest_point_to_segment(p, l[0], l[1]).distance_squared_to(p) < hw * hw:
					return "lane"
			return ""}


## KA4: what stands round a place, for Quay.gaps_filled(): all that `world` knows of, the lanes in pieces, and the steps down from a piazza (those the
## paving goes under when it is drawn over them, but does not leave a hole beside).
func _walls(box: Rect2, list: Array) -> Dictionary:
	var by := float(Quay.cfg.gaps.mouth) * 0.5
	var each := []                                              # [outline, name, its box]
	for e in list:
		if box.intersects(e[1]):
			each.append([Quay._facing(e[0]), e[2], e[1]])
	var wide := f.plots.half_w + float(Quay.cfg.lane_keep)
	for L in f.plots.lines:
		var p: PackedVector2Array = L.pts
		var i := 0
		while i < p.size() - 1:
			var piece := p.slice(i, i + 9)
			i += 8
			if Quay.box_of(piece).grow(wide).intersects(box):
				for q in Geometry2D.offset_polyline(piece, wide, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND):
					if not Geometry2D.is_polygon_clockwise(q):
						each.append([q, "lane", Quay.box_of(q)])
	for s in f.services:
		if not Towns.has_piazza(str(s.kind)) or s.has("site") or not box.grow(30.0).has_point(s.at):
			continue
		for st in f.pad_flights_all(s):
			var side: Vector2 = (st[3] as Vector2).orthogonal() * float(Levelling.cfg.step_width) * 0.5
			var foot: Vector2 = (st[0] as Vector2) - (st[3] as Vector2) * 0.4
			var q := Quay._facing(PackedVector2Array([(st[2] as Vector2) - (st[3] as Vector2) * 0.3 + side, (st[2] as Vector2) - (st[3] as Vector2) * 0.3 - side, foot - side, foot + side]))
			each.append([q, "steps", Quay.box_of(q)])
	for g in f.stairs().works.ground() + f.ramps().on_ground().map(func(r): return Ramps.shape(r)):   # (ST1: and steps being built)
		var q := Quay._facing(g)
		if box.intersects(Quay.box_of(q)):
			each.append([q, "steps", Quay.box_of(q)])
	var rings := []
	for e in each:
		if str(e[1]) in ["slipway", "pier", "dock", "breakwall"]:
			continue
		for q in Geometry2D.offset_polygon(e[0], by, Geometry2D.JOIN_ROUND):
			Quay.laid_on(rings, q)
	return {"rings": rings, "each": each, "box": box}


## KA4: the quays that stand get their small gaps paved too, for nothing, when the game is loaded or something beside them has changed. True when one grew.
var _mended := {}                           # a quay's spot -> what stood beside it when it was last looked at (0: that of all of them together)
func mend() -> bool:
	if not bool(Quay.cfg.gaps.on):
		return false
	var lanes := []                                             # [its box, what it is], one for each lane
	for L in f.plots.lines:
		lanes.append([Quay.box_of(L.pts), hash(L.pts)] if L.pts.size() > 1 else [Rect2(), 0])
	var things_ := []
	for o in f.services:
		things_.append([o.at, hash([o.at, o.kind, o.has("site"), HarbourSite.still_laid(o), o.get("pad_y", 0.0), o.get("dir", 0), o.get("piazza_r", 0.0), o.get("poly", []).size(), o.get("lane_entries", [])])])
	var all := hash([lanes, things_, Ramps.version, f._standing.map(func(h): return h.poly[0])])
	if int(_mended.get(0, 0)) == all:
		return false
	_mended[0] = all
	var grew := false
	for s in standing():
		if HarbourSite.still_laid(s):                              # (while its stones are being laid its outline stays: afterwards)
			continue
		var far := float(s.far) + 14.0
		var box := Rect2((s.at as Vector2) - Vector2.ONE * far, Vector2.ONE * far * 2.0)
		var beside := Quay.box_of(PackedVector2Array(s.poly)).grow(Quay.REACH + 2.0)   # (houses come and go often: only those a gap can reach)
		var sig := hash([lanes.filter(func(l): return box.intersects(l[0])), things_.filter(func(o): return box.grow(20.0).has_point(o[0])), f._standing.filter(func(h): return beside.has_point(h.poly[0])).map(func(h): return h.poly)])
		if int(_mended.get(s.at, 0)) == sig:
			continue
		_mended[s.at] = sig
		var poly := PackedVector2Array(s.poly)
		var more := Quay.gaps_filled(poly, s.pts, float(s.y_deck), world(s.at, far, s))
		if Quay.size(more) < Quay.size(poly) + float(Quay.cfg.gaps.least_m2):
			continue
		s["held"] = _to_hold(s)
		if not s.has("bare"):
			s["bare"] = s.poly
		s.poly = Array(more)
		s.area = Quay.size(more)
		for q in more:
			s.far = maxf(float(s.far), (s.at as Vector2).distance_to(q))
		grew = true
	return grew


## KA4: the steps and the ramps down on to a quay as they stand, written down before its outline is mended: they stay where they are and go the way they
## went as long as that still fits (_held_steps, RampTool.of_quay). (With a gap beside its head paved there was room straight out for a ramp that
## ran along the wall, and it turned by a quarter.)
func _to_hold(s: Dictionary) -> Array:
	var out := []
	for w in ways(s):
		var was: Dictionary = w.get("was", w)
		if str(was.kind) == "steps":
			out.append({"top": was.top, "in": (was["in"] as Vector2) * (1.0 if float(was.ys[0]) > float(s.y_deck) else -1.0), "off": was.off, "how": was.how, "from": was.pts[0], "touch": str(was.get("touch", ""))})
		if str(w.kind) == "slope" and str(was.kind) in ["steps", "stairs"]:
			out.append({"top": w.top, "in": w["in"], "turn": w.turn, "clear": w.clear, "long": w.long})
	return out


## Where a lane or piazza touches it, just at one of the spots written down: that one as _flight_at wants it.
func _held_steps(s: Dictionary, at_: Array, solid: Array, key := "") -> Dictionary:
	var list: Array = s.get("held", []).filter(func(h): return not h.has("turn"))
	var rank := func(h: Dictionary) -> int:                      # KA3: its own first: where two lanes touch the quay at one spot, the other one's would do as well
		return 0 if h.get("touch", "") == key and key != "" else (1 if Ramps.marked("quay", h.top).is_empty() else 2)
	var sorted := list.filter(func(h): return rank.call(h) == 0) + list.filter(func(h): return rank.call(h) == 1) + list.filter(func(h): return rank.call(h) == 2)
	for h in sorted:
		var c := held_at(h, at_)
		if not c.is_empty() and (c[3] as Vector2).distance_to(h.from) < 0.8:       # (from the same lane: two may touch it there)
			var out := _flight_at(s, at_, solid, float(h.off), h.how, [c])
			if not out.is_empty():
				return out
	return {}


## Its head among the places `at_` (as _touch gives them), the height and the spot before it from the nearest of them; [] = nothing touches the quay there now.
static func held_at(h: Dictionary, at_: Array) -> Array:
	var best := 0.4
	var out := []
	for c in at_:
		var d := (c[0] as Vector2).distance_to(h.top)
		if d < best:
			best = d
			out = [h.top, -(h["in"] as Vector2), c[2], c[3], c[4]]
	return out


static func _grown(poly: Array, by: float) -> Array:
	var g := Geometry2D.offset_polygon(PackedVector2Array(poly), by, Geometry2D.JOIN_MITER)
	return Array(g[0]) if not g.is_empty() else poly


## What a quay along these points would be (turns: its corners; null = every point is one).
var _seen := []                             # D3: [middle, how far, world() there]: kept while one quay is drawn
func look(p: Array, turns = null) -> Dictionary:
	if p.size() < 2:
		return {}
	var mid := Vector2.ZERO
	for q in p:
		mid += q / float(p.size())
	var far := 0.0
	for q in p:
		far = maxf(far, mid.distance_to(q))
	far += maxf(float(Quay.cfg.deep_most), float(Quay.cfg.out_most) * 1.5) + 3.0
	if _seen.is_empty() or (_seen[0] as Vector2).distance_to(mid) + far > float(_seen[1]):
		_seen = [mid, far + 20.0, world(mid, far + 20.0)]
	return Quay.plan(p, deck(), _seen[2], turns)


## D3: the edge the clicks make so far, with `to` as the next place if there is one: {"pts", "turns"}.
func edge(to := Vector2.INF) -> Dictionary:
	return Quay.line(pts, bent) if is_inf(to.x) else Quay.line(pts + [to], bent + [curved])


## D3: the stretch in hand as a curve, or straight. The preview shows it at once.
func bend(yes: bool) -> void:
	curved = yes
	_hover_plan = {}
	f._draw_preview()
	if f.game_ui:
		f.game_ui.update()


## What the tool strip shows for it, in a word (it is laid out again when this changes).
func ui_key() -> String:
	return str(curved) if drawing() or f.wall_drawing() else ""   # (BW1: a breakwall is drawn the same way, with the same two buttons)


func hint() -> String:
	var T: Dictionary = Quay.cfg.words
	if not Quay.on():
		return str(T.off)
	return str(T.first) if pts.is_empty() else str(T.curved if curved else T.straight)


## W1: what is short of stone for it, in words, when that is all that is missing: it may be begun then ("" = nothing is short).
func short(P: Dictionary) -> String:
	if P.is_empty():
		return ""
	var b := Towns.book(f.owner_town(P.pts[0], true))
	return HarbourSite.short_words(Quay.cost(float(P.area)), b.stock, str(b.name) if str(b.name) != "" else "the town")


## Why this quay may not be built ("" = it may, or W1: it may be begun), with its price and the harbours checked too.
func check(P: Dictionary, final := false) -> String:
	if P.is_empty() or str(P.why) != "":
		return str(P.get("why", Quay.cfg.words.first))
	var c := Quay.cost(float(P.area))
	var b := Towns.book(f.owner_town(P.pts[0], true))
	var who := str(b.name) if str(b.name) != "" else "The town"
	if int(c.stone) > int(b.stock.get("stone", 0)) and not HarbourSite.on():
		return str(Quay.cfg.words.stone) % [who, int(c.stone), int(b.stock.get("stone", 0))]
	if int(c.coin) > int(b.purse):
		return str(Quay.cfg.words.coin) % [who, int(c.coin), int(b.purse)]
	if final and f.sea_shut_by(Quay.parts(P.poly, float(Quay.cfg.boats_keep))):
		return str(Quay.cfg.words.shut)
	return ""


func drawing() -> bool:
	return f.tool == "place" and f.place_kind == "quay"


## D3: the pointer's place; close to the end of a quay that stands it is that end, so that the new one goes on from it without a gap.
## G7: from too far up the land, or too far out, it is the nearest place where a quay's edge may stand.
var _here := [Vector2.INF, 0, Vector2.INF]          # the pointer, the moment, and the place found for it
func here() -> Vector2:
	for s in standing():
		for q: Vector2 in [s.pts[0], s.pts[-1]]:
			if q.distance_to(f._hover) < float(Quay.cfg.snap) and not pts.has(q):
				return q
	if _here[0] != f._hover or int(_here[1]) != Engine.get_process_frames():
		_here = [f._hover, Engine.get_process_frames(), Quay.to_shore(f._hover, func(p: Vector2) -> float: return PlotField.height(p.x, p.y))]
	return _here[2]


func click() -> void:
	if not Quay.on():
		f.note = str(Quay.cfg.words.off)
	elif pts.is_empty():
		var why := not_here(here())
		if why != "":
			_say(why)
		else:
			var q := here()
			drop()
			pts = [q]
			f.note = str(Quay.cfg.words.next)
	elif (pts[-1] as Vector2).distance_to(here()) < float(Quay.cfg.least_run):
		_say(str(Quay.cfg.words.short) % [int(Quay.cfg.least_m), int(Quay.cfg.least_run)])
	else:
		pts.append(here())
		bent.append(curved)
		_look_again()
		f.note = words(plan)
	f._draw_preview()
	f._status()


## D3: why a quay may not begin at a spot ("" = it may). G7: it may begin anywhere on a quay that stands: what lies on that one is left off.
func not_here(p: Vector2) -> String:
	var T: Dictionary = Quay.cfg.words
	if not at(p).is_empty() or standing().any(func(s): return p == s.pts[0] or p == s.pts[-1]):
		return ""
	var busy := f.site_busy(p)           # W1
	if busy != "":
		return busy
	var h := PlotField.height(p.x, p.y)
	if h > float(Quay.cfg.edge_land):
		return str(T.inland) % float(Quay.cfg.edge_land)
	if h < -float(Quay.cfg.max_depth):
		return str(T.deep) % int(Quay.cfg.max_depth)
	if h < 0.0 and is_inf(Quay._to_land(p, func(q: Vector2) -> float: return PlotField.height_raw(q.x, q.y)).x):
		return str(T.out) % int(Quay.cfg.out_most)
	return ""


func words(P: Dictionary) -> String:
	if P.is_empty():
		return str(Quay.cfg.words.next)
	var why := check(P)
	var c := Quay.cost(float(P.area))
	if float(P.area) <= 0.0:
		return why
	var few := short(P) if why == "" else ""
	if few != "":                         # W1
		why = few
	elif why == "":                       # Q3: how many boats would find room
		why = f.moorings().room_words(hosts({"poly": P.poly, "pts": P.pts, "turns": P.turns, "at": P.pts[0]})) + " " + str(Quay.cfg.words.next)
	return str(Quay.cfg.words.preview) % [float(P.len), float(P.area), int(c.stone), int(c.coin), HarbourSite.time_words("quay", float(P.len)) + (why if why != "" else str(Quay.cfg.words.next))]


func _look_again() -> void:
	var E := edge()
	plan = look(E.pts, E.turns)


func _say(t: String) -> void:
	f.note = t
	if f.game_ui:
		f.game_ui.toast(t)


## Enter or a right-click: build it, if it may be built. False when none was begun.
func finish() -> bool:
	if not drawing() or pts.is_empty():
		return false
	if pts.size() < 2:
		drop()
		f._draw_preview()
		return true
	_seen = []
	_look_again()
	var why := build(plan)
	if why != "":
		_say(why)
		f._status()
	return true


## Q3: where goods come and go on a quay: a little in from the middle of its longest run, and the way out to sea there.
static func front(poly: Array, pts: Array, turns = null) -> Array:
	var best := -1.0
	var out := [Vector2.ZERO, Vector2(1, 0)]
	for L in Quay.runs(poly, pts, 0.0, turns):
		if float(L.len) > best:
			best = float(L.len)
			var m: Vector2 = Quay.spot(L, float(L.len) * 0.5)[0]
			var back := float(Quay.cfg.berths.front)
			while back > 0.5 and not Geometry2D.is_point_in_polygon(m - (L.out as Vector2) * (back + 0.8), PackedVector2Array(poly)):
				back -= 0.25
			out = [m - (L.out as Vector2) * back, L.out]
	return out


## Build it. Returns why not, or "".
func build(P: Dictionary) -> String:
	var why := check(P, true)
	if why != "":
		return why
	var tid: int = f.owner_town(P.pts[0], true)
	var c := Quay.cost(float(P.area))
	var fr := front(P.poly, P.pts, P.turns)
	var mid: Vector2 = fr[0]
	var far := 0.0
	for q in P.poly:
		far = maxf(far, mid.distance_to(q))
	var placed := {"kind": "quay", "at": mid, "y": 0.0, "y_deck": deck(), "dir": fr[1], "pts": (P.pts as Array).duplicate(), "turns": (P.turns as Array).duplicate(), "poly": (P.poly as Array).duplicate(), "far": far, "area": P.area, "town": tid, "level": 1}
	if P.has("bare"):                                           # KA4
		placed["bare"] = P.bare
	var pace := HarbourSite.pace("quay", Quay.length(P.pts))
	if pace > 0.0 or short(P) != "":                                          # W1: marked out now, and finished as the stone comes (HARB1: and as the masons get on)
		placed["site"] = HarbourSite.begin(c, pace)
		var store := f.works_spot(tid)
		if QuayLaying.on():
			HarbourSite.lay_from(placed.site, 0.0)
		placed.site["far_end"] = (P.pts[-1] as Vector2).distance_to(store) < (P.pts[0] as Vector2).distance_to(store)
		drop()
		_say(f.begin_site(placed))
		return ""
	var b := Towns.book(tid)
	Stock.take(b, "stone", int(c.stone), "building", true)
	b.purse = int(b.purse) - int(c.coin)
	Records.note(int(b.id), "stone", "building", int(c.stone))
	Records.note(int(b.id), "coin", "building", int(c.coin))
	placed["paid"] = c.duplicate()
	if QuayLaying.on() and bool(QuayLaying.cfg.at_once):   # K-quay: the rules have it finished, the stones are seen going in
		var shop := f.works_spot(tid)
		placed["laying"] = HarbourSite.last_part(float(P.area), 0.0, (P.pts[-1] as Vector2).distance_to(shop) < (P.pts[0] as Vector2).distance_to(shop))
	f.services.append(placed)
	LastActs.did("built: " + str(placed.kind), placed.at)
	f._save_services()
	f.quays_changed()
	drop()
	var said := str(Quay.cfg.words.built) % [float(P.area), int(c.stone), int(c.coin)]
	_say(said)
	f.refresh(false)
	if not joined(placed):
		_say(said + " " + str(Quay.cfg.words.no_way))
	return ""


## What stands on a quay or starts from it ("" = nothing), so it cannot be taken away yet.
func holds(s: Dictionary) -> String:
	for o in f.services:
		if o == s or Towns.is_well(str(o.kind)) or str(o.kind) == "quay":
			continue
		if str(o.kind) == "breakwall" and o.has("pts"):            # G5: one that would then begin out in the water (on the shore it stands by itself)
			if Quay.away(s.poly, o.at) < 0.8 and not PlotField.wall_ashore(o.at, PlotField.height_raw):
				return str(Households.cfg.services[o.kind].name)
			continue
		if str(o.kind) in ["dock", "pier", "slipway", "dockhouse"] and Quay.away(s.poly, o.at) < 0.8 or Geometry2D.is_point_in_polygon(o.at, PackedVector2Array(s.poly)):
			return str(Households.cfg.services[o.kind].name)
	return ""


func undo() -> bool:
	if not drawing() or pts.is_empty():
		return false
	pts.pop_back()
	bent.resize(maxi(0, pts.size() - 1))
	_look_again()
	_hover_plan = {}
	f._draw_preview()
	f._status()
	return true


func drop() -> void:
	pts = []
	bent = []
	plan = {}
	_hover_plan = {}
	_seen = []


func again() -> bool:
	if not drawing() or pts.is_empty():
		return false
	drop()
	f.note = str(Quay.cfg.words.gave) + str(Quay.cfg.words.first)
	f._draw_preview()
	f._status()
	return true


## The quay being drawn: its paving tinted white where it may be built and red where not, its edge as a line (D3: bent as it will be,
## with a dark rim, so that it shows on foam), and a yellow post at each place clicked, from the water up to the paving.
func preview(mb: MeshBuilder) -> void:
	var lift := deck() + 0.12
	var ok := Color(1, 1, 1, 0.9)
	var bad := Color(0.95, 0.2, 0.12, 0.9)
	if pts.is_empty():
		if f._hover_ok:
			var p := here()
			mb.box("preview", Vector3(p.x, maxf(PlotField.height(p.x, p.y), 0.0) + 0.14, p.y), Vector3(0.9, 0.06, 0.9), Basis(Vector3.UP, PI / 4), ok if not_here(p) == "" else bad)
		return
	var P := plan
	var to := here()
	var on := f._hover_ok and (pts[-1] as Vector2).distance_to(to) > float(Quay.cfg.least_run)
	var E := edge(to if on else Vector2.INF)
	var line: Array = E.pts
	if on:
		var moved := _hover.distance_to(to) > 0.4
		if _hover_plan.is_empty() or (moved and Time.get_ticks_msec() - _looked >= int(Quay.cfg.curve.look_every)):
			_hover = to
			_hover_plan = look(line, E.turns)
			_words = ""
			_looked = Time.get_ticks_msec()
		elif moved and not _later:                               # D3: the line follows the pointer at once, the paving and its price a moment after
			_later = true
			f.get_tree().create_timer(float(Quay.cfg.curve.look_every) / 1000.0).timeout.connect(func() -> void:
				_later = false
				if is_instance_valid(f) and drawing() and not pts.is_empty():
					f._draw_preview())
		P = _hover_plan
	var col := bad
	if not P.is_empty() and check(P) == "":
		col = ok if short(P) == "" else HarbourSite.colour()
	if not P.is_empty() and not (P.poly as Array).is_empty():
		var poly := PackedVector2Array(P.poly)
		var t := Geometry2D.triangulate_polygon(poly)
		var soft := Color(col.r, col.g, col.b, 0.42)
		for i in range(0, t.size(), 3):
			var q := [poly[t[i]], poly[t[i + 1]], poly[t[i + 2]]]
			if ((q[1] as Vector2) - q[0]).cross((q[2] as Vector2) - q[0]) < 0.0:
				q.reverse()
			mb.tri("preview", Vector3(q[0].x, lift, q[0].y), Vector3(q[1].x, lift, q[1].y), Vector3(q[2].x, lift, q[2].y), Vector3.UP, soft)
	var rim := Color(0.03, 0.09, 0.16, 0.6)
	for e in [[0.32, 0.04, rim], [0.17, 0.06, col]]:
		for i in line.size() - 1:
			var a: Vector2 = line[i]
			var b: Vector2 = line[i + 1]
			var n := (b - a).orthogonal().normalized() * float(e[0])
			var y := lift + float(e[1])
			mb.quad("preview", Vector3(a.x - n.x, y, a.y - n.y), Vector3(a.x + n.x, y, a.y + n.y), Vector3(b.x + n.x, y, b.y + n.y), Vector3(b.x - n.x, y, b.y - n.y), Vector3.UP, e[2])
	for q: Vector2 in pts:
		var foot := maxf(0.0, PlotField.height(q.x, q.y))
		mb.box("preview", Vector3(q.x, (foot + lift) * 0.5, q.y), Vector3(0.16, lift - foot, 0.16), Basis(Vector3.UP, PI / 4), rim)
		mb.box("preview", Vector3(q.x, lift + 0.09, q.y), Vector3(0.72, 0.05, 0.72), Basis(Vector3.UP, PI / 4), rim)
		mb.box("preview", Vector3(q.x, lift + 0.14, q.y), Vector3(0.5, 0.06, 0.5), Basis(Vector3.UP, PI / 4), Color(1.0, 0.85, 0.2, 0.98))
	if not P.is_empty():
		if _words == "" or not is_same(P, _words_of) or Time.get_ticks_msec() - _said > 1000:
			_words = words(P)
			_words_of = P
			_said = Time.get_ticks_msec()
		f.note = _words
	if f.game_ui and f.game_ui.strip_hint:
		f.game_ui.strip_hint.text = f.tool_hint()


## Its stonework, laid once and then copied until something about it or beside it changes.
## W1: bare = one still being built: no ways on to it, and nothing on it yet.
## K-quay (26 Dec 2026): stone by stone, while it is being laid: a second one is kept, in which each stone has its turn (QuayLaying). Returns that, or null.
var _laid := {}
var _laying := {}                           # a quay's spot -> [key, node, QuayLaying]
func draw(root: Node3D, s: Dictionary, bare := false, by_stones := false) -> QuayLaying:
	root.position = Vector3.ZERO
	var W := world(s.at, float(s.far) + 3.0, s, false)
	var ring := QuayStone.fine(QuayStone.outward(PackedVector2Array(s.poly)), 1.2)
	var near := []
	for i in ring.size():
		var t := (ring[(i + 1) % ring.size()] - ring[i]).normalized()
		var p := ring[i] + Vector2(t.y, -t.x) * 0.4
		near.append([snappedf(W.ground.call(p), 0.02), W.stop.call(p)])
	var plain := bare or by_stones                               # (K-quay: its ways on to a lane or a ramp come when the last stone lies)
	var open := gaps(s) if not plain else []
	var ds := doors(s) if not plain else []
	var flights := ways(s).filter(func(w): return str(w.kind) == "steps") if not plain else []
	var slopes := ways(s).filter(func(w): return str(w.kind) == "slope") if not plain else []   # R1
	var R: RefCounted = f.meets() if not plain and PlotField.hill else null   # KA3: where its edge is open
	var key := hash([s.poly, s.y_deck, near, open, flights, ds, StoneWall.style, slopes, R.edge_key(R.number(s.at)) if R != null else 0])
	var kept := _laying if by_stones else _laid
	if kept.has(s.at) and kept[s.at][0] != key:
		kept[s.at][1].free()
		kept.erase(s.at)
	if not kept.has(s.at):
		var node := Node3D.new()
		f._hold_laid().add_child(node)
		LaneStone.ready()
		kept[s.at] = [key, node, QuayLaying.new(s, W.ground) if by_stones else null]
		QuayStone.draw(node, s, W.ground, W.stop, open, flights, ds, StoneWall.tint(Origins.colour(Origins.of_island(f.isle_name(s.at)))),
			f._floor_mat(int(Quay.cfg.look.paving_level), true, str(LaneStone.cfg.paving), false, {"at": s.at}), kept[s.at][2], R)
		for r in slopes:
			RampStone.draw(node, r, W.ground, StoneWall.tint(Origins.colour(Origins.of_island(f.isle_name(s.at)))),
				f._floor_mat(int(Quay.cfg.look.paving_level), true, str(LaneStone.cfg.paving), false, {"at": s.at}))
		for e in ds:                                             # Q2: its way to the lane
			f._lay_ramp(node, {"at": e[0], "dir": Vector2.ZERO, "poly": PackedVector2Array(s.poly)}, e[2], float(s.y_deck) - 0.05)
	var lay: QuayLaying = kept[s.at][2]
	if lay != null and lay.left and float(HarbourSite.laid(s)[0]) > 0.02:   # (a saved game half way through it: all of it now)
		lay.more(INF)
	var copy := (kept[s.at][1] as Node3D).duplicate()
	root.add_child(copy)
	if lay != null:
		lay.home = copy                                        # (what is made later is put there too)
	if StoneRun.on("quay") and not bare:                        # Q2: what stands on it
		var T := things(s)
		var no := 0
		for t in T:
			for e in t.props:
				var put := PropKit.add(root, e[0], Vector3(e[2].x, float(s.y_deck) + float(e[4]), e[2].y), float(e[3]), str(e[1]))
				if by_stones and put:
					QuayLaying.at_turn(put, 0.95 + 0.04 * no / T.size())
			no += 1
	return lay


## K-quay: the last stone of it lies: the copy in which each stone has its turn is no longer wanted.
func laid(s: Dictionary) -> void:
	if _laying.has(s.at):
		_laying[s.at][1].free()
		_laying.erase(s.at)


func forget() -> void:
	for k in _laid:
		_laid[k][1].free()
	_laid = {}
	for k in _laying:
		_laying[k][1].free()
	_laying = {}


## ---- Q3: boats at it

## Its runs from corner to corner, as the harbour master reads a pier (HarbourMaster hosts): boats on the sea side only.
var _hosts := {}                            # (D3: asked for many times over, so kept: a quay's spot -> [its outline, what follows])
func hosts(s: Dictionary) -> Array:
	if s.has("kind") and _hosts.has(s.at) and is_same(_hosts[s.at][0], s.poly):
		return _hosts[s.at][1]
	var out := []
	var R := Quay.runs(s.poly, s.pts, float(Quay.cfg.berths.least), s.get("turns"))
	for i in R.size():
		out.append({"id": "quay@%s:%d" % [str(s.at), i], "town": int(s.get("town", 0)), "line": R[i], "sides": [R[i].side]})
	if s.has("kind"):
		_hosts[s.at] = [s.poly, out]
	return out


## The bollards of a quay near a spot, the nearest first within `far`: a place to tie to, or INF.
func bollard_near(p: Vector2, far: float) -> Vector2:
	var s := at(p, 0.6)
	var best := Vector2.INF
	if s.is_empty():
		return best
	for t in things(s):
		var d := (t.at as Vector2).distance_to(p)
		if str(t.props[0][0]).begins_with("bollard") and d < far:
			far = d
			best = t.at
	return best


## ---- Q2: walking on it

var _ways := {}                             # quay's spot -> [what it was worked out for, its ways, the same in short (looked at first), {the last few answers}]

## The height the ground is stood on at a spot: a quay's deck on it or within a step of its edge, else the land's own.
func land_y(p: Vector2) -> float:
	var q := at(p)
	return float(q.y_deck) if not q.is_empty() else PlotField.height_raw(p.x, p.y)


## How a quay joins what it touches: [{"kind": "steps" / "level" / "stairs" / "pier" / "ramp" / "quay" ..., "pts", "ys" (a short lane to walk),
## and for steps "top", "in" (the way down), "y", "low", "n" (steps), "long"}]
func ways(s: Dictionary) -> Array:
	if f.old_town() and _ways.has(s.at):
		return _ways[s.at][1]
	var sig := [s.poly, f.plots.lines.size(), f.plots.lane_length(), hash(f.lane_ys), StoneRun.on("walk"), StoneRun.on("stone"), f.stairs().for_quay(s)]
	for o in f.services:
		if o != s and (o.at as Vector2).distance_to(s.at) < 90.0:
			sig.append([o.at, o.kind, o.has("site"), o.get("pad_y", 0.0), o.get("dir", 0), o.get("n", 0), o.get("lane_entries", [])])
	var quick := hash([sig, f._standing_no])
	if _ways.has(s.at) and int(_ways[s.at][2]) == quick:
		return _ways[s.at][1]
	sig.append(f.houses_near(s.at, float(s.far) + 30.0))
	var key := hash(sig)
	var kept: Dictionary = _ways[s.at][3] if _ways.has(s.at) else {}   # D3: the last few answers (as PlotField.ramp_joins)
	if not kept.has(key):
		if kept.size() > 3:
			kept.clear()
		kept[key] = []
		_ways[s.at] = [key, kept[key], quick, kept]              # (what follows may ask for the piazza's stairs, and they for this)
		kept[key] = _find_ways(s)
	for w in kept[key]:
		if w.has("own"):                                          # N5c: built, taken back and built again: the same way, but another mark in the list (with the old one Delete found nothing to take away)
			w.own = f.stairs().living(w.own)
	_ways[s.at] = [key, kept[key], quick, kept]
	return kept[key]


## D3: can people walk on to it from a lane or a piazza, or over another quay that is joined to one? (Out over the water in front of a row
## of houses nothing may touch it.) seen = the quays already asked.
func joined(s: Dictionary, seen := []) -> bool:
	if not StoneRun.on("walk"):
		return true
	var W := ways(s)
	if W.any(func(w): return str(w.kind) in ["level", "stairs", "steps", "way", "slope"]):
		return true
	for w in W:
		if str(w.kind) == "quay" and not seen.has(w.of.at) and joined(w.of, seen + [s.at]):
			return true
	return false


## A lane that runs close by but does not touch it: the short stone way there, as a boat ramp has one (RampJoin):
## {"at" (on the quay's edge), "r"}, or {}. D3: also where one touches it but gives no way on to it (a thin corner of the paving that
## just reaches a lane left the whole quay without one). Where the land stands too high right behind the paving, its steps begin on the
## paving itself (walk.way_in); and where none can set off square to the edge, it sets off at an angle towards the lane (walk.way_turn).
## Along the shore of a town, with its lanes above the water, hardly any quay had a way on to it before.
func lane_way(s: Dictionary) -> Dictionary:
	var C := RampJoin.cfg()
	var W: Dictionary = Quay.cfg.walk
	var hw := f.plots.half_w
	var within := float(C.within)
	var poly := PackedVector2Array(s.poly)
	var reach := float(s.far) + hw + within
	var lanes := PackedVector2Array()                           # the lanes' points near enough to matter
	var ends := []                                             # ... and where a way could end there: the lanes' edges, to both sides
	for li in f.plots.lines.size():
		var L: Dictionary = f.plots.lines[li]
		for i in (L.pts as PackedVector2Array).size():
			var q: Vector2 = L.pts[i]
			if q.distance_squared_to(s.at) > reach * reach:
				continue
			lanes.append(q)
			if li >= f.lane_ys.size() or f._on_pad(q) or (i > 0 and absf(f.lane_ys[li][i] - f.lane_ys[li][i - 1]) > 0.12):
				continue
			for n: Vector2 in [L.nrm[i], -L.nrm[i]]:
				ends.append({"kind": "lane", "at": q + n * hw, "in": -n, "y": float(f.lane_ys[li][i]), "of": q})
	if lanes.is_empty():
		return {}
	var ring := QuayStone.fine(QuayStone.outward(poly), 1.0)
	var near := []
	var touches := false
	for i in ring.size():
		var p := (ring[i] + ring[(i + 1) % ring.size()]) * 0.5
		var t := (ring[(i + 1) % ring.size()] - ring[i]).normalized()
		var d := INF
		var to := Vector2.ZERO
		for q in lanes:
			var far := q.distance_squared_to(p)
			if far < d:
				d = far
				to = q
		d = sqrt(d)
		if d < hw + float(Quay.cfg.lane_keep) + float(W.near):
			touches = true
		elif d < hw + within:
			near.append([d, p, Vector2(t.y, -t.x), to])
	if touches:
		var solid: Array = f.ground_blocks(s.at, float(s.far) + 2.0)
		var touch := _touch(s)
		for k in touch:
			if not touch[k].has("of") and not _on_from(s, touch[k], solid).is_empty():
				return {}
	near.sort_custom(func(a, b): return a[0] < b[0])
	var stand := f.ramp_stand(s.at, reach)
	for b in stand:                                            # (its inside: where the straight line to a lane goes through that, no way bends round it)
		b.append(Geometry2D.offset_polygon(b[2], -0.6))
	var U := []                                                # for each of those places: what a way from there could end at, and what stands near
	for e in near:
		U.append([])
	var best := {}
	for turn: float in W.way_turn:
		for in_: float in W.way_in:
			for k in near.size():
				var e: Array = near[k]
				if not best.is_empty() and float(e[0]) - hw > float(best.r.long):
					break
				var by := (e[2] as Vector2).angle_to((e[3] as Vector2) - (e[1] as Vector2))   # how far the lane is off the way straight out
				if turn > 0.0 and absf(by) < 0.2:
					continue
				by = clampf(by, -deg_to_rad(turn), deg_to_rad(turn))
				if (U[k] as Array).is_empty():
					var at_: Vector2 = e[1]
					var by_it := stand.filter(func(b): return (b[0] as Vector2).distance_to(at_) < float(b[1]) + within + 4.0)
					U[k] = [ends.filter(func(t): return (t.at as Vector2).distance_to(at_) < within + 1.0 and not by_it.any(func(b): return _through(b, at_, t.at))), by_it]
				if (U[k][0] as Array).is_empty() or _way_from(poly, e, by, in_, float(W.way_half[-1]), U[k]).is_empty():   # (no room for the narrowest: none for a wider one)
					continue
				for hw_: float in W.way_half:                            # as wide as there is room for
					var r := _way_from(poly, e, by, in_, hw_, U[k])
					if r.is_empty():
						continue
					if best.is_empty() or float(r.long) - hw_ < float(best.r.long) - float(best.r.half):
						best = {"at": e[1], "r": r}
					break
			if not best.is_empty():
				return best
	return best


## Does the straight line from a to b go through a house ([middle, half its size, outline, its inside])?
static func _through(b: Array, a: Vector2, to: Vector2) -> bool:
	if Geometry2D.get_closest_point_to_segment(b[0], a, to).distance_to(b[0]) > float(b[1]):
		return false
	return (b[3] as Array).any(func(c): return not Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a, to]), c).is_empty())


## A stone way from a place on its edge ([.., the place, straight out]) that sets off turned `by` from straight out, so wide to each
## side, or {}. Its steps begin `in_` metres further in than at a ramp. Both corners of its beginning lie on the paving; turned, it leaves
## a wider gap in the edge. U = [what it could end at, what stands near].
func _way_from(poly: PackedVector2Array, e: Array, by: float, in_: float, half: float, U: Array) -> Dictionary:
	var C := RampJoin.cfg()
	var to := (e[2] as Vector2).rotated(by)
	var start := float(C.start)
	var at_ := (e[1] as Vector2) - to * (in_ + maxf(0.0, (half * sin(absf(by)) + 0.05) / cos(by) - start))
	for sd: float in [half, -half]:
		if not Geometry2D.is_point_in_polygon(at_ - to * (start - 0.05) + to.orthogonal() * sd, poly):
			return {}
	var y := deck() - 0.05
	var q := (e[1] as Vector2) + to * 0.5                        # (quickly: could the steepest steps be over the land right behind the paving? They begin 0.4 m on)
	if PlotField.height_raw(q.x, q.y) > y + maxf(0.0, at_.distance_to(q) - 0.4) * float(C.rise_most) / float(C.tread_least) + float(C.slope) * 0.3 + float(C.bury) + 0.05:
		return {}
	var r := RampJoin.find(at_, -to, y, U[0],
		func(p: Vector2) -> float: return y - 0.05 if Geometry2D.is_point_in_polygon(p, poly) else PlotField.height_raw(p.x, p.y),   # (the land is cut away under the paving)
		func(p: Vector2) -> bool: return (U[1] as Array).any(func(b): return Geometry2D.is_point_in_polygon(p, b[2])), half, at_.distance_to(e[1]))
	if not r.is_empty():
		r["quay"] = true
		r["gap"] = half / cos(by)
		r["on"] = start + at_.distance_to(e[1])                    # so many metres of it lie on the paving
	return r


## The steps of its ways to a lane that stand on the paving, as shapes in the way of whoever walks about there.
func _on_paving(s: Dictionary) -> Array:
	var out := []
	for e in doors(s):
		if float(e[2].on) > float(e[2].steps_from) + 0.2:
			out.append(RampJoin.shape(e[2], RampJoin.half_of(e[2]) + 0.1, float(e[2].steps_from), float(e[2].on) + 0.4))
	return out


## Where that way leaves the quay: [[place, half width], ...]
func doors(s: Dictionary) -> Array:
	var out := []
	var J := f.ramp_joins()
	for at_ in J:
		if not J[at_].is_empty() and J[at_].has("quay") and Quay.away(s.poly, at_) < 0.1:
			out.append([at_, float(J[at_].gap) + 0.1, J[at_]])
	return out


## The piazzas and lanes that touch it: {name: {"of" (the piazza), "at": [[middle of the edge piece, way out, height there, the spot
## to walk from, the piece's number, KA4: does it touch only because a small gap was paved], ...]}}
func _touch(s: Dictionary) -> Dictionary:
	var W: Dictionary = Quay.cfg.walk
	var ring := QuayStone.fine(QuayStone.outward(PackedVector2Array(s.poly)), 0.5)
	var n := ring.size()
	var outs := PackedVector2Array()
	for i in n:
		var t := (ring[(i + 1) % n] - ring[i]).normalized()
		outs.append(Vector2(t.y, -t.x))
	var reach := f.plots.half_w + float(Quay.cfg.lane_keep) + float(W.near)
	var close := []                                            # the pieces of each lane that are near enough to touch it at all
	for L in f.plots.lines:
		var some := []
		for k in L.pts.size() - 1:
			if (L.pts[k] as Vector2).distance_to(s.at) < float(s.far) + reach + 3.0 + (L.pts[k] as Vector2).distance_to(L.pts[k + 1]):
				some.append(k)
		close.append(some)
	var touch := {}
	var met = f.outlines()                                     # KA3
	var me: int = met.number(s.at)
	var gap := func(p: Vector2) -> bool: return s.has("bare") and Quay.away(s.bare, p) > float(W.near)
	for i in n:
		var p := (ring[i] + ring[(i + 1) % n]) * 0.5
		var pz := false
		for o in f.services:
			if not Towns.has_piazza(str(o.kind)) or o.has("site"):
				continue
			var d: Vector2 = p - (o.at as Vector2)
			var m := (float(Levelling.cfg.margin) if o.has("pad_y") else 0.0) + float(Quay.cfg.lane_keep)
			if d.length() < Towns.rim(o.at, d.angle()) + m + float(W.near):
				pz = true
				touch.get_or_add("p%s" % str(o.at), {"of": o, "at": []}).at.append([p, outs[i], float(o.pad_y) if o.has("pad_y") else PlotField.height_raw(o.at.x, o.at.y), p + outs[i] * 1.2, i, gap.call(p)])
		if pz:
			continue
		for li in f.plots.lines.size():
			var L: PackedVector2Array = f.plots.lines[li].pts
			var on: PackedInt32Array = met.inside(li) if not (close[li] as Array).is_empty() and me >= 0 and li < met.lines.size() else PackedInt32Array()
			var best := []                                          # (D3: its nearest spot, not the first of it within reach: that lies higher or lower on a sloping lane)
			var bd := reach
			for k: int in close[li]:
				if p.distance_squared_to(L[k]) > 25.0 + reach * reach and p.distance_to(L[k]) > reach + L[k].distance_to(L[k + 1]):
					continue
				var q := Geometry2D.get_closest_point_to_segment(p, L[k], L[k + 1])
				if q.distance_to(p) > bd or outs[i].dot(q - p) < 0.0:
					continue
				bd = q.distance_to(p)
				var u := q.distance_to(L[k]) / maxf(0.01, L[k].distance_to(L[k + 1]))
				if k + 1 < on.size() and (on[k] == me) != (on[k + 1] == me):   # KA3: the piece that goes over the edge: as high as it comes to it, not the deck's height at its other end (a road that ends right on the edge got no steps)
					u = 0.0 if on[k + 1] == me else 1.0
				best = [p, outs[i], lerpf(f.lane_ys[li][k], f.lane_ys[li][k + 1], u) if PlotField.hill and li < f.lane_ys.size() else PlotField.height_raw(q.x, q.y), q, i, gap.call(p)]
			if not best.is_empty():
				touch.get_or_add("l%d" % li, {"at": []}).at.append(best)
	return touch


## The ways on to it from one of those: straight on where it is level, a piazza's own stairs, or a flight of steps.
## KA4: where only a small gap that was paved touches it no steps are laid, as long as the quay has another way on to it (gaps_too): else every
## gap that is filled would bring one more flight beside the ones that are there.
func _on_from(s: Dictionary, T: Dictionary, solid: Array, gaps_too := false) -> Array:
	var W: Dictionary = Quay.cfg.walk
	var y := float(s.y_deck)
	var out := []
	var level: Array = T.at.filter(func(c): return absf(float(c[2]) - y) <= float(W.level))
	if not level.is_empty():
		var last := Vector2.INF
		for c in level:
			if (c[0] as Vector2).distance_to(last) >= float(W.every) and _clear(c[0], c[1], 1.0, 0.5, solid):
				last = c[0]
				out.append({"kind": "level", "top": c[0], "in": -(c[1] as Vector2), "pts": [c[3], c[0], (c[0] as Vector2) - (c[1] as Vector2) * 0.9], "ys": [c[2], y, y]})
		return out
	var down := []
	if T.has("of"):                                             # its own stairs may come down on the quay
		down = f.pad_flights_all(T.of).filter(func(st): return Quay.away(s.poly, st[0]) < 0.6)
	for st in down:
		var way := ((st[0] as Vector2) - (st[2] as Vector2)).normalized()
		out.append({"kind": "stairs", "top": st[0], "in": way, "pts": [st[0], (st[0] as Vector2) + way * 0.8], "ys": [st[1], y], "head": st[2], "head_y": float(T.of.pad_y)})
	if down.is_empty():
		var w := _held_steps(s, T.at, solid, str(T.get("key", "")))
		if w.is_empty():
			w = _flight(s, T.at if gaps_too else T.at.filter(func(c): return not c[5]), solid)
		if not w.is_empty():
			out.append(w)
	return out


## R1: joined_too = with its stone way to a lane, and what the player made of that.
func _find_ways(s: Dictionary, joined_too := true) -> Array:
	var W: Dictionary = Quay.cfg.walk
	var y := float(s.y_deck)
	var ring := QuayStone.fine(QuayStone.outward(PackedVector2Array(s.poly)), 0.5)
	var n := ring.size()
	var outs := PackedVector2Array()
	for i in n:
		var t := (ring[(i + 1) % n] - ring[i]).normalized()
		outs.append(Vector2(t.y, -t.x))
	var out := []
	var solid: Array = f.ground_blocks(s.at, float(s.far) + 2.0)
	var touch := _touch(s)
	for k in touch:
		touch[k]["key"] = k
		for w in _on_from(s, touch[k], solid):
			w["touch"] = k                                         # (R1: which lane or piazza it comes from)
			out.append(w)
	if out.is_empty() and s.has("bare"):
		for k in touch:
			for w in _on_from(s, touch[k], solid, true):
				w["touch"] = k
				out.append(w)
	out = f.stairs().quay_ways(s, _one_place(s, out, touch, solid))   # N5: with those the player placed
	for o in standing():                                        # D3: another quay that it touches, beside it or in front of it: walked straight over
		if (o.at as Vector2) == (s.at as Vector2) or (o.at as Vector2).distance_to(s.at) > float(o.get("far", 60.0)) + float(s.far) + 1.0:
			continue
		var over := []
		for i in n:
			var p := (ring[i] + ring[(i + 1) % n]) * 0.5
			if Quay.away(o.poly, p + outs[i] * 0.6) == 0.0 and Quay.away(s.poly, p - outs[i] * 0.6) == 0.0 and _clear(p, outs[i], 0.9, 0.5, solid):
				over.append([p, outs[i]])
		var last := Vector2.INF
		for k in over.size():                                      # every few metres, and once at least, from the middle on
			var e: Array = over[(k + over.size() / 2) % over.size()]
			if (e[0] as Vector2).distance_to(last) >= float(W.every) or is_inf(last.x):
				last = e[0]
				out.append({"kind": "quay", "of": o, "top": e[0], "in": -(e[1] as Vector2), "pts": [(e[0] as Vector2) + (e[1] as Vector2) * 0.9, e[0], (e[0] as Vector2) - (e[1] as Vector2) * 0.9], "ys": [y, y, y]})
	for e in (doors(s) if joined_too else []):                  # (walked as a lane of its own: _hh_lanes)
		if e[2].has("slope"):                                    # R1: that comes in level, and a ramp goes down from there
			out.append(e[2].slope)
			continue
		out.append(way_on(e[0], e[2], y))
	for o in f.services:                                        # what starts from it
		if o.has("site") or not (str(o.kind) in ["dock", "pier", "slipway", "dockhouse", "breakwall"]) or Quay.away(s.poly, o.at) > 0.8:
			continue
		var d: Vector2 = (o.get("dir", Vector2(1, 0)) as Vector2).normalized()
		if str(o.kind) == "dockhouse":                           # Q3: its landward side stays clear
			var wide := float(PlotField.dockhouse_size(int(o.get("level", 1)))[0]) * 0.5
			var side := d.orthogonal()
			var row := []
			for k in [-0.8, -0.4, 0.4, 0.8, 0.0]:
				row.append((o.at as Vector2) - d * 0.9 + side * wide * float(k))
			out.append({"kind": "dockhouse", "top": o.at, "in": -d, "pts": row, "ys": [y, y, y, y, y]})
			continue
		if str(o.kind) == "breakwall":                           # G5
			var bd := ((o.pts[1] as Vector2) - (o.pts[0] as Vector2)).normalized()
			out.append({"kind": "breakwall", "top": o.at, "in": -bd, "pts": [(o.at as Vector2) - bd * 0.2, (o.at as Vector2) - bd * 0.7, (o.at as Vector2) - bd * 1.2], "ys": [y, y, y]})
			continue
		if str(o.kind) == "slipway":
			out.append({"kind": "ramp", "top": o.at, "in": -d, "pts": [(o.at as Vector2) + d * 0.3, (o.at as Vector2) - d * 0.5, (o.at as Vector2) - d * 1.2], "ys": [y, y, y]})
			continue
		var L := Piers.line_of(o, PlotField.dock_length() - Piers.head())
		var pts := []
		var ys := []
		var cuts := maxi(1, ceili(float(L.len) / 1.5))
		for k in cuts + 1:
			pts.append((L.at as Vector2) + (L.dir as Vector2) * float(L.len) * (1.0 - float(k) / cuts))
			ys.append(y)
		pts.append((L.at as Vector2) - (L.dir as Vector2) * 1.0)
		ys.append(y)
		out.append({"kind": "pier", "top": o.at, "in": -d, "pts": pts, "ys": ys})
	f.ramps().on_quay(s, out, touch, solid)                    # R1: the flights the player made into ramps
	return out


## KA3: one flight of steps in one place. Two that would stand in each other, or closer than `apart`: from lanes (or a piazza) at one height they become one, which finds its best place along
## both edges; at other heights, or where it has a long edge of its own, the second moves along its edge until it is clear, and is left out only if the quay keeps another way on to it. A piazza's own steps stand first.
func _one_place(s: Dictionary, out: Array, touch: Dictionary, solid: Array) -> Array:
	var steps := out.filter(func(w): return str(w.kind) == "steps")
	if steps.is_empty():
		return out
	var made := []                                              # (one the player made a ramp of stays where it is)
	for w in steps:
		if not Ramps.marked("quay", w.top).is_empty() and not made.any(func(v): return (v.top as Vector2).distance_to(w.top) < 1.0):
			made.append(w)
	steps = made + steps.filter(func(w): return not made.has(w))
	var apart := float(Quay.cfg.walk.apart)
	var stands := []                                            # the outlines of those that stay
	for o in f.services:
		if Towns.has_piazza(str(o.kind)) and o.has("pad_y") and not o.has("site") and (o.at as Vector2).distance_to(s.at) < float(s.far) + 40.0:
			for st in f.pad_flights_all(o):
				stands.append(_strip(st[2], ((st[0] as Vector2) - (st[2] as Vector2)).normalized(), (st[0] as Vector2).distance_to(st[2]), float(Levelling.cfg.step_width) * 0.5, apart))
	var left := []
	for w in steps:
		var now: Dictionary = w
		var T: Array = (touch[w.touch].at as Array).filter(func(c): return not c[5])
		if T.is_empty():
			T = touch[w.touch].at
		var mate := {}
		for v in left:
			if absf(float(v.y) - float(w.y)) <= 0.28 and absf(float(v.low) - float(w.low)) <= 0.28 and _meet(_flight_strip(v, apart), _flight_strip(w, 0.0)):
				mate = v
		if not mate.is_empty():                                   # (along a long edge there is a place for another one, well away from this: it keeps the way short)
			var beyond := {}
			for k in [w.touch, mate.touch]:
				if not beyond.is_empty():
					break
				var far := (touch[k].at as Array).filter(func(c): return not c[5] and (c[0] as Vector2).distance_to(mate.top) > float(Quay.cfg.walk.apart_far))
				if not far.is_empty():
					beyond = _flight(s, far, solid + stands)
				if not beyond.is_empty():
					beyond["touch"] = k
			if not beyond.is_empty() and not left.any(func(v): return _meet(_flight_strip(v, apart), _flight_strip(beyond, 0.0))):
				left.append(beyond)
				if beyond.touch == w.touch:
					continue
		if not mate.is_empty() and made.has(mate):
			mate["also"] = w.touch
			continue
		if made.has(w):
			left.append(w)
			continue
		if not mate.is_empty():                                   # one for both
			var one := _flight(s, (touch[mate.touch].at as Array) + T, solid + stands)
			if not one.is_empty():
				one["touch"] = mate.touch
				one["also"] = w.touch
				left[left.find(mate)] = one
			continue
		var others := stands + left.map(func(v): return _flight_strip(v, apart))
		if others.any(func(q): return _meet(q, _flight_strip(w, 0.0))):
			now = _flight(s, T, solid + others)
			if now.is_empty():
				if left.is_empty() and w == steps[-1] and not out.any(func(v): return str(v.kind) in ["level", "stairs"]):
					now = w                                             # (the only way on to it: better so than none)
				else:
					continue
			now["touch"] = w.touch
		left.append(now)
	return out.filter(func(w): return str(w.kind) != "steps") + left


static func _strip(top: Vector2, way: Vector2, long: float, half: float, more: float) -> PackedVector2Array:
	var side := way.orthogonal() * (half + more)
	return PackedVector2Array([top + side - way * more, top - side - way * more, top + way * (long + more) - side, top + way * (long + more) + side])


static func _flight_strip(w: Dictionary, more: float) -> PackedVector2Array:
	return _strip(w.top, w["in"], float(w.long), float(w.half), more)


static func _meet(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	return not Geometry2D.intersect_polygons(a, b).is_empty()


## The stone way r to a lane, as one of the ways on to a quay whose edge it leaves at `at_`.
static func way_on(at_: Vector2, r: Dictionary, y: float) -> Dictionary:
	var a0: Vector2 = r.line[0]
	return {"kind": "way", "top": at_, "in": Vector2.ZERO, "pts": [a0, a0.move_toward(at_, float(RampJoin.cfg().start))], "ys": [y, y]}


## The best place for steps along where a lane or piazza touches: the least height, then the middle of the stretch.
## D3: behind a quay on the open shore the paving's edge is ragged and the paving often only 3 m deep, and a lane drawn to it afterwards
## found no place for its steps three times in four. So where there is none, the edge is taken as if it were even (walk.ragged), and if
## that is not enough the steps are steeper (rise_most, tread_least, as at a boat ramp), and then narrower too (half_least).
func _flight(s: Dictionary, at_: Array, solid: Array) -> Dictionary:
	var W: Dictionary = Quay.cfg.walk
	var out := _flight_at(s, at_, solid, 0.0, [W.rise, W.tread, W.half, 0.7])
	if not out.is_empty():
		return out
	var even := []
	for c in at_:
		var way := Vector2.ZERO
		for o in at_:
			if (o[0] as Vector2).distance_to(c[0]) < float(W.half) + 0.4:
				way += o[1]
		if way.length() > 0.1:
			even.append([c[0], way.normalized(), c[2], c[3], c[4]])
	for how in [[W.rise, W.tread, W.half, 0.7], [W.rise_most, W.tread_least, W.half, 0.5], [W.rise_most, W.tread_least, W.half_least, 0.5]]:
		out = _flight_at(s, even, solid, float(W.ragged), how)
		if not out.is_empty():
			break
	return out


## off = how ragged the edge may be under the head of the flight; how = [one step's height, its depth, half the width, metres to step
## off at its foot]. only = the places its head may be, if not every one (KA4).
func _flight_at(s: Dictionary, at_: Array, solid: Array, off: float, how: Array, only := []) -> Dictionary:
	var W: Dictionary = Quay.cfg.walk
	var half := float(how[2])
	var room := float(how[3])
	var y := float(s.y_deck)
	var best := {}
	var bs := INF
	var mid := Vector2.ZERO
	for c in at_:
		mid += (c[0] as Vector2) / at_.size()
	for c in (at_ if only.is_empty() else only):
		var dy := float(c[2]) - y
		if dy > float(W.most) or dy < -float(W.below):
			continue
		var steps := maxi(1, ceili(absf(dy) / float(how[0])))
		var long := steps * float(how[1])
		var way: Vector2 = -(c[1] as Vector2)                      # down on to the quay
		var top: Vector2 = c[0]
		if dy < 0.0:
			way = -way                                             # or down off it, on to the lane
		var side := way.orthogonal() * half
		if dy > 0.0:                                             # the whole flight on the paving, with room to step off
			var ok := true
			for e: Array in [[side, 0.15], [-side, 0.15], [side, long + room], [-side, long + room], [Vector2.ZERO, long + room + 0.2]]:
				var p := top + (e[0] as Vector2) + way * float(e[1])
				ok = ok and (Geometry2D.is_point_in_polygon(p, PackedVector2Array(s.poly)) or (off > 0.0 and float(e[1]) < 0.5 and Quay.away(s.poly, p) < off))
			if not ok:
				continue
			for e: Vector2 in [side, -side]:                       # and its head against what it comes from
				ok = ok and at_.any(func(o): return (o[0] as Vector2).distance_to(top + e) < 0.6 + off)
			if not ok:
				continue
		if not _clear(top, -way, long + 0.8, half, solid):
			continue
		var cost := absf(dy) * 6.0 + top.distance_to(mid)
		if cost < bs:
			bs = cost
			var pts := [c[3], top]
			var ys := [c[2], maxf(float(c[2]), y)]
			var cuts := maxi(1, ceili(long / 0.7))
			for k in range(1, cuts + 1):
				pts.append(top + way * long * k / cuts)
				ys.append(maxf(float(c[2]), y) - absf(dy) * k / cuts)
			pts.append(top + way * (long + 0.5))
			ys.append(minf(float(c[2]), y))
			best = {"kind": "steps", "top": top, "in": way, "pts": pts, "ys": ys, "y": maxf(float(c[2]), y), "low": minf(float(c[2]), y), "n": steps, "long": long, "half": half, "off": off, "how": how}
	return best


## Is a strip from p against `out`, so long and so wide to each side, clear of what stands there?
func _clear(p: Vector2, out: Vector2, long: float, half: float, solid: Array) -> bool:
	var side := out.orthogonal() * half
	var strip := PackedVector2Array([p + side, p - side, p - side - out * long, p + side - out * long])
	return not solid.any(func(b): return not Geometry2D.intersect_polygons(strip, PackedVector2Array(b)).is_empty())


## V3 (25 Dec 2026): whoever asks for the heights of many spots one after the other, with nothing changing in between, holds the quays' ways meanwhile:
## to look whether they are still right took longer than all the rest. Hands back whether they were held already (then the holder lets go of them).
var _held := {}
var _held_all := []
var _holding := false
func hold(on := true) -> bool:
	var was := _holding
	_holding = on
	if not on or not was:
		_held = {}
		_held_all = []
	return was


## The height people walk at on a quay's steps at a spot; beside them y (the height of the lane or ground there). D3: on a flight its own
## height and not the higher of the two: by the end of a lane they walked on level over the top steps, and then dropped.
func steps_y(p: Vector2, y := -INF) -> float:
	for s in standing():
		if (s.at as Vector2).distance_to(p) > float(s.far) + 3.0:
			continue
		var on: Array = _held.get(s.at, [])                    # [its ways, its doors]
		if on.is_empty():
			on = [ways(s), doors(s)]
			if _holding:
				_held[s.at] = on
		for w in on[0]:
			if str(w.kind) == "slope":                              # R1: on the ramp its own height too, and not that of the level way before it, whose round end reaches over it
				if Ramps.on(w, p):
					return Ramps.y_at(w, p)
				y = maxf(y, Ramps.y_at(w, p))
			if str(w.kind) == "way" or str(w.kind) == "slope" and str(w.was.kind) == "way":
				for e in on[1]:
					var b := RampJoin.beside(e[2], p)
					if b[1] < RampJoin.half_of(e[2]):
						f.walk_steps = true
						return maxf(y, RampJoin.tread_y(e[2], b) + 0.05)
			if str(w.kind) != "steps":
				continue
			var d := (p - (w.top as Vector2)).dot(w["in"])
			if d > -0.4 and d < float(w.long) + 0.05 and absf((p - (w.top as Vector2)).dot((w["in"] as Vector2).orthogonal())) < float(w.half):
				if d <= 0.0:
					return maxf(y, float(w.y))
				f.walk_steps = true                                # G1: tread by tread, as QuayStone._steps draws them
				return lerpf(float(w.y), float(w.low), (minf(floorf(d / float(w.long) * int(w.n)), int(w.n) - 1) + 0.5) / int(w.n))
	return y


## The quay as open ground for households.gd (OpenGround.of).
func ground(s: Dictionary) -> Dictionary:
	var blocks := []
	for b in f.ground_blocks(s.at, float(s.far) + 2.0):
		if Array(b).any(func(q): return Quay.away(s.poly, q) < 1.0):
			blocks.append(b)
	for t in things(s):
		blocks.append(t.poly)
	blocks.append_array(_on_paving(s))
	for w in ways(s):
		if str(w.kind) == "slope":                               # R1: people go round a ramp, or over it from its head to its foot
			blocks.append(Ramps.shape(w))
	for r in f.ramps().on_ground():                            # R2: one whose foot comes down beside the paving or on it
		if Array(Ramps.shape(r)).any(func(q): return Quay.away(s.poly, q) < 0.3):
			blocks.append(Ramps.shape(r))
	var spots := PackedVector2Array()
	var doors_ := []                                            # KA9: whoever goes to a building here goes to its door
	var by_gate := PackedVector2Array()
	for o in f.services:
		if o.has("on_quay") and Geometry2D.is_point_in_polygon(o.at, PackedVector2Array(s.poly)):
			by_gate.append(OnQuay.door(o)[1] if OnQuay.has_door(o) else o.at)
		if OnQuay.has_door(o):
			if Geometry2D.is_point_in_polygon(o.at, PackedVector2Array(s.poly)):
				doors_.append(OnQuay.door(o))
			continue
		if o != s and not (str(o.kind) in ["dock", "pier", "breakwall", "slipway", "quay"]) and Geometry2D.is_point_in_polygon(o.at, PackedVector2Array(s.poly)):
			spots.append(o.at)
	return {"at": s.at, "y": float(s.y_deck), "outline": Quay.outline(s.poly), "blocks": blocks, "spots": spots, "doors": doors_, "by_gate": by_gate, "stairs": [], "level": float(Quay.cfg.walk.level), "far": false}


## Bollards along the water and heaps of gear along the back: [{"props": [[id, version, spot, turn, height], ...], "at", "poly"}].
## Always the same for the same quay, and never where they would shut a way in. R1: a ramp moves none of the bollards, and only the heaps in
## its way: they are laid as if its steps were still there, and then what stands in it is laid elsewhere.
var _things := {}                           # quay's spot -> {what it was worked out for (as in _ways): what stands on it}
func things(s: Dictionary) -> Array:
	var ws := ways(s)
	var key := int(_ways[s.at][0])
	var kept: Dictionary = _things.get_or_add(s.at, {})
	if kept.has(key):
		return kept[key]
	if kept.size() > 3:
		kept.clear()
	var rng := _rng(s)
	var slopes := ws.filter(func(w): return str(w.kind) == "slope")
	var steps := ws if slopes.is_empty() else ws.map(func(w): return w.get("was", w))
	var out := bollards(s, steps, rng)
	var C: Dictionary = Quay.cfg.things
	var poly := PackedVector2Array(s.poly)
	var base := []                                             # what stands there already
	for b in f.ground_blocks(s.at, float(s.far) + 2.0):
		if Array(b).any(func(q): return Quay.away(poly, q) < 1.0):
			base.append(b)
	for t in out:
		base.append(t.poly)
	base.append_array(_on_paving(s))
	var sea_edge := Quay.plainer(PackedVector2Array(s.pts), 0.1, false)
	var ring := QuayStone.fine(QuayStone.outward(poly), 1.3)
	var spots := []
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		var o := (b - a).normalized()
		o = Vector2(o.y, -o.x)
		var m := (a + b) * 0.5
		var sea := false
		for k in sea_edge.size() - 1:
			sea = sea or Geometry2D.get_closest_point_to_segment(m, sea_edge[k], sea_edge[k + 1]).distance_to(m) < 1.2
		if not sea:
			spots.append([m - o * float(C["in"]), o, rng.randf()])
	spots.sort_custom(func(p, q): return p[2] < q[2])
	var sets := []
	for k in mini(int(C.most), int(float(s.area) / float(C.area_each))):
		sets.append(C.sets[(k + absi(hash(s.at))) % (C.sets as Array).size()])
	var heaps := _heaps(s, steps, spots, sets, base, [])
	if not slopes.is_empty():
		var beside := []
		for w in slopes:
			base.append(Ramps.shape(w))
			beside.append_array(Geometry2D.offset_polygon(Ramps.shape(w), float(Ramps.cfg.beside), Geometry2D.JOIN_MITER))
		var way := _about(s, ws)
		var stay := []
		var moved := []
		for h in heaps:
			if _heap_at(s, way, h[0], h[1], base, beside).is_empty():
				moved.append(h[1])
			else:
				stay.append(h)
				base.append(h[2].poly)
		heaps = stay + _heaps(s, ws, spots, moved, base, beside)
	for h in heaps:
		out.append(h[2])
	kept[key] = out
	return out


func _rng(s: Dictionary) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([(s.at as Vector2).snapped(Vector2(0.01, 0.01)), "things"])
	return rng


## Is a spot clear of every way on and off?
static func _free(ws: Array, p: Vector2, far: float) -> bool:
	for w in ws:
		for q: Vector2 in w.pts:
			if q.distance_to(p) < far:
				return false
	return true


## The bollards of a quay with these ways on to it.
func bollards(s: Dictionary, ws: Array, rng: RandomNumberGenerator = null) -> Array:
	if rng == null:
		rng = _rng(s)
	var C: Dictionary = Quay.cfg.things
	var poly := PackedVector2Array(s.poly)
	var out := []
	for L in Quay.runs(s.poly, s.pts, 0.0, s.get("turns")):
		var cuts := maxi(1, roundi(float(L.len) / float(C.bollard_every)))
		for k in cuts:
			var by := Quay.spot(L, float(L.len) * (k + 0.5) / cuts)
			var t: Vector2 = by[1]
			var p: Vector2 = (by[0] as Vector2) - (by[2] as Vector2) * float(C.bollard_in)
			var roped := rng.randf() < float(C.roped)
			var turn := rng.randf_range(0.0, 360.0)
			if not Geometry2D.is_point_in_polygon(p, poly) or not _free(ws, p, float(C.off) - 0.9):
				continue
			var before: Vector2 = (by[0] as Vector2) + (by[2] as Vector2) * 1.5
			if PlotField.height(before.x, before.y) >= 0.0:           # G7: this part of the edge stands on dry land: nothing ties up there
				continue
			var ring := []
			for e in 6:
				ring.append(p + Vector2.from_angle(TAU * e / 6.0) * float(C.bollard_r))
			out.append({"at": p, "poly": ring, "props": [["bollard_stone", "Roped" if roped else "Plain", p, rad_to_deg(atan2(t.x, t.y)) if roped else turn, 0.0]]})
	return out


## Heaps of gear laid in turn, each at the first of the spots where it fits: [[its spot, which set, what stands there], ...]. base = what
## stands there, beside = the ramps with the paving beside them, which stays free.
func _heaps(s: Dictionary, ws: Array, spots: Array, sets: Array, base: Array, beside: Array) -> Array:
	var out := []
	if sets.is_empty():
		return out
	var way := _about(s, ws)
	var stands := base.duplicate()
	for sp in spots:
		var t := _heap_at(s, way, sp, sets[out.size()], stands, beside)
		if t.is_empty():
			continue
		out.append([sp, sets[out.size()], t])
		stands.append(t.poly)
		if out.size() == sets.size():
			break
	return out


## What _heap_at asks of a quay's ways: [the ways, their places, the quay's plain outline].
func _about(s: Dictionary, ws: Array) -> Array:
	return [ws, ws.map(func(w): return [w.pts[-1], "way"]), Quay.outline(s.poly)]


## One heap at one spot ([place, the way out to the land, ...]), or {} where it does not fit.
func _heap_at(s: Dictionary, way: Array, sp: Array, S: Dictionary, base: Array, beside: Array) -> Dictionary:
	var p: Vector2 = sp[0]
	var o: Vector2 = sp[1]
	var across := o.orthogonal()
	var hx := float(S.half[0])
	var hy := float(S.half[1])
	var poly := PackedVector2Array(s.poly)
	var box := [p - across * hx - o * hy, p + across * hx - o * hy, p + across * hx + o * hy, p - across * hx + o * hy]
	if not _free(way[0], p, float(Quay.cfg.things.off) + hx * 0.5) or box.any(func(q): return not Geometry2D.is_point_in_polygon(q, poly)):
		return {}
	var big := PackedVector2Array(_grown(box, 0.9))
	if base.any(func(b): return not Geometry2D.intersect_polygons(big, PackedVector2Array(b)).is_empty()):
		return {}
	if beside.any(func(b): return not Geometry2D.intersect_polygons(PackedVector2Array(box), b).is_empty()):
		return {}
	var places: Array = way[1]
	if f.plots.nearest_sample(p)[2] < f.plots.half_w + 2.0 or places.size() > 1 and OpenGround.shut_by({"y": s.y_deck, "outline": way[2], "blocks": base}, PackedVector2Array(box), places) != "":
		return {}
	var turn := rad_to_deg(atan2(-o.x, -o.y))
	var props := []
	for e in S.props:
		props.append([str(e[0]), str(e[1]), p + across * float(e[2]) + o * float(e[3]), turn + float(e[4]), float(e[5]) if (e as Array).size() > 5 else 0.0])
	return {"at": p, "poly": box, "props": props}
