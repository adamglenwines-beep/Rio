class_name SailPace
extends RefCounted
## SAIL1 (31 Dec 2026; Adam: "Change sailing: ships are slow until sail unfurled"): how fast a boat with a sail goes along one leg of its way. Pushed off, or under oars, it
## creeps; as the sail opens it gathers way; before its harbour the sail comes in, it loses way, and it creeps in. Rules only: nothing here draws.
## A leg takes as long as ever and is as long as ever, so no hour, load or price changes: the boat goes a little faster in between. Where that would be too much faster (a
## short way), it creeps less slowly; and where even that does not do, it goes as it did before (ComesIn.gone). Numbers: data/sea_speeds.json "sail"; how long the sail needs, and how
## far from its berth it may go up: data/big_boats.json "sailing" (Sailing).
##
## The two ends of a leg, `ends` = Vector2(where it begins, where it ends):
##   0 or more   a berth, a landing or an anchorage: so many metres of lane lie before it, and the sail goes up, or is in, `clear` metres beyond them
##   REST        it lies still there with its sail up (a fishing ground; an exploring boat that goes round)
##   PASSES      it comes from the open sea, or goes out of sight, at full speed (the trading ship)

const REST := -1.0
const PASSES := -2.0
const KEEPS := 600                      # so many legs are remembered

static var _plans := {}
static var _on := -1                     # (asked many times a picture)


static func forget() -> void:                # a new game
	_plans.clear()
	_on = -1


static func cfg() -> Dictionary:
	SeaSpeed.ready()
	return SeaSpeed.cfg.sail


static func on() -> bool:
	if _on < 0:
		_on = int(ComesIn.on() and not OS.get_cmdline_user_args().has(str(cfg().off)))
	return _on == 1


## The ends of a leg from the beginning of this course to its end. Each: metres, REST, PASSES, or "lane": as long as the first piece of the course is there (as Mooring.heading has it).
static func ends(course: PackedVector2Array, from, to) -> Vector2:
	var out := Vector2.ZERO
	for i in 2:
		var e = from if i == 0 else to
		if e is String:
			e = 0.0 if course.size() < 3 else course[0].distance_to(course[1]) if i == 0 else course[-1].distance_to(course[-2])
		out[i] = float(e)
	return out


## The same leg the other way round.
static func turned(e: Vector2) -> Vector2:
	return Vector2(e.y, e.x)


## A leg of so many seconds and metres: {"t", "v", "s": seconds, speed and metres behind it at each corner (between two of them its speed changes evenly), "up": the second at which
## the sail begins to go up, "in": the second at which it is all in (-INF, INF: not on this leg), "fast": its speed under sail, "slow": before that}. {} = too short a way.
## gather: the share of its time in which a boat gathers way that starts with its sail up; kind: which boat (a tartana that fishes near by may sail as fast as one on a route).
static func plan(secs: float, metres: float, gather: float, kind: String, e: Vector2) -> Dictionary:
	var key := [secs, metres, gather, kind, e]
	var had = _plans.get(key)
	if had != null:
		return had
	if _plans.size() >= KEEPS:
		_plans.clear()
	var out := {}
	if secs > 1.0 and metres > 1.0:
		var g := secs * gather if gather > 0.0 else minf(float(SeaSpeed.cfg.gathers), secs * 0.25)
		var most := maxf(metres / maxf(0.001, secs - g) * float(cfg().faster), SeaSpeed.pace(kind))
		for more in cfg().less_slow:
			out = _find(secs, metres, g, e, float(more), most)
			if not out.is_empty():
				break
	_plans[key] = out
	return out


## The speed under sail at which that leg comes out right, no more than `most`.
static func _find(secs: float, metres: float, g: float, e: Vector2, more: float, most: float) -> Dictionary:
	if float(_at_speed(most, secs, g, e, more).get("long", 0.0)) < metres:
		return {}
	var a := 0.0
	var b := most
	for i in 24:
		var c := (a + b) * 0.5
		if float(_at_speed(c, secs, g, e, more).get("long", 0.0)) < metres:   # (0: at such a speed there is no time for the sail)
			a = c
		else:
			b = c
	var P := _at_speed(b, secs, g, e, more)
	if absf(float(P.long) - metres) > metres * 0.002:
		return {}
	for i in (P.s as PackedFloat32Array).size():
		P.s[i] *= metres / float(P.long)
	return P


## The leg at this speed under sail; "long" = the metres it goes. {}: no time for the sail to go up and come in.
static func _at_speed(v: float, secs: float, g: float, e: Vector2, more: float) -> Dictionary:
	var S := cfg()
	var C := Sailing.cfg()
	var slow := v * minf(float(S.slow) * more, 0.9)
	var last := v * minf(float(S["in"]) * more, float(S.in_most))
	var touch := float(ComesIn.cfg.slows.touches)
	if slow <= 0.02 or last <= touch:
		return {}
	var up := 0.0                                              # the sail begins to go up
	var down := secs                                           # and is all in
	var push := float(S.push)
	if e.x >= 0.0:
		up = (e.x + float(C.clear)) / slow + push * 0.5
	if e.y >= 0.0:
		down = secs - 2.0 * (e.y + float(C.clear)) / (last + touch)
	var hoist := Sailing.takes(down - up)
	var t := PackedFloat32Array()
	var w := PackedFloat32Array()
	if e.x >= 0.0:
		if up <= push:
			return {}
		t.append_array([0.0, push, up + hoist * float(C.up.open[0]), up + hoist + float(S.drives) / more])
		w.append_array([0.0, slow, slow, v])
	elif e.x == PASSES:
		t.append(0.0)
		w.append(v)
	else:
		t.append_array([0.0, g])
		w.append_array([0.0, v])
	if e.y >= 0.0:
		t.append_array([down - hoist * float(C.down.open[1]), down, secs])
		w.append_array([v, last, touch])
	elif e.y == PASSES:
		t.append(secs)
		w.append(v)
	else:
		t.append_array([secs - g, secs])
		w.append_array([v, 0.0])
	var s := PackedFloat32Array([0.0])
	for i in t.size() - 1:
		if t[i + 1] < t[i]:
			return {}
		s.append(s[i] + (w[i] + w[i + 1]) * 0.5 * (t[i + 1] - t[i]))
	return {"t": t, "v": w, "s": s, "long": s[-1], "up": up if e.x >= 0.0 else -INF, "in": down if e.y >= 0.0 else INF, "fast": v, "slow": slow}


## How much of its way is behind the boat at `t` (0 to 1) of its time (as ComesIn.gone).
static func gone(t: float, gather: float, secs: float, metres: float, kind: String, e: Vector2) -> float:
	if t <= 0.0:
		return 0.0
	if t >= 1.0:
		return 1.0
	var P := plan(secs, metres, gather, kind, e) if on() else {}
	if P.is_empty():
		return ComesIn.gone(t, gather, secs, metres, kind)
	var now := t * secs
	var T: PackedFloat32Array = P.t
	var i := 0
	while i < T.size() - 2 and now > T[i + 1]:
		i += 1
	var long := T[i + 1] - T[i]
	var x := clampf(now - T[i], 0.0, long)
	return clampf((P.s[i] + (P.v[i] * x + (P.v[i + 1] - P.v[i]) * x * x * 0.5 / maxf(0.0001, long)) * float(metres) / float(P.long)) / metres, 0.0, 1.0)


## The same for a course whose end is laid anew (as ComesIn.behind).
static func behind(w: Dictionary, t: float, gather: float, secs: float, metres: float, kind: String, e: Vector2) -> float:
	if w.is_empty():
		return gone(t, gather, secs, metres, kind, e)
	return ComesIn.old_share(w, gone(t, gather, secs, metres - float(w.long) + float(w.len), kind, e), metres)


## The moment at which the plain curve (FishTrips.gone) has it where it is now (as ComesIn.when): for a fishing tartana.
static func when(w: Dictionary, ph: float, from: float, to: float, day_s: float, gather: float, metres: float, kind: String, e: Vector2) -> float:
	if ph <= from or ph >= to:
		return ph
	var u := behind(w, (ph - from) / (to - from), gather, (to - from) * day_s, metres, kind, e)
	return minf(to - 0.0000001, from + RopeToss.ungone(u, gather) * (to - from))


## When on this leg the sail may go up, and when it must be in: Vector2(minus the first second, the second), as Sailing.leg gives them at the moment it leaves.
static func marks(secs: float, metres: float, gather: float, kind: String, e: Vector2, plain := false) -> Vector2:
	var P := plan(secs, metres, gather, kind, e) if on() else {}
	if P.is_empty():
		return Sailing.leg(0.0, secs, metres, gather, e.x, e.y, "" if plain else kind)
	return Vector2(-float(P.up), P["in"])
