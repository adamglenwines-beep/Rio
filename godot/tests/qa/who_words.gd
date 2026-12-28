extends RefCounted
## O12 and O6 looked at: the words "you forbade it" on a store house's card, on the map and in the list at the top, and a cart with a mixed load on its way. Pictures: --out=<dir>.
##   ... -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/who_words.gd --out=<dir>
const QA := preload("res://tests/qa/qa.gd")
var m
var f: PlotField
var hand


func run(m_) -> void:
	m = m_
	f = m.field
	hand = load("res://tests/qa/who_map.gd").new()
	hand.m = m
	hand.f = f
	Play.ready()
	Play.cfg["autosave"] = false
	var pace := Growth.speed
	m.sun_follows = false
	m._set_time(12.5)
	m.get_viewport().disable_3d = true
	await hand._frames(10)
	var tid := 0
	for t in LiveFish.towns:
		if f.town_mules(t) > f.town_mules(tid):
			tid = t
	f.show_town(tid)
	if "mix" in QA.arg("only", "mix,words"):
		await _mixed(tid, pace)
	if "words" in QA.arg("only", "mix,words"):
		await _barred(tid, pace)
	m.get_tree().quit()


func _tick(pace: String, part := 960.0) -> void:
	Growth.speed = pace
	f._play_tick(float(Coin.cfg.rent.every_seconds) / part)
	Growth.speed = "paused"


func _mixed(tid: int, pace: String) -> void:
	var shot := 0
	for k in 3000:
		_tick(pace, 2400.0)
		if k % 3 != 0 or f.live_hour() < 7.0 or f.live_hour() > 17.0:
			continue
		f.live_view._process(0.1)
		for key in f.live_view._rides:
			var R: Dictionary = f.live_view._rides[key]
			if not R.has("mix") or str(R.ld.who) != QA.arg("by", "cart") or not R.has("g") or not str(key).begins_with("%d:" % tid):
				continue
			var w: Dictionary = f.live_view._now_at(R, f.live_hour())
			if w.is_empty() or not w.has("at") or w.has("seen") and not bool(w.seen):
				continue
			var at: Vector2 = w.at
			print("QA who_words: %.2f a %s with %s: %s" % [f.live_hour(), R.ld.who, str(R.mix), str(R.ld.items)])
			for c in f.live_view.carriers:
				if str(c.carrier) == str(R.ld.carrier):
					f.open_carrier(tid, str(c.carrier))
			await hand._look(at, 16.0, 40.0, -42.0)
			await hand._snap("m%d" % shot)
			shot += 1
			break
		if shot >= int(QA.arg("shots", "2")):
			break
		if shot > 0 and k % 60 != 0:
			continue
	f.close_picker()
	f.carrier_open = {}
	print("QA who_words: %d pictures of mixed loads" % shot)


func _barred(tid: int, pace: String) -> void:
	var b := Towns.book(tid)
	var W := CarryChoices.ways(f, tid)
	for g in ["fish", "lemons", "bread"]:
		for k in W.get(g, {}):
			for kind in ["porter", "mule", "cart"]:
				Choices.set_may(b, g, k, kind, -1)
	f.live_replan(tid)
	var guard := 0
	while guard < 3000 and not (f.live_hour() > 11.0 and f.live_hour() < 12.0 and guard > 200):
		guard += 1
		_tick(pace)
	Track.stop()
	var best := {}
	for w in CarryNow.waits(LiveFish.towns[tid]) if CarryNow.has_method("waits") else []:
		print("QA who_words: waits ", w)
	for sv in f.services:
		if str(sv.kind) == "store_house" and int(sv.get("town", 0)) == tid and best.is_empty():
			best = sv
	Track.toggle("fish")
	await hand._look(best.at, 110.0)
	await hand._frames(10)
	await hand._snap("w1-map")
	f._fill_service_popup(best)
	await hand._frames(6)
	print("QA who_words: card: ", _said(f.picker))
	await hand._snap("w2-card")
	f.close_picker()
	Track.stop()
	for n in f.game_ui.find_children("*", "Control", true, false):
		if str(n.name).to_lower().contains("stuck") and n.is_visible_in_tree():
			await hand._move((n as Control).get_global_rect().get_center())
			await hand._frames(40)
			break
	await hand._snap("w3-list")
	print("QA who_words: done")


func _said(n: Node) -> String:
	var out := PackedStringArray()
	for l in n.find_children("*", "Label", true, false):
		if (l as Label).is_visible_in_tree() and str(l.text).strip_edges() != "":
			out.append(str(l.text))
	return " | ".join(out)
