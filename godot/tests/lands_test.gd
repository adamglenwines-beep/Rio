extends SceneTree
## CT1: another land to begin a game on (scripts/lands.gd, data/lands.json): the ground of Vernazza, Manarola or Riomaggiore in Capraia's place, and Capraia as it always was.
##   godot --headless --path godot -s tests/lands_test.gd
var n := 0
var bad := 0


func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)


func _init() -> void:
	Lands.ready()
	ok(Lands.home == "capraia" and not Lands.other(), "a game stands on Capraia when nothing else is asked for")
	Island.ready()
	ok(Island.isles.map(func(s): return str(s.name)) == ["capraia", "giannutri", "palmaria", "gorgona"] and str(Island.sea.home) == "capraia", "with its three islands, in their order")
	Households.ready()
	ok(not (Households.cfg.springs.island as Array).is_empty(), "and its own springs")
	ok(Lands.others().map(func(o): return o[0]) == ["vernazza", "manarola", "riomaggiore"], "the Menu offers the other lands: %s" % str(Lands.others()))
	var w := Lands.start_words("vernazza", "7")
	ok("--land=vernazza" in w and "--open=7" in w and w.find("--") < w.find("--land=vernazza"), "what the game is opened again with: %s" % str(w))
	ok(Array(Lands.start_words("vernazza", "", GameStart.card("hard"))).has("--begin=hard") and not Array(w).any(func(a): return str(a).begins_with("--begin")), "START1: a new game there begins as it was chosen")
	ok(not Array(Lands.start_words("capraia")).any(func(a): return str(a).begins_with("--land")), "and for Capraia nothing is asked for")

	# v1.603: Godot opens the game again by itself, except when it was started with F5: then the game does it, once it has put everything away
	ok(not Lands.by_editor() and Lands._again.is_empty(), "started without Godot's own window: Godot opens the game again")
	Lands.gone()
	ok(Lands._again.is_empty() and not OS.is_restart_on_exit_set(), "a game that just closes opens nothing")
	_with_f5()

	_vernazza()
	_manarola()
	_riomaggiore()
	print("Lands tests: %d checks, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)


## The game itself, started as F5 does it (told where Godot's own window listens), goes to Manarola: it closes, and another one stands there (tests/qa/lands_f5.gd).
func _with_f5() -> void:
	var note := ProjectSettings.globalize_path("user://lands_f5.txt")
	DirAccess.remove_absolute(note)
	var ear := TCPServer.new()
	var port := 0
	for p in range(26007, 26107):
		if ear.listen(p, "127.0.0.1") == OK:
			port = p
			break
	ok(port > 0, "a place to listen, as Godot's own window has it")
	var pid := OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--remote-debug", "tcp://127.0.0.1:%d" % port, "--", "--play", "--qa=res://tests/qa/lands_f5.gd"])
	var held := []
	var t0 := Time.get_ticks_msec()
	var said := ""
	var alive := true
	var ended := 0
	while Time.get_ticks_msec() - t0 < 150000 and (alive or Time.get_ticks_msec() - ended < 45000) and not said.contains("second:"):
		if alive and not OS.is_process_running(pid):
			alive = false
			ended = Time.get_ticks_msec()
		if ear.is_connection_available():
			held.append(ear.take_connection())
		for c: StreamPeerTCP in held:                              # (what it tells is taken from it, or it would wait)
			c.poll()
			if alive and c.get_status() != StreamPeerTCP.STATUS_CONNECTED:
				OS.kill(pid)                                            # (as Godot's own window does: once a game no longer talks to it, it is stopped at once)
			if c.get_status() == StreamPeerTCP.STATUS_CONNECTED and c.get_available_bytes() > 0:
				c.get_data(c.get_available_bytes())
		OS.delay_msec(20)
		said = FileAccess.get_file_as_string(note) if FileAccess.file_exists(note) else ""
	if alive:
		OS.kill(pid)
	ok(said.contains("first: capraia, by F5 true"), "the first game ran as F5 starts it (it wrote: '%s')" % said.strip_edges())
	ok(said.contains("second: manarola, by F5 false") and said.contains("--begin="), "and the game was opened again on Manarola, as it was chosen (it wrote: '%s')" % said.strip_edges())
	ok(said.count("second:") == 1, "once, not twice")


## The game on this land: its name, the other three islands round it, its springs.
func _stand(land: String, name: String) -> void:
	Lands.home = land
	Island.reset()
	Households.cfg = {}
	Households.ready()
	Island.ready()
	ok(Island.isles.map(func(s): return str(s.name)) == [land, "giannutri", "palmaria", "gorgona"] and Island.isles[0].at == Vector2.ZERO, "on the other land: %s where Capraia lies, the three others round it" % name)
	ok((Households.cfg.springs.island as Array).is_empty() and Island.springs(0).size() == 3, name + "'s springs are its own, not Capraia's")
	for i in range(1, 4):
		var o: Dictionary = Island.isles[i]
		var gap := maxf(absf(o.at.x), absf(o.at.y)) - float(o.half) - Island.half
		ok(gap > 2.0 * float(Island.sea.shore_margin), "%s: %d m of sea between its square and %s's" % [name, int(gap), str(o.name)])
	for q in Island.springs(0):
		ok(Island.parts(q.x, q.y).x > 1.5 and Island.coast(q.x, q.y) > 15.0, "%s: the spring at %s is on land" % [name, str(q)])
	var kinds := {}
	for r in Island.isles[0].cfg.resources:
		kinds[str(r.kind)] = true
	ok(["stone", "woods", "clay", "fishing", "shellfish", "fibre"].all(func(k): return kinds.has(k)), "%s has all a town begins with: %s" % [name, str(kinds.keys())])


func _high(x: float, z: float) -> float:
	return Island.parts(x, z).x


## One can walk from the first spring to every other.
func _walks() -> void:
	Haul.ready()
	var sp := Island.springs(0)
	for i in [1, 2]:
		ok(not is_inf(Haul.land_effort(sp[0], sp[i], _high)), "one can walk from the harbour's spring to the one at %s" % str(sp[i]))


## Boats get out of the harbour to every other island.
func _sails(harbour: Vector2) -> void:
	PlotField.land = "island"
	PlotField.hill = true
	PlotField.keep_heights = false
	var all := Rect2()
	for s in Island.isles:
		var sq := Rect2((s.at as Vector2) - Vector2.ONE * float(s.half), Vector2.ONE * float(s.half) * 2.0)
		all = sq if all.size == Vector2.ZERO else all.merge(sq)
	SeaLanes.setup(func(x: float, z: float) -> float: return PlotField.height(x, z), all)
	for t in Island.sites():
		if int(t.isle) == 0:
			continue
		var p: PackedVector2Array = SeaLanes.path(harbour, t.at)
		ok(p.size() > 1 and SeaLanes.crosses_land(p, 12.0) == null, "a boat's way from the harbour to %s: %d m" % [str(t.label), int(SeaLanes.length(p))])
	SeaLanes._h = Callable()


## How many gozzi fit side by side on the shore round `at` (as mooring.gd looks for places, with nothing built there).
func _gozzi(at: Vector2, round_ := 24.0) -> int:
	HarbourMaster.ready()
	var B: Dictionary = HarbourMaster.cfg.beach
	var spots := []
	for ix in range(-int(round_), int(round_) + 1):
		for iz in range(-int(round_), int(round_) + 1):
			var q := at + Vector2(ix, iz)
			var y := _high(q.x, q.y)
			var g := Vector2(_high(q.x + 3.0, q.y) - _high(q.x - 3.0, q.y), _high(q.x, q.y + 3.0) - _high(q.x, q.y - 3.0)) / 6.0
			if absf(y - float(B.height)) > 0.12 or g.length() < float(B.slope[0]) or g.length() > float(B.slope[1]):
				continue
			var d := -g.normalized()
			if range(2, int(B.front) + 1).any(func(m): return _high(q.x + d.x * m, q.y + d.y * m) < -0.45):
				spots.append([q, HarbourMaster.hull(q, d, 7.1, 2.2, 0.2, float(B.side_keep))])
	var most := 0
	for first in spots:
		var took := [first]
		for s in spots:
			if not took.any(func(o): return (o[0] as Vector2).distance_to(s[0]) < float(B.every) or Plots._overlap(o[1], s[1])):
				took.append(s)
		most = maxi(most, took.size())
	return most


func _vernazza() -> void:
	_stand("vernazza", "Vernazza")
	# the lie of the land: what everybody knows of the real place
	var h := _high
	ok(h.call(-120, 45) < -1.0, "water in the harbour")
	ok(h.call(-60, 72) > 3.0 and h.call(-60, 72) < 7.0 and h.call(20, 101) < 11.0, "the low ground behind it, and the main street's valley")
	ok(h.call(-122, 118) > 28.0 and Island.coast(-122, 118) > 15.0, "the castle's rock on the seaward side: %.0f m" % h.call(-122, 118))
	ok(h.call(0, 40) > 30.0 and h.call(150, 60) > 25.0, "steep ground on both sides of the valley")
	_walks()
	_sails(Vector2(-112, 50))


## CT2: Manarola at its real size.
func _manarola() -> void:
	_stand("manarola", "Manarola")
	ok(_high(-110, 110) < -1.0, "water in the cove")
	ok(_high(-20, 112) > 12.0 and _high(-20, 112) < 18.0 and _high(118, -36) > 36.0 and _high(118, -36) < 44.0, "the street: from %.0f m over the cove, round the hill, to %.0f m" % [_high(-20, 112), _high(118, -36)])
	ok(_high(-150, 25) > 22.0 and _high(-150, 90) < 0.0, "the headland beside it: %.0f m" % _high(-150, 25))
	ok(_high(0, -60) > 95.0, "the hill of the vineyards: %.0f m" % _high(0, -60))
	var g := _gozzi(Vector2(-73, 110))
	ok(g >= 2 and g <= 3, "room for two or three gozzi on the shore: %d" % g)
	_walks()
	_sails(Vector2(-110, 105))


## CT2: Riomaggiore at 70%.
func _riomaggiore() -> void:
	_stand("riomaggiore", "Riomaggiore")
	ok(_high(-108, 16) < -1.0, "water in the cleft")
	ok(_high(-95, -45) > 9.0 and _high(-95, -45) < 17.0 and _high(-99, -110) < 30.0 and _high(50, 45) < 28.0, "two valleys: %.0f m and %.0f m" % [_high(-95, -45), _high(50, 45)])
	ok(_high(-30, 30) > 45.0, "the ridge between them: %.0f m" % _high(-30, 30))
	var g := _gozzi(Vector2(-102, 0))
	ok(g >= 1 and g <= 2, "room for one or two gozzi on the shore: %d" % g)
	_walks()
	_sails(Vector2(-125, 40))
