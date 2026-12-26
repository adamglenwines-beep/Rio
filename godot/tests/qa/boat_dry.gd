extends RefCounted
## Y11 (26 Dec 2026): is there foam or water inside a boat under way? Looks down into boats that move, each once with the foam strip as it was before
## (old) and once as it is (new). --who=sail_gozzo (or crew: the rowed ones, sailing: tartane and leudi), --pace=fastest, --count=8, --dist=9 metres off, --out=<folder>
const QA := preload("res://tests/qa/qa.gd")


func run(m) -> void:
	var f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	QA.prep(m, 13.0)
	for i in 4:
		await m.get_tree().process_frame
	var out := QA.arg("out", "/tmp/dry")
	var sea = m.valley_sea
	var vp: Viewport = m.get_viewport()
	vp.disable_3d = true                                       # (only the pictures are drawn: a frame in the cloud takes seconds)
	var shots := 0
	var frames := 0
	var seen := {}
	while shots < int(QA.arg("count", "8")) and frames < 6000:
		Growth.speed = QA.arg("pace", "fastest")
		await m.get_tree().process_frame
		frames += 1
		if frames % 600 == 0:
			print("DRY frame %d" % frames)
		var wakes: Wakes = sea.find_children("*", "Wakes", true, false)[0] if not sea.find_children("*", "Wakes", true, false).is_empty() else null
		if wakes == null:
			wakes = m.find_children("*", "Wakes", true, false)[0]
		var pick: Dictionary = {}
		for id in wakes.wakes:                                 # one that goes well, the least looked at first
			var w: Dictionary = wakes.wakes[id]
			if w.node == null or not is_instance_valid(w.node) or not (w.node as Node3D).has_meta(QA.arg("who", "sail_gozzo")) or not (w.node as Node3D).is_visible_in_tree():
				continue
			if pick.is_empty() or int(seen.get(id, 0)) < int(seen.get((pick.node as Node3D).get_instance_id(), 0)):
				if float(w.strong) > 0.3:
					pick = w
		if pick.is_empty():
			for w in wakes.wakes.values():                         # (the trail is laid only in sight: look at one that moves until it goes)
				if w.node != null and is_instance_valid(w.node) and (w.node as Node3D).has_meta(QA.arg("who", "sail_gozzo")) and (w.node as Node3D).is_visible_in_tree() and not Sea.tied(w.node):
					QA.look(m, (w.node as Node3D).global_position, 0.0, -52.0, 13.0)
			continue
		var b: Node3D = pick.node
		var bid := b.get_instance_id()
		seen[bid] = int(seen.get(bid, 0)) + 1
		for i in 30:                                            # stay with it a moment, so that its trail lies there
			if not is_instance_valid(b):
				break
			QA.look(m, b.global_position + Vector3(0, 0.4, 0), 200.0, -52.0, 11.0)
			await m.get_tree().process_frame
		if not is_instance_valid(b) or pick.mat == null:
			continue
		Growth.speed = "paused"
		QA.look(m, b.global_position + Vector3(0, 0.4, 0), rad_to_deg(b.global_rotation.y) + 110.0, -48.0, float(QA.arg("dist", "9")))
		await m.get_tree().process_frame
		for side in ["old", "new"]:
			vp.disable_3d = false
			for i in 3:
				pick.mat.set_shader_parameter("hull_inset", 99.0 if side == "old" else 0.015)
				await m.get_tree().process_frame
			await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_jpg("%s/%02d-%s.jpg" % [out, shots, side], 0.92)
			vp.disable_3d = true
		var e: Dictionary = pick.float
		print("DRY %02d %s kind %s strong %.2f roll %.3f pitch %.3f y %.2f reach %s" % [shots, b.name, e.hull, pick.strong, e.roll, e.pitch, b.global_position.y, Sea.hull_reach])
		shots += 1
	print("DRY done %d in %d frames, kinds %s" % [shots, frames, Sea.hull_keys])
	m.get_tree().quit()
