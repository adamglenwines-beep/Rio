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
	_beasts(r)
	print("sea chart test: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)


## CHART3: the monsters and pictures of the open sea.
func _beasts(sheet: Rect2) -> void:
	var B: Dictionary = Rules.cfg.beasts
	var isles := []
	var coast := []                                            # points of every coast of the sea
	for s in Island.isles:
		var reach := 0.0
		for z in range(0, int(s.n), 6):
			for x in range(0, int(s.n), 6):
				var d := float(s.sd[z * int(s.n) + x])
				if d > 0.0 and d < 12.0:
					var p := Vector2(x, z) * float(s.cell) - Vector2.ONE * float(s.half)
					reach = maxf(reach, p.length())
					coast.append(p + s.at)
		isles.append({"name": str(s.name), "at": s.at, "reach": reach, "known": str(s.name) == str(Island.isles[0].name)})
	# the free spots are free
	var wrong := 0
	for q in Rules.spots:
		var p := Vector2(q[0], q[1])
		wrong += int(coast.any(func(c): return c.distance_to(p) < float(q[2]) - 9.0) or not sheet.grow(1.0 - float(q[2])).has_point(p))
	ok(Rules.spots.size() > 200 and wrong == 0, "%d of %d free spots are not free: run tools/seachart/draw_chart.py spots" % [wrong, Rules.spots.size()])
	# each drawing fills the part of its room that the numbers say
	var im: Image = (load("res://ui/seachart/beasts.png") as Texture2D).get_image()
	if im.is_compressed():
		im.decompress()
	var w := im.get_width() / 4
	var h := im.get_height() / 2
	ok(B.boxes.size() == int(B.monsters) + int(B.friends) and B.boxes.size() <= 8, "a box for every drawing")
	for i in B.boxes.size():
		var u := im.get_region(Rect2i(w * (i % 4), h * (i / 4), w, h)).get_used_rect()
		var b: Array = B.boxes[i]
		ok(absf(u.position.x - b[1] * w) < 3 and absf(u.position.y - b[2] * h) < 3 and absf(u.end.x - b[3] * w) < 3 and absf(u.end.y - b[4] * h) < 3, "%s fills %s of its room" % [b[0], u])
	var m := Rules.beast_box(0, true, 1.0)
	var o := Rules.beast_box(0, false, 1.0)
	ok(is_equal_approx(m.position.x, -o.end.x) and is_equal_approx(m.size.x, o.size.x), "looked at in a mirror")
	# many games, with towns and routes anywhere
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var kinds := {}
	var few := 0
	var bad := 0
	var games := 60
	for g in games:
		var towns := []
		for k in rng.randi_range(0, 6):
			towns.append({"at": coast[rng.randi() % coast.size()], "reach": rng.randf_range(120.0, 260.0)})
		var ways := []
		for k in towns.size() - 1:
			ways.append(PackedVector2Array([towns[k].at, (towns[k].at + towns[k + 1].at) * 0.5 + Vector2(rng.randf_range(-60, 60), rng.randf_range(-60, 60)), towns[k + 1].at]))
		var list := Rules.beasts(g + 1, isles, ways, towns)
		few += int(list.filter(func(b): return str(b.id).begins_with("monster")).size() < isles.size() - 1)
		for b in list:
			kinds[b.cell] = true
			bad += int(coast.any(func(c): return c.distance_to(b.at) < b.room - 6.0))
			bad += int(ways.any(func(q): return Rules.near_way(b.at, q) < b.room))
			bad += int(list.any(func(q): return q.id != b.id and q.at.distance_to(b.at) < q.room + b.room))
	ok(bad == 0, "nothing lies on a coast, a route or another (%d)" % bad)
	ok(few <= games / 20, "beside every island nobody has been to there is a monster (%d of %d games lack one)" % [few, games])
	ok(kinds.size() == B.boxes.size(), "all drawings are used: %s" % [kinds.keys()])
	# the same game, the same ones; charting one island changes nothing for the others
	var a := Rules.beasts(77, isles, [], [])
	ok(str(a) == str(Rules.beasts(77, isles, [], [])) and str(a) != str(Rules.beasts(78, isles, [], [])), "a game always has the same, another game others")
	var less := isles.duplicate(true)
	less[1].known = true
	var c := Rules.beasts(77, less, [], [])
	ok(c.size() == a.size() - 1 and not c.any(func(b): return b.id == "monster " + str(less[1].name)), "charted: its monster is gone")
	ok(c.filter(func(b): return str(b.id).begins_with("friend")).map(func(b): return b.at) == a.filter(func(b): return str(b.id).begins_with("friend")).map(func(b): return b.at), "and the friends stay where they are")
	ok(c.all(func(b): return a.any(func(q): return q.id == b.id and q.cell == b.cell)), "and the others are who they were")
	for s in less:
		s.known = true
	ok(Rules.beasts(77, less, [], []).size() == int(B.friends), "everything charted: only the friends")
	# FOG1: with the cover over the unknown sea they lie anywhere in it and tell nothing: the same ones wherever the unknown islands are
	for s in less:
<<<<<<< HEAD
		s.known = str(s.name) == str(Island.isles[0].name)
=======
		s.known = str(s.name) == "capraia"
>>>>>>> origin/godot-v1
	var dark := func(p: Vector2, _r: float) -> bool: return p.length() > 320.0
	var moved := less.duplicate(true)
	for s in moved:
		if not s.known:
			s.at = -s.at
	var near := 0
	var lots := 0
	for g in games:
		var u := Rules.beasts(g + 1, less, [], [], dark, 4)
		ok(str(u) == str(Rules.beasts(g + 1, moved, [], [], dark, 4)), "game %d: they do not know where the islands are" % g)
		var mo := u.filter(func(b): return str(b.id).begins_with("monster"))
		lots += int(mo.size() >= 3)
		for b in mo:
			near += int(less.any(func(s): return not s.known and b.at.distance_to(s.at) < s.reach + b.room))
	ok(lots > games * 0.9, "most games have three or four of them (%d of %d)" % [lots, games])
	ok(near > 0, "some lie where an island is, or it would tell where none is (%d)" % near)
	var gone := Rules.beasts(3, less, [], [], func(p: Vector2, _r: float) -> bool: return false, 4)
	ok(gone.all(func(b): return str(b.id).begins_with("friend")), "all seen: the monsters are gone")
	# lines and boxes
	var box := Rect2(0, 0, 10, 10)
	ok(Rules.crosses(Vector2(-5, 5), Vector2(15, 6), box) and Rules.crosses(Vector2(2, 2), Vector2(3, 3), box) and not Rules.crosses(Vector2(-5, 5), Vector2(-1, 5), box) and not Rules.crosses(Vector2(-5, 12), Vector2(12, 11), box) and not Rules.crosses(Vector2(8, -5), Vector2(15, 4), box), "a line over a box")
	# its number is in the save's part of the game
	Chart.beasts = 9
	Chart.reset("capraia")
	ok(Chart.beasts == 0, "a new game gets a new number")
