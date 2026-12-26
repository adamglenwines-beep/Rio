extends SceneTree
## Tests for towns (scripts/towns.gd, W1). Run from the repo root:
##   godot --headless --path godot -s tests/towns_test.gd

const T := preload("res://scripts/towns.gd")
const H := preload("res://scripts/households.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	T.ready()
	H.ready()
	T.on = true
	T.look = 0
	var springs := [Vector2(66, -66), Vector2(57, 60)]
	var none := []
	# wells only on springs
	ok(not H.place_check("fountain", Vector2(0, 0), springs, none, false).ok, "a well away from any spring is refused")
	var chk := H.place_check("fountain", Vector2(64, -64), springs, none, false)
	ok(chk.ok and (chk.at as Vector2).distance_to(springs[0]) < 0.01, "a well near a spring goes onto the spring")
	# no well, no stall
	ok(T.stall_check("fish_stall", Vector2(60, -68), none, 1.6) != "", "a stall with no well is refused")
	var sv := [{"kind": "fountain", "at": springs[0]}]
	ok(T.wells(sv) == [0], "the placed well founds one town")
	ok(T.stall_check("fish_stall", Vector2(60.5, -68.5), sv, 1.6) == "", "a stall in the piazza is allowed")
	ok(T.stall_check("fish_stall", Vector2(40, -40), sv, 1.6) != "", "a stall outside the piazza is refused")
	ok(T.stall_check("fish_stall", Vector2(67, -66), sv, 1.6) != "", "a stall on top of the well is refused")
	ok(T.stall_check("fish_stall", Vector2(66, -66 + float(T.cfg.piazza_radius) - 0.2), sv, 1.6) != "", "a stall hanging over the piazza's edge is refused")
	ok(T.stall_check("shrine", Vector2(40, -40), sv, 1.6) == "", "a shrine may stand outside the piazza")
	ok(T.stall_check("wood_store", Vector2(40, -40), sv, 1.6) == "", "a wood store may stand outside the piazza")
	# two towns stay apart
	sv.append({"kind": "fish_stall", "at": Vector2(60.5, -68.5)})
	sv.append({"kind": "fountain", "at": springs[1]})
	ok(T.wells(sv) == [0, 2], "a second well founds a second town")
	ok(T.town_at(Vector2(60.5, -68.5), sv) == 0, "the stall belongs to the first town")
	ok(T.town_at(Vector2(57, 66), sv) == 2, "a spot by the second well is in the second town's piazza")
	ok(T.town_at(Vector2(60, 0), sv) == -1, "ground between the towns is in no piazza")
	ok(T.town_of(Vector2(70, -30), sv) == 0 and T.town_of(Vector2(60, 30), sv) == 2, "a house belongs to the town of its nearest well")
	ok(T.remove_check(0, sv) != "", "a well with a stall in its piazza cannot be taken away")
	ok(T.remove_check(2, sv) == "", "a well with an empty piazza can be taken away")
	ok(T.remove_check(1, sv) == "", "a stall can be taken away")
	# families and looks
	var fams := []
	for i in 12:
		fams.append({"house": "%.1f,%.1f" % [70.0 + i, -40.0]})
	for i in 3:
		fams.append({"house": "%.1f,%.1f" % [55.0 + i, 50.0]})
	var f := T.families(sv, fams)
	ok(int(f[0]) == 12 and int(f[2]) == 3, "families are counted for their own town only")
	var L: Array = T.cfg.look_families
	ok(L.size() == 5 and (T.cfg.levels as Array).size() == 5, "five looks, five thresholds")
	ok(T.look_for(0) == 1 and T.look_for(int(L[1]) - 1) == 1 and T.look_for(int(L[1])) == 2, "look 2 starts at its threshold")
	ok(T.look_for(int(L[4])) == 5 and T.look_for(1000) == 5, "look 5 at the top threshold and beyond")
	var lk := T.looks(sv, fams)
	ok(int(lk[0]) == T.look_for(12) and int(lk[2]) == 1, "each town's well takes its own look")
	T.look = 4
	ok(T.look_for(0) == 4, "the test switch shows a chosen look")
	T.look = 0
	for lv in T.cfg.levels:
		for k in ["model", "c", "n", "h"]:
			ok(FileAccess.file_exists(str(lv[k])) or ResourceLoader.exists(str(lv[k])), "file for %s: %s" % [lv.name, lv[k]])
	ok(T.piazza(Vector2.ZERO).size() == 12, "the piazza outline has twelve corners")
	var inside := true
	for k in 24:
		var p := Vector2(cos(TAU * k / 24.0), sin(TAU * k / 24.0)) * float(T.cfg.piazza_radius) * 0.999
		inside = inside and Geometry2D.is_point_in_polygon(p, PackedVector2Array(T.piazza(Vector2.ZERO)))
	ok(inside, "the outline holds the whole round piazza")
	T.on = false
	ok(T.stall_check("fish_stall", Vector2(40, -40), sv, 1.6) == "", "with towns off a stall may stand anywhere")
	T.on = true
	# G3: the osteria fronts a piazza
	var one_well := [{"kind": "fountain", "at": Vector2(66, -66), "y": 0.0}]
	var mid := (float(T.cfg.fronting.from) + float(T.cfg.fronting.to)) * 0.5
	ok(T.fronts("osteria") and not T.fronts("fish_stall") and not T.is_stall("osteria"), "the osteria fronts the piazza; it is not a stall in it")
	ok(T.front_check("osteria", Vector2(66, -66 + mid), none) != "", "no well, no osteria")
	ok(T.front_check("osteria", Vector2(66, -66 + mid), one_well) == "" and T.front_town(Vector2(66, -66 + mid), one_well) == 0, "just outside the paved ring it may stand, and it belongs to that well")
	ok(T.front_check("osteria", Vector2(66, -66 + float(T.cfg.piazza_radius) * 0.5), one_well) != "", "not in the middle of the piazza")
	ok(T.front_check("osteria", Vector2(66, -66 + float(T.cfg.fronting.to) + 4.0), one_well) != "", "and not far from it")
	ok(float(T.cfg.fronting.from) >= float(T.cfg.piazza_radius) + float(H.cfg.services.osteria.half[1]), "its footprint stays off the paving")
	one_well.append({"kind": "osteria", "at": Vector2(66, -66 + mid), "y": 0.0})
	ok(T.remove_check(0, one_well) != "", "a well with an osteria on its piazza cannot be taken away first")
	# B3: the piazza area a town level is judged by is the total of the main piazza and the piazzettas
	var pt: Dictionary = T.piazza_total(284, [80.0, 120.4])
	ok(int(pt.total) == 484 and int(pt.n) == 2 and int(pt.extra) == 200, "main 284 + piazzettas 80 and 120 = 484 m² in all")
	ok(int(T.piazza_total(284, []).total) == 284, "no piazzetta: the main piazza alone")
	ok(not T.piazza_counts(284, 1.0, 344) and T.piazza_counts(int(T.piazza_total(284, [80.0]).total), 1.0, 344), "a piazzetta of 80 m² lifts a 284 m² town over a threshold of 344")
	ok(T.piazza_words({"piazza_area": 364, "piazza_main": 284, "piazzettas": 1, "piazzetta_area": 80}).contains("364 m² in all") and T.piazza_words({"piazza_area": 284}) == "Piazza: 284 m²", "the town card names the total and its parts")
	var cm := {"families": 999, "l2": 999, "l3": 999, "l4": 999, "l5": 999, "piazza_area": 364, "piazza_main": 284, "piazzettas": 1, "piazzetta_area": 80, "piazza_front": 0.0, "portoro": 99}
	var said := false
	for line in T.level_missing(3, cm, {}):
		said = said or str(line).contains("of piazza in all")
	ok(said or int(T.cfg.town_levels.levels[2].get("piazza", 0)) == 0, "what is missing speaks of the total when the town has a piazzetta")
	T.cfg.piazza["total"] = false
	ok(int(T.piazza_total(284, [80.0]).total) == 284, "switched off: the main piazza alone, as before")
	T.cfg.piazza["total"] = true
	# B4: a second well is asked about only on a spring near a founded town's well
	var wk := str(T.cfg.well)
	var two := [{"kind": wk, "at": Vector2(0, 0), "town": 0}, {"kind": wk, "at": Vector2(300, 0), "town": 1}]
	var near := float(T.cfg.second_well.near)
	ok(int(T.second_for(Vector2(40, 0), two).get("town", -1)) == 0, "a spring 40 m from a town's well: a second well would be that town's")
	ok(T.second_for(Vector2(near + 5.0, 0), two).is_empty(), "one just past the near distance (%d m): no question" % int(near))
	ok(near > 54.0 and near < 126.0, "the near distance asks on Giannutri and Palmaria (31 to 54 m) and not on Capraia (126 m)")
	ok(int(T.second_for(Vector2(280, 0), two).get("town", -1)) == 1, "the nearest town's well is the one it is for")
	ok(T.second_for(Vector2(40, 0), two, func(_a, _b): return false).is_empty(), "not across the sea")
	ok(T.second_for(Vector2(40, 0), [{"kind": wk, "at": Vector2(0, 0), "town": 0, "site": {}}]).is_empty(), "a town still being founded gets no second well")
	ok(T.is_second(str(T.cfg.second_well.kind)) and not T.is_well(str(T.cfg.second_well.kind)) and T.has_piazza(str(T.cfg.second_well.kind)), "a second well has a piazza but is not a town's well")
	two.append({"kind": str(T.cfg.second_well.kind), "at": Vector2(40, 0), "town": 0})
	ok(T.wells(two).size() == 2, "and it founds no town: still 2 town wells")
	T.cfg.second_well.on = false
	ok(T.second_for(Vector2(40, 0), two).is_empty(), "switched off: never asked")
	T.cfg.second_well.on = true
	print("Town tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
