extends RefCounted
## R2 (plots, checks and cliffs run, 25 Dec 2026): where a ramp from a piazza fits that ends on open ground, on a lane or a path. Rules only, no
## drawing and no pointer; beside scripts/ramps.gd, whose ramps stand on a quay's level paving, and with the same words for the parts of a ramp.
## (Used by preload, without a class_name, so that no checkout has to be imported anew for it.)
##
## The rule: 1 in 5 where there is room, else as long as fits, never steeper than 1 in 4. The ground slopes, so the length and the place where it
## ends belong together: it is made longer, a little at a time, until its foot comes down on the ground as it lies there. It goes straight on from
## where the steps went down; or from a level landing to one side, along the piazza's wall or at a slant away from it, or down the middle of a lane
## that comes to the foot of the steps. A lane that met the steps still meets the ramp at its foot wherever that can be; where it cannot, the ramp
## has "unmet", and the player is told that the lane has to be drawn on to its foot.
##
## W = {"edge": the piazza's paving, "land": Callable(spot) -> the height one walks at there without the ramp (ground, lane, paving), "raw":
## Callable(spot) -> the bare ground, "solid": [[a shape in the way, its word], ...], "walls": the same for houses, "doors": [[a door, the place on
## its lane], ...], "lanes": [{"pts", "half", "busy": what hangs on each of its points ("" = nothing)}, ...], "old": the foot of the steps,
## "join": how near a lane's point must be to be joined on foot, "quays": [[paving, its height], ...]}

static var tell := false                    # (a check script may ask what became of every try)

## The ramp for steps whose head is at T = [place on the piazza's edge, the way out, height there], or {"why": what the player is told}.
## The same words for its parts as Ramps.find, and: "tilt" = metres up for each metre towards its open side, at its foot; "twist" = the last metres
## of it, over which it comes to that; "land" = the ground's height at the tip, the spot before its foot; "tip"; "met" = what Ramps' foot meets
## (see _met); "slant" = metres away from the wall for each metre along it.
## how = the ramp that stood there ({"turn", "slant", "clear"}) before its piazza was raised, lowered or made bigger: the same way again, else another
## way on the same side; never to the other side of the steps (try 2, 25 Dec: it went there without a word). One whose piazza stays as it is: stand().
static func find(T: Array, W: Dictionary, how := {}) -> Dictionary:
	Ramps.ready()
	var need := _reaching(W)
	if not how.is_empty():
		var r := _try(T, int(how.turn), float(how.slant), float(how.clear), W, need)
		if r.has("o"):
			return r
	var best := {}
	var cost := INF
	var bad := {}                                                # why not -> how often
	var ways := _ways(T, W)
	if not how.is_empty():
		ways = ways.filter(func(w): return int(w[0]) == int(how.turn))
	for c: float in Ramps.cfg.clear:                             # the widest that fits; a narrower one only where that is steeper than 1 in 5, or meets no lane
		if not best.is_empty() and float(best.grade) <= float(Ramps.cfg.easy) + 0.0005 and not best.has("unmet"):
			break
		for t: Array in ways:
			var r := _try(T, t[0], t[1], c, W, need, cost)
			if r.has("dear"):
				continue
			if not r.has("o"):
				var word := str(r.bad)
				if tell:
					print("    turn %d slant %.2f clear %.1f: %s %s" % [t[0], t[1], c, word, str(r.get("more", ""))])
				bad[word] = int(bad.get(word, 0)) + 1
				continue
			var much := _cost(r)
			if much < cost - 0.001:
				cost = much
				best = r
	return best if not best.is_empty() else {"why": _why(bad)}


## The ramp that stands there, just as it was made (try 2, 25 Dec: it was worked out anew each time, and a lane led to its foot pushed it 0.1 to 22 m
## away). m = its mark, with the numbers keep() gave it; T, W as for find. {} = the piazza's edge or height is another one now: to be found anew.
## {"why"} = something stands on it.
static func stand(T: Array, W: Dictionary, m: Dictionary) -> Dictionary:
	Ramps.ready()
	if not m.has("long") or absf(float(T[2]) - float(m.y)) > 0.005 or (T[0] as Vector2).distance_to(m.at) > 0.01:
		return {}
	var r := _frame(T, int(m.turn), float(m.slant), float(m.clear), W.edge)
	if absf(float(r.out) - float(m.out)) > float(Ramps.cfg.open.edge_moved):
		return {}
	if int(m.turn) != 0:
		r["o"] = (r.o as Vector2) + (r.f as Vector2) * (float(m.out) - float(r.out))
		r["out"] = float(m.out)
	_length(r, float(m.long), float(m.low), float(m.tilt))
	if _backs(r, W) != "":
		return {}
	_tip(r)
	r["land"] = float(m.land)
	r["deep"] = float(m.deep)
	var body := Ramps.shape(r, 0.1)
	for q: Array in W.get("solid", []) + W.get("walls", []):
		if _touch(body, q[0], 0.0):
			return {"why": str(Ramps.cfg.words.no_thing) % str(Ramps.cfg.words.get(str(q[1]), Ramps.cfg.words.building))}
	r["met"] = _met(r, W)
	r["old"] = W.old
	return r


## The numbers a mark keeps of a ramp, from which stand() makes the very same one again.
static func keep(m: Dictionary, r: Dictionary) -> void:
	for k in ["slant", "clear", "y", "out", "long", "low", "tilt", "land", "deep"]:
		m[k] = float("%.4f" % float(r[k]))                       # (a round number, so that a save brings back the very same)
	m["turn"] = int(r.turn)


## What the player is told when none fits: what is in the way most often; the ground itself only when nothing stands on it.
static func _why(bad: Dictionary) -> String:
	var w: Dictionary = Ramps.cfg.words
	var most := 0
	var word := ""
	for k in bad:
		if not k in ["falls", "rises"] and int(bad[k]) > most:
			most = int(bad[k])
			word = k
	if word != "":
		return str(w.no_thing) % str(w.get(word, w.building))
	return str(w.no_fall) if int(bad.get("falls", 0)) >= int(bad.get("rises", 0)) else str(w.no_thing) % str(w.ground)


## The ways it may go: [turn (0 = straight on, 1 or -1 = to a side), slant], those that follow a lane at the foot of the steps among them.
static func _ways(T: Array, W: Dictionary) -> Array:
	var G: Dictionary = Ramps.cfg.open
	var out := [[0, 0.0]]
	var top: Vector2 = T[0]
	var into: Vector2 = T[1]
	for s: float in G.slants:
		out.append([1, s])
		out.append([-1, s])
	var mid := top + into * (float(Ramps.cfg.clear[0]) * 0.5 + float(Ramps.cfg.kerb))   # about the middle of its landing
	for L in W.lanes:
		var pts: PackedVector2Array = L.pts
		for far: float in G.aims:                                  # towards places on the lane so far from there
			var k := -1
			for i in pts.size():
				if k < 0 or absf(pts[i].distance_to(mid) - far) < absf(pts[k].distance_to(mid) - far):
					k = i
			if k < 0 or absf(pts[k].distance_to(mid) - far) > 1.0:
				continue
			var way := (pts[mini(k + 1, pts.size() - 1)] - pts[maxi(k - 1, 0)]).normalized()
			var side := way.orthogonal() * signf(way.orthogonal().dot(mid - pts[k]))
			for d: Vector2 in [pts[k] - mid, pts[k] + side * (float(L.half) + 0.5) - mid]:   # its middle; or, of one that passes by, its near edge
				for turn: int in [1, -1]:
					var along := d.dot(into.orthogonal() * float(turn))
					if along > 0.1 and d.dot(into) >= 0.0 and d.dot(into) / along <= float(G.slant_most):
						var s := d.dot(into) / along
						if not out.any(func(w): return int(w[0]) == turn and absf(float(w[1]) - s) < 0.05):
							out.append([turn, s])
	return out


## How good a ramp is, the least the best: 1 in 5 before steeper, its foot on the lane that is there before beside it, straight on before a turn,
## short and low before long and high.
static func _cost(r: Dictionary) -> float:
	var K: Dictionary = Ramps.cfg.open.cost
	var c := maxf(0.0, float(r.grade) - float(Ramps.cfg.easy)) * float(K.steep)
	if float(r.grade) > float(Ramps.cfg.easy) + 0.0005:
		c += float(K.steep_at_all)
	if int(r.turn) != 0:
		c += float(K.turn) + absf(float(r.slant)) * float(K.slant)
	c += float(r.s2) * float(K.long) + float(r.deep) * float(K.deep) + absf(float(r.tilt)) * float(K.tilt)
	if float(r.clear) < float(Ramps.cfg.clear[0]) - 0.001:
		c += float(K.narrow)
	if r.has("unmet"):
		c += 100.0 + float(K.off) * 0.3 * (r.tip as Vector2).distance_to(r.old)
	if not r.met.is_empty():
		c += minf(float(r.met.off), 4.0) * float(K.off) - float(K.met)
	return c


## One try: that way, so wide between its kerbs: the ramp, or {"bad": why not}, or {"dear"}: it cannot come out better than one that costs `most`.
## need = _reaching(W).
static func _try(T: Array, turn: int, slant: float, clear: float, W: Dictionary, need: PackedInt32Array, most := INF) -> Dictionary:
	var G: Dictionary = Ramps.cfg.open
	var y := float(T[2])
	var r := _frame(T, turn, slant, clear, W.edge)
	# how long: at every length the ground at its foot, and so its slope
	var by := 0.5
	var easy := float(Ramps.cfg.easy)
	var steep := float(Ramps.cfg.steep)
	var list := []                                               # the lengths with a slope a cart can take, up to the first that is easy
	var why := "falls"
	var n := int(float(G.most) / by)
	for i in range(2, n + 1):
		var long := i * by
		var low := _foot(r, long, W)
		if y - low.x < float(G.least_down):                        # the land rises to the piazza's own height there
			why = "rises"
			break
		var g := (y - low.x) / long
		if g > steep + 0.0004:
			continue
		if g <= easy:
			var a := long - by                                        # between the last two: the place where it is just that slope
			var b := long
			for k in 7:
				var m := (a + b) * 0.5
				if (y - _foot(r, m, W).x) / m > easy:
					a = m
				else:
					b = m
			list.append(b)
			break
		list.append(long)
	list.reverse()
	var first := {}
	var second := {}
	for long: float in list:
		if most < INF:                                             # (before the long look at the land under it)
			var g := (y - _foot(r, long, W).x) / long
			var least := long * float(G.cost.long) - float(G.cost.met) + (float(G.cost.turn) + absf(slant) * float(G.cost.slant) if turn != 0 else 0.0)
			if g > easy + 0.0005:
				least += float(G.cost.steep_at_all) + (g - easy) * float(G.cost.steep)
			if least >= most:
				if first.is_empty() and second.is_empty():
					return {"dear": true}
				break
		var x := r.duplicate()
		var bad := _finish(x, long, W, need)
		if bad == "":
			return x
		if bad == "unmet":
			if second.is_empty():
				x["unmet"] = true
				second = x
			continue
		if first.is_empty():
			first = {"bad": bad, "more": "" if not tell else "%.1f m long, 1 in %.1f, tilt %.2f, deep %.1f" % [long, 1.0 / float(x.grade), float(x.tilt), float(x.get("deep", 0))]}
	if not second.is_empty():
		return second
	return first if not first.is_empty() else {"bad": why}


## Where it begins and which way it goes: its landing and its open side's line. "out" = how far the piazza's wall comes out beside it.
static func _frame(T: Array, turn: int, slant: float, clear: float, edge: PackedVector2Array) -> Dictionary:
	var top: Vector2 = T[0]
	var into: Vector2 = T[1]
	var w := clear + 2.0 * float(Ramps.cfg.kerb)
	var r := {"turn": turn, "slant": slant, "top": top, "in": into, "y": float(T[2]), "clear": clear, "wide": w, "both": turn == 0, "ground": true, "head": [], "out": 0.0}
	if turn == 0:
		r.merge({"e": into, "f": into.orthogonal(), "o": top + into.orthogonal() * w * 0.5, "s0": 0.0, "s1": 0.0})
	else:
		var run := into.orthogonal() * float(turn)
		var e := (run + into * slant).normalized()
		var f := (into - run * slant).normalized()
		var c := 0.0                                                # as near to the piazza's wall as it goes: how far that comes out beside the landing and the ramp
		for q: Vector2 in _dense(edge):
			var d := q - top
			if d.dot(e) > -w * 0.5 - 0.02 and d.dot(e) < float(Ramps.cfg.open.most) and d.dot(into) > -6.0:
				c = maxf(c, d.dot(f))
		r.merge({"e": e, "f": f, "o": top + f * (c + w), "s0": -w * 0.5, "s1": w * 0.5, "out": c}, true)
	return r


## Points on a shape's edge, no further apart than 0.3 m.
static func _dense(poly: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in poly.size():
		var a := poly[i - 1]
		var n := maxi(1, ceili(a.distance_to(poly[i]) / 0.3))
		for k in n:
			out.append(a.lerp(poly[i], float(k) / n))
	return out


## The ground at its foot when its slope is so long: (its height there, metres up for each metre towards its open side, how uneven it is).
static func _foot(r: Dictionary, long: float, W: Dictionary) -> Vector3:
	var p: Vector2 = (r.o as Vector2) + (r.e as Vector2) * (float(r.s1) + long)
	var f: Vector2 = r.f
	var w := float(r.wide)
	var a := float(W.land.call(p))
	var m := float(W.land.call(p - f * w * 0.5))
	var b := float(W.land.call(p - f * w))
	return Vector3((a + b) * 0.25 + m * 0.5 + float(Ramps.cfg.open.over), (a - b) / w, absf(m - (a + b) * 0.5))


## Its length and how its foot lies.
static func _length(r: Dictionary, long: float, low: float, tilt: float) -> void:
	r.merge({"long": long, "s2": float(r.s1) + long, "low": low, "grade": (float(r.y) - low) / long, "tilt": tilt, "step": 0.5 if r.both else float(r.wide) / roundf(float(r.wide) / 0.5)}, true)
	r["twist"] = clampf(absf(tilt) * float(Ramps.cfg.open.twist), 1.0, long * 0.85)


## The spot before its foot where people and carts turn on to it.
static func _tip(r: Dictionary) -> void:
	r["tip"] = Ramps._line(r, float(r.s2) + float(Ramps.cfg.open.tip)) - (r.f as Vector2) * float(r.wide) * 0.5


## How far its paving goes back towards the piazza's wall, from place to place. "" or the word for why not.
static func _backs(r: Dictionary, W: Dictionary) -> String:
	var G: Dictionary = Ramps.cfg.open
	var w := float(r.wide)
	var back := PackedFloat32Array()
	if r.both:
		for i in ceili(float(r.long) / 0.5) + 1:
			back.append(w)
		r["back"] = back
		return ""
	var gap := PackedFloat32Array()                              # so much open ground between it and the wall, from its landing on
	var n0 := 0
	for i in ceili((w + float(r.long)) / float(r.step) - 0.01) + 1:                # its landing reaches back to the piazza's wall, and the ramp where that is near
		var s := minf(float(r.s0) + i * float(r.step), r.s2)
		var d := Ramps._hit(Ramps._line(r, s) - (r.f as Vector2) * (w - 0.05), -(r.f as Vector2), w * 2.5, W.edge) - 0.05
		if s <= float(r.s1) + 0.01:
			if d == INF:
				return "rises"
			n0 = i + 1
		gap.append(maxf(0.0, d))
	var shut := n0                                               # (try 2: where the wall comes near again further on, what lies between is a deep three-cornered pit: paved over too)
	for i in range(n0, gap.size()):
		var most: float = Array(gap.slice(shut, i + 1)).max()
		if gap[i] <= float(G.fill) or gap[i] <= float(G.fill_neck) and (most > gap[i] + float(G.fill) or i > n0 and shut == i and gap[i] <= gap[i - 1]):
			if most <= float(G.fill_pit):
				shut = i + 1
	for i in gap.size():
		back.append(w + (gap[i] if i < shut or gap[i] <= float(G.fill) else 0.0))
	r["back"] = back
	return ""


## The rest of it, once its length is known, and whether it can stand there: "" or the word for why not.
static func _finish(r: Dictionary, long: float, W: Dictionary, need: PackedInt32Array) -> String:
	var G: Dictionary = Ramps.cfg.open
	var low := _foot(r, long, W)
	var w := float(r.wide)
	_length(r, long, low.x, low.y)
	if absf(low.y) > float(G.tilt) or low.z > float(G.uneven):
		return "slants"
	var bad := _backs(r, W)
	if bad != "":
		return bad
	# the land under it and beside it
	var e: Vector2 = r.e
	var f: Vector2 = r.f
	var end := float(r.s2)
	_tip(r)
	var tip: Vector2 = r.tip
	r["land"] = float(W.land.call(tip))
	var deep := 0.0
	var s := float(r.s0) + 0.1
	while s < end + 0.01:
		var bk := Ramps.back_at(r, s)
		for b: float in [0.0, bk * 0.25, bk * 0.5, bk * 0.75, bk - 0.12]:
			var p := Ramps._line(r, s) - f * b
			var up := Ramps.surface(r, s, b)
			if float(W.raw.call(p)) < float(G.wet):
				return "water"
			deep = maxf(deep, up - float(W.raw.call(p)))
			if s < end - 0.3 and float(W.land.call(p)) > up + float(G.buried):
				return "ground"
		s += 0.5
	r["deep"] = deep
	if deep > float(G.wall_most):
		return "falls"
	var far := Ramps._line(r, end + float(G.look)) - f * w * 0.5
	for p: Vector2 in [tip, far, Ramps._line(r, end) + f * float(G.dry), Ramps._line(r, end) - f * (w + float(G.dry))]:
		if float(W.raw.call(p)) < float(G.wet):
			return "water"
	var rise := float(W.land.call(far)) - float(r.low)
	if absf(rise) > float(G.look) * float(G.before):          # (no drop and no wall before its foot)
		return "falls" if rise < 0.0 else "ground"
	# what stands there
	var body := Ramps.shape(r, 0.1, float(G.free_foot))
	for q: Array in W.get("solid", []):
		if _touch(body, q[0], float(Ramps.cfg.off)):
			return str(q[1])
	for q: Array in W.get("walls", []):
		if _touch(body, q[0], float(G.beside)):
			return str(q[1])
	var all := Ramps.shape(r)
	for d: Array in W.get("doors", []):
		if crosses(all, d[0], d[1]):
			return "door"
	for i in W.lanes.size():
		var word := _lane(r, W.lanes[i], W.edge)
		if word != "":
			return word
	if _earth(r, W):
		return "ground"
	r["met"] = _met(r, W)
	r["old"] = W.old
	if not need.is_empty() and not (r.met.get("lanes", []) as Array).any(func(i): return need.has(i)):
		return "unmet"
	return ""


## Does the land come up through its paving anywhere? Looked at closely, over its whole width with what is paved up to the piazza's wall, and to its
## very foot. (Try 3: a mound 0.6 m high stood in the corner by the wall, between the places that were looked at. This comes last, because it takes longest.)
static func _earth(r: Dictionary, W: Dictionary) -> bool:
	var G: Dictionary = Ramps.cfg.open
	var fine := float(G.look_every)
	var n := ceili((float(r.s2) - float(r.s1)) / fine)
	for i in n + 1:
		var s := lerpf(r.s1, r.s2, float(i) / n)
		var bk := Ramps.back_at(r, s)
		var most := float(G.buried) if s < float(r.s2) - 0.3 else float(G.uneven)
		var m := ceili(bk / fine)
		for j in m + 1:
			var b := minf(bk * j / m, bk - 0.12)
			var p := Ramps._line(r, s) - (r.f as Vector2) * b
			var up := Ramps.surface(r, s, b) + most
			if float(W.raw.call(p)) > up and float(W.land.call(p)) > up:   # (the bare ground first: that is quickly asked)
				return true
	return false


static func _touch(a: PackedVector2Array, b: PackedVector2Array, far: float) -> bool:
	var A := Rect2(a[0], Vector2.ZERO)
	for q in a:
		A = A.expand(q)
	var B := Rect2(b[0], Vector2.ZERO)
	for q in b:
		B = B.expand(q)
	if not A.grow(far).intersects(B):
		return false
	return Geometry2D.offset_polygon(a, far, Geometry2D.JOIN_MITER).any(func(g): return not Geometry2D.intersect_polygons(g, b).is_empty())


## Does the straight way from p to q go through a shape?
static func crosses(shape: PackedVector2Array, p: Vector2, q: Vector2) -> bool:
	for i in shape.size():
		if Geometry2D.segment_intersects_segment(p, q, shape[i - 1], shape[i]) != null:
			return true
	return Geometry2D.is_point_in_polygon((p + q) * 0.5, shape)


## May the ramp lie by this lane? Only over the end of it, with nothing hanging on that part, and so that the lane goes on from its foot; a lane
## that comes out from under its side only where that is a short bit. "" = it may.
static func _lane(r: Dictionary, L: Dictionary, edge: PackedVector2Array) -> String:
	var pts: PackedVector2Array = L.pts
	var over := float(L.half) - 0.15
	var n := pts.size()
	var from := -1
	var to := -1
	var under := false
	for i in n:
		var d := pts[i] - (r.o as Vector2)
		var s := d.dot(r.e)
		var b := -d.dot(r.f)
		if s < float(r.s0) - over or s > float(r.s2) - 0.2 or b < -over or b > Ramps.back_at(r, s) + over:
			continue
		if not r.both and s < float(r.s1) and b > float(r.wide) and Geometry2D.is_point_in_polygon(pts[i], edge):   # (behind its landing, on the piazza)
			continue
		if r.both and s < 0.0:
			continue
		if from >= 0 and to != i - 1:
			return "lane"
		if from < 0:
			from = i
		to = i
		under = under or (b > 0.0 and b < float(r.wide))
		if str(L.busy[i]) != "":
			return str(L.busy[i])
	if from < 0:
		return ""
	var on_pad := func(i: int) -> bool: return i < 0 or i >= n or Geometry2D.is_point_in_polygon(pts[i], edge)
	var out := -1                                                # the first place of it that is free again
	if on_pad.call(from - 1):
		out = to + 1
	elif on_pad.call(to + 1):
		out = from - 1
	else:
		return "lane"
	if out < 0 or out >= n:
		return "lane"                                              # (all of it)
	var d := pts[out] - (r.o as Vector2)
	var b := -d.dot(r.f)
	if d.dot(r.e) > float(r.s2) - float(Ramps.cfg.open.foot_side) and b > 0.0 and b < float(r.wide):
		return ""
	return "" if (to - from) * pts[out].distance_to(pts[clampi(to if out > to else from, 0, n - 1)]) <= float(Ramps.cfg.open.nib) else "lane"


## The lanes that met the foot of the steps: their places in W.lanes.
static func _reaching(W: Dictionary) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in W.lanes.size():
		for p: Vector2 in W.lanes[i].pts:
			if p.distance_to(W.old) <= float(W.join) and absf(float(W.land.call(p)) - float(W.land.call(W.old))) < float(Ramps.cfg.open.join_up):
				out.append(i)
				break
	return out


## What its foot meets: {} = open ground only; else {"off": how far the nearest lane's edge or paving is from the middle of its foot, "cart": can a cart
## go on from there, "lanes": which lanes}.
static func _met(r: Dictionary, W: Dictionary) -> Dictionary:
	var all := Ramps.walled(r)
	var foot: Vector2 = Ramps._line(r, r.s2) - (r.f as Vector2) * float(r.wide) * 0.5
	var out := {}
	for i in W.lanes.size():
		var L: Dictionary = W.lanes[i]
		for p: Vector2 in L.pts:
			var d := p.distance_to(r.tip)
			if d > float(W.join):
				continue
			var up := absf(float(W.land.call(p)) - float(r.land))
			if up >= float(Ramps.cfg.open.join_up) or crosses(all, r.tip, p) or Geometry2D.is_point_in_polygon(p, all):
				continue
			if out.is_empty():
				out = {"off": INF, "cart": false, "lanes": []}
			if not out.lanes.has(i):
				out.lanes.append(i)
			out.off = minf(out.off, maxf(0.0, p.distance_to(foot) - float(L.half)))
			out.cart = out.cart or cart_over(d, up)
	for q: Array in W.get("quays", []):
		var off := Quay.away(q[0], r.tip)
		if off <= float(W.get("quay_reach", 3.0)) and absf(float(r.land) - float(q[1])) <= float(Ramps.cfg.open.quay_up):
			if out.is_empty():
				out = {"off": INF, "cart": false, "lanes": []}
			out.off = minf(out.off, off)
			out.cart = true
	return out


## Does a cart get from the foot of a ramp to a lane's middle so far off, so much higher or lower? (Households joins the two the same way.)
static func cart_over(d: float, up: float) -> bool:
	Households.ready()
	return up <= float(Households.cfg.effort.ramp_ends) or up / maxf(d, 0.01) <= float(Ramps.cfg.easy)
