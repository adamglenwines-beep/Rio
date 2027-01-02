class_name SaveGame
## Saving and loading a game (v1.141, 13 Dec 2026; Adam: "Priority - game needs save function").
##
## A save is one text file (Godot's var_to_str, which keeps Vector2 and the like) holding the
## game's own state: the lanes, every placed building, the approved plots and who lives where,
## each town's book (purse, stock, goals), the families' levels, routes, voyages, the chart,
## the records and the clock. Everything else (houses, paving, boats) is worked out again from
## that, the same way the game already rebuilds itself when the scene is reloaded.
##
## Files: user://saves/<slot>.save. On the PC that is Godot's user folder for the game; in the
## browser it is the browser's own storage for the site (it survives closing the tab, not
## clearing the site's data). Slots: "auto" (written every rent day) and "1" to "10".
##
## Loading: the saved values are put back into the static state that already survives a scene
## reload, the families' levels are kept in `pending`, and the scene is reloaded; plot_field.gd
## hands `pending` to its households once the town has been worked out (see take_pending()).

const GapFills := preload("res://scripts/gap_fills.gd")
const OwnStairs := preload("res://scripts/own_stairs.gd")
const DIR := "user://saves"
const FORMAT := 1
const SLOTS := ["auto", "1", "2", "3", "4", "5", "6", "7", "8", "9", "10"]   # N28: ten of the player's own

static var pending := {}             # what the new scene must take over after a load (levels and the like)
static var last_note := ""           # what the last save or load did, in words
static var spots := {}               # issue 12: the saved plan's plots {id: front middle}, for the first plan after a load
static var moved := {}               # and what that first plan moved: {old id: new id}


static func path(slot: String) -> String:
	settle()
	var to := _file(slot)
	_adopt(to)
	return to


static func _file(slot: String) -> String:
	if slot.contains("/"):                                    # FR1: a fault report's town, wherever it lies
		return slot
	return "%s/%s.save" % [DIR, slot]


## Drop anything that cannot be written (nodes, functions); keep the rest as it is.
static func _clean(v: Variant) -> Variant:
	match typeof(v):
		TYPE_OBJECT, TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID:
			return null
		TYPE_DICTIONARY:
			var out := {}
			for k in v:
				var c: Variant = _clean(v[k])
				if c != null or v[k] == null:
					out[k] = c
			return out
		TYPE_ARRAY:
			var out := []
			for x in v:
				var c: Variant = _clean(x)
				if c != null or x == null:
					out.append(c)
			return out
	return v


## Everything the game needs to come back as it was. `field` is the PlotField.
static func collect(field: Node, copy := false) -> Dictionary:   # (`copy`: V3, only copied; _write drops what cannot be written)
	if field.has_method("finish_rules"):                    # N5c: nor while the town has still to follow what was built last
		field.finish_rules()
	field.plots._save()
	field._save_services()
	var books := {}
	for id in Towns.books:
		books[id] = Towns.books[id]
	var d := {
		"_head": {},                                           # N28: the few lines the menu reads (head); filled in below
		"_pens": preload("res://scripts/book_art.gd").names(TownBook.books),   # BOOK3: which of the drawings beside the saved games are this one's
		"_panes": TownWindow.names(),                          # WINDOW1: and which pictures of the towns' windows
		"format": FORMAT,
		"version": PlotField.version_text,
		"when": Time.get_datetime_string_from_system(false, true),
		"day": Records.today,
		"town_names": Towns.ids().map(func(t): return str(Towns.book(t).name)),
		"families": Play.arrived,
		"land": PlotField.land,
		"start": GameStart.to_save(),                          # START1: Calm, Normal, Hard or his own
		"home": Lands.home,                                    # CT1: Capraia, or another land in its place
		"hill": PlotField.hill,
		"paths": Plots.saved,
		"plot_spots": field._plot_spots(field._planned),
		"services": PlotField.saved_services,
		"play": {"fixed": Play.fixed, "approved": Play.approved, "approved_town": Play.approved_town, "homes": Play.homes,
			"home_town": Play.home_town, "waiting_by": Play.waiting_by, "room_by": Play.room_by,
			"arrived": Play.arrived, "origins": Play.origins, "roof_of": Play.roof_of, "stone_of": Play.stone_of},
		"plot_edit": PlotEdit.to_save(),                        # plan G1: hand-made plots and bare ground
		"plot_draw": PlotDraw.to_save(),                        # plot drawing: the zones and their planned houses
		"cottages": Cottages.to_save(),                         # v1.217
		"terraces": Terraces.to_save(),                         # K7: the walls the player built on the hill
		"gaps": GapFills.to_save(),                             # N14, N15: the gaps the player filled
		"stairs": OwnStairs.to_save(),                          # N5: the stairs the player placed
		"decor": preload("res://scripts/decor.gd").to_save(),   # DECO1: the decorations round the town
		"step_works": preload("res://scripts/step_works.gd").to_save(),    # ST1: stairs and ramps half built
		"ramps": Ramps.to_save(),                               # R1: the steps the player made into ramps
		"door_steps": DoorSteps.kept,                           # X1X2: which steps each approved house was given, and which way they go down
		"towns": {"books": books, "active": Towns.active, "next": Towns._next, "well_r": Towns.well_r},
		"coin_clock": Coin.clock, "clock_owed": GameClock.to_save(),   # U1
		"routes": {"list": Routes.list, "next": Routes._next},
		"voyages": {"list": Voyages.list, "next": Voyages._next},
		"chart": {"seen": Chart.seen, "trips": Chart.trips, "next": Chart._next, "beasts": Chart.beasts, "finds": Finds.to_save()},
		"unknown_sea": UnknownSea.to_save(),                    # FOG1: what of the sea has been seen
		"news": preload("res://scripts/news.gd").to_save(),     # AHOY1: good news nobody has clicked yet
		"suggest": Suggest.to_save(),
		"rough_sea": RoughSea.to_save(),                         # ROUGH1
		"town_book": TownBook.to_save(),                        # BOOK1
		"town_window": TownWindow.to_save(Towns.books.keys()),  # WINDOW1
		"hints": Hints.to_save(),                               # HELP1
		"building_works": BuildingWorks.to_save(),
		"live_fish": LiveFish.to_save(),
		"records": {"days": Records.days, "today": Records.today, "last": Records._last, "open": Records._open, "foods_seen": Records.foods_seen},
		"upgrades": {"approved": Upgrades.approved, "automatic": Upgrades.auto, "waiting": Upgrades.waiting, "levels": Upgrades.auto_levels, "marks": Upgrades.show_marks},   # overnight 9: the card's tick box
		"uses": Uses.choices,
		"growth": {"speed": Growth.speed},
		"field": {"levels": field.households.levels, "house_levels": field.households.house_levels, "built": field._built, "arrivals": field._arrivals,
			"upgrades_today": field.upgrades_today, "level_log": field.level_log, "fleet_plan": field.fleet_plan,
			"well_looks": field.well_looks},
	}
	for k in ["when", "day", "town_names", "families", "home"]:
		d._head[k] = d[k]
	var out: Dictionary = d.duplicate(true) if copy else _clean(d)
	out["ways"] = KeptWays.to_save(field)                     # LD1: packed when it is written (_text)
	return out


## The text of a save. LD1: the ways are packed small first.
static func _text(d: Dictionary, clean := false) -> String:   # (clean: nothing in it that cannot be written)
	if typeof(d.get("ways")) != TYPE_DICTIONARY:
		return var_to_str(d if clean else _clean(d))
	var box := [d.ways, ""]
	d["ways"] = "@WAYS@"
	var packs := WorkerThreadPool.add_task(func() -> void: box[1] = KeptWays.pack(box[0])) if clean else -1   # (he waits for it: packed on another core meanwhile)
	var text := var_to_str(d if clean else _clean(d))
	if packs >= 0:
		WorkerThreadPool.wait_for_task_completion(packs)
	else:
		box[1] = KeptWays.pack(box[0])
	var at := text.rfind("\"@WAYS@\"")
	return text.left(at + 1) + box[1] + text.substr(at + 7)


## Issue 12 (v1.142): a scene rebuild that is not a load (a Test tools switch such as Crooked or
## Colours) keeps the families' levels and the rest of the per-scene state the same way a load does.
static func keep_for_reload(field: Node) -> void:
	var d := collect(field)
	KeptWays.reset()                                           # (the switch may be one that changes the ways)
	pending = d.field
	spots = d.plot_spots
	moved = {}


static func save(field: Node, slot: String) -> bool:
	if field.has_method("finish_day"):                      # V3: never in the middle of a day's end
		field.finish_day()
	DirAccess.make_dir_recursive_absolute(DIR)
	settle()
	var why := _store(_file(slot), _text(collect(field), true))
	last_note = _said(slot, why)
	failed = why != ""
	if why == "" and SLOTS.has(slot) and slot != "auto":
		mine = slot
	return why == ""


static func _said(slot: String, why: String) -> String:
	return "Saved to %s." % slot_name(slot) if why == "" else "Could not save (%s)." % why


## Tool stops (29 Dec 2026): a save that is broken off halfway (the power goes, the game is closed by force, the disk is full) never takes the place of a good one. The text goes into a file beside it (.part); only when all of
## it is there it is called .new, and then it takes the old one's place. "" = done, or what went wrong; the old save is as it was then.
static func _store(to: String, text: String) -> String:
	var part := to + ".part"
	var f := FileAccess.open(part, FileAccess.WRITE)
	if f == null:
		return "error %d" % FileAccess.get_open_error()
	var raw := text.to_utf8_buffer()
	var went := f.store_buffer(raw)
	f.flush()
	went = went and f.get_error() == OK
	f.close()
	if not went or _length(part) != raw.size():
		DirAccess.remove_absolute(part)
		return "the disk did not take it"
	if DirAccess.rename_absolute(part, to + ".new") != OK or not _adopt(to):
		return "the file could not be put in its place"
	return ""


static func _length(at: String) -> int:
	var f := FileAccess.open(at, FileAccess.READ)
	return f.get_length() if f != null else -1


## A whole new save that waits beside the old one takes its place. (It still waits there when the game was broken off at that very moment.)
static func _adopt(to: String) -> bool:
	if not FileAccess.file_exists(to + ".new"):
		return true
	for i in 5:                                                # (a virus scanner may have a hand on it for a moment)
		if DirAccess.rename_absolute(to + ".new", to) == OK:
			return true
		OS.delay_msec(40)
	return false


## V3 (25 Dec 2026): the same without a stop: what is to be saved is put together at once, and written down beside the game (most of the time goes into
## turning it into text). Whoever asks for a saved game waits until it is written.
## `aloud` (tool stops): the player's own save: done() says it when it is written. Until then the menu shows what is being written.
static func save_aside(field: Node, slot: String, aloud := false) -> void:
	if aloud and field.has_method("finish_day"):
		field.finish_day()
	DirAccess.make_dir_recursive_absolute(DIR)
	var d := collect(field, true)
	_coming[slot] = (d._head as Dictionary).duplicate(true)
	_jobs = _jobs.filter(func(j: Dictionary) -> bool: return j.slot != slot or j.id >= 0)      # (one that has not begun yet is out of date)
	_jobs.append({"slot": slot, "d": d, "aloud": aloud, "id": -1, "why": ""})
	_next()
	if not aloud:
		last_note = "Saved to %s." % slot_name(slot)


static var _jobs: Array = []             # saves still to be written, one after the other: {"slot", "d", "aloud", "id" (the worker's job, -1: not begun), "why" (what went wrong)}
static var _coming := {}                 # slot -> what the menu says of it, while it is being written


static func _next() -> void:
	if not _jobs.is_empty() and _jobs[0].id < 0:
		var j: Dictionary = _jobs[0]
		j.id = WorkerThreadPool.add_task(func() -> void: j.why = _write(_file(j.slot), j.d))


static func _write(to: String, d: Dictionary) -> String:
	return _store(to, _text(d))


## In each picture: what is to be said about the player's saves that have been written since ("" = nothing).
static func done() -> String:
	if not _jobs.is_empty() and WorkerThreadPool.is_task_completed(_jobs[0].id):
		_end()
	var say := _unsaid
	_unsaid = ""
	return say


static var _unsaid := ""
static var failed := false             # did the last save of the player go wrong?


static func _end() -> void:
	var j: Dictionary = _jobs.pop_front()
	WorkerThreadPool.wait_for_task_completion(j.id)
	if not _jobs.any(func(o: Dictionary) -> bool: return o.slot == j.slot):
		_coming.erase(j.slot)
	_heads.erase(j.slot)
	_next()
	if not j.aloud:
		return
	last_note = _said(j.slot, j.why)
	_unsaid = last_note
	failed = j.why != ""
	if j.why == "" and SLOTS.has(j.slot) and j.slot != "auto":
		mine = j.slot


static func settle() -> void:
	while not _jobs.is_empty():
		_end()


## What the menu says about a save: {"when", "day", "town_names", "families"}, {} if the slot is empty. N28: with ten slots the menu cannot read ten
## whole towns each time it opens. A save begins with these few lines (the keys of a save are written in order of the alphabet, "_" first), and only its
## beginning is read; an older save is read whole, once.
static func head(slot: String) -> Dictionary:
	if _coming.has(slot):                                     # (tool stops: it is being written: the menu need not wait for it)
		return _coming[slot]
	var file := _file(slot)
	_adopt(file)
	if not FileAccess.file_exists(file):
		return {}
	var at := FileAccess.get_modified_time(file)
	if _heads.has(slot) and int(_heads[slot][0]) == at and Time.get_unix_time_from_system() - at > 2.0:
		return _heads[slot][1]
	var f := FileAccess.open(file, FileAccess.READ)
	if f == null:
		return {}
	var t := f.get_buffer(8192).get_string_from_utf8()
	f.close()
	var begin := "{\n\"_head\": "
	var end := t.find("\n},\n")
	var v: Variant = str_to_var(t.substr(begin.length(), end + 2 - begin.length())) if t.begins_with(begin) and end > 0 else read(slot)
	var d: Dictionary = v if typeof(v) == TYPE_DICTIONARY else {}
	var out := {}
	for k in ["when", "day", "town_names", "families", "home"]:
		if d.has(k):
			out[k] = d[k]
	_heads[slot] = [at, out]
	return out


static var _heads := {}              # slot -> [when its file was written, head()]


## START1: is there any saved town?
static func any() -> bool:
	return SLOTS.any(func(s): return not head(s).is_empty())


## What is in a slot, for the menu: "day 12, Porto Vecchio, 14 families (13 Dec, 19:40)", or "" if it is empty.
static func inside(slot: String) -> String:
	var d := head(slot)
	if d.is_empty():
		return ""
	var names: Array = (d.get("town_names", []) as Array).filter(func(n): return str(n) != "")
	var w := str(d.get("when", "")).replace("T", " ")
	var months := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	var when := "%d %s, %s" % [int(w.substr(8, 2)), months[clampi(int(w.substr(5, 2)) - 1, 0, 11)], w.substr(11, 5)] if w.length() >= 16 else w
	return "day %d, %s, %d families (%s)" % [int(d.get("day", 0)), str(names[0]) + (" and %d more" % (names.size() - 1) if names.size() > 1 else "") if not names.is_empty() else "no town yet",
		int(d.get("families", 0)), when]


## The same with the slot's name before it.
static func describe(slot: String) -> String:
	var t := inside(slot)
	return "" if t == "" else "%s: %s" % [slot_name(slot), t]


## N32: where "save first" saves, before slot `loading` is loaded ("" = a new game is begun): never over another town. The slot he saved this very
## game to last, unless that is the one he wants to load; else the first empty one; "" when all are full.
static func spare(loading := "") -> String:
	if mine != "" and mine != loading and FileAccess.file_exists(path(mine)):
		return mine
	for slot in SLOTS:
		if slot != "auto" and not FileAccess.file_exists(path(slot)):
			return slot
	return ""


## CT1: the land the town in a slot stands on ("" = there is no save, or it says a land this game does not know).
static func home_of(slot: String) -> String:
	Lands.ready()
	var d := head(slot)
	var h := str(d.get("home", Lands.cfg.usual)) if not d.is_empty() else ""
	return h if h == str(Lands.cfg.usual) or (Lands.cfg.other as Dictionary).has(h) else ""


static var mine := ""                # the slot the player saved this game to last ("" = he has not, or another game was loaded or begun since)


static func slot_name(slot: String) -> String:
	return "Autosave" if slot == "auto" else ("the fault report" if slot.contains("/") else "Slot " + slot)


static func read(slot: String) -> Dictionary:
	if not FileAccess.file_exists(path(slot)):
		return {}
	var v: Variant = str_to_var(FileAccess.get_file_as_string(path(slot)))
	return v if typeof(v) == TYPE_DICTIONARY else {}


## Put a save back. Returns false (and says why in last_note) if there is nothing usable.
static func load_into_statics(slot: String) -> bool:
	var d := read(slot)
	if d.is_empty() or int(d.get("format", 0)) != FORMAT:
		last_note = "%s is empty or from an older game version." % slot_name(slot)
		return false
	mine = ""
	Lands.ready()
	if str(d.get("home", Lands.cfg.usual)) != Lands.home:      # (load_game opens the game again for such a town; this is for whoever comes another way)
		last_note = "%s stands on another land." % slot_name(slot)
		return false
	PlotField.land = str(d.land)
	PlotField.hill = bool(d.hill)
	NewGame.forget()                                          # A3 (v1.342): nothing of the town played before stays; then what the save holds
	GameStart.from_save(d.get("start"))                        # START1
	Plots.saved = d.paths
	PlotField.saved_services = d.services
	var P: Dictionary = d.play
	Play.fixed = P.get("fixed", {})                          # R1 (v1.173); a save from before has none: its approved plots are stored after the first plan
	Play.approved = P.approved
	PlotEdit.from_save(d.get("plot_edit", {}))                # plan G1 (a save from before has none)
	PlotDraw.from_save(d.get("plot_draw", null))              # plot drawing
	Cottages.from_save(d.get("cottages", {}))                # v1.217 (a save from before has none)
	Terraces.from_save(d.get("terraces", null))              # K7
	GapFills.from_save(d.get("gaps", []))                    # N14, N15
	OwnStairs.from_save(d.get("stairs", []))                 # N5
	preload("res://scripts/decor.gd").from_save(d.get("decor", []))      # DECO1
	Ramps.from_save(d.get("ramps", []))                      # R1
	preload("res://scripts/step_works.gd").from_save(d.get("step_works", []))   # ST1 (after the stairs)
	DoorSteps.kept = d.get("door_steps", {})                 # X1X2
	Play.approved_town = P.approved_town
	Play.homes = P.homes
	Play.home_town = P.home_town
	Play.waiting_by = P.waiting_by
	Play.room_by = P.room_by
	Play.arrived = int(P.arrived)
	Play.origins = P.origins
	Play.roof_of = P.roof_of
	Play.stone_of = P.stone_of
	Towns.books = d.towns.books
	Towns.active = int(d.towns.active)
	Towns._next = int(d.towns.next)
	Towns.well_r = d.towns.well_r
	TownWindow.from_save(d.get("town_window"))                 # WINDOW1 (one from before has none)
	TownBook.from_save(d.get("town_book"), Towns.books.keys())   # BOOK1 (a save from before has none: it is begun when the town stands)
	Coin.clock = float(d.coin_clock)
	GameClock.from_save(float(d.get("clock_owed", 0.0)))      # U1
	Routes.list = d.routes.list
	Routes._next = int(d.routes.next)
	Voyages.list = d.voyages.list
	Voyages._next = int(d.voyages.next)
	Chart.seen = d.chart.seen
	Chart.trips = d.chart.trips
	Chart._next = int(d.chart.next)
	Chart.beasts = int(d.chart.get("beasts", 1))
	Finds.from_save(d.chart.get("finds"))
	Chart.version += 1
	LieOff.reset()                                             # LH1: who keeps the light is looked at again at the first step
	Lighthouse.reset()
	RoughSea.from_save(d.get("rough_sea"))                     # ROUGH1
	UnknownSea.from_save(d.get("unknown_sea"))                 # FOG1
	preload("res://scripts/news.gd").from_save(d.get("news"))  # AHOY1
	Records.days = d.records.days
	Records.today = int(d.records.today)
	Records._last = d.records.last
	Records._open = d.records.open
	LiveFish.from_save(d.get("live_fish", null))              # L2: an old save starts with full larders and no loads out
	Hints.from_save(d.get("hints"))                            # HELP1 (a town saved before has none, and gets none)
	BuildingWorks.from_save(d.get("building_works", null))    # U1: houses being made bigger (an old save has none)
	Suggest.from_save(d.get("suggest", null), (Towns.books as Dictionary).keys())   # P1: an old save keeps its suggestions until cleared
	if (d.records as Dictionary).has("foods_seen"):           # live goods L1b; an older save works it out from its days and stock
		Records.foods_seen = d.records.foods_seen
	else:
		Records.foods_seen = {}
		var stocks := []
		for bk in (Towns.books as Dictionary).values():
			stocks.append(bk.get("stock", {}))
		Records.seen_from_past(stocks)
	KeptWays.from_save(d.get("ways", ""))                     # LD1
	Upgrades.approved = d.upgrades.approved
	if (d.upgrades as Dictionary).has("automatic"):            # overnight 9 (older saves keep the setting as it is)
		Upgrades.auto = bool(d.upgrades.automatic)
	Upgrades.ready = {}
	Upgrades.waiting = d.upgrades.get("waiting", {})
	Upgrades.auto_levels = d.upgrades.get("levels", {})        # N6
	Upgrades.show_marks = bool(d.upgrades.get("marks", Upgrades.show_marks))
	Uses.choices = d.uses
	Growth.speed = str(d.growth.speed)
	pending = d.field
	spots = d.get("plot_spots", {})
	moved = {}
	last_note = "Loaded %s." % slot_name(slot)
	return true


## Called by plot_field.gd once the reloaded town has been worked out: hands back the families'
## levels and the other per-scene state. Returns true if there was something to take.
static func take_pending(field: Node) -> bool:
	if pending.is_empty():
		return false
	var F := pending
	pending = {}
	if not F.has("levels"):
		return false
	field.households.levels = Play.rekey(F.get("levels", {}), moved, true) if F.has("levels") else {}
	field._built = Play.rekey(F.get("built", {}), moved)
	field.households.house_levels = Play.rekey(F.get("house_levels", {}), moved)   # overnight 1; a save from before has none: each house then takes its highest family's level
	moved = {}
	field._arrivals = F.get("arrivals", {})
	field.upgrades_today = F.get("upgrades_today", {})
	field.level_log = F.get("level_log", [])
	field.fleet_plan = F.get("fleet_plan", {})
	field.well_looks = F.get("well_looks", {})
	return true
