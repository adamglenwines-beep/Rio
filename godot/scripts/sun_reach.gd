class_name SunReach
extends RefCounted
## V4 (25 Dec 2026): how far the shadows of the sun and the moon reach, by how far the camera is up and how it looks down. Sums only, nothing is
## drawn here: main.gd hands the answer to its two lights. Numbers: data/sun_shadows.json. Switch: StoneRun "shadows", start word --oldshadows.

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/sun_shadows.json"))


static func on() -> bool:
	return StoneRun.on("shadows")


## The nearest (x) and the farthest (y) ground in the picture, in metres straight ahead of the camera (as the graphics card counts depth).
## dist: from the camera to the spot it looks at; down: how far it looks down; fov: how much it sees from top to bottom (both in radians);
## ground: how high the spot lies above the sea.
static func seen(dist: float, down: float, fov: float, ground := 0.0) -> Vector2:
	ready()
	var up := dist * sin(maxf(down, 0.0))
	var half := fov * 0.5
	var low := minf(down + half, PI - 0.05)                    # the lower edge of the picture looks down this far
	var near := 0.0
	if low > 0.02:
		near = maxf(up - float(cfg.near.roofs), 0.0) / sin(low) * cos(half)
	var level := 1.0 - smoothstep(float(cfg.far.flat), float(cfg.far.steep), rad_to_deg(down))      # 1 = he looks along the ground
	var most := minf(maxf(dist * float(cfg.far.most), float(cfg.far.least) * level), float(cfg.far.end))
	var far := most
	if down - half > 0.02:                                     # else there is sky in the picture: no end to it
		far = (up + maxf(ground, 0.0) * float(cfg.far.sea)) / sin(minf(down - half, PI * 0.5)) * cos(half) * float(cfg.far.spare)
	far = maxf(minf(far, most), dist * 1.05)
	return Vector2(minf(near, dist), far)


## The step of the reach at or above what is wanted; `now` (the reach in use, 0 = none) is kept while it still does.
static func stepped(want: float, now: float) -> float:
	ready()
	var s := float(cfg.step.size)
	if now >= want and want > now / s / (1.0 + (s - 1.0) * float(cfg.step.back)):
		return now
	return pow(s, ceilf(log(want) / log(s) - 0.0001))


## As it was before V4, at any height: four rings out to 110 m. Close by it still is.
static func close_plan() -> Dictionary:
	ready()
	var base := float(cfg.close.reach)
	var R: Array = cfg.close.rings
	return {"reach": base, "rings": [float(R[0]) / base, float(R[1]) / base, float(R[2]) / base], "one": false, "soft": 1.0, "lift_sun": 1.0, "lift_moon": 1.0, "fade": 0.8, "no_thin": false, "sheets": false, "no_small": false}


## What the lights should do: {"reach": metres, "rings": [three shares of the reach] (empty = one map for all), "one": bool, "soft": share of the soft
## edge, "lift_sun", "lift_moon": share of the lift, "fade": where the reach begins to grow faint}. was: the last answer ({} = none yet).
static func plan(dist: float, down: float, fov: float, ground := 0.0, was := {}) -> Dictionary:
	ready()
	var C: Dictionary = cfg.close
	var R: Array = C.rings
	var base := float(C.reach)
	var part := smoothstep(float(C.from), float(C.to), dist)       # 0 = as it was close by, 1 = the rule for further off
	if part <= 0.0:
		return close_plan()
	var s := seen(dist, down, fov, ground)
	var before := float(was.get("reach", 0.0))
	var once := bool(was.get("one", false))
	var near := maxf(s.x * part, 0.1)
	var one: bool = dist > float(cfg.one_map.from) and s.y < near * float(cfg.one_map.over if once else cfg.one_map.under)
	# one map ends where the picture does, which may be nearer than the old 110 m; four rings never end sooner
	var reach := stepped(s.y, before if once else 0.0) if one else maxf(stepped(lerpf(base, maxf(s.y, base), part), 0.0 if once else before), base)
	var less := minf(base / reach, 1.0)                        # the engine lifts by the length of the whole map: longer map, smaller number
	var out := {"reach": reach, "rings": [], "one": one, "soft": lerpf(1.0, float(cfg.edge.soft), part), "fade": lerpf(0.8, float(cfg.far.fade), part),
		"lift_sun": lerpf(1.0, float(cfg.edge.lift_sun), part) * less, "lift_moon": lerpf(1.0, float(cfg.edge.lift_moon), part) * less, "no_thin": dist > float(cfg.thin.from), "sheets": dist > float(cfg.sheet.from), "no_small": dist > float(cfg.small.from)}
	if one:
		return out
	var first := clampf(near * float(cfg.near.spare), float(R[0]), reach * 0.6)
	# the third ring ends just behind the spot he looks at, so that the middle of the picture is never coarser than it was; the second lies between
	var share := log(float(R[2]) / float(R[0])) / log(base / float(R[0]))
	var third := minf(first * pow(reach / first, share), maxf(float(R[2]), dist * float(cfg.near.middle)))
	third = maxf(third, first * 1.1)
	var second := first * pow(third / first, log(float(R[1]) / float(R[0])) / log(float(R[2]) / float(R[0])))
	out.rings = [first / reach, second / reach, third / reach]
	return out


const THIN := 2                                            # the layer (a bit) of thin parts: seen by every camera and lit by every light, but not every shadow asks for it

## A part of a house as it is built: is it thin (data/sun_shadows.json thin)? Then its layer is its own, so that the lights can leave it out with one word.
static func sort_part(part: MeshInstance3D) -> void:
	ready()
	var b := part.mesh.get_aabb().size * part.transform.basis.get_scale().abs()
	var sides := [b.x, b.y, b.z]
	sides.sort()
	if sides[1] < float(cfg.thin.under):
		part.layers = THIN


const WALL := 4                                            # parts of a wall that has a sheet
const SHEET := 8                                           # the sheets
static var _sheet: ArrayMesh = null

## One wall of a house is built (KitHouse): its windows, doors, corners and plaster are some thirty jobs for a shadow whose outline is a plain
## rectangle. So the wall gets a sheet of that size just behind its face, seen by nobody, which throws the shadow in their place once he is high up
## (data/sun_shadows.json sheet). What sticks out of the wall (a balcony) goes on throwing its own. All sheets are one shape, so they are drawn in one go.
static func sheet(wall: Node3D, length: float, high: float) -> void:
	ready()
	for part in wall.get_children():
		if part is MeshInstance3D and part.mesh != null and part.layers != THIN:
			if (part.transform * part.mesh.get_aabb()).end.z < float(cfg.sheet.out):
				part.layers = WALL
	if _sheet == null:                                     # one metre by one, seen from both sides
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3(1, 1, 0), Vector3.UP])
		a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
		a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3, 2, 1, 0, 3, 2, 0])
		_sheet = ArrayMesh.new()
		_sheet.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var s := MeshInstance3D.new()
	s.name = "ShadeSheet"
	s.mesh = _sheet
	s.layers = SHEET
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	s.transform = Transform3D(Basis.from_scale(Vector3(length, high, 1.0)), Vector3(0, 0, -float(cfg.sheet.behind)))
	wall.add_child(s)


const SMALL := 16                                         # small loose props (a jar, a basket, a lobster pot)
static var _flat: StandardMaterial3D = null                # what the stand-ins below are "painted" with: nothing, seen from both sides
static var _box: ArrayMesh = null
static var _twins := {}                                    # a model's mesh -> the same shape in one piece

static func _stand_in(of: MeshInstance3D, shape: Mesh) -> void:
	if _flat == null:
		_flat = StandardMaterial3D.new()
		_flat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var t := MeshInstance3D.new()
	t.name = "ShadeTwin"
	t.mesh = shape
	t.material_override = _flat
	t.layers = SHEET
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	of.layers = WALL
	of.add_child(t, false, Node.INTERNAL_MODE_BACK)        # (get_children() passes it by, so nobody takes it for a part of the thing)


## 26 Dec 2026: a thing in five colours is drawn five times into the shadows, though a shadow has no colours. So a thing in several pieces gets an
## unseen twin of the very same shape in one piece, which throws its shadow once he is high up. A thing whose material moves it or has holes keeps its own.
static func twin(of: MeshInstance3D, keep := true) -> void:
	ready()
	if of.mesh == null or of.mesh.get_surface_count() < 2 or of.skin != null or not (of.mesh is ArrayMesh) or of.mesh.get_blend_shape_count() > 0:
		return
	for i in of.mesh.get_surface_count():
		if not _plain(of.get_active_material(i)):
			return
	var shape: ArrayMesh = _twins.get(of.mesh)
	if shape == null:
		shape = _one_piece(of.mesh)
		if keep:                                           # a model from a file: once for all of its kind
			_twins[of.mesh] = shape
	_stand_in(of, shape)


static func _plain(m: Material) -> bool:
	if m is BaseMaterial3D:
		return m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not m.grow
	return m is ShaderMaterial and m.shader != null and m.shader.resource_path.get_file() in cfg.twin.paints


static func _one_piece(mesh: Mesh) -> ArrayMesh:
	var faces := mesh.get_faces()
	if faces.size() / 3 < int(cfg.twin.fine):
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = faces
		var plain := ArrayMesh.new()
		plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return plain
	var st := SurfaceTool.new()                            # a fine model: with the coarser versions for far off that its own mesh has too
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in faces:
		st.add_vertex(v)
	st.generate_normals()
	st.index()
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
	im.generate_lods(25.0, 60.0, [])
	return im.get_mesh()


## A chimney: one box for all of them, no wider than its shaft (its cap sticks out), and ending under a pointed cap: as tall as the point its
## corners would shade the cap's own sunny sides.
static func box(of: MeshInstance3D, pointed: bool) -> void:
	ready()
	if _box == null:
		_box = ArrayMesh.new()
		var b := BoxMesh.new()
		_box.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.get_mesh_arrays())
	_stand_in(of, _box)
	var g := of.mesh.get_aabb()
	var w := float(cfg.twin.chimney)
	var less := float(cfg.twin.cap) if pointed else 0.0
	(of.get_child(-1, true) as Node3D).transform = Transform3D(Basis.from_scale(Vector3(g.size.x * w, g.size.y - less, g.size.z * w)), g.get_center() - Vector3(0, less * 0.5, 0))


## A prop as it is built (PropKit): small ones throw no shadow from far out, larger ones in several pieces get their twin.
static func prop(inst: Node) -> void:
	ready()
	for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false) + ([inst] if inst is MeshInstance3D else []):
		if mi.mesh == null or not mi.visible or mi.layers != 1:
			continue
		var b := mi.mesh.get_aabb().size * mi.transform.basis.get_scale().abs()
		if maxf(b.x, maxf(b.y, b.z)) < float(cfg.small.under):
			mi.layers = SMALL
		else:
			twin(mi)


## Hand a plan to one light. blur and lift: what the hour and the light ask for close by.
static func give(light: DirectionalLight3D, p: Dictionary, blur: float, lift: float) -> void:
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if p.one else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	light.directional_shadow_max_distance = p.reach
	light.directional_shadow_fade_start = p.fade
	if not p.one:
		light.directional_shadow_split_1 = p.rings[0]
		light.directional_shadow_split_2 = p.rings[1]
		light.directional_shadow_split_3 = p.rings[2]
	light.shadow_caster_mask = casters(p)
	light.shadow_blur = blur * float(p.soft) * float(p.get("wider", 1.0))      # wider: data/quality.json "soft"
	light.shadow_bias = lift


## Which layers throw a shadow: close by everything but the sheets, higher up no thin parts, and then the sheets in place of the walls' parts
## (and the twins in place of what is in several pieces); from far out no small loose props.
static func casters(p: Dictionary) -> int:
	return 0xFFFFFFFF & ~((THIN | ShadeMap.TOP if p.no_thin else 0) | (WALL if p.sheets else SHEET) | (SMALL if p.no_small else 0))
