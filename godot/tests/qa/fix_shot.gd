extends RefCounted
## FOOD1 (29 Dec 2026): pictures of the production screen's "To fix it", before the finder and with it.
##   godot --path godot --rendering-driver vulkan --resolution 1600x900 -- --play --plotdraw --askplots --qasave=town270 --qa=res://tests/qa/fix_shot.gd --out=<dir> [--goods=0:pottery,2:wine]
const QA := preload("res://tests/qa/qa.gd")


func run(m) -> void:
	var f: PlotField = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	for i in 20:
		await m.get_tree().process_frame
	var step := float(Coin.cfg.rent.every_seconds) / 240.0
	for d in 2:
		var d0 := Coin.rent_days
		print("Fix shot: day %d" % d)
		while Coin.rent_days == d0:
			f._play_tick(step)
	f.refresh(false)
	var P: ProductionUI = f.game_ui.production
	var ask := FixFacts.facts
	for pair in QA.arg("goods", "0:pottery,2:wine").split(","):
		Towns.active = int(pair.get_slice(":", 0))
		for w in ["before", "after"]:
			FixFacts.facts = ask if w == "after" else Callable()
			P.open(pair.get_slice(":", 1))
			await QA.snap(m, "%s/fix-%s-%s.png" % [QA.arg("out", "/tmp"), pair.replace(":", "-"), w], 20)
			print("Fix shot: %s %s: %s" % [pair, w, str(P.fix.get("words", "-"))])
			P.close()
	m.get_tree().quit()
