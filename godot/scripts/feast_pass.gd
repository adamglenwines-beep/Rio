class_name FeastPass
extends RefCounted
## FEAST2, third round (30 Dec 2026; claude/the-feast.md): on the evening of lights on the water, whoever still works goes round the people who stand there or come along, as people do. Only how they are drawn: the
## rules' way, hour and load stay as they are. For each leg of a worker who goes that way it is worked out once, when he sets out, how far to the side he goes, quarter metre by quarter metre (Walker.round_out):
## where everybody of the evening will be at the second at which he comes by is known, for they go by the clock alone. No drawing here. Numbers: data/feast.json "pass".

const EVERY := 0.25                      # metres
const CELL := 2.0                        # the squares in which the people are looked up

var f
var still := {}                          # square -> [[where, from, to, how wide, the person], ..]: who stands there
var moves := {}                          # [square, half second] -> [[where, how wide, the person, on the way home?], ..]: who comes or goes there
var box := Rect2()                       # where all of them are
var made := 0                            # for the tests: ways looked at, ways with a way round, places where there was no room for one
var round_ := 0
var tight := 0


func _init(field) -> void:
	f = field


static func num(k: String) -> float:
	return float(Feast.cfg["pass"][k])


static func half(F: Dictionary) -> float:
	return num("half_m") * (0.8 if F.child else 1.0)


# ---------------------------------------------------------------- where the people of the evening are

## One family: where they stand and when, and where they are on their way.
func family(G: Dictionary) -> void:
	var speed := Movers.speed_of("people")
	for F in G.folk:
		if not F.has("way"):
			continue
		var r := half(F)
		var a := Feast.there(G, F, speed)
		var b := Feast.leaves(G, F, speed)
		_stands([F.at, a, b, r, F])
		for k in ["sets", "sits"]:                               # (and the few steps to the water)
			if F.has(k) and float(F[k].ahead) > 0.2:
				var from: float = float(F.sets.t) - FeastLife.before(F.sets.ahead) if k == "sets" else float(F.sits.a) - 1.0
				var to: float = FeastLife.done_at(F.sets) if k == "sets" else float(F.sits.b) + 1.0
				_stands([F.at + (F.out as Vector2) * float(F[k].ahead), from, to, r, F])
				_stands([F.at + (F.out as Vector2) * float(F[k].ahead) * 0.5, from, to, r, F])
		_walks(F, float(G.t0) + float(F.behind) / speed, a, r, speed, false)
		_walks(F, b, b + float(F.len) / speed, r, speed, true)


func _stands(e: Array) -> void:
	(still.get_or_add(Vector2i(((e[0] as Vector2) / CELL).floor()), []) as Array).append(e)
	_grow(e[0])


func _grow(p: Vector2) -> void:
	box = Rect2(p, Vector2.ZERO) if still.size() + moves.size() < 2 and box == Rect2() else box.expand(p)


func _walks(F: Dictionary, from: float, to: float, r: float, speed: float, home: bool) -> void:
	var W: Dictionary = F.way
	var path: PackedVector2Array = W.path
	var cum: PackedFloat32Array = W.cum
	for k in range(ceili(from / Feast.TICK), floori(to / Feast.TICK) + 1):
		var gone := (k * Feast.TICK - from) * speed
		var s := float(F.len) - gone if home else gone
		var i := clampi(cum.bsearch(s), 1, cum.size() - 1)
		var u := clampf((s - cum[i - 1]) / maxf(0.001, cum[i] - cum[i - 1]), 0.0, 1.0)
		var d := path[i - 1].direction_to(path[i]) * (-1.0 if home else 1.0)
		var by := _room(W, i, u, home, float(F.by) * (1.0 - smoothstep(float(F.fade), 0.0, float(F.len) - s)))
		var p := path[i - 1].lerp(path[i], u) + Vector2(-d.y, d.x) * by
		var c := Vector2i((p / CELL).floor())
		(moves.get_or_add(Vector3i(c.x, c.y, k), []) as Array).append([p, r, F, home])
		_grow(p)


## As Walker.goes_to has it: to the side as far as there is room.
static func _room(W: Dictionary, i: int, u: float, back: bool, by: float) -> float:
	var R: Array = W.get("room", [])
	if R.size() < 2:
		return by
	var most := lerpf(R[1 if back else 0][i - 1], R[1 if back else 0][i], u)
	by = minf(by, most)
	return maxf(by, -lerpf(R[0 if back else 1][i - 1], R[0 if back else 1][i], u)) if by < 0.0 else by


# ---------------------------------------------------------------- a way past them

## How far more to the side somebody goes on this way, every quarter of a metre from its beginning: [] = nobody is in his way. `start`: the second (Coin.clock) at which he sets out on it (at its end, if `back`), `v`:
## metres a second, kind: "people", "mule", "cart"; `n`: what he carries; `done`: he is so many metres on already; `me`: who he is, if he is one of the evening's own. This begins it; it is worked out by goes_on(), a few thousandths of a second at a time, until J has "out".
func way(W: Dictionary, start: float, v: float, back: bool, aside: float, kind: String, n: int, done: float, me := {}) -> Dictionary:
	made += 1
	var N: Dictionary = Feast.cfg["pass"]
	var path: PackedVector2Array = W.path
	var cum: PackedFloat32Array = W.cum
	var B: Array = N.body[kind]                                 # [half as wide as he is, so far before him, so far behind]
	var wide := float(B[0]) + (float(N.load_m) if n > 0 and kind == "people" else 0.0)
	var reach := maxf(float(B[1]), float(B[2])) + wide + 1.7
	var last := int(float(W.len) / EVERY) + 1
	var at := []                                                # who is near him there: [[ahead, to the side, how far his middle must stay off], ..] or null
	at.resize(last + 1)
	var from := maxi(0, int(done / EVERY))
	var hit := []
	for q in range(from, last):
		var s := q * EVERY if not back else float(W.len) - q * EVERY
		var i := clampi(cum.bsearch(s), 1, cum.size() - 1)
		var u := clampf((s - cum[i - 1]) / maxf(0.001, cum[i] - cum[i - 1]), 0.0, 1.0)
		var p := path[i - 1].lerp(path[i], u)
		if not box.grow(3.0).has_point(p):
			continue
		var d := path[maxi(0, i - 2)].direction_to(path[mini(path.size() - 1, i + 1)]) * (-1.0 if back else 1.0)
		var side := Vector2(-d.y, d.x)
		p += side * _room(W, i, u, back, aside)
		var near := _near(p, d, side, start + q * EVERY / v, reach, wide, float(B[1]), float(B[2]), me)
		if near.is_empty():
			continue
		at[q] = near
		if near.any(func(o): return _in(o, 0.0, B) > 0.0):
			hit.append(q)
	if hit.is_empty():
		return {"out": PackedFloat32Array()}
	var by := PackedFloat32Array()
	by.resize(last + 2)
	var pad := int(float(N.pad_m) / EVERY)
	var parts := []
	var a := -1
	var b := -1
	for q: int in hit + [1 << 30]:
		if a >= 0 and q - pad > b + 2:
			parts.append([maxi(a, from), mini(b, last)])
			a = -1
		if a < 0:
			a = maxi(0, q - pad)
		b = q + pad
	return {"W": W, "back": back, "aside": aside, "wide": wide, "B": B, "at": at, "by": by, "parts": parts.filter(func(r): return r[1] - r[0] > 2)}


## One piece of the work: true = it is done, and J.out says how.
func goes_on(J: Dictionary) -> bool:
	if J.has("out"):
		return true
	if not (J.parts as Array).is_empty():
		_past(J)
		return false
	var out: PackedFloat32Array = J.by
	J.erase("by")
	for turn in 2:
		var was := out.duplicate()
		for q in range(1, out.size() - 1):
			out[q] = (was[q - 1] + 2.0 * was[q] + was[q + 1]) * 0.25
	J["by"] = out
	if J.back:                                                  # (Walker asks by metres from the way's beginning)
		var r := PackedFloat32Array()
		r.resize(out.size())
		for q in out.size():
			var x := float(J.W.len) / EVERY - q
			r[q] = lerpf(out[clampi(floori(x), 0, out.size() - 1)], out[clampi(floori(x) + 1, 0, out.size() - 1)], x - floorf(x)) if x >= 0.0 else 0.0
		out = r
	J["out"] = out
	round_ += 1
	J["left"] = {}                                              # who is still in his way, for the lane is too narrow: [the person, going home?] by number
	for q in mini((J.at as Array).size(), (J.by as PackedFloat32Array).size()):
		if J.at[q] != null:
			for o in J.at[q]:
				if o.size() > 3 and o[3] != null and _in(o, J.by[q], J.B) > 0.12:
					J.left["%d%s" % [int(o[3].get("no", 0)), o[4]]] = [o[3], o[4]]
	return true


## Where the lane is too narrow for him to get past somebody who walks there, that one goes to the other side: what they have to look out for is him, and who stands there.
func seen_by_them(J: Dictionary, start: float, v: float) -> FeastPass:
	var B := FeastPass.new(f)
	B.still = still
	B.box = box
	var W: Dictionary = J.W
	var body: Array = J.B
	for k in range(ceili(start / Feast.TICK), floori((start + float(W.len) / v) / Feast.TICK) + 1):
		var gone := (k * Feast.TICK - start) * v
		var s := float(W.len) - gone if J.back else gone
		var i := clampi((W.cum as PackedFloat32Array).bsearch(s), 1, (W.cum as PackedFloat32Array).size() - 1)
		var u := clampf((s - W.cum[i - 1]) / maxf(0.001, W.cum[i] - W.cum[i - 1]), 0.0, 1.0)
		var d: Vector2 = (W.path[i - 1] as Vector2).direction_to(W.path[i]) * (-1.0 if J.back else 1.0)
		var p: Vector2 = (W.path[i - 1] as Vector2).lerp(W.path[i], u) + Vector2(-d.y, d.x) * (_room(W, i, u, J.back, J.aside) + Walker.past_at(J.by, gone))
		var on := -float(body[2])
		while on <= float(body[1]) + 0.01:
			var c := Vector2i(((p + d * on) / CELL).floor())
			(B.moves.get_or_add(Vector3i(c.x, c.y, k), []) as Array).append([p + d * on, float(J.wide), null, false])
			on += 0.5
	return B


## Everybody near p at second t, as he sees them. Who stands there and is passed closely turns the head to him (FeastLife.how).
func _near(p: Vector2, d: Vector2, side: Vector2, t: float, reach: float, wide: float, fore: float, aft: float, me: Dictionary) -> Array:
	var out := []
	var a := Vector2i(((p - Vector2(reach, reach)) / CELL).floor())
	var b := Vector2i(((p + Vector2(reach, reach)) / CELL).floor())
	var k := roundi(t / Feast.TICK)
	for x in range(a.x, b.x + 1):
		for y in range(a.y, b.y + 1):
			for e in still.get(Vector2i(x, y), NONE):
				if t > float(e[1]) - 0.5 and t < float(e[2]) + 0.5 and not is_same(e[4], me):
					var o: Vector2 = e[0] - p
					var on := o.dot(d)
					if on < fore + 1.0 and on > -aft - 1.0:
						out.append([on, o.dot(side), wide + float(e[3]) + 0.08])
						if me.is_empty() and absf(on) < 0.2 and o.length() < float(Feast.cfg["pass"].look_m) and is_same(e[0], e[4].at):
							(e[4].get_or_add("passes", []) as Array).append([t, p])
			for e in moves.get(Vector3i(x, y, k), NONE):
				var o: Vector2 = e[0] - p
				var on := o.dot(d)
				if on < fore + 1.0 and on > -aft - 1.0:
					out.append([on, o.dot(side), wide + float(e[1]) + 0.12, e[2], e[3]])
	return out


const NONE := []
## How deep he is in this one, when he goes x metres farther to the side.
static func _in(o: Array, x: float, B: Array) -> float:
	var on: float = o[0]
	var far := maxf(0.0, maxf(on - float(B[1]), -float(B[2]) - on))
	return maxf(0.0, float(o[2]) - sqrt(far * far + (float(o[1]) - x) * (float(o[1]) - x)))


## The softest way past all of them between two points: of all ways to go a hand's breadth left or right at each quarter of a metre the one that costs least, where being in somebody costs most. Then it is looked whether one
## can walk there; where not, that is out, and the next best is looked for: one try in each call.
func _past(J: Dictionary) -> void:
	var N: Dictionary = Feast.cfg["pass"]
	var step := float(N.step_m)
	var most := int(float(N.most_m) / step)
	var many := most * 2 + 1
	var a: int = J.parts[0][0]
	var rows: int = int(J.parts[0][1]) - a + 1
	var at: Array = J.at
	if not J.has("here"):
		var here := PackedFloat32Array()
		here.resize(rows * many)
		for q in rows:
			var near = at[a + q] if a + q < at.size() else null
			for j in many:
				var x := (j - most) * step
				var c := 0.05 * x * x
				if near != null:
					for o in near:
						var deep := _in(o, x, J.B)
						if deep > 0.0:
							c += 1.0 + 40.0 * deep
				here[q * many + j] = c
		J["here"] = here
		J["known"] = {}
		J["turn"] = 0
		return
	var best: PackedFloat32Array = (J.here as PackedFloat32Array).duplicate()
	var from := PackedInt32Array()
	from.resize(rows * many)
	for j in many:
		if j != most:
			best[j] = INF
	for q in range(1, rows):
		var k := q * many
		for j in many:
			var c := best[k - many + j]
			from[k + j] = j
			if j > 0 and best[k - many + j - 1] + 0.06 < c:
				c = best[k - many + j - 1] + 0.06
				from[k + j] = j - 1
			if j < many - 1 and best[k - many + j + 1] + 0.06 < c:
				c = best[k - many + j + 1] + 0.06
				from[k + j] = j + 1
			best[k + j] += c
	var on := PackedInt32Array()
	on.resize(rows)
	var j := most                                              # (at the end he is on his own way again)
	for q in range(rows - 1, -1, -1):
		on[q] = j
		j = from[q * many + j]
	var known: Dictionary = J.known
	var bad := []
	for q in rows:
		var x := (on[q] - most) * step
		if absf(x) < 0.05 or a + q >= at.size():
			continue
		var k := q * many + on[q]
		if not known.has(k):
			known[k] = _may(J.W, (a + q) * EVERY, x, J.back, J.aside, J.wide)
		if not known[k]:
			bad.append([q, on[q], x > 0.0])
	J.turn += 1
	if bad.is_empty() or int(J.turn) > 40:
		tight += int(not bad.is_empty())
		if bad.is_empty():
			var by: PackedFloat32Array = J.by
			for q in rows:
				by[a + q] = (on[q] - most) * step
			J.by = by
		(J.parts as Array).pop_front()
		J.erase("here")
		return
	var here: PackedFloat32Array = J.here
	for e in bad:
		for q in range(maxi(0, e[0] - 1), mini(rows, e[0] + 2)):   # (nor a quarter of a metre before it or after it)
			for i in (range(e[1], many) if e[2] else range(0, e[1] + 1)):
				here[q * many + i] = INF
	J.here = here


## Is there a place to walk, x metres farther to the side: dry, no wall, no boat, no step up or down?
func _may(W: Dictionary, gone: float, x: float, back: bool, aside: float, wide: float) -> bool:
	var cum: PackedFloat32Array = W.cum
	var path: PackedVector2Array = W.path
	var s := float(W.len) - gone if back else gone
	var i := clampi(cum.bsearch(s), 1, cum.size() - 1)
	var u := clampf((s - cum[i - 1]) / maxf(0.001, cum[i] - cum[i - 1]), 0.0, 1.0)
	var d := path[maxi(0, i - 2)].direction_to(path[mini(path.size() - 1, i + 1)]) * (-1.0 if back else 1.0)
	var side := Vector2(-d.y, d.x)
	var by := _room(W, i, u, back, aside) + x
	var own := path[i - 1].lerp(path[i], u)
	if absf(_room(W, i, u, back, by) - by) > 0.02:
		return false
	var y: float = lerpf(W.ys[i - 1], W.ys[i], u) if W.has("ys") else float(f.walk_y(own))
	for more: float in [0.0, wide * signf(x)]:
		var p := own + side * (by + more)
		if absf(float(f.walk_y(p)) - y) > float(Feast.cfg["pass"].rise_m) or f.feet().depth(p) > 0.0:
			return false
	var p := own + side * by
	if FootWays._in_walls(p, f.feet()._solid, wide):
		return false
	return not Feast.plans.values().any(func(P): return Feast._in_a_boat(p, P.get("boats", [])))
