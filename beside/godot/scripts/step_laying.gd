extends QuayLaying
## ST1 (28 Dec 2026): in what order the stones of stairs or a ramp are laid. Drawing only. As at a quay (scripts/quay_laying.gd) and a boat ramp the finished stones are made once, each with
## its turn from 0 to 1, and in each picture one number is set. Numbers: data/stairs.json `build`.
##
## Order: from the foot up. At each place the lower stones of the walls at its sides first, then its step (or its row of paving) from one side to the other, then the cap stones.

var low := 0.0                             # how high it is at its foot (y = at its head)
var half := 1.0
var one := 0.05                            # the share of the way one step or one row of paving takes
var _B: Dictionary
const ARCH := 20                           # ST4: a stone of the arch over the stairs: from its foot up, both sides together
var arch := [0.0, 1.0, 0.3, 0.97]          # its lowest and highest stone, and when it is begun and closed


## line = its middle, from the foot to the head; one_ = metres of a step.
func _init(line: PackedVector2Array, low_: float, high: float, half_: float, one_: float, ground: Callable, B: Dictionary) -> void:
	Quay.ready()
	_B = B
	low = low_
	half = half_
	super({"y_deck": high, "pts": Array(line), "poly": []}, ground)
	one = one_ / long
	left = false                                                # (nothing is put off for later)


## What is seen between and behind stones that do not lie yet: earth and mortar.
func core() -> Color:
	return Color(_B.core[0], _B.core[1], _B.core[2])


func number(turn_: float) -> float:
	return clampf(turn_, 0.002, 0.985)


func turn(at: Vector3, what: int, _up := 1.0) -> float:
	if what == ARCH:
		return lerpf(arch[2], arch[3], clampf((at.y - float(arch[0])) / maxf(0.1, float(arch[1]) - float(arch[0])), 0.0, 1.0)) + 0.012 * fposmod(sin(at.x * 12.9898 + at.z * 78.233) * 43758.5453, 1.0)
	var p := Vector2(at.x, at.z)
	var a := _line.get_closest_offset(p)
	var c := _line.sample_baked(a)
	var t := (_line.sample_baked(minf(a + 0.1, long)) - _line.sample_baked(maxf(a - 0.1, 0.0))).normalized()
	var u := a / long
	var on := float(_B.run) * u + 0.01 * fposmod(sin(at.x * 12.9898 + at.z * 78.233) * 43758.5453, 1.0)
	match what:
		WALL, BACK: return on + float(_B.wall) * (1.0 - clampf((lerpf(low, y, u) - at.y) / float(_B.lead), 0.0, 1.0))
		PAVING: return on + float(_B.paving) + float(_B.run) * one * clampf((p - c).cross(t) / (half * 2.0) + 0.5, 0.0, 1.0)
		CAP: return on + float(_B.cap)
	return on + float(_B.wall)


## When the stones come to a peg.
func peg(q: Vector2) -> float:
	return number(turn(Vector3(q.x, -99.0, q.y), WALL))


## ---- a lane or a stone way that loses its steps: its new paving, a row at a time over the steps, and the cross-ribs. ys = its height at each point of `line` (from the foot up).
func run(root: Node3D, line: PackedVector2Array, ys: PackedFloat32Array, tint: Color, floor_mat: Material) -> void:
	var cum := PackedFloat32Array([0.0])
	for i in range(1, line.size()):
		cum.append(cum[i - 1] + line[i].distance_to(line[i - 1]))
	var whole := cum[-1]
	var lift := float(_B.over)
	var at := func(d: float) -> Array:                          # [the place so many metres up it, its way to the side, its height]
		var i := clampi(cum.bsearch(d), 1, line.size() - 1)
		var u := clampf((d - cum[i - 1]) / maxf(0.001, cum[i] - cum[i - 1]), 0.0, 1.0)
		var a := (line[i - 1] - line[maxi(i - 2, 0)] if i > 1 else line[1] - line[0]).normalized()
		var b := (line[i] - line[i - 1]).normalized()
		var e := (line[mini(i + 1, line.size() - 1)] - line[i] if i < line.size() - 1 else line[i] - line[i - 1]).normalized()
		var w := (a + b).normalized().lerp((b + e).normalized(), u).normalized()
		return [line[i - 1].lerp(line[i], u), w.orthogonal(), lerpf(ys[i - 1], ys[i], u) + lift]
	var mb := MeshBuilder.new()
	var rows := maxi(1, ceili(whole / float(_B.row)))
	const ACROSS := 4
	for k in rows:
		var A: Array = at.call(whole * k / rows)
		var C: Array = at.call(whole * (k + 1) / rows)
		for j in ACROSS:
			var x0 := (float(j) / ACROSS * 2.0 - 1.0) * half
			var x1 := (float(j + 1) / ACROSS * 2.0 - 1.0) * half
			var v := [[A, x0], [A, x1], [C, x1], [C, x0]].map(func(q: Array) -> Vector3:
				var p: Vector2 = (q[0][0] as Vector2) + (q[0][1] as Vector2) * float(q[1])
				return Vector3(p.x, q[0][2], p.y))
			mb.num = key((v[0] + v[2]) * 0.5, PAVING)
			mb.quad("floor", v[0], v[1], v[2], v[3], Vector3.UP)
	var mi := MeshInstance3D.new()
	mi.name = "RampTop"
	mi.mesh = mb.commit({"floor": material(floor_mat)})
	root.add_child(mi)
	var sw := StoneWall.new(hash([line[0].snapped(Vector2(0.01, 0.01)), "ramp made"]))
	sw.few = 5
	sw.lay = self
	sw.what = PAVING
	var n := 0
	for c in RampStone.ribs(0.0, whole, at):
		RampStone.rib(sw, c, half - 0.05, tint, n)
		n += 1
	sw.commit(root, Vector3.ZERO, 32.0)
