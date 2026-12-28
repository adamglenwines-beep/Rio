extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## O11: every wood stall, then every greengrocer's, then every store house and dockhouse of a town is deleted as the player does it (--qasave=, --town=): not one crate that lies there is lost while there is
## room for it, and the message says what became of them. Prints "Last gone: ...".
var f


func all_of(tid: int) -> Dictionary:
	var n := {}
	var T: Dictionary = LiveFish.towns[tid]
	for k in T.places:
		for b in T.places[k]:
			n[LiveFish.food_of(b)] = int(n.get(LiveFish.food_of(b), 0)) + int(b[0])
	return n


func run(m) -> void:
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	for i in 6:
		await m.get_tree().process_frame
	for i in 200:
		f._play_tick(float(Coin.cfg.rent.every_seconds) / 960.0)
	var tid := int(QA.arg("town", "0"))
	var bad := 0
	for kinds in [["wood_store"], ["greengrocer"], ["pottery_stall"], Trades.cfg.stores.keys()]:
		while true:
			var i: int = f.services.find_custom(func(s): return int(s.get("town", 0)) == tid and kinds.has(str(s.kind)) and not s.has("site"))
			if i < 0:
				break
			var s: Dictionary = f.services[i]
			var stores: int = f.services.filter(func(o): return int(o.get("town", 0)) == tid and not is_same(o, s) and Trades.cfg.stores.has(str(o.kind)) and not o.has("site")).size()
			var was := all_of(tid)
			var spoiled := int(LiveFish.towns[tid].count.spoiled)
			f.note = ""
			if not f.remove_service(s.at, s):
				print("Last gone: %s cannot go: %s" % [s.kind, f.note])
				break
			var now := all_of(tid)
			var less := was.keys().filter(func(g): return int(now.get(g, 0)) < int(was[g]) and not StockLive.has(g))
			if stores > 0 and not less.is_empty() or not LiveFish.balance(LiveFish.towns[tid]).ok:
				bad += 1
			print("Last gone: %s: %d other store houses; lost %d %s; it says: %s" % [s.kind, stores, int(LiveFish.towns[tid].count.spoiled) - spoiled, str(less.map(func(g): return [g, int(was[g]) - int(now.get(g, 0))])), f.note])
			for k in 20:
				f._play_tick(float(Coin.cfg.rent.every_seconds) / 960.0)
			await m.get_tree().process_frame
	print("Last gone: %s" % ("PASS" if bad == 0 else "WRONG: %d" % bad))
	m.get_tree().quit()
