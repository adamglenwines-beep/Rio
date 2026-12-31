extends RefCounted
## ST3 (29 Dec 2026, Adam: "for them to potentially be spiral stairs, spiral stone staircases ... more so for looks"): stairs that wind round a stone post. Rules only (the stones:
## scripts/round_stone.gd; numbers: data/stairs.json `shape.round`). Two of the ways to go in scripts/stair_shape.gd: "spiral_left" and "spiral_right", as one goes down.
##
## From the edge one steps on to a level landing beside the post, and from there down and round, first along the edge, then away from it. How far round follows from the height: every step
## turns by the same angle, near the one at which somebody can just walk upright under the steps a whole turn higher; it is widened or narrowed a little until the foot does not face the wall.
##
## What it is on the ground is a flight F like the others (Shape: "parts", "pts", "ys"), with "round" beside it:
##   {"c" the middle, "r0" the post, "r1" the outer edge, "rw" where one walks, "u" the way from the middle to where the steps begin, "al" the way they set off, "da" how far one step turns
##    (radians), "n" steps, "y" the height at the head, "rise", "land" [spot on the edge, half its width, how deep], "hang": the steps up to this one have free air under them, "air": and the landing}.
## Its strips are the landing, the round ground (four strips that make an eight-sided figure together) and the last step out to the open ground.

const HALF := 0.3827                        # sine and cosine of an eighth of half a turn: an eight-sided figure out of four strips
const LONG := 0.9239


## The spirals that stand: slower to walk than a straight flight, so each metre on them counts for more (`metre`), when people choose their way, in how long a trip takes, and for the eye.
## Written down by StairsTool.lanes(), which every walking map asks. [[its middle, its outer edge], ...]
static var standing := []


static func forget() -> void:
	standing = []


## How much a metre from a to b counts.
static func metre(a: Vector2, b: Vector2) -> float:
	if standing.is_empty():
		return 1.0
	var mid := (a + b) * 0.5
	for s in standing:
		if (s[0] as Vector2).distance_to(mid) < float(s[1]):
			return float(C().metre)
	return 1.0


static func is_one(go: String) -> bool:
	return go.begins_with("spiral")


static func C() -> Dictionary:
	var Own := preload("res://scripts/own_stairs.gd")
	Own.ready()
	return Own.cfg.shape.round


## A spot of it: so far round from where the steps begin, so far from the middle.
static func at(R: Dictionary, a: float, r: float) -> Vector2:
	return (R.c as Vector2) + dir(R, a) * r


static func dir(R: Dictionary, a: float) -> Vector2:
	return (R.u as Vector2) * cos(a) + (R.al as Vector2) * sin(a)


## The way one goes there, down the steps.
static func on(R: Dictionary, a: float) -> Vector2:
	return (R.al as Vector2) * cos(a) - (R.u as Vector2) * sin(a)


## The heights one can stand at on this spot, from the highest down: more than one where the steps pass over each other. [] = beside them, or in the post.
static func levels(R: Dictionary, p: Vector2) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var d := p - (R.c as Vector2)
	var far := d.length()
	if far > float(R.r1) + 0.02 or far < float(R.r0) * 0.5:
		return out
	var a := fposmod(atan2(d.dot(R.al), d.dot(R.u)), TAU)
	while a < int(R.n) * float(R.da):
		out.append(float(R.y) - (floorf(a / float(R.da)) + 1.0) * float(R.rise) + 0.05)
		a += TAU
	return out


## The lowest of its steps there, for the hill that is cut away over it; far up beside it.
static func under(R: Dictionary, p: Vector2) -> float:
	var all := levels(R, p)
	return all[-1] - 0.05 if not all.is_empty() else 1.0e6


## How thick a step is that hangs free (StoneWall.step makes its blocks so).
static func thick(rise: float) -> float:
	return rise + 0.14


static func on_landing(R: Dictionary, p: Vector2) -> bool:
	var d := p - (R.land[0] as Vector2)
	var o := -d.dot(R.u)
	return o > -0.1 and o < float(R.land[2]) and absf(d.dot(R.al)) < float(R.land[1]) + 0.02


## The height somebody who comes from `last` has here: he stays on the turn he is on. NAN = this spot is not on it. ground = Callable(spot) -> what lies under it all.
static func height(R: Dictionary, p: Vector2, last: float, ground: Callable) -> float:
	var all := levels(R, p)
	if on_landing(R, p):
		all.append(float(R.y) + 0.05)
	if all.is_empty():
		return NAN
	var g: float = ground.call(p)
	if Array(all).min() > g + float(C().stand):                     # (free air under the lowest of them: one can stand on the ground there)
		all.append(g)
	var best := all[0]
	for y in all:
		if is_nan(last):
			best = maxf(best, y)
		elif absf(y - last) < absf(best - last):
			best = y
	return best


## The flight from `top` on an edge; out = the way out there, y = the height of the edge, S as StairsTool.sizes gives it. {"why"} where it does not fit.
static func make(top: Vector2, out: Vector2, y: float, go: String, S: Dictionary, land: Callable, hint := 0) -> Dictionary:
	var K := C()
	var wide := float(K.wide[S.wide])
	var r0 := float(K.post) * (1.0 if float(S.by) < 1.5 else 1.3)
	var rise := float(S.rise)
	var al := out.orthogonal() * (1.0 if go.ends_with("right") else -1.0)      # (who sets off to his left and then goes away from the wall turns to the right)
	var over := float(K.head) + thick(rise) + rise
	var best := 360.0 / ceilf(over / rise)                             # (so many steps in one turn that there is room for a head under the upper ones)
	var bad := {"why": "flat"}
	var tries := []                                                    # [gap, degrees]
	var seen := {}                                                     # gap -> the ground round about, as far as it was looked at
	if hint > 0:                                                       # (as it was before)
		tries.append([hint / 1000, (hint % 1000) * 0.1])
	for g in K.gaps.size():
		for by: float in K.turns:
			tries.append([g, snappedf(best * by, 0.1)])
	for T: Array in tries:
		var gap := float(K.gaps[T[0]])
		var deg := float(T[1])
		var R := {"c": top + out * (gap + r0 + wide) + al * wide * 0.5, "r0": r0, "r1": r0 + wide, "rw": r0 + wide * float(K.walk), "u": -out, "al": al, "da": deg_to_rad(deg), "n": 0, "y": y, "rise": rise,
			"land": [top, wide * 0.5, gap + wide], "hang": 0}
		if float(R.rw) * float(R.da) < float(K.tread):      # (too little of each step to stand on)
			continue
		var F := _one(R, S, land, seen.get_or_add(T[0], {}))          # (first by the ground as the other tries found it, for a shape without room asks thousands of times; then exactly)
		if not F.has("why"):
			F = _one(R, S, land)
		if not F.has("why"):
			F["n1"] = int(T[0]) * 1000 + roundi(deg * 10.0)
			return F
		if bad.why == "flat" or F.why == "sea":
			bad = F
	return bad


## The ground so far round, at one of three distances from the middle: between two spots 10 degrees apart that are kept in `seen`.
static func _near(R: Dictionary, a: float, i: int, land: Callable, seen: Dictionary) -> float:
	const BY := TAU / 36.0
	var k := floorf(a / BY)
	var g := [0.0, 0.0]
	for j in 2:
		var id := posmod(int(k) + j, 36) * 3 + i
		if not seen.has(id):
			seen[id] = float(land.call(at(R, (k + j) * BY, [float(R.r0), float(R.rw), float(R.r1)][i])))
		g[j] = seen[id]
	return lerpf(g[0], g[1], a / BY - k)


## One try. seen = {}: by the ground nearly as it is (_near); without it, exactly.
static func _one(R: Dictionary, S: Dictionary, land: Callable, seen = null) -> Dictionary:
	var K := C()
	var y := float(R.y)
	var rise := float(R.rise)
	var da := float(R.da)
	var n := 0
	var low := 0.0
	for k in range(1, int(S.most) + 1):                               # down until it stands on the ground
		low = land.call(at(R, k * da, R.rw)) if seen == null else _near(R, k * da, 1, land, seen)
		if low >= y - k * rise - 0.02:
			n = k
			break
	if n == 0:
		return {"why": "sea" if low < 0.0 else "deep"}
	if n < int(K.least):
		return {"why": "flat"}
	R.n = n
	for k in range(1, n):                                              # does the hill stand in it, or lie too deep under it?
		for i in 3:
			var g: float = land.call(at(R, (k - 0.5) * da, [float(R.r0), float(R.rw), float(R.r1)][i])) if seen == null else _near(R, (k - 0.5) * da, i, land, seen)
			if g > y - k * rise + float(K.into):
				return {"why": "hill"}
			if g < y - k * rise - maxf(float(K.over), float(S.get("over", 0.0))):
				return {"why": "deep"}
	if seen == null or not seen.has("land"):                             # (the landing is the same in every try)
		for q: Vector2 in [Vector2(-0.8, 0.3), Vector2(0.8, 0.3), Vector2(-0.8, 0.95), Vector2(0.4, 0.95)]:
			if float(land.call((R.land[0] as Vector2) + (R.al as Vector2) * float(R.land[1]) * q.x - (R.u as Vector2) * float(R.land[2]) * q.y)) > y + 0.3:
				return {"why": "hill"}
		if seen != null:
			seen["land"] = true
	# where one steps off: out from under it on the level, and not into the wall
	var a := n * da
	var foot := at(R, a, R.rw)
	var way := on(R, a)
	var long := sqrt(maxf(0.0, pow(float(R.r1), 2.0) - pow(float(R.rw), 2.0))) + 0.12
	if (way.dot(R.u)) > 0.15 and (foot + way * (long + float(K.free)) - (R.land[0] as Vector2)).dot(-(R.u as Vector2)) < 0.3 + 0.8 * way.dot(R.u):      # (its last step looks at the wall)
		return {"why": "bend"}
	for d: float in [0.3, long * 0.5, long, long + float(K.free)]:
		for sd: float in [-0.3, 0.0, 0.3]:
			var g: float = land.call(foot + way * d + dir(R, a) * sd)
			if absf(g - low) > 0.2 + d * 0.33:
				return {"why": "hill" if g > low else "deep"}
	# room for a head, on the steps and on the way out
	for k in range(1, n + 1):
		for b: float in [(k - 1) * da + 0.02, k * da - 0.02]:
			if not _head(R, at(R, b, R.rw), y - k * rise):
				return {"why": "bend"}
	for i in 9:
		if not _head(R, foot + way * long * i / 8.0, low, 0.2):
			return {"why": "bend"}
	# which steps have free air under them: those over the lower turn and over the way out
	var far := a + deg_to_rad(float(K.out_under)) - TAU
	R.hang = clampi(ceili(far / da), 0, n)
	R["air"] = far > -1.0                                              # (and under the landing)
	return _whole(R, S, land, low, foot, way, long)


## Is there room for somebody who stands at p on the height h, under what lies over it?
static func _head(R: Dictionary, p: Vector2, h: float, less := 0.0) -> bool:
	var need := float(C().head) - less + thick(float(R.rise))
	for u in levels(R, p):
		if u - 0.05 > h + 0.7 and u - 0.05 < h + need:
			return false
	return not (on_landing(R, p) and float(R.y) > h + 0.7 and float(R.y) < h + need)


static func _whole(R: Dictionary, S: Dictionary, land: Callable, low: float, foot: Vector2, way: Vector2, long: float) -> Dictionary:
	var top: Vector2 = R.land[0]
	var out := -(R.u as Vector2)
	var y := float(R.y)
	var half := float(R.land[1])
	var part := func(p: Vector2, w: Vector2, l: float, h: float, a: float, b: float, n: int) -> Dictionary: return {"top": p, "way": w, "long": l, "half": h, "y": a, "low": b, "n": n}
	var P := [part.call(top, out, float(R.land[2]), half, y, y, 0)]
	var r := float(R.r1) * 1.03
	for i in 4:
		var d := out.rotated(i * PI * 0.25)
		P.append(part.call((R.c as Vector2) - d * r * LONG, d, r * LONG * 2.0, r * HALF, y, y, 0))
	P.append(part.call(foot, way, long, half * 0.9, low + float(R.rise), low, 1))
	var F := {"kind": "steps", "top": top, "way": out, "half": half, "long": float(R.land[2]), "n": int(R.n), "y": y, "low": low, "parts": P, "round": R, "sides": []}
	var deep := float(R.land[2]) + float(R.r0) - float(R.rw)
	var pts := [top - out * 0.9, top, top + out * deep, at(R, 0.0, R.rw)]
	var ys := [y, y, y, y]
	for k in range(1, int(R.n) + 1):
		pts.append(at(R, k * float(R.da), R.rw))
		ys.append(maxf(y - k * float(R.rise), low))
	for d: float in [long * 0.55, long + 0.3]:
		pts.append(foot + way * d)
		ys.append(land.call(pts[-1]))
	F["pts"] = pts
	F["ys"] = ys
	return F


## How far aside of the middle of the treads somebody may keep there. NAN = that spot is not on it.
static func aside(R: Dictionary, p: Vector2) -> float:
	if p.distance_to(R.c) > float(R.r1) + 0.3 and not on_landing(R, p):
		return NAN
	return maxf(0.0, minf(float(R.rw) - float(R.r0), float(R.r1) - float(R.rw)) - 0.3)


## How much ground it takes, in square metres: the round and what the landing takes beside it.
static func area(R: Dictionary) -> float:
	return PI * pow(float(R.r1), 2.0) + float(R.land[1]) * float(R.land[2])


## How often it goes round.
static func turns(R: Dictionary) -> float:
	return int(R.n) * float(R.da) / TAU
