class_name Photo
extends RefCounted
## PHOTO1 (30 Dec 2026): what a picture the player takes is called, where it lies, and its line in the town's book. No drawing and no mouse here, and no rule of the game knows of it.
## Numbers and words: data/photo.json. The button and the strip: scripts/photo_view.gd. The taking: scripts/photo_eye.gd.
##
## Kept: the large pictures in user://photos, for the player; nothing ever takes one away or writes over it. A picture put in the town's book has a smaller copy of its own in user://saves/photos, named after what is
## in it, as the book's drawings are (book_art.gd, keep). The book's line holds that name (entry.photo), so a saved game holds only names.

const Art := preload("res://scripts/book_art.gd")
const Pdf := preload("res://scripts/book_pdf.gd")
const DIR := "user://photos"
const BOOK := "user://saves/photos"

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/photo.json"))


static func W() -> Dictionary:
	ready()
	return cfg.words


## The town whose heart lies nearest to this spot (-1: there is none).
static func town_near(at: Vector2) -> int:
	var best := -1
	var far := INF
	for t in Towns.ids():
		var d: float = (Towns.book(t).at as Vector2).distance_to(at)
		if d < far:
			far = d
			best = int(t)
	return best


## The next free name in `dir`, without its ending: "Càla - year 3 summer - 001".
static func next_name(tid: int, day: int, dir: String) -> String:
	ready()
	TownBook.ready()
	var D := TownBook.date(day)
	var nm := Pdf.safe(str(Towns.book(tid).name)).left(40).strip_edges() if Towns.books.has(tid) else ""
	for n in range(1, 100000):
		var name := str(cfg.words.file).format({"town": nm if nm != "" else str(cfg.words.file_unnamed), "year": int(D.year), "season": str(D.season).to_lower(), "n": "%03d" % n})
		if not FileAccess.file_exists("%s/%s.jpg" % [dir, name]) and not FileAccess.file_exists("%s/%s.jpg.part" % [dir, name]):
			return name
	return ""


## How large the saved picture is, for a window of this shape.
static func size_for(window: Vector2) -> Vector2i:
	ready()
	var wide := int(cfg.wide)
	return Vector2i(wide, maxi(1, roundi(wide * window.y / maxf(window.x, 1.0) / 2.0)) * 2)


## The picture is put in the town's book, under the week it is now. Its copy: Art.keep's name. False: that town has no book yet.
static func to_book(tid: int, day: int, file: String, at: Vector2) -> bool:
	if file == "" or not TownBook.on() or not TownBook.books.has(tid):
		return false
	var B: Dictionary = TownBook.books[tid]
	var seen := not TownBook.fresh(tid)
	(B.entries as Array).append({"week": maxi(0, day), "kind": "photo", "text": str(W().line), "at": at, "what": "town", "photo": file})
	if seen:                                                    # (he put it there himself: that is no news)
		B.read = (B.entries as Array).size()
	TownBook.version += 1
	return true


## The picture of a line of the book, under its words (town_book_view.gd, _entry). Lines without one: nothing.
static func on_page(v: VBoxContainer, e: Dictionary) -> void:
	var file := str(e.get("photo", ""))
	var path := "%s/%s.jpg" % [BOOK, file]
	if file == "" or not file.is_valid_filename() or not FileAccess.file_exists(path):
		return
	var im := Image.new()
	if im.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path)) != OK or im.is_empty():
		return                                                  # (lost or broken: the line stands alone)
	im.generate_mipmaps()
	var t := TextureRect.new()
	t.name = "Photo"
	t.texture = ImageTexture.create_from_image(im)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shape := float(im.get_height()) / im.get_width()
	t.resized.connect(func() -> void: t.custom_minimum_size.y = roundf(t.size.x * shape))
	v.add_child(t)
