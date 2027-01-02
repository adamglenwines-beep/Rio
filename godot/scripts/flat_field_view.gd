class_name FlatFieldView
extends Node3D
## DEMO-TERR3: the vines of the flat fields (scripts/flat_fields.gd), as the vines of a terrace are drawn (TerraceLook.vines, one batch for each of its shapes and
## field). Their trees are island_trees.gd's (planted). Drawn again when a field comes or goes, and once a day while one still grows.

var _for := -1
var _day := -1
var _nodes := []


func _process(_dt: float) -> void:
	if FlatFields.version == _for and (_day == Records.today or not FlatFields.list.any(func(F): return FlatFields.size_of(F) < 1.0)):
		return
	_for = FlatFields.version
	_day = Records.today
	redraw()


func redraw() -> void:
	for n in _nodes:
		(n as Node).queue_free()
	_nodes = []
	if not TerraceLook.on():
		return
	var shapes := TerraceLook.vines()
	for F in FlatFields.list:
		if str(F.crop) != "vines":
			continue
		var grow := FlatFields.size_of(F)
		var by := []
		for s in shapes.size():
			by.append([])
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(["flat vines", int(F.id), roundi((F.at as Vector2).x * 10.0)])
		var V: Dictionary = TerraceLook.cfg.vines
		for t in FlatFields.rows(F):
			var at: Vector2 = t.at
			var s := rng.randf_range(float(V.size[0]), float(V.size[1]))
			var tone := rng.randf_range(0.82, 1.12)
			var warm := rng.randf_range(0.94, 1.14)
			var xf := Transform3D(Basis(Vector3.UP, float(t.turn) * 0.7 + (PI if rng.randf() < 0.5 else 0.0)).scaled(Vector3(s, s * rng.randf_range(0.9, 1.1), s)), Vector3(at.x, PlotField.height(at.x, at.y) - 0.03, at.y))
			by[rng.randi() % shapes.size()].append([xf, Color(tone * warm, tone, tone * (2.0 - warm), grow)])
		for k in shapes.size():
			if by[k].is_empty():
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = shapes[k]
			mm.instance_count = by[k].size()
			for i in by[k].size():
				mm.set_instance_transform(i, by[k][i][0])
				mm.set_instance_custom_data(i, by[k][i][1])
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.material_override = TerraceLook.leaf_material()
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if bool(TerraceLook.cfg.vines.shadow) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			Quality.reach(mi, &"plants", float(TerraceLook.cfg.vines.range_m))
			add_child(mi)
			_nodes.append(mi)
