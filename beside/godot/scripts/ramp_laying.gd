class_name RampLaying
extends QuayLaying
## N11 (28 Dec 2026, Adam: "The boat ramp is built stone by stone, as the quay is"): in what order the stones of a boat ramp are laid. Drawing only.
## As at a quay (scripts/quay_laying.gd) the finished ramp's own stones are made once, each with its turn from 0 to 1, and in each picture one number is set.
## How far the masons are comes from the rules (HarbourSite.laid). Numbers: data/boat_ramp.json "build".
##
## Order: the walls at its sides out from the shore, with the fill behind them; the setts of the slope from its foot upwards, row by row, and the big stones
## along its sides; the two timbers and their iron; the paving of the flat part and its edging stones; bollards, rope and the winch last.

var top: Vector2                          # the middle of the slope's upper edge
var out: Vector2                          # the way out to sea
var deck := 0.0
var slope := 0.3                          # metres down for a metre out
var length := 7.0                         # of the slope
var back := 1.0                           # metres of flat part behind it
var _way: Dictionary                      # its flat part and the way behind it (RampJoin)
var _B: Dictionary


func _init(s: Dictionary, r: Dictionary, deck_: float, ground: Callable) -> void:
	BoatRamp.ready()
	Quay.ready()
	BreakwallStone.ready()
	_B = BoatRamp.cfg.build
	top = s.at
	out = (s.dir as Vector2).normalized()
	deck = deck_
	back = maxf(1.0, float(r.long))
	_way = r
	PropKit.ready()
	var info: Dictionary = PropKit.pieces.get("slipway", {})
	length = float(info.get("length_m", 7.0))
	slope = tan(deg_to_rad(float(info.get("slope_deg", 16.7))))
	super({"y_deck": deck_, "pts": [top, top + out * length], "poly": Array(RampLaying.outline(s))}, ground)
	left = false                                                # (nothing is put off for later)


## The ground it is marked out on: from the shore behind its flat part to its foot.
static func outline(s: Dictionary) -> PackedVector2Array:
	BoatRamp.ready()
	var B: Dictionary = BoatRamp.cfg.build
	var d := (s.dir as Vector2).normalized()
	var side := d.orthogonal() * float(B.marked[0])
	var a := (s.at as Vector2) - d * (float(s.get("out", 0.0)) + float(B.marked[1]))
	var b := (s.at as Vector2) + d * float(B.marked[2])
	return PackedVector2Array([a - side, a + side, b + side, b - side])


## The turn of a piece that is `u` (0 to 1) of the way through its part of the work.
func part(name: String, u: float, off := 0.0) -> float:
	var T: Array = _B.time[name]
	return maxf(0.001, lerpf(float(T[0]), float(T[1]), clampf(u, 0.0, 1.0)) + off)


## The next sett: in row k of n rows (0 = the uppermost), x = 0 to 1 across it. They are laid from the foot up, each row from one side to the other and the next one back.
func sett(b: BoatRamp.Bits, k: int, n: int, x: float) -> void:
	var row := n - 1 - k
	b.num = part("setts", (row + (x if row % 2 == 0 else 1.0 - x)) / float(n))


func number(turn_: float) -> float:
	return turn_


func turn(at: Vector3, what: int, up := 1.0) -> float:
	var p := Vector2(at.x, at.z) - top
	var z := p.dot(out)
	var wob := fposmod(sin(at.x * 12.9898 + at.z * 78.233) * 43758.5453, 1.0)
	if what == LATE:
		return part("late", wob)
	var land := clampf(-z / back, 0.0, 1.0)                     # (0 at the slope's upper edge, 1 where the way behind it ends)
	if what == PAVING:
		return part("paving", land + 0.25 * wob / back)            # (a hand's breadth out of turn at most: a step's stones and what lies between them come together)
	var high := deck                                            # (the way behind it climbs: how high it ends just here)
	if z < 0.15 and _way.has("line") and what != CAP:
		high = float(RampJoin.beside(_way, Vector2(at.x, at.z))[2])
	if z < 0.15 and (what == CAP or (what != FILL and at.y > high - 0.25)):
		return part("edges", land)
	if what == CAP:
		return part("kerbs", 1.0 - z / length)
	var on := clampf((z + 1.0) / (length + 1.0), 0.0, 1.0)      # (the walls of the flat part with the first metre)
	if what == FILL:
		return part("fill", on * 0.6 + up * 0.4)
	var low := -float(BreakwallStone.cfg.stone_down)
	return part("walls", on * 0.7 + 0.3 * clampf((at.y - low) / maxf(0.5, high - low), 0.0, 1.0))


## Is a spot clear of the way behind it, with room for a heap?
func beside_way(p: Vector2) -> bool:
	return RampJoin.beside(_way, p)[1] > RampJoin.half_of(_way) + float(_B.heap_off)


## When the masons come to a stake.
func stake(q: Vector2) -> float:
	var z := (q - top).dot(out)
	return turn(Vector3(q.x, 0.0, q.y), WALL) if z > -0.5 else part("paving", 0.0)


## The earth and rubble between its walls: the ground, or the sea bed, comes up to just under the setts and the paving.
func fill(root: Node3D, ground: Callable) -> void:
	var side := out.orthogonal()
	var c := float(_B.cell)
	var line: PackedVector2Array = _way.line                    # (the way behind it may bend: the fill lies between its walls all along, to where its steps begin or it ends)
	var cum := PackedFloat32Array([0.0])
	for i in range(1, line.size()):
		cum.append(cum[i - 1] + line[i].distance_to(line[i - 1]))
	var ahead := (line[0] - top).dot(out)                        # (its line begins so far out from the slope's upper edge)
	var from_z := minf(-0.6, ahead - (float(_way.steps_from) if int(_way.get("steps", 0)) > 0 else cum[-1]))
	var behind := func(z: float) -> Array:                       # [the middle, the way to its side, its height] so far behind the upper edge
		var d := clampf(ahead - z, 0.0, cum[-1])
		var i := clampi(cum.bsearch(d), 1, line.size() - 1)
		var u := clampf((d - cum[i - 1]) / maxf(0.001, cum[i] - cum[i - 1]), 0.0, 1.0)
		var a := (line[i - 1] - line[maxi(i - 2, 0)] if i > 1 else line[1] - line[0]).normalized()
		var b := (line[i] - line[i - 1]).normalized()
		return [line[i - 1].lerp(line[i], u), -a.lerp(b, u).normalized().orthogonal(), lerpf(_way.ys[i - 1], _way.ys[i], u)]
	var spot := func(z: float, x: float) -> Vector2:
		if z > -0.01:
			return top + out * z + side * x
		var w: Array = behind.call(z)
		return (w[0] as Vector2) + (w[1] as Vector2) * x
	var rows := ceili((length - 0.3 - from_z) / c)
	var high := func(z: float) -> float:                         # just under the paving, a little further under the setts
		return (deck if z > -0.01 else float(behind.call(z)[2])) - lerpf(float(_B.under[1]), float(_B.under[0]), smoothstep(-0.4, 0.0, z)) - maxf(z, 0.0) * slope
	var at := func(i: int, k: int) -> Vector3:                  # [x, z] of a corner, and how high the fill ends there
		var z := lerpf(from_z, length - 0.3, float(i) / rows)
		var half := float(_B.fill_half) if z > -0.01 else RampJoin.half_of(_way) - 0.05      # (right up to the walls, or one sees the sea between)
		var side_x := (k - 2) * 0.42 if k % 4 != 0 else (k - 2) * 0.5
		return Vector3(half * side_x, float(high.call(z)) - (float(_B.sag) if k % 4 == 0 else 0.0), z)      # (lower at the walls, whose top stones come later: no gap is seen under it)
	var vs := PackedVector3Array()
	var ks := PackedFloat32Array()
	for i in rows:
		for k in 4:
			for q: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k], [i + 1, k + 1], [i, k + 1]]:
				var o: Vector3 = at.call(q[0], q[1])
				var p: Vector2 = spot.call(o.z, o.x)
				var g := float(ground.call(p))
				var from := o.y if g > o.y - 0.1 else g - 0.12
				var k0 := turn(Vector3(p.x, from, p.y), FILL, 0.0)
				vs.append(Vector3(p.x, from, p.y))
				ks.append_array(PackedFloat32Array([k0, turn(Vector3(p.x, from, p.y), FILL, 1.0), from, o.y]))
	_vs = vs
	_ns = ks
	y = deck
	node = root
	_put_fill()
	# loose stones in it
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([top.snapped(Vector2(0.01, 0.01)), "ramp rubble"])
	var heap := StoneWall.new(hash([top.snapped(Vector2(0.01, 0.01)), "ramp rubble"]))
	heap.few = 5
	heap.lay = self
	heap.what = SET
	for i in int(_B.rubble):
		var z := rng.randf_range(from_z + 0.3, length - 0.8)
		var x := rng.randf_range(-1.0, 1.0) * (float(_B.fill_half) - 0.45)
		var up := rng.randf()
		var size := rng.randf_range(float(_B.size[0]), float(_B.size[1]))
		var p: Vector2 = spot.call(z, x)
		var g := float(ground.call(p))
		var end: float = high.call(z)
		if g > end - 0.15:
			continue
		var place := Vector3(p.x, lerpf(g, end - 0.05, up) - size * 0.6, p.y)
		key(place, FILL, up)
		heap.loose(place, size, Color(0.66, 0.61, 0.53), i)
	var stones := Node3D.new()
	stones.name = "Rubble"
	root.add_child(stones)
	heap.commit(stones, Vector3.ZERO, 32.0)
