extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## START1: wells anywhere (scripts/game_start.gd): how much of the ground takes a first well, what the springs' own sites are like, what one place costs to ask about, and a town begun off a spring.
##   godot --headless --path godot -- --play --plotdraw --askplots --begin=supplies:normal,wells:anywhere --qa=res://tests/qa/wells_anywhere.gd

func run(m) -> void:
	var f: PlotField = m.field
	var bad := 0
	for i in 5:
		await m.get_tree().process_frame
	print("Wells anywhere: %s, %s" % [Lands.home, str(GameStart.now)])
	for q in f.springs():
		f.place_service("fountain", q, true, true)
		var hs := f.level_heights(q)
		print("  the spring at %s: lowest %.1f m, falls %.1f m, %d stone" % [str(q), hs.min(), hs.max() - hs.min(), f.level_cost(q)])
	var said := {}
	var good := []
	var slow := 0
	var n := 0
	var t0 := Time.get_ticks_usec()
	for x in range(-190, 191, 10):
		for z in range(-190, 191, 10):
			if f.height(x, z) < 0.3:
				continue
			var t := Time.get_ticks_usec()
			var why: String = f.place_service("fountain", Vector2(x, z), false, true)
			slow = maxi(slow, Time.get_ticks_usec() - t)
			n += 1
			said[why] = int(said.get(why, 0)) + 1
			if why == "":
				good.append(Vector2(x, z))
	print("  %d places asked, %.1f ms each, the slowest %.1f ms" % [n, (Time.get_ticks_usec() - t0) / 1000.0 / maxi(1, n), slow / 1000.0])
	print("  ", said)
	good.sort_custom(func(a, b): return a.distance_to(f.springs()[0]) > b.distance_to(f.springs()[0]))
	var first := Vector2.INF
	for q in good:
		if f.springs().all(func(s): return s.distance_to(q) > 25.0):
			first = q
			break
	var why: String = f.place_service("fountain", first)
	print("  a first well at %s: '%s', town '%s', in store %s" % [str(first), why, str(Towns.book(0).name), str(Towns.book(0).stock)])
	bad += int(why != "" or Towns.wells(f.services).size() != 1)
	for i in 30:
		await m.get_tree().process_frame
	# beside it: too near; a little further: a second well or a new town is asked
	print("  5 m beside it: '%s'" % f.place_service("fountain", first + Vector2(5, 0), false, true))
	bad += int(f.place_service("fountain", first + Vector2(5, 0), false, true) == "")
	var asked := 0
	for q in good:
		if q.distance_to(first) > 32.0 and q.distance_to(first) < 75.0 and not f.second_question("fountain", q).is_empty():
			asked += 1
	print("  places near it where the game asks 'a second well or a new town?': %d" % asked)
	for q in good:
		if q.distance_to(first) > 100.0 and f.place_service("fountain", q) == "":
			print("  a second town's site at %s: %s" % [str(q), str(f.town_sites().size())])
			break
	print("  saved: %s" % str(SaveGame.save(f, "anywhere")))
	GameStart.reset()
	f.load_game("anywhere") if QA.has("load") else null
	print("Wells anywhere: %s" % ("PASS" if bad == 0 else "FAIL"))
	m.get_tree().quit(bad)
