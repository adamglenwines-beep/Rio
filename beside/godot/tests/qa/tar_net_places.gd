extends RefCounted
## T3-net: every fishing tartana of a save: how long it lies at its ground today, how deep it is there, how much free water there is round it.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/tar_net_places.gd
var m


func run(m_) -> void:
	m = m_
	var f: PlotField = m.field
	for i in 20:
		await m.get_tree().process_frame
	print("TP day seconds ", FishingDay.day_s(), " clock ", Coin.clock, " wind ", Wind.way(), " net fish ", NetThrow.fish(), " trip ", FishTrips.cfg())
	var n := 0
	for b in f.boats_node.get_children():
		if str(b.get_meta("big_boat", "")) != "tartana":
			continue
		n += 1
		if not bool(b.get_meta("sails", false)):
			print("TP ", b.get_meta("house", "?"), " does not sail")
			continue
		var F := f.fishing_day().fishing(b)
		if F.is_empty():
			print("TP ", b.get_meta("house", "?"), " no trip")
			continue
		var S: Dictionary = f.boat_hours(b, f.fish_hours())
		var p: Vector2 = S.spot
		var near := 1e9
		for o in f.boats_node.get_children():
			if o != b and bool(o.get_meta("sails", false)):
				var q: Dictionary = f.boat_hours(o, f.fish_hours())
				if q.has("spot"):
					near = minf(near, p.distance_to(q.spot))
		var rooms := []
		for r in [6, 9, 12]:
			rooms.append(f.net_room(p, r))
		var way: PackedVector2Array = S.way
		print("TP %s place %s since %.1f until %.1f = %.1f s home %.1f spot %s yaw %.0f depth %.1f nearest %.1f room %s meta %s" % [b.get_meta("house"), b.get_meta("place", ""), F.since, F.until, float(F.until) - float(F.since), float(S.back_to) * FishingDay.day_s(), p,
			rad_to_deg((way[-1] - way[-2]).angle()), f.height(p.x, p.y), near, rooms, b.get_meta_list()])
	print("TP tartane ", n)
	for h in f.plots if "plots" in f else []:
		pass
	m.get_tree().quit()
