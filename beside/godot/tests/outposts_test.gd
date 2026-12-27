extends SceneTree
## Rule tests for outposts (J5): godot --headless --path godot -s tests/outposts_test.gd

var checks := 0
var failed := 0


func ok(what: String, cond: bool) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("  FAILED: ", what)


func _init() -> void:
	Outposts.ready()
	var C: Dictionary = Outposts.cfg
	ok("stone gives a camp", Outposts.camp_for("stone") == "stone")
	ok("fish gives none", Outposts.camp_for("fish") == "")
	var o := Outposts.blank(0, "stone")
	ok("starts with the data's boat", o.boat == str(C.start.boat))
	ok("starts with the data's workers", int(o.workers) == int(C.start.workers))
	var book := {"purse": 10, "stock": {"stone": 1}}
	var B: Dictionary = C.boats[o.boat]
	var K: Dictionary = C.kinds.stone
	# a working day
	var r := Outposts.day(o, book, 200.0, 5)
	ok("works", str(r.why) == "")
	ok("all sent go", int(r.workers) == int(o.workers))
	ok("produce = workers x per_worker", int(r.made) == int(o.workers) * int(K.per_worker))
	ok("stone goes into the home stock", int(book.stock.stone) == 1 + int(r.made))
	ok("the boat is paid", int(book.purse) == 10 - int(B.upkeep))
	# fewer free families than sent
	var r2 := Outposts.day(o, book, 200.0, 1)
	ok("only the free go", int(r2.workers) == 1)
	# nobody free
	var p0 := int(book.purse)
	var s0 := int(book.stock.stone)
	var r3 := Outposts.day(o, book, 200.0, 0)
	ok("nobody free: nothing", str(r3.why) != "" and int(r3.made) == 0)
	ok("nothing paid then", int(book.purse) == p0 and int(book.stock.stone) == s0)
	# too far
	ok("too far is refused", Outposts.cannot(o, float(B.reach) + 1.0, 5, 10) != "")
	ok("at the reach is fine", Outposts.cannot(o, float(B.reach), 5, 10) == "")
	ok("no dock is refused", Outposts.cannot(o, -1.0, 5, 10) != "")
	# cannot pay
	ok("no coin: refused", Outposts.cannot(o, 200.0, 5, int(B.upkeep) - 1) != "")
	# workers and boats
	Outposts.change_workers(o, 99)
	ok("workers stop at the boat's crew", int(o.workers) == int(B.crew))
	Outposts.change_workers(o, -99)
	ok("workers stop at none", int(o.workers) == 0)
	ok("no workers: refused", Outposts.cannot(o, 200.0, 5, 10) != "")
	o.boat = "leudo"
	o.workers = int(C.boats.leudo.crew)
	Outposts.next_boat(o)
	ok("the next boat comes round", o.boat != "leudo")
	ok("workers fit the smaller boat", int(o.workers) <= int(C.boats[o.boat].crew))
	# the hold limits the haul
	var big := {"home": 0, "kind": "stone", "boat": "gozzo", "workers": 2, "last": {}}
	var bk := {"purse": 50, "stock": {}}
	var rb := Outposts.day(big, bk, 100.0, 9)
	ok("haul within the hold", int(rb.made) <= int(C.boats.gozzo.hold))
	# wood camp
	var w := Outposts.blank(1, "woods")
	var bw := {"purse": 50, "stock": {}}
	var rw := Outposts.day(w, bw, 100.0, 9)
	ok("woodcutters bring wood", str(rw.good) == "wood" and int(bw.stock.wood) == int(rw.made) and int(rw.made) > 0)
	# the boat's day
	var a := Vector2(0, 0)
	var b := Vector2(100, 0)
	var way := PackedVector2Array([a, b])
	var H := Outposts.hours("tartana", 100.0)                 # N34: how long it is under way follows from the way and the boat's speed
	var day_s := float(Coin.cfg.rent.every_seconds)
	ok("it is under way as long as 100 m take at its speed", absf((float(H.out[1]) - float(H.out[0])) * day_s - SeaSpeed.seconds("tartana", 100.0)) < 0.01 and absf((float(H.home[1]) - float(H.home[0])) - (float(H.out[1]) - float(H.out[0]))) < 0.0001)
	ok("home at the same hour however far the camp", float(H.home[1]) == float(Outposts.hours("tartana", 300.0).home[1]))
	ok("at dawn at the dock", Outposts.at(way, 0.0, H).at == a and str(Outposts.at(way, 0.0, H).state) == "home")
	var mid_out: Dictionary = Outposts.at(way, (float(H.out[0]) + float(H.out[1])) * 0.5, H)
	print("N35: half way through its time it is at %.1f m of 100" % mid_out.at.x)
	ok("mid-morning a little more than half way out (N35: it loses its way at the end), workers aboard", mid_out.at.x >= 50.0 and mid_out.at.x < 62.0 and bool(mid_out.aboard) and str(mid_out.state) == "out")
	var noon: Dictionary = Outposts.at(way, 0.5, H)
	ok("at noon at the camp", noon.at == b and str(noon.state) == "camp" and not bool(noon.aboard))
	var mid_back: Dictionary = Outposts.at(way, (float(H.home[0]) + float(H.home[1])) * 0.5, H)
	ok("there and home at the very hour it always was", (Outposts.at(way, float(H.out[1]) - 0.000001, H).at as Vector2).distance_to(b) < 0.1 and (Outposts.at(way, float(H.home[1]) - 0.000001, H).at as Vector2).distance_to(a) < 0.1)
	ok("in the evening a little more than half way home, heading home", mid_back.at.x <= 50.0 and mid_back.at.x > 38.0 and mid_back.heading.x < 0.0 and str(mid_back.state) == "back")
	ok("at dusk at the dock", Outposts.at(way, 1.0, H).at == a)
	ok("words for a working day", Outposts.words(w).contains("wood"))
	ok("words before the first day", Outposts.words(Outposts.blank(0, "stone")).contains("not sailed"))
	print("Outposts tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
