class_name FeastLife
extends RefCounted
## FEAST2 (30 Dec 2026; claude/the-feast.md): what the people of the evening of lights on the water do while they stand there. Rules only, like Feast: seeded chance and the game's clock, nothing kept, nothing saved.
## A person F of the plan gets:
##   "sets"  {"t" (their hand lets go of the light), "ahead" (metres they step to the water), "y"}     bends down and sets a light
##   "sits"  {"a", "b", "what" ("sit" on an edge, "rest" on the beach), "ahead", "y"}
##   "clasp" [from, to]: the hands together before the body, between these seconds
##   "acts"  [{"a", "b", "v" (-1 .. 1: the head to the right .. left), "yaw" (the body, radians), "what" ("" = looks at somebody, "down" = down to a child, "point", "sit_low" = leans on the knees)}], one after the other
##   "eyes"  the number of the light they look at now and then, in the plan's "lights"; -1 = none
## how() says what that is at second t.

const HEAD := 49.0                     # degrees the head and chest turn in the postures "left" and "right" (tools/kit/people/new/evening.py)


static var _bend := 0.0                # (read once: how() is asked for everybody who stands there in every second picture)
static var _hold := 0.0
static var _pace := 1.0
static var _sit := 0.0


static func num(k: String) -> float:
	return float(Feast.cfg.life[k])


## How far this one can step to the water from their place, on out: free of the others, on dry ground.
static func ahead(f, P: Dictionary, F: Dictionary) -> float:
	var most := minf(float(F.gap) - num("keep_m"), num("ahead_m"))
	var s := 0.0
	var y := float(F.y)
	while s + 0.1 <= most:
		var p: Vector2 = F.at + (F.out as Vector2) * (s + 0.1)
		if not F.quay and float(f.height(p.x, p.y)) < 0.05:
			break
		var on: float = f.walk_y(p)
		if absf(on - y) > 0.2:                                  # (nor down a wall: many a harbour's paved ground ends in one, and no quay is drawn there)
			break
		y = on
		var free := true
		for q in P.taken:
			if q != F.at and q.distance_squared_to(p) < 0.25:
				free = false
				break
		if not free:
			break
		s += 0.1
	return s


## Seconds before the hand lets go at which they begin.
static func before(step: float) -> float:
	return num("bend_s") + (step / num("step_ms") + 0.2 if step > 0.0 else 0.0)


static func _ready_() -> void:
	_bend = num("bend_s")
	_hold = num("hold_s")
	_pace = num("step_ms")
	_sit = num("sit_s")


## The second at which they stand at their place again after they have set a light, and look about.
static func done_at(q: Dictionary) -> float:
	return float(q.t) + _hold + _bend + float(q.ahead) / _pace + 1.0


## Who does what, once it is known who stands where and who sets which light.
static func plan(f, P: Dictionary) -> void:
	_ready_()
	var speed := Movers.speed_of("people")
	var all := []                                              # [F, there, goes, busy, group]
	for gi in (P.groups as Array).size():
		var G: Dictionary = P.groups[gi]
		for F in G.folk:
			var busy := []
			if F.has("sets"):
				busy.append([float(F.sets.t) - before(F.sets.ahead) - 1.0, done_at(F.sets) + 0.2])
			F["acts"] = []
			F["eyes"] = -1
			all.append([F, Feast.there(G, F, speed) + 1.5, float(G.t1) - 0.8, busy, gi])
	_sitters(f, P, all)
	_points(P, all)
	for who in all:                                            # nobody stands or sits like the next one
		var F: Dictionary = who[0]
		if F.child or F.lamp:
			continue
		var k := Feast.rnd([F.at, "own"])
		if F.has("sits"):
			var a: float = float(F.sits.a) + num("sit_s") + 2.0 + 10.0 * k
			var b := a + 9.0 + 9.0 * Feast.rnd([F.at, "own long"])
			if str(F.sits.what) == "sit" and b < float(F.sits.b) - num("sit_s") - 1.0:
				_does(who, {"a": a, "b": b, "v": 0.0, "yaw": 0.0, "what": "sit_low"})
		elif k < num("clasp"):
			F["clasp"] = [(done_at(F.sets) if F.has("sets") else who[1]) + 1.0 + 9.0 * k / num("clasp"), who[2] - 1.5]
			if float(F.clasp[1]) - float(F.clasp[0]) < 6.0:
				F.erase("clasp")
				continue
			for t: float in F.clasp:                                # (nobody is spoken to just then)
				who[3].append([t - 0.8, t + 2.4])
	_talks(all)
	for i in all.size():                                       # each has a light to follow: their own, else one that is set near them
		var F: Dictionary = all[i][0]
		var best := INF
		for k in (P.lights as Array).size():
			var q: Dictionary = P.lights[k]
			var d := (q.from as Vector2).distance_to(F.at) + 5.0 * Feast.rnd([F.at, k])
			if is_same(P.groups[q.who[0]].folk[q.who[1]], F):
				d = -1.0
			if d < best:
				best = d
				F.eyes = k
		(F.acts as Array).sort_custom(func(a, b): return a.a < b.a)


## Would this one like to sit on the quay's edge? (Who stands right at it. They leave the lights to the others of the family, or they would hardly come to sit.)
static func seat(F: Dictionary) -> bool:
	return F.quay and float(F.gap) <= 0.95 and not F.lamp and Feast.rnd([F.at, "sit"]) < num("sit_quay")


## Some sit: on the quay's edge with their legs over it, or on the beach.
static func _sitters(f, P: Dictionary, all: Array) -> void:
	var n := 0
	var by := range(all.size())
	by.sort_custom(func(a, b): return Feast.rnd([all[a][0].at, "sits"]) - float(seat(all[a][0])) < Feast.rnd([all[b][0].at, "sits"]) - float(seat(all[b][0])))
	for i in by:
		var F: Dictionary = all[i][0]
		var a: float = all[i][1] + 1.0 + 6.0 * Feast.rnd([F.at, "from"])
		if F.has("sets"):                                        # (first the light, then they sit down and look after it)
			a = done_at(F.sets) + before(0.4) + 0.5 + 5.0 * Feast.rnd([F.at, "from"])
		var b: float = all[i][2] - 1.5
		if n >= int(num("sit_most")) or F.lamp or b - a < 12.0 or not seat(F) and Feast.rnd([F.at, "sit"]) > num("sit_child" if F.child else "sit_adult"):
			continue
		var q := {"a": a, "b": b, "what": "rest", "ahead": 0.0, "y": F.y}
		if F.quay:
			var step: float = float(F.gap) - num("sit_edge") * float(F.tall)
			var p: Vector2 = F.at + (F.out as Vector2) * step
			if step < 0.0 or float(F.gap) > 0.95 or (P.lines as Array).any(func(l): return l.low and Vector2(l.at.x, l.at.z).distance_to(F.at + F.out * F.gap) < 0.42):
				continue
			if all.any(func(o): return not is_same(o[0], F) and ((o[0].at as Vector2).distance_to(p) < 0.5 or o[0].has("sits") and (o[0].at as Vector2).distance_to(F.at) < 0.55)):
				continue
			q.what = "sit"
			q.ahead = step
			q.y = f.walk_y(p)
			if absf(float(q.y) - float(F.y)) > 0.3:
				continue
		F["sits"] = q
		all[i][3].append([a - before(q.ahead) - 1.0, a + num("sit_s") + 1.0])
		all[i][3].append([b - num("sit_s") - 1.0, b + before(q.ahead) + 1.0])
		n += 1


## A child that has set a light points at it, now and then, and the family looks.
static func _points(P: Dictionary, all: Array) -> void:
	for q in P.lights:
		var F: Dictionary = P.groups[q.who[0]].folk[q.who[1]]
		if not F.child or Feast.rnd([F.at, "points"]) > num("points"):
			continue
		var me: int = -1
		for i in all.size():
			if is_same(all[i][0], F):
				me = i
		var a: float = done_at(F.sets) + 0.7 + 4.0 * Feast.rnd([F.at, "p"])
		var d := (Feast.light_at(q, a + 1.5)[0] as Vector2) - (F.at as Vector2)
		if a + 4.0 < all[me][2] and _free(all[me][3], a, a + 4.0):
			_does(all[me], {"a": a, "b": a + 3.6, "v": 0.0, "yaw": _turn(F.face, d) - deg_to_rad(12.0), "what": "point"})
			for o in all:                                         # (a grown-up of theirs answers: a look down to the child)
				if o[4] == q.who[0] and not o[0].child and not o[0].has("sits") and _free(o[3], a + 0.7, a + 5.0):
					_looks(o, F, a + 0.7, a + 5.0)
					break


## Two who stand beside each other: one turns to the other, who answers a moment later.
static func _talks(all: Array) -> void:
	for i in all.size():
		var A: Array = all[i]
		var near := []
		for o in all:
			var d: float = (o[0].at as Vector2).distance_to(A[0].at)
			if not is_same(o, A) and d < num("near_m") and absf(_turn(A[0].face, (o[0].at as Vector2) - (A[0].at as Vector2))) < 2.2:
				near.append([d + (0.0 if o[4] == A[4] else 0.8), o])
		if near.is_empty():
			continue
		near.sort_custom(func(a, b): return a[0] < b[0])
		var t: float = A[1] + num("talk_every") * Feast.rnd([A[0].at, "t"])
		var no := 0
		while t < A[2] - 6.0:
			no += 1
			var o: Array = near[mini(near.size() - 1, int(Feast.rnd([A[0].at, no]) * 2.0))][1]
			var a := t
			var b := t + Feast.pick(Feast.cfg.life.talk, Feast.rnd([A[0].at, no, "long"]))
			if a > o[1] and b + 1.5 < o[2] and _free(A[3], a, b) and _free(o[3], a + 0.8, b + 0.9):
				_looks(A, o[0], a, b)
				_looks(o, A[0], a + 0.8, b + 0.9)
			t = b + num("talk_every") * (0.5 + Feast.rnd([A[0].at, no, "then"]))


static func _free(busy: Array, a: float, b: float) -> bool:
	return busy.all(func(q): return b < q[0] or a > q[1])


static func _does(who: Array, act: Dictionary) -> void:
	(who[0].acts as Array).append(act)
	who[3].append([float(act.a) - 0.4, float(act.b) + 0.4])


## Somebody looks at somebody: with the head first, and the body turns as well when that is not enough. (Who sits turns the head only.)
static func _looks(who: Array, at: Dictionary, a: float, b: float) -> void:
	var F: Dictionary = who[0]
	var turn := _turn(F.face, (at.at as Vector2) - (F.at as Vector2))
	var low: bool = at.child and not F.child and not F.has("sits") and not F.lamp
	if low:
		_does(who, {"a": a, "b": b, "v": 0.0, "yaw": clampf(turn, -1.3, 1.3) * 0.8, "what": "down"})
		return
	var v := clampf(rad_to_deg(turn) / HEAD, -1.0, 1.0) * 0.9
	_does(who, {"a": a, "b": b, "v": v, "yaw": 0.0 if F.has("sits") else clampf(turn - deg_to_rad(v * HEAD), -0.8, 0.8) * 0.85, "what": ""})


## From one direction to another, in radians: > 0 = to their left.
static func _turn(from: Vector2, to: Vector2) -> float:
	return -from.angle_to(to)


static func _soft(a: float, b: float, t: float) -> float:
	return smoothstep(a, b, t)


## What F does at second t, while they stand at their place: {"from", "to" (postures), "on" (0 .. 1), "yaw" (radians, more than their face), "out" (0 .. 1: turned to face the water squarely), "ahead" (metres),
## "y", "step" (they are walking those metres)}. `eyes`: where the light they follow is, INF = none.
static func how(F: Dictionary, t: float, eyes: Vector2) -> Dictionary:
	var base := "lamp" if F.lamp else "stand"
	var r := {"from": base, "to": base, "on": 0.0, "yaw": 0.0, "out": 0.0, "ahead": 0.0, "y": F.y, "step": false}
	var calm := 1.0                                            # (before they bend down or sit they look ahead)
	if F.has("sets") and t < done_at(F.sets):
		var q: Dictionary = F.sets
		var down := _bend
		var step := float(q.ahead) / _pace
		var a: float = float(q.t) - down - (step + 0.2 if step > 0.0 else 0.0)
		var up: float = float(q.t) + _hold
		if t > a - 0.8:
			r.out = _soft(a - 0.8, a, t) * (1.0 - _soft(up + down + step + 0.2, up + down + step + 1.0, t))
			calm = 1.0 - r.out
			_goes(r, F, q, step, a, up + down + 0.2, t)
			var k := _soft(float(q.t) - down, float(q.t) - 0.1, t) - _soft(up, up + down, t)
			if k > 0.0:
				return _chain(r, base, "stoop", 2, k)
	elif F.has("sits"):
		var q: Dictionary = F.sits
		var long := _sit
		var step := float(q.ahead) / _pace
		if t > float(q.a) - step - 1.0 and t < float(q.b) + step + 1.0:
			r.out = 1.0 if t > float(q.a) - step - 0.2 and t < float(q.b) + step + 0.2 else _soft(float(q.a) - step - 1.0, float(q.a) - step - 0.2, t) - _soft(float(q.b) + step + 0.2, float(q.b) + step + 1.0, t)
			_goes(r, F, q, step, float(q.a) - step - 0.2, float(q.b) + 0.2, t)
			var k := _soft(q.a, float(q.a) + long, t) - _soft(float(q.b) - long, q.b, t)
			if k > 0.0 and k < 1.0:
				return _chain(r, base, q.what, 3, k)
			if k >= 1.0:
				base = q.what
				r.from = base
				r.to = base
				calm = _soft(float(q.a) + long, float(q.a) + long + 1.0, t) * (1.0 - _soft(float(q.b) - long - 1.0, float(q.b) - long, t))
			else:
				calm = 1.0 - r.out
	elif F.has("clasp"):
		var k := _soft(F.clasp[0], float(F.clasp[0]) + 1.4, t) - _soft(float(F.clasp[1]) - 0.2, float(F.clasp[1]) + 1.2, t)
		if k > 0.0 and k < 1.0:
			return _chain(r, base, "clasp", 0, k)
		if k >= 1.0:
			base = "clasp"
			r.from = base
			r.to = base
			calm = _soft(float(F.clasp[0]) + 1.4, float(F.clasp[0]) + 2.2, t) * (1.0 - _soft(float(F.clasp[1]) - 1.0, float(F.clasp[1]) - 0.2, t))
		else:
			calm = (1.0 - _soft(float(F.clasp[0]) - 0.8, F.clasp[0], t)) if t < float(F.clasp[0]) else 0.0
	# where they look: to somebody, else to their light, else out to sea
	var v := 0.0
	var face: Vector2 = F.face if r.out <= 0.0 else (F.face as Vector2).slerp(F.out, r.out)
	if eyes != Vector2.INF:
		v = _head(face, eyes - (F.at as Vector2))
	for q in F.get("passes", []):                              # (somebody at work goes by, close to them)
		if t > float(q[0]) - 1.8 and t < float(q[0]) + 1.6:
			v = lerpf(v, _head(face, (q[1] as Vector2) - (F.at as Vector2)), _soft(float(q[0]) - 1.8, float(q[0]) - 0.7, t) * (1.0 - _soft(float(q[0]) + 0.4, float(q[0]) + 1.6, t)) * 0.8)
	for q in F.acts:
		if t < float(q.a):
			break
		if t < float(q.b):
			var k := _soft(q.a, float(q.a) + 0.9, t) * (1.0 - _soft(float(q.b) - 0.9, q.b, t))
			r.yaw = float(q.yaw) * k * calm
			if str(q.what) != "":
				if k > 0.35:                                          # (first the head comes back from where it was, then this)
					r.to = q.what
					r.on = smoothstep(0.35, 1.0, k) * calm
					return r
				v *= 1.0 - k / 0.35
			else:
				v = lerpf(v, q.v, k)
	v *= calm
	r.to = base + ("_left" if v > 0.0 else "_right") if base != "stand" else "left" if v > 0.0 else "right"
	r.on = absf(v)
	return r


## How far the head turns to something in that direction, -0.9 to 0.9; nobody looks at what is behind them.
static func _head(face: Vector2, to: Vector2) -> float:
	var a := rad_to_deg(_turn(face, to))
	return clampf(a / HEAD, -0.9, 0.9) * (1.0 - smoothstep(105.0, 160.0, absf(a)))


## Steps to the water and back again.
static func _goes(r: Dictionary, F: Dictionary, q: Dictionary, step: float, a: float, back: float, t: float) -> void:
	if step <= 0.0:
		return
	var k := clampf((t - a) / step, 0.0, 1.0) - clampf((t - back) / step, 0.0, 1.0)
	r.ahead = float(q.ahead) * k
	r.y = lerpf(F.y, q.y, k)
	r.step = k > 0.0 and k < 1.0


## Somewhere on the way from standing to a posture that has `n` others on its way.
static func _chain(r: Dictionary, base: String, what: String, n: int, k: float) -> Dictionary:
	var u := k * (n + 1)
	var i := mini(int(u), n)
	r.from = base if i == 0 else "%s_%d" % [what, i]
	r.to = what if i == n else "%s_%d" % [what, i + 1]
	r.on = u - i
	return r
