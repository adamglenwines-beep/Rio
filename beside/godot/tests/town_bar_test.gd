extends SceneTree
## Plan T1: the top bar's numbers and words (scripts/town_bar.gd).
##   godot --headless --path . -s tests/town_bar_test.gd
var n := 0
var bad := 0

func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)

func texts(lines: Array) -> String:
	var t := ""
	for l in lines:
		t += str(l.text) + "\n"
	return t

func _init() -> void:
	TownBar.ready()
	var C: Dictionary = TownBar.cfg
	ok(C.left == ["families", "room", "porters", "mules", "boats", "approval", "water", "food", "fuel", "goods", "faith"], "left of the name, in Adam's order (TB1: goods after firewood)")
	ok(str(TownBar.needed_line(120, 119).text) == "Needed per day: 120" and str(TownBar.needed_line(120, 119).kind) == "short" and str(TownBar.needed_line(120, 120).kind) == "text", "TB1: needed per day, in red when less than a day's worth is there")
	ok(C.right == ["coin", "stone", "wood", "lime", "tiles", "stuck"], "right of the name, in Adam's order")
	# free families
	ok(TownBar.free_families(8, 1, 2) == 5, "free = no trade, less the boatyard's family and the outpost crews")
	ok(TownBar.free_families(1, 1, 2) == 0, "never below none")
	ok(TownBar.free_of(9, 4) == [5, 9] and TownBar.free_of(3, 7) == [0, 3] and TownBar.free_of(0, 0) == [0, 0], "free of total")
	# boats
	var bl := TownBar.boats(C.boats, {"gozzo": 5, "leudo": 1, "tartana": 0}, {"gozzo": 5})
	ok(bl.size() == 2 and str(bl[0].kind) == "gozzo" and int(bl[0].free) == 0 and int(bl[0].total) == 5 and str(bl[1].kind) == "leudo" and int(bl[1].free) == 1, "boats by kind, free of total; a kind the town has none of is left out")
	# spare = held less promised
	var pr := TownBar.promised([{"cost": {"stone": 4, "tiles": 6}, "times": 2}, {"cost": {"stone": 30}}])
	ok(int(pr.stone) == 38 and int(pr.tiles) == 12, "promised: each upgrade under way and each founding site, added up")
	var m := TownBar.materials(C.materials, {"stone": 50, "wood": 9, "tiles": 4}, pr)
	ok(int(m.stone.spare) == 12 and int(m.wood.spare) == 9 and int(m.tiles.spare) == -8 and int(m.lime.held) == 0, "spare is held less promised, and can be short")
	# stuck
	var at := Vector2(3, 4)
	var st := TownBar.stuck([{"words": "No boat", "at": at}, {"words": "No boat", "at": Vector2(9, 9)}, {"words": "A limit is set", "soft": true}, {"words": ""}, {"words": "A site is short of stone"}])
	ok(st.size() == 2 and st[0].at == at and not st[1].has("at"), "stuck: one line for each thing, said once; choices are not faults")
	ok(TownBar.signed(12) == "+12" and TownBar.signed(-3) == "-3" and TownBar.signed(0) == "0", "a day's change with its sign")
	ok(TownBar.short(9999) == "9999" and TownBar.short(30385) == "30k" and TownBar.short(12600) == "13k", "long numbers are written short")
	# the hover panels
	var F := {
		"families": {"total": 30, "free": 5, "by_trade": {"Fisher": 6, "Woodcutter": 4}, "boatwrights": 1, "crews": 2, "jobless": 8, "free_at": [Vector2(1, 2)]},
		"room": {"room": 0, "waiting": 3},
		"carriers": {"on": true, "porters": [2, 9], "mules": [0, 4], "carts": [0, 0], "waiting": 7},
		"boats": {"list": bl, "doing": {"gozzo": ["1 on the wood route to Cala", "4 fishing"]}, "berths": "Berths: 2 of 5 in use.", "at": Vector2(8, 8), "has_dock": true},
		"coin": {"purse": 120, "change": -8, "whole_day": true},
		"materials": m,
		"stuck": st,
		"level": {"level": 2, "name": "Hamlet", "of": 6, "next": "Village", "missing": ["12 families (now 7)", "a chapel"], "points": 1}}
	var fl := TownBar.lines("families", F, " of Porto", "Porto")
	var ft := texts(fl)
	ok(ft.contains("Families of Porto: 30") and ft.contains("Free (no trade, not staffing anything): 5") and ft.contains("Fisher: 6") and ft.contains("at the boatyard: 1") and ft.contains("outpost crews: 2"), "families: the count by trade and the free ones")
	ok(ft.contains("No room for more") and ft.contains("3 families are waiting"), "families: room for more")
	ok(fl[1].get("at") == Vector2(1, 2), "the free line goes to a free family's house")
	var ct := texts(TownBar.lines("porters", F, "", ""))
	ok(ct.contains("Porters: 2 free of 9") and ct.contains("Mules: 0 free of 4") and not ct.contains("Carts") and ct.contains("for a carrier now: 7 crates"), "carriers: free of total, and what waited")
	var bt_lines := TownBar.lines("gozzo", F, "", "")
	var bt := texts(bt_lines)
	ok(bt.contains("Gozzo: 0 free of 5") and bt.contains("1 on the wood route to Cala") and bt.contains("4 fishing") and bt.contains("Leudo: 1 free of 1") and bt.contains("Berths: 2 of 5"), "boats: each kind by what it is doing, and the berths")
	ok(bt_lines[0].get("at") == Vector2(8, 8), "a boat line goes to the dock")
	var mt_lines := TownBar.lines("stone", F, "", "")
	var mt := texts(mt_lines)
	ok(mt.contains("Stone: held 50, promised 38, spare 12") and mt.contains("Tiles: held 4, promised 12, spare -8"), "materials: held, promised and spare for each")
	ok(str(mt_lines[4].kind) == "short" and str(mt_lines[1].get("open", "")) == "stone", "a short material is marked; a line opens the production screen at that good")
	var tt := texts(TownBar.lines("town", F, "", "Porto"))
	ok(tt.contains("Porto: level 2 of 6, Hamlet") and tt.contains("Next, Village, still asks for:") and tt.contains("12 families (now 7)") and tt.contains("a chapel") and tt.contains("points to spend at the well: 1"), "the name: its level and what the next asks for, with how far along")
	var sl := TownBar.lines("stuck", F, "", "")
	ok(sl.size() == 4 and str(sl[0].text) == "Cannot go on: 2" and sl[1].get("at") == at and not sl[2].has("at"), "stuck: one line for each thing, with its place")
	var cl := texts(TownBar.lines("coin", F, "", ""))
	ok(cl.contains("Coin: 120") and cl.contains("Net yesterday: -8 per day"), "coin: the purse and the day's change")
	# Y12: the sums behind it
	var by := {"upkeep": 5, "rent": 7, "building": 30, "sold": 12}
	var told := TownBar.sums(by, 2)
	var all := 0
	for q in told:
		all += int(q.n)
	ok(all == 7 + 12 - 5 - 30, "coin: the lines add up to the day's change (%d)" % all)
	ok(told.size() == 5 and int(told[0].n) == 7 and int(told[1].n) == 12 and int(told[2].n) == -3 and int(told[3].n) == -2 and int(told[4].n) == -30, "coin: what came in first, then the buildings and the town apart")
	ok(TownBar.sums(by).size() == 4 and TownBar.sums({}).is_empty() and TownBar.sums({"rent": 0}).is_empty(), "coin: upkeep in one line when its parts are not known; nothing for nothing")
	F.coin["sums"] = told
	ok(texts(TownBar.lines("coin", F, "", "")).contains("+7 Rent"), "coin: the panel shows them")
	# 26 Dec 2026, Adam's own words for the lines
	F.coin.sums = TownBar.sums({"upkeep": 86, "boats": 6, "sold": 30, "imports": 10, "route_out": 24, "rent": 73}, 51)
	F.coin.change = -23
	F.coin.whole_day = true
	var cw := TownBar.lines("coin", F, "", "").map(func(l): return str(l.text).strip_edges())
	for w in ["Net yesterday: -23 per day", "-35 building upkeep", "-51 town upkeep (lanes, wells, watch)", "-6 boat upkeep", "+30 exports", "-10 imports", "-24 sent by your boats to another town", "+73 Rent from the families"]:
		ok(cw.has(w), "coin: a line reads '%s'" % w)
	Records.ready()
	for r in Records.cfg.reasons:
		ok(TownBar.sums({r: 3}).size() == 1, "coin: every reason of the books has a line (%s)" % r)
	# colours
	var G := preload("res://scripts/game_ui.gd")
	for cname in ["good", "short"]:
		ok(G.contrast(G.col(cname), G.col("panel")) >= 4.5 and G.contrast(G.col(cname), G.col("raised")) >= 4.5, "%s can be read on the bar and on a panel" % cname)
	ok(absf(G.col("good").h - G.col("short").h) > 0.15, "free and short differ in hue")
	# plan T2: every item on the bar has its own picture, and no two share one
	var seen := {}
	var items: Array = []
	for id in Array(C.left) + Array(C.right):
		items.append_array(C.boats if id == "boats" else [id])
	for id in items:
		var pic := str(C.icons.get(id, id))
		ok(G.icon(pic) != null, "%s has a picture (%s)" % [id, pic])
		ok(not seen.has(pic), "%s does not share its picture" % id)
		seen[pic] = true
	ok((C.stand_in as Dictionary).is_empty(), "no letters stand in for a picture")
	print("%d checks, %d failed" % [n, bad])
	quit(1 if bad else 0)
