extends RefCounted
## O8, O9 (28 Dec 2026), pictures: a saved town is played on for some days, then the production screen at each good asked for, and the card of a house whose makers rest.
##   --qasave=late --shot=<file without .jpg> [--days=8] [--goods=lemons,fish] [--card=lemons] [--feeds=lemon_grower:30]
const QA := preload("res://tests/qa/qa.gd")


func run(m) -> void:
	var f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	m.get_viewport().disable_3d = true
	for i in 6:
		await m.get_tree().process_frame
	var grow := QA.arg("feeds", "")                            # (--feeds=lemon_grower:30: each family makes that many, so that there is something left over)
	if grow != "":
		Trades.cfg.trades[grow.get_slice(":", 0)].feeds = int(grow.get_slice(":", 1))
		Trades.cfg.trades[grow.get_slice(":", 0)].least = int(grow.get_slice(":", 1))
		f.refresh(false)
	for d in int(QA.arg("days", "8")):
		var d0 := Coin.rent_days
		while Coin.rent_days == d0:
			f._play_tick(float(Coin.cfg.rent.every_seconds) / 60.0)
	Growth.speed = "paused"
	for g in QA.arg("goods", "lemons,fish").split(","):
		f.game_ui.production.span = 1
		f.game_ui.production.open(g)
		await _snap(m, g)
	f.game_ui.production.visible = false
	var why: Array = f.trade_by[Towns.active].get("why", []).filter(func(y): return str(y.reason) == "enough" or str(y.good) == QA.arg("card", "lemons"))
	print("Shots: resting: ", why.map(func(y): return y.words))
	var id := str(why[0].id) if not why.is_empty() else ""
	for h in f.plots.houses:
		if f.house_id(h) == id:
			f.picked = h.m
			f._fill_picker()
			(f.picker_box.get_node("HomeCard") as HomeCard).open_side("work", true)   # UI3
			print("Shots: ", f.card_tabs(h).function, f.card_tabs(h).people.map(func(p): return p.lines[0].words))
	await _snap(m, "card")
	print("Shots: done")
	m.get_tree().quit()


func _snap(m, name: String) -> void:
	for n in ["toast_panel", "goal_card"]:
		if m.field.game_ui.get(n) is Control:
			m.field.game_ui.get(n).visible = false
	for i in 6:
		await m.get_tree().process_frame
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_jpg("%s-%s.jpg" % [QA.arg("shot", "/tmp/keeps"), name], 0.92)
