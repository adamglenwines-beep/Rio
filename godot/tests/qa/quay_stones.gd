extends "res://tests/qa/harbour_sites.gd"
## K-quay (26 Dec 2026): a quay going up stone by stone, in the real game.
## Pictures: --out=<dir> [--at=0.1,0.3,0.5,0.75,1] [--quay=curve|long|short] [--views=main,low] [--old] [--hour=10]
## Film: --out=<dir> --layfilm=<seconds> [--from=0 --to=1] with --fixed-fps
## Times, no window needed: --laytime=<turns>: what one drawing of a 90 m quay costs, the old way in ten steps and stone by stone.
## Check: --laycheck: does it follow the rules' number, stop when nothing comes, go on after a save and a load, and go away with the quay?

const SHAPES := {
	"curve": [Vector2(103, 4), Vector2(107, 14), Vector2(106, 25), Vector2(101, 35)],
	"short": [Vector2(103.5, 6), Vector2(106, 14)],
}
var VIEW := {"main": [Vector2(103, 19), 62.0, -30.0, 44.0], "low": [Vector2(105.5, 14), 100.0, -16.0, 19.0], "film": [Vector2(104, 18), 78.0, -24.0, 27.0], "back": [Vector2(103, 17), -70.0, -32.0, 34.0]}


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
	if QA.has("laycheck"):
		await _laycheck()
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
	if QA.arg("quay") in ["long", "beside"]:
		s = _other(s, QA.arg("quay"))
	if QA.arg("layfilm") != "":
		await _film(s)
		return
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
		if s.has("site"):
			f.harbour_sites().say(_root_of(s), s)
		for i in 80:
			f.harbour_sites().look()
		await _frames(3)
		m._set_time(float(m.time_h) + 0.011)
		QA.prep(m, float(QA.arg("hour", "10")))
		await _frames(2)
		m.get_viewport().disable_3d = QA.has("dry")
		for v in QA.arg("views", "main,low").split(","):
			var V: Array = VIEW[v]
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


## In place of the quay of the save: the longest there is room for, or a short one with a boat ramp and a pier as near as the game lets them stand.
func _other(s: Dictionary, name: String) -> Dictionary:
	f.remove_service(s.at, s)
	var pts: Array = SHAPES.short
	var P: Dictionary = _longest() if name == "long" else f.quays().look(pts, [])
	var n := _of(P)
	f.services.append(n)
	if name == "beside":
		Towns.book(0).purse = 9000
		_stock(900, 900)
		for kind in ["slipway", "pier"]:
			var got := false
			for d in range(3, 30):
				for x in [104.0, 102.0, 100.0, 106.0, 98.0]:
					var at := Vector2(x, 6.0 - d if kind == "pier" else 14.0 + d)
					BoatRamp.done_at_once()                                    # N11: a ramp takes a day to build: not here
					if not got and kind == "slipway" and f.place_service(kind, at, false, true) == "":
						f.place_service(kind, at, false)
						got = true
					elif not got and kind == "pier":
						var L: Dictionary = f.pier_plan(at, at + Vector2(11, 0))
						if str(L.why) == "":
							got = f.place_pier(L) == ""
			print("Beside it: %s %s" % [kind, str(got)])
	var mid := (P.pts[0] as Vector2).lerp(P.pts[-1], 0.5)
	var r := clampf(Quay.length(P.pts) * 0.9, 24.0, 70.0)
	VIEW = {"main": [mid, 62.0, -30.0, r * 1.5], "low": [mid, 100.0, -16.0, r], "back": [mid, -70.0, -32.0, r]}
	return n


func _of(P: Dictionary) -> Dictionary:
	var fr: Array = f.quays().front(P.poly, P.pts, P.turns)
	var far := 0.0
	for q in P.poly:
		far = maxf(far, (fr[0] as Vector2).distance_to(q))
	return {"kind": "quay", "at": fr[0], "y": 0.0, "y_deck": f.quays().deck(), "dir": fr[1], "pts": P.pts, "turns": P.turns, "poly": P.poly, "far": far, "area": P.area, "town": 0,
		"site": HarbourSite.begin(Quay.cost(P.area))}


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
	var s := _of(P)
	print("LayTime: a quay of %.0f m, %.0f m2, from %s to %s" % [Quay.length(P.pts), P.area, str(P.pts[0]), str(P.pts[-1])])
	var hold := Node3D.new()
	f.add_child(hold)
	var old := []
	var new := []
	var frame := []
	var rows := []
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
		while (got[0] as QuayLaying).left:
			rows.append(_ms(func(): (got[0] as QuayLaying).more(float(QuayLaying.cfg.each_frame_ms))))
		var things := QuayLaying.turned(hold)
		frame.append(_ms(func():
			for i in 1000:
				(got[0] as QuayLaying).go(i * 0.001, 0.0, 1.0, 0.002, things)))
		if t == 0:
			for mi in hold.find_children("*", "MultiMeshInstance3D", true, false):
				if not str(mi.name).contains("Shadows"):
					n_stones += (mi as MultiMeshInstance3D).multimesh.instance_count
			print("LayTime: %d stones and pieces of rubble, %d things with a turn" % [n_stones, things.size()])
		for c in hold.get_children():
			c.free()
	print("LayTime: old way, one step: %s ms; all ten: %.0f ms" % [_mid(old), _sum(old) / turns])
	print("LayTime: its paving and fill are made in %d pictures, the slowest %.1f ms, all %.0f ms" % [rows.size() / turns, rows.max(), _sum(rows) / turns])
	print("LayTime: stone by stone, made once: %s ms; the finished quay at the end: %s ms; each frame: %.1f us" % [_mid(new), _mid(last), float(_mid(frame))])


var n_stones := 0
func _sum(a: Array) -> float:
	return a.reduce(func(x, y): return x + y, 0.0)


func _mid(a: Array) -> String:
	a.sort()
	return "%.1f" % a[a.size() / 2]


## --layfilm=<seconds> --from= --to= --view= --out=<dir>: it goes up from one share of the work to another in that time (at normal speed), a picture a frame.
func _film(s: Dictionary) -> void:
	var from := float(QA.arg("from", "0"))
	var to := float(QA.arg("to", "1"))
	var secs := float(QA.arg("layfilm"))
	s.site.stone = int(s.site.price.stone)
	f._site_done(s)
	s.laying = {"was": from, "t0": HarbourSite.now(), "secs": secs * (1.0 - from) / (to - from), "far_end": false}
	f.sync_pads()
	f.refresh(false)
	f.finish_steps()
	for i in 200:
		f.harbour_sites().look()
	await _frames(3)
	QA.prep(m, float(QA.arg("hour", "10")))
	var V: Array = VIEW[QA.arg("view", "main")]
	QA.look(m, Vector3(V[0].x, 0.0, V[0].y), V[1], V[2], V[3])
	await _frames(20)
	m.get_viewport().disable_3d = QA.has("dry")
	await QA.snap(m, "", 4)
	Growth.speed = "slow"
	s.laying.t0 = HarbourSite.now()
	DirAccess.make_dir_recursive_absolute(QA.arg("out"))
	var n := 0
	while HarbourSite.now() < float(s.laying.t0) + secs + 1.0:
		await m.get_tree().process_frame
		await RenderingServer.frame_post_draw
		if not QA.has("dry"):
			m.get_viewport().get_texture().get_image().save_jpg("%s/%s-%04d.jpg" % [QA.arg("out"), QA.arg("name", "f"), n], 0.93)
		n += 1
		if n % 20 == 0:
			print("Film: %d pictures, %.3f laid" % [n, HarbourSite.laid(s)[0]])
	print("Film: %d pictures" % n)
	m.get_tree().quit()


## Every stone that is drawn under a node, as [where, its colour], in a fixed order; and the turns they have.
func _stones_of(root: Node) -> Array:
	var out := []
	for mi in root.find_children("*", "MultiMeshInstance3D", true, false):
		var up := mi.get_parent()
		while up != root and str(up.name) != "Rubble":
			up = up.get_parent()
		if str(up.name) == "Rubble" or (mi as MultiMeshInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		var mm: MultiMesh = mi.multimesh
		if not mm.use_custom_data:
			continue
		for i in mm.instance_count:
			var at: Transform3D = mm.get_instance_transform(i)
			out.append(var_to_str(Transform3D(at.basis, at.origin + (mi as Node3D).position)).md5_text() + str(mm.get_instance_color(i)))
	out.sort()
	return out


func _boats_at(s: Dictionary) -> int:
	var ids: Array = f.quays().hosts(s).map(func(h): return str(h.id))
	var n := 0
	for k in f.moorings().spots:
		var id = f.moorings().spots[k].get("id")
		n += int(id is Dictionary and str(id.get("host", "")) in ids)
	return n


func _root_of(s: Dictionary) -> Node3D:
	for c in f.services_node.get_children():
		if c.has_meta("svc_at") and c.get_meta("svc_at") == s.at and str(c.get_meta("svc_kind")) == "quay" and not c.is_queued_for_deletion():
			return c
	return null


func _laid_of(s: Dictionary) -> float:
	return float(HarbourSite.laid(s)[0])


func _a_day(s: Dictionary, stone: int) -> void:
	Coin.clock = 0.0
	Records.today += 1
	_stock(stone, 0)
	f.harbour_sites_day()
	f.refresh(false)
	f.finish_steps()


func _laycheck() -> void:
	m.get_viewport().disable_3d = true
	var s := _one("quay")
	if not loading.is_empty():                                  # the second half: after a save and a load
		var was := loading
		loading = {}
		checks = int(was.checks)
		bad = int(was.bad)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path(SLOT)))
		await _after_load(s, was)
		return
	Growth.speed = "paused"
	var all := int(s.site.price.stone)
	check(_laid_of(s) == 0.0 and _root_of(s).get_node_or_null("Built") == null, "nothing in: nothing is laid and the ground is as it was")
	Levelling.pads = []
	f.sync_pads()
	check(Levelling.pads.filter(func(p): return p.has("begun")).is_empty(), "nothing in: nothing is dug")
	_a_day(s, 8)
	check(int(s.site.stone) == 8 and _laid_of(s) < 0.001, "8 stone came at dawn: laid at dawn: %.3f" % _laid_of(s))
	check(not Levelling.pads.filter(func(p): return p.has("begun")).is_empty(), "with the first stone its bed is dug")
	var lay: QuayLaying = f.quays()._laying[s.at][2]
	check(lay.left, "its paving waits")
	var n := 0
	while lay.left and n < 500:
		await _frames(1)
		n += 1
	check(not lay.left and n > 1, "and is made in %d pictures" % n)
	check(_root_of(s).find_children("Paving*", "MeshInstance3D", true, false).size() == 1 and _root_of(s).find_children("Fill*", "MeshInstance3D", true, false).size() == 1, "in the scene once")
	var before := -1.0
	var day := float(Coin.cfg.rent.every_seconds)               # (a day as the game has it, 720 s, and its daylight)
	var dusk := day * float(Coin.cfg.day.night_from)
	var at_noon := 0.0
	for t in range(0, int(day), 20):
		Coin.clock = t
		await _frames(1)
		check(_laid_of(s) >= before and _laid_of(s) <= HarbourSite.share(s.site) + 0.0001, "at %d s: %.3f laid, %.3f brought" % [t, _laid_of(s), HarbourSite.share(s.site)])
		before = _laid_of(s)
		if t == int(dusk * 0.5 / 20.0) * 20:
			at_noon = before
		if t < dusk * 0.9:
			check(_laid_of(s) < 8.0 / all - 0.0001, "and the work still goes on")
		elif t >= dusk:
			check(absf(_laid_of(s) - 8.0 / all) < 0.0001, "and all that came is laid at dusk")
	check(absf(before - 8.0 / all) < 0.0001, "by the evening what came is laid (%.3f of %.3f)" % [before, 8.0 / all])
	check(at_noon > 0.45 * before and at_noon < 0.6 * before, "about half of it by noon (%.3f)" % at_noon)
	_a_day(s, 0)
	Coin.clock = 100.0
	await _frames(1)
	check(absf(_laid_of(s) - 8.0 / all) < 0.0001 and absf(float(lay._now[0]) - 8.0 / all) < 0.01, "no stone came: the work stands still (%.3f)" % _laid_of(s))
	_a_day(s, 5)
	check(f.quays()._laying[s.at][2] == lay, "its stones are not made again")
	Coin.clock = HarbourSite.day_secs() * 0.5
	await _frames(1)
	check(absf(_laid_of(s) - (8.0 + 2.5) / all) < 0.0001, "at half the working day half of the 5 are laid (%.4f)" % _laid_of(s))
	_check_rubble(_root_of(s), s, "the curved one")
	var turns := _turns(_root_of(s))
	check(turns[0] >= 0.0 and turns[-1] <= 1.0, "every stone has its turn between 0 and 1 (%f to %f)" % [turns[0], turns[-1]])
	var tenths := []
	for k in 10:
		tenths.append(turns.bsearch((k + 1) * 0.1) - turns.bsearch(k * 0.1))
	print("Stones, slabs and edge stones laid in each tenth of the work: ", tenths)
	check(tenths.min() > 0, "something is laid in each tenth of the work")
	loading = {"checks": checks, "bad": bad, "laid": _laid_of(s), "site": var_to_str(s.site)}
	f.save_game(SLOT)
	f.load_game(SLOT)


## No loose stone of the fill comes through a wall: every corner of every one lies inside the outline.
func _check_rubble(root: Node, s: Dictionary, name: String) -> void:
	var ring := PackedVector2Array(s.poly)
	var n := 0
	var through := 0
	for heap in root.find_children("Rubble*", "Node3D", true, false):
		for mi in heap.find_children("*", "MultiMeshInstance3D", true, false):
			var mm: MultiMesh = mi.multimesh
			var box := mm.mesh.get_aabb()
			for i in (mm.instance_count if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY else 0):
				var at: Transform3D = mm.get_instance_transform(i)
				n += 1
				for k in 8:
					var c := at * box.get_endpoint(k) + (mi as Node3D).position
					if not Geometry2D.is_point_in_polygon(Vector2(c.x, c.z), ring):
						through += 1
						break
	check(n > 20 and through == 0, "%s: none of the %d loose stones in the fill comes through a wall (%d)" % [name, n, through])


func _turns(root: Node) -> Array:
	var turns := []
	for mi in root.find_children("*", "MultiMeshInstance3D", true, false):
		if mi.multimesh.use_custom_data and str(mi.get_parent().name) != "Rubble" and mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			for i in mi.multimesh.instance_count:
				turns.append(mi.multimesh.get_instance_custom_data(i).a)
	for mi in root.find_children("Paving*", "MeshInstance3D", true, false):
		var uv: PackedVector2Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
		for i in range(0, uv.size(), 6):
			turns.append(uv[i].x)
	turns.sort()
	return turns


func _after_load(s: Dictionary, was: Dictionary) -> void:
	Growth.speed = "paused"
	f.finish_steps()
	await _frames(2)
	check(var_to_str(s.site) == was.site and absf(_laid_of(s) - float(was.laid)) < 0.0001, "after a save and a load as much is laid: %.4f, %.4f" % [_laid_of(s), float(was.laid)])
	var lay: QuayLaying = f.quays()._laying[s.at][2]
	check(not lay.left, "and all of it is drawn at once")
	# the last load
	var all := int(s.site.price.stone)
	var end_of_day := float(Coin.cfg.rent.every_seconds) - 1.0
	Coin.clock = end_of_day
	var laid := _laid_of(s)
	_a_day(s, 60)
	if HarbourSite.is_one(s):
		laid = 0.0
		Coin.clock = end_of_day
		laid = _laid_of(s)
		_a_day(s, 60)
	check(not s.has("site") and s.has("laying"), "the last stone is there: it is a quay (%d of %d)" % [int(s.get("site", {}).get("stone", all)), all])
	check(absf(_laid_of(s) - laid) < 0.001 and HarbourSite.still_laid(s), "and the work goes on from where it was (%.3f, %.3f)" % [laid, _laid_of(s)])
	check(f.quays()._laying[s.at][2] == lay, "with the same stones")
	check(f.quays().standing().has(s), "the rules count it as finished")
	await _frames(1)
	var things := QuayLaying.turned(_root_of(s))
	check(things.any(func(q): return not q.visible), "its bollards are not there yet")
	var made := _stones_of(_root_of(s))
	Coin.clock = float(s.laying.secs) * 0.5
	await _frames(1)
	check(HarbourSite.still_laid(s), "half way")
	var there := _boats_at(s)
	Coin.clock = float(s.laying.secs) + 0.5
	await _frames(2)
	check(not HarbourSite.still_laid(s) and QuayLaying.turned(_root_of(s)).is_empty() and not f.quays()._laying.has(s.at), "all is laid: the finished quay stands there")
	check(there == 0, "no boat ties up while stones go in (%d)" % there)
	for i in 400:
		if _boats_at(s) > 0:
			break
		await _frames(1)
	check(_boats_at(s) > 0, "and boats come when it is done (%d)" % _boats_at(s))
	var end := _stones_of(_root_of(s))
	f.quays().forget()
	var plain := Node3D.new()
	f.add_child(plain)
	f.quays().draw(plain, s)
	check(end == _stones_of(plain) and end.size() > 100, "stone for stone the quay as it always was (%d)" % end.size())
	plain.free()
	var same := 0
	for q in made:
		same += int(end.has(q))
	print("Of %d stones seen going in, %d are the finished quay's very stones, in the same place and colour (the others: where its way to a lane opens)" % [made.size(), same])
	# taken away half way through
	s["laying"] = {"was": 0.0, "t0": HarbourSite.now(), "secs": 100.0, "far_end": false}
	Coin.clock += 40.0
	f.refresh(false)
	f.services_changed()
	f.finish_steps()
	await _frames(2)
	check(f.quays()._laying.has(s.at), "it is being laid again")
	check(f.remove_service(s.at, s), "it can be taken away half way: " + str(f.note))
	f.refresh(false)
	f.finish_steps()
	await _frames(3)
	check(_root_of(s) == null and f.harbour_sites()._work.is_empty() and not f.quays()._laying.has(s.at), "and nothing of it is left")
	# with all its stone in store
	s = await _place("curve", 100)
	check(not s.has("site") and s.has("laying") and absf(_laid_of(s)) < 0.01, "with all its stone in store the rules have it finished, and it is laid stone by stone")
	# other quays: a long one, a short one between a boat ramp and a pier
	for name in ["long", "beside"]:
		s = _other(s, name)
		f.sync_pads()
		var a := Node3D.new()
		f.add_child(a)
		var by: QuayLaying = f.quays().draw(a, s, true, true)
		by.more(INF)
		var all_turns := _turns(a)
		var b := Node3D.new()
		f.add_child(b)
		f.quays().draw(b, s, true)
		var one := _stones_of(a)
		check(one == _stones_of(b) and one.size() > 100, "%s (%.0f m, %.0f m2): %d stones, the very ones of the finished quay" % [name, Quay.length(s.pts), float(s.area), one.size()])
		check(all_turns[0] >= 0.0 and all_turns[-1] <= 1.0, "all of them have their turn (%.3f to %.3f)" % [all_turns[0], all_turns[-1]])
		_check_rubble(a, s, name)
		a.free()
		b.free()
	print("Stone by stone: %d checks, %d failed" % [checks, bad])
	m.get_tree().quit(0 if bad == 0 else 1)
