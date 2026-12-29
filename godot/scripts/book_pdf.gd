extends RefCounted
## BOOK3 (29 Dec 2026): the town's book as a PDF that can be printed and put on a shelf, written here without any other program: small pages (A5), an old letter that is packed into the file, text that stays
## text, drawings as real pen lines. make() asks nothing of the game and may run beside it. Sizes and words: data/town_book.json, printed. (1 point = 1/72 inch.)
##
## book: {"town": its name, "from", "to": the first and the last year in words, "years": [{"head", "entries": [{"week", "text", "art": BookPen's strokes or null}]}], "goes_on": true}

const Pen := preload("res://scripts/book_pen.gd")
const PT := 72.0 / 25.4                    # a millimetre in points

var C: Dictionary
var letters := {}                          # "rm" upright, "it" leaning -> {"font", "data", "used": {glyph: text}, "adv": .., "up", ..}
var pages := []                            # the content of each page, as PDF words
var arts := []                             # the drawings, each a small picture of its own
var _now := PackedStringArray()
var _y := 0.0
var _no := 0
var stop := [false]
var _objects: Array[PackedByteArray] = []


## fonts: {"rm": FontFile, "it": FontFile} (loaded by whoever calls: not here, beside the game).
## stop[0] = true breaks it off (then it is empty).
static func make(book: Dictionary, fonts: Dictionary, cfg: Dictionary, stop := [false]) -> PackedByteArray:
	var me := new()
	me.C = cfg
	for k in fonts:
		me.letters[k] = me._letter(fonts[k])
	me._title(book)
	me.stop = stop
	for y in book.years:
		me._year(y)
		if stop[0]:
			return PackedByteArray()
	me._ends(book)
	return me._file(book)


# ---------------------------------------------------------------- the letters

func _letter(font: FontFile) -> Dictionary:
	var d: PackedByteArray = font.data
	var T := {}
	for i in _u16(d, 4):
		var at := 12 + i * 16
		T[d.slice(at, at + 4).get_string_from_ascii()] = _u32(d, at + 8)
	var em := float(_u16(d, T.head + 18))
	var box := []
	for i in 4:
		box.append(_i16(d, T.head + 36 + i * 2) * 1000.0 / em)
	return {"font": font, "data": d, "em": em, "hmtx": T.hmtx, "metrics": _u16(d, T.hhea + 34), "box": box, "up": _i16(d, T.hhea + 4) * 1000.0 / em, "down": _i16(d, T.hhea + 6) * 1000.0 / em, "used": {}}


static func _u16(d: PackedByteArray, at: int) -> int:
	return d[at] << 8 | d[at + 1]


static func _i16(d: PackedByteArray, at: int) -> int:
	var v := _u16(d, at)
	return v - 65536 if v > 32767 else v


static func _u32(d: PackedByteArray, at: int) -> int:
	return d[at] << 24 | d[at + 1] << 16 | d[at + 2] << 8 | d[at + 3]


## How wide a glyph is by its own font, in thousandths of the letter's size.
static func _wide(L: Dictionary, glyph: int) -> float:
	return _u16(L.data, int(L.hmtx) + mini(glyph, int(L.metrics) - 1) * 4) * 1000.0 / float(L.em)


## A line of text set in this letter: {"g": [[glyph, how far on it goes in thousandths, the text it stands for], ..], "wide": in thousandths}
func _spell(which: String, text: String) -> Dictionary:
	var L: Dictionary = letters[which]
	var ts := TextServerManager.get_primary_interface()
	var s := ts.create_shaped_text()
	ts.shaped_text_add_string(s, text, [(L.font as FontFile).get_rids()[0]], 1000)
	ts.shaped_text_shape(s)
	var out := []
	var wide := 0.0
	var list := ts.shaped_text_get_glyphs(s)
	for i in list.size():
		var g: Dictionary = list[i]
		if int(g.count) == 0 and int(g.index) == 0:
			continue
		var say := text.substr(int(g.start), int(g.end) - int(g.start)) if int(g.count) > 0 else ""
		var n := int(g.index)
		if say != "" and not L.used.has(n):
			L.used[n] = say
		out.append([n, float(g.advance), say])
		wide += float(g.advance)
	ts.free_rid(s)
	return {"g": out, "wide": wide}


## The words of a set line, for the page: glyph numbers, with the small steps between letters where they differ from the letter's own.
func _show(which: String, line: Dictionary) -> String:
	var o := "[<"
	for g in line.g:
		o += "%04X" % int(g[0])
		var off := _wide(letters[which], int(g[0])) - float(g[1])
		if absf(off) > 0.5:
			o += ">%d<" % roundi(off)
	return (o + ">] TJ").replace("<>", "")


func _write(which: String, size: float, text: String, x: float, y: float, mid := false) -> void:
	var line := _spell(which, text)
	if mid:
		x -= float(line.wide) * size / 2000.0
	_now.append("BT /%s %s Tf %s %s Td %s ET" % [which, _n(size), _n(x), _n(y), _show(which, line)])


## Text in lines no wider than `wide` points: first as many words as fit, then evened out, so that no single word is left on the last line.
func _lines(which: String, size: float, text: String, wide: float) -> PackedStringArray:
	var words := text.split(" ", false)
	var W := []
	for w in words:
		W.append(float(_spell(which, w).wide) * size / 1000.0)
	var gap := float(_spell(which, " ").wide) * size / 1000.0
	var n := words.size()
	var best := [0.0]                                          # best[i] = the least cost of setting the words from the end back to i
	best.resize(n + 1)
	best.fill(INF)
	best[n] = 0.0
	var next := []
	next.resize(n + 1)
	next.fill(n)
	for i in range(n - 1, -1, -1):
		var w := -gap
		for k in range(i, n):
			w += gap + W[k]
			if w > wide and k > i:
				break
			var left := maxf(0.0, wide - w) / wide
			var c: float = left * left * left + 0.02 if k < n - 1 else (0.25 if k == i and n > 3 else 0.02)
			if c + best[k + 1] < best[i]:
				best[i] = c + best[k + 1]
				next[i] = k + 1
	var out := PackedStringArray()
	var i := 0
	while i < n:
		out.append(" ".join(words.slice(i, next[i])))
		i = next[i]
	return out


static func _n(v: float) -> String:
	return String.num(v, 2)


# ---------------------------------------------------------------- the pages

func _page_wide() -> float:
	return float(C.page[0]) * PT


func _page_high() -> float:
	return float(C.page[1]) * PT


func _over() -> void:
	pages.append("\n".join(_now))
	_now = PackedStringArray()


func _title(book: Dictionary) -> void:
	var mid := _page_wide() * 0.5
	var y := _page_high() * float(C.title_at)
	var size := float(C.title)
	var wide := _page_wide() - 2.0 * float(C.margin.side) * PT
	while size > 16.0 and float(_spell("rm", str(book.town)).wide) * size / 1000.0 > wide:
		size -= 1.0
	_write("rm", size, str(book.town), mid, y, true)
	_rule(mid, y - 25.0)
	var years := str(C.words.years).format({"from": book.from, "to": book.to}) if book.from != book.to else str(C.words.one_year).format({"from": book.from})
	_write("it", float(C.title_years), years, mid, y - 52.0, true)
	_over()


## A thin line with a small lozenge, as on the page in the game.
func _rule(mid: float, y: float) -> void:
	for s in [-1.0, 1.0]:
		_now.append("0.5 w %s %s m %s %s l S" % [_n(mid + s * 8.0), _n(y), _n(mid + s * 62.0), _n(y)])
	_now.append("%s %s m %s %s l %s %s l %s %s l f" % [_n(mid - 4.0), _n(y), _n(mid), _n(y + 2.4), _n(mid + 4.0), _n(y), _n(mid), _n(y - 2.4)])


## A year begins on a new page. An entry is never cut in two, and its drawing stands under its words on the same page. Where the pages end is chosen for the whole year at once.
func _year(Y: Dictionary) -> void:
	var side := float(C.margin.side) * PT
	var wide := _page_wide() - 2.0 * side
	var room := _page_high() - (float(C.margin.top) + float(C.margin.foot)) * PT
	var size := float(C.text)
	var B := []                                                # the blocks
	var said := ""
	for e in Y.entries:
		var b := {"week": str(e.week), "again": str(e.week) == said, "shown": true, "lines": _lines("rm", size, str(e.text), wide), "art": e.get("art"), "high": 0.0, "art_high": 0.0}
		said = str(e.week)
		b.high = (float(C.week_step) if not b.again else 0.0) + b.lines.size() * float(C.step)
		if b.art != null:
			b.art_high = wide * float(C.art_wide) * float(b.art.h) / float(b.art.w)
			b.high += b.art_high + float(C.art_gap)
		B.append(b)
	var gap := float(C.gap)
	var head := float(C.head_room)
	var n := B.size()
	var best := []
	best.resize(n + 1)
	best.fill(INF)
	best[n] = 0.0
	var next := []
	next.resize(n + 1)
	next.fill(n)
	for i in range(n - 1, -1, -1):
		var h := -gap + (head if i == 0 else 0.0) + (float(C.week_step) if B[i].again else 0.0)      # (the week is said again at the top of a page)
		for k in range(i, n):
			h += gap + float(B[k].high)
			if h > room and k > i:
				break
			var left := maxf(0.0, room - h) / room
			var c := left * left if k < n - 1 else (0.3 if h < room * 0.2 and i > 0 else 0.0)
			if c + 0.05 + best[k + 1] < best[i]:
				best[i] = c + 0.05 + best[k + 1]
				next[i] = k + 1
	var i := 0
	while i < n:
		_no += 1
		_y = _page_high() - float(C.margin.top) * PT
		if i == 0:
			_write("it", float(C.head), str(Y.head), _page_wide() * 0.5, _y - float(C.head), true)
			_y -= head
		for k in range(i, next[i]):
			B[k].shown = k == i or not B[k].again
			_block(B[k], side, wide)
			_y -= gap
		_write("rm", float(C.number), str(_no), _page_wide() * 0.5, float(C.number_at) * PT, true)
		_over()
		i = next[i]


func _block(b: Dictionary, side: float, wide: float) -> void:
	if b.shown:
		_write("it", float(C.week), b.week, side, _y - float(C.week))
		_y -= float(C.week_step)
	for l in b.lines:
		_write("rm", float(C.text), l, side, _y - float(C.text))
		_y -= float(C.step)
	if b.art != null:
		_y -= float(C.art_gap) + float(b.art_high)
		arts.append(b.art)
		var k := wide * float(C.art_wide) / float(b.art.w)
		_now.append("q %s 0 0 %s %s %s cm /Art%d Do Q" % [String.num(k, 5), String.num(k, 5), _n(side + wide * (1.0 - float(C.art_wide)) * 0.5), _n(_y), arts.size() - 1])


func _ends(book: Dictionary) -> void:
	if bool(book.goes_on):
		_write("it", float(C.text) + 1.0, str(C.words.goes_on), _page_wide() * 0.5, _page_high() * float(C.title_at), true)
		_over()
	_write("rm", float(C.last), str(C.words.last), _page_wide() * 0.5, float(C.margin.foot) * PT, true)
	_over()


# ---------------------------------------------------------------- the file

func _object(words: String, stream = null) -> int:
	var b := PackedByteArray()
	if stream != null:
		var small: PackedByteArray = (stream as PackedByteArray).compress(FileAccess.COMPRESSION_DEFLATE)
		b.append_array(("<< %s /Filter /FlateDecode /Length %d >>\nstream\n" % [words, small.size()]).to_ascii_buffer())
		b.append_array(small)
		b.append_array("\nendstream".to_ascii_buffer())
	else:
		b.append_array(words.to_ascii_buffer())
	_objects.append(b)
	return _objects.size()


## Any words in the file's own data (its title): as numbers, so that every letter of the world may be in it.
static func _words(t: String) -> String:
	var o := "<FEFF"
	for c in t.to_utf16_buffer().size() / 2:
		var raw := t.to_utf16_buffer()
		o += "%02X%02X" % [raw[c * 2 + 1], raw[c * 2]]
	return o + ">"


func _font(k: String) -> int:
	var L: Dictionary = letters[k]
	var glyphs: Array = L.used.keys()
	glyphs.sort()
	var name := "IMFellDWPica" + ("-Italic" if k == "it" else "-Roman")
	var file := _object("/Length1 %d" % L.data.size(), L.data)
	var about := _object("<< /Type /FontDescriptor /FontName /%s /Flags %d /FontBBox [%s] /ItalicAngle %d /Ascent %d /Descent %d /CapHeight 680 /StemV 80 /FontFile2 %d 0 R >>" % [name, 70 if k == "it" else 6,
		" ".join(L.box.map(func(v): return str(roundi(v)))), -14 if k == "it" else 0, roundi(L.up), roundi(L.down), file])
	var w := PackedStringArray()
	for g in glyphs:
		w.append("%d [%d]" % [g, roundi(_wide(L, g))])
	var kid := _object("<< /Type /Font /Subtype /CIDFontType2 /BaseFont /%s /CIDSystemInfo << /Registry (Adobe) /Ordering (Identity) /Supplement 0 >> /FontDescriptor %d 0 R /DW 500 /W [%s] /CIDToGIDMap /Identity >>" % [name, about, " ".join(w)])
	var M := "/CIDInit /ProcSet findresource begin\n12 dict begin\nbegincmap\n/CIDSystemInfo << /Registry (Adobe) /Ordering (UCS) /Supplement 0 >> def\n/CMapName /Adobe-Identity-UCS def\n/CMapType 2 def\n1 begincodespacerange\n<0000> <FFFF>\nendcodespacerange\n"
	for i in range(0, glyphs.size(), 100):
		var some: Array = glyphs.slice(i, i + 100)
		M += "%d beginbfchar\n" % some.size()
		for g in some:
			M += "<%04X> %s\n" % [g, _words(L.used[g]).replace("FEFF", "")]
		M += "endbfchar\n"
	M += "endcmap\nCMapName currentdict /CMap defineresource pop\nend\nend"
	var says := _object("", M.to_ascii_buffer())
	return _object("<< /Type /Font /Subtype /Type0 /BaseFont /%s /Encoding /Identity-H /DescendantFonts [%d 0 R] /ToUnicode %d 0 R >>" % [name, kid, says])


func _file(book: Dictionary) -> PackedByteArray:
	var F := {}
	for k in letters:
		F[k] = _font(k)
	var A := PackedStringArray()
	for i in arts.size():
		if stop[0]:
			return PackedByteArray()
		var a: Dictionary = arts[i]
		A.append("/Art%d %d 0 R" % [i, _object("/Type /XObject /Subtype /Form /BBox [0 0 %d %d]" % [a.w, a.h], Pen.pdf(a).to_ascii_buffer())])
	var all := _object("<< /Font << %s >> /XObject << %s >> >>" % [" ".join(F.keys().map(func(k): return "/%s %d 0 R" % [k, F[k]])), " ".join(A)])
	var kids := PackedStringArray()
	var tree := _objects.size() + pages.size() * 2 + 1
	for p in pages:
		var c := _object("", ("0 g 0 G\n" + p).to_ascii_buffer())
		kids.append("%d 0 R" % _object("<< /Type /Page /Parent %d 0 R /MediaBox [0 0 %s %s] /Resources %d 0 R /Contents %d 0 R >>" % [tree, _n(_page_wide()), _n(_page_high()), all, c]))
	_object("<< /Type /Pages /Count %d /Kids [%s] >>" % [pages.size(), " ".join(kids)])
	var root := _object("<< /Type /Catalog /Pages %d 0 R /Lang (en) /ViewerPreferences << /DisplayDocTitle true >> >>" % tree)
	var info := _object("<< /Title %s /Creator (Borgo) >>" % _words(str(book.town)))
	var out := "%PDF-1.5\n".to_ascii_buffer()
	out.append_array(PackedByteArray([37, 226, 227, 207, 211, 10]))
	var places := []
	for i in _objects.size():
		places.append(out.size())
		out.append_array(("%d 0 obj\n" % (i + 1)).to_ascii_buffer())
		out.append_array(_objects[i])
		out.append_array("\nendobj\n".to_ascii_buffer())
	var at := out.size()
	var x := "xref\n0 %d\n0000000000 65535 f \n" % (_objects.size() + 1)
	for p in places:
		x += "%010d 00000 n \n" % p
	x += "trailer\n<< /Size %d /Root %d 0 R /Info %d 0 R >>\nstartxref\n%d\n%%%%EOF\n" % [_objects.size() + 1, root, info, at]
	out.append_array(x.to_ascii_buffer())
	return out


# ---------------------------------------------------------------- where it goes

## A name that every system takes as a file's.
static func safe(name: String) -> String:
	var o := ""
	for c in name:
		o += "-" if c in "<>:\"/\\|?*" else ("" if c.unicode_at(0) < 32 or c.unicode_at(0) == 127 else c)
	o = " ".join(o.split(" ", false)).left(80)
	while o.ends_with(".") or o.ends_with(" "):
		o = o.left(-1)
	while o.begins_with("."):
		o = o.substr(1)
	return o.strip_edges()


## Written into the folder under a name of its own: never over another file; the very same book again is not written twice. Where it lies ("" = it could not be written).
static func put(d: PackedByteArray, dir: String, name: String) -> String:
	if d.is_empty() or DirAccess.make_dir_recursive_absolute(dir) != OK:
		return ""
	for i in range(1, 1000):
		var to := "%s/%s%s.pdf" % [dir, name, "" if i == 1 else " %d" % i]
		if FileAccess.file_exists(to):
			if FileAccess.get_file_as_bytes(to) == d:
				return to
			continue
		var w := FileAccess.open(to + ".part", FileAccess.WRITE)
		if w == null:
			return ""
		w.store_buffer(d)
		var whole := w.get_error() == OK
		w.close()
		return to if whole and DirAccess.rename_absolute(to + ".part", to) == OK else ""
	return ""


## The whole of it, beside the game: the drawings are fetched, the book is set and written. book: as above, but "art" is a drawing's name ("" = none). dirs: tried one after the other. out[0]: where it lies.
static func work(book: Dictionary, fonts: Dictionary, cfg: Dictionary, dirs: Array, name: String, drawings: String, stop: Array, out: Array) -> void:
	for y in book.years:
		for e in y.entries:
			var a: Dictionary = preload("res://scripts/book_art.gd").fetch(str(e.art), drawings)
			e.art = a if not a.is_empty() else null
			if stop[0]:
				return
	var d := make(book, fonts, cfg, stop)
	for dir in dirs:
		if stop[0] or out[0] != "":
			return
		out[0] = put(d, dir, name)
