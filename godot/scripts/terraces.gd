class_name Terraces
extends RefCounted
## K7 (26 Dec 2026): the terraces the player builds. Rules only: nothing here draws (scripts/terrace_view.gd does). Numbers: data/terraces.json.
##
## The bare hill is never changed. The town keeps a list of walls, and the ground is worked out from the hill and that list, afresh each time: so taking a
## wall away is taking it off the list. A wall runs along a height line of the bare hill, E = K x height (K a whole number). What lies uphill of it and
## less than one height above it is filled up level. The flat ends by itself where the hill is that high, and there the next wall up may begin.
##
## The hill between the points of its 1 m grid is taken as the triangles it is drawn with (DrawnGround): the height line, the ground people and houses
## stand on and the ground on the screen are then one and the same.
##
## A wall: {id, isle, K, line, built, crop, paid, site, town, ...}. line = its foot (PackedVector2Array in the sea's metres, the hill on its left as
## TerraceWalls wants it), the two ends where it runs out (`taper`) included. built = 0 to 1, how much of it stands, from its first end.
## crop = "" (bare), "vines", "lemons", "olives". len, w (corner of the grid -> how full the flat is there) and box are worked out, not saved.
##
## TH1 (29 Dec 2026): how high a wall is, is its own: `high`, one of cfg.heights (H, the normal one, is also how far apart the height lines are). A foot stands on one of
## the lines, or right where the flat of a terrace that stands there ends; so K is a whole number or a third of one. While a wall is made higher or lower the old one
## stays in the list, works and keeps its number; the new one stands beside it on the same line, being built, with `instead` = the old one's number. Where the masons
## have been the ground is the new one's (`_fill`), and when the last stone lies it takes the old one's place (finish).

## GROW1 (30 Dec 2026): what he plants takes years to bear (terraces.json crops.kinds.*.bears). A wall remembers since which sunrise its trees stand (`since`; a wall without
## one is full grown, as on every terrace of an older save); where it was made longer the older pieces keep theirs (`older`: [[line, since], ...]); and until the next sunrise
## a crop that was changed can be had back as it was (`before`). Ages are worked out from Records.today when asked, so nothing has to be counted.

static var cfg := {}
static var H := 2.4
static var LEAN := 0.16
static var TAPER := 3.0

static var walls: Array = []
static var some := false                 # is there any wall at all? (asked first by everybody, so that a town without walls pays nothing)
static var version := 0                  # goes up with every change. 0: no wall was ever built in this game
static var turn := 0                     # the same, but never set back: for the drawing
static var new_ground := []              # what has changed since the drawing last looked: [island, Rect2i of its grid]
static var cells := {}                   # island -> {square of its grid -> [[E, Vector4 (how full at its corners k, k+1, k+n+1, k+n), how tilled, how high its flat lies], ...] from below}
static var _by := {}                     # island -> {square -> [ids of the walls in it]}
static var _box := Rect2()               # round all of them
static var _next := 1
static var at_work := false              # N17: is any of them still being built?
const GROWN := -100000                   # GROW1: `since` of what is full grown
static var _news := {}                   # TH1: number of a wall that is being made higher or lower -> the new one that takes its place


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/terraces.json"))
		H = float(cfg.height)
		LEAN = float(cfg.lean)
		TAPER = float(cfg.taper)


## A new game, or before a saved one is read.
static func reset() -> void:
	for w in walls:
		new_ground.append([w.isle, w.box])
	walls = []
	for i in cells:                                            # (emptied, not thrown away: DrawnGround holds on to them)
		(cells[i] as Dictionary).clear()
	_by = {}
	_news = {}
	_box = Rect2()
	some = false
	at_work = false
	version = 0
	turn += 1
	_boxes = {}                                                # (LEVELS: kept for a version, and those begin at 0 again)
	_boxes_for = -1
	_next = 1
	FlatFields.reset()                                         # DEMO-TERR3


# ---------------------------------------------------------------- the ground

## The ground at a spot where a wall has raised it; NAN where none has (then it is the hill's own height). Also asked by several threads at once
## (Households._ask_ahead), so it only reads.
static func ground(x: float, z: float) -> float:
	if not _box.has_point(Vector2(x, z)):
		return NAN
	var i := Island.which(x, z)
	var grid = cells.get(i)
	if grid == null:
		return NAN
	var s: Dictionary = Island.isles[i]
	var at: Vector2 = s.at
	var fx: float = x - at.x + float(s.half)
	var fz: float = z - at.y + float(s.half)
	var n: int = s.n
	var k := int(fz) * n + int(fx)
	var bands = (grid as Dictionary).get(k)
	if bands == null:
		return NAN
	var u := fx - int(fx)
	var v := fz - int(fz)
	var y := _tri(s.h, k, n, u, v)
	var up := 0.0
	var any := false
	for b in bands:
		if y > b[0] and y < b[3]:
			var w := full(b[1], u, v)
			if w > 0.0:
				any = true
				up += lift(y, b[0], w, b[3]) - y
	return y + up if any else NAN


## Has a wall of the player's raised the ground anywhere in the square `r` round this spot? (Rather once too often than once too few.)
static func built_near(at: Vector2, r: float) -> bool:
	if not some or not _box.grow(r).has_point(at):
		return false
	for i: int in cells:
		var s: Dictionary = Island.isles[i]
		var c: Vector2 = at - (s.at as Vector2) + Vector2(float(s.half), float(s.half))
		var n: int = s.n
		var grid: Dictionary = cells[i]
		for z in range(maxi(0, int(c.y - r)), mini(n - 1, int(c.y + r)) + 1):
			for x in range(maxi(0, int(c.x - r)), mini(n - 1, int(c.x + r)) + 1):
				if grid.has(z * n + x):
					return true
	return false


## The rule itself. h = the hill, E = the wall's foot, w = how full the flat is there (0 to 1), top = how high its flat lies. The first LEAN metres of the hill are the
## wall's face. (Where the bands of two walls lie over each other, as while one is made higher, what each adds is added up: their shares are never over 1 together.)
static func lift(h: float, E: float, w: float, top := NAN) -> float:
	if is_nan(top):
		top = E + H
	if h <= E or h >= top or w <= 0.0:
		return h
	return lerpf(h, E + (top - E) * minf(1.0, (h - E) / LEAN), w)


## The hill's height y with all the bands of its square, `c` = at which corner of it (0 to 3, as in a band's Vector4).
static func lift_corner(y: float, bands: Array, c: int) -> float:
	var up := 0.0
	for b in bands:
		if y > b[0] and y < b[3] and b[1][c] > 0.0:
			up += lift(y, b[0], b[1][c], b[3]) - y
	return y + up


# ---- TH1: how high a wall is, and where it stands

static func foot_of(w: Dictionary) -> float:
	return float(w.K) * H


static func high_of(w: Dictionary) -> float:
	return float(w.get("high", H))


static func top_of(w: Dictionary) -> float:
	return float(w.K) * H + float(w.get("high", H))


static func heights() -> Array:
	ready()
	return cfg.heights


## A height above the sea as the number of its line: a whole one on the lines drawn on the hill, else thirds. (The same number for the same height, always.)
static func line_no(E: float) -> Variant:
	var parts := int(cfg.parts)
	var q := roundi(E / H * parts)
	return q / parts if q % parts == 0 else float(q) / parts


## The lines a wall near a spot may have its foot on besides those drawn: where the flat of a terrace that stands right there ends.
static func own_lines(i: int, p: Vector2) -> Array:
	var out := []
	if not some or not _box.grow(4.0).has_point(p):
		return out
	var s: Dictionary = Island.isles[i]
	var f: Vector2 = p - (s.at as Vector2) + Vector2(s.half, s.half)
	for w in walls:
		if w.isle != i or not Rect2(w.box).grow(3.0).has_point(f):
			continue
		var K = line_no(top_of(w))
		if K is float and not out.has(K):
			out.append(K)
	return out


## The hill at a spot of square k (u, v = 0 to 1 across it and down it): it is drawn as two triangles, k to k+n+1 is the side they share.
static func _tri(h: PackedFloat32Array, k: int, n: int, u: float, v: float) -> float:
	var a := h[k]
	var c := h[k + n + 1]
	if u >= v:
		var b := h[k + 1]
		return a + u * (b - a) + v * (c - b)
	var d := h[k + n]
	return a + v * (d - a) + u * (c - d)


## How full the flat is there, from the four corners (x = k, y = k+1, z = k+n+1, w = k+n), over the same triangles.
static func full(q: Vector4, u: float, v: float) -> float:
	return q.x + u * (q.y - q.x) + v * (q.z - q.y) if u >= v else q.x + v * (q.w - q.x) + u * (q.z - q.w)


## The bare hill, whatever was built on it: on island i (-1: the open sea).
static func hill(i: int, p: Vector2) -> float:
	var s: Dictionary = Island.isles[i]
	var f: Vector2 = p - (s.at as Vector2) + Vector2(s.half, s.half)
	var n: int = s.n
	f = f.clamp(Vector2.ZERO, Vector2(n - 1.001, n - 1.001))
	return _tri(s.h, int(f.y) * n + int(f.x), n, f.x - int(f.x), f.y - int(f.y))


## Uphill there: metres up for each metre along.
static func grad(i: int, p: Vector2) -> Vector2:
	return Vector2(hill(i, p + Vector2(0.7, 0)) - hill(i, p - Vector2(0.7, 0)), hill(i, p + Vector2(0, 0.7)) - hill(i, p - Vector2(0, 0.7))) / 1.4


## What a spot is, for plants, trees and whoever keeps off terraces: x = how full the flat is there (0: no wall has touched it), y = metres down for each
## metre along, z = how tilled it is (a bare flat is grass).
static func spot(p: Vector2) -> Vector3:
	if not some or not _box.has_point(p):
		return Vector3.ZERO
	var i := Island.which(p.x, p.y)
	var grid = cells.get(i)
	if grid == null:
		return Vector3.ZERO
	var s: Dictionary = Island.isles[i]
	var f: Vector2 = p - (s.at as Vector2) + Vector2(s.half, s.half)
	var n: int = s.n
	return spot_in(s.h, int(f.y) * n + int(f.x), n, f.x - int(f.x), f.y - int(f.y), (grid as Dictionary).get(int(f.y) * n + int(f.x)))


static func spot_in(h: PackedFloat32Array, k: int, n: int, u: float, v: float, bands) -> Vector3:
	if bands == null:
		return Vector3.ZERO
	var y := _tri(h, k, n, u, v)
	var g := Vector2(h[k + 1] - h[k], h[k + n + 1] - h[k + 1]).length() if u >= v else Vector2(h[k + n + 1] - h[k + n], h[k + n] - h[k]).length()
	var out := Vector3(0.0, 1.0, 0.0)
	var any := false
	for b in bands:
		if y > b[0] and y < b[3]:
			var w := full(b[1], u, v)
			any = true
			out += Vector3(w, steeper(y, b, w), w * float(b[2]))
	return Vector3(minf(out.x, 1.0), g * maxf(out.y, 0.0), out.z) if any else Vector3.ZERO


## How much a band adds to the hill's steepness (1 = the hill's own once more; the wall's face is steep, the flat takes the slope away).
static func steeper(y: float, b: Array, w: float) -> float:
	return w * ((b[3] - b[0]) / LEAN - 1.0 if y < b[0] + LEAN else -1.0)


# ---------------------------------------------------------------- height lines

## Three sides of a triangle a line can cross, each side known by a number: corner * 3 + 0 to the right, 1 down, 2 across (k to k+n+1).
## A triangle is known by square * 2 + 0 (the upper right half) or 1.
static func _side_at(h: PackedFloat32Array, n: int, e: int, E: float) -> Vector2:
	var a := e / 3
	var way: Vector2i = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)][e % 3]
	var ha := h[a]
	var hb := h[a + way.y * n + way.x]
	return Vector2(a % n, a / n) + Vector2(way) * ((E - ha) / (hb - ha))


static func _crossed(h: PackedFloat32Array, n: int, tri: int, E: float) -> Array:
	var k := tri >> 1
	var out := []
	for e in [k * 3, (k + 1) * 3 + 1, k * 3 + 2] if tri & 1 == 0 else [k * 3 + 2, (k + n) * 3, k * 3 + 1]:
		var a: int = e / 3
		if (h[a] >= E) != (h[a + [1, n, n + 1][e % 3]] >= E):
			out.append(e)
	return out


## The triangle on the other side of a side; -1 at the edge of the grid.
static func _over(n: int, tri: int, e: int) -> int:
	var k := e / 3
	var both: Array
	match e % 3:
		0: both = [k * 2, (k - n) * 2 + 1 if k >= n else -1]
		1: both = [k * 2 + 1, (k - 1) * 2 if k % n > 0 else -1]
		_: both = [k * 2, k * 2 + 1]
	var o: int = both[1] if both[0] == tri else both[0]
	return -1 if o < 0 or (o >> 1) % n >= n - 1 or (o >> 1) / n >= n - 1 else o


## The nearest height line to a spot: {isle, K, at, tri}; {} in the open sea or where there is none near.
## `K`: that very line instead of the nearest.
static func snap(p: Vector2, K: Variant = -1) -> Dictionary:
	ready()
	var i := Island.which(p.x, p.y)
	if i < 0:
		return {}
	var h0 := hill(i, p)
	if K < 0:
		K = maxi(1, roundi(h0 / H))
		for o in own_lines(i, p):                              # (TH1)
			if absf(o * H - h0) < absf(K * H - h0):
				K = o
	var E: float = K * H
	var q := p
	for j in 40:                                               # up or down the slope to it
		var off := E - hill(i, q)
		if absf(off) < 0.02:
			break
		var g := grad(i, q)
		q += (g * off / maxf(g.length_squared(), 0.01)).limit_length(0.8)
	var s: Dictionary = Island.isles[i]
	var n: int = s.n
	var from: Vector2 = (s.at as Vector2) - Vector2(s.half, s.half)
	var f := q - from
	var best := {}
	var bd := 9.0
	for iz in range(maxi(0, int(f.y) - 2), mini(n - 1, int(f.y) + 3)):
		for ix in range(maxi(0, int(f.x) - 2), mini(n - 1, int(f.x) + 3)):
			for t in 2:
				var tri := (iz * n + ix) * 2 + t
				var c := _crossed(s.h, n, tri, E)
				if c.size() != 2:
					continue
				var m := Geometry2D.get_closest_point_to_segment(f, _side_at(s.h, n, c[0], E), _side_at(s.h, n, c[1], E))
				if m.distance_squared_to(f) < bd:
					bd = m.distance_squared_to(f)
					best = {"isle": i, "K": K, "at": m + from, "tri": tri}
	return best


## The height line from a snapped spot on, for `most` metres: with the hill on its left (`left`) or on its right. `seen`: the triangles it goes through are noted there.
static func run(from: Dictionary, left: bool, most: float, seen = null) -> PackedVector2Array:
	var s: Dictionary = Island.isles[from.isle]
	var h: PackedFloat32Array = s.h
	var n: int = s.n
	var E: float = from.K * H
	var off: Vector2 = (s.at as Vector2) - Vector2(s.half, s.half)
	var out := PackedVector2Array([from.at])
	var tri: int = from.tri
	var c := _crossed(h, n, tri, E)
	if c.size() != 2:
		return out
	# which of the two sides lies on: the hill on the left as TerraceWalls has it (d.x * up.y - d.y * up.x < 0)
	var a := _side_at(h, n, c[0], E)
	var d := _side_at(h, n, c[1], E) - a
	var k0: int = tri >> 1
	var up := Vector2.ZERO
	for q in [k0, k0 + 1, k0 + n + 1] if tri & 1 == 0 else [k0, k0 + n + 1, k0 + n]:
		up += (Vector2(q % n, q / n) - a) * (h[q] - E)
	var e: int = c[1] if (d.x * up.y - d.y * up.x < 0.0) == left else c[0]
	var first := e
	var long := 0.0
	while true:
		var q := _side_at(h, n, e, E) + off
		var step := out[out.size() - 1].distance_to(q)
		if long + step >= most:
			if step > 1e-6:
				out.append(out[out.size() - 1].lerp(q, (most - long) / step))
			break
		if step > 1e-4:
			out.append(q)
			long += step
		tri = _over(n, tri, e)
		if tri < 0:
			break
		if seen != null:
			seen[tri] = true
		c = _crossed(h, n, tri, E)
		e = c[1] if c[0] == e else c[0]
		if e == first:                                         # all the way round a hilltop
			break
	return out


static func lengths(line: PackedVector2Array) -> PackedFloat32Array:
	var acc := PackedFloat32Array()
	acc.resize(line.size())
	for i in range(1, line.size()):
		acc[i] = acc[i - 1] + line[i].distance_to(line[i - 1])
	return acc


static func at_length(line: PackedVector2Array, acc: PackedFloat32Array, s: float) -> Vector2:
	var i := clampi(acc.bsearch(s), 1, line.size() - 1)
	return line[i - 1].lerp(line[i], clampf((s - acc[i - 1]) / maxf(acc[i] - acc[i - 1], 1e-6), 0.0, 1.0))


## A piece of a line, from s0 to s1 metres along it.
static func piece(line: PackedVector2Array, acc: PackedFloat32Array, s0: float, s1: float) -> PackedVector2Array:
	var out := PackedVector2Array([at_length(line, acc, s0)])
	for i in line.size():
		if acc[i] > s0 + 1e-3 and acc[i] < s1 - 1e-3:
			out.append(line[i])
	out.append(at_length(line, acc, s1))
	return out


## The nearest place on a line: [how far along it, how far away].
static func near_on(line: PackedVector2Array, acc: PackedFloat32Array, p: Vector2) -> Vector2:
	var best := Vector2(0, INF)
	for i in range(1, line.size()):
		var q := Geometry2D.get_closest_point_to_segment(p, line[i - 1], line[i])
		var d := q.distance_squared_to(p)
		if d < best.y:
			best = Vector2(acc[i - 1] + line[i - 1].distance_to(q), d)
	return Vector2(best.x, sqrt(best.y))


# ---------------------------------------------------------------- where a wall may run

## A wall being drawn: it begins at one spot, and to() says what it would be up to the pointer. What was looked at once along the line is kept, so
## that a moving mouse costs next to nothing. `stop`: (spot) -> "" or the word for what stands there (town_stop; none: only the hill is asked).
class Draft:
	var from := {}                       # Terraces.snap
	var stop := Callable()
	var why := ""                        # why no wall can begin here ("": it can)
	var _ways := []                      # the line both ways: [line, its lengths, {metre -> what is in the way there}, {metre -> how deep the flat is}]
	var _own := {}                       # wall -> does it stand on this very line?

	var _bare := false                   # only the hill counts, not the walls that stand
	var high := 0.0                      # TH1: how high it will be
	var but := 0                         # ... and the wall whose place it takes: that one is not in its way
	var had := 0.0                       # ... and how high its flat lies: only ground that is new counts (at_height)

	## `whole`: {isle, K, at, tri} of a line that is wanted from one end to the other, however long, on the bare hill (may_map).
	## `high_`: how high (0: the normal height). `but_`: the wall it takes the place of.
	func _init(at: Vector2, stop_ := Callable(), K: Variant = -1, whole := {}, seen = null, high_ := 0.0, but_ := 0, had_ := 0.0) -> void:
		stop = stop_
		had = had_
		high = high_ if high_ > 0.0 else Terraces.H
		but = but_
		if whole.has("like"):                                  # TH1: the same line at another height: it is not looked for again
			var D: Draft = whole.like
			_bare = D._bare
			from = D.from
			_ways = D._ways.map(func(W: Array) -> Array: return [W[0], W[1], {}, {}])
			why = "" if _bare else ("off" if from.is_empty() else blocked(0, 0))
			if why == "" and not _bare and not has_room(0, 0):
				why = "short"
			return
		_bare = not whole.is_empty()
		from = whole if _bare else Terraces.snap(at, K)
		if from.is_empty():
			why = "off"
			return
		var L: Dictionary = Terraces.cfg.limits
		for left in [false, true]:
			var line := Terraces.run(from, left, INF if _bare else float(L.most_long) + Terraces.TAPER + float(L.turn_over) + 1.0, seen)
			_ways.append([line, Terraces.lengths(line), {}, {}])
		if _bare:
			return
		why = blocked(0, 0)
		if why == "" and not has_room(0, 0):
			why = "short"

	## TH1: the same place on the same line for a wall of another height.
	func other(high_: float) -> Draft:
		return Draft.new(Vector2.ZERO, stop, from.get("K", -1), {"like": self}, null, high_)

	## Is there room for the shortest wall with both its ends round that metre of the line?
	func has_room(side: int, m: int) -> bool:
		var need := ceili(float(Terraces.cfg.limits.least_long) + 2.0 * Terraces.TAPER)
		return _free(side, m, need) + _free(1 - side, -m, need) >= need

	## How many metres on from metre `m` nothing is in the way (looked at for `most` at the most). Under 0: `m` is on the line's other way.
	func _free(side: int, m: int, most: int) -> int:
		for k in range(1, most + 1):
			var at_ := m + k
			if (blocked(side, at_) if at_ >= 0 else blocked(1 - side, -at_)) != "":
				return k - 1
		return most

	func at() -> Vector2:
		return from.at

	## What is in the way of the wall at `m` metres from its beginning, one way (0) or the other (1): "" = nothing.
	func blocked(side: int, m: int) -> String:
		var W: Array = _ways[side]
		if not W[2].has(m):
			W[2][m] = _look(side, m)
		return W[2][m]

	func _look(side: int, m: float) -> String:
		var W: Array = _ways[side]
		var L: Dictionary = Terraces.cfg.limits
		if m > W[1][W[1].size() - 1]:
			return "off"
		var p := _point(side, m)
		var i: int = from.isle
		var E: float = from.K * Terraces.H
		if E < float(L.foot):
			return "low"
		var over := float(L.turn_over)
		if had == 0.0 and rad_to_deg(absf((p - _point(side, m - over)).angle_to(_point(side, m + over) - p))) > float(L.turn):
			return "turn"
		var g := Terraces.grad(i, p)
		if g.length() < 0.02:
			return "deep"
		var up := g.normalized()
		var hit := _taken(p - up * float(L.front), i, E, false) if had == 0.0 else ""
		if hit == "" and had == 0.0:
			hit = _taken(p, i, E)
		if stop.is_valid() and had == 0.0:                                    # its stones are left out on trodden earth (TerraceWalls.rehide): none of that before it or beside its ends
			var along_ := up.orthogonal() * float(L.ends_clear)
			for q in [p - up * float(L.stones_clear), p + along_, p - along_, p + (along_ + up * float(L.ends_clear)) * 0.65, p - (along_ - up * float(L.ends_clear)) * 0.65, p + (along_ - up * float(L.ends_clear)) * 0.65, p - (along_ + up * float(L.ends_clear)) * 0.65]:
				if hit == "":
					hit = stop.call(q)
		if hit != "":
			return hit
		var q := p                                             # up the slope to where the hill is as high as the flat
		var deep := 0.0
		while true:
			var h := Terraces.hill(i, q)
			if h >= E + high - 0.005:
				break
			if deep > float(L.most_deep):
				return "deep"
			g = Terraces.grad(i, q)
			var sl := g.length()
			if sl > 0.03 and g.dot(up) > -0.5 * sl:
				up = g / sl
			var step := clampf((E + high - h) / maxf(sl, 0.15), 0.1, 0.8)
			q += up * step
			deep += step
			hit = _taken(q, i, E) if h > had - 0.05 else ""
			if hit != "":
				return hit
		var flat := p.distance_to(q) * (1.0 - Terraces.LEAN / high)      # (the wall's own face takes the rest)
		if flat < float(L.least_deep):
			return "steep"
		if m == roundf(m):
			W[3][int(m)] = flat
		return _taken(q + up * float(L.behind), i, E, false) if had < E + high - 0.01 else ""

	func _taken(p: Vector2, i: int, E: float, own := true) -> String:      # (own: ground that is raised; before and behind it only the town's things matter)
		var t := Terraces.land_stop(i, p) if own else ""
		if t != "":
			return t
		if Terraces.some and not _bare:
			for id in Terraces.walls_at(p):
				var w := Terraces.wall(id)
				if int(id) != but and w.K * Terraces.H < E + high - 0.01 and Terraces.top_of(w) > E + 0.01 and (Terraces.under_way(w) or not _same(w)):
					return "wall_works" if Terraces.under_way(w) else "wall"
		return stop.call(p) if stop.is_valid() else ""

	func _same(w: Dictionary) -> bool:
		if not _own.has(w.id):
			_own[w.id] = false
			for W in _ways if absf(w.K * Terraces.H - from.K * Terraces.H) < 0.01 and absf(Terraces.high_of(w) - high) < 0.01 else []:      # (TH1: one of another height is not the same wall)
				for q in w.line:
					if Terraces.near_on(W[0], W[1], q).y < 0.05:
						_own[w.id] = true
						return true
		return _own[w.id]

	## Where on this line a spot is: x = which way (0 or 1), y = how many metres from the beginning, z = how far beside the line.
	func place(p: Vector2) -> Vector3:
		var a := Terraces.near_on(_ways[0][0], _ways[0][1], p)
		var b := Terraces.near_on(_ways[1][0], _ways[1][1], p)
		return Vector3(0, a.x, a.y) if a.y <= b.y else Vector3(1, b.x, b.y)

	## A spot on it: metres from the beginning, under 0 the other way.
	func along_it(s: float) -> Vector2:
		return _point(0, s)

	## Along the line: under 0 it goes on the other way.
	func _point(side: int, s: float) -> Vector2:
		if s < 0.0:
			side = 1 - side
			s = -s
		return Terraces.at_length(_ways[side][0], _ways[side][1], s)

	## The wall up to the place on the line nearest to `p`:
	## {ok, isle, K, line, long (without its two ends), len (with them), deep: [least, most], stone, at (where the pointer's post stands), stops (what it stops at, "" = nothing), why (why there is none)}
	func to(p: Vector2) -> Dictionary:                          # (ok = false: `asked` is how far along the pointer was, `why` or `stops` what is in the way)
		if why != "":
			return {"ok": false, "why": why}
		var a := Terraces.near_on(_ways[0][0], _ways[0][1], p)
		var b := Terraces.near_on(_ways[1][0], _ways[1][1], p)
		var side := 0 if a.y <= b.y else 1
		return along(side, a.x if side == 0 else b.x)

	func along(side: int, s: float) -> Dictionary:
		var L: Dictionary = Terraces.cfg.limits
		var T := Terraces.TAPER
		var asked := s
		s = minf(s, float(L.most_long))
		var stops := ""
		var s0 := 0.0
		for m in range(1, ceili(T) + 1):                       # its first end needs room behind the first click: else the wall begins a little later
			if blocked(1 - side, m) != "":
				s0 = T - m + 1.0
				break
		var s1 := s
		for m in range(1, ceili(s + T) + 1):
			var t := blocked(side, m)
			if t != "":
				s1 = minf(s, m - 1.0 - T)
				if s1 < s:
					stops = t
				break
		if s1 - s0 < float(L.least_long):                      # a gap so short that neither way from here is long enough by itself: then the wall takes all of it
			var need := ceili(float(L.least_long) + 2.0 * T)
			var on_ := _free(side, 0, need)
			var back := _free(1 - side, 0, need)
			if on_ + back >= need and on_ - maxf(T, 2.0 * T - back) < float(L.least_long) and back - maxf(T, 2.0 * T - on_) < float(L.least_long):
				s0 = T - back
				s1 = on_ - T
				stops = blocked(side, on_ + 1)
		if s1 - s0 < float(L.least_long):
			return {"ok": false, "why": stops if stops != "" else "short", "stops": stops, "at": _point(side, s), "side": side, "asked": asked}
		var line := PackedVector2Array()
		if s0 < T - 1e-3:
			line = Terraces.piece(_ways[1 - side][0], _ways[1 - side][1], maxf(0.0, -s1 - T), T - s0)
			line.reverse()
			if s1 + T > 1e-3:
				line.remove_at(line.size() - 1)
		if s1 + T > 1e-3:
			line.append_array(Terraces.piece(_ways[side][0], _ways[side][1], maxf(0.0, s0 - T), s1 + T))
		if side == 0:                                          # (that way the hill lies on the right)
			line.reverse()
		var deep := [INF, 0.0]
		for m in range(ceili(s0), floori(s1) + 1):
			var d: float = _ways[side][3].get(m, NAN) if m >= 0 else _ways[1 - side][3].get(-m, NAN)
			if not is_nan(d):
				deep = [minf(deep[0], d), maxf(deep[1], d)]
		var plan := {"ok": true, "isle": from.isle, "K": from.K, "high": high, "line": line, "long": s1 - s0, "len": s1 - s0 + 2.0 * T, "deep": deep, "stops": stops, "why": "", "at": _point(side, s1), "side": side, "asked": asked}
		plan["stone"] = Terraces.stone_for(Terraces.new_metres(plan), high)
		return plan


## LEVELS (31 Dec 2026): how far it is from p along `way` to the wall of a terrace that stands, within `far` metres; INF where none is. Where a wall runs out at its end and the ground
## steps by less than `least` (levels.step) it is no wall. (The line of a wall is its foot; its upper edge lies a hand further in.)
static func wall_from(p: Vector2, way: Vector2, far: float) -> float:
	var out := INF
	if not some:
		return out
	var to := p + way * far
	for w in walls:
		if under_way(w) or not new_of(w).is_empty():
			continue
		var B := _box_of(w)
		if not B.intersects(Rect2(p, Vector2.ZERO).expand(to)):
			continue
		var line: PackedVector2Array = w.line
		for i in line.size() - 1:
			var x = Geometry2D.segment_intersects_segment(p, to, line[i], line[i + 1])
			if x == null or (x as Vector2).distance_to(p) >= out:
				continue
			if step_at(line, i, x) >= float(cfg.levels.step):
				out = (x as Vector2).distance_to(p)
	return out


static func wall_between(a: Vector2, b: Vector2) -> bool:
	return some and not is_inf(wall_from(a, (b - a).normalized(), a.distance_to(b)))


## How high the wall stands at the spot x of piece i of its line.
static func step_at(line: PackedVector2Array, i: int, x: Vector2) -> float:
	var n := (line[i + 1] - line[i]).normalized().orthogonal() * 0.7
	return absf(PlotField.height_raw(x.x + n.x, x.y + n.y) - PlotField.height_raw(x.x - n.x, x.y - n.y))


static var _boxes := {}
static var _boxes_for := -1
static func _box_of(w: Dictionary) -> Rect2:
	if _boxes_for != version:
		_boxes_for = version
		_boxes = {}
	if not _boxes.has(w.id):
		var B := Rect2(w.line[0], Vector2.ZERO)
		for q in w.line:
			B = B.expand(q)
		_boxes[w.id] = B.grow(0.5)
	return _boxes[w.id]


## The stretches of the walls that stand where they are high enough to be in a road's way: lines.
static func standing_lines() -> Array:
	var out := []
	for w in (walls if some else []):
		if under_way(w) or not new_of(w).is_empty():
			continue
		var bit := PackedVector2Array()
		var line: PackedVector2Array = w.line
		for i in line.size() - 1:
			if step_at(line, i, (line[i] + line[i + 1]) * 0.5) >= float(cfg.levels.step):
				if bit.is_empty():
					bit.append(line[i])
				bit.append(line[i + 1])
			elif not bit.is_empty():
				out.append(bit)
				bit = PackedVector2Array()
		if bit.size() > 1:
			out.append(bit)
	return out


## TH1: a wall that stands, at another height: all of its line, or not at all. {ok, isle, K, high, line, long, len, deep, why ("" = it can), stone (what it takes more), less (the stone
## of the part that goes), old (its number)}. `stop` = town_stop round it.
static func at_height(w: Dictionary, high: float, stop := Callable()) -> Dictionary:
	ready()
	var acc := lengths(w.line)
	var long := acc[acc.size() - 1]
	var P := {"ok": true, "isle": w.isle, "K": w.K, "high": high, "line": w.line, "long": maxf(1.0, long - 2.0 * TAPER), "len": long, "deep": [INF, 0.0], "stops": "", "why": "", "side": 1, "asked": long, "old": w.id}
	var s := TAPER
	while s <= long - TAPER + 0.01:                            # (a draft looks as far as one wall may be long: a joined one takes several)
		var d := Draft.new(at_length(w.line, acc, s), stop, w.K, {}, null, high, w.id, top_of(w))
		if d.from.is_empty():
			P.why = "off"
			break
		var from := -floori(TAPER) if s < TAPER + 0.01 else 0
		for m in range(from, ceili(minf(float(cfg.limits.most_long), long - s)) + 1):
			var side := 1 if m >= 0 else 0
			if P.why == "":
				P.why = d.blocked(side, absi(m))
			else:
				d.blocked(side, absi(m))
			var deep: float = d._ways[side][3].get(absi(m), NAN)
			if not is_nan(deep) and s + m >= TAPER - 0.5 and s + m <= long - TAPER + 0.5:
				P.deep = [minf(P.deep[0], deep), maxf(P.deep[1], deep)]
		s += float(cfg.limits.most_long)
	if P.deep[1] <= 0.0:
		P.deep = [0.0, 0.0]
	P.ok = P.why == ""
	var had := stone_for(P.long, high_of(w))
	var takes := stone_for(P.long, high)
	P["stone"] = maxi(0, takes - had)
	P["less"] = mini(maxi(0, had - takes), int(w.paid))
	return P


## What the hill itself says about a spot: "" = a terrace may be there.
static func land_stop(i: int, p: Vector2) -> String:
	var s: Dictionary = Island.isles[i]
	var L: Dictionary = cfg.limits
	var n: int = s.n
	var f: Vector2 = p - (s.at as Vector2) + Vector2(s.half, s.half)
	var x := roundi(f.x)
	var z := roundi(f.y)
	var far := maxi(int(L.old_clear), int(L.rock_clear)) + 1
	if x < far or z < far or x >= n - far or z >= n - far:
		return "off"
	var rock := rock_of(i)
	if not rock.is_empty():
		var r := int(L.rock_clear)
		var from := int(L.rock_from)
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var k := (z + dz) * n + x + dx
				if rock[k] > from or rock[n * n + k] > 0:      # (under the rock, or where the ground gives way to it; less is only bare earth before it)
					return "rock"
	var tw: PackedFloat32Array = s.tw
	var o := int(L.old_clear)
	for dz in [-o, 0, o]:
		for dx in [-o, 0, o]:
			if tw[(z + dz) * n + x + dx] > 0.0:
				return "old"
	for r in _areas(i):
		if p.distance_squared_to(r[0]) < r[1]:
			return r[2]
	return ""


## The whole sea seen from above, two numbers for each square metre: 255 = the height line there can carry a wall, 0 = it cannot (rock, too steep, too gentle,
## the quarry, the shore, or no room for the shortest wall); and 255 = the island's own old terraces, where no lines are drawn. For the height lines on the hill
## while the tool is in hand. It comes from the very rule that is asked at a click (Draft), all along every height line, so that a cream line keeps its promise; the
## ground between two lines goes with the nearer one. The town is not in it. {from, w, h, cell, bytes}.
## main.gd's island files are read first (map_ready), then it is made beside the game, once.
static func map_ready() -> void:
	ready()
	for i in Island.isles.size():
		rock_of(i)
		_areas(i)


static var may := {}                     # what came out, once made (terrace_view.gd)
static func may_map(lines := []) -> Dictionary:           # (lines: may_lines of every island, if already looked up)
	var box := Rect2()
	for s in Island.isles:
		var r := Rect2((s.at as Vector2) - Vector2(s.half, s.half), Vector2(s.half, s.half) * 2.0)
		box = r if box.size == Vector2.ZERO else box.merge(r)
	var wide := int(box.size.x) + 1
	var high := int(box.size.y) + 1
	var out := PackedByteArray()
	out.resize(wide * high * 2)
	var near := PackedByteArray()                              # how far the nearest line looked at is (tenths of a metre + 1; 0: none yet)
	near.resize(wide * high)
	var edge := PackedInt32Array()                             # the squares the lines go through
	for i in Island.isles.size():
		var s: Dictionary = Island.isles[i]
		var n: int = s.n
		var tw: PackedFloat32Array = s.tw
		var from: Vector2 = (s.at as Vector2) - Vector2(s.half, s.half) - box.position
		for z in range(1, n - 1):
			for x in range(1, n - 1):
				var k := z * n + x
				if tw[k] > 0.0 or tw[k + 1] > 0.0 or tw[k + n] > 0.0 or tw[k - 1] > 0.0 or tw[k - n] > 0.0:
					out[(int(z + from.y) * wide + int(x + from.x)) * 2 + 1] = 255
		for piece_ in (lines[i] if not lines.is_empty() else may_lines(i)):
			for j in piece_[0].size():
				var p: Vector2 = piece_[0][j] - box.position
				var good := 255 if piece_[1][j] else 0
				for z in range(maxi(0, int(p.y - 0.5)), mini(high, int(p.y - 0.5) + 2)):
					for x in range(maxi(0, int(p.x - 0.5)), mini(wide, int(p.x - 0.5) + 2)):
						var k := z * wide + x
						var d := 1 + int(10.0 * Vector2(x + 0.5, z + 0.5).distance_to(p))
						if near[k] == 0 or d < near[k]:
							if near[k] == 0:
								edge.append(k)
							near[k] = d
							out[k * 2] = good
	for round_ in 9:                                           # outwards from the lines
		var on := PackedInt32Array()
		for k in edge:
			for q in [k + 1, k - 1, k + wide, k - wide]:
				if q >= 0 and q < near.size() and near[q] == 0:
					near[q] = 255
					out[q * 2] = out[k * 2]
					on.append(q)
		edge = on
	return {"from": box.position, "w": wide, "h": high, "cell": 1, "bytes": out}


static var let_go := false                # the town goes while the lines are worked out beside the game (TerraceView): break them off, nobody will ask for them


## Every height line of an island a wall may have its foot on, a spot for each half metre and whether a wall can run there: [[spots, yes or no], ...].
static func may_lines(i: int, every_height := true) -> Array:      # (false: only for a wall of the normal height)
	var s: Dictionary = Island.isles[i]
	var h: PackedFloat32Array = s.h
	var n: int = s.n
	var off: Vector2 = (s.at as Vector2) - Vector2(s.half, s.half)
	var seen := {}                                             # K -> the triangles its lines go through
	var out := []
	var need := ceili(float(cfg.limits.least_long) + 2.0 * TAPER) + 1      # (a metre more than it takes: the click counts its metres from another spot)
	var foot := float(cfg.limits.foot)
	for z in range(1, n - 2):
		if let_go:
			return out
		for x in range(1, n - 2):
			var k := z * n + x
			var top := maxf(maxf(h[k], h[k + 1]), maxf(h[k + n], h[k + n + 1]))
			if top < foot:
				continue
			var low := minf(minf(h[k], h[k + 1]), minf(h[k + n], h[k + n + 1]))
			for K in range(maxi(1, ceili(maxf(low, foot) / H)), floori(top / H) + 1):
				var mine: Dictionary = seen.get_or_add(K, {})
				for t in 2:
					var tri := k * 2 + t
					if mine.has(tri):
						continue
					var c := _crossed(h, n, tri, K * H)
					if c.size() != 2:
						continue
					mine[tri] = true
					var at := (_side_at(h, n, c[0], K * H) + _side_at(h, n, c[1], K * H)) * 0.5 + off
					var D := Draft.new(at, Callable(), K, {"isle": i, "K": K, "at": at, "tri": tri}, mine)
					var on: PackedVector2Array = D._ways[0][0]
					var ring := on.size() > 3 and on[on.size() - 1].distance_to(on[0]) < 1.5      # (all the way round a hilltop: one way is all of it)
					var ahead := floori(D._ways[0][1][-1])
					var back := 0 if ring else floori(D._ways[1][1][-1])
					var free := PackedByteArray()                  # a number for each half metre: looked at every metre first, and between them where that leaves room for a wall
					free.resize((back + ahead) * 2 + 1)
					var others := []                               # TH1: too gentle for a wall of the normal height: may be right for a lower one; too steep: for a higher one
					for high in cfg.heights:
						others.append([] if high == H or not every_height else [D.other(high), "deep" if high < H else "steep", {}])
					for m in range(-back, ahead + 1):
						var no := D.blocked(0, m) if m >= 0 else D.blocked(1, -m)
						free[(m + back) * 2] = int(no == "")
						for o in (others if no == "deep" or no == "steep" else []):
							if not o.is_empty() and o[1] == no:
								for q in range(maxi(m - need, -back), mini(m + need, ahead) + 1):
									o[2][q] = true
					_sure(D, free, back, need, ring)
					for o in others:
						if o.is_empty() or o[2].is_empty():
							continue
						var free_o := PackedByteArray()
						free_o.resize(free.size())
						for m in o[2]:
							free_o[(m + back) * 2] = int((o[0].blocked(0, m) if m >= 0 else o[0].blocked(1, -m)) == "")
						_sure(o[0], free_o, back, need, ring)
						for q in free.size():
							free[q] |= free_o[q]
					var spots := PackedVector2Array()
					var yes := []
					for q in free.size():                      # (its last half metre is red: a hand is not that exact)
						spots.append(D._point(0, q * 0.5 - back))
						yes.append(free[q] == 1 and (q == 0 or free[q - 1] == 1) and (q == free.size() - 1 or free[q + 1] == 1))
					out.append([spots, yes])
	return out


## A number for each half metre of a line, looked at every whole metre so far: between them where that leaves room for a wall, and no stretch too short for one.
static func _sure(D: Draft, free: PackedByteArray, back: int, need: int, ring: bool) -> void:
	for q in range(1, free.size(), 2):
		free[q] = free[q - 1] & free[q + 1]
	_long_only(free, need * 2, ring)
	for q in range(1, free.size(), 2):
		if free[q] == 1:
			var m := q * 0.5 - back
			free[q] = int((D._look(0, m) if m >= 0.0 else D._look(1, -m)) == "")
	_long_only(free, need * 2, ring)


## Stretches of ones that are shorter than `need` steps are taken out. ring: its end is its beginning.
static func _long_only(free: PackedByteArray, need: int, ring: bool) -> void:
	var count := free.size()
	var first := maxi(0, free.find(0)) if ring else 0          # (begin where something is in the way, so that no stretch is cut in two)
	var j := 0
	while j < count:
		var e := j
		while e < count and free[(first + e) % count] == 1:
			e += 1
		if e - j - 1 < need:
			for q in range(j, e):
				free[(first + q) % count] = 0
		j = e + 1


static var _rocks := {}                  # island -> Cliffs.rock_map
static func rock_of(i: int) -> PackedByteArray:
	if not _rocks.has(i):
		var s: Dictionary = Island.isles[i]
		_rocks[i] = Cliffs.rock_map(str(s.name), int(s.n))
	return _rocks[i]


## GOAT1: does the solid rock of a cliff stand on this spot? (its skin is drawn over the ground: who stands there is inside it)
static func on_rock(p: Vector2) -> bool:
	var i := Island.which(p.x, p.y) if Island.n > 0 and PlotField.land == "island" else -1
	if i < 0:
		return false
	var s: Dictionary = Island.isles[i]
	var rock := rock_of(i)
	var n: int = s.n
	var x := roundi(p.x - (s.at as Vector2).x + float(s.half))
	var z := roundi(p.y - (s.at as Vector2).y + float(s.half))
	if rock.is_empty() or x < 0 or z < 0 or x >= n or z >= n:
		return false
	return rock[z * n + x] > int(cfg.limits.rock_from)


static var _keep := {}                   # island -> [[middle, how far squared, word], ...]: the quarry, the clay, the woods, the springs
static func _areas(i: int) -> Array:
	if not _keep.has(i):
		var out := []
		for kind in cfg.limits.keep_off:
			for r in Island.resources(str(kind), i):
				out.append([r.at, pow(float(r.radius), 2.0), str(kind)])
		var springs := Island.springs()
		Households.ready()
		for q in Households.cfg.springs.get("island", []):
			springs.append(Vector2(q[0], q[1]))
		for q in springs:
			out.append([q, pow(float(cfg.limits.spring_clear), 2.0), "spring"])
		_keep[i] = out
	return _keep[i]


## What stands or is planned in the town within `far` metres of `mid`, for Draft: (spot) -> its word, "" = nothing. The list is QuayTool.world's (houses,
## approved plots, piazzas, everything placed, lanes), and what is levelled, and the ramps down to open ground.
static func town_stop(f: PlotField, mid: Vector2, far: float) -> Callable:
	var world: Callable = f.quays().world(mid, far).stop
	var more := []
	for P in Levelling.pads:
		var c: Vector2 = P.get("at", P.get("c", Vector2.INF))
		if c.distance_to(mid) < far + 40.0:
			more.append(P)
	var ramps := f.ramps().on_ground().map(func(r): return Ramps.shape(r, 0.0, 0.5)).map(func(r): return PackedVector2Array(r))
	var wide := f.plots.half_w + float(cfg.limits.lane_clear)
	return func(p: Vector2) -> String:
		var t: String = world.call(p)
		if t != "":
			return t
		if f.plots.lane_dist(p) < wide or not is_nan(f.banks.at(p)):      # (KA3: nor on the earth that goes from a lane up to the hill)
			return "lane"
		if not more.is_empty() and absf(Levelling.apply(p.x, p.y, 1000.0) - 1000.0) > 0.001:
			return "pad"
		for r in ramps:
			if Geometry2D.is_point_in_polygon(p, r):
				return "ramp"
		return ""


## In plain words, for "It stops at ..." and "Not here: ...".
static func word(what: String) -> String:
	ready()
	return str(cfg.words.get(what, "a " + what if what != "" else ""))


# ---------------------------------------------------------------- the list

static func wall(id: int) -> Dictionary:
	for w in walls:
		if w.id == id:
			return w
	return {}


## Which walls raise the ground at a spot, or may (its square of the grid).
static func walls_at(p: Vector2) -> Array:
	var i := Island.which(p.x, p.y)
	if not _by.has(i):
		return []
	var s: Dictionary = Island.isles[i]
	var f: Vector2 = p - (s.at as Vector2) + Vector2(s.half, s.half)
	return _by[i].get(int(f.y) * int(s.n) + int(f.x), [])


## N26: is this a square of flat ground that he has planted (finished or being built)? The same squares as in area().
static func planted_at(p: Vector2) -> bool:
	for id in walls_at(p):
		var w := wall(id)
		if not is_crop(str(w.crop)):
			continue
		var s: Dictionary = Island.isles[w.isle]
		var q := (p - (s.at as Vector2) + Vector2(s.half, s.half)).round()
		var i := int(q.y) * int(s.n) + int(q.x)
		if float(w.w.get(i, 0.0)) > 0.5 and s.h[i] > w.K * H + LEAN and s.h[i] < top_of(w):
			return true
	return false


## The wall somebody points at: whose flat or face is there. {} = none.
static func wall_at(p: Vector2) -> Dictionary:
	var i := Island.which(p.x, p.y)
	for id in walls_at(p):
		var w := wall(id)
		var h := hill(i, p)
		if h > w.K * H - 0.05 and h < top_of(w) and (_full_here(w, p, true) if under_way(w) else spot(p).x) > 0.0:
			return w if new_of(w).is_empty() else new_of(w)
	return {}


static func stone_for(metres: float, high := 0.0) -> int:      # (stone_per_m is for a wall of the normal height; a higher one takes more in proportion)
	return maxi(1, ceili(metres * float(cfg.cost.stone_per_m) * (high / H if high > 0.0 else 1.0) - 0.01)) if metres > 0.5 else 0


## How many metres of a planned wall are new: what already stands on the same line is not paid again.
static func new_metres(plan: Dictionary) -> float:
	var u := _joined(plan)
	var had := 0.0
	for w in u.with:
		had += maxf(0.0, w.len - 2.0 * TAPER)
	return u.len - 2.0 * TAPER - had


## Build a planned wall (Draft.to). What stands on the same line within `join` metres becomes one wall with it: that one keeps its number and its crop.
## Returns the wall. more: crop, town, paid, built.
static func add(plan: Dictionary, more := {}) -> Dictionary:
	ready()
	var u := _joined(plan)
	var w := {"id": _next, "isle": plan.isle, "K": plan.K, "high": high_of(plan), "line": u.line, "built": 1.0, "crop": "", "paid": 0, "site": {}, "town": 0, "root": plan.line[plan.line.size() / 2], "since": GROWN}
	w.merge(more, true)
	if not u.with.is_empty():
		var old: Dictionary = u.with[0]
		w.id = old.id
		rows(old)
		w.root = old.get("stand", old.get("root", w.root))      # (a short wall's trees stand evenly: the longer one goes on from the first of them)
		w.crop = joined_crop(u.with, str(w.crop))
		for o in u.with:
			if not (o.get("keep", []) as Array).is_empty() and str(o.crop) == str(w.crop):
				w["keep"] = (w.get("keep", []) as Array) + o.keep
			if is_crop(str(w.crop)) and str(o.crop) == str(w.crop):      # GROW1: the old piece keeps its age, the new one begins at nothing
				w["older"] = (w.get("older", []) as Array) + o.get("older", []) + [[o.line, int(o.get("since", GROWN))]]
			w.paid = int(w.paid) + int(o.paid)
			_take(o)
	else:
		_next += 1
	_put(w)
	return w


# ---- N17 (27 Dec 2026): a wall that is still being built. It stands in the list from the day it is begun, by itself, with
#   built: how much of its ground is raised (0 to 1), `site`: what of its stone has come (scripts/harbour_site.gd, as for a quay), or `laying`: all of its stone
#   is there and the masons lay the last of it; next_crop: what is planted when it is finished; skip: metres at both ends that an older wall holds already; far:
#   it is begun at the far end of its line; kind and at: so that harbour_site.gd can treat it as it treats a quay.
# Its ground is taken from the first day (squares), nobody can work it (crop is empty), and when the last stone lies it is built as every wall is (finish).
# How far it is, is worked out in scripts/terrace_work.gd.

static func under_way(w: Dictionary) -> bool:
	return not (w.get("site", {}) as Dictionary).is_empty() or w.has("laying")


## Begin a planned wall. more: town, next_crop, and site or laying. Where it is joined on to walls that stand, it is only the new piece, reaching a little into them.
static func begin(plan: Dictionary, more: Dictionary) -> Dictionary:
	ready()
	var u := _joined(plan)
	var line: PackedVector2Array = u.line
	var skip := [0.0, 0.0]
	if not u.with.is_empty():
		var acc := lengths(line)
		var from := INF                                        # the first and the last metre that no older wall holds
		var to := 0.0
		for m in range(0, ceili(u.len) + 1):
			var p := at_length(line, acc, minf(m, u.len))
			if not u.with.any(func(o) -> bool: return near_on(o.line, lengths(o.line), p).y < 0.05):
				from = minf(from, m)
				to = m
		if from > to:                                          # (only the slopes at two ends that meet)
			from = u.len * 0.5
			to = from
		var a := maxf(0.0, from - 2.0 * TAPER)
		var b := minf(u.len, to + 2.0 * TAPER)
		skip = [TAPER if from > 0.5 else 0.0, TAPER if to < u.len - 0.5 else 0.0]
		line = piece(line, acc, a, b)
	var w := {"id": _next, "isle": plan.isle, "K": plan.K, "high": high_of(plan), "line": line, "built": 0.0, "crop": "", "paid": 0, "site": {}, "town": 0, "root": plan.line[plan.line.size() / 2],
		"kind": "terrace", "skip": skip, "far": int(plan.get("side", 1)) == 0, "next_crop": ""}
	w.merge(more, true)
	_next += 1
	var first: Vector2 = line[line.size() - 1] if w.far else line[0]
	var on: Vector2 = (line[line.size() - 2] if w.far else line[1]).direction_to(first)
	var down := -grad(w.isle, first).normalized()
	w["at"] = first + on * 1.5 + down * 2.0                    # (where the carriers put its stone)
	_put(w)
	return w


## TH1: begin to make a wall that stands higher or lower (plan = Draft.all_of). more: town, and site or laying. The old one stays as it is, for its families too, until the
## last stone lies.
static func begin_again(old: Dictionary, plan: Dictionary, more: Dictionary) -> Dictionary:
	ready()
	var w := {"id": _next, "isle": old.isle, "K": old.K, "high": high_of(plan), "line": old.line, "built": 0.0, "crop": "", "paid": 0, "site": {}, "town": old.town, "root": old.get("root", old.line[0]),
		"kind": "terrace", "skip": [0.0, 0.0], "far": false, "next_crop": old.crop, "instead": old.id}
	w.merge(more, true)
	_next += 1
	var first: Vector2 = old.line[0]
	w["at"] = first + (old.line[1] as Vector2).direction_to(first) * 1.5 - grad(w.isle, first).normalized() * 2.0
	_put(w)
	return w


## The one that takes this wall's place, being built; {} = none.
static func new_of(w: Dictionary) -> Dictionary:
	return _news.get(w.get("id", 0), {})


## The wall whose place this one will take; {} = none.
static func old_of(w: Dictionary) -> Dictionary:
	return wall(int(w.instead)) if w.has("instead") else {}


## The last stone lies: it is a wall like every other, joined to those beside it, and planted. Returns {wall, were: [those it was joined with]}.
static func finish(w: Dictionary) -> Dictionary:
	if w.has("instead"):                                          # TH1: it takes the old one's place, with its number and its crop
		var old := old_of(w)
		_take(w)
		_take(old)
		var n_crop := str(w.next_crop)
		var n := {"id": old.id, "isle": old.isle, "K": old.K, "high": high_of(w), "line": old.line, "built": 1.0, "crop": n_crop, "paid": maxi(0, int(old.paid) + int(w.paid) - int(w.get("less", 0))),
			"site": {}, "town": old.town, "root": old.get("root", old.line[0]), "keep": keep_of(old) if n_crop == str(old.crop) else [], "since": int(old.get("since", GROWN)) if n_crop == str(old.crop) else Records.today}
		if n_crop == str(old.crop):                              # GROW1: higher or lower, its trees are the same trees
			n["older"] = old.get("older", [])
		_put(n)
		return {"wall": n, "were": [old]}
	var plan := {"isle": w.isle, "K": w.K, "high": high_of(w), "line": w.line}
	_take(w)
	var were := joins(plan)
	return {"wall": add(plan, {"id": w.id, "town": w.town, "paid": w.paid, "crop": w.next_crop, "root": w.root, "since": Records.today}), "were": were}


## So much of its ground is raised now (0 to 1): only the corners that changed are worked out again, and only the box round them is told to the drawing.
static func grow(w: Dictionary, share: float) -> void:
	var was: Dictionary = w.w
	var gave: Dictionary = w.get("gives", {})
	w["built"] = share
	_grown(w)
	var n: int = Island.isles[w.isle].n
	var box := Rect2i()
	var squares := {}
	for list in [[w.whole, was, w.w], [w.get("gives", {}), gave, w.get("gives", {})]]:      # (TH1: and where the old one gives way)
		for q in list[0]:
			if list[2].get(q, 0.0) == list[1].get(q, 0.0):
				continue
			var r := Rect2i(q % n - 1, q / n - 1, 2, 2)
			box = r if box.size == Vector2i.ZERO else box.merge(r)
			for k in [q, q - 1, q - n, q - n - 1]:
				squares[k] = true
	if squares.is_empty():
		return
	for k in _squares_of(w):
		if squares.has(k):
			_fill(k, w.isle, _by[w.isle].get(k, []))
	version += 1
	turn += 1
	new_ground.append([w.isle, box, true])


## The squares a wall's work changes: its own, and those of the one it takes the place of.
static func _squares_of(w: Dictionary) -> Array:
	var old := old_of(w)
	if old.is_empty():
		return w.squares
	if not w.has("both"):
		var all := {}
		for k in w.squares + old.squares:
			all[k] = true
		w["both"] = all.keys()
	return w.both


## Something is worked out as if a wall that is being built were finished (how its stones will lie), or (TH1, `begun`) not begun yet. Nobody else sees it.
static func as_finished(w: Dictionary, what: Callable, begun := false) -> void:
	var was: Dictionary = w.w
	var gave = w.get("gives")
	w["w"] = {} if begun else w.get("whole", w.w)
	if gave != null:
		w["gives"] = {}
		for q in ({} if begun else old_of(w).w):
			w.gives[q] = 1.0
	for k in _squares_of(w):
		_fill(k, w.isle, _by[w.isle].get(k, []))
	what.call()
	w["w"] = was
	if gave != null:
		w["gives"] = gave
	for k in _squares_of(w):
		_fill(k, w.isle, _by[w.isle].get(k, []))


## TH1: something is worked out as if a planned wall stood there instead of `old` ({} = none): how it would look (TerracePlan). Nobody else sees it. The plan as a wall is handed over.
static func as_if(plan: Dictionary, old: Dictionary, what: Callable) -> void:
	var w := shape(plan)
	w.merge({"id": -1, "crop": old.get("crop", ""), "root": old.get("root", plan.line[0]), "paid": 0, "site": {}, "town": 0})
	var by: Dictionary = _by.get_or_add(w.isle, {})
	var news := _news
	_news = _news.duplicate()
	var squares := {}
	for k in w.squares + old.get("squares", []):
		squares[k] = true
	if not old.is_empty():
		_news[old.id] = {"gives": null}
	walls.append(w)
	for k in w.squares:
		(by.get_or_add(k, []) as Array).append(-1)
	for k in squares:
		_fill(k, w.isle, by.get(k, []))
	var there := some
	var box := _box
	some = true
	_box = Rect2(-1e6, -1e6, 2e6, 2e6)
	what.call(w)
	some = there
	_box = box
	walls.erase(w)
	_news = news
	for k in squares:
		if by.has(k):
			(by[k] as Array).erase(-1)
			if by[k].is_empty():
				by.erase(k)
		if by.has(k):
			_fill(k, w.isle, by[k])
		else:
			of_isle(w.isle).erase(k)


## The ground a wall that is being built will take, as outlines no longer than some metres each: nothing may be planned there meanwhile.
static func works_ground(w: Dictionary) -> Array:
	if w.has("ground"):
		return w.ground
	var old := old_of(w)
	if not old.is_empty() and top_of(old) > top_of(w):         # (TH1: all of the old one's flat, where it is made lower)
		w["ground"] = works_ground(old.duplicate())
		return w.ground
	var line: PackedVector2Array = w.line
	var acc := lengths(line)
	var n := maxi(1, ceili(float(w.len) / 5.0))
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	for i in n + 1:
		var p := at_length(line, acc, float(w.len) * i / n)
		var up := grad(w.isle, p).normalized()
		var deep := 1.0
		while deep < float(cfg.limits.most_deep) and _full_here(w, p + up * (deep + 0.5), true) > 0.02:
			deep += 0.5
		a.append(p - up * float(cfg.limits.front))
		b.append(p + up * (deep + float(cfg.limits.behind)))
	var out := []
	for i in n:
		out.append(PackedVector2Array([a[i], a[i + 1], b[i + 1], b[i]]))
	w["ground"] = out
	return out


## Is this spot on ground that a wall being built will raise? (Wild plants and trees give way there from the first day.)
static func on_works(p: Vector2, full_ := 0.05) -> bool:
	if not at_work or not _box.has_point(p):
		return false
	for id in walls_at(p):
		var w := wall(id)
		if under_way(w) and _full_here(w, p, true) > full_:
			var h := hill(w.isle, p)
			if h > w.K * H - 0.3 and h < top_of(w):
				return true
	return false


## What grows on a wall that is joined with these: what grows there already goes on; if they are all bare, what was chosen for the new piece.
static func joined_crop(with: Array, chosen: String) -> String:
	for o in with:
		if str(o.crop) != "":
			return str(o.crop)
	return chosen


static func remove(id: int) -> void:
	var w := wall(id)
	if not w.is_empty():
		_take(w)


## Ctrl+Z: the wall `w` goes, and those it was joined from are there again as they were.
static func put_back(w: Dictionary, were: Array) -> void:
	_take(w)
	for o in were:
		_put(o)


## The walls a planned one would be joined with.
static func joins(plan: Dictionary) -> Array:
	return _joined(plan).with


## A planned wall as it would raise the ground, without building it (the preview): {isle, K, line, len, w, squares, box}.
static func shape(plan: Dictionary) -> Dictionary:
	var w := {"isle": plan.isle, "K": plan.K, "high": high_of(plan), "line": plan.line, "built": 1.0}
	_weigh(w)
	return w


## Its crop, or how much of it stands (0 to 1).
static func set_crop(id: int, crop: String) -> void:
	_again(id, "crop", crop)


static func set_built(id: int, share: float) -> void:
	_again(id, "built", clampf(share, 0.0, 1.0))


static func _again(id: int, what: String, to: Variant) -> void:
	var w := wall(id)
	if w.is_empty() or w[what] == to:
		return
	var i := walls.find(w)
	_take(w)
	if what == "crop":
		var was: Dictionary = w.get("before", {})
		if int(was.get("day", -1)) != Records.today:           # GROW1: as it stood this morning: a slip of the hand does not cost him years
			was = {"day": Records.today, "crop": w.crop, "since": w.get("since", GROWN), "older": w.get("older", []), "keep": w.get("keep", [])}
			w["before"] = was
		var again: bool = str(was.crop) == str(to)
		for k in ["older", "keep"]:
			w.erase(k)
			if again and not (was[k] as Array).is_empty():
				w[k] = was[k]
		w["since"] = int(was.since) if again else Records.today
	w[what] = to
	_put(w, i)


## The line of a plan together with the walls it joins: {line, len, with: [walls, the oldest first]}.
static func _joined(plan: Dictionary) -> Dictionary:
	var line: PackedVector2Array = plan.line
	var with := []
	var going := true
	while going:
		going = false
		for w in walls:
			if w.isle != plan.isle or w.K != plan.K or high_of(w) != high_of(plan) or with.has(w) or under_way(w):
				continue
			var u := _union(plan, line, w.line)
			if not u.is_empty():
				line = u
				with.append(w)
				going = true
	with.sort_custom(func(a, b): return a.id < b.id)
	var acc := lengths(line)
	return {"line": line, "len": acc[acc.size() - 1], "with": with}


## Two pieces of the same height line as one, if they overlap or one ends within `join` metres of the other; else empty.
static func _union(plan: Dictionary, a: PackedVector2Array, b: PackedVector2Array) -> PackedVector2Array:
	var gap := float(cfg.limits.join)
	for turn in 2:
		var la := lengths(a)
		var lb := lengths(b)
		var on := near_on(a, la, b[0])
		if on.y < 0.05:                                        # b begins on a
			var end := near_on(a, la, b[b.size() - 1])
			if end.y < 0.05 and end.x > on.x:                  # and ends on it
				return a
			return _chain(piece(a, la, 0.0, on.x) if on.x > 0.01 else PackedVector2Array([a[0]]), b)
		if a[a.size() - 1].distance_to(b[0]) < gap + 0.1:      # b begins a little further on
			var from := _snap_on(plan, a[a.size() - 1])
			if not from.is_empty():
				var g := run(from, true, gap)
				var lg := lengths(g)
				var hit := near_on(g, lg, b[0])
				if hit.y < 0.05:
					return _chain(_chain(a, piece(g, lg, 0.0, hit.x)), b)
		var c := a
		a = b
		b = c
	return PackedVector2Array()


static func _snap_on(plan: Dictionary, p: Vector2) -> Dictionary:
	var s := snap(p, plan.K)
	return s if not s.is_empty() and (s.at as Vector2).distance_to(p) < 0.05 else {}


static func _chain(a: PackedVector2Array, b: PackedVector2Array) -> PackedVector2Array:
	var out := a.duplicate()
	for p in b:
		if out[out.size() - 1].distance_to(p) > 1e-3:
			out.append(p)
	return out


# ---------------------------------------------------------------- what a wall raises

## The squares of one island that walls have changed: always the same dictionary.
static func of_isle(i: int) -> Dictionary:
	return cells.get_or_add(i, {})


static func _put(w: Dictionary, at := -1) -> void:
	_weigh(w)
	if w.has("instead"):                                          # TH1
		_news[int(w.instead)] = w
	for k in ["both", "rows", "fields", "gone", "over", "seen", "ground", "soil"]:               # (worked out again when asked for; what the town has built there: measure)
		w.erase(k)
	if at < 0:
		walls.append(w)
	else:
		walls.insert(at, w)
	_note(w, true)


static func _take(w: Dictionary) -> void:
	walls.erase(w)
	if w.has("instead"):
		_news.erase(int(w.instead))
	_note(w, false)


## The squares of a wall, with those of the others in them, worked out again. What comes out does not depend on which wall was built first.
static func _note(w: Dictionary, there: bool) -> void:
	var by: Dictionary = _by.get_or_add(w.isle, {})
	var grid := of_isle(w.isle)
	for k in w.squares:
		var ids: Array = by.get_or_add(k, [])
		if there:
			ids.append(w.id)
		else:
			ids.erase(w.id)
		if ids.is_empty():
			by.erase(k)
			grid.erase(k)
			continue
		_fill(k, w.isle, ids)
	var old := old_of(w)                                       # TH1: the one whose place it takes gives way where this one stands, or has all its ground again
	for k in old.get("squares", []):
		if by.has(k):
			_fill(k, w.isle, by[k])
	some = not walls.is_empty()
	at_work = walls.any(under_way)
	_box = Rect2()
	for o in walls:
		var s: Dictionary = Island.isles[o.isle]
		var r := Rect2(Vector2(o.box.position) + (s.at as Vector2) - Vector2(s.half, s.half), Vector2(o.box.size))
		_box = r if _box.size == Vector2.ZERO else _box.merge(r)
	version += 1
	turn += 1
	new_ground.append([w.isle, w.box if old.is_empty() else (w.box as Rect2i).merge(old.box)])


## One square of the grid: what the walls in it raise there.
static func _fill(k: int, isle: int, ids: Array) -> void:
	var n: int = Island.isles[isle].n
	var out := []
	for id in ids:
		var o := wall(id)
		var q := Vector4(o.w.get(k, 0.0), o.w.get(k + 1, 0.0), o.w.get(k + n + 1, 0.0), o.w.get(k + n, 0.0))
		if _news.has(id):                                      # TH1: so much of it has given way to the new one
			var gives = _news[id].gives
			q *= Vector4.ZERO if gives == null else Vector4.ONE - Vector4(gives.get(k, 0.0), gives.get(k + 1, 0.0), gives.get(k + n + 1, 0.0), gives.get(k + n, 0.0))
		var till := float(cfg.look.tilled if o.crop != "" else cfg.look.tilled_bare)
		var same := false
		for b in out:
			if absf(b[0] - o.K * H) < 0.01 and absf(b[3] - top_of(o)) < 0.01:      # two on the same height, each on its own line: the fuller
				b[1] = Vector4(maxf(b[1].x, q.x), maxf(b[1].y, q.y), maxf(b[1].z, q.z), maxf(b[1].w, q.w))
				b[2] = maxf(b[2], till)
				same = true
		if not same:
			out.append([o.K * H, q, till, top_of(o)])
	out.sort_custom(func(a, b): return a[0] < b[0])
	of_isle(isle)[k] = out


## How full the flat behind a wall is, at every corner of the grid it reaches (w.w), and the squares it changes (w.squares, w.box). It goes out from the
## line over ground of the right height only: a knoll beside it that happens to be as high is not touched.
static func _weigh(w: Dictionary) -> void:
	var s: Dictionary = Island.isles[w.isle]
	var h: PackedFloat32Array = s.h
	var n: int = s.n
	var E: float = w.K * H
	var top := top_of(w)
	var line: PackedVector2Array = w.line
	var acc := lengths(line)
	w["len"] = acc[acc.size() - 1]
	var ts := {}                                               # corner -> how far along the wall it is, metres
	var long := acc[acc.size() - 1]
	var from: Vector2 = Vector2(s.half, s.half) - (s.at as Vector2)
	var pts := PackedVector2Array()                            # the line in the grid's own metres
	for p in line:
		pts.append(p + from)
	var last := pts.size() - 1
	var far := pow(float(cfg.limits.most_deep) + 2.0, 2.0)
	var ws := {}                                               # corner -> how full
	var seen := {}
	var todo := []                                             # [square, the nearest corner of the line so far]
	for i in last:
		var m := (pts[i] + pts[i + 1]) * 0.5
		todo.append([int(m.y) * n + int(m.x), i])
	var squares := []
	var next := 0
	while next < todo.size():
		var k: int = todo[next][0]
		var j: int = todo[next][1]
		next += 1
		if seen.has(k) or k % n >= n - 1 or k / n >= n - 1:
			continue
		seen[k] = true
		var a := h[k]
		var b := h[k + 1]
		var c := h[k + n + 1]
		var d := h[k + n]
		if maxf(maxf(a, b), maxf(c, d)) <= E or minf(minf(a, b), minf(c, d)) >= top:
			continue
		var any := false
		for q in [k, k + 1, k + n + 1, k + n]:
			var was = ws.get(q)
			if was == null:
				var p := Vector2(q % n, q / n)
				var dj := pts[j].distance_squared_to(p)
				while j < last and pts[j + 1].distance_squared_to(p) <= dj:
					j += 1
					dj = pts[j].distance_squared_to(p)
				while j > 0 and pts[j - 1].distance_squared_to(p) < dj:
					j -= 1
					dj = pts[j].distance_squared_to(p)
				was = 0.0
				if dj < far:
					var t := acc[j]
					for e in [j - 1, j]:                       # between two points of the line
						if e >= 0 and e < last:
							var x := Geometry2D.get_closest_point_to_segment(p, pts[e], pts[e + 1])
							if x.distance_squared_to(p) < dj:
								dj = x.distance_squared_to(p)
								t = acc[e] + pts[e].distance_to(x)
					was = clampf(minf(t, long - t) / TAPER, 0.0, 1.0)
					ts[q] = t
				if was > 0.0 and _old_near(s, n, q):
					was = 0.0
				ws[q] = was
			any = any or was > 0.0
		if not any:
			continue
		squares.append(k)
		for q in [k + 1, k - 1, k + n, k - n]:
			if not seen.has(q):
				todo.append([q, j])
	_even(ws, n)
	squares = squares.filter(func(k: int) -> bool: return ws[k] > 0.0 or ws[k + 1] > 0.0 or ws[k + n + 1] > 0.0 or ws[k + n] > 0.0)
	var box := Rect2i()
	for k in squares:
		var r := Rect2i(k % n, k / n, 1, 1)
		box = r if box.size == Vector2i.ZERO else box.merge(r)
	for q in ws.keys():
		if ws[q] <= 0.0:
			ws.erase(q)
		else:
			ws[q] = smoothstep(0.0, 1.0, ws[q])
	w["w"] = ws
	w["squares"] = squares
	w["box"] = box
	w["ts"] = ts
	w.erase("whole")
	if float(w.built) < 1.0 or w.has("instead"):               # only its first part stands yet (TH1: or the old one is still to go)
		w["whole"] = ws
		_grown(w)


## How full the flat is while only its first part stands (w.built, 0 to 1): it runs out into the hill over `taper` metres there too.
static func _grown(w: Dictionary) -> void:
	var front: float = float(w.built) * (float(w.len) + TAPER)
	var far: bool = w.get("far", false)
	var ws := {}
	for q in w.whole:
		var t: float = w.ts.get(q, 0.0)
		var part := smoothstep(0.0, 1.0, (front - (float(w.len) - t if far else t)) / TAPER)
		if part > 0.0:
			ws[q] = w.whole[q] * part
	w["w"] = ws
	if not w.has("instead"):
		return
	var old := old_of(w)                                       # TH1: and so much of the old one is gone there
	var gives := {}
	for q in old.get("w", {}):
		var t: float = old.ts.get(q, 0.0)
		var part := smoothstep(0.0, 1.0, (front - (float(w.len) - t if far else t)) / TAPER)
		if part > 0.0:
			gives[q] = part
	w["gives"] = gives


## Is one of the island's own old terraces drawn at this corner of the grid or right beside it? There the ground on the screen is not the plain hill any more
## (PlotField.terraced), and a square cut to a wall beside it would leave a gap: the flat runs out before it.
static func _old_near(s: Dictionary, n: int, q: int) -> bool:
	var tw: PackedFloat32Array = s.tw
	for dz in [-n, 0, n]:
		for dx in [-1, 0, 1]:
			var k: int = q + dz + dx
			if k >= 0 and k < tw.size() and tw[k] > 0.0 and absf(PlotField.terraced(s.h[k], tw[k]) - s.h[k]) > 0.005:
				return true
	return false


## The flat goes down to the hill softly everywhere, not only along the wall: no corner may be fuller than its neighbour by more than a metre's share of `run_out`.
## Behind a bend the nearest place on the line jumps from the wall's very end to somewhere in its middle, and the flat would break off there like a pit.
static func _even(ws: Dictionary, n: int) -> void:
	var a := 1.0 / float(cfg.limits.run_out)
	var ways := [[1, a], [-1, a], [n, a], [-n, a], [n + 1, a * sqrt(2.0)], [n - 1, a * sqrt(2.0)], [1 - n, a * sqrt(2.0)], [-n - 1, a * sqrt(2.0)]]
	var todo := ws.keys().filter(func(q: int) -> bool: return ws[q] < 1.0)
	todo.sort_custom(func(p: int, q: int) -> bool: return ws[p] < ws[q])
	var next := 0
	while next < todo.size():
		var q: int = todo[next]
		next += 1
		var full_: float = ws[q]
		for e in ways:
			var o: int = q + e[0]
			var was = ws.get(o)
			if was != null and was > full_ + e[1] + 1e-5:
				ws[o] = full_ + e[1]
				todo.append(o)


## How deep the flat behind a wall is, looked at every metre between its two ends: [least, most].
static func deep_of(w: Dictionary) -> Array:
	var acc := lengths(w.line)
	var long := acc[acc.size() - 1]
	var out := [INF, 0.0]
	var s := TAPER
	while s <= long - TAPER + 0.01:                            # (a draft looks as far as one wall may be long: a joined one takes several)
		var d := Draft.new(at_length(w.line, acc, s), Callable(), w.K)
		if d.from.is_empty():
			break
		for m in range(0, int(minf(float(cfg.limits.most_long), long - TAPER - s)) + 1):
			d.blocked(1, m)
			var deep: float = d._ways[1][3].get(m, NAN)
			if not is_nan(deep):
				out = [minf(out[0], deep), maxf(out[1], deep)]
		s += float(cfg.limits.most_long)
	return out if out[1] > 0.0 else [0.0, 0.0]


## Square metres of flat ground behind a wall.
static func area(w: Dictionary) -> float:
	var h: PackedFloat32Array = Island.isles[w.isle].h
	var out := 0.0
	var ws: Dictionary = w.get("whole", w.w)                   # (of one that is being built: what it will be)
	for q in ws:
		if ws[q] > 0.5 and h[q] > w.K * H + LEAN and h[q] < top_of(w):
			out += 1.0
	return out


## May it be pulled down? The word for what stands on its flat ("" = nothing does). `stop` = town_stop round it.
## (A wall above it does not matter: that one stands on the hill itself, where this flat ends.)
static func holds(w: Dictionary, stop: Callable) -> String:
	var s: Dictionary = Island.isles[w.isle]
	var h: PackedFloat32Array = s.h
	var n: int = s.n
	var off: Vector2 = (s.at as Vector2) - Vector2(s.half, s.half)
	for q in w.w:
		if h[q] > w.K * H - LEAN and h[q] < top_of(w):
			var t: String = stop.call(Vector2(q % n, q / n) + off)
			if t != "":
				return t
	return ""


# ---------------------------------------------------------------- what grows on it (step 3, 26 Dec 2026)

static func crop_of(kind: String) -> Dictionary:
	ready()
	return cfg.crops.kinds.get(kind, cfg.crops.kinds[""])


## Is this what a grower works on: one of the kinds of ground the player can plant?
static func is_crop(kind: String) -> bool:
	ready()
	return kind != "" and (cfg.crops.kinds as Dictionary).has(kind)


## The grounds the trades look for: the islands' own (Island.resources) and the player's planted terraces, which are asked about in the same way:
## [{kind, name, at, radius, isle, wall (its number), spots (where a picker stands, between the trees)}].
static func grounds(kind := "") -> Array:
	var out := Island.resources(kind)
	if some:
		for w in walls:
			if kind == "" or str(w.crop) == kind:
				out.append_array(fields(w))
	if FlatFields.any():                                       # DEMO-TERR3: fields sown on flat ground, no wall
		out.append_array(FlatFields.grounds(kind))
	if kind in ["", "salt"]:                                   # O14: his salt pans
		out.append_array(SaltPans.grounds())
	if kind in ["", "goats"]:                                  # GOAT1: his goat pens
		out.append_array(Goats.grounds())
	return out


## Can a family work here: planted, finished, and enough of it left free by the town, with enough of its trees?
static func workable(w: Dictionary) -> bool:
	return is_crop(str(w.crop)) and float(w.built) >= 1.0 and free_area(w) >= float(cfg.crops.least_area) and trees_left(w)


## Why no family can work a planted wall: "soil" (NUM1: this crop does not grow in its ground at all), "small" (too little flat ground), "built" (the town took too much of it), "no_tree" (too few trees are left); "" = one can.
static func lack(w: Dictionary) -> String:
	if not is_crop(str(w.crop)) or float(w.built) < 1.0 or workable(w):
		return ""
	var least := float(cfg.crops.least_area)
	return "soil" if sown_area(w) < 1.0 else "small" if sown_area(w) < least else "built" if free_area(w) < least else "no_tree"


## The same for a spot of the land: {kind: {d (metres to the nearest such wall), why, area (flat ground, or what is free of it), least, what}}, so that who asks for a
## grower is not told that nothing grows here when he has planted a terrace nobody can work.
## `idle`: idle_walls(), for who asks for many spots in one go (it was looked up for every house of the town again: 0.15 s of every redraw of a grown town).
static func lacks(at: Vector2, idle := idle_walls()) -> Dictionary:
	var out := {}
	for i in idle:
		var d := INF
		for p in i[0].line:
			d = minf(d, at.distance_to(p))
		if not out.has(i[0].crop) or d < float(out[i[0].crop].d):
			out[i[0].crop] = {"d": d, "why": i[1], "area": i[2], "least": int(cfg.crops.least_area), "what": str(crop_of(i[0].crop).what), "best": best_words(i[0], true) if i[1] == "soil" else ""}
	return out


## NUM1: the crop that grows on the most of a wall's flat, enough of it for a family; "" = none does.
static func best_crop(w: Dictionary) -> String:
	var best := ""
	var most := 0.0
	for k in Fertility.kinds():
		if not is_crop(str(k)) or str(k) == str(w.crop):
			continue
		var F := Fertility.of_wall(w, str(k))
		if int(F.level) != Fertility.NONE and float(F.sown) >= float(cfg.crops.least_area) and float(F.sown) + float(F.full) > most:      # (a square metre with a full harvest counts twice)
			most = float(F.sown) + float(F.full)
			best = str(k)
	return best


## The same in words: which crop would grow there.
static func best_words(w: Dictionary, away := false) -> String:      # away: said at a house, not on the terrace's own card
	var k := best_crop(w)
	return str(cfg.say.soil_none) if k == "" else str(cfg.say.soil_there if away else cfg.say.soil_best) % HouseFacts.cap(str(crop_of(k).what))


## The planted walls no family can work: [[the wall, why (lack), square metres]].
static func idle_walls() -> Array:
	var out := []
	for w in walls:
		if not _fields(w).is_empty():                          # (GROW1: what is only young is no fault of the wall: growing_near)
			continue
		var why := lack(w)
		if why != "":
			out.append([w, why, roundi(sown_area(w) if why in ["small", "soil"] else free_area(w))])
	return out


## Do enough of its trees stand for a family: `least_trees`, or all where it never had more? (Vines are counted by their ground alone.)
static func trees_left(w: Dictionary) -> bool:
	if not crop_of(w.crop).has("tree"):
		return true
	var all := rows(w)
	return not all.is_empty() and all.filter(stands).size() >= mini(all.size(), int(cfg.crops.least_trees))


## Square metres of the flat that no house, lane, piazza or building has taken (measure).
## O13: of a planted one only the ground counts on which its crop grows.
static func free_area(w: Dictionary) -> float:
	var gone: Dictionary = w.get("gone", {})
	if not is_crop(str(w.crop)):
		return area(w) - gone.size()
	var out: float = Fertility.of_wall(w, str(w.crop)).sown
	if gone.is_empty():
		return out
	var s: Dictionary = Island.isles[w.isle]
	for q in gone:
		if Fertility.level_of(Fertility.value_on(w.isle, str(w.crop), Vector2(q % int(s.n), q / int(s.n)) - Vector2(s.half, s.half))) > Fertility.NONE:
			out -= 1.0
	return out


## O13: square metres of a planted wall's flat on which its crop grows, whatever stands there; of a bare one all of its flat.
static func sown_area(w: Dictionary) -> float:
	return float(Fertility.of_wall(w, str(w.crop)).sown) if is_crop(str(w.crop)) else area(w)


## Does this tree of rows() still stand, or has the town built there?
static func stands(t: Dictionary) -> bool:
	return not bool(t.get("gone", false))


## Look at what the town has built on a planted terrace: which square metres of its flat are taken (w.gone), by what (w.over: word -> how many), and which trees had to
## go (a tree gives way a little before the thing itself is there: `clear`). `stop` = (spot) -> the word for what stands there, "" = nothing (town_stop). True: it is
## not as it was.
static func measure(w: Dictionary, stop: Callable) -> bool:
	var s: Dictionary = Island.isles[w.isle]
	var h: PackedFloat32Array = s.h
	var n: int = s.n
	var off: Vector2 = (s.at as Vector2) - Vector2(s.half, s.half)
	var gone := {}
	var over := {}
	for q in w.w:
		if w.w[q] > 0.5 and h[q] > w.K * H + LEAN and h[q] < top_of(w):      # (the same squares as in area)
			var p := Vector2(q % n, q / n) + off
			var t: String = stop.call(p)
			for o: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:      # (right beside a wall or a lane the ground is trodden)
				if t == "":
					t = stop.call(p + o * float(cfg.crops.beside))
			if t != "":
				gone[q] = true
				over[t] = int(over.get(t, 0)) + 1
	var other: bool = gone != w.get("gone", {})
	var clear := float(cfg.crops.clear)
	for t in rows(w):
		var no: bool = stop.call(t.at) != ""
		for i in 12:
			no = no or stop.call((t.at as Vector2) + Vector2.from_angle(TAU * i / 12.0) * clear) != ""
		other = other or no != bool(t.get("gone", false))
		t["gone"] = no
	w["gone"] = gone
	w["over"] = over
	if other:
		w.erase("fields")
	return other


## A planted terrace as round fields along its wall; none if nobody can work it, and (GROW1) none where nothing is to be picked yet.
static func fields(w: Dictionary) -> Array:
	return _fields(w) if not young(w) else _fields(w).filter(func(r): return float(r.bears) > 0.0)


## All of them, with what they bear today: {.., soil (of a full harvest: the ground's share times that), ground, bears, left (sunrises until it bears, or bears more)}.
static func _fields(w: Dictionary) -> Array:
	if w.has("fields") and int(w.get("fields_day", GROWN)) in [GROWN, Records.today]:
		return w["fields"]
	w["fields_day"] = Records.today if young(w) else GROWN
	var out := []
	w["fields"] = out
	if not workable(w):
		return out
	var acc := lengths(w.line)
	var long: float = acc[acc.size() - 1] - 2.0 * TAPER
	var n := maxi(1, roundi(long / float(cfg.crops.every)))
	var trees := rows(w)
	var tree: bool = crop_of(w.crop).has("tree")
	var soil := 1.0 if int(Fertility.of_wall(w, str(w.crop)).level) == Fertility.FULL else float(Fertility.cfg.half)      # O13: one answer for the whole wall
	for i in n:
		var A := _across(w, at_length(w.line, acc, TAPER + long * (i + 0.5) / n))
		var here := trees.filter(func(t): return stands(t) and int(clampf((float(t.s) - TAPER) / maxf(long, 0.01), 0.0, 0.999) * n) == i)
		var free := Array(A).filter(func(p): return not _gone_at(w, p) and grows_at(w, p))
		if here.is_empty() if tree else free.is_empty():          # (the town has taken this piece of it, or nothing grows there)
			continue
		var at: Vector2 = free[free.size() / 2] if not free.is_empty() else here[0].at
		var spots := here.filter(func(t): return t.beside != null).map(func(t): return t.beside)
		out.append({"kind": str(w.crop), "name": str(crop_of(w.crop).patch), "at": at, "radius": maxf(A.size() - 1, 4) * ACROSS * 0.5, "isle": w.isle, "wall": w.id, "spots": spots, "soil": soil, "ground": soil, "bears": 1.0, "left": 0})
		if young(w):
			var g := growth(str(w.crop), since_at(w, at_length(w.line, acc, TAPER + long * (i + 0.5) / n)))
			out[-1].merge({"soil": soil * float(g.bears), "bears": g.bears, "left": g.left}, true)
	return out


## O13: does its crop grow at this spot of a terrace, or is the ground red there?
static func grows_at(w: Dictionary, p: Vector2) -> bool:
	return Fertility.level(str(w.crop), p) > Fertility.NONE


## Has the town built on this square metre of a terrace?
static func _gone_at(w: Dictionary, p: Vector2) -> bool:
	if (w.get("gone", {}) as Dictionary).is_empty():
		return false
	var s: Dictionary = Island.isles[w.isle]
	var q := (p - (s.at as Vector2) + Vector2(s.half, s.half)).round()
	return w.gone.has(int(q.y) * int(s.n) + int(q.x))


const ACROSS := 0.25                      # metres from point to point of _across

## From the top edge of a wall straight up the hill to where its flat ends, at this place on its line: points ACROSS metres apart.
static func _across(w: Dictionary, p: Vector2) -> PackedVector2Array:
	var E: float = w.K * H
	var out := PackedVector2Array()
	for i in int(float(cfg.limits.most_deep) / ACROSS) + 8:
		var h := hill(w.isle, p)
		if h >= top_of(w):
			break
		if h >= E + LEAN:
			out.append(p)
		p += grad(w.isle, p).normalized() * ACROSS
	return out


## How full this wall's own flat is at a spot (0 to 1).
static func _full_here(w: Dictionary, p: Vector2, finished := false) -> float:      # (finished: as it will be)
	var ws: Dictionary = w.get("whole", w.w) if finished else w.w
	var s: Dictionary = Island.isles[w.isle]
	var n: int = s.n
	var q: Vector2 = p - (s.at as Vector2) + Vector2(s.half, s.half)
	var k := int(q.y) * n + int(q.x)
	return full(Vector4(ws.get(k, 0.0), ws.get(k + 1, 0.0), ws.get(k + n + 1, 0.0), ws.get(k + n, 0.0)), q.x - int(q.x), q.y - int(q.y))


## The trees on a terrace, in rows along its wall: [{at, size, turn (0 to 1), shade (0 to 1), s (metres along the wall), beside (where one stands to pick)}].
## Only the flat ground is asked here; what the town has built there is noted by measure (`gone`). A tree stays where it is when the wall is made longer (`root`).
## A short wall (`short`) has its few trees evenly, the row in its middle; and wherever the rows leave a flat with fewer trees than it has room for, one or two
## are set where there is most room: no planted terrace is without a tree.
static func rows(w: Dictionary) -> Array:
	if w.has("rows"):
		return w["rows"]
	var out := []
	w["rows"] = out
	var C := crop_of(str(w.crop))
	if not C.has("tree"):
		return out
	var line: PackedVector2Array = w.line
	var acc := lengths(line)
	if float(w.built) < 1.0:
		line = piece(line, acc, 0.0, maxf(0.1, float(w.len) * float(w.built)))
		acc = lengths(line)
	var long := acc[acc.size() - 1]
	var ways := []                                             # every metre: from the edge to the back of the flat
	var deep := PackedFloat32Array()
	for m in int(long) + 1:
		ways.append(_across(w, at_length(line, acc, m)))
		deep.append(maxf(0.0, (ways[m].size() - 1) * ACROSS))
	var even := PackedFloat32Array()                           # the depth evened out over some metres, so that a row does not wave
	for m in deep.size():
		var sum := 0.0
		var cnt := 0
		for o in range(maxi(0, m - 3), mini(deep.size(), m + 4)):
			sum += deep[o]
			cnt += 1
		even.append(minf(sum / cnt, deep[m] + 0.4))
	var step := float(C.along)
	var root := near_on(line, acc, w.get("root", line[0])).x
	var between := long - 2.0 * TAPER
	var short := between < float(cfg.crops.short)
	if short:                                                  # the first row's trees stand evenly to both sides of its middle
		var cnt := 1 + int((between + 1.0) / step)
		root = long * 0.5 - (cnt - 1) * 0.5 * step
		w["stand"] = at_length(line, acc, root)
	else:
		w.erase("stand")
	for t in w.get("keep", []):                                # TH1: those that stood there before its height was changed stay where they are, if there is ground for them
		_kept_tree(w, C, out, line, acc, t)
	var most := 1 + int(float(cfg.limits.most_deep) / float(C.row))
	for r in most:
		var k0 := -int(root / step) - 1
		for k in range(k0, int((long - root) / step) + 2):
			var s := root + (k + 0.5 * (r % 2)) * step
			if s < 0.0 or s > long:
				continue
			var m := clampi(roundi(s), 0, deep.size() - 1)
			var rest := even[m] - float(C.edge) - float(C.back)
			var d := even[m] * 0.42                            # one row on a narrow flat: nearer to the edge than to the wall behind
			if rest > 0.0:
				var n := 1 + int(rest / float(C.row))
				if r >= n:
					continue
				d = float(C.edge) + (rest - (n - 1) * float(C.row)) * 0.4 + r * float(C.row)
			elif r > 0:
				continue
			_tree(w, C, out, line, acc, s, d, [k, r], 0.0 if short else float(C.missing), 1.0)
	var mid := deep[clampi(roundi(long * 0.5), 0, deep.size() - 1)]
	var want := 2 if between >= float(cfg.crops.two[0]) and mid >= float(cfg.crops.two[1]) else 1
	for go in [[1.0, 0.85], [0.75, 0.7], [0.6, 0.5]]:           # [share of the least size, how full the flat must be]: small ones at last, on the narrowest
		if float(w.built) < 1.0:                               # (still being built)
			break
		while out.size() < want:
			var best := []
			for i in int(long * 2.0) + 1:
				var s := i * 0.5
				if out.any(func(t): return absf(float(t.s) - s) < step * 0.8):
					continue
				var D := deep[clampi(roundi(s), 0, deep.size() - 1)]
				var off := absf(s - long * 0.5) if out.is_empty() and want == 1 else absf(absf(s - long * 0.5) - step * 0.5)      # one: in the middle; two: to both sides of it
				for d: float in [D * 0.42, D * 0.55, D * 0.3]:
					var try := []
					_tree(w, C, try, line, acc, s, d, [i, 9], 0.0, float(go[0]), float(go[1]))
					if not try.is_empty() and not out.any(func(t): return (t.at as Vector2).distance_to(try[0].at) < step * 0.72):
						var v: float = off - float(try[0].size) * 4.0
						if best.is_empty() or v < best[0]:
							best = [v, try[0]]
			if best.is_empty():
				break
			out.append(best[1])
		if not out.is_empty():
			break
	return out


## TH1: the trees of a wall as they stand, for the wall that takes its place (its `keep`).
static func keep_of(w: Dictionary) -> Array:
	return rows(w).map(func(t): return {"at": t.at, "size": t.size, "turn": t.turn, "shade": t.shade, "s": t.s}) if not (rows(w) as Array).is_empty() else []


static func _kept_tree(w: Dictionary, C: Dictionary, out: Array, line: PackedVector2Array, acc: PackedFloat32Array, t: Dictionary) -> void:
	var A := _across(w, at_length(line, acc, t.s))
	var d := A[0].distance_to(t.at) if not A.is_empty() else 0.0
	var i := int(d / ACROSS)
	if i < 1 or i >= A.size() - 1:
		return
	var size := minf(t.size, ((A.size() - 1) * ACROSS - d + 0.25) / float(C.crown))
	if size < float(C.least) * 0.85 or _full_here(w, t.at) < 0.7 or not grows_at(w, t.at):
		return
	var up := (A[i + 1] - A[i]).normalized()
	out.append({"at": t.at, "size": size, "turn": t.turn, "shade": t.shade, "s": t.s, "beside": _beside(w, t.at, up, 0.7)})


## A clear spot right beside a tree, for who works at it; null = none.
static func _beside(w: Dictionary, at: Vector2, up: Vector2, full_: float) -> Variant:
	var way := up.orthogonal()
	for q: Vector2 in [at + way * 0.9, at - way * 0.9, at + up * 0.8, at - up * 0.8]:
		if _full_here(w, q) > full_ and hill(w.isle, q) > w.K * H + LEAN and hill(w.isle, q) < top_of(w) - 0.1:
			return q
	return null


## One tree at `s` metres along the wall and `d` metres in from its edge, if there is room for it: put to `out`. `who` seeds what is by chance about it.
static func _tree(w: Dictionary, C: Dictionary, out: Array, line: PackedVector2Array, acc: PackedFloat32Array, s: float, d: float, who: Array, missing: float, least: float, full_ := 0.85) -> void:
	var A := _across(w, at_length(line, acc, s))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([w.isle, w.K, who[0], who[1], str(w.crop), roundi(Vector2(w.get("stand", w.get("root", line[0]))).x * 10.0)])
	var luck := rng.randf()
	var size := rng.randf_range(C.size[0], C.size[1])
	var turn := rng.randf()
	var shade := rng.randf()
	d += rng.randf_range(-0.5, 0.5) * float(C.nudge)
	var i := int(d / ACROSS)
	if luck < missing or i < 1 or i >= A.size() - 1:
		return
	var up := (A[i + 1] - A[i]).normalized()
	var way := up.orthogonal()
	var at := A[i] + up * (d - i * ACROSS) + way * rng.randf_range(-1.0, 1.0) * float(C.nudge)
	size = minf(size, ((A.size() - 1) * ACROSS - d + 0.25) / float(C.crown))
	if size < float(C.least) * least or _full_here(w, at) < full_ or not grows_at(w, at):      # (O13: none on red ground)
		return
	if out.any(func(t): return (t.at as Vector2).distance_to(at) < float(C.along) * 0.72):      # (behind a bend the rows come together)
		return
	out.append({"at": at, "size": size, "turn": turn, "shade": shade, "s": s, "beside": _beside(w, at, up, full_)})


# ---------------------------------------------------------------- GROW1: how old it is

## Sunrises in a year, as the town's book counts them.
static func year() -> int:
	return TownBook.per_year()


## What a crop bears after each whole year since it was planted, as a share of all ([0, 1]: nothing in the first year, then all).
static func bears_of(crop: String) -> Array:
	return crop_of(crop).get("bears", [1.0])


## Sunrises from planting until it bears all it can.
static func grows_for(crop: String) -> int:
	return (bears_of(crop).size() - 1) * year()


## Since which sunrise what grows here stands: at this spot, or (NAN) in the youngest piece of the wall.
static func since_at(w: Dictionary, p := Vector2(NAN, NAN)) -> int:
	if not is_nan(p.x):
		for o in w.get("older", []):
			var line: PackedVector2Array = o[0]
			if near_on(line, lengths(line), near_on_wall(w, p)).y < 0.05:
				return int(o[1])
	return int(w.get("since", GROWN))


## The place on a wall's own line nearest to a spot on its flat.
static func near_on_wall(w: Dictionary, p: Vector2) -> Vector2:
	var acc := lengths(w.line)
	return at_length(w.line, acc, near_on(w.line, acc, p).x)


## Of something planted on that day: {"bears" (share of a full harvest now), "left" (sunrises until it bears for the first time, or until it bears more; 0 = full grown),
## "full" (sunrises until it bears all), "age", "size" (how big it is drawn, 0 to 1, in steps)}.
static func growth(crop: String, since: int) -> Dictionary:
	var B := bears_of(crop)
	var age := Records.today - since
	var all := grows_for(crop)
	if age >= all or since == GROWN:
		return {"bears": 1.0, "left": 0, "full": 0, "age": all, "size": 1.0}
	age = maxi(age, 0)
	var y := age / year()
	var now := float(B[y])
	var next := y + 1
	while float(B[next]) <= now:                               # (olives: the second year gives as little as the first)
		next += 1
	var step := maxi(1, int(cfg.crops.grow.step))
	var small := float(cfg.crops.grow.small)
	return {"bears": now, "left": next * year() - age, "full": all - age, "age": age, "size": lerpf(small, 1.0, float(age / step * step) / all)}


## The age of something of which only "left" and "bears" are known (what a house knows of its trees).
static func age_at(crop: String, g: Dictionary) -> int:
	var B := bears_of(crop)
	for y in range(1, B.size()):
		if float(B[y]) > float(g.get("bears", 0.0)) + 0.001:
			return y * year() - int(g.left)
	return grows_for(crop)


## How big what grows at this spot is drawn.
static func size_at(w: Dictionary, p: Vector2) -> float:
	return growth(str(w.crop), since_at(w, p)).size if young(w) else 1.0


## Does anything on this wall still grow?
static func young(w: Dictionary) -> bool:
	if not is_crop(str(w.crop)):
		return false
	var all := grows_for(str(w.crop))
	return Records.today - int(w.get("since", GROWN)) < all or (w.get("older", []) as Array).any(func(o): return Records.today - int(o[1]) < all)


## What a wall's look depends on beside its place: another number, and its plants are another size.
static func look_of(w: Dictionary) -> int:
	return hash([growth(str(w.crop), int(w.get("since", GROWN))).size] + (w.get("older", []) as Array).map(func(o): return growth(str(w.crop), int(o[1])).size)) if young(w) else 0


## The youngest piece of a wall that has not borne yet, else the youngest that does not bear all: growth() of it with "part" (it is only a piece of the wall); {} = full grown.
static func growing(w: Dictionary) -> Dictionary:
	if not young(w):
		return {}
	var G := growth(str(w.crop), int(w.get("since", GROWN)))
	for o in w.get("older", []):
		var g := growth(str(w.crop), int(o[1]))
		if int(g.full) > int(G.full):
			G = g
	G["part"] = (w.get("older", []) as Array).any(func(o): return int(growth(str(w.crop), int(o[1])).full) < int(G.full)) or int(growth(str(w.crop), int(w.get("since", GROWN))).full) < int(G.full)
	return G


## The planted ground near a spot that has not borne anything yet: crop -> {"d" (metres), "left" (sunrises until the first harvest), "what"}: the one that will bear first within
## `reach` metres of it, else the nearest.
static func growing_near(at: Vector2, all := growing_all()) -> Dictionary:
	Trades.ready()
	var out := {}
	for r in all:
		var d := maxf(0.0, (r.at as Vector2).distance_to(at) - float(r.radius))
		var far := d > float(Trades.cfg.trades[crop_of(r.kind).trade].near_within)
		var o := [int(far), float(r.left) if not far else 0.0, d]
		if not out.has(r.kind) or o < out[r.kind].o:
			out[r.kind] = {"d": d, "left": int(r.left), "what": str(crop_of(r.kind).what), "o": o}
	for k in out:
		out[k].erase("o")
	return out


static func growing_all() -> Array:
	var out := []
	for w in walls:
		if young(w):
			out.append_array(_fields(w).filter(func(r): return float(r.bears) <= 0.0))
	out.append_array(FlatFields.growing_all())                 # DEMO-TERR3
	return out


# ---------------------------------------------------------------- saving

## A number for all the walls as they stand. 0: there is none.
static func mark() -> int:
	return hash(walls.map(func(w): return [w.isle, w.K, w.line, high_of(w)])) if some else 0


static func to_save() -> Dictionary:
	return {"next": _next, "flats": FlatFields.to_save(), "walls": walls.map(func(w):
		var o := {"id": w.id, "isle": str(Island.isles[w.isle].name), "K": w.K, "high": high_of(w), "line": w.line, "built": w.built, "crop": w.crop, "root": w.get("root", w.line[0]), "paid": w.paid, "site": w.site, "town": w.town}
		for k in ["laying", "next_crop", "skip", "far", "kind", "at", "instead", "less"]:      # N17: of one that is being built
			if under_way(w) and w.has(k):
				o[k] = w[k]
		if not (w.get("keep", []) as Array).is_empty():        # TH1
			o["keep"] = w.keep
		for k in ["since", "older", "before"]:                 # GROW1
			if w.has(k) and not (k == "before" and int(w.before.day) != Records.today):
				o[k] = w[k]
		return o)}


## (Before the scene is built again: main.gd makes the ground from the list. The island's own ground file never changes within a version.)
static func from_save(d) -> void:
	reset()
	if not d is Dictionary or not (d as Dictionary).has("walls") or not Island.ready():
		return
	ready()
	FlatFields.from_save((d as Dictionary).get("flats"))      # DEMO-TERR3 (a save before v1.621 has none)
	for o in d.walls:
		var w: Dictionary = (o as Dictionary).duplicate(true)
		w["isle"] = Island.index_of(str(w.isle))
		w["K"] = line_no(float(w.K) * H)
		w["line"] = PackedVector2Array(w.line)
		if w.isle >= 0 and w.line.size() > 1:
			_put(w)
	_next = int(d.next)
