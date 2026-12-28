extends SceneTree
## Live goods L1b (v1.219): the short food panel's rules and the foods seen.
##   godot --headless --path . -s tests/food_panel_test.gd

var checks := 0
var fails := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func fam(needs: Dictionary) -> Dictionary:
	var n := {}
	for k in needs:
		n[k] = {"met": bool(needs[k])}
	return {"needs": n}


func _init() -> void:
	Records.ready()
	Records.reset()
	var groups := ["food", "food2", "food3"]
	var foods := [{"key": "fish", "n": 12, "name": "Fish"}, {"key": "lemons", "n": 0, "name": "Lemons"}, {"key": "wine", "n": 3, "name": "Wine"}]
	# no food seen yet: no foods in the list
	var fams := [fam({"food": true}), fam({"food": true, "food2": false}), fam({"food": false}), fam({"water": true})]
	var L := TownBar.food_lines(fams, groups, foods, {})
	ok(str(L[0].text) == "Food" and str(L[0].kind) == "heading", "it starts with Food")
	ok(str(L[1].text) == "1 families have", "a family has food only when every food need of its level is met (%s)" % str(L[1].text))
	ok(str(L[2].text) == "2 families need" and str(L[2].kind) == "short", "the families that need it, in red (%s)" % str(L[2].text))
	ok((L[-1].foods as Array).is_empty(), "no food made or brought in yet: no foods shown")
	var all_fed := TownBar.food_lines([fam({"food": true})], groups, foods, {})
	ok(all_fed.size() == 3 and str(all_fed[2].kind) == "foods", "the need line is left out at 0")
	# a food appears the first time a town makes it, and stays at 0
	Records.note_seen({"goods": {"lemons": {"made": 0, "in": 0, "stock": 0}, "fish": {"made": 10, "in": 0, "stock": 0}, "stone": {"made": 5, "in": 0, "stock": 0}}})
	ok(Records.foods_seen.has("fish") and not Records.foods_seen.has("lemons") and not Records.foods_seen.has("stone"), "fish is seen once made; lemons not yet; stone is no food (%s)" % str(Records.foods_seen))
	L = TownBar.food_lines(fams, groups, foods, Records.foods_seen)
	ok((L[-1].foods as Array).size() == 1 and str(L[-1].foods[0].key) == "fish", "the panel shows fish only")
	Records.note_seen({"goods": {"lemons": {"made": 0, "in": 4, "stock": 0}}})
	L = TownBar.food_lines(fams, groups, [{"key": "fish", "n": 0, "name": "Fish"}, {"key": "lemons", "n": 0, "name": "Lemons"}], Records.foods_seen)
	ok((L[-1].foods as Array).size() == 2 and int(L[-1].foods[0].n) == 0, "brought in counts too; fish still shows at 0")
	# saved and loaded: the list goes in the save as it is; an old save works it out from its days and stock
	var saved: Dictionary = JSON.parse_string(JSON.stringify({"foods_seen": Records.foods_seen}))
	Records.reset()
	ok(Records.foods_seen.is_empty(), "a new game has seen nothing")
	Records.foods_seen = saved.foods_seen
	ok(Records.foods_seen.has("fish") and Records.foods_seen.has("lemons"), "after a save and load the foods stay")
	Records.reset()
	Records.days = {0: [{"day": 1, "goods": {"fish": {"made": 3, "in": 0, "stock": 0}}}]}
	Records.seen_from_past([{"salted_fish": 2, "stone": 9}])
	ok(Records.foods_seen.has("fish") and Records.foods_seen.has("salted_fish") and not Records.foods_seen.has("stone"), "an old save: from its records and stock (%s)" % str(Records.foods_seen))
	Records.reset()
	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails else 0)
