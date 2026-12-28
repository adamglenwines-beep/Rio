extends RefCounted
## Y12 (26 Dec 2026): the hover panel of the coin on the top bar, after two days have gone by. --out=<folder>. Lines "COIN": what it says, and whether the sums add up.
const QA := preload("res://tests/qa/qa.gd")

func run(m) -> void:
	var f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	Growth.speed = "fastest"
	m.get_viewport().disable_3d = true
	var from: int = Records.today
	for i in 9000:
		await m.get_tree().process_frame
		if Records.today >= from + 2:
			break
	Growth.speed = "paused"
	var F: Dictionary = f.bar_facts(Towns.active)
	var all := 0
	for q in F.coin.sums:
		all += int(q.n)
	print("COIN day %d change %d, the sums %d: %s" % [Records.today, F.coin.change, all, "PASS" if all == int(F.coin.change) else "FAIL"])
	for l in f.game_ui.bar_lines("coin"):
		print("COIN   ", l.text)
	m.get_viewport().disable_3d = false
	var ui = f.game_ui
	ui.hover_pin = true
	ui._hover_id = "coin"
	for i in 8:
		await m.get_tree().process_frame
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_jpg(QA.arg("out", "/tmp") + "/coin.jpg", 0.92)
	print("COIN done")
	m.get_tree().quit()
