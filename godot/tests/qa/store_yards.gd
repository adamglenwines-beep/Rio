extends RefCounted
## DEMO-STORE (3 Jan 2027): a saved town with store yards is played on for some days by the game's own rules. Each day, every store says its size, its space and what lies in it;
## a yard must never hold a good that needs a roof, no store take in more than its space (what it held before may lie over it, and only go down), and every crate is counted. Lines begin with "Yards"; the last one counts what was wrong.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=<slot> --qa=res://tests/qa/store_yards.gd [--days=3]
const QA := preload("res://tests/qa/qa.gd")
var m
var f
var bad := 0


func say(ok: bool, words: String) -> void:
	bad += 0 if ok else 1
	print("Yards %s: %s" % ["ok   " if ok else "WRONG", words])


func run(m_) -> void:
	m = m_
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	for i in 6:
		await m.get_tree().process_frame
	var yards: Array = f.services.filter(func(s): return StoreRules.no_roof(str(s.kind)))
	say(not yards.is_empty(), "%d store yards in this town" % yards.size())
	var used_yard := 0
	var was := {}                                                # (what a store held the day before: over its space it may only go down; the town's stock from before lies there too)
	for d in int(QA.arg("days", "3")):
		var d0 := Coin.rent_days
		while Coin.rent_days == d0:
			f._play_tick(float(Coin.cfg.rent.every_seconds) / 240.0)
		for i in f.services.size():
			var s: Dictionary = f.services[i]
			if not Trades.cfg.stores.has(str(s.kind)) or s.has("site"):
				continue
			var T: Dictionary = LiveFish.towns.get(int(s.get("town", 0)), {})
			var key := "store:%d" % i
			var held := {}
			var spaces := 0
			for b in T.get("places", {}).get(key, []):
				held[LiveFish.food_of(b)] = int(held.get(LiveFish.food_of(b), 0)) + int(b[0])
				spaces += int(b[0]) * StoreRules.takes(LiveFish.food_of(b))
			var wet: Array = held.keys().filter(func(g): return not StoreRules.kind_takes(str(s.kind), g))
			if StoreRules.no_roof(str(s.kind)):
				used_yard += spaces
			var over := spaces > StoreRules.space_of(s) and spaces > int(was.get(key, 1 << 30))
			was[key] = spaces
			say(wet.is_empty() and not over, "day %d: %s %s (%s): %d of %d spaces; %s" % [Records.today, s.kind, key, StoreRules.size_of(str(s.kind), StoreRules.area_of(s)), spaces,
				StoreRules.space_of(s), str(held)] + ("; needs a roof: %s" % str(wet) if not wet.is_empty() else ""))
	say(used_yard > 0, "the yards were used")
	for tid in LiveFish.towns:
		say(LiveFish.balance(LiveFish.towns[tid]).ok, "town %s: every crate counted" % str(tid))
	print("Yards done, %d wrong" % bad)
	m.get_tree().quit(1 if bad > 0 else 0)
