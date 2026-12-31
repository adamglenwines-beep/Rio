class_name TownWindow
extends RefCounted
## WINDOW1 (30 Dec 2026): one window for each town: a view the player has chosen, and the pictures taken from it, one each season. Only what is known and when a picture is due; nothing is drawn here, and no rule of
## the game knows of it. window_eye.gd takes the picture, window_view.gd shows them. What it is and is not: claude/one-window.md. Numbers and words: data/town_window.json.
##
## of: town -> {"rows": [{"view": {..}, "hour": 9.5, "from": day, "pics": [{"d": day, "f": the file's name}, ..]}, ..]}: the last row is the window as it is now, those before it are where it was.

const Pdf := preload("res://scripts/book_pdf.gd")

static var cfg := {}
static var of := {}
static var version := 0
static var epoch := 0                    # goes up with every game that is begun or loaded


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/town_window.json"))


static func on() -> bool:
	ready()
	return bool(cfg.on)


static func reset() -> void:
	of = {}
	version += 1
	epoch += 1


## A town that is no more has no window. ids: the towns there are.
static func to_save(ids: Array) -> Dictionary:
	for t in of.keys():
		if not ids.has(int(t)):
			of.erase(t)
	return of


## d: what the save holds (null: it is from before the windows).
static func from_save(d) -> void:
	reset()
	if d is Dictionary:
		for t in d:
			if d[t] is Dictionary and d[t].get("rows") is Array:
				of[int(t)] = d[t]


static func rows(tid: int) -> Array:
	return of[tid].rows if of.has(tid) else []


## The window as it is now ({} = this town has none).
static func now(tid: int) -> Dictionary:
	var R := rows(tid)
	return R[-1] if not R.is_empty() else {}


## The player says: this is my window. The row before is kept, unless nothing was ever taken from it.
static func choose(tid: int, view: Dictionary, hour: float, day: int) -> void:
	var R := rows(tid)
	if not R.is_empty() and R[-1].pics.is_empty():
		R.pop_back()
	R.append({"view": view, "hour": hour, "from": day, "pics": []})
	of[tid] = {"rows": R}
	version += 1


## Seasons from the first one of the game on (0, 1, 2 ..).
static func season_no(day: int) -> int:
	return maxi(0, day - 1) / TownBook.per_season()


## Has this season still no picture?
static func wants(row: Dictionary, day: int) -> bool:
	return not row.is_empty() and (row.pics.is_empty() or season_no(day) > season_no(int(row.pics[-1].d)))


## The hour of the clock at which day `day` has the light this window was chosen in (WINTER1: the sun sets earlier in winter): the frame stands still, the light too.
static func hour_on(r: Dictionary, day: int) -> float:
	return DayLength.clock(DayLength.light(float(r.hour), int(r.from)), day)


## Whose picture is to be taken now (-1: nobody's)? hour: LiveFish's, from dawn on past midnight; soon: hours ahead (0 = the moment itself). A window just chosen has its first picture at once.
static func due(ids: Array, day: int, hour: float, soon := 0.0) -> int:
	for t in ids:
		var r := now(int(t))
		if wants(r, day):
			if r.pics.is_empty() and int(r.from) == day and absf(hour - float(r.hour)) <= float(cfg.late):
				return int(t)
			var past := hour - hour_on(r, day)
			if past >= -soon and past <= (float(cfg.late) if soon <= 0.0 else 0.0):
				return int(t)
	return -1


static func add(row: Dictionary, day: int, file: String) -> void:
	row.pics.append({"d": day, "f": file})
	version += 1


## All files the windows speak of (a saved game has them near its beginning: save_game.gd, "_panes").
static func names() -> Array:
	var out := []
	for t in of:
		for r in of[t].rows:
			for p in r.pics:
				if str(p.f) != "" and not out.has(str(p.f)):
					out.append(str(p.f))
	return out


# ---- words

static func date(day: int) -> String:
	ready()
	TownBook.ready()
	var D := TownBook.date(day)
	D["nth"] = TownBook.nth(int(D.year))
	return str(cfg.words.date).format(D)


## What a row is called when there are several: the years it goes over.
static func row_words(row: Dictionary) -> String:
	var P: Array = row.pics
	var a := TownBook.nth(int(TownBook.date(int(P[0].d) if not P.is_empty() else int(row.from)).year))
	var b := TownBook.nth(int(TownBook.date(int(P[-1].d)).year)) if not P.is_empty() else a
	return str(cfg.words.row_one if a == b else cfg.words.row).format({"from": a, "to": b})


## The beginning of a file's name, so that they lie in order in their folder: "Càla year 03 2 summer".
static func file_words(tid: int, day: int) -> String:
	var D := TownBook.date(day)
	var nm := Pdf.safe(str(Towns.book(tid).name)) if Towns.books.has(tid) else ""
	for c in [",", "[", "]"]:                                  # (the list of names in a saved game is taken apart by these)
		nm = nm.replace(c, "")
	nm = nm.left(40).strip_edges()
	return str(cfg.words.file).format({"town": nm if nm != "" else str(cfg.words.file_unnamed), "year": "%02d" % int(D.year), "n": season_no(day) % 4 + 1, "season": str(D.season).to_lower()})
