extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
const Stories := preload("res://tests/qa/stories.gd")
## Plots, checks and cliffs run, W1: a quay, a pier and a breakwater begun with too little stone and wood, with the real mouse and keys, in a
## new town with families; then its days go by until they are finished. Does nothing work before, and all of it after? Is what was put in
## what they cost? What do the tools and the cards say? A save and a load in the middle, and one taken away unfinished. It starts a new
## game, so it needs no save; it needs a window, as real clicks do:
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility \
##     --resolution 1600x900 -- --play --plotdraw --askplots --qa=res://tests/qa/harbour_sites.gd
## Prints what failed, then "Begun with too little: N checks, M failed" (about a minute). --sitesay: each day, and every word it reads.
## Pictures instead, of each of the three with nothing in yet, at about a third, two thirds and finished, with the card: --out=<dir> (--hour=11.5 --frames=6; --nocard; --dry: only to see that it runs)
## Is a day slower with sites (a saved game, no window)? --sitetime=<days> --qasave=<slot>, with and without --sites

const LANE := [Vector2(72, -58), Vector2(86, -58), Vector2(93, -46), Vector2(95, -28), Vector2(92, -8), Vector2(92, 12)]
const DOWN := [Vector2(92, 12), Vector2(94, 23), Vector2(97.6, 32)]                  # a lane down to the quay, without steps
const CURVE := [Vector2(103, 4), Vector2(107, 14), Vector2(106, 25), Vector2(101, 35)]
const WALL := [Vector2(102.6, -40), Vector2(111, -41), Vector2(113, -27)]
const SLOT := "begun-harbour"

static var loading := {}               # what the script wants to know once the game is loaded (loading starts it again)

var m
var f
var st                                  # stories.gd: a town, its plots, its days
var checks := 0
var bad := 0
var say := false


func run(main) -> void:
	m = main
	f = m.field
	st = Stories.new()
	st.m = m
	st.f = f
	say = QA.has("sitesay")
	if QA.arg("sitetime") != "":
		_times()
		return
	Growth.speed = "slow"
	Play.ready()
	Play.cfg.arrivals.first_families = 200
	if QA.arg("out") != "":
		await _pictures()
		return
	m.get_viewport().disable_3d = true                          # (the clicks work without the picture, which takes seconds a frame here)
	var was := loading
	loading = {}
	if was.is_empty():
		await _town()
		await _begin_three()
		await _one_more()
		await _days_go_by(3)
		loading = {"checks": checks, "bad": bad, "stands": _stands()}
		f.save_game(SLOT)
		f.load_game(SLOT)
		return
	checks = int(was.checks)
	bad = int(was.bad)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path(SLOT)))
	check(_stands() == was.stands, "what is being built is not the same after a save and a load:\n%s\n%s" % [was.stands, _stands()])
	await _to_the_end()
	await _upgrades_first()
	print("Begun with too little: %d checks, %d failed" % [checks, bad])
	m.get_tree().quit(0 if bad == 0 else 1)


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		bad += 1
		print("FAILED: %s (the game says: %s)" % [what, str(f.note).replace("\n", " / ")])


func _frames(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


## A town with a lane by the water and some families, who can carry.
func _town() -> void:
	await st._town([LANE])
	f.plots.add_path(DOWN, false)
	f.refresh()
	f.finish_steps()
	if m.get_viewport().disable_3d:
		await st._draw(st._along(0, 24, 60, 1.0))
		await st._round("Zone_hammer_all")
	else:
		await st._draw_quick(st._along(0, 24, 60, 1.0))
		for z in PlotDraw.zones:
			f.zd_approve(z)
	f.set_tool("select")
	for fail in st.fails:
		check(false, fail)
	await st._until_homes(6)
	check(st._homes().size() >= 4, "only %d homes" % st._homes().size())


func _stock(stone: int, wood: int) -> void:
	Towns.book(0).stock["stone"] = stone
	Towns.book(0).stock["wood"] = wood
	Towns.book(0).erase("quarry")
	Origins.settle_book(Towns.book(0))


func _look(q: Vector2, dist := 60.0) -> void:
	await m.play("play_test")._in_look(q, dist, maxf(0.0, -PlotField.height(q.x, q.y)))


func _at(q: Vector2) -> Vector2:
	return m.get_viewport().get_camera_3d().unproject_position(Vector3(q.x, maxf(PlotField.height(q.x, q.y), 0.0), q.y))


func _click(q: Vector2) -> void:
	await m.play("play_test")._in_click(_at(q))


func _move(q: Vector2) -> void:
	await m.play("play_test")._in_move(_at(q))
	OS.delay_msec(150)
	await m.play("play_test")._in_move(_at(q) + Vector2(1, 0))
	await _frames(2)


func _key(k: int) -> void:
	await m.play("play_test")._in_key(k)


func _build(kind: String) -> void:
	var why: String = await m.play("play_test")._in_build(kind)
	check(why == "", "Build, then the card of a %s: %s" % [kind, why])


func _one(kind: String) -> Dictionary:
	for s in f.services:
		if str(s.kind) == kind:
			return s
	return {}


## All that is placed in the harbour, with what was put in.
func _stands() -> String:
	return JSON.stringify(f.services.filter(func(s): return str(s.kind) in ["quay", "pier", "breakwall"]).map(func(s): return [s.kind, s.at, s.get("pts"), s.get("n"), s.get("site")]), "", true)


## The colour of the outline that is drawn now.
func _drawn() -> Color:
	var mesh: Mesh = f.preview_mi.mesh
	return mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR][0] if mesh and mesh.get_surface_count() > 0 else Color.BLACK


func _amber() -> bool:
	return _has_colour(HarbourSite.colour())


func _has_colour(want: Color) -> bool:
	var mesh: Mesh = f.preview_mi.mesh
	if mesh == null:
		return false
	for i in mesh.get_surface_count():
		var cs = mesh.surface_get_arrays(i)[Mesh.ARRAY_COLOR]
		if cs != null and Array(cs).any(func(c): return absf(c.r - want.r) + absf(c.g - want.g) + absf(c.b - want.b) < 0.03):
			return true
	return false


## A pier from the shore beside the wall: the first way out that is free.
func _pier_line() -> Array:
	for z in [-16.0, -14.0, -12.0, -10.0, -8.0, -6.0, -18.0]:
		for x in [104.0, 102.0, 106.0, 100.0]:
			var P: Dictionary = f.pier_plan(Vector2(x, z), Vector2(x + 11.0, z))
			if str(P.why) == "":
				return [P.at, (P.at as Vector2) + (P.dir as Vector2) * float(P.len)]
	return []


func _begin_three() -> void:
	var b := Towns.book(0)
	# the quay
	_stock(10, 9)
	await _look(Vector2(103, 18))
	await _build("quay")
	for q in CURVE:
		await _click(q)
	var Q = f.quays()
	var words := "You can start it: the rest is carried here as the town gets it."
	check(str(Q.plan.get("why", "?")) == "" and f.note.contains("Needs %d stone" % int(Quay.cost(Q.plan.area).stone)) and f.note.contains("has 10.") and f.note.contains(words), "the quay's words when stone is short")
	if say:
		print("  quay, drawing: ", f.note)
	check(_amber(), "its outline has the colour of 'may be begun'")
	b.purse = 3
	await _key(KEY_ENTER)
	check(_one("quay").is_empty() and str(f.note).contains("coin"), "without its coin it is not begun")
	b.purse = 5000
	check(Q.pts.size() == 4, "and the line that was drawn stays")
	var want: Dictionary = Quay.cost(Q.plan.area)
	await _key(KEY_ENTER)
	await _frames(4)
	var s := _one("quay")
	check(HarbourSite.is_one(s) and s.site.price == {"stone": int(want.stone), "wood": 0, "coin": int(want.coin)}, "Enter begins it")
	if not HarbourSite.is_one(s):
		return
	check(int(b.purse) == 5000 - int(want.coin), "its coin is paid at once")
	check(int(b.stock.stone) + int(s.site.stone) + HarbourSite.on_way(s.site, "stone") == 10 and int(s.site.stone) <= 10, "what the town can spare is set aside for it (%d of 10)" % HarbourSite.on_way(s.site, "stone"))
	check(str(f.note).begins_with("Marked out the quay"), "and it says so")
	if say:
		print("  quay, begun: ", f.note, "  houses want ", f.houses_want(0))
	await _key(KEY_ESCAPE)
	# the pier
	_stock(3, 4)
	var L := _pier_line()
	check(not L.is_empty(), "there is room for a pier")
	if L.is_empty():
		return
	await _look((L[0] + L[1]) * 0.5)
	await _build("pier")
	await _click(L[0])
	await _move(L[1])
	check(f.note.contains(words) and f.note.contains(" wood") and _amber(), "the pier's words and colour when wood and stone are short")
	if say:
		print("  pier, drawing: ", f.note)
	await _click(L[1])
	await _frames(4)
	var p := _one("pier")
	check(HarbourSite.is_one(p) and int(p.site.price.wood) > 0 and int(p.site.price.stone) > 0, "the second click begins it")
	check(str(f.note).begins_with("Marked out the pier"), "and it says so")
	if say:
		print("  pier, begun: ", f.note)
	await _key(KEY_ESCAPE)
	# the breakwater
	_stock(5, 5)
	await _look(Vector2(106, -34))
	await _build("breakwall")
	for q in WALL:
		await _click(q)
	check(f.wall_pts.size() == 3 and f.wall_why == "" and f.note.contains(words) and _amber(), "the breakwater's words and colour when stone is short")
	if say:
		print("  breakwater, drawing: ", f.note)
	await _key(KEY_ENTER)
	await _frames(4)
	check(HarbourSite.is_one(_one("breakwall")), "Enter begins it")
	if say:
		print("  breakwater, begun: ", f.note)
	await _key(KEY_ESCAPE)
	_grows()
	_nothing_works()


## Each tenth of its materials: more of it stands, fewer stakes are left, and what waits lies on dry ground.
func _grows() -> void:
	for kind in ["quay", "pier", "breakwall"]:
		var s: Dictionary = _one(kind).duplicate(true)
		if not s.has("site"):
			continue
		var built := []
		var ropes := []
		for t in 11:
			for g in HarbourSite.GOODS:
				s.site[g] = ceili(int(s.site.price[g]) * t * 0.1)
			if HarbourSiteView.by_stones(s):                    # (K-quay: all that came is laid)
				s.site["was"] = HarbourSite.share(s.site)
			var root := Node3D.new()
			f.add_child(root)
			f.harbour_sites().draw(root, s)
			var b := root.get_node_or_null("Built")
			var faces := 0
			for mi in (b.find_children("*", "MeshInstance3D", true, false) if b else []):
				faces += (mi.mesh as Mesh).get_faces().size() / 3
			if HarbourSiteView.by_stones(s) and b:              # (K-quay: all of it is there and what is not laid yet is not drawn: count what is)
				faces = 0
				for mi in b.find_children("*", "MultiMeshInstance3D", true, false):
					for i in mi.multimesh.instance_count:
						faces += int(mi.multimesh.get_instance_custom_data(i).a <= float(HarbourSite.laid(s)[0]))
			built.append(faces)
			var marked := root.get_node_or_null("Marked") as MeshInstance3D
			ropes.append((marked.mesh as Mesh).get_faces().size() / 3 if marked else 0)
			root.free()
		check(built[0] == 0 and built[1] >= 0 and built[-1] > 0, "a %s has nothing standing at first" % kind)
		check(range(1, 11).all(func(i): return built[i] >= built[i - 1] * 0.9) and built[10] > built[3], "a %s grows: %s" % [kind, str(built)])
		check(ropes[0] > ropes[10] and ropes[0] >= 4, "and less of it is marked out: %s" % str(ropes))
		var at: Array = f.harbour_sites().spots(s, 2)
		check(at.size() == 2 and at.all(func(q): return PlotField.height(q.x, q.y) > 0.2), "there is dry ground for its heaps: %s" % str(at))
		if say:
			print("  %s: triangles %s, rope %s, heaps at %s" % [kind, str(built), str(ropes), str(at)])


## Nothing can be placed so that the finished quay would lie over it: wherever the game would let one stand by its shore, it is off its outline.
func _nothing_on_it(q: Dictionary) -> void:
	var o := HarbourSiteView.outline(q)
	var b := Towns.book(0)
	var had := [b.stock.stone, b.stock.wood, b.purse]
	b.stock.stone = 900
	b.stock.wood = 900
	b.purse = 9000
	var on := 0
	var free := 0
	var why := {}
	for kind in ["dock", "slipway", "boatyard", "salting_house", "wood_store", "shrine", "mill", "lime_kiln"]:
		for z in range(-6, 48, 3):
			for x in [98.0, 101.0, 104.0, 107.0]:
				var at := Vector2(x, z)
				var no: String = f.place_service(kind, at, false, true)
				if no != "":
					why[no] = int(why.get(no, 0)) + 1
					continue
				free += 1
				var where: Vector2 = f.dry_at
				var its := [where]
				if kind in ["dock", "slipway", "boatyard"]:
					var d: Vector2 = f.shore_snap(at).dir
					for k in range(1, 7):
						its.append(where + d * k)
				if its.any(func(v): return Geometry2D.is_point_in_polygon(v, o)):
					on += 1
	b.stock.stone = had[0]
	b.stock.wood = had[1]
	b.purse = had[2]
	check(on == 0 and free > 5, "nothing goes on a quay still being built (%d of %d that may stand would)" % [on, free])
	check(why.has(str(HarbourSite.cfg.words.busy) % "quay") and why.has(str(HarbourSite.cfg.words.under) % "quay"), "and it says why")
	check(str(f.piazzetta_plan(PackedVector2Array([Vector2(99, 8), Vector2(103, 8), Vector2(103, 14), Vector2(99, 14)])).why) != "", "no piazzetta either")
	if say:
		print("  on the begun quay: ", why)


## One begun is no quay, pier or breakwater yet; but it holds its place, and boats keep off it.
func _nothing_works() -> void:
	var q := _one("quay")
	var p := _one("pier")
	var w := _one("breakwall")
	if q.has("site") and p.has("site"):
		f.moorings().refresh()
		var lie: Dictionary = f.moorings().spots
		check(lie.values().all(func(o): return str(o.get("how")) != "deck"), "no boat ties up at them")
		if say:
			print("  boats: ", lie.keys().map(func(k): return [k, lie[k].get("how"), lie[k].get("at"), Quay.away(q.poly, lie[k].get("at", Vector2.ZERO))]))
	if q.has("site"):
		check(f.quays().standing().is_empty() and f.quays().at(Vector2(103.5, 12)).is_empty(), "nobody and nothing finds a quay there")
		check(str(f.pier_plan(Vector2(107, 18), Vector2(124, 20)).why) == str(HarbourSite.cfg.words.busy) % "quay", "no pier starts from it: '%s'" % f.pier_plan(Vector2(107, 18), Vector2(124, 20)).why)
		check(f.wall_start(Vector2(107.2, 24.3)) == null, "no breakwater does")
		check(f.quays().not_here(Vector2(103, 4)) != "", "no other quay does")
		check(f.in_sea_block(Vector2(106.5, 14)), "but boats keep off it")
		_nothing_on_it(q)
	if p.has("site"):
		var mid: Vector2 = (p.at as Vector2) + (p.dir as Vector2) * 6.0
		var side: Vector2 = (p.dir as Vector2).orthogonal()
		check(str(f.pier_plan(mid, mid + side * 9.0).why) == str(HarbourSite.cfg.words.busy) % "pier", "no branch starts from it: '%s'" % f.pier_plan(mid, mid + side * 9.0).why)
		check(f.in_sea_block(mid), "but boats keep off it")
		check(f.wall_check([(p.at as Vector2) - side * 3.0 + (p.dir as Vector2) * 5.0, mid + side * 5.0]) != "", "and no breakwater goes through it")
	if w.has("site"):
		check(f.breakwalls().all().is_empty(), "nobody walks out on the breakwater")
		check(f.wall_start(WALL[2]) == null, "no other goes on from its end")
		check(not Mooring.within(f._calm_walls(), Vector2(111, -41)) and f._calm_segs.is_empty(), "it calms no water")
		check(f.in_sea_block(Vector2(112, -34)), "but boats keep off it")


func _all_work() -> void:
	check(f.quays().standing().size() == 1 and not f.quays().at(Vector2(103.5, 12)).is_empty(), "the quay is a quay")
	check(str(f.pier_plan(Vector2(107, 18), Vector2(124, 20)).why) == "", "a pier can start from it: '%s'" % f.pier_plan(Vector2(107, 18), Vector2(124, 20)).why)
	check(f.wall_start(Vector2(107.2, 24.3)) != null, "a breakwater can")
	f.moorings().refresh()
	check(f.moorings().spots.values().any(func(o): return str(o.get("how")) == "deck"), "boats tie up again")
	check(f.quays().joined(_one("quay")), "a lane leads on to it")
	check(not f.quays().hosts(_one("quay")).is_empty(), "boats have places along it")
	var p := _one("pier")
	var mid: Vector2 = (p.at as Vector2) + (p.dir as Vector2) * 6.0
	check(not str(f.pier_plan(mid, mid + (p.dir as Vector2).orthogonal() * 9.0).why).contains("still being built"), "a branch can start from the pier")
	check(f.breakwalls().all().size() == 1, "people can walk out on the breakwater")
	check(Mooring.within(f._calm_walls(), Vector2(112, -34)) and f.calm_share(Vector2(112, -34)) >= 0.0 and not f._calm_segs.is_empty(), "it calms the water")
	check(f.wall_start(WALL[2]) != null, "another can go on from its end")
	for s in [_one("quay"), p, _one("breakwall")]:
		check(f.in_sea_block(HarbourSiteView.outline(s)[0].lerp((s.get("pts", [s.at]) as Array)[0], 0.5) if str(s.kind) != "pier" else mid), "boats keep off the %s" % str(s.kind))


## A second quay begun last and given up: half of what was put in comes back.
func _one_more() -> void:
	var b := Towns.book(0)
	_stock(8, 0)
	for s in f.services:                                        # (the three have to have had theirs, or nothing is left for this one)
		if HarbourSite.is_one(s):
			s.site["had"] = [s.site.stone, s.site.wood]
			s.site.stone = s.site.price.stone
			s.site.wood = s.site.price.wood
	var P: Dictionary = f.quays().look([Vector2(103, -10), Vector2(103, -3)])
	if str(P.get("why", "")) != "":
		for z in range(-22, 0, 2):
			for x in [101.0, 102.0, 103.0, 104.0, 105.0]:
				P = f.quays().look([Vector2(x, z), Vector2(x, z + 7.0)])
				if str(P.why) == "" and f.quays().check(P) == "":
					break
			if str(P.why) == "":
				break
	var coin: int = b.purse
	b.stock.stone = 2
	f.set_tool("select")
	var said: String = f.quays().build(P)
	check(said == "" and HarbourSite.is_one(f.services[-1]), "a fourth is begun: " + said)
	for s in f.services:
		if HarbourSite.is_one(s) and s.site.has("had"):
			s.site.stone = s.site.had[0]
			s.site.wood = s.site.had[1]
			s.site.erase("had")
	var s: Dictionary = f.services[-1]
	if not HarbourSite.is_one(s):
		return
	s.site.stone = 5
	b.stock.stone = 0
	var n: int = f.services.size()
	var c := Vector2.ZERO
	for q in s.poly:
		c += q
	await _look(s.at)
	await _click((c / float((s.poly as Array).size())).lerp(s.at, 0.2))
	await _frames(4)
	check(_card().contains("is being built") and _card().contains("Stone: 5 of %d brought" % int(s.site.price.stone)), "its card: " + _card())
	var B: Array = _buttons("Delete (")
	check(B.size() == 1 and str(B[0].text).contains("2 stone"), "the button says what comes back: %s" % str(B.map(func(x): return x.text)))
	for one in B:
		await m.play("play_test")._in_click(one.get_global_rect().get_center())
		await _frames(4)
		if f.game_ui.get_node_or_null("AskBox") != null:           # N32: the question before it goes
			await m.play("play_test")._in_press("Answer0", f.game_ui.get_node("AskBox"))
	await _frames(6)
	check(f.services.size() == n - 1 and int(b.stock.stone) == 4 and int(b.purse) == coin - int(s.site.price.coin) + int(s.site.price.coin) / 2, "given up: half the stone that was in it, the 2 that lay aside for it and half the coin came back (%d stone, %d coin of %d)" % [int(b.stock.stone), int(b.purse) - coin + int(s.site.price.coin), int(s.site.price.coin)])
	if say:
		print("  given up: ", f.note)
	await _key(KEY_ESCAPE)


func _buttons(t: String) -> Array:
	return f.picker_box.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree() and str(b.text).contains(t))


func _card() -> String:
	return "\n".join(f.picker_box.find_children("*", "Label", true, false).filter(func(l): return l.is_visible_in_tree()).map(func(l): return str(l.text)))


## A day in which the town gets so much stone and wood.
func _day(stone: int, wood: int) -> void:
	var b := Towns.book(0)
	b.stock.stone = int(b.stock.get("stone", 0)) + stone
	b.stock.wood = int(b.stock.get("wood", 0)) + wood
	var was := {}
	var kinds: Array = f.services.filter(HarbourSite.is_one)
	for s in kinds:
		was[s.at] = [int(s.site.stone), int(s.site.wood)]
	await st._days(1)
	var took := {"stone": 0, "wood": 0}
	for s in kinds:
		var now: Dictionary = s.site if s.has("site") else s.paid
		took.stone += int(now.stone) - int(was[s.at][0])
		took.wood += int(now.wood) - int(was[s.at][1])
	for g in took:
		check(int(took[g]) <= int(HarbourSite.cfg.a_day), "no more than a day's load of %s (%d)" % [g, took[g]])
	if say:
		print("  day %d: in store %d stone %d wood; %s; %s" % [Coin.rent_days, int(b.stock.stone), int(b.stock.wood),
			", ".join(kinds.map(func(s): return "%s %s" % [s.kind, "done" if not s.has("site") else "%d/%d stone %d/%d wood%s" % [s.site.stone, s.site.price.stone, s.site.wood, s.site.price.wood, (" (%s)" % s.site.why) if str(s.site.why) != "" else ""]])), str(f.note)])


func _days_go_by(n: int) -> void:
	for d in n:
		await _day([4, 0, 5][d % 3], [0, 0, 3][d % 3])
		f.finish_steps()
		for s in f.services.filter(HarbourSite.is_one):
			var its: Array = f.services_node.get_children().filter(func(c): return not c.is_queued_for_deletion() and c.get_meta("svc_at", Vector2.INF) == s.at and c.get_node_or_null("Mark") != null)
			check(its.size() == 1 and its[0].get_node("Mark").text.ends_with(" %d%%" % floori(HarbourSite.share(s.site) * 100.0)), "what stands over the %s says how far it is today" % s.kind)
			if str(s.site.why) == "first":
				check(str(s.site.why_who) != "" and HarbourSite.card(s.site, "x", "y").contains("went to the %s begun before it" % s.site.why_who), "the card names what had it: '%s'" % s.site.why_who)
		if d == 1 and _one("pier").has("site"):
			var s := _one("pier")
			check(str(s.site.why) in ["no_stock", "houses", "first"] and HarbourSite.card(s.site, "pier", "Cala").contains("Nothing came yesterday"), "a day without stone and wood: nothing comes, and it says why ('%s')" % str(s.site.why))
	_nothing_works()


## Families are to come to new plots: what their homes will take stays in the store, though the three want it, and the families come.
func _houses_first() -> void:
	await st._draw_quick(st._along(0, 44, 77, -1.0, 9.0))
	f.zd_approve_all()
	f.set_tool("select")
	f.refresh()
	f.finish_steps()
	var b := Towns.book(0)
	var want: Dictionary = f.houses_want(0)
	var homes: int = st._homes().size()
	check(int(want.stone) > 0 and int(want.wood) > 0, "the homes to come want something: %s, room for %d" % [str(want), int(Play.room_by.get(0, 0))])
	b.stock.stone = int(want.stone)
	b.stock.wood = int(want.wood)
	for g in HarbourSite.GOODS:
		check(int(f.site_spare(0)[g]) == 0, "no %s to spare" % g)
	b.stock.stone = int(want.stone) * 2
	b.stock.wood = int(want.wood) * 2
	await _day(0, 0)
	var next: Dictionary = f.houses_want(0)
	check(st._homes().size() > homes, "families came: %d homes, then %d" % [homes, st._homes().size()])
	check(int(b.stock.stone) >= mini(int(next.stone), 1) and int(b.stock.wood) >= mini(int(next.wood), 1), "and what the next will want is still there: %d stone, %d wood of %s" % [int(b.stock.stone), int(b.stock.wood), str(next)])
	if say:
		print("  houses first: wanted %s, then %s; homes %d to %d" % [str(want), str(next), homes, st._homes().size()])


## One stone comes a day and a house wants two or more to move up: with a breakwall being built too it still moves up on the day it is all
## there, clicked every day, clicked once or by itself. (It got nothing for as long as the breakwall wanted stone.)
func _upgrades_first() -> void:
	var b := Towns.book(0)
	var need := float(Households.cfg.move_up_at)
	_stock(0, 0)                                               # (nothing to move up with yet)
	Households.cfg.move_up_at = 0.0                            # (every family is content: all houses are ready)
	var leave := int(Approval.cfg.leave_after_days)
	Approval.cfg.leave_after_days = 999                        # (this town has no food: after three rounds of eight days nobody would be left to carry)
	for way in ["clicked every day", "clicked once", "by themselves"]:
		var own: bool = way == "by themselves"
		for s in f.services.duplicate():
			if str(s.kind) in ["breakwall", "quay", "pier"]:
				f.remove_service(s.at, s)
		_stock(0, 200)
		b.purse = 9000
		for g in ["lime", "tiles", "slate"]:
			b.stock[g] = 500
		Upgrades.auto = false
		f.set_tool("place")
		f.place_kind = "breakwall"
		f.wall_pts = WALL.duplicate()
		check(f.wall_finish(), "a breakwall begun with nothing")
		f.set_tool("select")
		Play.cfg.arrivals.first_families = 0
		Play.waiting_by[0] = 0
		Upgrades.auto = own
		f.refresh(false)
		f.finish_steps()
		var went := -1
		var id := ""
		var takes := 0                                          # what the first of them takes
		for d in 8:
			var works: Array = BuildingWorks.list.keys()
			var more := func() -> bool: return BuildingWorks.list.keys().any(func(k): return not works.has(k))   # (one of the round before may be finished meanwhile)
			b.stock["stone"] = int(b.stock.stone) + 1
			Origins.settle_book(b)
			var said := ""
			if not own and went < 0 and (id == "" or way == "clicked every day"):
				if id == "":
					id = str(f.ready_houses(0)[0])
				f.approve_all_upgrades(0)                          # N6: at the well; one house alone is refused while the town is short
				said = str(f.upgrade_short.get(0, ""))
				if not more.call():
					check(said.ends_with(str(HarbourSite.cfg.words.by_itself)), "it says that it will move up by itself: " + said)
			else:
				f.refresh(false)
			if went < 0 and more.call():
				went = d + 1
			elif went < 0 and takes == 0 and not Upgrades.waiting.is_empty():
				takes = Upgrades.waiting.values().map(func(w): return int(w.cost.get("stone", 0))).min()
			await st._days(1)
			if went < 0 and more.call():     # (clicked once: it moves up as the day ends)
				went = d + 1
			if say:
				print("  upgrades %s, day %d: %d stone in store, %d in the breakwall, %d of %d houses being made bigger, kept for houses %s%s. %s" % [way, d + 1, int(b.stock.stone), int(_one("breakwall").site.stone), BuildingWorks.list.size(), Play.families(0),
					str(f.houses_want(0)), " (nothing came: %s)" % _one("breakwall").site.why if str(_one("breakwall").site.why) != "" else "", said])
		check(takes > 1 and went == takes, "upgrades %s: a stone a day, %d wanted, a breakwall begun: the first house went up on day %d" % [way, takes, went])
	Upgrades.auto = false
	Households.cfg.move_up_at = need
	Approval.cfg.leave_after_days = leave


func _to_the_end() -> void:
	var price := {}
	for s in f.services.filter(HarbourSite.is_one):
		price[str(s.kind)] = (s.site.price as Dictionary).duplicate()
	check(price.size() == 3, "three are being built")
	await _houses_first()
	var order := []
	var told := []
	var n := 0
	while f.services.any(HarbourSite.is_one) and n < 40:
		n += 1
		await _day(12, 4)
		for s in f.services:
			if price.has(str(s.kind)) and not s.has("site") and not order.has(str(s.kind)):
				order.append(str(s.kind))
				told.append(str(f.note))
	check(order.size() == 3, "all three are finished after %d days more (%s)" % [n, ", ".join(order)])
	for i in told.size():
		check(told[i].contains("is finished."), "the day it is finished the game says so: " + told[i])
	for k in price:
		check(_one(k).get("paid", {}) == price[k], "the %s cost what it was to cost: %s" % [k, str(_one(k).get("paid"))])
	if order.size() == 3:
		_all_work()


## ---- a day's time on a saved game, with and without sites
func _times() -> void:
	Growth.speed = "slow"
	var n := int(QA.arg("sitetime"))
	var tick := float(Coin.cfg.rent.every_seconds) / 60.0
	if QA.has("sites"):                                          # a quay and a pier that may stand near the first town's dock, begun with nothing
		var b := Towns.book(0)
		var had: int = b.stock.get("stone", 0)
		b.stock["stone"] = 0
		var said := ["", ""]
		for z in range(-120, 121, 6):
			for x in range(60, 131, 3):
				var q := Vector2(x, z)
				if said[0] == "" and f.quays().not_here(q) == "":
					var P: Dictionary = f.quays().look([q, q + Vector2(0, 9)])
					if str(P.why) == "" and f.quays().check(P, true) == "" and f.quays().short(P) != "" and f.quays().build(P) == "":
						said[0] = "quay at %s, %d stone" % [str(q), int(f.services[-1].site.price.stone)]
				if said[1] == "":
					var P: Dictionary = f.pier_plan(q, q + Vector2(14, 0))
					if str(P.why) == "" and str(P.short) != "" and f.place_pier(P) == "":
						said[1] = "pier at %s" % str(P.at)
		b.stock["stone"] = had
		var first := 0 if QA.arg("first", "quay") == "quay" else 1   # (the first in the list is the first served)
		var two: Array = f.services.filter(func(s): return HarbourSite.is_one(s))
		if two.size() == 2 and (str(two[0].kind) == "quay") != (first == 0):
			f.services.erase(two[0])
			f.services.append(two[0])
		for s in f.services:                                     # --cost=200: a step of a quay every day; 20000: a load every day and no step
			if HarbourSite.is_one(s) and QA.arg("cost") != "":
				s.site.price.stone = int(QA.arg("cost"))
		print("Sites: ", said)
	var all := []
	var parts := {}
	for d in n:
		var was: int = Coin.rent_days
		var t := 0
		if QA.has("sites"):
			Towns.book(0).stock["stone"] = maxi(60, int(Towns.book(0).stock.get("stone", 0)))
		while Coin.rent_days == was:
			var t0 := Time.get_ticks_usec()
			FreezeLog._parts = {}
			f._play_tick(tick)
			if Coin.rent_days != was:
				for step in f._steps.duplicate():                     # (one by one, to see what each takes)
					var t1 := Time.get_ticks_usec()
					step[0].call()
					parts[str(f._steps.find(step)) + " " + step[1]] = parts.get(str(f._steps.find(step)) + " " + step[1], 0.0) + (Time.get_ticks_usec() - t1) / 1000.0 / n
				f._steps.clear()
				for k in FreezeLog._parts:
					parts[k] = parts.get(k, 0.0) + FreezeLog._parts[k] / 1000.0 / n
				t = Time.get_ticks_usec() - t0
		all.append(t / 1000.0)
	var last := all.slice(1)
	last.sort()
	print("Day's end, ms: %s; middle %.0f; sites: %s" % [", ".join(all.map(func(x): return "%.0f" % x)), last[last.size() / 2], str(f.services.filter(func(s): return s.has("site")).map(func(s): return [s.kind, s.site.get("stone"), s.site.get("why")]))])
	print("Parts: ", ", ".join(parts.keys().filter(func(k): return parts[k] > 3.0).map(func(k): return "%s %.0f" % [k, parts[k]])))
	m.get_tree().quit()


## ---- pictures

## The three begun by the rules, each at so much of what it costs (--at=0,0.3,0.65,1), with its card; and the tool's words while drawing.
func _pictures() -> void:
	m.get_viewport().disable_3d = true
	await st._town([LANE])
	f.plots.add_path(DOWN, false)
	f.refresh()
	f.finish_steps()
	await st._draw_quick(st._along(0, 24, 60, 1.0))
	f.zd_approve_all()
	f.set_tool("select")
	await st._until_homes(7)
	var b := Towns.book(0)
	_stock(5, 0)
	m.sun_follows = false
	m._set_time(float(QA.arg("hour", "11.5")))
	var frames := int(QA.arg("frames", "6"))
	await _look(Vector2(103, 18))
	await _build("quay")
	for q in CURVE:
		await _click(q)
	m.get_viewport().disable_3d = QA.has("dry")
	await _frames(2)
	await QA.snap(m, "%s/drawing.jpg" % QA.arg("out"), frames)
	m.get_viewport().disable_3d = true
	print("Picture: drawing: ", f.note)
	await _key(KEY_ENTER)
	await _key(KEY_ESCAPE)
	_stock(0, 0)
	var P0 := Vector2(103, -12)
	for x in [101.0, 102.0, 103.0, 104.0, 105.0]:
		if str(f.pier_plan(Vector2(x, -12), Vector2(x + 18.0, -12)).why) == "":
			P0 = Vector2(x, -12)
	var said := [f.place_pier(f.pier_plan(P0, P0 + Vector2(18, 0)))]
	f.set_tool("place")
	f.place_kind = "breakwall"
	f.wall_pts = WALL.duplicate()
	said.append("" if f.wall_finish() else f.wall_why)
	f.set_tool("select")
	print("Begun: ", said)
	f.game_ui.goal_card.modulate.a = 0.0                        # (the goals and the last message would lie over the picture)
	f.game_ui.toast_panel.modulate.a = 0.0
	var only := QA.arg("only", "quay,pier,breakwall").split(",")
	var V := {"quay": [Vector2(103.5, 18), 62.0, -30.0, 46.0], "pier": [Vector2(110, -12), 30.0, -26.0, 34.0], "breakwall": [Vector2(109, -36), 40.0, -30.0, 36.0], "all": [Vector2(103, -4), 62.0, -40.0, 110.0]}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--view="):
			var t := a.trim_prefix("--view=").split(",")
			V[t[0]] = [Vector2(float(t[1]), float(t[2])), float(t[3]), float(t[4]), float(t[5])]
	for share in QA.arg("at", "0,0.3,0.65,1").split(","):
		for kind in ["quay", "pier", "breakwall"]:
			var s := _one(kind)
			if not HarbourSite.is_one(s):
				continue
			var W: Dictionary = s.site
			W.days = 3
			W.came = {}
			for g in HarbourSite.GOODS:
				var n := ceili(int(W.price[g]) * float(share))
				if n > int(W[g]):
					W.came[g] = mini(n - int(W[g]), int(HarbourSite.cfg.a_day))
				if float(share) <= 0.0:                               # nothing in store when it was begun, and nothing has come
					W[g] = 0
					W["why"] = "no_stock"
				elif n > 0:
					W[g] = mini(n + (1 if g == "stone" and float(share) < 1.0 else 0), int(W.price[g]))
			if HarbourSite.done(W):
				f._site_done(s)
		f.refresh(false)
		f.finish_steps()
		await _frames(3)
		m.get_viewport().disable_3d = QA.has("dry")
		if V.has("all") and float(share) < 1.0:                    # all three from further off
			QA.look(m, Vector3(V.all[0].x, 0.0, V.all[0].y), V.all[1], V.all[2], V.all[3])
			await _frames(2)
			await QA.snap(m, "%s/all-%s.jpg" % [QA.arg("out"), share], frames)
		for kind in ["quay", "pier", "breakwall"]:
			if not kind in only:
				continue
			var at: Vector2 = V[kind][0]
			QA.look(m, Vector3(at.x, 0.0, at.y), V[kind][1], V[kind][2], V[kind][3])
			await _frames(2)
			var s := _one(kind)
			var on: Vector2 = HarbourSiteView.start(s)[0] + (HarbourSiteView.start(s)[1] as Vector2) * 4.0
			if kind == "quay":
				on = (s.at as Vector2).lerp(Vector2(99, 19), 0.3)
			await _click(on)
			await _frames(2)
			if QA.has("nocard"):
				f.picker.modulate.a = 0.0
			await QA.snap(m, "%s/%s-%s.jpg" % [QA.arg("out"), kind, str(share)], frames)
			print("Picture: %s %s: %s" % [kind, share, _card().replace("\n", " / ").left(300)])
			var calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			print("  things drawn: %d" % calls)
			f.close_picker()
		m.get_viewport().disable_3d = true
	m.get_tree().quit()
