extends RefCounted
## FOOD1 (29 Dec 2026): the card of a fishing house some days later: what its families ate. --old: with the rule of before, to compare.
##   godot --path godot --rendering-driver vulkan --resolution 1600x900 -- --play --plotdraw --askplots --qasave=town270 --qa=res://tests/qa/food_shot.gd --out=<dir> [--days=6] [--need=food2 (whose families ask for so many kinds)] [--old]
const QA := preload("res://tests/qa/qa.gd")


func run(m) -> void:
	var f: PlotField = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	OwnFood.on = not OS.get_cmdline_user_args().has("--old")
	m.get_viewport().disable_3d = true                          # (the town is drawn only for the pictures: without a graphics card each one takes many seconds)
	for i in 20:
		await m.get_tree().process_frame
	var tries := []                                             # the fishing houses whose family wants three kinds, as they are in the save (the same ones in both runs)
	for h in f.plots.houses:
		if str(h.get("use", "")) == "fishing" and str(h.kind) != "annex" and (f.fam_by_house.get(f.house_id(h), []) as Array).any(func(fam): return fam.needs.has(QA.arg("need", "food3"))):
			tries.append(f.house_id(h))
	tries.sort()
	var step := float(Coin.cfg.rent.every_seconds) / 240.0
	for d in int(QA.arg("days", "6")):
		var d0 := Coin.rent_days
		print("Food shot: day %d" % d)
		while Coin.rent_days == d0:
			f._play_tick(step)
	f.refresh(false)
	var n := 0
	for h in f.plots.houses:
		var id: String = f.house_id(h)
		if not tries.slice(0, int(QA.arg("houses", "2"))).has(id):
			continue
		for fam in f.fam_by_house.get(id, []):
			print("Food shot: %s floor %d level %d: %s" % [id, fam.floor, fam.level, str(["food", "food2", "food3", "delicacy"].map(func(k): return bool(fam.needs[k].met) if fam.needs.has(k) else null))])
		f.picked = h.m
		f._fill_picker()
		for i in 30:
			await m.get_tree().process_frame
		m.get_viewport().disable_3d = false
		await QA.snap(m, "%s/%s-%d-%s.png" % [QA.arg("out", "/tmp"), QA.arg("qasave", "card"), n, "after" if OwnFood.on else "before"], 5)
		m.get_viewport().disable_3d = true
		n += 1
	m.get_tree().quit()
