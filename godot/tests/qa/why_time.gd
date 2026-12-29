extends RefCounted
## WHY2 (30 Dec 2026): what it costs to say why, in a saved town; runs on the version before it too (old against new, turns in turn). The numbers at the top (asked twice a second while one plays), the card of a house
## whose families go without most, the boxes under the numbers. Middle of many, in ms.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/why_time.gd
const QA := preload("res://tests/qa/qa.gd")


func run(m) -> void:
	var f: PlotField = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	for i in 10:
		await m.get_tree().process_frame
	var tid := Towns.active
	for i in 400:
		f._play_tick(float(Coin.cfg.rent.every_seconds) / 480.0)
	f.refresh(false)
	for i in 10:
		await m.get_tree().process_frame
	var ids := {}
	for fam in f.fams_by.get(tid, []):
		ids[str(fam.house)] = int(ids.get(str(fam.house), 0)) + (fam.needs as Dictionary).values().filter(func(n): return not bool(n.met)).size()
	var hs: Array = f.plots.houses.filter(func(h): return h.kind != "annex" and ids.has(f.house_id(h)))
	hs.sort_custom(func(a, b): return [-int(ids[f.house_id(a)]), f.house_id(a)] < [-int(ids[f.house_id(b)]), f.house_id(b)])
	var ms := {"bar": [], "tick": []}
	for i in 300:
		_time(ms.bar, func() -> void: f.bar_facts(tid))
		_time(ms.tick, func() -> void: f.game_ui.update())
	f.set_tool("select")
	for round_ in 3:
		for h in hs.slice(0, 12):
			f.close_picker()
			f.picked = h.m
			_time(ms.get_or_add("card, most missing", []), func() -> void: f._fill_picker())
		for h in hs.slice(-12):
			f.close_picker()
			f.picked = h.m
			_time(ms.get_or_add("card, nothing missing", []), func() -> void: f._fill_picker())
	f.close_picker()
	for id in ["food", "fuel", "water", "faith", "approval", "families", "stuck"]:
		for i in 12:
			_time(ms.get_or_add("box of " + id, []), func() -> void: f.game_ui.bar_lines(id))
	print("Why time: %d families, %d of them miss something; the list: %s" % [(f.fams_by.get(tid, []) as Array).size(), (f.fams_by.get(tid, []) as Array).filter(func(q): return (q.needs as Dictionary).values().any(func(n): return not bool(n.met))).size(), str(f.bar_facts(tid).stuck.map(func(s): return str(s.words)))])
	for id in ["food", "fuel", "water", "faith"]:
		print("Why time: under %s: %s" % [id, str(f.game_ui.bar_lines(id).map(func(l): return str(l.text).replace("\n", " / ")).slice(-3))])
	for k in ms:
		var a: Array = ms[k]
		a.sort()
		print("Why time: %-22s middle %.3f ms, longest %.3f (of %d)" % [k, a[a.size() / 2], a[-1], a.size()])
	m.get_tree().quit()


func _time(into: Array, what: Callable) -> void:
	var t0 := Time.get_ticks_usec()
	what.call()
	into.append((Time.get_ticks_usec() - t0) / 1000.0)
