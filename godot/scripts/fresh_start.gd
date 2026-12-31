class_name FreshStart
extends RefCounted
## K1 (depth run): the fresh-start game. A scripted player that starts a new game and plays
## it forward day by day with NOTHING added by hand: no coin, stone, wood or families are ever
## given to a town. It only does what a player can do (place, draw a lane, approve plots, give
## a house a trade, spend a point, load a boat, set a route, set the trade post, place a camp)
## and then lets the game's own clock run. The plan it follows is data: data/fresh_start.json.
##
## It is the yardstick for the depth run: every chunk that adds a step to the game adds it to
## the plan, and a chunk that breaks this game is not finished.
##
## C1 (v1.354): it plays the way Adam plays. Plots are drawn: every plot of the town comes from a shape clicked on the ground with the
## Plots tool, ticked, and approved with the hammer, all with the real mouse and keys (scripts/fresh_plots.gd). Nothing else gives a plot,
## so when that tool breaks this game stops and says at which step. Clicks need a window. The old way (plots suggested along every road,
## approved with the brush) is kept behind --freshold and needs none.
##
## Run: tools/run/fresh_start.sh         (his way; --old: the old way), or
##      godot --path godot -- --play --freshstart                          (prints, then quits)
##      godot --headless --path godot -- --play --freshstart --freshold    (the old way)
##      add --freshdays=N to stop after N days (for pictures), --freshquiet for marks only; his way also --freshsay for a line about every
##      shape, and --freshlook to see him at it (slower: the 3D picture is off otherwise).

const Hand := preload("res://scripts/fresh_plots.gd")

## C1: checks and pictures that go with --freshstart and were written for the town of the old way: they look for suggested plots and for
## houses at places they know, and many run without a window. With one of these the old way is played (his_way below).
const OLD_TOWN := ["--annextest", "--aprontest", "--arrowshots", "--b5test", "--backlanetest", "--barpeek", "--bartest", "--bartime", "--berthtest",
	"--blocktest", "--boatyardplace", "--brushtest", "--buildbartest", "--buildclick", "--carrycheck", "--carryordertest", "--cartroadtest", "--changeovertest",
	"--cisterntest", "--clicktest", "--cornercheck", "--cornertest", "--cottagetest", "--directtest", "--dockhouserules", "--dockhousetest", "--entrancetest",
	"--f1test", "--f2test", "--f3test", "--f4night", "--f4test", "--facetest", "--fixedtest", "--floatcheck", "--foodpicktest", "--foundclick", "--freezetest",
	"--gathertest", "--ghosttest", "--gorgonatest", "--gozzotest", "--hilllane", "--housecard", "--hullshow", "--isleclick", "--k1test", "--l2check",
	"--l3test", "--l4test", "--l5test", "--l6test", "--laddertest", "--landroadtest", "--layersclick", "--layertest", "--leveltest", "--markettest",
	"--mooredcheck", "--moverscheck", "--mulelocktest", "--o1pc", "--o1test", "--ostest", "--osteria", "--p1test", "--pavingtest",
	"--piazzaall", "--piazzaplots", "--piazzashots", "--piazzettatest", "--pierrules", "--piertest", "--plotdump", "--plotedittest", "--propcheck",
	"--pzleveltest", "--pzmarkettest", "--ramptest", "--roundtest", "--savetest", "--secondwellonly", "--secondwelltest", "--slopetest", "--smallstabletest",
	"--smokeburn", "--smokecheck", "--storeclick", "--switchtest", "--tartanashow", "--trackfacts", "--tracktest", "--u1test", "--u2test", "--w1test",
	"--waterlinetest", "--wellclick", "--whyno"]
## The flags among those, and others, that have more to do when the scripted game is over: the game stays open for them (they quit themselves).
const GOES_ON := ["--annextest", "--aprontest", "--arrowshots", "--b5test", "--backlanetest", "--barpeek", "--bartest", "--berthtest", "--blocktest",
	"--buildbartest", "--buildclick", "--carrycheck", "--carryordertest", "--cartroadtest", "--changeovertest", "--cisterntest", "--cornercheck",
	"--cornertest", "--cottagetest", "--directtest", "--dockhousetest", "--entrancetest", "--f1test", "--f2test", "--f3test", "--f4night", "--f4test",
	"--facetest", "--fixedtest", "--floatcheck", "--foodpicktest", "--foundclick", "--freezetest", "--gathertest", "--ghosttest", "--gorgonatest",
	"--gozzotest", "--hilllane", "--housecard", "--hullshow", "--isleclick", "--l2check", "--l3test", "--l4test", "--l5test", "--l6test", "--laddertest",
	"--landroadtest", "--layersclick", "--leveltest", "--markettest", "--mooredcheck", "--moverscheck", "--mulelocktest", "--o1pc", "--o1test",
	"--osteria", "--p1test", "--pavingtest", "--pdsave", "--piazzaall", "--piazzaplots", "--piazzashots", "--piazzettatest", "--piertest", "--plotdump",
	"--plotedittest", "--propcheck", "--pzleveltest", "--pzmarkettest", "--ramptest", "--roundtest", "--savetest", "--secondwellonly", "--secondwelltest",
	"--shots", "--slopetest", "--smallstabletest", "--smokeburn", "--smokecheck", "--storeclick", "--switchtest", "--tartanashow", "--tracktest", "--u1test",
	"--u2test", "--w1test", "--waterlinetest", "--wellclick", "--whyno"]

static var cfg := {}

var field: PlotField
var main: Node = null             # C1: main.gd, for the real mouse and keys (his way only)
var drawn := false                # C1: his way: plots are drawn with the Plots tool
var hand = null                   # C1: what draws them (fresh_plots.gd)
var _more_day := {}               # C1: town id -> the day he last drew more shapes because that town had no room
var _trees_from := 0             # GROW1: the day from which only his young trees were waited for; 0 = never
var _no_ground := ""              # C1: why the last shapes did not give the free places he wanted
var day := 0
var step_i := 0
var towns := [0]                  # the script's towns in the order it founded them -> town id
var approved_ups := 0             # M6: houses the script approved that moved up
var refused_ups := 0              # M6: days on which some approved house could not be paid for
var marks := {}                   # milestone -> the day it was reached
var curve := []                   # one entry a day: {"day", "towns": {tid: {...}}, "did": [..]}
var blocked := ""                 # why the next step could not be done today
var last_done_day := 0
var _did := []
var _route = null
var _camp = null
var _site = null
var quiet := false
var _last_stored := -99
var _courses := []                # K2: courses of boats that have landed (the founding boat)


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/fresh_start.json"))
		var other := "res://data/fresh_start_%s.json" % Lands.home  # CT1: another land has its own plan
		if Lands.other() and FileAccess.file_exists(other):
			cfg.merge(JSON.parse_string(FileAccess.get_file_as_string(other)), true)


## C1: a flag of a list that is among the game's flags ("" = none; "--shots" is also "--shots=<folder>").
static func _one_of(flags: Array, args: Array) -> String:
	for a in args:
		if flags.has(str(a).get_slice("=", 0)):
			return str(a).get_slice("=", 0)
	return ""


## C1: why this run plays the scripted game the old way ("" = it does not: it plays Adam's way).
static func old_why(args: Array) -> String:
	if args.has("--freshold"):
		return "--freshold asks for it"
	if args.has("--noplotdraw"):
		return "--noplotdraw switches Draw plots off"
	var a := _one_of(OLD_TOWN, args)
	return "" if a == "" else "%s was written for that town" % a


## C1: does this run play the scripted game Adam's way?
static func his_way(args: Array) -> bool:
	return args.has("--freshstart") and old_why(args) == ""


## Does a flag of this run have more to do when the scripted game is over? (else the game quits; "x--shots" only keeps it open)
static func goes_on(args: Array) -> bool:
	return _one_of(GOES_ON, args) != "" or args.any(func(a): return str(a).contains("--shots"))


## C1: what the Plots tool did not do, at which step of the plan ("" = nothing is broken).
func broken() -> String:
	if hand == null or str(hand.broke) == "":
		return ""
	return "at %s, day %d: %s" % [_step_words(), day, str(hand.broke)]


func _step_words() -> String:
	if step_i >= (cfg.plan as Array).size():
		return "the end of the plan"
	return "step %d of %d (%s)" % [step_i + 1, (cfg.plan as Array).size(), str(cfg.plan[step_i].get("say", " ".join(PackedStringArray([str(cfg.plan[step_i].do), str(cfg.plan[step_i].get("kind", cfg.plan[step_i].get("trade", "")))])))).strip_edges()]


## C1: his way of approving plots: shapes drawn along the town's lanes until it has `free` free places, or no ground is left beside them (then the
## game goes on with what it has). Returns what the Plots tool did not do that it must ("" = nothing).
func _draw(tid: int, free: int, about := "") -> String:
	var shapes: int = hand.shapes
	var homes: int = hand.homes
	var why: String = await hand.draw(tid, free)
	if broken() != "":
		return str(hand.broke)
	_no_ground = why
	var n: int = hand.homes - homes
	if hand.shapes > shapes:
		field.refresh(false)
		_say("%d shape%s drawn%s: %d house%s planned and approved with the hammer; %d free places in %s%s" % [hand.shapes - shapes, "" if hand.shapes - shapes == 1 else "s", about, n, "" if n == 1 else "s", hand.room(tid), str(Towns.book(tid).name), "" if why == "" else " (%s)" % why])
	return ""


## C1: a town with hardly a free place left gets more shapes, where there is ground: when the next step waits for families or a plain home
## there, and a town founded later as soon as more people would come (the plan has plot steps for the first town, and only a lane for the others).
func _more_room() -> void:
	var M: Dictionary = cfg.drawn.more
	var waits := -1
	if step_i < (cfg.plan as Array).size() and (M.when as Array).any(func(w): return blocked.contains(str(w))):
		waits = _tid(cfg.plan[step_i])
	for i in towns.size():
		var tid := int(towns[i])
		if not bool(Towns.book(tid).founded) or hand.room(tid) >= int(M.below) or day - int(_more_day.get(tid, -99)) < int(M.every):
			continue
		var come: bool = i > 0 and Approval.rate(Play.families(tid), float(field.approval_by.get(tid, {}).get("score", 0))) > 0.0
		if tid != waits and not come:
			continue
		if field.plots.houses.filter(func(h): return h.kind != "annex" and int(h.get("town", 0)) == tid).size() >= int(M.homes_most):
			continue
		_more_day[tid] = day
		await _draw(tid, int(M.free), " because %s" % ("the next step waits" if tid == waits else "the town is full"))
		if broken() != "":
			return


## O11 step 4: the next step has waited for days for a home, and there is no ground left beside the lanes: a player would not wait for ever, he would lay his next lane now. So does the script: the town's next
## lane with plots along it comes before the step that waits. (One woodcutter more than in the run before, and the game stood still from day 35 on with 1,600 coin in the purse.)
func _stuck_for_ground() -> void:
	var M: Dictionary = cfg.drawn.more
	var plan: Array = cfg.plan
	if step_i >= plan.size() or day - last_done_day < int(M.lane_after) or not (M.when as Array).any(func(w): return blocked.contains(str(w))):
		return
	var tid := _tid(plan[step_i])
	if tid < 0 or int(Play.room_by.get(tid, 0)) >= int(M.below) or (drawn and _no_ground == ""):   # (the old way draws no plots of its own: the plan's lanes are all it has)
		return
	for i in range(step_i + 1, plan.size()):
		if str(plan[i].do) == "lane" and plan[i].has("brush_side") and _tid(plan[i]) == tid:
			var s: Dictionary = plan[i]
			plan.remove_at(i)
			plan.insert(step_i, s)
			_say("no ground left beside the lanes, and the next step waits: the lane of step %d is laid now" % (i + 1))
			return


func _v(q: Array, isle := "") -> Vector2:
	var p := Vector2(q[0], q[1])
	if isle != "":
		p += Island.isles[Island.index_of(isle)].at as Vector2
	return p


func _tid(s: Dictionary) -> int:
	return int(towns[int(s.get("town", 0))]) if int(s.get("town", 0)) < towns.size() else -1


## Z1 (stone and quay run): something waits only because too few families are free (settlers for a founding boat, a boatwright
## for a boat on order). After a few days a player would take a family off its job; so does the script (`free_hands` in the
## plan file). Uses only what a player can do.
var _short := {}                  # what waits -> [days it has waited, the last of them]
func _free_hands(tid: int, wanted: int, what: String) -> void:
	var lack: int = wanted - field.jobless_homes(tid).size()
	var was: Array = _short.get(what, [0, -1])
	if lack <= 0:
		_short.erase(what)
		return
	if int(was[1]) != day:
		_short[what] = [int(was[0]) + 1, day]
	if int(_short[what][0]) <= int(cfg.free_hands.after):
		return
	for tr in cfg.free_hands.trades:
		while lack > 0:
			var at_it: Array = field.plots.houses.filter(func(h): return h.kind != "annex" and int(h.get("town", 0)) == tid and str(h.get("use", "home")) == str(tr))
			if at_it.size() < 2:
				break
			field.picked = at_it[-1].m
			if field.choose_function("home") != "":
				break
			_say("too few families are free (%s): the house at %s is no longer a %s" % [what, at_it[-1].m, str(Trades.cfg.trades[tr].name)])
			lack = wanted - field.jobless_homes(tid).size()
	field.close_picker()


func _say(what: String) -> void:
	_did.append(what)
	print("Fresh start: day %d: %s" % [day, what])


func _mark(name: String) -> void:
	if not marks.has(name):
		marks[name] = day
		print("Fresh start: day %d: REACHED: %s" % [day, str(cfg.marks.get(name, name))])


## Plain homes of a town with a family in them, nearest `near` first.
func _plain(tid: int, near: Vector2) -> Array:
	var out: Array = field.plots.houses.filter(func(h): return h.kind != "annex" and str(h.get("use", "home")) == "home" and int(h.get("town", 0)) == tid and int(Play.homes.get(Play.plot_id(h), 0)) > 0)
	out.sort_custom(func(a, b): return (a.m as Vector2).distance_squared_to(near) < (b.m as Vector2).distance_squared_to(near))
	return out


## Try to place `kind` at `at`, then on rings round it. "" if placed, else the last reason.
## A reason about coin or stone stops the search at once: the script waits for the town.
func _place(kind: String, at: Vector2, tid: int, step_m: float, rings: int) -> String:
	field.show_town(tid)
	var poor := Coin.cannot_afford(kind, tid)
	if poor != "":
		return poor
	var why := "not tried"
	for ring in range(0, rings + 1):
		for k in (1 if ring == 0 else 16):
			if why == "":
				break
			why = field.place_service(kind, at + Vector2.from_angle(TAU * k / 16.0) * step_m * ring)
			if why == "" and not Towns.is_well(kind) and not field.services[-1].has("outpost") and int(field.services[-1].get("town", tid)) != tid:
				field.remove_service(field.services[-1].at)       # it fell to another town: not what the plan meant
				why = "it would belong to another town"
	return why


func _brush_lane(lane: Array, side: float, step_m: float) -> void:
	field._hover_ok = true
	for i in lane.size() - 1:
		var a: Vector2 = lane[i]
		var b: Vector2 = lane[i + 1]
		var n := (b - a).normalized().orthogonal()
		var along := 0.0
		while along < a.distance_to(b):
			for sd in [-1.0, 1.0]:
				field._hover = a.lerp(b, along / a.distance_to(b)) + n * sd * side
				field._paint(false)
			along += step_m


## One step of the plan. Returns "" when it is done, else why it must wait.
## S3: the script wants one more boat of this kind at work in this town. "" = one is free; else
## it orders one at the boatyard (if none of that kind is on order) and says what it waits for.
var boats_ordered := 0
func _want_boat(tid: int, kind: String) -> String:
	if not Boatyard.on or field.boat_free_why(tid, kind) == "":
		return ""
	var b := Towns.book(tid)
	if field.town_boatyards(tid).is_empty():
		return "waiting for a boatyard in %s to build a %s" % [str(b.name), kind]
	for o in Boatyard.orders(b):
		if str(o.kind) == kind:
			_free_hands(tid, 1, "a boatwright")
			return "waiting for the boatyard of %s to finish a %s (%d days of work left; %d boatwright(s), %d free families, %d on order)" % [str(b.name), kind, int(o.left), field.boatwrights(tid).size(), field.jobless_homes(tid).size(), Boatyard.orders(b).size()]
	var why: String = field.order_boat(tid, kind)
	if why != "":
		return "cannot order a %s in %s: %s" % [kind, str(b.name), why]
	boats_ordered += 1
	_say("%s orders a %s at its boatyard; it now has %s" % [str(b.name), kind, Boatyard.words(b, field.boats_used(tid))])
	return "waiting for the boatyard of %s to build a %s" % [str(b.name), kind]


## K7, step 4: builds a terrace wall from about `at` to about `to` and plants it. It looks as a player looks: where the hill or what stands
## there leaves no room for `long` metres of wall, a little further on (rings of `step` metres).
func _terrace(s: Dictionary, tid: int) -> String:
	var tool: TerraceTool = field.terraces()
	var isle := str(s.get("island", ""))
	var from := _v(s.at, isle)
	var way := _v(s.to, isle) - from
	var stop := Terraces.town_stop(field, from, 110.0)
	var best := {}
	var why := "no room for a terrace there"
	tool.crop = str(s.crop)                                    # (O13: he looks where it grows)
	for ring in range(0, int(s.get("rings", 6)) + 1):
		for k in (1 if ring == 0 else 12):
			var q := from + Vector2.from_angle(TAU * k / 12.0) * float(s.get("step", 3.0)) * ring
			var on_it := Terraces.snap(q)
			if on_it.is_empty() or tool.not_here(q) != "":
				continue
			var plan := Terraces.Draft.new(on_it.at, stop, on_it.K).to(on_it.at + way)
			if plan.ok and float(plan.long) >= float(s.long) and Terraces.joins(plan).is_empty():
				best = {"from": on_it.at, "to": plan.at, "stone": int(plan.stone), "long": float(plan.long)}
				break
		if not best.is_empty():
			break
	if best.is_empty():
		return why
	var b := Towns.book(tid)
	if int(b.stock.get("stone", 0)) < int(best.stone):
		return "waiting for %d stone in %s for a terrace wall of %d m (it has %d)" % [int(best.stone), str(b.name), roundi(best.long), int(b.stock.get("stone", 0))]
	var n := Terraces.walls.size()
	if drawn:
		why = await hand.wall(best.from, best.to, str(s.crop))
	else:                                                     # (the old way needs no window: the tool itself, without the mouse)
		field.set_tool("terrace")
		tool.choose(str(s.crop))
		for q in [best.from, best.to]:
			field._hover = q
			tool.click()
		tool.finish()                                          # (TH1: it is a plan now, and this builds it)
		field.set_tool("select")
		why = "" if Terraces.walls.size() > n else tool.said
	if why != "":
		return why
	var w: Dictionary = Terraces.walls[-1]
	field.refresh(false)
	_say("%s builds a terrace: a wall of %d m from (%.0f, %.0f) for %d stone, %d m2 of flat ground, planted with %s; stone now %d" % [str(b.name), roundi(best.long), best.from.x, best.from.y, int(w.paid), roundi(Terraces.area(w)), str(Terraces.crop_of(str(w.next_crop if Terraces.under_way(w) else w.crop)).what), int(b.stock.get("stone", 0))])
	return ""


func _do(s: Dictionary) -> String:
	if bool(s.get("_done", false)):
		return ""
	var tid := _tid(s)
	if tid < 0:
		return "the town this step is for does not exist yet"
	var b := Towns.book(tid)
	if s.has("families") and Play.families(tid) < int(s.families):
		return "waiting for %d families in %s (it has %d)" % [int(s.families), str(b.name), Play.families(tid)]
	if s.has("purse_spare") and int(b.purse) < int(s.purse_spare) + (Coin.cost(str(s.kind)) if s.has("kind") else 0):
		return "waiting for %d coin to spare in %s (purse %d)" % [int(s.purse_spare), str(b.name), int(b.purse)]
	match str(s.do):
		"place":
			if Households.for_looks(str(s.kind)):                    # HEATHEN1: begun with --begin=faith:none it builds no shrine and no church
				_say("%s builds no %s: nobody asks for one" % [str(b.name), str(Households.cfg.services[s.kind].name)])
				return ""
			var why := _place(str(s.kind), _v(s.at, str(s.get("island", ""))), tid, float(s.get("step", 3.0)), int(s.get("rings", 14)))
			if why == "":
				_say("%s builds a %s (%s) at %s; purse now %d" % [str(b.name), str(Households.cfg.services[s.kind].name), Coin.price(str(s.kind)), field.services[-1].at, int(b.purse)])
			return why
		"lane":
			var lane := []
			for q in s.pts:
				lane.append(_v(q, str(s.get("island", ""))))
			if s.has("to_last"):                                # the lane ends at the door of the thing just built
				lane.append(field.services[-1].at as Vector2)
			field.plots.add_path(lane, false)
			field.refresh()
			if s.has("brush_side") and drawn:                   # C1: his way: a shape or more along the new lane
				_say("a lane is drawn")
				await _draw(tid, int(s.free), " along it")
				return str(hand.broke)
			if s.has("brush_side"):
				_brush_lane(lane, float(s.brush_side), float(s.get("brush_step", 4.0)))
				field.refresh(false)
			_say("a lane is drawn%s" % (" and the plots along it approved" if s.has("brush_side") else ""))
			return ""
		"brush":
			if drawn:                                         # C1: his way: shapes along the lanes, nearest the well first (the spots of the step are the old way's)
				return await _draw(tid, int(s.free))
			field._hover_ok = true
			for q in s.pts:
				field._hover = _v(q, str(s.get("island", "")))
				field._paint(false)
			field.refresh(false)
			_say("plots approved with the brush: %d free places in %s" % [int(Play.room_by.get(tid, 0)), str(b.name)])
			return ""
		"terrace":                                          # K7, step 4: a terrace wall, planted
			return await _terrace(s, tid)
		"function":
			var plain := _plain(tid, _v(s.near, str(s.get("island", ""))))
			if plain.size() <= int(s.get("keep_plain", cfg.keep_plain)) + _staff_wanted(tid):
				return "waiting for a plain home to make a %s family (%s has %d plain homes; %d are kept for selling and carrying)" % [str(s.trade), str(b.name), plain.size(), int(s.get("keep_plain", cfg.keep_plain))]
			var why := "no plain home"
			for h in plain:
				field.picked = h.m
				why = field.choose_function(str(s.trade))
				if why == "":
					_say("the house at %s becomes a %s" % [h.m, str(Trades.cfg.trades[s.trade].name)])
					break
			field.close_picker()
			if why == "":
				field.refresh(false)
			return why
		"press":                                            # O2: a plain home becomes an olive press, as with the place tool
			var homes := _plain(tid, _v(s.near, str(s.get("island", ""))))
			if homes.size() <= int(s.get("keep_plain", cfg.keep_plain)) + _staff_wanted(tid):
				return "waiting for a plain home to make an olive press (%s has %d plain homes)" % [str(b.name), homes.size()]
			var why_p: String = field.presses().make(homes[0])
			if why_p == "":
				field.refresh(false)
				_say("the house at %s becomes an olive press (%s); purse now %d" % [homes[0].m, Coin.price("olive_press"), int(b.purse)])
			return why_p
		"explore":                                          # X3: send a boat to chart an island
			if Chart.known(str(s.island)):
				return ""
			if Chart.going(str(s.island)):
				return ""
			var why_e: String = field.explore(tid, str(s.island), str(s.get("boat", "gozzo")))
			if why_e != "":
				return "waiting to explore %s: %s" % [str(s.island), why_e]
			_say("%s sends a %s to chart %s (%d m, %d s out); purse now %d" % [str(b.name), str(s.get("boat", "gozzo")), str(s.island), int(field.explore_metres), int(Chart.trips[-1].secs), int(b.purse)])
			return ""
		"charted":                                          # X3: wait until a boat has reached the island
			if not Chart.known(str(s.island)):
				return "waiting for the exploring boat to reach %s" % str(s.island)
			_say("%s is charted" % str(s.island))
			_mark("charted")
			return ""
		"place_over_water":                                 # X4: a building partly over the water, on a footing
			field.show_town(tid)
			var poor_w := Coin.cannot_afford(str(s.kind), tid)
			if poor_w != "":
				return poor_w
			WaterBuild.ready()                                 # (a player's store house stands on dry ground since v1.591; here it still tries out the building over the water)
			var kinds: Array = WaterBuild.cfg.kinds
			WaterBuild.cfg.kinds = kinds + [str(s.kind)]
			var why_w := "no spot by the water was found"
			var at0 := _v(s.at, str(s.get("island", "")))
			for ring in range(0, int(s.get("rings", 14)) + 1):
				for k in (1 if ring == 0 else 16):
					var q: Vector2 = at0 + Vector2.from_angle(TAU * k / 16.0) * float(s.get("step", 2.0)) * ring
					var w: String = field.place_service(str(s.kind), q)
					if w == "":
						var sv: Dictionary = field.services[-1]
						if sv.has("over_water") and int(sv.get("town", tid)) == tid:
							_say("%s builds a %s out over %.1f m of water at %s (footing %d stone); purse now %d" % [str(b.name), str(s.kind), float(sv.over_water.depth), sv.at, int(sv.over_water.stone), int(b.purse)])
							_mark("over_water")
							WaterBuild.cfg.kinds = kinds
							return ""
						field.remove_service(sv.at)
					elif w.contains("stone more"):
						why_w = w
			WaterBuild.cfg.kinds = kinds
			return "waiting: %s" % why_w
		"dockhouse_level":                                  # X1: raise the town's dockhouse to this level
			field.show_town(tid)
			var dh = null
			for sv in field.services:
				if str(sv.kind) == "dockhouse" and int(sv.get("town", 0)) == tid and not sv.has("site"):
					dh = sv
			if dh == null:
				return "%s has no dockhouse to raise" % str(b.name)
			while int(dh.get("level", 1)) < int(s.n):
				var why_d: String = field.raise_dockhouse(dh)
				if why_d != "":
					return "waiting: %s" % why_d
				_say("%s raises its dockhouse to level %d: its crane loads %d units a day; purse now %d" % [str(b.name), int(dh.level), Haul.crane(int(dh.level)), int(b.purse)])
			_mark("dockhouse")
			return ""
		"limit":                                            # P4: set the town's limit on a good, or its reserve
			if s.has("reserve"):
				while Limits.reserve(b, str(s.good)) < int(s.reserve):
					if Limits.change_reserve(b, str(s.good), 1) <= 0:
						return "%s cannot have a reserve" % str(s.good)
				_say("%s keeps a reserve of %d %s" % [str(b.name), Limits.reserve(b, str(s.good)), str(s.good)])
			else:
				if Limits.limit(b, str(s.good)) < int(s.n):
					Limits.change_limit(b, str(s.good), 1)
				while Limits.limit(b, str(s.good)) > int(s.n):    # N16: the kilns start at 20
					Limits.change_limit(b, str(s.good), -1)
				while Limits.limit(b, str(s.good)) >= 0 and Limits.limit(b, str(s.good)) < int(s.n):
					Limits.change_limit(b, str(s.good), 1)
				_say("%s sets a limit of %d on %s (the stock is %d)" % [str(b.name), Limits.limit(b, str(s.good)), str(s.good), int(b.stock.get(s.good, 0))])
				_limit_days[str(s.good)] = day
			field.refresh(false)
			return ""
		"perk":
			if int(b.get("points", 0)) <= 0:
				return "waiting for a development point in %s (town level %d)" % [str(b.name), int(b.get("level", 1))]
			var why: String = field.take_perk(tid, str(s.id))
			if why == "":
				_say("%s spends a development point on %s" % [str(b.name), str(Towns.perk(str(s.id)).name)])
				_mark("perk")
			return why
		"level":
			if int(b.get("level", 1)) < int(s.at_least):
				return "waiting for %s to reach town level %d: %s" % [str(b.name), int(s.at_least), ", ".join(Towns.level_missing(int(b.get("level", 1)) + 1, field.town_counts(tid), field.town_kinds(tid)))]
			return ""
		"house_level":
			var n := 0
			for h in field.plots.houses:
				if h.kind != "annex" and int(h.get("town", 0)) == tid and int(h.get("level", 1)) >= int(s.at_least):
					n += 1
			var short := {}                                       # H1: what the families one level below still miss
			for fm in field.fams_by.get(tid, []):
				if int(fm.level) == int(s.at_least) - 1:
					for nd in fm.needs:
						if not bool(fm.needs[nd].met):
							short[nd] = int(short.get(nd, 0)) + 1
			if n < int(s.get("houses", 1)):
				return "waiting for %d house(s) at level %d in %s (now %d; families by level %s; missing at the level below %s)%s" % [int(s.get("houses", 1)), int(s.at_least), str(b.name), n, str(field.town_sum.get(tid, {}).get("levels", {})), str(short), (" " + str(field.upgrade_short[tid])) if field.upgrade_short.has(tid) else ""]
			return ""
		"export", "import":
			if not field.has_trade_post(tid):
				return "no trade post"
			var post := TradePost.of(b)
			if str(s.do) == "export":
				for g in s.goods:
					if not post.export.has(g):
						TradePost.toggle_export(post, str(g))
				_say("the trade post is set to export %s" % ", ".join(post.export.keys()))
			else:
				for g in s.goods:
					TradePost.change_import(post, str(g), int(s.goods[g]) - int(post.import.get(g, 0)) / int(TradePost.cfg.import_step))
				_say("the trade post is set to import %s a call" % str(post.import))
			return ""
		"found_by_boat":
			var dock = field._dock_of(tid)
			if dock == null:
				return "no dock"
			var fbw := _want_boat(tid, str(s.boat))
			if fbw != "":
				return fbw
			var cargo: Dictionary = (s.cargo as Dictionary).duplicate()
			var lv_stone: int = field.level_cost(_v(s.well, str(s.island)))   # L1: the boat also carries the stone to level the piazza
			if lv_stone > 0:
				cargo["stone"] = int(cargo.get("stone", 0)) + lv_stone
				_say("levelling the new piazza will take %d stone: the boat carries it too" % lv_stone)
			for g in Founding.store():                              # START1: and the new town's first store
				if int(Founding.store()[g]) > 0:
					cargo[g] = int(cargo.get(g, 0)) + int(Founding.store()[g])
			var need := Voyages.coin_needed(cargo) + int(s.get("purse_left", 0))   # (UI6: a new town's well costs nothing)
			if int(b.purse) < need:
				return "waiting for %d coin in %s to load the boat (purse %d)" % [need, str(b.name), int(b.purse)]
			_free_hands(tid, int(s.settlers), "settlers")
			var why: String = field.boat_free_why(tid, str(s.boat))
			if why != "":
				return why
			field.show_town(tid)
			why = FoundFleet.send(field, tid, _v(s.well, str(s.island)), cargo, int(s.settlers), {str(s.boat): 1}).why   # UI6: as the dock card's New town page does
			if why != "":
				return why
			_site = field.services[-1]
			towns.append(int(_site.town))
			if not Voyages.list.is_empty():
				_courses.append(Voyages.list[-1].get("path", PackedVector2Array([Voyages.list[-1].a, Voyages.list[-1].b])))
			_say("%s loads %s and sends it to found a town on %s; purse now %d" % [str(b.name), Voyages.words(str(s.boat), cargo, int(s.settlers)), str(s.island), int(b.purse)])
			return ""
		"founded":
			if _site == null or _site.has("site"):
				return "waiting for the boat to land and the new town to be founded"
			var nb := Towns.book(int(_site.town))
			_say("%s is founded: purse %d, stone %d, wood %d, food for %d family-days, %d settler families to come" % [str(nb.name), int(nb.purse), int(nb.stock.get("stone", 0)), int(nb.stock.get("wood", 0)), int(nb.food), int(nb.due)])
			return ""
		"settled":
			if int(b.get("moved", 0)) < int(s.at_least):
				return "waiting for the settlers to move in (%d so far)" % int(b.get("moved", 0))
			_say("%d settler families from %s have moved into %s" % [int(b.moved), str(Towns.book(int(towns[0])).name), str(b.name)])
			_mark("founded")
			return ""
		"pier":                                                  # plan H2: a pier from the side of the town's dock, so every boat has a berth
			var dk = field._dock_of(tid)
			if dk == null:
				return "the town has no dock to build a pier from"
			var dd: Vector2 = (dk.dir as Vector2).normalized()
			var pp := Vector2(-dd.y, dd.x)
			var why_p := "no side of the dock takes a pier"
			for side in [1.0, -1.0]:
				var first: Vector2 = (dk.at as Vector2) + dd * float(s.get("along", 8.4))
				var plan: Dictionary = field.pier_plan(first, first + pp * float(side) * (1.2 + Piers.length(int(s.get("units", 3)))))
				if str(plan.why) == "" and str(plan.get("short", "")) == "":   # (W1: it waits until it can pay for all of it, as before)
					field.place_pier(plan)
					_say("%s builds a pier from its dock's side, %.1f m (%s); now: %s" % [str(b.name), float(plan.len), Piers.price(plan.cost), field.berth_words(tid)])
					return ""
				why_p = str(plan.why) if str(plan.why) != "" else str(plan.short)
			return why_p
		"route":
			if not bool(s.get("land", false)):
				var rb := _want_boat(tid, str(s.boat))
				if rb != "":
					return rb
			var to := int(towns[int(s.to)])
			var ropts := {}                                        # K3: store to store, at a set frequency
			if s.has("every"):
				ropts["every"] = int(s.every)
			if bool(s.get("from_store", false)) and not field.town_stores(tid).is_empty():
				ropts["from_store"] = str(field.town_stores(tid)[0].key)
			if bool(s.get("to_store", false)) and not field.town_stores(to).is_empty():
				ropts["to_store"] = str(field.town_stores(to)[0].key)
			var made: Dictionary = Routes.add(tid, to, str(s.good), str(s.boat), field.docks_by_town(), ropts)
			if str(made.why) != "":
				return str(made.why)
			_route = made.route
			_say("a route is set up: %s" % field.route_lines(made.route, field.town_names()).replace("\n", "; "))
			return ""
		"route_runs":
			var to := int(towns[int(s.to)])
			var got := 0
			for st in field.trade_by.get(to, {}).get("stalls", []):
				if str(st.get("good", "")) == str(s.good):
					got += int(st.get("brought", 0))
			if got <= 0 and int(Towns.book(to).stock.get(str(s.good), 0)) <= 0:
				return "waiting for the route to bring %s to %s" % [str(s.good), str(Towns.book(to).name)]
			_say("the route brought %s to %s (%d on its stall today)" % [str(s.good), str(Towns.book(to).name), got])
			_mark("route")
			return ""
		"traded":
			var post := TradePost.of(b)
			if (post.get("last", {}).get("sold", {}) as Dictionary).is_empty():
				return "waiting for the trading ship to buy something"
			_say("the trading ship called: %s" % TradePost.words(post.last))
			_mark("trade")
			return ""
		"outpost":
			var ob := _want_boat(tid, str(s.boat))
			if ob != "":
				return ob
			field.show_town(tid)
			var poor := Coin.cannot_afford("outpost", tid)
			if poor != "":
				return poor
			var spot := _v(s.at, str(s.island))
			var why := "not tried"
			for ring in range(0, 8):
				for k in (1 if ring == 0 else 12):
					if why != "":
						why = field.place_service("outpost", spot + Vector2.from_angle(TAU * k / 12.0) * 5.0 * ring)
			if why != "":
				return why
			_camp = field.services[-1]
			_camp.outpost.boat = str(s.boat)
			_camp.outpost.workers = int(s.workers)
			_camp["_stock0"] = int(b.stock.get(str(Outposts.cfg.kinds[_camp.outpost.kind].good), 0))
			_say("%s sets up a %s on %s with a %s and %d worker families" % [str(b.name), str(Outposts.cfg.kinds[_camp.outpost.kind].name), str(s.island), str(s.boat), int(s.workers)])
			return ""
		"outpost_runs":
			if _camp == null or int(_camp.outpost.get("brought_all", 0)) <= 0:
				return "waiting for the camp's boat to bring something home%s" % ((": " + Outposts.words(_camp.outpost)) if _camp != null else "")
			_say("the camp's boat came home: %s" % Outposts.words(_camp.outpost))
			_mark("outpost")
			return ""
	return "the plan has a step the script does not know: %s" % str(s.do)


var _store_full := {}                       # SH1: a town -> for how many days its makers have had to wait for room in its store houses

## SH1: the player's reflex when a store house's card says that it is full: raise it a level; when all are at the top, one more beside it (data: reflex.store).
func _store_room(tid: int, S: Dictionary) -> void:
	if S.is_empty():
		return
	var n := 0
	for w in CarryNow.waiting(LiveFish.towns.get(tid, {})):
		if str(w.why) == "full" and str(w.good) in S.goods:
			n += int(w.n)
	_store_full[tid] = int(_store_full.get(tid, 0)) + 1 if n >= int(S.crates) else 0
	if int(_store_full[tid]) < int(S.days):
		return
	var all := []
	for sv in field.services:
		if str(sv.kind) == "store_house" and int(sv.get("town", 0)) == tid and not sv.has("site"):
			all.append(sv)
	for sv in all:
		if not field.store_cost(sv).is_empty():
			if int(Towns.book(tid).purse) >= int(S.keep_coin) and field.raise_store(sv) == "":
				_say("%s: %d crates waited for room %d days running: a store house is raised to level %d" % [str(Towns.book(tid).name), n, int(S.days), int(sv.level)])
				_store_full[tid] = 0
			return


var _salt_idle := {}                        # a town -> for how many days its salting house has had nothing to salt


## What a player does without thinking: when several families go short of something a trade
## makes, one more plain home is given that trade (data: reflex). One house a day per town.
func _reflex() -> void:
	var R: Dictionary = cfg.reflex
	var RC: Dictionary = R.get("carry", {})                    # C1: goods wait for a carrier several days running: a mule stable
	for a in OS.get_cmdline_user_args():                       # (--freshstable=14,10: elsewhere, to see how much hangs on a few metres)
		if a.begins_with("--freshstable="):
			RC["off"] = Array(a.get_slice("=", 1).split(",")).map(func(x): return float(x))
	for tid in towns:
		for wy in field.trade_by.get(int(tid), {}).get("why", []):   # S3: fisher families with no boat: order a gozzo
			if str(wy.reason) == "no_hull":
				_want_boat(int(tid), "gozzo")
				break
		var short: bool = not BuildLive.late(int(tid)).is_empty() or _waited(int(tid)) >= int(RC.get("waits_least", 1 << 30))   # (O11 step 6: a building site for which nobody has come for a long time; step 9: so many crates waited at dusk)
		_carry_short[tid] = (int(_carry_short.get(tid, 0)) + 1) if short else 0
		_store_room(int(tid), R.get("store", {}))
		if short:
			_carry_days[tid] = int(_carry_days.get(tid, 0)) + 1
		var stables := 0
		for sv in field.services:
			if Carrying.is_stable(str(sv.kind)) and int(sv.get("town", 0)) == int(tid):
				stables += 1
		var anyway: bool = stables == 0 and Play.families(int(tid)) >= int(RC.get("anyway_families", 1 << 30))   # (O11 step 6)
		if RC.is_empty() or (int(_carry_short[tid]) < int(RC.days) and not anyway) or stables >= int(RC.most) or Play.families(int(tid)) < int(RC.families_least) * (stables + 1):
			continue
		var cb := Towns.book(int(tid))
		if int(cb.purse) < Coin.cost("mule_stable") + int(RC.keep_coin):
			continue
		var was: int = Towns.active
		var why := _place("mule_stable", (cb.at as Vector2) + Vector2(float(RC.off[0]), float(RC.off[1])), int(tid), 7.0, 10)
		var st_kind := "mule_stable"
		if why != "":                                           # M1: no room or too steep for the big one: the small stable
			st_kind = "small_mule_stable"
			why = _place(st_kind, (cb.at as Vector2) + Vector2(float(RC.off[0]), float(RC.off[1])), int(tid), 7.0, 10)
		field.show_town(was)
		if why == "":
			_carry_short[tid] = 0
			if not _stable_day.has(tid):
				_stable_day[tid] = day
			_say("%s %s: it builds a %s (%s) at %s; purse now %d" % [str(cb.name), "has %d families" % Play.families(int(tid)) if anyway else "has had goods waiting for a carrier %d days running" % int(RC.days), str(Households.cfg.services[st_kind].name), Coin.price(st_kind), field.services[-1].at, int(cb.purse)])
	for word in R.get("blocked", {}):                         # the next step waits for stone (or wood): one more quarry family
		var have := 0
		for h0 in field.plots.houses:
			if h0.kind != "annex" and str(h0.get("use", "")) == str(R.blocked[word]):
				have += 1
		if have < int(R.blocked_most) and word in blocked and day - _last_stored >= int(R.blocked_every) and step_i < (cfg.plan as Array).size():
			var btid := _tid(cfg.plan[step_i])
			if btid < 0:
				btid = int(towns[0])
			var homes := _plain(btid, Towns.book(btid).at)
			if homes.size() > int(R.keep_plain) + int(Play.families(btid) * float(R.keep_share)):
				for h in homes:
					field.picked = h.m
					if field.choose_function(str(R.blocked[word])) == "":
						_say("%s is short of %s: the house at %s becomes a %s" % [str(Towns.book(btid).name), word, h.m, str(Trades.cfg.trades[R.blocked[word]].name)])
						_last_stored = day
						break
				field.close_picker()
				field.refresh(false)
	for tid in Towns.ids():                                    # KA3: the salting house stands idle for want of fish day after day: one more fishing family (a boat fewer about day 62 and it never salted a fish)
		var sh: Dictionary = Towns.book(tid).get("works_last", {}).get("salting_house", {})
		_salt_idle[tid] = int(_salt_idle.get(tid, 0)) + 1 if sh.has("note") and int(sh.note.fish) == 0 and (sh.note.why as Dictionary).is_empty() else 0   # O7: no fish was left over
		if int(_salt_idle[tid]) < int(R.salt_days):
			continue
		if field.boat_free_why(tid, "gozzo") != "":
			_want_boat(tid, "gozzo")
			continue
		var homes := _plain(tid, Towns.book(tid).at)
		if homes.size() <= int(R.keep_plain):
			continue
		homes.reverse()
		for h in homes:
			field.picked = h.m
			if field.choose_function("fishing") == "":
				_say("the salting house of %s has too little fish: the house at %s becomes a fishing family" % [str(Towns.book(tid).name), h.m])
				_salt_idle[tid] = 0
				break
		field.close_picker()
		field.refresh(false)
	for tid in Towns.ids():
		var needs: Dictionary = field.town_sum.get(tid, {}).get("needs", {})
		for need in R.needs:
			if not needs.has(need) or int(needs[need][1]) - int(needs[need][0]) < int(R.short_by):
				continue
			var plain := _plain(tid, Towns.book(tid).at)
			if plain.size() <= int(R.keep_plain) + int(Play.families(tid) * float(R.keep_share)) + _staff_wanted(tid):
				break
			var done := false
			for tr in R.needs[need]:
				if need != "food" and need != "fuel" and not _stall_for(tid, str(tr)):
					continue                                         # no stall for it yet: a maker would sell nothing
				if str(tr) == "fishing" and Boatyard.on and field.boat_free_why(tid, "gozzo") != "":
					_want_boat(tid, "gozzo")                         # S3: no gozzo for one more fishing family: order one, and try the next trade meanwhile
					continue
				plain.reverse()                                     # the houses furthest out first (the middle keeps its sellers)
				for h in plain:
					if not Trades.growing(str(tr), h.get("near", {})).is_empty():
						continue                                     # GROW1: his trees bear nothing yet: that helps nobody today
					field.picked = h.m
					if field.choose_function(str(tr)) == "":
						_say("%d families in %s are short of %s: the house at %s becomes a %s" % [int(needs[need][1]) - int(needs[need][0]), str(Towns.book(tid).name), need, h.m, str(Trades.cfg.trades[tr].name)])
						done = true
						break
				field.close_picker()
				if done:
					break
			if done:
				field.refresh(false)
				break


# O11 step 9: what he sees of the live carriers, town by town: {"day", "late": {good: crates that still wait for a carrier at dusk, as nobody had time to come}, "busy": {who: [out, looks]}}.
# (Every good is carried live now, so the day's sum has nothing waiting any more, and the scripted player never bought a mule before his 50 families.)
var _carriers := {}
var _site_wait := {}                        # a town -> the longest wait of a building site for its next crate: [hours, day, place, good]


## How many crates waited at dusk, all goods together.
func _waited(tid: int) -> int:
	return LiveFish._sum((_carriers.get(tid, {}).get("late", {}) as Dictionary).values().map(func(n): return [n]))


## Every step of the clock: who is out; and once a day, at dusk, what nobody had time to fetch.
func _look_at_carriers() -> void:
	if not (RealCarry.on and LiveFish.on()):
		return
	var dawn := float(Coin.cfg.day.dawn_hour)
	var dusk := float(Coin.cfg.day.dusk_hour)
	for tid in LiveFish.towns:
		var T: Dictionary = LiveFish.towns[tid]
		if not T.has("plan") or not T.has("busy"):
			continue
		var C: Dictionary = _carriers.get_or_add(tid, {"day": -1, "late": {}, "busy": {}, "was": {}, "done": -1})
		if int(C.day) != int(T.day):
			C.day = int(T.day)
			C.was = C.busy
			C.busy = {}
		var t := float(T.hour)
		if t < dawn:
			continue
		if t < dusk:
			var plan: Dictionary = T.plan.get("carriers", {})
			for k in ["porter", "mule", "cart"]:
				var B: Array = (C.busy as Dictionary).get_or_add(k, [0, 0])
				B[1] += int(plan.get(k, 0))
			for id in T.busy:
				if float(T.busy[id]) > t:
					var k := str(id).get_slice(":", 0)
					(C.busy as Dictionary).get_or_add(k, [0, 0])[0] += 1
			continue
		if int(C.done) == int(T.day):
			continue
		C.done = int(T.day)
		C.late = {}
		for p in T.places:                                        # how long the slowest building site has seen no crate, looked at once a day (so the true wait may be up to a day longer; what is paid for it lies set aside in the store house)
			if str(p).begins_with("aside:"):
				for g in ["stone", "wood", "tiles", "lime"]:
					if LiveFish.held_food(T, str(p), g) > 0 and t - LiveFish.since(T, str(p), g) > float(_site_wait.get(tid, [0.0])[0]):
						_site_wait[tid] = [t - LiveFish.since(T, str(p), g), int(T.day), str(p), g]
		var D := LiveDay.of(T)
		var left := {}
		for e in D.landings:
			var n: int = mini(LiveFish.held_food(T, e.key, e.good) - e.keep, StockLive.room_at(T, e.to, e.good))
			if n > 0 and e.to != "" and bool(e.L.get("landed", false)) and is_finite(float(e.L.eff)):
				C.late[e.good] = int(C.late.get(e.good, 0)) + n
		for e in D.links:
			for g in e.goods:
				var k := "%s|%s" % [e.from, g]
				left[k] = left.get(k, LiveFish.held_food(T, e.from, g) - int(T.waiting.get(k, 0)))
				var n: int = mini(int(left[k]) - e.leave, LiveFish._cap_free(T, e.cap, "sent"))
				if e.fill >= 0:
					n = mini(mini(n, StockLive.wanted(T, e.to, g, e.fill)), StockLive.spare(T, g, e.keep_back))
				if n > 0 and is_finite(e.eff):
					left[k] = int(left[k]) - n
					C.late[g] = int(C.late.get(g, 0)) + n


## A line a day about the carrying (--freshcarry): who was out for how much of the daylight, what waited at dusk, and of the day's goods made > bought (what lies at the makers', in the stores, on the stalls).
func _carry_line(tid: int) -> String:
	var T: Dictionary = LiveFish.towns.get(tid, {})
	var C: Dictionary = _carriers.get(tid, {})
	var plan: Dictionary = T.get("plan", {}).get("carriers", {})
	var who := PackedStringArray()
	var out: Dictionary = C.get("busy", {})                    # (the day's line is written in the first hours of the next day)
	if int((out.get("porter", [0, 0]) as Array)[1]) < int((C.get("was", {}).get("porter", [0, 0]) as Array)[1]):
		out = C.was
	for k in out:
		var B: Array = out[k]
		if B[1] > 0:
			who.append("%s %d %d%%" % [k, int(plan.get(k, 0)), roundi(100.0 * B[0] / B[1])])
		elif B[0] > 0:
			who.append("%s %.1f" % [k, float(B[0]) / (0.75 * float(cfg.ticks_per_day))])
	var goods := PackedStringArray()
	for g in ["fuel", "fish", "anchovies", "shellfish", "lemons", "bread", "wine", "clothing", "wood", "stone", "clay", "fibre"]:
		var R := Records.latest_by([tid], g)
		var at := {"land": 0, "store": 0, "stall": 0, "in": 0, "aside": 0, "site": 0, "quay": 0}
		for p in T.get("places", {}):
			var kd := "store" if str(p) == StockLive.HEAP else str(p).get_slice(":", 0)
			at[kd] = int(at.get(kd, 0)) + LiveFish.held_food(T, str(p), g)
		if int(R.get("made", 0)) + int(R.get("bought", 0)) + at.land + at.store + at.stall > 0:
			goods.append("%s %d>%d (%s)" % [g, int(R.get("made", 0)), int(R.get("bought", 0)), " ".join(at.keys().filter(func(k): return at[k] > 0).map(func(k): return "%s %d" % [k, at[k]]))])
	return "Fresh carry: day %d town %d | %s | waits %s | %s" % [day, tid, ", ".join(who), JSON.stringify(C.get("late", {})), ", ".join(goods)]


## S3: plain homes the town's boatyards need on top of the script's usual reserve (one family
## each for a boatwright), counted only while boats must be built.
func _staff_wanted(tid: int) -> int:
	if not Boatyard.on:
		return 0
	return field.town_boatyards(tid).size() * int(cfg.reflex.get("boatwright_homes", 2))


func _stall_for(tid: int, trade: String) -> bool:
	var good := str(Trades.cfg.trades[trade].get("good", ""))
	for sv in field.services:
		if int(sv.get("town", 0)) == tid and Trades.cfg.stalls.has(str(sv.kind)) and str(Trades.cfg.stalls[sv.kind].good) == good:
			return true
	return false


## FOOD1: what the player keeps back for the step he waits for (the step's "keep", {good: n}): {} = nothing.
var _kept := {}
var _kept_days := 0

## A boat that he waits for costs wood, and houses and workshops take every log as it comes. So he keeps that much back, with what the game gives
## him for it: the town's reserve (the workshops leave it alone), and no click on a house whose upgrade would take of it. Only until the boat is ordered.
func _keep_back(plan: Array) -> void:
	var want: Dictionary = plan[step_i].get("keep", {}) if step_i < plan.size() and blocked.begins_with("cannot order") else {}
	if not OS.get_cmdline_user_args().has("--freshkeep"):
		want = {}
	_kept_days += 0 if want.is_empty() else 1
	if want == _kept:
		return
	var b := Towns.book(int(towns[0]))
	for g in want if not want.is_empty() else _kept:
		while Limits.reserve(b, str(g)) != int(want.get(g, 0)):
			if Limits.change_reserve(b, str(g), signi(int(want.get(g, 0)) - Limits.reserve(b, str(g)))) == 0 and want.has(g):
				break
	print("Fresh start: day %d: %s keeps back %s" % [day, str(b.name), str(want) if not want.is_empty() else "nothing any more"])
	_kept = want


## FOOD1: one number of the data files changed for this game: "file/key/key=number".
func _try_number(what: String) -> void:
	for c in [Coin, Trades, Households]:
		c.ready()
	var keys := what.get_slice("=", 0).split("/")
	var at: Dictionary = {"coin": Coin.cfg, "trades": Trades.cfg, "households": Households.cfg}[keys[0]]
	for i in range(1, keys.size() - 1):
		at = at[keys[i]]
	assert(at.has(keys[-1]))
	print("Fresh start: TRYING %s = %s (it is %s)" % [what.get_slice("=", 0), what.get_slice("=", 1), str(at[keys[-1]])])
	at[keys[-1]] = float(what.get_slice("=", 1))


## The ready houses of a town that leave alone what is kept back. Returns how many moved up.
func _approve_but(tid: int) -> int:
	var n := 0
	for id in field.ready_houses(tid):
		if not Upgrades.ready.has(id):
			continue
		var cost: Dictionary = field.upgrade_price(str(id), int(Upgrades.ready[id].level)).cost
		var stock: Dictionary = Towns.book(tid).stock
		if _kept.keys().all(func(g): return int(cost.get(g, 0)) == 0 or int(stock.get(g, 0)) - int(cost[g]) >= int(_kept[g])):
			n += 1 if field.approve_upgrade(str(id)) == "" else 0
	return n


## FOOD1: where the first town's coin came from and went, ten days at a time and over its last days, what the trading ship took, and the fishing houses.
var _shipped := {}                  # good -> units the ship took of the first town
var _ship_seen: Variant = null      # its last call that was counted
func _coin_words(home: int) -> void:
	var spans := {}
	var last := {}
	var days: Array = Records.days.get(home, [])
	for i in days.size():
		var by: Dictionary = (days[i].goods.get("coin", {}) as Dictionary).get("by", {})
		var S: Dictionary = spans.get_or_add(int(days[i].day) / 10 * 10, {})
		for k in by:
			S[k] = int(S.get(k, 0)) + int(by[k])
			if i >= days.size() - 10:
				last[k] = int(last.get(k, 0)) + int(by[k])
	print("Fresh start: coin of %s, ten days at a time: %s; the last ten days: %s" % [str(Towns.book(home).name), JSON.stringify(spans), JSON.stringify(last)])
	var coin := {}
	for g in _shipped:
		coin[g] = "%d for %.0f" % [_shipped[g], _shipped[g] * float(TradePost.cfg.goods[g].sell)]
	print("Fresh start: the trading ship took: %s; wood was kept back on %d days" % [str(coin), _kept_days])
	var boats := []
	for h in field.plots.houses:
		var hid: String = field.house_id(h)
		if h.kind != "annex" and str(field.house_fn.get(hid, "")) == "fishing":
			boats.append("%s level %d" % [str(Towns.book(int(h.get("town", 0))).name).left(5), int(h.get("level", 1))])
	print("Fresh start: the fishing houses: %s" % str(boats))


## FOOD1: how many families of all towns want 2 or 3 kinds of food, and how many have them. (Not part of the word that compares two runs.)
var _food_seen: PackedStringArray = []
func _food_day() -> void:
	var n := {"food2": [0, 0], "food3": [0, 0]}
	var all := 0
	for tid in Towns.ids():
		for fam in field.fams_by.get(tid, []):
			all += 1
			for need in n:
				if fam.needs.has(need):
					n[need][1] += 1
					n[need][0] += 1 if bool(fam.needs[need].met) else 0
	_food_seen.append("d%d of %d families, 2 kinds %d of %d, 3 kinds %d of %d" % [day, all, n.food2[0], n.food2[1], n.food3[0], n.food3[1]])


## While the next step waits (for coin, say), the player still does what is free: later
## steps that give a house a trade or approve more plots, up to the next step that waits for
## something to happen. Done steps are marked so they are not done twice.
func _ahead(plan: Array) -> void:
	for i in range(step_i + 1, plan.size()):
		var s: Dictionary = plan[i]
		if bool(s.get("_done", false)):
			continue
		if not str(s.do) in ["function", "brush", "place", "export", "perk"]:
			break
		if str(s.do) in ["function", "brush"] and await _do(s) == "":
			s["_done"] = true
			last_done_day = day


var _reasons := {}
var _carry_short := {}              # C1: days running a town has had goods waiting for a carrier
var _carry_days := {}               # C1: such days in the whole game, per town
var _stable_day := {}               # C1: the day each town built its first mule stable
var _limit_days := {}               # P4: the day each limit was set (first town)

var _town_level_seen := {}

func _record() -> void:
	var row := {"day": day, "did": _did.duplicate(), "towns": {}}
	for tid in Towns.ids():
		var b := Towns.book(tid)
		var sum: Dictionary = field.town_sum.get(tid, {})
		var w: Dictionary = field.trade_by.get(tid, {})
		var goods := {}
		for g in w.get("goods", {}):
			var G: Dictionary = w.goods[g]
			if int(G.get("caught", 0)) + int(G.get("sold", 0)) + int(G.get("brought", 0)) > 0:
				goods[g] = {"made": int(G.caught), "used": int(G.own) + int(G.sold)}
		for g in w.get("made", {}):
			goods[g] = {"made": int(w.made[g]), "used": int(w.get("used", {}).get(g, 0)), "stock": int(b.stock.get(g, 0))}
		row.towns[tid] = {"name": str(b.name), "families": Play.families(tid), "levels": sum.get("levels", {}), "needs": int(round(float(sum.get("wealth", 0.0)) * 100.0)),
			"approval": int(b.get("approval", 0)), "rent": int(b.last_rent), "upkeep": int(b.last_upkeep), "purse": int(b.purse),
			"stone": int(b.stock.get("stone", 0)), "wood": int(b.stock.get("wood", 0)), "town_level": int(b.get("level", 1)), "goods": goods}
	for tid in row.towns:                                         # overnight 2: the day each town reached each level
		var tl := int(row.towns[tid].town_level)
		if tl > int(_town_level_seen.get(tid, 1)):
			_town_level_seen[tid] = tl
			print("Fresh start: day %d: %s reaches town level %d" % [day, str(row.towns[tid].name), tl])
	curve.append(row)
	var L: Dictionary = TradePost.of(Towns.book(int(towns[0]))).last   # FOOD1: what the ship took, call by call
	if not is_same(L, _ship_seen):
		_ship_seen = L
		for g in L.get("sold", {}):
			_shipped[g] = int(_shipped.get(g, 0)) + int(L.sold[g])
	for w2 in Records.latest_idle(Towns.ids()):               # P3: which reasons came up, on how many days, with one example each
		var rk := str(w2.reason)
		if not _reasons.has(rk):
			_reasons[rk] = {"days": {}, "first": day, "example": Records.idle_words(w2)}
		_reasons[rk].days[day] = true
	if quiet:
		return
	for tid in row.towns:
		var t: Dictionary = row.towns[tid]
		var nd := PackedStringArray()
		var needs: Dictionary = field.town_sum.get(tid, {}).get("needs", {})
		for k in needs:
			if int(needs[k][0]) < int(needs[k][1]):
				nd.append("%s %d/%d" % [k, int(needs[k][0]), int(needs[k][1])])
		print("Fresh start: day %3d | %-16s | fam %2d lv%s | needs %3d%% appr %3d%% | rent %2d upkeep %2d purse %4d | stone %2d wood %2d | town level %d | short: %s" % [day, t.name, t.families, str(t.levels).replace(" ", ""), t.needs, t.approval, t.rent, t.upkeep, t.purse, t.stone, t.wood, t.town_level, ", ".join(nd)])
		if "--freshcarry" in OS.get_cmdline_user_args() and LiveFish.towns.has(tid):
			print(_carry_line(tid))


## Play the whole plan. Returns true if every milestone was reached and the coin checks hold.
func run(f: PlotField, days_most := -1) -> bool:
	ready()
	field = f
	Play.ready()
	if drawn:                                                 # C1 (v1.354): Adam's way
		hand = Hand.new()
		hand.m = main
		hand.f = field
		hand.cfg = cfg.drawn
		hand.say = OS.get_cmdline_user_args().has("--freshsay")
		if DisplayServer.get_name() == "headless":
			hand.broke = "there is no window to click in. Run tools/run/fresh_start.sh, or add --freshold for the old way, which needs none"
			return _broke()
		field.get_viewport().disable_3d = not OS.get_cmdline_user_args().has("--freshlook")   # the picture is not needed for the clicks, and is most of the time without a good graphics card
		Engine.time_scale = 0.0                               # the clock stands still while he clicks: the days go by below, so the same clicks give the same game on a slow computer and on a fast one
	OwnFood.on = not OS.get_cmdline_user_args().has("--freshfoodold")   # FOOD1: old against new: makers of food eat only their own
	var play_on := 0                                          # FOOD1: --freshon=N: so many days longer after the plan is done, to see what the coin does then
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--freshon="):
			play_on = int(a.trim_prefix("--freshon="))
		if a.begins_with("--freshtry="):                      # and --freshtry=coin/upkeep/crowd_extra=0.6: one number of the rules other than it is, in this game only
			_try_number(a.trim_prefix("--freshtry="))
	var plan: Array = cfg.plan
	var day_s := float(Coin.cfg.rent.every_seconds)
	var ticks := int(cfg.ticks_per_day)
	var most := int(cfg.days_most) if days_most < 0 else days_most
	var t0 := Time.get_ticks_msec()
	field.new_game()
	print("Fresh start: a new game on %s. Purse %d, nothing else. The script never adds coin, stone, wood or families." % [PlotField.land, Coin.purse])
	if drawn:
		print("Fresh start: played the way Adam does: every plot is drawn with the Plots tool, ticked, and approved with the hammer, with real clicks. Draw plots is %s, suggested plots: %s" % ["on" if PlotDraw.on() else "OFF", "only when asked for" if Suggest.asked() else "ALONG EVERY ROAD"])
		if not PlotDraw.on() or not Suggest.asked():
			hand.broke = "a new game does not open the way he plays: Draw plots on, and plots suggested only when asked for"
			return _broke()
	elif OS.get_cmdline_user_args().has("--freshstart") and not OS.get_cmdline_user_args().has("--freshold"):   # (--freshold prints just what it always did)
		print("Fresh start: played the old way (plots suggested along every road, approved with the brush): %s" % old_why(OS.get_cmdline_user_args()))
	var after := 0
	while day < most:
		day += 1
		_did = []
		# the player's turn: as many steps of the plan, in order, as can be done today
		while step_i < plan.size():
			var why: String = await _do(plan[step_i])
			if broken() != "":
				return _broke()
			if why != "":
				if why != blocked and not quiet:
					print("Fresh start: day %d: (next: %s -> %s)" % [day, str(plan[step_i].get("say", plan[step_i].do)), why])
				blocked = why
				await _ahead(plan)
				break
			blocked = ""
			step_i += 1
			last_done_day = day
		_keep_back(plan)
		_reflex()
		if drawn:                                               # C1
			await _more_room()
			_stuck_for_ground()
			if broken() != "":
				return _broke()
			await field.get_tree().process_frame                  # (the window stays alive)
		else:
			_stuck_for_ground()
		if day == most and "--freshturn" in OS.get_cmdline_user_args():   # v1.141: stop after the player's turn (a boat just sent is still at sea)
			break
		# the game's own clock, one day
		var d0 := Coin.rent_days
		var guard := 0
		while Coin.rent_days == d0 and guard < ticks * 3:
			guard += 1
			field._play_tick(day_s / ticks)
			_look_at_carriers()
		for h in field.plots.houses:
			if h.kind != "annex" and int(h.get("level", 1)) >= 3:
				_mark("level3")
			if h.kind != "annex" and int(h.get("level", 1)) >= 4:   # H1
				_mark("level4")
		for tid in Towns.ids():
			if int(Towns.book(tid).get("level", 1)) >= 2:
				_mark("town_level")
		for tid in Towns.ids():                                 # M6: the player approves every ready house, each day
			var was_ready: int = field.ready_houses(tid).size()
			if was_ready > 0 and not ("--noapprove" in OS.get_cmdline_user_args()):   # --noapprove: for pictures of ready houses
				var moved: int = field.approve_all_upgrades(tid) if _kept.is_empty() or tid != int(towns[0]) else _approve_but(tid)
				approved_ups += moved
				if moved < was_ready:
					refused_ups += 1
		if int(field.trade.get("goods", {}).get("pottery", {}).get("sold", 0)) > 0:   # M3
			_mark("pottery")
		if LiveFish.towns.values().any(func(LT): return (LT.get("pieces", {}) as Dictionary).values().any(func(p): return not (p as Dictionary).is_empty())):   # O16
			_mark("furniture")
		if int(field.trade.get("goods", {}).get("bread", {}).get("sold", 0)) > 0:     # S1
			_mark("bread")
		if int(field.trade.get("goods", {}).get("salted_fish", {}).get("sold", 0)) > 0:   # S4
			_mark("salted_fish")
		if marks.has("salted_fish") and not marks.has("salted_fish_shipped"):   # O7: what the ship took last, while its salted fish is waited for
			print("Fresh start: day %d: salted fish %d in stock, %d salt; the ship's last call: %s" % [day, int(Towns.book(int(towns[0])).stock.get("salted_fish", 0)), int(Towns.book(int(towns[0])).stock.get("salt", 0)), str(TradePost.of(Towns.book(int(towns[0]))).last.get("sold", {}))])
		if int(Records.latest_by([int(towns[0])], "salted_fish").get("ship_out", 0)) > 0:
			_mark("salted_fish_shipped")
		if boats_ordered > 0 and Boatyard.owned(Towns.book(int(towns[0])), "gozzo") > int(Boatyard.cfg.start.gozzo):   # S3
			_mark("boat")
		if int(field.trade.get("goods", {}).get("oil", {}).get("sold", 0)) > 0:       # S2
			_mark("oil")
		if int(field.trade.get("goods", {}).get("fibre", {}).get("sold", 0)) > 0:     # S5
			_mark("cloth")
		if _camp != null:                                       # what the camp's boat has brought home so far
			_camp.outpost["brought_all"] = int(_camp.outpost.get("brought_all", 0)) + int(_camp.outpost.get("last", {}).get("made", 0))
		_record()
		if day % 26 == 0:                                        # (half a year: a day of the game is a week)
			_food_day()
		if _trees_from == 0 and step_i < plan.size() and bool(plan[step_i].get("trees", false)):      # GROW1: from here on he only waits for his trees
			_trees_from = day
			_say("everything is done but what his young trees must bear first")
		if step_i >= plan.size():
			after += 1
			if after > int(cfg.coin.days_after) + play_on:
				if (cfg.marks as Dictionary).keys().all(func(k): return marks.has(k)) or after > int(cfg.coin.days_after) + play_on + int(cfg.coin.days_more):
					break
				var post := TradePost.of(Towns.book(int(towns[0])))   # C1: something not reached yet: he plays on a little, and leaves the ship room for it
				for g in cfg.coin.ship_less:
					if post.export.has(g):
						TradePost.toggle_export(post, str(g))
						_say("he sells no more %s for now, so that the trading ship has room for the rest" % str(g))
		elif day - last_done_day > int(cfg.stuck_days):
			print("Fresh start: STUCK for %d days at step %d (%s): %s" % [int(cfg.stuck_days), step_i, str(plan[step_i].get("say", plan[step_i].do)), blocked + ("" if _no_ground == "" else "; plots: " + _no_ground)])
			break
	_over()
	_food_day()
	return _report(Time.get_ticks_msec() - t0, step_i >= plan.size())


## C1: the clock and the picture as they were.
func _over() -> void:
	if drawn:
		Engine.time_scale = 1.0
		var args := OS.get_cmdline_user_args()
		field.get_viewport().disable_3d = not goes_on(args) or _one_of(["--pdsave"], args) != ""   # (a game that saves or closes now needs no picture)


## C1: the Plots tool did not do what it must: the game stops here, for with a town of drawn plots nothing after this can be trusted.
func _broke() -> bool:
	_over()
	print("Fresh start: ---- report ----")
	_drawn_words()
	print("Fresh start: FAIL %s" % broken())
	return false


func _drawn_words() -> void:
	print("Fresh start: plots drawn: %d shape%s with %d clicks on the ground (%.0f s); %d houses approved with the hammer; %d shape%s got no house%s" % [hand.shapes, "" if hand.shapes == 1 else "s", hand.clicks, hand.ms / 1000.0, hand.homes, hand.empty, "" if hand.empty == 1 else "s", "" if str(hand.said) == "" else " (the last: %s)" % str(hand.said)])


func _report(ms: int, plan_done: bool) -> bool:
	var C: Dictionary = cfg.coin
	var ok := plan_done
	print("Fresh start: ---- report ----")
	print("Fresh start: %d days played in %.0f s; plan %s (%d of %d steps)" % [day, ms / 1000.0, "finished" if plan_done else "NOT finished", step_i, (cfg.plan as Array).size()])
	for m in cfg.marks:
		print("Fresh start: %-12s %s" % [m, ("day %d" % int(marks[m])) if marks.has(m) else "NOT REACHED"])
		ok = ok and marks.has(m)
	# coin: the purse of the first town through the game
	var home := int(towns[0])
	var line := PackedStringArray()
	var top := 0
	var over := 0
	var waited := 0                                          # GROW1: and on so many days more while he only waited for his trees
	for row in curve:
		if row.towns.has(home):
			var p := int(row.towns[home].purse)
			top = maxi(top, p)
			if p > int(C.pile_above):
				if _trees_from == 0 or int(row.day) <= _trees_from + int(C.days_after):
					over += 1
				else:
					waited += 1
			if int(row.day) % int(C.print_every) == 0 or int(row.day) == 1:
				line.append("d%d %d" % [int(row.day), p])
	print("Fresh start: coin curve of %s (purse at the end of the day): %s" % [str(Towns.book(home).name), ", ".join(line)])
	var by_day := []                                         # O16: the same days for the families, the rent and the timber
	for row in curve:
		if row.towns.has(home) and int(row.day) % int(C.print_every) == 0:
			by_day.append("d%d %d/%d/%d" % [int(row.day), int(row.towns[home].families), int(row.towns[home].rent), int(row.towns[home].wood)])
	print("Fresh start: families/rent/timber: %s" % ", ".join(by_day))
	for tid in Towns.ids():                                   # O16: where the timber came from and where it went, ten days at a time
		var spans := {}
		for e in Records.days.get(tid, []):
			var W: Dictionary = (e.goods.get("wood", {}) as Dictionary).get("by", {})
			var S: Dictionary = spans.get_or_add(int(e.day) / 10 * 10, {})
			for k in W:
				S[k] = int(S.get(k, 0)) + int(W[k])
		print("Fresh start: timber in %s, ten days at a time: %s" % [str(Towns.book(tid).name), JSON.stringify(spans)])
	_coin_words(home)
	print("Fresh start: kinds of food, every half year and at the end: %s" % "; ".join(_food_seen))
	# late income: the days after the plan is finished, nothing left to buy
	var late := 0.0
	var n_late := 0
	for i in range(maxi(1, curve.size() - int(C.days_after)), curve.size()):
		if curve[i].towns.has(home) and curve[i - 1].towns.has(home):
			late += float(curve[i].towns[home].rent) - float(curve[i].towns[home].upkeep)
			n_late += 1
	var late_day := late / maxf(1.0, n_late)
	var dear := 0
	for k in Coin.cfg.costs:
		if k != "about":
			dear = maxi(dear, int(Coin.cfg.costs[k]))
	var trade_day := 0.0
	if plan_done and curve.size() > int(C.days_after) + 1:
		trade_day = (float(curve[-1].towns[home].purse) - float(curve[-1 - int(C.days_after)].towns[home].purse)) / float(C.days_after)
	print("Fresh start: the purse peaked at %d coin; it was over %d coin on %d days (at most %d allowed)%s" % [top, int(C.pile_above), over, int(C.pile_days_most), "" if waited == 0 else ", and on %d more while he only waited for his trees to bear" % waited])
	print("Fresh start: late in the game %s gains %.1f coin a day all told (rent less upkeep %.1f); the dearest building (%d coin) takes %.0f days to save for (at least %d wanted)" % [str(Towns.book(home).name), trade_day, late_day, dear, dear / maxf(0.01, trade_day), int(C.dear_days_least)])
	var piles: bool = GameStart.card_of(GameStart.now) in C.pile_cards      # START1: on Calm and Hard the days are said, but the rule is for Normal
	if not piles and over > int(C.pile_days_most):
		print("Fresh start: begun as %s: over %d coin on more days than allowed; that rule counts for Normal only" % [GameStart.name_of(GameStart.now), int(C.pile_above)])
	var coin_ok := (over <= int(C.pile_days_most) or not piles) and (trade_day <= 0.0 or dear / trade_day >= float(C.dear_days_least))
	# K2: every boat course of the game keeps to the water
	for tid in towns:                                          # C1
		var st_n := 0
		for sv in field.services:
			if Carrying.is_stable(str(sv.kind)) and int(sv.get("town", 0)) == int(tid):
				st_n += 1
		print("Fresh start: carrying in %s: goods waited for a carrier on %d days; first mule stable %s; %d stable(s) at the end; last day: %s" % [str(Towns.book(int(tid)).name), int(_carry_days.get(tid, 0)),
			("on day %d" % int(_stable_day[tid])) if _stable_day.has(tid) else "never built", st_n, str(Chain.carry_today(field, int(tid)))])
		if _site_wait.has(tid):
			print("Fresh start: building in %s: the longest a site had waited for its next crate, looked at each dusk: %d hours (day %d, %s)" % [str(Towns.book(int(tid)).name), roundi(float(_site_wait[tid][0])), int(_site_wait[tid][1]), str(_site_wait[tid][3])])
	var over_land := 0
	var cl := PackedStringArray()
	for c in field.boat_courses() + _courses:
		var straight: float = (c[0] as Vector2).distance_to(c[-1])
		if SeaLanes.crosses_land(c) != null:
			over_land += 1
		cl.append("%d m (straight %d m, %d legs)" % [int(SeaLanes.length(c)), int(straight), (c as PackedVector2Array).size() - 1])
	var wl_by := {}                                           # W1: what the water line took away in the last plan, per town
	for g in field.water_gone:
		wl_by[int(g.town)] = int(wl_by.get(int(g.town), 0)) + 1
	var wl_words := PackedStringArray()
	for wt in wl_by:
		wl_words.append("%s %d" % [str(Towns.book(int(wt)).name), int(wl_by[wt])])
	print("Fresh start: water line %s: %d suggested plots stopped in the last plan (%s); %d houses stand, %d plots approved, %d suggested plots left" % ["on" if WaterLine.on() else "off", field.water_stopped, ", ".join(wl_words) if not wl_words.is_empty() else "none", Play.homes.size(), Play.approved.size(), field._empty.size()])
	print("Fresh start: boat courses: %s; %d of %d cross land" % [", ".join(cl), over_land, cl.size()])
	ok = ok and over_land == 0
	# C3: the same load by land and by sea, from the first town's dock: right across its island, and a short hop along the shore
	var h_fn := func(x: float, z: float) -> float: return PlotField.height(x, z)
	var from: Vector2 = field.haul_spot(int(towns[0]))
	var mules: bool = field.town_has_mules(int(towns[0]))
	var hold := int(Routes.cfg.boats.tartana.hold)
	var best_far := Vector2.INF
	var best_d := 0.0
	var lm := Haul.land_map(from, h_fn)                         # everywhere on the island that can be walked to
	var cell := float(Haul.cfg.cell)
	for c in lm:                                               # the furthest spot of the island, as the crow flies
		var d := Vector2(c).length() * cell
		if d > best_d:
			best_d = d
			best_far = from + Vector2(c) * cell
	if best_far != Vector2.INF:
		var out_dir := (best_far - from).normalized()
		var far_effort := float(lm[Vector2i(roundi((best_far.x - from.x) / cell), roundi((best_far.y - from.y) / cell))])
		var land := Haul.by_land(hold, "stone", far_effort, mules)
		var sea_m: float = SeaLanes.length(field.sea_path(from, best_far + out_dir * 40.0))
		var sea := Haul.by_sea(hold, sea_m, hold, true, false)
		print("Fresh start: %d stone across the island (%d m as the crow flies, %d effort over the hill, %d m round by sea, landing on a beach): %s" % [hold, roundi(best_d), roundi(far_effort), roundi(sea_m), Haul.words(land, sea)])
		var far_ok: bool = Haul.cheaper(land, sea) == "sea" and float(land.cost) >= 3.0 * float(sea.cost)
		print("Fresh start: across the island the sea is clearly cheaper (at least three times): %s" % ("yes" if far_ok else "NO"))
		ok = ok and far_ok
		var hop := Vector2.INF                                  # a spot on the shore about 150 m away, dry all the way
		for k in 72:
			var p2 := from + Vector2.from_angle(TAU * k / 72.0) * 150.0
			var y2 := float(h_fn.call(p2.x, p2.y))
			if y2 > 0.2 and y2 < 6.0 and not is_inf(Haul.land_effort(from, p2, h_fn)):
				hop = p2
				break
		if hop != Vector2.INF:
			var hl := Haul.by_land(4, "stone", Haul.land_effort(from, hop, h_fn), mules)
			var hs := Haul.by_sea(4, maxf(150.0, SeaLanes.length(field.sea_path(from, hop))), hold, true, false)
			print("Fresh start: 4 stone a short hop along the shore (150 m): %s" % Haul.words(hl, hs))
			var hop_ok: bool = Haul.cheaper(hl, hs) == "land"
			print("Fresh start: the short hop is cheaper by land: %s" % ("yes" if hop_ok else "NO"))
			ok = ok and (hop_ok or bool(cfg.get("all_cliffs", false)))   # (CT2: over a ridge even a short hop is quicker by sea)
		else:
			print("Fresh start: no dry spot on the shore 150 m from the dock was found for the short hop")
			ok = ok and bool(cfg.get("all_cliffs", false))         # (CT2: a land that has none)
	if Haul.docks_on:                                          # X1: the dockhouse and what it saves on a full boat of stone
		var lv0: int = field.dockhouse_level(int(towns[0]))
		var tb := Haul.by_sea(hold, 400.0, hold, true, true, 0, 0, "stone")
		var tf := Haul.by_sea(hold, 400.0, hold, true, true, lv0, 0, "stone")
		var tbeach := Haul.by_sea(hold, 400.0, hold, true, false, lv0, 0, "stone")
		print("Fresh start: dockhouse of %s: level %d (its crane loads %d a day); %d stone over 400 m between two docks: %.2f hours with a bare dock, %.2f with this dockhouse; to a beach: %s" % [str(Towns.book(int(towns[0])).name), lv0, Haul.crane(lv0), hold, float(tb.hours), float(tf.hours), "can be done" if bool(tbeach.can) else "not allowed (heavy goods need a dock)"])
		var gozzo_only: bool = Routes.no_dock_end(0, 1, "gozzo", {0: 0}) < 0 and Routes.no_dock_end(0, 1, "tartana", {0: 0}) == 1 and Routes.no_dock_end(0, 1, "leudo", {0: 0}) == 1   # A3 (v1.185)
		var dh_ok: bool = lv0 >= 2 and float(tf.hours) < float(tb.hours) and (bool(tbeach.can) and gozzo_only if Routes.beach_rule() else true)
		print("Fresh start: the dockhouse speeds loading; stone can be landed on a beach, by gozzo only: %s" % ("yes" if dh_ok else "NO"))
		ok = ok and (dh_ok or cfg.get("short", false))           # (CT1: a short plan builds no dockhouse and has one town's stone)
	if Origins.luxury_on():                                    # X2: Portoro for the Borgo's fountain and the grand church
		var x2_tid := int(Towns.ids()[0])
		var x2_miss := str(Towns.level_missing(5, {"portoro": Origins.luxury_held(Towns.book(x2_tid))}, {}))
		print("Fresh start: X2: the grand church costs %s; %s holds %d Portoro; a Borgo asks for: %s" % [Coin.price("church"), str(Towns.book(x2_tid).name), Origins.luxury_held(Towns.book(x2_tid)), x2_miss.left(400)])
		var x2_ok: bool = Coin.price("church").contains("Portoro") and (x2_miss.contains("Portoro") or Origins.luxury_held(Towns.book(x2_tid)) >= Towns.level_portoro(4, 5))
		print("Fresh start: X2 rules hold: %s" % ("yes" if x2_ok else "NO"))
		ok = ok and x2_ok
	if Origins.on:                                             # M1: where each town's stone came from; the counts must add up to the stock
		var seen := {}
		for tid in towns:
			var ob := Towns.book(int(tid))
			Origins.settle_book(ob)
			var oh := Origins.heap(ob)
			for k in oh:
				seen[k] = true
			var adds: bool = Origins.total(oh) == int(ob.stock.get("stone", 0))
			print("Fresh start: stone in %s: %d in stock = %s%s" % [str(ob.name), int(ob.stock.get("stone", 0)), Origins.words(oh), "" if adds else "  DOES NOT ADD UP"])
			ok = ok and adds
		var built := {}
		for sv in field.services:
			if sv.has("stone"):
				built[str(sv.stone)] = int(built.get(str(sv.stone), 0)) + 1
		var bw := PackedStringArray()
		for k in built:
			bw.append("%d of %s" % [int(built[k]), Origins.name_of(k)])
		var t0 := Towns.book(int(towns[0]))                       # M3: clay, pots and tiles
		print("Fresh start: upgrades by hand: the script approved %d house upgrades; on %d days some ready house could not be paid for; automatic upgrades are %s" % [approved_ups, refused_ups, "ON (wrong for this game)" if Upgrades.auto else "off"])
		ok = ok and not Upgrades.auto and approved_ups > 0
		var lv1 := 0                                              # M4: lime, and who is still in bare stone
		for h in field.plots.houses:
			if h.kind != "annex" and int(h.get("level", 1)) <= 1:
				lv1 += 1
		print("Fresh start: lime: %d in stock in %s; its kilns' last day: %s; %d houses in all towns are still level 1 (bare stone)" % [int(t0.stock.get("lime", 0)), str(t0.name), str(t0.get("kiln_last", {})), lv1])
		print("Fresh start: bread: sold to %d families on the last day; in stock %d grain, %d flour; the mills' last day: %s" % [int(field.trade.get("goods", {}).get("bread", {}).get("sold", 0)), int(t0.stock.get("grain", 0)), int(t0.stock.get("flour", 0)), str(t0.get("works_last", {}))])   # S1
		for ptid in Towns.ids():                                # L2
			print("Fresh start: town level of %s: %s" % [str(Towns.book(ptid).name), Towns.level_lines(Towns.book(ptid), field.town_counts(ptid), field.town_kinds(ptid)).replace("\n", " | ")])
		print("Fresh start: olive oil: made for %d families on the last day, sold to %d at the stall" % [int(field.trade.get("goods", {}).get("oil", {}).get("caught", 0)), int(field.trade.get("goods", {}).get("oil", {}).get("sold", 0))])   # S2
		var boat_words := PackedStringArray()                             # S3
		for bt in towns:
			boat_words.append("%s: %s" % [str(Towns.book(int(bt)).name), Boatyard.words(Towns.book(int(bt)), field.boats_used(int(bt)))])
		print("Fresh start: boats: the script ordered %d; %s; boats free is %s" % [boats_ordered, "; ".join(boat_words), "off" if Boatyard.on else "on"])
		print("Fresh start: salted fish: %d in stock, %d salt; sold to %d families on the last day; the works' last day: %s" % [int(t0.stock.get("salted_fish", 0)), int(t0.stock.get("salt", 0)), int(field.trade.get("goods", {}).get("salted_fish", {}).get("sold", 0)), str(t0.get("works_last", {}).get("salting_house", {}))])   # S4
		var tcl: Dictionary = field.town_clay(int(towns[0]))
		print("Fresh start: pottery: sold to %d families on the last day; in stock %d clay, %d roof tiles; the pots are of %s" % [int(field.trade.get("goods", {}).get("pottery", {}).get("sold", 0)), int(t0.stock.get("clay", 0)), int(t0.stock.get("tiles", 0)), str(tcl.get("name", "no clay bank")).to_lower()])
		var fur: Dictionary = field.need_tally([int(towns[0])], "furniture")     # O16
		print("Fresh start: furniture: %d a day wanted, %d got; %d lie at the makers', %d timber in stock; made in all %d, fetched %d" % [int(fur.wanted), int(fur.got), int(LiveFish.there(LiveFish.towns.get(int(towns[0]), {"places": {}})).get("furniture", 0)), int(t0.stock.get("wood", 0)),
			_all_days(int(towns[0]), "furniture", "made"), _all_days(int(towns[0]), "furniture", "bought")])
		print("Fresh start: placed buildings that took stone: %s" % (", ".join(boat_words) if not boat_words.is_empty() else "none"))
		var far_town: bool = towns.size() < 2 or Origins.heap(Towns.book(int(towns[1]))).keys().any(func(k): return str(k) != str(Towns.book(int(towns[1])).get("stone_origin", "")))
		print("Fresh start: stone from another island reached the second town by boat: %s; kinds seen in the game: %s" % ["yes" if far_town else "NO", ", ".join(seen.keys())])
		ok = ok and far_town and (seen.size() >= 2 or cfg.get("short", false))
	for r in Routes.list:
		if int(r.get("short", 0)) > 0:
			print("Fresh start: on the last day the route of %s to %s left %d behind for want of carriers" % [str(r.good), str(Towns.book(int(r.to)).name), int(r.short)])
	# P1: the production records of every town and day add up against the stock, with nothing unexplained
	var rec := {}
	var entries := 0
	var faults := PackedStringArray()
	var idle_days := 0
	for tid in Records.days:
		rec[str(tid)] = {"name": str(Towns.book(int(tid)).name), "first": int(Records.days[tid][0].day), "goods": {}}
		for key in Records.keys([tid]):
			rec[str(tid)].goods[key] = {"name": Records.name_of(key), "stored": Records.is_stored(key), "made": [], "used": [], "in": [], "out": [], "lost": [], "stock": []}
		for e in Records.days[tid]:
			entries += 1
			idle_days += 1 if not (e.get("idle", []) as Array).is_empty() else 0
			var f := Records.fault(e)
			if f != "":
				faults.append("%s: %s" % [str(Towns.book(int(tid)).name), f])
			for key in rec[str(tid)].goods:
				for col in ["made", "used", "in", "out", "lost", "stock"]:
					rec[str(tid)].goods[key][col].append(int(e.goods.get(key, {}).get(col, 0)))
	if Records.on:
		print("Fresh start: production records: %d town-days written; %d do not add up against the stock%s" % [entries, faults.size(), "" if faults.is_empty() else " (first: %s)" % faults[0]])
		var home_keys := PackedStringArray()
		for key in Records.keys([home]):
			var m := 0
			var u := 0
			for e in Records.days[home]:
				m += int(e.goods.get(key, {}).get("made", 0)) + int(e.goods.get(key, {}).get("in", 0))
				u += int(e.goods.get(key, {}).get("used", 0)) + int(e.goods.get(key, {}).get("out", 0))
			home_keys.append("%s %d made or brought, %d used or sent" % [Records.name_of(key), m, u])
		print("Fresh start: %s over the whole game: %s" % [str(Towns.book(home).name), "; ".join(home_keys)])
		var said := PackedStringArray()
		for w in Records.latest_idle(Towns.ids()):
			said.append(Records.idle_words(w))
		print("Fresh start: idle on the last day: %s" % ("nobody" if said.is_empty() else " | ".join(said)))
		for rk in _reasons:                                    # P3
			print("Fresh start: reason '%s' on %d days, first on day %d: %s" % [str(Records.cfg.idle.get(rk, rk)), (_reasons[rk].days as Dictionary).size(), int(_reasons[rk].first), str(_reasons[rk].example)])
		for g in _limit_days:                                   # P4: from the day after a limit is set, nothing is made while the stock is at it
			var lim := Limits.limit(Towns.book(home), g)
			var broke := 0
			var held := 0
			for e in Records.days[home]:
				if int(e.day) <= int(_limit_days[g]) + 1 or not e.goods.has(g):
					continue
				var made_in := int(e.goods[g].by.get("made", 0)) + int(e.goods[g].by.get("outpost", 0))
				var before := int(e.goods[g].start) - int(e.goods[g].used) - int(e.goods[g].out) - int(e.goods[g].lost)   # (25 Dec 2026: what was built with or sent off that day made room first)
				if made_in > 0 and before + made_in > lim:
					broke += 1
					print("Fresh start: limit of %d on %s broken on day %d: %s" % [lim, g, int(e.day), JSON.stringify(e.goods[g])])
				held += 1 if made_in == 0 else 0
			print("Fresh start: limit of %d on %s from day %d: %d days checked, nothing made on %d of them, the limit broken on %d" % [lim, g, int(_limit_days[g]), Records.days[home].size() - int(_limit_days[g]) - 1, held, broke])
			ok = ok and broke == 0
		var clickable := 0
		var all_idle := Records.latest_idle(Towns.ids())
		for w3 in all_idle:
			clickable += 1 if w3.has("at") and w3.at is Vector2 else 0
		print("Fresh start: %d of the last day's %d reasons have a place to jump to" % [clickable, all_idle.size()])
		ok = ok and clickable == all_idle.size()
		ok = ok and faults.is_empty() and entries > 0
	else:
		print("Fresh start: production records are switched off")
	print("Fresh start: top-ups by the script: 0 (it has no way to add any)")
	var all := JSON.stringify({"marks": marks, "curve": curve, "records": rec})
	var wrong := ""
	if drawn:                                                 # C1
		_drawn_words()
		wrong = hand.stand()
		print("Fresh start: the %d houses approved stand where they were planned, each on ground of its own, and there are no others: %s" % [hand.approved.size(), "yes" if wrong == "" else "NO, " + wrong])
		print("Fresh start: to compare two runs: every day's coin, goods, families and levels, in one word: %s; where the houses stand: %s" % [all.md5_text(), hand.places()])
	print("Fresh start: %s" % ("PASS" if ok and coin_ok and wrong == "" else "FAIL (%s)" % (wrong if wrong != "" else "coin piles up" if ok else "not everything was reached, or the records do not add up")))
	var out := FileAccess.open("user://fresh_start_curve.json", FileAccess.WRITE)
	if out:
		out.store_string(all)
	return ok and coin_ok and wrong == ""


## O16: so much of a good was made (bought ...) in all the days the records hold.
func _all_days(tid: int, good: String, why: String) -> int:
	var n := 0
	for v in Records.series([tid], good, why, 100000).values:
		n += int(v)
	return n
