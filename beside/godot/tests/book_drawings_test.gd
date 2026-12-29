extends SceneTree
## Tests for the drawings of the town's book and for its copy to print (BOOK3: scripts/book_art.gd, book_pen.gd, book_spot.gd, book_pdf.gd). Run from the repo root:
##   godot --headless --path godot -s tests/book_drawings_test.gd
## The drawing itself needs the PC's picture: tests/qa/book_drawings.gd.

const Art := preload("res://scripts/book_art.gd")
const Pen := preload("res://scripts/book_pen.gd")
const Pdf := preload("res://scripts/book_pdf.gd")

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func eq(got, want, what: String) -> void:
	ok(got == want, "%s: \"%s\" and not \"%s\"" % [what, str(got).left(300), str(want).left(300)])


func line(week: int, kind: String, text := "x", more := {}) -> Dictionary:
	var e := {"week": week, "kind": kind, "text": text, "at": Vector2(3, 4), "what": "thing:pier"}
	e.merge(more)
	return e


func book(entries: Array) -> void:
	TownBook.reset()
	TownBook.books[0] = TownBook._blank()
	TownBook.books[0].entries = entries


func _init() -> void:
	TownBook.ready()
	which()
	how_many()
	kept()
	swept()
	drawn()
	looked_at()
	printed()
	print("Book drawings: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


## Which lines get a drawing: the good and rare ones; never hunger, a family that left, a house taken down, a quiet season.
func which() -> void:
	for k in ["family_left", "first_left", "first_down", "house_down", "taken_down", "short", "short_over", "short_third", "coin", "coin_over", "quiet", "house_again", "good", "begun"]:
		ok(TownBook.cfg.order.has(k), "the book knows " + k)
		book([line(10, k)])
		eq(Art.next_one(11), {}, "no drawing of " + k)
	for k in Art.C().kinds:
		ok(TownBook.cfg.order.has(k), "the book knows " + str(k))
	book([line(10, "pier")])
	ok(is_same(Art.next_one(11).e, TownBook.books[0].entries[0]), "a pier is drawn")
	eq(Art.next_one(13), {}, "but not when its week is long over")
	for n in {"10": false, "25": true, "50": true, "100": true, "150": true, "500": true}:
		var e := line(10, "number", str(TownBook.cfg.numbers[n]) + " families.")
		eq(Art.shows(e) == "town", {"10": false}.get(n, true), "%s families" % n)
	eq(Art.shows(line(10, "number", str(TownBook.cfg.one_line).format({"Number": "Fifty"}))), "town", "fifty, where there had been one")
	book([line(10, "pier"), line(10, "church"), line(11, "stairs")])
	eq(Art.next_one(12).e.kind, "church", "the rarer thing first")
	TownBook.books[0].entries[1].art = ""
	eq(Art.next_one(12).e.kind, "pier", "tried and nothing seen: not again")
	eq(Art.next_one(12, TownBook.books[0].entries[0]).e.kind, "stairs", "one that waits lets others go first")


## Not more than four a year and the year's end; the last place is for something rare.
func how_many() -> void:
	var many := []
	for i in 3:
		many.append(line(2 + i, "pier", "x", {"art": "a%d" % i}))
	book(many + [line(6, "stairs")])
	eq(Art.next_one(7), {}, "three are drawn: the fourth place is kept")
	book(many + [line(6, "church")])
	eq(Art.next_one(7).e.kind, "church", ".. for a church")
	book(many + [line(5, "church", "x", {"art": "b"}), line(6, "first_boat")])
	eq(Art.next_one(7), {}, "never a fifth")
	book(many + [line(5, "church", "x", {"art": "b"}), line(16, "year")])
	eq(Art.next_one(17).e.kind, "year", "but the year's end")
	book(many + [line(5, "church", "x", {"art": "b"}), line(17, "stairs")])
	eq(Art.next_one(18).e.kind, "stairs", "a new year begins from none")
	book([line(2, "pier", "x", {"art": ""}), line(3, "pier", "x", {"art": ""}), line(4, "pier", "x", {"art": ""}), line(5, "stairs")])
	eq(Art.next_one(6).e.kind, "stairs", "what could not be drawn took no place")


func a_drawing(n := 40) -> Dictionary:
	var E := PackedInt32Array()
	var P := PackedVector2Array()
	var T := PackedFloat32Array()
	for i in n:
		for k in 5:
			P.append(Vector2(100 + k * 40 + i * 3, 50.5 + i * 15))
			T.append(1.5 + k * 0.25)
		E.append(P.size())
	return {"w": 1200, "h": 800, "ends": E, "p": P, "t": T}


## A file of its own; not whole or not there = there is none.
func kept() -> void:
	var dir := "user://test_drawings"
	var a := a_drawing()
	var d := Pen.pack(a)
	var id := Art.keep(d, dir)
	ok(id != "" and Art.keep(d, dir) == id, "the same drawing, the same name")
	var b := Art.fetch(id, dir)
	eq(b.get("ends"), a.ends, "read back: strokes")
	ok(b.p.size() == a.p.size() and b.p[7].distance_to(a.p[7]) < 0.05 and absf(b.t[7] - a.t[7]) < 0.04, "read back: points and thickness")
	eq(Art.fetch("nobody", dir), {}, "a missing one")
	eq(Art.fetch("../" + id, dir), {}, "a name that is no name")
	for how in ["half", "one letter", "empty", "nonsense"]:
		var x := d.duplicate()
		match how:
			"half":
				x = d.slice(0, d.size() / 2)
			"one letter":
				x[d.size() - 9] = x[d.size() - 9] ^ 255
			"empty":
				x = PackedByteArray()
			"nonsense":
				x = "this is no drawing at all, but a letter to a friend".to_utf8_buffer()
		var w := FileAccess.open(dir + "/bad.pen", FileAccess.WRITE)
		w.store_buffer(x)
		w.close()
		eq(Art.fetch("bad", dir), {}, "broken: " + how)
	for n in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + "/" + n)
	DirAccess.remove_absolute(dir)


## What no saved game speaks of goes when the game is opened; everything any slot speaks of stays.
func swept() -> void:
	var dir := "user://test_saves"
	var put := func(slot: String, names: Array) -> void:
		var w := FileAccess.open("%s/%s" % [dir, slot], FileAccess.WRITE)
		w.store_string(var_to_str({"_head": {"day": 3, "town_names": ["Càla ì"]}, "_pens": names, "building_works": {}, "zz": 1}))
		w.close()
	var ids := []
	DirAccess.make_dir_recursive_absolute(dir)
	for i in 4:
		ids.append(Art.keep(Pen.pack(a_drawing(10 + i)), dir + "/drawings"))
	put.call("1.save", [ids[0], ids[1]])
	put.call("auto.save", [ids[1]])
	put.call("2.save.new", [ids[2]])
	var later := Time.get_unix_time_from_system() + 100.0
	eq(Art.tidy(dir, later - 200.0), 0, "a young one is left alone")
	eq(Art.tidy(dir, later), 1, "one nobody speaks of")
	ok(not Art.fetch(ids[0], dir + "/drawings").is_empty() and not Art.fetch(ids[2], dir + "/drawings").is_empty() and Art.fetch(ids[3], dir + "/drawings").is_empty(), ".. and it was the right one")
	put.call("1.save", [])
	eq(Art.tidy(dir, later), 1, "a slot was saved over: its drawing goes, the one another slot has too stays")
	ok(not Art.fetch(ids[1], dir + "/drawings").is_empty(), ".. it is there")
	book([line(1, "pier", "x", {"art": "aa"}), line(2, "pier", "x", {"art": ""}), line(3, "pier"), line(4, "pier", "x", {"art": "bb"})])
	eq(Art.names(TownBook.books), ["aa", "bb"], "what a saved game speaks of")
	for d in [dir + "/drawings", dir]:
		for n in DirAccess.get_files_at(d):
			DirAccess.remove_absolute(d + "/" + n)
		DirAccess.remove_absolute(d)


## A box on a plain, as the small view would see it.
func a_view(w: int, h: int, near_wall := false) -> Array:
	var V := {"eye": Vector3(0, 6, 20), "aim": Vector3(0, 2, 0), "lens": 34.0, "near": 0.5, "far": 1500.0, "w": w, "h": h, "fine": 1.0, "points": [[Vector3(0, 3, 3.0), 1.0], [Vector3(2, 3, 3.0), 1.0]], "seen": 1.0, "town": false}
	var col := PackedByteArray()
	col.resize(w * h * 4)
	var dep := PackedFloat32Array()
	dep.resize(w * h)
	var b := Basis.looking_at(V.aim - V.eye, Vector3.UP)
	var box := AABB(Vector3(-3, 0, -3), Vector3(6, 5, 6))
	for y in h:
		for x in w:
			var t := tan(deg_to_rad(17.0)) * 2.0 / h
			var d: Vector3 = b * Vector3((x + 0.5 - w * 0.5) * t, -(y + 0.5 - h * 0.5) * t, -1.0)
			var z := INF
			var c := Color(0.6, 0.5, 0.4)
			if d.y < 0.0:
				z = -V.eye.y / d.y
			var hit = box.intersects_ray(V.eye, d)
			if hit != null:
				z = (hit - V.eye).length() / d.length()
				c = Color(0.9, 0.85, 0.7)
			if near_wall and absf(x - w * 0.5) < w * 0.3:
				z = 3.0
			var i := (y * w + x) * 4
			col[i] = c.r8
			col[i + 1] = c.g8
			col[i + 2] = c.b8
			dep[y * w + x] = 0.0 if z > 1500.0 else (1.0 / z - 1.0 / 1500.0) / ((1500.0 - 0.5) / (0.5 * 1500.0))
	col.append_array(dep.to_byte_array())
	return [col, V]


func drawn() -> void:
	var v := a_view(480, 320)
	eq(Pen.judge(v[0], v[1], Art.C())[0], "", "nothing stands before it")
	var n := a_view(480, 320, true)
	ok(Pen.judge(n[0], n[1], Art.C())[0].contains("covered"), "something stands before it")
	var b := a_view(480, 320)
	b[1].points = [[Vector3(0, 1, -8), 1.0]]
	ok(Pen.judge(b[0], b[1], Art.C())[0].contains("seen"), "it stands behind something")
	var o := a_view(480, 320)
	o[1].points = [[Vector3(-9, 9, -30), 1.0], [Vector3(9, 9, -30), 1.0]]
	ok(Pen.judge(o[0], o[1], Art.C())[0].contains("nothing there"), "where it should stand is only sky")
	var a := Pen.draw(v[0], v[1])
	ok(a.ends.size() > 60 and a.ends.size() < 3000, "a box is drawn with some strokes: %d" % a.ends.size())
	eq(Pen.pack(Pen.draw(v[0], v[1])), Pen.pack(a), "the same view, the same drawing")
	var round_ := 0
	for i in a.p.size():
		round_ += int(a.p[i].x < -40.0 or a.p[i].x > 1240.0 or a.p[i].y < -40.0 or a.p[i].y > 840.0)
	eq(round_, 0, "nothing runs off the paper")
	eq(Pen.draw(v[0], v[1], [true]), {}, "broken off")
	var s := Pen.shape(a, Color.BLACK, 2.0)
	ok(s[0].size() == s[1].size() and s[0].size() == a.p.size() * 4 and s[2].size() == (a.p.size() - a.ends.size()) * 18, "as a shape for the page")


## What is looked at, and from where: an empty marker does not stretch a building's box, a wall is seen from below.
func looked_at() -> void:
	var Spot := preload("res://scripts/book_spot.gd")
	var n := Node3D.new()
	for i in 2:
		var m := MeshInstance3D.new()
		m.mesh = QuadMesh.new() if i == 0 else ArrayMesh.new()
		if i == 0:
			m.mesh.center_offset = Vector3(90, 1, -80)
		n.add_child(m)
	root.add_child(n)
	eq(Spot.box_of(n).size, Vector3(1, 1, 0), "the box round a building with an empty marker in it")
	n.queue_free()
	PlotField.land = "island"
	PlotField.hill = true
	Island.ready()
	var slope := PackedVector2Array()
	var best := 0.0
	for x in range(20, 120, 4):                                # (some steep place of the island's ground)
		for z in range(-60, 60, 4):
			var d := PlotField.height(x + 3.0, z) - PlotField.height(x - 3.0, z)
			if absf(d) > best and PlotField.height(x, z) > 2.0:
				best = absf(d)
				slope = PackedVector2Array([Vector2(x, z - 4.0), Vector2(x, z), Vector2(x, z + 4.0)])
	ok(best > 0.5, "a slope to try it on: %.1f m" % best)
	var S: Dictionary = Spot._line(null, slope, 2.4)
	var f: Vector2 = S.front
	ok(PlotField.height(slope[1].x + f.x * 2.5, slope[1].y + f.y * 2.5) < PlotField.height(slope[1].x - f.x * 2.5, slope[1].y - f.y * 2.5) and S.get("only_front", -2.0) > 0.0, "a wall is seen from below")
	ok(S.points.all(func(p): return (Vector2(p[0].x, p[0].z) - slope[1]).dot(f) > 0.5), ".. its face, not its edge")


func the_book(years: int, art) -> Dictionary:
	var B := {"town": "Càla dèi Fìchi ò ù", "from": "first", "to": TownBook.nth(years), "years": [], "goes_on": true}
	for y in years:
		var E := []
		for i in 6:
			E.append({"week": "Spring, week %d" % (i / 2 + 1), "text": "Entry %d of year %d. The Zolezzi family came by sea and moved into the first house, and it was so." % [i, y + 1], "art": art if i % 2 == 0 else null})
		B.years.append({"head": "The %s year" % TownBook.nth(y + 1), "entries": E})
	return B


func printed() -> void:
	var fonts := {"rm": load("res://ui/seachart/font/IMFePIrm28P.ttf"), "it": load("res://ui/seachart/font/IMFePIit28P.ttf")}
	var P: Dictionary = TownBook.cfg.printed
	var d := Pdf.make(the_book(3, a_drawing()), fonts, P)
	ok(d.slice(0, 5).get_string_from_ascii() == "%PDF-" and d.slice(d.size() - 6).get_string_from_ascii() == "%%EOF\n", "it begins and ends as a PDF")
	eq(Pdf.make(the_book(3, a_drawing()), fonts, P), d, "the same book, the same file")
	eq(Pdf.make(the_book(3, a_drawing()), fonts, P, [true]), PackedByteArray(), "broken off: nothing")
	var tail := d.slice(d.size() - 400).get_string_from_ascii()
	var at := int(tail.get_slice("startxref\n", 1))
	eq(d.slice(at, at + 4).get_string_from_ascii(), "xref", "its list is where it says")
	var list := d.slice(at, d.size()).get_string_from_ascii().split("\n")
	var right := 0
	var n := int(list[1].get_slice(" ", 1))
	for i in range(1, n):
		var head := "%d 0 obj" % i
		var o := int(list[2 + i].left(10))
		right += int(d.slice(o, o + head.length()).get_string_from_ascii() == head)
	eq(right, n - 1, "every piece is where the list says")
	# the pages: what is on each
	var me = Pdf.new()
	me.C = P
	for k in fonts:
		me.letters[k] = me._letter(fonts[k])
	var B := the_book(3, a_drawing())
	var lines := 0
	var marks := []
	for y in B.years:
		var from: int = me.pages.size()
		me._year(y)
		marks.append(me.pages.size() - from)
	for p: String in me.pages:
		lines += p.count(" Do Q")
		for l in p.split("\n"):
			if " Do Q" in l:                                   # a drawing: q k 0 0 k x y cm
				var q := l.split(" ")
				ok(float(q[6]) > float(P.margin.foot) * Pdf.PT - 0.5, "a drawing stands over the foot of its page")
	eq(lines, 9, "every drawing is in it once")
	ok(marks.min() >= 1 and marks.max() <= 4, "a year of six lines and three drawings: %s pages" % str(marks))
	var one = Pdf.new()
	one.C = P
	for k in fonts:
		one.letters[k] = one._letter(fonts[k])
	one._year({"head": "The first year", "entries": [{"week": "Spring, week 1", "text": "A well was dug.", "art": null}]})
	eq(one.pages.size(), 1, "one line, one page")
	for x in {"Porto Vecchio": "Porto Vecchio", "a/b\\c:d*e?f\"g<h>i|j": "a-b-c-d-e-f-g-h-i-j", " ..x.. ": "x", "Càla ì": "Càla ì", "...": "", "a\nb\tc": "abc"}:
		eq(Pdf.safe(x), {"Porto Vecchio": "Porto Vecchio", "a/b\\c:d*e?f\"g<h>i|j": "a-b-c-d-e-f-g-h-i-j", " ..x.. ": "x", "Càla ì": "Càla ì", "...": "", "a\nb\tc": "abc"}[x], "a file's name")
	var dir := ProjectSettings.globalize_path("user://test_books")
	var a := Pdf.put(d, dir, "The book of X")
	eq(a.get_file(), "The book of X.pdf", "written")
	eq(Pdf.put(d, dir, "The book of X"), a, "the very same book is not written twice")
	var e := d.duplicate()
	e.append(10)
	eq(Pdf.put(e, dir, "The book of X").get_file(), "The book of X 2.pdf", "another one beside it")
	eq(FileAccess.get_file_as_bytes(a), d, "and the older one is as it was")
	eq(Pdf.put(d, "/proc/no", "x"), "", "a folder that cannot be written")
	eq(Pdf.put(PackedByteArray(), dir, "x"), "", "an empty book is not written")
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + "/" + f)
	DirAccess.remove_absolute(dir)
