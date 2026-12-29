extends RefCounted
## BOOK1 (29 Dec 2026): the town's book on a saved town (--qasave=<slot>). --parts=
##   open     the page without a mouse (works headless): it opens at the newest year, leafs, shuts; prints the book of every town
##   clicks   the button, leafing, an entry that moves the camera, the wheel over the page, Esc and the button again, with the real mouse and keys
##   pics     pictures: the button (quiet and with its ribbon), the page full, a page with two entries, a second town's book. --out=<dir>
##   thread   BOOK2: the first family in the real game: the town is planned again (still them), then families leave until it is their turn (changes the game: put it last)
##   cost     how long the week's look takes, and the page

const QA := preload("res://tests/qa/qa.gd")
var m
var f
var ui
var book
var hand
var out := ""
var bad := 0
var n := 0


func _check(yes: bool, what: String) -> void:
	n += 1
	if not yes:
		bad += 1
		print("BOOK FAILED: " + what)


func _frames(k: int) -> void:
	for i in k:
		await m.get_tree().process_frame


func run(main) -> void:
	m = main
	f = m.field
	ui = f.game_ui
	book = ui.book
	hand = m.play("play_test")
	out = QA.arg("out")
	m.sun_follows = false
	m._set_time(10.5)
	f.set_speed("paused")
	var t0: Vector2 = Towns.book(int(Towns.ids()[0])).at
	QA.look(m, Vector3(t0.x, f.height(t0.x, t0.y), t0.y), 80.0, -38.0, 120.0)
	m.get_viewport().disable_3d = true                         # (whole pictures only where one is taken)
	await _frames(20)
	for p in QA.arg("parts", "open").split(","):
		await call("_" + p)
	print("BOOK: %d checks, %d failed (%s)" % [n, bad, QA.arg("parts", "open")])
	m.get_tree().quit(0 if bad == 0 else 1)


func _lines() -> Array:
	return book._list.get_children().filter(func(c): return c.has_meta(&"entry"))


func _open() -> void:
	for t in TownBook.books:
		print("THE BOOK OF %s\n%s\n" % [str(Towns.book(t).name), TownBook.text(t)])
	var tid: int = Towns.active
	book.open()
	await _frames(4)
	var Y := TownBook.years(tid)
	_check(book.visible and book.town == tid and book.year == int(Y[-1]), "it opens at the newest year of the town in the top bar")
	_check(_lines().size() == TownBook.entries(tid).filter(func(e): return TownBook.year_of(e) == book.year).size(), "all lines of the year are there")
	_check(not TownBook.fresh(tid), "and count as read")
	if Y.size() > 1:
		book._leaf(-1)
		_check(book.year == int(Y[-2]), "a year back")
		book._leaf(1)
		_check(book.year == int(Y[-1]), "and forward")
		book._leaf(1)
		_check(book.year == int(Y[-1]), "and no further")
	var pins := 0
	for e in TownBook.entries(tid):
		pins += 1 if TownBookFacts.still(f, e) else 0
	print("BOOK: %d lines, %d of them about a place that stands" % [TownBook.entries(tid).size(), pins])
	book.close()


func _click(b: Control) -> void:
	await hand._in_click(b.get_global_rect().get_center())
	await _frames(4)


func _clicks() -> void:
	await _click(book.button)
	_check(book.visible, "a click on the button opens it")
	await _frames(6)
	var tid: int = book.town
	var Y := TownBook.years(tid)
	var d0: float = m.cam.dist
	var at: Vector2 = book._scroll.get_global_rect().get_center()
	for b in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_DOWN]:
		await hand._in_click(at, b)
	_check(is_equal_approx(m.cam.dist, d0), "the wheel over the page does not move the camera")
	if Y.size() > 1:
		await _click(book._older)
		_check(book.year == int(Y[-2]), "a click leafs back")
		await _click(book._newer)
		_check(book.year == int(Y[-1]), "and forward")
	var done := false
	for y in Y:
		book.show_year(tid, int(y))
		await _frames(4)
		for l in _lines():
			var e: Dictionary = l.get_meta(&"entry")
			if not done and TownBookFacts.still(f, e) and book._scroll.get_global_rect().encloses(l.get_global_rect()):
				m.cam.target += Vector3(60, 0, 40)
				await _click(l)
				_check(Vector2(m.cam.target.x, m.cam.target.z).distance_to(e.at) < 1.0, "a click on a line goes to its place: %s" % e.text)
				_check(book.visible, "and the page stays")
				done = true
	_check(done, "there was a line to click on")
	await hand._in_key(KEY_ESCAPE)
	await _frames(3)
	_check(not book.visible, "Esc shuts it")
	await _click(book.button)
	await _click(book.button)
	_check(not book.visible, "and so does its button")
	await _click(book.button)
	await _click(book._page.get_node("CloseBook"))
	_check(not book.visible, "and its cross")
	await _click(book.button)
	ui.production.open()
	await _frames(4)
	await m.get_tree().create_timer(0.7).timeout
	_check(not book.visible, "a big screen puts it away")
	ui.production.close()


func _shot(name: String) -> void:
	await _frames(12)
	m.get_viewport().disable_3d = false
	await _frames(2)
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
	m.get_viewport().disable_3d = true


func _pics() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var tid: int = Towns.active
	var B: Dictionary = TownBook.books[tid]
	B.read = 0
	TownBook.version += 1
	await m.get_tree().create_timer(0.8).timeout
	await _shot("button_new")
	book.open()
	await _shot("page_newest")
	var best := 0
	var most := 0
	for y in TownBook.years(tid):
		var k := TownBook.entries(tid).filter(func(e): return TownBook.year_of(e) == y).size()
		if k > most:
			most = k
			best = int(y)
	book.show_year(tid, best)
	await _shot("page_full")
	book.show_year(tid, int(TownBook.years(tid)[0]))
	await _frames(6)
	var pin = _lines().filter(func(l): return TownBookFacts.still(f, l.get_meta(&"entry")))
	if not pin.is_empty():
		pin[0].add_theme_stylebox_override("panel", book._wash(float(TownBookView.P().wash)))
		m.field.jump_to.call(pin[0].get_meta(&"entry").at)
	await _shot("page_first")
	for t in Towns.ids():
		if t != tid and TownBook.books.has(t):
			book.show_year(t, 0)
			await _shot("page_other")
	for y in TownBook.years(tid).slice(1):                       # BOOK2: every later year of the first town
		book.show_year(tid, int(y))
		await _shot("page_year%d" % int(y))
	var all: Array = B.entries                                 # (as it was when its second line was written)
	B.entries = all.slice(0, 2)
	book.show_year(tid, 0)
	await _shot("page_two")
	B.entries = all
	book.close()
	await m.get_tree().create_timer(0.8).timeout
	await _shot("button")


func _cost() -> void:
	var kept := var_to_str(TownBook.to_save())
	var sum := 0.0
	var worst := 0.0
	for i in 20:
		TownBookFacts.day(f)
		sum += TownBookFacts.ms
		worst = maxf(worst, TownBookFacts.ms)
	for w in ["_all", "of", "look"]:                            # and what of it takes the time
		var t1 := Time.get_ticks_usec()
		var A := TownBookFacts._all(f)
		var F := {}
		if w != "_all":
			t1 = Time.get_ticks_usec()
			F = TownBookFacts.of(f, Towns.active, A, {})
		if w == "look":
			t1 = Time.get_ticks_usec()
			TownBook.look(Towns.active, F)
		print("BOOK cost: %s %.2f ms" % [w, (Time.get_ticks_usec() - t1) / 1000.0])
	TownBook.from_save(str_to_var(kept), Towns.ids())
	TownBook.late = {}
	print("BOOK cost: the week's look of %d families: %.2f ms (worst %.2f)" % [Play.families(), sum / 20.0, worst])
	var t0 := Time.get_ticks_usec()
	book.open()
	print("BOOK cost: opening the page %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	t0 = Time.get_ticks_usec()
	for i in 1000:
		book._look()
	print("BOOK cost: the look twice a second %.4f ms" % ((Time.get_ticks_usec() - t0) / 1e6))
	book.close()


func _thread() -> void:
	var tid := 0
	var B: Dictionary = TownBook.books[tid]
	var name := str(B.first_name)
	var id := str(B.first)
	_check(id != "" and int(Play.homes.get(id, 0)) > 0 and HomeFacts.surname(id, 0) == name, "the first family is known after the load: %s" % name)
	f.refresh(true)
	await _frames(30)
	TownBookFacts.day(f)
	_check(str(B.first) == id and str(B.out) == "", "planned and settled again: still them")
	var n0 := Play.families(tid)
	while str(B.out) == "" and f.family_leaves(tid):
		pass
	_check(str(B.out) == "left" and not Play.homes.has(id), "it was their turn after %d families" % (n0 - Play.families(tid)))
	Records.today += 1
	var had: int = B.entries.size()
	TownBookFacts.day(f)
	var new: Array = (B.entries as Array).slice(had)
	print("BOOK thread: %s" % str(new.map(func(e): return e.text)))
	_check(new.size() == 1 and str(new[0].text).begins_with("The %s family, who came first, left. " % name), "their line, alone")
	Records.today += 1
	had = B.entries.size()
	TownBookFacts.day(f)
	_check(not (B.entries as Array).slice(had).any(func(e): return str(e.text).contains(name)), "and no more of them")
