class_name DoorSteps
extends RefCounted
## X1 and X2 (25 Dec 2026): how somebody gets from the lane up to a house door. The sums only; scripts/door_steps_view.gd draws
## them. Numbers and what they mean: data/door_steps.json. A door is one of these:
##   level      its floor is no more than a hand over the lane: a threshold, as before
##   low        up to 0.62 m: one to three rows of worn slabs that face the lane and go round both ends (X2)
##   plain      higher: the flight of stairs along the wall as before
##   rail       the same with slabs on a solid stone side and an iron rail (X1)
##   threshold  a door on an upper floor, or off a bank, with nothing to climb
## Which of plain and rail a house has comes from its own seed; and a door of an approved house keeps the way up it was given (`kept` below,
## saved with the game), so neither its kind nor the way it goes down ever changes.
##
## A door here is a Dictionary: at (its middle at the foot of the wall), dir (along the wall), out (away from the wall), fy (its floor),
## drop (how far the lane lies below), upf (the floor it is on, 0 = the ground floor), seed, key (a number of its own), u0 and u1 (where its
## wall begins and ends, along dir from the door), half (half the doorway). `pave` gives the height of the paving at a spot.

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/door_steps.json"))


## Whether anything here is on (Test tools: "Stairs with a rail", "Low step at doors").
static func on() -> bool:
	return StoneRun.on("stairs") or StoneRun.on("lowstep")


## Which way up a door has, by its height over the lane alone. rails, lows = the two switches.
static func kind_of(seed: int, drop: float, upf := 0, rails := true, lows := true) -> String:
	ready()
	if lows:                                                     # (whatever floor the door is on: Adam wants none of the old blocks left)
		if drop < float(cfg.level_below):
			return "level" if upf == 0 else "threshold"
		if drop <= float(cfg.low_up_to):
			return "low"
	elif drop < float(_from()):
		return "level" if upf == 0 else "threshold"
	var R: Dictionary = cfg.rail
	if not rails or drop < float(R.from):
		return "plain"
	return "rail" if drop > float(R.always) or picked(seed) < float(R.share) else "plain"


## The house's own number from 0 to 1 that says plain or rail.
static func picked(seed: int) -> float:
	return float(absi(hash([seed, "stairs"])) % 10007) / 10007.0


## The flight's own numbers: the plain stairs' (plots.json hill.steps), which came first.
static var flight_cfg := {}
static func T() -> Dictionary:
	if flight_cfg.is_empty():
		flight_cfg = (JSON.parse_string(FileAccess.get_file_as_string("res://data/plots.json")) as Dictionary).hill.steps
	return flight_cfg


static func _from() -> float:
	return float(T().from)


# ---------------------------------------------------------------- X2: the low step

## The rows of a low step, from the door down: [{"y" (its top, under the door's floor), "front" (how far out it comes), "half", "rise"}].
## n = how many rows (0 = as many as the height asks for), way = which of `tight` (-1 = the usual size).
static func rows(drop: float, n := 0, way := -1, half := 0.0) -> Array:
	ready()
	var L: Dictionary = cfg.low
	var size: Array = [L.first, L.tread, L.wider] if way < 0 else L.tight[way]
	if n <= 0:
		n = clampi(ceili(drop / float(L.riser) - 0.001), 1, int(L.most))
	var rise := maxf(drop, 0.03) / n
	var h0 := maxf(float(L.half), half + 0.14) if way < 1 else maxf(half + 0.1, float(L.half) - 0.1 * way)
	var out := []
	for k in n:
		out.append({"y": k * rise, "front": float(size[0]) + float(size[1]) * k, "half": h0 + float(size[2]) * k, "rise": rise})
	return out


# ---------------------------------------------------------------- X1: the flight along the wall

## The parts of a flight from the door down, one way along the wall: [{"u" (its middle, along dir), "wide", "y" (its top), "g" (the ground at it)}],
## the landing first. "ok" = it reaches the ground within the steps there may be. sgn = which way, riser = how high a step is.
static func flight(D: Dictionary, sgn: float, landing: float, riser: float, pave: Callable) -> Dictionary:
	var C := T()
	var deep := float(C.depth)
	var tread := float(C.tread)
	var parts := [{"u": 0.0, "wide": landing, "y": float(D.fy), "g": pave.call((D.at as Vector2) + (D.out as Vector2) * (deep + 0.3))}]
	var top := float(D.fy)
	for i in int(C.max_steps):
		top -= float(D.drop) / ceilf(float(D.drop) / riser) if i == 0 else riser
		var u := sgn * (landing * 0.5 + tread * (i + 0.5))
		var g: float = pave.call((D.at as Vector2) + (D.dir as Vector2) * u + (D.out as Vector2) * (deep + 0.3))
		if top <= g + 0.03:
			return {"ok": true, "parts": parts, "sgn": sgn, "landing": landing, "riser": riser}
		parts.append({"u": u, "wide": tread, "y": top, "g": g})
	return {"ok": false, "parts": parts, "sgn": sgn, "landing": landing, "riser": riser}


## How far a flight stands out from the wall, its slabs' edge included: the usual, or less where the middle of a lane is near. Felt from the wall
## outwards, so a lane that runs close along the wall, under where the steps would stand, is found too.
static func deep_of(D: Dictionary, S: Dictionary, lane: Callable) -> float:
	var usual := float(T().depth) + float(cfg.stairs.proud)
	var deep := usual
	var free := float(cfg.room.lane_free) * 0.5
	var o: Vector2 = D.out
	for p in S.parts:
		for e: float in [-0.5, 0.0, 0.5]:
			var q: Vector2 = (D.at as Vector2) + (D.dir as Vector2) * (float(p.u) + float(p.wide) * e)
			var z := 0.0
			while z < deep:
				var on := float(lane.call(q + o * z)) - free
				if on <= 0.005:
					deep = z
					break
				z += on
	return maxf(deep, float(cfg.stairs.narrowest))


# ---------------------------------------------------------------- what takes up room

## A block standing on the ground: c (its middle), d (along it), hx and hz (half its size along and across), y0 and y1, what it is.
static func box(c: Vector2, d: Vector2, hx: float, hz: float, y0: float, y1: float, what := "") -> Dictionary:
	return {"c": c, "d": d, "hx": hx, "hz": hz, "y0": y0, "y1": y1, "what": what}


## How far two blocks run into each other (0 = they do not).
static func into(a: Dictionary, b: Dictionary) -> float:
	var up := minf(float(a.y1), float(b.y1)) - maxf(float(a.y0), float(b.y0))
	if up <= 0.02:
		return 0.0
	var by: Vector2 = (b.c as Vector2) - (a.c as Vector2)
	var least := up
	for ax: Vector2 in [a.d, (a.d as Vector2).orthogonal(), b.d, (b.d as Vector2).orthogonal()]:
		var ra := absf((a.d as Vector2).dot(ax)) * float(a.hx) + absf((a.d as Vector2).orthogonal().dot(ax)) * float(a.hz)
		var rb := absf((b.d as Vector2).dot(ax)) * float(b.hx) + absf((b.d as Vector2).orthogonal().dot(ax)) * float(b.hz)
		var o := ra + rb - absf(by.dot(ax))
		if o <= 0.02:
			return 0.0
		least = minf(least, o)
	return least


## The blocks of a finished way up, its rail too ("rail" as what).
static func blocks(D: Dictionary, S: Dictionary) -> Array:
	var out := []
	var at: Vector2 = D.at
	var o: Vector2 = D.out
	if S.kind == "low":
		for r in S.rows:
			var f := float(r.front)
			out.append(box(at + o * f * 0.5, D.dir, float(r.half), f * 0.5, float(S.foot), float(D.fy) - float(r.y), "step"))
	elif S.kind in ["plain", "rail"]:
		var deep := float(S.deep)
		for p in S.parts:
			out.append(box(at + (D.dir as Vector2) * float(p.u) + o * deep * 0.5, D.dir, float(p.wide) * 0.5, deep * 0.5, float(p.g) - 0.1, float(p.y), "step"))
		if S.kind == "rail":
			var z := float(S.deep) - float(cfg.stairs.proud) - float(cfg.rail.in_from_edge)
			for p in S.parts:
				out.append(box(at + (D.dir as Vector2) * float(p.u) + o * z, D.dir, float(p.wide) * 0.5, 0.02, float(p.y), float(p.y) + float(cfg.rail.top) + 0.1, "rail"))
			var u := -float(S.sgn) * (float(S.parts[0].wide) * 0.5 - 0.04)
			out.append(box(at + (D.dir as Vector2) * u + o * (z + float(cfg.rail.end_from_wall)) * 0.5, D.dir, 0.02, (z - float(cfg.rail.end_from_wall)) * 0.5, float(D.fy), float(D.fy) + float(cfg.rail.top), "rail"))
	return out


## Those of the things that a way up could reach at all: no further along the wall than `along`, no further out than `out`.
static func within(D: Dictionary, things: Array, along: float, out: float) -> Array:
	var got := []
	var at: Vector2 = D.at
	var d: Vector2 = D.dir
	var o: Vector2 = D.out
	for t in things:
		var v: Vector2 = t.c - at
		var r: float = t.hx + t.hz
		var z := v.dot(o)
		if absf(v.dot(d)) < along + r and z < out + r and z > -r:
			got.append(t)
	return got


## How much a way up is in the way: the sum over what it runs into, each by its weight. things = blocks with `what` out of cfg.room.weights.
## lane = the distance from a spot to the middle of the nearest lane.
## enough = no need to add up further than this: something better is known already.
static func trouble(D: Dictionary, S: Dictionary, things: Array, lane: Callable, enough := INF) -> float:
	var W: Dictionary = cfg.room.weights
	var bad := 0.0
	for b in blocks(D, S):
		if b.what == "step":
			bad += float(W.lane) * lane_in(b, D.out, lane)
		if bad >= enough:
			return bad
		var c: Vector2 = b.c
		var r: float = b.hx + b.hz
		for t in things:
			var far: float = r + t.hx + t.hz
			if c.distance_squared_to(t.c) > far * far:
				continue
			var q := into(b, t)
			if q > 0.0:
				bad += float(W[t.what]) * (0.2 + q)
	if S.kind != "low" and not bool(S.get("ok", true)):
		bad += float(W.lane) * 2.0                                 # (it does not come down to the lane)
	return bad


## How much of the middle of a lane that is kept free a block takes up, in metres: over its whole depth from the wall to its edge, not only at the
## edge (a lane may run right under it). 0 = none.
static func lane_in(b: Dictionary, out: Vector2, lane: Callable) -> float:
	var free := float(cfg.room.lane_free) * 0.5 - 0.01
	var deep := float(b.hz) * 2.0
	var worst := 0.0
	for s: float in [-1.0, 0.0, 1.0]:
		var p: Vector2 = (b.c as Vector2) + out * float(b.hz) + (b.d as Vector2) * float(b.hx) * s
		var taken := 0.0
		var z := 0.0                                                 # from the edge back to the wall; where the lane is far off, in one go
		while z < deep:
			var over := free - float(lane.call(p - out * z))
			if over > 0.0:
				taken += minf(minf(maxf(over, 0.05), 0.15), deep - z)
				z += minf(maxf(over, 0.05), 0.15)
			else:
				z += maxf(-over, 0.05)
		worst = maxf(worst, taken)
	return worst


# ---------------------------------------------------------------- choosing

## The way up of one door. things = the blocks near it that are in the way (other doors, drainpipes, windows, neighbours' walls and steps).
## The usual one if it fits, else what cfg.room says, in that order; and if nothing fits, what is least in the way.
static func fit(D: Dictionary, kind: String, things: Array, pave: Callable, lane: Callable) -> Dictionary:
	ready()
	if kind == "low":
		return _fit_low(D, things, pave, lane)
	var C := T()
	var riser := float(C.riser)
	var usual := float(C.landing)
	var both := [flight(D, 1.0, usual, riser, pave), flight(D, -1.0, usual, riser, pave)]
	var first := 1.0                                             # the way down is chosen as it always was: the shorter flight
	if not both[0].ok or (both[1].ok and (both[1].parts as Array).size() < (both[0].parts as Array).size()):
		first = -1.0
	if not both[0].ok and not both[1].ok:
		first = 1.0
	var tries := []
	var short := maxf(float(cfg.stairs.short_landing), 2.0 * float(D.half) + 0.06)
	for r: float in [riser, float(cfg.stairs.steep_riser)]:
		for k in ([kind, "plain"] if kind == "rail" and float(D.drop) <= float(cfg.rail.always) else [kind]):
			for l: float in [usual, short]:
				for s: float in [first, -first]:
					tries.append([k, l, s, r])
	var best := {}
	var near := within(D, things, float(C.landing) * 0.5 + float(C.tread) * (maxi((both[0].parts as Array).size(), (both[1].parts as Array).size()) + 2.0), 1.2)
	for slim in [false, true]:                                    # (where nothing fits, all of it once more, as narrow as stairs may be)
		for t in tries:
			var S := flight(D, t[2], t[1], t[3], pave)
			S["kind"] = t[0]
			S["slim"] = slim
			S["deep"] = float(cfg.stairs.narrowest) if slim else deep_of(D, S, lane)
			S["bad"] = trouble(D, S, near, lane, INF if best.is_empty() else float(best.bad))
			if best.is_empty() or float(S.bad) < float(best.bad) - 0.001:
				best = S
			if float(best.bad) <= 0.0:
				return best
	return best


static func _fit_low(D: Dictionary, things: Array, pave: Callable, lane: Callable) -> Dictionary:
	var L: Dictionary = cfg.low
	var most := rows(float(D.drop)).size()
	var best := {}
	var near := within(D, things, 2.0, 1.4)
	for n in range(most, 0, -1):
		if n < most and float(D.drop) / n > float(L.high_riser):
			break
		for way in range(-1, (L.tight as Array).size()):
			var S := {"kind": "low", "rows": rows(float(D.drop), n, way, float(D.half)), "n": n, "way": way}
			S["foot"] = foot(D, S.rows, pave)
			S["bad"] = trouble(D, S, near, lane)
			if best.is_empty() or float(S.bad) < float(best.bad) - 0.001:
				best = S
			if float(best.bad) <= 0.0:
				return best
	return best


## Where the lowest row of a low step stands: under the lowest paving along its front and round its ends.
static func foot(D: Dictionary, list: Array, pave: Callable) -> float:
	var r: Dictionary = list[-1]
	var low := INF
	for z: float in [0.3, 1.0]:
		for u: float in [-1.0, 0.0, 1.0]:
			low = minf(low, pave.call((D.at as Vector2) + (D.dir as Vector2) * u * float(r.half) + (D.out as Vector2) * (float(r.front) + 0.05) * z))
	return minf(low - float(cfg.low.under), float(D.fy) - float(r.y) - 0.14)


# ---------------------------------------------------------------- what was chosen stays

## The way up each door of an approved house was given: the house's own id -> [[how the door stood, what was chosen], ...]. Saved with the game.
## A neighbour who builds later finds it there and keeps clear of it; it is chosen again only when the door itself, the paving before it or its lane changes.
static var kept := {}


static func reset() -> void:
	kept = {}


## How a door stands: all that may make it choose again.
static func stood(D: Dictionary, pave: Callable, lane: Callable) -> PackedFloat32Array:
	var at: Vector2 = D.at
	var o: Vector2 = D.out
	var got := PackedFloat32Array([at.x, at.y, D.upf, o.x, o.y, D.half, D.fy, D.drop])
	for u: float in [-3.0, -1.5, 1.5, 3.0]:
		got.append(pave.call(at + (D.dir as Vector2) * u + o))
	for u: float in [-2.0, 0.0, 2.0]:
		got.append(minf(3.0, lane.call(at + (D.dir as Vector2) * u + o * 0.5)))
	return got


## The way up this door has kept, worked out again from what was chosen, or {} if it has none or something about the door has changed.
static func again(id: String, D: Dictionary, now: PackedFloat32Array, pave: Callable, lane: Callable) -> Dictionary:
	var near := float(cfg.room.same_within)
	for e in kept.get(id, []):
		var was: PackedFloat32Array = e[0]
		var same := was.size() == now.size() and (str(e[1].kind) == "low") == (str(D.kind) == "low")
		for i in was.size():
			same = same and absf(was[i] - now[i]) <= near
		if not same:
			continue
		if e[1].kind == "low":
			var L := {"kind": "low", "rows": rows(float(D.drop), int(e[1].n), int(e[1].way), float(D.half)), "n": int(e[1].n), "way": int(e[1].way), "bad": 0.0}
			L["foot"] = foot(D, L.rows, pave)
			return L
		var S := flight(D, float(e[1].sgn), float(e[1].landing), float(e[1].riser), pave)
		if not bool(S.ok) and bool(e[1].ok):
			continue
		S["kind"] = str(e[1].kind)
		S["slim"] = bool(e[1].slim)
		S["deep"] = float(cfg.stairs.narrowest) if S.slim else deep_of(D, S, lane)
		S["bad"] = 0.0
		return S
	return {}


## Keep what this door was given.
static func keep(id: String, D: Dictionary, now: PackedFloat32Array, S: Dictionary) -> void:
	var list: Array = kept.get(id, []).filter(func(e): return Vector2(e[0][0], e[0][1]).distance_to(D.at) > 0.3 or int(e[0][2]) != int(D.upf))
	list.append([now, {"kind": "low", "n": S.n, "way": S.way} if S.kind == "low" else {"kind": S.kind, "sgn": S.sgn, "landing": S.landing, "riser": S.riser, "slim": S.slim, "ok": S.ok}])
	kept[id] = list


# ---------------------------------------------------------------- walking on them

## The height somebody stands at on a way up, or -INF beside it.
static func height(D: Dictionary, S: Dictionary, p: Vector2) -> float:
	var v := p - (D.at as Vector2)
	var z := v.dot(D.out)
	var u := v.dot(D.dir)
	if z < -0.5 or z > 1.3:
		return -INF
	if S.kind == "low":
		for r in S.rows:
			if absf(u) <= float(r.half) and z <= float(r.front):
				return float(D.fy) - float(r.y)
	elif S.kind in ["plain", "rail"] and z <= float(S.deep) + 0.05:
		for q in S.parts:
			if absf(u - float(q.u)) <= float(q.wide) * 0.5 + 0.001:
				return float(q.y)
	return -INF


## The way from a door down to the lane, as somebody walks it.
static func way(D: Dictionary, S: Dictionary) -> PackedVector2Array:
	var at: Vector2 = D.at
	var o: Vector2 = D.out
	if S.kind == "low":
		return PackedVector2Array([at - o * 0.05, at + o * (float((S.rows[-1] as Dictionary).front) + 0.3)])
	var mid := float(S.deep) * 0.5
	var last: Dictionary = S.parts[-1]
	var down := (D.dir as Vector2) * float(S.sgn)
	if (S.parts as Array).size() < 2:
		return PackedVector2Array([at - o * 0.05, at + o * (float(S.deep) + 0.3)])
	var foot := at + (D.dir as Vector2) * float(last.u) + down * (float(last.wide) * 0.5 + 0.35)
	return PackedVector2Array([at - o * 0.05, at + o * mid, foot + o * mid, foot + o * (float(S.deep) + 0.35)])   # (and out into the lane: whoever turns back goes past his own stairs, not through them)


## Somebody's way that begins at a house's front, made to begin at its door and go down its steps. Drawing only: how long the way is taken to be, and so
## every hour, stays as it was; they only walk the first metres a little faster. path, cum = the way and how far along each of its points is.
static func from_door(steps: PackedVector2Array, path: PackedVector2Array, cum: PackedFloat32Array) -> Dictionary:
	var end := steps[-1]
	var far := cum[cum.size() - 1]
	var j := 1                                                   # where the way passes nearest the foot of the steps
	for i in range(1, path.size()):
		if cum[i] > far * 0.5 + 0.01 or cum[i] > 14.0:
			break
		if path[i].distance_squared_to(end) < path[j].distance_squared_to(end):
			j = i
	var pts := PackedVector2Array(steps)
	var at := PackedFloat32Array([0.0])
	for i in range(1, pts.size()):
		at.append(at[i - 1] + pts[i].distance_to(pts[i - 1]))
	var k := j                                                   # and where it is joined: far enough on that nobody has to run
	var more := at[at.size() - 1] + end.distance_to(path[j]) - cum[j]
	while k < path.size() - 1 and cum[k] < far * 0.5 and cum[k] < absf(more) * 4.0:
		k += 1
	for i in range(mini(j + 1, k), k + 1):
		pts.append(path[i])
		at.append(at[at.size() - 1] + pts[-1].distance_to(pts[pts.size() - 2]))
	var by := cum[k] / maxf(at[at.size() - 1], 0.01)
	var out := PackedVector2Array()
	var oc := PackedFloat32Array()
	for i in pts.size():                                          # a point at least every half metre, so that heights and walls along it are felt
		var n := maxi(1, ceili(pts[i].distance_to(pts[i - 1]) / 0.5)) if i > 0 else 1
		for q in range(1, n + 1):
			if i == 0:
				out.append(pts[0])
				oc.append(0.0)
			elif pts[i].distance_to(pts[i - 1]) > 0.001:
				out.append(pts[i - 1].lerp(pts[i], float(q) / n))
				oc.append(lerpf(at[i - 1], at[i], float(q) / n) * by)
	for i in range(k + 1, path.size()):
		out.append(path[i])
		oc.append(cum[i])
	return {"path": out, "cum": oc}


## The same at whichever ends of the way there are steps: ways = {the middle of a house's front: way()}. {} when there are none.
## a, b = where the way began and ended before it was led past other doors' steps (past(), below), if it was.
static func bend(path: PackedVector2Array, cum: PackedFloat32Array, ways: Dictionary, a := Vector2.INF, b := Vector2.INF) -> Dictionary:
	if path.size() < 2:
		return {}
	var got := {}
	if a == Vector2.INF:
		a = path[0]
	if b == Vector2.INF:
		b = path[path.size() - 1]
	if ways.has(a):
		got = from_door(ways[a], path, cum)
	if ways.has(b):
		var p: PackedVector2Array = (got.path if not got.is_empty() else path).duplicate()
		var c: PackedFloat32Array = got.cum if not got.is_empty() else cum
		var far := c[c.size() - 1]
		var back := PackedFloat32Array()
		for i in range(c.size() - 1, -1, -1):
			back.append(far - c[i])
		p.reverse()
		var g := from_door(ways[b], p, back)
		var fp: PackedVector2Array = g.path
		var fc := PackedFloat32Array()
		for i in range((g.cum as PackedFloat32Array).size() - 1, -1, -1):
			fc.append(far - g.cum[i])
		fp.reverse()
		got = {"path": fp, "cum": fc}
	return got


## The ground a way up covers: {"at", "dir", "out" as the door's, "u0", "u1" (from where to where along the wall), "z" (how far out)}.
static func footprint(D: Dictionary, S: Dictionary) -> Dictionary:
	var u0 := INF
	var u1 := -INF
	var z := 0.0
	for b in blocks(D, S):
		var u: float = ((b.c as Vector2) - (D.at as Vector2)).dot(D.dir)
		u0 = minf(u0, u - float(b.hx))
		u1 = maxf(u1, u + float(b.hx))
		z = maxf(z, ((b.c as Vector2) - (D.at as Vector2)).dot(D.out) + float(b.hz))
	return {"at": D.at, "dir": D.dir, "out": D.out, "u0": u0, "u1": u1, "z": z}


## Is this spot on the ground that steps cover, or nearer to it than r?
static func _on_print(F: Dictionary, p: Vector2, r: float) -> bool:
	var v := p - (F.at as Vector2)
	var u := v.dot(F.dir)
	return u > float(F.u0) - r and u < float(F.u1) + r and v.dot(F.out) > -0.6 and v.dot(F.out) < float(F.z) + r


## Somebody's way past the steps at other people's doors: round them, not through the stone. Drawing only: how far along the way each place is, and so
## every hour, stays as it was. prints(p) = the footprints near a spot; half = how much room he needs beside him; free(p, r) = is there room of r
## round this spot between the houses? {} when no steps are in the way.
static func past(path: PackedVector2Array, cum: PackedFloat32Array, prints: Callable, half: float, free: Callable) -> Dictionary:
	var every := float(cfg.room.past_every)
	var ramp := float(cfg.room.past_ramp)
	var pts := PackedVector2Array()
	var at := PackedFloat32Array()
	var by := PackedVector2Array()                               # how far each point has to step aside, and which way
	var any := false
	for i in path.size():
		var n := 1
		var near := i > 0 and not ((prints.call(path[i]) as Array).is_empty() and (prints.call(path[i - 1]) as Array).is_empty())
		if near:                                                     # (only by the steps are there more points than the way has itself)
			n = maxi(1, ceili(path[i].distance_to(path[i - 1]) / every))
		for k in range(1, n + 1):
			var p := path[i] if k == n else path[i - 1].lerp(path[i], float(k) / n)
			var side := Vector2.ZERO
			for F in prints.call(p):
				var v: Vector2 = p - (F.at as Vector2)
				var u := v.dot(F.dir)
				var z := v.dot(F.out)
				if u < float(F.u0) - half or u > float(F.u1) + half or z < -0.6 or z >= float(F.z) + half:
					continue
				var got := float(F.z) + half - z
				for r: float in [half, half * 0.7, half * 0.4]:        # a narrow place: nearer to the steps, so as not to brush the wall across
					got = float(F.z) + r - z
					var q := p + (F.out as Vector2) * got
					if free.call(q, r) and not (prints.call(q) as Array).any(func(E): return E != F and _on_print(E, q, r * 0.95)):   # (nor into the steps across the lane)
						break
				if got > side.length():
					side = (F.out as Vector2) * got
			any = any or side != Vector2.ZERO
			pts.append(p)
			at.append(cum[i] if k == n else lerpf(cum[i - 1], cum[i], float(k) / n))
			by.append(side)
	if not any:
		return {}
	for turn in 2:                                               # begin to step aside a little before, and come back a little after
		for i0 in range(1, pts.size()):
			var i := i0 if turn == 0 else pts.size() - 1 - i0
			var j := i - 1 if turn == 0 else i + 1
			var left := by[j].length() - pts[i].distance_to(pts[j]) * ramp
			if left > by[i].length():
				by[i] = by[j].normalized() * left
	for i in pts.size():
		pts[i] += by[i]
	return {"path": pts, "cum": at}
