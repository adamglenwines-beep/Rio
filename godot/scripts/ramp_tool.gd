class_name RampTool
extends RefCounted
## R1 (plots, checks and cliffs run): Logistics, "Steps into a ramp": which flights of public steps there are, what the player sees and clicks,
## and the ramps that stand, for plot_field.gd and quay_tool.gd. Where a ramp fits is scripts/ramps.gd, its stones scripts/ramp_stone.gd.
## A flight: {"of": "quay" / "pad" / "lane" / "way", "at": its head, "shapes": [[outline, lowest, highest], ...], "ramp": it is one now}
## R2 (25 Dec 2026): a piazza's flight down to open ground, a lane or a path becomes one too (scripts/ramp_ground.gd; on_ground() = those that stand).

const RampGround := preload("res://scripts/ramp_ground.gd")
const Works := preload("res://scripts/step_works.gd")

var f: PlotField
var on := false                             # the tool is picked (in the Logistics row)
var _offers := {}                           # flight -> [what it was worked out for, the ramp it would become or {"why"}]
var _lanes := {}                            # lane -> PackedByteArray: which of its pieces are a ramp
var _lanes_for := 0
var _shown := ""                            # what the preview last said


func _init(field: PlotField) -> void:
	f = field
	Ramps.ready()


static func words() -> Dictionary:
	Ramps.ready()
	return Ramps.cfg.words


## ---- on a quay

## The steps of a quay that the player made into ramps, put in their place in the list of its ways (QuayTool._find_ways): as {"kind": "slope",
## "pts", "ys", "was": the steps, and what Ramps.find gives}. Where one no longer fits the steps stay (tidy() says so).
func on_quay(s: Dictionary, out: Array, touch: Dictionary, solid: Array) -> void:
	if Ramps.made.is_empty():
		return
	for r in on_ground():                                      # R2: a piazza's stairs whose ramp comes down beside the paving
		for i in range(out.size() - 1, -1, -1):
			if str(out[i].kind) == "stairs" and (out[i].head as Vector2).distance_to(r.was.head) < 0.3:
				out.remove_at(i)
	for i in out.size():
		var w: Dictionary = out[i]
		if not str(w.kind) in ["steps", "stairs"] or Ramps.marked("quay", w.get("head", w.top)).is_empty():
			continue
		var r := of_quay(s, w, out, touch, solid)
		if r.has("o"):
			var steps := f.walk_steps
			Ramps.join(r, f.paved_y)
			f.walk_steps = steps
			out[i] = r


## The ramp for one flight on a quay, or {"why"}. out = all ways on to it, touch = what it touches, solid = what stands about.
func of_quay(s: Dictionary, w: Dictionary, out: Array, touch: Dictionary, solid: Array) -> Dictionary:
	if str(w.kind) == "steps" and float(w["in"].dot((w.pts[-1] as Vector2) - (w.top as Vector2))) > 0.0 and Quay.away(s.poly, w.pts[-1]) > 0.0:   # down off the paving on to a lane: there is no paving to lay it on
		return {"why": str(words().no_thing) % str(words().lane)}
	var tops := []
	var from := {}                                             # a head -> the spot before it, and the height there
	if str(w.kind) == "stairs":
		var top: Vector2 = w.head
		tops.append([top, w["in"], float(w.head_y) + 0.05])
		from[top] = [top - (w["in"] as Vector2) * 1.2, float(w.head_y)]
	var head: Vector2 = w.get("head", w.top)
	var at_: Array = touch.get(w.get("touch", ""), {}).get("at", [])   # the edge of the lane or piazza the flight itself comes from, and of no other
	if w.has("also"):                                          # KA3: one flight for two lanes: along both their edges
		at_ = at_ + (touch.get(w.also, {}).get("at", []) as Array)
	if at_.any(func(c): return (c[0] as Vector2).distance_to(head) < 1.0):
		var near := at_.filter(func(c): return (c[0] as Vector2).distance_to(head) <= float(Ramps.cfg.slide))
		near.sort_custom(func(a, b): return (a[0] as Vector2).distance_squared_to(head) < (b[0] as Vector2).distance_squared_to(head))
		var half := (float(Ramps.cfg.clear[-1]) + float(Ramps.cfg.kerb)) * 0.5
		for c in near:
			if tops.any(func(t): return (t[0] as Vector2).distance_to(c[0]) < float(Ramps.cfg.slide_step) * 0.95):
				continue
			var way := Vector2.ZERO                                # square to the edge as it runs there, its raggedness left out
			for o in at_:
				if (o[0] as Vector2).distance_to(c[0]) < half + 0.6:
					way += o[1]
			if way.length() < 0.1:
				continue
			way = -way.normalized()
			var side := way.orthogonal() * half
			if not [side, -side].all(func(e): return at_.any(func(o): return (o[0] as Vector2).distance_to((c[0] as Vector2) + e) < 0.6 + float(Quay.cfg.walk.ragged))):
				continue                                               # (all of its head against the lane or piazza it comes from)
			tops.append([c[0], way, float(c[2]) + 0.05])
			from[c[0]] = [c[3], float(c[2])]
	var W := world(s, w, out, solid)
	var r := {}
	for h in s.get("held", []):                                # KA4: one that stood before the quay's outline was mended goes on as it went
		if r.has("o") or not h.has("turn") or (h.top as Vector2).distance_to(head) > float(Ramps.cfg.slide) + 0.5:
			continue
		var c := QuayTool.held_at(h, at_)
		if str(w.kind) == "stairs" and (h.top as Vector2).distance_to(head) < 0.1:
			c = [h.top, Vector2.ZERO, float(w.head_y), from[head][0]]
		if not c.is_empty():
			r = Ramps.again([h.top, h["in"], float(c[2]) + 0.05], int(h.turn), float(h.clear), float(h.long), float(s.y_deck) - 0.03, W)
			from[h.top] = [c[3], float(c[2])]
	if not r.has("o"):
		r = Ramps.find(tops, float(s.y_deck) - 0.03, W)
	if not r.has("o"):
		return r
	r["reach"] = float(Ramps.cfg.reach["lane" if str(w.get("touch", "")).begins_with("l") else "pad"])
	return as_way(r, w, from[r.top])


## A ramp as one of the ways on to a quay. from = [the spot one comes from, the height there].
func as_way(r: Dictionary, was: Dictionary, from: Array) -> Dictionary:
	var way := Ramps.way(r)
	r.merge({"kind": "slope", "was": was, "pts": [from[0]] + way[0], "ys": [from[1]] + way[1]})
	return r


## What Ramps.find asks of a quay: its paving and everything on it that must stay clear. but = the flight itself.
func world(s: Dictionary, but: Dictionary, out: Array, solid: Array) -> Dictionary:
	var C := Ramps.cfg
	var things := []
	var places := [[s.at, "place where goods come ashore"]]
	for w in out:
		if is_same(w, but) or (w.has("top") and str(w.kind) == str(but.kind) and (w.top as Vector2).is_equal_approx(but.top)):
			continue
		if str(w.kind) == "slope":
			things.append([Ramps.shape(w), "slope"])
		else:
			for strip in Geometry2D.offset_polyline(PackedVector2Array(w.pts), 0.8 if str(w.kind) != "steps" else float(w.half), Geometry2D.JOIN_MITER, Geometry2D.END_BUTT):
				things.append([strip, {"ramp": "slip"}.get(str(w.kind), str(w.kind))])
		places.append([w.pts[-1], "steps" if str(w.kind) in ["steps", "stairs", "slope"] else str({"pier": "pier", "ramp": "boat ramp", "dockhouse": "dockhouse"}.get(str(w.kind), "way in"))])
	var ring := func(p: Vector2, r: float) -> PackedVector2Array:
		var q := PackedVector2Array()
		for k in 8:
			q.append(p + Vector2.from_angle(TAU * k / 8.0) * r)
		return q
	things.append([ring.call(s.at, float(C.front)), "front"])
	for h in f.plots.houses:
		if str(h.get("kind", "")) != "annex" and (h.m as Vector2).distance_to(s.at) < float(s.far) + 3.0 and Quay.away(s.poly, h.m) < 1.5 and absf(float(h.get("floor_y", 0.0)) - float(s.y_deck)) < 0.7:
			things.append([ring.call(h.m, float(C.door)), "door"])
			places.append([h.m, "door of a house"])
	things.append_array(f.stairs().works.solids())              # ST1: those being built
	var walls := []
	var blocks := []
	for b in solid:
		if Array(b).any(func(q): return Quay.away(s.poly, q) < 1.0):
			walls.append([PackedVector2Array(b), "building"])
			blocks.append(b)
	var posts := []
	var plain := out.map(func(w): return w.get("was", w))       # the bollards, where they stand with all steps as they were: a ramp takes none away
	if but.has("pts") and not plain.any(func(w): return w.has("top") and str(w.kind) == str(but.kind) and (w.top as Vector2).is_equal_approx(but.top)):
		plain.append(but)
	for t in f.quays().bollards(s, plain):
		posts.append([PackedVector2Array(t.poly), "bollard"])
		blocks.append(t.poly)
	for o in f.services:                                       # a piazzetta laid on the paving, or over its edge
		if not Towns.has_piazza(str(o.kind)) or o.has("site") or str(but.get("touch", "")) == "p%s" % str(o.at) or (o.at as Vector2).distance_to(s.at) > float(s.far) + 40.0:
			continue
		var rim := PackedVector2Array()
		for k in 24:
			rim.append((o.at as Vector2) + Vector2.from_angle(TAU * k / 24.0) * Towns.rim(o.at, TAU * k / 24.0))
		things.push_front([rim, "piazza"])
	var shut := func(r: Dictionary) -> String:
		return OpenGround.shut_by({"y": float(s.y_deck), "outline": Quay.outline(s.poly), "blocks": blocks}, Ramps.shape(r), places + [[Ramps.way(r)[0][-1], "foot of the ramp"]])
	return {"poly": PackedVector2Array(s.poly), "solid": things, "walls": walls, "posts": posts, "sea": PackedVector2Array(s.pts), "shut": shut}


## ---- the stone way with steps behind a quay or a boat ramp

## A quay's way to a lane near by as the player has it: qw = what QuayTool.lane_way found. Without its steps where it is long enough for that;
## else level from the lane to the back of the quay, and down on the paving from there.
func quay_way(s: Dictionary, qw: Dictionary) -> Dictionary:
	if Ramps.made.is_empty() or qw.is_empty() or Ramps.marked("way", qw.at).is_empty():
		return qw
	var r := of_way(s, qw)
	return qw if r.has("why") else r


func of_way(s: Dictionary, qw: Dictionary) -> Dictionary:
	var poly := PackedVector2Array(s.poly)
	var soft := Ramps.soften(qw.r, func(p: Vector2) -> float: return -INF if Geometry2D.is_point_in_polygon(p, poly) else PlotField.height_raw(p.x, p.y))
	if not soft.is_empty():
		soft["was"] = qw.r
		return {"at": qw.at, "r": soft}
	var solid: Array = f.ground_blocks(s.at, float(s.far) + 2.0)
	var out := f.quays()._find_ways(s, false)
	var tops := _heads(s, qw)
	var but := QuayTool.way_on(qw.at, qw.r, float(s.y_deck))
	var W := world(s, but, out, solid)
	var r := Ramps.find(tops, float(s.y_deck) - 0.03, W)
	if not r.has("o"):
		return r
	var H: Dictionary = r.head[0]
	var line := RampJoin.even(PackedVector2Array([(r.top as Vector2) + (r["in"] as Vector2) * 0.05, H.end.at]), 0.3)
	var ys := PackedFloat32Array()
	for i in line.size():
		ys.append(float(H.end.y))
	var half := float(r.clear) * 0.5 + float(Ramps.cfg.kerb)
	var was := but.duplicate()
	was["r"] = qw.r
	var way := as_way(r, was, [r.top, float(H.end.y)])
	return {"at": r.top, "r": {"kind": "lane", "line": line, "ys": ys, "steps": 0, "steps_from": 0.0, "steps_to": 0.0, "long": (r.top as Vector2).distance_to(H.end.at), "y0": ys[0], "y2": ys[0],
		"end": H.end, "half": half, "quay": true, "gap": half - 0.1, "on": 0.0, "slope": way, "was": qw.r, "was_at": qw.at}}


## The places along a quay's back edge, near its way to a lane, from where a level piece of stone way reaches the lane straight out:
## [[place, the way in, height, [{"end"}]], ...], the nearest to the old way first.
func _heads(s: Dictionary, qw: Dictionary) -> Array:
	var C := Ramps.cfg
	var out := []
	var poly := PackedVector2Array(s.poly)
	var ring := QuayStone.fine(QuayStone.outward(poly), 1.0)
	var hw := f.plots.half_w
	var half := float(C.clear[-1]) * 0.5 + float(C.kerb)
	var stand := f.ramp_stand(s.at, float(s.far) + hw + float(C.head))
	var n := ring.size()
	for i in n:
		var p := (ring[i] + ring[(i + 1) % n]) * 0.5
		if p.distance_to(qw.at) > float(C.slide) + 2.0:
			continue
		var t := (ring[(i + 2) % n] - ring[(i + n - 1) % n]).normalized()
		var o := Vector2(t.y, -t.x)
		if Geometry2D.is_point_in_polygon(p + o * 0.5, poly) or not f.quays().at(p + o * 0.8).is_empty():
			continue
		var best := {}
		var bd := float(C.head) + hw + 0.01
		for li in f.plots.lines.size():
			var L: PackedVector2Array = f.plots.lines[li].pts
			for k in L.size() - 1:
				if L[k].distance_squared_to(p) > 225.0:
					continue
				var x = Geometry2D.segment_intersects_segment(p, p + o * bd, L[k], L[k + 1])
				if x == null:
					continue
				var nrm := (L[k + 1] - L[k]).normalized().orthogonal()
				if absf(nrm.dot(o)) < float(C.head_least):
					continue
				var d := (x as Vector2).distance_to(p)
				bd = d
				var u := (x as Vector2).distance_to(L[k]) / maxf(0.01, L[k].distance_to(L[k + 1]))
				best = {"kind": "lane", "at": p + o * maxf(0.0, d - hw / absf(nrm.dot(o))), "in": o, "y": lerpf(f.lane_ys[li][k], f.lane_ys[li][k + 1], u), "of": x}
		if best.is_empty() or p.distance_to(best.at) < 0.4 or f._on_pad(best.of):
			continue
		var ok := true                                             # no house in the way, and no land that stands higher
		var m := 0.0
		var far := p.distance_to(best.at)
		while ok and m <= far:
			for b: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
				var g := p + o * m + t * half * b
				ok = ok and (m > far - 0.7 or PlotField.height_raw(g.x, g.y) <= float(best.y) + 0.1)
				var g2 := p + o * m + t * (half + 0.3) * b
				ok = ok and not stand.any(func(e): return Geometry2D.is_point_in_polygon(g2, e[2]))
			m += 0.5
		if ok:
			out.append([p, -o, float(best.y) + 0.05, [{"end": best}]])
	out.sort_custom(func(a, b): return (a[0] as Vector2).distance_squared_to(qw.at) < (b[0] as Vector2).distance_squared_to(qw.at))
	return out


## A boat ramp's way, without its steps where the player had them away and it is long enough.
func boat_way(at: Vector2, r: Dictionary) -> Dictionary:
	if Ramps.made.is_empty() or r.is_empty() or int(r.get("steps", 0)) == 0 or Ramps.marked("way", at).is_empty():
		return r
	var soft := _soft_boat(r)
	return soft if not soft.is_empty() else r


func _soft_boat(r: Dictionary) -> Dictionary:
	var soft := Ramps.soften(r, func(p: Vector2) -> float: return PlotField.height_raw(p.x, p.y))
	if not soft.is_empty():
		soft["was"] = r
	return soft


## ---- down from a piazza

## A piazza's flights of steps that are still steps. all = every one it has (PlotField.pad_flights_all).
func stairs_left(s: Dictionary, all: Array) -> Array:
	if Ramps.made.is_empty():
		return all
	var away := on_ground(s).map(func(r): return r.was.head)   # R2
	return all.filter(func(st): return (Ramps.marked("quay", st[2]).is_empty() or not _slope_from(st[2]).has("o")) and not away.any(func(h): return (h as Vector2).distance_to(st[2]) < 0.3))


## The ramp on a quay whose head was that flight's.
func _slope_from(head: Vector2) -> Dictionary:
	for q in f.quays().standing():
		if (q.at as Vector2).distance_to(head) < float(q.far) + 3.0:
			for w in f.quays().ways(q):
				if str(w.kind) == "slope" and w.was.has("head") and (w.was.head as Vector2).is_equal_approx(head):
					return w
	return {}


## ---- R2: down from a piazza to open ground, a lane or a path

var _ground := []                           # the ramps that stand there, as Ramps.find gives them, "mark" = what is kept of each, "pad" = its piazza's spot
var _ground_for := 0                        # what they were worked out for
var _finding := false
var _tidied := 0
var _homes := 0                             # the houses that stand, as a number
var _homes_for := -1
func on_ground(s := {}) -> Array:
	var out := _of_piazzas(s)
	return out + f.stairs().ramps() if s.is_empty() else out      # N5: with those the player made of his own stairs from a road, a terrace or a quay


func _of_piazzas(s: Dictionary) -> Array:
	if not Ramps.made.any(func(m): return str(m.of) == "pad" and not m.has("steps")):
		_ground = []
		_ground_for = 0
		return []
	if f.old_town():                                           # (N5c)
		return _ground if s.is_empty() else _ground.filter(func(r): return (r.pad as Vector2).is_equal_approx(s.at))
	if f.lanes_behind:                                         # (try 3)
		var some := _as_they_stood()
		return some if s.is_empty() else some.filter(func(r): return (r.pad as Vector2).is_equal_approx(s.at))
	if not _finding and _ground_key() != _ground_for:
		_finding = true
		var steps := f.walk_steps
		f._lane_heights()
		_ground_for = _ground_key()
		var out := []
		for m in Ramps.made:
			if str(m.of) != "pad" or m.has("steps"):
				continue
			var p := _pad_of(m)
			var st := _pinned(p, m) if not p.is_empty() else []
			if st.is_empty():
				continue
			var r := of_pad(p, st, m, out)
			if r.has("o"):
				r["mark"] = m
				out.append(r)
		_ground = out
		f.walk_steps = steps
		_finding = false
	return _ground if s.is_empty() else _ground.filter(func(r): return (r.pad as Vector2).is_equal_approx(s.at))


## Try 3 (26 Dec 2026): the ramps while a lane has been drawn or deleted and the town's lanes are not laid anew yet (PlotField.lanes_behind): just as they
## stood, whatever their piazza has become. They are looked at, and worked out anew where they have to be, once the lanes lie. (They were worked out
## in between, from the old lanes beside the new list of them: thousands of script errors, and a ramp that "no longer fitted".) After a load nothing
## is known yet: then from the numbers in their marks.
func _as_they_stood() -> Array:
	var out := []
	for m in Ramps.made:
		if str(m.of) != "pad" or m.has("steps"):
			continue
		var was := _ground.filter(func(r): return is_same(r.get("mark"), m))
		if not was.is_empty():
			out.append(was[0])
			continue
		var p := _pad_of(m)
		var st := _pinned(p, m) if not p.is_empty() else []
		if st.is_empty():
			continue
		var r := RampGround.stand([st[2], st[3], float(p.pad_y) + 0.05], {"edge": _edge(p), "lanes": [], "old": st[0]}, m)
		if r.has("o"):
			r["mark"] = m
			r["pad"] = p.at
			out.append(as_way(r, {"kind": "stairs", "head": st[2], "top": st[0], "in": st[3], "ys": [st[1]], "head_y": float(p.pad_y)}, [(st[2] as Vector2) - (st[3] as Vector2) * 1.2, float(p.pad_y)]))
	return out


func _ground_key() -> int:
	if f._standing_no != _homes_for:                           # (a redraw makes the list of houses anew, mostly the same ones: only another house counts)
		_homes_for = f._standing_no
		_homes = hash(f._standing.map(func(h): return [h.get("poly"), h.get("m"), h.get("kind")]))
	return hash([Ramps.version, f._lane_ys_key, _homes, f.services.size(), Levelling.pads])


## N5c: all the player made ramps of, as one number: what is worked out from ramps, or drawn beside them, goes by this. (It went by Ramps.version, which goes up with his stairs, too:
## then the ways of every boat ramp and quay were looked for again, and every building drawn again, for a flight of steps at the other end of the town.)
func made_key() -> int:
	return hash([Ramps.made, drawn_key()])


## What the drawing of anything beside them hangs on: a number that changes with the shape of any of them (0 = there is none).
func drawn_key() -> int:
	var list := on_ground()
	return 0 if list.is_empty() else hash(list.map(func(r): return [r.o, r.e, r.s0, r.s2, r.y, r.low, r.tilt, r.back, r.get("sill")]))


## The piazza a mark belongs to, or {}.
func _pad_of(m: Dictionary) -> Dictionary:
	var best := {}
	var bd := 6.0
	for s in f.services:
		if not s.has("pad_y") or s.has("site") or (s.at as Vector2).distance_to(m.at) > Towns.radius_at(s.at) * 1.6 + 12.0:
			continue
		var d := Quay.away(_edge(s), m.at)
		if d < bd:
			bd = d
			best = s
	return best


## The edge of a raised piazza's paving.
func _edge(s: Dictionary) -> PackedVector2Array:
	if s.has("edge"):                                          # N5: (the edge of a road, a terrace or a quay, in a piazza's place)
		return s.edge
	var P := f.pad_of(s.at, float(s.pad_y))
	if P.has("poly"):
		return P.poly
	var out := PackedVector2Array()
	for k in 48:
		out.append((s.at as Vector2) + Vector2.from_angle(TAU * k / 48.0) * float(P.r))
	return out


## Where the way of a flight crosses the piazza's edge, or INF.
func _edge_at(s: Dictionary, at: Vector2, way: Vector2) -> Vector2:
	var top := Vector2.INF
	var edge := _edge(s)
	for i in edge.size():
		var x = Geometry2D.segment_intersects_segment(at - way * 6.0, at + way * 6.0, edge[i - 1], edge[i])
		if x != null and (is_inf(top.x) or ((x as Vector2) - top).dot(way) > 0.0):
			top = x
	return top


## The flight that a mark keeps in its place, as PlotField.pad_flights_all gives them; [] where the piazza stands too low now.
func _pinned(s: Dictionary, m: Dictionary) -> Array:
	var way: Vector2 = m["in"]
	var top := _edge_at(s, m.at, way)
	if not is_inf(top.x) and top.distance_to(m.get("on", m.at)) < 0.1:   # (the edge where it was: the very same spot, which may lie a little off the edge)
		top = m.at
	if is_inf(top.x) or float(s.pad_y) - f.quays().land_y(top + way * 1.3) < float(Ramps.cfg.least):
		return []
	return f.flight_down(float(s.pad_y), top, way)


## The heads of flights kept in their place at this piazza: [[spot, the way out], ...]: those the player made ramps of (and had away again).
var _pins := {}
var _pins_for := 0
func pins(s: Dictionary) -> Array:
	if not Ramps.made.any(func(m): return str(m.of) == "pad"):
		return []
	var key := hash([Ramps.version, Levelling.pads, f.services.size()])
	if key != _pins_for:
		_pins_for = key
		_pins = {}
		for m in Ramps.made:
			if str(m.of) != "pad":
				continue
			var p := _pad_of(m)
			var st := _pinned(p, m) if not p.is_empty() else []
			if not st.is_empty():
				_pins.get_or_add(p.at, []).append([st[2], st[3]])
	return _pins.get(s.at, [])


## The ramp for a flight of a piazza down to open ground, or {"why"}. st = the flight as PlotField.pad_flights_all gives it, how = its mark, where
## it is a ramp already, others = the ramps on open ground that stand.
func of_pad(s: Dictionary, st: Array, how: Dictionary, others: Array) -> Dictionary:
	var y := float(s.pad_y)
	var t0 := Time.get_ticks_usec()
	var _fn := FreezeLog.now()
	var W := open_world(s, st, others)
	_fn = FreezeLog.fine("ramp: what stands there", _fn)
	var t1 := Time.get_ticks_usec()
	var T := [st[2], st[3], y + 0.05]
	var r := {}
	if how.has("long"):                                        # try 2: one that stands, or stood there before, as it was made
		r = RampGround.stand(T, W, how)
		if how.has("steps") and (not r.has("o") or r.met.is_empty()):   # (the steps again since then: the old ramp only where something still leads to its foot)
			r = {}
			how = {}
	if r.is_empty():
		var ys: Array = f.lane_ys                                  # (the lanes at their own height, not as they come up to a ramp's foot: raised and lowered again it is the same ramp)
		f.lane_ys = f.lane_ys_own if f.lane_ys_own.size() == ys.size() else ys
		r = RampGround.find(T, W, how)
		f.lane_ys = ys
		if r.has("o"):
			r["anew"] = true
	FreezeLog.fine("ramp: the ramp itself", _fn)
	if RampGround.tell:
		print("    the land looked at in %.1f ms, the ramp found in %.1f ms" % [(t1 - t0) / 1000.0, (Time.get_ticks_usec() - t1) / 1000.0])
	if not r.has("o"):
		return r
	if r.both:
		Ramps.join(r, f.paved_y)
	r["reach"] = float(Ramps.cfg.reach.pad)
	r["pad"] = s.at
	return as_way(r, {"kind": "stairs", "head": st[2], "top": st[0], "in": st[3], "ys": [st[1]], "head_y": y}, [(st[2] as Vector2) - (st[3] as Vector2) * 1.2, y])


## The height one walks at at a spot: the ground, a lane, a piazza's or a quay's paving. (No ramp and no steps.)
func land_at(p: Vector2) -> float:
	return maxf(f.paved_y(p, not _past_lane(p)), f.quays().land_y(p))


## Does a spot lie past the flat end of the lane it is nearest to? No paving lies there.
func _past_lane(p: Vector2) -> bool:
	var ns: Array = f.plots.nearest_sample(p)
	if int(ns[0]) < 0 or int(ns[0]) >= f.plots.lines.size() or bool(f.plots.lines[ns[0]].closed):   # (try 3: asked of the lanes as they are laid; those just drawn or deleted are not laid yet)
		return false
	var pts: PackedVector2Array = f.plots.lines[ns[0]].pts
	var k := int(ns[1])
	if pts.size() < 2 or (k != 0 and k != pts.size() - 1):
		return false
	return (p - pts[k]).dot(pts[k] - pts[1 if k == 0 else k - 1]) > 0.0


## What RampGround asks of the land round a piazza's flight: the ground and what stands on it.
func open_world(s: Dictionary, st: Array, others: Array) -> Dictionary:
	var C := Ramps.cfg
	var top: Vector2 = st[2]
	var far := float(C.open.most) + 7.0
	var ring := func(p: Vector2, r: float) -> PackedVector2Array:
		var q := PackedVector2Array()
		for k in 8:
			q.append(p + Vector2.from_angle(TAU * k / 8.0) * r)
		return q
	var near := func(q) -> bool: return Array(q).any(func(v): return (v as Vector2).distance_to(top) < far)
	var solid := []
	var decks := []
	for o in f.services:
		if (o.at as Vector2).is_equal_approx(s.at) or (o.at as Vector2).distance_to(top) > far + maxf(60.0, float(o.get("far", 0.0))):
			continue
		var kind := str(o.kind)
		var shapes: Array = PlotField.service_shapes(o, 0.0)
		if Towns.has_piazza(kind):
			shapes = [Towns.piazza(o.at, float(Levelling.cfg.margin) + 0.2)]
		elif kind in ["dock", "pier", "breakwall"]:
			shapes = SeaRocks.in_the_way(o, PlotField.dock_length() - Piers.head())[0]
		elif kind == "quay" and o.has("poly") and not o.has("site"):
			decks.append([PackedVector2Array(o.poly), float(o.y_deck)])
		for q in shapes:
			if (q as Array if q is Array else Array(q)).size() > 2 and near.call(q):
				solid.append([PackedVector2Array(q), "piazza" if Towns.has_piazza(kind) else str({"quay": "paving", "dock": "pier", "pier": "pier", "breakwall": "breakwall", "slipway": "slip"}.get(kind, "building"))])
	var J := f.ramp_joins()
	for at in J:
		if not J[at].is_empty() and (at as Vector2).distance_to(top) < far + 15.0:
			solid.append([RampJoin.shape(J[at], RampJoin.half_of(J[at])), "way"])
	for o in f.services:                                       # the other flights, of this piazza and of others
		if o.has("pad_y") and not o.has("site") and (o.at as Vector2).distance_to(top) < far + 40.0:
			for t in f.pad_flights_all(o):
				if (t[2] as Vector2).distance_to(top) > 0.3 and not others.any(func(r): return (r.was.head as Vector2).distance_to(t[2]) < 0.3):
					var side := (t[3] as Vector2).orthogonal() * float(Levelling.cfg.step_width) * 0.5
					solid.append([PackedVector2Array([t[2] + side, t[0] + side, t[0] - side, t[2] - side]), "steps"])
	for r in others:
		solid.append([Ramps.shape(r, 0.0, 0.8), "slope"])
	solid.append_array(f.stairs().works.solids())               # ST1: those being built
	for q in f.springs():
		if (q as Vector2).distance_to(top) < far:
			solid.append([ring.call(q, float(C.door)), "spring"])
	for q in SeaRocks.standing() if SeaRocks.on else []:
		if (q.p as Vector2).distance_to(top) < far:
			solid.append([ring.call(q.p, float(q.s) * 0.45), "rock"])
	for y in f.yards:
		if near.call(y.poly):
			solid.append([PackedVector2Array(y.poly), "yard"])
	var walls := []
	var doors := []
	var on_lane := {}                                          # a lane -> its points a house's door goes out to
	var seen := {}
	for h in f._standing + Play.fixed.values():                # (those that stand and the approved plots; one that is only proposed makes room)
		if not h.has("poly") or (h.poly[0] as Vector2).distance_to(top) > far + 20.0 or seen.has(h.poly):
			continue
		seen[h.poly] = true
		walls.append([PackedVector2Array(h.poly), "building"])
		if str(h.get("kind", "")) == "annex" or not h.has("m"):
			continue
		solid.append([ring.call(h.m, float(C.door)), "door"])
		var ns: Array = f.plots.nearest_sample(h.m)              # [the lane, the point of it, how far]
		if int(ns[0]) >= 0 and float(ns[2]) < f.plots.half_w + 4.0:
			var li := int(ns[0])
			var k := int(ns[1])
			doors.append([h.m, f.plots.lines[li].pts[k]])
			for d in [-2, -1, 0, 1, 2]:
				on_lane.get_or_add(li, {})[k + d] = true
	var lanes := []
	for li in f.plots.lines.size():
		var pts: PackedVector2Array = f.plots.lines[li].pts
		var a := -1
		var b := -1
		for i in pts.size():
			if pts[i].distance_squared_to(top) < far * far:
				a = i if a < 0 else a
				b = i
		if a < 0:
			continue
		a = maxi(0, a - 6)                                       # (no more of it than is near: its own ends count only where they are)
		b = mini(pts.size() - 1, b + 6)
		var some := pts.slice(a, b + 1)
		var busy := []
		for i in some.size():
			busy.append("door" if on_lane.get(li, {}).has(a + i) else "")
		for lj in f.plots.lines.size():
			if lj != li:
				for p: Vector2 in f.plots.lines[lj].pts:
					if p.distance_squared_to(top) < far * far:
						for i in some.size():
							if p.distance_squared_to(some[i]) < 2.6:
								busy[i] = "lane"
		lanes.append({"li": li, "pts": some, "half": f.plots.half_w, "busy": busy})
	Households.ready()
	OpenGround.ready()
	return {"edge": _edge(s), "land": land_at, "raw": func(p: Vector2) -> float: return PlotField.height_raw(p.x, p.y),
		"solid": solid, "walls": walls, "doors": doors, "lanes": lanes, "old": st[0], "join": float(Households.cfg.effort.join), "quays": decks, "quay_reach": float(OpenGround.cfg.reach)}


## The points of a lane that lie under a ramp on open ground: nobody walks there any more. (Across the corner of its foot, a hand high, they do.) One byte for each point, or an empty list.
func under_ramps(li: int) -> PackedByteArray:
	var out := PackedByteArray()
	for r in on_ground():
		var S := Ramps.shape(r)
		var mid: Vector2 = Ramps._line(r, (float(r.s0) + float(r.s2)) * 0.5)
		var pts: PackedVector2Array = f.plots.lines[li].pts
		for i in pts.size():
			if pts[i].distance_squared_to(mid) < 400.0 and Geometry2D.is_point_in_polygon(pts[i], S) and Ramps.y_at(r, pts[i]) - float(f.lane_ys[li][i]) > float(Ramps.cfg.open.cut):
				if out.is_empty():
					out.resize(pts.size())
				out[i] = 1
	return out


## Does a lane come to a piazza only because it was led to a ramp's foot there? Then it makes no way in: it is not drawn on to the piazza's edge under
## the ramp, and moves neither the edge nor the steps, also after the ramp is steps again. e = one of PiazzaShape.entries, lanes as entries() was
## given them. (Try 2, 25 Dec: a lane that led from the foot along the piazza, less than 6 m from it, brought a second flight of steps.)
func for_a_ramp(e: Dictionary, lanes: Array) -> bool:
	var li := int(e.get("lane", e.get("by", -1)))
	if li < 0:
		return false
	var pts: PackedVector2Array = lanes[li]
	for m in Ramps.made:
		if str(m.of) != "pad" or not m.has("foot"):
			continue
		if e.has("lane"):                                        # its end heads for the piazza
			if _led_here(m, pts[0 if int(e.end) == 0 else pts.size() - 1]):
				return true
		elif (_led_here(m, pts[0]) or _led_here(m, pts[pts.size() - 1])) and Geometry2D.get_closest_point_to_segment(e.p, m.at, m.foot).distance_to(e.p) < float(Ramps.cfg.open.beside_lane):
			return true
	return false


## Has a lane's end been led to that ramp (or to the steps it has become again) since it was made? The lanes that were there before are the piazza's.
func _led_here(m: Dictionary, q: Vector2) -> bool:
	return _by_ramp(m, q, 0.0) and not (m.get("ends", []) as Array).any(func(p): return (p as Vector2).distance_to(q) < 0.5)


## Does a lane, as it is laid, end at the foot of a ramp that stands? Then where that foot is, and how far round it people take the ramp and do not step
## over the piazza's wall (try 3); {} = no.
func led_by(li: int) -> Dictionary:
	var pts: PackedVector2Array = f.plots.lines[li].pts
	for r in on_ground():
		if not bool(f.plots.lines[li].closed) and pts.size() > 1 and (r.met.get("lanes", []) as Array).size() > 0:
			var foot: Vector2 = r.mark.toe
			if minf(pts[0].distance_to(foot), pts[pts.size() - 1].distance_to(foot)) < float(Ramps.cfg.open.led):
				return {"at": foot, "far": foot.distance_to(r.mark.at) + float(Ramps.cfg.open.led_near)}
	return {}


func _by_ramp(m: Dictionary, q: Vector2, more: float) -> bool:
	var far := float(Ramps.cfg.open.lane_end) + more
	return Geometry2D.get_closest_point_to_segment(q, m.at, m.foot).distance_to(q) < far or m.has("down") and (m.down as Vector2).distance_to(q) < far


## The lanes that end at a ramp's foot take its height there, over their last metres (called by PlotField._lane_heights): [[the middle of its foot,
## the way out, the height of a lane there], ...].
func lane_feet() -> Array:
	var out := []
	for m in Ramps.made:
		if str(m.of) == "pad" and m.has("low"):                  # (steps again: a lane that was led there stays as it lies)
			out.append([m.toe, m.along, float(m.low) - float(Ramps.cfg.open.over)])
	return out + f.stairs().joins.feet()                          # TERR1: and at the foot and the head of his stairs


## No other steps come down on to a ramp that stands: what a piazza's flight must keep off, [[from, to], ...].
func ramp_lines() -> Array:
	return Ramps.made.filter(func(m): return str(m.of) == "pad" and m.has("toe") and not m.has("steps")).map(func(m): return [m.at, m.toe])


## Is there a ramp on open ground where something is to be built? "" or what the player is told.
func in_way(shape: Array) -> String:
	if not Ramps.made.is_empty():
		for r in on_ground():
			if RampGround._touch(PackedVector2Array(shape), Ramps.shape(r), 0.0):
				return str(words().stands)
	return ""


## Where a lane that is being drawn is led to when the pointer is near the foot of a ramp: {"point", "name", "words"} or {}.
func lead(p: Vector2) -> Dictionary:
	for r in on_ground():
		var foot := Ramps._line(r, float(r.s2) - float(Ramps.cfg.open.lane_in)) - (r.f as Vector2) * float(r.wide) * 0.5
		if foot.distance_to(p) < float(Ramps.cfg.open.snap):
			return {"point": foot, "name": "ramp", "words": str(words().led)}
	return {}


## The piazza whose flight has its head there, and the flight: [piazza, flight], or [].
func _of_head(head: Vector2) -> Array:
	for s in f.services:
		if s.has("pad_y") and not s.has("site") and (s.at as Vector2).distance_to(head) < Towns.radius_at(s.at) * 1.6 + 12.0:
			for st in f.pad_flights_all(s):
				if (st[2] as Vector2).distance_to(head) < 0.3:
					return [s, st]
	return []


func _offer_pad(head: Vector2) -> Dictionary:
	var S := _of_head(head)
	if S.is_empty():
		return {"why": str(words().no)}
	var was: Array = Ramps.made.filter(func(m): return str(m.of) == "pad" and m.has("steps") and (m.at as Vector2).distance_to(head) < 0.1)
	return of_pad(S[0], S[1], {} if was.is_empty() else was[0], on_ground())


## A mark for the ramp r of a piazza's flight, as it is kept: all it takes to make the very same one again (RampGround.stand).
func _keep(m: Dictionary, r: Dictionary) -> void:
	m["at"] = r.was.head
	m["in"] = r.was["in"]
	var s := _pad_of(m)
	if not s.is_empty():
		m["on"] = _edge_at(s, m.at, m["in"])
	m["foot"] = r.tip
	m["along"] = r.e
	m["toe"] = Ramps._line(r, r.s2) - (r.f as Vector2) * float(r.wide) * 0.5
	RampGround.keep(m, r)


## Try 3: the lane that met those steps when the ramp was made: [[where it crosses the piazza's ground, its way out], its number among such lanes],
## the first empty where there was none. A lane that comes in moves the nearest corner of the piazza's edge to itself. Were it forgotten with the lane, the wall beside the ramp would
## move when the player deletes that lane, and the ramp no longer fitted there.
func _came_in(s: Dictionary, head: Vector2) -> Array:
	var ents := f.piazza_ents(s)
	var best := -1
	for i in ents.size():
		var d := (ents[i].p as Vector2).distance_to(head)
		if d < float(Ramps.cfg.open.pin) and (best < 0 or d < (ents[best].p as Vector2).distance_to(head)):
			best = i
	return [[], 0] if best < 0 else [[ents[best].p, ents[best].out], best]


## ... and it still counts for the piazza's shape while the ramp stands. ents = PiazzaShape.entries for that piazza; the list with those put back.
func with_came_in(s: Dictionary, ents: Array) -> Array:
	for m in Ramps.made:
		if str(m.of) != "pad" or m.has("steps") or (m.get("came_in", []) as Array).is_empty() or (m.pad as Vector2).distance_to(s.at) > 0.1:
			continue
		var c: Array = m.came_in
		if not ents.any(func(e): return (e.p as Vector2).distance_to(c[0]) < float(Towns.cfg.natural_piazza.get("entry_merge", 2.5))):
			ents = ents.duplicate()
			ents.insert(mini(int(m.came_no), ents.size()), {"p": c[0], "out": c[1]})
	return ents


## The ends of the lanes that are near a ramp when it is made: those are the piazza's, as before; what comes later was led to the ramp.
func _ends_near(m: Dictionary) -> Array:
	var out := []
	for L: PackedVector2Array in f.piazza_lanes():
		for q: Vector2 in [L[0], L[L.size() - 1]]:
			if _by_ramp(m, q, 3.0):
				out.append(q)
	return out


## The ramp has gone again, and the steps are to stand where they stood: where the piazza would have them anyway nothing need be kept; else (a lane was
## led to its foot since) the mark keeps their place, and the ramp's, so that the lane still belongs to that. -> does that lane end off the steps now?
func _to_steps(m: Dictionary) -> bool:
	Ramps.drop(m)
	var s := _pad_of(m)
	var st := _pinned(s, m) if not s.is_empty() else []
	_pins_for = 0
	if st.is_empty():
		return false
	var lanes: Array = f.piazza_lanes()
	var led := lanes.any(func(L: PackedVector2Array): return _led_here(m, L[0]) or _led_here(m, L[L.size() - 1]))
	if not led and f.pad_flights_all(s).any(func(o): return (o[2] as Vector2).distance_to(m.at) < 0.01 and (o[3] as Vector2).dot(m["in"]) > 0.9999):
		return false
	var kept := m.duplicate()
	kept["steps"] = true
	kept["down"] = st[0]
	Ramps.add(kept)
	return led and not lanes.any(func(L: PackedVector2Array): return Array(L).any(func(p): return (p as Vector2).distance_to(st[0]) < float(Households.cfg.effort.join)))


## ---- in a lane

## Which pieces of a lane are a ramp: one byte for each, or an empty list.
func lane_ramp(li: int) -> PackedByteArray:
	if Ramps.made.is_empty():
		return PackedByteArray()
	var key := hash([Ramps.version, f._lane_ys_key, f.plots.lines.size()])
	if key != _lanes_for:
		_lanes_for = key
		_lanes = {}
		for m in Ramps.made:
			if str(m.of) == "lane":
				var L := _lane_of(m)
				if L.size() == 3 and L[2] == "":
					var n := (f.plots.lines[L[0]].pts as PackedVector2Array).size() - 1
					var got: PackedByteArray = _lanes.get(L[0], PackedByteArray())
					got.resize(n)
					for k in range(L[1][0], L[1][1]):
						got[k] = 1
					_lanes[L[0]] = got
	return _lanes.get(li, PackedByteArray())


func is_ramp(li: int, i: int) -> bool:
	var got := lane_ramp(li)
	return i < got.size() and got[i] == 1


## Where a lane's mark is now: [the lane, [first piece, the one after the last], why it cannot be a ramp any more ("" = it can)], or [] = gone.
func _lane_of(m: Dictionary) -> Array:
	for li in f.plots.lines.size():
		if li >= f.lane_ys.size() or bool(f.plots.lines[li].get("cart", false)):
			continue
		var pts: PackedVector2Array = f.plots.lines[li].pts
		var a := _nearest(pts, m.a)
		var b := _nearest(pts, m.b)
		if pts[a].distance_to(m.a) > 1.2 or pts[b].distance_to(m.b) > 1.2 or a == b:
			continue
		var ys: PackedFloat32Array = f.lane_ys[li]
		var from := mini(a, b)
		var to := maxi(a, b)
		for k in range(mini(a, b), maxi(a, b)):                    # (the lane may have been laid to another height since: the steps as they are now)
			if Ramps._slope(pts, ys, k) > f.STEP_GRADE:
				var st := Ramps.stretch(pts, ys, k, f.STEP_GRADE)
				from = mini(from, st[0])
				to = maxi(to, st[1])
		return [li, [from, to], too_steep(li, from, to)]
	return []


static func _nearest(pts: PackedVector2Array, p: Vector2) -> int:
	var best := 0
	for i in pts.size():
		if pts[i].distance_squared_to(p) < pts[best].distance_squared_to(p):
			best = i
	return best


func too_steep(li: int, from: int, to: int) -> String:
	var g := Ramps.steepest(f.plots.lines[li].pts, f.lane_ys[li], from, to)
	return "" if g <= float(Ramps.cfg.steep) + 0.0005 else str(words().no_steep) % [Ramps.one_in(g), Ramps.one_in(float(Ramps.cfg.steep))]


## ---- the ramps that stand

## After the town changed: a ramp whose place is gone, or where it no longer fits, is forgotten, and the game says so.
var _again := false                         # one has been worked out anew
var _orphan := false                        # ... and carts no longer get to its foot
func tidy() -> void:
	if Ramps.made.is_empty():
		return
	_again = false
	_orphan = false
	var lost := ""
	for m in Ramps.made:                                       # (try 3: the ends of lanes that have been deleted since count no more: a new lane that began near such a spot, at the ramp's foot, was drawn on under the ramp to the piazza)
		if not (m.get("ends", []) as Array).is_empty():
			m["ends"] = (m.ends as Array).filter(func(q): return f.plots.paths.any(func(p): return (p.pts[0] as Vector2).distance_to(q) < 0.3 or (p.pts[-1] as Vector2).distance_to(q) < 0.3))
	var some := false
	if Ramps.made.any(func(m): return str(m.of) == "pad"):     # R2: something has been built, moved or approved: they are looked at anew
		var now := hash([f.services.map(func(s): return [s.kind, s.at, s.has("site"), s.get("dir"), s.get("face"), s.get("turn"), s.get("level"), s.get("poly"), s.get("pts")]), Play.fixed.keys(), f.yards.size(), SeaRocks.cleared.size()])
		if now != _tidied:
			_tidied = now
			_ground_for = 0
	for m in Ramps.made.duplicate():
		var why := _state(m)
		if why == "ok":
			continue
		if m.has("steps") or str(m.of) != "pad" or why in ["gone", "low"]:
			Ramps.drop(m)
		else:
			_to_steps(m)
		some = true
		if why != "gone" and not m.has("steps"):
			lost = str(words()[{"no way": "lost_way", "low": "lost_low", "again": "lost_again"}[why]]) if why in ["no way", "low", "again"] else (str(words().lost) % why).strip_edges()
	if some:
		_offers = {}
	if _again:                                                 # (the lanes come up to its foot where that is now)
		f._lane_heights()
	if _orphan and lost == "":
		lost = str(words().moved)
	if lost != "":
		f.note = lost
		if f.game_ui:
			f.game_ui.toast(f.note)


## Is a mark still a ramp? "ok", "gone" (its quay or lane is no more), "no way" (its quay stands, but no steps lead down there), or why it does not fit.
func _state(m: Dictionary) -> String:
	match str(m.of):
		"pad":                                                    # R2
			var s := _pad_of(m)
			if s.is_empty():
				return "gone"
			if _pinned(s, m).is_empty():
				return "low"
			if m.has("steps"):
				return "ok"
			for r in on_ground():
				if is_same(r.mark, m):
					var cart: bool = r.met.get("cart", false)
					if r.has("anew"):                                      # (its piazza stands at another height or has another edge)
						_keep(m, r)
						Ramps.version += 1
						_again = true
						_orphan = _orphan or bool(m.get("cart", false)) and not cart
					m["cart"] = cart
					return "ok"
			for q in f.quays().standing():                           # a quay has been built where it came down: a ramp on that, if there is room
				for w in f.quays().ways(q):
					if str(w.kind) == "stairs" and (w.head as Vector2).distance_to(m.at) < 0.3 and _offer_quay(q, w).has("o"):
						for k in m.keys():
							if not k in ["of", "at"]:
								m.erase(k)
						m["of"] = "quay"
						Ramps.version += 1
						return "ok"
			var st := _pinned(s, m)
			var why := str(of_pad(s, st, m, on_ground()).get("why", words().no))
			return "again" if of_pad(s, st, {}, on_ground()).has("o") else why   # (try 3: it told him what was in the way there, and at his next click there was room, on the other side)
		"lane":
			var L := _lane_of(m)
			return "gone" if L.is_empty() else ("ok" if L[2] == "" else L[2])
		"way":
			var J := f.ramp_joins()
			for at in J:
				if J[at].has("was") and (J[at].get("was_at", at) as Vector2).distance_to(m.at) < 1.0:
					return "ok"
			var now := {}
			for at in J:
				if not J[at].is_empty() and int(J[at].get("steps", 0)) > 0 and (at as Vector2).distance_to(m.at) < 1.0:
					now = J[at]
			return "gone" if now.is_empty() else str(words().no)
		_:
			_follow(m)
			for q in f.quays().standing():
				if (q.at as Vector2).distance_to(m.at) > float(q.far) + 3.0:
					continue
				for w in f.quays().ways(q):
					var was: Dictionary = w.get("was", w)
					if str(was.kind) in ["steps", "stairs"] and (was.get("head", was.top) as Vector2).distance_to(m.at) < 1.0:
						if str(w.kind) == "slope":
							return "ok"
						return str(_offer_quay(q, w).get("why", words().no))
			return "gone" if f.quays().at(m.at, 1.5).is_empty() else "no way"


## A quay's steps may be laid a little further along when its piazza is raised or a quay is built beside it: the ramp goes with them.
func _follow(m: Dictionary) -> void:
	var far := float(Ramps.cfg.follow)
	var to := Vector2.INF
	for q in f.quays().standing():
		if (q.at as Vector2).distance_to(m.at) > float(q.far) + 3.0 + far:
			continue
		for w in f.quays().ways(q):
			var was: Dictionary = w.get("was", w)
			if not str(was.kind) in ["steps", "stairs"]:
				continue
			var at: Vector2 = was.get("head", was.top)
			if at.distance_to(m.at) < 1.0:
				return
			if str(w.kind) != "slope" and at.distance_to(m.at) < far:
				far = at.distance_to(m.at)
				to = at
	if to != Vector2.INF:
		m.at = to
		Ramps.version += 1


func _offer_quay(q: Dictionary, w: Dictionary) -> Dictionary:
	var Q := f.quays()
	return of_quay(q, w, Q.ways(q), Q._touch(q), f.ground_blocks(q.at, float(q.far) + 2.0))


## ---- the flight under the pointer

func flights() -> Array:
	var out := f.stairs().for_ramps()                          # N5: the player's own, but on a piazza
	var Q := f.quays()
	var J := f.ramp_joins()
	for q in Q.standing():
		for w in Q.ways(q):
			if w.has("own"):
				continue
			if str(w.kind) == "slope" and w.was.kind != "way":
				out.append({"of": "quay", "at": w.was.get("head", w.was.top), "q": q, "w": w, "ramp": w, "shapes": [[Ramps.shape(w), float(w.low), float(w.y)]]})
			elif str(w.kind) in ["steps", "stairs"]:
				out.append({"of": "quay", "at": w.get("head", w.top), "q": q, "w": w, "shapes": [_steps_shape(w)]})
	for r in _of_piazzas({}):                                  # R2: the ramps from a piazza to open ground
		out.append({"of": "pad", "at": r.was.head, "w": r.was, "ramp": r, "shapes": [[Ramps.shape(r), float(r.low), float(r.y)]]})
	for s in f.services:                                       # and a piazza's own steps down to it
		for st in (f.pad_stairs(s) if s.has("pad_y") and not s.has("site") else []):
			if Q.at(st[0], 0.6).is_empty():
				var w := {"kind": "stairs", "head": st[2], "top": st[0], "in": st[3], "ys": [st[1]], "head_y": float(s.pad_y)}
				out.append({"of": "pad", "at": st[2], "w": w, "shapes": [_steps_shape(w)]})
	for at in J:
		var r: Dictionary = J[at]
		if r.is_empty() or int(r.get("steps", 0)) == 0 and not r.has("was"):
			continue
		var F := {"of": "way", "at": r.get("was_at", at), "r": r, "shapes": [[RampJoin.shape(r, RampJoin.half_of(r)), minf(r.ys[0], r.ys[-1]), maxf(r.ys[0], r.ys[-1])]]}
		if r.has("quay"):
			for q in Q.standing():
				if Quay.away(q.poly, at) < 0.6:
					F["q"] = q
		if r.has("was"):
			F["ramp"] = r.slope if r.has("slope") else r
		if r.has("slope"):
			F.shapes.append([Ramps.shape(r.slope), float(r.slope.low), float(r.slope.y)])
		out.append(F)
	return out


static func _steps_shape(w: Dictionary) -> Array:
	if str(w.kind) == "stairs":                                # (the foot is given a little before the last step)
		var side := (w["in"] as Vector2).orthogonal() * float(Levelling.cfg.step_width) * 0.5
		return [PackedVector2Array([w.head + side, w.top + side, w.top - side, w.head - side]), float(w.ys[-1]), float(w.head_y)]
	var side2 := (w["in"] as Vector2).orthogonal() * float(w.half)
	var foot: Vector2 = (w.top as Vector2) + (w["in"] as Vector2) * float(w.long)
	return [PackedVector2Array([w.top + side2, foot + side2, foot - side2, w.top - side2]), float(w.low), float(w.y)]


## The flight at the pointer, or {}: the ray from the eye goes through one of its outlines at its foot, half way up or at its head.
func under() -> Dictionary:
	if f._ray.is_empty():
		return {}
	var from: Vector3 = f._ray[0]
	var to: Vector3 = f._ray[1]
	var on_y := func(y: float) -> Vector2:
		var p := from + to * ((from.y - y) / maxf(0.01, -to.y))
		return Vector2(p.x, p.z)
	var near := float(Ramps.cfg.near)
	for F in flights():
		for S in F.shapes:
			for u: float in [0.0, 0.5, 1.0]:
				var p: Vector2 = on_y.call(lerpf(S[1], S[2], u))
				if Geometry2D.is_point_in_polygon(p, S[0]) or Quay.away(S[0], p) < near:
					return F
	var p: Vector2 = f._hover                                  # a lane: where the ray comes down on it
	for i in 3:
		var ns0 := f.plots.nearest_sample(p)
		if ns0[0] < 0 or ns0[0] >= f.lane_ys.size():
			return {}
		p = on_y.call(f.lane_ys[ns0[0]][ns0[1]])
	var ns := f.plots.nearest_sample(p)
	if ns[0] < 0 or ns[0] >= f.lane_ys.size() or float(ns[2]) > f.plots.half_w + near or bool(f.plots.lines[ns[0]].get("cart", false)):
		return {}
	var pts: PackedVector2Array = f.plots.lines[ns[0]].pts
	var st := Ramps.stretch(pts, f.lane_ys[ns[0]], ns[1], f.STEP_GRADE)
	if st.is_empty():
		return {}
	var F := {"of": "lane", "at": pts[(st[0] + st[1]) / 2], "a": pts[st[0]], "b": pts[st[1]], "li": ns[0], "from": st[0], "to": st[1]}
	var got := lane_ramp(ns[0])
	if not got.is_empty() and got[clampi((int(st[0]) + int(st[1])) / 2, 0, got.size() - 1)] == 1:
		F["ramp"] = {"grade": Ramps.steepest(pts, f.lane_ys[ns[0]], st[0], st[1])}
	return F


## What a click would do to a flight: the ramp it becomes ({"grade", "long", ...}), or {"why"}.
func offer(F: Dictionary) -> Dictionary:
	if F.of == "lane":
		var why := too_steep(F.li, F.from, F.to)
		if why != "":
			return {"why": why}
		var pts: PackedVector2Array = f.plots.lines[F.li].pts
		var long := 0.0
		for k in range(F.from, F.to):
			long += pts[k].distance_to(pts[k + 1])
		return {"grade": Ramps.steepest(pts, f.lane_ys[F.li], F.from, F.to), "long": long}
	var id := "%s|%s" % [F.of, F.at]
	var key: int = hash([f._walk_marks(), Ramps.version, Works.version, f.stairs().works.but.get("no", 0)])
	if _offers.has(id) and int(_offers[id][0]) == key:
		return _offers[id][1]
	var r := {}
	if F.of == "own":
		r = f.stairs().ramp_offer(F.m)
	elif F.of == "pad":
		r = _offer_pad(F.at)
	elif F.of == "quay":
		r = _offer_quay(F.q, F.w)
		if r.has("why") and str(F.w.kind) == "stairs":            # R2: a piazza's stairs that only just reach the paving: beside it, where that still meets it
			var r2 := _offer_pad(F.at)
			if r2.has("o") and not r2.met.is_empty():
				r = r2
	elif F.has("q"):
		var got := of_way(F.q, {"at": F.at, "r": F.r})
		r = got if got.has("why") else (got.r.slope if got.r.has("slope") else got.r)
		if got.has("r"):
			r = r.duplicate()
			r["way"] = got.r
	else:
		r = _soft_boat(F.r)
		if r.is_empty():
			r = {"why": str(words().no)}
	_offers[id] = [key, r]
	return r


## ---- the tool

func pick(yes: bool) -> void:
	on = yes
	f.note = ""
	_shown = ""
	f._draw_preview()
	if f.game_ui:
		f.game_ui.update()


func ui_key() -> String:
	return str(on)


func hint() -> String:
	return str(words().hint) if on else str(words().pick)


## What the game says of a flight.
func say(F: Dictionary) -> String:
	if F.is_empty():
		return ""
	var w := Works.of_steps(F)
	if not w.is_empty():                                          # ST1
		return Works.words("is") % roundi(Works.share(w) * 100.0)
	if F.has("ramp"):
		return str(words()["is_alone" if _alone(F.ramp) else "is"]) % Ramps.one_in(float(F.ramp.grade))
	var r := offer(F)
	return str(r.why) if r.has("why") else str(words()["can_lane" if r.has("unmet") else ("can_alone" if _alone(r) else "can")]) % [float(r.long), Ramps.one_in(float(r.grade))]


## R2: does a ramp end on bare ground, where no cart gets to its foot yet?
static func _alone(r: Dictionary) -> bool:
	return r.has("ground") and not bool(r.met.get("cart", false))


func click() -> void:
	var _fn0 := FreezeLog.now()
	var F := under()
	FreezeLog.fine("click: which steps", _fn0)
	var t := ""
	var r := {}
	if F.is_empty():
		t = str(words().house) if f.house_under(f._click_pos) != null else str(words().none)
		if not f.stairs().under().is_empty():                    # ST1: stairs that are not finished yet
			t = Works.words("wait")
	elif not Works.of_steps(F).is_empty():
		f.stairs().works.stop(Works.of_steps(F))
		t = Works.words("stopped")
	elif F.of == "own" and F.has("ramp"):                       # N5
		f.stairs().turn(F.m, {})
		t = str(words().undone)
	elif F.has("ramp"):
		var marks := _marks_of(F)
		var off := false
		for m in marks:
			if str(m.of) == "pad":
				off = _to_steps(m) or off
			else:
				Ramps.drop(m)
		t = str(words()["undone_off" if off else "undone"]) if not marks.is_empty() else say(F)
	else:
		r = offer(F)
		var made := str(words()["made_lane" if r.has("unmet") else ("made_alone" if _alone(r) else "made")]) if not r.has("why") else ""
		if r.has("why"):
			t = str(r.why)
		elif Works.secs() > 0.0:                                    # ST1: stone by stone; the town hears of it when the last one lies
			f.stairs().works.begin_ramp(F, r, mark_for(F, r) if F.of != "own" else {}, made)
			LastActs.did("begun: a ramp, " + str(F.of), F.at)
			t = Works.words("ramp")
		elif F.of == "own":
			f.stairs().turn(F.m, r)
			t = made
		else:
			put(mark_for(F, r))
			t = made
	FreezeLog.fine("click: before the town", _fn0)
	if not F.is_empty() and t in [str(words().undone), str(words().undone_off), str(words().made), str(words().made_alone), str(words().made_lane)]:
		_offers = {}
		FreezeLog.cause("steps and ramps")
		if r.has("o"):                                           # N5c: it is seen at once, with its price; the town follows
			f.stairs().ramp_now(r)
			FreezeLog.fine("click: seen at once", _fn0)
		f.refresh_soon()
	if f.game_ui:
		f.game_ui.toast(t)
	_shown = "?"                                               # (the strip goes on saying what is under the pointer)
	var _fn := FreezeLog.now()
	f._draw_preview()
	FreezeLog.fine("click: under the pointer", _fn)
	f._status()


## The mark of a new ramp: what is kept of it. F = the steps, r = the ramp as offer() gives it. (Not for the player's own stairs: StairsTool.turn.)
func mark_for(F: Dictionary, r: Dictionary) -> Dictionary:
	var m := {"of": F.of, "at": F.at}
	if F.of == "lane":
		m["a"] = F.a
		m["b"] = F.b
	if r.has("ground"):                                        # R2
		m["of"] = "pad"
		_keep(m, r)
		m["cart"] = r.met.get("cart", false)
		m["ends"] = _ends_near(m)
		var s := _pad_of(m)
		if not s.is_empty():                                       # (try 3)
			m["pad"] = s.at
			var came := _came_in(s, m.at)
			m["came_in"] = came[0]
			m["came_no"] = came[1]
		for old in _before(m):
			m["ends"] = old.get("ends", [])                          # (its steps were kept in their place, and the lanes that were there at first)
	return m


## The ramp stands from now on.
func put(m: Dictionary) -> void:
	for old in (_before(m) if m.has("toe") else []):
		Ramps.made.erase(old)
	Ramps.add(m)


func _before(m: Dictionary) -> Array:
	return Ramps.made.filter(func(x): return str(x.of) == "pad" and (x.at as Vector2).distance_to(m.at) < 0.3)


## What the player marked for a flight that is a ramp now. A lane's steps may have grown or shrunk since: every mark whose pieces of the lane
## lie in them.
func _marks_of(F: Dictionary) -> Array:
	if F.of != "lane":
		var m := Ramps.marked(F.of, F.at, 2.5)
		return [] if m.is_empty() else [m]
	return Ramps.made.filter(func(m):
		if str(m.of) != "lane":
			return false
		var L := _lane_of(m)
		return not L.is_empty() and L[0] == F.li and int(L[1][0]) < int(F.to) and int(L[1][1]) > int(F.from))


## The flight under the pointer lit up, with the ramp it would become, or in the colour of "no".
func preview(mb: MeshBuilder) -> void:
	if not on or f.old_town():                                 # (N5c)
		return
	var F := under() if f._hover_ok else {}
	var t := say(F)
	if not F.is_empty():
		var C: Dictionary = Ramps.cfg.show
		var col := func(a: Array) -> Color: return Color(a[0], a[1], a[2], a[3])
		var ok: Color = col.call(C.ok)
		var no: Color = col.call(C.no)
		var gold: Color = col.call(C.steps)
		var begun := not Works.of_steps(F).is_empty()               # ST1: (its pegs and stones show the rest)
		var r: Dictionary = {} if begun else (F.ramp if F.has("ramp") else offer(F))
		var main := no if r.has("why") else ok
		if F.of == "lane":
			_lane_marks(mb, F, main, main if r.has("why") else gold)
		else:
			if r.has("o"):
				_ramp_marks(mb, r, main)
			elif not r.has("why") and not begun:
				_way_marks(mb, r, main)
			if r.has("way"):
				_way_marks(mb, r.way, main)
			var was: Dictionary = F.w if F.has("w") else {}
			if F.has("ramp"):
				was = F.ramp.get("was", {})
			if was.has("kind") and str(was.kind) in ["steps", "stairs"]:
				var S := _steps_shape(was)
				_line_marks(mb, [S[0][0], S[0][1], S[0][2], S[0][3], S[0][0]], [S[2], S[1], S[1], S[2], S[2]], main if r.has("why") else gold)
			elif F.of == "way":
				var w: Dictionary = F.r.get("was", F.r)
				var half := RampJoin.half_of(w)
				var line: PackedVector2Array = w.line
				for sd: float in [half, -half]:
					var edge := []
					for i in line.size():
						edge.append(line[i] + (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized().orthogonal() * sd)
					_line_marks(mb, edge, Array(w.ys), main if r.has("why") else gold)
	if t != _shown:
		_shown = t
		f.note = t
	if f.game_ui and f.game_ui.strip_hint:
		f.game_ui.strip_hint.text = f.tool_hint()


func _ramp_marks(mb: MeshBuilder, r: Dictionary, col: Color) -> void:
	var up := float(Ramps.cfg.show.lift)
	var soft := Color(col.r, col.g, col.b, float(Ramps.cfg.show.soft))
	var cuts := [float(r.s0)]
	var s := float(r.s1)
	while s < float(r.s2) - 0.3:
		if s > cuts[-1] + 0.01:
			cuts.append(s)
		s += 0.8
	cuts.append(float(r.s2))
	var outer := []
	var inner := []
	var ys := []
	var yi := []
	for u: float in cuts:
		var bk := Ramps.back_at(r, u)
		outer.append(Ramps._line(r, u))
		inner.append(Ramps._line(r, u) - (r.f as Vector2) * bk)
		ys.append(Ramps.surface(r, u, 0.0))
		yi.append(Ramps.surface(r, u, bk))
	var under := func(p: Vector2) -> float: return float(r.low) if not r.has("ground") else minf(PlotField.height_raw(p.x, p.y), float(r.y))   # (R2: down to the ground)
	for i in cuts.size() - 1:
		mb.quad("preview", f._v3(outer[i], ys[i] + up), f._v3(inner[i], yi[i] + up), f._v3(inner[i + 1], yi[i + 1] + up), f._v3(outer[i + 1], ys[i + 1] + up), Vector3.UP, soft)
		for e: Array in ([[outer, r.f, ys]] if not r.both and not r.has("ground") else [[outer, r.f, ys], [inner, -(r.f as Vector2), yi]]):   # its open side, down to the paving
			mb.quad("preview", f._v3(e[0][i], e[2][i] + up), f._v3(e[0][i + 1], e[2][i + 1] + up), f._v3(e[0][i + 1], under.call(e[0][i + 1]) + up), f._v3(e[0][i], under.call(e[0][i]) + up), Vector3(e[1].x, 0, e[1].y), soft)
	_line_marks(mb, outer, ys, col)
	_line_marks(mb, inner, yi, col)
	_line_marks(mb, [outer[-1], inner[-1]], [ys[-1], yi[-1]], col)
	_line_marks(mb, [outer[0], inner[0]], [ys[0], yi[0]], col)


func _way_marks(mb: MeshBuilder, r: Dictionary, col: Color) -> void:
	var line: PackedVector2Array = r.line
	var half := RampJoin.half_of(r)
	var up := float(Ramps.cfg.show.lift) + 0.05
	var a := []
	var b := []
	for i in line.size():
		var side := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized().orthogonal() * half
		a.append(line[i] + side)
		b.append(line[i] - side)
	for i in line.size() - 1:
		mb.quad("preview", f._v3(a[i], r.ys[i] + up), f._v3(b[i], r.ys[i] + up), f._v3(b[i + 1], r.ys[i + 1] + up), f._v3(a[i + 1], r.ys[i + 1] + up), Vector3.UP, Color(col.r, col.g, col.b, float(Ramps.cfg.show.soft)))
	var ys := Array(r.ys).map(func(y): return y + 0.05)
	_line_marks(mb, a, ys, col)
	_line_marks(mb, b, ys, col)


func _lane_marks(mb: MeshBuilder, F: Dictionary, col: Color, rim: Color) -> void:
	var L: Dictionary = f.plots.lines[F.li]
	var ys: PackedFloat32Array = f.lane_ys[F.li]
	var up := float(Ramps.cfg.show.lift) + 0.12                 # (over the edges of the treads)
	var a := []
	var b := []
	var h := []
	for i in range(F.from, int(F.to) + 1):
		a.append(L.pts[i] + L.nrm[i] * f.plots.half_w)
		b.append(L.pts[i] - L.nrm[i] * f.plots.half_w)
		h.append(ys[i] + 0.05)
	for i in a.size() - 1:
		mb.quad("preview", f._v3(a[i], h[i] + up), f._v3(b[i], h[i] + up), f._v3(b[i + 1], h[i + 1] + up), f._v3(a[i + 1], h[i + 1] + up), Vector3.UP, Color(col.r, col.g, col.b, float(Ramps.cfg.show.soft)))
	for e in [a, b, [a[0], b[0]], [a[-1], b[-1]]]:
		_line_marks(mb, e, h if e.size() == h.size() else [h[0] if e[0] == a[0] else h[-1], h[0] if e[0] == a[0] else h[-1]], rim, 0.12)


## A bold line through spots at given heights, dark underneath so that it shows on pale stone.
func _line_marks(mb: MeshBuilder, pts: Array, ys: Array, col: Color, more := 0.0) -> void:
	var wide := float(Ramps.cfg.show.line)
	var up := float(Ramps.cfg.show.lift) + 0.02 + more
	for e in [[wide * 1.9, 0.0, Color(0.03, 0.09, 0.16, 0.6)], [wide, 0.02, col]]:
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			if a.distance_to(b) < 0.01:
				continue
			var n := (b - a).orthogonal().normalized() * float(e[0])
			mb.quad("preview", f._v3(a - n, ys[i] + up + e[1]), f._v3(a + n, ys[i] + up + e[1]), f._v3(b + n, ys[i + 1] + up + e[1]), f._v3(b - n, ys[i + 1] + up + e[1]), Vector3.UP, e[2])
