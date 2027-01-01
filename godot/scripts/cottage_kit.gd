extends RefCounted
## MOCK-UP (branch mockup/cottage-kit, 1 Jan 2027): cottages built from the town house kit in place of their fixed models.
## The old model's yard things ("Props") stay. F9 in the game switches between new and old. Not for godot-v1 as it is.

static var on := true


static func draw(field, h: Dictionary, root: Node3D, model: Node3D) -> void:
	if not on:
		return
	var old := model.find_child("House", true, false) as Node3D
	if old == null:
		return
	old.visible = false
	var type := str(h.cottage)
	var CM: Dictionary = Cottages.cfg.models[type]
	var level := clampi(int(h.get("level", 1)), 1, 2)
	var floors := int(CM.floors[level - 1])
	var rng := RandomNumberGenerator.new()
	rng.seed = int(h.seed) * 131 + 17
	var r: Array = CM.walls
	# never wider than the old walls, so the yard things stay clear of it
	var w := (float(r[1]) - float(r[0])) * rng.randf_range(0.82, 1.0)
	var d := (float(r[3]) - float(r[2])) * rng.randf_range(0.92, 1.05)

	var spec: Dictionary = field.house_spec(h, "cottage_%s" % str(h.pid))
	spec.erase("footprint")
	spec.merge({"w": w, "d": d, "pos": Vector3.ZERO, "rot": 0.0, "terrace": false, "eaves": [], "floors": floors,
		"shop": false, "base_y": float(h.cot_y), "pitch": 24.0, "overhang": 0.45,
		"faces": {"front": "lane", "right": "side", "back": "back", "left": "side"},
		"walls": {"front": {"balcony": {}}, "right": {"door": false}, "back": {"door": false}, "left": {"door": false}}}, true)
	if type == "stair" and floors > 1:                          # a second door upstairs, at the head of the outside stair
		spec.walls["right"] = {"door": true, "door_floor": 1, "door_u": d * 0.72}
	var house: Node3D = field.build_house.call(spec)
	house.get_parent().remove_child(house)
	root.add_child(house)
	house.position = Vector3.ZERO
	house.rotation = Vector3.ZERO

	var mb := MeshBuilder.new()
	var stone := Color(0.80, 0.77, 0.71)
	var wood := Color(0.42, 0.30, 0.20)
	var gh: float = Kit.dim("ground_h")
	if type == "stair" and floors > 1:                          # the stair, up the right-hand side
		var steps := 16
		var run := minf(d - 1.2, 4.2)
		var head := -d * 0.5 + d * 0.28                         # (the wall runs from front to back)
		for k in steps:
			var top := gh * float(k + 1) / steps
			var z := head + run * (1.0 - float(k + 0.5) / steps)
			mb.box("rubble", Vector3(w * 0.5 + 0.55, top * 0.5 - 0.04, z), Vector3(1.0, top - 0.08, run / steps), Basis.IDENTITY, Color.WHITE)
			mb.box("stone", Vector3(w * 0.5 + 0.55, top - 0.04, z), Vector3(1.06, 0.08, run / steps + 0.02), Basis.IDENTITY, stone)
		mb.box("rubble", Vector3(w * 0.5 + 0.55, gh * 0.5 - 0.04, head - 0.55), Vector3(1.0, gh - 0.08, 1.1), Basis.IDENTITY, Color.WHITE)
		mb.box("stone", Vector3(w * 0.5 + 0.55, gh - 0.04, head - 0.55), Vector3(1.06, 0.08, 1.14), Basis.IDENTITY, stone)
	elif type == "porch":                                       # posts and a slatted shade along the front
		var out := 2.2
		var y := 2.65
		for i in 3:
			var x := lerpf(-w * 0.5 + 0.2, w * 0.5 - 0.2, i * 0.5)
			mb.box("stone", Vector3(x, y * 0.5 - 0.2, d * 0.5 + out), Vector3(0.26, y + 0.4, 0.26), Basis.IDENTITY, stone)
			mb.box("paint", Vector3(x, y + 0.05, d * 0.5 + out * 0.5), Vector3(0.12, 0.12, out + 0.35), Basis.IDENTITY, wood)
		mb.box("paint", Vector3(0, y + 0.15, d * 0.5 + out), Vector3(w + 0.1, 0.12, 0.14), Basis.IDENTITY, wood)
		for k in 7:
			mb.box("paint", Vector3(0, y + 0.24, d * 0.5 + 0.25 + k * 0.32), Vector3(w + 0.3, 0.05, 0.07), Basis.IDENTITY, wood.lightened(0.1))
	elif type == "leanto":                                      # a low shed against the left-hand side
		var lw := 2.1
		var ld := d * 0.72
		var x0 := -w * 0.5 - lw
		var x1 := -w * 0.5
		var zb := -d * 0.5
		var zf := zb + ld
		mb.box("rubble", Vector3((x0 + x1) * 0.5, 0.95, (zb + zf) * 0.5), Vector3(lw, 1.9, ld), Basis.IDENTITY, Color.WHITE)
		mb.box("paint", Vector3((x0 + x1) * 0.5, 0.8, zf + 0.02), Vector3(0.9, 1.6, 0.05), Basis.IDENTITY, wood)
		var e0 := x0 - 0.3
		House._roof_face(mb, "roof", [Vector3(e0, 1.9, zb - 0.25), Vector3(e0, 1.9, zf + 0.25), Vector3(x1, 2.75, zf + 0.25), Vector3(x1, 2.75, zb - 0.25)])
		for z in [zb, zf]:                                      # the wall carried up under the slope
			mb.tri("rubble", Vector3(x0, 1.9, z), Vector3(x1, 1.9, z), Vector3(x1, 2.7, z), Vector3(0, 0, signf(z - (zb + zf) * 0.5)), Color.WHITE)
	var mi := MeshInstance3D.new()
	mi.mesh = mb.commit(field.mats)
	root.add_child(mi)
