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
	if QA.arg("laytime") != "":
		_laytime(int(QA.arg("laytime")))
		m.get_tree().quit()
		return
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


## A quay as long as may be, along the shore south or north of the town: the first line that will do.
func _longest() -> Dictionary:
	var best := {}
	for x0 in [98.0, 101.0, 104.0, 107.0, 95.0]:
		for z0 in range(-160, 160, 8):
			var pts := []
			for k in 13:                                        # follow the shore: at each step out from the land to a metre and a half of water
				var z := z0 + k * 7.0
				var x: float = x0 - 40.0
				while x < x0 + 60.0 and PlotField.height_raw(x, z) > -1.0:
					x += 0.5
				pts.append(Vector2(x, z))
			var n := pts.size()
			while n > 3 and Quay.length(pts.slice(0, n)) > 89.0:
				n -= 1
			var turns := range(1, n - 1)
			var P: Dictionary = f.quays().look(pts.slice(0, n), turns)
			if str(P.get("why", "?")) == "" and Quay.length(P.pts) > Quay.length(best.get("pts", [])):
				best = P
				if Quay.length(P.pts) > 84.0:
					return P
	return best


func _ms(what: Callable) -> float:
	var t := Time.get_ticks_usec()
	what.call()
	return (Time.get_ticks_usec() - t) / 1000.0


func _laytime(turns: int) -> void:
	var P := _longest()
	if P.is_empty():
		print("LayTime: no place for a long quay")
		return
	var Q = f.quays()
	var fr: Array = Q.front(P.poly, P.pts, P.turns)
	var far := 0.0
	for q in P.poly:
		far = maxf(far, (fr[0] as Vector2).distance_to(q))
	var s := {"kind": "quay", "at": fr[0], "y": 0.0, "y_deck": Q.deck(), "dir": fr[1], "pts": P.pts, "turns": P.turns, "poly": P.poly, "far": far, "area": P.area, "town": 0,
		"site": HarbourSite.begin(Quay.cost(P.area))}
	print("LayTime: a quay of %.0f m, %.0f m2, from %s to %s" % [Quay.length(P.pts), P.area, str(P.pts[0]), str(P.pts[-1])])
	var hold := Node3D.new()
	f.add_child(hold)
	var old := []
	var new := []
	var frame := []
	var last := []
	for t in turns:
		Q.forget()
		for k in range(1, 11):
			var p := s.duplicate()
			p.merge(HarbourSite.cut_quay(s, k * 0.1), true)
			old.append(_ms(func(): Q.draw(hold, p, true)))
		Q.forget()
		last.append(_ms(func(): Q.draw(hold, s, true)))
		Q.forget()
		for c in hold.get_children():
			c.free()
		var got := []
		new.append(_ms(func(): got.append(Q.draw(hold, s, true, true))))
		var things := QuayLaying.turned(hold)
		frame.append(_ms(func():
			for i in 1000:
				(got[0] as QuayLaying).go(i * 0.001, 1.0, 0.002, things)))
		if t == 0:
			for mi in hold.find_children("*", "MultiMeshInstance3D", true, false):
				if not str(mi.name).contains("Shadows"):
					n_stones += (mi as MultiMeshInstance3D).multimesh.instance_count
			print("LayTime: %d stones and pieces of rubble, %d things with a turn" % [n_stones, things.size()])
		for c in hold.get_children():
			c.free()
	print("LayTime: old way, one step: %s ms; all ten: %.0f ms" % [_mid(old), _sum(old) / turns])
	print("LayTime: stone by stone, made once: %s ms; the finished quay at the end: %s ms; each frame: %.1f us" % [_mid(new), _mid(last), float(_mid(frame))])


var n_stones := 0
func _sum(a: Array) -> float:
	return a.reduce(func(x, y): return x + y, 0.0)


func _mid(a: Array) -> String:
	a.sort()
	return "%.1f" % a[a.size() / 2]
