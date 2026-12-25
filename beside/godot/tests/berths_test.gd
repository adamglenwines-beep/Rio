extends SceneTree
## Plan H2: berths and water depth (scripts/piers.gd, scripts/routes.gd).
##   godot --headless --path . -s tests/berths_test.gd
const R := preload("res://scripts/routes.gd")
var n := 0
var bad := 0

func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)

func _init() -> void:
	Piers.ready()
	R.ready()
	R.reset()
	var B: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/harbour.json")).berths
	# where boats lie: the fixed dock (12 m of walkway and the head) running out along +x from a shore at x = 0
	var dock := {"at": Vector2.ZERO, "dir": Vector2(1, 0), "walk": 12.0, "len": 16.8}
	ok(Piers.berth_spots(dock, B).size() == 5, "the fixed dock has 5 berths: two each side and one at the head")
	var long := {"at": Vector2.ZERO, "dir": Vector2(1, 0), "walk": 24.0, "len": 28.8}
	ok(Piers.berth_spots(long, B).size() == 11, "a pier twice as long holds more boats: 11")
	var slope := func(q: Vector2) -> float: return q.x * 0.2       # the sea bed falls 1 m in 5 m
	var d1 := Piers.berth_depths([dock], [dock], B, slope)
	ok(d1.size() == 5 and is_equal_approx(float(d1[0]), 0.48) and is_equal_approx(float(d1[-1]), 3.76), "each berth has the depth of the water under it, shallowest first (%s)" % str(d1))
	var branch := {"at": Vector2(7.2, 1.2), "dir": Vector2(0, 1), "walk": 4.8, "len": 9.6}
	var d2 := Piers.berth_depths([dock, branch], [dock, branch], B, slope)
	ok(d2.size() == 5 - 1 + 3, "a branch takes the berth it joins at and adds its own: %d" % d2.size())
	var beach := Piers.berth_depths([dock], [dock], B, func(q: Vector2) -> float: return q.x * 0.02)
	ok(beach.size() == 1, "on a very flat beach only the far end has water enough to float a boat (%s)" % str(beach))
	# what each boat needs
	var tk: float = load("res://scripts/boat_sizes.gd").scale("tartana")   # B1: the tartana is drawn smaller (boats.json sizes) and needs that much less water
	ok(R.depth_need("gozzo") == 0.0 and is_equal_approx(R.depth_need("tartana"), 2.0 * tk) and R.depth_need("leudo") == 3.5, "gozzo any water, tartana 2 m times its drawn size, leudo 3.5 m")
	ok(tk > 0.70 and tk < 0.74 and is_equal_approx(load("res://scripts/boat_sizes.gd").scale("leudo"), 1.0), "the tartana is drawn at about 0.72 of its model (halfway between gozzo and leudo), the leudo at full size (%.3f)" % tk)
	var docks := {0: 0, 1: 0}
	var names := {0: "Porto Vecchio", 1: "Cala"}
	Haul.on = false
	# no berth rule until the game has told the harbours
	ok(R.cannot(0, 1, "fish", "leudo", docks, {"names": names}) == "", "with no harbours told, no depth rule (older tests)")
	R.berths = {0: [1.0, 2.5], 1: [4.0, 4.0]}
	var why := R.cannot(0, 1, "fish", "leudo", docks, {"names": names})
	ok(why.contains("Porto Vecchio's pier does not reach deep enough water for a leudo") and why.contains("build it further out"), "a leudo is refused at a shallow pier, and told why: " + why)
	ok(R.cannot(0, 1, "fish", "tartana", docks, {"names": names}) == "" and R.cannot(0, 1, "fish", "gozzo", docks, {"names": names}) == "", "a tartana and a gozzo may use it")
	ok(R.berths_for(0, "gozzo") == 2 and R.berths_for(0, "tartana") == 1 and R.berths_for(0, "leudo") == 0, "berths deep enough for each boat")
	R.berths = {0: [1.0, 2.5, 3.6], 1: [4.0, 4.0]}
	ok(R.cannot(0, 1, "fish", "leudo", docks, {"names": names}) == "", "once the pier is extended to 3.6 m of water the leudo is accepted")
	# a town with no dock: beached, no berth asked
	R.berths = {0: [1.0]}
	Haul.on = true
	ok(R.cannot(0, 2, "fish", "gozzo", {0: 0}, {"names": names}) == "", "a gozzo to a town with no dock needs no berth there: " + R.cannot(0, 2, "fish", "gozzo", {0: 0}, {"names": names}))
	Haul.on = false
	# berths fill: two boats, one berth
	R.reset()
	R.berths = {0: [1.0], 1: [1.0, 1.0, 1.0]}
	R.add(0, 1, "fish", "gozzo", docks)
	R.add(0, 1, "lemons", "gozzo", docks)
	var books := {0: {"purse": 50, "stock": {}}, 1: {"purse": 0, "stock": {}}}
	var opts := {"docks": docks, "carry": {}}
	var t1: Array = R.day(books, {0: {"fish": 5, "lemons": 4}, 1: {}}, {}, opts)
	ok(t1.size() == 1 and str(t1[0].good) == "fish", "one berth, two boats: the first sails")
	ok(bool(R.list[1].get("no_berth", false)) and int(R.list[1].waiting) == 4, "the second waits for a berth; its 4 lemons stay on the quay, not lost")
	ok(R.no_berth_words(0, names).contains("no free berth at Porto Vecchio") and R.no_berth_words(0, names).contains("longer pier"), "and says so: " + R.no_berth_words(0, names))
	var t2: Array = R.day(books, {0: {"fish": 5, "lemons": 0}, 1: {}}, {}, opts)
	ok(t2.size() == 1 and str(t2[0].good) == "lemons" and int(t2[0].units) == 4, "next day the boat that waited goes first and carries its 4 lemons")
	ok(bool(R.list[0].get("no_berth", false)), "and the other waits its turn")
	R.berths = {0: [1.0, 1.0], 1: [1.0, 1.0, 1.0]}
	var t3: Array = R.day(books, {0: {"fish": 1, "lemons": 1}, 1: {}}, {}, opts)
	ok(t3.size() == 2 and not bool(R.list[0].get("no_berth", false)) and not bool(R.list[1].get("no_berth", false)), "with a second berth both sail")
	# an outpost's boat holds a berth
	R.berths = {0: [1.0, 1.0], 1: [1.0, 1.0, 1.0]}
	R.berths_taken = {0: 1}
	var t4: Array = R.day(books, {0: {"fish": 1, "lemons": 1}, 1: {}}, {}, opts)
	ok(t4.size() == 1, "an outpost's boat holds one berth all day: one route boat sails, one waits")
	R.berths_taken = {}
	# depth in a running game: a new leudo route at a harbour gone shallow stops; an old route does not
	R.reset()
	R.berths = {0: [4.0], 1: [4.0]}
	R.add(0, 1, "fish", "leudo", docks)
	var old := {"id": 99, "from": 0, "to": 1, "good": "lemons", "boat": "leudo", "days": 0, "waiting": 0, "last": 0, "every": 2}   # as saved before v1.199
	R.list.append(old)
	R.berths = {0: [1.0, 1.0], 1: [4.0, 4.0]}
	R.day(books, {0: {"fish": 3, "lemons": 3}, 1: {}}, {}, opts)
	var t5: Array = R.day(books, {0: {"fish": 3, "lemons": 3}, 1: {}}, {}, opts)
	ok(bool(R.list[0].get("no_depth", false)) and int(R.list[0].get("berth_town", -1)) == 0, "a leudo route set up now stops at a harbour too shallow for it")
	ok(t5.size() == 1 and str(t5[0].good) == "lemons" and not bool(old.get("no_depth", false)), "a route from an old save still sails: its dock counts as deep enough")
	R.berths = {}
	R.reset()
	print("%d checks, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)
