extends SceneTree
## Tests for the camera button (PHOTO1: scripts/photo.gd): what a picture is called, how large it is, how it is written down, and its line in the town's book. Run from the repo root:
##   godot --headless --path godot -s tests/photo_test.gd
## Opening it, the light, and that everything comes back as it was: tests/qa/photo.gd plays it.

const Eye := preload("res://scripts/photo_eye.gd")

var fails := 0
var checks := 0
var dir := ""


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func eq(got, want, what: String) -> void:
	ok(got == want, "%s: \"%s\" and not \"%s\"" % [what, str(got).left(300), str(want).left(300)])


func _init() -> void:
	Photo.ready()
	TownBook.ready()
	Towns.ready()
	dir = ProjectSettings.globalize_path("user://photo_test_%d" % Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(dir)
	Towns.books = {}
	Towns.books[0] = Towns._blank(0)
	Towns.books[0].name = "Càla: del/Ceppo"
	Towns.books[0].at = Vector2(10, 10)
	names()
	sizes()
	written()
	book()
	words()
	print("Photo: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


## Every picture has a name of its own that Windows can write, and none is written over.
func names() -> void:
	var a := Photo.next_name(0, 1, dir)
	ok(a.is_valid_filename(), "a name a file may have: " + a)
	ok(a.ends_with(" - 001") and "year 1 spring" in a, "town, year, season, number: " + a)
	FileAccess.open("%s/%s.jpg" % [dir, a], FileAccess.WRITE).store_string("mine")
	var b := Photo.next_name(0, 1, dir)
	ok(b.ends_with(" - 002"), "the next one: " + b)
	var out := [null, false]
	Eye._work(Image.create_empty(8, 8, false, Image.FORMAT_RGB8), 0.9, "%s/%s.jpg" % [dir, a], out)
	eq(out[1], false, "a picture that is there is never written over")
	eq(FileAccess.get_file_as_string("%s/%s.jpg" % [dir, a]), "mine", ".. it is as it was")
	ok(Photo.next_name(7, 1, dir).begins_with("Borgo - "), "no town at all")
	eq(Photo.town_near(Vector2(500, 500)), 0, "the nearest town")


func sizes() -> void:
	eq(Photo.size_for(Vector2(1920, 1080)), Vector2i(3840, 2160), "a usual screen")
	for w in [Vector2(1600, 900), Vector2(2560, 1080), Vector2(1280, 1024), Vector2(1900, 987)]:
		var s := Photo.size_for(w)
		ok(s.y % 2 == 0 and absf(float(s.x) / s.y - w.x / w.y) < 0.02, "the window's shape: %s for %s" % [s, w])


func written() -> void:
	var to := dir + "/new/one.jpg"
	var out := [null, false]
	Eye._work(Image.create_empty(64, 32, false, Image.FORMAT_RGBA8), 0.95, to, out)
	eq(out[1], true, "it is saved, its folder made")
	ok(not FileAccess.file_exists(to + ".part"), "no half file stays")
	var back := Image.new()
	eq(back.load(to), OK, "it can be read")
	eq(back.get_size(), Vector2i(64, 32), "its size")


## A picture in the town's book: a line of its week, no news, no line's room, not in the printed copy, and it stays with the saved game.
func book() -> void:
	TownBook.reset()
	eq(Photo.to_book(0, 3, "photo 0a1b2c3d", Vector2(1, 2)), false, "a town whose book has not begun")
	eq(TownBook.books, {}, ".. and none is begun by it")
	TownBook.books[0] = TownBook._blank()
	eq(Photo.to_book(0, 3, "", Vector2.ZERO), false, "no picture, no line")
	eq(Photo.to_book(0, 3, "photo 0a1b2c3d", Vector2(1, 2)), true, "it is put there")
	eq(TownBook.fresh(0), false, "he put it there himself: no news")
	eq(TownBook.years(0), [1], "in the first year")
	var B: Dictionary = TownBook.books[0]
	var L := TownBook._write(B, 3, range(9).map(func(i): return TownBook._n("quiet", {"season": "spring"})), {})
	ok(TownBook.fresh(0), "a line of the town is news")
	var n: int = (B.entries as Array).filter(func(e): return not e.has("photo")).size()
	TownBook.reset()
	TownBook.books[0] = TownBook._blank()
	TownBook._write(TownBook.books[0], 3, range(9).map(func(i): return TownBook._n("quiet", {"season": "spring"})), {})
	eq(n, TownBook.entries(0).size(), "as many lines find room in its week as without it (%d)" % L.size())
	Photo.to_book(0, 3, "photo 0a1b2c3d", Vector2(1, 2))
	var P := TownBookView.to_print(0)
	ok(not P.years[0].entries.any(func(e): return str(e.text) == str(Photo.W().line)), "not in the copy to print")
	var text := var_to_str(TownBook.to_save())
	TownBook.from_save(str_to_var(text), [0])
	eq(str(TownBook.entries(0)[-1].get("photo", "")), "photo 0a1b2c3d", "with the saved game, there and back")
	eq(preload("res://scripts/book_art.gd").shows(TownBook.entries(0)[-1]), "", "nobody draws it in ink as well")
	var v := VBoxContainer.new()
	Photo.on_page(v, TownBook.entries(0)[-1])
	eq(v.get_child_count(), 0, "its file is lost: the line stands alone")
	Photo.on_page(v, {"photo": "../../secret"})
	eq(v.get_child_count(), 0, "no name leads out of the folder")
	v.free()


func words() -> void:
	for k in Photo.W():
		var t := str(Photo.W()[k])
		ok(t != "" and not "—" in t and not "–" in t, "words: " + k)
	ok(not str(Photo.cfg.key) in [str(JSON.parse_string(FileAccess.get_file_as_string("res://data/light.json")).key), str(JSON.parse_string(FileAccess.get_file_as_string("res://data/fault_report.json")).key)], "a key of its own")
