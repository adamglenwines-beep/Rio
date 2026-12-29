extends RefCounted
## ST4 (29 Dec 2026): the arch over the player's stairs. Adam's picture for it: the archway in Alassio, a watercolour of about 1860 ("The archway nails something that I've been thinking
## about"): thick, rough, brown, a ring of stones on edge, and grown into the walls beside it. Rules only: where it can stand and how large it is. Drawing: scripts/arch_stone.gd.
## Numbers: data/stairs_dress.json `arch`.
##
## Each side is one of: "own" = its own pier beside the stairs, "wall" = it springs from the raised ground's wall, "leg" = that wall is too low there: a leg on the steps against it,
## "house" = built against a house beside the stairs, where its wall is blank. Every side but "wall" goes down to the ground by itself, so nothing hangs in the air when a house is pulled down.
##
## An arch A: {"c": the middle of its opening on the ground plan, "x": the way across, "way": the way down the stairs, "t": how thick, "R": half its opening, "k": how high its round is for R,
## "y0": the floor under its upper side, "ys": where the round begins, "yc": the crown, "yt": its top, "ends": [left, right]: {"sd", "kind", "x1": how far out from c, "bot": how deep it goes}, "i", "s"}.

const Shape := preload("res://scripts/stair_shape.gd")


static func C() -> Dictionary:
	var X := load("res://scripts/stair_extras.gd")
	X.ready()
	return X.cfg.arch


static func keeps() -> Array:
	var X := load("res://scripts/stair_extras.gd")
	X.ready()
	return [float(X.cfg.free), float(X.cfg.body)]


## The strips it can stand over: [{"i", "top" (its middle line's head), "way", "long", "half", "sides": [is there raised ground at -x, at +x], "ways": where people walk, across}, ...].
static func strips(F: Dictionary) -> Array:
	var P: Array = F.parts
	var go := str(F.shape.go)
	var out: Vector2 = F.way
	if go == "straight" or go.begins_with("l_"):
		var S0 := _strip(P[0], 0, out)
		S0.last = go == "straight"
		return [S0]
	if go in ["left", "right"]:
		return [_strip(P[1], 1, out)]
	if go.begins_with("u_"):                                       # (over both flights at once: a wide one)
		var g := float(Shape.cfg().gap)
		var h := float(F.half)
		var S := _strip(P[1], 1, out)
		S.top += out * (h + g * 0.5)
		S.half = h * 2.0 + g * 0.5
		S.ways = [-(h + g * 0.5), h + g * 0.5]
		return [S]
	return []


static func _strip(p: Dictionary, i: int, out: Vector2) -> Dictionary:
	var x := (p.way as Vector2).orthogonal()
	return {"i": i, "last": false, "top": p.top, "way": p.way, "long": float(p.long), "half": float(p.half), "raised": [(-x).dot(out) < -0.9, x.dot(out) < -0.9], "ways": [0.0], "y": float(p.y), "rise": (float(p.y) - float(p.low)) / int(p.n), "tread": float(p.long) / int(p.n)}


## One arch, its upper side `s` metres down a strip. ext = how far each side goes on beyond the stairs' edge to a house (0 = no house). {} = it does not fit here.
static func at(F: Dictionary, S: Dictionary, s: float, land: Callable, ext := [0.0, 0.0]) -> Dictionary:
	var A := C()
	var t := float(A.thick)
	if s + t > float(S.long) + (0.3 if S.last else -0.02):          # (a short flight: it may stand a little over its foot, never over a landing)
		return {}
	var way: Vector2 = S.way
	var x := way.orthogonal()
	var h := float(S.half)
	var up := float(F.y) + 0.05
	var y0 := float(S.y) + 0.05 - int(s / float(S.tread) + 0.02) * float(S.rise)
	var inn := float(A["in"][str(F.shape.sides)])
	var fr := keeps()
	var held := float(F.get("held", INF))
	for legs in 2:                                                 # (first as if the raised ground were high enough)
		var ins := [0.0, 0.0]
		var kinds := ["own", "own"]
		for e in 2:
			if S.raised[e] and s + t <= held:                             # (where the raised ground has ended it needs its own pier there)
				kinds[e] = "wall" if legs == 0 else "leg"
				ins[e] = h + 0.02 if legs == 0 else h - float(A.leg)
			else:
				kinds[e] = "house" if float(ext[e]) > 0.0 else "own"
				ins[e] = h - inn
		var R: float = (ins[0] + ins[1]) * 0.5
		var off: float = (ins[1] - ins[0]) * 0.5                       # (the middle of the opening, from the middle of the stairs)
		var far := 0.0
		for w: float in S.ways:
			if w + float(fr[0]) > ins[1] + 0.001 or w - float(fr[0]) < -ins[0] - 0.001:
				return {}
			far = maxf(far, absf(w - off) + float(fr[0]) * 0.6 + float(fr[1]))
		far = minf(far, R - 0.06)
		var k := float(A.flat)
		var ys := y0 + maxf(maxf(float(A.spring), float(A.head) - k * sqrt(R * R - far * far)), float(A.crown) - k * R)
		if legs == 0 and kinds.has("wall") and up < ys + 0.1:
			continue
		var c: Vector2 = (S.top as Vector2) + way * (s + t * 0.5) + x * off
		var ends := []
		for e in 2:
			var sd := -1.0 if e == 0 else 1.0
			var x1 := 0.0
			var bot := 0.0
			var edge := h - off * sd                                       # (where the stairs end, from c)
			match str(kinds[e]):
				"wall":
					x1 = edge + float(A.stub)
					bot = ys - 0.12
				"leg":
					x1 = edge + float(A.stub)
					bot = y0 - t / float(S.tread) * float(S.rise) - 0.4
				_:
					x1 = R + float(A.pier) if kinds[e] == "own" else maxf(edge + float(ext[e]), R + float(A.ring.deep) + 0.1)
					bot = y0 - 0.4
					for u: float in [-0.5, 0.5]:
						for v: float in [edge, x1]:
							bot = minf(bot, float(land.call(c + way * t * u + x * sd * v)) - 0.4)
			ends.append({"sd": sd, "kind": kinds[e], "x1": x1, "bot": bot, "edge": edge})
		var yc := ys + k * R
		return {"c": c, "x": x, "way": way, "t": t, "R": R, "k": k, "y0": y0, "up": up, "ys": ys, "yc": yc, "yt": yc + float(A.ring.deep) + float(A.over), "ends": ends, "i": int(S.i), "s": s, "ext": ext}
	return {}


## The ground its sides stand on, `more` metres wider: outlines. (Not a side that springs from the wall, and nothing of what stands on the steps.)
static func feet(A: Dictionary, more := 0.0) -> Array:
	var out := []
	for e in A.ends:
		if e.kind == "wall":
			continue
		var a := (A.c as Vector2) + (A.x as Vector2) * float(e.sd) * (float(A.R) - more)
		var b := (A.c as Vector2) + (A.x as Vector2) * float(e.sd) * (float(e.x1 if e.kind != "leg" else e.edge) + more)
		var w := (A.way as Vector2) * (float(A.t) * 0.5 + more)
		out.append(PackedVector2Array([a - w, b - w, b + w, a + w]))
	return out


## ... and that part of it which lies beside the stairs. (more = so much wider all round, but not towards the stairs: for those who walk past.)
static func beside(A: Dictionary, more := 0.0) -> Array:
	var out := []
	for e in A.ends:
		if e.kind in ["own", "house"]:
			var a := (A.c as Vector2) + (A.x as Vector2) * float(e.sd) * (float(e.edge) + 0.02)
			var b := (A.c as Vector2) + (A.x as Vector2) * float(e.sd) * (float(e.x1) + more)
			var w := (A.way as Vector2) * (float(A.t) * 0.5 + more)
			out.append([PackedVector2Array([a - w, b - w, b + w, a + w]), e])
	return out


## The height of the opening's edge so far from its middle.
static func round_y(A: Dictionary, x: float, more := 0.0) -> float:
	var R := float(A.R) + more
	return float(A.ys) + float(A.k) * sqrt(maxf(0.0, R * R - x * x)) if absf(x) < R else float(A.ys)


## Where the lamp hangs on it: beside the opening, on the side one sees coming up, over a pier where nobody walks.
static func lamp_at(A: Dictionary) -> Dictionary:
	var X := load("res://scripts/stair_extras.gd")
	var e: Dictionary = A.ends[0]
	for q in A.ends:
		if q.kind in ["own", "house"]:
			e = q
	var p := (A.c as Vector2) + (A.x as Vector2) * float(e.sd) * (float(A.R) + float(C().ring.deep) + 0.1) + (A.way as Vector2) * (float(A.t) * 0.5 + 0.03)
	return {"id": "lamp", "p": p, "o": A.way, "r": 0.2, "yaw": atan2((A.way as Vector2).x, (A.way as Vector2).y), "at": Vector3(p.x, maxf(float(A.y0) + float(X.cfg.lamp.high) - 0.2, float(A.ys) + 0.1), p.y)}


## Its place as it is kept with the shape, and back.
static func word(A: Dictionary) -> String:
	return "%d:%.2f:%.2f:%.2f" % [A.i, A.s, A.ext[0], A.ext[1]]


## The arch of a flight (F.arch) or why there is none. around = {} (only the flight itself: at its old place, "arch_at", where that still fits), or
## {"clash": Callable(outline, end) -> a word or "", "house": Callable(from, way out, thick, top) -> metres to a blank wall there; 0 = none; below 0 = a window is in the way}.
static func settle(F: Dictionary, land: Callable, around := {}) -> String:
	var SS := strips(F)
	var was := str(F.shape.get("arch_at", "")).split(":", false)
	if around.is_empty() and was.size() == 4:
		for S in SS:
			if int(S.i) == int(was[0]):
				var A := at(F, S, float(was[1]), land, [float(was[2]), float(was[3])])
				if not A.is_empty():
					F["arch"] = A
					return ""
	var best := {}
	var most := -INF
	var why := "no_room"
	for S in SS:
		var n := int((float(S.long) - float(C().thick)) / float(C().step)) + 1
		for j in maxi(1, n):
			var s := 0.1 + j * float(C().step)
			if S.i == 0 and j > 0:                                       # (straight out: at the head, against the wall; further down it would stand by itself in the open)
				break
			if str(F.shape.go).begins_with("u_"):                       # (over both flights: near the landing, where the two are nearly level)
				s = float(S.long) - float(C().thick) - 0.12 - j * float(C().step)
				if s < 0.1 or j > 3:
					break
			var A := at(F, S, s, land)
			if A.is_empty():
				continue
			var score := -0.12 * j
			if not around.is_empty():
				var ext := [0.0, 0.0]
				var bad := ""
				for e in 2:
					var E: Dictionary = A.ends[e]
					if not E.kind in ["own", "house"]:
						continue
					var from := (A.c as Vector2) + (A.x as Vector2) * float(E.sd) * float(E.edge)
					var g: float = around.house.call(from, (A.x as Vector2) * float(E.sd), float(A.t), float(A.yt))
					if g < 0.0:
						bad = "window" if -g < float(E.x1) - float(E.edge) + 0.05 else ""
					elif g > 0.0:
						ext[e] = g
						score += 3.0
				if bad == "" and (ext[0] > 0.0 or ext[1] > 0.0):
					A = at(F, S, s, land, ext)
				if bad == "":
					for q in beside(A):
						bad = around.clash.call(q[0], q[1]) if bad == "" else bad
				if bad != "":
					why = bad
					continue
			for e in A.ends:
				score += 2.0 if e.kind == "wall" else 0.0
			if score > most:
				most = score
				best = A
	if best.is_empty():
		return why
	F["arch"] = best
	F.shape["arch_at"] = word(best)
	return ""
