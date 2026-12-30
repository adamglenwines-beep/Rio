extends SceneTree
## N37: a town being built can be sent goods by a route (scripts/routes.gd, founding.gd). Run from the repo root:
##   godot --headless --path godot -s tests/site_goods_test.gd

var checks := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAILED: ", what)


func _init() -> void:
	Routes.ready()
	Routes.reset()
	Routes.berths = {}
	Voyages.ready()
	Towns.ready()
	var docks := {0: 0}                                         # the old town has a dock; the new one is a building site
	var site := {"names": {1: "Cala Nuova"}, "site": true}
	ok(Routes.cannot(0, 1, "stone", "gozzo", docks, site) == "", "a gozzo may bring stone to the site: '%s'" % Routes.cannot(0, 1, "stone", "gozzo", docks, site))
	ok(Routes.cannot(0, 1, "coin", "gozzo", docks, site) == "" and Routes.cannot(0, 1, "wood", "gozzo", docks, site) == "", "coin and wood too")
	ok(Routes.cannot(0, 1, "stone", "tartana", docks, site).contains("only a gozzo"), "a bigger boat not: it cannot be beached")
	ok(Routes.cannot(0, 1, "fish", "gozzo", docks, site).contains("Nobody lives there yet"), "nor fish: nobody lives there")
	var cliff := site.duplicate()
	cliff["no_beach"] = "Cala Nuova"
	ok(Routes.cannot(0, 1, "stone", "gozzo", docks, cliff).contains("No boat can land at Cala Nuova"), "under a cliff no boat, and it says so")
	cliff["land"] = true
	cliff["land_effort"] = 100.0
	ok(Routes.cannot(0, 1, "stone", "gozzo", docks, cliff) == "", "by land it does not matter")
	# the load: what the site wants goes into the building, the rest is the new town's
	var F := Founding.cfg()
	var S := Founding.new_site()
	S["level_stone"] = 2
	var all := Founding.needs(2)                                # (START1: with the new town's first store)
	S.stone = int(all.stone) - 3                              # it still wants 3 stone
	var A := {"id": 0, "purse": 500, "stock": {"stone": 60}}
	var B := {"id": 1, "purse": 0, "stock": {}}
	var books := {0: A, 1: B}
	var opts := {"by_sea": true, "docks": docks, "sites": [1]}
	var r: Dictionary = Routes.add(0, 1, "stone", "gozzo", docks, site).route
	Routes.day(books, {}, {}, opts)
	ok(int(r.get("aboard", 0)) > 0 and int(r.last) <= int(Haul.cfg.beach_most), "a day's load for a beach is aboard (%d)" % int(r.last))
	ok(int(Founding.wants(S).stone) == 3 and int(B.stock.get("stone", 0)) == 0, "and at sea it belongs to nobody yet")
	var n := Routes.land(r, books, S)
	ok(n == int(r.last) and int(Founding.wants(S).stone) == maxi(0, 3 - n) and int(B.stock.get("stone", 0)) == maxi(0, n - 3), "landed: the building first, the rest in stock")
	ok(Routes.land(r, books, S) == 0, "only once")
	var k: Dictionary = Routes.add(0, 1, "coin", "gozzo", docks, site).route
	for d in 8:
		Routes.day(books, {}, {}, opts)
		for x in [r, k]:
			Routes.land(x, books, S)
	ok(not Founding.done(S) and Founding.wants(S) == {"stone": 0, "wood": int(all.wood), "coin": 0}, "after some days it has all the stone and coin, and waits for the wood of its first store (START1)")
	A.stock["wood"] = 40
	var t: Dictionary = Routes.add(0, 1, "wood", "gozzo", docks, site).route
	for d in 8:
		Routes.day(books, {}, {}, opts)
		for x in [r, k, t]:
			Routes.land(x, books, S)
	ok(Founding.done(S) and int(S.coin) == int(F.coin), "with a third route for the wood it has everything")
	ok(int(A.stock.wood) + int(B.stock.get("wood", 0)) + int(S.wood) == 40, "no wood lost on the way")
	ok(int(B.purse) + int(S.coin) + int(A.purse) == 500 and int(A.stock.stone) + int(B.stock.stone) + int(S.stone) == 60 + int(all.stone) - 3, "no coin and no stone lost on the way")
	# just founded, and nobody lives there yet: the boat's own people land the load
	B.stock["stone"] = 0
	A.stock["stone"] = 60
	var town := {"by_sea": true, "docks": docks}
	for d in 3:
		var was := int(B.stock.stone)
		Routes.day(books, {}, {}, town)
		Routes.land(r, books)
		ok(int(B.stock.stone) - was == int(Haul.cfg.beach_most), "before the first family is there: %d stone a day, as while it was built" % (int(B.stock.stone) - was))
	print("Site goods tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
