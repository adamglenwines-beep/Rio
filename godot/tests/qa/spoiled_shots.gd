extends RefCounted
## O5 (28 Dec 2026), pictures of the production screen: a saved town is played on for some days, then the screen is opened at each food asked for.
##   --qasave=late --shot=<file without .jpg> [--days=8] [--goods=fish,lemons,food] [--spans=1,0] [--catch=2: the boats land that many times as much, so that there is something left over]
const QA := preload("res://tests/qa/qa.gd")


func run(m) -> void:
	var f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	m.get_viewport().disable_3d = true
	for i in 6:
		await m.get_tree().process_frame
	var times := int(QA.arg("catch", "1"))
	if times > 1:
		Trades.cfg.trades.fishing.feeds = int(Trades.cfg.trades.fishing.feeds) * times
		var C: Dictionary = Trades.cfg.trades.fishing.fleet["catch"]
		for boat in C:
			C[boat].fish = int(C[boat].fish) * times
		f.refresh(false)
	for d in int(QA.arg("days", "8")):
		print("Shots: day %d at %d ms" % [d, Time.get_ticks_msec()])
		var d0 := Coin.rent_days
		while Coin.rent_days == d0:
			f._play_tick(float(Coin.cfg.rent.every_seconds) / 60.0)
	Growth.speed = "paused"
	for sp in QA.arg("spans", "1").split(","):
		for g in QA.arg("goods", "fish").split(","):
			f.game_ui.production.span = int(sp)
			f.game_ui.production.open(g)
			for i in 6:
				await m.get_tree().process_frame
			await RenderingServer.frame_post_draw
			m.get_viewport().get_texture().get_image().save_jpg("%s-%s-%s.jpg" % [QA.arg("shot", "/tmp/spoiled"), g, sp], 0.92)
	print("Shots: done")
	m.get_tree().quit()
