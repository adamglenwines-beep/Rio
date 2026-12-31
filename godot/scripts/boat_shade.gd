extends RefCounted
## SHADOW1 (31 Dec 2026): what the sea has to know of a boat to give it one shadow (shaders/water.gdshader, "one shadow for a boat"): how high its hull and
## its rig stand and how far the rig reaches to the sides, and how much of the sun gets to it over the hills. Looks only: no rule asks for it.
## Kept in the boat's own entry in Sea.floats, so each is measured once, and the hills are asked again only when the sun or the boat has moved.

const UP := 1.0                 # metres over the water where the sun has to arrive
const STEP := 3.0               # metres from one look at the land to the next
const FAR := 300.0              # and how far away a hill is looked for
const TURN := 0.99985           # the hills are asked again when the sun has turned by about a degree,
const MOVED := 2.0              # or the boat has gone so many metres


## x: the hull's height over the water, y: the rig's, z: how far anything on it reaches to the side, w: how much sun it gets (0 to 1).
static func of(f: Dictionary, nd: Node3D, sun: Vector3, delta: float) -> Vector4:
	if not f.has("rig"):
		f["rig"] = _rig(nd, float(f.half_wid))
	var p := nd.global_position
	var at := Vector2(p.x, p.z)
	if not f.has("sun_way") or (f.sun_way as Vector3).dot(sun) < TURN or (f.sun_at as Vector2).distance_to(at) > MOVED:
		var first := not f.has("sun_way") or (f.sun_way as Vector3).dot(sun) < 0.98      # (another hour altogether: nothing to fade)
		f["sun_way"] = sun
		f["sun_at"] = at
		f["sun_to"] = sun_at(at, sun)
		if first:
			f["sun_is"] = f.sun_to
	f["sun_is"] = move_toward(float(f.sun_is), float(f.sun_to), delta * 1.5)
	var r: Vector3 = f.rig
	return Vector4(r.x, r.y, r.z, f.sun_is)


## How much of the sun comes over the land to a spot on the water: 1 = all, 0 = it lies in a hill's shade; in between at the shade's edge.
## land: another way to ask for the ground's height (the rule test has no field).
static func sun_at(at: Vector2, sun: Vector3, land := Callable()) -> float:
	if sun.y <= 0.02:
		return 0.0
	var flat := Vector2(sun.x, sun.z)
	var rise := sun.y / maxf(flat.length(), 0.001)              # metres up for each metre along the ground
	var way := flat.normalized()
	var most := 1.0
	var d := STEP
	while d < FAR and UP + d * rise < 160.0 and most > 0.0:
		var q := at + way * d
		most = minf(most, 0.5 + (UP + d * rise - (PlotField.height(q.x, q.y) if land.is_null() else float(land.call(q.x, q.y)))) / (0.6 + 0.02 * d))
		d += STEP + d * 0.02
	return clampf(most, 0.0, 1.0)


static func _rig(nd: Node3D, half_wid: float) -> Vector3:
	var inv := nd.global_transform.affine_inverse()
	var hull := 0.6
	var high := 0.6
	var side := half_wid
	var todo: Array = [nd]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		todo.append_array(n.get_children())
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			var b: AABB = (inv * (n as MeshInstance3D).global_transform) * (n as MeshInstance3D).get_aabb()
			high = maxf(high, b.end.y)
			side = maxf(side, maxf(absf(b.position.x), absf(b.end.x)))
			if b.end.y < 2.5:
				hull = maxf(hull, b.end.y)
	return Vector3(hull, minf(high, 25.0), minf(side, 12.0))
