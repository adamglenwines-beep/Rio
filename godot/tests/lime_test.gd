extends SceneTree
## M4: lime kilns and the lime a level-2 home needs.
var checks := 0
var failed := 0

func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAIL: ", what)

func _init() -> void:
	Lime.ready()
	Limits.ready()
	var K: Dictionary = Lime.cfg.kiln
	# 1. a kiln burns stone with wood into lime
	var st := {"stone": 10, "wood": 10}
	var r := Lime.burn(st, 1)
	ok(int(r.made) == int(K.lime) and int(st.stone) == 10 - int(K.stone) and int(st.wood) == 10 - int(K.wood) and int(st.lime) == int(K.lime), "one kiln turns %d stone and %d wood into %d lime" % [int(K.stone), int(K.wood), int(K.lime)])
	st = {"stone": 10, "wood": 10}
	r = Lime.burn(st, 2, {"lime": 99})
	ok(int(r.made) == 2 * int(K.lime), "two kilns burn twice as much")
	# 2. idle for want of stone or wood, and says why
	var bare_stock := {"stone": 0, "wood": 10}
	r = Lime.burn(bare_stock, 1)
	ok(int(r.made) == 0 and int(r.idle) == 1 and str(r.why).contains("stone") and not bare_stock.has("lime"), "with no stone a kiln stands idle and says so")
	bare_stock = {"stone": 10, "wood": 0}
	r = Lime.burn(bare_stock, 1)
	ok(int(r.made) == 0 and str(r.why).contains("wood") and int(bare_stock.stone) == 10, "with no wood a kiln stands idle and uses no stone")
	# 3. it stops when the town holds enough
	var full := {"stone": 50, "wood": 50, "lime": int(Lime.cfg.keep_most)}
	r = Lime.burn(full, 1)
	ok(int(r.made) == 0 and int(full.stone) == 50 and str(r.why).contains("enough"), "a kiln stops at %d lime" % int(Lime.cfg.keep_most))
	full.lime = 0
	r = Lime.burn(full, 1, {"lime": int(K.lime)})
	var r2 := Lime.burn(full, 1, {"lime": int(K.lime)})
	ok(int(r.made) == int(K.lime) and int(r2.made) == 0, "the town's own limit on lime (%d) is kept" % int(K.lime))
	# 4. reserves of stone and wood are left alone
	var res := {"stone": int(K.stone) + 1, "wood": 10}
	r = Lime.burn(res, 1, {}, {"stone": 2})
	ok(int(r.made) == 0 and int(res.stone) == int(K.stone) + 1, "a reserve of 2 stone leaves too little to burn")
	# 5. the upgrade to level 2 needs lime
	var base := Households.upgrade_cost(2)
	var cost := Lime.with_lime(base, 2)
	ok(int(cost.get("lime", 0)) == int(Lime.cfg.upgrade["2"].lime) and int(cost.stone) == int(base.stone) and not base.has("lime"), "moving up to level 2 takes %d lime on top of the stone and wood" % int(cost.get("lime", 0)))
	ok(not Lime.with_lime(Households.upgrade_cost(3), 3).has("lime"), "moving up to level 3 takes no lime")
	var stock := {"stone": 10, "wood": 10}
	ok(not Play.can_pay_goods(cost, stock), "with no lime in stock the upgrade cannot be paid")
	stock["lime"] = 1
	ok(Play.can_pay_goods(cost, stock) and Play.pay_goods(cost, stock) and int(stock.lime) == 0, "with lime it is paid, and the lime is used")
	# 6. level 1 is bare stone
	ok(Lime.bare(1) and not Lime.bare(2) and not Lime.bare(3), "a level 1 house is bare stone; level 2 and 3 are plastered")
	# 7. the kiln is a placeable building with a cost
	Coin.ready()
	Play.ready()
	Households.ready()
	ok((Play.cfg.services as Array).has("lime_kiln") and int(Coin.cfg.costs.lime_kiln) > 0 and Households.cfg.services.has("lime_kiln"), "the lime kiln can be built (%d coin)" % int(Coin.cfg.costs.lime_kiln))
	# 8. switched off
	Lime.on = false
	var off := {"stone": 10, "wood": 10}
	r = Lime.burn(off, 1)
	ok(int(r.made) == 0 and int(off.stone) == 10 and not Lime.with_lime(base, 2).has("lime") and not Lime.bare(1), "'Lime: off': kilns do nothing, no home needs lime, no house is bare")
	Lime.on = true
	print("Lime tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
