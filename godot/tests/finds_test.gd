extends SceneTree
## EXPLORE1, round 3: the small finds: each has its place in every game, hidden at first, found once, its gift brought home, told in the town's book.
##   godot --headless --path godot --script res://tests/finds_test.gd [-- --land=vernazza|manarola|riomaggiore]

const News := preload("res://scripts/news.gd")
var checks := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAILED: ", what)


func _initialize() -> void:
	PlotField.land = "island"
	Island.ready()
	Chart.ready()
	Chart.on = true
	StoneRun.ready()
	SeaSpeed.ready()
	TownBook.ready()
	Finds.ready()
	Chart.reset(Lands.home)
	UnknownSea.reset()
	UnknownSea.open_charted()
	var all: Array = Finds.cfg.finds.keys()
	ok(all.size() >= 8 and all.size() <= 10, "eight to ten of them")
	var other := 0
	var before := {}
	for k in range(1, 26):
		var S := Finds.places(k)
		ok(S.size() == all.size(), "game %d: every one has a place (%s)" % [k, all.filter(func(id): return not S.has(id))])
		for id in S:
			var p: Vector2 = S[id].at
			ok(not UnknownSea.seen_at(p), "game %d: nobody has seen the %s when it begins" % [k, id])
			ok(Island.which_at(p) != 0, "game %d: the %s is not at home" % [k, id])
			var R: Array = UnknownSea.cfg.map.rect
			ok(Rect2(R[0], R[1], R[2], R[3]).grow(-40.0).has_point(p), "game %d: the %s lies on the map" % [k, id])
			if Finds.cfg.finds[id].where == "coast":
				ok(absf(Island.coast(p.x, p.y)) < 6.0, "game %d: the %s is on the shore" % [k, id])
			other += int(before.has(id) and (before[id].at as Vector2).distance_to(p) > 30.0)
		before = S
	ok(other > 24 * all.size() * 0.8, "another game has them elsewhere (%d)" % other)
	ok(Finds.places(7) == Finds.places(7), "the same game has them where they were")
	# found by a boat that comes near
	Chart.beasts = 3
	var S := Finds.spots()
	var at: Vector2 = S.casks.at
	var a := at + Vector2(200, 0)
	var t := Chart.send(0, "", "gozzo", 100.0, a, at, PackedVector2Array([a, at]))
	t["own"] = true
	Finds.look(t)
	ok(Finds.got.is_empty(), "200 m off: nothing")
	t.gone = 90.0
	Finds.look(t)
	ok(Finds.got.is_empty() or UnknownSea.seen_at(at), "nothing under the cover")
	UnknownSea.look_from(Chart.at(t).at)
	Finds.look(t)
	ok(Finds.got.has("casks") and t.gifts.coin == int(Finds.cfg.finds.casks.gift.coin), "near by: found, and taken aboard")
	ok(News.list.size() == 1 and News.list[0].at == at, "its button leads there")
	Finds.look(t)
	ok(News.list.size() == 1 and t.gifts.coin == int(Finds.cfg.finds.casks.gift.coin), "once")
	ok(Finds.there("casks") and Finds.at(at) == "casks" and Finds.at(a) == "", "a click on it knows it")
	Records.today += int(Finds.cfg.stays)
	ok(not Finds.there("casks"), "some days later it is gone from the sea")
	var kept: Dictionary = bytes_to_var(var_to_bytes(Finds.to_save()))
	Finds.reset()
	ok(Finds.got.is_empty(), "a new game has found nothing")
	Finds.from_save(kept)
	ok(Finds.got.has("casks"), "it is saved with the town")
	Finds.from_save(null)
	ok(Finds.got.is_empty() and Finds.spots().size() == all.size(), "an old save: nothing found yet, and all are there")
	Finds.from_save(kept)
	# the town's book
	for id in all:
		var l: Dictionary = TownBook.cfg.lines.get("find_" + id, {})
		ok(not l.is_empty() and Finds.cfg.words.has(id), "the book has a line for the %s" % id)
	ok(Finds.of_town(0).size() == 1 and Finds.of_town(1).is_empty(), "the town whose boat it was")
	var B := TownBook._blank()
	var news := []
	TownBook._finds(B, {"finds": Finds.of_town(0)}, news)
	ok(news.size() == 1, "news for the book")
	var out := TownBook._write(B, 5, news)
	ok(out.size() == 1 and str(out[0].text).contains("casks") and B.done.has("find casks"), "written: %s" % str(out))
	news = []
	TownBook._finds(B, {"finds": Finds.of_town(0)}, news)
	ok(news.is_empty(), "and not again")
	print("finds test: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
