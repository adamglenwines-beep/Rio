class_name RampTool
extends RefCounted
## R1 (plots, checks and cliffs run): Logistics, "Steps into a ramp": which flights of public steps there are, what the player sees and clicks,
## and the ramps that stand, for plot_field.gd and quay_tool.gd. Where a ramp fits is scripts/ramps.gd, its stones scripts/ramp_stone.gd.
## A flight: {"of": "quay" / "pad" / "lane" / "way", "at": its head, "shapes": [[outline, lowest, highest], ...], "ramp": it is one now}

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
	var r := Ramps.find(tops, float(s.y_deck) - 0.03, world(s, w, out, solid))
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
	return all.filter(func(st): return Ramps.marked("quay", st[2]).is_empty() or not _slope_from(st[2]).has("o"))


## The ramp on a quay whose head was that flight's.
func _slope_from(head: Vector2) -> Dictionary:
	for q in f.quays().standing():
		if (q.at as Vector2).distance_to(head) < float(q.far) + 3.0:
			for w in f.quays().ways(q):
				if str(w.kind) == "slope" and w.was.has("head") and (w.was.head as Vector2).is_equal_approx(head):
					return w
	return {}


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
func tidy() -> void:
	if Ramps.made.is_empty():
		return
	var lost := ""
	var some := false
	for m in Ramps.made.duplicate():
		var why := _state(m)
		if why == "ok":
			continue
		Ramps.drop(m)
		some = true
		if why != "gone":
			lost = str(words().lost_way) if why == "no way" else (str(words().lost) % why).strip_edges()
	if some:
		_offers = {}
	if lost != "":
		f.note = lost
		if f.game_ui:
			f.game_ui.toast(f.note)


## Is a mark still a ramp? "ok", "gone" (its quay or lane is no more), "no way" (its quay stands, but no steps lead down there), or why it does not fit.
func _state(m: Dictionary) -> String:
	match str(m.of):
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
	var out := []
	var Q := f.quays()
	var J := f.ramp_joins()
	for q in Q.standing():
		for w in Q.ways(q):
			if str(w.kind) == "slope" and w.was.kind != "way":
				out.append({"of": "quay", "at": w.was.get("head", w.was.top), "q": q, "w": w, "ramp": w, "shapes": [[Ramps.shape(w), float(w.low), float(w.y)]]})
			elif str(w.kind) in ["steps", "stairs"]:
				out.append({"of": "quay", "at": w.get("head", w.top), "q": q, "w": w, "shapes": [_steps_shape(w)]})
	for s in f.services:                                       # a piazza's own steps down to open ground: no ramp, but the game says why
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
	if F.of == "pad":
		return {"why": str(words().no_land)}
	var id := "%s|%s" % [F.of, F.at]
	var key: int = hash([f._walk_marks(), Ramps.version])
	if _offers.has(id) and int(_offers[id][0]) == key:
		return _offers[id][1]
	var r := {}
	if F.of == "quay":
		r = _offer_quay(F.q, F.w)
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
	if F.has("ramp"):
		return str(words()["is"]) % Ramps.one_in(float(F.ramp.grade))
	var r := offer(F)
	return str(r.why) if r.has("why") else str(words().can) % [float(r.long), Ramps.one_in(float(r.grade))]


func click() -> void:
	var F := under()
	var t := ""
	if F.is_empty():
		t = str(words().house) if f.house_under(f._click_pos) != null else str(words().none)
	elif F.has("ramp"):
		var marks := _marks_of(F)
		for m in marks:
			Ramps.drop(m)
		t = str(words().undone) if not marks.is_empty() else say(F)
	else:
		var r := offer(F)
		if r.has("why"):
			t = str(r.why)
		else:
			var m := {"of": F.of, "at": F.at}
			if F.of == "lane":
				m["a"] = F.a
				m["b"] = F.b
			Ramps.add(m)
			t = str(words().made)
	if not F.is_empty() and (t == str(words().undone) or t == str(words().made)):
		_offers = {}
		FreezeLog.cause("steps and ramps")
		f.refresh(false)
	if f.game_ui:
		f.game_ui.toast(t)
	_shown = "?"                                               # (the strip goes on saying what is under the pointer)
	f._draw_preview()
	f._status()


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
	if not on:
		return
	var F := under() if f._hover_ok else {}
	var t := say(F)
	if not F.is_empty():
		var C: Dictionary = Ramps.cfg.show
		var col := func(a: Array) -> Color: return Color(a[0], a[1], a[2], a[3])
		var ok: Color = col.call(C.ok)
		var no: Color = col.call(C.no)
		var gold: Color = col.call(C.steps)
		var r: Dictionary = F.ramp if F.has("ramp") else offer(F)
		var main := no if r.has("why") else ok
		if F.of == "lane":
			_lane_marks(mb, F, main, main if r.has("why") else gold)
		else:
			if r.has("o"):
				_ramp_marks(mb, r, main)
			elif not r.has("why"):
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
	for u: float in cuts:
		outer.append(Ramps._line(r, u))
		inner.append(Ramps._line(r, u) - (r.f as Vector2) * Ramps.back_at(r, u))
		ys.append(Ramps.height(r, u))
	for i in cuts.size() - 1:
		mb.quad("preview", f._v3(outer[i], ys[i] + up), f._v3(inner[i], ys[i] + up), f._v3(inner[i + 1], ys[i + 1] + up), f._v3(outer[i + 1], ys[i + 1] + up), Vector3.UP, soft)
		for e: Array in ([[outer, r.f]] if not r.both else [[outer, r.f], [inner, -(r.f as Vector2)]]):   # its open side, down to the paving
			mb.quad("preview", f._v3(e[0][i], ys[i] + up), f._v3(e[0][i + 1], ys[i + 1] + up), f._v3(e[0][i + 1], float(r.low) + up), f._v3(e[0][i], float(r.low) + up), Vector3(e[1].x, 0, e[1].y), soft)
	_line_marks(mb, outer, ys, col)
	_line_marks(mb, inner, ys, col)
	_line_marks(mb, [outer[-1], inner[-1]], [ys[-1], ys[-1]], col)
	_line_marks(mb, [outer[0], inner[0]], [ys[0], ys[0]], col)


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
