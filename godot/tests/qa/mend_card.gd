extends "res://tests/qa/dock_card.gd"
## MASON1: the card of a pier, quay or breakwall says in pictures and numbers what there is to mend and by how many families; the masons are families without a trade; a worn harbour unloads a quarter slower.
##   godot --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/mend_card.gd [--out=<dir>]

func title() -> String:
	return "Mend card"


func parts() -> Array:
	return ["CARD"]


func _said() -> String:
	var out := []
	for row in f.picker_box.get_children():
		if str(row.name).begins_with("MendLine") or row.tooltip_text == str(HarbourUpkeep.cfg.words.tip):
			for l in row.find_children("*", "Label", true, false):
				out.append(l.text)
	return " | ".join(out)


func _CARD() -> void:
	var s := {}
	for x in f.services:
		if str(x.kind) in ["pier", "quay", "breakwall"] and not x.has("site") and HarbourUpkeep.wanted(HarbourUpkeep.built_in(f.services, int(x.get("town", 0)))) > 0:
			s = x
	if s.is_empty():
		for x in f.services:                                  # (this save has only a small harbour: its pier is counted as a big one)
			if str(x.kind) in ["pier", "quay", "breakwall"] and not x.has("site"):
				s = x
				s["paid"] = {"stone": 250, "wood": 40, "coin": 0}
	if s.is_empty():
		check(false, "the town has a pier, a quay or a breakwall")
		return
	var tid := int(s.get("town", 0))
	var book := Towns.book(tid)
	print("  built: %s, free families %s" % [str(HarbourUpkeep.built_in(f.services, tid)), str(Lighthouse.free_homes(f, tid).n)])
	book.erase("mend")
	f.pick_service(s) if f.has_method("pick_service") else f._pick_service(s)
	await _secs(0.5)
	check(_said().contains(str(HarbourUpkeep.cfg.words.whole)), "whole: '%s'" % _said())
	var t0 := HarbourUpkeep.times(book)
	book["mend"] = {"stone": 12, "wood": 4, "days": 9}
	f.pick_service(s) if f.has_method("pick_service") else f._pick_service(s)
	await _secs(0.5)
	check(_said().contains("12 stone, 4 wood") and _said().contains(str(HarbourUpkeep.cfg.words.worn)), "worn: '%s'" % _said())
	check(is_equal_approx(HarbourUpkeep.times(book), 1.25 * t0), "a worn harbour unloads a quarter slower")
	if QA.arg("out") != "":
		m.get_viewport().disable_3d = true
		await QA.snap(m, QA.arg("out", ".").path_join("mend.png"))
	book.erase("mend")
