extends RefCounted
## O7: what a day costs: the same saved town, played for some days in the game's small steps; the time of the steps, and the longest of them. Runs on v1.477 too.
##   --qasave=late [--days=4] [--catch=3] [--salt=200]
const QA := preload("res://tests/qa/qa.gd")


func run(m) -> void:
	var f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	for i in 6:
		await m.get_tree().process_frame
	var times := int(QA.arg("catch", "3"))
	Trades.cfg.trades.fishing.feeds = int(Trades.cfg.trades.fishing.feeds) * times
	var C: Dictionary = Trades.cfg.trades.fishing.fleet["catch"]
	for boat in C:
		C[boat].fish = int(C[boat].fish) * times
	Towns.book(Towns.active).stock["salt"] = int(QA.arg("salt", "200"))
	f.refresh(false)
	for d in int(QA.arg("days", "4")):
		var took: Array[int] = []
		var d0 := Coin.rent_days
		while Coin.rent_days == d0:
			var t := Time.get_ticks_usec()
			f._play_tick(float(Coin.cfg.rent.every_seconds) / 960.0)
			took.append(Time.get_ticks_usec() - t)
		took.sort()
		var all := 0
		for x in took:
			all += x
		print("Time: day %d: %d steps, %.1f ms in all, half under %.3f ms, 99 in 100 under %.2f ms, longest %.1f ms" % [d, took.size(), all / 1000.0, took[took.size() / 2] / 1000.0, took[took.size() * 99 / 100] / 1000.0, took[-1] / 1000.0])
	print("Time: done")
	m.get_tree().quit()
