extends "res://tests/qa/big_boats.gd"
## ROUGH1: a rough day beside a common one, on the picture: open water, a dock with its red flag, behind a breakwall. No save needed. --measure: only the numbers (no window needed).
##   godot --path godot --rendering-method forward_plus ... -- --play --plotdraw --askplots --qa=res://tests/qa/rough_look.gd --out=/tmp/x
const WALL := [Vector2(102.6, -40), Vector2(122, -42), Vector2(127, -14)]


func _pictures(out: String) -> void:
	var line := Breakwall.line(WALL, [true, true, true])
	f.services.append({"kind": "breakwall", "at": line[0], "y": 0.0, "pts": line, "side": f.wall_side(PackedVector2Array(line)), "town": 0, "level": 1})
	f._save_services()
	f._pier_sig = "-"
	f.refresh()
	f.finish_steps()
	var dock: Dictionary = {}
	for s in f.services:
		if str(s.kind) == "dock":
			dock = s
	var way: Vector2 = (dock.dir as Vector2).normalized()
	_put("a", "gozzo", _sea + Vector2(-9, 6), 75.0, "Afloat")
	_put("b", "tartana", _sea + Vector2(4, -3), 75.0, "Afloat")
	var deck := float(f.harbour_cfg().deck_above_water)
	for day in ["common", "rough"]:
		if day == "rough":
			RoughSea.asked[RoughSea.day()] = true
		for i in 90:
			await m.get_tree().process_frame
		m.field.get_node("PlotUI").visible = false
		print("ROUGHLOOK %s: storm %.2f, %d flags, deck %.2f m" % [day, Sea.storm, f.find_child("RedFlags", true, false).spots().size() if day == "rough" else 0, deck])
		for d in [0.0, 10.0, 20.0, 30.0, 45.0, 60.0]:
			var p: Vector2 = dock.at + way * d
			var top := -9.0
			for k in 240:
				top = maxf(top, m.valley_sea.height_at(p, k * 0.5, false))
			print("ROUGHLOOK %s, %d m out from the dock's foot: sea floor %.1f m, water up to %.2f m in two minutes (never above %.2f)" % [day, d, PlotField.height(p.x, p.y), top, m.valley_sea.highest_at(p)])
		for w in [["behind the wall", Vector2(113, -29)], ["before the wall", Vector2(134, -48)], ["open sea", _sea]]:
			print("ROUGHLOOK %s, %s: never above %.2f m, %s" % [day, w[0], m.valley_sea.highest_at(w[1]), str(f.calm_at(w[1]))])
		if QA.has("measure"):
			continue
		for v in [["open", _sea, 40.0, -14.0, 60.0], ["dock", dock.at + way * 8.0, rad_to_deg(atan2(way.x, way.y)) + 50.0, -14.0, 34.0], ["wall", Vector2(116, -30), 120.0, -28.0, 75.0]]:
			QA.look(m, Vector3(v[1].x, 0, v[1].y), v[2], v[3], v[4])
			await QA.snap(m, "%s/%s-%s.jpg" % [out, v[0], day], 4)
