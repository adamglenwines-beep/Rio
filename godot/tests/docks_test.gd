extends SceneTree
## X1: dockhouse levels speed loading; heavy goods (stone, timber) need a dock at both ends.
##   godot --headless --path godot --script res://tests/docks_test.gd

const R := preload("res://scripts/routes.gd")
var checks := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAILED: ", what)


func _initialize() -> void:
	R.ready()
	Haul.ready()
	Carrying.ready()
	Haul.on = true
	Haul.docks_on = true
	Carrying.on = true
	var hold := int(R.cfg.boats.tartana.hold)
	# 1. the dockhouse level: faster at each level, 1 with none
	ok(is_equal_approx(Haul.dock_speed(0), 1.0), "a bare dock loads at speed 1")
	var last := 1.0
	var rising := true
	for lv in range(1, 6):
		rising = rising and Haul.dock_speed(lv) > last
		last = Haul.dock_speed(lv)
	ok(rising, "every dockhouse level loads faster than the one before (top %.2f)" % last)
	# 2. the same carriers move more at a dock with a dockhouse
	var bare := Haul.side(hold, "stone", Carrying.start(1, 0), true, 0)
	var lv3 := Haul.side(hold, "stone", Carrying.start(1, 0), true, 3)
	ok(lv3 > bare, "one porter family loads %d stone at a bare dock and %d with a level 3 dockhouse" % [bare, lv3])
	# 3. loading time in the comparison
	var s0 := Haul.by_sea(hold, 400.0, hold, true, true, 0, 0, "stone")
	var s5 := Haul.by_sea(hold, 400.0, hold, true, true, 5, 5, "stone")
	ok(float(s5.hours) < float(s0.hours), "a boat between two level 5 dockhouses takes %.2f hours, not %.2f" % [float(s5.hours), float(s0.hours)])
	# 4. heavy goods: no beach
	ok(Haul.heavy("stone") and Haul.heavy("wood") and not Haul.heavy("fish"), "stone and wood are heavy goods; fish is not")
	ok(Haul.side(hold, "stone", {}, false) == 0, "stone is not loaded on a beach")
	ok(Haul.side(hold, "fish", {}, false) > 0, "fish still is (a few units)")
	ok(Haul.through(hold, "wood", {}, true, {}, false) == 0, "wood is not even loaded when the far end has no dock")
	ok(not bool(Haul.by_sea(hold, 400.0, hold, true, false, 0, 0, "stone").can), "the comparison says stone cannot go by sea to a beach")
	ok(Haul.words({"can": false}, Haul.by_sea(hold, 400.0, hold, true, false, 0, 0, "stone")).contains("dock"), "and its words say a dock is wanted")
	# 5. the route rules
	R.reset()
	ok(R.cannot(0, 1, "stone", "tartana", {0: 0}, {"beach": true}).contains("dock"), "a stone route to a town with no dock cannot be set up")
	ok(R.cannot(0, 1, "fish", "tartana", {0: 0}, {"beach": true}) == "", "a fish route to the same town can")
	ok(R.cannot(0, 1, "stone", "tartana", {0: 0, 1: 2}) == "", "a stone route between two docks can")
	var books := {0: {"id": 0, "purse": 50, "stock": {"stone": 100}}, 1: {"id": 1, "purse": 0, "stock": {}}}
	R.add(0, 1, "stone", "tartana", {0: 0, 1: 0})
	var t0: Array = R.day(books, {0: {}, 1: {}}, {}, {"carry": {0: Carrying.start(1, 0), 1: Carrying.start(0, 3)}, "docks": {0: 0, 1: 0}})
	var got0 := int(t0[0].units) if not t0.is_empty() else 0
	R.list[0].days = 99
	var t3: Array = R.day(books, {0: {}, 1: {}}, {}, {"carry": {0: Carrying.start(1, 0), 1: Carrying.start(0, 3)}, "docks": {0: 3, 1: 0}})
	var got3 := int(t3[0].units) if not t3.is_empty() else 0
	ok(got3 > got0, "the route carries %d a trip from a bare dock and %d once the sender has a level 3 dockhouse" % [got0, got3])
	R.list[0].days = 99
	var tn: Array = R.day(books, {0: {}, 1: {}}, {}, {"carry": {0: Carrying.start(0, 3), 1: Carrying.start(0, 3)}, "docks": {0: 0}})
	ok(tn.is_empty() and bool(R.list[0].no_dock) and int(R.list[0].short) == 0, "if the far dock goes, the stone stays put and the route says why (no dock), not 'waiting for a carrier'")
	# 6. the switch
	Haul.docks_on = false
	R.reset()
	ok(is_equal_approx(Haul.dock_speed(5), 1.0) and not Haul.heavy("stone"), "Docks matter off: a dockhouse is for looks and stone is like any good")
	ok(Haul.side(hold, "stone", {}, false) == int(Haul.cfg.beach_most), "and stone lands on a beach again (%d a day)" % int(Haul.cfg.beach_most))
	ok(R.cannot(0, 1, "stone", "tartana", {0: 0}, {"beach": true}) == "", "and the stone route to the dockless town can be set up")
	Haul.docks_on = true
	print("Docks tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
