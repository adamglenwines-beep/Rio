class_name BeachHaul
extends RefCounted
## P2 (26 Dec 2026): how a gozzo comes up a beach or a ramp in heaves, and goes down again. Rules only: nothing here draws. Numbers: data/beach_haul.json.
## The ground is a row of heights over the sea, straight down the way the boat goes: `G` = {"from": metres, "step": metres, "y": heights}, where 0 is the
## place where the boat's middle rests, + is towards the sea and - is inland. `d` = where the boat's middle is on that line. The bow points inland.

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/beach_haul.json"))


## Is it done this way (Test tools, "Pull the boats up"; off with --nohaul: the boat glides, as in v1.405)?
static func on() -> bool:
	ready()
	return StoneRun.on("beach_haul") and StoneRun.on("gozzo")


## Metres that a boat with this place on a beach (HarbourMaster) backs off, straight, before it turns.
static func backs(sp: Dictionary) -> float:
	ready()
	var a := float(sp.get("astern", -1.0))
	return a if a > 0.0 else float(cfg.glide.astern)


## How far out from its place on the beach a boat's course on the water begins (Mooring): where it floats free, and room to come in with some way on.
static func launch(beach: Dictionary, height := Callable()) -> float:
	if not on():
		return float(beach.launch)
	ready()
	return maxf(float(beach.launch), afloat(plan(ground(beach.at, beach.dir, height if height.is_valid() else func(p: Vector2) -> float: return PlotField.height(p.x, p.y)))))


## The heights along the way: at = where the boat rests, dir = out to sea, height = (Vector2) -> metres over the sea. Each is the middle of three, so that
## one stone does not make the boat jump.
static func ground(at: Vector2, dir: Vector2, height: Callable, from := -8.0, to := 18.0, step := 0.5) -> Dictionary:
	var raw := PackedFloat32Array()
	var n := int(round((to - from) / step)) + 1
	for i in n:
		raw.append(height.call(at + dir * (from + i * step)))
	var y := raw.duplicate()
	for i in range(1, n - 1):
		y[i] = (raw[i - 1] + 2.0 * raw[i] + raw[i + 1]) * 0.25
	return {"from": from, "step": step, "y": y}


static func high(G: Dictionary, d: float) -> float:
	var y: PackedFloat32Array = G.y
	var u := clampf((d - float(G.from)) / float(G.step), 0.0, y.size() - 1.001)
	return lerpf(y[int(u)], y[int(u) + 1], u - floorf(u))


## How the boat lies there: "y" = its waterline over the sea, "pitch" = radians its bow is up, "dry" = 0 afloat .. 1 the swell does not move it.
static func pose(G: Dictionary, d: float) -> Dictionary:
	ready()
	var B: Dictionary = cfg.boat
	var h := float(B.half)
	var bow := maxf(0.0, high(G, d - h) + float(B.keel))        # how far the ground lifts it there; afloat: not at all
	var stern := maxf(0.0, high(G, d + h) + float(B.keel))
	var y := (bow + stern) * 0.5
	var tilt := (bow - stern) / (2.0 * h)
	var up := 0.0
	for k in [-0.5, 0.0, 0.5]:                                  # and a hump under its middle lifts all of it
		up = maxf(up, high(G, d + k * h) + float(B.keel) - (y - tilt * k * h))
	y += up
	return {"y": y, "pitch": atan(tilt), "dry": clampf(y / float(B.dry), 0.0, 1.0)}


## The whole haul for this ground: "heaves" = how many, "touch" = where its middle is when the bow has run up, "astern" = the heave from which on the
## child can stand behind it (= heaves: never).
## rest: on a boat ramp, how far below its top the boat rests (0: a beach). There he walks to the winch before the heaves ("there", seconds) and back ("back"; "after" = as much of it as does not fit into the piece in which he takes the fish out).
## Y2 (26 Dec 2026): all = the seconds from the bow touching until the fish is out (Berthing: 20 on every beach, 16 on a ramp; below 0: no matter, each heave as long as it was
## made). They pull a little slower or quicker ("one", within data/beach_haul.json fits), and what is left over they stand and get their breath back between the heaves ("rests", seconds
## after each). Where even that is too short, on a very gentle beach, the boat runs up farther before it stops ("slid", metres), so that there are fewer heaves.
static func plan(G: Dictionary, rest := 0.0, all := NAN) -> Dictionary:
	ready()
	if is_nan(all):
		all = Berthing.seconds("ramp" if rest > 0.0 else "beach")
	var P := _plan(G, rest, 99)
	var n := int(P.heaves)
	if all > 0.0:
		var F: Dictionary = cfg.fits
		var pace := "pace_ramp" if rest > 0.0 else "pace"
		while int(P.heaves) > 1 and all - _besides(P) < int(P.heaves) * _one(P) * float(F[pace][0]) - 0.001:
			P = _plan(G, rest, int(P.heaves) - 1)
		var have := all - _besides(P)
		P["one"] = clampf(have / int(P.heaves), _one(P) * float(F[pace][0]), _one(P) * float(F[pace][1]))
		var over := maxf(0.0, have - int(P.heaves) * float(P.one))
		if over < 0.001:
			P.one = have / int(P.heaves)
		var sum := 0.0
		for i in int(P.heaves):
			P.rests.append(_rests(i, int(P.heaves)))
			sum += P.rests[i]
		for i in int(P.heaves):
			P.rests[i] *= over / sum
	P["slid"] = (n - int(P.heaves)) * float(cfg.heave.metres)
	return P


## How long a breather after one heave is beside the others: a longer one after every so many, a short one after the last.
static func _rests(i: int, n: int) -> float:
	var F: Dictionary = cfg.fits
	return float(F.last) if i == n - 1 else (float(F.long) if (i + 1) % int(F.every) == 0 else 1.0)


## Everything of the time on land coming home that is not heaves.
static func _besides(P: Dictionary) -> float:
	return float(cfg.times.over) + float(P.there) + float(P.after) + float(cfg.times.end)


static func _plan(G: Dictionary, rest: float, most: int) -> Dictionary:
	var ramp := rest > 0.0
	var L := float(cfg.heave.metres)
	var d := 0.0
	while d < 16.0 and high(G, d - float(cfg.boat.half)) + float(cfg.boat.keel) > float(cfg.boat.run_up):
		d += 0.1
	var n := clampi(int(round(d / L)), 1, most)
	var astern := n
	for i in range(n - 1, -1, -1):
		if high(G, (n - i) * L + float(cfg.child.behind)) < -float(cfg.child.knee):
			break
		astern = i
	var there := 0.0
	var back := 0.0
	if ramp:
		var W: Dictionary = cfg.winch
		there = _long(winch_way(Vector2(W.leaves[0], rest + n * L - float(W.leaves[1])), true)) / float(W.walks)
		back = _long(winch_way(Vector2(W.comes[0], rest - float(W.comes[1])), false)) / float(W.walks)
	return {"heaves": n, "touch": n * L, "astern": n if ramp else astern, "ramp": ramp, "there": there, "back": back, "after": maxf(0.0, back - float(cfg.times.end) + float(cfg.winch.last)),
		"one": float(cfg.winch.seconds if ramp else cfg.heave.beach), "rests": PackedFloat32Array(), "slid": 0.0}


## N13: the man walks off from `from` and is at `at`; the child still stands at `child`: he goes round it at arm's length (times.clear, or as near as he stood before).
static func round_child(at: Vector2, from: Vector2, child: Vector2) -> Vector2:
	var keep := minf(float(cfg.times.clear), from.distance_to(child))
	var d := at - child
	return at if d.length() >= keep or d.length() < 0.001 else child + d.normalized() * keep


## His way on a ramp between the boat (`b`, metres to the side of the ramp's middle and out from its top) and the winch, there or back, in small steps: round the
## end of the crank and not through the winch, and on his way back round the child, by the points in data/beach_haul.json (winch.there_by, back_by).
static func winch_way(b: Vector2, there: bool) -> PackedVector2Array:
	var s := RampWinch.stands()
	var by: Array = cfg.winch.there_by if there else cfg.winch.back_by
	var P := PackedVector2Array([b if there else Vector2(s.x, s.z)])
	for q in by:
		P.append(Vector2(q[0], q[1]))
	P.append(Vector2(s.x, s.z) if there else b)
	var out := PackedVector2Array()
	for i in P.size() - 1:
		var p0 := P[i - 1] if i > 0 else P[0] * 2.0 - P[1]
		var p3 := P[i + 2] if i + 2 < P.size() else P[-1] * 2.0 - P[-2]
		for k in 8:
			out.append(P[i].cubic_interpolate(P[i + 1], p0, p3, k / 8.0))
	out.append(P[-1])
	return out


## Where one of the two is on his way down to the boat, at second `t` of the morning (0 = the boat's time on land begins, before that they are still on their way; hold = when they
## begin to push): metres that are left of his way, `far` metres long, at `v` metres a second; at the end he slows down and stands. INF: he has not set out yet.
static func comes(t: float, hold: float, far: float, v: float, boy: bool) -> float:
	var T: Dictionary = cfg.times
	var r := hold - float(T.ready[1 if boy else 0]) - t           # seconds until he is there
	var e := float(T.slows)
	var left := 0.0 if r <= 0.0 else (v * r * r / (2.0 * e) if r < e else v * (r - e * 0.5))
	return left if left <= far else INF


## PAIR1: the two walk down together, never in one another: [metres to the side of the way (+ = as Movers counts it, its right), metres farther on along it] for one of them, `left` metres before the end of his way.
## to_boat: +1 the man, -1 the child: the side of the boat he will stand on. here, other: how far each has walked by now; room: how much room there is on his side of the way, and on the other's.
static func beside(to_boat: float, left: float, here: float, other: float, room: float, room_other: float) -> Array:
	var M: Dictionary = cfg.morning
	var k := smoothstep(float(M.parts[0]), float(M.parts[1]), left)
	var side := minf(float(M.beside), maxf(0.0, room))
	var apart := side + minf(float(M.beside), maxf(0.0, room_other))
	var on_ := 0.0
	if to_boat < 0.0 and apart < float(M.clear):                # (too narrow: the child walks before or behind him, whichever it is already)
		var is_ := here - other
		var want := sqrt(pow(float(M.clear), 2.0) - apart * apart)
		on_ = maxf(0.0, want - absf(is_)) * (1.0 if is_ > 0.0 else -1.0)
	return [to_boat * side * k, on_ * k]


## Seconds before the morning's time on land begins at which the first of them sets out.
static func sets_out(far: float, v: float) -> float:
	var T: Dictionary = cfg.times
	return maxf(0.0, far / v + float(T.slows) * 0.5 + maxf(float(T.ready[0]), float(T.ready[1])) - float(T.hold))


static func _long(p: PackedVector2Array) -> float:
	var n := 0.0
	for i in p.size() - 1:
		n += p[i].distance_to(p[i + 1])
	return n


## Seconds on land, coming home; or in the morning until they row.
static func seconds(P: Dictionary, morning := false) -> float:
	var T: Dictionary = cfg.times
	if morning:
		return int(P.heaves) * _one(P) + float(T.hold) + float(T.aboard)
	var s := int(P.heaves) * float(P.one) + _besides(P)
	for r: float in P.rests:
		s += r
	return s


## Seconds of one heave as the movement was made (on a ramp: one turn of the crank, winch.seconds); so it is in the morning.
static func _one(P: Dictionary) -> float:
	return float(cfg.winch.seconds if P.ramp else cfg.heave.beach)


## What they do `t` seconds after the bow touched (or, in the morning, after they came to the boat): {"part": "over" / "heave" / "end", in the morning "hold" /
## "heave" / "aboard", "t" = seconds into that part, "heave" = which one (0 = the first), "d" = where the boat's middle is, "moves" = is it moving,
## "even" (home, in a heave) = how many heaves are done if the boat came up evenly, for a game too fast to see each}.
static func at(P: Dictionary, t: float, morning := false) -> Dictionary:
	var T: Dictionary = cfg.times
	var L := float(cfg.heave.metres)
	var one := _one(P)
	var n := int(P.heaves)
	var before := float(T.hold) if morning else float(T.over) + float(P.there)
	var start := 0.0 if morning else n * L
	var way := 1.0 if morning else -1.0
	if not morning and t >= before:
		return _heaves(P, t - before)
	if t < before:
		return {"part": "hold" if morning else "over", "t": maxf(0.0, t), "heave": 0, "d": start, "moves": false}
	var i := int((t - before) / one)
	if i >= n:
		return {"part": "aboard", "t": t - before - n * one, "heave": n, "d": start + way * n * L, "moves": false}
	var u := (t - before) / one - i
	var g := gone(u)
	return {"part": "heave", "t": u * one, "heave": i, "d": start + way * (i + g) * L, "moves": g > 0.0 and g < 1.0}


## Y2: coming home, `t` seconds after the first heave began. In a breather they stand as at the end of a heave and sway a little; "t" is always in seconds of the movement as made.
static func _heaves(P: Dictionary, t: float) -> Dictionary:
	if P.ramp:
		return _winds(P, t)
	var n := int(P.heaves)
	var L := float(cfg.heave.metres)
	var from := 0.0
	var all := seconds(P) - _besides(P)
	for i in n:
		var r := float(P.rests[i]) if i < P.rests.size() else 0.0
		if t < from + float(P.one) + r:
			var u := (t - from) / float(P.one)
			if u > 1.0:                                              # breathing: whole breaths, so that he is back where he was as the next heave begins
				var x := (t - from - float(P.one)) / r
				u = 1.0 - float(cfg.fits.sways) * 0.5 * (1.0 - cos(TAU * x * maxf(1.0, roundf(r / float(cfg.fits.breath))))) * minf(1.0, r / float(cfg.fits.breath))
			var g := gone(u)
			return {"part": "heave", "t": u * _one(P), "heave": i, "d": (n - i - g) * L, "moves": g > 0.0 and g < 1.0, "even": t / all * n}
		from += float(P.one) + r
	return {"part": "end", "t": t - all - float(P.after), "heave": n, "d": 0.0, "moves": false}


## Y13 (26 Dec 2026, Adam: "make winching animation continuous instead of spurts, but slow winching so it takes same time overall"): on a boat ramp the boat comes up in one even pull, in
## the same time as the heaves and breathers took; it only gets going and stops gently. "heave" and "t" are the child's steps beside it (in_step), "went" = metres that the
## boat had gone in his movement since that step began: what is missing to the real boat his hands make up for (BeachHaulShow._figure), his feet stand.
static func _winds(P: Dictionary, t: float) -> Dictionary:
	var n := int(P.heaves)
	var L := float(cfg.heave.metres)
	var all := seconds(P) - _besides(P)
	if t >= all:
		return {"part": "end", "t": t - all - float(P.after), "heave": n, "d": 0.0, "moves": false}
	var e := minf(float(cfg.winch.eases), all * 0.4)
	var v := 1.0 / (all - e)
	var done := n * (v * t * t / (2.0 * e) if t < e else (v * (t - e * 0.5) if t < all - e else 1.0 - v * (all - t) * (all - t) / (2.0 * e)))
	var i := mini(int(done), n - 1)
	var u := in_step(done - i)
	return {"part": "heave", "t": u * _one(P), "heave": i, "d": (n - done) * L, "moves": true, "even": done, "went": gone(u) * L}


static var _steps := PackedFloat32Array()

## Y13: which moment of the finished movement of one heave (0 to 1 of its time) goes with a boat that has come `f` (0 to 1) of a heave's way at an even speed. While the boat of the
## movement goes, the two go together; the part in which that boat stands is played quicker, over winch.steps of the way.
static func in_step(f: float) -> float:
	const N := 200
	if _steps.is_empty():
		var S: Array = cfg.heave.pull
		var raw := PackedFloat32Array()
		for i in N:
			var s := 1.0 - pow(1.0 - (i + 0.5) / N, 1.0 / 1.6)      # gone() the other way round
			raw.append(lerpf(float(S[0]), float(S[1]), 0.5 - sin(asin(1.0 - 2.0 * s) / 3.0)))
		var half := maxi(1, int(round(float(cfg.winch.steps) * N * 0.5)))
		var even := PackedFloat32Array()
		for i in 2 * N + 1:                                       # over two heaves, so that the one that begins with 0 is among them
			var sum := 0.0
			for k in range(-half, half):
				sum += raw[posmod(i + k, N)] + floorf(float(i + k) / N)
			even.append(sum / (2 * half))
		var first := 0
		while even[first + 1] <= 0.0:
			first += 1
		var from := first + (0.0 - even[first]) / (even[first + 1] - even[first])
		for i in N + 1:
			var x := from + i
			_steps.append(clampf(lerpf(even[int(x)], even[int(x) + 1], x - int(x)), 0.0, 1.0))
	var y := clampf(f, 0.0, 1.0) * (_steps.size() - 1)
	var j := mini(int(y), _steps.size() - 2)
	return lerpf(_steps[j], _steps[j + 1], y - j)


## How much of a heave's way is behind the boat at `u` (0 to 1) of its time: off quickly, slowing to a stop. The movement in the workshop uses the same.
static func gone(u: float) -> float:
	var S: Array = cfg.heave.pull
	var v := clampf((u - float(S[0])) / (float(S[1]) - float(S[0])), 0.0, 1.0)
	return 1.0 - pow(1.0 - v * v * (3.0 - 2.0 * v), 1.6)


# ------------------------------------------------------------------ the whole time on land, with the last and first metres on the water

## How far out the boat's place on the water lies, where its course begins and ends (metres from where it rests).
static func afloat(P: Dictionary) -> float:
	return float(P.touch) + float(P.slid) + float(cfg.glide.metres)


## Seconds of the morning's time on land, until the boat is there and is rowed (FishTrips makes room for it). As it was before Y2, when coming home took as long.
static func whole(P: Dictionary) -> float:
	return maxf(int(P.heaves) * _one(P) + _besides(P) + float(cfg.glide.home), seconds(P, true) + float(cfg.glide.out))


## Y2: seconds coming home from there until they walk off with the fish: the last metres on the water, and what a berth on a beach or a ramp takes.
static func whole_home(P: Dictionary) -> float:
	return seconds(P) + float(cfg.glide.home)


## Where the boat's middle is, `t` seconds after its time on land began: coming home that is at its place on the water, the bow touches a little later;
## in the morning when they come to the boat. have = the seconds there are (whole() or whole_home(), or less on a short day: then all of it goes that much faster).
## gather = in the last seconds of its course the boat slows down, and in the first of the morning's it gathers way: it goes on
## meanwhile, so that it never stops on the water and starts again. (t below 0 coming home, and past `have` in the morning: how far it is by then.)
## Gives at()'s dictionary with "tau" = seconds since the bow touched (morning: since they came to the boat).
static func whole_at(P: Dictionary, t: float, have: float, gather: float, morning := false) -> Dictionary:
	ready()
	var need := whole(P) if morning else whole_home(P)
	t *= need / maxf(0.001, have)
	gather *= need / maxf(0.001, have)
	var land := seconds(P, morning)
	var X := float(cfg.glide.metres) + float(P.slid)
	if morning:
		var a := at(P, minf(t, land), true)
		a["tau"] = t
		if t > land:
			a.d = float(P.touch) + _way(t - land, need - land, gather, X, float(cfg.glide.shove))
			a.moves = true
			a.t = t - land + float(cfg.times.aboard)
		return a
	var glide := need - land
	if t < glide:
		return {"part": "come", "t": 0.0, "heave": 0, "d": afloat(P) - (X - _way(glide - t, glide, gather, X, float(cfg.glide.touches))), "moves": true, "tau": t - glide}
	var b := at(P, t - glide)
	b["tau"] = t - glide
	return b


## Metres gone after `t` seconds, starting at v0 metres a second: faster and faster for `T` seconds, then slower for `g`, when it has gone X.
static func _way(t: float, T: float, g: float, X: float, v0: float) -> float:
	var w := (X - T * v0 * 0.5) / ((g + T) * 0.5)
	if w < v0:
		v0 = X / (T + g * 0.5)
		w = v0
	if t < T:
		return v0 * t + (w - v0) * t * t / (2.0 * T)
	var r := minf(t - T, g)
	return (v0 + w) * 0.5 * T + w * r - w * r * r / (2.0 * maxf(0.001, g))


## Which piece of the movement (kit/props/gozzo/haul.res) shows one of the two, for whole_at()'s `a`: {"clip", "t" = seconds into it, "d" = where the boat's middle
## was when the piece began, "back" = metres he stands farther back along the boat than the piece was made for, "aboard" = 1 while he is still in the boat (or
## in it again) .. 0 on the ground}. {} = he sits in the boat. starts = the second (since the bow touched) at which he gets up. side = +1 / -1: over which side they go.
static func piece(P: Dictionary, a: Dictionary, boy: bool, side: int, starts: float, morning := false) -> Dictionary:
	var one := float(cfg.heave.beach)                          # (the movement was made for that; on a ramp it goes slower)
	var ht := float(a.t) * one / _one(P)
	var n := int(P.heaves)
	var L := float(cfg.heave.metres)
	var end := "R" if side > 0 else "L"
	var B: Array = cfg.child.aboard if boy else cfg.man.aboard
	if morning:
		match str(a.part):
			"hold":
				return {"clip": "push", "t": 0.0, "d": 0.0, "back": 0.0, "aboard": 0.0}   # (how he came there: BeachHaulShow._comes)
			"heave":
				return {"clip": "push", "t": ht, "d": float(a.heave) * L, "back": 0.0, "aboard": 0.0}
		return {"clip": "out", "t": a.t, "d": float(P.touch), "back": 0.0, "aboard": smoothstep(float(B[2]), float(B[3]), float(a.t))}
	var k := int(P.astern) if boy and n - int(P.astern) >= int(cfg.child.least) else n + 1
	match str(a.part):
		"come", "over":
			if float(a.tau) < starts:
				return {}
			return {"clip": "in", "t": float(a.tau) - starts, "d": float(P.touch), "back": 0.0, "aboard": 1.0 - smoothstep(float(B[0]), float(B[1]), float(a.tau))}
		"heave":
			var i := int(a.heave)
			var from := float(P.touch) - i * L
			if i < k:
				var c := {"clip": "loop", "t": ht, "d": from, "back": 0.0, "aboard": 0.0}
				if a.has("went"):
					c["went"] = a.went
				return c
			if i < k + 2:
				return {"clip": "astern", "t": ht + (i - k) * one, "d": float(P.touch) - k * L, "back": 0.0, "aboard": 0.0}
			return {"clip": "loop", "t": ht, "d": from, "back": float(cfg.child.astern_by), "aboard": 0.0}
	return {"clip": ("leaves" if k < n else "end") + end, "t": maxf(0.0, float(a.t) + (float(P.after) if boy and P.ramp else 0.0)), "d": 0.0, "back": 0.0, "aboard": 0.0}


## In the one long pull (a faster game): how far back along the boat the child has gone by the time its middle is at `d`: over the same two heaves in which he
## walks to the stern at the normal speed, so that he does not change places in one step.
static func goes_astern(P: Dictionary, d: float) -> float:
	if int(P.heaves) - int(P.astern) < int(cfg.child.least):
		return 0.0
	return float(cfg.child.astern_by) * clampf(((float(P.touch) - d) / float(cfg.heave.metres) - int(P.astern)) * 0.5, 0.0, 1.0)


## Where the logs lie while the boat's middle is at `d`: under the keel a log goes half as far as the boat does. "at" = metres on the line, "turned" = radians.
static func rollers(G: Dictionary, d: float) -> Array:
	var R: Dictionary = cfg.rollers
	var h := float(cfg.boat.half)
	var edge := 0.0
	while edge < 14.0 and high(G, edge) > 0.0:
		edge += 0.1
	var out := []
	for i in int(R.count):
		var lies := edge - float(R.above) - i * float(R.apart)
		var went := clampf((lies + h - d) * 0.5, 0.0, 2.0 * h)     # (after twice the keel's length it comes free behind)
		out.append({"at": lies - went, "turned": went / float(R.thick)})
	return out
