class_name WallLaying
extends QuayLaying
## HARB1 (30 Dec 2026): in what order the stones of a breakwall are laid. Drawing only.
## As at a quay (scripts/quay_laying.gd) the finished wall's own stones are made once, each with its turn from 0 to 1, and in each picture one number is set.
## How far the masons are comes from the rules (HarbourSite.laid).
##
## Order: from its land end outwards, a slice at a time. In each slice first the stones of both faces from the sea bed up, with the rubble between them, then the
## boulders on the sea side, the lowest first, then the paving and its edge stones. What lies more than `lead` metres behind the first stone is finished, and works.

var _lead := 0.1                          # the metres at work, as a share of its length
var _rocks := []                          # [the boulders of one shape (MultiMesh), their turns in order]


## The metres the masons are at work on at one time, as a share of the wall's length.
static func lead_of(long_: float) -> float:
	QuayLaying.ready()
	return clampf(float(QuayLaying.cfg.wall.lead) / maxf(1.0, long_), 0.01, float(QuayLaying.cfg.wall.lead_most))


func _init(line: PackedVector2Array, top_: float, ground: Callable) -> void:
	super({"y_deck": top_, "pts": Array(line), "poly": []}, ground)
	_lead = lead_of(long)
	left = false                                                # (nothing is put off for later)


func number(turn_: float) -> float:
	return clampf(turn_, 0.001, 0.999)


## In a slice: v = 0 (the first stone) to 1 (the last).
func _at_slice(p: Vector2, v: float) -> float:
	return _line.get_closest_offset(p) / long * (1.0 - _lead) + _lead * clampf(v, 0.0, 1.0)


func turn(at: Vector3, what: int, up := 1.0) -> float:
	var p := Vector2(at.x, at.z)
	var W: Dictionary = cfg.wall
	var wob := fposmod(sin(at.x * 12.9898 + at.z * 78.233) * 43758.5453, 1.0) * 0.04
	match what:
		PAVING: return _at_slice(p, float(W.paving) + wob)
		CAP: return _at_slice(p, float(W.cap) + wob)
		FILL: return _at_slice(p, float(W.fill) * up + wob + 0.05)
		LATE: return _at_slice(p, 0.97)
	var low := _low[_metre(_line.get_closest_offset(p) / long)]
	return _at_slice(p, float(W.faces) * clampf((at.y - low) / maxf(0.5, y - low), 0.0, 1.0) + wob)


## When a boulder is tipped in.
func rock(B: Dictionary) -> float:
	var R: Array = cfg.wall.rocks
	return number(_at_slice(B.p, lerpf(float(R[0]), float(R[1]), clampf((float(B.y) + 3.0) / 4.0, 0.0, 1.0))))


## The boulders of one shape, put into `mm` in the order of these turns.
func rocks(mm: MultiMesh, turns: PackedFloat32Array) -> void:
	_rocks.append([mm, turns])


## The rubble between its faces: the sea bed comes up to just under the paving. a, b = the two faces, high = the paving's height, point by point along them.
func fill(root: Node3D, a: PackedVector2Array, b: PackedVector2Array, high: PackedFloat32Array, ground: Callable) -> void:
	var had: Array[Array] = []                                   # each corner once
	for i in a.size():
		for k in 5:
			var p := a[i].lerp(b[i], 0.05 + 0.9 * k / 4.0)
			var top := high[i] - float(cfg.under)
			var g := float(ground.call(p))
			var from := top if g > top - 0.1 else g - 0.12
			var k0 := turn(Vector3(p.x, from, p.y), FILL, 0.0)
			var k1 := number(k0 + _lead * float(cfg.wall.fill))
			had.append([Vector3(p.x, from, p.y), PackedFloat32Array([number(k0), maxf(number(k0) + 0.002, k1), from, top])])
	for i in a.size() - 1:
		for k in 4:
			for q: int in [i * 5 + k, i * 5 + 5 + k, i * 5 + 6 + k, i * 5 + k, i * 5 + 6 + k, i * 5 + 1 + k]:
				_vs.append(had[q][0])
				_ns.append_array(had[q][1])
	node = root
	_put_fill()


func go(share: float, was: float, upto: float, grow: float, things: Array) -> void:
	super(share, was, upto, grow, things)
	for r: Array in _rocks:
		(r[0] as MultiMesh).visible_instance_count = (r[1] as PackedFloat32Array).bsearch(share, false)
