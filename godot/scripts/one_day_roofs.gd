extends RefCounted
## DAY1 (29 Dec 2026): how high everything is around somebody the camera goes with: houses to their ridge, buildings to their top, the ground and the sea. Only sums, no drawing: a map of small squares, each worked
## out when it is first asked for. one_day_view.gd keeps the camera out of all of it.

var f
var _c := {}
var _g := 0.5
var _tops := {}                        # square -> [how high the ground (or the sea's crest) is, how high what stands there]
var _near := {}                        # 8 m squares -> [[outline, top], ..]
var _sig := 0
var _asked := 0.0


func _init(field) -> void:
	f = field
	_c = OneDay.cfg.camera
	_g = float(_c.grid)
	look()


## Has something been built, pulled down or made higher? Then the map is begun again (true). PAIR1: what has grown since the last look rises in the map at `roof_rises` metres a second, so that a camera that
## stands above it is lifted and not thrown (its works have only just begun then).
func look() -> bool:
	_asked = Time.get_ticks_msec() * 0.001
	var sum := [f.plots.houses.size(), f.services.size(), str(f._live_sig)]
	for h in f.plots.houses:
		sum.append(int(h.get("floors", 2)))
	var now := hash(sum)
	if now == _sig:
		return false
	var first := _sig == 0
	_sig = now
	_rising = []
	_tops = {}
	_near = {}
	_parts = {}
	for h in f.plots.houses:
		var id: String = f.house_id(h)
		var top := float(h.get("floor_y", 0.0)) + float(h.get("floors", 2)) * 3.0 + float(_c.roof)
		var T: Array = _high_now.get(id, [top if first else float(h.get("floor_y", 0.0)), top])
		T[0] = minf(T[0], top)
		T[1] = top
		_high_now[id] = T
		if T[0] < top:
			_rising.append(T)
		_stands(PackedVector2Array(h.poly), T)
	var drawn := {}
	for n in f.services_node.get_children():
		if n is Node3D and n.has_meta("svc_at") and not n.is_queued_for_deletion():
			drawn[n.get_meta("svc_at")] = n
	for s in f.services:
		var k := str(s.kind)
		if s.has("site") or s.has("pools") or Towns.has_piazza(k) or k in ["quay", "pier", "breakwall", "slipway"] or not drawn.has(s.at):
			continue
		_stands(PackedVector2Array(f.service_solid(s)), [INF, INF], drawn[s.at])
	return true


var _high_now := {}                    # a house -> [how high it counts now, how high it will]
var _rising := []                      # those that are not there yet

func rise(dt: float) -> void:
	for T in _rising:
		T[0] = minf(T[1], T[0] + dt * float(_c.roof_rises))
	if not _rising.is_empty():
		_rising = _rising.filter(func(T): return T[0] < T[1])


## `drawn`: how high it is there is asked of the building as it is drawn (a church has its open forecourt within its outline, a stable its yard).
func _stands(poly: PackedVector2Array, top: Array, drawn: Node3D = null) -> void:
	if poly.size() < 3:
		return
	for ring in Geometry2D.offset_polygon(poly, float(_c.eaves)):
		var box := Rect2(ring[0], Vector2.ZERO)
		for p in ring:
			box = box.expand(p)
		for x in range(floori(box.position.x / 8.0), floori(box.end.x / 8.0) + 1):
			for z in range(floori(box.position.y / 8.0), floori(box.end.y / 8.0) + 1):
				(_near.get_or_add(Vector2i(x, z), []) as Array).append([ring, top, drawn])


func _at(x: float, z: float) -> Vector2:
	var k := Vector2i(roundi(x / _g), roundi(z / _g))
	var v = _tops.get(k)
	if v == null:
		if _tops.size() > 60000:
			_tops = {}
		var p := Vector2(k) * _g
		var top := -INF
		var still := true
		for e in _near.get(Vector2i(floori(p.x / 8.0), floori(p.y / 8.0)), []):
			if e[1][1] > top and Geometry2D.is_point_in_polygon(p, e[0]):
				top = maxf(top, e[1][0] if e[2] == null else _drawn_top(e[2], p))
				still = still and e[1][0] == e[1][1]
		v = Vector2(f.cam.clear_h(p.x, p.y), top)
		if still:
			_tops[k] = v
	return v


static var _faces := {}                 # a building's mesh -> its faces, for the ray from above (made when first asked)
var _parts := {}                       # a drawn building -> [[faces, from the world to it, back], ..]

## How high a drawn building is at `p` (or within a hand's breadth of it): -INF where one can walk.
func _drawn_top(n, p: Vector2) -> float:
	if not is_instance_valid(n):
		return -INF
	if not _parts.has(n):
		var L := []
		var todo: Array = [n]
		while not todo.is_empty():
			var c: Node = todo.pop_back()
			todo.append_array(c.get_children())
			if c is MeshInstance3D and c.mesh != null and c.is_visible_in_tree():
				if not _faces.has(c.mesh):
					_faces[c.mesh] = (c.mesh as Mesh).generate_triangle_mesh()
				if _faces[c.mesh] != null:
					L.append([_faces[c.mesh], c.global_transform.affine_inverse(), c.global_transform])
		_parts[n] = L
	var top := -INF
	var by := float(_c.eaves)
	for q in [p, p + Vector2(by, 0), p - Vector2(by, 0), p + Vector2(0, by), p - Vector2(0, by)]:
		for e in _parts[n]:
			var hit: Dictionary = (e[0] as TriangleMesh).intersect_ray(e[1] * Vector3(q.x, 90.0, q.y), (e[1] as Transform3D).basis * Vector3(0, -1, 0))
			if not hit.is_empty():
				top = maxf(top, (e[2] * (hit.position as Vector3)).y)
	return top + 0.1 if top > PlotField.height(p.x, p.y) + 1.6 else -INF


## Is this spot within a house or a building (or under its eaves)?
func covered(p: Vector3) -> bool:
	return _at(p.x, p.z).y > p.y


## Is this point in a wall, a roof, a hill or the sea, or nearer to one than `by` metres?
func inside(p: Vector3, by := 0.0) -> bool:
	var t := _at(p.x, p.z)
	return p.y < t.x + by + 0.25 or p.y < t.y + by                # (the ground slopes within a square)


static func _dir(yaw: float, pitch: float) -> Vector3:
	return Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Vector3(0, 0, 1)


## How far the camera can stand back from `aim` that way before something is in between: 0 = not at all. Somebody under eaves, in a passage or in a doorway: from where the way out is on.
func arm(aim: Vector3, yaw: float, pitch: float, dist: float) -> float:
	var d := _dir(yaw, pitch)
	var clear := float(_c.clear)
	var r := 0.6
	var free := -1.0
	while r < dist + clear:
		var hit := inside(aim + d * r, 0.2)
		if hit and free >= 0.0:
			return r - clear if r - clear >= maxf(free, minf(dist, float(_c.arm_least))) else 0.0
		if not hit and free < 0.0:
			free = r
		r += 0.4
	return dist if free >= 0.0 and free <= dist else 0.0


## The best view on `aim` from behind (`yaw`): [how good, which way, how steep, how far off]. As the player has it (`pitch`, `dist`) if nothing is in between; else steeper, up to where one looks over the roofs; or nearer, in the lane itself;
## or a little from the side. Straight down is the last thing to want: one sees a hat. `side` = how far to the side the view is already, so that it does not go to and fro.
func best(aim: Vector3, yaw: float, pitch: float, dist: float, side := 0.0, sides := true) -> Array:
	var step := deg_to_rad(float(_c.step))
	var last := minf(pitch, deg_to_rad(float(_c.steepest)))
	var out_ := [-INF, yaw, last, 0.0]
	for off in ([side, 0.0] + (_c.sides as Array).map(func(d): return deg_to_rad(float(d))) if sides else [0.0]):
		var costs := absf(off) * float(_c.side_costs) + (float(_c.turn_costs) if off != side and sides else 0.0)
		if out_[0] >= 1.0 - costs:                                # (no view from there can be better)
			continue
		var a := pitch
		while true:
			var r := arm(aim, yaw + off, a, dist)
			var good := minf(1.0, r / (dist * 0.92)) - maxf(0.0, -a - deg_to_rad(float(_c.steep_from))) * float(_c.steep_costs) - costs
			if r > 0.0 and good > out_[0]:
				out_ = [good, yaw + off, a, minf(r, dist)]
			if a <= last or out_[0] > good + 0.05 and r >= dist * 0.92 or r >= dist * 0.92 and a > deg_to_rad(-50.0):
				break
			a = maxf(a - step, last)
	if out_[3] == 0.0:
		out_[3] = out(aim, yaw, last, dist)
	return out_


## How high over somebody at `p` the camera is over every roof within a few metres.
func over(p: Vector3, up: float) -> float:
	var top := p.y
	for x in range(-3, 4):
		for z in range(-3, 4):
			var t := _at(p.x + x, p.z + z)
			top = maxf(top, maxf(t.x, t.y))
	return maxf(6.0, top - p.y - up + 1.2)


## The nearest open spot to `arm` metres off, that way: nearer if there is one, else further.
func out(aim: Vector3, yaw: float, pitch: float, far: float) -> float:
	var d := _dir(yaw, pitch)
	var least := float(_c.arm_least)
	var r := 0.0
	while r < 40.0:
		for x in [far - r, far + r]:
			if x >= least and not inside(aim + d * x, 0.2):
				return x
		r += 0.2
	return far


## The view nearest to this one whose camera stands in the open: [how steep, how far off]: steeper, nearer or further, whichever is the shortest way. `wide` = so far from every wall.
func open_by(aim: Vector3, yaw: float, pitch: float, far: float, by := 0.2, wide := 0.0) -> Array:
	var x := 0.0
	while x < 30.0:
		if not tight(aim + _dir(yaw, maxf(pitch - x / far, -1.55)) * far, by, wide):
			return [maxf(pitch - x / far, -1.55), far]
		if far - x >= float(_c.arm_least) and not tight(aim + _dir(yaw, pitch) * (far - x), by, wide):
			return [pitch, far - x]
		if not tight(aim + _dir(yaw, pitch) * (far + x), by, wide):
			return [pitch, far + x]
		x += 0.15
	return [pitch, far]


func tight(p: Vector3, by: float, wide: float) -> bool:
	return inside(p, by) or wide > 0.0 and (inside(p + Vector3(wide, 0, 0), by) or inside(p - Vector3(wide, 0, 0), by) or inside(p + Vector3(0, 0, wide), by) or inside(p - Vector3(0, 0, wide), by))


## Does one see `p` from `eye`?
func sees(eye: Vector3, p: Vector3) -> bool:
	var far := eye.distance_to(p)
	var d := (eye - p) / maxf(0.01, far)
	var r := 1.2
	while r < far:
		var q := p + d * r
		var t := _at(q.x, q.z)
		if q.y < t.x - 0.2 or q.y < t.y - 2.2 and r > 1.5:         # (a roof is lower at its edge than at its ridge)
			return false
		if q.y > 60.0:
			break
		r += 0.5 if r < 40.0 else 2.0
	return true


## Before the door of the house or building at `p`: the nearest open spot, on the side where the lane is.
func before(p: Vector2, field) -> Vector3:
	var best := p
	var bd := INF
	for i in 16:
		var d := Vector2.from_angle(TAU * i / 16.0)
		var r := 0.0
		while r < 14.0 and _at(p.x + d.x * r, p.y + d.y * r).y > -INF:
			r += 0.5
		var q := p + d * (r + 0.4)
		var far: float = field.plots.lane_dist(q) + r * 0.3
		if far < bd:
			bd = far
			best = q
	return Vector3(best.x, maxf(0.0, PlotField.height(best.x, best.y)), best.y)
