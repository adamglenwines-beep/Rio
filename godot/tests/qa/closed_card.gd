extends "res://tests/qa/stops.gd"
## Tool stops (29 Dec 2026): a card is closed, or another one is opened, while it still waits for ways that nobody has found yet, and in the same picture the search goes on and ends (a click comes before the scripts of a picture;
## the closed card is only gone at the end of it). Nothing may be written into the closed card, and nothing may go wrong. Every house's card with each of its side boxes, every store house's card with its own.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/closed_card.gd
## Ends "Closed cards: PASS" or "FAIL". (--prove: the same with a card that was not closed: they must be filled then, or this test shows nothing.)


class Ears extends Logger:
	var heard := []
	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _notify: bool, _type: int, _traces: Array[ScriptBacktrace]) -> void:
		heard.append("%s:%d %s: %s %s" % [file, line, function, code, rationale])


var ears := Ears.new()
var n := {"closed": 0, "waited": 0, "filled": 0}


func _forget() -> void:
	f._land_ways = {}; f._cart_ways = {}; f._led_near = {}; f._way_cache = {}; f._way_ends = {}; f._way_unsure = {}; f._efforts = {}
	f.feet()._done = [{}, {}]
	f.feet()._led = {}


func _here(node: Node) -> int:
	return node.find_children("*", "", true, false).reduce(func(a, q): return a ^ q.get_instance_id(), 0) if node != null else 0


## All ways that are asked for, to the end, in this very picture.
func _to_the_end() -> void:
	for i in 4000:
		if f._asked.is_empty(): return
		f.click_ways()


func _one(open: Callable, side: Callable, after: Callable, who: String) -> void:
	_forget()
	open.call()
	var c: Node = f.picker_box.get_node_or_null(who)
	if c == null: return
	if side.is_valid():
		while not f._asked.is_empty(): await m.get_tree().process_frame
		_forget()
		if not is_instance_valid(c): return
		side.call(c)
	n.closed += 1
	var waits: bool = not f._asked.is_empty()
	n.waited += int(waits)
	after.call()
	var was := _here(c)
	_to_the_end()
	if waits and _here(c) != was: n.filled += 1
	await m.get_tree().process_frame
	f.close_picker()
	await m.get_tree().process_frame


func run(main) -> void:
	m = main; f = m.field
	m.get_viewport().disable_3d = true
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	PlotField.spread = true
	for i in 250: await m.get_tree().process_frame
	OS.add_logger(ears)
	var cards := []                                        # [open, name of the card]
	for h in f.plots.houses:
		if str(h.get("kind", "")) != "annex":
			cards.append([func() -> void:
				f.picked = h.m
				f._fill_picker(), "HomeCard"])
	for s in f.services:
		if str(s.kind) == "store_house" and not s.has("site"):
			cards.append([f._fill_service_popup.bind(s), "StoreCard"])
		if str(s.kind) == "trade_post" and not s.has("site"):
			cards.append([f._fill_service_popup.bind(s), "TradeCard"])
	for i in cards.size():
		var next: Callable = cards[(i + 1) % cards.size()][0]
		var stay := func() -> void: pass
		for after: Callable in ([stay] if QA.has("prove") else [f.close_picker, next]):
			await _one(cards[i][0], Callable(), after, cards[i][1])
			cards[i][0].call()
			var c = f.picker_box.get_node_or_null(cards[i][1])
			var sides: Array = c._points.keys() if c != null and c.get("_points") is Dictionary else []
			f.close_picker()
			await m.get_tree().process_frame
			for id in sides:
				await _one(cards[i][0], func(card) -> void:
					if card._points.has(id): card.open_side(id, true), after, cards[i][1])
	print("Closed cards: %d closed, %d of them while they waited for a way, %d filled after that, %d errors %s" % [n.closed, n.waited, n.filled, ears.heard.size(), str(ears.heard.slice(0, 5))])
	print("Closed cards: ", "PASS" if n.waited > 0 and ears.heard.is_empty() and (n.filled > 0) == QA.has("prove") else "FAIL")
	OS.remove_logger(ears)
	m.get_tree().quit()
