extends SceneTree
## Plan T3: track a good on the map (scripts/track.gd).
##   godot --headless --path . -s tests/track_test.gd
var n := 0
var bad := 0

func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)

func at(res: Dictionary, p: Vector2) -> Dictionary:
	for m in res.marks:
		if (m.at as Vector2).distance_to(p) < 0.3:
			return m
	return {}

func _init() -> void:
	Track.ready()
	var C: Dictionary = Track.cfg
	ok(bool(C.on), "tracking is on")
	# switching on and off: one good at a time
	Track.good = ""
	var v0 := Track.version
	ok(Track.toggle("stone") == "stone" and Track.version == v0 + 1, "toggle switches a good on")
	ok(Track.toggle("fish") == "fish", "another good takes its place: one at a time")
	ok(Track.toggle("fish") == "", "the same good again switches it off")
	ok(not Track.stop(), "stop with nothing tracked says nothing changed")
	Track.toggle("wood")
	ok(Track.stop() and Track.good == "", "stop (Esc) switches it off")
	ok(Track.toggle("coin") == "" and not Track.can("coin"), "coin cannot be tracked")
	ok(Track.can("pottery") and Track.can("salt"), "any good can be, not only those on the bar")
	Track.off = true
	ok(Track.toggle("stone") == "" and not Track.can("stone"), "--notrack: nothing can be tracked")
	Track.off = false
	ok(Track.icon_of("stone") == "stone" and Track.icon_of("lemons") == "lemon_grower" and Track.icon_of("fish") == "fish", "a good with no picture of its own borrows one; fish has its own (live goods L1)")
	ok(str(C.words.bar_tip) != str(C.words.bar_tip_off) and str(C.words.bar_tip).split(" ").size() <= 5 and str(C.words.bar_tip_off).split(" ").size() <= 5, "TR1: the tip on the bar says on or off, in five words at most")
	# Adam's case: a fishing house whose 3 spare fish never leave it
	var R := {"no_carrier": "waiting for a carrier", "no_boat": "no boat", "out_of_reach": "out of reach"}
	var house := Vector2(10, 10)
	var house2 := Vector2(30, 10)
	var stall := Vector2(20, 40)
	var F := {
		"reasons": R,
		"makers": [{"at": house, "made": 8}, {"at": house2, "made": 6}],
		"stalls": [{"at": stall, "stock": 11, "sold": 9}],
		"idle": [{"at": house, "reason": "no_carrier", "n": 3}],
		"hauls": [{"path": PackedVector2Array([house2, Vector2(30, 40), stall]), "n": 6}, {"path": PackedVector2Array([house, stall]), "n": 0}],
	}
	var res := Track.marks(F)
	ok(res.marks.size() == 3, "one mark a place: two houses and a stall (%d)" % res.marks.size())
	var m := at(res, house)
	ok(bool(m.stuck), "the house with fish left over is marked stuck")
	ok(m.lines[0] == "3 left here: waiting for a carrier", "its first line says how many and why (%s)" % str(m.lines))
	ok(m.lines.size() == 2 and m.lines[1] == "makes 8 a day", "and then what it makes a day")
	ok("maker" in m.roles and "stuck" in m.roles, "it counts as a maker and as stuck")
	ok(not bool(at(res, house2).stuck) and at(res, house2).lines == ["makes 6 a day"], "the other house is plain")
	ok(at(res, stall).lines == ["9 sold, 2 left"], "the stall says sold and left (%s)" % str(at(res, stall).lines))
	ok(res.lines.size() == 1 and int(res.lines[0].n) == 6, "one line: the load that moved; none for a load of nothing")
	var leaves := false
	for ln in res.lines:
		leaves = leaves or (ln.path[0] as Vector2).distance_to(house) < 0.3
	ok(not leaves, "no line leaves the stuck house")
	# a stored good: the heap, a site it is promised to, a queue at a quarry, a sea route
	var store := Vector2(0, 0)
	var quarry := Vector2(50, 0)
	var site := Vector2(-20, 5)
	var S := {
		"reasons": R,
		"makers": [{"at": quarry, "made": 12}],
		"users": [{"at": Vector2(5, 30), "used": 4}],
		"pool": {"at": store, "n": 60},
		"sites": [{"at": site, "n": 10}, {"at": Vector2(9, 9), "n": 0}],
		"queue": [{"at": quarry, "n": 5}],
		"idle": [{"at": Vector2(80, 80), "reason": "no_boat", "n": 2}],
		"hauls": [{"path": PackedVector2Array([quarry, store]), "n": 7}, {"path": PackedVector2Array([Vector2(80, 80), Vector2(300, 80)]), "n": 20, "sea": true}],
	}
	res = Track.marks(S)
	ok(at(res, store).lines == ["60 held by the town"], "the town's heap says what is held")
	ok(at(res, site).lines == ["10 promised here"] and at(res, site).roles == ["site"], "a site says what is promised to it")
	ok(at(res, Vector2(9, 9)).is_empty(), "a site promised none of it has no mark")
	ok(at(res, quarry).lines == ["5 waiting for a carrier", "makes 12 a day"] and bool(at(res, quarry).stuck), "stone lying at the quarry is stuck, with the amount (%s)" % str(at(res, quarry).lines))
	ok(at(res, Vector2(80, 80)).lines == ["no boat"] and bool(at(res, Vector2(80, 80)).stuck), "a route with no boat is stuck at its dock, with the reason")
	ok(at(res, Vector2(5, 30)).lines == ["uses 4 a day"], "a user says what it uses")
	ok(res.lines.size() == 2 and bool(res.lines[1].sea) and not bool(res.lines[0].sea), "a land load and a sea load")
	# the queue is not said twice when the idle list already tells it
	S.idle.append({"at": quarry, "reason": "no_carrier", "n": 5})
	res = Track.marks(S)
	ok(at(res, quarry).lines == ["5 left here: waiting for a carrier", "makes 12 a day"], "the waiting goods are said once (%s)" % str(at(res, quarry).lines))
	S.idle[-1].n = 0
	res = Track.marks(S)
	ok(at(res, quarry).lines == ["5 waiting for a carrier", "makes 12 a day"], "a reason with no amount gives way to the queue's line (%s)" % str(at(res, quarry).lines))
	# houses in a row that say the same become one mark
	var row := {"reasons": R, "makers": [{"at": Vector2(0, 0), "made": 18}, {"at": Vector2(6, 0), "made": 18}, {"at": Vector2(12, 0), "made": 18}, {"at": Vector2(60, 0), "made": 18}, {"at": Vector2(3, 3), "made": 7}]}
	var rr := Track.marks(row)
	ok(rr.marks.size() == 2, "four houses close together share one picture; the far one stays (%d)" % rr.marks.size())
	ok(int(rr.marks[0].count) == 4 and (rr.marks[0].at as Vector2).distance_to(Vector2(5.25, 0.75)) < 0.1, "it stands in their middle (%s)" % str(rr.marks[0].at))
	# L1b: one number a mark, how many are there now; shared numbers add up; a plain 0 and a red 0
	var two := Track.marks({"reasons": R, "stalls": [{"at": Vector2(0, 0), "stock": 6, "sold": 4}, {"at": Vector2(5, 0), "stock": 9, "sold": 4}, {"at": Vector2(90, 0), "stock": 7, "sold": 7}],
		"idle": [{"at": Vector2(200, 0), "reason": "no_boat", "n": 0}, {"at": Vector2(300, 0), "reason": "no_carrier", "n": 3}]})
	var pair: Dictionary = at(two, Vector2(2.5, 0))
	ok(int(pair.get("n", -1)) == 7 and int(pair.get("count", 0)) == 2, "two stalls side by side share one badge: 2 + 5 = %d" % int(pair.get("n", -1)))
	var sold_out: Dictionary = at(two, Vector2(90, 0))
	ok(int(sold_out.n) == 0 and not bool(sold_out.red), "a stall sold out shows a plain 0")
	var no_boat: Dictionary = at(two, Vector2(200, 0))
	ok(int(no_boat.n) == 0 and bool(no_boat.red), "a fisher with no boat shows a red 0")
	ok(int(at(two, Vector2(300, 0)).n) == 3 and bool(at(two, Vector2(300, 0)).red), "goods waiting for a carrier: a red 3")
	ok(Track.words_at(two, Vector2(0, 0)) == ["4 sold, 2 left"], "the words go to the card, place by place (%s)" % str(Track.words_at(two, Vector2(0, 0))))
	ok(int(at(res, store).n) == 60 and not bool(at(res, store).red), "a stored good shows its real count (%d)" % int(at(res, store).n))
	ok(int(Track.tally(rr).maker) == 5 and int(Track.tally(rr).marks) == 5, "the count still counts every house")
	var t := Track.tally(res)
	ok(int(t.stuck) == 2 and int(t.maker) == 1 and int(t.holder) == 1 and int(t.site) == 1 and int(t.lines) == 2, "the tally counts them (%s)" % str(t))
	ok(Track.marks({}).marks.is_empty() and Track.marks({}).lines.is_empty(), "a town with nothing of it shows nothing")
	for g in C.icons:
		ok(GameUI.icon(str(C.icons[g])) != null, "the borrowed picture for %s exists" % g)
	# X4: a boat's fish starts at its landing place; the house it belongs to is kept for the card
	var boat := Track.marks({"reasons": R, "hauls": [{"path": PackedVector2Array([Vector2(100, 0), stall]), "n": 5, "kind": "store", "home": house}]})
	ok(boat.lines.size() == 1 and boat.lines[0].path[0] == Vector2(100, 0) and boat.lines[0].home == house, "a fish trip starts at the boat and still knows its house")
	ok(not res.lines[0].has("home"), "other trips have none")
	print("%d checks, %d failed" % [n, bad])
	quit(1 if bad else 0)
