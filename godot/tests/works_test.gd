extends SceneTree
## S1: the works rules (the mill). Run: godot --headless --path godot --script tests/works_test.gd

var passed := 0
var failed := 0


func check(what: String, ok: bool) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("  FAIL ", what)


func _init() -> void:
	Works.ready()
	Limits.ready()
	var M: Dictionary = Works.cfg.works.mill
	var g_in := int(M.takes.grain)
	var f_out := int(M.makes.flour)
	Works.on = true
	check("the mill is a works", Works.is_works("mill"))
	check("a stall is not a works", not Works.is_works("fish_stall"))

	var stock := {"grain": g_in * 2 + 1}
	var r: Dictionary = Works.day(stock, ["mill", "fish_stall"])
	check("one mill grinds one lot of grain", int(stock.grain) == g_in + 1 and int(stock.get("flour", 0)) == f_out)
	check("the day's sums say so", int(r.mill.made.flour) == f_out and int(r.mill.used.grain) == g_in and int(r.mill.idle) == 0)

	stock = {"grain": g_in - 1}
	r = Works.day(stock, ["mill"])
	check("no grain: nothing ground", int(stock.grain) == g_in - 1 and int(stock.get("flour", 0)) == 0)
	check("and the mill says why", int(r.mill.idle) == 1 and str(r.mill.why).contains("grain"))

	stock = {"grain": 100, "flour": int(M.keep_most)}
	r = Works.day(stock, ["mill"])
	check("enough flour in the town: the mill stops", int(stock.grain) == 100 and int(r.mill.idle) == 1)

	stock = {"grain": g_in + 1}
	r = Works.day(stock, ["mill", "mill"])
	check("two mills, grain for one: one grinds, one idle", int(stock.get("flour", 0)) == f_out and int(r.mill.idle) == 1)

	stock = {"grain": 100}
	r = Works.day(stock, [])
	check("no mill: nothing happens", r.is_empty() and int(stock.grain) == 100)

	var was := Limits.on
	Limits.on = true
	stock = {"grain": 100, "flour": 0}
	r = Works.day(stock, ["mill"], {"flour": f_out - 1})
	check("the town's own limit on flour stops the mill", int(stock.get("flour", 0)) == 0)
	stock = {"grain": g_in}
	r = Works.day(stock, ["mill"], {}, {"grain": 1})
	check("the town's reserve of grain is left alone", int(stock.grain) == g_in)
	Limits.on = was

	Works.on = false
	stock = {"grain": 100}
	r = Works.day(stock, ["mill"])
	check("switched off: the mill does nothing", r.is_empty() and int(stock.grain) == 100)
	Works.on = true

	# S4: the salting house takes unsold fish (a day good) and salt
	var SH: Dictionary = Works.cfg.works.salting_house
	var f_in := int(SH.takes_spare.fish)
	var s_out := int(SH.makes.salted_fish)
	stock = {"salt": 5}
	var spare := {"fish": f_in * 2 + 1}
	r = Works.day(stock, ["salting_house"], {}, {}, spare)
	check("a salting house salts unsold fish with salt", int(stock.get("salted_fish", 0)) == s_out and int(stock.salt) == 5 - int(SH.takes.salt))
	check("and the unsold fish it took is gone from the day's spare", int(spare.fish) == f_in + 1 and int(r.salting_house.spare_used.fish) == f_in)
	stock = {"salt": 5}
	spare = {"fish": f_in - 1}
	r = Works.day(stock, ["salting_house"], {}, {}, spare)
	check("too little unsold fish: nothing salted, and it says why", int(stock.get("salted_fish", 0)) == 0 and str(r.salting_house.why).contains("fish set aside"))
	stock = {"salt": 0}
	spare = {"fish": 100}
	r = Works.day(stock, ["salting_house"], {}, {}, spare)
	check("no salt: nothing salted and the fish is left alone", int(stock.get("salted_fish", 0)) == 0 and int(spare.fish) == 100 and str(r.salting_house.why).contains("salt"))
	check("it asks for fish to be set aside only when it has salt", int(Works.wants({"salt": 5}, ["salting_house"]).get("fish", 0)) == f_in and Works.wants({"salt": 0}, ["salting_house"]).is_empty())
	check("and not when the town holds enough salted fish", Works.wants({"salt": 5, "salted_fish": int(SH.keep_most)}, ["salting_house"]).is_empty())
	stock = {"salt": 9}
	spare = {"fish": f_in}
	r = Works.day(stock, ["salting_house", "salting_house"], {}, {}, spare)
	check("two salting houses, fish for one: one works", int(stock.get("salted_fish", 0)) == s_out and int(r.salting_house.idle) == 1)

	# the bread chain in the trades data
	var T: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/trades.json"))
	check("a baker uses flour and makes bread", str(T.trades.baker.uses.good) == "flour" and str(T.trades.baker.good) == "bread")
	check("bread is a food", str(T.goods.bread.need) == "food")
	check("a bread stall sells bread", str(T.stalls.bread_stall.good) == "bread")
	var P: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/trade_post.json"))
	check("grain can be imported", P.goods.grain.has("buy") and bool(P.goods.grain.stored))
	check("salt can be imported and salted fish exported", P.goods.salt.has("buy") and P.goods.salted_fish.has("sell") and bool(P.goods.salted_fish.stored))
	check("salted fish is a food that keeps", str(T.goods.salted_fish.need) == "food" and bool(T.goods.salted_fish.kept))

	print("works_test: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
