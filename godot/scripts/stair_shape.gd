extends RefCounted
## ST2 (29 Dec 2026, Adam: "have them either go straight out or turn to the left or turn to the right ... these would remain stairs", "more so for looks, so once again people can really
## change the appearance of their town"): the shape of stairs the player places. Rules only, nothing is drawn (scripts/shaped_stone.gd). Numbers: data/stairs.json `shape`.
##
## A shape as it is kept with a mark (own_stairs.gd "shape"): {"go": one of GO, "wide": one of WIDE, "sides": one of SIDES, "steep": one of STEEP, "n1": steps before the landing, where it has one
## (a spiral: tenths of a degree that one step turns, and a thousand for each gap)}. A mark
## without it is of the plain kind the game had before (StairsTool.plain).
## ST4: "with" = what stands on them (scripts/stair_extras.gd), "arch_at" = where the arch is.
## What it is on the ground is the flight F as StairsTool gives it, with three lists that everything goes by:
##   "parts": strips, in the order one walks down them: {"top", "way", "long", "half", "y", "low", "n" (how many steps; 0 = a level landing)}
##   "sides": the lines along its sides: {"pts": [[spot, height of the floor there], ...], "os": the way out from each piece, "free": is there a drop beside it, so that a wall or a rail makes sense}
##   "pts", "ys": the way people walk, from the raised ground to the foot.
## A spiral has "round" beside them (ST3, scripts/stair_round.gd). More shapes later: one more name in GO and one more branch in make(), or one more number in the sizes S.

const Round := preload("res://scripts/stair_round.gd")
const GO := ["straight", "left", "right", "l_left", "l_right", "u_left", "u_right", "spiral_left", "spiral_right"]
const WIDE := ["narrow", "normal", "grand"]
const SIDES := ["open", "wall", "rail"]
const STEEP := ["steep", "usual", "gentle"]                        # (ST3)


static func cfg() -> Dictionary:
	var Own := preload("res://scripts/own_stairs.gd")
	Own.ready()
	return Own.cfg.shape


static func usual() -> Dictionary:
	return {"go": "straight", "wide": "normal", "sides": "open", "steep": "usual", "with": ""}


## A shape as it is kept, with what older marks did not say yet. Every key is a word but n1.
static func full(sh: Dictionary) -> Dictionary:
	var out := usual()
	for k in sh:
		out[str(k)] = int(sh[k]) if str(k) == "n1" else str(sh[k])
	return out


## The same but for what follows from the ground (n1, arch_at).
static func alike(a: Dictionary, b: Dictionary) -> bool:
	var u := usual()
	return u.keys().all(func(k): return str(a.get(k, u[k])) == str(b.get(k, u[k])))


## Square metres of ground a flight takes.
static func area(F: Dictionary) -> float:
	if F.has("round"):
		return Round.area(F.round)
	var out := 0.0
	for p in parts(F):
		out += float(p.long) * float(p.half) * 2.0
	return out


## +1 = to the left of somebody who goes down, -1 = to the right (as Vector2.orthogonal() turns).
static func hand(go: String) -> float:
	return -1.0 if go.ends_with("right") else 1.0


## Has it a landing half-way down?
static func turns(go: String) -> bool:
	return go.begins_with("l_") or go.begins_with("u_")


static func strip(p: Dictionary, more := 0.0, long := 0.0) -> PackedVector2Array:
	var side := (p.way as Vector2).orthogonal() * (float(p.half) + more)
	var a: Vector2 = p.top
	var b := a + (p.way as Vector2) * (float(p.long) + long + more)
	return PackedVector2Array([a + side, b + side, b - side, a - side])


## The parts of any flight, the plain ones too.
static func parts(F: Dictionary) -> Array:
	if F.has("parts"):
		return F.parts
	var out := []
	if F.has("land"):
		out.append(_land(F.land.at, F.land.out, float(F.half) * 2.0, float(F.half), float(F.y)))
	out.append({"top": F.top, "way": F.way, "long": float(F.long), "half": float(F.half), "y": float(F.y), "low": float(F.low), "n": int(F.n)})
	return out


## Its foot, and the way one goes on from there.
static func foot(F: Dictionary) -> Array:
	var p: Dictionary = parts(F)[-1]
	return [(p.top as Vector2) + (p.way as Vector2) * float(p.long), p.way]


static func _land(top: Vector2, way: Vector2, long: float, half: float, y: float) -> Dictionary:
	return {"top": top, "way": way, "long": long, "half": half, "y": y, "low": y, "n": 0}


static func _steps(top: Vector2, way: Vector2, n: int, half: float, y: float, S: Dictionary) -> Dictionary:
	return {"top": top, "way": way, "long": n * float(S.tread), "half": half, "y": y, "low": y - n * float(S.rise), "n": n}


## The flight from `top` on an edge, `out` = the way out there, y = the height of the edge. S = {"rise", "tread", "half", "over"?}. down = Callable(top, way, y) -> as StairsTool._down;
## land = Callable(spot) -> the ground. hint = steps before the landing as they were before. {"why"} where it does not fit.
static func make(top: Vector2, out: Vector2, y: float, go: String, S: Dictionary, down: Callable, land: Callable, hint := 0) -> Dictionary:
	if Round.is_one(go):                                           # ST3
		return Round.make(top, out, y, go, S, land, hint)
	var h := float(S.half)
	var al := out.orthogonal() * hand(go)                          # along the edge, to the side it turns to
	var P := []
	if go == "straight":
		var D: Dictionary = down.call(top, out, y)
		if D.has("why"):
			return D
		P = [parts(D)[0]]
	elif not turns(go):
		var start := top + out * h + al * h
		var D: Dictionary = down.call(start, al, y)
		if D.has("why"):
			return D
		P = [_land(top, out, h * 2.0, h, y), parts(D)[0]]
	else:
		P = _with_landing(top, out, al, y, go, S, down, land, hint)
		if P.size() == 1:
			return P[0]
	var why := _clear(P, land, float(S.get("over", 0.0))) if go != "straight" else ""          # (straight ones as they always were: a hump of the hill is cut away)
	if why != "":
		return {"why": why}
	return _whole(P, top, out, al, go, S, land)


## Half of the steps, a landing, and the other half: with the first number of steps that leaves both halves right.
static func _with_landing(top: Vector2, out: Vector2, al: Vector2, y: float, go: String, S: Dictionary, down: Callable, land: Callable, hint: int) -> Array:
	var C := cfg()
	var h := float(S.half)
	var u := go.begins_with("u_")
	var a := top if not u else top + out * h + al * h
	var d := out if not u else al
	var first := down.call(a, d, y) as Dictionary
	if str(first.get("why", "")) == "flat":
		return [first]
	var n := int(first.get("n", 0)) if not first.has("why") else 14
	var tries := [hint] if hint > 1 else []
	for k: int in [n / 2, n / 2 - 1, n / 2 + 1, n / 2 - 2, n / 2 + 2, n / 3, n / 2 + 4]:
		if k >= int(C.least_steps) and not k in tries:
			tries.append(k)
	var bad := first if first.has("why") else {"why": "deep"}
	for n1: int in tries:
		var p1 := _steps(a, d, n1, h, y, S)
		var e := a + d * float(p1.long)
		var y1 := float(p1.low)
		var L := {}
		var b := Vector2.ZERO
		var d2 := al
		if not u:
			L = _land(e, d, h * 2.0, h, y1)
			b = e + d * h + al * h
		else:
			var g := float(C.gap)
			L = _land(e + out * (h + g * 0.5), d, h * 2.0, h * 2.0 + g * 0.5, y1)
			b = e + out * (h * 2.0 + g)
			d2 = -al
		var D: Dictionary = down.call(b, d2, y1)
		if D.has("why"):
			bad = D if str(D.why) != "flat" else bad
			continue
		var P := [p1, L, parts(D)[0]] if not u else [_land(top, out, h * 2.0, h, y), p1, L, parts(D)[0]]
		var why := _clear(P, land, float(S.get("over", 0.0)))
		if why == "":
			return P
		bad = {"why": why}
	return [bad]


## Does the hill stand over it, or lie too deep below it? ("" = no)
static func _clear(P: Array, land: Callable, over := 0.0) -> String:
	var C := cfg()
	over = maxf(over, float(C.over))                                # (TERR1: along a terrace's wall more: StairsTool.sizes)
	for p: Dictionary in P:
		var m := maxi(1, int(p.n))
		var side := (p.way as Vector2).orthogonal() * float(p.half) * 0.8
		for k in range(1, m + 1, 2 if m > 2 else 1):
			var u := (k - 0.5) / m if p.n > 0 else 0.6
			var y := lerpf(p.y, p.low, float(k) / m)
			for sd: float in [-1.0, 0.0, 1.0]:
				var g: float = land.call((p.top as Vector2) + (p.way as Vector2) * float(p.long) * u + side * sd)
				if g > y + float(C.into if p.n > 0 else C.into_landing):
					return "hill"
				if g < y - over:
					return "deep"
	return ""


static func _whole(P: Array, top: Vector2, out: Vector2, al: Vector2, go: String, S: Dictionary, land: Callable) -> Dictionary:
	var h := float(S.half)
	var y := float(P[0].y)
	var last: Dictionary = P[-1]
	var foot_: Vector2 = (last.top as Vector2) + (last.way as Vector2) * float(last.long)
	var low := float(last.low)
	var n := 0
	for p in P:
		n += int(p.n)
	var F := {"kind": "steps", "top": top, "way": out, "half": h, "long": float(P[0].long), "n": n, "y": y, "low": low, "parts": P}
	# the way people walk
	var pts := [top - out * 0.9, top]
	var ys := [y, y]
	var to := func(p: Vector2, py: float) -> void:
		var a: Vector2 = pts[-1]
		var cuts := maxi(1, ceili(a.distance_to(p) / 0.7))
		var y0: float = ys[-1]
		for k in range(1, cuts + 1):
			pts.append(a.lerp(p, float(k) / cuts))
			ys.append(lerpf(y0, py, float(k) / cuts))
	for i in P.size():
		var p: Dictionary = P[i]
		if p.n > 0:
			if i > 0:
				to.call(p.top, p.y)
			to.call((p.top as Vector2) + (p.way as Vector2) * float(p.long), p.low)
		elif go.begins_with("u_") and i == 2:                        # (a landing twice as wide: across it)
			var e: Vector2 = (P[1].top as Vector2) + (P[1].way as Vector2) * (float(P[1].long) + h)
			to.call(e, p.y)
			to.call((P[3].top as Vector2) - (P[3].way as Vector2) * h, p.y)
		else:
			to.call((p.top as Vector2) + (p.way as Vector2) * h, p.y)
	pts.append(foot_ + (last.way as Vector2) * 0.4)
	ys.append(land.call(pts[-1]))
	F["pts"] = pts
	F["ys"] = ys
	F["sides"] = _sides(P, top, out, al, go, h, y, low, foot_)
	if turns(go):
		F["n1"] = int(P[0 if go.begins_with("l_") else 1].n)
	return F


static func _sides(P: Array, top: Vector2, out: Vector2, al: Vector2, go: String, h: float, y: float, low: float, foot_: Vector2) -> Array:
	var side := func(free: bool, pts: Array, os: Array) -> Dictionary: return {"free": free, "pts": pts, "os": os}
	if go == "straight":
		return [side.call(true, [[top + al * h, y], [foot_ + al * h, low]], [al]), side.call(true, [[top - al * h, y], [foot_ - al * h, low]], [-al])]
	var o2 := out * h * 2.0
	if not turns(go):
		var s: Vector2 = P[1].top
		return [side.call(true, [[top - al * h, y], [top - al * h + o2, y], [s + out * h, y], [foot_ + out * h, low]], [-al, out, out]),
			side.call(false, [[s - out * h, y], [foot_ - out * h, low]], [-out])]
	if go.begins_with("l_"):
		var y1 := float(P[1].y)
		var e: Vector2 = P[1].top
		return [side.call(true, [[top + al * h, y], [e + al * h, y1], [foot_ - out * h, low]], [al, -out]),
			side.call(true, [[top - al * h, y], [e - al * h, y1], [e - al * h + o2, y1], [e + al * h + o2, y1], [foot_ + out * h, low]], [-al, -al, out, out])]
	var y2 := float(P[2].y)
	var a: Vector2 = P[1].top                                       # (the U: along the edge, across a landing, and back beside itself)
	var e2 := a + al * float(P[1].long)
	var b: Vector2 = P[3].top
	return [side.call(true, [[top - al * h, y], [top - al * h + o2, y], [a + out * h, y], [e2 + out * h, y2]], [-al, out, out]),
		side.call(false, [[a - out * h, y], [e2 - out * h, y2], [e2 - out * h + al * h * 2.0, y2]], [-out, -out]),
		side.call(true, [[e2 - out * h + al * h * 2.0, y2], [b + out * h + al * h * 2.0, y2], [b + out * h, y2], [foot_ + out * h, low]], [al, out, out])]
