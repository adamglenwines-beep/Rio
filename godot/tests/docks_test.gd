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
	# 4. A3 (v1.185): stone and timber no longer need a dock; a beached boat lands a few a day like any good
	var few := int(Haul.cfg.beach_most)
	ok(not Haul.heavy("stone") and not Haul.heavy("wood") and not Haul.heavy("fish"), "no good is 'heavy' any more: stone and timber may be beached")
	ok(Haul.side(hold, "stone", {}, false) == few and Haul.side(hold, "wood", {}, false) == few, "stone and timber are loaded on a beach, %d a day" % few)
	ok(Haul.side(hold, "fish", {}, false) == few, "the same as fish")
	ok(Haul.through(hold, "wood", {}, true, {}, false) == few, "timber is landed where the far end has no dock (%d a day)" % few)
	ok(bool(Haul.by_sea(hold, 400.0, hold, true, false, 0, 0, "stone").can), "the comparison says stone can go by sea to a beach")
	ok(not Haul.words({"can": false}, Haul.by_sea(hold, 400.0, hold, true, false, 0, 0, "stone")).contains("not until"), "and its words no longer ask for a dock")
	# 5. the route rules: no dock at either end = a gozzo only
	R.reset()
	var names := {0: "Porto Vecchio", 1: "Porto Nuovo"}
	var why_t := R.cannot(0, 1, "stone", "tartana", {0: 0}, {"names": names})
	ok(why_t == "Porto Nuovo has no dock: only a gozzo can be beached there.", "a tartana to a town with no dock is refused, and says why: '%s'" % why_t)
	ok(R.cannot(0, 1, "fish", "leudo", {0: 0}, {"names": names}).contains("Porto Nuovo has no dock"), "a leudo too, whatever it carries")
	ok(R.cannot(1, 0, "wood", "tartana", {0: 0}, {"names": names}).contains("Porto Nuovo has no dock"), "and from a town with no dock")
	ok(R.cannot(0, 1, "stone", "gozzo", {0: 0}) == "" and R.cannot(0, 1, "wood", "gozzo", {0: 0}) == "", "a gozzo may carry stone and timber to a town with no dock")
	ok(R.cannot(1, 0, "stone", "gozzo", {0: 0}) == "" and R.cannot(1, 0, "fish", "gozzo", {}) == "", "and from one, even to another with none")
	ok(R.cannot(0, 1, "stone", "tartana", {0: 0, 1: 2}) == "" and R.cannot(0, 1, "stone", "leudo", {0: 0, 1: 0}) == "", "the bigger boats sail between two docks as before")
	var books := {0: {"id": 0, "purse": 50, "stock": {"stone": 100}}, 1: {"id": 1, "purse": 0, "stock": {}}}
	R.add(0, 1, "stone", "tartana", {0: 0, 1: 0})
	var t0: Array = R.day(books, {0: {}, 1: {}}, {}, {"carry": {0: Carrying.start(1, 0), 1: Carrying.start(0, 3)}, "docks": {0: 0, 1: 0}})
	var got0 := int(t0[0].units) if not t0.is_empty() else 0
	R.list[0].days = 99
	var t3: Array = R.day(books, {0: {}, 1: {}}, {}, {"carry": {0: Carrying.start(1, 0), 1: Carrying.start(0, 3)}, "docks": {0: 3, 1: 0}})
	var got3 := int(t3[0].units) if not t3.is_empty() else 0
	ok(got3 > got0, "the route carries %d a trip from a bare dock and %d once the sender has a level 3 dockhouse" % [got0, got3])
	# an old save: a bigger boat already sailing to a town whose dock is gone stops, with the reason and no error
	R.list[0].days = 99
	var had := int(books[1].stock.get("stone", 0))
	var tn: Array = R.day(books, {0: {}, 1: {}}, {}, {"carry": {0: Carrying.start(0, 3), 1: Carrying.start(0, 3)}, "docks": {0: 0}})
	ok(tn.is_empty() and bool(R.list[0].no_dock) and int(R.list[0].no_dock_town) == 1 and int(R.list[0].short) == 0, "a tartana route to a town with no dock stops, and names the town")
	ok(int(books[1].stock.get("stone", 0)) == had and R.no_dock_words(int(R.list[0].no_dock_town), names) == "Porto Nuovo has no dock: only a gozzo can be beached there", "nothing is carried, and the words are the same as the panel's")
	var tb: Array = R.day(books, {0: {}, 1: {}}, {}, {"carry": {0: Carrying.start(0, 3), 1: Carrying.start(0, 3)}, "docks": {0: 0, 1: 0}})
	ok(not tb.is_empty() and not bool(R.list[0].no_dock), "once the town has a dock again the same route sails (%d stone)" % (int(tb[0].units) if not tb.is_empty() else 0))
	# a fish route by tartana with goods waiting: it stops too, and takes nothing more from the quay
	R.reset()
	R.add(0, 1, "fish", "tartana", {0: 0, 1: 0})
	R.day(books, {0: {"fish": 5}, 1: {}}, {}, {"docks": {0: 0}})
	ok(bool(R.list[0].no_dock) and int(R.list[0].waiting) == 0, "a stopped route takes nothing from the quay")
	# the scripted case: an island town with no stone and no dock gets stone by gozzo and can then build
	R.reset()
	books = {0: {"id": 0, "purse": 50, "stock": {"stone": 100, "wood": 100}}, 1: {"id": 1, "purse": 0, "stock": {}}}
	ok(str(R.add(0, 1, "stone", "gozzo", {0: 0}).why) == "" and str(R.add(0, 1, "wood", "gozzo", {0: 0}).why) == "", "gozzo routes for stone and timber to the town with no dock are set up")
	var landed := 0
	for d in 10:
		for t in R.day(books, {0: {}, 1: {}}, {}, {"carry": {0: Carrying.start(0, 3), 1: Carrying.start(6, 0)}, "docks": {0: 0}}):
			landed += int(t.units)
	ok(int(books[1].stock.get("stone", 0)) > 0 and int(books[1].stock.get("wood", 0)) > 0, "in 10 days its porters land %d stone and %d timber from the beached gozzo" % [int(books[1].stock.get("stone", 0)), int(books[1].stock.get("wood", 0))])
	ok(int(books[1].stock.get("stone", 0)) <= 10 * few, "never more than %d a day of each" % few)
	# and from a town with no dock: its porters load the gozzo on the beach
	R.reset()
	books = {0: {"id": 0, "purse": 50, "stock": {}}, 1: {"id": 1, "purse": 0, "stock": {"stone": 50}}}
	R.add(1, 0, "stone", "gozzo", {0: 0})
	var sent: Array = R.day(books, {0: {}, 1: {}}, {}, {"carry": {0: Carrying.start(0, 3), 1: Carrying.start(6, 0)}, "docks": {0: 0}})
	ok(not sent.is_empty() and int(sent[0].units) > 0 and int(sent[0].units) <= few, "a town with no dock sends %d stone a day by gozzo from its beach" % (int(sent[0].units) if not sent.is_empty() else 0))
	# the rule switched off: as before v1.185
	R.cfg.beach.on = false
	R.reset()
	ok(R.cannot(0, 1, "fish", "tartana", {0: 0}) == "" and R.cannot(1, 0, "fish", "gozzo", {0: 0}) != "", "switched off: any boat may be beached at the far end, and the sending town needs a dock")
	R.cfg.beach.on = true
	# 6. the switch
	Haul.docks_on = false
	R.reset()
	ok(is_equal_approx(Haul.dock_speed(5), 1.0), "Docks matter off: a dockhouse is for looks")
	Haul.docks_on = true
	print("Docks tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
