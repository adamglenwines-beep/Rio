extends "res://tests/qa/gozzo.gd"
## BUOY1 (31 Dec 2026): --fleet=14 boats without a dock or beach, at the buoys of the port's cove: where they lie, whether they stay, a day of each, and a
## picture from above.   godot --path godot ... -- --play --qa=res://tests/qa/buoy_rows.gd --fleet=14 [--out=/tmp/x]

func _pictures(out: String) -> void:
	var hm = f.moorings()
	var list := []
	for i in _fleet:
		var b: Dictionary = Mooring._boat("fish:qa%d:0" % i, "gozzo", 0, Vector2(66, -66), Vector2(66, -66), 0.0)
		b["beach"] = false
		b["i"] = i
		list.append(b)
	hm._buoys = {}
	var t := Time.get_ticks_msec()
	var seats: Array = hm.buoys(0, false)
	print("BUOY1: %d places in rows of %d, found in %d ms" % [seats.filter(func(s): return s.has("row")).size(), seats.size(), Time.get_ticks_msec() - t])
	var spots := HarbourMaster.allot(list, hm.world(), {})
	var kept := {}
	for k in spots:
		var s: Dictionary = spots[k]
		kept[k] = s.id
		print("BUOY1: %s %s at %s, head %d, row %s, way %s" % [k, s.how, s.at, rad_to_deg(s.yaw), s.id.get("row"), s.way])
	print("BUOY1: overlap: ", HarbourMaster.clashes(spots))
	Towns.book(0)["berths"] = kept
	hm._buoys = {}
	var again := HarbourMaster.allot(list, hm.world(), kept)
	print("BUOY1: moved after all is worked out anew: ", spots.keys().filter(func(k): return (spots[k].at as Vector2).distance_to(again[k].at) > 0.01).size())
	_spots = spots
	_draw_fleet()
	hm.spots = spots
	hm.version += 1
	var no := 0
	for i in _fleet:
		if not bool(hm.day_of("fish:qa%d:0" % i, i).get("ok", false)):
			no += 1
	print("BUOY1: boats without a way to their fishing: ", no)
	if QA.has("out"):
		var c := Vector2.ZERO
		for k in spots:
			c += (spots[k].at as Vector2) / spots.size()
		await QA.look(m, Vector3(c.x, 0, c.y), 0.0, 60.0, 110.0)
		await QA.snap(m, out + "/buoy_rows.png")
