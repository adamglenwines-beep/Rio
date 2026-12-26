extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## Y11 (26 Dec 2026): is there foam or water inside a boat under way? Follows every one at speed and looks down into it. --who=sail_gozzo (or crew: the rowed ones, sailing: tartane and leudi), --pace=fastest, --out=<folder>
func run(m) -> void:
	var f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	QA.prep(m, 13.0)
	for i in 8: await m.get_tree().process_frame
	Growth.speed = QA.arg("pace", "fastest")
	var out := QA.arg("out", "/tmp/wet")
	var sea = m.valley_sea
	var shots := 0
	for i in 2600:
		await m.get_tree().process_frame
		if i % 40 != 0 or shots >= 26: continue
		var all := []
		for b: Node3D in f.find_children("*", "Node3D", true, false):
			if b.has_meta(QA.arg("who", "sail_gozzo")) and b.is_visible_in_tree() and not Sea.tied(b): all.append(b)
		if all.is_empty(): continue
		var b: Node3D = all[shots % all.size()]
		var e = null
		for q in sea.floats:
			if is_instance_valid(q.node) and q.node == b: e = q
		QA.look(m, b.global_position + Vector3(0, 0.4, 0), 200.0, -52.0, 13.0)
		await m.get_tree().process_frame
		await QA.snap(m, "%s/w%02d.jpg" % [out, shots])
		print("WET %02d %s boats %d afloat %s kind %s roll %.3f pitch %.3f y %.2f dry %s keys %s reach %s" % [shots, b.name, all.size(), e != null, e.hull if e else -1, e.roll if e else 0.0, e.pitch if e else 0.0, b.global_position.y, e.get("dry", 0) if e else "-", Sea.hull_keys, Sea.hull_reach])
		shots += 1
	print("WET done ", shots)
	m.get_tree().quit()
