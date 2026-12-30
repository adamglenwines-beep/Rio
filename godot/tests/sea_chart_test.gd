extends SceneTree
## CHART1: the rules of the old sea chart far out: when it comes and goes, which drawing a town gets, which boats are on it, what the slip says.
##   godot --headless --path godot --script res://tests/sea_chart_test.gd

const Rules := preload("res://scripts/sea_chart_rules.gd")
var checks := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAILED: ", what)


class Hand:
	var land := "island"
	var tool := "select"
	var view := "houses"
	var spring_pick = null
	var deliver_view = null
	var fertility_view = null


func _initialize() -> void:
	Rules.ready()
	Island.ready()
	var C: Dictionary = Rules.cfg
	var up := float(C.comes)
	var down := float(C.goes)
	ok(down < up * 0.89, "it goes at least a full turn of the wheel lower than it comes: no flicker at the border")
	ok(up > 620.0 and up < 1100.0, "the whole home island is still seen as it is; at the key M (1150 m) the chart is there")
	ok(not Rules.wanted(up - 1.0, false, true) and Rules.wanted(up, false, true), "it comes at its height")
	ok(Rules.wanted(down, true, true) and not Rules.wanted(down - 1.0, true, true), "and goes at the lower one")
	ok(not Rules.wanted(1500.0, true, false) and not Rules.wanted(1500.0, false, false), "never while something needs the ground")
	# the wheel, back and forth over the border
	var now := false
	var turns := 0
	for d in [700, 800, 860, 800, 860, 760, 860, 900, 780, 745]:
		var w := Rules.wanted(d, now, true)
		turns += int(w != now)
		now = w
	ok(turns == 1 and now, "ten turns of the wheel round the border change it once")
	var h := Hand.new()
	Track.good = ""
	ok(Rules.needs_ground(h) == "", "nothing in hand: the chart may come")
	for t in ["draw", "place", "zone", "delete", "terrace", "edit", "suggest", "approve", "paint", "gaps", "logistics", "spring", "use"]:
		h.tool = t
		ok(Rules.needs_ground(h) != "", "the tool %s needs the ground" % t)
	h.tool = "select"
	h.view = "plots"
	ok(Rules.needs_ground(h) != "", "the plots are read from the ground")
	h.view = "houses"
	Track.good = "fish"
	ok(Rules.needs_ground(h) != "", "a good shown on the map")
	Track.good = ""
	h.land = "valley"
	ok(Rules.needs_ground(h) != "" and Rules.needs_ground(null) != "", "no island, no chart")
	# the towns' drawings
	ok(Rules.stage(0) == 0 and Rules.stage(1) == 0 and Rules.stage(10000) == 8, "from a hut to the biggest town")
	var was := 0
	var grows := true
	for n in 80:
		grows = grows and Rules.stage(n) >= was and Rules.stage(n) <= was + 1
		was = Rules.stage(n)
	ok(grows and was == 8, "it grows with the houses, a drawing at a time")
	# the boats
	var row := {"job": "route", "pic": "tartana", "title": "Cala Grande", "good": "fish", "n": "12", "sub": "There about 11:20", "boats": [{"id": "r1", "at": Vector2(200, 0), "where": "sea", "text": ""}, {"id": "r2", "at": Vector2(80, 0), "where": "home", "text": ""}]}
	var fish := {"job": "fish", "pic": "gozzo", "title": "Fishing", "good": "fish", "n": "", "sub": "", "boats": [{"id": "f1", "at": Vector2(205, 0), "where": "sea", "text": ""}, {"id": "f2", "at": Vector2(300, 0), "where": "sea", "text": ""}]}
	var build := {"job": "build", "pic": "leudo", "title": "", "good": "", "n": "", "sub": "", "boats": [{"id": "b", "at": Vector2.ZERO, "where": "yard", "text": ""}]}
	var all := Rules.boats({0: [row, fish, build], 1: []})
	ok(all.size() == 4, "every boat once, and none that is only on order")
	var drawn := Rules.apart(all, 21.0)
	ok(drawn.map(func(b): return b.id) == ["0 r1", "0 f2"], "two that lie on each other are one ship, the bigger one; those in harbour are not at sea")
	ok(Rules.apart(all, 21.0, {"0 f1": true}).map(func(b): return b.id).has("0 f1"), "the one that was drawn stays")
	ok(Rules.in_harbour(all, 0) == ["tartana"] and Rules.in_harbour(all, 1).is_empty(), "what lies in the harbour")
	var c := Rules.card(all[0], {0: "Porto Vecchio"})
	ok(c.title == "Tartana" and c.way == "Porto Vecchio → Cala Grande" and c.good == "fish" and c.n == "12" and c.when != "", "the slip says boat, way, load and hour")
	row.n = "0"
	c = Rules.card(all[0], {0: "Porto Vecchio"})
	ok(c.good == "" and c.n == "empty", "a boat on its way to fetch something sails empty")
	# turned towards the one who looks
	ok(Rules.seen_from(0.0, 1.0, 0.0).is_equal_approx(Vector2(1, 0)) and Rules.seen_from(0.0, 0.0, 1.0).is_equal_approx(Vector2(0, 1)), "north up: right is east, down is south")
	var b := Basis(Vector3.UP, 1.1)
	ok(Rules.seen_from(1.1, 1.0, 0.0).is_equal_approx(Vector2((b * Vector3.RIGHT).x, (b * Vector3.RIGHT).z)), "turned as the camera is")
	ok(Rules.to_right(Vector2(5, 1), 0.0, false) and not Rules.to_right(Vector2(-5, 1), 0.0, true), "a ship sails the way it goes")
	ok(Rules.to_right(Vector2(0.1, 5), 0.0, true) and not Rules.to_right(Vector2(0.1, 5), 0.0, false) and Rules.to_right(Vector2.ZERO, 0.0, true), "straight up or down or at rest: as before")
	# the lines of the winds end at the frame
	var r := Rect2(C.sheet.rect[0], C.sheet.rect[1], C.sheet.rect[2], C.sheet.rect[3])
	var lines := Rules.winds(Vector2(C.rose.at[0], C.rose.at[1]), r)
	ok(lines.size() == 32 and lines.all(func(l): return r.grow(0.01).has_point(l[0]) and r.grow(0.01).has_point(l[1])), "32 winds, all inside the frame")
	# every island of the sea lies on the sheet and has its picture, with the coast where the game has it
	for s in Island.isles:
		ok(r.encloses(Rect2(s.at - Vector2.ONE * s.half, Vector2.ONE * s.half * 2.0).grow(-20.0)), "%s lies on the sheet" % s.name)
		var tex: Texture2D = load("res://ui/seachart/isle_%s.png" % s.name)
		ok(tex != null, "%s is drawn" % s.name)
		if tex == null:
			continue
		var im := tex.get_image()
		if im.is_compressed():
			im.decompress()
		var wrong := 0
		var land := 0
		for z in range(4, int(s.n) - 4, 5):
			for x in range(4, int(s.n) - 4, 5):
				var d := float(s.sd[z * int(s.n) + x])
				if absf(d) < 1.5:
					continue
				var p := im.get_pixel(int(float(x) / (int(s.n) - 1) * (im.get_width() - 1)), int(float(z) / (int(s.n) - 1) * (im.get_height() - 1)))
				land += int(d > 0.0)
				wrong += int((p.b > 0.5) != (d > 0.0))
		ok(wrong == 0 and land > 50, "%s: the drawn coast is the game's coast (%d of its spots are wrong: run tools/seachart/draw_chart.py)" % [s.name, wrong])
	print("sea chart test: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
