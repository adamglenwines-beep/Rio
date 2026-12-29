extends SceneTree
## M6: no house moves up a level without the player's approval, and approval spends the cost.
const H := preload("res://scripts/households.gd")
var checks := 0
var failed := 0

func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAIL: ", what)

func _init() -> void:
	Upgrades.ready_cfg()
	Lime.ready()
	ok(not Upgrades.auto, "the game starts with upgrades by hand (automatic: off)")
	var lane := {"pts": [], "ys": []}
	for i in 41:
		lane.pts.append(Vector2(i, 0))
		lane.ys.append(0.0)
	var hu = H.new()
	var town := {"lanes": [lane], "houses": [{"id": "x", "at": Vector2(20, 4), "y": 0.0, "home_floors": 1, "function": "home"}, {"id": "y", "at": Vector2(24, 4), "y": 0.0, "home_floors": 1, "function": "home"}],
		"services": [{"kind": "fountain", "at": Vector2(22, -3), "y": 0.0}, {"kind": "church", "at": Vector2(30, -3), "y": 0.0}, {"kind": "wood_store", "at": Vector2(26, -3), "y": 0.0}],
		"supply": {"food": {"x/0": "fish", "y/0": "fish"}}}
	var stock := {"stone": 20, "wood": 20, "lime": 5}
	var cost := Lime.with_lime(Households.upgrade_cost(2), 2)
	var paid := [0]
	hu.pay_upgrade = func(f: Dictionary, lv: int) -> bool:       # as the game does it (PlotField._pay_upgrade)
		if not Upgrades.may(str(f.house), lv):
			return false
		if Play.pay_goods(Lime.with_lime(Households.upgrade_cost(lv), lv), stock):
			paid[0] += 1
			return true
		return false
	var look := func() -> Array:
		Upgrades.begin()
		var r: Array = hu.step(town)
		Upgrades.end()
		return r
	# 1. every need met, but nobody approved: nothing moves, nothing is spent, both houses are ready
	var r: Array = look.call()
	ok(int(r[0].level) == 1 and int(r[1].level) == 1 and paid[0] == 0 and int(stock.stone) == 20, "with every need met and no approval, no house moves up and nothing is spent")
	ok(Upgrades.ready.has("x") and Upgrades.ready.has("y") and int(Upgrades.ready.x.level) == 2 and Upgrades.count(["x", "y", "z"]) == 2, "both houses are marked ready for level 2")
	for i in 5:
		r = look.call()
	ok(int(r[0].level) == 1 and int(stock.stone) == 20, "however long it waits, it does not move up by itself")
	# 2. approve one: it moves up and the cost is spent once; the other stays
	Upgrades.approve("x")
	r = look.call()
	var lx := 0
	var ly := 0
	for f in r:
		if str(f.house) == "x":
			lx = int(f.level)
		else:
			ly = int(f.level)
	ok(lx == 2 and ly == 1 and paid[0] == 1, "approving one house moves that house up, and only that one")
	ok(int(stock.stone) == 20 - int(cost.stone) and int(stock.wood) == 20 - int(cost.wood) and int(stock.lime) == 5 - int(cost.get("lime", 0)), "the approval spends the cost from the town's stock (%s)" % str(cost))
	ok(not Upgrades.ready.has("x") and Upgrades.ready.has("y"), "the other house is still ready")
	# 3. an approval is used up: the house does not go on to level 3 by itself
	town.supply["food2"] = {"x/0": "2 kinds", "y/0": "2 kinds"}
	town.supply["cloth"] = {"x/0": "the cloth stall", "y/0": "the cloth stall"}   # S5: level 2 also asks for plain cloth
	r = look.call()
	lx = 0
	for f in r:
		if str(f.house) == "x":
			lx = int(f.level)
	ok(lx == 2 and Upgrades.ready.has("x") and int(Upgrades.ready.x.level) == 3, "one approval is one level: the house is ready again for level 3, not moved")
	# 4. approved but the town cannot pay: it stays, nothing is spent, and it is still ready afterwards
	var before := stock.duplicate()
	stock.stone = 0
	Upgrades.approve("y")
	r = look.call()
	ly = 0
	for f in r:
		if str(f.house) == "y":
			ly = int(f.level)
	ok(ly == 1 and int(stock.wood) == int(before.wood), "approved with no stone in the town: the house stays and nothing is spent")
	r = look.call()
	ok(Upgrades.ready.has("y"), "it is still marked ready, for when there is stone")
	# 5. the switch: automatic upgrades, as before
	stock.stone = 20
	Upgrades.auto = true
	r = look.call()
	ly = 0
	for f in r:
		if str(f.house) == "y":
			ly = int(f.level)
	ok(ly == 2 and Upgrades.ready.is_empty(), "'Upgrades automatic: on': a ready house moves up by itself and nothing is marked")
	Upgrades.auto = false
	# N6: only the houses of one level move up by themselves
	Upgrades.reset()
	Upgrades.auto = false
	Upgrades.set_level(1, true)
	Upgrades.begin()
	ok(Upgrades.may("one", 2) and not Upgrades.ready.has("one"), "N6: with 'every Lvl 1 house' ticked a Level 1 house moves up by itself")
	ok(not Upgrades.may("two", 3) and Upgrades.ready.has("two"), "N6: and a Level 2 house waits for the player")
	Upgrades.wait_for("one", 2, {"lime": 1})
	Upgrades.wait_for("two", 3, {"lime": 1})
	ok(bool(Upgrades.waiting.one.auto) and not bool(Upgrades.waiting.two.auto), "N6: one that cannot be paid knows whether it was the box or the player")
	Upgrades.set_level(1, false)
	ok(not Upgrades.may("one", 2), "N6: unticked: it waits again")
	Upgrades.set_level(2, true)
	Upgrades.reset()
	ok(Upgrades.auto_levels.is_empty(), "N6: a new game starts with the boxes empty")
	print("Upgrade tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
