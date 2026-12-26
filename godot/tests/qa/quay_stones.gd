extends "res://tests/qa/harbour_sites.gd"
## K-quay (26 Dec 2026): a quay going up stone by stone, in the real game.
## Pictures: --out=<dir> [--at=0.1,0.3,0.5,0.75,1] [--quay=curve|long|short] [--views=main,low] [--old] [--hour=10] [--layway=A]
## Film: --out=<dir> --film=<seconds> [--from=0 --to=1] with --fixed-fps
## Times, no window needed: --laytime=<turns>: what one drawing of a 90 m quay costs, the old way in ten steps and stone by stone.
## Check: --laycheck: does it follow the rules' number, stop when nothing comes, go on after a save and a load, and go away with the quay?

const SHAPES := {
	"curve": [Vector2(103, 4), Vector2(107, 14), Vector2(106, 25), Vector2(101, 35)],
	"short": [Vector2(103.5, 6), Vector2(106, 14)],
}
const VIEWS := {"main": [Vector2(103, 19), 62.0, -30.0, 44.0], "low": [Vector2(105.5, 14), 100.0, -16.0, 19.0], "back": [Vector2(103, 17), -70.0, -32.0, 34.0]}


func run(main) -> void:
	m = main
	f = m.field
	st = Stories.new()
	st.m = m
	st.f = f
	Growth.speed = "slow"
	Play.ready()
	Play.cfg.arrivals.first_families = 200
	QuayLaying.ready()
	if QA.has("old"):
		QuayLaying.cfg.on = false
	await _stones()


func _place(name: String, stone: int) -> Dictionary:
	_stock(stone, 0)
	await _look(Vector2(103, 18))
	await _build("quay")
	for q in SHAPES[name]:
		await _click(q)
	print("Quay: ", str(f.note).replace("\n", " / "))
	await _key(KEY_ENTER)
	await _key(KEY_ESCAPE)
	return _one("quay")


## So much of it is laid, and no more is there.
func _at_share(s: Dictionary, x: float) -> void:
	if not s.has("site"):
		return
	s.site.stone = clampi(ceili(x * int(s.site.price.stone) - 0.001), 0, int(s.site.price.stone) - (1 if x < 1.0 else 0))
	s.site["was"] = x
	s.site["t0"] = HarbourSite.now()
	s.site.days = 3


func _stones() -> void:
	m.get_viewport().disable_3d = true
	Growth.speed = "slow"
	var s := _one("quay")                                       # (a town of an earlier run: --qasave=kq-curve)
	if s.is_empty():
		await st._town([LANE])
		f.plots.add_path(DOWN, false)
		f.refresh()
		f.finish_steps()
		await st._draw_quick(st._along(0, 24, 60, 1.0))
		f.zd_approve_all()
		f.set_tool("select")
		await st._until_homes(7)
		s = await _place(QA.arg("quay", "curve"), 0)
		f.save_game("kq-" + QA.arg("quay", "curve"))
	m.fader.instant = true
	m.sun_follows = false
	m._set_time(float(QA.arg("hour", "10")))
	if s.is_empty():
		print("No quay: ", f.note)
		m.get_tree().quit(1)
		return
	Growth.speed = "paused"
	Coin.clock = 60.0
	for x in QA.arg("at", "0.08,0.28,0.5,0.75,1").split(","):
		_at_share(s, float(x))
		if float(x) >= 1.0:
			f._site_done(s)
			s.erase("laying")
		var t := Time.get_ticks_usec()
		f.sync_pads()
		f.refresh(false)
		f.finish_steps()
		print("Share %s: drawn in %.1f ms" % [x, (Time.get_ticks_usec() - t) / 1000.0])
		await _frames(3)
		m._set_time(float(m.time_h) + 0.011)
		QA.prep(m, float(QA.arg("hour", "10")))
		await _frames(2)
		m.get_viewport().disable_3d = QA.has("dry")
		for v in QA.arg("views", "main,low").split(","):
			var V: Array = VIEWS[v]
			QA.look(m, Vector3(V[0].x, 0.0, V[0].y), V[1], V[2], V[3])
			await _frames(2)
			await QA.snap(m, "%s/%s-%s.jpg" % [QA.arg("out", "/tmp"), v, x], 4)
			print("  things drawn: %d" % RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		m.get_viewport().disable_3d = true
	m.get_tree().quit()
