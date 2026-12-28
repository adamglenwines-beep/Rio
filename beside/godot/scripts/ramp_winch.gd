class_name RampWinch
extends RefCounted
## P2 (26 Dec 2026): the hand winch at the top of a boat ramp, in the place of the old capstan of the ramp's model: two posts, a drum that lies across, an iron crank. It is drawn
## with the ramp; the boat that lives there (BeachHaulShow) turns it and draws the rope. Where it stands and how high: data/beach_haul.json, "winch".

static var _at := {}                   # top of the ramp -> its drum with the crank (Node3D)
static var _still: Mesh                # the posts
static var _turns: Mesh                # drum, coils of rope and crank
static var _new := false               # Y6: which of the two looks these are
static var _slip := {}                 # the ramp's own mesh -> the same without its capstan


## The winch's place and the way it looks, in the ramp's own directions (x to the side, z out from the top).
static func lies() -> Transform3D:
	BeachHaul.ready()
	var W: Dictionary = BeachHaul.cfg.winch
	return Transform3D(Basis(Vector3.UP, deg_to_rad(float(W.turned))), Vector3(W.at[0], 0.0, W.at[1]))


## Where the man stands at the crank, looking the way the winch looks.
static func stands() -> Vector3:
	var W: Dictionary = BeachHaul.cfg.winch
	return lies() * Vector3(-float(W.aside), 0.0, -float(W.before))


## N13 (27 Dec 2026): the side of the ramp (-1 or 1, x as above) on which he works and the crew steps out and goes by; the winch itself stands in the middle.
static func side() -> float:
	BeachHaul.ready()
	return signf(float(BeachHaul.cfg.winch.side))


## ramp: the node the ramp is drawn in (z out to sea, 0 at its top); slip: its model, or null; top: its place on the map.
static func add(ramp: Node3D, slip: Node3D, deck: float, top: Vector2) -> void:
	if slip != null:
		for mi: MeshInstance3D in slip.find_children("*", "MeshInstance3D", true, false) + ([slip] if slip is MeshInstance3D else []):
			mi.mesh = _without_capstan(mi.mesh)
	_ready()
	var w := Node3D.new()
	w.name = "Winch"
	ramp.add_child(w)
	w.transform = Transform3D(Basis.IDENTITY, Vector3(0, deck, 0)) * lies()
	var posts := MeshInstance3D.new()
	posts.mesh = _still
	posts.visibility_range_end = 160.0
	w.add_child(posts)
	var drum := MeshInstance3D.new()
	drum.name = "Drum"
	drum.mesh = _turns
	drum.position.y = float(BeachHaul.cfg.winch.axle)
	drum.visibility_range_end = 160.0
	w.add_child(drum)
	_at[top] = drum


static func drum(top: Vector2) -> Node3D:
	var d: Variant = _at.get(top)
	return d if is_instance_valid(d) else null


static func clear() -> void:
	_at.clear()


## The ramp's model without the capstan beside its top and the rope that was drawn down the stones.
static func _without_capstan(m: Mesh) -> Mesh:
	if not _slip.has(m):
		var out := ArrayMesh.new()
		for i in m.get_surface_count():
			var mat := m.surface_get_material(i)
			var name_ := mat.resource_name if mat != null else ""
			if name_.begins_with("Rope"):
				continue
			var a := m.surface_get_arrays(i)
			if name_.begins_with("Timber"):
				var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var keep := PackedInt32Array()
				var I: PackedInt32Array = a[Mesh.ARRAY_INDEX]
				for t in range(0, I.size(), 3):
					var c := (V[I[t]] + V[I[t + 1]] + V[I[t + 2]]) / 3.0
					if c.x < 1.3 or c.z > 0.05:
						keep.append_array([I[t], I[t + 1], I[t + 2]])
				a[Mesh.ARRAY_INDEX] = keep
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			out.surface_set_material(out.get_surface_count() - 1, mat)
		_slip[m] = out
		_slip[out] = out
	return _slip[m]


static func _ready() -> void:
	if _still != null and _new == BoatRamp.on():
		return
	BeachHaulShow.ready()
	var W: Dictionary = BeachHaul.cfg.winch
	_new = BoatRamp.on()
	if _new:                                                    # Y6 (26 Dec 2026): a trestle, a drum between iron cheeks and a crank at each end
		_still = BoatRamp.trestle(float(W.axle))
		_turns = BoatRamp.turning(float(W.arm), float(W.aside))
		return
	var h := float(W.axle)
	var wood: Material = (BeachHaulShow._logs as PrimitiveMesh).material
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.16, 0.14, 0.13)
	iron.metallic = 0.5
	iron.roughness = 0.7
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x: float in [-0.36, 0.36]:
		_beam(st, Vector3(x, -0.05, 0.0), Vector3(x, h + 0.16, 0.0), 0.11, 0.15)
		_beam(st, Vector3(x, 0.02, -0.42), Vector3(x, h * 0.66, -0.03), 0.075, 0.09)      # a strut behind, against the pull
		_beam(st, Vector3(x, 0.045, -0.52), Vector3(x, 0.045, 0.34), 0.10, 0.09)
	_beam(st, Vector3(-0.36, 0.20, 0.0), Vector3(0.36, 0.20, 0.0), 0.08, 0.10)
	st.generate_normals()
	st.set_material(wood)
	_still = st.commit()
	var out := ArrayMesh.new()
	var d := SurfaceTool.new()
	d.begin(Mesh.PRIMITIVE_TRIANGLES)
	_round(d, -0.31, 0.31, 0.105)
	d.set_material(wood)
	d.commit(out)
	var r := SurfaceTool.new()
	r.begin(Mesh.PRIMITIVE_TRIANGLES)
	_coils(r, -0.15, 0.15, 0.118, 0.016, 10)                   # the rope already on the drum
	r.set_material((BeachHaulShow._cord as PrimitiveMesh).material)
	r.commit(out)
	var k := SurfaceTool.new()
	k.begin(Mesh.PRIMITIVE_TRIANGLES)
	var arm := float(W.arm)
	_round(k, -0.47, 0.42, 0.022)
	_beam(k, Vector3(-0.455, -0.04, 0.0), Vector3(-0.455, arm + 0.03, 0.0), 0.022, 0.045)
	_round(k, -float(W.aside) - 0.19, -0.45, 0.017, arm)
	k.set_material(iron)
	k.commit(out)
	_turns = out


static func _beam(st: SurfaceTool, a: Vector3, b: Vector3, wide: float, deep: float) -> void:
	var m := BoxMesh.new()
	m.size = Vector3(wide, a.distance_to(b), deep)
	var y := (b - a).normalized()
	var x := Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP
	st.append_from(m, 0, Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5))


static func _round(st: SurfaceTool, x0: float, x1: float, r: float, up := 0.0) -> void:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = x1 - x0
	m.radial_segments = 12
	m.rings = 1
	st.append_from(m, 0, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3((x0 + x1) * 0.5, up, 0.0)))


## Rope wound round the drum: n turns side by side from x0 to x1, each a round ridge of half-thickness `thick` on a drum of radius r.
static func _coils(st: SurfaceTool, x0: float, x1: float, r: float, thick: float, n: int) -> void:
	var rows := []                                             # x, radius, and the way the surface looks (along x, outwards)
	for i in n:
		for k in 4:
			var a := lerpf(0.12, 0.88, k / 3.0) * PI
			rows.append([lerpf(x0, x1, (i + 0.5) / n) - cos(a) * (x1 - x0) * 0.5 / n, r + sin(a) * thick, Vector2(-cos(a), sin(a))])
	for i in rows.size() - 1:
		for j in 14:
			var q := []
			for c in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				var w: Array = rows[c[0]]
				var t: float = c[1] * TAU / 14.0
				st.set_normal(Vector3(w[2].x, w[2].y * cos(t), w[2].y * sin(t)))
				st.set_uv(Vector2(c[1] / 14.0, float(c[0]) / rows.size()))
				st.add_vertex(Vector3(w[0], float(w[1]) * cos(t), float(w[1]) * sin(t)))
