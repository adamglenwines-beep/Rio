extends RefCounted
## 29 Dec 2026: the game is closed, or another town opened, while other processors are still at work for it. v1.552 then never ended when it was closed.
## Run by tools/run/quit_check.sh, which looks from outside how long the program still lives after "Quit early: closing".
##   --way=cross: the window's cross; new: Menu, New game, then the cross; load: a saved game is opened, then the cross; found: a second town is founded, then the cross;
##         save: saved beside the game as at the end of a day, and the cross in the same picture
##   --at=0.5: so many seconds after the town has opened; --at=hills / squares: just when the hills for the Cart road tool, or their squares, are being worked out (also: depth, piazzas, pictures); --at=line: while more than one stands in line for it
const QA := preload("res://tests/qa/qa.gd")
const SLOT := "quittest"
static var again := 0                     # when the saved game was asked for (msec)
var m
var f


func _frames(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame


## What other processors have been given and have not finished.
func _at_work() -> String:
	var out := []
	for e in [["hills", CartRoads._jobs], ["squares", CartShade._jobs]]:
		var n: int = (e[1] as Dictionary).values().filter(func(j) -> bool: return not WorkerThreadPool.is_task_completed(j.id)).size()
		if n > 0:
			out.append("%s %d" % [e[0], n])
	var more := [["piazzas", load("res://scripts/piazza_shape.gd").get("_job")], ["depth", f._shade.get("_job") if f.get("_shade") != null else null]]
	for e in more:                                             # (tool stops, part two)
		if e[1] is Dictionary and not e[1].is_empty() and not WorkerThreadPool.is_task_completed(e[1].id):
			out.append(e[0])
	if str(load("res://scripts/pictures_ahead.gd").get("_now")) != "":
		out.append("pictures")
	return ", ".join(out) if not out.is_empty() else "nothing"


func _until(at: String) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000:
		if at.is_valid_float():
			if Time.get_ticks_msec() - t0 >= at.to_float() * 1000.0:
				return
		elif at == "line":
			if _at_work().get_slice("hills ", 1).to_int() > 2:
				return
		elif _at_work().contains(at):
			return
		await _frames(1)
	print("Quit early: FAIL: never saw this at work: ", at)


func _close() -> void:
	print("Quit early: at work when it closes: %s" % _at_work())
	print("Quit early: closing %d" % int(Time.get_unix_time_from_system() * 1000.0))
	(Engine.get_main_loop() as SceneTree).root.close_requested.emit()          # (what the window's cross does)


func run(main) -> void:
	m = main
	f = m.field
	m.get_viewport().disable_3d = true
	Play.cfg["autosave"] = false
	PlotField.spread = true
	var way: String = QA.arg("way", "cross")
	var at: String = QA.arg("at", "hills")
	if again > 0:
		print("Quit early: the saved game stands after %d ms: %d houses" % [Time.get_ticks_msec() - again, f.plots.houses.size()])
		await _until(at)
		_close()
		return
	if way == "load":
		SaveGame.save(f, SLOT)
	await _until(at)
	print("Quit early: at work at %s: %s" % [at, _at_work()])
	var t0 := Time.get_ticks_msec()
	match way:
		"new":
			f.new_game()
			await _frames(3)
			print("Quit early: a new game after %d ms: %d houses, %d services" % [Time.get_ticks_msec() - t0, f.plots.houses.size(), f.services.size()])
		"load":
			again = t0
			f.load_game(SLOT)
			return
		"found":
			_found()
			await _frames(3)
			print("Quit early: a town founded after %d ms: %d towns" % [Time.get_ticks_msec() - t0, Towns.ids().size()])
		"save":
			SaveGame.save_aside(f, SLOT)
	_close()


func _found() -> void:
	f.sea_from = Towns.ids()[0]
	for q in f.springs():
		var n: int = f.services.size()
		f.place_service("fountain", q)
		if f.services.size() > n and f.services[-1].has("site"):
			break
	f.sea_from = -1
	var site: Dictionary = f.services[-1]
	if not site.has("site"):
		print("Quit early: FAIL: no site for a second town")
		return
	for i in 40:
		if not Founding.done(site.site):
			Founding.deliver(site.site, 999, 999, 9999, true)
	f._town_founded(site, Towns.ids()[0])
