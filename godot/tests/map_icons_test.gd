extends SceneTree
## v1.404: the round icons at the resource spots (data/map_layers.json, scripts/map_layers.gd, drawn by main.gd _map_fade()).
##   godot --headless --path godot -s tests/map_icons_test.gd

var checks := 0
var fails := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	MapLayers.ready()
	var C: Dictionary = MapLayers.cfg
	# when they come (Adam, 26 Dec 2026: they begin at about 200 m and are full where his picture was taken, at 430 m)
	ok(MapLayers.icons_at(60.0) == 0.0 and MapLayers.icons_at(200.0) == 0.0, "no icon up to 200 m")
	ok(MapLayers.icons_at(230.0) > 0.0 and MapLayers.icons_at(230.0) < 0.15, "just beginning at 230 m (%.2f)" % MapLayers.icons_at(230.0))
	ok(MapLayers.icons_at(430.0) == 1.0 and MapLayers.icons_at(1500.0) == 1.0, "full from 430 m to the furthest view")
	var last := 0.0
	var leap := 0.0
	for d in range(200, 431):
		var a := MapLayers.icons_at(float(d))
		leap = maxf(leap, a - last)
		ok(a >= last, "never less when further off (%d m)" % d)
		last = a
	ok(leap < 0.01, "no jump on the way (%.3f in one metre at most)" % leap)
	# the word signs go while the icons come
	ok(MapLayers.signs_at(235.0) == 1.0 and MapLayers.signs_at(270.0) == 0.0, "the signs go between 235 and 270 m")
	ok(float(C.signs_gone) > float(C.icons_from) and float(C.signs_gone) < float(C.icons_full), "they are gone before the icons are full")
	for d in range(200, 431, 5):
		var two := [MapLayers.icons_at(float(d)), MapLayers.signs_at(float(d))]
		ok(maxf(two[0], two[1]) > 0.18 and minf(two[0], two[1]) < 0.18, "one of the two is seen at %d m, and not both (%.2f, %.2f)" % [d, two[0], two[1]])
	# further off they get smaller with the island, but never too small to know
	ok(MapLayers.icon_size(200.0) == 1.0 and MapLayers.icon_size(430.0) == 1.0, "whole size up to 430 m")
	ok(absf(MapLayers.icon_size(860.0) - 0.5) < 0.001 and MapLayers.icon_size(1500.0) == float(C.icon_least), "half at twice as far, and no smaller than %.2f" % float(C.icon_least))
	# no tool, any tool: the clean view hides rings and signs, and is no reason for an icon to stay away
	MapLayers.clean = 1
	MapLayers.set_quiet(true)
	ok(not MapLayers.shown("resources") and not MapLayers.shown("springs"), "no tool chosen: no rings and signs")
	ok(MapLayers.ticked("resources") and MapLayers.ticked("springs"), "but the icons go by the ticks alone")
	MapLayers.set_quiet(false)
	ok(MapLayers.shown("resources") and MapLayers.ticked("resources"), "a tool chosen: all of it")
	MapLayers.set_layer("springs", false)
	ok(not MapLayers.ticked("springs") and MapLayers.ticked("resources"), "Springs unticked: its icons go, the others stay")
	MapLayers.set_layer("springs", true)
	# the tick is remembered
	var had := FileAccess.get_file_as_string(MapLayers.FILE) if FileAccess.file_exists(MapLayers.FILE) else ""
	for v: bool in [false, true]:
		MapLayers.set_clean(v)
		MapLayers.clean = -1
		ok(MapLayers.clean_on() == v, "the tick for rings and signs is kept for the next start (%s)" % v)
	if had == "":
		DirAccess.remove_absolute(MapLayers.FILE)
	else:
		FileAccess.open(MapLayers.FILE, FileAccess.WRITE).store_string(had)
	MapLayers.clean = -1
	# every kind of spot on every island has a picture of its own
	Island.reset()
	Island.only_home = false
	ok(Island.ready(), "the islands are read")
	var kinds := {"spring": true}
	for r in Island.resources():
		kinds[str(r.kind)] = true
	Terraces.ready()
	for k: String in Terraces.cfg.crops.order:   # K7, step 4: what the player plants on his terraces has its icon too
		if k != "":
			kinds[k] = true
	kinds["salt"] = true                         # O14: and the salt pans, beside the crops (the badge at the pointer)
	kinds["goats"] = true                        # GOAT1: and his goat pens
	ok(kinds.size() >= 11, "all the kinds are found (%d)" % kinds.size())
	var used := {}
	for k: String in kinds:
		var f := str((C.icon_files as Dictionary).get(k, ""))
		ok(f != "" and ResourceLoader.exists(f), "%s has a picture (%s)" % [k, f])
		ok(not used.has(f), "%s does not share it with %s" % [k, used.get(f, "")])
		used[f] = k
	for k: String in C.icon_files:
		ok(kinds.has(k), "%s is a kind of spot there is (a name that fits none leaves a blank disc)" % k)
	print("Map icon tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
