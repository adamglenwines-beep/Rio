extends SceneTree
## GOAL1: the price of the homes that are drawn and approved (goal_box.gd): the town's first ones are free, the others are held against the stock; and every step has its words and a picture that is there.
##   godot --headless --path godot -s tests/goal_box_test.gd
var bad := 0
var n := 0


func check(yes: bool, what: String) -> void:
	print("%s %s" % ["ok:   " if yes else "WRONG:", what])
	n += 1
	bad += 0 if yes else 1


func _init() -> void:
	Towns.on = true
	Towns.reset_books()
	Play.ready()
	PlotDraw.reset()
	var free := int(Play.cfg.home_cost.free_families)
	Play.homes = {}
	Play.home_town = {}
	Play.waiting_by = {}
	Play.room_by = {}
	var P := GoalBox.price(null)
	check(P.homes == 0 and P.left == free and (P.need as Dictionary).is_empty(), "nothing drawn yet: %s" % str(P))
	for i in free - 2:
		Play.homes["h%d" % i] = 1
		Play.home_town["h%d" % i] = 0
	Play.room_by = {0: 1}
	P = GoalBox.price(null)
	check(P.homes == 0 and P.left == 1 and (P.need as Dictionary).is_empty(), "one approved and free, nothing drawn: one more is free: %s" % str(P))
	PlotDraw.zones = {1: {"poly": [], "houses": {"a": {}, "b": {}, "c": {}}}}
	P = GoalBox.price(null)
	check(P.homes == 3 and P.free == 1 and P.wait == 2 and P.left == 0, "one approved, three drawn, one of them free: %s" % str(P))
	check(P.need.stone == [0, 2] and P.need.wood == [0, 4], "the other two: %s" % str(P.need))
	Towns.book(0).stock = {"stone": 5, "wood": 3}
	P = GoalBox.price(null)
	check(P.wait == 1 and P.need.wood == [3, 4], "with wood for one of them, one waits: %s" % str(P))
	check(Towns.book(0).stock == {"stone": 5, "wood": 3}, "the stock is only looked at")
	PlotDraw.reset()
	Play.room_by = {0: 4}
	P = GoalBox.price(null)
	check(P.homes == 4 and P.free == 2 and P.wait == 1 and GoalBox.price(null, true).wait == 1, "the same four approved: %s" % str(P))
	Play.room_by = {0: 3}
	P = GoalBox.price(null)
	check(P.homes == 0 and P.need.wood == [1, 2], "three approved, all of them paid: the next one, with what they leave: %s" % str(P))
	Play.room_by = {}
	for id in GoalBox.cfg.steps:
		var S: Dictionary = GoalBox.cfg.steps[id]
		var pic := str(S.pic)
		check(str(S.words) != "" and (ResourceLoader.exists(pic) if pic.begins_with("res://") else CardKit.pic(pic) != null), "%s: '%s' with its picture" % [id, S.words])
	print("Goal box test: %d checks, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)
