extends RefCounted
## O12, the fresh reviewer: what a player does in the middle of something else, with a real mouse and real keys on the late town: "Deliver to" open and then a tool, a card, a good, another town, a deleted house;
## the view dragged and zoomed with the mouse on a pill or a mark; everybody forbidden on the way to a nearer stall and allowed again; a cart shed that goes; cards of carriers with two boats at one quay.
##   xvfb-run ... godot --path godot --rendering-driver opengl3 ... -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/who_review.gd [--only=goods,open,pills,near,card]
const QA := preload("res://tests/qa/qa.gd")
var m
var f: PlotField
var bad := 0
var n := 0
var tid := 0
var hand


func _ok(c: bool, what: String) -> bool:
	n += 1
	bad += 0 if c else 1
	print("QA who_review: %s %s" % ["ok  " if c else "FAIL", what])
	return c


func run(m_) -> void:
	m = m_
	f = m.field
	hand = load("res://tests/qa/who_map.gd").new()
	hand.m = m
	hand.f = f
	Play.ready()
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	m.sun_follows = false
	m._set_time(12.5)
	m.get_viewport().disable_3d = true
	await hand._frames(30)
	for t in LiveFish.towns:
		if f.town_mules(t) > 0 and (LiveFish.towns[t].plan.links as Array).size() > (LiveFish.towns[tid].plan.links as Array).size() or f.town_mules(tid) == 0:
			tid = t
	for t in LiveFish.towns:
		f.live_replan(t)
	hand.tid = tid
	f.show_town(tid)
	for p in QA.arg("only", "goods,open,pills,near,card").split(","):
		await call("_" + p)
	print("QA who_review: done, %d checks, %d faults" % [n, bad + hand.bad])
	m.get_tree().quit(1 if bad + hand.bad > 0 else 0)


func _clean() -> bool:                                          # nothing of the view is left in the picture
	return not f.deliver_view.is_open() and f.deliver_view.get_children().filter(func(c): return not c.is_queued_for_deletion()).is_empty()


func _drag(from: Vector2, by: Vector2, button: int, alt := false) -> void:
	await hand._move(from)
	for step in 12:
		if step in [0, 11]:
			var ev := InputEventMouseButton.new()
			ev.button_index = button
			ev.pressed = step == 0
			ev.alt_pressed = alt
			ev.position = m.get_viewport().get_final_transform() * (from + by * (1.0 if step == 11 else 0.0))
			ev.global_position = ev.position
			Input.parse_input_event(ev)
		else:
			var mv := InputEventMouseMotion.new()
			mv.button_mask = 1 << (button - 1)
			mv.alt_pressed = alt
			mv.relative = by / 10.0
			mv.position = m.get_viewport().get_final_transform() * (from + by * step / 10.0)
			mv.global_position = mv.position
			Input.parse_input_event(mv)
		await hand._frames(1)
	await hand._frames(4)


func _open() -> void:
	var h: Dictionary = hand._maker()
	var P := CarryChoices.places(f, h).filter(func(p): return str(p.why) == "")
	await hand._look(h.m, 90.0)
	for tool in ["delete", "draw", "zone", "place", "terrace", "use"]:
		if not await hand._open(h):
			return
		f.set_tool(tool)
		await hand._frames(40)
		_ok(_clean() and CarryChoices.chosen(f, h) == "", "tool %s: the choosing goes, nothing is chosen" % tool)
		f.set_tool("select")
		await hand._frames(3)
	await hand._open(h)
	Track.toggle("stone")
	await hand._frames(40)
	_ok(_clean() and Track.good == "stone", "a good from the bar: the choosing goes, stone shows (%s)" % Track.good)
	Track.stop()
	await hand._frames(5)
	await hand._open(h)                                         # another town
	var other := -1
	for t in Towns.ids():
		if t != tid:
			other = t
	f.show_town(other, true)
	await hand._frames(40)
	_ok(_clean() and CarryChoices.chosen(f, h) == "", "another town: the choosing goes")
	f.show_town(tid, true)
	await hand._look(h.m, 90.0)
	await hand._open(h)                                         # another card
	f.picked = f.plots.houses.filter(func(x): return x.has("pid") and f.house_id(x) != f.house_id(h))[0].m
	f._fill_picker()
	await hand._frames(40)
	_ok(_clean(), "another card: the choosing goes")
	f.set_tool("select")
	f.close_picker()
	await hand._look(h.m, 90.0)
	await hand._open(h)                                         # dragging the view from a mark, and zooming
	var T: Control = hand._tile(P[0].name_at)
	var was: Vector3 = m.cam.target
	await _drag(T.get_global_rect().get_center(), Vector2(120, 40), MOUSE_BUTTON_RIGHT)
	_ok(f.deliver_view.is_open() and (m.cam.target as Vector3).distance_to(was) > 2.0, "dragged with the right button from a mark: the view moves (%.1f m), the choosing stays" % (m.cam.target as Vector3).distance_to(was))
	var d: float = m.cam.dist
	await hand._click(T.get_global_rect().get_center(), MOUSE_BUTTON_WHEEL_DOWN)
	_ok(m.cam.dist > d, "the wheel on a mark zooms: %.0f to %.0f" % [d, m.cam.dist])
	Growth.speed = "fastest"                                     # it stays open while the town goes on
	for i in 200:
		await hand._frames(1)
	Growth.speed = "paused"
	_ok(f.deliver_view.is_open(), "it stays while the town goes on")
	var all: Array = f.plots.houses.duplicate()                   # the house itself is gone
	f.plots.houses.assign(all.filter(func(x): return f.house_id(x) != f.house_id(h)))
	await hand._frames(40)
	_ok(_clean(), "its house is gone: the choosing goes")
	f.plots.houses.assign(all)
	await hand._frames(5)


func _pills() -> void:
	var W := CarryChoices.ways(f, tid)
	Track.stop()
	Track.toggle("fish")
	var mid := Vector2.ZERO
	for k in W.fish:
		mid += (W.fish[k].a + W.fish[k].b) * 0.5
	mid /= W.fish.size()
	await hand._look(mid, 72.0)
	await hand._frames(40)
	var S: WhoPills = f.who_pills
	var P = null
	for q in S.pills.values():
		if q.visible and Rect2(200, 150, 1100, 500).has_point(q.position):
			P = q
	if not _ok(P != null, "a pill in the middle of the picture"):
		return
	await hand._click(hand._at(P, 0))
	_ok(int(P.may.get("porter", 0)) == 1, "porter first")
	var was: Vector3 = m.cam.target
	await _drag(hand._at(P, 0), Vector2(90, 30), MOUSE_BUTTON_RIGHT)
	_ok((m.cam.target as Vector3).distance_to(was) > 1.0 and int(P.may.get("porter", 0)) == 1, "dragged with the right button from a pill: the view moves (%.1f m), the pill is as he set it" % (m.cam.target as Vector3).distance_to(was))
	await hand._look(mid, 72.0)
	await hand._frames(40)
	var yaw: float = m.cam.yaw
	await _drag(hand._at(P, 0), Vector2(90, 0), MOUSE_BUTTON_MIDDLE)
	_ok(absf(m.cam.yaw - yaw) > 0.1, "the middle button from a pill turns the view: %.2f" % (m.cam.yaw - yaw))
	await hand._look(mid, 72.0)
	await hand._frames(40)
	yaw = m.cam.yaw
	await _drag(hand._at(P, 0), Vector2(90, 0), MOUSE_BUTTON_LEFT, true)
	_ok(absf(m.cam.yaw - yaw) > 0.1 and int(P.may.get("porter", 0)) == 1, "Alt and dragging from a pill turns the view and clicks nothing")
	await hand._look(mid, 72.0)
	await hand._frames(40)
	for button in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
		for i in 6:
			var d: float = m.cam.dist
			var at: Vector2 = hand._at(P, 0) if P.visible else Vector2(700, 400)
			await hand._click(at, button)
			await hand._frames(3)
			_ok(m.cam.dist != d and is_instance_valid(P) and int(P.may.get("porter", 0)) == 1, "the wheel on a pill zooms: %.0f to %.0f" % [d, m.cam.dist])
	await hand._frames(40)
	var on := S.pills.values().filter(func(q): return q.visible)
	_ok(on.size() > 0 and on.all(func(q): return Rect2(0, 0, 1600, 900).intersects(Rect2(q.position, q.size))), "zoomed out and in: %d pills, all in the picture" % on.size())
	await hand._click(hand._at(P, 0), MOUSE_BUTTON_RIGHT)
	_ok(P.may.is_empty(), "a plain right click: back to normal")
	f.set_tool("draw")                                           # pills shown, then a tool: a click on a pill does not draw
	await hand._frames(10)
	print("QA who_review: with the lane tool: %d pills in sight, good %s" % [S.pills.values().filter(func(q): return q.visible).size(), Track.good])
	f.set_tool("select")
	Track.stop()
	await hand._frames(5)
	_ok(S.pills.is_empty(), "no good: no pills")


## A stall chosen for one of the goods of a house leaves its other goods alone, and a house with another trade is not held to it.
func _goods() -> void:
	var seen := 0
	for h in f.plots.houses:
		var t := int(h.get("town", 0))
		if not h.has("pid") or CarryChoices.goes_to(f, h) == "":
			continue
		var all := func() -> Array: return LiveFish.towns[t].plan.landings.filter(func(L): return str(L.house).get_slice("#", 0) == f.house_id(h))
		if all.call().size() < 2:
			continue
		for p in CarryChoices.places(f, h):
			if str(p.why) != "" or not str(p.name_at).begins_with("stall:"):
				continue
			seen += 1
			CarryChoices.send(f, h, p.name_at)
			_ok(CarryChoices.goes_to(f, h) == str(p.name_at) and CarryChoices.chosen(f, h) == str(p.name_at) and not all.call().any(func(L): return L.has("barred")), "%s to a stall: nothing else of the house is stopped" % h.use)
		CarryChoices.send(f, h, "")
		_ok(CarryChoices.chosen(f, h) == "", "and the nearest again")
	_ok(seen > 0, "%d choices of houses with two goods" % seen)
	for h in f.plots.houses:
		if f.live_good_of(str(h.get("use", "home"))) == "fish":
			for p in CarryChoices.places(f, h):
				if str(p.why) == "" and str(p.name_at).begins_with("stall:"):
					var was := str(h.use)
					CarryChoices.send(f, h, p.name_at)
					h.use = "potter"
					_ok(CarryChoices.chosen(f, h) == "" and Choices.allows(Towns.book(int(h.town)), "pottery", "land:" + f.house_id(h), "store:1.0,1.0"), "a fisher sent to a fish stall becomes a potter: his pots go to the nearest")
					h.use = was
					CarryChoices.send(f, h, "")
					return


## Everybody forbidden on the way to a nearer stall, then allowed again: a day each. And the same on the way to the store house.
func _near() -> void:
	Growth.speed = "paused"
	var b := Towns.book(tid)
	var T: Dictionary = LiveFish.towns[tid]
	var L = null
	for q in T.plan.landings:
		if L == null and not (q.get("near", []) as Array).is_empty() and str(q.get("crew", "")) != "rod" and int(q.n) > 1:
			L = q
	if not _ok(L != null, "a maker with a stall nearer than the store house"):
		return
	var good := str(L.get("good", "fish"))
	var house := str(L.house)
	var stall := str(L.near[0][1])
	var name_ := CarryNow.by_spot(stall, f.live_spot(stall, T))
	var key := "land:%s>%s" % [house, name_]
	print("QA who_review: %s of %s, nearer: %s, else %s" % [good, house, stall, L.to])
	var free := await _day(house, stall, good)
	for k in Choices.KINDS:
		Choices.set_may(b, good, key, k, -1)
	f.live_replan(tid)
	_ok(CarryChoices.ways(f, tid).get(good, {}).has(key), "all forbidden: the way still has its pill")
	var none := await _day(house, stall, good)
	for i in 2:                                                  # by clicks on the pill, as he does it: forbid goes to allow
		CarryChoices.click(f, tid, good, key, Choices.KINDS[i])
	Choices.clear_may(b, good, key)
	f.live_replan(tid)
	var again := await _day(house, stall, good)
	_ok(free[0] > 0 or again[0] > 0, "to the stall while all may: %d and %d crates a day" % [free[0], again[0]])
	_ok(none[0] == 0 and none[1] > 0, "forbidden: %d to the stall, %d to the store house; %d left at the door" % none)
	_ok(again[0] + again[1] > 0 and again[2] <= maxi(3, free[2] + 3), "allowed again: %d to the stall, %d to the store house, %d left at the door (before: %d)" % (again + [free[2]]))


func _day(house: String, stall: String, good: String) -> Array:
	var T: Dictionary = LiveFish.towns[tid]
	var had := {}
	for ld in T.loads:
		had[int(ld.id)] = true
	var out := [0, 0, 0]
	var day := int(Records.today)
	Growth.speed = "fastest"
	while Records.today < day + 1 or f.live_hour() < 19.0:
		await m.get_tree().process_frame
		for ld in LiveFish.towns[tid].loads:
			if not had.has(int(ld.id)) and str(ld.from) == "land:" + house:
				out[0 if str(ld.to) == stall else 1] += int(ld.n)
			had[int(ld.id)] = true
	Growth.speed = "paused"
	for q in LiveFish.towns[tid].places.get("land:" + house, []):
		out[2] += int(q[0])
	return out


## A tall card that reaches into the corner of the small sea map: its + still takes the click.
func _card() -> void:
	var store = null
	for s in f.services:
		if int(s.get("town", 0)) == tid and store == null and str(s.kind) == "store_house" and not s.has("site"):
			store = s
	var key := Carrying.key_service(store.at)
	var was := int(Carrying.locks(Towns.book(tid)).get(key, 0))
	await hand._look(store.at, 30.0)
	await hand._frames(20)
	f._ground_under(Vector2(800, 450))
	await hand._click(m.get_viewport().get_camera_3d().unproject_position(Vector3(store.at.x, f.height(store.at.x, store.at.y) + 1.0, store.at.y)))
	await hand._frames(5)
	var mules = f.picker.find_child("Crew_mule", true, false)
	if mules != null:
		await hand._click(mules.get_global_rect().get_center())                # (UI4: the store house's card: the mules' box, beside the card)
	await hand._frames(5)
	var plus = f.picker.find_child("CrewMore", true, false)
	if not _ok(plus != null, "the store house's card has a + for mules"):
		return
	var sea: Rect2 = m.sea_map_panel.get_global_rect()
	m.sea_map_panel.global_position += plus.get_global_rect().get_center() - sea.get_center()   # the worst case: the map right where the + is
	await hand._frames(3)
	await hand._click(plus.get_global_rect().get_center())
	await hand._frames(5)
	_ok(int(Carrying.locks(Towns.book(tid)).get(key, 0)) == was + 1, "a + under the small sea map takes the click")
	f.close_picker()
	await hand._frames(3)
	_ok(m.sea_map_panel.is_visible_in_tree(), "and the small map is back when the card is closed")
	m.sea_map_panel.global_position = sea.position
