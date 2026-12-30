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
	_after_the_goals()
	print("Goal box test: %d checks, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)


## GOAL2: after the last goal: what the next level still wants, as in the town's own panel; the highest level is said on one day only.
func _after_the_goals() -> void:
	Towns.reset_books()
	var b := Towns.book(0)
	var L: Array = Towns.cfg.town_levels.levels
	var lots := {"families": 99, "l2": 99, "l3": 99, "l4": 99, "l5": 99, "piazza_area": 9999, "piazza_front": 1.0, "portoro": 99}
	var all := {"church": true, "dock": true, "trade_post": true}
	var facts := func(lv: int, counts: Dictionary, kinds: Dictionary) -> Dictionary:
		var w := Towns.level_wants(lv + 1, counts, kinds)
		return {"level": lv, "of": L.size(), "next": Towns.level_name(lv + 1) if lv < L.size() else "", "wants": w, "missing": w.map(func(e): return e.words)}
	check(GoalBox.level(facts.call(1, {}, {})).is_empty(), "a goal is still open: nothing about the next level")
	b.goal = Coin.goals_of().size()
	for lv in range(1, L.size()):
		b.level = lv
		var W: Dictionary = L[lv]
		var g := GoalBox.level(facts.call(lv, {}, {}))
		var want := {}
		for k in {"families": "families", "l2": "level2", "l3": "level3", "l4": "level4", "l5": "level5", "piazza": "piazza", "portoro": "portoro"}:
			var n := int(W.get({"families": "families", "l2": "level2", "l3": "level3", "l4": "level4", "l5": "level5", "piazza": "piazza", "portoro": "portoro"}[k], 0))
			if n > 0:
				want[k] = n
		want["landmark"] = 1
		if want.has("piazza"):
			want["front"] = int(round(float(Towns.cfg.piazza.front_share) * 100.0))
		var got := {}
		for i in g.items:
			got[i.id] = int(i.want)
			check(CardKit.pic(str(i.pic)) != null and (i.corner == "" or CardKit.pic(str(i.corner)) != null), "level %d: '%s' has its picture (%s)" % [lv + 1, i.id, i.pic])
		check(g.name == str(W.name) and got.size() == want.size() and want.keys().all(func(k): return got.get(k) == want[k]), "level %d, %s: it wants %s" % [lv + 1, g.name, str(got)])
		check(g.tip == "\n".join(PackedStringArray(Towns.level_missing(lv + 1, {}, {}))), "level %d: pointed at, it says what the town's panel says" % (lv + 1))
		check((GoalBox.level(facts.call(lv, lots, all)).items as Array).is_empty(), "level %d: all is there, nothing is asked" % (lv + 1))
	b.level = 3
	var area := int(L[3].piazza)
	var ids := func(c: Dictionary) -> Array: return GoalBox.level(facts.call(3, lots.merged(c, true), all)).items.map(func(i): return [i.id, i.have, i.want])
	var ask := int(round(float(Towns.cfg.piazza.front_share) * 100.0))
	check(ids.call({"piazza_area": area - 10}) == [["piazza", area - 10, area]], "a piazza that is only too small: %s" % str(ids.call({"piazza_area": area - 10})))
	check(ids.call({"piazza_front": 0.2}) == [["front", 20, ask]], "a piazza with too few houses round it: %s" % str(ids.call({"piazza_front": 0.2})))
	var near := float(Towns.cfg.piazza.front_share) - 0.002
	check(ids.call({"piazza_front": near}) == [["front", ask - 1, ask]], "a hair short of it is not written as enough: %s" % str(ids.call({"piazza_front": near})))
	# full homes: said again while the next level asks for more families
	Play.waiting_by = {}
	Play.room_by = {}
	PlotDraw.reset()
	check(GoalBox._plots(0, facts.call(3, lots, all)).is_empty(), "every home taken, no more families asked for: not said")
	check(GoalBox._plots(0, facts.call(3, lots.merged({"families": 3}, true), all)).get("id", "") == "full", "every home taken and more families asked for: draw more plots")
	# the highest level
	b.level = L.size() - 1
	Towns.note_top(b, Coin.goals_of().size(), 7)
	check(not b.has("top_day") and not GoalBox.at_top(), "one level below the highest: not there yet")
	b.level = L.size()
	b.goal = 0
	Towns.note_top(b, Coin.goals_of().size(), 7)
	check(not b.has("top_day") and not GoalBox.at_top(), "the highest level with a goal still open: the goal goes first")
	b.goal = Coin.goals_of().size()
	Records.today = 8
	Towns.note_top(b, Coin.goals_of().size(), 8)
	var top := GoalBox.level(facts.call(L.size(), lots, all))
	check(GoalBox.at_top() and not top.is_empty() and top.name == "" and (top.items as Array).is_empty(), "the highest level: said on that day")
	Records.today = 9
	Towns.note_top(b, Coin.goals_of().size(), 9)
	check(int(b.top_day) == 8 and GoalBox.level(facts.call(L.size(), lots, all)).is_empty(), "and never again")
