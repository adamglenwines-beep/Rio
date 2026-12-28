extends RefCounted
## HC1: the hand carts of the dockhouse's men in a running town: which of their ways a cart can go, how they went and what they brought in --days= days, what waited at dusk and what rotted.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/hand_carts.gd [--days=3] [--changes]
## --changes: with a cart on the road the game is saved and loaded, a lane of its way is taken away, the dockhouse is deleted, a new game is begun. Runs in older versions too (without --changes): lines begin "Hand".
const QA := preload("res://tests/qa/qa.gd")
const SLOT := "hand-carts"
static var loading := {}
var m
var f: PlotField
var checks := 0
var bad := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	bad += 0 if ok else 1
	print("Hand: %s %s" % ["ok   " if ok else "WRONG", what])


func run(m_) -> void:
	m = m_
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	m.get_viewport().disable_3d = true
	for i in 6:
		await m.get_tree().process_frame
	if not loading.is_empty():
		await _loaded()
		return
	if QA.has("changes"):
		await _changes()
		return
	if QA.arg("keep", "") != "":
		await _keep(int(QA.arg("keep", "2")))
		return
	if QA.has("cartpics"):
		await _shots()
		return
	if QA.arg("frames", "") != "":
		await _frames(int(QA.arg("frames", "1500")))
		return
	ways()
	await _days(int(QA.arg("days", "3")))
	m.get_tree().quit()


## Every way of the dockhouse's men: how far on foot and by cart.
func ways() -> void:
	for tid in LiveFish.towns:
		var P: Dictionary = LiveFish.towns[tid].get("plan", {})
		var by := {"cart": 0, "steps": 0}
		var says := []
		var wrong := []
		for li in P.get("links", []):
			if li.has("dock"):
				var a = f.live_spot(str(li.from), LiveFish.towns[tid])
				var b = f.live_spot(str(li.to), LiveFish.towns[tid])
				if f.has_method("cart_effort") and a != null and b != null and (li.has("hand_cart") != (f._cart_way(a, b) and not is_inf(float(li.eff))) or li.has("hand_cart") and absf(float(li.hand_cart) - f.cart_effort(a, b)) > 1.0):
					wrong.append("%s>%s %s" % [li.from, li.to, li.goods[0]])
				by["cart" if li.has("hand_cart") else "steps"] += 1
				says.append("%s>%s %s: %.0f / %s" % [str(li.from).left(6), str(li.to).left(7), str(li.goods[0]), float(li.eff), "%.0f" % float(li.hand_cart) if li.has("hand_cart") else "-"])
		if RealCarry.cfg.has("handcart") and not says.is_empty():
			check(wrong.is_empty(), "town %d: each way says rightly whether a cart can go and how far that is%s" % [int(tid), "" if wrong.is_empty() else ": not " + ", ".join(wrong)])
		print("Hand: town %d: dockhouse %s; %d ways: %d for a cart, %d only by hand | %s" % [int(tid), str(P.get("dock", {})), says.size(), by.cart, by.steps, ", ".join(says.slice(0, 12))])


func _days(n: int) -> void:
	var seen := {}
	var sum := {}                                               # "town kind" -> [trips, crates]
	var last := int(Records.today) + n
	var who := {}                                               # town -> {kind: [trips, crates]}, late: town -> {good: crates left at dusk, all days together}
	var late := {}
	var book := {}
	var day := int(Records.today)
	Growth.speed = "fastest"
	while int(Records.today) < last:
		await m.get_tree().process_frame
		_note(seen, sum)
		for tid in LiveFish.towns:                              # (each day's record itself: it is still ours when the town has dropped it)
			for d in LiveFish.towns[tid].get("carried", {}):
				if int(d) >= day and int(d) < last:
					book["%d %d" % [int(tid), int(d)]] = [tid, LiveFish.towns[tid].carried[d]]
	for q in book.values():
		for k in q[1].get("who", {}):
			var w: Dictionary = who.get_or_add(q[0], {})
			w[k] = [int(w.get(k, [0, 0])[0]) + int(q[1].who[k].trips), int(w.get(k, [0, 0])[1]) + int(q[1].who[k].n)]
		for g in q[1].get("late", {}):
			var l: Dictionary = late.get_or_add(q[0], {})
			l[g] = int(l.get(g, 0)) + int(q[1].late[g])
	Growth.speed = "paused"
	for k in sum:
		print("Hand: %d days, %s: %d trips, %d crates" % [n, k, sum[k][0], sum[k][1]])
	for tid in LiveFish.towns:
		print("Hand: town %d, by who [trips, crates]: %s | left at dusk, all days together %s | rotted so far %d | families %d" % [int(tid), str(who.get(tid, {})), str(late.get(tid, {})), int(LiveFish.towns[tid].count.get("spoiled", 0)), int(Play.families(int(tid)))])


func _note(seen: Dictionary, sum: Dictionary) -> void:
	for tid in LiveFish.towns:
		for ld in LiveFish.towns[tid].loads:
			var id := "%d:%d" % [int(tid), int(ld.id)]
			if str(ld.get("carrier", "")).begins_with("dock:") and not seen.has(id):
				seen[id] = true
				var k := "town %d dockhouse %s" % [int(tid), str(ld.who)]
				var had: Array = sum.get(k, [0, 0])
				sum[k] = [int(had[0]) + (1 if int(ld.get("leg", 1)) == 1 else 0), int(had[1]) + int(ld.n)]


## Until somebody of a dockhouse is on the road with a cart: [town, load], [] = nobody in three days.
## on_lane: one whose way goes over a lane.
func _out(on_lane := false) -> Array:
	Growth.speed = "fastest"
	var day := int(Records.today)
	var told := Time.get_ticks_msec()
	var last := day + 3
	while int(Records.today) < last:
		if Time.get_ticks_msec() > told + 60000:
			told = Time.get_ticks_msec()
			print("Hand: looking: day %d, hour %.1f" % [int(Records.today), f.live_hour()])
		if int(Records.today) != day:
			day = int(Records.today)
			print("Hand: day %d: nobody yet" % day)
		await m.get_tree().process_frame
		for tid in LiveFish.towns:
			for ld in LiveFish.towns[tid].loads:
				if str(ld.who) == "handcart" and (not on_lane or not _lanes(int(tid), ld).is_empty()):
					Growth.speed = "paused"
					await m.get_tree().process_frame
					return [int(tid), ld]
	Growth.speed = "paused"
	return []


## The lanes his way goes over, the last first.
func _lanes(tid: int, ld: Dictionary) -> Array:
	var T: Dictionary = LiveFish.towns[tid]
	var a = f.live_spot(str(ld.from), T)
	var b = f.live_spot(str(ld.to), T)
	var out := []
	if a == null or b == null:
		return out
	var way: PackedVector2Array = f.cart_way(a, b)
	for i in range(f.plots.paths.size() - 1, -1, -1):
		var pts: Array = f.plots.paths[i].pts
		if range(pts.size() - 1).any(func(k): return range(way.size()).any(func(j): return Geometry2D.get_closest_point_to_segment(way[j], pts[k], pts[k + 1]).distance_to(way[j]) < 1.0)):
			out.append(i)
	return out


func _changes() -> void:
	ways()
	var o := await _out(true)
	if o.is_empty():
		o = await _out()
	check(not o.is_empty(), "a man of the dockhouse is out with his cart")
	if o.is_empty():
		_end()
		return
	print("Hand: %d of %s, %s > %s" % [int(o[1].n), LiveFish.food_of(o[1].items[0]), str(o[1].from), str(o[1].to)])
	loading = {"town": o[0], "id": int(o[1].id), "who": str(o[1].who), "n": int(o[1].n), "arrive": float(o[1].arrive), "checks": checks, "bad": bad}
	f.save_game(SLOT)
	f.load_game(SLOT)


func _load(tid: int, id: int) -> Dictionary:
	for ld in LiveFish.towns.get(tid, {}).get("loads", []):
		if int(ld.id) == id:
			return ld
	return {}


func _loaded() -> void:
	var was := loading
	loading = {}
	checks = int(was.checks)
	bad = int(was.bad)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path(SLOT)))
	Growth.speed = "paused"
	for i in 200:
		await m.get_tree().process_frame
	var ld := _load(int(was.town), int(was.id))
	check(not ld.is_empty() and str(ld.who) == str(was.who) and int(ld.n) == int(was.n) and is_equal_approx(float(ld.arrive), float(was.arrive)), "after a save and a load he is still on his way, with his cart and his crates")
	if ld.is_empty():
		_end()
		return
	var seen: Array = f.movers.guests.filter(func(g): return g.has("cart"))
	check(not seen.is_empty(), "and he is seen with it (%d)" % seen.size())
	# he is sent over a lane, and every lane of his way is taken away
	var tid := int(was.town)
	var T: Dictionary = LiveFish.towns[tid]
	if _lanes(tid, ld).is_empty():
		var keys: Array = T.places.keys().filter(func(k): return str(k).get_slice(":", 0) in ["store", "stall", "quay"] and f.live_spot(str(k), T) != null)
		var most := 0
		for x in keys:
			for y in keys:
				if str(x) < str(y) and f.live_spot(str(x), T).distance_to(f.live_spot(str(y), T)) > 15.0 and f._cart_way(f.live_spot(str(x), T), f.live_spot(str(y), T)):
					var over := _lanes(tid, {"from": x, "to": y}).size()   # (the one that needs most lanes)
					if over > most:
						most = over
						ld["from"] = str(x)
						ld["to"] = str(y)
		ld.arrive = float(ld.arrive) + 2.0
		if ld.has("path"):                                     # (a round of several stops: only this one leg now)
			print("Hand: he was on a round: %s" % [ld.path])
			ld.erase("path")
		print("Hand: sent from %s to %s instead" % [str(ld.from), str(ld.to)])
	var a: Vector2 = f.live_spot(str(ld.from), T)
	var b: Vector2 = f.live_spot(str(ld.to), T)
	var gone := _lanes(tid, ld)
	check(f._cart_way(a, b) and not gone.is_empty(), "he is on a way with lanes (%d) that a cart can go" % gone.size())
	var n := 0
	for turn in 12:                                            # (there may be another way round: that goes too)
		for i in gone:
			f.plots.remove_path(i)
			n += 1
		f.refresh()
		f.finish_steps()
		gone = _lanes(tid, ld) if f._cart_way(a, b) else []
		if gone.is_empty():
			break
	if f._cart_way(a, b):                                      # (open ground leads there too: then as if that had steps)
		print("Hand: over open ground a cart still can: now as if there were steps")
		for k in f._cart_ways:
			f._cart_ways[k] = false
		f._carts_for = {}
	Growth.speed = "slow"
	for i in 400:
		await m.get_tree().process_frame
		ld = _load(tid, int(was.id))
		if ld.is_empty() or str(ld.who) == "person":
			break
	Growth.speed = "paused"
	print("Hand: hour %.2f, looked at %s, the lanes are %s" % [f.live_hour(), str(f._carts_for), str(f._walk_seen)])
	print("Hand: %d lanes taken away; a cart can go there: %s; he goes as %s" % [n, str(f._cart_way(a, b)), str(ld.get("who", "(he has arrived)"))])
	check(not f._cart_way(a, b) and str(ld.get("who", "")) == "person" and int(ld.n) == int(was.n), "no cart can go there any more: he goes on by hand, with all he had")
	check(LiveFish.balance(T).ok, "and every crate is somewhere")
	ways()
	# the dockhouse goes
	for i in range(f.services.size() - 1, -1, -1):
		if str(f.services[i].kind) == "dockhouse" and int(f.services[i].get("town", 0)) == tid:
			f.remove_service(f.services[i].at)
	Growth.speed = "slow"
	for i in 200:
		await m.get_tree().process_frame
	check(not LiveFish.towns[tid].plan.has("dock") and LiveFish.balance(LiveFish.towns[tid]).ok, "the dockhouse is deleted: it has no men any more, and every crate is somewhere")
	f.new_game()
	for i in 60:
		await m.get_tree().process_frame
	check(f.movers.guests.all(func(g): return not g.has("cart")) and not _stands(), "a new game: no cart is left standing")
	_end()


## --keep=N: the town is saved N times with a man and his cart on the road, as hand1, hand2 ... (without a picture: the days go by quickly); then --qasave=hand1 --cartpics --out=DIR takes the pictures of him in the PC
## renderer: from the usual height, from nearer, from close by and from behind.
func _keep(n: int) -> void:
	for i in n:
		var o := await _out()
		if o.is_empty():
			break
		print("Hand: kept as hand%d: %d of %s, %s > %s, hour %.2f" % [i + 1, int(o[1].n), LiveFish.food_of(o[1].items[0]), str(o[1].from), str(o[1].to), f.live_hour()])
		f.save_game("hand%d" % (i + 1))
		Growth.speed = "slow"
		while not _load(int(o[0]), int(o[1].id)).is_empty():
			await m.get_tree().process_frame
	m.get_tree().quit()


func _shots() -> void:
	Growth.speed = "slow"
	var on := []
	for i in 900:                                              # (he is drawn a picture or two after the load)
		await m.get_tree().process_frame
		on = f.movers.guests.filter(func(g): return g.has("cart"))
		if not on.is_empty() and i > 8 and f.movers.guests.all(func(g): return g == on[0] or not g.has("w") or (g.w.at as Vector2).distance_to(on[0].w.at) > 3.5):   # (a mule that set off with him has gone ahead)
			break
	Growth.speed = "paused"
	print("Hand: hour %.2f, %d with a cart of %d figures" % [f.live_hour(), on.size(), f.movers.guests.size()])
	if not on.is_empty():
		var w: Dictionary = on[0].w
		var at := Vector3(w.at.x, float(w.y) + 0.8, w.at.y)
		var yaw := rad_to_deg(atan2(w.dir.x, w.dir.y))
		m.get_viewport().disable_3d = false
		QA.prep(m, 13.0)
		for v in [["usual", 60.0, -38.0, 60.0], ["near", 55.0, -30.0, 13.0], ["close", 60.0, -20.0, 5.5], ["other", -60.0, -22.0, 5.5]]:
			QA.look(m, at, yaw + float(v[1]), float(v[2]), float(v[3]))
			await QA.snap(m, "%s/%s-%s.png" % [QA.arg("out", "."), QA.arg("qasave", "hand"), v[0]])
			print("Hand: picture %s: %d draw calls, %d thousand triangles" % [v[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	m.get_tree().quit()


func _stands() -> bool:                                     # (is any part of a truck or of its load still shown?)
	return f.movers.carts.get_children().any(func(c): return c.visible)


## An ordinary picture: the scripts' share, in ms, over so many pictures from 13:00 on, the clock at its slowest.
func _frames(n: int) -> void:
	Growth.speed = "fastest"
	while f.live_hour() < 13.0 or f.live_hour() > 13.5:
		await m.get_tree().process_frame
	Growth.speed = "slow"
	for i in 200:
		await m.get_tree().process_frame
	var all := []
	for i in n:
		await m.get_tree().process_frame
		all.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	all.sort()
	print("HandTime: ordinary picture: median %.2f ms, mean %.2f, 95 of 100 under %.2f (%d figures)" % [all[n / 2], all.reduce(func(a, b): return a + b, 0.0) / n, all[n * 95 / 100], f.movers.guests.size()])
	m.get_tree().quit()


func _end() -> void:
	print("Hand carts in the town: %d checks, %d failed" % [checks, bad])
	m.get_tree().quit(0 if bad == 0 else 1)
