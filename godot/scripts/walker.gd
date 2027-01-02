class_name Walker
extends RefCounted
## FPS2 (29 Dec 2026): one person, mule or cart on its way, with everything that stays the same on that way written down once, in typed fields, so that a picture costs little: where
## it is (the same sums as Movers.where), how it stands there (as MoversView drew it), and when it need not be asked: the camera does not see it, or it is so far off that a step every second or
## third picture cannot be told from one in each. Drawing only. MoversView keeps one for each trip of the day, LiveView one for each live carrier.

var path: PackedVector2Array
var cum: PackedFloat32Array
var ys: PackedFloat32Array                 # heights along the way (empty: all at 0)
var steps_at: PackedFloat32Array           # a way with steps in it: tread by tread
var steps_y: PackedFloat32Array
var room_out: PackedFloat32Array           # how far aside there is room, on the way out and back (empty: as far as it likes)
var room_back: PackedFloat32Array
var length := 1.0
var round_out := PackedFloat32Array()      # FEAST2: on the evening of lights on the water: so much farther to the side it goes, every quarter of a metre from the way's beginning (empty: nobody is in its way)
var round_back := PackedFloat32Array()

var kind := "man"                          # "man", "woman", "mule", "cart"
var folk := true                           # somebody on two feet
var tall := 1.0
var aside := 0.0
var step := 0.0
var look := Color.WHITE
var stride := 1.0                          # metres in one turn of its walk
var frames := 16                           # moments of the walk (after them: standing still)
var near_i := 0                            # its meshes in MoversView: in full, its shadow, and from afar
var shade_i := 0
var far_i := 0
var good := ""
var mix: Array = []
var n := 0

# a trip of the day (MoversView): out, wait, back
var start := 0.0
var end := 0.0
var stay := 0.0
var walks := 1.0                           # seconds for the way out
var walks_home := 1.0                      # and for the way back (DEMO-EFFORT3: a climb is slow)
var out_e := PackedFloat32Array()          # the effort behind each point of the way, out and home (Movers.efforts; empty: an even pace)
var home_e := PackedFloat32Array()
var why := 0                               # 1 = gathers, 2 = fetches water, 0 = anything else
var beat := 0.0
var sort := "people"

# where it is now
var at := Vector2.ZERO
var y := 0.0
var dir := Vector2(0, 1)
var walked := 0.0
var slope := 0.0
var back := false
var still := false
var _i := 1

# how it is drawn
var where := Transform3D.IDENTITY
var f := 0
var on_ := 0.0
var off2 := 0.0                            # how far from the eye, squared
var led := false                           # DAY1: the camera goes with this one: asked and drawn in every picture, wherever the camera looked a moment ago
var hidden := false                        # the camera does not see it
var every := 1
var no := 0
var had := -9                              # the picture `where` was worked out for
var was_at := Vector3.ZERO                 # and where it was then (MoversView.placed)
var left := INF                            # seconds until it turns back or stops (INF: nobody has said)
var _bends := PackedFloat32Array()         # how much more it moves than it walks, piece by piece of the way (bend)
var asked := 0


## `W`: a way as Movers.where reads it.
func takes(W: Dictionary) -> void:
	path = W.path
	cum = W.cum
	length = float(W.len)
	if W.has("ys"):
		ys = W.ys
	var tr: Array = W.get("treads", [])
	if not tr.is_empty():
		steps_at = tr[0]
		steps_y = tr[1]
	var r: Array = W.get("room", [])
	if r.size() == 2:
		room_out = r[0]
		room_back = r[1]
	_i = 1


## After `s` metres of the way (counted from its beginning), on the way out or back.
func goes_to(s: float, back_: bool, still_: bool) -> void:
	back = back_
	still = still_
	walked = 2.0 * length - s if back_ else s
	var last := cum.size() - 1
	var i := _i
	if i > last or s > cum[i] or (i > 1 and s <= cum[i - 1]):
		i = clampi(cum.bsearch(s), 1, last)
		_i = i
	var a := cum[i - 1]
	var u := clampf((s - a) / maxf(0.0001, cum[i] - a), 0.0, 1.0)
	var p := path[i - 1]
	var q := path[i]
	var d := ((path[i + 1] if i < path.size() - 1 else q) - p).lerp(q - (path[i - 2] if i > 1 else path[0]), 1.0 - u).normalized()      # they turn a corner, not snap round it
	at = p.lerp(q, u)
	y = 0.0
	slope = 0.0
	if not ys.is_empty():
		y = lerpf(ys[i - 1], ys[i], u)
		if not folk:
			var i0 := maxi(0, i - 3)
			var i1 := mini(ys.size() - 1, i + 2)
			slope = (ys[i1] - ys[i0]) / maxf(0.5, cum[i1] - cum[i0])
			if back_:
				slope = -slope
		if not steps_at.is_empty():
			var k := clampi(steps_at.bsearch(s), 1, steps_at.size() - 1)
			y = lerpf(steps_y[k - 1], steps_y[k], clampf((s - steps_at[k - 1]) / maxf(0.0001, steps_at[k] - steps_at[k - 1]), 0.0, 1.0))
	dir = -d if back_ else d
	# how it stands there: on its own side of the way, as far as there is room
	var by := aside
	var room := room_back if back_ else room_out
	if not room.is_empty():
		by = minf(by, lerpf(room[i - 1], room[i], u))
		if by < 0.0:                                           # (PAIR1: who walks on the other side of the middle, beside somebody)
			var other := room_out if back_ else room_back
			by = maxf(by, -lerpf(other[i - 1], other[i], u))
	var past := round_back if back_ else round_out
	if not past.is_empty():
		by += past_at(past, s)
	var e := dir if dir != Vector2.ZERO else Vector2(0, 1)
	var b: Basis
	if folk:
		b = Basis(Vector3(e.y * tall, 0.0, -e.x * tall), Vector3(0.0, tall, 0.0), Vector3(e.x * tall, 0.0, e.y * tall))
	else:                                                      # (tipped as the way rises)
		var k := clampf(slope, -0.5, 0.5)
		var c := 1.0 / sqrt(1.0 + k * k)
		var z := Vector3(e.x, 0.0, e.y)
		b = Basis(Vector3(e.y, 0.0, -e.x), Vector3(0.0, c, 0.0) - z * (k * c), Vector3(0.0, k * c, 0.0) + z * c)
	where = Transform3D(b, Vector3(at.x - dir.y * by, y, at.y + dir.x * by))
	if still_:
		f = frames
		on_ = 0.0
	else:
		var m := fposmod(walked / stride + step, 1.0) * frames
		f = int(m) % frames
		on_ = m - floorf(m)


static func past_at(past: PackedFloat32Array, s: float) -> float:
	var k := clampi(int(s * 4.0), 0, past.size() - 2)
	return lerpf(past[k], past[k + 1], clampf(s * 4.0 - k, 0.0, 1.0))


## A trip of the day at `now` (seconds since dawn; it is between start and end).
func at_time(now: float) -> void:
	var e := now - start
	left = (walks if e <= walks else walks + stay if e <= walks + stay else walks + walks_home + stay) - e
	if e <= walks:
		var s := Movers.along(cum, out_e, length, e, walks, false)
		goes_to(s, false, s >= length)
	elif e <= walks + stay:
		goes_to(length, false, true)
	else:
		goes_to(Movers.along(cum, home_e, length, e - walks - stay, walks_home, true), true, false)


## How much of its good it has with it at `now` (Movers.carries), and is that a bucket still to be filled?
func holds(now: float) -> int:
	if why == 1:
		var e := now - start
		if e <= walks or e > walks + walks_home + stay:
			return 0
		if e >= walks + stay:
			return n
		return clampi(int(floor(float(n) * ((e - walks) / maxf(0.01, stay)) + clampf(beat, 0.0, 0.99))), 0, n)
	if why == 2:
		return 1
	return n if out_yet(now) else 0


## Has it not put its load down yet? (Half way through its stop it does.)
func out_yet(now: float) -> bool:
	return not back and (not still or now < end - walks_home - stay * 0.5)


## How many times as far as it walks it moves here or within a metre from here: it walks beside the middle of the way, so where the way turns sharply it swings round, and where it is steep it goes up as well.
func bend() -> float:
	if _bends.is_empty():
		var own := PackedFloat32Array([1.0])
		var last := path.size() - 1
		for i in range(1, last + 1):
			var long := maxf(0.01, cum[i] - cum[i - 1])
			var a := (path[i] - path[maxi(0, i - 2)]).normalized()
			var b := (path[mini(last, i + 1)] - path[i - 1]).normalized()
			own.append(1.0 + absf(aside) * a.distance_to(b) / long + (absf(ys[i] - ys[i - 1]) / long if not ys.is_empty() else 0.0))
		_bends = own.duplicate()
		for i in range(1, last + 1):
			var k := i + 1
			while k <= last and cum[k - 1] - cum[i] < 1.0:
				_bends[i] = maxf(_bends[i], own[k])
				_bends[k] = maxf(_bends[k], own[i])
				k += 1
	return _bends[_i]


## Every so many pictures is enough, `far` metres off, when it goes `moves` metres in one: so that no step is wider than about a dot and a half on the screen.
static func rests(far: float, moves: float, dots: float) -> int:
	return clampi(int(far * dots / maxf(moves, 0.0001)), 1, 3)
