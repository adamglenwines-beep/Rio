extends RefCounted
## BOOK3 (29 Dec 2026): the drawings of the town's book on a saved town (--qasave=<slot>). --parts=
##   draw     the well, the whole town and a house are drawn the way the game does it (PC renderer only): in the boxes view it waits; what each picture of the game cost
##   page     the open page with its drawings: --out=<dir> pictures; --pens=<dir with carry.txt>: drawings made earlier (else only what the save has, or `draw` made)
##   print    the button for a copy to print, with the real mouse: the file, twice the same, nothing overwritten
##   keep     saving to a slot, over a slot, loading: the drawings go with the town; a missing one is only missing
##   closing  the game is closed while somebody draws: nothing hangs (put it last)

const QA := preload("res://tests/qa/qa.gd")
const Art := preload("res://scripts/book_art.gd")
const Pen := preload("res://scripts/book_pen.gd")
var m
var f
var book
var art
var hand
var out := ""
var bad := 0
var n := 0
var tid := 0


func _check(yes: bool, what: String) -> void:
	n += 1
	if not yes:
		bad += 1
		print("DRAWINGS FAILED: " + what)


func _frames(k: int) -> void:
	for i in k:
		await m.get_tree().process_frame


func run(main) -> void:
	m = main
	f = m.field
	book = f.game_ui.book
	art = book.art
	hand = m.play("play_test")
	out = QA.arg("out")
	f.set_speed("paused")
	m.sun_follows = false
	m._set_time(10.5)
	tid = int(Towns.ids()[0])
	m.get_viewport().disable_3d = true                         # (as when the old sea chart covers everything: drawings are made all the same)
	art.forget()
	var C := {}
	if QA.arg("pens") != "":
		C = str_to_var(FileAccess.get_file_as_string(QA.arg("pens") + "/carry.txt"))
	for t in TownBook.books:
		for e in TownBook.entries(t):
			var id := str(C.get("%d %d %s" % [t, e.week, e.kind], e.get("art", "")))
			if id != "" and FileAccess.file_exists(QA.arg("pens") + "/" + id + ".pen"):
				id = Art.keep(FileAccess.get_file_as_bytes(QA.arg("pens") + "/" + id + ".pen"))
			e["art"] = id
	await _frames(20)
	for p in QA.arg("parts", "draw,page,keep").split(","):
		await call("_" + p)
	print("DRAWINGS: %d checks, %d failed (%s)" % [n, bad, QA.arg("parts", "draw,page,keep")])
	m.get_tree().quit(0 if bad == 0 else 1)


func _until(done: Callable, ms := 240000) -> bool:
	var t0 := Time.get_ticks_msec()
	var k := 0
	while Time.get_ticks_msec() - t0 < ms:
		if done.call():
			return true
		await m.get_tree().process_frame
		k += 1
	print("DRAWINGS: waited %d pictures for nothing: he is at '%s', all stands %s (%d steps left, walls %s), good now %s (view %s, tool %s)" % [k, art.state, Art.all_up(f), f._steps.size(), f.terrace_view != null and f.terrace_view.busy(), Art.good_now(f), f.view, f.tool])
	return false


func _draw() -> void:
	if not Art.Eye.can():
		print("DRAWINGS: no PC renderer here: nothing is drawn")
		return
	TownBook.cfg.drawing["any_time"] = false
	TownBook.cfg.drawing["hours"] = [0, 48]
	var jobs := {"the well": {"kind": "founded", "what": "town", "at": Towns.book(tid).at}, "the whole town": {"kind": "year", "what": "", "at": null}}
	for h in f.plots.houses:
		if h.kind != "annex" and int(Play.home_town.get(f.house_id(h), -1)) == tid:
			jobs["a house"] = {"kind": "first_family", "what": "house:" + f.house_id(h), "at": h.m}
			break
	var first := true
	for k in jobs:
		var e: Dictionary = jobs[k]
		e.merge({"week": Records.today - 1, "text": k})
		(TownBook.books[tid].entries as Array).append(e)
		art.log_ = []
		art.pace = 0.0
		var eye: Transform3D = f.cam.global_transform
		if first:
			f.set_view("boxes")
			_check(await _until(func(): return art.state == "wait"), "a place is found")
			await m.get_tree().create_timer(1.6).timeout
			_check(art.state == "wait" and not e.has("art"), "in the boxes view nobody draws")
			f.set_view("houses")
			f.set_tool("select")
			first = false
		_check(await _until(func(): return e.has("art") and art.state == ""), k + ": it comes to an end")
		_check(str(e.get("art", "")) != "", "%s is drawn: %s" % [k, art.log_])
		if str(e.get("art", "")) == "":
			e["art"] = ""
			art.forget()
			continue
		_check(not Art.fetch(str(e.art)).is_empty(), ".. and lies beside the saved games")
		_check(f.cam.global_transform == eye and f.view == "houses", ".. and the player's own view is as it was")
		_check(art._vp == null and art._thread == null, ".. and nothing of it is left")
		print("DRAWINGS: %s: %s, its own part of a picture at most %.1f ms" % [k, art.log_, art.pace])
	_check(typeof(TownBook.books[tid].get("stand")) == TYPE_VECTOR3, "the place for the year's end is kept with the town")


func _shot(name: String) -> void:
	if out == "" or DisplayServer.get_name() == "headless":     # (there no picture ever comes)
		return
	await _frames(20)
	m.get_viewport().disable_3d = false
	await _frames(2)
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
	m.get_viewport().disable_3d = true


func _page() -> void:
	book.open()
	for y in TownBook.years(tid):
		book.show_year(tid, int(y))
		await _frames(4)
		var want := TownBook.entries(tid).filter(func(e): return TownBook.year_of(e) == int(y) and Art.size_of(str(e.get("art", ""))).x > 0.0).size()
		var D: Array = book._list.find_children("Drawing*", "Control", true, false)
		_check(D.size() == want, "year %d: %d drawings on the page, not %d" % [y, want, D.size()])
		_check(await _until(func(): return art.shapes.values().filter(func(s): return s != null).size() >= mini(want, 1), 20000), ".. their ink comes")
		for d in D:
			_check(d.size.y > d.size.x * 0.3 and d.size.y < d.size.x * 0.8 and d.size.x > 300.0, ".. as wide as the lines")
		await _frames(30)
		book._scroll.scroll_vertical = 0
		await _shot("page-%d" % y)
	book.close()


func _click(b: Control) -> void:
	await hand._in_click(b.get_global_rect().get_center())
	await _frames(4)


func _print() -> void:
	await _click(book.button)
	_check(book._print.visible, "the button is there")
	await _click(book._print)
	_check(book._told.visible, "it says that it is being written")
	_check(await _until(func(): return book._writer == null, 60000), "it is written")
	var at: String = book._folder
	_check(at.begins_with(ProjectSettings.globalize_path("user://books")), "it lies in the game's own folder")
	_check(at != "" and FileAccess.file_exists(at), "there it lies: " + at)
	_check(at.get_file().begins_with("The book of") and at.get_file().ends_with(".pdf"), "its name")
	await _shot("told")
	await _click(book._print)
	await _until(func(): return book._writer == null, 60000)
	_check(book._folder == at, "the very same book is not written twice")
	TownBook.entries(tid)[0].text += " Again."
	await _click(book._print)
	await _until(func(): return book._writer == null, 60000)
	_check(book._folder != at and FileAccess.file_exists(at), "another one goes beside it: " + book._folder)
	DirAccess.remove_absolute(book._folder)
	if out != "":
		DirAccess.copy_absolute(at, out + "/" + at.get_file())
	DirAccess.remove_absolute(at)
	book.close()


func _keep() -> void:
	var E := TownBook.entries(tid)
	var had := E.map(func(e): return str(e.get("art", "")))
	var a := Pen.pack({"w": 1200, "h": 800, "ends": PackedInt32Array([2]), "p": PackedVector2Array([Vector2(3, 3), Vector2(700, 500)]), "t": PackedFloat32Array([2, 2])})
	E[0]["art"] = Art.keep(a)
	var mine: String = E[0].art
	_check(SaveGame.save(f, "9"), "saved")
	_check(SaveGame.inside("9").begins_with("day %d, " % Records.today), "the menu reads what is in the slot: " + SaveGame.inside("9"))
	E[0]["art"] = ""
	_check(SaveGame.save(f, "10"), "and another slot, without it")
	var before := Time.get_unix_time_from_system() + 100.0
	Art.tidy("user://saves", before)
	_check(not Art.fetch(mine).is_empty(), "the drawing one slot speaks of stays")
	_check(SaveGame.load_into_statics("9"), "loaded")
	_check(str(TownBook.entries(tid)[0].art) == mine and not Art.fetch(mine).is_empty(), "the town has it again")
	SaveGame.load_into_statics("10")
	_check(str(TownBook.entries(tid)[0].art) == "", "the other town has not")
	SaveGame.save(f, "9")
	NewGame.forget()
	_check(TownBook.books.is_empty(), "a new game has no book, so no drawings")
	Art.tidy("user://saves", before)
	_check(Art.fetch(mine).is_empty(), "saved over: nobody speaks of it, it is gone")
	SaveGame.load_into_statics("9")
	var i := 0
	for e in TownBook.entries(tid):
		if i > 0 and i < had.size() and had[i] != "":
			_check(not Art.fetch(had[i]).is_empty(), "the others are still there")
		i += 1
	if TownBook.entries(tid).size() > 0:
		TownBook.entries(tid)[0]["art"] = "0123456789abcdef"
		book.open()
		book.show_year(tid, TownBook.year_of(TownBook.entries(tid)[0]))
		await _frames(30)
		_check(book._list.get_child_count() > 0, "a drawing that is not there does no harm")
		book.close()
	for s in ["9", "10"]:
		DirAccess.remove_absolute(SaveGame.path(s))


func _closing() -> void:
	if Art.Eye.can():
		TownBook.cfg.drawing["any_time"] = true
		(TownBook.books[tid].entries as Array).append({"kind": "year", "what": "", "at": null, "week": Records.today - 1, "text": ""})
		_check(await _until(func(): return art.state == "draw"), "somebody draws")
	book._write_book()
	print("DRAWINGS: closed at %d ms while: %s, and a copy to print is written" % [Time.get_ticks_msec(), art.state])
