extends SceneTree
## Tests for issue 19 (scripts/keeping.gd): goods keep for different times.
##   godot --headless --path godot -s tests/keeping_test.gd

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	Trades.ready()
	ok(Keeping.keeps("fish") == 1 and Keeping.keeps("shellfish") == 1, "fish and shellfish keep one day")
	for g in ["lemons", "bread", "oil", "wine", "pottery", "clothing", "salted_fish"]:
		ok(Keeping.keeps(g) < 0, "O8, O9: %s never spoils" % g)
	Trades.cfg.goods.lemons.keeps_days = 7                   # (what follows is the rule for a good that keeps some days: none does today)
	ok(Keeping.keeps("wood") < 0, "firewood never spoils")
	# fish: 10 caught, 4 left: all 4 spoil, nothing carried
	var b := {}
	var n := Keeping.day(b, {"fish": {"caught": 10, "left": 4}}, {})
	ok(int(n.fish.spoiled) == 4 and int(n.fish.kept) == 0 and Keeping.carried(b).is_empty(), "fish left at the end of the day spoils: %s" % n)
	# lemons: 10 grown, 4 left: carried; the next day 10 more, 6 left (the 4 old ones sold first): 6 carried, all young
	b = {}
	n = Keeping.day(b, {"lemons": {"caught": 10, "left": 4}}, {})
	ok(int(n.lemons.kept) == 4 and int(Keeping.carried(b).lemons) == 4, "4 lemons kept for tomorrow")
	n = Keeping.day(b, {"lemons": {"caught": 10, "left": 6}}, {})
	ok(int(n.lemons.in) == 4 and int(n.lemons.kept) == 6 and int(n.lemons.spoiled) == 0, "the old lemons are sold first; 6 of today's kept: %s" % n)
	ok((b.carry.lemons as Array).size() == 1 and int(b.carry.lemons[0][1]) == 1, "and they are all one day old: %s" % b.carry)
	# nothing sold for 8 days: lemons from day 1 spoil on day 7
	b = {}
	var spoiled := 0
	var total := 0
	for d in 8:
		total += 5
		n = Keeping.day(b, {"lemons": {"caught": 5, "left": int(Keeping.carried(b).get("lemons", 0)) + 5}}, {})
		spoiled += int(n.lemons.spoiled)
	ok(spoiled == 10, "nobody buys lemons for 8 days: the first two days' (10) have spoiled: %d" % spoiled)
	ok(int(Keeping.carried(b).lemons) == total - spoiled, "the rest are still kept: %d" % int(Keeping.carried(b).lemons))
	# the boats take some of what is left: that does not spoil and is not kept
	b = {}
	n = Keeping.day(b, {"lemons": {"caught": 10, "left": 8}}, {"lemons": 3})
	ok(int(n.lemons.kept) == 5, "what the boats took is gone; 5 kept: %s" % n)
	# firewood never spoils, up to the cap
	b = {}
	for d in 30:
		Keeping.day(b, {"wood": {"caught": 20, "left": int(Keeping.carried(b).get("wood", 0)) + 20}}, {})
	ok(int(Keeping.carried(b).wood) == int(Trades.cfg.keeping.most_units), "firewood piles up to the cap (%d)" % int(Keeping.carried(b).wood))
	# a kept good (salted fish) is left alone
	b = {}
	n = Keeping.day(b, {"salted_fish": {"caught": 5, "left": 5}}, {})
	ok(n.is_empty(), "a good kept in the stock is not touched")
	print("Keeping tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
