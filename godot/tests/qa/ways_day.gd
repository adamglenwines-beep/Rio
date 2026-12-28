extends "res://tests/qa/own_stairs.gd"
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/ways_day.gd   (needs the library: native/ways/build.sh)
## cpp trial: a day (or more) of the town played with C++, and everything the ways were asked for in it worked out again by the scripts.
var wrong_n := 0
var n_all := 0
var held := {}                         # walk key -> [lanes, piazzas, the map]
func check(W: Dictionary, b: Households, ways: Dictionary) -> void:
	WaysNative.on = false
	var was_g := Households._graphs
	var was_o := Households._graph_order
	Households._graphs = {}
	Households._graph_order = []
	Households._lanes_only = []
	var a := Households.new()
	a.set_lanes(W.lanes, W.piazzas, 1)
	var n := [0, 0, 0, 0]
	var differ := func(what: String, x, y) -> void:
		n_all += 1
		if var_to_bytes(x) != var_to_bytes(y):
			wrong_n += 1
			if wrong_n < 6:
				print("Cpp: NOT THE SAME: ", what, "\n   scripts ", str(x).left(500), "\n   c++     ", str(y).left(500))
	for k in b._kept.hooks:
		n[0] += 1
		differ.call("ways on", a.hooks(k[0], k[1]), b._kept.hooks[k])
	for k in b._kept.maps:
		n[1] += 1
		var from := []
		for i in range(1, k.size(), 2):
			from.append_array(a.own_hooks(a.hooks(k[i], k[i + 1]), k[i]))
		differ.call("map", a.spread(from, k[0])[0], b._kept.maps[k])
	for k in b._kept.trees:
		n[2] += 1
		differ.call("tree", a.tree_from(k[0], k[1], k[2]), b._kept.trees[k])
	var doors: Array = b._kept.hooks.keys()
	for k in b._kept.trees.keys():                             # (whole ways: from every door somebody set out from to a dozen others)
		for i in mini(12, doors.size()):
			var o: Array = doors[(n[3] * 7 + i * 31) % doors.size()]
			n[3] += 1
			differ.call("way", Movers.route(a, k[0], o[0], k[2]), Movers.route(b, k[0], o[0], k[2]))
	print("Cpp: day %d %.2f: %d ways on, %d maps, %d trees, %d ways; so far %d compared, %d not the same" % [Records.today, Coin.clock, n[0], n[1], n[2], n[3], n_all, wrong_n])
	Households._graphs = was_g
	Households._graph_order = was_o
	Households._lanes_only = []
	WaysNative.on = true
func run(m_) -> void:
	m = m_
	f = m.field
	await frames(60)
	m.get_viewport().disable_3d = true
	PlotField.spread = true
	MoversView.on = true
	print("Cpp: C++ ", WaysNative.may())
	var day0 := int(Records.today)
	Growth.speed = "fastest"
	var W: Dictionary = f.walk_facts()
	var hh := Households.new()
	f.walk_map(hh)
	var ways := {}
	var maps := 1
	var t := Time.get_ticks_msec()
	while int(Records.today) < day0 + int(QA.arg("days", "1")) and Time.get_ticks_msec() - t < 600000:
		await m.get_tree().process_frame
		var N: Dictionary = f._walk
		if not N.is_empty() and int(N.walk_key) != int(W.walk_key):
			check(W, hh, ways)                                      # (the map that has just gone out of use, with everything it was asked)
			maps += 1
			W = N
			hh = Households.new()
			f.walk_map(hh)
	check(W, hh, ways)
	print("Cpp: ALL of %d days: %d maps, %d answers compared, %d not the same" % [int(Records.today) - day0, maps, n_all, wrong_n])
	print("DONE")
	m.get_tree().quit()
