extends RefCounted
func run(m) -> void:
	for i in 8: await m.get_tree().process_frame
	var f = m.field
	Hints.ready()
	WhyGo.go(f, {"do": "place", "kind": "fountain", "at": null})
	var sp = f.springs()
	for q in sp:
		if f.place_service("fountain", q) == "": break
	print("TMP well ", Towns.book(0).at, " services ", f.services.size())
	for tool in ["use", "place"]:
		f.set_tool(tool)
		if tool == "place": f.place_kind = "fish_stall"
		Hints._stand = {}
		var t := Time.get_ticks_usec()
		print("TMP ", tool, " ", Hints._near_piazza(f, 0, "fish_stall"), " ", Time.get_ticks_usec() - t, " us")
		for r in [5.5, 7.0, 8.5, 10.0]:
			var l := []
			for k in 12:
				var q: Vector2 = f.place_spot("fish_stall", Vector2(Towns.book(0).at) + Vector2.from_angle(k * TAU / 12.0 + r) * r)
				l.append(f.place_service("fish_stall", q, false, true).left(18))
			print("TMP ", r, " ", l)
	m.get_tree().quit()
