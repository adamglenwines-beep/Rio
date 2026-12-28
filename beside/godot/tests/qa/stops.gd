extends RefCounted
## How long does the picture stand still after each thing the player does (28 Dec 2026)? A saved town, played as he plays it (the work after a change spread over the next pictures),
## at every speed of --speeds: the end of a day, a house's function changed, a shrine placed, a road finished, each --rounds= times. The picture of the island is not drawn: the scripts' share only.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/stops.gd [--speeds=slow,fastest] [--rounds=2] [--only=day,use,shrine,pick,road,wall,pier,unpier] [--each=30]
## Lines begin with "Stop10". click = the picture of the click itself; longest = the longest one after it, in the game's own computing time, and what it was made of; done = until ways, plan and drawing
## have followed. --check: after each thing, are the ways kept from before (FootWays.led_round) the same as looked for afresh? --onego: all in one go (as a run with other switches does it). --each=N: every picture over N ms. Old against new: the same command, taking turns.
const QA := preload("res://tests/qa/qa.gd")
var m
var f
var tag := ""
var sum := {}


static func cpu() -> float:
	var file := FileAccess.open("/proc/self/schedstat", FileAccess.READ)
	return float(file.get_line().get_slice(" ", 0)) / 1000000.0 if file != null else Time.get_ticks_usec() / 1000.0


func settled() -> bool:
	if not f._steps.is_empty() or f._live_sig != f._live_key() or not f._plans_left.is_empty() or not f._day_parts.is_empty():
		return false
	if f.has_method("town_behind") and f.town_behind():
		return false
	if f.get("_marks_on") or f.get("_marks_late"):              # (the marks along the lanes, while the road tool is in hand)
		return false
	return f.movers == null or not (f.movers.dirty or f.movers._building)


func made_of(parts: Dictionary) -> String:
	var ks: Array = parts.keys().filter(func(k): return int(parts[k]) >= 2000)
	ks.sort_custom(func(a, b): return int(parts[a]) > int(parts[b]))
	return ", ".join(ks.slice(0, 9).map(func(k): return "%s %.0f" % [str(k).strip_edges(), int(parts[k]) / 1000.0]))


func quiet(most := 1500) -> void:
	var n := 0
	for i in most:
		await m.get_tree().process_frame
		n = n + 1 if settled() else 0
		if n >= 20:
			return
	print("Stop10: %s NOT QUIET: steps %d, plan %s, left %d, day %d" % [tag, f._steps.size(), str(f._live_sig == f._live_key()), f._plans_left.size(), f._day_parts.size()])


func watch(what: String, act: Callable) -> void:
	if what == "day":                                          # (first up to a moment before its end: all hours jumped over come in one picture, which no player ever sees)
		await quiet()
		for i in 60:                                              # the clock jumps, which it never does in play: the hours jumped over are caught up at once and are not timed
			Coin.clock = float(Coin.cfg.rent.every_seconds) - 2.5 * GameClock.times()
			if i in [5, 30]:
				f._tick_whole = true
				f.live_tick(false)
				f._tick_whole = false
			await m.get_tree().process_frame
	else:
		await quiet()
	var day := int(Records.today)
	FreezeLog.fine_parts = {}
	var c := cpu()
	begun = -1.0
	var said = act.call()
	if begun >= 0.0:
		c = begun
	if said is String and said != "":
		print("Stop10: %s %s: %s" % [tag, what, said])
		return
	var pics := []
	var t0 := Time.get_ticks_msec()
	var done := 0
	var n := 0
	for i in 3000:
		await m.get_tree().process_frame
		var c2 := cpu()
		pics.append([c2 - c, FreezeLog.fine_parts])
		FreezeLog.fine_parts = {}
		c = cpu()
		n = n + 1 if settled() else 0
		if n == 0:
			done = Time.get_ticks_msec() - t0
		if n >= 25 and (what != "day" or int(Records.today) > day) and Time.get_ticks_msec() - t0 > 2500:
			break
	var most := 1
	for i in range(1, pics.size()):
		if pics[i][0] > pics[most][0]:
			most = i
	var rest: Array = pics.slice(1).map(func(p): return p[0])
	rest.sort()
	rest.reverse()
	print("Stop10: %-7s %-9s | click %4.0f | longest %4.0f, next %.0f %.0f %.0f | done %5d | %s%s" % [tag, what, pics[0][0], rest[0], rest[1], rest[2], rest[3], done, made_of(pics[most][1]), "" if day == int(Records.today) or what == "day" else " (a day ended)"])
	(sum.get_or_add("%s %s" % [tag, what], []) as Array).append([pics[0][0], rest[0]])
	if QA.has("check"):
		check()
	if QA.arg("each") != "":
		for i in pics.size():
			if pics[i][0] > float(QA.arg("each")):
				print("Stop10:       picture %d: %.0f ms: %s" % [i, pics[i][0], made_of(pics[i][1])])


## All ways the towns' plans ask for: with what is kept, and with nothing kept.
func check() -> void:
	var got := []
	var t := []
	for fresh in [false, true]:
		f._way_cache = {}
		f._land_ways = {}
		f._cart_ways = {}
		f._led_near = {}
		if fresh:
			f.feet()._done = [{}, {}]
		t.append(Time.get_ticks_msec())
		for tid in LiveFish.towns:
			f.live_plan(int(tid))
		got.append(f._land_ways.duplicate())
	t.append(Time.get_ticks_msec())
	var bad := 0
	for k in got[1]:
		if got[0].get(k) != got[1][k]:
			bad += 1
	print("Stop10 check: %d ways, %d other than afresh; %d ms with what is kept, %d ms afresh" % [got[1].size(), bad + absi(got[0].size() - got[1].size()), t[1] - t[0], t[2] - t[1]])


func day() -> void:                                          # (it ends by itself while watch() looks)
	pass


func use() -> String:
	for h in f.plots.houses:
		if str(h.get("kind", "")) == "annex" or int(Play.homes.get(f.house_id(h), 0)) <= 0 or changed.has(f.house_id(h)):
			continue
		for u in Uses.cfg.uses:
			if str(u) != str(h.get("use", "")) and Uses.can(h, str(u)) == "":
				changed[f.house_id(h)] = true
				f.set_tool("use")
				f.picked = h.m
				f.choose_function(str(u))
				f.close_picker()
				f.set_tool("select")
				return ""
	return "no house"


var changed := {}
var tried := 0
func shrine() -> String:
	var well: Vector2 = Towns.book(int(Towns.ids()[0])).at
	var from := tried
	var t0 := Time.get_ticks_msec()
	while tried < 400:
		tried += 1
		var q: Vector2 = f.place_spot("shrine", well + Vector2.from_angle(tried * 0.7) * (12.0 + tried * 0.8))
		if f.place_service("shrine", q, false, true) == "":
			print("Stop10:       %d places tried before one was free: looked for in %d ms, which is not counted" % [tried - from - 1, Time.get_ticks_msec() - t0])
			f.set_tool("place")
			begun = cpu()
			f.place_service("shrine", q)
			f.set_tool("select")
			tried += 25
			return ""
	return "no place: " + str(no_pier)


## A building set down at a lane, where there is room for it (--only=church_rustic,store_house: FS1). It is paid for.
func put(kind: String) -> String:
	for t in Towns.books:
		Towns.book(int(t)).purse = 50000
		for k in ["stone", "wood"]:
			Towns.book(int(t)).stock[k] = 900
	for L in f.plots.lines:
		for i in range(1, L.pts.size() - 1, 3):
			for sd: float in [-6.0, 6.0, -9.0, 9.0]:
				var q: Vector2 = f.place_spot(kind, L.pts[i] + ((L.pts[i + 1] - L.pts[i - 1]) as Vector2).normalized().orthogonal() * sd)
				if f.place_service(kind, q, false, true) == "":
					spot = q
					return ""
	return "no place: " + str(no_pier)


var spot := Vector2.INF
func set_down(kind: String) -> String:
	f.set_tool("place")
	var no: String = f.place_service(kind, spot)
	f.set_tool("select")
	return no


var begun := -1.0                                            # when the click itself began: what the check does before it (looking for a place, taking the tool in hand) is not counted
func pick() -> String:                                       # the road tool taken in hand
	f.set_tool("select")
	begun = cpu()
	f.set_tool("draw")
	return ""


var lanes := 0
func road() -> String:
	while lanes < f.plots.paths.size():
		var path: Dictionary = f.plots.paths[lanes]
		lanes += 1
		var pts: Array = path.pts
		if bool(path.closed) or pts.size() < 2 or path.has("own"):
			continue
		f.set_tool("draw")
		begun = cpu()
		f.drawing = [pts[-1], (pts[-1] as Vector2) + ((pts[-1] as Vector2) - (pts[-2] as Vector2)).normalized() * 20.0]
		f.finish_path()
		f.set_tool("select")
		if f.drawing.is_empty():
			return ""
	return "no lane"


## BW1: a straight breakwall of 24 m out from the shore near a harbour, and a pier from the shore; both looked for beforehand. unpier: that pier deleted.
var shores := []
var at_shore := 0
var at_of := {"wall": 0, "pier": 0}                 # (each looks along the shore from the beginning)
var no_pier := {}
func shore(kind: String) -> String:
	Breakwall.ready()
	Piers.ready()
	if shores.is_empty():
		var c: Vector2 = Towns.book(int(Towns.ids()[0])).at
		for s in f.services:
			if str(s.kind) in ["dock", "pier", "quay"]:
				c = s.at
				break
		for r in range(10, 200, 7):
			for k in 48:
				var q := c + Vector2.from_angle(TAU * k / 48.0) * r
				if PlotField.height(q.x, q.y) < 0.3 and PlotField.height(q.x, q.y) > -0.5:
					var g := Vector2(PlotField.height(q.x - 6, q.y) - PlotField.height(q.x + 6, q.y), PlotField.height(q.x, q.y - 6) - PlotField.height(q.x, q.y + 6))
					if g.length() > 0.3:
						shores.append([q, g.normalized()])
	for t in Towns.books:
		Towns.book(int(t)).purse = 50000
		for k in ["stone", "wood"]:
			Towns.book(int(t)).stock[k] = 900
	at_shore = int(at_of[kind])
	while at_shore < shores.size():
		var P: Array = shores[at_shore]
		at_shore += 1
		if kind == "wall":
			if f.wall_start(P[0]) != null and f.wall_check([P[0], P[0] + P[1] * 24.0]) == "":
				spot = P[0]
				way_out = P[1]
				at_shore += 12; at_of[kind] = at_shore
				return ""
		var pw := str(f.pier_plan(P[0], P[0] + P[1] * 17.0).why) if kind == "pier" else "-"
		no_pier[pw] = int(no_pier.get(pw, 0)) + 1
		if pw == "":
			spot = P[0]
			way_out = P[1]
			at_shore += 12; at_of[kind] = at_shore
			return ""
	return "no place: " + str(no_pier)


var way_out := Vector2.ZERO
var last_pier := Vector2.INF
func put_out(kind: String) -> String:
	if kind == "unpier":
		return "" if f.remove_service(last_pier) else "no pier"
	if kind == "pier":
		var plan: Dictionary = f.pier_plan(spot, spot + way_out * 17.0)
		last_pier = plan.at
		return f.place_pier(plan)
	f.place_kind = "breakwall"
	f.set_tool("place")
	f.wall_pts = [spot, spot + way_out * 24.0]
	var ok: bool = f.wall_finish() and f.wall_pts.is_empty()
	f.set_tool("select")
	return "" if ok else str(f.note)


func run(m_) -> void:
	m = m_
	f = m.field
	m.get_viewport().disable_3d = true
	PlotField.spread = not QA.has("onego")
	MoversView.on = true
	Play.ready()
	Play.cfg["autosave"] = false
	Growth.speed = "slow"
	FreezeLog.ready()
	FreezeLog.on = true
	FreezeLog.fine_on = true
	Engine.max_fps = 60
	tag = "load"
	await watch("settling", func(): pass)
	print("Stop10: %d houses, %d families, %d towns, day %d" % [f.plots.houses.size(), Play.homes.values().reduce(func(a, b): return a + int(b), 0), Towns.ids().size(), int(Records.today)])
	var only := QA.arg("only", "day,use,shrine,pick,road").split(",")
	for sp in QA.arg("speeds", "slow,fastest").split(","):
		Growth.speed = sp
		tag = {"slow": "1x", "fast": "5x", "fastest": "10x"}.get(sp, sp)
		for k in int(QA.arg("rounds", "2")):
			for o in only:
				if o in ["wall", "pier", "unpier"]:
					var none := shore(o) if o != "unpier" else ""
					if none != "":
						print("Stop10: %s %s: %s" % [tag, o, none])
						continue
					await watch(o, put_out.bind(o))
					continue
				if Households.cfg.services.has(o) and o != "shrine":      # (looked for beforehand: that is no part of the click)
					var no := put(o)
					if no != "":
						print("Stop10: %s %s: %s" % [tag, o, no])
						continue
					await watch(o, set_down.bind(o))
					continue
				await watch(o, {"day": day, "use": use, "shrine": shrine, "road": road, "pick": pick}[o])
	for k in sum:
		print("Stop10 sum: %-14s click %4.0f, longest after %4.0f" % [k, sum[k].map(func(p): return p[0]).max(), sum[k].map(func(p): return p[1]).max()])
	await quiet()
	var fams := 0
	for id in Play.homes:
		fams += int(Play.homes[id])
	print("Stop10 end: day %d, families %d" % [int(Records.today), fams])
	m.get_tree().quit()
