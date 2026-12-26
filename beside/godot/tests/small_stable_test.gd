extends SceneTree
## Plan M1: the small mule stable (data + scripts/carrying.gd, coin.gd).
##   godot --headless --path . -s tests/small_stable_test.gd
const C := preload("res://scripts/carrying.gd")
const Coin := preload("res://scripts/coin.gd")
const H := preload("res://scripts/households.gd")
var n := 0
var bad := 0

func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)

func _init() -> void:
	C.ready()
	Coin.ready()
	H.ready()
	var S: Dictionary = H.cfg.services
	ok(S.has("small_mule_stable") and S.has("mule_stable"), "both stables are in the list of buildings")
	ok(C.is_stable("mule_stable") and C.is_stable("small_mule_stable") and not C.is_stable("cart_shed") and not C.is_stable("about"), "both count as a mule stable; a cart shed does not")
	ok(C.stable_mules("mule_stable") == 3 and C.stable_mules("mule_stable") == C.mules(1), "the big stable keeps its 3 mules")
	ok(C.stable_mules("small_mule_stable") == 1, "the small stable has 1 mule")
	ok(C.mules_of(["small_mule_stable"]) == 1 and C.mules_of(["small_mule_stable", "mule_stable"]) == 4 and C.mules_of(["mule_stable", "mule_stable"]) == 6 and C.mules_of([]) == 0, "a town with one small stable has 1 mule, with one of each 4, with two big ones 6")
	ok(Coin.cost("small_mule_stable") == int(round(Coin.cost("mule_stable") / 3.0)), "it costs a third of the big one, rounded (%d of %d coin)" % [Coin.cost("small_mule_stable"), Coin.cost("mule_stable")])
	var ub := float(Coin.cfg.upkeep.mule_stable)
	var us := float(Coin.cfg.upkeep.small_mule_stable)
	ok(absf(us - ub / 3.0) < 0.01, "its upkeep is a third of the big one's (%.2f of %.0f coin a rent day)" % [us, ub])
	ok(Coin.upkeep(["mule_stable"]) == 1 and Coin.upkeep(["small_mule_stable"]) == 0 and Coin.upkeep(["small_mule_stable", "small_mule_stable"]) == 1 and Coin.upkeep(["small_mule_stable", "small_mule_stable", "small_mule_stable"]) == 1 and Coin.upkeep(["mule_stable", "small_mule_stable", "small_mule_stable"]) == 2, "upkeep is summed over the town and rounded: 1 small 0, 2 small 1, 3 small 1, a big and 2 small 2")
	ok(Coin.upkeep_text("small_mule_stable") == "0.33" and Coin.upkeep_text("mule_stable") == "1", "the card writes the upkeep as it is (0.33 and 1)")
	var b: Array = S.mule_stable.half
	var s: Array = S.small_mule_stable.half
	var share := (float(s[0]) * float(s[1])) / (float(b[0]) * float(b[1]))
	ok(share > 0.4 and share < 0.6, "its ground is about half the big one's (%.0f%%: %.1f x %.1f m against %.1f x %.1f m)" % [share * 100.0, float(s[0]) * 2, float(s[1]) * 2, float(b[0]) * 2, float(b[1]) * 2])
	ok(float(S.small_mule_stable.too_steep) > float(S.slope_rule.too_steep) and not bool(S.small_mule_stable.get("own_base", false)), "it may stand on steeper ground than other buildings (%.2f against %.2f m up per metre)" % [float(S.small_mule_stable.too_steep), float(S.slope_rule.too_steep)])
	ok((S.small_mule_stable.door as Array) == [0.0, 1.0] or (S.small_mule_stable.door as Array) == [0, 1], "its door is on its front, so it turns to face a lane")
	var K: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/kit_buildings5.json"))
	var e: Dictionary = K.groups.buildings5.small_mule_stable
	ok(FileAccess.file_exists("res://" + str(e.file)) and (K.new_textures as Array).is_empty(), "the model file is there and brings no new texture file")
	var KB: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/kit_buildings3.json"))
	var eb: Dictionary = KB.groups.buildings3.mule_stable
	var ms := float(e.size_m.w) * float(e.size_m.d) / (float(eb.size_m.w) * float(eb.size_m.d))
	ok(ms > 0.4 and ms < 0.6, "the model all in is about half the big one (%.0f%%: %.1f x %.1f m against %.1f x %.1f m)" % [ms * 100.0, float(e.size_m.w), float(e.size_m.d), float(eb.size_m.w), float(eb.size_m.d)])
	var U: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/ui.json"))
	var in_menu := false
	for g in U.build.groups if U.has("build") else []:
		in_menu = in_menu or "small_mule_stable" in (g.kinds as Array)
	ok(in_menu or FileAccess.get_file_as_string("res://data/ui.json").contains("\"small_mule_stable\",\n"), "it is in the Build menu's list")
	print("%d checks, %d failed" % [n, bad])
	quit(1 if bad else 0)
