extends SceneTree
## v1.281 (scripts/gather.gd): goods picked where they grow: the picking spot, the count through the trip, the trip itself.
##   godot --headless --path godot -s tests/gather_test.gd

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	Gather.ready()
	Coin.ready()
	ok(Gather.has("lemons") and not Gather.has("fish") and not Gather.has("bread"), "lemons are picked at their ground; fish and bread are not")
	var res := [{"kind": "lemons", "at": Vector2(100, 0), "radius": 10.0}, {"kind": "lemons", "at": Vector2(-300, 0), "radius": 10.0}, {"kind": "woods", "at": Vector2(5, 0), "radius": 4.0}]
	var sp = Gather.spot(Vector2(0, 0), "lemons", res)
	ok(sp != null and (sp as Vector2).distance_to(Vector2(100, 0)) < 10.0 and (sp as Vector2).x < 100.0, "the spot is inside the nearest lemon ground, on the house's side: %s" % str(sp))
	ok(Gather.spot(Vector2(101, 0), "lemons", res) != null, "a house inside the ground has a spot too")
	ok(Gather.spot(Vector2(0, 0), "lemons", [res[2]]) == null, "no lemon ground: no spot")
	# a trip: 70 s out, 100 s picking, 70 s home
	var t := {"len": 98.0, "speed": 1.4, "start": 10.0, "stay": 100.0}
	ok(Gather.count(t, 5.0, 6) == 0 and Gather.count(t, 60.0, 6) == 0, "nothing in hand on the walk out")
	var prev := 0
	var up := true
	var kinds := {}
	for i in 101:
		var n := Gather.count(t, 80.0 + float(i), 6)
		up = up and n >= prev
		prev = n
		kinds[n] = true
	ok(up and kinds.size() == 7, "one more at a time while picking, 0 to 6: %s" % str(kinds.keys()))
	ok(Gather.count(t, 200.0, 6) == 6 and Gather.count(t, 249.0, 6) == 6, "all of them on the walk home")
	ok(Gather.count(t, 251.0, 6) == 0, "none once home: they are at the house")
	ok(Gather.count(t, 100.0, 6, 0.5) >= Gather.count(t, 100.0, 6), "a picker's own beat never takes any away")
	# the trip Movers makes, with no lanes: straight over the ground, out in the morning, home before noon
	Households.ready()
	var hh := Households.new()
	hh.set_lanes([], [])
	var trips := Movers.day(hh, [], [], 3, [{"home": Vector2(0, 0), "spot": Vector2(60, 0), "good": "lemons", "n": 6, "id": "h1"}])
	ok(trips.size() == 1 and str(trips[0].why) == "gather" and int(trips[0].n) == 6, "one picker's trip: %d" % trips.size())
	if trips.size() == 1:
		var g: Dictionary = trips[0]
		ok(absf(float(g.len) - 60.0) < 1.0, "straight to the trees where no lane goes: %.1f m" % float(g.len))
		var w := Movers.where(g, float(g.start) + float(g.len) / float(g.speed) + 1.0)
		ok(bool(w.seen) and (w.at as Vector2).distance_to(Vector2(60, 0)) < 1.0, "it stands at the trees while it picks")
		ok(float(g.end) <= float(Coin.cfg.rent.every_seconds) + 0.01, "home by dawn: %.0f s" % float(g.end))   # v1.290: at the half pace a 60 m way no longer ends before dusk
	# DEMO-LOGI (2 Jan 2027, Adam: "They should carry from point of harvest to point of delivery"): lemons are left at the trees when the picking is done
	ok(Gather.straight("lemons") and not Gather.straight("cheese") and not Gather.straight("bread"), "lemons go straight on from the trees; cheese still goes home first")
	var ready := Gather.done_hour("lemons", 60.0)
	var tr2 := Movers.day(hh, [], [], 3, [{"home": Vector2(0, 0), "spot": Vector2(60, 0), "good": "lemons", "n": 6, "id": "h1", "ready": ready}])
	ok(tr2.size() == 1 and bool(tr2[0].get("one_way", false)), "with a ready hour the picker's trip ends at the trees")
	if tr2.size() == 1:
		var g2: Dictionary = tr2[0]
		var go2 := float(g2.len) / float(g2.speed)
		ok(absf(float(g2.start) + go2 + float(g2.stay) - Movers.secs(ready)) < 0.5 and absf(float(g2.end) - Movers.secs(ready)) < 0.5, "done picking at the hour the lemons lie there (%.2f): %.0f s" % [ready, float(g2.end)])
		ok(trips.size() == 1 and absf(float(g2.stay) - float(trips[0].stay)) < 0.5, "and picks for as long as without it: %.0f s" % float(g2.stay))
		ok(bool(Movers.where(g2, float(g2.end) - 1.0).seen) and not bool(Movers.where(g2, float(g2.end) + 1.0).seen), "nobody walks home from the trees with them")
	# DEMO-TERRPICK (3 Jan 2027, Adam: "Terrace food should be picked at the terrace."): grapes and olives are picked at the terrace too, and go home as before
	ok(Gather.has("wine") and Gather.has("oil") and str(Gather.cfg.goods.wine.resource) == "vines" and str(Gather.cfg.goods.oil.resource) == "olives", "winemakers pick at the vines, olive growers at the olives")
	ok(not Gather.straight("wine") and not Gather.straight("oil") and Gather.straight("lemons"), "grapes and olives go home first (the cellar, the press); lemons still go straight on")
	var vres := [{"kind": "vines", "at": Vector2(40, 0), "radius": 6.0, "spots": [Vector2(37, 1)]}, {"kind": "olives", "at": Vector2(-40, 0), "radius": 6.0}]
	ok(Gather.spot(Vector2(0, 0), "wine", vres) == Vector2(37, 1) and (Gather.spot(Vector2(0, 0), "oil", vres) as Vector2).distance_to(Vector2(-40, 0)) < 6.0, "at the spot the terrace or field gives, or inside the olives")
	var tw := Movers.day(hh, [], [], 3, [{"home": Vector2(0, 0), "spot": Vector2(40, 0), "good": "wine", "n": 7, "id": "w1"}])
	ok(tw.size() == 1 and not bool(tw[0].get("one_way", false)), "a winemaker's trip goes home again")
	if tw.size() == 1:
		var gw: Dictionary = tw[0]
		var gow := float(gw.len) / float(gw.speed)
		var most := 0
		for k in 200:
			most = maxi(most, Gather.count(gw, float(gw.start) + float(k) / 199.0 * (float(gw.end) - float(gw.start)), 7))
		ok(most == 7 and Gather.count(gw, float(gw.start) + gow + float(gw.stay) + 1.0, 7) == 7 and Gather.count(gw, float(gw.end) + 1.0, 7) == 0, "none lost, none more: the day's 7, then at the house")
		ok(bool(Movers.where(gw, float(gw.start) + gow + float(gw.stay) * 0.5).still), "he stands at the vines while he picks")
	ok(PickerView.move_of("wine") == "low" and PickerView.move_of("lemons") == "tree" and PickerView.move_of("oil") == "tree" and PickerView.move_of("fish") == "", "the vines are picked low, the trees high; nobody else reaches")
	var P: Dictionary = Gather.cfg.picking
	var v := (load(str(P.model)) as PackedScene).instantiate()
	var players := v.find_children("*", "AnimationPlayer", true, false)
	ok(not players.is_empty() and (P.moves as Dictionary).values().all(func(M): return (players[0] as AnimationPlayer).has_animation(str(M.clip))), "the model has every movement asked for")
	v.free()
	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
