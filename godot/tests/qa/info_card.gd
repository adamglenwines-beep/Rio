extends "res://tests/qa/house_card.gd"
## DEMO-INFO (2 Jan 2027): pictures of the house card for Adam: a poor house, a level 2 house, one being built up and one nobody lives in; and the facts
## that the card now shows without pointing at anything (the strip on the picture, the numbers of the upgrade, how far a missing need is).
##   xvfb-run -a godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility -- --play --plotdraw --askplots --qasave=<slot> --qa=res://tests/qa/info_card.gd --out=<dir>

func title() -> String:
	return "House card facts"


func parts() -> Array:
	return ["PICS"]


func _fams(id: String) -> Array:
	return f.fam_by_house.get(id, []) as Array


func _lacks(id: String) -> int:
	var n := 0
	for fam in _fams(id):
		for need in fam.needs:
			n += 0 if bool(fam.needs[need].get("met", false)) else 1
	return n


func _PICS() -> void:
	f.set_speed("paused")
	await _secs(2.0)
	var poor := houses(func(_h, id): return f.households.house_level_of(id) == 1 and not _fams(id).is_empty() and not BuildingWorks.has(id))
	poor.sort_custom(func(a, b): return _lacks(f.house_id(a)) > _lacks(f.house_id(b)))
	var two := houses(func(_h, id): return f.households.house_level_of(id) == 2 and not _fams(id).is_empty() and not BuildingWorks.has(id))
	var works := houses(func(_h, id): return BuildingWorks.has(id))
	var empty := houses(func(_h, id): return _fams(id).is_empty())
	print("  poor %d, level 2 %d, being built %d, empty %d" % [poor.size(), two.size(), works.size(), empty.size()])
	var shown := 0
	for t in [[poor, "poor"], [two, "level2"], [works, "works"], [empty, "empty"]]:
		if (t[0] as Array).is_empty():
			continue
		var h: Dictionary = t[0][0]
		var c := await show(h)
		await _frames(4)
		check(c != null and fits() == "", "%s: it fits (%s)" % [t[1], fits()])
		print("  %s: %s" % [t[1], texts("Card")])
		_facts(c, str(t[1]))
		await _panel("card-" + str(t[1]))
		shown += 1
	if (two.is_empty() or works.is_empty()) and poor.size() >= 3:  # (none in this town: laid on two of its houses, as tests/qa/house_card.gd _STATES does)
		var tid := int(poor[1].town)
		var b := Towns.book(tid)
		if works.is_empty():
			var wid: String = f.house_id(poor[2])
			BuildingWorks.start(wid, 2, tid, {"stone": 4, "wood": 2})
			var c := await show(poor[2])
			await _frames(4)
			check(at("BeingBuilt") != null and fits() == "", "being built: " + texts("BeingBuilt"))
			print("  works: %s" % texts("Card"))
			_facts(c, "works")
			await _panel("card-works")
			shown += 1
			works = [poor[2]]
			BuildingWorks.finish(wid)
		if two.is_empty():
			var id: String = f.house_id(poor[1])
			f.households.house_levels[id] = 2
			f.refresh(false)
			await _secs(float(Coin.cfg.rent.every_seconds) * 0.3)
			var c := await show(poor[1])
			await _frames(4)
			check(f.households.house_level_of(id) == 2 and fits() == "", "level 2: it fits (%s)" % fits())
			print("  level2: %s" % texts("Card"))
			_facts(c, "level2")
			await _panel("card-level2")
			shown += 1
	if empty.is_empty() and not poor.is_empty():                  # (everybody has a home: one house emptied for the picture, as tests/qa/house_card.gd does)
		var id: String = f.house_id(poor[-1])
		var was = f.fam_by_house[id]
		f.fam_by_house.erase(id)
		await show(poor[-1])
		await _frames(4)
		check(at("Nobody") != null and at("FactStrip") == null and fits() == "", "nobody lives there: " + texts("Card"))
		await _panel("card-empty")
		f.fam_by_house[id] = was
	if works.is_empty() and not poor.is_empty():                  # (no house is being built up: the works laid over a poor one)
		HouseFacts.stage = {"works": {"rows": [{"name": "stone", "came": 2, "need": 4}, {"name": "roof tiles", "came": 2, "need": 2}], "hours_left": 14, "words": "", "supplied": false, "level": 2}}
		var c := await show(poor[0])
		await _frames(4)
		check(at("BeingBuilt") != null and fits() == "", "being built (laid over): " + texts("BeingBuilt"))
		_facts(c, "works")
		await _panel("card-works")
		HouseFacts.stage = {}
	check(shown >= 2, "at least two kinds of house were found")
	f.close_picker()


## What the card says without pointing at anything.
func _facts(c: HomeCard, k: String) -> void:
	var strip := at("FactStrip")
	check((strip != null) == not c.fams.is_empty(), k + ": the strip of facts on the picture, where families live")
	if strip != null:
		print("    strip: ", texts("FactStrip"))
		check(at("Fact_people") != null and at("Fact_tax") != null, k + ": people and tax")
		var pic: Rect2 = at("HousePicture").get_global_rect()
		check(pic.encloses(strip.get_global_rect()), k + ": the strip lies on the picture")
	var nums := c.find_children("UpNum", "", true, false)
	if at("UpgradeHouse") != null and not bool(at("UpgradeHouse").get_meta(&"ready")) and at("Missing") != null:
		check(nums.size() > 0, k + ": the missing goods with their numbers on the bar")
	for n in nums:
		print("    up: ", (n as Label).text)
	for d in c.find_children("Far", "", true, false):
		print("    far: ", (d as Label).text)
