extends SceneTree
## Tests for the town's window (WINDOW1: scripts/town_window.gd, what is known and when a picture is due; how the pictures are kept). Run from the repo root:
##   godot --headless --path godot -s tests/town_window_test.gd
## Taking a picture needs the PC's own renderer: tests/qa/town_window.gd.

const Art := preload("res://scripts/book_art.gd")
const Eye := preload("res://scripts/window_eye.gd")

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func eq(got, want, what: String) -> void:
	ok(got == want, "%s: \"%s\" and not \"%s\"" % [what, str(got).left(300), str(want).left(300)])


func _init() -> void:
	TownWindow.ready()
	TownBook.ready()
	when()
	moved()
	fast()
	kept()
	swept()
	banded()
	words()
	print("Town window: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


const V := {"eye": Vector3(1, 2, 3), "yaw": 0.5, "pitch": -0.2, "lens": 34.0, "dist": 100.0, "ground": 2.0, "aim": Vector3(9, 2, 9)}


## At once when it is chosen; then once a season, at the same hour, on the first day of it on which that comes about.
func when() -> void:
	TownWindow.reset()
	eq(TownWindow.due([0], 1, 9.5), -1, "a town without a window")
	TownWindow.choose(0, V, 9.5, 6)
	eq(TownWindow.due([0], 6, 9.5), 0, "chosen just now")
	var r := TownWindow.now(0)
	TownWindow.add(r, 6, "a")
	for d in [6, 7, 8]:
		eq(TownWindow.due([0], d, 9.5), -1, "day %d is still the same season" % d)
	eq(TownWindow.due([0], 9, 9.4), -1, "the next season, but not yet the hour")
	eq(TownWindow.due([0], 9, 9.4, 1.2), 0, ".. soon it is (the grass)")
	eq(TownWindow.due([0], 9, 7.0, 1.2), -1, ".. not that soon")
	eq(TownWindow.due([0], 9, 9.5), 0, "the hour")
	eq(TownWindow.due([0], 9, 9.6), 0, "a moment later will do")
	eq(TownWindow.due([0], 9, 9.8), -1, "too late today")
	eq(TownWindow.due([0], 10, 9.52), 0, "but tomorrow")
	eq(TownWindow.due([1], 9, 9.5), -1, "a town that is no more")
	TownWindow.add(r, 12, "b")
	eq(TownWindow.due([0], 13, 9.5), 0, "late in a season, and then early in the next")
	TownWindow.choose(1, V, 20.0, 13)
	TownWindow.add(TownWindow.now(1), 13, "c")
	eq(TownWindow.due([0, 1], 17, 9.5), 0, "each town its own hour")
	eq(TownWindow.due([0, 1], 17, TownWindow.hour_on(TownWindow.now(1), 17) + 0.05), 1, ".. also in the evening (in the light it was chosen in: WINTER1)")


## A game at ten times the speed, for ten years: a picture in every season, and all at the same hour.
func fast() -> void:
	TownWindow.reset()
	TownWindow.choose(0, V, 11.3, 2)
	var day_s := 72.0                                          # (a day at 10x)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var t := 0.0
	while t < 160.0 * day_s:
		t += rng.randf_range(0.02, 0.09)
		var d := 1 + int(t / day_s)
		var h := 7.0 + 24.0 * fposmod(t / day_s, 1.0)
		if TownWindow.due([0], d, h) == 0:
			TownWindow.add(TownWindow.now(0), d, "x")
			ok(absf(h - 11.3) <= 0.151, "at its hour: %.2f" % h)
	var S: Array = TownWindow.now(0).pics.map(func(p): return TownWindow.season_no(int(p.d)))
	eq(S, range(40), "one for each of forty seasons")


## It may be moved: a new row begins, the old one is kept; one from which nothing was ever taken is not.
func moved() -> void:
	TownWindow.reset()
	TownWindow.choose(0, V, 9.0, 1)
	TownWindow.add(TownWindow.now(0), 1, "a")
	TownWindow.choose(0, V, 12.0, 2)
	eq(TownWindow.rows(0).size(), 2, "two rows")
	eq(TownWindow.due([0], 2, 12.0), 0, "the new one begins at once, in the same season")
	eq(TownWindow.due([0], 5, 9.0), -1, "from the old one nothing more is taken")
	TownWindow.choose(0, V, 13.0, 2)
	eq(TownWindow.rows(0).size(), 2, "chosen again before a picture was taken: no empty row stays")
	eq(TownWindow.names(), ["a"], "the old pictures are kept")


## With the saved game, there and back; one from before has none; a new game has none; a town that is gone takes its window along.
func kept() -> void:
	TownWindow.reset()
	TownWindow.choose(0, V, 9.25, 3)
	TownWindow.add(TownWindow.now(0), 3, "Càla year 01 1 spring 0a1b2c3d")
	TownWindow.choose(2, V, 10.0, 3)
	var text := var_to_str({"town_window": TownWindow.to_save([0, 2])})
	TownWindow.reset()
	eq(TownWindow.of, {}, "a new game has no window")
	TownWindow.from_save(str_to_var(text).town_window)
	eq(TownWindow.now(0).view, V, "the view, to the last figure")
	eq(TownWindow.now(0).hour, 9.25, "the hour")
	eq(TownWindow.names(), ["Càla year 01 1 spring 0a1b2c3d"], "the pictures")
	var e := TownWindow.epoch
	TownWindow.from_save(null)
	eq(TownWindow.of, {}, "a saved game from before")
	ok(TownWindow.epoch > e, "whoever is taking a picture hears that the game is another")
	TownWindow.from_save(str_to_var(text).town_window)
	eq(TownWindow.to_save([2]).keys(), [2], "a town that is gone")
	NewGame.forget()
	eq(TownWindow.of, {}, "New game")


## The files: named so that they lie in order, never half written, and swept away when no saved game speaks of them.
func swept() -> void:
	var dir := "user://test_window"
	DirAccess.make_dir_recursive_absolute(dir)
	var im := Image.create_empty(30, 20, false, Image.FORMAT_RGB8)
	im.fill(Color(0.4, 0.6, 0.8))
	var a := Art.keep(im.save_jpg_to_buffer(0.9), dir + "/windows", ".jpg", "Càla year 01 1 spring ")
	ok(a.begins_with("Càla year 01 1 spring ") and a.length() == 30, "its name: " + a)
	im.fill(Color(0.1, 0.6, 0.8))
	var b := Art.keep(im.save_jpg_to_buffer(0.9), dir + "/windows", ".jpg", "Càla year 01 2 summer ")
	var w := FileAccess.open(dir + "/7.save", FileAccess.WRITE)
	w.store_string(var_to_str({"_head": {"day": 3}, "_panes": [a], "_pens": ["ab"], "zz": 1}))
	w.close()
	eq(Art.tidy(dir, Time.get_unix_time_from_system() - 100.0, "windows", "_panes"), 0, "a new one stays, saved or not")
	eq(Art.tidy(dir, Time.get_unix_time_from_system() + 100.0, "windows", "_panes"), 1, "one nobody speaks of goes")
	ok(FileAccess.file_exists("%s/windows/%s.jpg" % [dir, a]) and not FileAccess.file_exists("%s/windows/%s.jpg" % [dir, b]), ".. and only that one")
	for q in ["windows/" + a + ".jpg", "7.save", "windows", ""]:
		DirAccess.remove_absolute(dir + "/" + q)


## The bands lie on each other as they were seen, without what each saw too much; anything missing: no picture, never half a one.
func banded() -> void:
	var B := []
	for i in 4:
		var im := Image.create_empty(64, 16 + 6, false, Image.FORMAT_RGBA8)
		im.fill(Color.RED)
		im.fill_rect(Rect2i(0, 3, 64, 16), Color(0.0, i / 3.0, 0.0))
		B.append(im.get_data())
	var dir := ProjectSettings.globalize_path("user://test_window2")
	var out := [null]
	Eye._work(B, Vector2i(64, 64), 3, 1.0, "x ", dir, [false], out)
	var im2 := Image.load_from_file("%s/%s.jpg" % [dir, out[0]])
	ok(im2 != null and im2.get_size() == Vector2i(64, 64), "a whole picture")
	for i in 4:
		var c := im2.get_pixel(30, i * 16 + 8)
		ok(absf(c.g - i / 3.0) < 0.05 and c.r < 0.05, "band %d in its place: %s" % [i, c])
	DirAccess.remove_absolute("%s/%s.jpg" % [dir, out[0]])
	# taken wider than the picture (for the shadows at the corners): the middle is kept
	ok(Eye._wide([1200, 800]) >= 1443 and Eye._wide([1200, 800]) % 2 == 0, "as wide as from corner to corner")
	Eye._work(B, Vector2i(40, 64), 3, 1.0, "x ", dir, [false], out)
	im2 = Image.load_from_file("%s/%s.jpg" % [dir, out[0]])
	ok(im2 != null and im2.get_size() == Vector2i(40, 64) and absf(im2.get_pixel(20, 56).g - 1.0) < 0.05, "too much at the sides is cut away")
	DirAccess.remove_absolute("%s/%s.jpg" % [dir, out[0]])
	Eye._work(B, Vector2i(64, 64), 3, 1.0, "x ", dir, [true], out)
	eq(out[0], "", "the game is closed meanwhile")
	B[2] = B[2].slice(0, 100)
	Eye._work(B, Vector2i(64, 64), 3, 1.0, "x ", dir, [false], out)
	eq(out[0], "", "half a band")
	eq(DirAccess.get_files_at(dir).size(), 0, "nothing is left lying")
	DirAccess.remove_absolute(dir)


func words() -> void:
	eq(TownWindow.date(1), "Spring, first year", "the first week")
	eq(TownWindow.date(37), "Summer, third year", "later")
	eq(TownWindow.date(16 * 20 + 1), "Spring, 21st year", "much later")
	Towns.reset_books()
	Towns.book(0).name = "Porto, [Bello]/"
	eq(TownWindow.file_words(0, 21), "Porto Bello- year 02 2 summer", "the name of a file")
	TownWindow.reset()
	TownWindow.choose(0, V, 9.0, 1)
	for d in [1, 5, 20]:
		TownWindow.add(TownWindow.now(0), d, "a")
	eq(TownWindow.row_words(TownWindow.now(0)), "first to second year", "the years of a row")
