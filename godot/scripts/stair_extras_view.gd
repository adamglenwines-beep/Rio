extends RefCounted
## ST4 (29 Dec 2026): the pots, the lamp, the shrine and the arch on the player's stairs, as they are seen. Drawing only; what stands where: scripts/stair_extras.gd. The pots are the town's own
## (data/kit_plants.json), the lamp is the one beside its doors (data/door_lamps.json: it lights the ground from dusk to dawn), the shrines are its wall shrines (data/kit_shrines.json).

const X := preload("res://scripts/stair_extras.gd")
const ArchStone := preload("res://scripts/arch_stone.gd")
const StepLaying := preload("res://scripts/step_laying.gd")
static var mats := {}                      # the town's materials (PlotField.mats): the lamp's iron and glass are those of the houses' lamps, so that it glows with them at night


## works: it is still being built: each comes in its turn.
static func draw(root: Node3D, F: Dictionary, land: Callable, tint: Color, works: StepLaying = null) -> void:
	var with_ := str(F.shape.get("with", ""))
	if with_ == "":
		return
	if F.has("arch"):
		ArchStone.draw(root, F.arch, tint, works)
	var cols := HousePlants.colours(hash((F.top as Vector2).snapped(Vector2(0.1, 0.1))))
	var sw := StoneWall.new(hash([(F.top as Vector2).snapped(Vector2(0.01, 0.01)), "extras"]))
	sw.lay = works
	sw.what = QuayLaying.CAP
	var late := func(n: Node3D, more: float, part := QuayLaying.CAP) -> void:
		if works != null and n != null:
			QuayLaying.at_turn(n, minf(0.988, works.turn(n.position, part) + more))
	if X.has(with_, "shrine"):
		for q in X.places(F, "shrine", land):
			var C: Dictionary = X.cfg.shrine
			if q.back:                                                  # the wall is built up behind it
				var c := (q.p as Vector2) - (q.o as Vector2) * float(C.back[1]) * 0.5
				ArchStone.block(sw, c, (q.o as Vector2).orthogonal(), float(C.back[0]), float(C.back[1]), float(q.floor) - 0.1, float(q.floor) + float(C.back[2]), tint, 1, true)
			var n := Node3D.new()
			n.name = "StairShrine"
			n.position = q.at
			n.rotation.y = q.yaw
			root.add_child(n)
			Kit.add(n, "shrine", str(q.node), Transform3D.IDENTITY, {})
			late.call(n, 0.06)
	if X.has(with_, "lamp"):
		for q in X.places(F, "lamp", land):
			if q.has("post"):
				ArchStone.block(sw, q.p, (q.o as Vector2).orthogonal(), float(X.cfg.lamp.post[0]), float(X.cfg.lamp.post[0]), q.post[0], q.post[1], tint, 2)
			var n := Node3D.new()
			n.name = "StairLamp"
			n.position = q.at
			n.rotation.y = q.yaw
			root.add_child(n)
			PropKit.ready()
			Kit.add(n, "walllamp", "Lamp", Transform3D.IDENTITY, {"Iron": mats.get("kit_iron"), "Lamp": mats.get("lamp")} if mats.has("lamp") else {})
			if works == null:                                            # (it burns once the stairs are finished)
				DoorLamps.hang(n, Vector3.ZERO)
			late.call(n, 0.08, StepLaying.ARCH if F.has("arch") else QuayLaying.CAP)
	if X.has(with_, "pots"):
		for q in X.places(F, "pots", land):
			var n := PropKit.add(root, str(q.id), q.at, rad_to_deg(q.yaw), str(q.var), cols)
			if n == null:
				continue
			for mi in n.find_children("*", "MeshInstance3D", true, false):
				if mi.layers == SunReach.SHEET:
					mi.visible = false
					continue
				Quality.reach(mi, &"small", float(X.cfg.pots.range))
				(mi as MeshInstance3D).visibility_range_end_margin = 6.0
			late.call(n, 0.05)
	if sw.count > 0:
		sw.commit(root)


static func ghost(mb: MeshBuilder, F: Dictionary, c: Color, dark: Color, land: Callable) -> void:
	var with_ := str(F.shape.get("with", ""))
	if with_ == "":
		return
	if F.has("arch"):
		ArchStone.ghost(mb, F.arch, c, dark)
	for k in ["shrine", "lamp", "pots"]:
		if not X.has(with_, k):
			continue
		for q in X.places(F, k, land):
			var at: Vector3 = q.at
			match k:
				"pots":
					mb.box("preview", at + Vector3.UP * 0.18, Vector3(float(q.r), 0.36, float(q.r)) * Vector3(1.3, 1.0, 1.3), Basis.IDENTITY, c)
				"lamp":
					var o := Vector3((q.o as Vector2).x, 0, (q.o as Vector2).y)
					mb.box("preview", at + o * 0.3 - Vector3.UP * 0.1, Vector3(0.2, 0.34, 0.2), Basis.IDENTITY, c)
					if q.has("post"):
						mb.box("preview", Vector3(q.p.x, (float(q.post[0]) + 0.3 + float(q.post[1])) * 0.5, q.p.y), Vector3(0.34, float(q.post[1]) - float(q.post[0]) - 0.3, 0.34), Basis(Vector3.UP, float(q.yaw)), dark)
				"shrine":
					var b := Basis(Vector3.UP, float(q.yaw))
					if q.back:
						var C: Array = X.cfg.shrine.back
						mb.box("preview", Vector3(at.x, float(q.floor) + float(C[2]) * 0.5, at.z) - b.z * float(C[1]) * 0.5, Vector3(C[0], C[2], C[1]), b, dark)
					mb.box("preview", at + Vector3.UP * 0.4 + b.z * 0.1, Vector3(0.6, 0.9, 0.2), b, c)
